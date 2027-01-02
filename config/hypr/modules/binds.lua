-- Kova Keybindings and Lua actions (Game Mode, Frosted/Solid toggle, Quickshell IPC)

local mainMod = "SUPER"

local terminal = "kitty"
local browser  = "bash -lc 'for b in \"${BROWSER:-}\" firefox firefox-bin firefox-esr zen-browser chromium brave; do [ -n \"$b\" ] && command -v \"$b\" >/dev/null 2>&1 && exec \"$b\"; done; exec xdg-open https://'"
local files    = "nemo"
local editor   = "kitty -e nvim"

-- Resolve Kova helper executables: user ~/.local/bin first, then system PATH (/usr/bin)
local function kbin(name)
    local home = os.getenv("HOME") or ""
    if home ~= "" then
        local user_path = home .. "/.local/bin/" .. name
        local f = io.open(user_path, "r")
        if f then
            f:close()
            return user_path
        end
    end
    return name
end

-- Applications
hl.bind(mainMod .. " + Q",      hl.dsp.exec_cmd(terminal))
hl.bind(mainMod .. " + Return", hl.dsp.exec_cmd(terminal))
hl.bind(mainMod .. " + B",      hl.dsp.exec_cmd(browser))
hl.bind(mainMod .. " + E",      hl.dsp.exec_cmd(files))
hl.bind(mainMod .. " + N",      hl.dsp.exec_cmd(editor))

-- Quickshell IPC
hl.bind(mainMod .. " + R",                 hl.dsp.exec_cmd("qs ipc call shell toggleLauncher"))
hl.bind(mainMod .. " + D",                 hl.dsp.exec_cmd("qs ipc call shell toggleLauncher"))
hl.bind(mainMod .. " + Space",             hl.dsp.exec_cmd("qs ipc call shell toggleControlCenter"))
hl.bind(mainMod .. " + SHIFT + N",         hl.dsp.exec_cmd("qs ipc call shell toggleNotifications"))
hl.bind(mainMod .. " + SHIFT + V",         hl.dsp.exec_cmd("qs ipc call shell toggleClipboard"))
hl.bind(mainMod .. " + Escape",            hl.dsp.exec_cmd("qs ipc call shell togglePowerMenu"))
hl.bind(mainMod .. " + slash",             hl.dsp.exec_cmd("qs ipc call shell toggleCheatSheet"))
hl.bind(mainMod .. " + I",                 hl.dsp.exec_cmd("qs ipc call shell toggleAbout"))
hl.bind(mainMod .. " + comma",             hl.dsp.exec_cmd("qs ipc call shell toggleSettings"))
hl.bind(mainMod .. " + Tab",               hl.dsp.exec_cmd("qs ipc call shell toggleOverview"))
hl.bind("ALT + Tab",                       hl.dsp.exec_cmd("qs ipc call shell altTabNext"),    { repeating = true })
hl.bind("ALT + SHIFT + Tab",               hl.dsp.exec_cmd("qs ipc call shell altTabPrev"),    { repeating = true })
hl.bind("ALT + Alt_L",                     hl.dsp.exec_cmd("qs ipc call shell altTabConfirm"), { release = true, transparent = true })
hl.bind("ALT + Alt_R",                     hl.dsp.exec_cmd("qs ipc call shell altTabConfirm"), { release = true, transparent = true })
hl.bind(mainMod .. " + period",            hl.dsp.exec_cmd("qs ipc call shell toggleEmojiPicker"))
hl.bind(mainMod .. " + O",                 hl.dsp.exec_cmd("qs ipc call shell openFocusPopup"))
hl.bind(mainMod .. " + G",                 hl.dsp.exec_cmd("qs ipc call shell toggleNotes"))
hl.bind(mainMod .. " + H",                 hl.dsp.exec_cmd("qs ipc call shell toggleDashboard"))
hl.bind(mainMod .. " + SHIFT + Z",         hl.dsp.exec_cmd("qs ipc call shell toggleZenMode"))
hl.bind(mainMod .. " + X",                 hl.dsp.exec_cmd("qs ipc call shell togglePrismWheel"))
hl.bind(mainMod .. " + Z",                 hl.dsp.exec_cmd("qs ipc call shell toggleOpticalLoupe"))
hl.bind(mainMod .. " + SHIFT + W",         hl.dsp.exec_cmd("qs ipc call shell openWelcome"))
hl.bind(mainMod .. " + CTRL + ALT + L",    hl.dsp.exec_cmd("qs ipc call shell toggleLang"))
hl.bind(mainMod .. " + A",                 hl.dsp.exec_cmd("qs ipc call shell toggleMediaPopup"))
hl.bind(mainMod .. " + SHIFT + A",         hl.dsp.exec_cmd("qs ipc call shell toggleAmbient"))
hl.bind(mainMod .. " + W",                 hl.dsp.exec_cmd("qs ipc call shell toggleWallpaperPicker"))
hl.bind(mainMod .. " + ALT + W",           hl.dsp.exec_cmd("qs ipc call shell toggleDesktopEdit"))
hl.bind(mainMod .. " + SHIFT + T",         hl.dsp.exec_cmd("qs ipc call shell toggleMode"))

-- Window management
hl.bind(mainMod .. " + C", hl.dsp.window.close())
hl.bind(mainMod .. " + V", hl.dsp.window.float({ action = "toggle" }))
hl.bind(mainMod .. " + F", hl.dsp.window.fullscreen())
hl.bind(mainMod .. " + P", hl.dsp.window.pseudo())
hl.bind(mainMod .. " + J", hl.dsp.layout("togglesplit"))
hl.bind(mainMod .. " + L", hl.dsp.exec_cmd("qs ipc call shell lockScreen || hyprlock"))
hl.bind(mainMod .. " + M", hl.dsp.exec_cmd("command -v hyprshutdown >/dev/null 2>&1 && hyprshutdown || hyprctl dispatch 'hl.dsp.exit()'"))

