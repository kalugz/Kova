-- Autostart services and daemons

hl.on("hyprland.start", function()
    -- Polkit authentication agent (multi-distro: systemd hyprpolkitagent or direct binary fallback)
    hl.exec_cmd("bash -lc 'systemctl --user start hyprpolkitagent 2>/dev/null || /usr/libexec/hyprpolkitagent 2>/dev/null || /usr/lib/hyprpolkitagent 2>/dev/null || /usr/lib/polkit-kde-authentication-agent-1 2>/dev/null || /usr/lib/polkit-gnome/polkit-gnome-authentication-agent-1 2>/dev/null || true'")

    -- Wallpaper daemon with smooth transitions (awww, with swww fallback) + restore per-monitor wallpapers
    hl.exec_cmd("bash -lc '(command -v awww-daemon >/dev/null && (awww-daemon >/dev/null 2>&1 &) || (command -v swww-daemon >/dev/null && (swww-daemon >/dev/null 2>&1 &))); sleep 0.5; ~/.local/bin/rice-theme --restore-monitors'")

    -- Main desktop shell (low-RAM tuning: no glthread + bounded glibc arenas & atlas; keeps threaded render loop for safe ScreencopyView teardown)
    hl.exec_cmd("env mesa_glthread=false MALLOC_ARENA_MAX=2 QSG_ATLAS_WIDTH=1024 QSG_ATLAS_HEIGHT=1024 quickshell")

    -- Clipboard history watchers (text and images)
    hl.exec_cmd("wl-paste --type text --watch cliphist store")
    hl.exec_cmd("wl-paste --type image --watch cliphist store")

    -- Idle manager, blue-light filter, and PipeWire 10-band EQ restore
    hl.exec_cmd("hypridle")
    hl.exec_cmd("hyprsunset")
    hl.exec_cmd("~/.local/bin/qs-eq restore")
end)
