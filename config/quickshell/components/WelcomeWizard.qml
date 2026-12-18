import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Wayland
import "../services"

PanelWindow {
    id: wizWin

    // Kova Interactive Onboarding & Style Setup Wizard — Pure Material 3 Expressive
    WlrLayershell.namespace: "quickshell-glass-welcome"
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.keyboardFocus: WlrKeyboardFocus.OnDemand
    exclusionMode: ExclusionMode.Ignore

    implicitWidth: 796
    implicitHeight: 620
    color: "transparent"

    property bool entered: false
    property int step: 0 // 0 = Surface & Profile, 1 = Bar & Theme, 2 = Weather & Shortcuts

    Component.onCompleted: Qt.callLater(() => { entered = true; })
    onStepChanged: stepAnim.restart()

    FocusScope {
        anchors.fill: parent
        focus: true
        Keys.onEscapePressed: ShellState.finishWelcome()

        Rectangle {
            anchors.centerIn: parent
            width: 780
            height: 604
            radius: Theme.rXl
            color: Theme.panelBg
            clip: true

            opacity: wizWin.entered ? 1.0 : 0.0
            scale: wizWin.entered ? 1.0 : 0.95
            Behavior on opacity { NumberAnimation { duration: ShellState.animMs(140); easing.type: Easing.OutCubic } }
            Behavior on scale { NumberAnimation { duration: ShellState.animMs(190); easing.type: Easing.OutExpo } }

            ColumnLayout {
                anchors.fill: parent
                anchors.margins: 24
                spacing: 16

                // ======================================================
                // HERO HEADER: Distro Glyph + Title + EN/PL + Close
                // ======================================================
                RowLayout {
                    Layout.fillWidth: true
                    spacing: 14

                    Text {
                        text: ShellState.distroIcon
                        font.family: Theme.fontIcon
                        font.pixelSize: 34
                        color: Theme.primary
                    }

                    ColumnLayout {
                        Layout.fillWidth: true
                        spacing: 3

                        RowLayout {
                            spacing: 8
                            Text {
                                text: I18n.t("welcomeTitle")
                                font.family: Theme.fontUi
                                font.pixelSize: 21
                                font.weight: Font.Bold
                                color: Theme.fgSurface
                            }
                            Rectangle {
                                implicitWidth: distBadge.implicitWidth + 14
                                implicitHeight: 22
                                radius: 11
                                color: Theme.primaryContainer
                                Text {
                                    id: distBadge
                                    anchors.centerIn: parent
                                    text: ShellState.distroName
                                    font.family: Theme.fontMono
                                    font.pixelSize: 10
                                    font.bold: true
                                    color: Theme.fgPrimaryContainer
                                }
                            }
                        }

                        Text {
                            text: I18n.t("welcomeSub")
                            font.family: Theme.fontUi
                            font.pixelSize: 12
                            color: Theme.fgSurfaceVariant
                        }
                    }

                    SegmentedControl {
                        Layout.fillWidth: false
                        implicitWidth: 96
                        compact: true
                        model: [
                            { id: "en", label: "EN" },
                            { id: "pl", label: "PL" }
                        ]
                        currentValue: ShellState.lang
                        onSelected: langId => { if (ShellState.lang !== langId) ShellState.toggleLang(); }
                    }

                    Rectangle {
                        implicitWidth: 32; implicitHeight: 32; radius: 16
                        color: wClsM.containsMouse ? Theme.tonalHover : Theme.tonalMid
                        Text { anchors.centerIn: parent; text: "󰅖"; font.family: Theme.fontIcon; font.pixelSize: 14; color: Theme.fgSurface }
                        MouseArea { id: wClsM; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: ShellState.finishWelcome() }
                    }
                }

                // ======================================================
                // 3-STEP PROGRESS BAR
                // ======================================================
                RowLayout {
                    Layout.fillWidth: true
                    spacing: 8

                    Repeater {
                        model: [
                            { idx: 0, num: "1", label: I18n.t("welcomeStep1") },
                            { idx: 1, num: "2", label: I18n.t("welcomeStep2") },
                            { idx: 2, num: "3", label: I18n.t("welcomeStep3") }
                        ]

                        Rectangle {
                            id: stepPill
                            required property var modelData
                            readonly property bool isCurrent: wizWin.step === modelData.idx
                            readonly property bool isDone: wizWin.step > modelData.idx

                            Layout.fillWidth: true
                            implicitHeight: 36
                            radius: Theme.rMd
                            color: isCurrent
                                ? Theme.primaryContainer
                                : (isDone ? Qt.rgba(Theme.primary.r, Theme.primary.g, Theme.primary.b, 0.14) : Theme.tonalLow)
                            Behavior on color { ColorAnimation { duration: ShellState.animMs(130) } }

                            RowLayout {
                                anchors.centerIn: parent
                                spacing: 8

                                Rectangle {
                                    implicitWidth: 20; implicitHeight: 20; radius: 10
                                    color: stepPill.isCurrent || stepPill.isDone ? Theme.primary : Theme.tonalHigh
                                    Text {
                                        anchors.centerIn: parent
                                        text: stepPill.isDone ? "󰄬" : stepPill.modelData.num
                                        font.family: stepPill.isDone ? Theme.fontIcon : Theme.fontMono
                                        font.pixelSize: 11
                                        font.bold: true
                                        color: stepPill.isCurrent || stepPill.isDone ? Theme.contrastInk(Theme.primary) : Theme.fgSurfaceVariant
                                    }
                                }

                                Text {
                                    text: stepPill.modelData.label
                                    font.family: Theme.fontUi
                                    font.pixelSize: 12
                                    font.weight: stepPill.isCurrent ? Font.Bold : Font.Medium
                                    color: stepPill.isCurrent ? Theme.fgPrimaryContainer : Theme.fgSurface
                                }
                            }

                            MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: wizWin.step = stepPill.modelData.idx }
                        }
                    }
                }

                // ======================================================
                // ANIMATED STEP CONTENT CONTAINER
                // ======================================================
                Item {
                    id: stepBody
                    Layout.fillWidth: true
                    Layout.fillHeight: true
                    clip: true

                    transform: Translate { id: stepSlideTx; x: 0 }

                    ParallelAnimation {
                        id: stepAnim
                        NumberAnimation { target: stepBody; property: "opacity"; from: 0.0; to: 1.0; duration: ShellState.animMs(140); easing.type: Easing.OutCubic }
                        NumberAnimation { target: stepSlideTx; property: "x"; from: 16; to: 0; duration: ShellState.animMs(185); easing.type: Easing.OutExpo }
                    }

                    // ------------------------------------------------------
                    // STEP 0: SURFACE MODE + BLUR PRESETS + DEVICE + MOTION
                    // ------------------------------------------------------
                    ColumnLayout {
                        anchors.fill: parent
                        visible: wizWin.step === 0
                        spacing: 12

                        Text { text: I18n.t("setTabGlass"); font.family: Theme.fontUi; font.pixelSize: 12; font.weight: Font.DemiBold; color: Theme.fgSurfaceVariant }

                        RowLayout {
                            Layout.fillWidth: true
                            spacing: 10

                            // Frosted Blur Card
                            Rectangle {
                                id: frostedCard
                                Layout.fillWidth: true
                                implicitHeight: 96
                                radius: Theme.rLg
                                readonly property bool sel: ShellState.glassMode !== "solid"
                                color: sel ? Theme.primaryContainer : Theme.tonalLow
                                Behavior on color { ColorAnimation { duration: ShellState.animMs(120) } }

                                ColumnLayout {
                                    anchors.fill: parent
                                    anchors.margins: 14
                                    spacing: 5

                                    RowLayout {
                                        spacing: 8
                                        Text { text: "󰂵"; font.family: Theme.fontIcon; font.pixelSize: 20; color: frostedCard.sel ? Theme.fgPrimaryContainer : Theme.primary }
                                        Text { text: I18n.t("glassSilk"); font.family: Theme.fontUi; font.pixelSize: 14; font.weight: Font.Bold; color: frostedCard.sel ? Theme.fgPrimaryContainer : Theme.fgSurface; Layout.fillWidth: true }
                                        Text { visible: frostedCard.sel; text: "󰄬"; font.family: Theme.fontIcon; font.pixelSize: 15; color: Theme.fgPrimaryContainer }
                                    }
                                    Text {
                                        Layout.fillWidth: true
                                        text: "Native Hyprland Kawase frosted blur with seamless xray docking across every bar edge."
                                        font.family: Theme.fontUi; font.pixelSize: 11
                                        color: frostedCard.sel ? Theme.fgPrimaryContainer : Theme.fgSurfaceVariant
                                        opacity: frostedCard.sel ? 0.85 : 1.0
                                        wrapMode: Text.WordWrap
                                    }
                                }

                                MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: ShellState.setGlassMode("frosted") }
                            }

                            // Solid Matte Card
                            Rectangle {
                                id: solidCard
                                Layout.fillWidth: true
                                implicitHeight: 96
                                radius: Theme.rLg
                                readonly property bool sel: ShellState.glassMode === "solid"
                                color: sel ? Theme.primaryContainer : Theme.tonalLow
                                Behavior on color { ColorAnimation { duration: ShellState.animMs(120) } }

                                ColumnLayout {
                                    anchors.fill: parent
                                    anchors.margins: 14
                                    spacing: 5

                                    RowLayout {
                                        spacing: 8
                                        Text { text: "󰆢"; font.family: Theme.fontIcon; font.pixelSize: 20; color: solidCard.sel ? Theme.fgPrimaryContainer : Theme.fgSurfaceVariant }
                                        Text { text: I18n.t("glassSolid"); font.family: Theme.fontUi; font.pixelSize: 14; font.weight: Font.Bold; color: solidCard.sel ? Theme.fgPrimaryContainer : Theme.fgSurface; Layout.fillWidth: true }
                                        Text { visible: solidCard.sel; text: "󰄬"; font.family: Theme.fontIcon; font.pixelSize: 15; color: Theme.fgPrimaryContainer }
                                    }
                                    Text {
                                        Layout.fillWidth: true
                                        text: "Clean opaque Material 3 matte surfaces with 0% blur overhead and razor-sharp contrast."
                                        font.family: Theme.fontUi; font.pixelSize: 11
                                        color: solidCard.sel ? Theme.fgPrimaryContainer : Theme.fgSurfaceVariant
                                        opacity: solidCard.sel ? 0.85 : 1.0
                                        wrapMode: Text.WordWrap
                                    }
                                }

                                MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: ShellState.setGlassMode("solid") }
                            }
                        }

                        // Quick Blur Preset Strip
                        RowLayout {
                            Layout.fillWidth: true
                            spacing: 6

                            Repeater {
                                model: [
                                    { id: "airy",   lbl: "Airy" },
                                    { id: "silk",   lbl: "Silk" },
                                    { id: "velvet", lbl: "Velvet" },
                                    { id: "smoked", lbl: "Smoked" },
                                    { id: "vivid",  lbl: "Vivid" },
                                    { id: "solid",  lbl: "Solid" }
                                ]

                                Rectangle {
                                    id: bpChip
                                    required property var modelData
                                    readonly property bool sel: ShellState.blurPreset === modelData.id
                                    Layout.fillWidth: true
                                    implicitHeight: 32
                                    radius: Theme.rSm
                                    color: sel ? Theme.primary : (bpM.containsMouse ? Theme.tonalHover : Theme.tonalLow)
                                    Behavior on color { ColorAnimation { duration: ShellState.animMs(100) } }

                                    Text {
                                        anchors.centerIn: parent
                                        text: bpChip.modelData.lbl
                                        font.family: Theme.fontUi
                                        font.pixelSize: 11
                                        font.weight: bpChip.sel ? Font.Bold : Font.Medium
                                        color: bpChip.sel ? Theme.contrastInk(Theme.primary) : Theme.fgSurface
                                    }

                                    MouseArea { id: bpM; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: ShellState.applyBlurPreset(bpChip.modelData.id) }
                                }
                            }
                        }

                        // Device Profile (Desktop PC vs Laptop)
                        Text { text: I18n.t("setDeviceType"); font.family: Theme.fontUi; font.pixelSize: 12; font.weight: Font.DemiBold; color: Theme.fgSurfaceVariant }

                        RowLayout {
                            Layout.fillWidth: true
                            spacing: 10

                            Repeater {
                                model: [
                                    { id: "auto",    icon: "󰁹", label: I18n.t("devAuto"),    sub: "Smart battery detection" },
                                    { id: "desktop", icon: "󰍹", label: I18n.t("devDesktop"), sub: "Clean PC mode (no battery)" },
                                    { id: "laptop",  icon: "󰌢", label: I18n.t("devLaptop"),  sub: "Battery, brightness & profiles" }
                                ]

                                Rectangle {
                                    id: devTile
                                    required property var modelData
                                    readonly property bool active: ShellState.deviceType === modelData.id
                                    Layout.fillWidth: true
                                    implicitHeight: 62
                                    radius: Theme.rMd
                                    color: active ? Theme.primaryContainer : (devM.containsMouse ? Theme.tonalHover : Theme.tonalLow)
                                    Behavior on color { ColorAnimation { duration: ShellState.animMs(100) } }

                                    RowLayout {
                                        anchors.fill: parent
                                        anchors.leftMargin: 14; anchors.rightMargin: 12
                                        spacing: 10
                                        Text { text: devTile.modelData.icon; font.family: Theme.fontIcon; font.pixelSize: 22; color: devTile.active ? Theme.fgPrimaryContainer : Theme.primary }
                                        ColumnLayout {
                                            Layout.fillWidth: true; spacing: 1
                                            Text { text: devTile.modelData.label; font.family: Theme.fontUi; font.pixelSize: 13; font.weight: Font.DemiBold; color: devTile.active ? Theme.fgPrimaryContainer : Theme.fgSurface }
                                            Text { text: devTile.modelData.sub; font.family: Theme.fontUi; font.pixelSize: 10; color: devTile.active ? Theme.fgPrimaryContainer : Theme.fgSurfaceVariant; opacity: devTile.active ? 0.8 : 1.0; elide: Text.ElideRight; Layout.fillWidth: true }
                                        }
                                    }
                                    MouseArea { id: devM; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: ShellState.setSetting("deviceType", devTile.modelData.id) }
                                }
                            }
                        }

                        // Motion Profile (Instant | Snappy | Smooth)
                        Text { text: I18n.t("setAnimSpeed"); font.family: Theme.fontUi; font.pixelSize: 12; font.weight: Font.DemiBold; color: Theme.fgSurfaceVariant }

                        SegmentedControl {
                            model: [
                                { id: "instant", icon: "󱐋", label: "Instant (0ms)" },
                                { id: "snappy",  icon: "󰓅", label: "Snappy" },
                                { id: "smooth",  icon: "󰔟", label: "Smooth" }
                            ]
                            currentValue: ShellState.animSpeed
                            onSelected: spd => ShellState.setAnimSpeed(spd)
                        }

                        Item { Layout.fillHeight: true }
                    }

                    // ------------------------------------------------------
                    // STEP 1: LIVE PREVIEW + PANEL LAYOUT + COLOR THEMES
                    // ------------------------------------------------------
                    ColumnLayout {
                        anchors.fill: parent
                        visible: wizWin.step === 1
                        spacing: 14

                        RowLayout {
                            Layout.fillWidth: true
                            spacing: 14

                            Rectangle {
                                implicitWidth: 214
                                implicitHeight: 132
                                radius: Theme.rMd
                                color: Theme.tonalLow
                                clip: true

                                readonly property bool pVert:  ShellState.barPosition === "left" || ShellState.barPosition === "right"
                                readonly property bool pCrown: ShellState.barStyle === "crown"
                                readonly property bool pAtt:   ShellState.barStyle === "attached" || pCrown
                                readonly property bool pPill:  ShellState.barStyle === "pills"

                                Rectangle {
                                    x: ShellState.barPosition === "right" ? (parent.width - width - (parent.pAtt ? 0 : 6)) : (parent.pAtt ? 0 : 6)
                                    y: ShellState.barPosition === "bottom" ? (parent.height - height - (parent.pAtt ? 0 : 6)) : (parent.pAtt ? 0 : 6)
                                    width: parent.pVert ? 15 : (parent.width - (parent.pAtt ? 0 : 12))
                                    height: parent.pVert ? (parent.height - (parent.pAtt ? 0 : 12)) : 14
                                    radius: parent.pAtt ? 0 : 7
                                    color: parent.pPill ? "transparent" : Theme.primaryContainer

                                    Rectangle {
                                        visible: parent.parent.pCrown && !parent.parent.pVert
                                        anchors.horizontalCenter: parent.horizontalCenter
                                        y: ShellState.barPosition === "bottom" ? -5 : 0
                                        width: 66; height: 19; radius: 7
                                        color: Theme.primary
                                    }

                                    Rectangle {
                                        visible: parent.parent.pPill
                                        x: 0; y: 0
                                        width: parent.parent.pVert ? parent.width : 42
                                        height: parent.parent.pVert ? 26 : 14
                                        radius: 7; color: Theme.primaryContainer
                                    }
                                    Rectangle {
                                        visible: parent.parent.pPill
                                        anchors.horizontalCenter: parent.horizontalCenter
                                        width: parent.parent.pVert ? parent.width : 54
                                        height: parent.parent.pVert ? 34 : parent.height
                                        y: parent.parent.pVert ? Math.round((parent.height - height) * 0.5) : 0
                                        radius: 7; color: Theme.primary
                                    }
                                    Rectangle {
                                        visible: parent.parent.pPill
                                        anchors.right: parent.parent.pVert ? undefined : parent.right
                                        anchors.bottom: parent.parent.pVert ? parent.bottom : undefined
                                        y: 0
                                        width: parent.parent.pVert ? parent.width : 46
                                        height: parent.parent.pVert ? 30 : 14
                                        radius: 7; color: Theme.tertiary
                                    }
                                }

                                Rectangle {
                                    anchors.horizontalCenter: parent.horizontalCenter
                                    anchors.bottom: parent.bottom
                                    anchors.bottomMargin: ShellState.barPosition === "bottom" ? 24 : 7
                                    width: 66; height: 10; radius: 5
                                    color: Theme.tonalHigh
                                }

                                Text {
                                    anchors.centerIn: parent
                                    text: "12:00"
                                    font.family: Theme.fontMono
                                    font.pixelSize: 16
                                    font.bold: true
                                    color: Theme.fgSurface
                                    opacity: 0.78
                                }
                            }

                            ColumnLayout {
                                Layout.fillWidth: true
                                spacing: 10

                                Text { text: I18n.t("setBarStyle"); font.family: Theme.fontUi; font.pixelSize: 12; font.weight: Font.DemiBold; color: Theme.fgSurfaceVariant }
                                SegmentedControl {
                                    compact: true
                                    model: [
                                        { id: "crown",    icon: "󰆤", label: I18n.t("barStyleCrown") },
                                        { id: "attached", icon: "󰜷", label: I18n.t("barStyleAttached") },
                                        { id: "floating", icon: "󰘔", label: I18n.t("barStyleFloating") },
                                        { id: "pills",    icon: "󱂬", label: I18n.t("barStylePills") }
                                    ]
                                    currentValue: ShellState.barStyle
                                    onSelected: st => ShellState.setSetting("barStyle", st)
                                }

                                Text { text: I18n.t("setBarPos"); font.family: Theme.fontUi; font.pixelSize: 12; font.weight: Font.DemiBold; color: Theme.fgSurfaceVariant }
                                SegmentedControl {
                                    compact: true
                                    model: [
                                        { id: "top",    icon: "󰁝", label: I18n.t("barPosTop") },
                                        { id: "bottom", icon: "󰁅", label: I18n.t("barPosBottom") },
                                        { id: "left",   icon: "󰁍", label: I18n.t("barPosLeft") },
                                        { id: "right",  icon: "󰁔", label: I18n.t("barPosRight") }
                                    ]
                                    currentValue: ShellState.barPosition
                                    onSelected: bp => ShellState.setSetting("barPosition", bp)
                                }
                            }
                        }

                        Text { text: I18n.t("setColorThemes"); font.family: Theme.fontUi; font.pixelSize: 12; font.weight: Font.DemiBold; color: Theme.fgSurfaceVariant }

                        GridLayout {
                            Layout.fillWidth: true
                            columns: 3
                            rowSpacing: 9
                            columnSpacing: 9

                            Repeater {
                                model: [
                                    { id: "matugen",          name: I18n.t("themeMatugenAuto"), dots: [Theme.surface, Theme.primary, Theme.secondary, Theme.tertiary] },
                                    { id: "catppuccin-mocha", name: "Catppuccin Mocha",         dots: ["#1e1e2e", "#cba6f7", "#b4befe", "#f5c2e7"] },
                                    { id: "tokyo-night",      name: "Tokyo Night",              dots: ["#1a1b26", "#7aa2f7", "#bb9af7", "#7dcfff"] },
                                    { id: "gruvbox-dark",     name: "Gruvbox Dark",             dots: ["#282828", "#fabd2f", "#8ec07c", "#fe8019"] },
                                    { id: "nord",             name: "Nord",                     dots: ["#2e3440", "#88c0d0", "#81a1c1", "#b48ead"] },
                                    { id: "rose-pine",        name: "Rosé Pine",                dots: ["#191724", "#c4a7e7", "#ebbcba", "#9ccfd8"] }
                                ]

                                Rectangle {
                                    id: wtCard
                                    required property var modelData
                                    readonly property bool active: ShellState.colorPreset === modelData.id
                                    Layout.fillWidth: true
                                    implicitHeight: 66
                                    radius: Theme.rMd
                                    color: active ? Theme.primaryContainer : (wtM.containsMouse ? Theme.tonalHover : Theme.tonalLow)
                                    Behavior on color { ColorAnimation { duration: ShellState.animMs(110) } }

                                    ColumnLayout {
                                        anchors.fill: parent
                                        anchors.margins: 10
                                        spacing: 7

                                        RowLayout {
                                            Layout.fillWidth: true
                                            spacing: 4
                                            Repeater {
                                                model: wtCard.modelData.dots
                                                Rectangle {
                                                    required property var modelData
                                                    Layout.fillWidth: true
                                                    implicitHeight: 10
                                                    radius: 5
                                                    color: modelData
                                                }
                                            }
                                        }

                                        RowLayout {
                                            Layout.fillWidth: true
                                            spacing: 4
                                            Text {
                                                text: wtCard.modelData.name
                                                font.family: Theme.fontUi
                                                font.pixelSize: 12
                                                font.weight: wtCard.active ? Font.Bold : Font.Medium
                                                color: wtCard.active ? Theme.fgPrimaryContainer : Theme.fgSurface
                                                Layout.fillWidth: true
                                                elide: Text.ElideRight
                                            }
                                            Text {
                                                visible: wtCard.active
                                                text: "󰄬"
                                                font.family: Theme.fontIcon
                                                font.pixelSize: 13
                                                color: Theme.fgPrimaryContainer
                                            }
                                        }
                                    }

                                    MouseArea { id: wtM; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: ShellState.setColorPreset(wtCard.modelData.id) }
                                }
                            }
                        }

                        Item { Layout.fillHeight: true }
                    }

                    // ------------------------------------------------------
                    // STEP 2: WEATHER + ESSENTIAL SHORTCUTS
                    // ------------------------------------------------------
                    ColumnLayout {
                        anchors.fill: parent
                        visible: wizWin.step === 2
                        spacing: 12

                        Rectangle {
                            Layout.fillWidth: true
                            implicitHeight: 62
                            radius: Theme.rMd
                            color: Theme.tonalLow

                            RowLayout {
                                anchors.fill: parent
                                anchors.leftMargin: 16; anchors.rightMargin: 16
                                spacing: 12
                                Text { text: WeatherService.icon; font.family: Theme.fontIcon; font.pixelSize: 28; color: Theme.tertiary }
                                ColumnLayout {
                                    Layout.fillWidth: true; spacing: 1
                                    Text { text: WeatherService.city + "  •  " + WeatherService.tempC + "°C"; font.family: Theme.fontUi; font.pixelSize: 15; font.weight: Font.Bold; color: Theme.fgSurface }
                                    Text { text: WeatherService.description + "  •  " + I18n.t("wind") + " " + WeatherService.windKmh + " km/h"; font.family: Theme.fontUi; font.pixelSize: 11; color: Theme.fgSurfaceVariant }
                                }
                            }
                        }

                        GridLayout {
                            Layout.fillWidth: true; columns: 6; rowSpacing: 6; columnSpacing: 6
                            Repeater {
                                model: [
                                    { city: "Gorzów Wlkp.", lat: 52.7325, lon: 15.2369 },
                                    { city: "Warsaw",       lat: 52.2297, lon: 21.0122 },
                                    { city: "Berlin",       lat: 52.5200, lon: 13.4050 },
                                    { city: "London",       lat: 51.5074, lon: -0.1278 },
                                    { city: "New York",     lat: 40.7128, lon: -74.0060 },
                                    { city: "Tokyo",        lat: 35.6762, lon: 139.6503 }
                                ]
                                Rectangle {
                                    id: cityChip
                                    required property var modelData
                                    readonly property bool active: ShellState.weatherCity === modelData.city
                                    Layout.fillWidth: true; implicitHeight: 34; radius: Theme.rSm
                                    color: active ? Theme.primary : (cityM.containsMouse ? Theme.tonalHover : Theme.tonalLow)
                                    Text { anchors.centerIn: parent; text: cityChip.modelData.city; font.family: Theme.fontUi; font.pixelSize: 11; font.weight: cityChip.active ? Font.Bold : Font.Normal; color: cityChip.active ? Theme.contrastInk(Theme.primary) : Theme.fgSurface; elide: Text.ElideRight }
                                    MouseArea { id: cityM; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: ShellState.setWeatherLocation(cityChip.modelData.city, cityChip.modelData.lat, cityChip.modelData.lon) }
                                }
                            }
                        }

                        Text { text: I18n.t("cheatTitle"); font.family: Theme.fontUi; font.pixelSize: 12; font.weight: Font.DemiBold; color: Theme.fgSurfaceVariant }

                        GridLayout {
                            Layout.fillWidth: true; columns: 2; rowSpacing: 8; columnSpacing: 10
                            Repeater {
                                model: [
                                    { k: "SUPER + R",     d: I18n.t("kbLauncher") },
                                    { k: "SUPER + Space", d: I18n.t("kbControl") },
                                    { k: "SUPER + A",     d: I18n.t("kbIsland") },
                                    { k: "SUPER + Tab",   d: I18n.t("kbOverview") },
                                    { k: "Print",         d: I18n.t("kbCapture") },
                                    { k: "SUPER + G",     d: I18n.t("kbNotes") },
                                    { k: "SUPER + W",     d: I18n.t("kbWall") },
                                    { k: "SUPER + ,",     d: I18n.t("kbSettings") }
                                ]
                                Rectangle {
                                    id: kbRow
                                    required property var modelData
                                    Layout.fillWidth: true; implicitHeight: 40; radius: Theme.rSm
                                    color: Theme.tonalLow

                                    RowLayout {
                                        anchors.fill: parent; anchors.leftMargin: 10; anchors.rightMargin: 10; spacing: 9
                                        Rectangle {
                                            implicitWidth: kLbl.implicitWidth + 14; implicitHeight: 24; radius: Theme.rXs
                                            color: Theme.primaryContainer
                                            Text { id: kLbl; anchors.centerIn: parent; text: kbRow.modelData.k; font.family: Theme.fontMono; font.pixelSize: 10; font.bold: true; color: Theme.fgPrimaryContainer }
                                        }
                                        Text { text: kbRow.modelData.d; font.family: Theme.fontUi; font.pixelSize: 11; color: Theme.fgSurface; Layout.fillWidth: true; elide: Text.ElideRight }
                                    }
                                }
                            }
                        }

                        Item { Layout.fillHeight: true }
                    }
                }

                // ======================================================
                // FOOTER NAVIGATION BAR
                // ======================================================
                RowLayout {
                    Layout.fillWidth: true
                    spacing: 10

                    Rectangle {
                        visible: wizWin.step > 0
                        implicitWidth: backRow.implicitWidth + 28
                        implicitHeight: 42
                        radius: Theme.rMd
                        color: backM.containsMouse ? Theme.tonalHover : Theme.tonalMid
                        RowLayout {
                            id: backRow; anchors.centerIn: parent; spacing: 7
                            Text { text: "󰁍"; font.family: Theme.fontIcon; font.pixelSize: 14; color: Theme.fgSurface }
                            Text { text: I18n.t("welcomeBack"); font.family: Theme.fontUi; font.pixelSize: 13; font.weight: Font.Medium; color: Theme.fgSurface }
                        }
                        MouseArea { id: backM; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: wizWin.step -= 1 }
                    }

                    Rectangle {
                        visible: wizWin.step === 2
                        implicitWidth: setRow.implicitWidth + 26
                        implicitHeight: 42
                        radius: Theme.rMd
                        color: setM.containsMouse ? Theme.tonalHover : Theme.tonalMid
                        RowLayout {
                            id: setRow; anchors.centerIn: parent; spacing: 7
                            Text { text: "󰒓"; font.family: Theme.fontIcon; font.pixelSize: 14; color: Theme.primary }
                            Text { text: I18n.t("settingsTitle"); font.family: Theme.fontUi; font.pixelSize: 12; font.weight: Font.Medium; color: Theme.fgSurface }
                        }
                        MouseArea {
                            id: setM; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor
                            onClicked: {
                                ShellState.finishWelcome();
                                ShellState.toggleSettings(0);
                            }
                        }
                    }

                    Item { Layout.fillWidth: true }

                    Rectangle {
                        implicitWidth: nextRow.implicitWidth + 34
                        implicitHeight: 42
                        radius: Theme.rMd
                        color: Theme.primary
                        scale: nextM.pressed ? 0.96 : 1.0
                        Behavior on scale { NumberAnimation { duration: ShellState.animMs(90) } }
                        RowLayout {
                            id: nextRow; anchors.centerIn: parent; spacing: 7
                            Text { visible: wizWin.step >= 2; text: "󰄬"; font.family: Theme.fontIcon; font.pixelSize: 14; color: Theme.contrastInk(Theme.primary) }
                            Text { text: wizWin.step < 2 ? I18n.t("welcomeNext") : I18n.t("welcomeFinish"); font.family: Theme.fontUi; font.pixelSize: 13; font.weight: Font.Bold; color: Theme.contrastInk(Theme.primary) }
                            Text { visible: wizWin.step < 2; text: "󰁔"; font.family: Theme.fontIcon; font.pixelSize: 14; color: Theme.contrastInk(Theme.primary) }
                        }
                        MouseArea {
                            id: nextM; anchors.fill: parent; cursorShape: Qt.PointingHandCursor
                            onClicked: {
                                if (wizWin.step < 2) wizWin.step += 1;
                                else ShellState.finishWelcome();
                            }
                        }
                    }
                }
            }
        }
    }
}
