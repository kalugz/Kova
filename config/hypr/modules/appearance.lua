-- Kova Appearance: Material You (Matugen v4) + Pure Kawase Frosted or Solid Matte
-- Reads persisted appearance settings directly from ~/.config/quickshell/state.json.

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

local function get_num(key, default)
    local val = state:match('"' .. key .. '"%s*:%s*([%d%.%-]+)')
    return tonumber(val) or default
end

local function get_str(key, default)
    local val = state:match('"' .. key .. '"%s*:%s*"([^"]+)"')
    return val or default
end

local glass_mode      = get_str("glassMode", "frosted")
local is_solid        = (glass_mode == "solid")
local blur_size       = get_num("blurSize", 6)
local blur_passes     = math.max(1, math.min(5, math.floor(get_num("blurPasses", 3) + 0.5)))
local blur_vibrancy   = math.max(0.0, math.min(0.60, get_num("blurVibrancy", 0.22)))
local blur_contrast   = math.max(0.80, math.min(1.40, get_num("blurContrast", 1.04)))
local blur_brightness = math.max(0.70, math.min(1.25, get_num("blurBrightness", 1.00)))
local blur_noise      = math.max(0.0, math.min(0.06, get_num("blurNoise", 0.012)))
local rounding        = get_num("rounding", 16)
local gaps_in        = get_num("gapsIn", 6)
local gaps_out       = get_num("gapsOut", 12)
local active_opacity = get_num("activeOpacity", 0.94)
local inactive_op    = math.max(0.65, active_opacity - 0.06)

-- Kova snappy motion profiles: "instant" | "snappy" (default) | "smooth"
local anim_speed     = get_str("animSpeed", "snappy")
local anim_enabled   = (anim_speed ~= "instant")
local is_smooth      = (anim_speed == "smooth" or anim_speed == "relaxed")
local anim_mult      = is_smooth and 0.92 or 0.62
local spring_stiff   = is_smooth and 300  or 420
local spring_damp    = is_smooth and 26   or 31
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
            range        = 18,
            render_power = 3,
            color        = colors.shadow,
        },

        blur = {
            enabled            = not is_solid,
            variant            = 0, -- Pure Kawase Frosted blur (zero acrylic distortion)
            size               = blur_size,
            passes             = blur_passes,
            vibrancy           = blur_vibrancy,
            vibrancy_darkness  = 0.12,
            contrast           = blur_contrast,
            brightness         = blur_brightness,
            noise              = blur_noise,
            new_optimizations  = true,
            popups             = true,
            popups_ignorealpha = 0.1,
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
        enabled = anim_enabled,
    },
})

-- Snappy Kova curves & springs
hl.curve("easeOutQuint",   { type = "bezier", points = { { 0.22, 1 },    { 0.36, 1 }    } })
hl.curve("easeOutExpo",    { type = "bezier", points = { { 0.16, 1 },    { 0.30, 1 }    } })
hl.curve("almostLinear",   { type = "bezier", points = { { 0.5, 0.5 },   { 0.75, 1 }    } })
hl.curve("quick",          { type = "bezier", points = { { 0.15, 0 },    { 0.1, 1 }     } })
hl.curve("fluidSpring",    { type = "spring", mass = 1, stiffness = spring_stiff,      damping = spring_damp })
hl.curve("snappySpring",   { type = "spring", mass = 1, stiffness = spring_stiff + 60, damping = spring_damp + 2 })

hl.animation({ leaf = "global",           enabled = anim_enabled, speed = aspd(9.0), bezier = "easeOutQuint" })
hl.animation({ leaf = "border",           enabled = anim_enabled, speed = aspd(4.2), bezier = "easeOutQuint" })
hl.animation({ leaf = "windows",          enabled = anim_enabled, speed = aspd(4.0), spring = "fluidSpring" })
hl.animation({ leaf = "windowsIn",        enabled = anim_enabled, speed = aspd(3.4), spring = "snappySpring", style = "popin 92%" })
hl.animation({ leaf = "windowsOut",       enabled = anim_enabled, speed = aspd(1.8), bezier = "easeOutExpo",  style = "popin 92%" })
hl.animation({ leaf = "windowsMove",      enabled = anim_enabled, speed = aspd(3.6), spring = "fluidSpring" })
hl.animation({ leaf = "fadeIn",           enabled = anim_enabled, speed = aspd(1.6), bezier = "almostLinear" })
hl.animation({ leaf = "fadeOut",          enabled = anim_enabled, speed = aspd(1.4), bezier = "almostLinear" })
hl.animation({ leaf = "fade",             enabled = anim_enabled, speed = aspd(2.4), bezier = "quick" })
hl.animation({ leaf = "layers",           enabled = anim_enabled, speed = aspd(2.8), bezier = "easeOutExpo" })
hl.animation({ leaf = "layersIn",         enabled = anim_enabled, speed = aspd(2.6), spring = "snappySpring", style = "popin 94%" })
hl.animation({ leaf = "layersOut",        enabled = anim_enabled, speed = aspd(1.6), bezier = "easeOutExpo",  style = "fade" })
hl.animation({ leaf = "workspaces",       enabled = anim_enabled, speed = aspd(2.6), spring = "snappySpring", style = "slide" })
hl.animation({ leaf = "specialWorkspace", enabled = anim_enabled, speed = aspd(2.8), spring = "fluidSpring",  style = "slidevert" })
hl.animation({ leaf = "zoomFactor",       enabled = anim_enabled, speed = aspd(5.0), bezier = "quick" })
