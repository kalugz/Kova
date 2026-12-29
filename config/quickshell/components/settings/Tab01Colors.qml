import QtQuick
import QtQuick.Layouts
import QtQuick.Effects
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import "../../services"
import ".."

ColumnLayout {
    required property var win
    width: parent ? parent.width : 0
    spacing: Theme.gapMd

    // Card 1: Matugen v4 & Color Themes (Dark/Light + Presets + Scheme + Live Swatches)
    SettingsCard {
        title: I18n.t("setCardPresets")
        icon: "󰏘"
        accentColor: Theme.tertiary

        SegmentedControl {
            model: [
                { id: "dark",  icon: "󰖔", label: I18n.t("darkMode") },
                { id: "light", icon: "󰖙", label: I18n.t("lightMode") }
            ]
            currentValue: Theme.isDark ? "dark" : "light"
            onSelected: id => {
                if ((id === "dark" && !Theme.isDark) || (id === "light" && Theme.isDark)) {
                    ShellState.toggleMode();
                }
            }
        }

        GridLayout {
            Layout.fillWidth: true
            columns: 2
            rowSpacing: Theme.gapSm
            columnSpacing: Theme.gapSm

            Repeater {
                model: [
                    { id: "matugen",          name: I18n.t("themeMatugenAuto"), sub: I18n.t("themeMatugenSub"), dots: [Theme.surface, Theme.primary, Theme.secondary, Theme.tertiary] },
                    { id: "catppuccin-mocha", name: "Catppuccin Mocha",         sub: "Dark",  dots: ["#1e1e2e", "#cba6f7", "#b4befe", "#f5c2e7"] },
                    { id: "catppuccin-latte", name: "Catppuccin Latte",         sub: "Light", dots: ["#eff1f5", "#8839ef", "#1e66f5", "#ea76cb"] },
                    { id: "tokyo-night",      name: "Tokyo Night",              sub: "Dark",  dots: ["#1a1b26", "#7aa2f7", "#bb9af7", "#7dcfff"] },
                    { id: "gruvbox-dark",     name: "Gruvbox Dark",             sub: "Dark",  dots: ["#282828", "#fabd2f", "#8ec07c", "#fe8019"] },
                    { id: "nord",             name: "Nord",                     sub: "Dark",  dots: ["#2e3440", "#88c0d0", "#81a1c1", "#b48ead"] },
                    { id: "rose-pine",        name: "Rosé Pine",                sub: "Dark",  dots: ["#191724", "#c4a7e7", "#ebbcba", "#9ccfd8"] },
                    { id: "dracula",          name: "Dracula",                  sub: "Dark",  dots: ["#282a36", "#bd93f9", "#ff79c6", "#8be9fd"] },
                    { id: "everforest",       name: "Everforest Dark",          sub: "Dark",  dots: ["#2d353b", "#a7c080", "#83c092", "#dbbc7f"] },
                    { id: "kanagawa",         name: "Kanagawa Wave",            sub: "Dark",  dots: ["#1f1f28", "#7e9cd8", "#957fb8", "#e6c384"] }
                ]

                Rectangle {
                    id: themeCard
                    required property var modelData
                    readonly property bool active: ShellState.colorPreset === modelData.id
                    Layout.fillWidth: true
                    implicitHeight: Theme.isCompact ? 42 : 48
                    radius: Theme.rMd
                    color: active
                        ? Theme.primaryContainer
                        : (tcMouse.containsMouse ? Theme.tonalHigh : Theme.tonalMid)
                    border.width: 0
                    Behavior on color { ColorAnimation { duration: ShellState.animMs(115) } }

                    RowLayout {
                        anchors.fill: parent
                        anchors.leftMargin: 11
                        anchors.rightMargin: 11
                        spacing: 9

                        Row {
                            spacing: 3
                            Repeater {
                                model: themeCard.modelData.dots
                                Rectangle {
                                    required property var modelData
                                    width: 10
                                    height: 10
                                    radius: 5
                                    color: modelData
                                }
                            }
                        }

                        ColumnLayout {
                            Layout.fillWidth: true
                            spacing: 0
                            Text {
                                text: themeCard.modelData.name
                                font.family: Theme.fontUi
                                font.pixelSize: 12
                                font.weight: themeCard.active ? Font.DemiBold : Font.Medium
                                color: themeCard.active ? Theme.fgPrimaryContainer : Theme.fgSurface
                                elide: Text.ElideRight
                                Layout.fillWidth: true
                            }
                            Text {
                                text: themeCard.modelData.sub
                                font.family: Theme.fontMono
                                font.pixelSize: 9
                                color: themeCard.active ? Theme.fgPrimaryContainer : Theme.fgSurfaceVariant
                                opacity: 0.78
                            }
                        }

                        Text {
                            visible: themeCard.active
                            text: "󰄬"
                            font.family: Theme.fontIcon
                            font.pixelSize: 14
                            color: Theme.fgPrimaryContainer
                        }
                    }

                    MouseArea {
                        id: tcMouse
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: ShellState.setColorPreset(themeCard.modelData.id)
                    }
                }
            }
        }

        Text {
            visible: ShellState.colorPreset !== "matugen"
            text: "󰋼  " + I18n.t("themeStaticHint")
            font.family: Theme.fontUi
            font.pixelSize: 11
            color: Theme.primary
            wrapMode: Text.WordWrap
            Layout.fillWidth: true
        }

        Text { text: I18n.t("paletteTitle"); font.family: Theme.fontUi; font.pixelSize: 11; font.weight: Font.Medium; color: Theme.fgSurfaceVariant }

        SegmentedControl {
            compact: true
            model: [
                { id: "scheme-tonal-spot", label: "Tonal" },
                { id: "scheme-vibrant",    label: "Vibrant" },
                { id: "scheme-expressive", label: "Expressive" },
                { id: "scheme-fidelity",   label: "Fidelity" },
                { id: "scheme-monochrome", label: "Mono" }
            ]
            currentValue: ShellState.colorPreset === "matugen" ? ShellState.scheme : ""
            onSelected: id => ShellState.setScheme(id)
        }

        RowLayout {
            Layout.fillWidth: true
            spacing: 8
            Repeater {
                model: [
                    { name: "Primary",   col: Theme.primary },
                    { name: "Secondary", col: Theme.secondary },
                    { name: "Tertiary",  col: Theme.tertiary },
                    { name: "Container", col: Theme.primaryContainer },
                    { name: "Surface",   col: Theme.surfaceContainerHigh },
                    { name: "Error",     col: Theme.errorColor }
                ]
                ColumnLayout {
                    required property var modelData
                    Layout.fillWidth: true
                    spacing: 4
                    Rectangle {
                        Layout.fillWidth: true
                        implicitHeight: 30
                        radius: Theme.rSm
                        color: parent.modelData.col
                    }
                    Text {
                        Layout.alignment: Qt.AlignHCenter
                        text: parent.modelData.name
                        font.family: Theme.fontMono
                        font.pixelSize: 10
                        color: Theme.fgSurfaceVariant
                    }
                }
            }
        }
    }

    // Card 2: Per-App Theming Toggles (choose which apps Matugen & themes recolor)
    SettingsCard {
        title: I18n.t("setCardAppTheming")
        icon: "󰀻"

        Text {
            Layout.fillWidth: true
            text: I18n.t("setAppThemingSub")
            font.family: Theme.fontUi
            font.pixelSize: 11
            color: Theme.fgSurfaceVariant
            wrapMode: Text.WordWrap
        }

        GridLayout {
            Layout.fillWidth: true
            columns: 2
            rowSpacing: Theme.gapSm
            columnSpacing: Theme.gapSm

            Repeater {
                model: {
                    const det = win.detectedThemeApps || {};
                    const all = [
                        { id: "spicetify", icon: "󰓇", title: "Spicetify (Spotify)", sub: I18n.t("setAppSpicetifySub") },
                        { id: "discord",   icon: "󰙯", title: "Discord / Vesktop",   sub: I18n.t("setAppDiscordSub") },
                        { id: "vscode",    icon: "󰨞", title: "VS Code / VSCodium",  sub: I18n.t("setAppVscodeSub") },
                        { id: "zed",       icon: "󰨞", title: "Zed Editor",          sub: I18n.t("setAppZedSub") },
                        { id: "obsidian",  icon: "󰠮", title: "Obsidian Vaults",     sub: I18n.t("setAppObsidianSub") },
                        { id: "firefox",   icon: "󰈹", title: "Firefox",             sub: I18n.t("setAppFirefoxSub") },
                        { id: "zen",       icon: "󰈹", title: "Zen Browser",         sub: I18n.t("setAppZenSub") },
                        { id: "kitty",     icon: "󰆍", title: "Kitty",               sub: I18n.t("setAppKittySub") },
                        { id: "ghostty",   icon: "󰆍", title: "Ghostty",             sub: I18n.t("setAppGhosttySub") },
                        { id: "alacritty", icon: "󰆍", title: "Alacritty",           sub: I18n.t("setAppAlacrittySub") },
                        { id: "wezterm",   icon: "󰆍", title: "WezTerm",             sub: I18n.t("setAppWeztermSub") },
                        { id: "foot",      icon: "󰆍", title: "Foot",                sub: I18n.t("setAppFootSub") },
                        { id: "gtk",       icon: "󰉋", title: "GTK 3 & 4",           sub: I18n.t("setAppGtkSub") },
                        { id: "qt6",       icon: "󰍹", title: "Qt6 (qt6ct)",         sub: I18n.t("setAppQtSub") },
                        { id: "nvim",      icon: "󰕷", title: "Neovim",              sub: I18n.t("setAppNvimSub") },
                        { id: "hyprland",  icon: "󰘔", title: "Hyprland & Lock",     sub: I18n.t("setAppHyprSub") },
                        { id: "btop",      icon: "󰻠", title: "btop",                sub: I18n.t("setAppBtopSub") },
                        { id: "cava",      icon: "󰝚", title: "Cava",                sub: I18n.t("setAppCavaSub") }
                    ];
                    // Show detected/installed apps first, uninstalled ones last
                    all.sort((a, b) => ((det[b.id] ? 1 : 0) - (det[a.id] ? 1 : 0)));
                    return all;
                }

                VitrumToggle {
                    id: appThemeTgl
                    required property var modelData
                    readonly property bool installed: !!(win.detectedThemeApps && win.detectedThemeApps[modelData.id])
                    compact: true
                    opacity: installed ? 1.0 : 0.55
                    icon: modelData.icon
                    title: modelData.title
                    subtitle: (installed ? ("● " + I18n.t("setAppDetected")) : I18n.t("setAppNotInstalled")) + " · " + modelData.sub
                    checked: ShellState.isAppThemed(modelData.id) && installed
                    onToggled: if (installed) ShellState.setAppThemed(modelData.id, !ShellState.isAppThemed(modelData.id))
                }
            }
        }

        Rectangle {
            Layout.fillWidth: true
            implicitHeight: 36
            radius: Theme.rMd
            color: reapplyM.containsMouse ? Theme.tonalHover : Theme.tonalMid
            RowLayout {
                anchors.centerIn: parent
                spacing: 8
                Text { text: "󰑐"; font.family: Theme.fontIcon; font.pixelSize: 15; color: Theme.primary }
                Text { text: I18n.t("setReapplyTheme"); font.family: Theme.fontUi; font.pixelSize: 12; font.weight: Font.Medium; color: Theme.fgSurface }
            }
            MouseArea { id: reapplyM; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: ShellState.reapplyActiveTheme() }
        }
    }

    // Card 3: Custom Accent Override + Accent Vibrancy
    SettingsCard {
        title: I18n.t("setCardAccent")
        icon: "󰈊"

        Text { text: I18n.t("setCustomAccent"); font.family: Theme.fontUi; font.pixelSize: 11; font.weight: Font.Medium; color: Theme.fgSurfaceVariant }

        // Swatch Row: Auto + 10 curated accent hues
        RowLayout {
            Layout.fillWidth: true
            spacing: 7

            Rectangle {
                implicitWidth: autoAccTxt.implicitWidth + 18
                implicitHeight: 30
                radius: Theme.rSm
                color: !Theme.hasCustomAccent ? Theme.primary : Theme.tonalMid
                Text {
                    id: autoAccTxt
                    anchors.centerIn: parent
                    text: I18n.t("setAccentAuto")
                    font.family: Theme.fontUi
                    font.pixelSize: 11
                    font.weight: Font.DemiBold
                    color: !Theme.hasCustomAccent ? Theme.fgPrimary : Theme.fgSurface
                }
                MouseArea {
                    anchors.fill: parent
                    cursorShape: Qt.PointingHandCursor
                    onClicked: {
                        ShellState.setSetting("customAccent", "");
                        win.hexDraft = "";
                    }
                }
            }

            Repeater {
                model: ["#6ea8fe", "#9b8afb", "#6ee7b7", "#b9e64c", "#fbbf24", "#fb7185", "#f472b6", "#2dd4bf", "#94a3b8", "#e4e4e7"]

                Rectangle {
                    id: swBtn
                    required property string modelData
                    readonly property bool isSel: String(ShellState.customAccent || "").toLowerCase() === modelData.toLowerCase()
                    Layout.fillWidth: true
                    implicitHeight: 30
                    radius: isSel ? 15 : Theme.rSm
                    color: modelData
                    scale: isSel ? 1.06 : 1.0
                    Behavior on radius { NumberAnimation { duration: ShellState.animMs(130) } }
                    Behavior on scale { NumberAnimation { duration: ShellState.animMs(130) } }

                    Text {
                        visible: swBtn.isSel
                        anchors.centerIn: parent
                        text: "󰄬"
                        font.family: Theme.fontIcon
                        font.pixelSize: 13
                        color: Theme.contrastInk(Qt.color(swBtn.modelData))
                    }

                    MouseArea {
                        anchors.fill: parent
                        cursorShape: Qt.PointingHandCursor
                        onClicked: {
                            ShellState.setSetting("customAccent", swBtn.modelData);
                            win.hexDraft = swBtn.modelData;
                        }
                    }
                }
            }
        }

        // Custom HEX Input + Apply
        RowLayout {
            Layout.fillWidth: true
            spacing: 8

            Rectangle {
                Layout.fillWidth: true
                implicitHeight: 34
                radius: Theme.rSm
                color: Theme.tonalMid
                border.width: hexInput.activeFocus ? 1 : 0
                border.color: Theme.primary

                RowLayout {
                    anchors.fill: parent
                    anchors.leftMargin: 10
                    anchors.rightMargin: 10
                    spacing: 8

                    Rectangle {
                        width: 14
                        height: 14
                        radius: 4
                        color: /^#[0-9a-fA-F]{6}$/.test(hexInput.text.trim()) ? hexInput.text.trim() : Theme.primary
                    }

                    TextInput {
                        id: hexInput
                        Layout.fillWidth: true
                        text: win.hexDraft
                        font.family: Theme.fontMono
                        font.pixelSize: 12
                        color: Theme.fgSurface
                        clip: true
                        selectByMouse: true
                        onTextChanged: win.hexDraft = text
                        Keys.onReturnPressed: {
                            const clean = text.trim();
                            if (/^#[0-9a-fA-F]{6}$/.test(clean)) ShellState.setSetting("customAccent", clean);
                            else if (clean.length === 0) ShellState.setSetting("customAccent", "");
                        }

                        Text {
                            anchors.verticalCenter: parent.verticalCenter
                            text: "#RRGGBB (empty = Matugen / theme accent)"
                            font: parent.font
                            color: Theme.fgSurfaceVariant
                            opacity: 0.62
                            visible: parent.text.length === 0
                        }
                    }
                }
            }

            Rectangle {
                implicitWidth: 82
                implicitHeight: 34
                radius: Theme.rSm
                color: /^#[0-9a-fA-F]{6}$/.test(win.hexDraft.trim()) ? Theme.primary : Theme.tonalMid
                Text {
                    anchors.centerIn: parent
                    text: I18n.t("btnApply")
                    font.family: Theme.fontUi
                    font.pixelSize: 11
                    font.weight: Font.DemiBold
                    color: /^#[0-9a-fA-F]{6}$/.test(win.hexDraft.trim()) ? Theme.fgPrimary : Theme.fgSurfaceVariant
                }
                MouseArea {
                    anchors.fill: parent
                    cursorShape: Qt.PointingHandCursor
                    onClicked: {
                        const clean = win.hexDraft.trim();
                        if (/^#[0-9a-fA-F]{6}$/.test(clean)) ShellState.setSetting("customAccent", clean);
                        else if (clean.length === 0) ShellState.setSetting("customAccent", "");
                    }
                }
            }
        }

        SettingSlider {
            Layout.fillWidth: true
            icon: "󰃠"
            label: I18n.t("setAccentVibrancy")
            from: 0.65; to: 1.35; step: 0.05; isPercent: true
            value: ShellState.accentVibrancy
            onChangedValue: v => ShellState.setSetting("accentVibrancy", v)
        }
    }

    // Card 3: Wallpapers & Automation
    SettingsCard {
        title: I18n.t("setCardWallpaper")
        icon: "󰸉"

        Rectangle {
            Layout.fillWidth: true
            implicitHeight: 42
            radius: Theme.rMd
            color: wpBtnMouse.containsMouse ? Qt.lighter(Theme.primary, Theme.isDark ? 1.07 : 0.94) : Theme.primary
            RowLayout {
                anchors.centerIn: parent
                spacing: 8
                Text { text: "󰸉"; font.family: Theme.fontIcon; font.pixelSize: 16; color: Theme.fgPrimary }
                Text { text: I18n.t("wallpapers") + " (3D Carousel & Wallhaven)"; font.family: Theme.fontUi; font.pixelSize: 13; font.weight: Font.DemiBold; color: Theme.fgPrimary }
            }
            MouseArea { id: wpBtnMouse; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: ShellState.toggleWallpaperPicker() }
        }

        // awww / swww Animated Wallpaper Transition Studio
        ColumnLayout {
            Layout.fillWidth: true
            spacing: 8

            Text {
                text: I18n.t("setWallTransLbl")
                font.family: Theme.fontUi
                font.pixelSize: 11
                font.weight: Font.Medium
                color: Theme.fgSurfaceVariant
            }

            Flow {
                Layout.fillWidth: true
                spacing: 6

                Repeater {
                    model: [
                        { id: "grow",   icon: "󰐅", label: I18n.t("wallTransGrow") },
                        { id: "wave",   icon: "󰀬", label: I18n.t("wallTransWave") },
                        { id: "wipe",   icon: "󰁔", label: I18n.t("wallTransWipe") },
                        { id: "outer",  icon: "󰝤", label: I18n.t("wallTransOuter") },
                        { id: "fade",   icon: "󰂵", label: I18n.t("wallTransFade") },
                        { id: "random", icon: "󰒟", label: I18n.t("wallTransRandom") },
                        { id: "none",   icon: "󱐋", label: I18n.t("wallTransNone") }
                    ]

                    Rectangle {
                        id: wtChip
                        required property var modelData
                        readonly property bool isCur: ShellState.wallpaperTransition === modelData.id
                        implicitWidth: wtRow.implicitWidth + 18
                        implicitHeight: 30
                        radius: Theme.rPill
                        color: isCur ? Theme.primary : (wtM.containsMouse ? Theme.tonalHigh : Theme.tonalMid)
                        Behavior on color { ColorAnimation { duration: 110 } }

                        RowLayout {
                            id: wtRow
                            anchors.centerIn: parent
                            spacing: 5
                            Text {
                                text: wtChip.modelData.icon
                                font.family: Theme.fontIcon
                                font.pixelSize: 13
                                color: wtChip.isCur ? Theme.contrastInk(Theme.primary) : Theme.primary
                            }
                            Text {
                                text: wtChip.modelData.label
                                font.family: Theme.fontUi
                                font.pixelSize: 11
                                font.weight: wtChip.isCur ? Font.Bold : Font.Medium
                                color: wtChip.isCur ? Theme.contrastInk(Theme.primary) : Theme.fgSurface
                            }
                        }

                        MouseArea {
                            id: wtM
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onClicked: ShellState.setSetting("wallpaperTransition", wtChip.modelData.id)
                        }
                    }
                }
            }

            Rectangle {
                visible: ShellState.wallpaperTransition !== "none"
                Layout.fillWidth: true
                implicitHeight: wtTuneCol.implicitHeight + 20
                radius: Theme.rMd
                color: Theme.tonalLow

                ColumnLayout {
                    id: wtTuneCol
                    anchors.left: parent.left
                    anchors.right: parent.right
                    anchors.top: parent.top
                    anchors.margins: 10
                    spacing: 8

                    SettingSlider {
                        Layout.fillWidth: true
                        icon: "󰥔"
                        label: I18n.t("setWallTransDur")
                        from: 0.25; to: 2.50; step: 0.05; suffix: " s"
                        value: ShellState.wallpaperTransitionDuration
                        onChangedValue: v => ShellState.setSetting("wallpaperTransitionDuration", Math.round(v * 100) / 100)
                    }

                    ColumnLayout {
                        Layout.fillWidth: true
                        spacing: 4
                        Text { text: I18n.t("setWallTransFps"); font.family: Theme.fontUi; font.pixelSize: 11; font.weight: Font.Medium; color: Theme.fgSurfaceVariant }
                        SegmentedControl {
                            compact: true
                            model: [
                                { id: 30,  label: "30" },
                                { id: 60,  label: "60" },
                                { id: 120, label: "120" },
                                { id: 144, label: "144" },
                                { id: 240, label: "240 Hz" }
                            ]
                            currentValue: ShellState.wallpaperTransitionFps
                            onSelected: id => ShellState.setSetting("wallpaperTransitionFps", id)
                        }
                    }

                    ColumnLayout {
                        visible: ShellState.wallpaperTransition === "grow" || ShellState.wallpaperTransition === "outer"
                        Layout.fillWidth: true
                        spacing: 4
                        Text { text: I18n.t("setWallTransPos"); font.family: Theme.fontUi; font.pixelSize: 11; font.weight: Font.Medium; color: Theme.fgSurfaceVariant }
                        SegmentedControl {
                            compact: true
                            model: [
                                { id: "cursor",       icon: "󰇀", label: I18n.t("setWallTransPosCursor") },
                                { id: "center",       icon: "󰘖", label: I18n.t("setWallTransPosCenter") },
                                { id: "top-left",     label: "↖" },
                                { id: "top-right",    label: "↗" },
                                { id: "bottom-left",  label: "↙" },
                                { id: "bottom-right", label: "↘" }
                            ]
                            currentValue: ShellState.wallpaperTransitionPos
                            onSelected: id => ShellState.setSetting("wallpaperTransitionPos", id)
                        }
                    }

                    SettingSlider {
                        visible: ShellState.wallpaperTransition === "wipe" || ShellState.wallpaperTransition === "wave"
                        Layout.fillWidth: true
                        icon: "󰀬"
                        label: I18n.t("setWallTransAngle")
                        from: 0; to: 330; step: 15; suffix: "°"
                        value: ShellState.wallpaperTransitionAngle
                        onChangedValue: v => ShellState.setSetting("wallpaperTransitionAngle", Math.round(v))
                    }
                }
            }
        }

        VitrumToggle {
            icon: "󰐊"
            title: I18n.t("setSlideshow")
            checked: ShellState.slideshowEnabled
            onToggled: ShellState.setSetting("slideshowEnabled", !ShellState.slideshowEnabled)
        }

        RowLayout {
            visible: ShellState.slideshowEnabled
            Layout.fillWidth: true
            spacing: 8

            SegmentedControl {
                compact: true
                model: [
                    { id: 15,  label: "15m" },
                    { id: 30,  label: "30m" },
                    { id: 60,  label: "60m" },
                    { id: 120, label: "2h" }
                ]
                currentValue: ShellState.slideshowMinutes
                onSelected: id => ShellState.setSetting("slideshowMinutes", id)
            }

            Rectangle {
                implicitWidth: nextWBtn.implicitWidth + 20
                implicitHeight: 34
                radius: Theme.rSm
                color: Theme.tonalMid
                Text { id: nextWBtn; anchors.centerIn: parent; text: "󰑐 " + I18n.t("setSlideshowNext"); font.family: Theme.fontUi; font.pixelSize: 11; color: Theme.primary }
                MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: ShellState.nextRandomWallpaper() }
            }
        }

        VitrumToggle {
            icon: "󰖔"
            accentColor: Theme.tertiary
            title: I18n.t("setAutoDayNight")
            checked: ShellState.autoThemeSchedule
            onToggled: {
                ShellState.setSetting("autoThemeSchedule", !ShellState.autoThemeSchedule);
                ShellState.checkDayNightSchedule();
            }
        }
    }
}
