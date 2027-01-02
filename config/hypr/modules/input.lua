-- Keyboard, mouse, and touchpad gestures
-- Reads persisted keyboard layout from ~/.config/quickshell/state.json (defaults to "us").

local function read_state_file()
    local home = os.getenv("HOME") or ""
    local xdg = os.getenv("XDG_CONFIG_HOME")
    local user_cfg = (xdg and xdg ~= "") and xdg or (home .. "/.config")
    local candidates = {
        user_cfg .. "/quickshell/state.json",
        "/usr/share/kova/config/quickshell/state.json",
    }
    for _, path in ipairs(candidates) do
        local f = io.open(path, "r")
        if f then
            local content = f:read("*a")
            f:close()
            if content and content ~= "" then return content end
        end
    end
    return ""
end

local state = read_state_file()

local function get_str(key, default)
    local val = state:match('"' .. key .. '"%s*:%s*"([^"]*)"')
    if val == nil then return default end
    return val
end

local function get_num(key, default)
    local val = state:match('"' .. key .. '"%s*:%s*([%d%.%-]+)')
    return tonumber(val) or default
end

local function get_bool(key, default)
    local val = state:match('"' .. key .. '"%s*:%s*(%a+)')
    if val == "true" then return true end
    if val == "false" then return false end
    return default
end

local kb_layout      = get_str("kbLayout", "us")
if kb_layout == "" then kb_layout = "us" end
local kb_variant     = get_str("kbVariant", "")
local kb_options     = get_str("kbOptions", "")
local follow_mouse   = get_bool("focusFollowsMouse", true) and 1 or 2
local sensitivity    = math.max(-1.0, math.min(1.0, get_num("mouseSensitivity", 0.0)))
local natural_scroll = get_bool("touchpadNaturalScroll", true)

hl.config({
    input = {
        kb_layout    = kb_layout,
        kb_variant   = kb_variant,
        kb_model     = "",
        kb_options   = kb_options,
        kb_rules     = "",

        follow_mouse = follow_mouse,
        sensitivity  = sensitivity,

        touchpad = {
            natural_scroll = natural_scroll,
            tap_to_click   = true,
        },
    },
})

hl.gesture({
    fingers   = 3,
    direction = "horizontal",
    action    = "workspace",
})
