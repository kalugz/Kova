import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import "../services"

PanelWindow {
    id: win

    // Vitrum Settings — macOS Tahoe / VisionOS + Material 3 Expressive 10-Tab Studio
    // Lazy-loaded via ShellState.settingsOpen (0 MB idle RAM when closed)
    WlrLayershell.namespace: "quickshell-glass-settings"
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.keyboardFocus: WlrKeyboardFocus.OnDemand
    exclusionMode: ExclusionMode.Ignore

    implicitWidth: Math.min(990, Math.max(680, (screen ? screen.width : 1920) - 48))
    implicitHeight: Math.min(668, Math.max(460, (screen ? screen.height : 1080) - 68))
    color: "transparent"

    readonly property bool isSolid: ShellState.glassMode === "solid"
    readonly property bool isLiquid: ShellState.glassMode === "prism" || ShellState.glassMode === "optical"
    readonly property real winScreenX: Math.round(((screen ? screen.width : 1920) - win.width) / 2)
    readonly property real winScreenY: Math.round(((screen ? screen.height : 1080) - win.height) / 2)

    VitrumBackdrop {
        id: settingsBackdrop
        screen: win.screen
        active: true
        captureWindows: true
        refreshMs: 450
        regionX: Math.max(0, win.winScreenX - 44)
        regionY: Math.max(0, win.winScreenY - 44)
        regionW: win.width + 88
        regionH: win.height + 88
    }

    property bool entered: false
    property string searchQuery: ""
    property string wifiPasswordSsid: ""
    property int barSubTab: 0 // 0 = Top Bar, 1 = Dock & Apps, 2 = Control Center
    property string dockAppQuery: ""

    // On-demand Display & Monitor Manager + optional ddcutil state (0 MB when Settings closed!)
    property var displayMonitors: []
    property bool hasDdcutil: false
    property bool ddcProbing: false
    property var ddcDisplays: []
    property string ddcReason: ""
    property string dispToastMsg: ""
    property int pendingDdcNum: -1
    property int pendingDdcVal: 50

    function refreshDisplays() {
        if (!ShellState.displayPanelEnabled) return;
        if (!dispListProc.running) dispListProc.running = true;
    }

    function probeDdcDisplays() {
        if (!hasDdcutil || ddcProbing || ddcProbeProc.running) return;
        ddcProbing = true;
        ddcProbeProc.running = true;
    }

    function applyMonitorCfg(mon, newMode, newPos, newScale, newVrr) {
        const script = Quickshell.env("HOME") + "/.local/bin/qs-display";
        Quickshell.execDetached([
            script, "apply", mon.name, newMode, newPos, String(newScale), newVrr ? "1" : "0"
        ]);
        dispRefreshAfterTimer.restart();
    }

    function toggleMonitorEnabled(mon) {
        if (!mon || (!mon.disabled && !mon.canDisable)) return;
        const script = Quickshell.env("HOME") + "/.local/bin/qs-display";
        Quickshell.execDetached([script, "toggle", mon.name, mon.disabled ? "enable" : "disable"]);
        dispRefreshAfterTimer.restart();
    }

    function saveMonitorsLua() {
        if (!dispSaveProc.running) dispSaveProc.running = true;
    }

    function scheduleDdcBrightness(dispNum, pct) {
        pendingDdcNum = dispNum;
        pendingDdcVal = Math.max(0, Math.min(100, Math.round(pct)));
        PowerService.showExternalBrightnessOsd(pendingDdcVal);
        ddcApplyTimer.restart();
    }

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

    // Grouped sidebar navigation metadata (macOS System Settings categories)
    readonly property var navItems: [
        { idx: 0, grp: "appear", icon: "󰂵", label: I18n.t("setTabGlass"),   col: Theme.primary,   kw: "glass solid blur frosted prism optical refraction bezel tint rim rounding gaps opacity animation game mode fullscreen" },
        { idx: 1, grp: "appear", icon: "󰸉", label: I18n.t("setTabTheme"),   col: Theme.tertiary,  kw: "theme dark light matugen catppuccin tokyo night gruvbox nord dracula rose pine everforest kanagawa wallpaper slideshow" },
        { idx: 2, grp: "work",   icon: "󰘮", label: I18n.t("setTabBar"),     col: Theme.secondary, kw: "bar panel top bottom left right pills floating attached height workspace launcher dock apps pin control center lyrics clock" },
        { idx: 3, grp: "work",   icon: "󰖲", label: I18n.t("setTabWidgets"), col: Theme.primary,   kw: "desktop widgets clock weather stats media calendar focus pomodoro notes sticky quick launch arrange layout" },
        { idx: 4, grp: "hw",     icon: "󰕾", label: I18n.t("setTabAudio"),   col: Theme.tertiary,  kw: "audio volume speaker microphone mixer app streams pipewire" },
        { idx: 5, grp: "hw",     icon: "󰺢", label: I18n.t("setTabEq"),      col: Theme.primary,   kw: "equalizer eq 10-band bass treble vocal rock gaming json import export auto profile device" },
        { idx: 6, grp: "hw",     icon: "󰍹", label: I18n.t("setTabDisplay"), col: Theme.secondary, kw: "display monitor screen hz refresh rate scale vrr night light warmth temperature ddcutil brightness nwg-displays" },
        { idx: 7, grp: "hw",     icon: "󰖩", label: I18n.t("setTabNetwork"), col: Theme.primary,   kw: "wifi wi-fi wireless network ssid bluetooth bt pair connect battery" },
        { idx: 8, grp: "sys",    icon: "󰖐", label: I18n.t("setTabWeather"), col: Theme.tertiary,  kw: "weather city location latitude longitude language english polski region" },
        { idx: 9, grp: "sys",    icon: ShellState.distroIcon, label: I18n.t("setTabSystem"), col: Theme.secondary, kw: "system about keybinds cheat sheet reload hyprland sync update vitrum restart shell doctor device desktop laptop welcome" }
    ]

    // Quick-jump index for live Settings search
    readonly property var searchIndex: [
        { tab: 0, sub: -1, icon: "󰆢", label: I18n.t("glassSolid") + " / " + I18n.t("glassPrism"), subLbl: I18n.t("setTabGlass"), kw: "solid no blur frosted prism liquid optical glass mode" },
        { tab: 0, sub: -1, icon: "󰖨", label: I18n.t("setLiveRefraction"), subLbl: I18n.t("setTabGlass"), kw: "live refraction window distortion bar dock" },
        { tab: 0, sub: -1, icon: "󰊴", label: I18n.t("setAutoGameMode"), subLbl: I18n.t("setTabGlass"), kw: "game mode auto fullscreen gamescope fps" },
        { tab: 0, sub: -1, icon: "󰘖", label: I18n.t("setRounding") + " / " + I18n.t("setGapsOut"), subLbl: I18n.t("setTabGlass"), kw: "rounding corner gaps opacity blur animation speed" },
        { tab: 1, sub: -1, icon: "󰏘", label: I18n.t("setColorThemes"), subLbl: I18n.t("setTabTheme"), kw: "theme color preset matugen catppuccin tokyo nord gruvbox dracula dark light" },
        { tab: 1, sub: -1, icon: "󰸉", label: I18n.t("setSlideshow"), subLbl: I18n.t("setTabTheme"), kw: "wallpaper slideshow carousel wallhaven schedule day night" },
        { tab: 2, sub: 0,  icon: "󰘔", label: I18n.t("subTabBar"), subLbl: I18n.t("setTabBar"), kw: "bar panel top bottom left right pills floating attached height lyrics clock workspace launcher" },
        { tab: 2, sub: 1,  icon: "󱂬", label: I18n.t("subTabDock"), subLbl: I18n.t("setTabBar"), kw: "dock autohide icon size pin apps monitors" },
        { tab: 2, sub: 2,  icon: "󰘮", label: I18n.t("subTabCc"), subLbl: I18n.t("setTabBar"), kw: "control center tiles sections alerts clipboard" },
        { tab: 3, sub: -1, icon: "󰖲", label: I18n.t("setTabWidgets"), subLbl: I18n.t("setTabWidgets"), kw: "widget clock weather stats media calendar focus pomodoro notes sticky quick launch arrange" },
        { tab: 4, sub: -1, icon: "󰕾", label: I18n.t("appMixerTitle"), subLbl: I18n.t("setTabAudio"), kw: "audio volume mic mixer app stream pipewire" },
        { tab: 5, sub: -1, icon: "󰺢", label: I18n.t("eqTitle"), subLbl: I18n.t("setTabEq"), kw: "eq equalizer 10-band bass treble json import export auto profile" },
        { tab: 6, sub: -1, icon: "󰍹", label: I18n.t("dispMonitorsTitle"), subLbl: I18n.t("setTabDisplay"), kw: "monitor display hz refresh rate scale vrr position monitors.lua ddcutil brightness" },
        { tab: 6, sub: -1, icon: "󰈈", label: I18n.t("nightLight"), subLbl: I18n.t("setTabDisplay"), kw: "night light warmth temperature blue filter hyprsunset" },
        { tab: 7, sub: -1, icon: "󰖩", label: I18n.t("netWifi") + " & " + I18n.t("netBt"), subLbl: I18n.t("setTabNetwork"), kw: "wifi wi-fi wireless network bluetooth bt connect scan battery" },
        { tab: 8, sub: -1, icon: "󰖐", label: I18n.t("setTabWeather"), subLbl: I18n.t("setTabWeather"), kw: "weather city location language english polski" },
        { tab: 9, sub: -1, icon: "󰚰", label: I18n.t("setUpdateVitrum") + " / Doctor", subLbl: I18n.t("setTabSystem"), kw: "system update restart reload sync doctor about keybinds device laptop desktop welcome" }
    ]

    readonly property var searchResults: {
        const q = searchQuery.trim().toLowerCase();
        if (q.length === 0) return [];
        const tokens = q.split(/\s+/).filter(t => t.length > 0);
        return searchIndex.filter(it => {
            const hay = (it.label + " " + it.subLbl + " " + it.kw).toLowerCase();
            for (let i = 0; i < tokens.length; i++) {
                if (!hay.includes(tokens[i])) return false;
            }
            return true;
        });
    }

    readonly property var currentNavItem: navItems[Math.max(0, Math.min(navItems.length - 1, ShellState.settingsTab))]

    readonly property string headerStatusPill: {
        switch (ShellState.settingsTab) {
            case 0: return ShellState.glassMode.toUpperCase() + (ShellState.gameMode ? " • GAME" : "");
            case 1: return (Theme.isDark ? "Dark" : "Light") + " • " + ShellState.colorPreset;
            case 2: return ShellState.barPosition.toUpperCase() + " • " + ShellState.barStyle;
            case 3: return ShellState.showDesktopWidgets ? "ON" : "OFF";
            case 4: return Math.round(AudioService.volume * 100) + "%";
            case 5: return ShellState.eqEnabled ? ("ON • " + ShellState.eqPreset) : "OFF";
            case 6: return displayMonitors.length > 0 ? (displayMonitors.length + " display" + (displayMonitors.length > 1 ? "s" : "")) : (ShellState.nightLight ? (ShellState.nightLightTemp + "K") : "Display");
            case 7: return NetworkService.wifiSsid || (NetworkService.ethernet ? "Ethernet" : (NetworkService.btConnectedName || "Offline"));
            case 8: return WeatherService.city + " • " + WeatherService.tempC + "°C";
            case 9: return ShellState.distroName;
            default: return "";
        }
    }

    Component.onCompleted: {
        Qt.callLater(() => { entered = true; });
        if (ShellState.settingsTab === 6) refreshDisplays();
        else if (ShellState.settingsTab === 7) {
            NetworkService.refreshWifi(false);
            NetworkService.refreshBt();
        }
    }

    Connections {
        target: ShellState
        function onSettingsTabChanged() {
            tabRevealAnim.restart();
            settingsFlick.contentY = 0;
            if (ShellState.settingsTab === 6) win.refreshDisplays();
            else if (ShellState.settingsTab === 7) {
                NetworkService.refreshWifi(false);
                NetworkService.refreshBt();
            }
        }
    }

    onBarSubTabChanged: {
        tabRevealAnim.restart();
        settingsFlick.contentY = 0;
    }

    Timer { id: dispRefreshAfterTimer; interval: 420; repeat: false; onTriggered: win.refreshDisplays() }
    Timer { id: dispToastTimer; interval: 2400; repeat: false; onTriggered: win.dispToastMsg = "" }

    Timer {
        id: ddcApplyTimer
        interval: 280
        repeat: false
        onTriggered: {
            if (win.pendingDdcNum > 0) {
                Quickshell.execDetached([
                    Quickshell.env("HOME") + "/.local/bin/qs-display",
                    "ddc-set", String(win.pendingDdcNum), String(win.pendingDdcVal)
                ]);
            }
        }
    }

    Process {
        id: dispListProc
        command: [Quickshell.env("HOME") + "/.local/bin/qs-display", "list"]
        stdout: SplitParser {
            splitMarker: ""
            onRead: data => {
                try {
                    const parsed = JSON.parse(data.trim());
                    win.displayMonitors = Array.isArray(parsed.monitors) ? parsed.monitors : [];
                    win.hasDdcutil = !!parsed.hasDdcutil;
                    if (win.hasDdcutil && win.ddcDisplays.length === 0) win.probeDdcDisplays();
                } catch (e) {}
            }
        }
    }

    Process {
        id: ddcProbeProc
        command: [Quickshell.env("HOME") + "/.local/bin/qs-display", "ddc-probe"]
        stdout: SplitParser {
            splitMarker: ""
            onRead: data => {
                win.ddcProbing = false;
                try {
                    const parsed = JSON.parse(data.trim());
                    win.ddcDisplays = Array.isArray(parsed.displays) ? parsed.displays : [];
                    win.ddcReason = parsed.reason || "";
                } catch (e) {}
            }
        }
        onRunningChanged: if (!running) win.ddcProbing = false
    }

    Process {
        id: dispSaveProc
        command: [Quickshell.env("HOME") + "/.local/bin/qs-display", "save"]
        stdout: SplitParser {
            splitMarker: ""
            onRead: data => {
                try {
                    const r = JSON.parse(data.trim());
                    if (r && r.ok) {
                        win.dispToastMsg = I18n.t("dispSavedToast");
                        dispToastTimer.restart();
                    }
                } catch (e) {}
            }
        }
    }

    FocusScope {
        anchors.fill: parent
        focus: true
        Keys.onEscapePressed: {
            if (win.searchQuery.length > 0) {
                win.searchQuery = "";
                searchBox.text = "";
            } else {
                ShellState.closeAll();
            }
        }

        GlassPill {
            backdrop: settingsBackdrop
            screenX: win.winScreenX + x
            screenY: win.winScreenY + y
            dropShadow: true
            shadowPad: 10
            refractTintAlpha: Theme.isDark ? 0.17 : 0.24
            anchors.centerIn: parent
            width: win.width - 24
            height: win.height - 24
            cornerRadius: 28

            opacity: win.entered ? 1.0 : 0.0
            scale: win.entered ? 1.0 : 0.94

            Behavior on opacity { NumberAnimation { duration: ShellState.animMs(170); easing.type: Easing.OutCubic } }
            Behavior on scale { NumberAnimation { duration: ShellState.animMs(260); easing.type: Easing.OutBack; easing.overshoot: 0.55 } }

            RowLayout {
                anchors.fill: parent
                anchors.margins: 18
                spacing: 16

                // ======================================================
                // LEFT NAVIGATION SIDEBAR (macOS Tahoe style + Live Search)
                // ======================================================
                Rectangle {
                    Layout.preferredWidth: 244
                    Layout.fillHeight: true
                    radius: 22
                    color: win.isSolid
                        ? Qt.rgba(Theme.surfaceContainerLow.r, Theme.surfaceContainerLow.g, Theme.surfaceContainerLow.b, 0.98)
                        : (win.isLiquid
                            ? Qt.rgba(Theme.surfaceContainerLow.r, Theme.surfaceContainerLow.g, Theme.surfaceContainerLow.b, Theme.isDark ? 0.13 : 0.22)
                            : Qt.rgba(Theme.surfaceContainerLow.r, Theme.surfaceContainerLow.g, Theme.surfaceContainerLow.b, Theme.isDark ? 0.34 : 0.44))
                    border.width: 1
                    border.color: win.isSolid
                        ? Qt.rgba(Theme.glassBorder.r, Theme.glassBorder.g, Theme.glassBorder.b, 0.52)
                        : (win.isLiquid
                            ? Qt.rgba(1, 1, 1, Theme.isDark ? 0.20 : 0.58)
                            : Qt.rgba(1, 1, 1, Theme.isDark ? 0.12 : 0.45))

                    Rectangle {
                        visible: win.isLiquid
                        anchors.fill: parent
                        radius: 22
                        gradient: Gradient {
                            GradientStop { position: 0.0; color: Qt.rgba(1, 1, 1, Theme.isDark ? 0.07 : 0.24) }
                            GradientStop { position: 0.25; color: "transparent" }
                        }
                    }

                    ColumnLayout {
                        anchors.fill: parent
                        anchors.margins: 12
                        spacing: 8

                        // Studio Header Badge
                        RowLayout {
                            Layout.fillWidth: true
                            Layout.bottomMargin: 2
                            spacing: 10

                            Rectangle {
                                implicitWidth: 34
                                implicitHeight: 34
                                radius: 11
                                gradient: Gradient {
                                    GradientStop { position: 0.0; color: Qt.rgba(Theme.primary.r, Theme.primary.g, Theme.primary.b, 0.28) }
                                    GradientStop { position: 1.0; color: Qt.rgba(Theme.tertiary.r, Theme.tertiary.g, Theme.tertiary.b, 0.18) }
                                }
                                border.width: 1
                                border.color: Qt.rgba(Theme.primary.r, Theme.primary.g, Theme.primary.b, 0.45)

                                Text {
                                    anchors.centerIn: parent
                                    text: ShellState.distroIcon
                                    font.family: Theme.fontIcon
                                    font.pixelSize: 17
                                    color: Theme.primary
                                }
                            }

                            ColumnLayout {
                                Layout.fillWidth: true
                                spacing: 0
                                Text {
                                    text: I18n.t("settingsTitle")
                                    font.family: Theme.fontUi
                                    font.pixelSize: 14
                                    font.weight: Font.Bold
                                    color: Theme.fgSurface
                                    elide: Text.ElideRight
                                    Layout.fillWidth: true
                                }
                                Text {
                                    text: "Vitrum v3.3  •  " + ShellState.distroName
                                    font.family: Theme.fontMono
                                    font.pixelSize: 10
                                    color: Theme.fgSurfaceVariant
                                    opacity: 0.78
                                    elide: Text.ElideRight
                                    Layout.fillWidth: true
                                }
                            }
                        }

                        // Live Search Input Pill
                        Rectangle {
                            Layout.fillWidth: true
                            implicitHeight: 34
                            radius: 12
                            color: Qt.rgba(Theme.surfaceContainerHigh.r, Theme.surfaceContainerHigh.g, Theme.surfaceContainerHigh.b, win.isSolid ? 0.92 : (Theme.isDark ? 0.42 : 0.56))
                            border.width: 1
                            border.color: searchBox.activeFocus ? Theme.primary : Qt.rgba(Theme.glassBorder.r, Theme.glassBorder.g, Theme.glassBorder.b, 0.35)
                            Behavior on border.color { ColorAnimation { duration: 130 } }

                            RowLayout {
                                anchors.fill: parent
                                anchors.leftMargin: 10
                                anchors.rightMargin: 8
                                spacing: 7

                                Text { text: "󰍉"; font.family: Theme.fontIcon; font.pixelSize: 14; color: searchBox.activeFocus ? Theme.primary : Theme.fgSurfaceVariant }

                                TextInput {
                                    id: searchBox
                                    Layout.fillWidth: true
                                    font.family: Theme.fontUi
                                    font.pixelSize: 12
                                    color: Theme.fgSurface
                                    selectionColor: Theme.primaryContainer
                                    selectedTextColor: Theme.fgPrimaryContainer
                                    clip: true
                                    onTextChanged: win.searchQuery = text

                                    Text {
                                        anchors.verticalCenter: parent.verticalCenter
                                        text: I18n.t("setSearchHint")
                                        font: parent.font
                                        color: Theme.fgSurfaceVariant
                                        opacity: 0.68
                                        visible: parent.text.length === 0
                                    }
                                }

                                Text {
                                    visible: win.searchQuery.length > 0
                                    text: "󰅖"
                                    font.family: Theme.fontIcon
                                    font.pixelSize: 12
                                    color: Theme.fgSurfaceVariant
                                    MouseArea {
                                        anchors.fill: parent
                                        anchors.margins: -4
                                        cursorShape: Qt.PointingHandCursor
                                        onClicked: { searchBox.text = ""; win.searchQuery = ""; }
                                    }
                                }
                            }
                        }

                        // Scrollable Sidebar Body (Search Results OR Grouped Nav Categories)
                        Flickable {
                            Layout.fillWidth: true
                            Layout.fillHeight: true
                            contentHeight: sideCol.implicitHeight
                            clip: true
                            boundsBehavior: Flickable.StopAtBounds

                            ColumnLayout {
                                id: sideCol
                                width: parent.width
                                spacing: 3

                                // SEARCH RESULTS VIEW
                                ColumnLayout {
                                    visible: win.searchQuery.trim().length > 0
                                    Layout.fillWidth: true
                                    spacing: 4

                                    Repeater {
                                        model: win.searchResults

                                        Rectangle {
                                            id: srItem
                                            required property var modelData
                                            Layout.fillWidth: true
                                            implicitHeight: 42
                                            radius: 12
                                            color: srMouse.containsMouse
                                                ? Qt.rgba(Theme.primaryContainer.r, Theme.primaryContainer.g, Theme.primaryContainer.b, 0.55)
                                                : Qt.rgba(Theme.surfaceContainerHigh.r, Theme.surfaceContainerHigh.g, Theme.surfaceContainerHigh.b, 0.25)
                                            border.width: srMouse.containsMouse ? 1 : 0
                                            border.color: Qt.rgba(Theme.primary.r, Theme.primary.g, Theme.primary.b, 0.50)

                                            RowLayout {
                                                anchors.fill: parent
                                                anchors.leftMargin: 9; anchors.rightMargin: 9
                                                spacing: 8

                                                Rectangle {
                                                    implicitWidth: 24; implicitHeight: 24; radius: 7
                                                    color: Qt.rgba(Theme.primary.r, Theme.primary.g, Theme.primary.b, 0.18)
                                                    Text { anchors.centerIn: parent; text: srItem.modelData.icon; font.family: Theme.fontIcon; font.pixelSize: 13; color: Theme.primary }
                                                }
                                                ColumnLayout {
                                                    Layout.fillWidth: true
                                                    spacing: 0
                                                    Text { text: srItem.modelData.label; font.family: Theme.fontUi; font.pixelSize: 12; font.weight: Font.Medium; color: Theme.fgSurface; elide: Text.ElideRight; Layout.fillWidth: true }
                                                    Text { text: srItem.modelData.subLbl; font.family: Theme.fontMono; font.pixelSize: 9; color: Theme.fgSurfaceVariant; elide: Text.ElideRight; Layout.fillWidth: true }
                                                }
                                                Text { text: "󰁔"; font.family: Theme.fontIcon; font.pixelSize: 12; color: Theme.primary; opacity: srMouse.containsMouse ? 1.0 : 0.45 }
                                            }

                                            MouseArea {
                                                id: srMouse
                                                anchors.fill: parent
                                                hoverEnabled: true
                                                cursorShape: Qt.PointingHandCursor
                                                onClicked: {
                                                    ShellState.settingsTab = srItem.modelData.tab;
                                                    if (srItem.modelData.sub >= 0) win.barSubTab = srItem.modelData.sub;
                                                    searchBox.text = "";
                                                    win.searchQuery = "";
                                                }
                                            }
                                        }
                                    }

                                    Text {
                                        visible: win.searchResults.length === 0
                                        Layout.fillWidth: true
                                        Layout.topMargin: 14
                                        horizontalAlignment: Text.AlignHCenter
                                        text: I18n.t("setNoSearchMatch")
                                        font.family: Theme.fontUi
                                        font.pixelSize: 12
                                        color: Theme.fgSurfaceVariant
                                        opacity: 0.75
                                    }
                                }

                                // STANDARD GROUPED NAVIGATION VIEW
                                ColumnLayout {
                                    visible: win.searchQuery.trim().length === 0
                                    Layout.fillWidth: true
                                    spacing: 3

                                    Repeater {
                                        model: [
                                            { id: "appear", label: I18n.t("setGrpAppear"), items: [0, 1] },
                                            { id: "work",   label: I18n.t("setGrpWork"),   items: [2, 3] },
                                            { id: "hw",     label: I18n.t("setGrpHardware"), items: [4, 5, 6, 7] },
                                            { id: "sys",    label: I18n.t("setGrpSystem"), items: [8, 9] }
                                        ]

                                        ColumnLayout {
                                            id: grpCol
                                            required property var modelData
                                            required property int index
                                            Layout.fillWidth: true
                                            Layout.topMargin: index === 0 ? 2 : 8
                                            spacing: 3

                                            Text {
                                                text: grpCol.modelData.label
                                                font.family: Theme.fontMono
                                                font.pixelSize: 10
                                                font.bold: true
                                                font.letterSpacing: 1.0
                                                color: Theme.fgSurfaceVariant
                                                opacity: 0.68
                                                Layout.leftMargin: 8
                                                Layout.bottomMargin: 2
                                            }

                                            Repeater {
                                                model: grpCol.modelData.items

                                                Rectangle {
                                                    id: navBtn
                                                    required property int modelData
                                                    readonly property var itemObj: win.navItems[modelData]
                                                    readonly property bool active: ShellState.settingsTab === modelData

                                                    Layout.fillWidth: true
                                                    implicitHeight: 36
                                                    radius: 12
                                                    color: active
                                                        ? (win.isSolid
                                                            ? Theme.primaryContainer
                                                            : Qt.rgba(Theme.primaryContainer.r, Theme.primaryContainer.g, Theme.primaryContainer.b, Theme.isDark ? 0.78 : 0.86))
                                                        : (navMouse.containsMouse
                                                            ? Qt.rgba(Theme.surfaceContainerHigh.r, Theme.surfaceContainerHigh.g, Theme.surfaceContainerHigh.b, 0.48)
                                                            : "transparent")
                                                    border.width: active ? 1 : 0
                                                    border.color: Qt.rgba(Theme.primary.r, Theme.primary.g, Theme.primary.b, 0.55)
                                                    Behavior on color { ColorAnimation { duration: 140 } }

                                                    RowLayout {
                                                        anchors.fill: parent
                                                        anchors.leftMargin: 8
                                                        anchors.rightMargin: 10
                                                        spacing: 9

                                                        // Tinted squircle icon badge (macOS System Settings look)
                                                        Rectangle {
                                                            implicitWidth: 24
                                                            implicitHeight: 24
                                                            radius: 7
                                                            color: navBtn.active
                                                                ? Qt.rgba(navBtn.itemObj.col.r, navBtn.itemObj.col.g, navBtn.itemObj.col.b, Theme.isDark ? 0.34 : 0.24)
                                                                : Qt.rgba(navBtn.itemObj.col.r, navBtn.itemObj.col.g, navBtn.itemObj.col.b, Theme.isDark ? 0.16 : 0.14)
                                                            Text {
                                                                anchors.centerIn: parent
                                                                text: navBtn.itemObj.icon
                                                                font.family: Theme.fontIcon
                                                                font.pixelSize: 13
                                                                color: navBtn.active ? Theme.fgPrimaryContainer : navBtn.itemObj.col
                                                            }
                                                        }

                                                        Text {
                                                            text: navBtn.itemObj.label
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
                                                        onClicked: ShellState.settingsTab = navBtn.modelData
                                                    }
                                                }
                                            }
                                        }
                                    }
                                }
                            }
                        }

                        // Compact Footer Status Pill
                        Rectangle {
                            Layout.fillWidth: true
                            implicitHeight: 28
                            radius: 10
                            color: Qt.rgba(Theme.surfaceContainerHigh.r, Theme.surfaceContainerHigh.g, Theme.surfaceContainerHigh.b, win.isSolid ? 0.85 : 0.30)
                            border.width: 1
                            border.color: Qt.rgba(Theme.glassBorder.r, Theme.glassBorder.g, Theme.glassBorder.b, 0.28)

                            RowLayout {
                                anchors.fill: parent
                                anchors.leftMargin: 9; anchors.rightMargin: 9
                                spacing: 6
                                Rectangle { width: 7; height: 7; radius: 3.5; color: ShellState.gameMode ? Theme.tertiary : Theme.primary }
                                Text {
                                    text: ShellState.glassMode.toUpperCase() + "  •  " + ShellState.colorPreset
                                    font.family: Theme.fontMono
                                    font.pixelSize: 10
                                    color: Theme.fgSurfaceVariant
                                    elide: Text.ElideRight
                                    Layout.fillWidth: true
                                }
                            }
                        }
                    }
                }

                // ======================================================
                // RIGHT CONTENT AREA (Header + Smooth Tabbed Cards)
                // ======================================================
                ColumnLayout {
                    Layout.fillWidth: true
                    Layout.fillHeight: true
                    spacing: 12

                    // Sticky Tab Header Bar
                    RowLayout {
                        Layout.fillWidth: true
                        spacing: 12

                        Rectangle {
                            implicitWidth: 36
                            implicitHeight: 36
                            radius: 12
                            color: Qt.rgba(win.currentNavItem.col.r, win.currentNavItem.col.g, win.currentNavItem.col.b, Theme.isDark ? 0.22 : 0.16)
                            border.width: 1
                            border.color: Qt.rgba(win.currentNavItem.col.r, win.currentNavItem.col.g, win.currentNavItem.col.b, 0.36)

                            Text {
                                anchors.centerIn: parent
                                text: win.currentNavItem.icon
                                font.family: Theme.fontIcon
                                font.pixelSize: 18
                                color: win.currentNavItem.col
                            }
                        }

                        Text {
                            text: win.currentNavItem.label
                            font.family: Theme.fontUi
                            font.pixelSize: 17
                            font.weight: Font.Bold
                            color: Theme.fgSurface
                            Layout.fillWidth: true
                            elide: Text.ElideRight
                        }

                        // Live context status badge
                        Rectangle {
                            visible: win.headerStatusPill.length > 0
                            implicitWidth: hdrStatTxt.implicitWidth + 18
                            implicitHeight: 26
                            radius: 13
                            color: Qt.rgba(Theme.primaryContainer.r, Theme.primaryContainer.g, Theme.primaryContainer.b, Theme.isDark ? 0.42 : 0.56)
                            border.width: 1
                            border.color: Qt.rgba(Theme.primary.r, Theme.primary.g, Theme.primary.b, 0.32)
                            Text {
                                id: hdrStatTxt
                                anchors.centerIn: parent
                                text: win.headerStatusPill
                                font.family: Theme.fontMono
                                font.pixelSize: 10
                                font.bold: true
                                color: Theme.fgPrimaryContainer
                            }
                        }

                        GlassPill {
                            implicitWidth: 34
                            implicitHeight: 34
                            cornerRadius: 17
                            interactive: true
                            Text { anchors.centerIn: parent; text: "󰅖"; font.family: Theme.fontIcon; font.pixelSize: 14; color: Theme.fgSurface }
                            MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: ShellState.closeAll() }
                        }
                    }

                    Rectangle { Layout.fillWidth: true; height: 1; color: Theme.glassBorder; opacity: 0.32 }

                    // Scrollable Tab Content
                    Flickable {
                        id: settingsFlick
                        Layout.fillWidth: true
                        Layout.fillHeight: true
                        contentHeight: tabBody.implicitHeight + 16
                        clip: true
                        boundsBehavior: Flickable.StopAtBounds

                        NumberAnimation {
                            id: tabRevealAnim
                            target: tabBody
                            property: "opacity"
                            from: 0.25
                            to: 1.0
                            duration: ShellState.animMs(170)
                            easing.type: Easing.OutCubic
                        }

                        ColumnLayout {
                            id: tabBody
                            width: settingsFlick.width
                            spacing: 12

                            // ==================================================
                            // TAB 0: GLASS & LAYOUT
                            // ==================================================
                            ColumnLayout {
                                visible: ShellState.settingsTab === 0
                                Layout.fillWidth: true
                                spacing: 12

                                SettingsCard {
                                    title: I18n.t("setCardSurface")
                                    icon: "󰂵"

                                    SegmentedControl {
                                        model: [
                                            { id: "solid",   icon: "󰆢", label: I18n.t("glassSolid") },
                                            { id: "frosted", icon: "󰂵", label: I18n.t("glassSilk") },
                                            { id: "prism",   icon: "󰖨", label: I18n.t("glassPrism") },
                                            { id: "optical", icon: "󰈈", label: I18n.t("glassOptical") }
                                        ]
                                        currentValue: ShellState.glassMode
                                        onSelected: id => ShellState.setGlassMode(id)
                                    }

                                    // One-Click Glass Presets (hidden in Solid mode)
                                    ColumnLayout {
                                        visible: ShellState.glassMode !== "solid"
                                        Layout.fillWidth: true
                                        spacing: 6

                                        Text { text: I18n.t("setGlassPresets"); font.family: Theme.fontUi; font.pixelSize: 11; font.weight: Font.Medium; color: Theme.fgSurfaceVariant }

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
                                                    implicitHeight: 36
                                                    cornerRadius: 13
                                                    interactive: true
                                                    RowLayout {
                                                        anchors.centerIn: parent
                                                        spacing: 5
                                                        Text { text: parent.parent.modelData.icon; font.family: Theme.fontIcon; font.pixelSize: 14; color: Theme.primary }
                                                        Text { text: parent.parent.modelData.label; font.family: Theme.fontUi; font.pixelSize: 11; font.weight: Font.Medium; color: Theme.fgSurface }
                                                    }
                                                    MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: ShellState.applyGlassPreset(parent.modelData.id) }
                                                }
                                            }
                                        }
                                    }

                                    VitrumToggle {
                                        visible: ShellState.glassMode === "prism"
                                        icon: "󰖨"
                                        title: I18n.t("setLiveRefraction")
                                        subtitle: I18n.t("setLiveRefractionHint")
                                        checked: ShellState.liveWindowRefraction
                                        onToggled: ShellState.setGlassProp("liveWindowRefraction", !ShellState.liveWindowRefraction)
                                    }

                                    VitrumToggle {
                                        icon: "󰊴"
                                        accentColor: Theme.tertiary
                                        title: I18n.t("setAutoGameMode")
                                        subtitle: I18n.t("setAutoGameModeHint")
                                        checked: ShellState.gameModeAutoFullscreen
                                        onToggled: ShellState.setSetting("gameModeAutoFullscreen", !ShellState.gameModeAutoFullscreen)
                                    }
                                }

                                SettingsCard {
                                    visible: ShellState.glassMode !== "solid"
                                    title: I18n.t("setCardOptical")
                                    icon: "󰖨"
                                    accentColor: Theme.tertiary

                                    SettingSlider {
                                        visible: ShellState.glassMode === "prism" || ShellState.glassMode === "optical"
                                        Layout.fillWidth: true
                                        icon: "󰖨"
                                        label: I18n.t("setRefraction")
                                        from: 0; to: 26; step: 1; suffix: " px"
                                        value: ShellState.refraction
                                        onChangedValue: v => ShellState.setAppearanceNumber("refraction", v)
                                    }

                                    SettingSlider {
                                        visible: ShellState.glassMode === "prism" || ShellState.glassMode === "optical"
                                        Layout.fillWidth: true
                                        icon: "󰘖"
                                        label: I18n.t("setBulb")
                                        from: 6; to: 36; step: 1; suffix: " px"
                                        value: ShellState.bulb
                                        onChangedValue: v => ShellState.setAppearanceNumber("bulb", v)
                                    }

                                    SettingSlider {
                                        Layout.fillWidth: true
                                        icon: "󰂵"
                                        label: I18n.t("setBlurSize")
                                        from: 1; to: 14; step: 1
                                        value: ShellState.blurSize
                                        onChangedValue: v => ShellState.setAppearanceNumber("blurSize", v)
                                    }

                                    SettingSlider {
                                        Layout.fillWidth: true
                                        icon: "󰌁"
                                        label: I18n.t("setGlassTint")
                                        from: 0.08; to: 0.60; step: 0.02; isPercent: true
                                        value: ShellState.glassTint
                                        onChangedValue: v => ShellState.setGlassProp("glassTint", v)
                                    }

                                    SettingSlider {
                                        visible: ShellState.glassMode === "prism"
                                        Layout.fillWidth: true
                                        icon: "󰏘"
                                        label: I18n.t("setGlassDispersion")
                                        from: 0.0; to: 1.0; step: 0.05; isPercent: true
                                        value: ShellState.glassDispersion
                                        onChangedValue: v => ShellState.setGlassProp("glassDispersion", v)
                                    }

                                    SettingSlider {
                                        Layout.fillWidth: true
                                        icon: "󰌵"
                                        label: I18n.t("setGlassRim")
                                        from: 0.0; to: 1.5; step: 0.05; isPercent: true
                                        value: ShellState.glassRim
                                        onChangedValue: v => ShellState.setGlassProp("glassRim", v)
                                    }

                                    SettingSlider {
                                        visible: ShellState.glassMode === "prism"
                                        Layout.fillWidth: true
                                        icon: "󰃠"
                                        label: I18n.t("setGlassVibrancy")
                                        from: 0.85; to: 1.60; step: 0.05; isPercent: true
                                        value: ShellState.glassVibrancy
                                        onChangedValue: v => ShellState.setGlassProp("glassVibrancy", v)
                                    }

                                    VitrumToggle {
                                        visible: ShellState.glassMode === "prism"
                                        icon: "󰖨"
                                        title: I18n.t("setGlassCornerRim")
                                        subtitle: I18n.t("setGlassCornerRimHint")
                                        checked: ShellState.glassCornerRim
                                        onToggled: ShellState.setGlassProp("glassCornerRim", !ShellState.glassCornerRim)
                                    }
                                }

                                SettingsCard {
                                    title: I18n.t("setCardGeometry")
                                    icon: "󰖲"
                                    accentColor: Theme.secondary

                                    headerExtra: GlassPill {
                                        implicitWidth: resetDefLbl.implicitWidth + 18
                                        implicitHeight: 26
                                        cornerRadius: 13
                                        interactive: true
                                        Text { id: resetDefLbl; anchors.centerIn: parent; text: "󰑐 " + I18n.t("setReset"); font.family: Theme.fontUi; font.pixelSize: 11; color: Theme.fgSurface }
                                        MouseArea {
                                            anchors.fill: parent
                                            cursorShape: Qt.PointingHandCursor
                                            onClicked: {
                                                ShellState.glassMode = "prism";
                                                ShellState.liquidGlass = true;
                                                ShellState.liveWindowRefraction = true;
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

                                    SettingSlider {
                                        visible: ShellState.glassMode !== "solid"
                                        Layout.fillWidth: true
                                        label: I18n.t("setOpacity")
                                        from: 0.72; to: 1.00; step: 0.02; isPercent: true
                                        value: ShellState.activeOpacity
                                        onChangedValue: v => ShellState.setAppearanceNumber("activeOpacity", v)
                                    }

                                    Text { text: I18n.t("setAnimSpeed"); font.family: Theme.fontUi; font.pixelSize: 11; font.weight: Font.Medium; color: Theme.fgSurfaceVariant }

                                    SegmentedControl {
                                        model: [
                                            { id: "fast",    icon: "󱐋", label: I18n.t("animFast") },
                                            { id: "normal",  icon: "󰓅", label: I18n.t("animNormal") },
                                            { id: "relaxed", icon: "󰅶", label: I18n.t("animRelaxed") }
                                        ]
                                        currentValue: ShellState.animSpeed
                                        onSelected: id => ShellState.setAnimSpeed(id)
                                    }
                                }
                            }

                            // ==================================================
                            // TAB 1: THEME & WALLPAPERS
                            // ==================================================
                            ColumnLayout {
                                visible: ShellState.settingsTab === 1
                                Layout.fillWidth: true
                                spacing: 12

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

                                            Rectangle {
                                                id: themeCard
                                                required property var modelData
                                                readonly property bool active: ShellState.colorPreset === modelData.id
                                                Layout.fillWidth: true
                                                implicitHeight: 48
                                                radius: 14
                                                color: active
                                                    ? Qt.rgba(Theme.primaryContainer.r, Theme.primaryContainer.g, Theme.primaryContainer.b, win.isSolid ? 0.96 : 0.64)
                                                    : (tcMouse.containsMouse
                                                        ? Qt.rgba(Theme.surfaceContainerHighest.r, Theme.surfaceContainerHighest.g, Theme.surfaceContainerHighest.b, 0.48)
                                                        : Qt.rgba(Theme.surfaceContainerLow.r, Theme.surfaceContainerLow.g, Theme.surfaceContainerLow.b, win.isSolid ? 0.65 : 0.24))
                                                border.width: 1
                                                border.color: active ? Theme.primary : Qt.rgba(Theme.glassBorder.r, Theme.glassBorder.g, Theme.glassBorder.b, 0.25)
                                                Behavior on color { ColorAnimation { duration: 140 } }

                                                RowLayout {
                                                    anchors.fill: parent
                                                    anchors.leftMargin: 11; anchors.rightMargin: 11
                                                    spacing: 9

                                                    Row {
                                                        spacing: 3
                                                        Repeater {
                                                            model: themeCard.modelData.dots
                                                            Rectangle {
                                                                required property var modelData
                                                                width: 10; height: 10; radius: 5
                                                                color: modelData
                                                                border.width: 1
                                                                border.color: Qt.rgba(1, 1, 1, 0.35)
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
                                                            color: themeCard.active ? Theme.primary : Theme.fgSurfaceVariant
                                                        }
                                                    }

                                                    Text { visible: themeCard.active; text: "󰄬"; font.family: Theme.fontIcon; font.pixelSize: 14; color: Theme.primary }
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

                                    // Active Material You palette preview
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
                                                    implicitHeight: 34
                                                    radius: 11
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
                                }

                                SettingsCard {
                                    title: I18n.t("setCardWallpaper")
                                    icon: "󰸉"

                                    GlassPill {
                                        Layout.fillWidth: true
                                        implicitHeight: 44
                                        cornerRadius: 14
                                        interactive: true
                                        active: true
                                        RowLayout {
                                            anchors.centerIn: parent
                                            spacing: 8
                                            Text { text: "󰸉"; font.family: Theme.fontIcon; font.pixelSize: 17; color: Theme.fgPrimaryContainer }
                                            Text { text: I18n.t("wallpapers") + " (3D Carousel & Wallhaven)"; font.family: Theme.fontUi; font.pixelSize: 13; font.weight: Font.DemiBold; color: Theme.fgPrimaryContainer }
                                        }
                                        MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: ShellState.toggleWallpaperPicker() }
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

                                        GlassPill {
                                            implicitWidth: nextWBtn.implicitWidth + 20
                                            implicitHeight: 34
                                            cornerRadius: 13
                                            interactive: true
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

                            // ==================================================
                            // TAB 2: BAR, DOCK & CONTROL CENTER
                            // ==================================================
                            ColumnLayout {
                                visible: ShellState.settingsTab === 2
                                Layout.fillWidth: true
                                spacing: 12

                                SegmentedControl {
                                    model: [
                                        { id: 0, icon: "󰘔", label: I18n.t("subTabBar") },
                                        { id: 1, icon: "󱂬", label: I18n.t("subTabDock") },
                                        { id: 2, icon: "󰘮", label: I18n.t("subTabCc") }
                                    ]
                                    currentValue: win.barSubTab
                                    onSelected: id => { win.barSubTab = id; }
                                }

                                // ---- SUB-TAB 0: TOP BAR ----
                                ColumnLayout {
                                    visible: win.barSubTab === 0
                                    Layout.fillWidth: true
                                    spacing: 12

                                    SettingsCard {
                                        title: I18n.t("setCardBarLayout")
                                        icon: "󰘔"

                                        Text { text: I18n.t("setBarStyle"); font.family: Theme.fontUi; font.pixelSize: 11; color: Theme.fgSurfaceVariant }
                                        SegmentedControl {
                                            model: [
                                                { id: "pills",    icon: "󱂬", label: I18n.t("barStylePills") },
                                                { id: "floating", icon: "󰘔", label: I18n.t("barStyleFloating") },
                                                { id: "attached", icon: "󰜷", label: I18n.t("barStyleAttached") }
                                            ]
                                            currentValue: ShellState.barStyle
                                            onSelected: id => ShellState.setSetting("barStyle", id)
                                        }

                                        Text { text: I18n.t("setBarPos"); font.family: Theme.fontUi; font.pixelSize: 11; color: Theme.fgSurfaceVariant }
                                        SegmentedControl {
                                            model: [
                                                { id: "top",    icon: "󰁝", label: I18n.t("barPosTop") },
                                                { id: "bottom", icon: "󰁅", label: I18n.t("barPosBottom") },
                                                { id: "left",   icon: "󰁍", label: I18n.t("barPosLeft") },
                                                { id: "right",  icon: "󰁔", label: I18n.t("barPosRight") }
                                            ]
                                            currentValue: ShellState.barPosition
                                            onSelected: id => ShellState.setSetting("barPosition", id)
                                        }

                                        Text { text: I18n.t("setLauncherPos"); font.family: Theme.fontUi; font.pixelSize: 11; color: Theme.fgSurfaceVariant }
                                        SegmentedControl {
                                            model: [
                                                { id: "center", icon: "󰆟", label: I18n.t("launcherCenter") },
                                                { id: "bottom", icon: "󰞑", label: I18n.t("launcherBottom") },
                                                { id: "left",   icon: "󰞓", label: I18n.t("launcherLeft") },
                                                { id: "right",  icon: "󰞔", label: I18n.t("launcherRight") }
                                            ]
                                            currentValue: ShellState.launcherPosition
                                            onSelected: id => ShellState.setGlassProp("launcherPosition", id)
                                        }

                                        Text { text: I18n.t("setBarCenterMode"); font.family: Theme.fontUi; font.pixelSize: 11; color: Theme.fgSurfaceVariant }
                                        SegmentedControl {
                                            compact: true
                                            model: [
                                                { id: "island",     label: I18n.t("barCenterIsland") },
                                                { id: "workspaces", label: I18n.t("barCenterWs") }
                                            ]
                                            currentValue: ShellState.barCenterMode
                                            onSelected: id => ShellState.setSetting("barCenterMode", id)
                                        }

                                        SettingSlider {
                                            Layout.fillWidth: true
                                            label: I18n.t("setBarHeight")
                                            from: 34; to: 48; step: 2; suffix: " px"
                                            value: ShellState.barHeight
                                            onChangedValue: v => ShellState.setSetting("barHeight", Math.round(v))
                                        }

                                        RowLayout {
                                            Layout.fillWidth: true
                                            spacing: 10
                                            Text { text: I18n.t("setBarWsCount"); font.family: Theme.fontUi; font.pixelSize: 12; font.weight: Font.Medium; color: Theme.fgSurface; Layout.fillWidth: true }
                                            SegmentedControl {
                                                Layout.fillWidth: false
                                                implicitWidth: 215
                                                compact: true
                                                model: [
                                                    { id: 4, label: "4" },
                                                    { id: 5, label: "5" },
                                                    { id: 6, label: "6" },
                                                    { id: 8, label: "8" },
                                                    { id: 10, label: "10" }
                                                ]
                                                currentValue: ShellState.barWorkspaceCount
                                                onSelected: id => ShellState.setSetting("barWorkspaceCount", id)
                                            }
                                        }
                                    }

                                    SettingsCard {
                                        title: I18n.t("setCardBarMods")
                                        icon: "󰀻"
                                        accentColor: Theme.secondary

                                        GridLayout {
                                            Layout.fillWidth: true
                                            columns: 2
                                            rowSpacing: 7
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

                                                VitrumToggle {
                                                    required property var modelData
                                                    compact: true
                                                    icon: modelData.icon
                                                    title: modelData.label
                                                    checked: modelData.val
                                                    onToggled: ShellState.setSetting(modelData.prop, !modelData.val)
                                                }
                                            }
                                        }

                                        VitrumToggle { compact: true; icon: "󰲸"; title: I18n.t("setShowBarLyrics"); checked: ShellState.showBarLyrics; onToggled: ShellState.setSetting("showBarLyrics", !ShellState.showBarLyrics) }
                                        VitrumToggle { compact: true; icon: "󰥔"; title: I18n.t("setShowSec"); checked: ShellState.showClockSeconds; onToggled: ShellState.setSetting("showClockSeconds", !ShellState.showClockSeconds) }
                                        VitrumToggle { compact: true; icon: "󰔠"; title: I18n.t("setClock12h"); checked: ShellState.use12hClock; onToggled: ShellState.setSetting("use12hClock", !ShellState.use12hClock) }
                                    }
                                }

                                // ---- SUB-TAB 1: DOCK & APPS ----
                                ColumnLayout {
                                    visible: win.barSubTab === 1
                                    Layout.fillWidth: true
                                    spacing: 12

                                    SettingsCard {
                                        title: I18n.t("setCardDockBeh")
                                        icon: "󱂬"

                                        SegmentedControl {
                                            model: [
                                                { id: "auto",     label: I18n.t("setDockAuto") },
                                                { id: "autohide", label: I18n.t("setDockHide") },
                                                { id: "always",   label: I18n.t("setDockAlways") }
                                            ]
                                            currentValue: ShellState.dockMode
                                            onSelected: id => ShellState.setSetting("dockMode", id)
                                        }

                                        SettingSlider {
                                            Layout.fillWidth: true
                                            label: I18n.t("setDockIconSize")
                                            from: 34; to: 54; step: 2; suffix: " px"
                                            value: ShellState.dockIconSize
                                            onChangedValue: v => ShellState.setSetting("dockIconSize", Math.round(v))
                                        }

                                        VitrumToggle { compact: true; icon: "󰀻"; title: I18n.t("setDockUtilities"); checked: ShellState.dockShowUtilities; onToggled: ShellState.setSetting("dockShowUtilities", !ShellState.dockShowUtilities) }
                                        VitrumToggle { compact: true; icon: "󰍹"; title: I18n.t("setDockAllMonitors"); checked: ShellState.dockAllMonitors; onToggled: ShellState.setSetting("dockAllMonitors", !ShellState.dockAllMonitors) }
                                    }

                                    SettingsCard {
                                        title: I18n.t("setCardDockApps") + " (" + ShellState.dockApps.length + ")"
                                        icon: "󰐃"
                                        accentColor: Theme.tertiary

                                        headerExtra: GlassPill {
                                            implicitWidth: rstDockLbl.implicitWidth + 16
                                            implicitHeight: 26
                                            cornerRadius: 13
                                            interactive: true
                                            Text { id: rstDockLbl; anchors.centerIn: parent; text: "󰑐 " + I18n.t("setDockReset"); font.family: Theme.fontUi; font.pixelSize: 11; color: Theme.fgSurface }
                                            MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: ShellState.resetDockApps() }
                                        }

                                        // Pinned apps list with Up / Down / Unpin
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
                                                    implicitHeight: 42
                                                    radius: 13
                                                    color: Qt.rgba(Theme.surfaceContainerLow.r, Theme.surfaceContainerLow.g, Theme.surfaceContainerLow.b, win.isSolid ? 0.72 : 0.28)
                                                    border.width: 1
                                                    border.color: Qt.rgba(Theme.glassBorder.r, Theme.glassBorder.g, Theme.glassBorder.b, 0.22)

                                                    RowLayout {
                                                        anchors.fill: parent
                                                        anchors.leftMargin: 10; anchors.rightMargin: 8
                                                        spacing: 9

                                                        Item {
                                                            implicitWidth: 24; implicitHeight: 24
                                                            Image {
                                                                id: pinImg
                                                                anchors.fill: parent
                                                                source: pinnedRow.iconUrl
                                                                sourceSize.width: 32; sourceSize.height: 32
                                                                cache: false; asynchronous: true; fillMode: Image.PreserveAspectFit
                                                                visible: status === Image.Ready
                                                            }
                                                            Text { anchors.centerIn: parent; text: pinnedRow.modelData.fallback || "󰀻"; font.family: Theme.fontIcon; font.pixelSize: 16; color: Theme.primary; visible: pinImg.status !== Image.Ready }
                                                        }

                                                        Text { text: pinnedRow.modelData.name; font.family: Theme.fontUi; font.pixelSize: 12; font.weight: Font.Medium; color: Theme.fgSurface; Layout.fillWidth: true; elide: Text.ElideRight }

                                                        Rectangle {
                                                            implicitWidth: 26; implicitHeight: 26; radius: 8
                                                            color: Qt.rgba(Theme.primary.r, Theme.primary.g, Theme.primary.b, pinnedRow.index > 0 ? 0.16 : 0.05)
                                                            opacity: pinnedRow.index > 0 ? 1.0 : 0.35
                                                            Text { anchors.centerIn: parent; text: "󰁝"; font.family: Theme.fontIcon; font.pixelSize: 13; color: Theme.fgSurface }
                                                            MouseArea { anchors.fill: parent; enabled: pinnedRow.index > 0; cursorShape: Qt.PointingHandCursor; onClicked: ShellState.moveDockApp(pinnedRow.index, -1) }
                                                        }
                                                        Rectangle {
                                                            implicitWidth: 26; implicitHeight: 26; radius: 8
                                                            color: Qt.rgba(Theme.primary.r, Theme.primary.g, Theme.primary.b, pinnedRow.index < ShellState.dockApps.length - 1 ? 0.16 : 0.05)
                                                            opacity: pinnedRow.index < ShellState.dockApps.length - 1 ? 1.0 : 0.35
                                                            Text { anchors.centerIn: parent; text: "󰁅"; font.family: Theme.fontIcon; font.pixelSize: 13; color: Theme.fgSurface }
                                                            MouseArea { anchors.fill: parent; enabled: pinnedRow.index < ShellState.dockApps.length - 1; cursorShape: Qt.PointingHandCursor; onClicked: ShellState.moveDockApp(pinnedRow.index, 1) }
                                                        }
                                                        Rectangle {
                                                            implicitWidth: 26; implicitHeight: 26; radius: 8
                                                            color: Qt.rgba(Theme.errorColor.r, Theme.errorColor.g, Theme.errorColor.b, 0.16)
                                                            Text { anchors.centerIn: parent; text: "󰅖"; font.family: Theme.fontIcon; font.pixelSize: 13; color: Theme.errorColor }
                                                            MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: ShellState.unpinDockApp(pinnedRow.index) }
                                                        }
                                                    }
                                                }
                                            }
                                        }

                                        Rectangle { Layout.fillWidth: true; height: 1; color: Theme.glassBorder; opacity: 0.30 }

                                        // Search installed apps to pin
                                        Rectangle {
                                            Layout.fillWidth: true
                                            implicitHeight: 36
                                            radius: 12
                                            color: Qt.rgba(Theme.surfaceContainerLow.r, Theme.surfaceContainerLow.g, Theme.surfaceContainerLow.b, win.isSolid ? 0.85 : 0.36)
                                            border.width: 1
                                            border.color: dockSearchInput.activeFocus ? Theme.primary : Qt.rgba(Theme.glassBorder.r, Theme.glassBorder.g, Theme.glassBorder.b, 0.30)

                                            RowLayout {
                                                anchors.fill: parent
                                                anchors.leftMargin: 10; anchors.rightMargin: 10
                                                spacing: 8
                                                Text { text: "󰍉"; font.family: Theme.fontIcon; font.pixelSize: 14; color: Theme.primary }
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
                                                        opacity: 0.68
                                                        visible: parent.text.length === 0
                                                    }
                                                }
                                                Text {
                                                    visible: win.dockAppQuery.length > 0
                                                    text: "󰅖"; font.family: Theme.fontIcon; font.pixelSize: 12; color: Theme.fgSurfaceVariant
                                                    MouseArea { anchors.fill: parent; anchors.margins: -4; cursorShape: Qt.PointingHandCursor; onClicked: win.dockAppQuery = "" }
                                                }
                                            }
                                        }

                                        GridLayout {
                                            Layout.fillWidth: true
                                            columns: 2
                                            rowSpacing: 7
                                            columnSpacing: 7

                                            Repeater {
                                                model: win.availableDockApps
                                                delegate: Rectangle {
                                                    id: addAppCard
                                                    required property var modelData
                                                    readonly property bool alreadyPinned: ShellState.isAppPinned(modelData.id || modelData.name)
                                                    readonly property string appIconUrl: modelData.icon ? Quickshell.iconPath(modelData.icon, true) : ""

                                                    Layout.fillWidth: true
                                                    implicitHeight: 40
                                                    radius: 12
                                                    color: alreadyPinned
                                                        ? Qt.rgba(Theme.primaryContainer.r, Theme.primaryContainer.g, Theme.primaryContainer.b, 0.36)
                                                        : (addAppMouse.containsMouse
                                                            ? Qt.rgba(Theme.surfaceContainerHighest.r, Theme.surfaceContainerHighest.g, Theme.surfaceContainerHighest.b, 0.45)
                                                            : Qt.rgba(Theme.surfaceContainerLow.r, Theme.surfaceContainerLow.g, Theme.surfaceContainerLow.b, 0.24))
                                                    border.width: 1
                                                    border.color: alreadyPinned ? Qt.rgba(Theme.primary.r, Theme.primary.g, Theme.primary.b, 0.45) : Qt.rgba(Theme.glassBorder.r, Theme.glassBorder.g, Theme.glassBorder.b, 0.18)

                                                    RowLayout {
                                                        anchors.fill: parent
                                                        anchors.leftMargin: 9; anchors.rightMargin: 9
                                                        spacing: 8
                                                        Item {
                                                            implicitWidth: 20; implicitHeight: 20
                                                            Image { id: candImg; anchors.fill: parent; source: addAppCard.appIconUrl; sourceSize.width: 28; sourceSize.height: 28; cache: false; asynchronous: true; fillMode: Image.PreserveAspectFit; visible: status === Image.Ready }
                                                            Text { anchors.centerIn: parent; text: "󰀻"; font.family: Theme.fontIcon; font.pixelSize: 14; color: Theme.primary; visible: candImg.status !== Image.Ready }
                                                        }
                                                        Text { text: addAppCard.modelData.name; font.family: Theme.fontUi; font.pixelSize: 11; font.weight: Font.Medium; color: Theme.fgSurface; Layout.fillWidth: true; elide: Text.ElideRight }
                                                        Text { text: addAppCard.alreadyPinned ? "󰄬" : "+"; font.family: Theme.fontIcon; font.pixelSize: 12; font.bold: true; color: addAppCard.alreadyPinned ? Theme.primary : Theme.tertiary }
                                                    }

                                                    MouseArea {
                                                        id: addAppMouse
                                                        anchors.fill: parent
                                                        hoverEnabled: true
                                                        cursorShape: Qt.PointingHandCursor
                                                        onClicked: if (!addAppCard.alreadyPinned) ShellState.pinDockApp(addAppCard.modelData)
                                                    }
                                                }
                                            }
                                        }
                                    }
                                }

                                // ---- SUB-TAB 2: CONTROL CENTER ----
                                SettingsCard {
                                    visible: win.barSubTab === 2
                                    title: I18n.t("setCardCcCustom")
                                    icon: "󰘮"

                                    GridLayout {
                                        Layout.fillWidth: true
                                        columns: 2
                                        rowSpacing: 7
                                        columnSpacing: 8

                                        Repeater {
                                            model: [
                                                { prop: "ccShowWifi",          icon: "󰖩", label: I18n.t("ccModWifi"),       val: ShellState.ccShowWifi },
                                                { prop: "ccShowBt",            icon: "󰂯", label: I18n.t("ccModBt"),         val: ShellState.ccShowBt },
                                                { prop: "ccShowGlass",         icon: "󰂵", label: I18n.t("ccModGlass"),      val: ShellState.ccShowGlass },
                                                { prop: "ccShowNight",         icon: "󰈈", label: I18n.t("ccModNight"),      val: ShellState.ccShowNight },
                                                { prop: "ccShowDnd",           icon: "󰂛", label: I18n.t("ccModDnd"),        val: ShellState.ccShowDnd },
                                                { prop: "ccShowTheme",         icon: "󰖔", label: I18n.t("ccModTheme"),      val: ShellState.ccShowTheme },
                                                { prop: "ccShowVolume",        icon: "󰕾", label: I18n.t("ccModVolume"),     val: ShellState.ccShowVolume },
                                                { prop: "ccShowMic",           icon: "󰍬", label: I18n.t("ccModMic"),        val: ShellState.ccShowMic },
                                                { prop: "ccShowMixerEq",       icon: "󰺢", label: I18n.t("ccModMixerEq"),    val: ShellState.ccShowMixerEq },
                                                { prop: "ccShowBrightness",    icon: "󰃠", label: I18n.t("ccModBrightness"), val: ShellState.ccShowBrightness },
                                                { prop: "ccShowPowerProfiles", icon: "󱐋", label: I18n.t("ccModPowerProf"),  val: ShellState.ccShowPowerProfiles },
                                                { prop: "ccShowPalette",       icon: "󰏘", label: I18n.t("ccModPalette"),    val: ShellState.ccShowPalette },
                                                { prop: "ccShowFooter",        icon: "󰒓", label: I18n.t("ccModFooter"),     val: ShellState.ccShowFooter },
                                                { prop: "ccShowAlertsTab",     icon: "󰂚", label: I18n.t("ccModAlertsTab"),  val: ShellState.ccShowAlertsTab },
                                                { prop: "ccShowClipTab",       icon: "󰅍", label: I18n.t("ccModClipTab"),    val: ShellState.ccShowClipTab }
                                            ]

                                            VitrumToggle {
                                                required property var modelData
                                                compact: true
                                                icon: modelData.icon
                                                title: modelData.label
                                                checked: modelData.val
                                                onToggled: ShellState.setSetting(modelData.prop, !modelData.val)
                                            }
                                        }
                                    }
                                }
                            }

                            // ==================================================
                            // TAB 3: DESKTOP WIDGETS (All 8 Draggable Widgets!)
                            // ==================================================
                            ColumnLayout {
                                visible: ShellState.settingsTab === 3
                                Layout.fillWidth: true
                                spacing: 12

                                SettingsCard {
                                    title: I18n.t("setCardWidgets")
                                    icon: "󰖲"

                                    VitrumToggle {
                                        icon: "󰖲"
                                        title: I18n.t("setShowDesktopWidgets")
                                        checked: ShellState.showDesktopWidgets
                                        onToggled: ShellState.setSetting("showDesktopWidgets", !ShellState.showDesktopWidgets)
                                    }

                                    GridLayout {
                                        visible: ShellState.showDesktopWidgets
                                        Layout.fillWidth: true
                                        columns: 2
                                        rowSpacing: 8
                                        columnSpacing: 8

                                        Repeater {
                                            model: [
                                                { prop: "wClock",       icon: "󰥔", label: I18n.t("wClockLabel"),       val: ShellState.wClock },
                                                { prop: "wWeather",     icon: "󰖐", label: I18n.t("wWeatherLabel"),     val: ShellState.wWeather },
                                                { prop: "wStats",       icon: "󰻠", label: I18n.t("wStatsLabel"),       val: ShellState.wStats },
                                                { prop: "wMedia",       icon: "󰝚", label: I18n.t("wMediaLabel"),       val: ShellState.wMedia },
                                                { prop: "wCalendar",    icon: "󰃭", label: I18n.t("wCalendarLabel"),    val: ShellState.wCalendar },
                                                { prop: "wFocus",       icon: "󱎫", label: I18n.t("wFocusLabel"),       val: ShellState.wFocus },
                                                { prop: "wNotes",       icon: "󰠮", label: I18n.t("wNotesLabel"),       val: ShellState.wNotes },
                                                { prop: "wQuickLaunch", icon: "󰀻", label: I18n.t("wQuickLaunchLabel"), val: ShellState.wQuickLaunch }
                                            ]

                                            VitrumToggle {
                                                required property var modelData
                                                compact: true
                                                icon: modelData.icon
                                                title: modelData.label
                                                checked: modelData.val
                                                onToggled: ShellState.setSetting(modelData.prop, !modelData.val)
                                            }
                                        }
                                    }

                                    VitrumToggle {
                                        visible: ShellState.showDesktopWidgets
                                        compact: true
                                        icon: "󰍹"
                                        title: I18n.t("setWidgetsAllMons")
                                        checked: ShellState.desktopWidgetsAllMonitors
                                        onToggled: ShellState.setSetting("desktopWidgetsAllMonitors", !ShellState.desktopWidgetsAllMonitors)
                                    }

                                    RowLayout {
                                        visible: ShellState.showDesktopWidgets
                                        Layout.fillWidth: true
                                        spacing: 10

                                        GlassPill {
                                            Layout.fillWidth: true
                                            implicitHeight: 42
                                            cornerRadius: 14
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
                                            implicitWidth: resetWPosLbl.implicitWidth + 28
                                            implicitHeight: 42
                                            cornerRadius: 14
                                            interactive: true
                                            Text { id: resetWPosLbl; anchors.centerIn: parent; text: "󰑐  " + I18n.t("setResetLayout"); font.family: Theme.fontUi; font.pixelSize: 12; color: Theme.fgSurface }
                                            MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: ShellState.resetWidgetPositions() }
                                        }
                                    }
                                }
                            }

                            // ==================================================
                            // TAB 4: AUDIO & PER-APP MIXER
                            // ==================================================
                            ColumnLayout {
                                visible: ShellState.settingsTab === 4
                                Layout.fillWidth: true
                                spacing: 12

                                SettingsCard {
                                    title: I18n.t("setCardAudioIO")
                                    icon: "󰕾"
                                    accentColor: Theme.tertiary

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
                                }

                                SettingsCard {
                                    title: I18n.t("appMixerTitle")
                                    icon: "󰎈"

                                    AppMixerList {
                                        Layout.fillWidth: true
                                        showEmptyHint: true
                                    }
                                }
                            }

                            // ==================================================
                            // TAB 5: 10-BAND PIPEWIRE EQUALIZER
                            // ==================================================
                            SettingsCard {
                                visible: ShellState.settingsTab === 5
                                title: I18n.t("eqTitle")
                                icon: "󰺢"

                                EqualizerPanel {
                                    Layout.fillWidth: true
                                }
                            }

                            // ==================================================
                            // TAB 6: DISPLAY, MONITORS & NIGHT LIGHT
                            // ==================================================
                            ColumnLayout {
                                visible: ShellState.settingsTab === 6
                                Layout.fillWidth: true
                                spacing: 12

                                SettingsCard {
                                    title: I18n.t("setCardNight")
                                    icon: "󰈈"
                                    accentColor: Theme.tertiary

                                    VitrumToggle {
                                        icon: "󰈈"
                                        accentColor: Theme.tertiary
                                        title: I18n.t("nightLight") + (ShellState.nightLight ? ("  •  " + ShellState.nightLightTemp + "K") : "")
                                        checked: ShellState.nightLight
                                        onToggled: ShellState.toggleNightLight()
                                    }

                                    SettingSlider {
                                        Layout.fillWidth: true
                                        icon: "󰔏"
                                        label: I18n.t("setNightTemp")
                                        from: 2500; to: 6000; step: 100; suffix: " K"
                                        value: ShellState.nightLightTemp
                                        onChangedValue: v => ShellState.setNightLightTemp(v)
                                    }

                                    VitrumToggle {
                                        compact: true
                                        icon: "󰖔"
                                        title: I18n.t("setAutoNightLight")
                                        checked: ShellState.autoNightLight
                                        onToggled: {
                                            ShellState.setSetting("autoNightLight", !ShellState.autoNightLight);
                                            ShellState.checkDayNightSchedule();
                                        }
                                    }
                                }

                                SettingsCard {
                                    visible: ShellState.displayPanelEnabled
                                    title: I18n.t("dispMonitorsTitle")
                                    icon: "󰍹"
                                    accentColor: Theme.secondary

                                    headerExtra: RowLayout {
                                        spacing: 6
                                        GlassPill {
                                            implicitWidth: refDispLbl.implicitWidth + 16
                                            implicitHeight: 26; cornerRadius: 13; interactive: true
                                            Text { id: refDispLbl; anchors.centerIn: parent; text: "󰑐 " + I18n.t("dispRefresh"); font.family: Theme.fontUi; font.pixelSize: 11; color: Theme.fgSurface }
                                            MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: win.refreshDisplays() }
                                        }
                                        GlassPill {
                                            implicitWidth: saveDispLbl.implicitWidth + 18
                                            implicitHeight: 26; cornerRadius: 13; interactive: true; active: true
                                            Text { id: saveDispLbl; anchors.centerIn: parent; text: "󰆓 " + I18n.t("dispSaveLua"); font.family: Theme.fontUi; font.pixelSize: 11; font.weight: Font.DemiBold; color: Theme.fgPrimaryContainer }
                                            MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: win.saveMonitorsLua() }
                                        }
                                    }

                                    Rectangle {
                                        visible: win.dispToastMsg.length > 0
                                        Layout.fillWidth: true
                                        implicitHeight: 28
                                        radius: 11
                                        color: Qt.rgba(Theme.primaryContainer.r, Theme.primaryContainer.g, Theme.primaryContainer.b, 0.55)
                                        border.width: 1
                                        border.color: Theme.primary
                                        Text { anchors.centerIn: parent; text: "󰄬  " + win.dispToastMsg; font.family: Theme.fontUi; font.pixelSize: 11; font.weight: Font.Medium; color: Theme.fgPrimaryContainer }
                                    }

                                    Repeater {
                                        model: win.displayMonitors

                                        delegate: Rectangle {
                                            id: monCard
                                            required property var modelData
                                            Layout.fillWidth: true
                                            implicitHeight: monCol.implicitHeight + 22
                                            radius: 15
                                            color: Qt.rgba(Theme.surfaceContainerLow.r, Theme.surfaceContainerLow.g, Theme.surfaceContainerLow.b, win.isSolid ? 0.72 : 0.28)
                                            border.width: 1
                                            border.color: modelData.focused
                                                ? Qt.rgba(Theme.primary.r, Theme.primary.g, Theme.primary.b, 0.52)
                                                : Qt.rgba(Theme.glassBorder.r, Theme.glassBorder.g, Theme.glassBorder.b, 0.25)

                                            ColumnLayout {
                                                id: monCol
                                                anchors.fill: parent
                                                anchors.margins: 11
                                                spacing: 8

                                                RowLayout {
                                                    Layout.fillWidth: true
                                                    spacing: 8
                                                    Text { text: "󰍹"; font.family: Theme.fontIcon; font.pixelSize: 16; color: monCard.modelData.disabled ? Theme.outline : Theme.primary }
                                                    ColumnLayout {
                                                        Layout.fillWidth: true
                                                        spacing: 1
                                                        Text {
                                                            text: monCard.modelData.name + (monCard.modelData.label ? ("  •  " + monCard.modelData.label) : "")
                                                            font.family: Theme.fontUi; font.pixelSize: 12; font.weight: Font.DemiBold
                                                            color: monCard.modelData.disabled ? Theme.fgSurfaceVariant : Theme.fgSurface
                                                            elide: Text.ElideRight; Layout.fillWidth: true
                                                        }
                                                        Text {
                                                            text: monCard.modelData.disabled
                                                                ? I18n.t("dispDisabled")
                                                                : (monCard.modelData.width + "×" + monCard.modelData.height + " @ " + monCard.modelData.refreshLabel + "  •  " + monCard.modelData.scale + "×  •  " + monCard.modelData.x + "×" + monCard.modelData.y)
                                                            font.family: Theme.fontMono; font.pixelSize: 10; color: Theme.fgSurfaceVariant
                                                        }
                                                    }

                                                    GlassPill {
                                                        visible: !monCard.modelData.disabled
                                                        implicitWidth: vrrLbl.implicitWidth + 14; implicitHeight: 24; cornerRadius: 12; interactive: true; active: monCard.modelData.vrr
                                                        Text { id: vrrLbl; anchors.centerIn: parent; text: I18n.t("dispVrr") + (monCard.modelData.vrr ? " ON" : ""); font.family: Theme.fontMono; font.pixelSize: 10; font.bold: monCard.modelData.vrr; color: monCard.modelData.vrr ? Theme.fgPrimaryContainer : Theme.fgSurfaceVariant }
                                                        MouseArea {
                                                            anchors.fill: parent; cursorShape: Qt.PointingHandCursor
                                                            onClicked: {
                                                                const m = monCard.modelData;
                                                                win.applyMonitorCfg(m, m.width + "x" + m.height + "@" + m.refresh, m.x + "x" + m.y, m.scale, !m.vrr);
                                                            }
                                                        }
                                                    }

                                                    GlassPill {
                                                        visible: monCard.modelData.canDisable
                                                        implicitWidth: enLbl.implicitWidth + 16; implicitHeight: 24; cornerRadius: 12; interactive: true; active: !monCard.modelData.disabled
                                                        Text { id: enLbl; anchors.centerIn: parent; text: monCard.modelData.disabled ? I18n.t("dispDisabled") : I18n.t("dispEnabled"); font.family: Theme.fontUi; font.pixelSize: 10; font.weight: Font.DemiBold; color: monCard.modelData.disabled ? Theme.errorColor : Theme.fgPrimaryContainer }
                                                        MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: win.toggleMonitorEnabled(monCard.modelData) }
                                                    }
                                                }

                                                RowLayout {
                                                    visible: !monCard.modelData.disabled && (monCard.modelData.rates || []).length > 0
                                                    Layout.fillWidth: true
                                                    spacing: 8
                                                    Text { text: I18n.t("dispHz"); font.family: Theme.fontUi; font.pixelSize: 11; color: Theme.fgSurfaceVariant; Layout.preferredWidth: 76 }
                                                    SegmentedControl {
                                                        compact: true
                                                        model: (monCard.modelData.rates || []).map(r => ({ id: r.exact, label: r.label }))
                                                        currentValue: {
                                                            const rs = monCard.modelData.rates || [];
                                                            for (let i = 0; i < rs.length; i++) {
                                                                if (Math.abs(monCard.modelData.refresh - rs[i].hz) < 1.2) return rs[i].exact;
                                                            }
                                                            return "";
                                                        }
                                                        onSelected: exactHz => {
                                                            const m = monCard.modelData;
                                                            win.applyMonitorCfg(m, m.width + "x" + m.height + "@" + exactHz, m.x + "x" + m.y, m.scale, m.vrr);
                                                        }
                                                    }
                                                }

                                                RowLayout {
                                                    visible: !monCard.modelData.disabled
                                                    Layout.fillWidth: true
                                                    spacing: 8
                                                    Text { text: I18n.t("dispScale"); font.family: Theme.fontUi; font.pixelSize: 11; color: Theme.fgSurfaceVariant; Layout.preferredWidth: 76 }
                                                    SegmentedControl {
                                                        compact: true
                                                        model: [
                                                            { id: 1.0,  label: "1.0×" },
                                                            { id: 1.25, label: "1.25×" },
                                                            { id: 1.5,  label: "1.5×" },
                                                            { id: 1.75, label: "1.75×" },
                                                            { id: 2.0,  label: "2.0×" }
                                                        ]
                                                        currentValue: Math.round(monCard.modelData.scale * 4) / 4
                                                        onSelected: sc => {
                                                            const m = monCard.modelData;
                                                            win.applyMonitorCfg(m, m.width + "x" + m.height + "@" + m.refresh, m.x + "x" + m.y, sc, m.vrr);
                                                        }
                                                    }
                                                }

                                                RowLayout {
                                                    visible: !monCard.modelData.disabled && win.displayMonitors.length > 1
                                                    Layout.fillWidth: true
                                                    spacing: 8
                                                    Text { text: I18n.t("dispPosition"); font.family: Theme.fontUi; font.pixelSize: 11; color: Theme.fgSurfaceVariant; Layout.preferredWidth: 76 }
                                                    RowLayout {
                                                        spacing: 6
                                                        Repeater {
                                                            model: [
                                                                { pos: "auto-left",  label: I18n.t("dispPosLeft") },
                                                                { pos: "auto-right", label: I18n.t("dispPosRight") },
                                                                { pos: "auto",       label: I18n.t("dispPosAuto") }
                                                            ]
                                                            GlassPill {
                                                                id: posPill
                                                                required property var modelData
                                                                implicitWidth: posTxt.implicitWidth + 18; implicitHeight: 26; cornerRadius: 12; interactive: true
                                                                Text { id: posTxt; anchors.centerIn: parent; text: posPill.modelData.label; font.family: Theme.fontUi; font.pixelSize: 11; color: Theme.fgSurface }
                                                                MouseArea {
                                                                    anchors.fill: parent; cursorShape: Qt.PointingHandCursor
                                                                    onClicked: {
                                                                        const m = monCard.modelData;
                                                                        win.applyMonitorCfg(m, m.width + "x" + m.height + "@" + m.refresh, posPill.modelData.pos, m.scale, m.vrr);
                                                                    }
                                                                }
                                                            }
                                                        }
                                                    }
                                                }
                                            }
                                        }
                                    }

                                    GlassPill {
                                        Layout.fillWidth: true
                                        implicitHeight: 38
                                        cornerRadius: 13
                                        interactive: true
                                        RowLayout {
                                            anchors.centerIn: parent
                                            spacing: 7
                                            Text { text: "󰍹"; font.family: Theme.fontIcon; font.pixelSize: 15; color: Theme.primary }
                                            Text { text: I18n.t("setOpenDisplays"); font.family: Theme.fontUi; font.pixelSize: 12; font.weight: Font.Medium; color: Theme.fgSurface }
                                        }
                                        MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: { ShellState.closeAll(); ShellState.runCommand(["nwg-displays"]); } }
                                    }
                                }

                                SettingsCard {
                                    visible: ShellState.displayPanelEnabled
                                    title: I18n.t("dispDdcTitle")
                                    icon: "󰃠"

                                    Repeater {
                                        model: win.ddcDisplays
                                        SettingSlider {
                                            required property var modelData
                                            Layout.fillWidth: true
                                            icon: "󰃠"
                                            label: modelData.model
                                            from: 5; to: 100; step: 5; suffix: "%"
                                            value: modelData.brightness
                                            onChangedValue: v => win.scheduleDdcBrightness(modelData.num, v)
                                        }
                                    }

                                    Text {
                                        visible: !win.hasDdcutil || win.ddcProbing || win.ddcDisplays.length === 0
                                        Layout.fillWidth: true
                                        wrapMode: Text.WordWrap
                                        text: !win.hasDdcutil
                                            ? I18n.t("dispDdcMissing")
                                            : (win.ddcProbing ? I18n.t("dispDdcLoading") : (win.ddcReason || I18n.t("dispDdcNone")))
                                        font.family: Theme.fontUi
                                        font.pixelSize: 11
                                        color: Theme.fgSurfaceVariant
                                        opacity: 0.85
                                    }
                                }
                            }

                            // ==================================================
                            // TAB 7: WI-FI & BLUETOOTH
                            // ==================================================
                            ColumnLayout {
                                visible: ShellState.settingsTab === 7
                                Layout.fillWidth: true
                                spacing: 12

                                SettingsCard {
                                    title: I18n.t("setCardWifi")
                                    subtitle: NetworkService.wifiEnabled
                                        ? (NetworkService.wifiSsid.length > 0 ? (NetworkService.wifiSsid + " (" + NetworkService.wifiSignal + "%)") : I18n.t("netOn"))
                                        : I18n.t("netOff")
                                    icon: NetworkService.wifiIcon

                                    headerExtra: GlassPill {
                                        implicitWidth: scanWBtn.implicitWidth + 18
                                        implicitHeight: 28; cornerRadius: 14
                                        interactive: NetworkService.wifiEnabled && !NetworkService.scanningWifi
                                        Text { id: scanWBtn; anchors.centerIn: parent; text: NetworkService.scanningWifi ? I18n.t("netScanning") : ("󰑐 " + I18n.t("netScanWifi")); font.family: Theme.fontUi; font.pixelSize: 11; color: Theme.fgSurface }
                                        MouseArea { anchors.fill: parent; enabled: NetworkService.wifiEnabled && !NetworkService.scanningWifi; cursorShape: Qt.PointingHandCursor; onClicked: NetworkService.refreshWifi(true) }
                                    }

                                    VitrumToggle {
                                        compact: true
                                        icon: NetworkService.wifiIcon
                                        title: I18n.t("netWifi")
                                        checked: NetworkService.wifiEnabled
                                        onToggled: NetworkService.toggleWifi()
                                    }

                                    // Inline password entry
                                    Rectangle {
                                        visible: win.wifiPasswordSsid.length > 0
                                        Layout.fillWidth: true
                                        implicitHeight: 74
                                        radius: 14
                                        color: Qt.rgba(Theme.primaryContainer.r, Theme.primaryContainer.g, Theme.primaryContainer.b, 0.34)
                                        border.width: 1
                                        border.color: Theme.primary

                                        ColumnLayout {
                                            anchors.fill: parent
                                            anchors.margins: 10
                                            spacing: 6
                                            Text { text: I18n.t("netPasswordFor") + ": " + win.wifiPasswordSsid; font.family: Theme.fontUi; font.pixelSize: 12; font.weight: Font.DemiBold; color: Theme.fgSurface }
                                            RowLayout {
                                                Layout.fillWidth: true
                                                spacing: 6
                                                GlassPill {
                                                    Layout.fillWidth: true; implicitHeight: 32; cornerRadius: 11
                                                    TextInput {
                                                        id: wifiPassInput
                                                        anchors.fill: parent; anchors.margins: 7
                                                        echoMode: TextInput.Password
                                                        font.family: Theme.fontUi; font.pixelSize: 12; color: Theme.fgSurface; clip: true
                                                        Keys.onReturnPressed: {
                                                            NetworkService.connectWifi(win.wifiPasswordSsid, text);
                                                            text = ""; win.wifiPasswordSsid = "";
                                                        }
                                                    }
                                                }
                                                GlassPill {
                                                    implicitWidth: 78; implicitHeight: 32; cornerRadius: 11; interactive: true; active: true
                                                    Text { anchors.centerIn: parent; text: I18n.t("netConnect"); font.family: Theme.fontUi; font.pixelSize: 11; font.bold: true; color: Theme.fgPrimaryContainer }
                                                    MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: { NetworkService.connectWifi(win.wifiPasswordSsid, wifiPassInput.text); wifiPassInput.text = ""; win.wifiPasswordSsid = ""; } }
                                                }
                                                GlassPill {
                                                    implicitWidth: 32; implicitHeight: 32; cornerRadius: 11; interactive: true
                                                    Text { anchors.centerIn: parent; text: "󰅖"; font.family: Theme.fontIcon; font.pixelSize: 12; color: Theme.fgSurface }
                                                    MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: { wifiPassInput.text = ""; win.wifiPasswordSsid = ""; } }
                                                }
                                            }
                                        }
                                    }

                                    ColumnLayout {
                                        visible: NetworkService.wifiEnabled
                                        Layout.fillWidth: true
                                        spacing: 6

                                        Repeater {
                                            model: NetworkService.wifiNetworks.slice(0, 8)
                                            delegate: Rectangle {
                                                id: wifiRow
                                                required property var modelData
                                                Layout.fillWidth: true
                                                implicitHeight: 40
                                                radius: 13
                                                color: modelData.active
                                                    ? Qt.rgba(Theme.primaryContainer.r, Theme.primaryContainer.g, Theme.primaryContainer.b, win.isSolid ? 0.90 : 0.55)
                                                    : Qt.rgba(Theme.surfaceContainerLow.r, Theme.surfaceContainerLow.g, Theme.surfaceContainerLow.b, win.isSolid ? 0.68 : 0.24)
                                                border.width: modelData.active ? 1 : 0
                                                border.color: Qt.rgba(Theme.primary.r, Theme.primary.g, Theme.primary.b, 0.60)

                                                RowLayout {
                                                    anchors.fill: parent
                                                    anchors.leftMargin: 11; anchors.rightMargin: 9
                                                    spacing: 9
                                                    Text { text: "󰤨"; font.family: Theme.fontIcon; font.pixelSize: 15; color: wifiRow.modelData.active ? Theme.primary : Theme.fgSurfaceVariant }
                                                    Text { text: wifiRow.modelData.ssid; font.family: Theme.fontUi; font.pixelSize: 12; font.weight: wifiRow.modelData.active ? Font.DemiBold : Font.Normal; color: wifiRow.modelData.active ? Theme.fgPrimaryContainer : Theme.fgSurface; Layout.fillWidth: true; elide: Text.ElideRight }
                                                    Text { visible: wifiRow.modelData.secured; text: "󰌾"; font.family: Theme.fontIcon; font.pixelSize: 11; color: Theme.fgSurfaceVariant }
                                                    Text { text: wifiRow.modelData.signal + "%"; font.family: Theme.fontMono; font.pixelSize: 10; color: Theme.fgSurfaceVariant }
                                                    GlassPill {
                                                        implicitWidth: wifiActLbl.implicitWidth + 16; implicitHeight: 24; cornerRadius: 12; interactive: true; active: !wifiRow.modelData.active
                                                        Text { id: wifiActLbl; anchors.centerIn: parent; text: wifiRow.modelData.active ? I18n.t("netDisconnect") : I18n.t("netConnect"); font.family: Theme.fontUi; font.pixelSize: 11; color: wifiRow.modelData.active ? Theme.fgSurface : Theme.fgPrimaryContainer }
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
                                                        implicitWidth: 24; implicitHeight: 24; cornerRadius: 12; interactive: true
                                                        Text { anchors.centerIn: parent; text: "󰆴"; font.family: Theme.fontIcon; font.pixelSize: 11; color: Theme.errorColor }
                                                        MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: NetworkService.forgetWifi(wifiRow.modelData.ssid) }
                                                    }
                                                }
                                            }
                                        }

                                        Text { visible: NetworkService.wifiNetworks.length === 0; text: I18n.t("netNoWifi"); font.family: Theme.fontUi; font.pixelSize: 12; color: Theme.fgSurfaceVariant }
                                    }
                                }

                                SettingsCard {
                                    title: I18n.t("setCardBt")
                                    subtitle: NetworkService.btPowered
                                        ? (NetworkService.btConnectedName.length > 0 ? NetworkService.btConnectedName : I18n.t("netOn"))
                                        : I18n.t("netOff")
                                    icon: NetworkService.btIcon
                                    accentColor: Theme.tertiary

                                    headerExtra: GlassPill {
                                        implicitWidth: scanBtBtn.implicitWidth + 18
                                        implicitHeight: 28; cornerRadius: 14
                                        interactive: NetworkService.btPowered && !NetworkService.scanningBt
                                        Text { id: scanBtBtn; anchors.centerIn: parent; text: NetworkService.scanningBt ? I18n.t("netScanning") : ("󰑐 " + I18n.t("netScanBt")); font.family: Theme.fontUi; font.pixelSize: 11; color: Theme.fgSurface }
                                        MouseArea { anchors.fill: parent; enabled: NetworkService.btPowered && !NetworkService.scanningBt; cursorShape: Qt.PointingHandCursor; onClicked: NetworkService.scanBt() }
                                    }

                                    VitrumToggle {
                                        compact: true
                                        icon: NetworkService.btIcon
                                        accentColor: Theme.tertiary
                                        title: I18n.t("netBt")
                                        checked: NetworkService.btPowered
                                        onToggled: NetworkService.toggleBluetooth()
                                    }

                                    ColumnLayout {
                                        visible: NetworkService.btPowered
                                        Layout.fillWidth: true
                                        spacing: 6

                                        Repeater {
                                            model: NetworkService.btDevices
                                            delegate: Rectangle {
                                                id: btRow
                                                required property var modelData
                                                Layout.fillWidth: true
                                                implicitHeight: 40
                                                radius: 13
                                                color: modelData.connected
                                                    ? Qt.rgba(Theme.primaryContainer.r, Theme.primaryContainer.g, Theme.primaryContainer.b, win.isSolid ? 0.90 : 0.55)
                                                    : Qt.rgba(Theme.surfaceContainerLow.r, Theme.surfaceContainerLow.g, Theme.surfaceContainerLow.b, win.isSolid ? 0.68 : 0.24)
                                                border.width: modelData.connected ? 1 : 0
                                                border.color: Qt.rgba(Theme.primary.r, Theme.primary.g, Theme.primary.b, 0.60)

                                                RowLayout {
                                                    anchors.fill: parent
                                                    anchors.leftMargin: 11; anchors.rightMargin: 9
                                                    spacing: 9
                                                    Text { text: btRow.modelData.connected ? "󰂱" : "󰂯"; font.family: Theme.fontIcon; font.pixelSize: 15; color: btRow.modelData.connected ? Theme.primary : Theme.fgSurfaceVariant }
                                                    Text { text: btRow.modelData.name; font.family: Theme.fontUi; font.pixelSize: 12; font.weight: btRow.modelData.connected ? Font.DemiBold : Font.Normal; color: btRow.modelData.connected ? Theme.fgPrimaryContainer : Theme.fgSurface; Layout.fillWidth: true; elide: Text.ElideRight }
                                                    Text {
                                                        visible: btRow.modelData.connected && btRow.modelData.battery !== undefined && btRow.modelData.battery >= 0
                                                        text: "󰁹 " + btRow.modelData.battery + "%"
                                                        font.family: Theme.fontMono; font.pixelSize: 10; font.bold: true; color: Theme.tertiary
                                                    }
                                                    Text {
                                                        text: btRow.modelData.connected ? I18n.t("netConnected") : (btRow.modelData.paired ? I18n.t("netPaired") : "")
                                                        font.family: Theme.fontMono; font.pixelSize: 10; color: Theme.primary
                                                    }
                                                    GlassPill {
                                                        implicitWidth: btActLbl.implicitWidth + 16; implicitHeight: 24; cornerRadius: 12; interactive: true; active: !btRow.modelData.connected
                                                        Text { id: btActLbl; anchors.centerIn: parent; text: btRow.modelData.connected ? I18n.t("netDisconnect") : I18n.t("netConnect"); font.family: Theme.fontUi; font.pixelSize: 11; color: btRow.modelData.connected ? Theme.fgSurface : Theme.fgPrimaryContainer }
                                                        MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: NetworkService.toggleBtDevice(btRow.modelData) }
                                                    }
                                                    GlassPill {
                                                        visible: btRow.modelData.paired
                                                        implicitWidth: 24; implicitHeight: 24; cornerRadius: 12; interactive: true
                                                        Text { anchors.centerIn: parent; text: "󰆴"; font.family: Theme.fontIcon; font.pixelSize: 11; color: Theme.errorColor }
                                                        MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: NetworkService.removeBtDevice(btRow.modelData) }
                                                    }
                                                }
                                            }
                                        }

                                        Text { visible: NetworkService.btDevices.length === 0; text: I18n.t("netNoBt"); font.family: Theme.fontUi; font.pixelSize: 12; color: Theme.fgSurfaceVariant }
                                    }
                                }
                            }

                            // ==================================================
                            // TAB 8: WEATHER & REGION
                            // ==================================================
                            ColumnLayout {
                                visible: ShellState.settingsTab === 8
                                Layout.fillWidth: true
                                spacing: 12

                                SettingsCard {
                                    title: I18n.t("setCardWeather")
                                    icon: "󰖐"
                                    accentColor: Theme.tertiary

                                    Rectangle {
                                        Layout.fillWidth: true
                                        implicitHeight: 62
                                        radius: 15
                                        color: Qt.rgba(Theme.primaryContainer.r, Theme.primaryContainer.g, Theme.primaryContainer.b, 0.34)
                                        border.width: 1
                                        border.color: Qt.rgba(Theme.primary.r, Theme.primary.g, Theme.primary.b, 0.42)

                                        RowLayout {
                                            anchors.fill: parent
                                            anchors.margins: 13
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

                                    Text { text: I18n.t("setPresets"); font.family: Theme.fontUi; font.pixelSize: 11; color: Theme.fgSurfaceVariant }

                                    GridLayout {
                                        Layout.fillWidth: true
                                        columns: 3
                                        rowSpacing: 7
                                        columnSpacing: 7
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
                                                Layout.fillWidth: true; implicitHeight: 34; cornerRadius: 12; interactive: true
                                                active: ShellState.weatherCity === modelData.city
                                                Text { anchors.centerIn: parent; text: parent.modelData.city; font.family: Theme.fontUi; font.pixelSize: 12; color: parent.active ? Theme.fgPrimaryContainer : Theme.fgSurface }
                                                MouseArea {
                                                    anchors.fill: parent; cursorShape: Qt.PointingHandCursor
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

                                    Text { text: I18n.t("setCustomCity"); font.family: Theme.fontUi; font.pixelSize: 11; color: Theme.fgSurfaceVariant }

                                    RowLayout {
                                        Layout.fillWidth: true
                                        spacing: 7
                                        GlassPill {
                                            Layout.fillWidth: true; implicitHeight: 36; cornerRadius: 12
                                            TextInput { id: cityField; anchors.fill: parent; anchors.margins: 9; text: ShellState.weatherCity; font.family: Theme.fontUi; font.pixelSize: 12; color: Theme.fgSurface; clip: true }
                                        }
                                        GlassPill {
                                            Layout.preferredWidth: 92; implicitHeight: 36; cornerRadius: 12
                                            TextInput { id: latField; anchors.fill: parent; anchors.margins: 9; text: String(ShellState.weatherLat); font.family: Theme.fontMono; font.pixelSize: 12; color: Theme.fgSurface; clip: true }
                                        }
                                        GlassPill {
                                            Layout.preferredWidth: 92; implicitHeight: 36; cornerRadius: 12
                                            TextInput { id: lonField; anchors.fill: parent; anchors.margins: 9; text: String(ShellState.weatherLon); font.family: Theme.fontMono; font.pixelSize: 12; color: Theme.fgSurface; clip: true }
                                        }
                                        GlassPill {
                                            implicitWidth: 108; implicitHeight: 36; cornerRadius: 12; interactive: true; active: true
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
                                }

                                SettingsCard {
                                    title: I18n.t("setCardRegion")
                                    icon: "󰗊"

                                    SegmentedControl {
                                        model: [
                                            { id: "en", label: "English (Default)" },
                                            { id: "pl", label: "Polski" }
                                        ]
                                        currentValue: ShellState.lang
                                        onSelected: id => { if (ShellState.lang !== id) ShellState.toggleLang(); }
                                    }
                                }
                            }

                            // ==================================================
                            // TAB 9: SYSTEM & MAINTENANCE
                            // ==================================================
                            ColumnLayout {
                                visible: ShellState.settingsTab === 9
                                Layout.fillWidth: true
                                spacing: 12

                                SettingsCard {
                                    title: I18n.t("setCardPerf")
                                    icon: "󰊴"
                                    accentColor: Theme.tertiary

                                    VitrumToggle {
                                        icon: "󰊴"
                                        accentColor: Theme.tertiary
                                        title: I18n.t("setGameMode")
                                        subtitle: ShellState.gameModeAutoTriggered ? "AUTO • ON" : ""
                                        checked: ShellState.gameMode
                                        onToggled: ShellState.toggleGameMode()
                                    }

                                    Text { text: I18n.t("setDeviceType"); font.family: Theme.fontUi; font.pixelSize: 11; color: Theme.fgSurfaceVariant }

                                    SegmentedControl {
                                        model: [
                                            { id: "auto",    icon: "󰁹", label: I18n.t("devAuto") },
                                            { id: "desktop", icon: "󰍹", label: I18n.t("devDesktop") },
                                            { id: "laptop",  icon: "󰌢", label: I18n.t("devLaptop") }
                                        ]
                                        currentValue: ShellState.deviceType
                                        onSelected: id => ShellState.setSetting("deviceType", id)
                                    }
                                }

                                SettingsCard {
                                    title: I18n.t("setCardTools")
                                    icon: ShellState.distroIcon

                                    GridLayout {
                                        Layout.fillWidth: true
                                        columns: 2
                                        rowSpacing: 8
                                        columnSpacing: 8

                                        GlassPill {
                                            Layout.fillWidth: true; implicitHeight: 44; cornerRadius: 14; interactive: true; active: true
                                            RowLayout { anchors.centerIn: parent; spacing: 8; Text { text: "󰚰"; font.family: Theme.fontIcon; font.pixelSize: 16; color: Theme.fgPrimaryContainer } Text { text: I18n.t("setUpdateVitrum"); font.family: Theme.fontUi; font.pixelSize: 12; font.weight: Font.DemiBold; color: Theme.fgPrimaryContainer } }
                                            MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: ShellState.runCommand([Quickshell.env("HOME") + "/.local/bin/vitrum-update"]) }
                                        }
                                        GlassPill {
                                            Layout.fillWidth: true; implicitHeight: 44; cornerRadius: 14; interactive: true
                                            RowLayout { anchors.centerIn: parent; spacing: 8; Text { text: "󰜉"; font.family: Theme.fontIcon; font.pixelSize: 16; color: Theme.tertiary } Text { text: I18n.t("setRestartShell"); font.family: Theme.fontUi; font.pixelSize: 12; font.weight: Font.Medium; color: Theme.fgSurface } }
                                            MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: ShellState.restartShellClean() }
                                        }
                                        GlassPill {
                                            Layout.fillWidth: true; implicitHeight: 42; cornerRadius: 14; interactive: true
                                            RowLayout { anchors.centerIn: parent; spacing: 8; Text { text: ShellState.distroIcon; font.family: Theme.fontIcon; font.pixelSize: 16; color: Theme.primary } Text { text: I18n.t("aboutTitle"); font.family: Theme.fontUi; font.pixelSize: 12; color: Theme.fgSurface } }
                                            MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: ShellState.toggleAbout() }
                                        }
                                        GlassPill {
                                            Layout.fillWidth: true; implicitHeight: 42; cornerRadius: 14; interactive: true
                                            RowLayout { anchors.centerIn: parent; spacing: 8; Text { text: "󰌌"; font.family: Theme.fontIcon; font.pixelSize: 16; color: Theme.tertiary } Text { text: I18n.t("cheatTitle"); font.family: Theme.fontUi; font.pixelSize: 12; color: Theme.fgSurface } }
                                            MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: ShellState.toggleCheatSheet() }
                                        }
                                        GlassPill {
                                            Layout.fillWidth: true; implicitHeight: 42; cornerRadius: 14; interactive: true
                                            RowLayout { anchors.centerIn: parent; spacing: 8; Text { text: "󰑐"; font.family: Theme.fontIcon; font.pixelSize: 16; color: Theme.primary } Text { text: I18n.t("setReloadHypr"); font.family: Theme.fontUi; font.pixelSize: 12; color: Theme.fgSurface } }
                                            MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: ShellState.runCommand(["hyprctl", "reload"]) }
                                        }
                                        GlassPill {
                                            Layout.fillWidth: true; implicitHeight: 42; cornerRadius: 14; interactive: true
                                            RowLayout { anchors.centerIn: parent; spacing: 8; Text { text: "󰓦"; font.family: Theme.fontIcon; font.pixelSize: 16; color: Theme.secondary } Text { text: I18n.t("setSyncDots"); font.family: Theme.fontUi; font.pixelSize: 12; color: Theme.fgSurface } }
                                            MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: ShellState.runCommand(["bash", "-lc", "$HOME/Vitrum/sync-from-system.sh && notify-send -a 'Vitrum' 'Synced to ~/Vitrum' 'Ready to commit & push!'"]) }
                                        }
                                        GlassPill {
                                            Layout.fillWidth: true; implicitHeight: 42; cornerRadius: 14; interactive: true
                                            RowLayout { anchors.centerIn: parent; spacing: 8; Text { text: "󰓂"; font.family: Theme.fontIcon; font.pixelSize: 15; color: Theme.primary } Text { text: I18n.t("setCheckUpdate"); font.family: Theme.fontUi; font.pixelSize: 12; color: Theme.fgSurface } }
                                            MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: ShellState.runCommand([Quickshell.env("HOME") + "/.local/bin/vitrum-update", "--check", "--notify"]) }
                                        }
                                        GlassPill {
                                            Layout.fillWidth: true; implicitHeight: 42; cornerRadius: 14; interactive: true
                                            RowLayout { anchors.centerIn: parent; spacing: 8; Text { text: "󱁿"; font.family: Theme.fontIcon; font.pixelSize: 15; color: Theme.tertiary } Text { text: I18n.t("setLaunchWelcome"); font.family: Theme.fontUi; font.pixelSize: 12; color: Theme.fgSurface } }
                                            MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: ShellState.openWelcome() }
                                        }
                                    }

                                    GlassPill {
                                        Layout.fillWidth: true
                                        implicitHeight: 40
                                        cornerRadius: 13
                                        interactive: true
                                        RowLayout {
                                            anchors.centerIn: parent
                                            spacing: 8
                                            Text { text: "󰒓"; font.family: Theme.fontIcon; font.pixelSize: 15; color: Theme.primary }
                                            Text { text: I18n.t("setCopyDoctor") + " (vitrum-ctl --doctor)"; font.family: Theme.fontUi; font.pixelSize: 12; font.weight: Font.Medium; color: Theme.fgSurface }
                                        }
                                        MouseArea {
                                            anchors.fill: parent
                                            cursorShape: Qt.PointingHandCursor
                                            onClicked: ShellState.runCommand(["bash", "-lc", "$HOME/.local/bin/vitrum-ctl --doctor --copy && notify-send -a 'Vitrum' 'Doctor Report Copied' 'Ready to paste into a GitHub Issue.'"])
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
