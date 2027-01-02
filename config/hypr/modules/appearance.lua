-- Kova Appearance: Material You (Matugen v4) + Pure Kawase Frosted or Solid Matte
-- Reads persisted appearance settings directly from ~/.config/quickshell/state.json.

local colors = require("colors")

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

local function get_num(key, default)
    local val = state:match('"' .. key .. '"%s*:%s*([%d%.%-]+)')
    return tonumber(val) or default
end

local function get_str(key, default)
    local val = state:match('"' .. key .. '"%s*:%s*"([^"]+)"')
    return val or default
end

local function get_bool(key, default)
    local val = state:match('"' .. key .. '"%s*:%s*(%a+)')
    if val == "true" then return true end
    if val == "false" then return false end
    return default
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
local border_size    = math.max(0, math.min(6, math.floor(get_num("borderSize", 2) + 0.5)))
local border_angle   = math.max(0, math.min(360, math.floor(get_num("borderAngle", 45) + 0.5)))
local shadow_enabled = get_bool("shadowEnabled", true)
local shadow_range   = math.max(0, math.min(40, math.floor(get_num("shadowRange", 18) + 0.5)))
local win_layout     = get_str("windowLayout", "dwindle")
if win_layout ~= "master" then win_layout = "dwindle" end
local active_opacity = get_num("activeOpacity", 0.94)
local inactive_op    = math.max(0.65, active_opacity - 0.06)
local screen_shader_id = get_str("screenShader", "off")
local active_shader_path = ""
if screen_shader_id ~= "off" and screen_shader_id ~= "" then
    local cand = (os.getenv("HOME") or "") .. "/.cache/kova/active-shader.glsl"
    local sf = io.open(cand, "r")
    if sf then
        sf:close()
        active_shader_path = cand
    end
end

-- Kova Motion & Animations Studio: "instant" | "snappy" | "smooth" | "bouncy" | "minimal"
local anim_speed     = get_str("animSpeed", "snappy")
local anim_enabled   = (anim_speed ~= "instant")
local anim_scale     = math.max(0.40, math.min(1.80, get_num("animDurationScale", 1.0)))
local is_smooth      = (anim_speed == "smooth" or anim_speed == "relaxed")
local is_bouncy      = (anim_speed == "bouncy")
local is_minimal     = (anim_speed == "minimal")
local base_mult      = is_smooth and 0.92 or (is_bouncy and 0.86 or (is_minimal and 0.72 or 0.62))
local anim_mult      = base_mult * anim_scale
local def_stiff      = is_smooth and 300 or (is_bouncy and 390 or (is_minimal and 360 or 420))
local def_damp       = is_smooth and 26  or (is_bouncy and 20  or (is_minimal and 36  or 31))
local spring_stiff   = math.max(200, math.min(550, math.floor(get_num("springStiffness", def_stiff) + 0.5)))
local spring_damp    = math.max(16,  math.min(42,  math.floor(get_num("springDamping",   def_damp)  + 0.5)))
local win_style_key  = get_str("animWindowStyle",    is_minimal and "fade" or "popin")
local ws_style_key   = get_str("animWorkspaceStyle", "slide")
local lyr_style_key  = get_str("animLayerStyle",     is_minimal and "fade" or "popin")
local anim_win_on    = anim_enabled and get_bool("animWindowsEnabled",    true)
local anim_ws_on     = anim_enabled and get_bool("animWorkspacesEnabled", true)
local anim_lyr_on    = anim_enabled and get_bool("animLayersEnabled",     true)
local anim_brd_on    = anim_enabled and get_bool("animBorderEnabled",     true)
local function aspd(v) return math.max(0.6, math.floor(v * anim_mult * 10 + 0.5) / 10) end

local win_in_style  = (win_style_key == "slide" and "slide") or (win_style_key == "gnomed" and "gnomed") or (win_style_key == "fade" and "popin 98%") or "popin 88%"
local win_out_style = (win_style_key == "slide" and "slide") or (win_style_key == "gnomed" and "gnomed") or (win_style_key == "fade" and "popin 98%") or "popin 90%"
local ws_style      = (ws_style_key == "slidevert" and "slidevert") or (ws_style_key == "slidefade" and "slidefade 18%") or (ws_style_key == "fade" and "fade") or "slide"
local lyr_in_style  = (lyr_style_key == "slide" and "slide") or (lyr_style_key == "fade" and "fade") or "popin 94%"

