-- Window and layer rules (Quickshell Liquid Glass blur & custom animations)

-- Ignore forced maximize requests from apps
hl.window_rule({
    name           = "suppress-maximize-events",
    match          = { class = ".*" },
    suppress_event = "maximize",
})

-- Fix dragging issues in XWayland
hl.window_rule({
    name  = "fix-xwayland-drags",
    match = {
        class      = "^$",
        title      = "^$",
        xwayland   = true,
        float      = true,
        fullscreen = false,
        pin        = false,
    },
    no_focus = true,
})

-- Keep Firefox pages and videos sharp and opaque
hl.window_rule({
    name    = "firefox-opaque",
    match   = { class = "^(firefox|org\\.mozilla\\.firefox)$" },
    opacity = "1.0 override 0.96 override",
})

-- Float and pin Firefox Picture-in-Picture
hl.window_rule({
    name  = "firefox-pip",
    match = { title = "^Picture-in-Picture$" },
    float = true,
    pin   = true,
})

-- Float and center Satty screenshot editor
hl.window_rule({
    name   = "satty-float",
    match  = { class = "^com\\.gabm\\.satty$" },
    float  = true,
    center = true,
})

-- Enable Liquid Glass / Frosted blur on all Quickshell surfaces (ignore_alpha=0.30 keeps soft optical drop shadows crisp)
hl.layer_rule({
    name         = "quickshell-liquid-glass",
    match        = { namespace = "^quickshell-glass.*$" },
    blur         = true,
    blur_popups  = true,
    ignore_alpha = 0.30,
})

-- Top bar uses xray so lens refraction samples only the wallpaper and never adjacent windows
hl.layer_rule({
    name  = "quickshell-bar-xray",
    match = { namespace = "^quickshell-glass-bar$" },
    xray  = true,
})

-- Disable Hyprland layer animations on surfaces driven by custom 240Hz QML springs
hl.layer_rule({
    name    = "quickshell-custom-morph-no-anim",
    match   = { namespace = "^quickshell-glass-(launcher|media|control-center|audio-popup|osd|notifications|power|cheatsheet|wallpapers|dock|about|settings|desktop|overview|capture|notes|welcome|alttab|sysmon|desktop-menu)$" },
    no_anim = true,
})

-- Subtle background dimming behind modal Vitrum overlays
hl.layer_rule({
    name       = "quickshell-power-dim",
    match      = { namespace = "^quickshell-glass-(power|cheatsheet|wallpapers|about|settings|overview|notes|welcome)$" },
    dim_around = true,
})
