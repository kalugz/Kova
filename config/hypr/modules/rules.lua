-- Kova Window and layer rules (Frosted Kawase blur, seamless xray docking & snappy springs)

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

-- Keep Firefox pages and videos sharp and opaque (Arch, Gentoo firefox-bin & Debian firefox-esr)
hl.window_rule({
    name    = "firefox-opaque",
    match   = { class = "^(firefox|firefox-bin|firefox-esr|org\\.mozilla\\.firefox)$" },
    opacity = "1.0 override 0.96 override",
})

-- Keep Spotify sharp and skip constant 60fps Kawase blur on animated playback views
hl.window_rule({
    name    = "spotify-opaque",
    match   = { class = "^([Ss]potify|com\\.spotify\\.Client)$" },
    opacity = "1.0 override 1.0 override",
    no_blur = true,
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

-- Float, size & center Kova Named Drop-Down Quake Scratchpads (SUPER + ~ / SHIFT+B / SHIFT+M)
hl.window_rule({
    name   = "kova-scratchpads",
    match  = { class = "^kova-scratch-.*$" },
    float  = true,
    center = true,
    size   = "76% 70%",
})

-- Enable true live Frosted Kawase blur on all Kova Quickshell surfaces (blurs real windows underneath)
hl.layer_rule({
    name         = "quickshell-liquid-glass",
    match        = { namespace = "^quickshell-glass.*$" },
    blur         = true,
    blur_popups  = true,
    ignore_alpha = 0.30,
})

-- Never run full-screen 1920x1080 Kawase blur on the bottom desktop layer (keeps Depth Clock & idle GPU at ~0%)
hl.layer_rule({
    name  = "quickshell-desktop-no-blur",
    match = { namespace = "^quickshell-glass-desktop$" },
    blur  = false,
})

-- Disable Hyprland layer animations on surfaces driven by custom 240Hz QML springs
hl.layer_rule({
    name    = "quickshell-custom-morph-no-anim",
    match   = { namespace = "^(quickshell-glass-(bar|drawer|launcher|media|control-center|audio-popup|osd|notifications|power|cheatsheet|wallpapers|dock|about|settings|disks|desktop|overview|capture|capture-preview|capture-pin|notes|welcome|alttab|sysmon|desktop-menu|prism-wheel|loupe|dashboard|gamebar|clipboard|ambient)|quickshell-desktop-catcher)$" },
    no_anim = true,
})

-- Subtle background dimming behind modal Kova overlays
hl.layer_rule({
    name       = "quickshell-power-dim",
    match      = { namespace = "^quickshell-glass-(power|cheatsheet|wallpapers|about|settings|disks|overview|notes|welcome|dashboard|clipboard)$" },
    dim_around = true,
})
