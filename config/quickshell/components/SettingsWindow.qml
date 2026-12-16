import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Wayland
import "../services"

PanelWindow {
    id: win

    // 10-Tab Vitrum Settings window in Liquid Glass + Material You style
    WlrLayershell.namespace: "quickshell-glass-settings"
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.keyboardFocus: WlrKeyboardFocus.OnDemand
    exclusionMode: ExclusionMode.Ignore

    implicitWidth: 924
    implicitHeight: 628
    color: "transparent"

    readonly property real winScreenX: Math.round(((screen ? screen.width : 1920) - win.width) / 2)
    readonly property real winScreenY: Math.round(((screen ? screen.height : 1080) - win.height) / 2)

    VitrumBackdrop {
        id: settingsBackdrop
        screen: win.screen
        active: true
        captureWindows: true
        refreshMs: 450
        regionX: win.winScreenX - 44
        regionY: win.winScreenY - 44
        regionW: win.width + 88
        regionH: win.height + 88
    }

    property bool entered: false
    property string wifiPasswordSsid: ""
    property int barSubTab: 0 // 0 = Top Bar, 1 = Dock & Apps, 2 = Control Center
    property string dockAppQuery: ""

    readonly property var availableDockApps: {
        const q = dockAppQuery.trim().toLowerCase();
        const all = [...DesktopEntries.applications.values].filter(a => a && !a.noDisplay && a.name);
        const filtered = q.length === 0
            ? all
            : all.filter(a =>
                (a.name || "").toLowerCase().includes(q) ||
                (a.id || "").toLowerCase().includes(q) ||
                (a.genericName || "").toLowerCase().includes(q)
            );
        filtered.sort((a, b) => a.name.localeCompare(b.name));
        return filtered.slice(0, 32);
    }

    Component.onCompleted: {
        Qt.callLater(() => { entered = true; });
        if (ShellState.settingsTab === 7) {
            NetworkService.refreshWifi(false);
            NetworkService.refreshBt();
        }
    }

    Connections {
        target: ShellState
        function onSettingsTabChanged() {
            tabRevealAnim.restart();
            settingsFlick.contentY = 0;
            if (ShellState.settingsTab === 7) {
                NetworkService.refreshWifi(false);
                NetworkService.refreshBt();
            }
        }
    }

    onBarSubTabChanged: {
        tabRevealAnim.restart();
        settingsFlick.contentY = 0;
    }

    readonly property var navItems: [
        { icon: "󰂵", label: I18n.t("setTabGlass") },    // 0
        { icon: "󰸉", label: I18n.t("setTabTheme") },    // 1
        { icon: "󰘮", label: I18n.t("setTabBar") },      // 2
        { icon: "󰖲", label: I18n.t("setTabWidgets") },  // 3
        { icon: "󰕾", label: I18n.t("setTabAudio") },    // 4
        { icon: "󰺢", label: I18n.t("setTabEq") },       // 5
        { icon: "󰍹", label: I18n.t("setTabDisplay") },  // 6
        { icon: "󰖩", label: I18n.t("setTabNetwork") },  // 7
        { icon: "󰖐", label: I18n.t("setTabWeather") },  // 8
        { icon: ShellState.distroIcon, label: I18n.t("setTabSystem") } // 9
    ]

    FocusScope {
        anchors.fill: parent
        focus: true
        Keys.onEscapePressed: ShellState.closeAll()

        GlassPill {
            backdrop: settingsBackdrop
            screenX: win.winScreenX + x
            screenY: win.winScreenY + y
            dropShadow: true
            shadowPad: 10
            refractTintAlpha: Theme.isDark ? 0.34 : 0.40
            anchors.centerIn: parent
            width: 900
            height: 604
            cornerRadius: 28

            opacity: win.entered ? 1.0 : 0.0
            scale: win.entered ? 1.0 : 0.94

            Behavior on opacity { NumberAnimation { duration: ShellState.animMs(170); easing.type: Easing.OutCubic } }
            Behavior on scale { NumberAnimation { duration: ShellState.animMs(260); easing.type: Easing.OutBack; easing.overshoot: 0.6 } }

            RowLayout {
                anchors.fill: parent
                anchors.margins: 18
                spacing: 16

                // ======================================================
                // LEFT NAVIGATION SIDEBAR (10 clean sections)
                // ======================================================
                Rectangle {
                    Layout.preferredWidth: 218
                    Layout.fillHeight: true
                    radius: 20
                    color: Qt.rgba(Theme.surfaceContainerHigh.r, Theme.surfaceContainerHigh.g, Theme.surfaceContainerHigh.b, Theme.isDark ? 0.24 : 0.34)
                    border.width: 1
                    border.color: Qt.rgba(1, 1, 1, Theme.isDark ? 0.12 : 0.35)

                    ColumnLayout {
                        anchors.fill: parent
                        anchors.margins: 12
                        spacing: 4

                        RowLayout {
                            Layout.fillWidth: true
                            Layout.bottomMargin: 6
                            spacing: 8

                            Text { text: "󰒓"; font.family: Theme.fontIcon; font.pixelSize: 20; color: Theme.primary }
                            Text {
                                text: I18n.t("settingsTitle")
                                font.family: Theme.fontUi
                                font.pixelSize: 15
                                font.weight: Font.Bold
                                color: Theme.fgSurface
                                Layout.fillWidth: true
                                elide: Text.ElideRight
                            }
                        }

                        Repeater {
                            model: win.navItems

                            delegate: Rectangle {
                                id: navBtn
                                required property var modelData
                                required property int index
                                readonly property bool active: ShellState.settingsTab === index

                                Layout.fillWidth: true
                                implicitHeight: 37
                                radius: 13
                                color: active
                                    ? Qt.rgba(Theme.primaryContainer.r, Theme.primaryContainer.g, Theme.primaryContainer.b, 0.72)
                                    : (navMouse.containsMouse
                                        ? Qt.rgba(Theme.surfaceContainerHigh.r, Theme.surfaceContainerHigh.g, Theme.surfaceContainerHigh.b, 0.45)
                                        : "transparent")
                                border.width: active ? 1 : 0
                                border.color: Qt.rgba(Theme.primary.r, Theme.primary.g, Theme.primary.b, 0.65)
                                Behavior on color { ColorAnimation { duration: 150 } }

                                RowLayout {
                                    anchors.fill: parent
                                    anchors.leftMargin: 11
                                    anchors.rightMargin: 11
                                    spacing: 10

                                    Text {
                                        text: navBtn.modelData.icon
                                        font.family: Theme.fontIcon
                                        font.pixelSize: 15
                                        color: navBtn.active ? Theme.primary : Theme.fgSurfaceVariant
                                    }
                                    Text {
                                        text: navBtn.modelData.label
                                        font.family: Theme.fontUi
                                        font.pixelSize: 12
                                        font.weight: navBtn.active ? Font.DemiBold : Font.Medium
                                        color: navBtn.active ? Theme.fgPrimaryContainer : Theme.fgSurface
                                        Layout.fillWidth: true
                                        elide: Text.ElideRight
                                    }
                                }

                                MouseArea {
                                    id: navMouse
                                    anchors.fill: parent
                                    hoverEnabled: true
                                    cursorShape: Qt.PointingHandCursor
                                    onClicked: ShellState.settingsTab = navBtn.index
                                }
                            }
                        }

                        Item { Layout.fillHeight: true }

                        // Bottom version badge
                        Rectangle {
                            Layout.fillWidth: true
                            implicitHeight: 32
                            radius: 12
                            color: Qt.rgba(Theme.primary.r, Theme.primary.g, Theme.primary.b, 0.14)

                            RowLayout {
                                anchors.centerIn: parent
                                spacing: 6
                                Text { text: ShellState.distroIcon; font.family: Theme.fontIcon; font.pixelSize: 13; color: Theme.primary }
                                Text { text: "Vitrum • Hyprland Lua"; font.family: Theme.fontMono; font.pixelSize: 10; color: Theme.fgSurfaceVariant }
                            }
                        }
                    }
                }

                // ======================================================
                // RIGHT TAB CONTENT
                // ======================================================
                ColumnLayout {
                    Layout.fillWidth: true
                    Layout.fillHeight: true
                    spacing: 12

                    RowLayout {
                        Layout.fillWidth: true

                        Text {
                            text: win.navItems[ShellState.settingsTab] ? win.navItems[ShellState.settingsTab].icon : ""
                            font.family: Theme.fontIcon
                            font.pixelSize: 20
                            color: Theme.primary
                            Layout.rightMargin: 6
                        }

                        Text {
                            text: win.navItems[ShellState.settingsTab] ? win.navItems[ShellState.settingsTab].label : ""
                            font.family: Theme.fontUi
                            font.pixelSize: 18
                            font.weight: Font.Bold
                            color: Theme.fgSurface
                            Layout.fillWidth: true
                        }

                        GlassPill {
                            implicitWidth: 32
                            implicitHeight: 32
                            cornerRadius: 16
                            interactive: true

                            Text { anchors.centerIn: parent; text: "󰅖"; font.family: Theme.fontIcon; font.pixelSize: 14; color: Theme.fgSurface }
                            MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: ShellState.closeAll() }
                        }
                    }

                    Rectangle { Layout.fillWidth: true; height: 1; color: Theme.glassBorder; opacity: 0.45 }

                    Flickable {
                        id: settingsFlick
                        Layout.fillWidth: true
                        Layout.fillHeight: true
                        contentWidth: width
                        contentHeight: stackCol.implicitHeight + 16
                        clip: true
                        boundsBehavior: Flickable.StopAtBounds

                        ParallelAnimation {
                            id: tabRevealAnim
                            NumberAnimation { target: stackCol; property: "opacity"; from: 0.0; to: 1.0; duration: ShellState.animMs(190); easing.type: Easing.OutCubic }
                            NumberAnimation { target: stackCol; property: "y";       from: 10;  to: 0;   duration: ShellState.animMs(220); easing.type: Easing.OutExpo }
                        }

                        ColumnLayout {
                            id: stackCol
                            width: parent.width
                            spacing: 14

                            // ------------------------------------------
                            // TAB 0: GLASS & LAYOUT
                            // ------------------------------------------
                            ColumnLayout {
                                visible: ShellState.settingsTab === 0
                                Layout.fillWidth: true
                                spacing: 14

                                RowLayout {
                                    Layout.fillWidth: true
                                    spacing: 8

                                    Repeater {
                                        model: [
                                            { id: "frosted", icon: "󰂵", label: I18n.t("glassSilk") },
                                            { id: "prism",   icon: "󰖨", label: I18n.t("glassPrism") },
                                            { id: "optical", icon: "󰈈", label: I18n.t("glassOptical") }
                                        ]

                                        GlassPill {
                                            required property var modelData
                                            Layout.fillWidth: true
                                            implicitHeight: 48
                                            cornerRadius: 16
                                            interactive: true
                                            active: ShellState.glassMode === modelData.id

                                            RowLayout {
                                                anchors.centerIn: parent
                                                spacing: 7
                                                Text { text: parent.parent.modelData.icon; font.family: Theme.fontIcon; font.pixelSize: 17; color: parent.parent.active ? Theme.fgPrimaryContainer : Theme.primary }
                                                Text { text: parent.parent.modelData.label; font.family: Theme.fontUi; font.pixelSize: 12; font.weight: parent.parent.active ? Font.DemiBold : Font.Normal; color: parent.parent.active ? Theme.fgPrimaryContainer : Theme.fgSurface }
                                            }
                                            MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: ShellState.setGlassMode(parent.modelData.id) }
                                        }
                                    }
                                }

                                // One-Click Liquid Glass Presets
                                Text { text: I18n.t("setGlassPresets"); font.family: Theme.fontUi; font.pixelSize: 12; font.weight: Font.Medium; color: Theme.fgSurfaceVariant }

                                RowLayout {
                                    Layout.fillWidth: true
                                    spacing: 8

                                    Repeater {
                                        model: [
                                            { id: "crystal",   icon: "󰖨", label: I18n.t("presetCrystal") },
                                            { id: "signature", icon: "󰂵", label: I18n.t("presetSignature") },
                                            { id: "obsidian",  icon: "󰖔", label: I18n.t("presetObsidian") },
                                            { id: "ice",       icon: "󰜗", label: I18n.t("presetIce") }
                                        ]

                                        GlassPill {
                                            required property var modelData
                                            Layout.fillWidth: true
                                            implicitHeight: 38
                                            cornerRadius: 14
                                            interactive: true

                                            RowLayout {
                                                anchors.centerIn: parent
                                                spacing: 6
                                                Text { text: parent.parent.modelData.icon; font.family: Theme.fontIcon; font.pixelSize: 14; color: Theme.primary }
                                                Text { text: parent.parent.modelData.label; font.family: Theme.fontUi; font.pixelSize: 11; font.weight: Font.Medium; color: Theme.fgSurface }
                                            }
                                            MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: ShellState.applyGlassPreset(parent.modelData.id) }
                                        }
                                    }
                                }

                                SettingSlider {
                                    Layout.fillWidth: true
                                    visible: ShellState.glassMode !== "frosted"
                                    label: I18n.t("setRefraction")
                                    from: 0; to: 26; step: 1; suffix: " px"
                                    value: ShellState.refraction
                                    onChangedValue: v => ShellState.setAppearanceNumber("refraction", v)
                                }

                                SettingSlider {
                                    Layout.fillWidth: true
                                    visible: ShellState.glassMode !== "frosted"
                                    label: I18n.t("setBulb")
                                    from: 6; to: 36; step: 1; suffix: " px"
                                    value: ShellState.bulb
                                    onChangedValue: v => ShellState.setAppearanceNumber("bulb", v)
                                }

                                SettingSlider {
                                    Layout.fillWidth: true
                                    label: I18n.t("setBlurSize")
                                    from: 1; to: 14; step: 1
                                    value: ShellState.blurSize
                                    onChangedValue: v => ShellState.setAppearanceNumber("blurSize", v)
                                }

                                SettingSlider {
                                    Layout.fillWidth: true
                                    label: I18n.t("setGlassTint")
                                    from: 0.08; to: 0.60; step: 0.02; isPercent: true
                                    value: ShellState.glassTint
                                    onChangedValue: v => ShellState.setGlassProp("glassTint", v)
                                }

                                SettingSlider {
                                    Layout.fillWidth: true
                                    visible: ShellState.glassMode === "prism"
                                    label: I18n.t("setGlassDispersion")
                                    from: 0.0; to: 1.0; step: 0.05; isPercent: true
                                    value: ShellState.glassDispersion
                                    onChangedValue: v => ShellState.setGlassProp("glassDispersion", v)
                                }

                                SettingSlider {
                                    Layout.fillWidth: true
                                    label: I18n.t("setGlassRim")
                                    from: 0.0; to: 1.5; step: 0.05; isPercent: true
                                    value: ShellState.glassRim
                                    onChangedValue: v => ShellState.setGlassProp("glassRim", v)
                                }

                                SettingSlider {
                                    Layout.fillWidth: true
                                    visible: ShellState.glassMode === "prism"
                                    label: I18n.t("setGlassVibrancy")
                                    from: 0.85; to: 1.60; step: 0.05; isPercent: true
                                    value: ShellState.glassVibrancy
                                    onChangedValue: v => ShellState.setGlassProp("glassVibrancy", v)
                                }

                                // Adaptive Corner Light Rim toggle (macOS Tahoe diagonal corner luminescence)
                                GlassPill {
                                    visible: ShellState.glassMode === "prism"
                                    Layout.fillWidth: true
                                    implicitHeight: 50
                                    cornerRadius: 16
                                    interactive: true
                                    active: ShellState.glassCornerRim

                                    RowLayout {
                                        anchors.fill: parent
                                        anchors.leftMargin: 14
                                        anchors.rightMargin: 14
                                        spacing: 10

                                        Text { text: "󰃟"; font.family: Theme.fontIcon; font.pixelSize: 17; color: ShellState.glassCornerRim ? Theme.fgPrimaryContainer : Theme.primary }
                                        ColumnLayout {
                                            Layout.fillWidth: true
                                            spacing: 1
                                            Text { text: I18n.t("setGlassCornerRim"); font.family: Theme.fontUi; font.pixelSize: 12; font.weight: Font.DemiBold; color: ShellState.glassCornerRim ? Theme.fgPrimaryContainer : Theme.fgSurface }
                                            Text { text: I18n.t("setGlassCornerRimHint"); font.family: Theme.fontUi; font.pixelSize: 10; color: ShellState.glassCornerRim ? Theme.fgPrimaryContainer : Theme.fgSurfaceVariant; opacity: 0.82 }
                                        }
                                        Rectangle {
                                            implicitWidth: 38; implicitHeight: 22; radius: 11
                                            color: ShellState.glassCornerRim ? Theme.primary : Qt.rgba(Theme.fgSurfaceVariant.r, Theme.fgSurfaceVariant.g, Theme.fgSurfaceVariant.b, 0.28)
                                            Rectangle {
                                                width: 16; height: 16; radius: 8
                                                y: 3
                                                x: ShellState.glassCornerRim ? 19 : 3
                                                color: "#ffffff"
                                                Behavior on x { NumberAnimation { duration: ShellState.animMs(160); easing.type: Easing.OutBack } }
                                            }
                                        }
                                    }

                                    MouseArea {
                                        anchors.fill: parent
                                        cursorShape: Qt.PointingHandCursor
                                        onClicked: ShellState.setGlassProp("glassCornerRim", !ShellState.glassCornerRim)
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
                                    from: 0; to: 26; step: 1; suffix: " px"
                                    value: ShellState.gapsOut
                                    onChangedValue: v => ShellState.setAppearanceNumber("gapsOut", v)
                                }

                                SettingSlider {
                                    Layout.fillWidth: true
                                    label: I18n.t("setGapsIn")
                                    from: 0; to: 18; step: 1; suffix: " px"
                                    value: ShellState.gapsIn
                                    onChangedValue: v => ShellState.setAppearanceNumber("gapsIn", v)
                                }

                                SettingSlider {
                                    Layout.fillWidth: true
                                    label: I18n.t("setOpacity")
                                    from: 0.75; to: 1.00; step: 0.01; isPercent: true
                                    value: ShellState.activeOpacity
                                    onChangedValue: v => ShellState.setAppearanceNumber("activeOpacity", v)
                                }

                                Rectangle { Layout.fillWidth: true; height: 1; color: Theme.glassBorder; opacity: 0.40 }

                                Text { text: I18n.t("setAnimSpeed"); font.family: Theme.fontUi; font.pixelSize: 12; font.weight: Font.Medium; color: Theme.fgSurfaceVariant }

                                RowLayout {
                                    Layout.fillWidth: true
                                    spacing: 8

                                    Repeater {
                                        model: [
                                            { id: "fast",    icon: "󱐋", label: I18n.t("animFast") },
                                            { id: "normal",  icon: "󰓅", label: I18n.t("animNormal") },
                                            { id: "relaxed", icon: "󰔟", label: I18n.t("animRelaxed") }
                                        ]

                                        GlassPill {
                                            required property var modelData
                                            Layout.fillWidth: true
                                            implicitHeight: 40
                                            cornerRadius: 15
                                            interactive: true
                                            active: ShellState.animSpeed === modelData.id

                                            RowLayout {
                                                anchors.centerIn: parent
                                                spacing: 6
                                                Text { text: parent.parent.modelData.icon; font.family: Theme.fontIcon; font.pixelSize: 15; color: parent.parent.active ? Theme.fgPrimaryContainer : Theme.fgSurfaceVariant }
                                                Text { text: parent.parent.modelData.label; font.family: Theme.fontUi; font.pixelSize: 12; font.weight: parent.parent.active ? Font.DemiBold : Font.Normal; color: parent.parent.active ? Theme.fgPrimaryContainer : Theme.fgSurface }
                                            }
                                            MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: ShellState.setAnimSpeed(parent.modelData.id) }
                                        }
                                    }
                                }

                                GlassPill {
                                    implicitWidth: resetLbl.implicitWidth + 28
                                    implicitHeight: 36
                                    cornerRadius: 18
                                    interactive: true

                                    Text { id: resetLbl; anchors.centerIn: parent; text: "󰑐  " + I18n.t("setReset"); font.family: Theme.fontUi; font.pixelSize: 12; color: Theme.fgSurface }
                                    MouseArea {
                                        anchors.fill: parent
                                        cursorShape: Qt.PointingHandCursor
                                        onClicked: {
                                            ShellState.glassMode = "prism";
                                            ShellState.liquidGlass = true;
                                            ShellState.refraction = 14;
                                            ShellState.bulb = 22;
                                            ShellState.blurSize = 5;
                                            ShellState.glassTint = 0.22;
                                            ShellState.glassDispersion = 0.55;
                                            ShellState.glassRim = 0.90;
                                            ShellState.glassVibrancy = 1.26;
                                            ShellState.glassCornerRim = false;
                                            ShellState.rounding = 18;
                                            ShellState.gapsOut = 12;
                                            ShellState.gapsIn = 6;
                                            ShellState.activeOpacity = 0.94;
                                            ShellState.animSpeed = "normal";
                                            ShellState.applyHyprAppearance();
                                            Quickshell.execDetached(["hyprctl", "reload"]);
                                        }
                                    }
                                }
                            }

                            // ------------------------------------------
                            // TAB 1: THEME & WALLPAPERS
                            // ------------------------------------------
                            ColumnLayout {
                                visible: ShellState.settingsTab === 1
                                Layout.fillWidth: true
                                spacing: 14

                                RowLayout {
                                    Layout.fillWidth: true
                                    spacing: 10

                                    GlassPill {
                                        Layout.fillWidth: true
                                        implicitHeight: 48
                                        cornerRadius: 16
                                        interactive: true
                                        active: Theme.isDark

                                        RowLayout {
                                            anchors.centerIn: parent
                                            spacing: 8
                                            Text { text: "󰖔"; font.family: Theme.fontIcon; font.pixelSize: 18; color: Theme.primary }
                                            Text { text: I18n.t("darkMode"); font.family: Theme.fontUi; font.pixelSize: 13; font.weight: Font.DemiBold; color: Theme.fgSurface }
                                        }
                                        MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: { if (!Theme.isDark) ShellState.toggleMode(); } }
                                    }

                                    GlassPill {
                                        Layout.fillWidth: true
                                        implicitHeight: 48
                                        cornerRadius: 16
                                        interactive: true
                                        active: !Theme.isDark

                                        RowLayout {
                                            anchors.centerIn: parent
                                            spacing: 8
                                            Text { text: "󰖙"; font.family: Theme.fontIcon; font.pixelSize: 18; color: Theme.primary }
                                            Text { text: I18n.t("lightMode"); font.family: Theme.fontUi; font.pixelSize: 13; font.weight: Font.DemiBold; color: Theme.fgSurface }
                                        }
                                        MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: { if (Theme.isDark) ShellState.toggleMode(); } }
                                    }
                                }

                                // Built-in Color Theme Presets (Matugen Auto + 9 curated palettes)
                                Text { text: I18n.t("setColorThemes"); font.family: Theme.fontUi; font.pixelSize: 12; font.weight: Font.Medium; color: Theme.fgSurfaceVariant }

                                GridLayout {
                                    Layout.fillWidth: true
                                    columns: 2
                                    rowSpacing: 8
                                    columnSpacing: 8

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

                                        GlassPill {
                                            id: themeCard
                                            required property var modelData
                                            Layout.fillWidth: true
                                            implicitHeight: 50
                                            cornerRadius: 15
                                            interactive: true
                                            active: ShellState.colorPreset === modelData.id

                                            RowLayout {
                                                anchors.fill: parent
                                                anchors.leftMargin: 12; anchors.rightMargin: 12
                                                spacing: 10

                                                // 4-dot palette preview
                                                Row {
                                                    spacing: 4
                                                    Repeater {
                                                        model: themeCard.modelData.dots
                                                        Rectangle {
                                                            required property var modelData
                                                            width: 11; height: 11; radius: 5.5
                                                            color: modelData
                                                            border.width: 1
                                                            border.color: Qt.rgba(1, 1, 1, 0.35)
                                                        }
                                                    }
                                                }

                                                ColumnLayout {
                                                    Layout.fillWidth: true
                                                    spacing: 1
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
                                                        color: themeCard.active ? Theme.primary : Theme.fgSurfaceVariant
                                                    }
                                                }

                                                Text {
                                                    visible: themeCard.active
                                                    text: "󰄬"
                                                    font.family: Theme.fontIcon
                                                    font.pixelSize: 14
                                                    color: Theme.primary
                                                }
                                            }

                                            MouseArea {
                                                anchors.fill: parent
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

                                Rectangle { Layout.fillWidth: true; height: 1; color: Theme.glassBorder; opacity: 0.40 }

                                Text { text: I18n.t("paletteTitle"); font.family: Theme.fontUi; font.pixelSize: 12; font.weight: Font.Medium; color: Theme.fgSurfaceVariant }

                                RowLayout {
                                    Layout.fillWidth: true
                                    spacing: 8

                                    Repeater {
                                        model: [
                                            { id: "scheme-tonal-spot", label: "Tonal" },
                                            { id: "scheme-vibrant",    label: "Vibrant" },
                                            { id: "scheme-expressive", label: "Expressive" },
                                            { id: "scheme-fidelity",   label: "Fidelity" },
                                            { id: "scheme-monochrome", label: "Mono" }
                                        ]

                                        GlassPill {
                                            required property var modelData
                                            Layout.fillWidth: true
                                            implicitHeight: 38
                                            cornerRadius: 16
                                            interactive: true
                                            active: ShellState.colorPreset === "matugen" && ShellState.scheme === modelData.id

                                            Text {
                                                anchors.centerIn: parent
                                                text: parent.modelData.label
                                                font.family: Theme.fontUi
                                                font.pixelSize: 12
                                                font.weight: parent.active ? Font.DemiBold : Font.Normal
                                                color: parent.active ? Theme.fgPrimaryContainer : Theme.fgSurface
                                            }
                                            MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: ShellState.setScheme(parent.modelData.id) }
                                        }
                                    }
                                }

                                // Material You color swatches preview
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
                                            spacing: 5

                                            Rectangle {
                                                Layout.fillWidth: true
                                                implicitHeight: 44
                                                radius: 14
                                                color: parent.modelData.col
                                                border.width: 1
                                                border.color: Qt.rgba(1, 1, 1, 0.25)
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

                                GlassPill {
                                    Layout.fillWidth: true
                                    implicitHeight: 46
                                    cornerRadius: 16
                                    interactive: true

                                    RowLayout {
                                        anchors.centerIn: parent
                                        spacing: 8
                                        Text { text: "󰸉"; font.family: Theme.fontIcon; font.pixelSize: 18; color: Theme.tertiary }
                                        Text { text: I18n.t("wallpapers") + " (3D Carousel & Wallhaven)"; font.family: Theme.fontUi; font.pixelSize: 13; font.weight: Font.DemiBold; color: Theme.fgSurface }
                                    }
                                    MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: ShellState.toggleWallpaperPicker() }
                                }

                                Rectangle { Layout.fillWidth: true; height: 1; color: Theme.glassBorder; opacity: 0.40 }

                                // Slideshow & Day/Night Theme schedule
                                Repeater {
                                    model: [
                                        { prop: "slideshowEnabled",  label: I18n.t("setSlideshow"),    val: ShellState.slideshowEnabled },
                                        { prop: "autoThemeSchedule", label: I18n.t("setAutoDayNight"), val: ShellState.autoThemeSchedule }
                                    ]

                                    GlassPill {
                                        required property var modelData
                                        Layout.fillWidth: true
                                        implicitHeight: 46
                                        cornerRadius: 16
                                        interactive: true
                                        active: modelData.val

                                        RowLayout {
                                            anchors.fill: parent
                                            anchors.leftMargin: 16; anchors.rightMargin: 16

                                            Text {
                                                text: parent.parent.modelData.label
                                                font.family: Theme.fontUi
                                                font.pixelSize: 12
                                                color: parent.parent.modelData.val ? Theme.fgPrimaryContainer : Theme.fgSurface
                                                Layout.fillWidth: true
                                            }

                                            Rectangle {
                                                width: 42; height: 24; radius: 12
                                                color: parent.parent.modelData.val ? Theme.primary : Qt.rgba(Theme.fgSurfaceVariant.r, Theme.fgSurfaceVariant.g, Theme.fgSurfaceVariant.b, 0.30)

                                                Rectangle {
                                                    anchors.verticalCenter: parent.verticalCenter
                                                    x: parent.parent.parent.modelData.val ? 21 : 3
                                                    width: 18; height: 18; radius: 9
                                                    color: parent.parent.parent.modelData.val ? Theme.fgPrimary : Theme.fgSurface
                                                    Behavior on x { NumberAnimation { duration: 150; easing.type: Easing.OutCubic } }
                                                }
                                            }
                                        }

                                        MouseArea {
                                            anchors.fill: parent
                                            cursorShape: Qt.PointingHandCursor
                                            onClicked: {
                                                ShellState.setSetting(parent.modelData.prop, !parent.modelData.val);
                                                if (parent.modelData.prop === "autoThemeSchedule") ShellState.checkDayNightSchedule();
                                            }
                                        }
                                    }
                                }

                                RowLayout {
                                    visible: ShellState.slideshowEnabled
                                    Layout.fillWidth: true
                                    spacing: 8

                                    Repeater {
                                        model: [15, 30, 60, 120]

                                        GlassPill {
                                            required property int modelData
                                            Layout.fillWidth: true
                                            implicitHeight: 34
                                            cornerRadius: 14
                                            interactive: true
                                            active: ShellState.slideshowMinutes === modelData

                                            Text {
                                                anchors.centerIn: parent
                                                text: parent.modelData + " min"
                                                font.family: Theme.fontMono
                                                font.pixelSize: 11
                                                font.bold: parent.active
                                                color: parent.active ? Theme.fgPrimaryContainer : Theme.fgSurface
                                            }
                                            MouseArea {
                                                anchors.fill: parent
                                                cursorShape: Qt.PointingHandCursor
                                                onClicked: ShellState.setSetting("slideshowMinutes", parent.modelData)
                                            }
                                        }
                                    }

                                    GlassPill {
                                        implicitWidth: nextWallLbl.implicitWidth + 22
                                        implicitHeight: 34
                                        cornerRadius: 14
                                        interactive: true
                                        Text { id: nextWallLbl; anchors.centerIn: parent; text: "󰑐 " + I18n.t("setSlideshowNext"); font.family: Theme.fontUi; font.pixelSize: 11; color: Theme.primary }
                                        MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: ShellState.nextRandomWallpaper() }
                                    }
                                }
                            }

                            // ------------------------------------------
                            // TAB 2: TOP BAR, DOCK & CONTROL CENTER
                            // ------------------------------------------
                            ColumnLayout {
                                visible: ShellState.settingsTab === 2
                                Layout.fillWidth: true
                                spacing: 14

                                // Sub-tab switcher: [ Top Bar | Dock & Apps | Control Center ]
                                RowLayout {
                                    Layout.fillWidth: true
                                    spacing: 8

                                    Repeater {
                                        model: [
                                            { idx: 0, icon: "󰘔", label: I18n.t("subTabBar") },
                                            { idx: 1, icon: "󱂬", label: I18n.t("subTabDock") },
                                            { idx: 2, icon: "󰘮", label: I18n.t("subTabCc") }
                                        ]

                                        GlassPill {
                                            required property var modelData
                                            Layout.fillWidth: true
                                            implicitHeight: 40
                                            cornerRadius: 15
                                            interactive: true
                                            active: win.barSubTab === modelData.idx

                                            RowLayout {
                                                anchors.centerIn: parent
                                                spacing: 6
                                                Text {
                                                    text: parent.parent.modelData.icon
                                                    font.family: Theme.fontIcon
                                                    font.pixelSize: 15
                                                    color: parent.parent.active ? Theme.fgPrimaryContainer : Theme.fgSurfaceVariant
                                                }
                                                Text {
                                                    text: parent.parent.modelData.label
                                                    font.family: Theme.fontUi
                                                    font.pixelSize: 12
                                                    font.weight: parent.parent.active ? Font.DemiBold : Font.Normal
                                                    color: parent.parent.active ? Theme.fgPrimaryContainer : Theme.fgSurface
                                                }
                                            }
                                            MouseArea {
                                                anchors.fill: parent
                                                cursorShape: Qt.PointingHandCursor
                                                onClicked: win.barSubTab = parent.modelData.idx
                                            }
                                        }
                                    }
                                }

                                // ---- SUB-TAB 0: TOP BAR ----
                                ColumnLayout {
                                    visible: win.barSubTab === 0
                                    Layout.fillWidth: true
                                    spacing: 14

                                    // Panel Style: Pills | Floating Unified | Attached Edge
                                    Text { text: I18n.t("setBarStyle"); font.family: Theme.fontUi; font.pixelSize: 12; font.weight: Font.Medium; color: Theme.fgSurfaceVariant }

                                    RowLayout {
                                        Layout.fillWidth: true
                                        spacing: 8

                                        Repeater {
                                            model: [
                                                { id: "pills",    icon: "󱂬", label: I18n.t("barStylePills") },
                                                { id: "floating", icon: "󰘔", label: I18n.t("barStyleFloating") },
                                                { id: "attached", icon: "󰜷", label: I18n.t("barStyleAttached") }
                                            ]

                                            GlassPill {
                                                required property var modelData
                                                Layout.fillWidth: true
                                                implicitHeight: 48
                                                cornerRadius: 16
                                                interactive: true
                                                active: ShellState.barStyle === modelData.id

                                                RowLayout {
                                                    anchors.centerIn: parent
                                                    spacing: 7
                                                    Text {
                                                        text: parent.parent.modelData.icon
                                                        font.family: Theme.fontIcon
                                                        font.pixelSize: 16
                                                        color: parent.parent.active ? Theme.fgPrimaryContainer : Theme.fgSurfaceVariant
                                                    }
                                                    Text {
                                                        text: parent.parent.modelData.label
                                                        font.family: Theme.fontUi
                                                        font.pixelSize: 12
                                                        font.weight: parent.parent.active ? Font.DemiBold : Font.Normal
                                                        color: parent.parent.active ? Theme.fgPrimaryContainer : Theme.fgSurface
                                                    }
                                                }
                                                MouseArea {
                                                    anchors.fill: parent
                                                    cursorShape: Qt.PointingHandCursor
                                                    onClicked: ShellState.setSetting("barStyle", parent.modelData.id)
                                                }
                                            }
                                        }
                                    }

                                    // Panel Position: Top | Bottom | Left | Right
                                    Text { text: I18n.t("setBarPos"); font.family: Theme.fontUi; font.pixelSize: 12; font.weight: Font.Medium; color: Theme.fgSurfaceVariant }

                                    RowLayout {
                                        Layout.fillWidth: true
                                        spacing: 8

                                        Repeater {
                                            model: [
                                                { id: "top",    icon: "󰁝", label: I18n.t("barPosTop") },
                                                { id: "bottom", icon: "󰁅", label: I18n.t("barPosBottom") },
                                                { id: "left",   icon: "󰁍", label: I18n.t("barPosLeft") },
                                                { id: "right",  icon: "󰁔", label: I18n.t("barPosRight") }
                                            ]

                                            GlassPill {
                                                required property var modelData
                                                Layout.fillWidth: true
                                                implicitHeight: 42
                                                cornerRadius: 15
                                                interactive: true
                                                active: ShellState.barPosition === modelData.id

                                                RowLayout {
                                                    anchors.centerIn: parent
                                                    spacing: 6
                                                    Text { text: parent.parent.modelData.icon; font.family: Theme.fontIcon; font.pixelSize: 15; color: parent.parent.active ? Theme.fgPrimaryContainer : Theme.fgSurfaceVariant }
                                                    Text { text: parent.parent.modelData.label; font.family: Theme.fontUi; font.pixelSize: 12; font.weight: parent.parent.active ? Font.DemiBold : Font.Normal; color: parent.parent.active ? Theme.fgPrimaryContainer : Theme.fgSurface }
                                                }
                                                MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: ShellState.setSetting("barPosition", parent.modelData.id) }
                                            }
                                        }
                                    }

                                    // App Launcher Connected Position: Center | Bottom (Dock) | Left Edge | Right Edge
                                    Text { text: I18n.t("setLauncherPos"); font.family: Theme.fontUi; font.pixelSize: 12; font.weight: Font.Medium; color: Theme.fgSurfaceVariant }

                                    RowLayout {
                                        Layout.fillWidth: true
                                        spacing: 8

                                        Repeater {
                                            model: [
                                                { id: "center", icon: "󰆟", label: I18n.t("launcherCenter") },
                                                { id: "bottom", icon: "󰞑", label: I18n.t("launcherBottom") },
                                                { id: "left",   icon: "󰞓", label: I18n.t("launcherLeft") },
                                                { id: "right",  icon: "󰞔", label: I18n.t("launcherRight") }
                                            ]

                                            GlassPill {
                                                required property var modelData
                                                Layout.fillWidth: true
                                                implicitHeight: 42
                                                cornerRadius: 15
                                                interactive: true
                                                active: ShellState.launcherPosition === modelData.id

                                                RowLayout {
                                                    anchors.centerIn: parent
                                                    spacing: 6
                                                    Text { text: parent.parent.modelData.icon; font.family: Theme.fontIcon; font.pixelSize: 15; color: parent.parent.active ? Theme.fgPrimaryContainer : Theme.fgSurfaceVariant }
                                                    Text { text: parent.parent.modelData.label; font.family: Theme.fontUi; font.pixelSize: 11; font.weight: parent.parent.active ? Font.DemiBold : Font.Normal; color: parent.parent.active ? Theme.fgPrimaryContainer : Theme.fgSurface }
                                                }
                                                MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: ShellState.setGlassProp("launcherPosition", parent.modelData.id) }
                                            }
                                        }
                                    }

                                    // Center Slot Layout: Dynamic Island | Workspaces
                                    Text { text: I18n.t("setBarCenterMode"); font.family: Theme.fontUi; font.pixelSize: 12; font.weight: Font.Medium; color: Theme.fgSurfaceVariant }

                                    RowLayout {
                                        Layout.fillWidth: true
                                        spacing: 8

                                        Repeater {
                                            model: [
                                                { id: "island",     label: I18n.t("barCenterIsland") },
                                                { id: "workspaces", label: I18n.t("barCenterWs") }
                                            ]

                                            GlassPill {
                                                required property var modelData
                                                Layout.fillWidth: true
                                                implicitHeight: 40
                                                cornerRadius: 14
                                                interactive: true
                                                active: ShellState.barCenterMode === modelData.id

                                                Text {
                                                    anchors.centerIn: parent
                                                    text: parent.modelData.label
                                                    font.family: Theme.fontUi
                                                    font.pixelSize: 12
                                                    font.weight: parent.active ? Font.DemiBold : Font.Normal
                                                    color: parent.active ? Theme.fgPrimaryContainer : Theme.fgSurface
                                                }
                                                MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: ShellState.setSetting("barCenterMode", parent.modelData.id) }
                                            }
                                        }
                                    }

                                    // Panel Height slider
                                    SettingSlider {
                                        Layout.fillWidth: true
                                        label: I18n.t("setBarHeight")
                                        from: 34; to: 48; step: 2; suffix: " px"
                                        value: ShellState.barHeight
                                        onChangedValue: v => ShellState.setSetting("barHeight", Math.round(v))
                                    }

                                    // Visible Workspaces count
                                    RowLayout {
                                        Layout.fillWidth: true
                                        spacing: 10
                                        Text { text: I18n.t("setBarWsCount"); font.family: Theme.fontUi; font.pixelSize: 12; font.weight: Font.Medium; color: Theme.fgSurfaceVariant; Layout.fillWidth: true }

                                        RowLayout {
                                            spacing: 6
                                            Repeater {
                                                model: [4, 5, 6, 8, 10]
                                                GlassPill {
                                                    required property int modelData
                                                    implicitWidth: 38
                                                    implicitHeight: 32
                                                    cornerRadius: 12
                                                    interactive: true
                                                    active: ShellState.barWorkspaceCount === modelData
                                                    Text {
                                                        anchors.centerIn: parent
                                                        text: parent.modelData
                                                        font.family: Theme.fontMono
                                                        font.pixelSize: 11
                                                        font.bold: parent.active
                                                        color: parent.active ? Theme.fgPrimaryContainer : Theme.fgSurface
                                                    }
                                                    MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: ShellState.setSetting("barWorkspaceCount", parent.modelData) }
                                                }
                                            }
                                        }
                                    }

                                    Rectangle { Layout.fillWidth: true; height: 1; color: Theme.glassBorder; opacity: 0.40 }

                                    // Visible Panel Modules grid
                                    Text { text: I18n.t("setBarModules"); font.family: Theme.fontUi; font.pixelSize: 12; font.weight: Font.Medium; color: Theme.fgSurfaceVariant }

                                    GridLayout {
                                        Layout.fillWidth: true
                                        columns: 2
                                        rowSpacing: 8
                                        columnSpacing: 8

                                        Repeater {
                                            model: [
                                                { prop: "barShowLauncher",   icon: ShellState.distroIcon, label: I18n.t("modLauncher"),   val: ShellState.barShowLauncher },
                                                { prop: "barShowWorkspaces", icon: "󰖯", label: I18n.t("modWorkspaces"), val: ShellState.barShowWorkspaces },
                                                { prop: "showBarStats",      icon: "󰻠", label: I18n.t("modStats"),      val: ShellState.showBarStats },
                                                { prop: "barShowCenter",     icon: "󰝚", label: I18n.t("modCenter"),     val: ShellState.barShowCenter },
                                                { prop: "barShowTray",       icon: "󰀻", label: I18n.t("modTray"),       val: ShellState.barShowTray },
                                                { prop: "barShowNetBt",      icon: "󰤨", label: I18n.t("modNetBt"),      val: ShellState.barShowNetBt },
                                                { prop: "barShowVolume",     icon: "󰕾", label: I18n.t("modVolume"),     val: ShellState.barShowVolume },
                                                { prop: "barShowNotif",      icon: "󰂚", label: I18n.t("modNotif"),      val: ShellState.barShowNotif },
                                                { prop: "barShowUpdates",    icon: "󰏔", label: I18n.t("modUpdates"),    val: ShellState.barShowUpdates },
                                                { prop: "barShowBattery",    icon: "󰁹", label: I18n.t("modBattery"),    val: ShellState.barShowBattery },
                                                { prop: "barShowWallBtn",    icon: "󰸉", label: I18n.t("modWallBtn"),    val: ShellState.barShowWallBtn },
                                                { prop: "barShowThemeBtn",   icon: "󰖔", label: I18n.t("modThemeBtn"),   val: ShellState.barShowThemeBtn }
                                            ]

                                            GlassPill {
                                                required property var modelData
                                                Layout.fillWidth: true
                                                implicitHeight: 42
                                                cornerRadius: 14
                                                interactive: true
                                                active: modelData.val

                                                RowLayout {
                                                    anchors.fill: parent
                                                    anchors.leftMargin: 12; anchors.rightMargin: 12
                                                    spacing: 8

                                                    Text {
                                                        text: parent.parent.modelData.icon
                                                        font.family: Theme.fontIcon
                                                        font.pixelSize: 15
                                                        color: parent.parent.active ? Theme.fgPrimaryContainer : Theme.fgSurfaceVariant
                                                    }
                                                    Text {
                                                        text: parent.parent.modelData.label
                                                        font.family: Theme.fontUi
                                                        font.pixelSize: 12
                                                        font.weight: parent.parent.active ? Font.DemiBold : Font.Normal
                                                        color: parent.parent.active ? Theme.fgPrimaryContainer : Theme.fgSurface
                                                        Layout.fillWidth: true
                                                        elide: Text.ElideRight
                                                    }
                                                    Text {
                                                        text: parent.parent.active ? "ON" : "OFF"
                                                        font.family: Theme.fontMono
                                                        font.pixelSize: 10
                                                        font.bold: true
                                                        color: parent.parent.active ? Theme.primary : Theme.outline
                                                    }
                                                }
                                                MouseArea {
                                                    anchors.fill: parent
                                                    cursorShape: Qt.PointingHandCursor
                                                    onClicked: ShellState.setSetting(parent.modelData.prop, !parent.modelData.val)
                                                }
                                            }
                                        }
                                    }

                                    Rectangle { Layout.fillWidth: true; height: 1; color: Theme.glassBorder; opacity: 0.40 }

                                    Repeater {
                                        model: [
                                            { prop: "showBarLyrics",    label: I18n.t("setShowBarLyrics"), val: ShellState.showBarLyrics },
                                            { prop: "showClockSeconds", label: I18n.t("setShowSec"),       val: ShellState.showClockSeconds },
                                            { prop: "use12hClock",      label: I18n.t("setClock12h"),      val: ShellState.use12hClock }
                                        ]

                                        GlassPill {
                                            required property var modelData
                                            Layout.fillWidth: true
                                            implicitHeight: 46
                                            cornerRadius: 16
                                            interactive: true
                                            active: modelData.val

                                            RowLayout {
                                                anchors.fill: parent
                                                anchors.leftMargin: 16; anchors.rightMargin: 16

                                                Text {
                                                    text: parent.parent.modelData.label
                                                    font.family: Theme.fontUi
                                                    font.pixelSize: 13
                                                    color: parent.parent.modelData.val ? Theme.fgPrimaryContainer : Theme.fgSurface
                                                    Layout.fillWidth: true
                                                }

                                                Rectangle {
                                                    width: 42; height: 24; radius: 12
                                                    color: parent.parent.modelData.val ? Theme.primary : Qt.rgba(Theme.fgSurfaceVariant.r, Theme.fgSurfaceVariant.g, Theme.fgSurfaceVariant.b, 0.30)

                                                    Rectangle {
                                                        anchors.verticalCenter: parent.verticalCenter
                                                        x: parent.parent.parent.modelData.val ? 21 : 3
                                                        width: 18; height: 18; radius: 9
                                                        color: parent.parent.parent.modelData.val ? Theme.fgPrimary : Theme.fgSurface
                                                        Behavior on x { NumberAnimation { duration: 150; easing.type: Easing.OutCubic } }
                                                    }
                                                }
                                            }

                                            MouseArea {
                                                anchors.fill: parent
                                                cursorShape: Qt.PointingHandCursor
                                                onClicked: ShellState.setSetting(parent.modelData.prop, !parent.modelData.val)
                                            }
                                        }
                                    }
                                }

                                // ---- SUB-TAB 1: DOCK & APPS ----
                                ColumnLayout {
                                    visible: win.barSubTab === 1
                                    Layout.fillWidth: true
                                    spacing: 12

                                    Text { text: I18n.t("setDockMode"); font.family: Theme.fontUi; font.pixelSize: 12; font.weight: Font.Medium; color: Theme.fgSurfaceVariant }

                                    RowLayout {
                                        Layout.fillWidth: true
                                        spacing: 8

                                        Repeater {
                                            model: [
                                                { id: "auto",     label: I18n.t("setDockAuto") },
                                                { id: "autohide", label: I18n.t("setDockHide") },
                                                { id: "always",   label: I18n.t("setDockAlways") }
                                            ]

                                            GlassPill {
                                                required property var modelData
                                                Layout.fillWidth: true
                                                implicitHeight: 42
                                                cornerRadius: 15
                                                interactive: true
                                                active: ShellState.dockMode === modelData.id

                                                Text {
                                                    anchors.centerIn: parent
                                                    text: parent.modelData.label
                                                    font.family: Theme.fontUi
                                                    font.pixelSize: 12
                                                    font.weight: parent.active ? Font.DemiBold : Font.Normal
                                                    color: parent.active ? Theme.fgPrimaryContainer : Theme.fgSurface
                                                }
                                                MouseArea {
                                                    anchors.fill: parent
                                                    cursorShape: Qt.PointingHandCursor
                                                    onClicked: ShellState.setSetting("dockMode", parent.modelData.id)
                                                }
                                            }
                                        }
                                    }

                                    SettingSlider {
                                        Layout.fillWidth: true
                                        label: I18n.t("setDockIconSize")
                                        from: 34; to: 54; step: 2; suffix: " px"
                                        value: ShellState.dockIconSize
                                        onChangedValue: v => ShellState.setSetting("dockIconSize", Math.round(v))
                                    }

                                    GlassPill {
                                        Layout.fillWidth: true
                                        implicitHeight: 44
                                        cornerRadius: 15
                                        interactive: true
                                        active: ShellState.dockShowUtilities

                                        RowLayout {
                                            anchors.fill: parent
                                            anchors.leftMargin: 16; anchors.rightMargin: 16

                                            Text {
                                                text: I18n.t("setDockUtilities")
                                                font.family: Theme.fontUi
                                                font.pixelSize: 12
                                                color: ShellState.dockShowUtilities ? Theme.fgPrimaryContainer : Theme.fgSurface
                                                Layout.fillWidth: true
                                            }
                                            Rectangle {
                                                width: 42; height: 24; radius: 12
                                                color: ShellState.dockShowUtilities ? Theme.primary : Qt.rgba(Theme.fgSurfaceVariant.r, Theme.fgSurfaceVariant.g, Theme.fgSurfaceVariant.b, 0.30)
                                                Rectangle {
                                                    anchors.verticalCenter: parent.verticalCenter
                                                    x: ShellState.dockShowUtilities ? 21 : 3
                                                    width: 18; height: 18; radius: 9
                                                    color: ShellState.dockShowUtilities ? Theme.fgPrimary : Theme.fgSurface
                                                    Behavior on x { NumberAnimation { duration: 150; easing.type: Easing.OutCubic } }
                                                }
                                            }
                                        }
                                        MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: ShellState.setSetting("dockShowUtilities", !ShellState.dockShowUtilities) }
                                    }

                                    Rectangle { Layout.fillWidth: true; height: 1; color: Theme.glassBorder; opacity: 0.40 }

                                    // Pinned Apps header + Reset Dock button
                                    RowLayout {
                                        Layout.fillWidth: true
                                        Text { text: I18n.t("setDockPinned") + " (" + ShellState.dockApps.length + ")"; font.family: Theme.fontUi; font.pixelSize: 12; font.weight: Font.Medium; color: Theme.fgSurfaceVariant; Layout.fillWidth: true }
                                        GlassPill {
                                            implicitWidth: resetDockLbl.implicitWidth + 22
                                            implicitHeight: 30
                                            cornerRadius: 13
                                            interactive: true
                                            Text { id: resetDockLbl; anchors.centerIn: parent; text: "󰑐 " + I18n.t("setDockReset"); font.family: Theme.fontUi; font.pixelSize: 11; color: Theme.fgSurface }
                                            MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: ShellState.resetDockApps() }
                                        }
                                    }

                                    Text {
                                        visible: ShellState.dockApps.length === 0
                                        text: I18n.t("setDockEmpty")
                                        font.family: Theme.fontUi
                                        font.pixelSize: 12
                                        color: Theme.fgSurfaceVariant
                                    }

                                    ColumnLayout {
                                        Layout.fillWidth: true
                                        spacing: 6

                                        Repeater {
                                            model: ShellState.dockApps

                                            delegate: Rectangle {
                                                id: pinnedRow
                                                required property var modelData
                                                required property int index
                                                readonly property string iconUrl: modelData.icon ? Quickshell.iconPath(modelData.icon, true) : ""

                                                Layout.fillWidth: true
                                                implicitHeight: 44
                                                radius: 14
                                                color: Qt.rgba(Theme.surfaceContainerHigh.r, Theme.surfaceContainerHigh.g, Theme.surfaceContainerHigh.b, Theme.isDark ? 0.28 : 0.38)
                                                border.width: 1
                                                border.color: Qt.rgba(1, 1, 1, Theme.isDark ? 0.10 : 0.30)

                                                RowLayout {
                                                    anchors.fill: parent
                                                    anchors.leftMargin: 10; anchors.rightMargin: 10
                                                    spacing: 10

                                                    Item {
                                                        implicitWidth: 26; implicitHeight: 26
                                                        Image {
                                                            id: pinImg
                                                            anchors.fill: parent
                                                            source: pinnedRow.iconUrl
                                                            sourceSize.width: 32; sourceSize.height: 32
                                                            cache: false
                                                            asynchronous: true
                                                            fillMode: Image.PreserveAspectFit
                                                            visible: status === Image.Ready
                                                        }
                                                        Text {
                                                            anchors.centerIn: parent
                                                            text: pinnedRow.modelData.fallback || "󰀻"
                                                            font.family: Theme.fontIcon
                                                            font.pixelSize: 16
                                                            color: Theme.primary
                                                            visible: pinImg.status !== Image.Ready
                                                        }
                                                    }

                                                    Text {
                                                        text: pinnedRow.modelData.name
                                                        font.family: Theme.fontUi
                                                        font.pixelSize: 12
                                                        font.weight: Font.Medium
                                                        color: Theme.fgSurface
                                                        Layout.fillWidth: true
                                                        elide: Text.ElideRight
                                                    }

                                                    // Move Left / Up
                                                    Rectangle {
                                                        implicitWidth: 28; implicitHeight: 28; radius: 10
                                                        color: Qt.rgba(Theme.primary.r, Theme.primary.g, Theme.primary.b, pinnedRow.index > 0 ? 0.16 : 0.05)
                                                        opacity: pinnedRow.index > 0 ? 1.0 : 0.4
                                                        Text { anchors.centerIn: parent; text: "󰁝"; font.family: Theme.fontIcon; font.pixelSize: 13; color: Theme.fgSurface }
                                                        MouseArea { anchors.fill: parent; enabled: pinnedRow.index > 0; cursorShape: Qt.PointingHandCursor; onClicked: ShellState.moveDockApp(pinnedRow.index, -1) }
                                                    }

                                                    // Move Right / Down
                                                    Rectangle {
                                                        implicitWidth: 28; implicitHeight: 28; radius: 10
                                                        color: Qt.rgba(Theme.primary.r, Theme.primary.g, Theme.primary.b, pinnedRow.index < ShellState.dockApps.length - 1 ? 0.16 : 0.05)
                                                        opacity: pinnedRow.index < ShellState.dockApps.length - 1 ? 1.0 : 0.4
                                                        Text { anchors.centerIn: parent; text: "󰁅"; font.family: Theme.fontIcon; font.pixelSize: 13; color: Theme.fgSurface }
                                                        MouseArea { anchors.fill: parent; enabled: pinnedRow.index < ShellState.dockApps.length - 1; cursorShape: Qt.PointingHandCursor; onClicked: ShellState.moveDockApp(pinnedRow.index, 1) }
                                                    }

                                                    // Remove from Dock
                                                    Rectangle {
                                                        implicitWidth: 28; implicitHeight: 28; radius: 10
                                                        color: Qt.rgba(Theme.errorColor.r, Theme.errorColor.g, Theme.errorColor.b, 0.18)
                                                        Text { anchors.centerIn: parent; text: "󰅖"; font.family: Theme.fontIcon; font.pixelSize: 13; color: Theme.errorColor }
                                                        MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: ShellState.unpinDockApp(pinnedRow.index) }
                                                    }
                                                }
                                            }
                                        }
                                    }

                                    Rectangle { Layout.fillWidth: true; height: 1; color: Theme.glassBorder; opacity: 0.40 }

                                    // Searchable Installed Apps browser
                                    Text { text: I18n.t("setDockAddTitle"); font.family: Theme.fontUi; font.pixelSize: 12; font.weight: Font.Medium; color: Theme.fgSurfaceVariant }

                                    Rectangle {
                                        Layout.fillWidth: true
                                        implicitHeight: 38
                                        radius: 14
                                        color: Qt.rgba(Theme.surfaceContainerHigh.r, Theme.surfaceContainerHigh.g, Theme.surfaceContainerHigh.b, Theme.isDark ? 0.34 : 0.45)
                                        border.width: 1
                                        border.color: dockSearchInput.activeFocus ? Theme.primary : Qt.rgba(1, 1, 1, 0.16)

                                        RowLayout {
                                            anchors.fill: parent
                                            anchors.leftMargin: 12; anchors.rightMargin: 12
                                            spacing: 8

                                            Text { text: "󰍉"; font.family: Theme.fontIcon; font.pixelSize: 15; color: Theme.primary }

                                            TextInput {
                                                id: dockSearchInput
                                                Layout.fillWidth: true
                                                text: win.dockAppQuery
                                                onTextChanged: win.dockAppQuery = text
                                                color: Theme.fgSurface
                                                font.family: Theme.fontUi
                                                font.pixelSize: 12
                                                clip: true
                                                selectByMouse: true

                                                Text {
                                                    anchors.verticalCenter: parent.verticalCenter
                                                    text: I18n.t("setDockSearchHint")
                                                    font: parent.font
                                                    color: Theme.fgSurfaceVariant
                                                    opacity: 0.7
                                                    visible: parent.text.length === 0
                                                }
                                            }

                                            Text {
                                                visible: win.dockAppQuery.length > 0
                                                text: "󰅖"
                                                font.family: Theme.fontIcon
                                                font.pixelSize: 13
                                                color: Theme.fgSurfaceVariant
                                                MouseArea { anchors.fill: parent; anchors.margins: -4; cursorShape: Qt.PointingHandCursor; onClicked: win.dockAppQuery = "" }
                                            }
                                        }
                                    }

                                    GridLayout {
                                        Layout.fillWidth: true
                                        columns: 2
                                        rowSpacing: 8
                                        columnSpacing: 8

                                        Repeater {
                                            model: win.availableDockApps

                                            delegate: Rectangle {
                                                id: addAppCard
                                                required property var modelData
                                                readonly property bool alreadyPinned: ShellState.isAppPinned(modelData.id || modelData.name)
                                                readonly property string appIconUrl: modelData.icon ? Quickshell.iconPath(modelData.icon, true) : ""

                                                Layout.fillWidth: true
                                                implicitHeight: 42
                                                radius: 13
                                                color: alreadyPinned
                                                    ? Qt.rgba(Theme.primaryContainer.r, Theme.primaryContainer.g, Theme.primaryContainer.b, 0.34)
                                                    : (addAppMouse.containsMouse
                                                        ? Qt.rgba(Theme.surfaceContainerHigh.r, Theme.surfaceContainerHigh.g, Theme.surfaceContainerHigh.b, 0.46)
                                                        : Qt.rgba(Theme.surfaceContainerHigh.r, Theme.surfaceContainerHigh.g, Theme.surfaceContainerHigh.b, 0.22))
                                                border.width: 1
                                                border.color: alreadyPinned ? Qt.rgba(Theme.primary.r, Theme.primary.g, Theme.primary.b, 0.50) : Qt.rgba(1, 1, 1, 0.10)

                                                RowLayout {
                                                    anchors.fill: parent
                                                    anchors.leftMargin: 10; anchors.rightMargin: 10
                                                    spacing: 8

                                                    Item {
                                                        implicitWidth: 22; implicitHeight: 22
                                                        Image {
                                                            id: candImg
                                                            anchors.fill: parent
                                                            source: addAppCard.appIconUrl
                                                            sourceSize.width: 28; sourceSize.height: 28
                                                            cache: false
                                                            asynchronous: true
                                                            fillMode: Image.PreserveAspectFit
                                                            visible: status === Image.Ready
                                                        }
                                                        Text {
                                                            anchors.centerIn: parent
                                                            text: "󰀻"
                                                            font.family: Theme.fontIcon
                                                            font.pixelSize: 15
                                                            color: Theme.primary
                                                            visible: candImg.status !== Image.Ready
                                                        }
                                                    }

                                                    Text {
                                                        text: addAppCard.modelData.name
                                                        font.family: Theme.fontUi
                                                        font.pixelSize: 11
                                                        font.weight: Font.Medium
                                                        color: Theme.fgSurface
                                                        Layout.fillWidth: true
                                                        elide: Text.ElideRight
                                                    }

                                                    Text {
                                                        text: addAppCard.alreadyPinned ? ("󰄬 " + I18n.t("setDockPinnedBadge")) : I18n.t("setDockPinBtn")
                                                        font.family: Theme.fontUi
                                                        font.pixelSize: 10
                                                        font.bold: true
                                                        color: addAppCard.alreadyPinned ? Theme.primary : Theme.tertiary
                                                    }
                                                }

                                                MouseArea {
                                                    id: addAppMouse
                                                    anchors.fill: parent
                                                    hoverEnabled: true
                                                    cursorShape: Qt.PointingHandCursor
                                                    onClicked: {
                                                        if (!addAppCard.alreadyPinned) {
                                                            ShellState.pinDockApp(addAppCard.modelData);
                                                        }
                                                    }
                                                }
                                            }
                                        }
                                    }
                                }

                                // ---- SUB-TAB 2: CONTROL CENTER CUSTOMIZATION ----
                                ColumnLayout {
                                    visible: win.barSubTab === 2
                                    Layout.fillWidth: true
                                    spacing: 12

                                    RowLayout {
                                        Layout.fillWidth: true
                                        Text { text: I18n.t("setCcTiles"); font.family: Theme.fontUi; font.pixelSize: 12; font.weight: Font.Medium; color: Theme.fgSurfaceVariant; Layout.fillWidth: true }
                                        GlassPill {
                                            implicitWidth: resetCcLbl.implicitWidth + 22
                                            implicitHeight: 30
                                            cornerRadius: 13
                                            interactive: true
                                            Text { id: resetCcLbl; anchors.centerIn: parent; text: "󰑐 " + I18n.t("setCcReset"); font.family: Theme.fontUi; font.pixelSize: 11; color: Theme.fgSurface }
                                            MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: ShellState.resetControlCenter() }
                                        }
                                    }

                                    GridLayout {
                                        Layout.fillWidth: true
                                        columns: 2
                                        rowSpacing: 8
                                        columnSpacing: 8

                                        Repeater {
                                            model: [
                                                { prop: "ccShowWifi",  icon: "󰤨", label: I18n.t("netWifi"),     val: ShellState.ccShowWifi },
                                                { prop: "ccShowBt",    icon: "󰂯", label: I18n.t("netBt"),       val: ShellState.ccShowBt },
                                                { prop: "ccShowGlass", icon: "󰂵", label: I18n.t("liquidGlass"), val: ShellState.ccShowGlass },
                                                { prop: "ccShowNight", icon: "󰈈", label: I18n.t("nightLight"),  val: ShellState.ccShowNight },
                                                { prop: "ccShowDnd",   icon: "󰂛", label: I18n.t("dndOff"),      val: ShellState.ccShowDnd },
                                                { prop: "ccShowTheme", icon: "󰖔", label: I18n.t("darkMode"),    val: ShellState.ccShowTheme }
                                            ]

                                            GlassPill {
                                                required property var modelData
                                                Layout.fillWidth: true
                                                implicitHeight: 44
                                                cornerRadius: 15
                                                interactive: true
                                                active: modelData.val

                                                RowLayout {
                                                    anchors.fill: parent
                                                    anchors.leftMargin: 12; anchors.rightMargin: 12
                                                    spacing: 8
                                                    Text { text: parent.parent.modelData.icon; font.family: Theme.fontIcon; font.pixelSize: 16; color: parent.parent.active ? Theme.fgPrimaryContainer : Theme.fgSurfaceVariant }
                                                    Text { text: parent.parent.modelData.label; font.family: Theme.fontUi; font.pixelSize: 12; font.weight: parent.parent.active ? Font.DemiBold : Font.Normal; color: parent.parent.active ? Theme.fgPrimaryContainer : Theme.fgSurface; Layout.fillWidth: true; elide: Text.ElideRight }
                                                    Text { text: parent.parent.active ? "ON" : "OFF"; font.family: Theme.fontMono; font.pixelSize: 10; font.bold: true; color: parent.parent.active ? Theme.primary : Theme.outline }
                                                }
                                                MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: ShellState.setSetting(parent.modelData.prop, !parent.modelData.val) }
                                            }
                                        }
                                    }

                                    Rectangle { Layout.fillWidth: true; height: 1; color: Theme.glassBorder; opacity: 0.40 }

                                    Text { text: I18n.t("setCcSections"); font.family: Theme.fontUi; font.pixelSize: 12; font.weight: Font.Medium; color: Theme.fgSurfaceVariant }

                                    Repeater {
                                        model: [
                                            { prop: "ccShowVolume",    label: I18n.t("ccModVolume"),    val: ShellState.ccShowVolume },
                                            { prop: "ccShowMic",       label: I18n.t("ccModMic"),       val: ShellState.ccShowMic },
                                            { prop: "ccShowMixerEq",       label: I18n.t("ccModMixerEq"),    val: ShellState.ccShowMixerEq },
                                            { prop: "ccShowBrightness",    label: I18n.t("ccModBrightness"), val: ShellState.ccShowBrightness },
                                            { prop: "ccShowPowerProfiles", label: I18n.t("ccModPowerProf"),  val: ShellState.ccShowPowerProfiles },
                                            { prop: "ccShowPalette",       label: I18n.t("ccModPalette"),    val: ShellState.ccShowPalette },
                                            { prop: "ccShowFooter",    label: I18n.t("ccModFooter"),    val: ShellState.ccShowFooter },
                                            { prop: "ccShowAlertsTab", label: I18n.t("ccModAlertsTab"), val: ShellState.ccShowAlertsTab },
                                            { prop: "ccShowClipTab",   label: I18n.t("ccModClipTab"),   val: ShellState.ccShowClipTab }
                                        ]

                                        GlassPill {
                                            required property var modelData
                                            Layout.fillWidth: true
                                            implicitHeight: 44
                                            cornerRadius: 15
                                            interactive: true
                                            active: modelData.val

                                            RowLayout {
                                                anchors.fill: parent
                                                anchors.leftMargin: 16; anchors.rightMargin: 16

                                                Text {
                                                    text: parent.parent.modelData.label
                                                    font.family: Theme.fontUi
                                                    font.pixelSize: 12
                                                    color: parent.parent.modelData.val ? Theme.fgPrimaryContainer : Theme.fgSurface
                                                    Layout.fillWidth: true
                                                }

                                                Rectangle {
                                                    width: 42; height: 24; radius: 12
                                                    color: parent.parent.modelData.val ? Theme.primary : Qt.rgba(Theme.fgSurfaceVariant.r, Theme.fgSurfaceVariant.g, Theme.fgSurfaceVariant.b, 0.30)

                                                    Rectangle {
                                                        anchors.verticalCenter: parent.verticalCenter
                                                        x: parent.parent.parent.modelData.val ? 21 : 3
                                                        width: 18; height: 18; radius: 9
                                                        color: parent.parent.parent.modelData.val ? Theme.fgPrimary : Theme.fgSurface
                                                        Behavior on x { NumberAnimation { duration: 150; easing.type: Easing.OutCubic } }
                                                    }
                                                }
                                            }
                                            MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: ShellState.setSetting(parent.modelData.prop, !parent.modelData.val) }
                                        }
                                    }
                                }
                            }

                            // ------------------------------------------
                            // TAB 3: DESKTOP WIDGETS (dedicated tab!)
                            // ------------------------------------------
                            ColumnLayout {
                                visible: ShellState.settingsTab === 3
                                Layout.fillWidth: true
                                spacing: 14

                                // Master Desktop Widgets switch
                                GlassPill {
                                    Layout.fillWidth: true
                                    implicitHeight: 52
                                    cornerRadius: 16
                                    interactive: true
                                    active: ShellState.showDesktopWidgets

                                    RowLayout {
                                        anchors.fill: parent
                                        anchors.leftMargin: 16; anchors.rightMargin: 16

                                        Text {
                                            text: I18n.t("setShowDesktopWidgets")
                                            font.family: Theme.fontUi
                                            font.pixelSize: 13
                                            font.weight: Font.DemiBold
                                            color: ShellState.showDesktopWidgets ? Theme.fgPrimaryContainer : Theme.fgSurface
                                            Layout.fillWidth: true
                                        }

                                        Rectangle {
                                            width: 42; height: 24; radius: 12
                                            color: ShellState.showDesktopWidgets ? Theme.primary : Qt.rgba(Theme.fgSurfaceVariant.r, Theme.fgSurfaceVariant.g, Theme.fgSurfaceVariant.b, 0.30)

                                            Rectangle {
                                                anchors.verticalCenter: parent.verticalCenter
                                                x: ShellState.showDesktopWidgets ? 21 : 3
                                                width: 18; height: 18; radius: 9
                                                color: ShellState.showDesktopWidgets ? Theme.fgPrimary : Theme.fgSurface
                                                Behavior on x { NumberAnimation { duration: 150; easing.type: Easing.OutCubic } }
                                            }
                                        }
                                    }

                                    MouseArea {
                                        anchors.fill: parent
                                        cursorShape: Qt.PointingHandCursor
                                        onClicked: ShellState.setSetting("showDesktopWidgets", !ShellState.showDesktopWidgets)
                                    }
                                }

                                Text {
                                    visible: ShellState.showDesktopWidgets
                                    text: I18n.t("setDesktopWidgetsTitle")
                                    font.family: Theme.fontUi
                                    font.pixelSize: 12
                                    font.weight: Font.Medium
                                    color: Theme.fgSurfaceVariant
                                }

                                GridLayout {
                                    visible: ShellState.showDesktopWidgets
                                    Layout.fillWidth: true
                                    columns: 2
                                    rowSpacing: 10
                                    columnSpacing: 10

                                    Repeater {
                                        model: [
                                            { prop: "wClock",    icon: "󰥔", label: I18n.t("wClockLabel"),    val: ShellState.wClock },
                                            { prop: "wWeather",  icon: "󰖐", label: I18n.t("wWeatherLabel"),  val: ShellState.wWeather },
                                            { prop: "wStats",    icon: "󰻠", label: I18n.t("wStatsLabel"),    val: ShellState.wStats },
                                            { prop: "wMedia",    icon: "󰝚", label: I18n.t("wMediaLabel"),    val: ShellState.wMedia },
                                            { prop: "wCalendar", icon: "󰃭", label: I18n.t("wCalendarLabel"), val: ShellState.wCalendar }
                                        ]

                                        GlassPill {
                                            required property var modelData
                                            Layout.fillWidth: true
                                            implicitHeight: 50
                                            cornerRadius: 16
                                            interactive: true
                                            active: modelData.val

                                            RowLayout {
                                                anchors.fill: parent
                                                anchors.leftMargin: 14; anchors.rightMargin: 14
                                                spacing: 10

                                                Text {
                                                    text: parent.parent.modelData.icon
                                                    font.family: Theme.fontIcon
                                                    font.pixelSize: 18
                                                    color: parent.parent.active ? Theme.fgPrimaryContainer : Theme.fgSurfaceVariant
                                                }
                                                Text {
                                                    text: parent.parent.modelData.label
                                                    font.family: Theme.fontUi
                                                    font.pixelSize: 13
                                                    font.weight: parent.parent.active ? Font.DemiBold : Font.Normal
                                                    color: parent.parent.active ? Theme.fgPrimaryContainer : Theme.fgSurface
                                                    Layout.fillWidth: true
                                                }
                                                Text {
                                                    text: parent.parent.active ? "ON" : "OFF"
                                                    font.family: Theme.fontMono
                                                    font.pixelSize: 10
                                                    font.bold: true
                                                    color: parent.parent.active ? Theme.primary : Theme.outline
                                                }
                                            }
                                            MouseArea {
                                                anchors.fill: parent
                                                cursorShape: Qt.PointingHandCursor
                                                onClicked: ShellState.setSetting(parent.modelData.prop, !parent.modelData.val)
                                            }
                                        }
                                    }
                                }

                                Rectangle { visible: ShellState.showDesktopWidgets; Layout.fillWidth: true; height: 1; color: Theme.glassBorder; opacity: 0.40 }

                                // Multi-monitor Desktop Widgets switch (OFF by default to save ~70-90MB RAM/VRAM)
                                GlassPill {
                                    visible: ShellState.showDesktopWidgets
                                    Layout.fillWidth: true
                                    implicitHeight: 46
                                    cornerRadius: 16
                                    interactive: true
                                    active: ShellState.desktopWidgetsAllMonitors

                                    RowLayout {
                                        anchors.fill: parent
                                        anchors.leftMargin: 16; anchors.rightMargin: 16

                                        Text {
                                            text: I18n.t("setWidgetsAllMons")
                                            font.family: Theme.fontUi
                                            font.pixelSize: 12
                                            color: ShellState.desktopWidgetsAllMonitors ? Theme.fgPrimaryContainer : Theme.fgSurface
                                            Layout.fillWidth: true
                                        }

                                        Rectangle {
                                            width: 42; height: 24; radius: 12
                                            color: ShellState.desktopWidgetsAllMonitors ? Theme.primary : Qt.rgba(Theme.fgSurfaceVariant.r, Theme.fgSurfaceVariant.g, Theme.fgSurfaceVariant.b, 0.30)

                                            Rectangle {
                                                anchors.verticalCenter: parent.verticalCenter
                                                x: ShellState.desktopWidgetsAllMonitors ? 21 : 3
                                                width: 18; height: 18; radius: 9
                                                color: ShellState.desktopWidgetsAllMonitors ? Theme.fgPrimary : Theme.fgSurface
                                                Behavior on x { NumberAnimation { duration: 150; easing.type: Easing.OutCubic } }
                                            }
                                        }
                                    }

                                    MouseArea {
                                        anchors.fill: parent
                                        cursorShape: Qt.PointingHandCursor
                                        onClicked: ShellState.setSetting("desktopWidgetsAllMonitors", !ShellState.desktopWidgetsAllMonitors)
                                    }
                                }

                                RowLayout {
                                    visible: ShellState.showDesktopWidgets
                                    Layout.fillWidth: true
                                    spacing: 10

                                    GlassPill {
                                        Layout.fillWidth: true
                                        implicitHeight: 46
                                        cornerRadius: 16
                                        interactive: true
                                        active: ShellState.desktopEditMode

                                        RowLayout {
                                            anchors.centerIn: parent
                                            spacing: 8
                                            Text { text: "󰇘"; font.family: Theme.fontIcon; font.pixelSize: 16; color: ShellState.desktopEditMode ? Theme.fgPrimaryContainer : Theme.primary }
                                            Text { text: I18n.t("setArrangeMode"); font.family: Theme.fontUi; font.pixelSize: 12; font.weight: Font.Medium; color: ShellState.desktopEditMode ? Theme.fgPrimaryContainer : Theme.fgSurface }
                                        }
                                        MouseArea {
                                            anchors.fill: parent
                                            cursorShape: Qt.PointingHandCursor
                                            onClicked: {
                                                ShellState.desktopEditMode = !ShellState.desktopEditMode;
                                                if (ShellState.desktopEditMode) ShellState.closeAll();
                                            }
                                        }
                                    }

                                    GlassPill {
                                        implicitWidth: resetDeskLbl.implicitWidth + 30
                                        implicitHeight: 46
                                        cornerRadius: 16
                                        interactive: true

                                        Text { id: resetDeskLbl; anchors.centerIn: parent; text: "󰑐  " + I18n.t("setResetLayout"); font.family: Theme.fontUi; font.pixelSize: 12; color: Theme.fgSurface }
                                        MouseArea {
                                            anchors.fill: parent
                                            cursorShape: Qt.PointingHandCursor
                                            onClicked: ShellState.resetWidgetPositions()
                                        }
                                    }
                                }
                            }

                            // ------------------------------------------
                            // TAB 4: AUDIO & PER-APP MIXER
                            // ------------------------------------------
                            ColumnLayout {
                                visible: ShellState.settingsTab === 4
                                Layout.fillWidth: true
                                spacing: 14

                                GlassSlider {
                                    Layout.fillWidth: true
                                    icon: AudioService.volumeIcon
                                    label: AudioService.sinkName
                                    value: AudioService.volume
                                    muted: AudioService.muted
                                    onMoved: v => AudioService.setVolume(v)
                                    onIconClicked: AudioService.toggleMute()
                                }

                                GlassSlider {
                                    Layout.fillWidth: true
                                    icon: AudioService.micIcon
                                    label: AudioService.sourceName
                                    value: AudioService.micVolume
                                    muted: AudioService.micMuted
                                    onMoved: v => AudioService.setMicVolume(v)
                                    onIconClicked: AudioService.toggleMicMute()
                                }

                                Rectangle { Layout.fillWidth: true; height: 1; color: Theme.glassBorder; opacity: 0.40 }

                                Text {
                                    text: I18n.t("appMixerTitle")
                                    font.family: Theme.fontUi
                                    font.pixelSize: 12
                                    font.weight: Font.Medium
                                    color: Theme.fgSurfaceVariant
                                }

                                AppMixerList {
                                    Layout.fillWidth: true
                                    showEmptyHint: true
                                }
                            }

                            // ------------------------------------------
                            // TAB 5: 10-BAND PIPEWIRE EQUALIZER (dedicated tab!)
                            // ------------------------------------------
                            ColumnLayout {
                                visible: ShellState.settingsTab === 5
                                Layout.fillWidth: true
                                spacing: 14

                                EqualizerPanel {
                                    Layout.fillWidth: true
                                }
                            }

                            // ------------------------------------------
                            // TAB 6: DISPLAY & NIGHT LIGHT
                            // ------------------------------------------
                            ColumnLayout {
                                visible: ShellState.settingsTab === 6
                                Layout.fillWidth: true
                                spacing: 14

                                GlassPill {
                                    Layout.fillWidth: true
                                    implicitHeight: 48
                                    cornerRadius: 16
                                    interactive: true
                                    active: ShellState.nightLight

                                    RowLayout {
                                        anchors.fill: parent
                                        anchors.leftMargin: 16; anchors.rightMargin: 16
                                        Text { text: "󰈈  " + I18n.t("nightLight"); font.family: Theme.fontUi; font.pixelSize: 13; font.weight: Font.Medium; color: ShellState.nightLight ? Theme.fgPrimaryContainer : Theme.fgSurface; Layout.fillWidth: true }
                                        Text { text: ShellState.nightLight ? (ShellState.nightLightTemp + "K") : "OFF"; font.family: Theme.fontMono; font.pixelSize: 12; font.bold: true; color: Theme.primary }
                                    }
                                    MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: ShellState.toggleNightLight() }
                                }

                                SettingSlider {
                                    Layout.fillWidth: true
                                    label: I18n.t("setNightTemp")
                                    from: 2500; to: 6000; step: 100; suffix: " K"
                                    value: ShellState.nightLightTemp
                                    onChangedValue: v => ShellState.setNightLightTemp(v)
                                }

                                GlassPill {
                                    Layout.fillWidth: true
                                    implicitHeight: 48
                                    cornerRadius: 16
                                    interactive: true
                                    active: ShellState.autoNightLight

                                    RowLayout {
                                        anchors.fill: parent
                                        anchors.leftMargin: 16; anchors.rightMargin: 16

                                        Text {
                                            text: I18n.t("setAutoNightLight")
                                            font.family: Theme.fontUi
                                            font.pixelSize: 13
                                            color: ShellState.autoNightLight ? Theme.fgPrimaryContainer : Theme.fgSurface
                                            Layout.fillWidth: true
                                        }

                                        Rectangle {
                                            width: 42; height: 24; radius: 12
                                            color: ShellState.autoNightLight ? Theme.primary : Qt.rgba(Theme.fgSurfaceVariant.r, Theme.fgSurfaceVariant.g, Theme.fgSurfaceVariant.b, 0.30)

                                            Rectangle {
                                                anchors.verticalCenter: parent.verticalCenter
                                                x: ShellState.autoNightLight ? 21 : 3
                                                width: 18; height: 18; radius: 9
                                                color: ShellState.autoNightLight ? Theme.fgPrimary : Theme.fgSurface
                                                Behavior on x { NumberAnimation { duration: 150; easing.type: Easing.OutCubic } }
                                            }
                                        }
                                    }

                                    MouseArea {
                                        anchors.fill: parent
                                        cursorShape: Qt.PointingHandCursor
                                        onClicked: {
                                            ShellState.setSetting("autoNightLight", !ShellState.autoNightLight);
                                            ShellState.checkDayNightSchedule();
                                        }
                                    }
                                }

                                Rectangle { Layout.fillWidth: true; height: 1; color: Theme.glassBorder; opacity: 0.40 }

                                GlassPill {
                                    Layout.fillWidth: true
                                    implicitHeight: 48
                                    cornerRadius: 16
                                    interactive: true

                                    RowLayout {
                                        anchors.centerIn: parent
                                        spacing: 8
                                        Text { text: "󰍹"; font.family: Theme.fontIcon; font.pixelSize: 18; color: Theme.primary }
                                        Text { text: I18n.t("setOpenDisplays"); font.family: Theme.fontUi; font.pixelSize: 13; font.weight: Font.Medium; color: Theme.fgSurface }
                                    }
                                    MouseArea {
                                        anchors.fill: parent
                                        cursorShape: Qt.PointingHandCursor
                                        onClicked: { ShellState.closeAll(); ShellState.runCommand(["nwg-displays"]); }
                                    }
                                }
                            }

                            // ------------------------------------------
                            // TAB 7: WI-FI & BLUETOOTH
                            // ------------------------------------------
                            ColumnLayout {
                                visible: ShellState.settingsTab === 7
                                Layout.fillWidth: true
                                spacing: 14

                                // --- WI-FI SECTION ---
                                RowLayout {
                                    Layout.fillWidth: true
                                    spacing: 8

                                    GlassPill {
                                        Layout.fillWidth: true
                                        implicitHeight: 46
                                        cornerRadius: 16
                                        interactive: true
                                        active: NetworkService.wifiEnabled

                                        RowLayout {
                                            anchors.fill: parent
                                            anchors.leftMargin: 14; anchors.rightMargin: 14
                                            spacing: 10
                                            Text { text: NetworkService.wifiIcon; font.family: Theme.fontIcon; font.pixelSize: 18; color: NetworkService.wifiEnabled ? Theme.fgPrimaryContainer : Theme.fgSurfaceVariant }
                                            Text {
                                                text: NetworkService.wifiEnabled
                                                    ? (NetworkService.wifiSsid.length > 0 ? (I18n.t("netWifi") + "  •  " + NetworkService.wifiSsid) : I18n.t("netWifi") + " (" + I18n.t("netOn") + ")")
                                                    : (I18n.t("netWifi") + " (" + I18n.t("netOff") + ")")
                                                font.family: Theme.fontUi; font.pixelSize: 13; font.weight: Font.DemiBold
                                                color: NetworkService.wifiEnabled ? Theme.fgPrimaryContainer : Theme.fgSurface
                                                Layout.fillWidth: true; elide: Text.ElideRight
                                            }
                                        }
                                        MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: NetworkService.toggleWifi() }
                                    }

                                    GlassPill {
                                        implicitWidth: 112
                                        implicitHeight: 46
                                        cornerRadius: 16
                                        interactive: NetworkService.wifiEnabled && !NetworkService.scanningWifi

                                        Text {
                                            anchors.centerIn: parent
                                            text: NetworkService.scanningWifi ? I18n.t("netScanning") : ("󰑐  " + I18n.t("netRescan"))
                                            font.family: Theme.fontUi; font.pixelSize: 12; color: Theme.fgSurface
                                        }
                                        MouseArea {
                                            anchors.fill: parent
                                            enabled: NetworkService.wifiEnabled && !NetworkService.scanningWifi
                                            cursorShape: Qt.PointingHandCursor
                                            onClicked: NetworkService.refreshWifi(true)
                                        }
                                    }
                                }

                                // Inline Wi-Fi password input
                                Rectangle {
                                    visible: win.wifiPasswordSsid.length > 0
                                    Layout.fillWidth: true
                                    implicitHeight: 86
                                    radius: 16
                                    color: Qt.rgba(Theme.primaryContainer.r, Theme.primaryContainer.g, Theme.primaryContainer.b, 0.35)
                                    border.width: 1
                                    border.color: Qt.rgba(Theme.primary.r, Theme.primary.g, Theme.primary.b, 0.65)

                                    ColumnLayout {
                                        anchors.fill: parent
                                        anchors.margins: 10
                                        spacing: 8

                                        Text {
                                            text: I18n.t("netPasswordFor") + ": " + win.wifiPasswordSsid
                                            font.family: Theme.fontUi; font.pixelSize: 12; font.weight: Font.DemiBold; color: Theme.fgSurface
                                        }

                                        RowLayout {
                                            Layout.fillWidth: true
                                            spacing: 8

                                            GlassPill {
                                                Layout.fillWidth: true; implicitHeight: 34; cornerRadius: 12
                                                TextInput {
                                                    id: wifiPassInput
                                                    anchors.fill: parent; anchors.margins: 8
                                                    echoMode: TextInput.Password
                                                    font.family: Theme.fontUi; font.pixelSize: 12; color: Theme.fgSurface; clip: true
                                                    Keys.onReturnPressed: {
                                                        NetworkService.connectWifi(win.wifiPasswordSsid, text);
                                                        text = "";
                                                        win.wifiPasswordSsid = "";
                                                    }
                                                }
                                            }

                                            GlassPill {
                                                implicitWidth: 84; implicitHeight: 34; cornerRadius: 12; interactive: true; active: true
                                                Text { anchors.centerIn: parent; text: I18n.t("netConnect"); font.family: Theme.fontUi; font.pixelSize: 11; font.bold: true; color: Theme.fgPrimaryContainer }
                                                MouseArea {
                                                    anchors.fill: parent; cursorShape: Qt.PointingHandCursor
                                                    onClicked: {
                                                        NetworkService.connectWifi(win.wifiPasswordSsid, wifiPassInput.text);
                                                        wifiPassInput.text = "";
                                                        win.wifiPasswordSsid = "";
                                                    }
                                                }
                                            }

                                            GlassPill {
                                                implicitWidth: 34; implicitHeight: 34; cornerRadius: 12; interactive: true
                                                Text { anchors.centerIn: parent; text: "󰅖"; font.family: Theme.fontIcon; font.pixelSize: 13; color: Theme.fgSurface }
                                                MouseArea {
                                                    anchors.fill: parent; cursorShape: Qt.PointingHandCursor
                                                    onClicked: { wifiPassInput.text = ""; win.wifiPasswordSsid = ""; }
                                                }
                                            }
                                        }
                                    }
                                }

                                // Wi-Fi networks list
                                ColumnLayout {
                                    Layout.fillWidth: true
                                    spacing: 6
                                    visible: NetworkService.wifiEnabled

                                    Repeater {
                                        model: NetworkService.wifiNetworks.slice(0, 8)

                                        delegate: Rectangle {
                                            id: wifiRow
                                            required property var modelData
                                            Layout.fillWidth: true
                                            implicitHeight: 42
                                            radius: 14
                                            color: modelData.active
                                                ? Qt.rgba(Theme.primaryContainer.r, Theme.primaryContainer.g, Theme.primaryContainer.b, 0.55)
                                                : Qt.rgba(Theme.surfaceContainerHigh.r, Theme.surfaceContainerHigh.g, Theme.surfaceContainerHigh.b, Theme.isDark ? 0.24 : 0.34)
                                            border.width: modelData.active ? 1 : 0
                                            border.color: Qt.rgba(Theme.primary.r, Theme.primary.g, Theme.primary.b, 0.70)

                                            RowLayout {
                                                anchors.fill: parent
                                                anchors.leftMargin: 12; anchors.rightMargin: 10
                                                spacing: 10

                                                Text { text: "󰤨"; font.family: Theme.fontIcon; font.pixelSize: 15; color: wifiRow.modelData.active ? Theme.primary : Theme.fgSurfaceVariant }

                                                Text {
                                                    text: wifiRow.modelData.ssid
                                                    font.family: Theme.fontUi; font.pixelSize: 12; font.weight: wifiRow.modelData.active ? Font.DemiBold : Font.Normal
                                                    color: wifiRow.modelData.active ? Theme.fgPrimaryContainer : Theme.fgSurface
                                                    Layout.fillWidth: true; elide: Text.ElideRight
                                                }

                                                Text { visible: wifiRow.modelData.secured; text: "󰌾"; font.family: Theme.fontIcon; font.pixelSize: 12; color: Theme.fgSurfaceVariant }
                                                Text { text: wifiRow.modelData.signal + "%"; font.family: Theme.fontMono; font.pixelSize: 10; color: Theme.fgSurfaceVariant }

                                                GlassPill {
                                                    implicitWidth: wifiActLbl.implicitWidth + 18
                                                    implicitHeight: 26; cornerRadius: 13; interactive: true; active: !wifiRow.modelData.active
                                                    Text {
                                                        id: wifiActLbl; anchors.centerIn: parent
                                                        text: wifiRow.modelData.active ? I18n.t("netDisconnect") : I18n.t("netConnect")
                                                        font.family: Theme.fontUi; font.pixelSize: 11
                                                        color: wifiRow.modelData.active ? Theme.fgSurface : Theme.fgPrimaryContainer
                                                    }
                                                    MouseArea {
                                                        anchors.fill: parent; cursorShape: Qt.PointingHandCursor
                                                        onClicked: {
                                                            const net = wifiRow.modelData;
                                                            if (net.active) NetworkService.disconnectWifi(net.ssid);
                                                            else if (net.saved || !net.secured) NetworkService.connectWifi(net.ssid, "");
                                                            else { win.wifiPasswordSsid = net.ssid; wifiPassInput.forceActiveFocus(); }
                                                        }
                                                    }
                                                }

                                                GlassPill {
                                                    visible: wifiRow.modelData.saved
                                                    implicitWidth: 26; implicitHeight: 26; cornerRadius: 13; interactive: true
                                                    Text { anchors.centerIn: parent; text: "󰆴"; font.family: Theme.fontIcon; font.pixelSize: 12; color: Theme.errorColor }
                                                    MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: NetworkService.forgetWifi(wifiRow.modelData.ssid) }
                                                }
                                            }
                                        }
                                    }

                                    Text {
                                        visible: NetworkService.wifiNetworks.length === 0
                                        text: I18n.t("netNoWifi")
                                        font.family: Theme.fontUi; font.pixelSize: 12; color: Theme.fgSurfaceVariant
                                    }
                                }

                                Rectangle { Layout.fillWidth: true; height: 1; color: Theme.glassBorder; opacity: 0.45 }

                                // --- BLUETOOTH SECTION ---
                                RowLayout {
                                    Layout.fillWidth: true
                                    spacing: 8

                                    GlassPill {
                                        Layout.fillWidth: true
                                        implicitHeight: 46
                                        cornerRadius: 16
                                        interactive: true
                                        active: NetworkService.btPowered

                                        RowLayout {
                                            anchors.fill: parent
                                            anchors.leftMargin: 14; anchors.rightMargin: 14
                                            spacing: 10
                                            Text { text: NetworkService.btIcon; font.family: Theme.fontIcon; font.pixelSize: 18; color: NetworkService.btPowered ? Theme.fgPrimaryContainer : Theme.fgSurfaceVariant }
                                            Text {
                                                text: NetworkService.btPowered
                                                    ? (NetworkService.btConnectedName.length > 0 ? (I18n.t("netBt") + "  •  " + NetworkService.btConnectedName) : I18n.t("netBt") + " (" + I18n.t("netOn") + ")")
                                                    : (I18n.t("netBt") + " (" + I18n.t("netOff") + ")")
                                                font.family: Theme.fontUi; font.pixelSize: 13; font.weight: Font.DemiBold
                                                color: NetworkService.btPowered ? Theme.fgPrimaryContainer : Theme.fgSurface
                                                Layout.fillWidth: true; elide: Text.ElideRight
                                            }
                                        }
                                        MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: NetworkService.toggleBluetooth() }
                                    }

                                    GlassPill {
                                        implicitWidth: 112
                                        implicitHeight: 46
                                        cornerRadius: 16
                                        interactive: NetworkService.btPowered && !NetworkService.scanningBt

                                        Text {
                                            anchors.centerIn: parent
                                            text: NetworkService.scanningBt ? I18n.t("netScanning") : ("󰑐  " + I18n.t("netScanBt"))
                                            font.family: Theme.fontUi; font.pixelSize: 12; color: Theme.fgSurface
                                        }
                                        MouseArea {
                                            anchors.fill: parent
                                            enabled: NetworkService.btPowered && !NetworkService.scanningBt
                                            cursorShape: Qt.PointingHandCursor
                                            onClicked: NetworkService.scanBt()
                                        }
                                    }
                                }

                                // Bluetooth devices list
                                ColumnLayout {
                                    Layout.fillWidth: true
                                    spacing: 6
                                    visible: NetworkService.btPowered

                                    Repeater {
                                        model: NetworkService.btDevices

                                        delegate: Rectangle {
                                            id: btRow
                                            required property var modelData
                                            Layout.fillWidth: true
                                            implicitHeight: 42
                                            radius: 14
                                            color: modelData.connected
                                                ? Qt.rgba(Theme.primaryContainer.r, Theme.primaryContainer.g, Theme.primaryContainer.b, 0.55)
                                                : Qt.rgba(Theme.surfaceContainerHigh.r, Theme.surfaceContainerHigh.g, Theme.surfaceContainerHigh.b, Theme.isDark ? 0.24 : 0.34)
                                            border.width: modelData.connected ? 1 : 0
                                            border.color: Qt.rgba(Theme.primary.r, Theme.primary.g, Theme.primary.b, 0.70)

                                            RowLayout {
                                                anchors.fill: parent
                                                anchors.leftMargin: 12; anchors.rightMargin: 10
                                                spacing: 10

                                                Text { text: btRow.modelData.connected ? "󰂱" : "󰂯"; font.family: Theme.fontIcon; font.pixelSize: 15; color: btRow.modelData.connected ? Theme.primary : Theme.fgSurfaceVariant }

                                                Text {
                                                    text: btRow.modelData.name
                                                    font.family: Theme.fontUi; font.pixelSize: 12; font.weight: btRow.modelData.connected ? Font.DemiBold : Font.Normal
                                                    color: btRow.modelData.connected ? Theme.fgPrimaryContainer : Theme.fgSurface
                                                    Layout.fillWidth: true; elide: Text.ElideRight
                                                }

                                                Text {
                                                    text: btRow.modelData.connected ? I18n.t("netConnected") : (btRow.modelData.paired ? I18n.t("netPaired") : "")
                                                    font.family: Theme.fontMono; font.pixelSize: 10; color: Theme.primary
                                                }

                                                GlassPill {
                                                    implicitWidth: btActLbl.implicitWidth + 18
                                                    implicitHeight: 26; cornerRadius: 13; interactive: true; active: !btRow.modelData.connected
                                                    Text {
                                                        id: btActLbl; anchors.centerIn: parent
                                                        text: btRow.modelData.connected ? I18n.t("netDisconnect") : I18n.t("netConnect")
                                                        font.family: Theme.fontUi; font.pixelSize: 11
                                                        color: btRow.modelData.connected ? Theme.fgSurface : Theme.fgPrimaryContainer
                                                    }
                                                    MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: NetworkService.toggleBtDevice(btRow.modelData) }
                                                }

                                                GlassPill {
                                                    visible: btRow.modelData.paired
                                                    implicitWidth: 26; implicitHeight: 26; cornerRadius: 13; interactive: true
                                                    Text { anchors.centerIn: parent; text: "󰆴"; font.family: Theme.fontIcon; font.pixelSize: 12; color: Theme.errorColor }
                                                    MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: NetworkService.removeBtDevice(btRow.modelData) }
                                                }
                                            }
                                        }
                                    }

                                    Text {
                                        visible: NetworkService.btDevices.length === 0
                                        text: I18n.t("netNoBt")
                                        font.family: Theme.fontUi; font.pixelSize: 12; color: Theme.fgSurfaceVariant
                                    }
                                }
                            }

                            // ------------------------------------------
                            // TAB 8: WEATHER & REGION
                            // ------------------------------------------
                            ColumnLayout {
                                visible: ShellState.settingsTab === 8
                                Layout.fillWidth: true
                                spacing: 14

                                // Current weather preview
                                Rectangle {
                                    Layout.fillWidth: true
                                    implicitHeight: 62
                                    radius: 18
                                    color: Qt.rgba(Theme.primaryContainer.r, Theme.primaryContainer.g, Theme.primaryContainer.b, 0.30)
                                    border.width: 1
                                    border.color: Qt.rgba(Theme.primary.r, Theme.primary.g, Theme.primary.b, 0.45)

                                    RowLayout {
                                        anchors.fill: parent
                                        anchors.margins: 14
                                        spacing: 12
                                        Text { text: WeatherService.icon; font.family: Theme.fontIcon; font.pixelSize: 28; color: Theme.tertiary }
                                        ColumnLayout {
                                            Layout.fillWidth: true
                                            spacing: 1
                                            Text { text: WeatherService.city + "  •  " + WeatherService.tempC + "°C"; font.family: Theme.fontUi; font.pixelSize: 15; font.weight: Font.Bold; color: Theme.fgSurface }
                                            Text { text: WeatherService.description + "  •  " + I18n.t("wind") + " " + WeatherService.windKmh + " km/h"; font.family: Theme.fontUi; font.pixelSize: 11; color: Theme.fgSurfaceVariant }
                                        }
                                    }
                                }

                                Text { text: I18n.t("setPresets"); font.family: Theme.fontUi; font.pixelSize: 12; font.weight: Font.Medium; color: Theme.fgSurfaceVariant }

                                GridLayout {
                                    Layout.fillWidth: true
                                    columns: 3
                                    rowSpacing: 8
                                    columnSpacing: 8

                                    Repeater {
                                        model: [
                                            { city: "Gorzów Wlkp.", lat: 52.7325, lon: 15.2369 },
                                            { city: "Warsaw",       lat: 52.2297, lon: 21.0122 },
                                            { city: "Berlin",       lat: 52.5200, lon: 13.4050 },
                                            { city: "London",       lat: 51.5074, lon: -0.1278 },
                                            { city: "New York",     lat: 40.7128, lon: -74.0060 },
                                            { city: "Tokyo",        lat: 35.6762, lon: 139.6503 }
                                        ]

                                        GlassPill {
                                            required property var modelData
                                            Layout.fillWidth: true
                                            implicitHeight: 36
                                            cornerRadius: 14
                                            interactive: true
                                            active: ShellState.weatherCity === modelData.city

                                            Text {
                                                anchors.centerIn: parent
                                                text: parent.modelData.city
                                                font.family: Theme.fontUi
                                                font.pixelSize: 12
                                                color: parent.active ? Theme.fgPrimaryContainer : Theme.fgSurface
                                            }
                                            MouseArea {
                                                anchors.fill: parent
                                                cursorShape: Qt.PointingHandCursor
                                                onClicked: {
                                                    ShellState.setWeatherLocation(parent.modelData.city, parent.modelData.lat, parent.modelData.lon);
                                                    cityField.text = parent.modelData.city;
                                                    latField.text = String(parent.modelData.lat);
                                                    lonField.text = String(parent.modelData.lon);
                                                }
                                            }
                                        }
                                    }
                                }

                                Text { text: I18n.t("setCustomCity"); font.family: Theme.fontUi; font.pixelSize: 12; font.weight: Font.Medium; color: Theme.fgSurfaceVariant }

                                RowLayout {
                                    Layout.fillWidth: true
                                    spacing: 8

                                    GlassPill {
                                        Layout.fillWidth: true; implicitHeight: 38; cornerRadius: 14
                                        TextInput {
                                            id: cityField; anchors.fill: parent; anchors.margins: 10
                                            text: ShellState.weatherCity; font.family: Theme.fontUi; font.pixelSize: 12; color: Theme.fgSurface; clip: true
                                        }
                                    }
                                    GlassPill {
                                        Layout.preferredWidth: 96; implicitHeight: 38; cornerRadius: 14
                                        TextInput {
                                            id: latField; anchors.fill: parent; anchors.margins: 10
                                            text: String(ShellState.weatherLat); font.family: Theme.fontMono; font.pixelSize: 12; color: Theme.fgSurface; clip: true
                                        }
                                    }
                                    GlassPill {
                                        Layout.preferredWidth: 96; implicitHeight: 38; cornerRadius: 14
                                        TextInput {
                                            id: lonField; anchors.fill: parent; anchors.margins: 10
                                            text: String(ShellState.weatherLon); font.family: Theme.fontMono; font.pixelSize: 12; color: Theme.fgSurface; clip: true
                                        }
                                    }
                                    GlassPill {
                                        implicitWidth: 112; implicitHeight: 38; cornerRadius: 14; interactive: true; active: true
                                        Text { anchors.centerIn: parent; text: I18n.t("setApplyLoc"); font.family: Theme.fontUi; font.pixelSize: 11; font.bold: true; color: Theme.fgPrimaryContainer }
                                        MouseArea {
                                            anchors.fill: parent; cursorShape: Qt.PointingHandCursor
                                            onClicked: {
                                                const la = parseFloat(latField.text);
                                                const lo = parseFloat(lonField.text);
                                                if (!isNaN(la) && !isNaN(lo) && cityField.text.trim().length > 0) {
                                                    ShellState.setWeatherLocation(cityField.text.trim(), la, lo);
                                                }
                                            }
                                        }
                                    }
                                }

                                Text { text: I18n.t("setLanguage"); font.family: Theme.fontUi; font.pixelSize: 12; font.weight: Font.Medium; color: Theme.fgSurfaceVariant }

                                RowLayout {
                                    Layout.fillWidth: true
                                    spacing: 8

                                    GlassPill {
                                        Layout.fillWidth: true; implicitHeight: 40; cornerRadius: 14; interactive: true; active: ShellState.lang === "en"
                                        Text { anchors.centerIn: parent; text: "English (Default)"; font.family: Theme.fontUi; font.pixelSize: 12; font.weight: Font.Medium; color: parent.active ? Theme.fgPrimaryContainer : Theme.fgSurface }
                                        MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: { if (ShellState.lang !== "en") ShellState.toggleLang(); } }
                                    }
                                    GlassPill {
                                        Layout.fillWidth: true; implicitHeight: 40; cornerRadius: 14; interactive: true; active: ShellState.lang === "pl"
                                        Text { anchors.centerIn: parent; text: "Polski"; font.family: Theme.fontUi; font.pixelSize: 12; font.weight: Font.Medium; color: parent.active ? Theme.fgPrimaryContainer : Theme.fgSurface }
                                        MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: { if (ShellState.lang !== "pl") ShellState.toggleLang(); } }
                                    }
                                }
                            }

                            // ------------------------------------------
                            // TAB 9: SYSTEM
                            // ------------------------------------------
                            ColumnLayout {
                                visible: ShellState.settingsTab === 9
                                Layout.fillWidth: true
                                spacing: 12

                                GlassPill {
                                    Layout.fillWidth: true
                                    implicitHeight: 50
                                    cornerRadius: 16
                                    interactive: true
                                    active: ShellState.gameMode

                                    RowLayout {
                                        anchors.fill: parent
                                        anchors.leftMargin: 16; anchors.rightMargin: 16
                                        Text { text: I18n.t("setGameMode"); font.family: Theme.fontUi; font.pixelSize: 13; font.weight: Font.Medium; color: ShellState.gameMode ? Theme.fgPrimaryContainer : Theme.fgSurface; Layout.fillWidth: true }
                                        Text { text: ShellState.gameMode ? "ON" : "OFF"; font.family: Theme.fontMono; font.pixelSize: 12; font.bold: true; color: Theme.primary }
                                    }
                                    MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: ShellState.toggleGameMode() }
                                }

                                GridLayout {
                                    Layout.fillWidth: true
                                    columns: 2
                                    rowSpacing: 10
                                    columnSpacing: 10

                                    GlassPill {
                                        Layout.fillWidth: true; implicitHeight: 48; cornerRadius: 16; interactive: true
                                        RowLayout {
                                            anchors.centerIn: parent; spacing: 8
                                            Text { text: ShellState.distroIcon; font.family: Theme.fontIcon; font.pixelSize: 17; color: Theme.primary }
                                            Text { text: I18n.t("aboutTitle"); font.family: Theme.fontUi; font.pixelSize: 12; font.weight: Font.Medium; color: Theme.fgSurface }
                                        }
                                        MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: ShellState.toggleAbout() }
                                    }

                                    GlassPill {
                                        Layout.fillWidth: true; implicitHeight: 48; cornerRadius: 16; interactive: true
                                        RowLayout {
                                            anchors.centerIn: parent; spacing: 8
                                            Text { text: "󰌌"; font.family: Theme.fontIcon; font.pixelSize: 17; color: Theme.tertiary }
                                            Text { text: I18n.t("cheatTitle"); font.family: Theme.fontUi; font.pixelSize: 12; font.weight: Font.Medium; color: Theme.fgSurface }
                                        }
                                        MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: ShellState.toggleCheatSheet() }
                                    }

                                    GlassPill {
                                        Layout.fillWidth: true; implicitHeight: 48; cornerRadius: 16; interactive: true
                                        RowLayout {
                                            anchors.centerIn: parent; spacing: 8
                                            Text { text: "󰑐"; font.family: Theme.fontIcon; font.pixelSize: 17; color: Theme.primary }
                                            Text { text: I18n.t("setReloadHypr"); font.family: Theme.fontUi; font.pixelSize: 12; font.weight: Font.Medium; color: Theme.fgSurface }
                                        }
                                        MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: ShellState.runCommand(["hyprctl", "reload"]) }
                                    }

                                    GlassPill {
                                        Layout.fillWidth: true; implicitHeight: 48; cornerRadius: 16; interactive: true
                                        RowLayout {
                                            anchors.centerIn: parent; spacing: 8
                                            Text { text: "󰓦"; font.family: Theme.fontIcon; font.pixelSize: 17; color: Theme.secondary }
                                            Text { text: I18n.t("setSyncDots"); font.family: Theme.fontUi; font.pixelSize: 12; font.weight: Font.Medium; color: Theme.fgSurface }
                                        }
                                        MouseArea {
                                            anchors.fill: parent; cursorShape: Qt.PointingHandCursor
                                            onClicked: ShellState.runCommand(["bash", "-lc", "$HOME/Vitrum/sync-from-system.sh && notify-send -a 'Vitrum' 'Synced to ~/Vitrum' 'Ready to commit & push!'"])
                                        }
                                    }

                                    GlassPill {
                                        Layout.fillWidth: true; implicitHeight: 48; cornerRadius: 16; interactive: true; active: true
                                        RowLayout {
                                            anchors.centerIn: parent; spacing: 8
                                            Text { text: "󰚰"; font.family: Theme.fontIcon; font.pixelSize: 17; color: Theme.fgPrimaryContainer }
                                            Text { text: I18n.t("setUpdateVitrum"); font.family: Theme.fontUi; font.pixelSize: 12; font.weight: Font.DemiBold; color: Theme.fgPrimaryContainer }
                                        }
                                        MouseArea {
                                            anchors.fill: parent; cursorShape: Qt.PointingHandCursor
                                            onClicked: ShellState.runCommand([Quickshell.env("HOME") + "/.local/bin/vitrum-update"])
                                        }
                                    }

                                    GlassPill {
                                        Layout.fillWidth: true; implicitHeight: 48; cornerRadius: 16; interactive: true
                                        RowLayout {
                                            anchors.centerIn: parent; spacing: 8
                                            Text { text: "󰜉"; font.family: Theme.fontIcon; font.pixelSize: 17; color: Theme.tertiary }
                                            Text { text: I18n.t("setRestartShell"); font.family: Theme.fontUi; font.pixelSize: 12; font.weight: Font.Medium; color: Theme.fgSurface }
                                        }
                                        MouseArea {
                                            anchors.fill: parent; cursorShape: Qt.PointingHandCursor
                                            onClicked: ShellState.restartShellClean()
                                        }
                                    }
                                }

                                // Device Profile: Auto | Desktop PC | Laptop
                                Text { text: I18n.t("setDeviceType"); font.family: Theme.fontUi; font.pixelSize: 12; font.weight: Font.Medium; color: Theme.fgSurfaceVariant }

                                RowLayout {
                                    Layout.fillWidth: true
                                    spacing: 8

                                    Repeater {
                                        model: [
                                            { id: "auto",    icon: "󰁹", label: I18n.t("devAuto") },
                                            { id: "desktop", icon: "󰍹", label: I18n.t("devDesktop") },
                                            { id: "laptop",  icon: "󰌢", label: I18n.t("devLaptop") }
                                        ]

                                        GlassPill {
                                            required property var modelData
                                            Layout.fillWidth: true
                                            implicitHeight: 40
                                            cornerRadius: 15
                                            interactive: true
                                            active: ShellState.deviceType === modelData.id

                                            RowLayout {
                                                anchors.centerIn: parent
                                                spacing: 6
                                                Text { text: parent.parent.modelData.icon; font.family: Theme.fontIcon; font.pixelSize: 15; color: parent.parent.active ? Theme.fgPrimaryContainer : Theme.primary }
                                                Text { text: parent.parent.modelData.label; font.family: Theme.fontUi; font.pixelSize: 12; font.weight: parent.parent.active ? Font.DemiBold : Font.Normal; color: parent.parent.active ? Theme.fgPrimaryContainer : Theme.fgSurface }
                                            }
                                            MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: ShellState.setSetting("deviceType", parent.modelData.id) }
                                        }
                                    }
                                }

                                RowLayout {
                                    Layout.fillWidth: true
                                    spacing: 10

                                    GlassPill {
                                        Layout.fillWidth: true; implicitHeight: 42; cornerRadius: 14; interactive: true
                                        RowLayout {
                                            anchors.centerIn: parent; spacing: 8
                                            Text { text: "󰓂"; font.family: Theme.fontIcon; font.pixelSize: 15; color: Theme.primary }
                                            Text { text: I18n.t("setCheckUpdate"); font.family: Theme.fontUi; font.pixelSize: 12; color: Theme.fgSurface }
                                        }
                                        MouseArea {
                                            anchors.fill: parent; cursorShape: Qt.PointingHandCursor
                                            onClicked: ShellState.runCommand([Quickshell.env("HOME") + "/.local/bin/vitrum-update", "--check", "--notify"])
                                        }
                                    }

                                    GlassPill {
                                        Layout.fillWidth: true; implicitHeight: 42; cornerRadius: 14; interactive: true
                                        RowLayout {
                                            anchors.centerIn: parent; spacing: 8
                                            Text { text: "󱁿"; font.family: Theme.fontIcon; font.pixelSize: 15; color: Theme.tertiary }
                                            Text { text: I18n.t("setLaunchWelcome"); font.family: Theme.fontUi; font.pixelSize: 12; color: Theme.fgSurface }
                                        }
                                        MouseArea {
                                            anchors.fill: parent; cursorShape: Qt.PointingHandCursor
                                            onClicked: ShellState.openWelcome()
                                        }
                                    }
                                }
                            }
                        }
                    }
                }
            }
        }
    }
}
