-- Skróty klawiszowe + logika Lua (Game Mode, przełącznik Liquid Glass)

local mainMod = "SUPER"

local terminal = "kitty"
local browser  = "firefox"
local editor   = "kitty -e nvim"

-- Aplikacje
hl.bind(mainMod .. " + Q",      hl.dsp.exec_cmd(terminal))
hl.bind(mainMod .. " + Return", hl.dsp.exec_cmd(terminal))
hl.bind(mainMod .. " + B",      hl.dsp.exec_cmd(browser))
hl.bind(mainMod .. " + N",      hl.dsp.exec_cmd(editor))

-- Quickshell IPC (App Launcher, panel sterowania, Dynamic Island, wybór tapet, Dark/Light)
hl.bind(mainMod .. " + R",           hl.dsp.exec_cmd("qs ipc call shell toggleLauncher"))
hl.bind(mainMod .. " + D",           hl.dsp.exec_cmd("qs ipc call shell toggleLauncher"))
hl.bind(mainMod .. " + Space",       hl.dsp.exec_cmd("qs ipc call shell toggleControlCenter"))
hl.bind(mainMod .. " + SHIFT + N",   hl.dsp.exec_cmd("qs ipc call shell toggleNotifications"))
hl.bind(mainMod .. " + SHIFT + V",   hl.dsp.exec_cmd("qs ipc call shell toggleClipboard"))
hl.bind(mainMod .. " + Escape",            hl.dsp.exec_cmd("qs ipc call shell togglePowerMenu"))
hl.bind(mainMod .. " + slash",             hl.dsp.exec_cmd("qs ipc call shell toggleCheatSheet"))
hl.bind(mainMod .. " + I",                 hl.dsp.exec_cmd("qs ipc call shell toggleAbout"))
hl.bind(mainMod .. " + comma",             hl.dsp.exec_cmd("qs ipc call shell toggleSettings"))
-- Secret language switcher (EN <-> PL)
hl.bind(mainMod .. " + CTRL + ALT + L",    hl.dsp.exec_cmd("qs ipc call shell toggleLang"))
hl.bind(mainMod .. " + A",           hl.dsp.exec_cmd("qs ipc call shell toggleMediaPopup"))
hl.bind(mainMod .. " + W",           hl.dsp.exec_cmd("qs ipc call shell toggleWallpaperPicker"))
hl.bind(mainMod .. " + SHIFT + T",   hl.dsp.exec_cmd("qs ipc call shell toggleMode"))

-- Zarządzanie oknami
hl.bind(mainMod .. " + C", hl.dsp.window.close())
hl.bind(mainMod .. " + V", hl.dsp.window.float({ action = "toggle" }))
hl.bind(mainMod .. " + F", hl.dsp.window.fullscreen())
hl.bind(mainMod .. " + P", hl.dsp.window.pseudo())
hl.bind(mainMod .. " + J", hl.dsp.layout("togglesplit"))
hl.bind(mainMod .. " + L", hl.dsp.exec_cmd("hyprlock"))
hl.bind(mainMod .. " + M", hl.dsp.exec_cmd("command -v hyprshutdown >/dev/null 2>&1 && hyprshutdown || hyprctl dispatch 'hl.dsp.exit()'"))

-- Narzędzia (zrzuty ekranu z edytorem satty + nagrywanie + color picker)
hl.bind("Print",                   hl.dsp.exec_cmd("grim -g \"$(slurp)\" - | satty --filename - --copy-command wl-copy"))
hl.bind(mainMod .. " + SHIFT + S", hl.dsp.exec_cmd("grim -g \"$(slurp)\" - | satty --filename - --copy-command wl-copy"))
hl.bind(mainMod .. " + SHIFT + R", hl.dsp.exec_cmd("~/.local/bin/qs-record start-screen"))
hl.bind(mainMod .. " + ALT + R",   hl.dsp.exec_cmd("~/.local/bin/qs-record start-region"))
hl.bind(mainMod .. " + SHIFT + C", hl.dsp.exec_cmd("hyprpicker -a"))

