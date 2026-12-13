-- Programy startujące wraz z Hyprlandem

hl.on("hyprland.start", function()
    -- Agent autoryzacji (polkit)
    hl.exec_cmd("systemctl --user start hyprpolkitagent")

    -- Demon tapet z płynnymi przejściami (awww = następca swww)
    hl.exec_cmd("awww-daemon")

    -- Nasz główny interfejs (pasek, Control Center, Wallpaper Picker)
    hl.exec_cmd("quickshell")

    -- Historia schowka (tekst i obrazy)
    hl.exec_cmd("wl-paste --type text --watch cliphist store")
    hl.exec_cmd("wl-paste --type image --watch cliphist store")

    -- Bezczynność i filtr światła niebieskiego
    hl.exec_cmd("hypridle")
    hl.exec_cmd("hyprsunset")
end)