-- Utilities (Capture & Color Studio HUD, instant region shot, screen recording, color picker)
hl.bind("Print",                   hl.dsp.exec_cmd("qs ipc call shell toggleCaptureHub"))
hl.bind(mainMod .. " + SHIFT + P", hl.dsp.exec_cmd("qs ipc call shell toggleCaptureHub"))
hl.bind(mainMod .. " + SHIFT + S", hl.dsp.exec_cmd(kbin("qs-capture") .. " region annotate"))
hl.bind(mainMod .. " + SHIFT + R", hl.dsp.exec_cmd(kbin("qs-record") .. " start-screen"))
hl.bind(mainMod .. " + ALT + R",   hl.dsp.exec_cmd(kbin("qs-record") .. " start-region"))
hl.bind(mainMod .. " + SHIFT + C", hl.dsp.exec_cmd(kbin("qs-capture") .. " pick"))

-- Game Mode toggle & In-Game HUD Game Bar (lazy-loaded 0 MB idle!)
hl.bind(mainMod .. " + F1",        hl.dsp.exec_cmd("qs ipc call shell toggleGameMode"))
hl.bind(mainMod .. " + SHIFT + G", hl.dsp.exec_cmd("qs ipc call shell toggleGameBar"))

-- Toggle Frosted Blur (Kawase) <-> Solid Matte synced with Kova
hl.bind(mainMod .. " + F2", hl.dsp.exec_cmd("qs ipc call shell toggleLiquidGlass"))

-- Quick per-app 100% Opaque + No-Blur toggle for the active window (saved to user_rules.lua)
hl.bind(mainMod .. " + F3", hl.dsp.exec_cmd("qs ipc call shell toggleActiveWindowSurface"))

-- Focus navigation
hl.bind(mainMod .. " + left",  hl.dsp.focus({ direction = "left" }))
hl.bind(mainMod .. " + right", hl.dsp.focus({ direction = "right" }))
hl.bind(mainMod .. " + up",    hl.dsp.focus({ direction = "up" }))
hl.bind(mainMod .. " + down",  hl.dsp.focus({ direction = "down" }))

-- Workspaces 1..10
for i = 1, 10 do
    local key = i % 10
    hl.bind(mainMod .. " + " .. key,           hl.dsp.focus({ workspace = i }))
    hl.bind(mainMod .. " + SHIFT + " .. key,   hl.dsp.window.move({ workspace = i }))
end

-- Scratchpad workspaces (generic magic + Named Drop-Down Quake Scratchpads)
hl.bind(mainMod .. " + S",         hl.dsp.workspace.toggle_special("magic"))
hl.bind(mainMod .. " + ALT + S",   hl.dsp.window.move({ workspace = "special:magic" }))
hl.bind(mainMod .. " + grave",     hl.dsp.exec_cmd(kbin("qs-scratchpad") .. " toggle terminal"))
hl.bind(mainMod .. " + SHIFT + B", hl.dsp.exec_cmd(kbin("qs-scratchpad") .. " toggle monitor"))
hl.bind(mainMod .. " + SHIFT + M", hl.dsp.exec_cmd(kbin("qs-scratchpad") .. " toggle music"))

-- Scroll through workspaces
hl.bind(mainMod .. " + mouse_down", hl.dsp.focus({ workspace = "e+1" }))
hl.bind(mainMod .. " + mouse_up",   hl.dsp.focus({ workspace = "e-1" }))

-- Move/resize windows with mouse
hl.bind(mainMod .. " + mouse:272", hl.dsp.window.drag(),   { mouse = true })
hl.bind(mainMod .. " + mouse:273", hl.dsp.window.resize(), { mouse = true })

-- Multimedia keys (volume, brightness, playerctl)
hl.bind("XF86AudioRaiseVolume",  hl.dsp.exec_cmd("wpctl set-volume -l 1 @DEFAULT_AUDIO_SINK@ 5%+"),  { locked = true, repeating = true })
hl.bind("XF86AudioLowerVolume",  hl.dsp.exec_cmd("wpctl set-volume @DEFAULT_AUDIO_SINK@ 5%-"),       { locked = true, repeating = true })
hl.bind("XF86AudioMute",         hl.dsp.exec_cmd("wpctl set-mute @DEFAULT_AUDIO_SINK@ toggle"),      { locked = true, repeating = true })
hl.bind("XF86AudioMicMute",      hl.dsp.exec_cmd("wpctl set-mute @DEFAULT_AUDIO_SOURCE@ toggle"),    { locked = true, repeating = true })
hl.bind("XF86MonBrightnessUp",   hl.dsp.exec_cmd("qs ipc call shell stepBrightness 5 || brightnessctl -e4 -n2 set 5%+"),  { locked = true, repeating = true })
hl.bind("XF86MonBrightnessDown", hl.dsp.exec_cmd("qs ipc call shell stepBrightness -5 || brightnessctl -e4 -n2 set 5%-"), { locked = true, repeating = true })

hl.bind("XF86AudioNext",  hl.dsp.exec_cmd("playerctl next"),       { locked = true })
hl.bind("XF86AudioPause", hl.dsp.exec_cmd("playerctl play-pause"), { locked = true })
hl.bind("XF86AudioPlay",  hl.dsp.exec_cmd("playerctl play-pause"), { locked = true })
hl.bind("XF86AudioPrev",  hl.dsp.exec_cmd("playerctl previous"),   { locked = true })
