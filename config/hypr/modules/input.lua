-- Keyboard, mouse, and touchpad gestures
-- Reads persisted keyboard layout from ~/.config/quickshell/state.json (defaults to "us").

local function read_state_file()
    local home = os.getenv("HOME") or ""
    local f = io.open(home .. "/.config/quickshell/state.json", "r")
    if not f then return "" end
    local content = f:read("*a")
    f:close()
    return content or ""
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
