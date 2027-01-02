-- Autostart services and daemons

hl.on("hyprland.start", function()
    -- Export Wayland session variables to D-Bus / systemd user environment before starting agents & portals
    hl.exec_cmd("bash -lc 'if [ -d /run/systemd/system ]; then dbus-update-activation-environment --systemd WAYLAND_DISPLAY XDG_CURRENT_DESKTOP XDG_SESSION_TYPE QT_QPA_PLATFORMTHEME 2>/dev/null || true; systemctl --user import-environment WAYLAND_DISPLAY XDG_CURRENT_DESKTOP XDG_SESSION_TYPE QT_QPA_PLATFORMTHEME 2>/dev/null || true; else dbus-update-activation-environment --all 2>/dev/null || true; fi'")

    -- Non-systemd (e.g. Gentoo OpenRC) PipeWire + WirePlumber session launcher
    hl.exec_cmd("bash -lc 'if [ ! -d /run/systemd/system ] && command -v gentoo-pipewire-launcher >/dev/null 2>&1 && ! pgrep -u \"$USER\" -x \"pipewire|wireplumber\" >/dev/null 2>&1; then exec gentoo-pipewire-launcher; fi'")

    -- Polkit authentication agent (multi-distro: systemd hyprpolkitagent or direct binary fallback incl. Gentoo /usr/libexec)
    hl.exec_cmd("bash -lc 'pgrep -f \"[h]yprpolkitagent|[l]xqt-policykit-agent|[p]olkit-kde-authentication-agent|[p]olkit-gnome-authentication-agent\" >/dev/null 2>&1 && exit 0; [ -d /run/systemd/system ] && systemctl --user start hyprpolkitagent 2>/dev/null && exit 0; for p in /usr/libexec/hyprpolkitagent /usr/lib/hyprpolkitagent /usr/bin/lxqt-policykit-agent /usr/libexec/lxqt-policykit-agent /usr/libexec/polkit-kde-authentication-agent-1 /usr/lib/polkit-kde-authentication-agent-1 /usr/libexec/polkit-gnome-authentication-agent-1 /usr/lib/polkit-gnome/polkit-gnome-authentication-agent-1; do if [ -x \"$p\" ]; then exec \"$p\"; fi; done'")

    -- Wallpaper daemon with smooth transitions (awww, with swww fallback) + deterministic readiness wait & restore
    hl.exec_cmd("bash -lc 'export PATH=\"$HOME/.local/bin:$PATH\"; WBIN=\"\"; if command -v awww-daemon >/dev/null 2>&1; then WBIN=awww; pgrep -u \"$USER\" -x awww-daemon >/dev/null 2>&1 || (awww-daemon >/dev/null 2>&1 &); elif command -v swww-daemon >/dev/null 2>&1; then WBIN=swww; pgrep -u \"$USER\" -x swww-daemon >/dev/null 2>&1 || (swww-daemon >/dev/null 2>&1 &); fi; if [ -n \"$WBIN\" ]; then for _ in 1 2 3 4 5 6 7 8 9 10 11 12 13 14 15 16 17 18 19 20; do \"$WBIN\" query >/dev/null 2>&1 && break; sleep 0.1; done; fi; command -v rice-theme >/dev/null 2>&1 && rice-theme --restore-monitors; command -v qs-livewall >/dev/null 2>&1 && qs-livewall restore; command -v qs-shader >/dev/null 2>&1 && qs-shader restore'")

    -- Main desktop shell (low-RAM tuning: user ~/.config/quickshell first, fallback to /usr/share/kova/config/quickshell)
    hl.exec_cmd("bash -lc 'export PATH=\"$HOME/.local/bin:$PATH\"; if command -v kova-shell >/dev/null 2>&1; then exec kova-shell; fi; env mesa_glthread=false MALLOC_ARENA_MAX=2 QSG_ATLAS_WIDTH=1024 QSG_ATLAS_HEIGHT=1024 quickshell $([ -f \"${XDG_CONFIG_HOME:-$HOME/.config}/quickshell/shell.qml\" ] || [ ! -f /usr/share/kova/config/quickshell/shell.qml ] || printf -- \"-p /usr/share/kova/config/quickshell\")'")

    -- Clipboard history watchers (text and images)
    hl.exec_cmd("bash -lc 'command -v wl-paste >/dev/null 2>&1 && command -v cliphist >/dev/null 2>&1 && exec wl-paste --type text --watch cliphist store'")
    hl.exec_cmd("bash -lc 'command -v wl-paste >/dev/null 2>&1 && command -v cliphist >/dev/null 2>&1 && exec wl-paste --type image --watch cliphist store'")

    -- Idle manager, blue-light filter, and PipeWire 10-band EQ restore (waits briefly if PipeWire just started on OpenRC)
    hl.exec_cmd("bash -lc 'command -v hypridle >/dev/null 2>&1 && exec hypridle'")
    hl.exec_cmd("bash -lc 'command -v hyprsunset >/dev/null 2>&1 && exec hyprsunset'")
    hl.exec_cmd("bash -lc 'export PATH=\"$HOME/.local/bin:$PATH\"; for _ in 1 2 3 4 5 6 7 8 9 10; do wpctl status >/dev/null 2>&1 && break; sleep 0.5; done; command -v qs-eq >/dev/null 2>&1 && qs-eq restore'")
end)
