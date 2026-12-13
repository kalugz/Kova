-- Reguły okien i warstw (blur dla Quickshell Liquid Glass)

-- Ignoruj wymuszoną maksymalizację od apek
hl.window_rule({
    name           = "suppress-maximize-events",
    match          = { class = ".*" },
    suppress_event = "maximize",
})

-- Naprawa przeciągania w XWayland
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

-- Firefox: pełna nieprzezroczystość stron i wideo (dla idealnej czytelności)
hl.window_rule({
    name    = "firefox-opaque",
    match   = { class = "^(firefox|org\\.mozilla\\.firefox)$" },
    opacity = "1.0 override 0.96 override",
})

-- Firefox Picture-in-Picture: pływające i przypięte
hl.window_rule({
    name  = "firefox-pip",
    match = { title = "^Picture-in-Picture$" },
    float = true,
    pin   = true,
})

-- Satty (edytor screenshotów) jako pływające okno
hl.window_rule({
    name   = "satty-float",
    match  = { class = "^com\\.gabm\\.satty$" },
    float  = true,
    center = true,
})

-- Liquid Glass / Frosted blur na wszystkich panelach Quickshella
hl.layer_rule({
    name         = "quickshell-liquid-glass",
    match        = { namespace = "^quickshell-glass.*$" },
    blur         = true,
    blur_popups  = true,
    ignore_alpha = 0.05,
})

-- Górny pasek ma zarezerwowaną przestrzeń: xray = true gwarantuje, że refrakcja na pasku
-- bierze wyłącznie tapetę i nigdy nie „zaciąga” sąsiednich okien spod spodu!
hl.layer_rule({
    name  = "quickshell-bar-xray",
    match = { namespace = "^quickshell-glass-bar$" },
    xray  = true,
})

-- Wyłącz domyślną animację warstw Hyprlanda dla paneli z własną fizyką sprężyn QML
hl.layer_rule({
    name    = "quickshell-custom-morph-no-anim",
    match   = { namespace = "^quickshell-glass-(media|control-center|osd|notifications|power|cheatsheet|wallpapers|dock|about)$" },
    no_anim = true,
})

-- Subtelne przyciemnienie całego ekranu za Power Menu, Ściągawką, Karuzelą tapet i About
hl.layer_rule({
    name       = "quickshell-power-dim",
    match      = { namespace = "^quickshell-glass-(power|cheatsheet|wallpapers|about)$" },
    dim_around = true,
})
