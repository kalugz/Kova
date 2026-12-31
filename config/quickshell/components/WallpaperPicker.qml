import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import "../services"

PanelWindow {
    id: picker

    // 3D slanted wallpaper carousel & Grid view (Local + live search + favorites) + Wallhaven Online Browser
    WlrLayershell.namespace: "quickshell-glass-wallpapers"
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.keyboardFocus: WlrKeyboardFocus.Exclusive
    exclusionMode: ExclusionMode.Ignore

    readonly property var monitorTargetModel: {
        const arr = [{ id: "", icon: "󰍺", label: I18n.t("wallAllMonitors") }];
        const sc = Quickshell.screens || [];
        for (let i = 0; i < sc.length; i++) {
            arr.push({ id: sc[i].name, icon: "󰍹", label: sc[i].name });
        }
        return arr;
    }

    implicitWidth: Math.min(1180, Math.max(640, (screen ? screen.width : 1920) - 48))
    implicitHeight: Math.min(((activeTab === 0 && !localGridMode) ? 426 : 566) + (wallColorOpen && (activeTab === 0 || activeTab === 2) ? 86 : 0), Math.max(360, (screen ? screen.height : 1080) - 72))
    color: "transparent"

    property bool entered: false
    property int activeTab: 0         // 0 = Local, 1 = Wallhaven Online
    property bool localGridMode: false // false = 3D Carousel, true = 4-column Grid
    property string localQuery: ""
    property bool onlyFavorites: false
    property string targetOutput: ""   // "" = All monitors, or specific output name ("DP-2", "HDMI-A-1", ...)

    readonly property string activeWallForTarget: targetOutput.length > 0
        ? ShellState.wallpaperForScreen(targetOutput)
        : ShellState.currentWallpaper

    property string onlineQuery: ""
    property int onlinePage: 1
    property string activeTag: "top"
    property var onlineItems: []
    property bool loadingOnline: false
    property bool downloading: false
    property string onlineError: ""

    // Live & Steam Wallpaper Engine Workshop state (Tab 2)
    property var liveItems: []
    property var liveCaps: ({ hasMpvpaper: false, hasLwe: false, hasFfmpeg: false, hasAwww: true, isGentoo: false, workshopDirs: [] })
    property bool loadingLive: false
    property string liveFilter: "all" // "all" | "local" | "workshop" | "discover"
    property string liveQuery: ""
    property string liveStatusHint: ""
    property bool liveShowDirsBar: false
    property bool liveShowGuide: false
    property bool wallColorOpen: false

    // Steam Workshop Discover online search state (431960)
    property var wsDiscoverItems: []
    property bool wsDiscoverLoading: false
    property string wsDiscoverError: ""
    property string wsDiscoverQuery: ""
    property string wsDiscoverKind: "video" // "video" | "all" | "scene"
    property string wsDiscoverSort: "totaluniquesubscribers"
    property int wsDiscoverPage: 1
    property string wsSubscribeBanner: ""

    readonly property var filteredLiveItems: {
        const raw = liveItems || [];
        const q = liveQuery.trim().toLowerCase();
        return raw.filter(it => {
            if (!it) return false;
            if (liveFilter === "local" && it.origin !== "local") return false;
            if (liveFilter === "workshop" && it.origin !== "workshop") return false;
            if (q.length > 0) {
                const hay = (String(it.title || "") + " " + String(it.kind || "") + " " + String(it.origin || "")).toLowerCase();
                if (!hay.includes(q)) return false;
            }
            return true;
        });
    }

    readonly property var tagPresets: [
        { id: "top",       q: "",          lbl: "Top" },
        { id: "minimal",   q: "minimal",   lbl: "Minimal" },
        { id: "dark",      q: "dark",      lbl: "Dark" },
        { id: "anime",     q: "anime",     lbl: "Anime" },
        { id: "nature",    q: "nature",    lbl: "Nature" },
        { id: "cyberpunk", q: "cyberpunk", lbl: "Cyberpunk" },
        { id: "abstract",  q: "abstract",  lbl: "Abstract" },
        { id: "space",     q: "space",     lbl: "Space" }
    ]

    // Live multi-word filtered local wallpapers (+ optional favorites filter)
    readonly property var filteredWallpapers: {
        const raw = ShellState.wallpapers || [];
        const favs = ShellState.favoriteWallpapers || [];
        const tokens = localQuery.trim().toLowerCase().split(/\s+/).filter(t => t.length > 0);
        return raw.filter(p => {
            if (onlyFavorites && favs.indexOf(p) < 0) return false;
            if (tokens.length === 0) return true;
            const hay = String(p).toLowerCase();
            for (let i = 0; i < tokens.length; i++) {
                if (!hay.includes(tokens[i])) return false;
            }
            return true;
        });
    }

    onFilteredWallpapersChanged: {
        if (localQuery.trim().length > 0 || onlyFavorites) {
            carousel.currentIndex = 0;
        } else {
            syncToCurrent();
        }
    }

    Component.onCompleted: {
        syncToCurrent();
        Qt.callLater(() => { entered = true; });
    }

    Connections {
        target: ShellState
        function onWallpapersChanged() {
            picker.syncToCurrent();
        }
    }

    function syncToCurrent() {
        const list = filteredWallpapers || [];
        const idx = list.indexOf(activeWallForTarget);
        if (idx >= 0 && carousel.count > idx) {
            carousel.currentIndex = idx;
        } else if (carousel.count > 0) {
            carousel.currentIndex = 0;
        }
    }

    onTargetOutputChanged: syncToCurrent()

    function applyPath(path) {
        if (!path) return;
        ShellState.applyWallpaper(path, targetOutput);
        ShellState.closeAll();
    }

    function applyCurrent() {
        const list = filteredWallpapers || [];
        if (list.length === 0) return;
        const idx = Math.max(0, Math.min(list.length - 1, carousel.currentIndex));
        applyPath(list[idx]);
    }

    function applyRandom() {
        const list = filteredWallpapers.length > 0 ? filteredWallpapers : (ShellState.wallpapers || []);
        if (list.length === 0) return;
        let idx = Math.floor(Math.random() * list.length);
        if (list.length > 1 && list[idx] === activeWallForTarget) {
            idx = (idx + 1) % list.length;
        }
        carousel.currentIndex = idx;
        ShellState.applyWallpaper(list[idx], targetOutput);
    }

    function searchWallhaven(queryStr, pageNum) {
        const p = Math.max(1, pageNum || 1);
        onlineQuery = queryStr;
        onlinePage = p;
        loadingOnline = true;
        onlineError = "";
        whSearchProc.running = false;
        whSearchProc.command = [Quickshell.env("HOME") + "/.local/bin/qs-wallhaven", "search", queryStr, String(p)];
        whSearchProc.running = true;
    }

    function downloadAndApply(item) {
        if (!item || !item.url || downloading) return;
        downloading = true;
        whDlProc.running = false;
        whDlProc.command = [Quickshell.env("HOME") + "/.local/bin/qs-wallhaven", "download", item.url, item.id];
        whDlProc.running = true;
    }

    function scanLiveWallpapers() {
        loadingLive = true;
        liveStatusHint = "";
        liveScanProc.running = false;
        liveScanProc.running = true;
    }

    function applyLiveItem(item) {
        if (!item || !item.source) return;
        if (!item.playable) {
            liveStatusHint = item.missingHint || "Install mpvpaper or linux-wallpaperengine";
            return;
        }
        ShellState.applyLiveWallpaper(item.source, item.kind || "", item.title || "", picker.targetOutput);
        ShellState.closeAll();
    }

    function searchWorkshop(queryStr, pageNum) {
        wsDiscoverQuery = queryStr !== undefined ? String(queryStr) : wsDiscoverQuery;
        wsDiscoverPage = Math.max(1, pageNum !== undefined ? Number(pageNum) : 1);
        wsDiscoverLoading = true;
        wsDiscoverError = "";
        wsSearchProc.running = false;
        wsSearchProc.command = [
            Quickshell.env("HOME") + "/.local/bin/qs-livewall",
            "search-workshop",
            "--query", wsDiscoverQuery,
            "--kind", wsDiscoverKind,
            "--sort", wsDiscoverSort,
            "--page", String(wsDiscoverPage)
        ];
        wsSearchProc.running = true;
    }

    function subscribeWorkshopItem(item) {
        if (!item || !item.id) return;
        if (item.installed) {
            // Already downloaded locally — jump straight to local Workshop list & apply if found
            const match = (picker.liveItems || []).find(it => it && String(it.source || "").includes("/" + item.id));
            if (match) {
                picker.applyLiveItem(match);
                return;
            }
            picker.liveFilter = "workshop";
            picker.scanLiveWallpapers();
            return;
        }
        picker.wsSubscribeBanner = String(item.title || item.id);
        Quickshell.execDetached([Quickshell.env("HOME") + "/.local/bin/qs-livewall", "subscribe", String(item.id)]);
    }

    Process {
        id: wsSearchProc
        stdout: StdioCollector {
            id: wsSearchCollector
            waitForEnd: true
            onStreamFinished: {
                picker.wsDiscoverLoading = false;
                try {
                    const obj = JSON.parse(String(wsSearchCollector.text || "{}").trim());
                    picker.wsDiscoverError = obj.error || "";
                    picker.wsDiscoverItems = Array.isArray(obj.items) ? obj.items : [];
                    if (wsDiscoverGrid) wsDiscoverGrid.contentY = 0;
                } catch (e) {
                    picker.wsDiscoverError = "Parse error";
                    picker.wsDiscoverItems = [];
                }
            }
        }
        onRunningChanged: {
            if (!running) picker.wsDiscoverLoading = false;
        }
    }

    Process {
        id: liveScanProc
        command: [Quickshell.env("HOME") + "/.local/bin/qs-livewall", "scan"]
        stdout: StdioCollector {
            id: liveScanCollector
            waitForEnd: true
            onStreamFinished: {
                picker.loadingLive = false;
                try {
                    const obj = JSON.parse(String(liveScanCollector.text || "{}").trim());
                    if (obj && obj.capabilities) picker.liveCaps = obj.capabilities;
                    picker.liveItems = Array.isArray(obj.items) ? obj.items : [];
                } catch (e) {
                    picker.liveItems = [];
                }
            }
        }
        onRunningChanged: {
            if (!running) picker.loadingLive = false;
        }
    }

    Process {
        id: whSearchProc
        stdout: StdioCollector {
            id: whSearchCollector
            waitForEnd: true
            onStreamFinished: {
                picker.loadingOnline = false;
                try {
                    const obj = JSON.parse(String(whSearchCollector.text || "").trim());
                    picker.onlineError = obj.error || "";
                    picker.onlineItems = obj.items || [];
                    if (onlineGrid) onlineGrid.contentY = 0;
                } catch (e) {
                    picker.onlineError = "Parse error";
                    picker.onlineItems = [];
                }
            }
        }
        onRunningChanged: {
            if (!running) picker.loadingOnline = false;
        }
    }

    Process {
        id: whDlProc
        stdout: StdioCollector {
            id: whDlCollector
            waitForEnd: true
            onStreamFinished: {
                picker.downloading = false;
                const savedPath = String(whDlCollector.text || "").trim();
                if (savedPath.length > 0) {
                    ShellState.applyWallpaper(savedPath, picker.targetOutput);
                    ShellState.refreshWallpapers();
                    ShellState.closeAll();
                }
            }
        }
        onRunningChanged: {
            if (!running) picker.downloading = false;
        }
    }

    FocusScope {
        id: rootFocus
        anchors.fill: parent
        focus: true

        Keys.onEscapePressed: {
            if (picker.activeTab === 0 && picker.localQuery.length > 0) {
                localSearchInput.text = "";
            } else if (picker.activeTab === 1 && whSearchInput.text.length > 0) {
                whSearchInput.text = "";
            } else if (picker.activeTab === 2 && liveSearchInput.text.length > 0) {
                liveSearchInput.text = "";
            } else if (picker.activeTab === 2 && picker.liveFilter === "discover" && picker.wsDiscoverQuery.length > 0) {
                picker.wsDiscoverQuery = "";
            } else {
                ShellState.closeAll();
            }
        }
        Keys.onLeftPressed: if (picker.activeTab === 0 && !picker.localGridMode && picker.filteredWallpapers.length > 1) carousel.decrementCurrentIndex()
        Keys.onRightPressed: if (picker.activeTab === 0 && !picker.localGridMode && picker.filteredWallpapers.length > 1) carousel.incrementCurrentIndex()
        Keys.onReturnPressed: if (picker.activeTab === 0) picker.applyCurrent()
        Keys.onEnterPressed: if (picker.activeTab === 0) picker.applyCurrent()
        Keys.onPressed: event => {
            if (localSearchInput.activeFocus || whSearchInput.activeFocus || liveSearchInput.activeFocus || extraDirsInput.activeFocus) return;
            if (picker.activeTab === 0) {
                if (event.text === "/") {
                    localSearchInput.forceActiveFocus();
                    event.accepted = true;
                    return;
                }
                const k = event.text.toLowerCase();
                if (k === "h" && !picker.localGridMode) { carousel.decrementCurrentIndex(); event.accepted = true; }
                else if (k === "l" && !picker.localGridMode) { carousel.incrementCurrentIndex(); event.accepted = true; }
                else if (k === "r") { picker.applyRandom(); event.accepted = true; }
                else if (k === "g") { picker.localGridMode = !picker.localGridMode; event.accepted = true; }
                else if (k === "f") { picker.onlyFavorites = !picker.onlyFavorites; event.accepted = true; }
                else if (event.text.length === 1 && event.text >= " " && !(event.modifiers & (Qt.ControlModifier | Qt.AltModifier | Qt.MetaModifier))) {
                    // Typing any letter immediately starts searching local wallpapers!
                    localSearchInput.forceActiveFocus();
                    localSearchInput.text += event.text;
                    localSearchInput.cursorPosition = localSearchInput.text.length;
                    event.accepted = true;
                }
            } else if (picker.activeTab === 1 && event.text === "/") {
                whSearchInput.forceActiveFocus();
                event.accepted = true;
            }
        }

        // Scroll through the 3D carousel with the mouse wheel (Local 3D Carousel only)
        WheelHandler {
            enabled: picker.activeTab === 0 && !picker.localGridMode && picker.filteredWallpapers.length > 1
            onWheel: event => {
                if (event.angleDelta.y > 0 || event.angleDelta.x > 0) {
                    carousel.decrementCurrentIndex();
                } else if (event.angleDelta.y < 0 || event.angleDelta.x < 0) {
                    carousel.incrementCurrentIndex();
                }
            }
        }

        Rectangle {
            anchors.centerIn: parent
            width: Math.min(1152, Math.max(580, parent.width - 28))
            height: Math.min(
                parent.height - 24,
                ((picker.activeTab === 0 && !picker.localGridMode) ? 402 : 542)
                + (picker.wallColorOpen && (picker.activeTab === 0 || picker.activeTab === 2) ? 86 : 0)
            )
            radius: Theme.rXl
            color: Theme.panelBg

            opacity: picker.entered ? 1.0 : 0.0
            scale: picker.entered ? 1.0 : 0.95

            Behavior on height { NumberAnimation { duration: ShellState.animMs(190); easing.type: Easing.OutExpo } }
            Behavior on opacity { NumberAnimation { duration: ShellState.animMs(130) } }
            Behavior on scale { NumberAnimation { duration: ShellState.animMs(190); easing.type: Easing.OutExpo } }

            ColumnLayout {
                anchors.fill: parent
                anchors.leftMargin: 22
                anchors.rightMargin: 22
                anchors.topMargin: 16
                anchors.bottomMargin: 14
                spacing: 10

                // TOP BAR: Title + Local/Online Switcher + Search Input + Actions + Close
                RowLayout {
                    Layout.fillWidth: true
                    spacing: 8

                    Rectangle {
                        implicitWidth: 32; implicitHeight: 32; radius: 10
                        color: Qt.rgba(Theme.primary.r, Theme.primary.g, Theme.primary.b, Theme.isDark ? 0.20 : 0.16)
                        border.width: 1
                        border.color: Qt.rgba(Theme.primary.r, Theme.primary.g, Theme.primary.b, 0.36)
                        Text { anchors.centerIn: parent; text: "󰸉"; font.family: Theme.fontIcon; font.pixelSize: 16; color: Theme.primary }
                    }

                    Text {
                        text: I18n.t("wallpapers")
                        font.family: Theme.fontUi
                        font.pixelSize: 15
                        font.weight: Font.Bold
                        color: Theme.fgSurface
                    }

                    // Gliding Local | Wallhaven | Live & Workshop Switcher
                    SegmentedControl {
                        Layout.fillWidth: false
                        implicitWidth: 322
                        compact: true
                        model: [
                            { id: 0, icon: "󰉋", label: I18n.t("wallTabLocal") },
                            { id: 1, icon: "󰖟", label: I18n.t("wallTabOnline") },
                            { id: 2, icon: "󰐊", label: I18n.t("wallTabLive") }
                        ]
                        currentValue: picker.activeTab
                        onSelected: tabId => {
                            picker.activeTab = tabId;
                            if (tabId === 0) {
                                rootFocus.forceActiveFocus();
                            } else if (tabId === 1 && picker.onlineItems.length === 0 && !picker.loadingOnline) {
                                picker.searchWallhaven("", 1);
                            } else if (tabId === 2 && !picker.loadingLive) {
                                picker.scanLiveWallpapers();
                            }
                        }
                    }

                    // LIVE LOCAL SEARCH BAR (Tab 0)
                    Rectangle {
                        visible: picker.activeTab === 0
                        Layout.fillWidth: true
                        Layout.minimumWidth: 175
                        Layout.maximumWidth: 320
                        implicitHeight: 34
                        radius: Theme.rSm
                        color: Theme.tonalMid
                        clip: true
                        border.width: localSearchInput.activeFocus ? 2 : 0
                        border.color: Theme.primary

                        MouseArea {
                            anchors.fill: parent
                            cursorShape: Qt.IBeamCursor
                            onClicked: localSearchInput.forceActiveFocus()
                        }

                        RowLayout {
                            anchors.fill: parent
                            anchors.leftMargin: 11; anchors.rightMargin: 8
                            spacing: 7

                            Text { text: "󰍉"; font.family: Theme.fontIcon; font.pixelSize: 14; color: localSearchInput.activeFocus ? Theme.primary : Theme.fgSurfaceVariant }

                            TextInput {
                                id: localSearchInput
                                Layout.fillWidth: true
                                Layout.fillHeight: true
                                verticalAlignment: TextInput.AlignVCenter
                                font.family: Theme.fontUi
                                font.pixelSize: 12
                                color: Theme.fgSurface
                                selectionColor: Theme.primaryContainer
                                selectedTextColor: Theme.fgPrimaryContainer
                                clip: true
                                onTextChanged: picker.localQuery = text

                                Keys.onLeftPressed: if (!picker.localGridMode && picker.filteredWallpapers.length > 1) carousel.decrementCurrentIndex()
                                Keys.onRightPressed: if (!picker.localGridMode && picker.filteredWallpapers.length > 1) carousel.incrementCurrentIndex()
                                Keys.onReturnPressed: picker.applyCurrent()
                                Keys.onEnterPressed: picker.applyCurrent()
                                Keys.onEscapePressed: {
                                    if (text.length > 0) text = "";
                                    else ShellState.closeAll();
                                }

                                Text {
                                    anchors.verticalCenter: parent.verticalCenter
                                    text: I18n.t("wallLocalSearchHint")
                                    font.family: Theme.fontUi
                                    font.pixelSize: 11
                                    color: Theme.fgSurfaceVariant
                                    opacity: 0.65
                                    visible: localSearchInput.text.length === 0
                                }
                            }

                            // Counter badge
                            Text {
                                visible: picker.filteredWallpapers.length > 0
                                text: picker.localGridMode
                                    ? String(picker.filteredWallpapers.length)
                                    : ((carousel.currentIndex + 1) + "/" + picker.filteredWallpapers.length)
                                font.family: Theme.fontMono
                                font.pixelSize: 10
                                font.bold: true
                                color: Theme.primary
                            }

                            // Clear search button
                            Item {
                                visible: localSearchInput.text.length > 0
                                implicitWidth: 18; implicitHeight: 18
                                Text { anchors.centerIn: parent; text: "󰅖"; font.family: Theme.fontIcon; font.pixelSize: 12; color: Theme.fgSurfaceVariant }
                                MouseArea {
                                    anchors.fill: parent
                                    cursorShape: Qt.PointingHandCursor
                                    onClicked: {
                                        localSearchInput.text = "";
                                        rootFocus.forceActiveFocus();
                                    }
                                }
                            }
                        }
                    }

                    // WALLHAVEN SEARCH BAR (Tab 1)
                    Rectangle {
                        visible: picker.activeTab === 1
                        Layout.fillWidth: true
                        Layout.minimumWidth: 180
                        Layout.maximumWidth: 380
                        implicitHeight: 34
                        radius: Theme.rSm
                        color: Theme.tonalMid
                        clip: true
                        border.width: whSearchInput.activeFocus ? 2 : 0
                        border.color: Theme.primary

                        MouseArea {
                            anchors.fill: parent
                            cursorShape: Qt.IBeamCursor
                            onClicked: whSearchInput.forceActiveFocus()
                        }

                        RowLayout {
                            anchors.fill: parent
                            anchors.leftMargin: 11; anchors.rightMargin: 6
                            spacing: 7

                            Text { text: "󰍉"; font.family: Theme.fontIcon; font.pixelSize: 14; color: whSearchInput.activeFocus ? Theme.primary : Theme.fgSurfaceVariant }

                            TextInput {
                                id: whSearchInput
                                Layout.fillWidth: true
                                Layout.fillHeight: true
                                verticalAlignment: TextInput.AlignVCenter
                                font.family: Theme.fontUi
                                font.pixelSize: 12
                                color: Theme.fgSurface
                                selectionColor: Theme.primaryContainer
                                selectedTextColor: Theme.fgPrimaryContainer
                                clip: true

                                Keys.onReturnPressed: {
                                    picker.activeTag = "";
                                    picker.searchWallhaven(text, 1);
                                }
                                Keys.onEnterPressed: {
                                    picker.activeTag = "";
                                    picker.searchWallhaven(text, 1);
                                }
                                Keys.onEscapePressed: {
                                    if (text.length > 0) text = "";
                                    else ShellState.closeAll();
                                }

                                Text {
                                    anchors.verticalCenter: parent.verticalCenter
                                    text: I18n.t("wallSearchHint")
                                    font.family: Theme.fontUi
                                    font.pixelSize: 11
                                    color: Theme.fgSurfaceVariant
                                    opacity: 0.65
                                    visible: whSearchInput.text.length === 0
                                }
                            }

                            Item {
                                visible: whSearchInput.text.length > 0
                                implicitWidth: 18; implicitHeight: 18
                                Text { anchors.centerIn: parent; text: "󰅖"; font.family: Theme.fontIcon; font.pixelSize: 12; color: Theme.fgSurfaceVariant }
                                MouseArea {
                                    anchors.fill: parent
                                    cursorShape: Qt.PointingHandCursor
                                    onClicked: {
                                        whSearchInput.text = "";
                                        picker.activeTag = "top";
                                        picker.searchWallhaven("", 1);
                                    }
                                }
                            }

                            Rectangle {
                                implicitWidth: 26; implicitHeight: 24; radius: 10
                                color: Theme.primary
                                Text { anchors.centerIn: parent; text: "󰁔"; font.family: Theme.fontIcon; font.pixelSize: 12; color: Theme.fgPrimary }
                                MouseArea {
                                    anchors.fill: parent
                                    cursorShape: Qt.PointingHandCursor
                                    onClicked: {
                                        picker.activeTag = "";
                                        picker.searchWallhaven(whSearchInput.text, 1);
                                    }
                                }
                            }
                        }
                    }

                    // LIVE & WORKSHOP SEARCH BAR (Tab 2)
                    Rectangle {
                        visible: picker.activeTab === 2
                        Layout.fillWidth: true
                        Layout.maximumWidth: 260
                        implicitHeight: 34
                        radius: Theme.rSm
                        color: Theme.tonalMid
                        border.width: liveSearchInput.activeFocus ? 2 : 0
                        border.color: Theme.primary

                        RowLayout {
                            anchors.fill: parent
                            anchors.leftMargin: 11; anchors.rightMargin: 8
                            spacing: 7

                            Text { text: "󰍉"; font.family: Theme.fontIcon; font.pixelSize: 14; color: liveSearchInput.activeFocus ? Theme.primary : Theme.fgSurfaceVariant }

                            TextInput {
                                id: liveSearchInput
                                Layout.fillWidth: true
                                Layout.fillHeight: true
                                verticalAlignment: TextInput.AlignVCenter
                                font.family: Theme.fontUi
                                font.pixelSize: 12
                                color: Theme.fgSurface
                                selectionColor: Theme.primaryContainer
                                selectedTextColor: Theme.fgPrimaryContainer
                                clip: true
                                onTextChanged: picker.liveQuery = text
                                Keys.onEscapePressed: {
                                    if (text.length > 0) text = "";
                                    else ShellState.closeAll();
                                }
                                Text {
                                    anchors.verticalCenter: parent.verticalCenter
                                    text: I18n.t("wallLiveSearchHint")
                                    font.family: Theme.fontUi; font.pixelSize: 11
                                    color: Theme.fgSurfaceVariant; opacity: 0.65
                                    visible: liveSearchInput.text.length === 0
                                }
                            }

                            Item {
                                visible: liveSearchInput.text.length > 0
                                implicitWidth: 18; implicitHeight: 18
                                Text { anchors.centerIn: parent; text: "󰅖"; font.family: Theme.fontIcon; font.pixelSize: 12; color: Theme.fgSurfaceVariant }
                                MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: liveSearchInput.text = "" }
                            }
                        }
                    }

                    Item { Layout.fillWidth: true }

                    // Favorites filter pill (Local tab)
                    GlassPill {
                        visible: picker.activeTab === 0
                        implicitWidth: favBtnRow.implicitWidth + 18
                        implicitHeight: 30
                        cornerRadius: 15
                        interactive: true
                        active: picker.onlyFavorites

                        RowLayout {
                            id: favBtnRow
                            anchors.centerIn: parent
                            spacing: 5
                            Text { text: picker.onlyFavorites ? "󰋑" : "󰋕"; font.family: Theme.fontIcon; font.pixelSize: 14; color: picker.onlyFavorites ? Theme.fgPrimaryContainer : Theme.primary }
                            Text {
                                visible: ShellState.favoriteWallpapers.length > 0
                                text: String(ShellState.favoriteWallpapers.length)
                                font.family: Theme.fontMono
                                font.pixelSize: 11
                                font.bold: true
                                color: picker.onlyFavorites ? Theme.fgPrimaryContainer : Theme.fgSurface
                            }
                        }
                        MouseArea {
                            anchors.fill: parent
                            cursorShape: Qt.PointingHandCursor
                            onClicked: picker.onlyFavorites = !picker.onlyFavorites
                        }
                    }

                    // Toggle 3D Carousel <-> Grid View (Local tab)
                    GlassPill {
                        visible: picker.activeTab === 0
                        implicitWidth: 30; implicitHeight: 30; cornerRadius: 15
                        interactive: true
                        active: picker.localGridMode
                        Text {
                            anchors.centerIn: parent
                            text: picker.localGridMode ? "󰠱" : "󰕰"
                            font.family: Theme.fontIcon
                            font.pixelSize: 14
                            color: picker.localGridMode ? Theme.fgPrimaryContainer : Theme.fgSurface
                        }
                        MouseArea {
                            anchors.fill: parent
                            cursorShape: Qt.PointingHandCursor
                            onClicked: picker.localGridMode = !picker.localGridMode
                        }
                    }

                    // Open ~/Pictures/Wallpapers folder (Local tab)
                    GlassPill {
                        visible: picker.activeTab === 0
                        implicitWidth: 30; implicitHeight: 30; cornerRadius: 15
                        interactive: true
                        Text { anchors.centerIn: parent; text: "󰉋"; font.family: Theme.fontIcon; font.pixelSize: 14; color: Theme.fgSurface }
                        MouseArea {
                            anchors.fill: parent
                            cursorShape: Qt.PointingHandCursor
                            onClicked: {
                                Quickshell.execDetached(["xdg-open", Quickshell.env("HOME") + "/Pictures/Wallpapers"]);
                                ShellState.closeAll();
                            }
                        }
                    }

                    // Quick 1-click awww/swww Transition Cycle pill (Local tab)
                    GlassPill {
                        visible: picker.activeTab === 0
                        implicitWidth: transRow.implicitWidth + 18
                        implicitHeight: 30
                        cornerRadius: 15
                        interactive: true

                        RowLayout {
                            id: transRow
                            anchors.centerIn: parent
                            spacing: 5
                            Text { text: "󰔄"; font.family: Theme.fontIcon; font.pixelSize: 13; color: Theme.primary }
                            Text {
                                text: {
                                    const t = ShellState.wallpaperTransition || "grow";
                                    if (t === "grow") return I18n.t("wallTransGrow");
                                    if (t === "wave") return I18n.t("wallTransWave");
                                    if (t === "wipe") return I18n.t("wallTransWipe");
                                    if (t === "outer") return I18n.t("wallTransOuter");
                                    if (t === "fade") return I18n.t("wallTransFade");
                                    if (t === "random") return I18n.t("wallTransRandom");
                                    return I18n.t("wallTransNone");
                                }
                                font.family: Theme.fontUi
                                font.pixelSize: 11
                                color: Theme.fgSurface
                            }
                        }

                        MouseArea {
                            anchors.fill: parent
                            cursorShape: Qt.PointingHandCursor
                            onClicked: ShellState.cycleWallpaperTransition()
                        }
                    }

                    // Random wallpaper button [R] (Local tab)
                    GlassPill {
                        visible: picker.activeTab === 0
                        implicitWidth: randRow.implicitWidth + 20
                        implicitHeight: 30
                        cornerRadius: 15
                        interactive: true

                        RowLayout {
                            id: randRow
                            anchors.centerIn: parent
                            spacing: 5
                            Text { text: "󰑐"; font.family: Theme.fontIcon; font.pixelSize: 14; color: Theme.tertiary }
                            Text { text: I18n.t("randomBtn"); font.family: Theme.fontUi; font.pixelSize: 11; color: Theme.fgSurface }
                        }

                        MouseArea {
                            anchors.fill: parent
                            cursorShape: Qt.PointingHandCursor
                            onClicked: picker.applyRandom()
                        }
                    }

                    // Wallhaven Page Navigator (Online tab)
                    RowLayout {
                        visible: picker.activeTab === 1
                        spacing: 5

                        GlassPill {
                            implicitWidth: 28; implicitHeight: 28; cornerRadius: 14
                            interactive: picker.onlinePage > 1 && !picker.loadingOnline
                            opacity: picker.onlinePage > 1 ? 1.0 : 0.40
                            Text { anchors.centerIn: parent; text: "󰅁"; font.family: Theme.fontIcon; font.pixelSize: 14; color: Theme.fgSurface }
                            MouseArea {
                                anchors.fill: parent
                                enabled: picker.onlinePage > 1 && !picker.loadingOnline
                                cursorShape: Qt.PointingHandCursor
                                onClicked: picker.searchWallhaven(picker.onlineQuery, picker.onlinePage - 1)
                            }
                        }

                        Text {
                            text: I18n.t("wallPage") + " " + picker.onlinePage
                            font.family: Theme.fontMono
                            font.pixelSize: 11
                            font.bold: true
                            color: Theme.fgSurfaceVariant
                        }

                        GlassPill {
                            implicitWidth: 28; implicitHeight: 28; cornerRadius: 14
                            interactive: picker.onlineItems.length >= 20 && !picker.loadingOnline
                            opacity: picker.onlineItems.length >= 20 ? 1.0 : 0.40
                            Text { anchors.centerIn: parent; text: "󰅂"; font.family: Theme.fontIcon; font.pixelSize: 14; color: Theme.fgSurface }
                            MouseArea {
                                anchors.fill: parent
                                enabled: picker.onlineItems.length >= 20 && !picker.loadingOnline
                                cursorShape: Qt.PointingHandCursor
                                onClicked: picker.searchWallhaven(picker.onlineQuery, picker.onlinePage + 1)
                            }
                        }
                    }

                    // Wallpaper-Only Color Grading Toggle Pill (Saturation / Hue / Brightness)
                    GlassPill {
                        visible: picker.activeTab === 0 || picker.activeTab === 2
                        implicitWidth: wcBtnRow.implicitWidth + 18
                        implicitHeight: 30
                        cornerRadius: 15
                        interactive: true
                        active: picker.wallColorOpen || ShellState.hasWallColorGrading

                        RowLayout {
                            id: wcBtnRow
                            anchors.centerIn: parent
                            spacing: 5
                            Text {
                                text: "󰏘"
                                font.family: Theme.fontIcon
                                font.pixelSize: 13
                                color: (picker.wallColorOpen || ShellState.hasWallColorGrading) ? Theme.fgPrimaryContainer : Theme.primary
                            }
                            Text {
                                text: I18n.t("wallColorTuneBtn")
                                font.family: Theme.fontUi
                                font.pixelSize: 11
                                font.weight: Font.Medium
                                color: (picker.wallColorOpen || ShellState.hasWallColorGrading) ? Theme.fgPrimaryContainer : Theme.fgSurface
                            }
                            Rectangle {
                                visible: ShellState.hasWallColorGrading
                                width: 6; height: 6; radius: 3
                                color: picker.wallColorOpen ? Theme.fgPrimaryContainer : Theme.tertiary
                            }
                        }

                        MouseArea {
                            anchors.fill: parent
                            cursorShape: Qt.PointingHandCursor
                            onClicked: picker.wallColorOpen = !picker.wallColorOpen
                        }
                    }

                    // Close button
                    GlassPill {
                        implicitWidth: 30
                        implicitHeight: 30
                        cornerRadius: 15
                        interactive: true

                        Text {
                            anchors.centerIn: parent
                            text: "󰅖"
                            font.family: Theme.fontIcon
                            font.pixelSize: 14
                            color: Theme.fgSurface
                        }

                        MouseArea {
                            anchors.fill: parent
                            cursorShape: Qt.PointingHandCursor
                            onClicked: ShellState.closeAll()
                        }
                    }
                }

                // PER-MONITOR TARGET & ACTIVE FILENAME BAR (zero overlap in top header!)
                RowLayout {
                    readonly property bool showMonitorBar: Quickshell.screens.length > 1
                    readonly property bool showFilename: picker.activeTab === 0 && !picker.localGridMode && picker.filteredWallpapers.length > 0
                    visible: showMonitorBar || showFilename
                    Layout.fillWidth: true
                    spacing: 10

                    Text {
                        visible: parent.showMonitorBar
                        text: I18n.t("wallTargetMonitor")
                        font.family: Theme.fontUi
                        font.pixelSize: 11
                        font.weight: Font.DemiBold
                        color: Theme.fgSurfaceVariant
                    }

                    SegmentedControl {
                        visible: parent.showMonitorBar
                        Layout.fillWidth: false
                        implicitWidth: Math.min(460, picker.monitorTargetModel.length * 124)
                        compact: true
                        model: picker.monitorTargetModel
                        currentValue: picker.targetOutput
                        onSelected: monId => { picker.targetOutput = monId; }
                    }

                    Item { Layout.fillWidth: true }

                    // Active wallpaper filename pill (cleanly docked right with zero collision)
                    Rectangle {
                        visible: parent.showFilename
                        implicitWidth: Math.min(340, nameLbl.implicitWidth + 38)
                        implicitHeight: 28
                        radius: Theme.rSm
                        color: Theme.tonalLow
                        clip: true

                        RowLayout {
                            anchors.fill: parent
                            anchors.leftMargin: 10
                            anchors.rightMargin: 10
                            spacing: 6

                            Text {
                                text: "󰸉"
                                font.family: Theme.fontIcon
                                font.pixelSize: 12
                                color: Theme.primary
                            }

                            Text {
                                id: nameLbl
                                Layout.fillWidth: true
                                readonly property string curPath: (picker.filteredWallpapers && picker.filteredWallpapers[carousel.currentIndex]) ? picker.filteredWallpapers[carousel.currentIndex] : ""
                                text: curPath.split("/").pop()
                                font.family: Theme.fontUi
                                font.pixelSize: 11
                                color: Theme.fgSurface
                                elide: Text.ElideMiddle
                            }
                        }
                    }
                }

                // COLLAPSIBLE WALLPAPER-ONLY COLOR GRADING BAR (Saturation / Hue / Brightness)
                Rectangle {
                    visible: picker.wallColorOpen && (picker.activeTab === 0 || picker.activeTab === 2)
                    Layout.fillWidth: true
                    implicitHeight: wcBarCol.implicitHeight + 18
                    radius: Theme.rLg
                    color: Theme.tonalMid
                    border.width: 1
                    border.color: Qt.rgba(Theme.primary.r, Theme.primary.g, Theme.primary.b, 0.24)

                    ColumnLayout {
                        id: wcBarCol
                        anchors.left: parent.left
                        anchors.right: parent.right
                        anchors.top: parent.top
                        anchors.margins: 9
                        spacing: 7

                        RowLayout {
                            Layout.fillWidth: true
                            spacing: 12

                            // 1. Saturation (-100 .. +100)
                            SettingSlider {
                                Layout.fillWidth: true
                                icon: "󰏘"
                                label: I18n.t("wallColorSat")
                                from: -100; to: 100; step: 5; suffix: ""
                                value: ShellState.liveWallSat
                                onChangedValue: v => ShellState.setWallpaperColor(v, ShellState.liveWallHue, ShellState.liveWallBright)
                            }

                            // 2. Hue (-100 .. +100)
                            SettingSlider {
                                Layout.fillWidth: true
                                icon: "󰔉"
                                label: I18n.t("wallColorHue")
                                from: -100; to: 100; step: 5; suffix: ""
                                value: ShellState.liveWallHue
                                onChangedValue: v => ShellState.setWallpaperColor(ShellState.liveWallSat, v, ShellState.liveWallBright)
                            }

                            // 3. Brightness (-100 .. +100)
                            SettingSlider {
                                Layout.fillWidth: true
                                icon: "󰃠"
                                label: I18n.t("wallColorBright")
                                from: -100; to: 100; step: 5; suffix: ""
                                value: ShellState.liveWallBright
                                onChangedValue: v => ShellState.setWallpaperColor(ShellState.liveWallSat, ShellState.liveWallHue, v)
                            }

                            // Reset Button
                            Rectangle {
                                implicitWidth: wcRstLbl.implicitWidth + 18
                                implicitHeight: 30
                                radius: 15
                                opacity: ShellState.hasWallColorGrading ? 1.0 : 0.45
                                color: wcRstM.containsMouse && ShellState.hasWallColorGrading ? Theme.primaryContainer : Theme.tonalHigh
                                Text {
                                    id: wcRstLbl
                                    anchors.centerIn: parent
                                    text: "󰑐 " + I18n.t("wallColorReset")
                                    font.family: Theme.fontUi
                                    font.pixelSize: 10
                                    font.weight: Font.Bold
                                    color: wcRstM.containsMouse && ShellState.hasWallColorGrading ? Theme.fgPrimaryContainer : Theme.fgSurface
                                }
                                MouseArea {
                                    id: wcRstM
                                    anchors.fill: parent
                                    hoverEnabled: true
                                    enabled: ShellState.hasWallColorGrading
                                    cursorShape: Qt.PointingHandCursor
                                    onClicked: ShellState.resetWallpaperColor()
                                }
                            }
                        }

                        Text {
                            text: I18n.t("wallColorHint")
                            font.family: Theme.fontMono
                            font.pixelSize: 9
                            color: Theme.fgSurfaceVariant
                            opacity: 0.78
                        }
                    }
                }

                // ======================================================
                // TAB 0A: LOCAL 3D CAROUSEL (PathView)
                // ======================================================
                Item {
                    visible: picker.activeTab === 0 && !picker.localGridMode
                    Layout.fillWidth: true
                    Layout.fillHeight: true

                    PathView {
                        id: carousel
                        anchors.fill: parent
                        visible: picker.filteredWallpapers.length > 0
                        clip: true

                        model: (picker.activeTab === 0 && !picker.localGridMode) ? picker.filteredWallpapers : []
                        pathItemCount: Math.min(7, Math.max(1, picker.filteredWallpapers.length))
                        preferredHighlightBegin: 0.5
                        preferredHighlightEnd: 0.5
                        highlightRangeMode: PathView.StrictlyEnforceRange
                        highlightMoveDuration: 280
                        dragMargin: 120

                        path: Path {
                            startX: 40
                            startY: carousel.height * 0.54
                            PathAttribute { name: "cardScale"; value: 0.64 }
                            PathAttribute { name: "cardZ"; value: 1 }
                            PathAttribute { name: "cardOpacity"; value: 0.42 }
                            PathAttribute { name: "cardTilt"; value: 30 }

                            PathQuad {
                                x: carousel.width * 0.5
                                y: carousel.height * 0.47
                                controlX: carousel.width * 0.25
                                controlY: carousel.height * 0.44
                            }
                            PathAttribute { name: "cardScale"; value: 1.08 }
                            PathAttribute { name: "cardZ"; value: 30 }
                            PathAttribute { name: "cardOpacity"; value: 1.0 }
                            PathAttribute { name: "cardTilt"; value: 0 }

                            PathQuad {
                                x: carousel.width - 40
                                y: carousel.height * 0.54
                                controlX: carousel.width * 0.75
                                controlY: carousel.height * 0.44
                            }
                            PathAttribute { name: "cardScale"; value: 0.64 }
                            PathAttribute { name: "cardZ"; value: 1 }
                            PathAttribute { name: "cardOpacity"; value: 0.42 }
                            PathAttribute { name: "cardTilt"; value: -30 }
                        }

                        delegate: Item {
                            id: cardWrap
                            required property string modelData
                            required property int index

                            readonly property bool isCurrent: PathView.isCurrentItem
                            readonly property bool isApplied: picker.activeWallForTarget === modelData
                            readonly property bool isFav: ShellState.favoriteWallpapers.indexOf(modelData) >= 0
                            readonly property real cScale: PathView.cardScale !== undefined ? PathView.cardScale : 1.0
                            readonly property real cOpacity: PathView.cardOpacity !== undefined ? PathView.cardOpacity : 1.0
                            readonly property real cTilt: PathView.cardTilt !== undefined ? PathView.cardTilt : 0.0

                            width: 340
                            height: 204
                            z: PathView.cardZ !== undefined ? PathView.cardZ : 1
                            scale: cScale
                            opacity: cOpacity

                            transform: [
                                Matrix4x4 {
                                    matrix: Qt.matrix4x4(
                                        1, -0.06, 0, 0,
                                        0,  1,    0, 0,
                                        0,  0,    1, 0,
                                        0,  0,    0, 1
                                    )
                                },
                                Rotation {
                                    origin.x: cardWrap.width / 2
                                    origin.y: cardWrap.height / 2
                                    axis { x: 0; y: 1; z: 0 }
                                    angle: cardWrap.cTilt
                                }
                            ]

                            Rectangle {
                                anchors.fill: parent
                                radius: 22
                                color: Qt.rgba(Theme.surfaceContainer.r, Theme.surfaceContainer.g, Theme.surfaceContainer.b, 0.45)
                                border.width: cardWrap.isCurrent ? 2 : 1
                                border.color: cardWrap.isCurrent
                                    ? Theme.primary
                                    : Qt.rgba(1, 1, 1, Theme.isDark ? 0.20 : 0.50)

                                Behavior on border.color { ColorAnimation { duration: 180 } }

                                RoundedImage {
                                    anchors.fill: parent
                                    anchors.margins: cardWrap.isCurrent ? 3 : 2
                                    radius: 19
                                    source: "file://" + encodeURI(cardWrap.modelData)
                                    sourceWidth: 360
                                    sourceHeight: 216
                                    cacheImage: false
                                }

                                // Active badge
                                Rectangle {
                                    visible: cardWrap.isApplied
                                    anchors.top: parent.top
                                    anchors.right: parent.right
                                    anchors.margins: 12
                                    implicitWidth: activeLbl.implicitWidth + 16
                                    implicitHeight: 22
                                    radius: 11
                                    color: Qt.rgba(Theme.primary.r, Theme.primary.g, Theme.primary.b, 0.92)

                                    Text {
                                        id: activeLbl
                                        anchors.centerIn: parent
                                        text: I18n.t("activeBadge")
                                        font.family: Theme.fontUi
                                        font.pixelSize: 10
                                        font.bold: true
                                        color: Theme.fgPrimary
                                    }
                                }

                                MouseArea {
                                    anchors.fill: parent
                                    cursorShape: Qt.PointingHandCursor
                                    onClicked: {
                                        if (cardWrap.isCurrent) {
                                            picker.applyCurrent();
                                        } else {
                                            carousel.currentIndex = cardWrap.index;
                                        }
                                    }
                                }

                                // Favorite heart button (top-left of card)
                                Rectangle {
                                    visible: cardWrap.isCurrent || cardWrap.isFav
                                    anchors.top: parent.top
                                    anchors.left: parent.left
                                    anchors.margins: 10
                                    width: 28; height: 28; radius: 14
                                    color: Qt.rgba(Theme.surface.r, Theme.surface.g, Theme.surface.b, 0.72)
                                    border.width: 1
                                    border.color: cardWrap.isFav ? Theme.primary : Qt.rgba(1, 1, 1, 0.25)

                                    Text {
                                        anchors.centerIn: parent
                                        text: cardWrap.isFav ? "󰋑" : "󰋕"
                                        font.family: Theme.fontIcon
                                        font.pixelSize: 14
                                        color: cardWrap.isFav ? Theme.primary : Theme.fgSurface
                                    }

                                    MouseArea {
                                        anchors.fill: parent
                                        cursorShape: Qt.PointingHandCursor
                                        onClicked: ShellState.toggleFavoriteWallpaper(cardWrap.modelData)
                                    }
                                }
                            }
                        }
                    }

                    // Empty search state
                    ColumnLayout {
                        visible: picker.filteredWallpapers.length === 0
                        anchors.centerIn: parent
                        spacing: 8
                        Text { Layout.alignment: Qt.AlignHCenter; text: "󰸉"; font.family: Theme.fontIcon; font.pixelSize: 34; color: Theme.fgSurfaceVariant; opacity: 0.55 }
                        Text { Layout.alignment: Qt.AlignHCenter; text: I18n.t("wallNoMatches"); font.family: Theme.fontUi; font.pixelSize: 13; color: Theme.fgSurfaceVariant }
                    }
                }

                // ======================================================
                // TAB 0B: LOCAL 4-COLUMN GRID VIEW
                // ======================================================
                Item {
                    visible: picker.activeTab === 0 && picker.localGridMode
                    Layout.fillWidth: true
                    Layout.fillHeight: true

                    GridView {
                        id: localGrid
                        anchors.fill: parent
                        visible: picker.filteredWallpapers.length > 0
                        cellWidth: Math.floor(width / 4)
                        cellHeight: 174
                        clip: true
                        boundsBehavior: Flickable.StopAtBounds
                        model: (picker.activeTab === 0 && picker.localGridMode) ? picker.filteredWallpapers : []

                        delegate: Item {
                            id: lCell
                            required property string modelData
                            readonly property bool isApplied: picker.activeWallForTarget === modelData
                            readonly property bool isFav: ShellState.favoriteWallpapers.indexOf(modelData) >= 0
                            width: localGrid.cellWidth
                            height: localGrid.cellHeight

                            Rectangle {
                                anchors.fill: parent
                                anchors.margins: 6
                                radius: 18
                                color: Qt.rgba(Theme.surfaceContainerHigh.r, Theme.surfaceContainerHigh.g, Theme.surfaceContainerHigh.b, 0.35)
                                border.width: (lCell.isApplied || lMouse.containsMouse) ? 2 : 1
                                border.color: (lCell.isApplied || lMouse.containsMouse) ? Theme.primary : Qt.rgba(1, 1, 1, Theme.isDark ? 0.16 : 0.42)
                                scale: lMouse.containsMouse ? 1.03 : 1.0
                                Behavior on scale { NumberAnimation { duration: 150; easing.type: Easing.OutCubic } }

                                RoundedImage {
                                    anchors.fill: parent
                                    anchors.margins: 2
                                    radius: 16
                                    source: "file://" + encodeURI(lCell.modelData)
                                    sourceWidth: 300
                                    sourceHeight: 185
                                    cacheImage: false
                                }

                                // Filename pill at bottom-left
                                Rectangle {
                                    anchors.bottom: parent.bottom
                                    anchors.left: parent.left
                                    anchors.right: parent.right
                                    anchors.margins: 7
                                    height: 22
                                    radius: 11
                                    color: Qt.rgba(Theme.surface.r, Theme.surface.g, Theme.surface.b, 0.74)

                                    Text {
                                        anchors.fill: parent
                                        anchors.leftMargin: 9; anchors.rightMargin: 9
                                        verticalAlignment: Text.AlignVCenter
                                        text: lCell.modelData.split("/").pop()
                                        font.family: Theme.fontUi
                                        font.pixelSize: 10
                                        color: Theme.fgSurface
                                        elide: Text.ElideMiddle
                                    }
                                }

                                // Active badge
                                Rectangle {
                                    visible: lCell.isApplied
                                    anchors.top: parent.top
                                    anchors.right: parent.right
                                    anchors.margins: 8
                                    implicitWidth: gActLbl.implicitWidth + 12
                                    implicitHeight: 20
                                    radius: 10
                                    color: Qt.rgba(Theme.primary.r, Theme.primary.g, Theme.primary.b, 0.92)
                                    Text { id: gActLbl; anchors.centerIn: parent; text: I18n.t("activeBadge"); font.family: Theme.fontUi; font.pixelSize: 9; font.bold: true; color: Theme.fgPrimary }
                                }

                                MouseArea {
                                    id: lMouse
                                    anchors.fill: parent
                                    hoverEnabled: true
                                    cursorShape: Qt.PointingHandCursor
                                    onClicked: picker.applyPath(lCell.modelData)
                                }

                                // Favorite heart button
                                Rectangle {
                                    visible: lMouse.containsMouse || lCell.isFav
                                    anchors.top: parent.top
                                    anchors.left: parent.left
                                    anchors.margins: 8
                                    width: 24; height: 24; radius: 12
                                    color: Qt.rgba(Theme.surface.r, Theme.surface.g, Theme.surface.b, 0.76)
                                    Text { anchors.centerIn: parent; text: lCell.isFav ? "󰋑" : "󰋕"; font.family: Theme.fontIcon; font.pixelSize: 12; color: lCell.isFav ? Theme.primary : Theme.fgSurface }
                                    MouseArea {
                                        anchors.fill: parent
                                        cursorShape: Qt.PointingHandCursor
                                        onClicked: ShellState.toggleFavoriteWallpaper(lCell.modelData)
                                    }
                                }
                            }
                        }
                    }

                    ColumnLayout {
                        visible: picker.filteredWallpapers.length === 0
                        anchors.centerIn: parent
                        spacing: 8
                        Text { Layout.alignment: Qt.AlignHCenter; text: "󰸉"; font.family: Theme.fontIcon; font.pixelSize: 34; color: Theme.fgSurfaceVariant; opacity: 0.55 }
                        Text { Layout.alignment: Qt.AlignHCenter; text: I18n.t("wallNoMatches"); font.family: Theme.fontUi; font.pixelSize: 13; color: Theme.fgSurfaceVariant }
                    }
                }

                // ======================================================
                // TAB 1: WALLHAVEN ONLINE BROWSER
                // ======================================================
                ColumnLayout {
                    visible: picker.activeTab === 1
                    Layout.fillWidth: true
                    Layout.fillHeight: true
                    spacing: 10

                    // Quick tag filter pills
                    RowLayout {
                        Layout.fillWidth: true
                        spacing: 6

                        Repeater {
                            model: picker.tagPresets

                            GlassPill {
                                required property var modelData
                                Layout.fillWidth: true
                                implicitHeight: 28
                                cornerRadius: 14
                                interactive: true
                                active: picker.activeTag === modelData.id

                                Text {
                                    anchors.centerIn: parent
                                    text: parent.modelData.lbl
                                    font.family: Theme.fontUi
                                    font.pixelSize: 11
                                    font.weight: parent.active ? Font.DemiBold : Font.Normal
                                    color: parent.active ? Theme.fgPrimaryContainer : Theme.fgSurface
                                }
                                MouseArea {
                                    anchors.fill: parent
                                    cursorShape: Qt.PointingHandCursor
                                    onClicked: {
                                        picker.activeTag = parent.modelData.id;
                                        whSearchInput.text = parent.modelData.q;
                                        picker.searchWallhaven(parent.modelData.q, 1);
                                    }
                                }
                            }
                        }
                    }

                    // 4-column scrollable thumbnail grid
                    Item {
                        Layout.fillWidth: true
                        Layout.fillHeight: true

                        GridView {
                            id: onlineGrid
                            anchors.fill: parent
                            cellWidth: Math.floor(width / 4)
                            cellHeight: 174
                            clip: true
                            boundsBehavior: Flickable.StopAtBounds
                            model: picker.onlineItems

                            delegate: Item {
                                id: whCell
                                required property var modelData
                                width: onlineGrid.cellWidth
                                height: onlineGrid.cellHeight

                                Rectangle {
                                    anchors.fill: parent
                                    anchors.margins: 6
                                    radius: 18
                                    color: Qt.rgba(Theme.surfaceContainerHigh.r, Theme.surfaceContainerHigh.g, Theme.surfaceContainerHigh.b, 0.35)
                                    border.width: whMouse.containsMouse ? 2 : 1
                                    border.color: whMouse.containsMouse ? Theme.primary : Qt.rgba(1, 1, 1, Theme.isDark ? 0.16 : 0.42)
                                    scale: whMouse.containsMouse ? 1.03 : 1.0
                                    Behavior on scale { NumberAnimation { duration: 150; easing.type: Easing.OutCubic } }

                                    RoundedImage {
                                        anchors.fill: parent
                                        anchors.margins: 2
                                        radius: 16
                                        source: whCell.modelData.thumb
                                        sourceWidth: 300
                                        sourceHeight: 185
                                        cacheImage: false
                                    }

                                    // Resolution badge
                                    Rectangle {
                                        anchors.bottom: parent.bottom
                                        anchors.right: parent.right
                                        anchors.margins: 8
                                        implicitWidth: resLbl.implicitWidth + 12
                                        implicitHeight: 20
                                        radius: 10
                                        color: Qt.rgba(Theme.surface.r, Theme.surface.g, Theme.surface.b, 0.78)
                                        Text {
                                            id: resLbl
                                            anchors.centerIn: parent
                                            text: whCell.modelData.res
                                            font.family: Theme.fontMono
                                            font.pixelSize: 9
                                            font.bold: true
                                            color: Theme.fgSurface
                                        }
                                    }

                                    MouseArea {
                                        id: whMouse
                                        anchors.fill: parent
                                        hoverEnabled: true
                                        cursorShape: Qt.PointingHandCursor
                                        onClicked: picker.downloadAndApply(whCell.modelData)
                                    }
                                }
                            }
                        }

                        // Loading / Downloading / Error overlay
                        Rectangle {
                            visible: picker.loadingOnline || picker.downloading || (picker.onlineItems.length === 0 && picker.onlineError.length > 0)
                            anchors.centerIn: parent
                            implicitWidth: statusLbl.implicitWidth + 44
                            implicitHeight: 46
                            radius: 23
                            color: Qt.rgba(Theme.surfaceContainer.r, Theme.surfaceContainer.g, Theme.surfaceContainer.b, 0.88)
                            border.width: 1
                            border.color: Theme.primary

                            Text {
                                id: statusLbl
                                anchors.centerIn: parent
                                text: picker.downloading
                                    ? ("󰇚  " + I18n.t("wallDownloading"))
                                    : (picker.loadingOnline ? ("󰑐  " + I18n.t("wallLoading")) : picker.onlineError)
                                font.family: Theme.fontUi
                                font.pixelSize: 13
                                font.weight: Font.Medium
                                color: Theme.fgSurface
                            }
                        }
                    }
                }

                // ======================================================
                // TAB 2: LIVE WALLPAPERS & STEAM WALLPAPER ENGINE WORKSHOP
                // ======================================================
                ColumnLayout {
                    visible: picker.activeTab === 2
                    Layout.fillWidth: true
                    Layout.fillHeight: true
                    spacing: 8

                    // Controls strip: Filter | Power Guard Auto-Pause | Mute | FPS | Stop | Rescan
                    RowLayout {
                        Layout.fillWidth: true
                        spacing: 6

                        Repeater {
                            model: [
                                { id: "all",      label: I18n.t("wallLiveAll") },
                                { id: "local",    label: I18n.t("wallLiveLocal") },
                                { id: "workshop", label: "Steam Workshop" },
                                { id: "discover", label: "󰓓 " + I18n.t("wallLiveDiscover") }
                            ]

                            GlassPill {
                                id: lfChip
                                required property var modelData
                                implicitWidth: lfLbl.implicitWidth + 18
                                implicitHeight: 28
                                cornerRadius: 14
                                interactive: true
                                active: picker.liveFilter === modelData.id

                                Text {
                                    id: lfLbl
                                    anchors.centerIn: parent
                                    text: lfChip.modelData.label
                                    font.family: Theme.fontUi
                                    font.pixelSize: 11
                                    font.weight: picker.liveFilter === lfChip.modelData.id ? Font.Bold : Font.Medium
                                    color: picker.liveFilter === lfChip.modelData.id ? Theme.fgPrimaryContainer : Theme.fgSurface
                                }
                                MouseArea {
                                    anchors.fill: parent
                                    cursorShape: Qt.PointingHandCursor
                                    onClicked: {
                                        picker.liveFilter = lfChip.modelData.id;
                                        if (lfChip.modelData.id === "discover" && picker.wsDiscoverItems.length === 0 && !picker.wsDiscoverLoading) {
                                            picker.searchWorkshop(picker.wsDiscoverQuery, 1);
                                        }
                                    }
                                }
                            }
                        }

                        Item { Layout.fillWidth: true }

                        // Auto-Pause Power Guard toggle
                        GlassPill {
                            implicitWidth: apRow.implicitWidth + 16
                            implicitHeight: 28
                            cornerRadius: 14
                            interactive: true
                            active: ShellState.liveWallAutoPause

                            RowLayout {
                                id: apRow
                                anchors.centerIn: parent
                                spacing: 5
                                Text { text: "󰏤"; font.family: Theme.fontIcon; font.pixelSize: 12; color: ShellState.liveWallAutoPause ? Theme.fgPrimaryContainer : Theme.primary }
                                Text { text: I18n.t("wallLiveAutoPause"); font.family: Theme.fontUi; font.pixelSize: 10; font.weight: Font.Medium; color: ShellState.liveWallAutoPause ? Theme.fgPrimaryContainer : Theme.fgSurface }
                            }
                            MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: ShellState.setSetting("liveWallAutoPause", !ShellState.liveWallAutoPause) }
                        }

                        // Mute / Audio toggle
                        GlassPill {
                            implicitWidth: mtRow.implicitWidth + 14
                            implicitHeight: 28
                            cornerRadius: 14
                            interactive: true
                            active: !ShellState.liveWallMuted

                            RowLayout {
                                id: mtRow
                                anchors.centerIn: parent
                                spacing: 4
                                Text { text: ShellState.liveWallMuted ? "󰝟" : "󰕾"; font.family: Theme.fontIcon; font.pixelSize: 12; color: !ShellState.liveWallMuted ? Theme.fgPrimaryContainer : Theme.fgSurfaceVariant }
                                Text { text: ShellState.liveWallMuted ? I18n.t("wallLiveMuted") : I18n.t("wallLiveAudio"); font.family: Theme.fontMono; font.pixelSize: 10; color: !ShellState.liveWallMuted ? Theme.fgPrimaryContainer : Theme.fgSurface }
                            }
                            MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: ShellState.setSetting("liveWallMuted", !ShellState.liveWallMuted) }
                        }

                        // FPS cap toggle (30 / 60 FPS)
                        GlassPill {
                            implicitWidth: fpsLbl.implicitWidth + 16
                            implicitHeight: 28
                            cornerRadius: 14
                            interactive: true
                            Text { id: fpsLbl; anchors.centerIn: parent; text: (ShellState.liveWallFps <= 30 ? "30" : "60") + " FPS"; font.family: Theme.fontMono; font.pixelSize: 10; font.bold: true; color: Theme.primary }
                            MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: ShellState.setSetting("liveWallFps", ShellState.liveWallFps <= 30 ? 60 : 30) }
                        }

                        // Stop active Live Wallpaper
                        Rectangle {
                            visible: ShellState.liveWallEnabled
                            implicitWidth: stpRow.implicitWidth + 16
                            implicitHeight: 28
                            radius: 14
                            color: stpM.containsMouse ? Theme.errorColor : Qt.rgba(Theme.errorColor.r, Theme.errorColor.g, Theme.errorColor.b, 0.22)
                            RowLayout {
                                id: stpRow
                                anchors.centerIn: parent
                                spacing: 4
                                Text { text: "󰓛"; font.family: Theme.fontIcon; font.pixelSize: 12; color: stpM.containsMouse ? Theme.contrastInk(Theme.errorColor) : Theme.errorColor }
                                Text { text: I18n.t("wallLiveStop"); font.family: Theme.fontUi; font.pixelSize: 10; font.bold: true; color: stpM.containsMouse ? Theme.contrastInk(Theme.errorColor) : Theme.errorColor }
                            }
                            MouseArea { id: stpM; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: ShellState.stopLiveWallpaper() }
                        }

                        // Laptop Battery Auto-Pause chip (visible on battery-equipped laptops)
                        GlassPill {
                            visible: PowerService.isLaptopMode && PowerService.hasBattery
                            implicitWidth: batPauRow.implicitWidth + 14
                            implicitHeight: 28
                            cornerRadius: 14
                            interactive: true
                            active: ShellState.liveWallPauseOnBattery
                            RowLayout {
                                id: batPauRow
                                anchors.centerIn: parent
                                spacing: 4
                                Text { text: "󰁹"; font.family: Theme.fontIcon; font.pixelSize: 12; color: ShellState.liveWallPauseOnBattery ? Theme.fgPrimaryContainer : Theme.fgSurfaceVariant }
                                Text { text: I18n.t("wallLiveBatEco"); font.family: Theme.fontUi; font.pixelSize: 10; color: ShellState.liveWallPauseOnBattery ? Theme.fgPrimaryContainer : Theme.fgSurface }
                            }
                            MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: ShellState.setSetting("liveWallPauseOnBattery", !ShellState.liveWallPauseOnBattery) }
                        }

                        // Custom Extra Video Folders toggle
                        GlassPill {
                            implicitWidth: 28; implicitHeight: 28; cornerRadius: 14; interactive: true
                            active: picker.liveShowDirsBar || String(ShellState.liveWallExtraDirs || "").trim().length > 0
                            Text { anchors.centerIn: parent; text: "󰉋"; font.family: Theme.fontIcon; font.pixelSize: 13; color: parent.active ? Theme.fgPrimaryContainer : Theme.fgSurface }
                            MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: picker.liveShowDirsBar = !picker.liveShowDirsBar }
                        }

                        // Steam Wallpaper Engine 3-Step Quick Guide toggle
                        GlassPill {
                            implicitWidth: gdPillRow.implicitWidth + 14; implicitHeight: 28; cornerRadius: 14; interactive: true
                            active: picker.liveShowGuide
                            RowLayout {
                                id: gdPillRow
                                anchors.centerIn: parent
                                spacing: 4
                                Text { text: "󰋗"; font.family: Theme.fontIcon; font.pixelSize: 13; color: picker.liveShowGuide ? Theme.fgPrimaryContainer : Theme.primary }
                                Text { text: I18n.t("wallLiveGuideBtn"); font.family: Theme.fontUi; font.pixelSize: 10; font.weight: Font.Medium; color: picker.liveShowGuide ? Theme.fgPrimaryContainer : Theme.fgSurface }
                            }
                            MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: picker.liveShowGuide = !picker.liveShowGuide }
                        }

                        // Rescan Live & Workshop library
                        GlassPill {
                            implicitWidth: 28; implicitHeight: 28; cornerRadius: 14; interactive: true
                            Text { anchors.centerIn: parent; text: "󰑐"; font.family: Theme.fontIcon; font.pixelSize: 13; color: Theme.fgSurface }
                            MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: picker.scanLiveWallpapers() }
                        }
                    }

                    // Collapsible Custom Extra Video Folders Bar
                    Rectangle {
                        visible: picker.liveShowDirsBar
                        Layout.fillWidth: true
                        implicitHeight: 34
                        radius: 12
                        color: Theme.tonalMid

                        RowLayout {
                            anchors.fill: parent
                            anchors.leftMargin: 12
                            anchors.rightMargin: 8
                            spacing: 8

                            Text { text: "󰉋"; font.family: Theme.fontIcon; font.pixelSize: 13; color: Theme.primary }
                            TextInput {
                                id: extraDirsInput
                                Layout.fillWidth: true
                                text: ShellState.liveWallExtraDirs || ""
                                font.family: Theme.fontMono
                                font.pixelSize: 11
                                color: Theme.fgSurface
                                clip: true
                                Keys.onReturnPressed: {
                                    ShellState.setSetting("liveWallExtraDirs", text.trim());
                                    picker.scanLiveWallpapers();
                                }
                                Text {
                                    anchors.verticalCenter: parent.verticalCenter
                                    visible: extraDirsInput.text.length === 0
                                    text: I18n.t("wallLiveDirsPlaceholder")
                                    font.family: Theme.fontUi
                                    font.pixelSize: 11
                                    color: Theme.fgSurfaceVariant
                                    opacity: 0.68
                                }
                            }
                            Rectangle {
                                implicitWidth: svDirLbl.implicitWidth + 14; implicitHeight: 22; radius: 11
                                color: Theme.primary
                                Text { id: svDirLbl; anchors.centerIn: parent; text: I18n.t("btnApply"); font.family: Theme.fontUi; font.pixelSize: 10; font.bold: true; color: Theme.contrastInk(Theme.primary) }
                                MouseArea {
                                    anchors.fill: parent; cursorShape: Qt.PointingHandCursor
                                    onClicked: {
                                        ShellState.setSetting("liveWallExtraDirs", extraDirsInput.text.trim());
                                        picker.scanLiveWallpapers();
                                    }
                                }
                            }
                        }
                    }

                    // Steam Wallpaper Engine Workshop 3-Step Quick Guide (toggleable or auto-shown on empty Workshop filter)
                    Rectangle {
                        readonly property bool autoForWorkshop: !picker.loadingLive && picker.liveFilter === "workshop" && picker.filteredLiveItems.length === 0
                        visible: picker.liveShowGuide || autoForWorkshop
                        Layout.fillWidth: true
                        implicitHeight: wsGuideCol.implicitHeight + 22
                        radius: 16
                        color: Theme.tonalMid
                        border.width: 1
                        border.color: Qt.rgba(Theme.primary.r, Theme.primary.g, Theme.primary.b, 0.28)

                        ColumnLayout {
                            id: wsGuideCol
                            anchors.left: parent.left
                            anchors.right: parent.right
                            anchors.top: parent.top
                            anchors.margins: 12
                            spacing: 9

                            RowLayout {
                                Layout.fillWidth: true
                                spacing: 8
                                Text { text: "󰓓"; font.family: Theme.fontIcon; font.pixelSize: 16; color: Theme.primary }
                                Text {
                                    Layout.fillWidth: true
                                    text: I18n.t("wallLiveGuideTitle")
                                    font.family: Theme.fontUi
                                    font.pixelSize: 12
                                    font.weight: Font.Bold
                                    color: Theme.fgSurface
                                }
                                Rectangle {
                                    readonly property int dirCount: (picker.liveCaps && Array.isArray(picker.liveCaps.workshopDirs)) ? picker.liveCaps.workshopDirs.length : 0
                                    implicitWidth: wsDetLbl.implicitWidth + 14
                                    implicitHeight: 22
                                    radius: 11
                                    color: dirCount > 0 ? Theme.primaryContainer : Theme.tonalHigh
                                    Text {
                                        id: wsDetLbl
                                        anchors.centerIn: parent
                                        text: parent.dirCount > 0
                                            ? ("✓ " + I18n.t("wallLiveGuideDetected") + " (" + parent.dirCount + ")")
                                            : ("○ " + I18n.t("wallLiveGuideNotFound"))
                                        font.family: Theme.fontMono
                                        font.pixelSize: 9
                                        font.bold: parent.dirCount > 0
                                        color: parent.dirCount > 0 ? Theme.fgPrimaryContainer : Theme.fgSurfaceVariant
                                    }
                                }
                                Rectangle {
                                    visible: picker.liveShowGuide
                                    implicitWidth: 22; implicitHeight: 22; radius: 11
                                    color: Theme.tonalHigh
                                    Text { anchors.centerIn: parent; text: "󰅖"; font.family: Theme.fontIcon; font.pixelSize: 11; color: Theme.fgSurfaceVariant }
                                    MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: picker.liveShowGuide = false }
                                }
                            }

                            // 3-Column Material 3 Step Cards
                            RowLayout {
                                Layout.fillWidth: true
                                spacing: 8

                                Repeater {
                                    model: [
                                        { num: "1", icon: "󰓓", title: I18n.t("wallLiveStep1Title"), desc: I18n.t("wallLiveStep1Desc") },
                                        { num: "2", icon: "󰐊", title: I18n.t("wallLiveStep2Title"), desc: I18n.t("wallLiveStep2Desc") },
                                        { num: "3", icon: "󰆧", title: I18n.t("wallLiveStep3Title"), desc: I18n.t("wallLiveStep3Desc") }
                                    ]
                                    Rectangle {
                                        id: wsStepCard
                                        required property var modelData
                                        Layout.fillWidth: true
                                        Layout.fillHeight: true
                                        implicitHeight: stpCardCol.implicitHeight + 16
                                        radius: 12
                                        color: Theme.tonalLow
                                        ColumnLayout {
                                            id: stpCardCol
                                            anchors.left: parent.left
                                            anchors.right: parent.right
                                            anchors.top: parent.top
                                            anchors.margins: 9
                                            spacing: 4
                                            RowLayout {
                                                Layout.fillWidth: true
                                                spacing: 6
                                                Text { text: wsStepCard.modelData.icon; font.family: Theme.fontIcon; font.pixelSize: 13; color: Theme.primary }
                                                Text {
                                                    Layout.fillWidth: true
                                                    text: wsStepCard.modelData.title
                                                    font.family: Theme.fontUi
                                                    font.pixelSize: 11
                                                    font.weight: Font.Bold
                                                    color: Theme.fgSurface
                                                    elide: Text.ElideRight
                                                }
                                            }
                                            Text {
                                                Layout.fillWidth: true
                                                text: wsStepCard.modelData.desc
                                                font.family: Theme.fontUi
                                                font.pixelSize: 10
                                                color: Theme.fgSurfaceVariant
                                                wrapMode: Text.WordWrap
                                                lineHeight: 1.25
                                            }
                                        }
                                    }
                                }
                            }

                            // Live Steam Workshop detected paths & engine capability strip
                            RowLayout {
                                Layout.fillWidth: true
                                spacing: 8
                                Text {
                                    Layout.fillWidth: true
                                    text: {
                                        const dirs = (picker.liveCaps && Array.isArray(picker.liveCaps.workshopDirs)) ? picker.liveCaps.workshopDirs : [];
                                        if (dirs.length > 0) return I18n.t("wallLiveScanPathsLbl") + ": " + dirs.join("  •  ");
                                        return I18n.t("wallLiveScanPathsLbl") + ": ~/.local/share/Steam/steamapps/workshop/content/431960  •  Flatpak Steam  •  libraryfolders.vdf";
                                    }
                                    font.family: Theme.fontMono
                                    font.pixelSize: 9
                                    color: Theme.fgSurfaceVariant
                                    elide: Text.ElideMiddle
                                }
                                Repeater {
                                    model: [
                                        { ok: !!picker.liveCaps.hasMpvpaper, lbl: "mpvpaper" },
                                        { ok: !!picker.liveCaps.hasLwe,      lbl: "linux-wallpaperengine" }
                                    ]
                                    Rectangle {
                                        required property var modelData
                                        implicitWidth: gdCapLbl.implicitWidth + 12
                                        implicitHeight: 20
                                        radius: 10
                                        color: modelData.ok ? Theme.primaryContainer : Theme.tonalHigh
                                        Text {
                                            id: gdCapLbl
                                            anchors.centerIn: parent
                                            text: (parent.modelData.ok ? "✓ " : "○ ") + parent.modelData.lbl
                                            font.family: Theme.fontMono
                                            font.pixelSize: 9
                                            font.bold: parent.modelData.ok
                                            color: parent.modelData.ok ? Theme.fgPrimaryContainer : Theme.fgSurfaceVariant
                                        }
                                    }
                                }
                            }
                        }
                    }

                    // Actionable install hint banner when user clicks an item whose backend isn't installed yet
                    Rectangle {
                        visible: picker.liveStatusHint.length > 0
                        Layout.fillWidth: true
                        implicitHeight: 32
                        radius: 12
                        color: Qt.rgba(Theme.errorColor.r, Theme.errorColor.g, Theme.errorColor.b, 0.16)
                        border.width: 1
                        border.color: Qt.rgba(Theme.errorColor.r, Theme.errorColor.g, Theme.errorColor.b, 0.40)

                        RowLayout {
                            anchors.fill: parent
                            anchors.leftMargin: 12
                            anchors.rightMargin: 10
                            spacing: 8

                            Text { text: "󰀨"; font.family: Theme.fontIcon; font.pixelSize: 14; color: Theme.errorColor }
                            Text {
                                Layout.fillWidth: true
                                text: I18n.t("wallLiveInstallPrefix") + ":  " + picker.liveStatusHint
                                font.family: Theme.fontMono
                                font.pixelSize: 10
                                color: Theme.fgSurface
                                elide: Text.ElideMiddle
                            }
                            Rectangle {
                                implicitWidth: cpHntLbl.implicitWidth + 14; implicitHeight: 22; radius: 11
                                color: Theme.primary
                                Text { id: cpHntLbl; anchors.centerIn: parent; text: I18n.t("capPrevCopy"); font.family: Theme.fontUi; font.pixelSize: 10; font.bold: true; color: Theme.contrastInk(Theme.primary) }
                                MouseArea {
                                    anchors.fill: parent; cursorShape: Qt.PointingHandCursor
                                    onClicked: {
                                        Quickshell.execDetached(["wl-copy", "--", picker.liveStatusHint]);
                                        picker.liveStatusHint = "";
                                    }
                                }
                            }
                        }
                    }

                    // Steam Workshop Discover Toolbar (Search + Video/Scene + Sort + Pager)
                    ColumnLayout {
                        visible: picker.liveFilter === "discover"
                        Layout.fillWidth: true
                        spacing: 6

                        RowLayout {
                            Layout.fillWidth: true
                            spacing: 6

                            Rectangle {
                                Layout.fillWidth: true
                                implicitHeight: 32
                                radius: 16
                                color: Theme.tonalMid
                                border.width: wsSearchIn.activeFocus ? 1.5 : 1
                                border.color: wsSearchIn.activeFocus ? Theme.primary : Qt.rgba(1, 1, 1, 0.12)

                                RowLayout {
                                    anchors.fill: parent
                                    anchors.leftMargin: 12
                                    anchors.rightMargin: 6
                                    spacing: 6
                                    Text { text: "󰍉"; font.family: Theme.fontIcon; font.pixelSize: 13; color: Theme.primary }
                                    TextInput {
                                        id: wsSearchIn
                                        Layout.fillWidth: true
                                        text: picker.wsDiscoverQuery
                                        font.family: Theme.fontUi
                                        font.pixelSize: 11
                                        color: Theme.fgSurface
                                        clip: true
                                        Keys.onReturnPressed: picker.searchWorkshop(text, 1)
                                        Text {
                                            anchors.verticalCenter: parent.verticalCenter
                                            visible: wsSearchIn.text.length === 0
                                            text: I18n.t("wallWsSearchHint")
                                            font.family: Theme.fontUi
                                            font.pixelSize: 11
                                            color: Theme.fgSurfaceVariant
                                            opacity: 0.65
                                        }
                                    }
                                    Rectangle {
                                        implicitWidth: wsGoLbl.implicitWidth + 14; implicitHeight: 22; radius: 11
                                        color: Theme.primary
                                        Text { id: wsGoLbl; anchors.centerIn: parent; text: "󰍉"; font.family: Theme.fontIcon; font.pixelSize: 11; color: Theme.contrastInk(Theme.primary) }
                                        MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: picker.searchWorkshop(wsSearchIn.text, 1) }
                                    }
                                }
                            }

                            // Type pills: Video (mpvpaper) | All | Scenes
                            Repeater {
                                model: [
                                    { id: "video", lbl: I18n.t("wallWsVideoReady") },
                                    { id: "all",   lbl: I18n.t("wallWsAllTypes") },
                                    { id: "scene", lbl: I18n.t("wallWsScenes") }
                                ]
                                GlassPill {
                                    id: wsTypeP
                                    required property var modelData
                                    implicitWidth: wsTLbl.implicitWidth + 14; implicitHeight: 28; cornerRadius: 14; interactive: true
                                    active: picker.wsDiscoverKind === modelData.id
                                    Text { id: wsTLbl; anchors.centerIn: parent; text: wsTypeP.modelData.lbl; font.family: Theme.fontUi; font.pixelSize: 10; font.weight: parent.active ? Font.Bold : Font.Medium; color: parent.active ? Theme.fgPrimaryContainer : Theme.fgSurface }
                                    MouseArea {
                                        anchors.fill: parent; cursorShape: Qt.PointingHandCursor
                                        onClicked: {
                                            picker.wsDiscoverKind = wsTypeP.modelData.id;
                                            picker.searchWorkshop(wsSearchIn.text, 1);
                                        }
                                    }
                                }
                            }

                            // Pager Prev / Page / Next
                            GlassPill {
                                implicitWidth: 26; implicitHeight: 26; cornerRadius: 13
                                interactive: picker.wsDiscoverPage > 1 && !picker.wsDiscoverLoading
                                opacity: picker.wsDiscoverPage > 1 ? 1.0 : 0.40
                                Text { anchors.centerIn: parent; text: "󰅁"; font.family: Theme.fontIcon; font.pixelSize: 13; color: Theme.fgSurface }
                                MouseArea {
                                    anchors.fill: parent; enabled: picker.wsDiscoverPage > 1 && !picker.wsDiscoverLoading; cursorShape: Qt.PointingHandCursor
                                    onClicked: picker.searchWorkshop(wsSearchIn.text, picker.wsDiscoverPage - 1)
                                }
                            }
                            Text { text: String(picker.wsDiscoverPage); font.family: Theme.fontMono; font.pixelSize: 10; font.bold: true; color: Theme.fgSurfaceVariant }
                            GlassPill {
                                implicitWidth: 26; implicitHeight: 26; cornerRadius: 13
                                interactive: picker.wsDiscoverItems.length >= 20 && !picker.wsDiscoverLoading
                                opacity: picker.wsDiscoverItems.length >= 20 ? 1.0 : 0.40
                                Text { anchors.centerIn: parent; text: "󰅂"; font.family: Theme.fontIcon; font.pixelSize: 13; color: Theme.fgSurface }
                                MouseArea {
                                    anchors.fill: parent; enabled: picker.wsDiscoverItems.length >= 20 && !picker.wsDiscoverLoading; cursorShape: Qt.PointingHandCursor
                                    onClicked: picker.searchWorkshop(wsSearchIn.text, picker.wsDiscoverPage + 1)
                                }
                            }
                        }

                        // Quick Tags + Sort pills
                        RowLayout {
                            Layout.fillWidth: true
                            spacing: 5
                            Repeater {
                                model: [
                                    { q: "",          lbl: "All" },
                                    { q: "cyberpunk", lbl: "Cyberpunk" },
                                    { q: "anime",     lbl: "Anime" },
                                    { q: "nature",    lbl: "Nature" },
                                    { q: "minimal",   lbl: "Minimal" },
                                    { q: "car",       lbl: "Cars" },
                                    { q: "space",     lbl: "Space" },
                                    { q: "abstract",  lbl: "Abstract" }
                                ]
                                Rectangle {
                                    id: wsTagChip
                                    required property var modelData
                                    readonly property bool sel: picker.wsDiscoverQuery.toLowerCase() === modelData.q
                                    implicitWidth: wsTagTxt.implicitWidth + 14; implicitHeight: 22; radius: 11
                                    color: sel ? Theme.primaryContainer : Theme.tonalMid
                                    Text { id: wsTagTxt; anchors.centerIn: parent; text: wsTagChip.modelData.lbl; font.family: Theme.fontUi; font.pixelSize: 10; font.weight: wsTagChip.sel ? Font.Bold : Font.Medium; color: wsTagChip.sel ? Theme.fgPrimaryContainer : Theme.fgSurfaceVariant }
                                    MouseArea {
                                        anchors.fill: parent; cursorShape: Qt.PointingHandCursor
                                        onClicked: {
                                            wsSearchIn.text = wsTagChip.modelData.q;
                                            picker.searchWorkshop(wsTagChip.modelData.q, 1);
                                        }
                                    }
                                }
                            }

                            Item { Layout.fillWidth: true }

                            Repeater {
                                model: [
                                    { id: "totaluniquesubscribers", lbl: I18n.t("wallWsSortSubs") },
                                    { id: "trend",                  lbl: I18n.t("wallWsSortTrend") },
                                    { id: "toprated",               lbl: I18n.t("wallWsSortTop") },
                                    { id: "mostrecent",             lbl: I18n.t("wallWsSortNew") }
                                ]
                                Rectangle {
                                    id: wsSrtChip
                                    required property var modelData
                                    readonly property bool sel: picker.wsDiscoverSort === modelData.id
                                    implicitWidth: wsSrtTxt.implicitWidth + 12; implicitHeight: 22; radius: 11
                                    color: sel ? Theme.primary : Theme.tonalMid
                                    Text { id: wsSrtTxt; anchors.centerIn: parent; text: wsSrtChip.modelData.lbl; font.family: Theme.fontUi; font.pixelSize: 9; font.weight: wsSrtChip.sel ? Font.Bold : Font.Medium; color: wsSrtChip.sel ? Theme.contrastInk(Theme.primary) : Theme.fgSurfaceVariant }
                                    MouseArea {
                                        anchors.fill: parent; cursorShape: Qt.PointingHandCursor
                                        onClicked: {
                                            picker.wsDiscoverSort = wsSrtChip.modelData.id;
                                            picker.searchWorkshop(wsSearchIn.text, 1);
                                        }
                                    }
                                }
                            }
                        }

                        // Opened-in-Steam Subscribe Feedback Banner (with 1-click Rescan!)
                        Rectangle {
                            visible: picker.wsSubscribeBanner.length > 0
                            Layout.fillWidth: true
                            implicitHeight: 30
                            radius: 12
                            color: Theme.primaryContainer
                            RowLayout {
                                anchors.fill: parent; anchors.leftMargin: 12; anchors.rightMargin: 8; spacing: 8
                                Text { text: "󰓓"; font.family: Theme.fontIcon; font.pixelSize: 13; color: Theme.fgPrimaryContainer }
                                Text {
                                    Layout.fillWidth: true
                                    text: I18n.t("wallWsOpenedSteam") + " (" + picker.wsSubscribeBanner + ")"
                                    font.family: Theme.fontUi; font.pixelSize: 10; font.weight: Font.Medium
                                    color: Theme.fgPrimaryContainer; elide: Text.ElideRight
                                }
                                Rectangle {
                                    implicitWidth: wsRescLbl.implicitWidth + 14; implicitHeight: 22; radius: 11
                                    color: Theme.primary
                                    Text { id: wsRescLbl; anchors.centerIn: parent; text: "󰑐 " + I18n.t("wallWsRescanBtn"); font.family: Theme.fontUi; font.pixelSize: 10; font.bold: true; color: Theme.contrastInk(Theme.primary) }
                                    MouseArea {
                                        anchors.fill: parent; cursorShape: Qt.PointingHandCursor
                                        onClicked: {
                                            picker.wsSubscribeBanner = "";
                                            picker.liveFilter = "workshop";
                                            picker.scanLiveWallpapers();
                                        }
                                    }
                                }
                            }
                        }
                    }

                    // 4-column scrollable Live & Steam Workshop grid
                    Item {
                        Layout.fillWidth: true
                        Layout.fillHeight: true

                        // Online Steam Workshop Discover 4-column Grid
                        GridView {
                            id: wsDiscoverGrid
                            anchors.fill: parent
                            visible: picker.liveFilter === "discover" && picker.wsDiscoverItems.length > 0
                            cellWidth: Math.floor(width / 4)
                            cellHeight: 180
                            clip: true
                            boundsBehavior: Flickable.StopAtBounds
                            model: picker.wsDiscoverItems

                            delegate: Item {
                                id: wsCell
                                required property var modelData
                                readonly property bool isInst: !!modelData.installed
                                width: wsDiscoverGrid.cellWidth
                                height: wsDiscoverGrid.cellHeight

                                Rectangle {
                                    anchors.fill: parent
                                    anchors.margins: 6
                                    radius: 18
                                    color: Theme.tonalMid
                                    border.width: (wsCell.isInst || wsCM.containsMouse) ? 2 : 1
                                    border.color: wsCell.isInst ? Theme.primary : (wsCM.containsMouse ? Theme.tertiary : Qt.rgba(1, 1, 1, Theme.isDark ? 0.14 : 0.35))
                                    scale: wsCM.containsMouse ? 1.025 : 1.0
                                    Behavior on scale { NumberAnimation { duration: 140; easing.type: Easing.OutCubic } }

                                    RoundedImage {
                                        id: wsThumbImg
                                        anchors.fill: parent
                                        anchors.margins: 2
                                        radius: 16
                                        source: wsCell.modelData.thumb || ""
                                        sourceWidth: 320
                                        sourceHeight: 190
                                        cacheImage: false
                                    }

                                    // Bottom gradient scrim + title + subscribers
                                    Rectangle {
                                        anchors.left: parent.left; anchors.right: parent.right; anchors.bottom: parent.bottom; anchors.margins: 2
                                        height: 46; radius: 15
                                        gradient: Gradient {
                                            GradientStop { position: 0.0; color: "transparent" }
                                            GradientStop { position: 1.0; color: Qt.rgba(Theme.surface.r, Theme.surface.g, Theme.surface.b, 0.90) }
                                        }
                                        RowLayout {
                                            anchors.left: parent.left; anchors.right: parent.right; anchors.bottom: parent.bottom
                                            anchors.leftMargin: 10; anchors.rightMargin: 10; anchors.bottomMargin: 8; spacing: 6
                                            Text {
                                                Layout.fillWidth: true
                                                text: wsCell.modelData.title || ""
                                                font.family: Theme.fontUi; font.pixelSize: 11; font.weight: Font.DemiBold
                                                color: Theme.fgSurface; elide: Text.ElideRight
                                            }
                                            Text {
                                                visible: String(wsCell.modelData.subsLabel || "").length > 0
                                                text: "★ " + (wsCell.modelData.subsLabel || "")
                                                font.family: Theme.fontMono; font.pixelSize: 9; color: Theme.primary
                                            }
                                        }
                                    }

                                    // Top-left Type + Resolution Badge
                                    Rectangle {
                                        anchors.top: parent.top; anchors.left: parent.left; anchors.margins: 8
                                        implicitWidth: wsKndLbl.implicitWidth + 12; implicitHeight: 20; radius: 10
                                        color: wsCell.modelData.kind === "video"
                                            ? Qt.rgba(Theme.primaryContainer.r, Theme.primaryContainer.g, Theme.primaryContainer.b, 0.94)
                                            : Qt.rgba(Theme.surface.r, Theme.surface.g, Theme.surface.b, 0.84)
                                        Text {
                                            id: wsKndLbl; anchors.centerIn: parent
                                            text: "󰓓 " + String(wsCell.modelData.kind || "live").toUpperCase() + (wsCell.modelData.resShort ? (" · " + wsCell.modelData.resShort) : "")
                                            font.family: Theme.fontMono; font.pixelSize: 9; font.bold: true
                                            color: wsCell.modelData.kind === "video" ? Theme.fgPrimaryContainer : Theme.fgSurface
                                        }
                                    }

                                    // Top-right Subscribe / Installed pill
                                    Rectangle {
                                        anchors.top: parent.top; anchors.right: parent.right; anchors.margins: 8
                                        implicitWidth: wsActLbl.implicitWidth + 12; implicitHeight: 20; radius: 10
                                        color: wsCell.isInst
                                            ? Theme.primary
                                            : (wsCM.containsMouse ? Theme.primary : Qt.rgba(Theme.surface.r, Theme.surface.g, Theme.surface.b, 0.82))
                                        Text {
                                            id: wsActLbl; anchors.centerIn: parent
                                            text: wsCell.isInst
                                                ? ("✓ " + I18n.t("wallWsInstalled"))
                                                : (wsCM.containsMouse ? ("󰇚 " + I18n.t("wallWsSubSteam")) : (wsCell.modelData.sizeLabel || I18n.t("wallWsSubSteam")))
                                            font.family: Theme.fontMono; font.pixelSize: 9; font.bold: true
                                            color: (wsCell.isInst || wsCM.containsMouse) ? Theme.contrastInk(Theme.primary) : Theme.fgSurface
                                        }
                                    }

                                    MouseArea {
                                        id: wsCM
                                        anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor
                                        onClicked: picker.subscribeWorkshopItem(wsCell.modelData)
                                    }
                                }
                            }
                        }

                        // Discover Loading / Error / Empty pill
                        Rectangle {
                            visible: picker.liveFilter === "discover" && (picker.wsDiscoverLoading || picker.wsDiscoverError.length > 0 || picker.wsDiscoverItems.length === 0)
                            anchors.centerIn: parent
                            implicitWidth: wsStatLbl.implicitWidth + 40; implicitHeight: 42; radius: 21
                            color: Theme.panelBg; border.width: 1; border.color: picker.wsDiscoverError.length > 0 ? Theme.errorColor : Theme.primary
                            Text {
                                id: wsStatLbl; anchors.centerIn: parent
                                text: picker.wsDiscoverLoading
                                    ? ("󰑐  " + I18n.t("wallWsSearching"))
                                    : (picker.wsDiscoverError.length > 0 ? picker.wsDiscoverError : I18n.t("wallWsNoResults"))
                                font.family: Theme.fontUi; font.pixelSize: 12; font.weight: Font.Medium; color: Theme.fgSurface
                            }
                        }

                        GridView {
                            id: liveGrid
                            anchors.fill: parent
                            visible: picker.liveFilter !== "discover" && picker.filteredLiveItems.length > 0
                            cellWidth: Math.floor(width / 4)
                            cellHeight: 180
                            clip: true
                            boundsBehavior: Flickable.StopAtBounds
                            model: picker.filteredLiveItems

                            delegate: Item {
                                id: lvCell
                                required property var modelData
                                readonly property bool isLiveActive: ShellState.liveWallEnabled && ShellState.liveWallSource === modelData.source
                                width: liveGrid.cellWidth
                                height: liveGrid.cellHeight

                                Rectangle {
                                    anchors.fill: parent
                                    anchors.margins: 6
                                    radius: 18
                                    color: Theme.tonalMid
                                    border.width: (lvCell.isLiveActive || lvM.containsMouse) ? 2 : 1
                                    border.color: lvCell.isLiveActive ? Theme.primary : (lvM.containsMouse ? Theme.tertiary : Qt.rgba(1, 1, 1, Theme.isDark ? 0.14 : 0.35))
                                    opacity: lvCell.modelData.playable ? 1.0 : 0.72
                                    scale: lvM.containsMouse ? 1.025 : 1.0
                                    Behavior on scale { NumberAnimation { duration: 140; easing.type: Easing.OutCubic } }

                                    RoundedImage {
                                        id: lvThumbImg
                                        anchors.fill: parent
                                        anchors.margins: 2
                                        radius: 16
                                        source: lvCell.modelData.thumb ? ("file://" + encodeURI(lvCell.modelData.thumb)) : ""
                                        sourceWidth: 320
                                        sourceHeight: 190
                                        cacheImage: false
                                    }

                                    Text {
                                        visible: lvThumbImg.status !== Image.Ready
                                        anchors.centerIn: parent
                                        text: lvCell.modelData.kind === "scene" ? "󰓓" : "󰐊"
                                        font.family: Theme.fontIcon
                                        font.pixelSize: 34
                                        color: Theme.primary
                                    }

                                    // Bottom gradient scrim + title
                                    Rectangle {
                                        anchors.left: parent.left
                                        anchors.right: parent.right
                                        anchors.bottom: parent.bottom
                                        anchors.margins: 2
                                        height: 44
                                        radius: 15
                                        gradient: Gradient {
                                            GradientStop { position: 0.0; color: "transparent" }
                                            GradientStop { position: 1.0; color: Qt.rgba(Theme.surface.r, Theme.surface.g, Theme.surface.b, 0.88) }
                                        }

                                        RowLayout {
                                            anchors.left: parent.left
                                            anchors.right: parent.right
                                            anchors.bottom: parent.bottom
                                            anchors.leftMargin: 10
                                            anchors.rightMargin: 10
                                            anchors.bottomMargin: 8
                                            spacing: 6

                                            Text {
                                                Layout.fillWidth: true
                                                text: lvCell.modelData.title || ""
                                                font.family: Theme.fontUi
                                                font.pixelSize: 11
                                                font.weight: Font.DemiBold
                                                color: Theme.fgSurface
                                                elide: Text.ElideRight
                                            }
                                            Text {
                                                visible: String(lvCell.modelData.sizeLabel || "").length > 0
                                                text: lvCell.modelData.sizeLabel || ""
                                                font.family: Theme.fontMono
                                                font.pixelSize: 9
                                                color: Theme.fgSurfaceVariant
                                                opacity: 0.85
                                            }
                                        }
                                    }

                                    // Top-left Origin & Type Badge (WORKSHOP · SCENE / VIDEO / GIF)
                                    Rectangle {
                                        anchors.top: parent.top
                                        anchors.left: parent.left
                                        anchors.margins: 8
                                        implicitWidth: lvKindLbl.implicitWidth + 12
                                        implicitHeight: 20
                                        radius: 10
                                        color: lvCell.modelData.origin === "workshop"
                                            ? Qt.rgba(Theme.primaryContainer.r, Theme.primaryContainer.g, Theme.primaryContainer.b, 0.92)
                                            : Qt.rgba(Theme.surface.r, Theme.surface.g, Theme.surface.b, 0.82)
                                        Text {
                                            id: lvKindLbl
                                            anchors.centerIn: parent
                                            text: (lvCell.modelData.origin === "workshop" ? "󰓓 " : "") + String(lvCell.modelData.kind || "live").toUpperCase()
                                            font.family: Theme.fontMono
                                            font.pixelSize: 9
                                            font.bold: true
                                            color: lvCell.modelData.origin === "workshop" ? Theme.fgPrimaryContainer : Theme.fgSurface
                                        }
                                    }

                                    // Top-right Active LIVE or Missing Engine badge
                                    Rectangle {
                                        visible: lvCell.isLiveActive || !lvCell.modelData.playable
                                        anchors.top: parent.top
                                        anchors.right: parent.right
                                        anchors.margins: 8
                                        implicitWidth: lvStLbl.implicitWidth + 12
                                        implicitHeight: 20
                                        radius: 10
                                        color: lvCell.isLiveActive ? Theme.primary : Qt.rgba(Theme.errorColor.r, Theme.errorColor.g, Theme.errorColor.b, 0.88)
                                        Text {
                                            id: lvStLbl
                                            anchors.centerIn: parent
                                            text: lvCell.isLiveActive
                                                ? (ShellState.liveWallPaused ? "󰏤 PAUSED" : "● LIVE")
                                                : ("󰇚 " + String(lvCell.modelData.engine || ""))
                                            font.family: Theme.fontMono
                                            font.pixelSize: 9
                                            font.bold: true
                                            color: lvCell.isLiveActive ? Theme.contrastInk(Theme.primary) : Theme.contrastInk(Theme.errorColor)
                                        }
                                    }

                                    MouseArea {
                                        id: lvM
                                        anchors.fill: parent
                                        hoverEnabled: true
                                        cursorShape: Qt.PointingHandCursor
                                        onClicked: picker.applyLiveItem(lvCell.modelData)
                                    }
                                }
                            }
                        }

                        // Empty state guide (Local Videos/GIFs + Steam Wallpaper Engine Workshop 431960)
                        ColumnLayout {
                            visible: !picker.loadingLive && picker.liveFilter !== "discover" && picker.filteredLiveItems.length === 0 && picker.liveFilter !== "workshop"
                            anchors.centerIn: parent
                            width: Math.min(560, parent.width - 40)
                            spacing: 10

                            Text {
                                Layout.alignment: Qt.AlignHCenter
                                text: "󰐊"
                                font.family: Theme.fontIcon
                                font.pixelSize: 36
                                color: Theme.primary
                            }

                            Text {
                                Layout.alignment: Qt.AlignHCenter
                                text: I18n.t("wallLiveEmptyTitle")
                                font.family: Theme.fontUi
                                font.pixelSize: 15
                                font.weight: Font.Bold
                                color: Theme.fgSurface
                            }

                            Text {
                                Layout.fillWidth: true
                                horizontalAlignment: Text.AlignHCenter
                                text: I18n.t("wallLiveEmptyDesc")
                                font.family: Theme.fontUi
                                font.pixelSize: 12
                                color: Theme.fgSurfaceVariant
                                wrapMode: Text.WordWrap
                            }

                            // Engine availability chips
                            RowLayout {
                                Layout.alignment: Qt.AlignHCenter
                                spacing: 8

                                Repeater {
                                    model: [
                                        { ok: !!picker.liveCaps.hasAwww,     lbl: "awww GIF" },
                                        { ok: !!picker.liveCaps.hasMpvpaper, lbl: "mpvpaper (MP4/WebM)" },
                                        { ok: !!picker.liveCaps.hasLwe,      lbl: "linux-wallpaperengine (Scenes)" }
                                    ]
                                    Rectangle {
                                        required property var modelData
                                        implicitWidth: capChipLbl.implicitWidth + 16
                                        implicitHeight: 24
                                        radius: 12
                                        color: modelData.ok ? Theme.primaryContainer : Theme.tonalMid
                                        Text {
                                            id: capChipLbl
                                            anchors.centerIn: parent
                                            text: (parent.modelData.ok ? "✓ " : "○ ") + parent.modelData.lbl
                                            font.family: Theme.fontMono
                                            font.pixelSize: 9
                                            font.bold: parent.modelData.ok
                                            color: parent.modelData.ok ? Theme.fgPrimaryContainer : Theme.fgSurfaceVariant
                                        }
                                    }
                                }
                            }

                            GlassPill {
                                Layout.alignment: Qt.AlignHCenter
                                implicitWidth: openWRow.implicitWidth + 22
                                implicitHeight: 32
                                cornerRadius: 16
                                interactive: true
                                active: true
                                RowLayout {
                                    id: openWRow; anchors.centerIn: parent; spacing: 6
                                    Text { text: "󰉋"; font.family: Theme.fontIcon; font.pixelSize: 13; color: Theme.fgPrimaryContainer }
                                    Text { text: "~/Pictures/Wallpapers"; font.family: Theme.fontMono; font.pixelSize: 11; font.bold: true; color: Theme.fgPrimaryContainer }
                                }
                                MouseArea {
                                    anchors.fill: parent; cursorShape: Qt.PointingHandCursor
                                    onClicked: {
                                        Quickshell.execDetached(["xdg-open", Quickshell.env("HOME") + "/Pictures/Wallpapers"]);
                                        ShellState.closeAll();
                                    }
                                }
                            }
                        }

                        // Scanning overlay
                        Rectangle {
                            visible: picker.loadingLive && picker.liveFilter !== "discover"
                            anchors.centerIn: parent
                            implicitWidth: lvLoadLbl.implicitWidth + 40
                            implicitHeight: 42
                            radius: 21
                            color: Theme.panelBg
                            border.width: 1
                            border.color: Theme.primary
                            Text {
                                id: lvLoadLbl
                                anchors.centerIn: parent
                                text: "󰑐  " + I18n.t("wallLiveScanning")
                                font.family: Theme.fontUi
                                font.pixelSize: 12
                                font.weight: Font.Medium
                                color: Theme.fgSurface
                            }
                        }
                    }
                }

                // FOOTER
                RowLayout {
                    Layout.fillWidth: true

                    Text {
                        text: picker.activeTab === 0
                            ? I18n.t("wallFooter")
                            : (picker.activeTab === 1 ? I18n.t("wallOnlineFooter") : I18n.t("wallLiveFooter"))
                        font.family: Theme.fontMono
                        font.pixelSize: 10
                        color: Theme.fgSurfaceVariant
                        Layout.fillWidth: true
                    }

                    Text {
                        text: I18n.t("closeHint")
                        font.family: Theme.fontMono
                        font.pixelSize: 10
                        color: Theme.fgSurfaceVariant
                    }
                }
            }
        }
    }
}