-- Lua Feature #1: Game Mode (jednym skrótem wyłącza blur/cienie/animacje/gapy)
local game_mode = false
hl.bind(mainMod .. " + F1", function()
    game_mode = not game_mode
    hl.config({
        animations = { enabled = not game_mode },
        decoration = {
            blur     = { enabled = not game_mode },
            shadow   = { enabled = not game_mode },
            rounding = game_mode and 0 or 18,
        },
        general = {
            gaps_in  = game_mode and 0 or 6,
            gaps_out = game_mode and 0 or 12,
        },
    })
end)

-- Przełącznik Liquid Glass (acrylic) <-> klasyczny Frosted Blur (zsynchronizowany z Quickshellem)
hl.bind(mainMod .. " + F2", hl.dsp.exec_cmd("qs ipc call shell toggleLiquidGlass"))

-- Nawigacja fokusem (strzałki)
hl.bind(mainMod .. " + left",  hl.dsp.focus({ direction = "left" }))
hl.bind(mainMod .. " + right", hl.dsp.focus({ direction = "right" }))
hl.bind(mainMod .. " + up",    hl.dsp.focus({ direction = "up" }))
hl.bind(mainMod .. " + down",  hl.dsp.focus({ direction = "down" }))

-- Obszary robocze 1..10
for i = 1, 10 do
    local key = i % 10
    hl.bind(mainMod .. " + " .. key,           hl.dsp.focus({ workspace = i }))
    hl.bind(mainMod .. " + SHIFT + " .. key,   hl.dsp.window.move({ workspace = i }))
end

-- Scratchpad (ukryty obszar roboczy)
hl.bind(mainMod .. " + S",       hl.dsp.workspace.toggle_special("magic"))
hl.bind(mainMod .. " + ALT + S", hl.dsp.window.move({ workspace = "special:magic" }))

-- Przewijanie workspace'ów kółkiem myszy
hl.bind(mainMod .. " + mouse_down", hl.dsp.focus({ workspace = "e+1" }))
hl.bind(mainMod .. " + mouse_up",   hl.dsp.focus({ workspace = "e-1" }))

-- Przesuwanie i zmiana rozmiaru myszą
hl.bind(mainMod .. " + mouse:272", hl.dsp.window.drag(),   { mouse = true })
hl.bind(mainMod .. " + mouse:273", hl.dsp.window.resize(), { mouse = true })

-- Klawisze multimedialne (głośność, jasność, odtwarzacz)
hl.bind("XF86AudioRaiseVolume",  hl.dsp.exec_cmd("wpctl set-volume -l 1 @DEFAULT_AUDIO_SINK@ 5%+"),  { locked = true, repeating = true })
hl.bind("XF86AudioLowerVolume",  hl.dsp.exec_cmd("wpctl set-volume @DEFAULT_AUDIO_SINK@ 5%-"),       { locked = true, repeating = true })
hl.bind("XF86AudioMute",         hl.dsp.exec_cmd("wpctl set-mute @DEFAULT_AUDIO_SINK@ toggle"),      { locked = true, repeating = true })
hl.bind("XF86AudioMicMute",      hl.dsp.exec_cmd("wpctl set-mute @DEFAULT_AUDIO_SOURCE@ toggle"),    { locked = true, repeating = true })
hl.bind("XF86MonBrightnessUp",   hl.dsp.exec_cmd("brightnessctl -e4 -n2 set 5%+"),                   { locked = true, repeating = true })
hl.bind("XF86MonBrightnessDown", hl.dsp.exec_cmd("brightnessctl -e4 -n2 set 5%-"),                   { locked = true, repeating = true })

hl.bind("XF86AudioNext",  hl.dsp.exec_cmd("playerctl next"),       { locked = true })
hl.bind("XF86AudioPause", hl.dsp.exec_cmd("playerctl play-pause"), { locked = true })
hl.bind("XF86AudioPlay",  hl.dsp.exec_cmd("playerctl play-pause"), { locked = true })
hl.bind("XF86AudioPrev",  hl.dsp.exec_cmd("playerctl previous"),   { locked = true })
