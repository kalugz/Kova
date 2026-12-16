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

    implicitWidth: 1180
    implicitHeight: (activeTab === 0 && !localGridMode) ? 416 : 566
    color: "transparent"

    readonly property real winScreenX: Math.round(((screen ? screen.width : 1920) - picker.width) / 2)
    readonly property real winScreenY: Math.round(((screen ? screen.height : 1080) - picker.height) / 2)

    VitrumBackdrop {
        id: wallPickerBackdrop
        screen: picker.screen
        active: true
        captureWindows: true
        refreshMs: 500
        regionX: Math.max(0, picker.winScreenX - 44)
        regionY: Math.max(0, picker.winScreenY - 44)
        regionW: picker.width + 88
        regionH: picker.height + 88
    }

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

    Process {
        id: whSearchProc
        stdout: SplitParser {
            splitMarker: ""
            onRead: data => {
                picker.loadingOnline = false;
                try {
                    const obj = JSON.parse(data.trim());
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
        stdout: SplitParser {
            splitMarker: ""
            onRead: data => {
                picker.downloading = false;
                const savedPath = data.trim();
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
            } else {
                ShellState.closeAll();
            }
        }
        Keys.onLeftPressed: if (picker.activeTab === 0 && !picker.localGridMode && picker.filteredWallpapers.length > 1) carousel.decrementCurrentIndex()
        Keys.onRightPressed: if (picker.activeTab === 0 && !picker.localGridMode && picker.filteredWallpapers.length > 1) carousel.incrementCurrentIndex()
        Keys.onReturnPressed: if (picker.activeTab === 0) picker.applyCurrent()
        Keys.onEnterPressed: if (picker.activeTab === 0) picker.applyCurrent()
        Keys.onPressed: event => {
            if (localSearchInput.activeFocus || whSearchInput.activeFocus) return;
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

        GlassPill {
            backdrop: wallPickerBackdrop
            screenX: picker.winScreenX + x
            screenY: picker.winScreenY + y
            dropShadow: true
            shadowPad: 12
            refractTintAlpha: Theme.isDark ? 0.28 : 0.36
            anchors.centerIn: parent
            width: 1152
            height: (picker.activeTab === 0 && !picker.localGridMode) ? 392 : 542
            cornerRadius: 30

            opacity: picker.entered ? 1.0 : 0.0
            scale: picker.entered ? 1.0 : 0.92

            Behavior on height { NumberAnimation { duration: ShellState.animMs(220); easing.type: Easing.OutCubic } }
            Behavior on opacity { NumberAnimation { duration: ShellState.animMs(190) } }
            Behavior on scale { NumberAnimation { duration: ShellState.animMs(300); easing.type: Easing.OutBack; easing.overshoot: 0.7 } }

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

                    Text {
                        text: "󰸉"
                        font.family: Theme.fontIcon
                        font.pixelSize: 19
                        color: Theme.primary
                    }

                    Text {
                        text: I18n.t("wallpapers")
                        font.family: Theme.fontUi
                        font.pixelSize: 15
                        font.weight: Font.Bold
                        color: Theme.fgSurface
                    }

                    // Local | Wallhaven Online switcher
                    GlassPill {
                        implicitWidth: 196
                        implicitHeight: 30
                        cornerRadius: 15

                        RowLayout {
                            anchors.fill: parent
                            anchors.margins: 3
                            spacing: 3

                            Rectangle {
                                Layout.fillWidth: true
                                Layout.fillHeight: true
                                radius: 12
                                color: picker.activeTab === 0
                                    ? Qt.rgba(Theme.primaryContainer.r, Theme.primaryContainer.g, Theme.primaryContainer.b, 0.88)
                                    : "transparent"
                                Behavior on color { ColorAnimation { duration: 150 } }

                                Text {
                                    anchors.centerIn: parent
                                    text: I18n.t("wallTabLocal")
                                    font.family: Theme.fontUi
                                    font.pixelSize: 11
                                    font.weight: picker.activeTab === 0 ? Font.DemiBold : Font.Normal
                                    color: picker.activeTab === 0 ? Theme.fgPrimaryContainer : Theme.fgSurfaceVariant
                                }
                                MouseArea {
                                    anchors.fill: parent
                                    cursorShape: Qt.PointingHandCursor
                                    onClicked: {
                                        picker.activeTab = 0;
                                        rootFocus.forceActiveFocus();
                                    }
                                }
                            }

                            Rectangle {
                                Layout.fillWidth: true
                                Layout.fillHeight: true
                                radius: 12
                                color: picker.activeTab === 1
                                    ? Qt.rgba(Theme.primaryContainer.r, Theme.primaryContainer.g, Theme.primaryContainer.b, 0.88)
                                    : "transparent"
                                Behavior on color { ColorAnimation { duration: 150 } }

                                Text {
                                    anchors.centerIn: parent
                                    text: "󰖟 " + I18n.t("wallTabOnline")
                                    font.family: Theme.fontUi
                                    font.pixelSize: 11
                                    font.weight: picker.activeTab === 1 ? Font.DemiBold : Font.Normal
                                    color: picker.activeTab === 1 ? Theme.fgPrimaryContainer : Theme.fgSurfaceVariant
                                }
                                MouseArea {
                                    anchors.fill: parent
                                    cursorShape: Qt.PointingHandCursor
                                    onClicked: {
                                        picker.activeTab = 1;
                                        if (picker.onlineItems.length === 0 && !picker.loadingOnline) {
                                            picker.searchWallhaven("", 1);
                                        }
                                    }
                                }
                            }
                        }
                    }

                    // LIVE LOCAL SEARCH BAR (Tab 0)
                    GlassPill {
                        visible: picker.activeTab === 0
                        Layout.fillWidth: true
                        Layout.maximumWidth: 310
                        implicitHeight: 32
                        cornerRadius: 16
                        active: localSearchInput.activeFocus

                        MouseArea {
                            anchors.fill: parent
                            cursorShape: Qt.IBeamCursor
                            onClicked: localSearchInput.forceActiveFocus()
                        }

                        RowLayout {
                            anchors.fill: parent
                            anchors.leftMargin: 12; anchors.rightMargin: 8
                            spacing: 7

                            Text { text: "󰍉"; font.family: Theme.fontIcon; font.pixelSize: 14; color: Theme.primary }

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
                                    opacity: 0.72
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

                    // Active wallpaper filename pill (Local 3D tab)
                    GlassPill {
                        visible: picker.activeTab === 0 && !picker.localGridMode && picker.filteredWallpapers.length > 0
                        implicitWidth: Math.min(220, nameLbl.implicitWidth + 20)
                        implicitHeight: 28
                        cornerRadius: 14

                        Text {
                            id: nameLbl
                            anchors.centerIn: parent
                            width: Math.min(implicitWidth, parent.width - 16)
                            readonly property string curPath: (picker.filteredWallpapers && picker.filteredWallpapers[carousel.currentIndex]) ? picker.filteredWallpapers[carousel.currentIndex] : ""
                            text: curPath.split("/").pop()
                            font.family: Theme.fontUi
                            font.pixelSize: 11
                            color: Theme.fgSurface
                            elide: Text.ElideMiddle
                        }
                    }

                    // WALLHAVEN SEARCH BAR (Tab 1)
                    GlassPill {
                        visible: picker.activeTab === 1
                        Layout.fillWidth: true
                        Layout.maximumWidth: 380
                        implicitHeight: 32
                        cornerRadius: 16
                        active: whSearchInput.activeFocus

                        MouseArea {
                            anchors.fill: parent
                            cursorShape: Qt.IBeamCursor
                            onClicked: whSearchInput.forceActiveFocus()
                        }

                        RowLayout {
                            anchors.fill: parent
                            anchors.leftMargin: 12; anchors.rightMargin: 6
                            spacing: 7

                            Text { text: "󰍉"; font.family: Theme.fontIcon; font.pixelSize: 14; color: Theme.primary }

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
                                    opacity: 0.72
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

                            GlassPill {
                                implicitWidth: 26; implicitHeight: 24; cornerRadius: 12
                                interactive: true
                                active: true
                                Text { anchors.centerIn: parent; text: "󰁔"; font.family: Theme.fontIcon; font.pixelSize: 12; color: Theme.fgPrimaryContainer }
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

                // PER-MONITOR TARGET BAR (shown automatically on multi-monitor setups: All | DP-2 | HDMI-A-1)
                RowLayout {
                    visible: Quickshell.screens.length > 1
                    Layout.fillWidth: true
                    spacing: 6

                    Text {
                        text: "󰍺  " + I18n.t("wallTargetMonitor")
                        font.family: Theme.fontUi
                        font.pixelSize: 11
                        font.weight: Font.Medium
                        color: Theme.fgSurfaceVariant
                    }

                    GlassPill {
                        implicitWidth: allMonLbl.implicitWidth + 20
                        implicitHeight: 26
                        cornerRadius: 13
                        interactive: true
                        active: picker.targetOutput === ""
                        Text { id: allMonLbl; anchors.centerIn: parent; text: I18n.t("wallAllMonitors"); font.family: Theme.fontUi; font.pixelSize: 11; font.weight: parent.active ? Font.DemiBold : Font.Normal; color: parent.active ? Theme.fgPrimaryContainer : Theme.fgSurface }
                        MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: picker.targetOutput = "" }
                    }

                    Repeater {
                        model: Quickshell.screens
                        GlassPill {
                            required property var modelData
                            implicitWidth: monLbl.implicitWidth + 22
                            implicitHeight: 26
                            cornerRadius: 13
                            interactive: true
                            active: picker.targetOutput === modelData.name
                            Text {
                                id: monLbl
                                anchors.centerIn: parent
                                text: "󰍹 " + parent.modelData.name
                                font.family: Theme.fontMono
                                font.pixelSize: 10
                                font.bold: parent.active
                                color: parent.active ? Theme.fgPrimaryContainer : Theme.fgSurface
                            }
                            MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: picker.targetOutput = parent.modelData.name }
                        }
                    }

                    Item { Layout.fillWidth: true }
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

                        model: picker.filteredWallpapers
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
                                border.width: cardWrap.isCurrent ? 2.5 : 1
                                border.color: cardWrap.isCurrent
                                    ? Theme.primary
                                    : Qt.rgba(1, 1, 1, Theme.isDark ? 0.20 : 0.50)

                                Behavior on border.color { ColorAnimation { duration: 180 } }

                                RoundedImage {
                                    anchors.fill: parent
                                    anchors.margins: cardWrap.isCurrent ? 3 : 2
                                    radius: 19
                                    source: "file://" + cardWrap.modelData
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

                                // Subtle glass top sheen on current card
                                Rectangle {
                                    visible: cardWrap.isCurrent && ShellState.liquidGlass
                                    anchors.fill: parent
                                    radius: 22
                                    gradient: Gradient {
                                        GradientStop { position: 0.0;  color: Qt.rgba(1, 1, 1, 0.22) }
                                        GradientStop { position: 0.25; color: "transparent" }
                                        GradientStop { position: 1.0;  color: "transparent" }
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
                        model: picker.filteredWallpapers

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
                                    source: "file://" + lCell.modelData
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

                // FOOTER
                RowLayout {
                    Layout.fillWidth: true

                    Text {
                        text: picker.activeTab === 0 ? I18n.t("wallFooter") : I18n.t("wallOnlineFooter")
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
