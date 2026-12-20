import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import "../services"

PanelWindow {
    id: win

    // Kova Studio — Material 3 Expressive Tonal Settings Hub
    // Pure Frosted (Kawase) & Solid Matte • Zero Liquid Glass • Zero border/box soup
    // Lazy-loaded via ShellState.settingsOpen (0 MB idle RAM when closed)
    WlrLayershell.namespace: "quickshell-glass-settings"
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.keyboardFocus: WlrKeyboardFocus.OnDemand
    exclusionMode: ExclusionMode.Ignore

    implicitWidth: Math.min(1000, Math.max(700, (screen ? screen.width : 1920) - 48))
    implicitHeight: Math.min(680, Math.max(480, (screen ? screen.height : 1080) - 64))
    color: "transparent"

    property bool entered: false
    property string searchQuery: ""
    property string wifiPasswordSsid: ""
    property int barSubTab: 0 // 0 = Panel & Slots, 1 = Dock & Apps, 2 = Control Center
    property string dockAppQuery: ""
    property string hexDraft: ShellState.customAccent || ""

    // On-demand Display & Monitor Manager + optional ddcutil state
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

    function barModuleMeta(modId) {
        const map = {
            launcher:   { icon: ShellState.distroIcon, label: I18n.t("modLauncher") },
            workspaces: { icon: "󰖯", label: I18n.t("modWorkspaces") },
            stats:      { icon: "󰻠", label: I18n.t("modStats") },
            island:     { icon: "󰝚", label: I18n.t("modCenter") },
            focus:      { icon: "󱎫", label: I18n.t("wFocusLabel") },
            rec:        { icon: "󰑊", label: "REC" },
            game:       { icon: "󰊴", label: I18n.t("gameMode") },
            updates:    { icon: "󰏔", label: I18n.t("modUpdates") },
            tray:       { icon: "󰀻", label: I18n.t("modTray") },
            controls:   { icon: "󰘮", label: "System & Controls" }
        };
        return map[modId] || { icon: "󰀻", label: String(modId) };
    }

    readonly property var ccActionCatalog: [
        { id: "record",     icon: "󰑊", label: "Record" },
        { id: "capture",    icon: "󰄀", label: I18n.t("capShort") },
        { id: "wallpapers", icon: "󰸉", label: I18n.t("wallpapers") },
        { id: "loupe",      icon: "󰍉", label: "Loupe" },
        { id: "picker",     icon: "󰈊", label: "Color HEX" },
        { id: "notes",      icon: "󰠮", label: I18n.t("wNotesLabel") },
        { id: "overview",   icon: "󰕮", label: "Overview" },
        { id: "wheel",      icon: "󰖨", label: "Wheel" },
        { id: "terminal",   icon: "󰆍", label: "Terminal" },
        { id: "cheatsheet", icon: "󰌌", label: "Keybinds" },
        { id: "settings",   icon: "󰒓", label: "Studio" },
        { id: "lock",       icon: "󰌾", label: "Lock" }
    ]

    function ccActionMeta(id) {
        for (let i = 0; i < ccActionCatalog.length; i++) {
            if (ccActionCatalog[i].id === id) return ccActionCatalog[i];
        }
        return { id: id, icon: "󰀻", label: String(id) };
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

    readonly property var navItems: [
        { idx: 0, grp: "appear", icon: "󰂵", label: I18n.t("setTabGlass"),   kw: "appearance frosted solid blur opacity density compact comfortable corners sharp soft pill font inter jetbrains popup attached floating motion instant snappy smooth rounding gaps game mode wheel loupe" },
        { idx: 1, grp: "appear", icon: "󰏘", label: I18n.t("setTabTheme"),   kw: "colors color studio accent hex vibrancy dark light matugen catppuccin tokyo night gruvbox nord dracula rose pine everforest kanagawa wallpaper slideshow firefox spicetify spotify kitty nvim gtk qt6 btop cava app theming" },
        { idx: 2, grp: "work",   icon: "󰘮", label: I18n.t("setTabBar"),     kw: "bar panel slot order left center right top bottom pills sculpted floating attached height workspace launcher dock apps pin control center actions lyrics clock" },
        { idx: 3, grp: "work",   icon: "󰖲", label: I18n.t("setTabWidgets"), kw: "desktop widgets clock weather stats media calendar focus pomodoro notes sticky quick launch arrange layout" },
        { idx: 4, grp: "hw",     icon: "󰕾", label: I18n.t("setTabAudio"),   kw: "audio volume speaker microphone mixer app streams pipewire" },
        { idx: 5, grp: "hw",     icon: "󰺢", label: I18n.t("setTabEq"),      kw: "equalizer eq 10-band bass treble vocal rock gaming json import export auto profile device" },
        { idx: 6, grp: "hw",     icon: "󰍹", label: I18n.t("setTabDisplay"), kw: "display monitor screen hz refresh rate scale vrr night light warmth temperature ddcutil brightness nwg-displays" },
        { idx: 7, grp: "hw",     icon: "󰖩", label: I18n.t("setTabNetwork"), kw: "wifi wi-fi wireless network ssid bluetooth bt pair connect battery" },
        { idx: 8, grp: "sys",    icon: "󰖐", label: I18n.t("setTabWeather"), kw: "weather city location latitude longitude language english polski french german spanish keyboard layout azerty qwertz xkb region" },
        { idx: 9, grp: "sys",    icon: ShellState.distroIcon, label: I18n.t("setTabSystem"), kw: "system about keybinds cheat sheet reload hyprland sync update kova restart shell doctor device desktop laptop welcome" }
    ]

    readonly property var searchIndex: [
        { tab: 0, sub: -1, icon: "󰂵", label: I18n.t("glassSilk") + " / " + I18n.t("glassSolid"), subLbl: I18n.t("setTabGlass"), kw: "frosted solid matte blur opacity surface" },
        { tab: 0, sub: -1, icon: "󰘖", label: I18n.t("setDensity") + " & " + I18n.t("setCorners"), subLbl: I18n.t("setTabGlass"), kw: "density compact comfortable corner sharp soft pill radius" },
        { tab: 0, sub: -1, icon: "󰛖", label: I18n.t("setFontUi") + " & " + I18n.t("setFontMono"), subLbl: I18n.t("setTabGlass"), kw: "font typography inter jetbrains mono sans family" },
        { tab: 0, sub: -1, icon: "󱐋", label: I18n.t("setAnimSpeed") + " & " + I18n.t("setPopupStyle"), subLbl: I18n.t("setTabGlass"), kw: "animation speed instant snappy smooth popup attached floating" },
        { tab: 0, sub: -1, icon: "󰊴", label: I18n.t("setAutoGameMode"), subLbl: I18n.t("setTabGlass"), kw: "game mode auto fullscreen gamescope fps" },
        { tab: 0, sub: -1, icon: "󰍉", label: I18n.t("setOpticalLoupe") + " & " + I18n.t("setPrismWheel"), subLbl: I18n.t("setTabGlass"), kw: "loupe magnifier ruler radial wheel super x z" },
        { tab: 1, sub: -1, icon: "󰈊", label: I18n.t("setCustomAccent") + " & " + I18n.t("setAccentVibrancy"), subLbl: I18n.t("setTabTheme"), kw: "custom accent color hex picker swatch vibrancy saturation" },
        { tab: 1, sub: -1, icon: "󰏘", label: I18n.t("setCardPresets"), subLbl: I18n.t("setTabTheme"), kw: "theme color preset matugen catppuccin tokyo nord gruvbox dracula dark light" },
        { tab: 1, sub: -1, icon: "󰀻", label: I18n.t("setCardAppTheming"), subLbl: I18n.t("setTabTheme"), kw: "app theming matugen firefox spicetify spotify kitty neovim nvim gtk qt6 hyprland btop cava toggle enable disable detect" },
        { tab: 1, sub: -1, icon: "󰸉", label: I18n.t("setCardWallpaper"), subLbl: I18n.t("setTabTheme"), kw: "wallpaper slideshow carousel wallhaven schedule day night" },
        { tab: 2, sub: 0,  icon: "󰘔", label: I18n.t("setCardBarSlots"), subLbl: I18n.t("setTabBar"), kw: "bar module order slot left center right reorder sculpted pills floating attached" },
        { tab: 2, sub: 1,  icon: "󱂬", label: I18n.t("subTabDock"), subLbl: I18n.t("setTabBar"), kw: "dock autohide icon size pin apps monitors" },
        { tab: 2, sub: 2,  icon: "󰘮", label: I18n.t("setCardCcActions"), subLbl: I18n.t("setTabBar"), kw: "control center quick actions buttons custom sections alerts clipboard" },
        { tab: 3, sub: -1, icon: "󰖲", label: I18n.t("setTabWidgets"), subLbl: I18n.t("setTabWidgets"), kw: "widget clock weather stats media calendar focus pomodoro notes sticky quick launch arrange" },
        { tab: 4, sub: -1, icon: "󰕾", label: I18n.t("appMixerTitle"), subLbl: I18n.t("setTabAudio"), kw: "audio volume mic mixer app stream pipewire" },
        { tab: 5, sub: -1, icon: "󰺢", label: I18n.t("eqTitle"), subLbl: I18n.t("setTabEq"), kw: "eq equalizer 10-band bass treble json import export auto profile" },
        { tab: 6, sub: -1, icon: "󰍹", label: I18n.t("dispMonitorsTitle"), subLbl: I18n.t("setTabDisplay"), kw: "monitor display hz refresh rate scale vrr position monitors.lua ddcutil brightness" },
        { tab: 6, sub: -1, icon: "󰈈", label: I18n.t("nightLight"), subLbl: I18n.t("setTabDisplay"), kw: "night light warmth temperature blue filter hyprsunset" },
        { tab: 7, sub: -1, icon: "󰖩", label: I18n.t("netWifi") + " & " + I18n.t("netBt"), subLbl: I18n.t("setTabNetwork"), kw: "wifi wi-fi wireless network bluetooth bt connect scan battery" },
        { tab: 8, sub: -1, icon: "󰖐", label: I18n.t("setTabWeather"), subLbl: I18n.t("setTabWeather"), kw: "weather city location language english polski french german spanish keyboard layout azerty qwertz xkb" },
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
            case 0: return ShellState.glassMode.toUpperCase() + "  ·  " + ShellState.animSpeed.toUpperCase();
            case 1: return (Theme.isDark ? "Dark" : "Light") + "  ·  " + (Theme.hasCustomAccent ? ShellState.customAccent : ShellState.colorPreset);
            case 2: return ShellState.barPosition.toUpperCase() + "  ·  " + (ShellState.barStyle === "crown" ? "sculpted" : ShellState.barStyle);
            case 3: return ShellState.showDesktopWidgets ? "ON" : "OFF";
            case 4: return Math.round(AudioService.volume * 100) + "%";
            case 5: return ShellState.eqEnabled ? ("ON  ·  " + ShellState.eqPreset) : "OFF";
            case 6: return displayMonitors.length > 0 ? (displayMonitors.length + " display" + (displayMonitors.length > 1 ? "s" : "")) : (ShellState.nightLight ? (ShellState.nightLightTemp + "K") : "Display");
            case 7: return NetworkService.wifiSsid || (NetworkService.ethernet ? "Ethernet" : (NetworkService.btConnectedName || "Offline"));
            case 8: return WeatherService.city + "  ·  " + WeatherService.tempC + "°C";
            case 9: return ShellState.distroName;
            default: return "";
        }
    }

    property var detectedThemeApps: ({ firefox: true, spicetify: false, kitty: true, gtk: true, qt6: true, nvim: true, hyprland: true, btop: true, cava: true })

    function refreshDetectedApps() {
        detectAppsProc.running = false;
        detectAppsProc.running = true;
    }

    Process {
        id: detectAppsProc
        command: [Quickshell.env("HOME") + "/.local/bin/qs-theme", "detect-apps"]
        stdout: SplitParser {
            splitMarker: ""
            onRead: data => {
                try {
                    const obj = JSON.parse(data.trim());
                    if (obj && typeof obj === "object") win.detectedThemeApps = obj;
                } catch (e) {}
            }
        }
    }

    Component.onCompleted: {
        Qt.callLater(() => { entered = true; });
        if (ShellState.settingsTab === 1) refreshDetectedApps();
        else if (ShellState.settingsTab === 6) refreshDisplays();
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
            if (ShellState.settingsTab === 1) win.refreshDetectedApps();
            else if (ShellState.settingsTab === 6) win.refreshDisplays();
            else if (ShellState.settingsTab === 7) {
                NetworkService.refreshWifi(false);
                NetworkService.refreshBt();
            }
        }
        function onCustomAccentChanged() {
            win.hexDraft = ShellState.customAccent || "";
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

        // Pure Kova M3 Expressive surface (Frosted Kawase or Solid Matte — zero shaders, zero border clutter)
        Rectangle {
            anchors.centerIn: parent
            width: win.width - 16
            height: win.height - 16
            radius: Theme.rXl
            color: Theme.panelBg
            border.width: Theme.isSolid ? 1 : 0
            border.color: Theme.hairline
            clip: true

            opacity: win.entered ? 1.0 : 0.0
            scale: win.entered ? 1.0 : 0.96

            Behavior on opacity { NumberAnimation { duration: ShellState.animMs(140); easing.type: Easing.OutCubic } }
            Behavior on scale { NumberAnimation { duration: ShellState.animMs(185); easing.type: Easing.OutExpo } }
            Behavior on radius { NumberAnimation { duration: ShellState.animMs(150); easing.type: Easing.OutCubic } }

            RowLayout {
                anchors.fill: parent
                anchors.margins: Theme.padMd
                spacing: Theme.gapMd

                // ======================================================
                // LEFT NAVIGATION RAIL (Pure M3 Tonal — ZERO icon boxes!)
                // ======================================================
                Rectangle {
                    Layout.preferredWidth: 232
                    Layout.fillHeight: true
                    radius: Theme.rLg
                    color: Theme.tonalLow
                    border.width: 0

                    ColumnLayout {
                        anchors.fill: parent
                        anchors.margins: Theme.padSm
                        spacing: Theme.gapSm

                        // Kova Brand Header (direct distro glyph, crisp typography)
                        RowLayout {
                            Layout.fillWidth: true
                            Layout.leftMargin: 6
                            Layout.rightMargin: 4
                            Layout.topMargin: 2
                            Layout.bottomMargin: 2
                            spacing: 10

                            Text {
                                text: ShellState.distroIcon
                                font.family: Theme.fontIcon
                                font.pixelSize: 20
                                color: Theme.primary
                            }

                            ColumnLayout {
                                Layout.fillWidth: true
                                spacing: 0
                                Text {
                                    text: I18n.t("settingsTitle")
                                    font.family: Theme.fontUi
                                    font.pixelSize: 15
                                    font.weight: Font.Bold
                                    color: Theme.fgSurface
                                    elide: Text.ElideRight
                                    Layout.fillWidth: true
                                }
                                Text {
                                    text: "v4.0  ·  " + ShellState.distroName
                                    font.family: Theme.fontMono
                                    font.pixelSize: 10
                                    color: Theme.fgSurfaceVariant
                                    opacity: 0.76
                                    elide: Text.ElideRight
                                    Layout.fillWidth: true
                                }
                            }
                        }

                        // Tonal Search Pill (no resting border)
                        Rectangle {
                            Layout.fillWidth: true
                            implicitHeight: 34
                            radius: Theme.rMd
                            color: Theme.tonalMid
                            border.width: searchBox.activeFocus ? 1 : 0
                            border.color: Theme.primary

                            RowLayout {
                                anchors.fill: parent
                                anchors.leftMargin: 10
                                anchors.rightMargin: 8
                                spacing: 7

                                Text {
                                    text: "󰍉"
                                    font.family: Theme.fontIcon
                                    font.pixelSize: 14
                                    color: searchBox.activeFocus ? Theme.primary : Theme.fgSurfaceVariant
                                }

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
                                        opacity: 0.65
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

                        // Scrollable Sidebar Body
                        Flickable {
                            Layout.fillWidth: true
                            Layout.fillHeight: true
                            contentHeight: sideCol.implicitHeight
                            clip: true
                            boundsBehavior: Flickable.StopAtBounds

                            ColumnLayout {
                                id: sideCol
                                width: parent.width
                                spacing: 2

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
                                            implicitHeight: 40
                                            radius: Theme.rMd
                                            color: srMouse.containsMouse ? Theme.primaryContainer : Theme.tonalMid
                                            border.width: 0

                                            RowLayout {
                                                anchors.fill: parent
                                                anchors.leftMargin: 10
                                                anchors.rightMargin: 10
                                                spacing: 9

                                                Text {
                                                    text: srItem.modelData.icon
                                                    font.family: Theme.fontIcon
                                                    font.pixelSize: 14
                                                    color: srMouse.containsMouse ? Theme.fgPrimaryContainer : Theme.primary
                                                }
                                                ColumnLayout {
                                                    Layout.fillWidth: true
                                                    spacing: 0
                                                    Text {
                                                        text: srItem.modelData.label
                                                        font.family: Theme.fontUi
                                                        font.pixelSize: 12
                                                        font.weight: Font.Medium
                                                        color: srMouse.containsMouse ? Theme.fgPrimaryContainer : Theme.fgSurface
                                                        elide: Text.ElideRight
                                                        Layout.fillWidth: true
                                                    }
                                                    Text {
                                                        text: srItem.modelData.subLbl
                                                        font.family: Theme.fontMono
                                                        font.pixelSize: 9
                                                        color: srMouse.containsMouse ? Theme.fgPrimaryContainer : Theme.fgSurfaceVariant
                                                        opacity: 0.78
                                                        elide: Text.ElideRight
                                                        Layout.fillWidth: true
                                                    }
                                                }
                                                Text {
                                                    text: "󰁔"
                                                    font.family: Theme.fontIcon
                                                    font.pixelSize: 12
                                                    color: srMouse.containsMouse ? Theme.fgPrimaryContainer : Theme.primary
                                                }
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

                                // STANDARD GROUPED NAVIGATION VIEW (No square icon boxes!)
                                ColumnLayout {
                                    visible: win.searchQuery.trim().length === 0
                                    Layout.fillWidth: true
                                    spacing: 2

                                    Repeater {
                                        model: [
                                            { id: "appear", label: I18n.t("setGrpAppear"),   items: [0, 1] },
                                            { id: "work",   label: I18n.t("setGrpWork"),     items: [2, 3] },
                                            { id: "hw",     label: I18n.t("setGrpHardware"), items: [4, 5, 6, 7] },
                                            { id: "sys",    label: I18n.t("setGrpSystem"),   items: [8, 9] }
                                        ]

                                        ColumnLayout {
                                            id: grpCol
                                            required property var modelData
                                            required property int index
                                            Layout.fillWidth: true
                                            Layout.topMargin: index === 0 ? 2 : 9
                                            spacing: 2

                                            Text {
                                                text: grpCol.modelData.label
                                                font.family: Theme.fontMono
                                                font.pixelSize: 9
                                                font.bold: true
                                                font.letterSpacing: 1.1
                                                color: Theme.fgSurfaceVariant
                                                opacity: 0.60
                                                Layout.leftMargin: 10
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
                                                    implicitHeight: Theme.isCompact ? 32 : 36
                                                    radius: Theme.rMd
                                                    clip: true
                                                    color: active
                                                        ? Theme.primaryContainer
                                                        : (navMouse.containsMouse ? Theme.tonalHover : "transparent")
                                                    border.width: 0
                                                    Behavior on color { ColorAnimation { duration: ShellState.animMs(115); easing.type: Easing.OutCubic } }

                                                    StateLayer {
                                                        rippleColor: navBtn.active ? Theme.fgPrimaryContainer : Theme.fgSurface
                                                        maxOpacity: 0.14
                                                    }

                                                    // Crisp left active indicator pill
                                                    Rectangle {
                                                        visible: navBtn.active
                                                        anchors.left: parent.left
                                                        anchors.leftMargin: 4
                                                        anchors.verticalCenter: parent.verticalCenter
                                                        width: 3
                                                        height: 15
                                                        radius: 2
                                                        color: Theme.primary
                                                    }

                                                    RowLayout {
                                                        anchors.fill: parent
                                                        anchors.leftMargin: 13
                                                        anchors.rightMargin: 10
                                                        spacing: 10

                                                        Text {
                                                            text: navBtn.itemObj.icon
                                                            font.family: Theme.fontIcon
                                                            font.pixelSize: 15
                                                            color: navBtn.active ? Theme.fgPrimaryContainer : Theme.fgSurfaceVariant
                                                            Behavior on color { ColorAnimation { duration: ShellState.animMs(115) } }
                                                        }

                                                        Text {
                                                            text: navBtn.itemObj.label
                                                            font.family: Theme.fontUi
                                                            font.pixelSize: 12
                                                            font.weight: navBtn.active ? Font.DemiBold : Font.Medium
                                                            color: navBtn.active ? Theme.fgPrimaryContainer : Theme.fgSurface
                                                            Layout.fillWidth: true
                                                            elide: Text.ElideRight
                                                            Behavior on color { ColorAnimation { duration: ShellState.animMs(115) } }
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

                        // Quiet tonal footer readout (zero border)
                        Rectangle {
                            Layout.fillWidth: true
                            implicitHeight: 28
                            radius: Theme.rSm
                            color: Theme.tonalMid

                            RowLayout {
                                anchors.fill: parent
                                anchors.leftMargin: 10
                                anchors.rightMargin: 10
                                spacing: 7
                                Rectangle {
                                    width: 7
                                    height: 7
                                    radius: 4
                                    color: ShellState.gameMode ? Theme.tertiary : Theme.primary
                                }
                                Text {
                                    text: ShellState.glassMode.toUpperCase() + "  ·  " + ShellState.uiDensity.toUpperCase()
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
                // RIGHT CONTENT PANE (Clean Header + Tonal Cards)
                // ======================================================
                ColumnLayout {
                    Layout.fillWidth: true
                    Layout.fillHeight: true
                    spacing: Theme.gapSm + 2

                    // Clean Sticky Header (NO boxed icon, NO horizontal divider line!)
                    RowLayout {
                        Layout.fillWidth: true
                        Layout.leftMargin: 4
                        Layout.rightMargin: 2
                        spacing: 10

                        Text {
                            text: win.currentNavItem.icon
                            font.family: Theme.fontIcon
                            font.pixelSize: 20
                            color: Theme.primary
                        }

                        Text {
                            text: win.currentNavItem.label
                            font.family: Theme.fontUi
                            font.pixelSize: 18
                            font.weight: Font.Bold
                            color: Theme.fgSurface
                            Layout.fillWidth: true
                            elide: Text.ElideRight
                        }

                        // Clean tonal status pill
                        Rectangle {
                            visible: win.headerStatusPill.length > 0
                            implicitWidth: hdrStatTxt.implicitWidth + 18
                            implicitHeight: 26
                            radius: Theme.rSm
                            color: Theme.tonalMid
                            Text {
                                id: hdrStatTxt
                                anchors.centerIn: parent
                                text: win.headerStatusPill
                                font.family: Theme.fontMono
                                font.pixelSize: 10
                                font.bold: true
                                color: Theme.primary
                            }
                        }

                        Rectangle {
                            implicitWidth: 32
                            implicitHeight: 32
                            radius: Theme.rMd
                            color: closeBtnMouse.containsMouse ? Theme.tonalHigh : Theme.tonalMid
                            Behavior on color { ColorAnimation { duration: ShellState.animMs(110) } }
                            Text {
                                anchors.centerIn: parent
                                text: "󰅖"
                                font.family: Theme.fontIcon
                                font.pixelSize: 14
                                color: Theme.fgSurface
                            }
                            MouseArea {
                                id: closeBtnMouse
                                anchors.fill: parent
                                hoverEnabled: true
                                cursorShape: Qt.PointingHandCursor
                                onClicked: ShellState.closeAll()
                            }
                        }
                    }

                    // Scrollable Tab Content
                    Flickable {
                        id: settingsFlick
                        Layout.fillWidth: true
                        Layout.fillHeight: true
                        contentHeight: tabBody.implicitHeight + 16
                        clip: true
                        boundsBehavior: Flickable.StopAtBounds

                        ParallelAnimation {
                            id: tabRevealAnim
                            NumberAnimation { target: tabBody; property: "opacity"; from: 0.0; to: 1.0; duration: ShellState.animMs(150); easing.type: Easing.OutCubic }
                            NumberAnimation { target: setSlideTy; property: "y"; from: 10; to: 0; duration: ShellState.animMs(190); easing.type: Easing.OutExpo }
                        }

                        ColumnLayout {
                            id: tabBody
                            width: settingsFlick.width
                            spacing: Theme.gapMd
                            transform: Translate { id: setSlideTy; y: 0 }

                            // ==================================================
                            // TAB 0: APPEARANCE, SURFACE, DENSITY, FONTS & MOTION
                            // ==================================================
                            ColumnLayout {
                                visible: ShellState.settingsTab === 0
                                Layout.fillWidth: true
                                spacing: Theme.gapMd

                                // Card 1: Pure Frosted / Solid Surface Material + 6 Presets & Full Kawase Tuning
                                SettingsCard {
                                    title: I18n.t("setCardSurface")
                                    icon: "󰂵"

                                    SegmentedControl {
                                        model: [
                                            { id: "frosted", icon: "󰂵", label: I18n.t("glassSilk") },
                                            { id: "solid",   icon: "󰆢", label: I18n.t("glassSolid") }
                                        ]
                                        currentValue: ShellState.glassMode === "solid" ? "solid" : "frosted"
                                        onSelected: id => ShellState.setGlassMode(id)
                                    }

                                    // 6 Curated Surface & Blur Presets (3x2 clean tonal grid)
                                    ColumnLayout {
                                        Layout.fillWidth: true
                                        spacing: 6

                                        Text {
                                            text: I18n.t("setFrostedPresets")
                                            font.family: Theme.fontUi
                                            font.pixelSize: 11
                                            font.weight: Font.Medium
                                            color: Theme.fgSurfaceVariant
                                        }

                                        GridLayout {
                                            Layout.fillWidth: true
                                            columns: 3
                                            rowSpacing: Theme.gapSm
                                            columnSpacing: Theme.gapSm

                                            Repeater {
                                                model: [
                                                    { id: "airy",   icon: "󰖐", label: I18n.t("presetAiry"),   sub: "54% · 2p · Light" },
                                                    { id: "silk",   icon: "󰂵", label: I18n.t("presetSilk"),   sub: "74% · 3p · Default" },
                                                    { id: "velvet", icon: "󰌁", label: I18n.t("presetVelvet"), sub: "82% · 4p · Creamy" },
                                                    { id: "smoked", icon: "󰖔", label: I18n.t("presetSmoked"), sub: "88% · 3p · Grain" },
                                                    { id: "vivid",  icon: "󰃠", label: I18n.t("presetVivid"),  sub: "64% · 4p · Vivid" },
                                                    { id: "solid",  icon: "󰆢", label: I18n.t("presetSolid"),  sub: "Matte · 0% GPU" }
                                                ]

                                                Rectangle {
                                                    id: blurPreCard
                                                    required property var modelData
                                                    readonly property bool isCur:
                                                        (modelData.id === "solid" && ShellState.glassMode === "solid") ||
                                                        (ShellState.glassMode !== "solid" && ShellState.blurPreset === modelData.id)

                                                    Layout.fillWidth: true
                                                    implicitHeight: Theme.isCompact ? 46 : 52
                                                    radius: Theme.rMd
                                                    clip: true
                                                    color: isCur
                                                        ? Theme.primaryContainer
                                                        : (bpMouse.containsMouse ? Theme.tonalHigh : Theme.tonalMid)
                                                    Behavior on color { ColorAnimation { duration: ShellState.animMs(115) } }

                                                    StateLayer {
                                                        rippleColor: blurPreCard.isCur ? Theme.fgPrimaryContainer : Theme.fgSurface
                                                        maxOpacity: 0.14
                                                    }

                                                    RowLayout {
                                                        anchors.fill: parent
                                                        anchors.leftMargin: 10
                                                        anchors.rightMargin: 10
                                                        spacing: 8

                                                        Text {
                                                            text: blurPreCard.modelData.icon
                                                            font.family: Theme.fontIcon
                                                            font.pixelSize: 16
                                                            color: blurPreCard.isCur ? Theme.fgPrimaryContainer : Theme.primary
                                                        }

                                                        ColumnLayout {
                                                            Layout.fillWidth: true
                                                            spacing: 1
                                                            Text {
                                                                text: blurPreCard.modelData.label
                                                                font.family: Theme.fontUi
                                                                font.pixelSize: 12
                                                                font.weight: blurPreCard.isCur ? Font.DemiBold : Font.Medium
                                                                color: blurPreCard.isCur ? Theme.fgPrimaryContainer : Theme.fgSurface
                                                                elide: Text.ElideRight
                                                                Layout.fillWidth: true
                                                            }
                                                            Text {
                                                                text: blurPreCard.modelData.sub
                                                                font.family: Theme.fontMono
                                                                font.pixelSize: 9
                                                                color: blurPreCard.isCur ? Theme.fgPrimaryContainer : Theme.fgSurfaceVariant
                                                                opacity: 0.78
                                                                elide: Text.ElideRight
                                                                Layout.fillWidth: true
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

                                    // UI Font Family Picker
                                    ColumnLayout {
                                        Layout.fillWidth: true
                                        spacing: 6
                                        Text { text: I18n.t("setFontUi"); font.family: Theme.fontUi; font.pixelSize: 11; font.weight: Font.Medium; color: Theme.fgSurfaceVariant }
                                        RowLayout {
                                            Layout.fillWidth: true
                                            spacing: 6
                                            Repeater {
                                                model: ["Inter", "Inter Display", "Adwaita Sans", "FreeSans"]
                                                Rectangle {
                                                    id: uiFontChip
                                                    required property string modelData
                                                    readonly property bool act: ShellState.fontUiFamily === modelData
                                                    Layout.fillWidth: true
                                                    implicitHeight: 32
                                                    radius: Theme.rSm
                                                    color: act ? Theme.primaryContainer : (ufMouse.containsMouse ? Theme.tonalHigh : Theme.tonalMid)
                                                    Behavior on color { ColorAnimation { duration: ShellState.animMs(110) } }
                                                    Text {
                                                        anchors.centerIn: parent
                                                        text: uiFontChip.modelData
                                                        font.family: uiFontChip.modelData
                                                        font.pixelSize: 11
                                                        font.weight: uiFontChip.act ? Font.DemiBold : Font.Medium
                                                        color: uiFontChip.act ? Theme.fgPrimaryContainer : Theme.fgSurface
                                                        elide: Text.ElideRight
                                                        width: parent.width - 12
                                                        horizontalAlignment: Text.AlignHCenter
                                                    }
                                                    MouseArea {
                                                        id: ufMouse
                                                        anchors.fill: parent
                                                        hoverEnabled: true
                                                        cursorShape: Qt.PointingHandCursor
                                                        onClicked: ShellState.setSetting("fontUiFamily", uiFontChip.modelData)
                                                    }
                                                }
                                            }
                                        }
                                    }

                                    // Monospace Font Picker
                                    ColumnLayout {
                                        Layout.fillWidth: true
                                        spacing: 6
                                        Text { text: I18n.t("setFontMono"); font.family: Theme.fontUi; font.pixelSize: 11; font.weight: Font.Medium; color: Theme.fgSurfaceVariant }
                                        RowLayout {
                                            Layout.fillWidth: true
                                            spacing: 6
                                            Repeater {
                                                model: [
                                                    { fam: "JetBrainsMono Nerd Font",   lbl: "JetBrainsMono" },
                                                    { fam: "JetBrainsMonoNL Nerd Font", lbl: "JBMono NL" },
                                                    { fam: "Adwaita Mono",              lbl: "Adwaita Mono" },
                                                    { fam: "FreeMono",                  lbl: "FreeMono" }
                                                ]
                                                Rectangle {
                                                    id: monoChip
                                                    required property var modelData
                                                    readonly property bool act: ShellState.fontMonoFamily === modelData.fam
                                                    Layout.fillWidth: true
                                                    implicitHeight: 32
                                                    radius: Theme.rSm
                                                    color: act ? Theme.primaryContainer : (mfMouse.containsMouse ? Theme.tonalHigh : Theme.tonalMid)
                                                    Behavior on color { ColorAnimation { duration: ShellState.animMs(110) } }
                                                    Text {
                                                        anchors.centerIn: parent
                                                        text: monoChip.modelData.lbl
                                                        font.family: monoChip.modelData.fam
                                                        font.pixelSize: 11
                                                        font.weight: monoChip.act ? Font.DemiBold : Font.Medium
                                                        color: monoChip.act ? Theme.fgPrimaryContainer : Theme.fgSurface
                                                        elide: Text.ElideRight
                                                        width: parent.width - 12
                                                        horizontalAlignment: Text.AlignHCenter
                                                    }
                                                    MouseArea {
                                                        id: mfMouse
                                                        anchors.fill: parent
                                                        hoverEnabled: true
                                                        cursorShape: Qt.PointingHandCursor
                                                        onClicked: ShellState.setSetting("fontMonoFamily", monoChip.modelData.fam)
                                                    }
                                                }
                                            }
                                        }
                                    }
                                }

                                // Card 3: Layout, Motion, Hyprland Geometry & Power Tools
                                SettingsCard {
                                    title: I18n.t("setCardGeometry")
                                    icon: "󱐋"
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
                                                ShellState.applyHyprAppearance();
                                                Quickshell.execDetached(["hyprctl", "reload"]);
                                            }
                                        }
                                    }

                                    RowLayout {
                                        Layout.fillWidth: true
                                        spacing: Theme.gapMd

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

                                        ColumnLayout {
                                            Layout.fillWidth: true
                                            spacing: 5
                                            Text { text: I18n.t("setAnimSpeed"); font.family: Theme.fontUi; font.pixelSize: 11; font.weight: Font.Medium; color: Theme.fgSurfaceVariant }
                                            SegmentedControl {
                                                compact: true
                                                model: [
                                                    { id: "instant", icon: "󰅙", label: I18n.t("animInstant") },
                                                    { id: "snappy",  icon: "󱐋", label: I18n.t("animSnappy") },
                                                    { id: "smooth",  icon: "󰓅", label: I18n.t("animSmooth") }
                                                ]
                                                currentValue: ShellState.animSpeed
                                                onSelected: id => ShellState.setAnimSpeed(id)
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

                            // ==================================================
                            // TAB 1: COLOR STUDIO & WALLPAPERS
                            // ==================================================
                            ColumnLayout {
                                visible: ShellState.settingsTab === 1
                                Layout.fillWidth: true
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
                                                    { id: "firefox",   icon: "󰈹", title: "Firefox",             sub: I18n.t("setAppFirefoxSub") },
                                                    { id: "kitty",     icon: "󰆍", title: "Kitty",               sub: I18n.t("setAppKittySub") },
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

                            // ==================================================
                            // TAB 2: PANEL, SLOTS, DOCK & CONTROL CENTER
                            // ==================================================
                            ColumnLayout {
                                visible: ShellState.settingsTab === 2
                                Layout.fillWidth: true
                                spacing: Theme.gapMd

                                SegmentedControl {
                                    model: [
                                        { id: 0, icon: "󰘔", label: I18n.t("subTabBar") },
                                        { id: 1, icon: "󱂬", label: I18n.t("subTabDock") },
                                        { id: 2, icon: "󰘮", label: I18n.t("subTabCc") }
                                    ]
                                    currentValue: win.barSubTab
                                    onSelected: id => { win.barSubTab = id; }
                                }

                                // ---- SUB-TAB 0: PANEL & MODULE SLOT EDITOR ----
                                ColumnLayout {
                                    visible: win.barSubTab === 0
                                    Layout.fillWidth: true
                                    spacing: Theme.gapMd

                                    SettingsCard {
                                        title: I18n.t("setCardBarLayout")
                                        icon: "󰘔"

                                        Text { text: I18n.t("setBarStyle"); font.family: Theme.fontUi; font.pixelSize: 11; color: Theme.fgSurfaceVariant }
                                        SegmentedControl {
                                            model: [
                                                { id: "crown",    icon: "󰆤", label: I18n.t("barStyleCrown") },
                                                { id: "attached", icon: "󰜷", label: I18n.t("barStyleAttached") },
                                                { id: "floating", icon: "󰘔", label: I18n.t("barStyleFloating") },
                                                { id: "pills",    icon: "󱂬", label: I18n.t("barStylePills") }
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

                                        SettingSlider {
                                            Layout.fillWidth: true
                                            label: I18n.t("setBarHeight")
                                            from: 34; to: 48; step: 2; suffix: " px"
                                            value: ShellState.barHeight
                                            onChangedValue: v => ShellState.setSetting("barHeight", Math.round(v))
                                        }

                                        Text { text: "Workspace Indicator Style"; font.family: Theme.fontUi; font.pixelSize: 11; color: Theme.fgSurfaceVariant }
                                        SegmentedControl {
                                            compact: true
                                            model: [
                                                { id: "bars",    label: "Morphing Bars" },
                                                { id: "numbers", label: "Numbers" },
                                                { id: "roman",   label: "Roman (I–VI)" }
                                            ]
                                            currentValue: ShellState.workspaceStyle
                                            onSelected: id => ShellState.setSetting("workspaceStyle", id)
                                        }

                                        VitrumToggle {
                                            visible: ShellState.barStyle === "crown"
                                            compact: true
                                            icon: "󰆤"
                                            title: "Sculpted Screen Frame Corners"
                                            subtitle: "Concave architectural fillets framing the top screen edges"
                                            checked: ShellState.screenFrame
                                            onToggled: ShellState.setSetting("screenFrame", !ShellState.screenFrame)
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

                                    // Interactive Bar Module Slot & Order Editor (Left / Center / Right)
                                    SettingsCard {
                                        title: I18n.t("setCardBarSlots")
                                        icon: "󰇘"
                                        accentColor: Theme.tertiary

                                        headerExtra: Rectangle {
                                            implicitWidth: rstSlotLbl.implicitWidth + 16
                                            implicitHeight: 26
                                            radius: Theme.rSm
                                            color: Theme.tonalMid
                                            Text { id: rstSlotLbl; anchors.centerIn: parent; text: "󰑐 " + I18n.t("setReset"); font.family: Theme.fontUi; font.pixelSize: 11; color: Theme.fgSurface }
                                            MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: ShellState.resetBarModules() }
                                        }

                                        Repeater {
                                            model: [
                                                { slot: "left",   title: "LEFT",   mods: ShellState.barLeftModules },
                                                { slot: "center", title: "CENTER", mods: ShellState.barCenterModules },
                                                { slot: "right",  title: "RIGHT",  mods: ShellState.barRightModules }
                                            ]

                                            ColumnLayout {
                                                id: slotGrp
                                                required property var modelData
                                                Layout.fillWidth: true
                                                spacing: 5

                                                Text {
                                                    text: slotGrp.modelData.title + " (" + slotGrp.modelData.mods.length + ")"
                                                    font.family: Theme.fontMono
                                                    font.pixelSize: 10
                                                    font.bold: true
                                                    font.letterSpacing: 0.9
                                                    color: Theme.primary
                                                }

                                                Repeater {
                                                    model: slotGrp.modelData.mods

                                                    Rectangle {
                                                        id: modRow
                                                        required property string modelData
                                                        required property int index
                                                        readonly property var meta: win.barModuleMeta(modelData)

                                                        Layout.fillWidth: true
                                                        implicitHeight: 36
                                                        radius: Theme.rSm
                                                        color: Theme.tonalMid

                                                        RowLayout {
                                                            anchors.fill: parent
                                                            anchors.leftMargin: 10
                                                            anchors.rightMargin: 6
                                                            spacing: 8

                                                            Text { text: modRow.meta.icon; font.family: Theme.fontIcon; font.pixelSize: 14; color: Theme.primary }
                                                            Text { text: modRow.meta.label; font.family: Theme.fontUi; font.pixelSize: 12; font.weight: Font.Medium; color: Theme.fgSurface; Layout.fillWidth: true; elide: Text.ElideRight }

                                                            // Slot transfer chips (L / C / R)
                                                            Repeater {
                                                                model: [
                                                                    { s: "left",   t: "L" },
                                                                    { s: "center", t: "C" },
                                                                    { s: "right",  t: "R" }
                                                                ]
                                                                Rectangle {
                                                                    id: trChip
                                                                    required property var modelData
                                                                    readonly property bool same: slotGrp.modelData.slot === modelData.s
                                                                    implicitWidth: 24
                                                                    implicitHeight: 24
                                                                    radius: Theme.rXs
                                                                    color: same ? Theme.primaryContainer : Theme.tonalHigh
                                                                    Text {
                                                                        anchors.centerIn: parent
                                                                        text: trChip.modelData.t
                                                                        font.family: Theme.fontMono
                                                                        font.pixelSize: 10
                                                                        font.bold: trChip.same
                                                                        color: trChip.same ? Theme.fgPrimaryContainer : Theme.fgSurfaceVariant
                                                                    }
                                                                    MouseArea {
                                                                        anchors.fill: parent
                                                                        enabled: !trChip.same
                                                                        cursorShape: Qt.PointingHandCursor
                                                                        onClicked: ShellState.transferBarModule(slotGrp.modelData.slot, modRow.index, trChip.modelData.s)
                                                                    }
                                                                }
                                                            }

                                                            // Reorder Up / Down
                                                            Rectangle {
                                                                implicitWidth: 24; implicitHeight: 24; radius: Theme.rXs
                                                                color: Theme.tonalHigh
                                                                opacity: modRow.index > 0 ? 1.0 : 0.32
                                                                Text { anchors.centerIn: parent; text: "󰁝"; font.family: Theme.fontIcon; font.pixelSize: 12; color: Theme.fgSurface }
                                                                MouseArea { anchors.fill: parent; enabled: modRow.index > 0; cursorShape: Qt.PointingHandCursor; onClicked: ShellState.moveBarModule(slotGrp.modelData.slot, modRow.index, -1) }
                                                            }
                                                            Rectangle {
                                                                implicitWidth: 24; implicitHeight: 24; radius: Theme.rXs
                                                                color: Theme.tonalHigh
                                                                opacity: modRow.index < slotGrp.modelData.mods.length - 1 ? 1.0 : 0.32
                                                                Text { anchors.centerIn: parent; text: "󰁅"; font.family: Theme.fontIcon; font.pixelSize: 12; color: Theme.fgSurface }
                                                                MouseArea { anchors.fill: parent; enabled: modRow.index < slotGrp.modelData.mods.length - 1; cursorShape: Qt.PointingHandCursor; onClicked: ShellState.moveBarModule(slotGrp.modelData.slot, modRow.index, 1) }
                                                            }
                                                        }
                                                    }
                                                }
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
                                            rowSpacing: 4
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
                                    spacing: Theme.gapMd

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

                                        headerExtra: Rectangle {
                                            implicitWidth: rstDockLbl.implicitWidth + 16
                                            implicitHeight: 26
                                            radius: Theme.rSm
                                            color: Theme.tonalMid
                                            Text { id: rstDockLbl; anchors.centerIn: parent; text: "󰑐 " + I18n.t("setDockReset"); font.family: Theme.fontUi; font.pixelSize: 11; color: Theme.fgSurface }
                                            MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: ShellState.resetDockApps() }
                                        }

                                        ColumnLayout {
                                            Layout.fillWidth: true
                                            spacing: 5

                                            Repeater {
                                                model: ShellState.dockApps

                                                delegate: Rectangle {
                                                    id: pinnedRow
                                                    required property var modelData
                                                    required property int index
                                                    readonly property string iconUrl: modelData.icon ? Quickshell.iconPath(modelData.icon, true) : ""

                                                    Layout.fillWidth: true
                                                    implicitHeight: 40
                                                    radius: Theme.rSm
                                                    color: Theme.tonalMid

                                                    RowLayout {
                                                        anchors.fill: parent
                                                        anchors.leftMargin: 10
                                                        anchors.rightMargin: 8
                                                        spacing: 9

                                                        Item {
                                                            implicitWidth: 22; implicitHeight: 22
                                                            Image {
                                                                id: pinImg
                                                                anchors.fill: parent
                                                                source: pinnedRow.iconUrl
                                                                sourceSize.width: 32; sourceSize.height: 32
                                                                cache: false; asynchronous: true; fillMode: Image.PreserveAspectFit
                                                                visible: status === Image.Ready
                                                            }
                                                            Text { anchors.centerIn: parent; text: pinnedRow.modelData.fallback || "󰀻"; font.family: Theme.fontIcon; font.pixelSize: 15; color: Theme.primary; visible: pinImg.status !== Image.Ready }
                                                        }

                                                        Text { text: pinnedRow.modelData.name; font.family: Theme.fontUi; font.pixelSize: 12; font.weight: Font.Medium; color: Theme.fgSurface; Layout.fillWidth: true; elide: Text.ElideRight }

                                                        Rectangle {
                                                            implicitWidth: 26; implicitHeight: 26; radius: Theme.rXs
                                                            color: Theme.tonalHigh
                                                            opacity: pinnedRow.index > 0 ? 1.0 : 0.32
                                                            Text { anchors.centerIn: parent; text: "󰁝"; font.family: Theme.fontIcon; font.pixelSize: 13; color: Theme.fgSurface }
                                                            MouseArea { anchors.fill: parent; enabled: pinnedRow.index > 0; cursorShape: Qt.PointingHandCursor; onClicked: ShellState.moveDockApp(pinnedRow.index, -1) }
                                                        }
                                                        Rectangle {
                                                            implicitWidth: 26; implicitHeight: 26; radius: Theme.rXs
                                                            color: Theme.tonalHigh
                                                            opacity: pinnedRow.index < ShellState.dockApps.length - 1 ? 1.0 : 0.32
                                                            Text { anchors.centerIn: parent; text: "󰁅"; font.family: Theme.fontIcon; font.pixelSize: 13; color: Theme.fgSurface }
                                                            MouseArea { anchors.fill: parent; enabled: pinnedRow.index < ShellState.dockApps.length - 1; cursorShape: Qt.PointingHandCursor; onClicked: ShellState.moveDockApp(pinnedRow.index, 1) }
                                                        }
                                                        Rectangle {
                                                            implicitWidth: 26; implicitHeight: 26; radius: Theme.rXs
                                                            color: Qt.rgba(Theme.errorColor.r, Theme.errorColor.g, Theme.errorColor.b, 0.18)
                                                            Text { anchors.centerIn: parent; text: "󰅖"; font.family: Theme.fontIcon; font.pixelSize: 13; color: Theme.errorColor }
                                                            MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: ShellState.unpinDockApp(pinnedRow.index) }
                                                        }
                                                    }
                                                }
                                            }
                                        }

                                        // Search installed apps to pin
                                        Rectangle {
                                            Layout.fillWidth: true
                                            implicitHeight: 34
                                            radius: Theme.rSm
                                            color: Theme.tonalMid
                                            border.width: dockSearchInput.activeFocus ? 1 : 0
                                            border.color: Theme.primary

                                            RowLayout {
                                                anchors.fill: parent
                                                anchors.leftMargin: 10
                                                anchors.rightMargin: 10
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
                                                        opacity: 0.65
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
                                            rowSpacing: 6
                                            columnSpacing: 6

                                            Repeater {
                                                model: win.availableDockApps
                                                delegate: Rectangle {
                                                    id: addAppCard
                                                    required property var modelData
                                                    readonly property bool alreadyPinned: ShellState.isAppPinned(modelData.id || modelData.name)
                                                    readonly property string appIconUrl: modelData.icon ? Quickshell.iconPath(modelData.icon, true) : ""

                                                    Layout.fillWidth: true
                                                    implicitHeight: 38
                                                    radius: Theme.rSm
                                                    color: alreadyPinned
                                                        ? Theme.primaryContainer
                                                        : (addAppMouse.containsMouse ? Theme.tonalHigh : Theme.tonalMid)

                                                    RowLayout {
                                                        anchors.fill: parent
                                                        anchors.leftMargin: 9
                                                        anchors.rightMargin: 9
                                                        spacing: 8
                                                        Item {
                                                            implicitWidth: 20; implicitHeight: 20
                                                            Image { id: candImg; anchors.fill: parent; source: addAppCard.appIconUrl; sourceSize.width: 28; sourceSize.height: 28; cache: false; asynchronous: true; fillMode: Image.PreserveAspectFit; visible: status === Image.Ready }
                                                            Text { anchors.centerIn: parent; text: "󰀻"; font.family: Theme.fontIcon; font.pixelSize: 14; color: Theme.primary; visible: candImg.status !== Image.Ready }
                                                        }
                                                        Text { text: addAppCard.modelData.name; font.family: Theme.fontUi; font.pixelSize: 11; font.weight: Font.Medium; color: addAppCard.alreadyPinned ? Theme.fgPrimaryContainer : Theme.fgSurface; Layout.fillWidth: true; elide: Text.ElideRight }
                                                        Text { text: addAppCard.alreadyPinned ? "󰄬" : "+"; font.family: Theme.fontIcon; font.pixelSize: 12; font.bold: true; color: addAppCard.alreadyPinned ? Theme.fgPrimaryContainer : Theme.primary }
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

                                // ---- SUB-TAB 2: CONTROL CENTER & CUSTOM QUICK ACTIONS ----
                                ColumnLayout {
                                    visible: win.barSubTab === 2
                                    Layout.fillWidth: true
                                    spacing: Theme.gapMd

                                    SettingsCard {
                                        title: I18n.t("setCardCcActions") + " (" + ShellState.ccCustomActions.length + "/6)"
                                        icon: "󱐋"
                                        accentColor: Theme.tertiary

                                        headerExtra: Rectangle {
                                            implicitWidth: rstCcActLbl.implicitWidth + 16
                                            implicitHeight: 26
                                            radius: Theme.rSm
                                            color: Theme.tonalMid
                                            Text { id: rstCcActLbl; anchors.centerIn: parent; text: "󰑐 " + I18n.t("setReset"); font.family: Theme.fontUi; font.pixelSize: 11; color: Theme.fgSurface }
                                            MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: ShellState.resetCcCustomActions() }
                                        }

                                        // Active ordered quick action pills with left/right reorder
                                        RowLayout {
                                            Layout.fillWidth: true
                                            spacing: 6
                                            Repeater {
                                                model: ShellState.ccCustomActions
                                                Rectangle {
                                                    id: actOrdPill
                                                    required property string modelData
                                                    required property int index
                                                    readonly property var meta: win.ccActionMeta(modelData)
                                                    Layout.fillWidth: true
                                                    implicitHeight: 34
                                                    radius: Theme.rSm
                                                    color: Theme.primaryContainer

                                                    RowLayout {
                                                        anchors.fill: parent
                                                        anchors.leftMargin: 6
                                                        anchors.rightMargin: 6
                                                        spacing: 4
                                                        Text {
                                                            visible: actOrdPill.index > 0
                                                            text: "󰁍"
                                                            font.family: Theme.fontIcon
                                                            font.pixelSize: 11
                                                            color: Theme.fgPrimaryContainer
                                                            MouseArea { anchors.fill: parent; anchors.margins: -3; cursorShape: Qt.PointingHandCursor; onClicked: ShellState.moveCcCustomAction(actOrdPill.index, -1) }
                                                        }
                                                        Text {
                                                            text: actOrdPill.meta.icon + " " + actOrdPill.meta.label
                                                            font.family: Theme.fontUi
                                                            font.pixelSize: 11
                                                            font.weight: Font.DemiBold
                                                            color: Theme.fgPrimaryContainer
                                                            elide: Text.ElideRight
                                                            Layout.fillWidth: true
                                                            horizontalAlignment: Text.AlignHCenter
                                                        }
                                                        Text {
                                                            visible: actOrdPill.index < ShellState.ccCustomActions.length - 1
                                                            text: "󰁔"
                                                            font.family: Theme.fontIcon
                                                            font.pixelSize: 11
                                                            color: Theme.fgPrimaryContainer
                                                            MouseArea { anchors.fill: parent; anchors.margins: -3; cursorShape: Qt.PointingHandCursor; onClicked: ShellState.moveCcCustomAction(actOrdPill.index, 1) }
                                                        }
                                                    }
                                                }
                                            }
                                        }

                                        // Toggleable quick action catalog
                                        GridLayout {
                                            Layout.fillWidth: true
                                            columns: 4
                                            rowSpacing: 6
                                            columnSpacing: 6

                                            Repeater {
                                                model: win.ccActionCatalog
                                                Rectangle {
                                                    id: catPill
                                                    required property var modelData
                                                    readonly property bool enabledAct: ShellState.ccCustomActions.indexOf(modelData.id) >= 0
                                                    Layout.fillWidth: true
                                                    implicitHeight: 34
                                                    radius: Theme.rSm
                                                    color: enabledAct
                                                        ? Theme.primary
                                                        : (catMouse.containsMouse ? Theme.tonalHigh : Theme.tonalMid)
                                                    Behavior on color { ColorAnimation { duration: ShellState.animMs(110) } }

                                                    RowLayout {
                                                        anchors.centerIn: parent
                                                        spacing: 5
                                                        Text { text: catPill.modelData.icon; font.family: Theme.fontIcon; font.pixelSize: 13; color: catPill.enabledAct ? Theme.fgPrimary : Theme.fgSurfaceVariant }
                                                        Text { text: catPill.modelData.label; font.family: Theme.fontUi; font.pixelSize: 11; font.weight: catPill.enabledAct ? Font.DemiBold : Font.Medium; color: catPill.enabledAct ? Theme.fgPrimary : Theme.fgSurface }
                                                    }

                                                    MouseArea {
                                                        id: catMouse
                                                        anchors.fill: parent
                                                        hoverEnabled: true
                                                        cursorShape: Qt.PointingHandCursor
                                                        onClicked: ShellState.toggleCcCustomAction(catPill.modelData.id)
                                                    }
                                                }
                                            }
                                        }
                                    }

                                    SettingsCard {
                                        title: I18n.t("setCardCcCustom")
                                        icon: "󰘮"

                                        GridLayout {
                                            Layout.fillWidth: true
                                            columns: 2
                                            rowSpacing: 4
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
                            }

                            // ==================================================
                            // TAB 3: DESKTOP WIDGETS (8 Draggable Widgets)
                            // ==================================================
                            ColumnLayout {
                                visible: ShellState.settingsTab === 3
                                Layout.fillWidth: true
                                spacing: Theme.gapMd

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
                                        rowSpacing: 4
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

                                        Rectangle {
                                            Layout.fillWidth: true
                                            implicitHeight: 40
                                            radius: Theme.rMd
                                            color: ShellState.desktopEditMode ? Theme.primary : Theme.tonalMid
                                            RowLayout {
                                                anchors.centerIn: parent
                                                spacing: 8
                                                Text { text: "󰇘"; font.family: Theme.fontIcon; font.pixelSize: 15; color: ShellState.desktopEditMode ? Theme.fgPrimary : Theme.primary }
                                                Text { text: I18n.t("setArrangeMode"); font.family: Theme.fontUi; font.pixelSize: 12; font.weight: Font.DemiBold; color: ShellState.desktopEditMode ? Theme.fgPrimary : Theme.fgSurface }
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

                                        Rectangle {
                                            implicitWidth: resetWPosLbl.implicitWidth + 28
                                            implicitHeight: 40
                                            radius: Theme.rMd
                                            color: Theme.tonalMid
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
                                spacing: Theme.gapMd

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
                                spacing: Theme.gapMd

                                SettingsCard {
                                    title: I18n.t("setCardNight")
                                    icon: "󰈈"
                                    accentColor: Theme.tertiary

                                    VitrumToggle {
                                        icon: "󰈈"
                                        accentColor: Theme.tertiary
                                        title: I18n.t("nightLight") + (ShellState.nightLight ? ("  ·  " + ShellState.nightLightTemp + "K") : "")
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
                                        Rectangle {
                                            implicitWidth: refDispLbl.implicitWidth + 16
                                            implicitHeight: 26; radius: Theme.rSm; color: Theme.tonalMid
                                            Text { id: refDispLbl; anchors.centerIn: parent; text: "󰑐 " + I18n.t("dispRefresh"); font.family: Theme.fontUi; font.pixelSize: 11; color: Theme.fgSurface }
                                            MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: win.refreshDisplays() }
                                        }
                                        Rectangle {
                                            implicitWidth: saveDispLbl.implicitWidth + 18
                                            implicitHeight: 26; radius: Theme.rSm; color: Theme.primary
                                            Text { id: saveDispLbl; anchors.centerIn: parent; text: "󰆓 " + I18n.t("dispSaveLua"); font.family: Theme.fontUi; font.pixelSize: 11; font.weight: Font.DemiBold; color: Theme.fgPrimary }
                                            MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: win.saveMonitorsLua() }
                                        }
                                    }

                                    Rectangle {
                                        visible: win.dispToastMsg.length > 0
                                        Layout.fillWidth: true
                                        implicitHeight: 28
                                        radius: Theme.rSm
                                        color: Theme.primaryContainer
                                        Text { anchors.centerIn: parent; text: "󰄬  " + win.dispToastMsg; font.family: Theme.fontUi; font.pixelSize: 11; font.weight: Font.Medium; color: Theme.fgPrimaryContainer }
                                    }

                                    Repeater {
                                        model: win.displayMonitors

                                        delegate: Rectangle {
                                            id: monCard
                                            required property var modelData
                                            Layout.fillWidth: true
                                            implicitHeight: monCol.implicitHeight + 22
                                            radius: Theme.rMd
                                            color: Theme.tonalMid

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
                                                            text: monCard.modelData.name + (monCard.modelData.label ? ("  ·  " + monCard.modelData.label) : "")
                                                            font.family: Theme.fontUi; font.pixelSize: 12; font.weight: Font.DemiBold
                                                            color: monCard.modelData.disabled ? Theme.fgSurfaceVariant : Theme.fgSurface
                                                            elide: Text.ElideRight; Layout.fillWidth: true
                                                        }
                                                        Text {
                                                            text: monCard.modelData.disabled
                                                                ? I18n.t("dispDisabled")
                                                                : (monCard.modelData.width + "×" + monCard.modelData.height + " @ " + monCard.modelData.refreshLabel + "  ·  " + monCard.modelData.scale + "×  ·  " + monCard.modelData.x + "×" + monCard.modelData.y)
                                                            font.family: Theme.fontMono; font.pixelSize: 10; color: Theme.fgSurfaceVariant
                                                        }
                                                    }

                                                    Rectangle {
                                                        visible: !monCard.modelData.disabled
                                                        implicitWidth: vrrLbl.implicitWidth + 14; implicitHeight: 24; radius: Theme.rSm
                                                        color: monCard.modelData.vrr ? Theme.primaryContainer : Theme.tonalHigh
                                                        Text { id: vrrLbl; anchors.centerIn: parent; text: I18n.t("dispVrr") + (monCard.modelData.vrr ? " ON" : ""); font.family: Theme.fontMono; font.pixelSize: 10; font.bold: monCard.modelData.vrr; color: monCard.modelData.vrr ? Theme.fgPrimaryContainer : Theme.fgSurfaceVariant }
                                                        MouseArea {
                                                            anchors.fill: parent; cursorShape: Qt.PointingHandCursor
                                                            onClicked: {
                                                                const m = monCard.modelData;
                                                                win.applyMonitorCfg(m, m.width + "x" + m.height + "@" + m.refresh, m.x + "x" + m.y, m.scale, !m.vrr);
                                                            }
                                                        }
                                                    }

                                                    Rectangle {
                                                        visible: monCard.modelData.canDisable
                                                        implicitWidth: enLbl.implicitWidth + 16; implicitHeight: 24; radius: Theme.rSm
                                                        color: monCard.modelData.disabled ? Theme.tonalHigh : Theme.primaryContainer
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
                                                            Rectangle {
                                                                id: posPill
                                                                required property var modelData
                                                                implicitWidth: posTxt.implicitWidth + 18; implicitHeight: 26; radius: Theme.rSm; color: Theme.tonalHigh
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

                                    Rectangle {
                                        Layout.fillWidth: true
                                        implicitHeight: 38
                                        radius: Theme.rMd
                                        color: nwgMouse.containsMouse ? Theme.tonalHigh : Theme.tonalMid
                                        RowLayout {
                                            anchors.centerIn: parent
                                            spacing: 7
                                            Text { text: "󰍹"; font.family: Theme.fontIcon; font.pixelSize: 15; color: Theme.primary }
                                            Text { text: I18n.t("setOpenDisplays"); font.family: Theme.fontUi; font.pixelSize: 12; font.weight: Font.Medium; color: Theme.fgSurface }
                                        }
                                        MouseArea { id: nwgMouse; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: { ShellState.closeAll(); ShellState.runCommand(["nwg-displays"]); } }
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
                                spacing: Theme.gapMd

                                SettingsCard {
                                    title: I18n.t("setCardWifi")
                                    subtitle: NetworkService.wifiEnabled
                                        ? (NetworkService.wifiSsid.length > 0 ? (NetworkService.wifiSsid + " (" + NetworkService.wifiSignal + "%)") : I18n.t("netOn"))
                                        : I18n.t("netOff")
                                    icon: NetworkService.wifiIcon

                                    headerExtra: Rectangle {
                                        implicitWidth: scanWBtn.implicitWidth + 18
                                        implicitHeight: 28; radius: Theme.rSm; color: Theme.tonalMid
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

                                    // Inline Wi-Fi password input
                                    Rectangle {
                                        visible: win.wifiPasswordSsid.length > 0
                                        Layout.fillWidth: true
                                        implicitHeight: 74
                                        radius: Theme.rMd
                                        color: Theme.tonalMid

                                        ColumnLayout {
                                            anchors.fill: parent
                                            anchors.margins: 10
                                            spacing: 6
                                            Text { text: I18n.t("netPasswordFor") + ": " + win.wifiPasswordSsid; font.family: Theme.fontUi; font.pixelSize: 12; font.weight: Font.DemiBold; color: Theme.fgSurface }
                                            RowLayout {
                                                Layout.fillWidth: true
                                                spacing: 6
                                                Rectangle {
                                                    Layout.fillWidth: true; implicitHeight: 32; radius: Theme.rSm; color: Theme.tonalLow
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
                                                Rectangle {
                                                    implicitWidth: 78; implicitHeight: 32; radius: Theme.rSm; color: Theme.primary
                                                    Text { anchors.centerIn: parent; text: I18n.t("netConnect"); font.family: Theme.fontUi; font.pixelSize: 11; font.bold: true; color: Theme.fgPrimary }
                                                    MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: { NetworkService.connectWifi(win.wifiPasswordSsid, wifiPassInput.text); wifiPassInput.text = ""; win.wifiPasswordSsid = ""; } }
                                                }
                                                Rectangle {
                                                    implicitWidth: 32; implicitHeight: 32; radius: Theme.rSm; color: Theme.tonalHigh
                                                    Text { anchors.centerIn: parent; text: "󰅖"; font.family: Theme.fontIcon; font.pixelSize: 12; color: Theme.fgSurface }
                                                    MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: { wifiPassInput.text = ""; win.wifiPasswordSsid = ""; } }
                                                }
                                            }
                                        }
                                    }

                                    ColumnLayout {
                                        visible: NetworkService.wifiEnabled
                                        Layout.fillWidth: true
                                        spacing: 5

                                        Repeater {
                                            model: NetworkService.wifiNetworks.slice(0, 8)
                                            delegate: Rectangle {
                                                id: wifiRow
                                                required property var modelData
                                                Layout.fillWidth: true
                                                implicitHeight: 40
                                                radius: Theme.rSm
                                                color: modelData.active ? Theme.primaryContainer : Theme.tonalMid

                                                RowLayout {
                                                    anchors.fill: parent
                                                    anchors.leftMargin: 11; anchors.rightMargin: 9
                                                    spacing: 9
                                                    Text { text: "󰤨"; font.family: Theme.fontIcon; font.pixelSize: 15; color: wifiRow.modelData.active ? Theme.fgPrimaryContainer : Theme.fgSurfaceVariant }
                                                    Text { text: wifiRow.modelData.ssid; font.family: Theme.fontUi; font.pixelSize: 12; font.weight: wifiRow.modelData.active ? Font.DemiBold : Font.Normal; color: wifiRow.modelData.active ? Theme.fgPrimaryContainer : Theme.fgSurface; Layout.fillWidth: true; elide: Text.ElideRight }
                                                    Text { visible: wifiRow.modelData.secured; text: "󰌾"; font.family: Theme.fontIcon; font.pixelSize: 11; color: wifiRow.modelData.active ? Theme.fgPrimaryContainer : Theme.fgSurfaceVariant }
                                                    Text { text: wifiRow.modelData.signal + "%"; font.family: Theme.fontMono; font.pixelSize: 10; color: wifiRow.modelData.active ? Theme.fgPrimaryContainer : Theme.fgSurfaceVariant }
                                                    Rectangle {
                                                        readonly property bool isConnecting: NetworkService.busy && NetworkService.connectingSsid === wifiRow.modelData.ssid
                                                        implicitWidth: wifiActLbl.implicitWidth + 16; implicitHeight: 24; radius: Theme.rXs
                                                        color: wifiRow.modelData.active ? Theme.tonalHigh : Theme.primary
                                                        opacity: (NetworkService.busy && !isConnecting) ? 0.55 : 1.0
                                                        Text { id: wifiActLbl; anchors.centerIn: parent; text: parent.isConnecting ? "..." : (wifiRow.modelData.active ? I18n.t("netDisconnect") : I18n.t("netConnect")); font.family: Theme.fontUi; font.pixelSize: 11; font.weight: Font.Medium; color: wifiRow.modelData.active ? Theme.fgSurface : Theme.fgPrimary }
                                                        MouseArea {
                                                            anchors.fill: parent; enabled: !NetworkService.busy; cursorShape: Qt.PointingHandCursor
                                                            onClicked: {
                                                                const net = wifiRow.modelData;
                                                                if (net.active) NetworkService.disconnectWifi(net.ssid);
                                                                else if (net.saved || !net.secured) NetworkService.connectWifi(net.ssid, "");
                                                                else { win.wifiPasswordSsid = net.ssid; wifiPassInput.forceActiveFocus(); }
                                                            }
                                                        }
                                                    }
                                                    Rectangle {
                                                        visible: wifiRow.modelData.saved
                                                        implicitWidth: 24; implicitHeight: 24; radius: Theme.rXs; color: Theme.tonalHigh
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

                                    headerExtra: Rectangle {
                                        implicitWidth: scanBtBtn.implicitWidth + 18
                                        implicitHeight: 28; radius: Theme.rSm; color: Theme.tonalMid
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
                                        spacing: 5

                                        Repeater {
                                            model: NetworkService.btDevices
                                            delegate: Rectangle {
                                                id: btRow
                                                required property var modelData
                                                Layout.fillWidth: true
                                                implicitHeight: 40
                                                radius: Theme.rSm
                                                color: modelData.connected ? Theme.primaryContainer : Theme.tonalMid

                                                RowLayout {
                                                    anchors.fill: parent
                                                    anchors.leftMargin: 11; anchors.rightMargin: 9
                                                    spacing: 9
                                                    Text { text: btRow.modelData.connected ? "󰂱" : "󰂯"; font.family: Theme.fontIcon; font.pixelSize: 15; color: btRow.modelData.connected ? Theme.fgPrimaryContainer : Theme.fgSurfaceVariant }
                                                    Text { text: btRow.modelData.name; font.family: Theme.fontUi; font.pixelSize: 12; font.weight: btRow.modelData.connected ? Font.DemiBold : Font.Normal; color: btRow.modelData.connected ? Theme.fgPrimaryContainer : Theme.fgSurface; Layout.fillWidth: true; elide: Text.ElideRight }
                                                    Text {
                                                        visible: btRow.modelData.connected && btRow.modelData.battery !== undefined && btRow.modelData.battery >= 0
                                                        text: "󰁹 " + btRow.modelData.battery + "%"
                                                        font.family: Theme.fontMono; font.pixelSize: 10; font.bold: true; color: Theme.tertiary
                                                    }
                                                    Text {
                                                        text: btRow.modelData.connected ? I18n.t("netConnected") : (btRow.modelData.paired ? I18n.t("netPaired") : "")
                                                        font.family: Theme.fontMono; font.pixelSize: 10; color: btRow.modelData.connected ? Theme.fgPrimaryContainer : Theme.primary
                                                    }
                                                    Rectangle {
                                                        implicitWidth: btActLbl.implicitWidth + 16; implicitHeight: 24; radius: Theme.rXs
                                                        color: btRow.modelData.connected ? Theme.tonalHigh : Theme.primary
                                                        Text { id: btActLbl; anchors.centerIn: parent; text: btRow.modelData.connected ? I18n.t("netDisconnect") : I18n.t("netConnect"); font.family: Theme.fontUi; font.pixelSize: 11; font.weight: Font.Medium; color: btRow.modelData.connected ? Theme.fgSurface : Theme.fgPrimary }
                                                        MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: NetworkService.toggleBtDevice(btRow.modelData) }
                                                    }
                                                    Rectangle {
                                                        visible: btRow.modelData.paired
                                                        implicitWidth: 24; implicitHeight: 24; radius: Theme.rXs; color: Theme.tonalHigh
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
                                spacing: Theme.gapMd

                                SettingsCard {
                                    title: I18n.t("setCardWeather")
                                    icon: "󰖐"
                                    accentColor: Theme.tertiary

                                    Rectangle {
                                        Layout.fillWidth: true
                                        implicitHeight: 60
                                        radius: Theme.rMd
                                        color: Theme.tonalMid

                                        RowLayout {
                                            anchors.fill: parent
                                            anchors.margins: 12
                                            spacing: 12
                                            Text { text: WeatherService.icon; font.family: Theme.fontIcon; font.pixelSize: 28; color: Theme.tertiary }
                                            ColumnLayout {
                                                Layout.fillWidth: true
                                                spacing: 1
                                                Text { text: WeatherService.city + "  ·  " + WeatherService.tempC + "°C"; font.family: Theme.fontUi; font.pixelSize: 15; font.weight: Font.Bold; color: Theme.fgSurface }
                                                Text { text: WeatherService.description + "  ·  " + I18n.t("wind") + " " + WeatherService.windKmh + " km/h"; font.family: Theme.fontUi; font.pixelSize: 11; color: Theme.fgSurfaceVariant }
                                            }
                                        }
                                    }

                                    Text { text: I18n.t("setPresets"); font.family: Theme.fontUi; font.pixelSize: 11; color: Theme.fgSurfaceVariant }

                                    GridLayout {
                                        Layout.fillWidth: true
                                        columns: 3
                                        rowSpacing: 6
                                        columnSpacing: 6
                                        Repeater {
                                            model: [
                                                { city: "London",   lat: 51.5074, lon: -0.1278 },
                                                { city: "Paris",    lat: 48.8566, lon:  2.3522 },
                                                { city: "Berlin",   lat: 52.5200, lon: 13.4050 },
                                                { city: "Warsaw",   lat: 52.2297, lon: 21.0122 },
                                                { city: "New York", lat: 40.7128, lon: -74.0060 },
                                                { city: "Tokyo",    lat: 35.6762, lon: 139.6503 }
                                            ]
                                            Rectangle {
                                                id: cityPill
                                                required property var modelData
                                                readonly property bool act: ShellState.weatherCity === modelData.city
                                                Layout.fillWidth: true; implicitHeight: 34; radius: Theme.rSm
                                                color: act ? Theme.primaryContainer : Theme.tonalMid
                                                Text { anchors.centerIn: parent; text: cityPill.modelData.city; font.family: Theme.fontUi; font.pixelSize: 12; font.weight: cityPill.act ? Font.DemiBold : Font.Medium; color: cityPill.act ? Theme.fgPrimaryContainer : Theme.fgSurface }
                                                MouseArea {
                                                    anchors.fill: parent; cursorShape: Qt.PointingHandCursor
                                                    onClicked: {
                                                        ShellState.setWeatherLocation(cityPill.modelData.city, cityPill.modelData.lat, cityPill.modelData.lon);
                                                        cityField.text = cityPill.modelData.city;
                                                        latField.text = String(cityPill.modelData.lat);
                                                        lonField.text = String(cityPill.modelData.lon);
                                                    }
                                                }
                                            }
                                        }
                                    }

                                    Text { text: I18n.t("setCustomCity"); font.family: Theme.fontUi; font.pixelSize: 11; color: Theme.fgSurfaceVariant }

                                    RowLayout {
                                        Layout.fillWidth: true
                                        spacing: 7
                                        Rectangle {
                                            Layout.fillWidth: true; implicitHeight: 34; radius: Theme.rSm; color: Theme.tonalMid
                                            TextInput { id: cityField; anchors.fill: parent; anchors.margins: 8; text: ShellState.weatherCity; font.family: Theme.fontUi; font.pixelSize: 12; color: Theme.fgSurface; clip: true }
                                        }
                                        Rectangle {
                                            Layout.preferredWidth: 88; implicitHeight: 34; radius: Theme.rSm; color: Theme.tonalMid
                                            TextInput { id: latField; anchors.fill: parent; anchors.margins: 8; text: String(ShellState.weatherLat); font.family: Theme.fontMono; font.pixelSize: 12; color: Theme.fgSurface; clip: true }
                                        }
                                        Rectangle {
                                            Layout.preferredWidth: 88; implicitHeight: 34; radius: Theme.rSm; color: Theme.tonalMid
                                            TextInput { id: lonField; anchors.fill: parent; anchors.margins: 8; text: String(ShellState.weatherLon); font.family: Theme.fontMono; font.pixelSize: 12; color: Theme.fgSurface; clip: true }
                                        }
                                        Rectangle {
                                            implicitWidth: 104; implicitHeight: 34; radius: Theme.rSm; color: Theme.primary
                                            Text { anchors.centerIn: parent; text: I18n.t("setApplyLoc"); font.family: Theme.fontUi; font.pixelSize: 11; font.bold: true; color: Theme.fgPrimary }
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
                                            { id: "en", label: "English" },
                                            { id: "pl", label: "Polski" },
                                            { id: "fr", label: "Français" },
                                            { id: "de", label: "Deutsch" },
                                            { id: "es", label: "Español" }
                                        ]
                                        currentValue: ShellState.lang
                                        onSelected: id => ShellState.setLang(id)
                                    }
                                }

                                SettingsCard {
                                    title: I18n.t("setCardKeyboard")
                                    icon: "󰌌"

                                    Text {
                                        Layout.fillWidth: true
                                        text: I18n.t("welcomeKbSub")
                                        font.family: Theme.fontUi; font.pixelSize: 11; color: Theme.fgSurfaceVariant
                                        wrapMode: Text.WordWrap
                                    }

                                    GridLayout {
                                        Layout.fillWidth: true
                                        columns: 6
                                        rowSpacing: 6
                                        columnSpacing: 6
                                        Repeater {
                                            model: [
                                                { id: "us", lbl: "US" },
                                                { id: "gb", lbl: "UK (GB)" },
                                                { id: "fr", lbl: "FR (AZERTY)" },
                                                { id: "de", lbl: "DE (QWERTZ)" },
                                                { id: "es", lbl: "ES" },
                                                { id: "pl", lbl: "PL" },
                                                { id: "it", lbl: "IT" },
                                                { id: "pt", lbl: "PT" },
                                                { id: "br", lbl: "BR" },
                                                { id: "se", lbl: "SE" },
                                                { id: "ru", lbl: "RU" },
                                                { id: "ua", lbl: "UA" }
                                            ]
                                            Rectangle {
                                                id: setKbChip
                                                required property var modelData
                                                readonly property bool act: (ShellState.kbLayout || "us").toLowerCase() === modelData.id
                                                Layout.fillWidth: true; implicitHeight: 34; radius: Theme.rSm
                                                color: act ? Theme.primaryContainer : Theme.tonalMid
                                                Text {
                                                    anchors.centerIn: parent
                                                    text: setKbChip.modelData.lbl
                                                    font.family: Theme.fontUi; font.pixelSize: 11
                                                    font.weight: setKbChip.act ? Font.Bold : Font.Medium
                                                    color: setKbChip.act ? Theme.fgPrimaryContainer : Theme.fgSurface
                                                }
                                                MouseArea {
                                                    anchors.fill: parent; cursorShape: Qt.PointingHandCursor
                                                    onClicked: {
                                                        ShellState.setKeyboardLayout(setKbChip.modelData.id, "", ShellState.kbOptions);
                                                        setKbField.text = setKbChip.modelData.id;
                                                    }
                                                }
                                            }
                                        }
                                    }

                                    RowLayout {
                                        Layout.fillWidth: true
                                        spacing: 8
                                        Rectangle {
                                            Layout.fillWidth: true; implicitHeight: 34; radius: Theme.rSm; color: Theme.tonalMid
                                            TextInput {
                                                id: setKbField
                                                anchors.fill: parent; anchors.leftMargin: 10; anchors.rightMargin: 10
                                                verticalAlignment: TextInput.AlignVCenter
                                                text: ShellState.kbLayout || "us"
                                                font.family: Theme.fontMono; font.pixelSize: 12; color: Theme.fgSurface; clip: true
                                                onAccepted: ShellState.setKeyboardLayout(text, "", ShellState.kbOptions)
                                            }
                                        }
                                        Rectangle {
                                            implicitWidth: 96; implicitHeight: 34; radius: Theme.rSm; color: Theme.primary
                                            Text { anchors.centerIn: parent; text: I18n.t("btnApply"); font.family: Theme.fontUi; font.pixelSize: 11; font.bold: true; color: Theme.contrastInk(Theme.primary) }
                                            MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: ShellState.setKeyboardLayout(setKbField.text, "", ShellState.kbOptions) }
                                        }
                                    }

                                    Text { text: I18n.t("welcomeKbSwitch"); font.family: Theme.fontUi; font.pixelSize: 11; color: Theme.fgSurfaceVariant }

                                    SegmentedControl {
                                        model: [
                                            { id: "",                      label: I18n.t("kbSwitchNone") },
                                            { id: "grp:alt_shift_toggle",  label: I18n.t("kbSwitchAltShift") },
                                            { id: "grp:ctrl_shift_toggle", label: I18n.t("kbSwitchWinSpace") }
                                        ]
                                        currentValue: ShellState.kbOptions
                                        onSelected: opt => ShellState.setKeyboardLayout(ShellState.kbLayout || "us", ShellState.kbVariant, opt)
                                    }
                                }
                            }

                            // ==================================================
                            // TAB 9: SYSTEM & MAINTENANCE
                            // ==================================================
                            ColumnLayout {
                                visible: ShellState.settingsTab === 9
                                Layout.fillWidth: true
                                spacing: Theme.gapMd

                                SettingsCard {
                                    title: I18n.t("setCardPerf")
                                    icon: "󰊴"
                                    accentColor: Theme.tertiary

                                    VitrumToggle {
                                        icon: "󰊴"
                                        accentColor: Theme.tertiary
                                        title: I18n.t("setGameMode")
                                        subtitle: ShellState.gameModeAutoTriggered ? "AUTO · ON" : ""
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
                                        rowSpacing: Theme.gapSm
                                        columnSpacing: Theme.gapSm

                                        Rectangle {
                                            Layout.fillWidth: true; implicitHeight: 42; radius: Theme.rMd; color: Theme.primary
                                            RowLayout { anchors.centerIn: parent; spacing: 8; Text { text: "󰚰"; font.family: Theme.fontIcon; font.pixelSize: 16; color: Theme.fgPrimary } Text { text: I18n.t("setUpdateVitrum"); font.family: Theme.fontUi; font.pixelSize: 12; font.weight: Font.DemiBold; color: Theme.fgPrimary } }
                                            MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: ShellState.runCommand([Quickshell.env("HOME") + "/.local/bin/kova-update"]) }
                                        }
                                        Rectangle {
                                            Layout.fillWidth: true; implicitHeight: 42; radius: Theme.rMd; color: Theme.tonalMid
                                            RowLayout { anchors.centerIn: parent; spacing: 8; Text { text: "󰜉"; font.family: Theme.fontIcon; font.pixelSize: 16; color: Theme.tertiary } Text { text: I18n.t("setRestartShell"); font.family: Theme.fontUi; font.pixelSize: 12; font.weight: Font.Medium; color: Theme.fgSurface } }
                                            MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: ShellState.restartShellClean() }
                                        }
                                        Rectangle {
                                            Layout.fillWidth: true; implicitHeight: 40; radius: Theme.rMd; color: Theme.tonalMid
                                            RowLayout { anchors.centerIn: parent; spacing: 8; Text { text: ShellState.distroIcon; font.family: Theme.fontIcon; font.pixelSize: 15; color: Theme.primary } Text { text: I18n.t("aboutTitle"); font.family: Theme.fontUi; font.pixelSize: 12; color: Theme.fgSurface } }
                                            MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: ShellState.toggleAbout() }
                                        }
                                        Rectangle {
                                            Layout.fillWidth: true; implicitHeight: 40; radius: Theme.rMd; color: Theme.tonalMid
                                            RowLayout { anchors.centerIn: parent; spacing: 8; Text { text: "󰌌"; font.family: Theme.fontIcon; font.pixelSize: 15; color: Theme.tertiary } Text { text: I18n.t("cheatTitle"); font.family: Theme.fontUi; font.pixelSize: 12; color: Theme.fgSurface } }
                                            MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: ShellState.toggleCheatSheet() }
                                        }
                                        Rectangle {
                                            Layout.fillWidth: true; implicitHeight: 40; radius: Theme.rMd; color: Theme.tonalMid
                                            RowLayout { anchors.centerIn: parent; spacing: 8; Text { text: "󰑐"; font.family: Theme.fontIcon; font.pixelSize: 15; color: Theme.primary } Text { text: I18n.t("setReloadHypr"); font.family: Theme.fontUi; font.pixelSize: 12; color: Theme.fgSurface } }
                                            MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: ShellState.runCommand(["hyprctl", "reload"]) }
                                        }
                                        Rectangle {
                                            Layout.fillWidth: true; implicitHeight: 40; radius: Theme.rMd; color: Theme.tonalMid
                                            RowLayout { anchors.centerIn: parent; spacing: 8; Text { text: "󰓦"; font.family: Theme.fontIcon; font.pixelSize: 15; color: Theme.secondary } Text { text: I18n.t("setSyncDots"); font.family: Theme.fontUi; font.pixelSize: 12; color: Theme.fgSurface } }
                                            MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: ShellState.runCommand(["bash", "-lc", "R=\"$HOME/Kova\"; [ -x \"$R/sync-from-system.sh\" ] || R=\"$HOME/Vitrum\"; \"$R/sync-from-system.sh\" && notify-send -a 'Kova' 'Synced to Repo' 'Ready to commit & push!'"]) }
                                        }
                                        Rectangle {
                                            Layout.fillWidth: true; implicitHeight: 40; radius: Theme.rMd; color: Theme.tonalMid
                                            RowLayout { anchors.centerIn: parent; spacing: 8; Text { text: "󰓂"; font.family: Theme.fontIcon; font.pixelSize: 15; color: Theme.primary } Text { text: I18n.t("setCheckUpdate"); font.family: Theme.fontUi; font.pixelSize: 12; color: Theme.fgSurface } }
                                            MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: ShellState.runCommand([Quickshell.env("HOME") + "/.local/bin/kova-update", "--check", "--notify"]) }
                                        }
                                        Rectangle {
                                            Layout.fillWidth: true; implicitHeight: 40; radius: Theme.rMd; color: Theme.tonalMid
                                            RowLayout { anchors.centerIn: parent; spacing: 8; Text { text: "󱁿"; font.family: Theme.fontIcon; font.pixelSize: 15; color: Theme.tertiary } Text { text: I18n.t("setLaunchWelcome"); font.family: Theme.fontUi; font.pixelSize: 12; color: Theme.fgSurface } }
                                            MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: ShellState.openWelcome() }
                                        }
                                    }

                                    Rectangle {
                                        Layout.fillWidth: true
                                        implicitHeight: 38
                                        radius: Theme.rMd
                                        color: Theme.tonalMid
                                        RowLayout {
                                            anchors.centerIn: parent
                                            spacing: 8
                                            Text { text: "󰒓"; font.family: Theme.fontIcon; font.pixelSize: 15; color: Theme.primary }
                                            Text { text: I18n.t("setCopyDoctor"); font.family: Theme.fontUi; font.pixelSize: 12; font.weight: Font.Medium; color: Theme.fgSurface }
                                        }
                                        MouseArea {
                                            anchors.fill: parent
                                            cursorShape: Qt.PointingHandCursor
                                            onClicked: ShellState.runCommand(["bash", "-lc", "$HOME/.local/bin/kova-ctl --doctor --copy && notify-send -a 'Kova' 'Doctor Report Copied' 'Ready to paste into a GitHub Issue.'"])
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
