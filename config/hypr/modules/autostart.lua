-- Autostart services and daemons

hl.on("hyprland.start", function()
    -- Polkit authentication agent
    hl.exec_cmd("systemctl --user start hyprpolkitagent")

    -- Wallpaper daemon with smooth transitions (awww)
    hl.exec_cmd("awww-daemon")

    -- Main desktop shell (bar, dynamic island, control center, dock, settings)
    hl.exec_cmd("quickshell")

    -- Clipboard history watchers (text and images)
    hl.exec_cmd("wl-paste --type text --watch cliphist store")
    hl.exec_cmd("wl-paste --type image --watch cliphist store")

    -- Idle manager, blue-light filter, and PipeWire 10-band EQ restore
    hl.exec_cmd("hypridle")
    hl.exec_cmd("hyprsunset")
    hl.exec_cmd("~/.local/bin/qs-eq restore")
end)