hl.config({
    general = {
        gaps_in     = gaps_in,
        gaps_out    = gaps_out,
        border_size = border_size,

        col = {
            active_border   = { colors = { colors.primary, colors.tertiary }, angle = border_angle },
            inactive_border = colors.outline_variant,
        },

        resize_on_border = true,
        allow_tearing    = false,
        layout           = win_layout,
    },

    decoration = {
        rounding       = rounding,
        rounding_power = 2.6,
        screen_shader  = active_shader_path,

        active_opacity   = is_solid and 1.0 or active_opacity,
        inactive_opacity = is_solid and 1.0 or inactive_op,

        shadow = {
            enabled      = shadow_enabled,
            range        = shadow_range,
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

-- Kova Motion curves & physics springs: prefer standalone user_animations.lua generated by Kova Studio
if not pcall(require, "modules.user_animations") then
    hl.curve("easeOutQuint",   { type = "bezier", points = { { 0.22, 1 },    { 0.36, 1 }    } })
    hl.curve("easeOutExpo",    { type = "bezier", points = { { 0.16, 1 },    { 0.30, 1 }    } })
    hl.curve("m3Expressive",   { type = "bezier", points = { { 0.34, 1.32 }, { 0.64, 1.0 }  } })
    hl.curve("almostLinear",   { type = "bezier", points = { { 0.5, 0.5 },   { 0.75, 1 }    } })
    hl.curve("quick",          { type = "bezier", points = { { 0.15, 0 },    { 0.1, 1 }     } })
    hl.curve("fluidSpring",    { type = "spring", mass = 1, stiffness = spring_stiff,      damping = spring_damp })
    hl.curve("snappySpring",   { type = "spring", mass = 1, stiffness = spring_stiff + 50, damping = math.max(14, spring_damp + (is_bouncy and -2 or 2)) })

    hl.animation({ leaf = "global",           enabled = anim_enabled, speed = aspd(9.0), bezier = is_bouncy and "m3Expressive" or "easeOutQuint" })
    hl.animation({ leaf = "border",           enabled = anim_brd_on,  speed = aspd(4.2), bezier = "easeOutQuint" })
    hl.animation({ leaf = "windows",          enabled = anim_win_on,  speed = aspd(4.0), spring = is_minimal and nil or "fluidSpring",  bezier = is_minimal and "easeOutQuint" or nil })
    hl.animation({ leaf = "windowsIn",        enabled = anim_win_on,  speed = aspd(3.4), spring = is_minimal and nil or "snappySpring", bezier = is_minimal and "easeOutExpo" or nil, style = win_in_style })
    hl.animation({ leaf = "windowsOut",       enabled = anim_win_on,  speed = aspd(1.9), bezier = "easeOutExpo",  style = win_out_style })
    hl.animation({ leaf = "windowsMove",      enabled = anim_win_on,  speed = aspd(3.6), spring = is_minimal and nil or "fluidSpring",  bezier = is_minimal and "easeOutQuint" or nil })
    hl.animation({ leaf = "fadeIn",           enabled = anim_enabled, speed = aspd(1.6), bezier = "almostLinear" })
    hl.animation({ leaf = "fadeOut",          enabled = anim_enabled, speed = aspd(1.4), bezier = "almostLinear" })
    hl.animation({ leaf = "fade",             enabled = anim_enabled, speed = aspd(2.4), bezier = "quick" })
    hl.animation({ leaf = "layers",           enabled = anim_lyr_on,  speed = aspd(2.8), bezier = "easeOutExpo" })
    hl.animation({ leaf = "layersIn",         enabled = anim_lyr_on,  speed = aspd(2.6), spring = is_minimal and nil or "snappySpring", bezier = is_minimal and "easeOutExpo" or nil, style = lyr_in_style })
    hl.animation({ leaf = "layersOut",        enabled = anim_lyr_on,  speed = aspd(1.6), bezier = "easeOutExpo",  style = "fade" })
    hl.animation({ leaf = "workspaces",       enabled = anim_ws_on,   speed = aspd(2.6), spring = is_minimal and nil or "snappySpring", bezier = is_minimal and "easeOutQuint" or nil, style = ws_style })
    hl.animation({ leaf = "specialWorkspace", enabled = anim_ws_on,   speed = aspd(2.8), spring = "fluidSpring",  style = "slidevert" })
    hl.animation({ leaf = "zoomFactor",       enabled = anim_enabled, speed = aspd(5.0), bezier = "quick" })
end
