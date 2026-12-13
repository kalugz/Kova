-- Wygląd: Material You (Matugen) + natywny Liquid Glass (Hyprland 0.57 Acrylic Blur)
-- Gdy Liquid Glass jest wyłączony (state.json / SUPER+F2), wchodzi klasyczny Kawase Blur + transparency.

local colors = require("colors")

local function is_liquid_glass_enabled()
    local home = os.getenv("HOME") or ""
    local f = io.open(home .. "/.config/quickshell/state.json", "r")
    if not f then return true end
    local content = f:read("*a")
    f:close()
    return not content:match('"liquidGlass"%s*:%s*false')
end

local liquid_glass = is_liquid_glass_enabled()

hl.config({
    general = {
        gaps_in     = 6,
        gaps_out    = 12,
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
        -- Squircle-like zaokrąglenia (Material 3 Expressive / Liquid Glass)
        rounding       = 18,
        rounding_power = 2.6,

        active_opacity   = 0.94,
        inactive_opacity = 0.88,

        shadow = {
            enabled      = true,
            range        = 20,
            render_power = 3,
            color        = colors.shadow,
        },

        blur = {
            enabled            = true,
            -- Liquid Glass wymaga ostrzejszego tła (mniejszy blur), żeby było widać refrakcję soczewki;
            -- przy klasycznym blur (variant = 0) wchodzi miękki, głęboki frosted Kawase blur.
            size               = liquid_glass and 4 or 6,
            passes             = liquid_glass and 2 or 3,
            vibrancy           = liquid_glass and 0.25 or 0.35,
            vibrancy_darkness  = 0.15,
            contrast           = 1.06,
            brightness         = 1.0,
            noise              = 0.01,
            new_optimizations  = true,
            popups             = true,
            popups_ignorealpha = 0.1,

            -- 8 = acrylic (Liquid Glass z refrakcją), 0 = kawase (klasyczny blur)
            variant = liquid_glass and 8 or 0,
            acrylic = {
                refraction = 12,
                bulb       = 26,
                clarity    = 0.88,
                aberration = 0.03,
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

    layers = {
        allow_new_top_layers_over_existing_fullscreen = true,
    },

    animations = {
        enabled = true,
    },
})

-- Krzywe i sprężyny (płynna fizyka Material 3 Expressive)
hl.curve("easeOutQuint",   { type = "bezier", points = { { 0.23, 1 },    { 0.32, 1 }    } })
hl.curve("easeInOutCubic", { type = "bezier", points = { { 0.65, 0.05 }, { 0.36, 1 }    } })
hl.curve("linear",         { type = "bezier", points = { { 0, 0 },       { 1, 1 }       } })
hl.curve("almostLinear",   { type = "bezier", points = { { 0.5, 0.5 },   { 0.75, 1 }    } })
hl.curve("quick",          { type = "bezier", points = { { 0.15, 0 },    { 0.1, 1 }     } })
hl.curve("fluidSpring",    { type = "spring", mass = 1, stiffness = 240, damping = 24 })

hl.animation({ leaf = "global",        enabled = true, speed = 10,   bezier = "default" })
hl.animation({ leaf = "border",        enabled = true, speed = 5.4,  bezier = "easeOutQuint" })
hl.animation({ leaf = "windows",       enabled = true, speed = 4.8,  spring = "fluidSpring" })
hl.animation({ leaf = "windowsIn",     enabled = true, speed = 4.2,  spring = "fluidSpring", style = "popin 88%" })
hl.animation({ leaf = "windowsOut",    enabled = true, speed = 1.8,  bezier = "easeOutQuint", style = "popin 88%" })
hl.animation({ leaf = "fadeIn",        enabled = true, speed = 1.8,  bezier = "almostLinear" })
hl.animation({ leaf = "fadeOut",       enabled = true, speed = 1.5,  bezier = "almostLinear" })
hl.animation({ leaf = "fade",          enabled = true, speed = 3.0,  bezier = "quick" })
hl.animation({ leaf = "layers",        enabled = true, speed = 3.8,  bezier = "easeOutQuint" })
hl.animation({ leaf = "layersIn",      enabled = true, speed = 3.6,  spring = "fluidSpring", style = "popin 92%" })
hl.animation({ leaf = "layersOut",     enabled = true, speed = 2.0,  bezier = "easeOutQuint", style = "fade" })
hl.animation({ leaf = "workspaces",    enabled = true, speed = 3.2,  spring = "fluidSpring", style = "slide" })
hl.animation({ leaf = "zoomFactor",    enabled = true, speed = 7,    bezier = "quick" })
