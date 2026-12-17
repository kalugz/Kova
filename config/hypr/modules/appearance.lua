-- Appearance: Material You (Matugen) + Native Liquid Glass (Hyprland 0.57 Acrylic Blur)
-- Reads persisted appearance sliders directly from ~/.config/quickshell/state.json.

local colors = require("colors")

local function read_state_file()
    local home = os.getenv("HOME") or ""
    local f = io.open(home .. "/.config/quickshell/state.json", "r")
    if not f then return "" end
    local content = f:read("*a")
    f:close()
    return content or ""
end

local state = read_state_file()

local function get_bool(key, default)
    local val = state:match('"' .. key .. '"%s*:%s*(%a+)')
    if val == "true" then return true end
    if val == "false" then return false end
    return default
end

local function get_num(key, default)
    local val = state:match('"' .. key .. '"%s*:%s*([%d%.%-]+)')
    return tonumber(val) or default
end

local function get_str(key, default)
    local val = state:match('"' .. key .. '"%s*:%s*"([^"]+)"')
    return val or default
end

local liquid_glass   = get_bool("liquidGlass", true)
local glass_mode     = get_str("glassMode", liquid_glass and "prism" or "frosted")
local is_solid       = (glass_mode == "solid")
local is_optical     = (glass_mode == "optical")
local refraction     = get_num("refraction", 14)
local bulb           = get_num("bulb", 22)
local blur_size      = get_num("blurSize", 5)
local rounding       = get_num("rounding", 18)
local gaps_in        = get_num("gapsIn", 6)
local gaps_out       = get_num("gapsOut", 12)
local active_opacity = get_num("activeOpacity", 0.94)
local inactive_op    = math.max(0.65, active_opacity - 0.06)
local anim_speed     = get_str("animSpeed", "normal")
local anim_mult      = (anim_speed == "fast") and 0.70 or ((anim_speed == "relaxed") and 1.38 or 1.0)
local spring_stiff   = (anim_speed == "fast") and 340 or ((anim_speed == "relaxed") and 195 or 275)
local spring_damp    = (anim_speed == "fast") and 27  or ((anim_speed == "relaxed") and 21  or 25)
local function aspd(v) return math.max(0.8, math.floor(v * anim_mult * 10 + 0.5) / 10) end

hl.config({
    general = {
        gaps_in     = gaps_in,
        gaps_out    = gaps_out,
        border_size = 2,

        col = {
            active_border   = { colors = { colors.primary, colors.tertiary }, angle = 45 },
            inactive_border = colors.outline_variant,
        },

        resize_on_border = true,
        allow_tearing    = false,
        layout           = "dwindle",
    },

    decoration = {
        rounding       = rounding,
        rounding_power = 2.6,

        active_opacity   = is_solid and 1.0 or active_opacity,
        inactive_opacity = is_solid and 1.0 or inactive_op,

        shadow = {
            enabled      = true,
            range        = 20,
            render_power = 3,
            color        = colors.shadow,
        },

        blur = {
            enabled            = not is_solid,
            size               = blur_size,
            passes             = 3,
            vibrancy           = (glass_mode == "frosted") and 0.24 or 0.30,
            vibrancy_darkness  = 0.12,
            contrast           = 1.04,
            brightness         = 1.0,
            noise              = 0.014,
            new_optimizations  = true,
            popups             = true,
            popups_ignorealpha = 0.1,

            -- Variant 0 = silky 3-pass Kawase (paired with Vitrum's custom Snell Refraction GLSL shader),
            -- Variant 8 = optional refined low-bulb Acrylic optical lens (when glassMode == "optical")
            variant = is_optical and 8 or 0,
            acrylic = {
                refraction = math.min(8, math.max(1, math.floor(refraction * 0.45 + 0.5))),
                bulb       = math.min(16, math.max(4, math.floor(bulb * 0.55 + 0.5))),
                clarity    = 0.28,
                aberration = 0.015,
                tint       = colors.acrylic_tint,
            },
        },
    },

    dwindle = {
        preserve_split = true,
    },

    master = {
        new_status = "master",
    },

    misc = {
        force_default_wallpaper = 0,
        disable_hyprland_logo   = true,
    },

    debug = {
        vfr             = true,
        damage_tracking = 2,
    },

    render = {
        direct_scanout = 1,
    },

    layers = {
        allow_new_top_layers_over_existing_fullscreen = true,
    },

    animations = {
        enabled = true,
    },
})

-- Curves and springs (scaled dynamically by Vitrum animSpeed setting)
hl.curve("easeOutQuint",   { type = "bezier", points = { { 0.22, 1 },    { 0.36, 1 }    } })
hl.curve("easeOutExpo",    { type = "bezier", points = { { 0.16, 1 },    { 0.30, 1 }    } })
hl.curve("easeInOutCubic", { type = "bezier", points = { { 0.65, 0.05 }, { 0.36, 1 }    } })
hl.curve("linear",         { type = "bezier", points = { { 0, 0 },       { 1, 1 }       } })
hl.curve("almostLinear",   { type = "bezier", points = { { 0.5, 0.5 },   { 0.75, 1 }    } })
hl.curve("quick",          { type = "bezier", points = { { 0.15, 0 },    { 0.1, 1 }     } })
hl.curve("fluidSpring",    { type = "spring", mass = 1, stiffness = spring_stiff,       damping = spring_damp })
hl.curve("snappySpring",   { type = "spring", mass = 1, stiffness = spring_stiff + 55,  damping = spring_damp + 2 })

hl.animation({ leaf = "global",        enabled = true, speed = aspd(9.0), bezier = "easeOutQuint" })
hl.animation({ leaf = "border",        enabled = true, speed = aspd(4.6), bezier = "easeOutQuint" })
hl.animation({ leaf = "windows",       enabled = true, speed = aspd(4.4), spring = "fluidSpring" })
hl.animation({ leaf = "windowsIn",     enabled = true, speed = aspd(3.8), spring = "snappySpring", style = "popin 90%" })
hl.animation({ leaf = "windowsOut",    enabled = true, speed = aspd(2.0), bezier = "easeOutExpo",  style = "popin 90%" })
hl.animation({ leaf = "windowsMove",   enabled = true, speed = aspd(4.0), spring = "fluidSpring" })
hl.animation({ leaf = "fadeIn",        enabled = true, speed = aspd(1.8), bezier = "almostLinear" })
hl.animation({ leaf = "fadeOut",       enabled = true, speed = aspd(1.5), bezier = "almostLinear" })
hl.animation({ leaf = "fade",          enabled = true, speed = aspd(2.8), bezier = "quick" })
hl.animation({ leaf = "layers",        enabled = true, speed = aspd(3.4), bezier = "easeOutExpo" })
hl.animation({ leaf = "layersIn",      enabled = true, speed = aspd(3.2), spring = "snappySpring", style = "popin 92%" })
hl.animation({ leaf = "layersOut",     enabled = true, speed = aspd(1.8), bezier = "easeOutExpo",  style = "fade" })
hl.animation({ leaf = "workspaces",    enabled = true, speed = aspd(3.0), spring = "snappySpring", style = "slide" })
hl.animation({ leaf = "specialWorkspace", enabled = true, speed = aspd(3.2), spring = "fluidSpring", style = "slidevert" })
hl.animation({ leaf = "zoomFactor",    enabled = true, speed = aspd(6.0), bezier = "quick" })
