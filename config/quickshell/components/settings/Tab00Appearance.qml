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

    // Material 3 Hero Surface Showcase Card
    Rectangle {
        Layout.fillWidth: true
        implicitHeight: Math.max(176, surfHeroRow.implicitHeight + 30)
        radius: 24
        color: Theme.tonalLow

        RowLayout {
            id: surfHeroRow
            anchors.fill: parent
            anchors.margins: 15
            spacing: 18

            StudioDesktopThumb {
                implicitWidth: 266
                implicitHeight: 148
                showDock: true
                thumbRadius: 15
            }

            ColumnLayout {
                Layout.fillWidth: true
                Layout.alignment: Qt.AlignVCenter
                spacing: 6

                Text {
                    text: I18n.t("setHeroYourSurface")
                    font.family: Theme.fontUi
                    font.pixelSize: 11
                    font.weight: Font.Medium
                    color: Theme.fgSurfaceVariant
                }

                Text {
                    text: win.activeSurfaceLabel
                    font.family: Theme.fontUi
                    font.pixelSize: 22
                    font.weight: Font.Bold
                    color: Theme.fgSurface
                }

                Text {
                    text: ShellState.glassMode === "solid"
                        ? "Pure architectural matte · 0% GPU blur"
                        : ("Kawase Frosted · " + Math.round(ShellState.frostedOpacity * 100) + "% opacity · " + ShellState.blurPasses + " passes · " + ShellState.blurSize + "px")
                    font.family: Theme.fontMono
                    font.pixelSize: 10
                    color: Theme.fgSurfaceVariant
                    opacity: 0.85
                }

                SegmentedControl {
                    Layout.topMargin: 4
                    Layout.maximumWidth: 280
                    compact: true
                    model: [
                        { id: "frosted", icon: "󰂵", label: I18n.t("glassSilk") },
                        { id: "solid",   icon: "󰆢", label: I18n.t("glassSolid") }
                    ]
                    currentValue: ShellState.glassMode === "solid" ? "solid" : "frosted"
                    onSelected: id => ShellState.setGlassMode(id)
                }
            }
        }
    }

    // Card 0: One-Click Full Shell Theme Bundles (6 Curated Looks + Instant Revert)
    SettingsCard {
        title: I18n.t("bundleCardTitle")
        subtitle: I18n.t("bundleCardSub")
        icon: "󰏘"
        accentColor: Theme.tertiary

        headerExtra: Rectangle {
            visible: ShellState.hasPreBundleSnapshot
            implicitWidth: bndRevRow.implicitWidth + 16
            implicitHeight: 26
            radius: 13
            color: bndRevM.containsMouse ? Theme.primaryContainer : Theme.tonalMid
            Behavior on color { ColorAnimation { duration: 110 } }

            RowLayout {
                id: bndRevRow
                anchors.centerIn: parent
                spacing: 5
                Text { text: "󰕌"; font.family: Theme.fontIcon; font.pixelSize: 12; color: bndRevM.containsMouse ? Theme.fgPrimaryContainer : Theme.primary }
                Text { text: I18n.t("bundleRevert"); font.family: Theme.fontUi; font.pixelSize: 11; font.weight: Font.Bold; color: bndRevM.containsMouse ? Theme.fgPrimaryContainer : Theme.fgSurface }
            }

            MouseArea {
                id: bndRevM
                anchors.fill: parent
                hoverEnabled: true
                cursorShape: Qt.PointingHandCursor
                onClicked: ShellState.revertThemeBundle()
            }
        }

        GridLayout {
            Layout.fillWidth: true
            columns: 3
            rowSpacing: Theme.gapSm + 2
            columnSpacing: Theme.gapSm + 2

            Repeater {
                model: [
                    { id: "expressive", label: I18n.t("bundleExpressive"), sub: I18n.t("bundleExpressiveSub"), bar: "crown",    alpha: 0.74, solid: false, accent: "#b8c4ff" },
                    { id: "terminal",   label: I18n.t("bundleTerminal"),   sub: I18n.t("bundleTerminalSub"),   bar: "attached", alpha: 1.00, solid: true,  accent: "#7aa2f7" },
                    { id: "frost",      label: I18n.t("bundleFrost"),      sub: I18n.t("bundleFrostSub"),      bar: "floating", alpha: 0.54, solid: false, accent: "#88c0d0" },
                    { id: "neon",       label: I18n.t("bundleNeon"),       sub: I18n.t("bundleNeonSub"),       bar: "island",   alpha: 0.64, solid: false, accent: "#bd93f9" },
                    { id: "minimal",    label: I18n.t("bundleMinimal"),    sub: I18n.t("bundleMinimalSub"),    bar: "pills",    alpha: 0.88, solid: false, accent: "#cba6f7" },
                    { id: "espresso",   label: I18n.t("bundleEspresso"),   sub: I18n.t("bundleEspressoSub"),   bar: "crown",    alpha: 0.82, solid: false, accent: "#d79921" }
                ]

                Rectangle {
                    id: bndCard
                    required property var modelData
                    readonly property bool isCur: ShellState.activeThemeBundle === modelData.id

                    Layout.fillWidth: true
                    implicitHeight: 132
                    radius: 16
                    clip: true
                    color: isCur ? Theme.primaryContainer : (bndM.containsMouse ? Theme.tonalHigh : Theme.tonalMid)
                    border.width: isCur ? 2 : 1
                    border.color: isCur ? Theme.primary : Qt.rgba(Theme.fgSurface.r, Theme.fgSurface.g, Theme.fgSurface.b, 0.10)
                    Behavior on color { ColorAnimation { duration: ShellState.animMs(115) } }

                    ColumnLayout {
                        anchors.fill: parent
                        anchors.margins: 6
                        spacing: 5

                        StudioDesktopThumb {
                            Layout.fillWidth: true
                            Layout.fillHeight: true
                            barStyleOverride: bndCard.modelData.bar
                            barPosOverride: "top"
                            surfaceOpacityOverride: bndCard.modelData.alpha
                            solidOverride: bndCard.modelData.solid
                            showDock: true
                            thumbRadius: 11

                            // Accent color dot badge (shows bundle palette preview)
                            Rectangle {
                                anchors.right: parent.right
                                anchors.bottom: parent.bottom
                                anchors.margins: 6
                                width: 12
                                height: 12
                                radius: 6
                                color: ShellState.bundleKeepWallColors ? Theme.primary : bndCard.modelData.accent
                                border.width: 1.5
                                border.color: Qt.rgba(0, 0, 0, 0.35)
                            }
                        }

                        RowLayout {
                            Layout.fillWidth: true
                            Layout.leftMargin: 4
                            Layout.rightMargin: 4
                            spacing: 6

                            ColumnLayout {
                                Layout.fillWidth: true
                                spacing: 0
                                Text {
                                    text: bndCard.modelData.label
                                    font.family: Theme.fontUi
                                    font.pixelSize: 11
                                    font.weight: bndCard.isCur ? Font.Bold : Font.DemiBold
                                    color: bndCard.isCur ? Theme.fgPrimaryContainer : Theme.fgSurface
                                    elide: Text.ElideRight
                                    Layout.fillWidth: true
                                }
                                Text {
                                    text: bndCard.modelData.sub
                                    font.family: Theme.fontMono
                                    font.pixelSize: 8
                                    color: bndCard.isCur ? Theme.fgPrimaryContainer : Theme.fgSurfaceVariant
                                    opacity: bndCard.isCur ? 0.85 : 0.72
                                    elide: Text.ElideRight
                                    Layout.fillWidth: true
                                }
                            }

                            Rectangle {
                                visible: bndCard.isCur
                                implicitWidth: 18
                                implicitHeight: 18
                                radius: 9
                                color: Theme.primary
                                Text { anchors.centerIn: parent; text: "󰄬"; font.family: Theme.fontIcon; font.pixelSize: 11; color: Theme.contrastInk(Theme.primary) }
                            }
                        }
                    }

                    MouseArea {
                        id: bndM
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: ShellState.applyThemeBundle(bndCard.modelData.id)
                    }
                }
            }
        }

        VitrumToggle {
            compact: true
            icon: "󰸉"
            title: I18n.t("bundleKeepWall")
            checked: ShellState.bundleKeepWallColors
            onToggled: ShellState.setSetting("bundleKeepWallColors", !ShellState.bundleKeepWallColors)
        }
    }

    // Card 1: Visual Wallpaper Surface Material Presets + Full Kawase Tuning
    SettingsCard {
        title: I18n.t("setCardSurface")
        subtitle: I18n.t("setSurfaceVisualSub")
        icon: "󰂵"

        // 6 Curated Real-Wallpaper Surface Preview Cards (3x2 grid)
        GridLayout {
            Layout.fillWidth: true
            columns: 3
            rowSpacing: Theme.gapSm + 2
            columnSpacing: Theme.gapSm + 2

            Repeater {
                model: [
                    { id: "airy",   label: I18n.t("presetAiry"),   sub: "54% · 2p",  alpha: 0.54, solid: false },
                    { id: "silk",   label: I18n.t("presetSilk"),   sub: "74% · 3p",  alpha: 0.74, solid: false },
                    { id: "velvet", label: I18n.t("presetVelvet"), sub: "82% · 4p",  alpha: 0.82, solid: false },
                    { id: "smoked", label: I18n.t("presetSmoked"), sub: "88% · 3p",  alpha: 0.88, solid: false },
                    { id: "vivid",  label: I18n.t("presetVivid"),  sub: "64% · 4p",  alpha: 0.64, solid: false },
                    { id: "solid",  label: I18n.t("presetSolid"),  sub: "0% GPU",    alpha: 1.00, solid: true  }
                ]

                Rectangle {
                    id: blurPreCard
                    required property var modelData
                    readonly property bool isCur:
                        (modelData.id === "solid" && ShellState.glassMode === "solid") ||
                        (ShellState.glassMode !== "solid" && ShellState.blurPreset === modelData.id)

                    Layout.fillWidth: true
                    implicitHeight: 118
                    radius: 16
                    clip: true
                    color: isCur ? Theme.primaryContainer : (bpMouse.containsMouse ? Theme.tonalHigh : Theme.tonalMid)
                    border.width: isCur ? 2 : 1
                    border.color: isCur ? Theme.primary : Qt.rgba(Theme.fgSurface.r, Theme.fgSurface.g, Theme.fgSurface.b, 0.10)
                    Behavior on color { ColorAnimation { duration: ShellState.animMs(115) } }

                    ColumnLayout {
                        anchors.fill: parent
                        anchors.margins: 6
                        spacing: 5

                        StudioDesktopThumb {
                            Layout.fillWidth: true
                            Layout.fillHeight: true
                            surfaceOpacityOverride: blurPreCard.modelData.alpha
                            solidOverride: blurPreCard.modelData.solid
                            thumbRadius: 11
                        }

                        RowLayout {
                            Layout.fillWidth: true
                            Layout.leftMargin: 4
                            Layout.rightMargin: 4
                            spacing: 6

                            Text {
                                text: blurPreCard.modelData.label
                                font.family: Theme.fontUi
                                font.pixelSize: 11
                                font.weight: blurPreCard.isCur ? Font.Bold : Font.Medium
                                color: blurPreCard.isCur ? Theme.fgPrimaryContainer : Theme.fgSurface
                                elide: Text.ElideRight
                                Layout.fillWidth: true
                            }

                            Text {
                                visible: !blurPreCard.isCur
                                text: blurPreCard.modelData.sub
                                font.family: Theme.fontMono
                                font.pixelSize: 9
                                color: Theme.fgSurfaceVariant
                                opacity: 0.78
                            }

                            Rectangle {
                                visible: blurPreCard.isCur
                                implicitWidth: 18
                                implicitHeight: 18
                                radius: 9
                                color: Theme.primary
                                Text { anchors.centerIn: parent; text: "󰄬"; font.family: Theme.fontIcon; font.pixelSize: 11; color: Theme.contrastInk(Theme.primary) }
                            }
                        }
                    }

                    MouseArea {
                        id: bpMouse
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: ShellState.applyGlassPreset(blurPreCard.modelData.id)
                    }
                }
            }
        }

        // Full Native Hyprland Kawase Blur & Frosted Surface Controls (hidden in Solid mode)
        ColumnLayout {
            visible: ShellState.glassMode !== "solid"
            Layout.fillWidth: true
            spacing: Theme.gapSm + 2

            SettingSlider {
                Layout.fillWidth: true
                icon: "󰌁"
                label: I18n.t("setFrostedOpacity")
                from: 0.45; to: 0.94; step: 0.02; isPercent: true
                value: ShellState.frostedOpacity
                onChangedValue: v => {
                    ShellState.setSetting("blurPreset", "custom");
                    ShellState.setSetting("frostedOpacity", v);
                }
            }

            SettingSlider {
                Layout.fillWidth: true
                icon: "󰂵"
                label: I18n.t("setBlurSize")
                from: 1; to: 16; step: 1; suffix: " px"
                value: ShellState.blurSize
                onChangedValue: v => ShellState.setAppearanceNumber("blurSize", Math.round(v))
            }

            RowLayout {
                Layout.fillWidth: true
                spacing: 7
                Text {
                    text: "󰌵"
                    font.family: Theme.fontIcon
                    font.pixelSize: 14
                    color: Theme.fgSurfaceVariant
                }
                Text {
                    text: I18n.t("setBlurPasses")
                    font.family: Theme.fontUi
                    font.pixelSize: 12
                    font.weight: Font.Medium
                    color: Theme.fgSurface
                    Layout.fillWidth: true
                }
                SegmentedControl {
                    Layout.fillWidth: false
                    implicitWidth: 215
                    compact: true
                    model: [
                        { id: 1, label: "1" },
                        { id: 2, label: "2" },
                        { id: 3, label: "3" },
                        { id: 4, label: "4" },
                        { id: 5, label: "5" }
                    ]
                    currentValue: ShellState.blurPasses
                    onSelected: id => ShellState.setAppearanceNumber("blurPasses", id)
                }
            }

            GridLayout {
                Layout.fillWidth: true
                columns: 2
                rowSpacing: Theme.gapSm
                columnSpacing: Theme.gapMd

                SettingSlider {
                    Layout.fillWidth: true
                    icon: "󰃠"
                    label: I18n.t("setBlurVibrancy")
                    from: 0.00; to: 0.60; step: 0.02; isPercent: true
                    value: ShellState.blurVibrancy
                    onChangedValue: v => ShellState.setAppearanceNumber("blurVibrancy", v)
                }

                SettingSlider {
                    Layout.fillWidth: true
                    icon: "󰆗"
                    label: I18n.t("setBlurContrast")
                    from: 0.80; to: 1.40; step: 0.02; isPercent: true
                    value: ShellState.blurContrast
                    onChangedValue: v => ShellState.setAppearanceNumber("blurContrast", v)
                }

                SettingSlider {
                    Layout.fillWidth: true
                    icon: "󰖙"
                    label: I18n.t("setBlurBrightness")
                    from: 0.70; to: 1.25; step: 0.02; isPercent: true
                    value: ShellState.blurBrightness
                    onChangedValue: v => ShellState.setAppearanceNumber("blurBrightness", v)
                }

                SettingSlider {
                    Layout.fillWidth: true
                    icon: "󰌁"
                    label: I18n.t("setBlurNoise")
                    from: 0.000; to: 0.060; step: 0.002; isPercent: true
                    value: ShellState.blurNoise
                    onChangedValue: v => ShellState.setAppearanceNumber("blurNoise", v)
                }
            }

            SettingSlider {
                Layout.fillWidth: true
                icon: "󰖲"
                label: I18n.t("setOpacity")
                from: 0.72; to: 1.00; step: 0.02; isPercent: true
                value: ShellState.activeOpacity
                onChangedValue: v => ShellState.setAppearanceNumber("activeOpacity", v)
            }
        }
    }

    // Card 2: Appearance Profile (Density, Corners & Live Font Pickers)
    SettingsCard {
        title: I18n.t("setCardProfile")
        icon: "󰛖"
        accentColor: Theme.tertiary

        RowLayout {
            Layout.fillWidth: true
            spacing: Theme.gapMd

            ColumnLayout {
                Layout.fillWidth: true
                spacing: 5
                Text { text: I18n.t("setDensity"); font.family: Theme.fontUi; font.pixelSize: 11; font.weight: Font.Medium; color: Theme.fgSurfaceVariant }
                SegmentedControl {
                    compact: true
                    model: [
                        { id: "compact",     label: I18n.t("densityCompact") },
                        { id: "comfortable", label: I18n.t("densityComfort") }
                    ]
                    currentValue: ShellState.uiDensity
                    onSelected: id => ShellState.setSetting("uiDensity", id)
                }
            }

            ColumnLayout {
                Layout.fillWidth: true
                spacing: 5
                Text { text: I18n.t("setCorners"); font.family: Theme.fontUi; font.pixelSize: 11; font.weight: Font.Medium; color: Theme.fgSurfaceVariant }
                SegmentedControl {
                    compact: true
                    model: [
                        { id: "sharp", label: I18n.t("cornerSharp") },
                        { id: "soft",  label: I18n.t("cornerSoft") },
                        { id: "pill",  label: I18n.t("cornerPill") }
                    ]
                    currentValue: ShellState.cornerProfile
                    onSelected: id => ShellState.setSetting("cornerProfile", id)
                }
            }
        }

        // Expressive Font Studio (Live Specimen + Detected System Fonts + Custom Family)
        ColumnLayout {
            id: fontStudioBox
            Layout.fillWidth: true
            spacing: 8
            property string missingFontHint: ""

            // Live Typography Specimen Strip
            Rectangle {
                Layout.fillWidth: true
                implicitHeight: specRow.implicitHeight + 16
                radius: Theme.rMd
                color: Theme.tonalLow

                RowLayout {
                    id: specRow
                    anchors.left: parent.left
                    anchors.right: parent.right
                    anchors.verticalCenter: parent.verticalCenter
                    anchors.leftMargin: 12
                    anchors.rightMargin: 10
                    spacing: 12

                    Text {
                        text: "Aa"
                        font.family: Theme.fontUi
                        font.pixelSize: 26
                        font.weight: Font.Bold
                        color: Theme.primary
                    }
                    ColumnLayout {
                        Layout.fillWidth: true
                        spacing: 1
                        Text {
                            text: I18n.t("fontStudioLivePreview")
                            font.family: Theme.fontUi
                            font.pixelSize: 13
                            font.weight: Font.DemiBold
                            color: Theme.fgSurface
                            elide: Text.ElideRight
                            Layout.fillWidth: true
                        }
                        Text {
                            text: ShellState.fontUiFamily + "  •  " + ShellState.fontMonoFamily + "  12:45"
                            font.family: Theme.fontMono
                            font.pixelSize: 10
                            color: Theme.fgSurfaceVariant
                            elide: Text.ElideRight
                            Layout.fillWidth: true
                        }
                    }
                    Rectangle {
                        implicitWidth: 28; implicitHeight: 28; radius: 14
                        color: rfFontM.containsMouse ? Theme.primaryContainer : Theme.tonalMid
                        Text { anchors.centerIn: parent; text: "󰑐"; font.family: Theme.fontIcon; font.pixelSize: 13; color: Theme.primary }
                        MouseArea {
                            id: rfFontM
                            anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor
                            onClicked: win.refreshFonts()
                        }
                    }
                }
            }

            Text { text: I18n.t("setFontUi"); font.family: Theme.fontUi; font.pixelSize: 11; font.weight: Font.Medium; color: Theme.fgSurfaceVariant }

            GridLayout {
                Layout.fillWidth: true
                columns: 4
                columnSpacing: 6
                rowSpacing: 6

                Repeater {
                    model: (win.fontCatalog && Array.isArray(win.fontCatalog.ui) && win.fontCatalog.ui.length > 0)
                        ? win.fontCatalog.ui
                        : [
                            { fam: "Inter",             lbl: "Inter",             tag: "Clean UI",      installed: true,  installHint: "" },
                            { fam: "Inter Display",     lbl: "Inter Display",     tag: "Tight Display", installed: true,  installHint: "" },
                            { fam: "Google Sans",       lbl: "Google Sans",       tag: "Material You",  installed: false, installHint: "Copy GoogleSans .ttf to ~/.local/share/fonts && fc-cache -f" },
                            { fam: "Plus Jakarta Sans", lbl: "Plus Jakarta Sans", tag: "Expressive",    installed: false, installHint: "Copy PlusJakartaSans .ttf to ~/.local/share/fonts && fc-cache -f" }
                          ]

                    Rectangle {
                        id: uiFontChip
                        required property var modelData
                        readonly property bool act: ShellState.fontUiFamily === modelData.fam
                        readonly property bool inst: modelData.installed !== false
                        Layout.fillWidth: true
                        implicitHeight: 48
                        radius: Theme.rSm
                        color: act ? Theme.primaryContainer : (ufMouse.containsMouse ? Theme.tonalHigh : Theme.tonalMid)
                        opacity: inst || act ? 1.0 : 0.66
                        border.width: act ? 1.5 : 0
                        border.color: Theme.primary
                        Behavior on color { ColorAnimation { duration: ShellState.animMs(110) } }

                        ColumnLayout {
                            anchors.fill: parent
                            anchors.leftMargin: 8
                            anchors.rightMargin: 8
                            anchors.topMargin: 6
                            anchors.bottomMargin: 6
                            spacing: 1

                            RowLayout {
                                Layout.fillWidth: true
                                spacing: 4
                                Text {
                                    Layout.fillWidth: true
                                    text: uiFontChip.modelData.lbl
                                    font.family: uiFontChip.inst ? uiFontChip.modelData.fam : Theme.fontUi
                                    font.pixelSize: 11
                                    font.weight: uiFontChip.act ? Font.Bold : Font.DemiBold
                                    color: uiFontChip.act ? Theme.fgPrimaryContainer : Theme.fgSurface
                                    elide: Text.ElideRight
                                }
                                Text {
                                    text: uiFontChip.inst ? "✓" : "○"
                                    font.family: Theme.fontMono
                                    font.pixelSize: 9
                                    font.bold: uiFontChip.inst
                                    color: uiFontChip.act ? Theme.fgPrimaryContainer : (uiFontChip.inst ? Theme.primary : Theme.fgSurfaceVariant)
                                }
                            }
                            Text {
                                Layout.fillWidth: true
                                text: uiFontChip.inst ? ("Aa 123 · " + (uiFontChip.modelData.tag || "")) : (uiFontChip.modelData.tag || "Install")
                                font.family: uiFontChip.inst ? uiFontChip.modelData.fam : Theme.fontUi
                                font.pixelSize: 9
                                color: uiFontChip.act ? Theme.fgPrimaryContainer : Theme.fgSurfaceVariant
                                opacity: 0.85
                                elide: Text.ElideRight
                            }
                        }

                        MouseArea {
                            id: ufMouse
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onClicked: {
                                if (uiFontChip.inst) {
                                    fontStudioBox.missingFontHint = "";
                                    ShellState.setSetting("fontUiFamily", uiFontChip.modelData.fam);
                                } else {
                                    fontStudioBox.missingFontHint = uiFontChip.modelData.lbl + ": " + (uiFontChip.modelData.installHint || "Install font & click Rescan");
                                }
                            }
                        }
                    }
                }
            }

            // Inline install command hint when clicking an uninstalled font
            Rectangle {
                visible: fontStudioBox.missingFontHint.length > 0
                Layout.fillWidth: true
                implicitHeight: 30
                radius: Theme.rSm
                color: Theme.tonalLow
                border.width: 1
                border.color: Qt.rgba(Theme.primary.r, Theme.primary.g, Theme.primary.b, 0.35)

                RowLayout {
                    anchors.fill: parent
                    anchors.leftMargin: 10
                    anchors.rightMargin: 6
                    spacing: 8
                    Text { text: "󰛖"; font.family: Theme.fontIcon; font.pixelSize: 13; color: Theme.primary }
                    Text {
                        Layout.fillWidth: true
                        text: I18n.t("fontMissingHintPrefix") + " — " + fontStudioBox.missingFontHint
                        font.family: Theme.fontMono
                        font.pixelSize: 9
                        color: Theme.fgSurface
                        elide: Text.ElideMiddle
                    }
                    Rectangle {
                        implicitWidth: cpFntLbl.implicitWidth + 12; implicitHeight: 20; radius: 10
                        color: Theme.primaryContainer
                        Text { id: cpFntLbl; anchors.centerIn: parent; text: I18n.t("capPrevCopy"); font.family: Theme.fontUi; font.pixelSize: 9; font.bold: true; color: Theme.fgPrimaryContainer }
                        MouseArea {
                            anchors.fill: parent; cursorShape: Qt.PointingHandCursor
                            onClicked: {
                                const parts = fontStudioBox.missingFontHint.split(": ");
                                Quickshell.execDetached(["wl-copy", "--", parts.length > 1 ? parts.slice(1).join(": ") : fontStudioBox.missingFontHint]);
                                fontStudioBox.missingFontHint = "";
                            }
                        }
                    }
                }
            }

            // Custom UI Font family override (supports ANY installed fontconfig family)
            RowLayout {
                Layout.fillWidth: true
                spacing: 6
                Rectangle {
                    Layout.fillWidth: true
                    implicitHeight: 28
                    radius: Theme.rSm
                    color: Theme.tonalMid
                    TextInput {
                        id: customFontIn
                        anchors.fill: parent; anchors.leftMargin: 10; anchors.rightMargin: 10
                        verticalAlignment: TextInput.AlignVCenter
                        text: ShellState.fontUiFamily
                        font.family: Theme.fontMono; font.pixelSize: 10; color: Theme.fgSurface
                        clip: true
                        Keys.onReturnPressed: {
                            const v = text.trim();
                            if (v.length > 0) ShellState.setSetting("fontUiFamily", v);
                        }
                        Text {
                            anchors.verticalCenter: parent.verticalCenter
                            visible: customFontIn.text.length === 0
                            text: I18n.t("fontCustomPlaceholder")
                            font.family: Theme.fontUi; font.pixelSize: 10; color: Theme.fgSurfaceVariant; opacity: 0.65
                        }
                    }
                }
                Rectangle {
                    implicitWidth: apFntLbl.implicitWidth + 16; implicitHeight: 28; radius: Theme.rSm
                    color: Theme.primaryContainer
                    Text { id: apFntLbl; anchors.centerIn: parent; text: I18n.t("btnApply"); font.family: Theme.fontUi; font.pixelSize: 10; font.weight: Font.Bold; color: Theme.fgPrimaryContainer }
                    MouseArea {
                        anchors.fill: parent; cursorShape: Qt.PointingHandCursor
                        onClicked: {
                            const v = customFontIn.text.trim();
                            if (v.length > 0) ShellState.setSetting("fontUiFamily", v);
                        }
                    }
                }
            }
        }

        // Monospace Font Picker (Auto-detected via fontconfig)
        ColumnLayout {
            Layout.fillWidth: true
            spacing: 6
            Text { text: I18n.t("setFontMono"); font.family: Theme.fontUi; font.pixelSize: 11; font.weight: Font.Medium; color: Theme.fgSurfaceVariant }
            Flow {
                Layout.fillWidth: true
                spacing: 6
                Repeater {
                    model: (win.fontCatalog && Array.isArray(win.fontCatalog.mono) && win.fontCatalog.mono.length > 0)
                        ? win.fontCatalog.mono
                        : [
                            { fam: "JetBrainsMono Nerd Font",   lbl: "JetBrainsMono", installed: true, installHint: "" },
                            { fam: "JetBrainsMonoNL Nerd Font", lbl: "JBMono NL",     installed: true, installHint: "" },
                            { fam: "Adwaita Mono",              lbl: "Adwaita Mono",  installed: true, installHint: "" },
                            { fam: "FreeMono",                  lbl: "FreeMono",      installed: true, installHint: "" }
                          ]
                    Rectangle {
                        id: monoChip
                        required property var modelData
                        readonly property bool act: ShellState.fontMonoFamily === modelData.fam
                        readonly property bool inst: modelData.installed !== false
                        implicitWidth: mfRow.implicitWidth + 18
                        implicitHeight: 30
                        radius: Theme.rSm
                        color: act ? Theme.primaryContainer : (mfMouse.containsMouse ? Theme.tonalHigh : Theme.tonalMid)
                        opacity: inst || act ? 1.0 : 0.62
                        Behavior on color { ColorAnimation { duration: ShellState.animMs(110) } }
                        RowLayout {
                            id: mfRow
                            anchors.centerIn: parent
                            spacing: 5
                            Text {
                                text: monoChip.modelData.lbl
                                font.family: monoChip.inst ? monoChip.modelData.fam : Theme.fontMono
                                font.pixelSize: 11
                                font.weight: monoChip.act ? Font.DemiBold : Font.Medium
                                color: monoChip.act ? Theme.fgPrimaryContainer : Theme.fgSurface
                            }
                            Text {
                                text: monoChip.inst ? "✓" : "○"
                                font.family: Theme.fontMono
                                font.pixelSize: 9
                                color: monoChip.act ? Theme.fgPrimaryContainer : (monoChip.inst ? Theme.primary : Theme.fgSurfaceVariant)
                            }
                        }
                        MouseArea {
                            id: mfMouse
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onClicked: {
                                if (monoChip.inst) {
                                    fontStudioBox.missingFontHint = "";
                                    ShellState.setSetting("fontMonoFamily", monoChip.modelData.fam);
                                } else {
                                    fontStudioBox.missingFontHint = monoChip.modelData.lbl + ": " + (monoChip.modelData.installHint || "Install font & click Rescan");
                                }
                            }
                        }
                    }
                }
            }
        }
    }

    // Card 3: Motion & Animations Studio (Hyprland 0.57 Lua + Quickshell)
    SettingsCard {
        title: I18n.t("setCardMotion")
        subtitle: I18n.t("setCardMotionSub")
        icon: "󱐋"
        accentColor: Theme.primary

        headerExtra: Rectangle {
            implicitWidth: testMotRow.implicitWidth + 20
            implicitHeight: 28
            radius: Theme.rPill
            color: testMotMouse.containsMouse ? Theme.primary : Theme.primaryContainer
            Behavior on color { ColorAnimation { duration: ShellState.animMs(110) } }

            RowLayout {
                id: testMotRow
                anchors.centerIn: parent
                spacing: 5
                Text {
                    text: "󰐊"
                    font.family: Theme.fontIcon
                    font.pixelSize: 12
                    color: testMotMouse.containsMouse ? Theme.contrastInk(Theme.primary) : Theme.fgPrimaryContainer
                }
                Text {
                    text: I18n.t("setAnimTestPreview")
                    font.family: Theme.fontUi
                    font.pixelSize: 11
                    font.weight: Font.DemiBold
                    color: testMotMouse.containsMouse ? Theme.contrastInk(Theme.primary) : Theme.fgPrimaryContainer
                }
            }
            MouseArea {
                id: testMotMouse
                anchors.fill: parent
                hoverEnabled: true
                cursorShape: Qt.PointingHandCursor
                onClicked: win.motionPreviewToggled = !win.motionPreviewToggled
            }
        }

        // 5 Curated Motion Presets
        RowLayout {
            Layout.fillWidth: true
            spacing: 6

            Repeater {
                model: [
                    { id: "instant", icon: "󰅙", label: I18n.t("animInstant"), sub: "0ms" },
                    { id: "snappy",  icon: "󱐋", label: I18n.t("animSnappy"),  sub: "Fast" },
                    { id: "smooth",  icon: "󰓅", label: I18n.t("animSmooth"),  sub: "Fluid" },
                    { id: "bouncy",  icon: "󰔡", label: I18n.t("animBouncy"),  sub: "Spring" },
                    { id: "minimal", icon: "󰘖", label: I18n.t("animMinimal"), sub: "Fade" }
                ]

                Rectangle {
                    id: motPreCard
                    required property var modelData
                    readonly property bool isCur: ShellState.animSpeed === modelData.id
                    Layout.fillWidth: true
                    implicitHeight: Theme.isCompact ? 46 : 52
                    radius: Theme.rMd
                    clip: true
                    color: isCur ? Theme.primary : (mpMouse.containsMouse ? Theme.tonalHigh : Theme.tonalMid)
                    Behavior on color { ColorAnimation { duration: ShellState.animMs(115) } }

                    StateLayer {
                        rippleColor: motPreCard.isCur ? Theme.contrastInk(Theme.primary) : Theme.fgSurface
                        maxOpacity: 0.14
                    }

                    ColumnLayout {
                        anchors.centerIn: parent
                        width: parent.width - 10
                        spacing: 1
                        RowLayout {
                            Layout.alignment: Qt.AlignHCenter
                            spacing: 4
                            Text {
                                text: motPreCard.modelData.icon
                                font.family: Theme.fontIcon
                                font.pixelSize: 13
                                color: motPreCard.isCur ? Theme.contrastInk(Theme.primary) : Theme.primary
                            }
                            Text {
                                text: motPreCard.modelData.label
                                font.family: Theme.fontUi
                                font.pixelSize: 11
                                font.weight: motPreCard.isCur ? Font.Bold : Font.Medium
                                color: motPreCard.isCur ? Theme.contrastInk(Theme.primary) : Theme.fgSurface
                                elide: Text.ElideRight
                            }
                        }
                        Text {
                            Layout.alignment: Qt.AlignHCenter
                            text: motPreCard.modelData.sub
                            font.family: Theme.fontMono
                            font.pixelSize: 9
                            color: motPreCard.isCur ? Theme.contrastInk(Theme.primary) : Theme.fgSurfaceVariant
                            opacity: motPreCard.isCur ? 0.85 : 0.72
                        }
                    }

                    MouseArea {
                        id: mpMouse
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: {
                            ShellState.setAnimSpeed(motPreCard.modelData.id);
                            win.motionPreviewToggled = !win.motionPreviewToggled;
                        }
                    }
                }
            }
        }

        // Interactive Live Motion Sandbox Track
        Rectangle {
            id: motionTrack
            Layout.fillWidth: true
            implicitHeight: 42
            radius: Theme.rMd
            color: Theme.tonalMid
            clip: true

            Text {
                anchors.centerIn: parent
                text: I18n.t("setAnimTestHint") + "  ·  " + ShellState.animMs(340) + " ms"
                font.family: Theme.fontMono
                font.pixelSize: 10
                color: Theme.fgSurfaceVariant
                opacity: 0.65
            }

            Rectangle {
                id: motionPill
                width: 68
                height: 28
                radius: Theme.rPill
                anchors.verticalCenter: parent.verticalCenter
                x: win.motionPreviewToggled ? Math.max(8, motionTrack.width - width - 8) : 8
                scale: win.motionPreviewToggled ? 1.0 : 0.94
                color: Theme.primary

                Behavior on x {
                    NumberAnimation {
                        duration: ShellState.animMs(340)
                        easing.type: ShellState.animUseBezier ? Easing.BezierSpline : ShellState.animEase
                        easing.bezierCurve: [ShellState.bezierX1, ShellState.bezierY1, ShellState.bezierX2, ShellState.bezierY2, 1.0, 1.0]
                        easing.overshoot: (!ShellState.animUseBezier && ShellState.animSpeed === "bouncy")
                            ? Math.max(1.15, Math.min(2.6, (44 - ShellState.springDamping) / 10.0))
                            : 1.0
                    }
                }
                Behavior on scale {
                    NumberAnimation {
                        duration: ShellState.animMs(260)
                        easing.type: ShellState.animEase
                    }
                }

                RowLayout {
                    anchors.centerIn: parent
                    spacing: 4
                    Text {
                        text: "󱐋"
                        font.family: Theme.fontIcon
                        font.pixelSize: 12
                        color: Theme.contrastInk(Theme.primary)
                    }
                    Text {
                        text: ShellState.animSpeed.toUpperCase()
                        font.family: Theme.fontMono
                        font.pixelSize: 9
                        font.bold: true
                        color: Theme.contrastInk(Theme.primary)
                    }
                }
            }

            MouseArea {
                anchors.fill: parent
                cursorShape: Qt.PointingHandCursor
                onClicked: win.motionPreviewToggled = !win.motionPreviewToggled
            }
        }

        // Fine-grained Hyprland & Quickshell Controls (hidden in Instant mode)
        ColumnLayout {
            visible: ShellState.animSpeed !== "instant"
            Layout.fillWidth: true
            spacing: Theme.gapSm + 2

            // Window / Workspace / Layer styles
            ColumnLayout {
                Layout.fillWidth: true
                spacing: 5
                Text { text: I18n.t("setAnimWindowStyle"); font.family: Theme.fontUi; font.pixelSize: 11; font.weight: Font.Medium; color: Theme.fgSurfaceVariant }
                SegmentedControl {
                    compact: true
                    model: [
                        { id: "popin",  label: "Pop-in" },
                        { id: "slide",  label: "Slide" },
                        { id: "gnomed", label: "Gnomed" },
                        { id: "fade",   label: "Fade" }
                    ]
                    currentValue: ShellState.animWindowStyle
                    onSelected: id => ShellState.setAnimOption("animWindowStyle", id)
                }
            }

            RowLayout {
                Layout.fillWidth: true
                spacing: Theme.gapMd

                ColumnLayout {
                    Layout.fillWidth: true
                    spacing: 5
                    Text { text: I18n.t("setAnimWorkspaceStyle"); font.family: Theme.fontUi; font.pixelSize: 11; font.weight: Font.Medium; color: Theme.fgSurfaceVariant }
                    SegmentedControl {
                        compact: true
                        model: [
                            { id: "slide",     label: "Slide" },
                            { id: "slidevert", label: "Vertical" },
                            { id: "slidefade", label: "Slidefade" },
                            { id: "fade",      label: "Fade" }
                        ]
                        currentValue: ShellState.animWorkspaceStyle
                        onSelected: id => ShellState.setAnimOption("animWorkspaceStyle", id)
                    }
                }

                ColumnLayout {
                    Layout.preferredWidth: 210
                    spacing: 5
                    Text { text: I18n.t("setAnimLayerStyle"); font.family: Theme.fontUi; font.pixelSize: 11; font.weight: Font.Medium; color: Theme.fgSurfaceVariant }
                    SegmentedControl {
                        compact: true
                        model: [
                            { id: "popin", label: "Pop-in" },
                            { id: "slide", label: "Slide" },
                            { id: "fade",  label: "Fade" }
                        ]
                        currentValue: ShellState.animLayerStyle
                        onSelected: id => ShellState.setAnimOption("animLayerStyle", id)
                    }
                }
            }

            // Duration Scale + Curve Engine Switcher (Physics Springs vs Custom Cubic Bézier)
            SettingSlider {
                Layout.fillWidth: true
                icon: "󰓅"
                label: I18n.t("setAnimDurationScale")
                from: 0.40; to: 1.80; step: 0.05; suffix: "x"
                value: ShellState.animDurationScale
                onChangedValue: v => ShellState.setAnimOption("animDurationScale", v)
            }

            ColumnLayout {
                Layout.fillWidth: true
                spacing: 5
                Text { text: I18n.t("setAnimCurveEngine"); font.family: Theme.fontUi; font.pixelSize: 11; font.weight: Font.Medium; color: Theme.fgSurfaceVariant }
                SegmentedControl {
                    compact: true
                    model: [
                        { id: "spring", icon: "󰔡", label: I18n.t("animEngineSpring") },
                        { id: "bezier", icon: "󰘖", label: I18n.t("animEngineBezier") }
                    ]
                    currentValue: ShellState.animUseBezier ? "bezier" : "spring"
                    onSelected: id => ShellState.setAnimOption("animUseBezier", id === "bezier")
                }
            }

            RowLayout {
                visible: !ShellState.animUseBezier && ShellState.animSpeed !== "minimal"
                Layout.fillWidth: true
                spacing: Theme.gapMd

                SettingSlider {
                    Layout.fillWidth: true
                    icon: "󱐋"
                    label: I18n.t("setSpringStiffness")
                    from: 200; to: 550; step: 10
                    value: ShellState.springStiffness
                    onChangedValue: v => ShellState.setAnimOption("springStiffness", Math.round(v))
                }

                SettingSlider {
                    Layout.fillWidth: true
                    icon: "󰔡"
                    label: I18n.t("setSpringDamping")
                    from: 16; to: 42; step: 1
                    value: ShellState.springDamping
                    onChangedValue: v => ShellState.setAnimOption("springDamping", Math.round(v))
                }
            }

            // Custom Cubic Bézier Curve Editor + Live 2D Graph (0% idle GPU)
            Rectangle {
                visible: ShellState.animUseBezier
                Layout.fillWidth: true
                implicitHeight: bezCol.implicitHeight + 22
                radius: Theme.rMd
                color: Theme.tonalLow

                ColumnLayout {
                    id: bezCol
                    anchors.left: parent.left
                    anchors.right: parent.right
                    anchors.top: parent.top
                    anchors.margins: 11
                    spacing: 10

                    RowLayout {
                        Layout.fillWidth: true
                        spacing: 12

                        // Live 2D Cubic Bézier Curve Visualizer
                        Rectangle {
                            implicitWidth: 116
                            implicitHeight: 116
                            radius: Theme.rMd
                            color: Theme.tonalMid
                            clip: true

                            Canvas {
                                id: bezierCanvas
                                anchors.fill: parent
                                readonly property real cx1: ShellState.bezierX1
                                readonly property real cy1: ShellState.bezierY1
                                readonly property real cx2: ShellState.bezierX2
                                readonly property real cy2: ShellState.bezierY2
                                readonly property color pri: Theme.primary
                                readonly property color ter: Theme.tertiary
                                readonly property color fgv: Theme.fgSurfaceVariant

                                onCx1Changed: requestPaint()
                                onCy1Changed: requestPaint()
                                onCx2Changed: requestPaint()
                                onCy2Changed: requestPaint()
                                onPriChanged: requestPaint()
                                Component.onCompleted: requestPaint()

                                onPaint: {
                                    const ctx = getContext("2d");
                                    const w = width, h = height;
                                    ctx.clearRect(0, 0, w, h);
                                    const padX = 14, padTop = 24, padBot = 18;
                                    const gw = w - padX * 2;
                                    const gh = h - padTop - padBot;
                                    const mx = v => padX + v * gw;
                                    const my = v => (h - padBot) - v * gh;

                                    // Reference box (0..1) and diagonal linear baseline
                                    ctx.strokeStyle = Qt.rgba(fgv.r, fgv.g, fgv.b, 0.16);
                                    ctx.lineWidth = 1;
                                    ctx.strokeRect(mx(0), my(1), gw, gh);
                                    ctx.beginPath();
                                    ctx.moveTo(mx(0), my(0));
                                    ctx.lineTo(mx(1), my(1));
                                    ctx.stroke();

                                    // Handle tangent lines
                                    ctx.strokeStyle = Qt.rgba(ter.r, ter.g, ter.b, 0.55);
                                    ctx.lineWidth = 1.25;
                                    ctx.beginPath();
                                    ctx.moveTo(mx(0), my(0));
                                    ctx.lineTo(mx(cx1), my(cy1));
                                    ctx.moveTo(mx(1), my(1));
                                    ctx.lineTo(mx(cx2), my(cy2));
                                    ctx.stroke();

                                    // Cubic Bézier curve
                                    ctx.strokeStyle = pri;
                                    ctx.lineWidth = 2.5;
                                    ctx.beginPath();
                                    ctx.moveTo(mx(0), my(0));
                                    ctx.bezierCurveTo(mx(cx1), my(cy1), mx(cx2), my(cy2), mx(1), my(1));
                                    ctx.stroke();

                                    // P1 & P2 control handles
                                    const pts = [[cx1, cy1], [cx2, cy2]];
                                    for (let i = 0; i < pts.length; i++) {
                                        ctx.fillStyle = ter;
                                        ctx.beginPath();
                                        ctx.arc(mx(pts[i][0]), my(pts[i][1]), 4, 0, Math.PI * 2);
                                        ctx.fill();
                                    }
                                }
                            }
                        }

                        // 4 Precision Sliders (X1, Y1, X2, Y2)
                        GridLayout {
                            Layout.fillWidth: true
                            columns: 2
                            columnSpacing: 10
                            rowSpacing: 4

                            SettingSlider {
                                Layout.fillWidth: true
                                label: "X1"
                                from: 0.00; to: 1.00; step: 0.02
                                value: ShellState.bezierX1
                                onChangedValue: v => ShellState.setAnimOption("bezierX1", Math.round(v * 100) / 100)
                            }
                            SettingSlider {
                                Layout.fillWidth: true
                                label: "Y1"
                                from: -0.40; to: 1.60; step: 0.04
                                value: ShellState.bezierY1
                                onChangedValue: v => ShellState.setAnimOption("bezierY1", Math.round(v * 100) / 100)
                            }
                            SettingSlider {
                                Layout.fillWidth: true
                                label: "X2"
                                from: 0.00; to: 1.00; step: 0.02
                                value: ShellState.bezierX2
                                onChangedValue: v => ShellState.setAnimOption("bezierX2", Math.round(v * 100) / 100)
                            }
                            SettingSlider {
                                Layout.fillWidth: true
                                label: "Y2"
                                from: -0.40; to: 1.60; step: 0.04
                                value: ShellState.bezierY2
                                onChangedValue: v => ShellState.setAnimOption("bezierY2", Math.round(v * 100) / 100)
                            }
                        }
                    }

                    // Quick Bézier Curve Presets + Live Readout
                    RowLayout {
                        Layout.fillWidth: true
                        spacing: 6

                        Repeater {
                            model: [
                                { lbl: "Quint Out",    pts: [0.22, 1.00, 0.36, 1.00] },
                                { lbl: "M3 Overshoot", pts: [0.34, 1.32, 0.64, 1.00] },
                                { lbl: "Expo Snap",    pts: [0.16, 1.00, 0.30, 1.00] },
                                { lbl: "Linear",       pts: [0.25, 0.25, 0.75, 0.75] }
                            ]

                            delegate: Rectangle {
                                id: bzPreChip
                                required property var modelData
                                readonly property bool isCur:
                                    Math.abs(ShellState.bezierX1 - modelData.pts[0]) < 0.02 &&
                                    Math.abs(ShellState.bezierY1 - modelData.pts[1]) < 0.03 &&
                                    Math.abs(ShellState.bezierX2 - modelData.pts[2]) < 0.02 &&
                                    Math.abs(ShellState.bezierY2 - modelData.pts[3]) < 0.03
                                implicitWidth: bzLbl.implicitWidth + 14
                                implicitHeight: 24
                                radius: Theme.rXs
                                color: isCur ? Theme.primaryContainer : (bzM.containsMouse ? Theme.tonalHigh : Theme.tonalMid)
                                Text {
                                    id: bzLbl
                                    anchors.centerIn: parent
                                    text: bzPreChip.modelData.lbl
                                    font.family: Theme.fontUi
                                    font.pixelSize: 10
                                    font.weight: bzPreChip.isCur ? Font.DemiBold : Font.Medium
                                    color: bzPreChip.isCur ? Theme.fgPrimaryContainer : Theme.fgSurfaceVariant
                                }
                                MouseArea {
                                    id: bzM
                                    anchors.fill: parent
                                    hoverEnabled: true
                                    cursorShape: Qt.PointingHandCursor
                                    onClicked: {
                                        const p = bzPreChip.modelData.pts;
                                        ShellState.setAnimBezierPreset(p[0], p[1], p[2], p[3]);
                                        win.motionPreviewToggled = !win.motionPreviewToggled;
                                    }
                                }
                            }
                        }

                        Item { Layout.fillWidth: true }

                        Text {
                            text: "bezier(" + ShellState.bezierX1.toFixed(2) + ", " + ShellState.bezierY1.toFixed(2) + ", " + ShellState.bezierX2.toFixed(2) + ", " + ShellState.bezierY2.toFixed(2) + ")"
                            font.family: Theme.fontMono
                            font.pixelSize: 9
                            color: Theme.primary
                        }
                    }
                }
            }

            // Per-Category Toggles (Windows / Workspaces / Layers / Borders)
            ColumnLayout {
                Layout.fillWidth: true
                spacing: 5
                Text { text: I18n.t("setAnimCategories"); font.family: Theme.fontUi; font.pixelSize: 11; font.weight: Font.Medium; color: Theme.fgSurfaceVariant }
                RowLayout {
                    Layout.fillWidth: true
                    spacing: 6
                    Repeater {
                        model: [
                            { key: "animWindowsEnabled",    icon: "󰖲", label: I18n.t("setAnimCatWindows"),    on: ShellState.animWindowsEnabled },
                            { key: "animWorkspacesEnabled", icon: "󰖯", label: I18n.t("setAnimCatWorkspaces"), on: ShellState.animWorkspacesEnabled },
                            { key: "animLayersEnabled",     icon: "󰌨", label: I18n.t("setAnimCatLayers"),     on: ShellState.animLayersEnabled },
                            { key: "animBorderEnabled",     icon: "󰗘", label: I18n.t("setAnimCatBorder"),     on: ShellState.animBorderEnabled }
                        ]
                        Rectangle {
                            id: animCatChip
                            required property var modelData
                            Layout.fillWidth: true
                            implicitHeight: 32
                            radius: Theme.rSm
                            color: modelData.on ? Theme.primaryContainer : (acMouse.containsMouse ? Theme.tonalHigh : Theme.tonalMid)
                            Behavior on color { ColorAnimation { duration: ShellState.animMs(110) } }
                            RowLayout {
                                anchors.centerIn: parent
                                spacing: 5
                                Text {
                                    text: animCatChip.modelData.icon
                                    font.family: Theme.fontIcon
                                    font.pixelSize: 13
                                    color: animCatChip.modelData.on ? Theme.fgPrimaryContainer : Theme.fgSurfaceVariant
                                }
                                Text {
                                    text: animCatChip.modelData.label
                                    font.family: Theme.fontUi
                                    font.pixelSize: 11
                                    font.weight: animCatChip.modelData.on ? Font.DemiBold : Font.Medium
                                    color: animCatChip.modelData.on ? Theme.fgPrimaryContainer : Theme.fgSurface
                                }
                            }
                            MouseArea {
                                id: acMouse
                                anchors.fill: parent
                                hoverEnabled: true
                                cursorShape: Qt.PointingHandCursor
                                onClicked: ShellState.setAnimOption(animCatChip.modelData.key, !animCatChip.modelData.on)
                            }
                        }
                    }
                }
            }
        }
    }

    // Card 4: Cursor Customisation (live hyprctl setcursor + persistent Hyprland Lua)
    SettingsCard {
        title: I18n.t("setCardCursor")
        subtitle: I18n.t("setCardCursorSub")
        icon: "󰇀"
        accentColor: Theme.primary

        headerExtra: RowLayout {
            spacing: 6

            Rectangle {
                implicitWidth: rescanCurLbl.implicitWidth + 14
                implicitHeight: 26
                radius: Theme.rSm
                color: rescanCurM.containsMouse ? Theme.tonalHigh : Theme.tonalMid
                Text {
                    id: rescanCurLbl
                    anchors.centerIn: parent
                    text: "󰑐 " + I18n.t("cursorRescan")
                    font.family: Theme.fontUi
                    font.pixelSize: 11
                    color: Theme.fgSurface
                }
                MouseArea {
                    id: rescanCurM
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: win.refreshCursorThemes()
                }
            }

            Rectangle {
                implicitWidth: rstCurLbl.implicitWidth + 14
                implicitHeight: 26
                radius: Theme.rSm
                color: rstCurM.containsMouse ? Theme.tonalHigh : Theme.tonalMid
                Text {
                    id: rstCurLbl
                    anchors.centerIn: parent
                    text: I18n.t("setReset")
                    font.family: Theme.fontUi
                    font.pixelSize: 11
                    color: Theme.fgSurfaceVariant
                }
                MouseArea {
                    id: rstCurM
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: ShellState.applyCursor("Vimix-cursors", 24)
                }
            }
        }

        Text {
            text: I18n.t("setCursorTheme") + " (" + win.cursorThemes.length + ")"
            font.family: Theme.fontUi
            font.pixelSize: 11
            font.weight: Font.Medium
            color: Theme.fgSurfaceVariant
        }

        Text {
            visible: win.cursorThemesLoaded && win.cursorThemes.length === 0
            text: I18n.t("cursorEmptyHint")
            font.family: Theme.fontUi
            font.pixelSize: 11
            color: Theme.fgSurfaceVariant
            opacity: 0.78
            wrapMode: Text.Wrap
            Layout.fillWidth: true
        }

        Flow {
            Layout.fillWidth: true
            spacing: 6

            Repeater {
                model: win.cursorThemes

                delegate: Rectangle {
                    id: curChip
                    required property var modelData
                    readonly property bool isCur: ShellState.cursorTheme === modelData.id
                    implicitWidth: curChipRow.implicitWidth + 18
                    implicitHeight: 32
                    radius: Theme.rSm
                    color: isCur ? Theme.primary : (curChipM.containsMouse ? Theme.tonalHigh : Theme.tonalMid)
                    Behavior on color { ColorAnimation { duration: ShellState.animMs(110) } }

                    RowLayout {
                        id: curChipRow
                        anchors.centerIn: parent
                        spacing: 6

                        Text {
                            text: "󰇀"
                            font.family: Theme.fontIcon
                            font.pixelSize: 12
                            color: curChip.isCur ? Theme.contrastInk(Theme.primary) : Theme.primary
                        }

                        Text {
                            text: curChip.modelData.name || curChip.modelData.id
                            font.family: Theme.fontUi
                            font.pixelSize: 11
                            font.weight: curChip.isCur ? Font.Bold : Font.Medium
                            color: curChip.isCur ? Theme.contrastInk(Theme.primary) : Theme.fgSurface
                        }

                        Rectangle {
                            visible: curChip.modelData.hyprcursor === true
                            implicitWidth: hcTxt.implicitWidth + 8
                            implicitHeight: 16
                            radius: 4
                            color: curChip.isCur
                                ? Qt.rgba(Theme.contrastInk(Theme.primary).r, Theme.contrastInk(Theme.primary).g, Theme.contrastInk(Theme.primary).b, 0.18)
                                : Theme.tonalHigh
                            Text {
                                id: hcTxt
                                anchors.centerIn: parent
                                text: "Hypr"
                                font.family: Theme.fontMono
                                font.pixelSize: 8
                                font.bold: true
                                color: curChip.isCur ? Theme.contrastInk(Theme.primary) : Theme.tertiary
                            }
                        }
                    }

                    MouseArea {
                        id: curChipM
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: ShellState.applyCursor(curChip.modelData.id, ShellState.cursorSize)
                    }
                }
            }
        }

        RowLayout {
            Layout.fillWidth: true
            spacing: 12

            SettingSlider {
                Layout.fillWidth: true
                label: I18n.t("setCursorSize")
                from: 16; to: 48; step: 2; suffix: " px"
                value: ShellState.cursorSize
                onChangedValue: v => ShellState.applyCursor(ShellState.cursorTheme, Math.round(v))
            }

            // Scaled live visual size preview badge
            Rectangle {
                implicitWidth: 56
                implicitHeight: 56
                radius: Theme.rMd
                color: Theme.tonalLow
                Text {
                    anchors.centerIn: parent
                    text: "󰇀"
                    font.family: Theme.fontIcon
                    font.pixelSize: Math.max(16, Math.min(44, ShellState.cursorSize))
                    color: ShellState.cursorTheme === "Kova-Tinted"
                        ? (ShellState.cursorColorSync ? Theme.primary : (ShellState.cursorColorHex || Theme.primary))
                        : Theme.primary
                    Behavior on font.pixelSize { NumberAnimation { duration: ShellState.animMs(110); easing.type: Easing.OutCubic } }
                    Behavior on color { ColorAnimation { duration: ShellState.animMs(140) } }
                }
            }
        }

        RowLayout {
            Layout.fillWidth: true
            spacing: 6

            Repeater {
                model: [16, 24, 32, 40, 48]

                delegate: Rectangle {
                    id: szChip
                    required property int modelData
                    readonly property bool isCur: ShellState.cursorSize === modelData
                    implicitWidth: 46
                    implicitHeight: 26
                    radius: Theme.rSm
                    color: isCur ? Theme.primaryContainer : (szChipM.containsMouse ? Theme.tonalHigh : Theme.tonalMid)
                    Behavior on color { ColorAnimation { duration: ShellState.animMs(100) } }

                    Text {
                        anchors.centerIn: parent
                        text: szChip.modelData + "px"
                        font.family: Theme.fontMono
                        font.pixelSize: 10
                        font.bold: szChip.isCur
                        color: szChip.isCur ? Theme.fgPrimaryContainer : Theme.fgSurfaceVariant
                    }
                    MouseArea {
                        id: szChipM
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: ShellState.applyCursor(ShellState.cursorTheme, szChip.modelData)
                    }
                }
            }

            Item { Layout.fillWidth: true }
        }

        // Live Cursor Color Studio (Custom HEX + Matugen Auto-Sync Xcursor Generator)
        Rectangle {
            Layout.fillWidth: true
            implicitHeight: curTintCol.implicitHeight + 20
            radius: Theme.rMd
            color: Theme.tonalLow

            Connections {
                target: ShellState
                function onCursorTintFinished(ok) {
                    if (ok) win.refreshCursorThemes();
                }
            }

            ColumnLayout {
                id: curTintCol
                anchors.left: parent.left
                anchors.right: parent.right
                anchors.top: parent.top
                anchors.margins: 10
                spacing: 8
                opacity: ShellState.cursorTintBusy ? 0.65 : 1.0
                Behavior on opacity { NumberAnimation { duration: ShellState.animMs(120) } }

                RowLayout {
                    Layout.fillWidth: true
                    spacing: 8
                    Text { text: "󰏘"; font.family: Theme.fontIcon; font.pixelSize: 15; color: Theme.primary }
                    ColumnLayout {
                        Layout.fillWidth: true
                        spacing: 1
                        Text { text: I18n.t("cursorTintTitle"); font.family: Theme.fontUi; font.pixelSize: 12; font.weight: Font.Bold; color: Theme.fgSurface }
                        Text { text: I18n.t("cursorTintSub"); font.family: Theme.fontUi; font.pixelSize: 10; color: Theme.fgSurfaceVariant }
                    }
                    Rectangle {
                        implicitWidth: matCurLbl.implicitWidth + 16
                        implicitHeight: 28
                        radius: 14
                        color: (ShellState.cursorTheme === "Kova-Tinted" && ShellState.cursorColorSync)
                            ? Theme.primary
                            : (matCurM.containsMouse ? Theme.primaryContainer : Theme.tonalMid)
                        Text {
                            id: matCurLbl
                            anchors.centerIn: parent
                            text: "󰸉 " + I18n.t("cursorTintMatugen")
                            font.family: Theme.fontUi; font.pixelSize: 10; font.weight: Font.Bold
                            color: (ShellState.cursorTheme === "Kova-Tinted" && ShellState.cursorColorSync)
                                ? Theme.contrastInk(Theme.primary)
                                : Theme.fgSurface
                        }
                        MouseArea {
                            id: matCurM
                            anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor
                            onClicked: ShellState.applyTintedCursor(true, Theme.primary, ShellState.cursorOutlineStyle)
                        }
                    }
                }

                // Curated Color Swatches + Custom HEX input
                RowLayout {
                    Layout.fillWidth: true
                    spacing: 6

                    Repeater {
                        model: ["#f9e2af", "#c4c0ff", "#a6e3a1", "#74c7ec", "#f38ba8", "#fab387", "#cba6f7", "#ffffff", "#1e1e2e"]

                        Rectangle {
                            id: cSw
                            required property string modelData
                            readonly property bool isSel: ShellState.cursorTheme === "Kova-Tinted" && !ShellState.cursorColorSync
                                && String(ShellState.cursorColorHex || "").toLowerCase() === modelData.toLowerCase()
                            implicitWidth: 24; implicitHeight: 24; radius: 12
                            color: modelData
                            border.width: isSel ? 2.5 : 1
                            border.color: isSel ? Theme.primary : Qt.rgba(1, 1, 1, 0.28)
                            scale: cSwM.containsMouse ? 1.12 : 1.0
                            Behavior on scale { NumberAnimation { duration: ShellState.animMs(100) } }
                            MouseArea {
                                id: cSwM
                                anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor
                                onClicked: ShellState.applyTintedCursor(false, cSw.modelData, ShellState.cursorOutlineStyle)
                            }
                        }
                    }

                    Item { Layout.fillWidth: true }

                    Rectangle {
                        implicitWidth: 92; implicitHeight: 26; radius: Theme.rSm; color: Theme.tonalMid
                        TextInput {
                            id: curHexIn
                            anchors.fill: parent; anchors.leftMargin: 8; anchors.rightMargin: 8
                            verticalAlignment: TextInput.AlignVCenter
                            text: ShellState.cursorColorHex || "#c4c0ff"
                            font.family: Theme.fontMono; font.pixelSize: 10; color: Theme.fgSurface
                            clip: true
                            Keys.onReturnPressed: ShellState.applyTintedCursor(false, text, ShellState.cursorOutlineStyle)
                        }
                    }

                    Rectangle {
                        implicitWidth: apCurHexLbl.implicitWidth + 14; implicitHeight: 26; radius: Theme.rSm; color: Theme.primaryContainer
                        Text { id: apCurHexLbl; anchors.centerIn: parent; text: I18n.t("btnApply"); font.family: Theme.fontUi; font.pixelSize: 10; font.weight: Font.Bold; color: Theme.fgPrimaryContainer }
                        MouseArea {
                            anchors.fill: parent; cursorShape: Qt.PointingHandCursor
                            onClicked: ShellState.applyTintedCursor(false, curHexIn.text, ShellState.cursorOutlineStyle)
                        }
                    }
                }

                // Outline style selector (Dark / Light / Accent)
                RowLayout {
                    Layout.fillWidth: true
                    spacing: 8
                    Text { text: I18n.t("cursorOutlineLbl"); font.family: Theme.fontUi; font.pixelSize: 10; color: Theme.fgSurfaceVariant }
                    SegmentedControl {
                        Layout.fillWidth: true
                        compact: true
                        model: [
                            { id: "dark",   label: I18n.t("cursorOutlineDark") },
                            { id: "light",  label: I18n.t("cursorOutlineLight") },
                            { id: "accent", label: I18n.t("cursorOutlineAccent") }
                        ]
                        currentValue: ShellState.cursorOutlineStyle
                        onSelected: st => {
                            ShellState.setSetting("cursorOutlineStyle", st);
                            if (ShellState.cursorTheme === "Kova-Tinted") {
                                ShellState.applyTintedCursor(ShellState.cursorColorSync, ShellState.cursorColorHex, st);
                            }
                        }
                    }
                }
            }
        }

        Text {
            text: I18n.t("cursorPersistHint")
            font.family: Theme.fontMono
            font.pixelSize: 9
            color: Theme.fgSurfaceVariant
            opacity: 0.72
            wrapMode: Text.Wrap
            Layout.fillWidth: true
        }
    }

    // Card 4b: System Icon Theme (GTK3 / GTK4 / Qt6 live sync + sample previews)
    SettingsCard {
        title: I18n.t("setCardIcons")
        subtitle: I18n.t("setCardIconsSub")
        icon: "󰀻"
        accentColor: Theme.tertiary

        headerExtra: RowLayout {
            spacing: 6

            Rectangle {
                implicitWidth: rescanIconLbl.implicitWidth + 14
                implicitHeight: 26
                radius: Theme.rSm
                color: rescanIconM.containsMouse ? Theme.tonalHigh : Theme.tonalMid
                Text {
                    id: rescanIconLbl
                    anchors.centerIn: parent
                    text: "󰑐 " + I18n.t("cursorRescan")
                    font.family: Theme.fontUi
                    font.pixelSize: 11
                    color: Theme.fgSurface
                }
                MouseArea {
                    id: rescanIconM
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: win.refreshIconThemes()
                }
            }

            Rectangle {
                implicitWidth: reloadIconLbl.implicitWidth + 14
                implicitHeight: 26
                radius: Theme.rSm
                color: reloadIconM.containsMouse ? Theme.tonalHigh : Theme.tonalMid
                Text {
                    id: reloadIconLbl
                    anchors.centerIn: parent
                    text: "󰜉 " + I18n.t("iconReloadShell")
                    font.family: Theme.fontUi
                    font.pixelSize: 11
                    color: Theme.fgSurface
                }
                MouseArea {
                    id: reloadIconM
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: Quickshell.execDetached([Quickshell.env("HOME") + "/.local/bin/kova-ctl", "restart"])
                }
            }

            Rectangle {
                implicitWidth: rstIconLbl.implicitWidth + 14
                implicitHeight: 26
                radius: Theme.rSm
                color: rstIconM.containsMouse ? Theme.tonalHigh : Theme.tonalMid
                Text {
                    id: rstIconLbl
                    anchors.centerIn: parent
                    text: I18n.t("setReset")
                    font.family: Theme.fontUi
                    font.pixelSize: 11
                    color: Theme.fgSurfaceVariant
                }
                MouseArea {
                    id: rstIconM
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: ShellState.applyIconTheme("Adwaita")
                }
            }
        }

        Text {
            text: I18n.t("setIconThemeLbl") + " (" + win.iconThemes.length + ")"
            font.family: Theme.fontUi
            font.pixelSize: 11
            font.weight: Font.Medium
            color: Theme.fgSurfaceVariant
        }

        Text {
            visible: win.iconThemesLoaded && win.iconThemes.length === 0
            text: I18n.t("iconEmptyHint")
            font.family: Theme.fontUi
            font.pixelSize: 11
            color: Theme.fgSurfaceVariant
            opacity: 0.78
            wrapMode: Text.Wrap
            Layout.fillWidth: true
        }

        Flow {
            Layout.fillWidth: true
            spacing: 8

            Repeater {
                model: win.iconThemes

                delegate: Rectangle {
                    id: iconChip
                    required property var modelData
                    readonly property bool isCur: ShellState.iconTheme === modelData.id
                    readonly property var previewList: Array.isArray(modelData.previews) ? modelData.previews : []
                    implicitWidth: Math.max(176, iconChipCol.implicitWidth + 24)
                    implicitHeight: iconChipCol.implicitHeight + 18
                    radius: Theme.rMd
                    color: isCur ? Theme.primary : (iconChipM.containsMouse ? Theme.tonalHigh : Theme.tonalMid)
                    Behavior on color { ColorAnimation { duration: ShellState.animMs(110) } }

                    ColumnLayout {
                        id: iconChipCol
                        anchors.centerIn: parent
                        spacing: 7

                        RowLayout {
                            spacing: 6

                            Text {
                                text: iconChip.modelData.name || iconChip.modelData.id
                                font.family: Theme.fontUi
                                font.pixelSize: 12
                                font.weight: iconChip.isCur ? Font.Bold : Font.Medium
                                color: iconChip.isCur ? Theme.contrastInk(Theme.primary) : Theme.fgSurface
                            }

                            Rectangle {
                                implicitWidth: srcIconTxt.implicitWidth + 8
                                implicitHeight: 16
                                radius: 4
                                color: iconChip.isCur
                                    ? Qt.rgba(Theme.contrastInk(Theme.primary).r, Theme.contrastInk(Theme.primary).g, Theme.contrastInk(Theme.primary).b, 0.18)
                                    : Theme.tonalHigh
                                Text {
                                    id: srcIconTxt
                                    anchors.centerIn: parent
                                    text: iconChip.modelData.source === "user" ? I18n.t("iconBadgeUser") : I18n.t("iconBadgeSys")
                                    font.family: Theme.fontMono
                                    font.pixelSize: 8
                                    font.bold: true
                                    color: iconChip.isCur ? Theme.contrastInk(Theme.primary) : Theme.fgSurfaceVariant
                                }
                            }
                        }

                        // Live sample icon previews scanned from the theme directory
                        Row {
                            spacing: 8
                            visible: iconChip.previewList.length > 0

                            Repeater {
                                model: iconChip.previewList

                                delegate: Rectangle {
                                    required property string modelData
                                    width: 26
                                    height: 26
                                    radius: 6
                                    color: iconChip.isCur
                                        ? Qt.rgba(Theme.contrastInk(Theme.primary).r, Theme.contrastInk(Theme.primary).g, Theme.contrastInk(Theme.primary).b, 0.14)
                                        : Theme.tonalLow

                                    Image {
                                        anchors.centerIn: parent
                                        width: 18
                                        height: 18
                                        sourceSize.width: 36
                                        sourceSize.height: 36
                                        source: "file://" + encodeURI(parent.modelData)
                                        fillMode: Image.PreserveAspectFit
                                        smooth: true
                                        asynchronous: true
                                    }
                                }
                            }
                        }
                    }

                    MouseArea {
                        id: iconChipM
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: ShellState.applyIconTheme(iconChip.modelData.id)
                    }
                }
            }
        }

        Text {
            text: I18n.t("iconPersistHint")
            font.family: Theme.fontMono
            font.pixelSize: 9
            color: Theme.fgSurfaceVariant
            opacity: 0.72
            wrapMode: Text.Wrap
            Layout.fillWidth: true
        }
    }

    // Card 5: Layout, Hyprland Geometry & Power Tools
    SettingsCard {
        title: I18n.t("setCardGeometry")
        icon: "󰖲"
        accentColor: Theme.secondary

        headerExtra: Rectangle {
            implicitWidth: resetDefLbl.implicitWidth + 18
            implicitHeight: 26
            radius: Theme.rSm
            color: rstDefMouse.containsMouse ? Theme.tonalHigh : Theme.tonalMid
            Text {
                id: resetDefLbl
                anchors.centerIn: parent
                text: "󰑐 " + I18n.t("setReset")
                font.family: Theme.fontUi
                font.pixelSize: 11
                color: Theme.fgSurface
            }
            MouseArea {
                id: rstDefMouse
                anchors.fill: parent
                hoverEnabled: true
                cursorShape: Qt.PointingHandCursor
                onClicked: {
                    ShellState.applyGlassPreset("silk");
                    ShellState.uiDensity = "comfortable";
                    ShellState.cornerProfile = "soft";
                    ShellState.fontUiFamily = "Inter";
                    ShellState.fontMonoFamily = "JetBrainsMono Nerd Font";
                    ShellState.popupStyle = "attached";
                    ShellState.rounding = 16;
                    ShellState.gapsOut = 12;
                    ShellState.gapsIn = 6;
                    ShellState.animSpeed = "snappy";
                    ShellState.animDurationScale = 1.0;
                    ShellState.animWindowStyle = "popin";
                    ShellState.animWorkspaceStyle = "slide";
                    ShellState.animLayerStyle = "popin";
                    ShellState.springStiffness = 420;
                    ShellState.springDamping = 31;
                    ShellState.animWindowsEnabled = true;
                    ShellState.animWorkspacesEnabled = true;
                    ShellState.animLayersEnabled = true;
                    ShellState.animBorderEnabled = true;
                    ShellState.animUseBezier = false;
                    ShellState.bezierX1 = 0.22;
                    ShellState.bezierY1 = 1.00;
                    ShellState.bezierX2 = 0.36;
                    ShellState.bezierY2 = 1.00;
                    ShellState.applyHyprAppearance();
                    ShellState.syncUserHypr("animations");
                }
            }
        }

        ColumnLayout {
            Layout.fillWidth: true
            spacing: 5
            Text { text: I18n.t("setPopupStyle"); font.family: Theme.fontUi; font.pixelSize: 11; font.weight: Font.Medium; color: Theme.fgSurfaceVariant }
            SegmentedControl {
                compact: true
                model: [
                    { id: "attached", icon: "󰆤", label: I18n.t("popupAttached") },
                    { id: "floating", icon: "󱂬", label: I18n.t("popupFloating") }
                ]
                currentValue: ShellState.popupStyle
                onSelected: id => ShellState.setSetting("popupStyle", id)
            }
        }

        SettingSlider {
            Layout.fillWidth: true
            label: I18n.t("setRounding")
            from: 0; to: 28; step: 1; suffix: " px"
            value: ShellState.rounding
            onChangedValue: v => ShellState.setAppearanceNumber("rounding", v)
        }

        SettingSlider {
            Layout.fillWidth: true
            label: I18n.t("setGapsOut")
            from: 0; to: 32; step: 2; suffix: " px"
            value: ShellState.gapsOut
            onChangedValue: v => ShellState.setAppearanceNumber("gapsOut", v)
        }

        SettingSlider {
            Layout.fillWidth: true
            label: I18n.t("setGapsIn")
            from: 0; to: 20; step: 1; suffix: " px"
            value: ShellState.gapsIn
            onChangedValue: v => ShellState.setAppearanceNumber("gapsIn", v)
        }

        VitrumToggle {
            icon: "󰊴"
            accentColor: Theme.tertiary
            title: I18n.t("setAutoGameMode")
            subtitle: I18n.t("setAutoGameModeHint")
            checked: ShellState.gameModeAutoFullscreen
            onToggled: ShellState.setSetting("gameModeAutoFullscreen", !ShellState.gameModeAutoFullscreen)
        }

        VitrumToggle {
            icon: "󰖨"
            title: I18n.t("setPrismWheel")
            subtitle: I18n.t("setPrismWheelHint")
            checked: ShellState.prismWheelEnabled
            onToggled: ShellState.setSetting("prismWheelEnabled", !ShellState.prismWheelEnabled)
        }

        VitrumToggle {
            icon: "󰍉"
            accentColor: Theme.secondary
            title: I18n.t("setOpticalLoupe")
            subtitle: I18n.t("setOpticalLoupeHint")
            checked: ShellState.opticalLoupeEnabled
            onToggled: ShellState.setSetting("opticalLoupeEnabled", !ShellState.opticalLoupeEnabled)
        }
    }
}
