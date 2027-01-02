import QtQuick
import QtQuick.Layouts
import "../services"

// Kova Lazy-Loaded Unified Studio Canvas HUD (0 MB RAM when desktopEditMode === false)
// Top action bar (Undo / Redo / Grid Snap / Drawer / Reset / Cancel / Done)
// + Bottom 3-Mode Switcher (Desktop | Lock Screen | Dock)
// + Smart Anti-Overlap Floating Widget Toolbar
// + Right-Side Contextual 3-Mode Inspector Drawer
FocusScope {
    id: hud
    anchors.fill: parent
    focus: true

    signal nudgeRequested(int dxPx, int dyPx)

    property bool entered: false
    property bool drawerOpen: true
    property rect stageRect: Qt.rect(24, 76, 1280, 720)
    property var selectedRect: null

    readonly property string activeTab: ShellState.studioEditTab || "desktop"
    readonly property string selKey: ShellState.selectedDesktopWidget
    readonly property bool inputFocused: (cdTitleIn && cdTitleIn.activeFocus)
        || (cdDateIn && cdDateIn.activeFocus)
        || (lkGreetIn && lkGreetIn.activeFocus)

    readonly property var catalogItems: [
        { key: "wClock",       icon: "󰥔", label: I18n.t("wClockShort") },
        { key: "wWeather",     icon: "󰖐", label: I18n.t("wWeatherShort") },
        { key: "wStats",       icon: "󰻠", label: I18n.t("wStatsShort") },
        { key: "wMedia",       icon: "󰝚", label: I18n.t("wMediaShort") },
        { key: "wCalendar",    icon: "󰃭", label: I18n.t("wCalendarShort") },
        { key: "wFocus",       icon: "󱎫", label: I18n.t("wFocusShort") },
        { key: "wNotes",       icon: "󰠮", label: I18n.t("wNotesShort") },
        { key: "wQuickLaunch", icon: "󰀻", label: I18n.t("wQuickLaunchShort") },
        { key: "wLyrics",      icon: "󰲸", label: I18n.t("wLyricsShort") },
        { key: "wVisualizer",  icon: "󰐰", label: I18n.t("wVisualizerShort") },
        { key: "wPhoto",       icon: "󰋩", label: I18n.t("wPhotoShort") },
        { key: "wCountdown",   icon: "󰔟", label: I18n.t("wCountdownShort") },
        { key: "wWorldClock",  icon: "󰅐", label: I18n.t("wWorldClockShort") }
    ]

    readonly property var shapeOptions: [
        { id: "default",   icon: "󰝤", label: I18n.t("studioShapeDefault") },
        { id: "pill",      icon: "󰨙", label: I18n.t("studioShapePill") },
        { id: "scallop",   icon: "󰌪", label: I18n.t("studioShapeScallop") },
        { id: "frameless", icon: "󰗘", label: I18n.t("studioShapeFrameless") }
    ]

    readonly property var worldCityPresets: [
        { tz: "Europe/Warsaw",       label: "Warsaw" },
        { tz: "Europe/London",       label: "London" },
        { tz: "Europe/Berlin",       label: "Berlin" },
        { tz: "America/New_York",    label: "New York" },
        { tz: "America/Los_Angeles", label: "LA" },
        { tz: "Asia/Tokyo",          label: "Tokyo" },
        { tz: "Asia/Seoul",          label: "Seoul" },
        { tz: "Australia/Sydney",    label: "Sydney" }
    ]

    function widgetEnabled(key) {
        return ShellState.isWidgetEnabled(key);
    }

    function widgetSupportsShapes(key) {
        return key !== "wPhoto" && key !== "wCountdown" && key !== "wLyrics" && key !== "wVisualizer";
    }

    function selectedLabel() {
        for (let i = 0; i < catalogItems.length; i++) {
            if (catalogItems[i].key === selKey) return catalogItems[i].label;
        }
        if (ShellState.isPluginWidgetKey(selKey)) {
            const p = PluginManager.pluginByKey(selKey);
            if (p) return p.name;
        }
        return "";
    }

    function hasWorldZone(tz) {
        const list = String(ShellState.wWorldClockZonesCsv || "").split(",").map(s => s.trim()).filter(s => s.length > 0);
        return list.indexOf(tz) >= 0;
    }

    function toggleWorldZone(tz) {
        ShellState.pushDesktopUndo();
        const list = String(ShellState.wWorldClockZonesCsv || "").split(",").map(s => s.trim()).filter(s => s.length > 0);
        const idx = list.indexOf(tz);
        if (idx >= 0) {
            if (list.length <= 1) return;
            list.splice(idx, 1);
        } else {
            if (list.length >= 4) list.shift();
            list.push(tz);
        }
        ShellState.setSetting("wWorldClockZonesCsv", list.join(","));
    }

    function switchTab(tabId) {
        ShellState.studioEditTab = tabId;
        if (tabId === "lockscreen" && ShellState.lockDepthEnabled) {
            ShellState.requestDepthMask(false);
        }
        hud.forceActiveFocus();
    }

    Component.onCompleted: Qt.callLater(() => {
        hud.entered = true;
        hud.forceActiveFocus();
    })

    Keys.onPressed: event => {
        if (event.key === Qt.Key_Escape) {
            if (hud.inputFocused) {
                hud.forceActiveFocus();
            } else {
                ShellState.commitDesktopEditMode();
            }
            event.accepted = true;
            return;
        }
        if (hud.inputFocused) return;

        const ctrl = (event.modifiers & Qt.ControlModifier) !== 0;
        const shift = (event.modifiers & Qt.ShiftModifier) !== 0;
        const alt = (event.modifiers & Qt.AltModifier) !== 0;

        if (ctrl && event.key === Qt.Key_Z) {
            if (shift) ShellState.redoDesktopEdit();
            else ShellState.undoDesktopEdit();
            event.accepted = true;
            return;
        }
        if (ctrl && event.key === Qt.Key_Y) {
            ShellState.redoDesktopEdit();
            event.accepted = true;
            return;
        }
        if (!ctrl && !alt) {
            if (event.key === Qt.Key_1) { hud.switchTab("desktop"); event.accepted = true; return; }
            if (event.key === Qt.Key_2) { hud.switchTab("lockscreen"); event.accepted = true; return; }
            if (event.key === Qt.Key_3) { hud.switchTab("dock"); event.accepted = true; return; }
        }
        if (hud.activeTab === "desktop" && hud.selKey.length > 0) {
            const step = alt ? 1 : (shift ? 24 : 8);
            if (event.key === Qt.Key_Left)  { hud.nudgeRequested(-step, 0); event.accepted = true; return; }
            if (event.key === Qt.Key_Right) { hud.nudgeRequested(step, 0);  event.accepted = true; return; }
            if (event.key === Qt.Key_Up)    { hud.nudgeRequested(0, -step); event.accepted = true; return; }
            if (event.key === Qt.Key_Down)  { hud.nudgeRequested(0, step);  event.accepted = true; return; }
            if (event.key === Qt.Key_Delete || event.key === Qt.Key_Backspace) {
                ShellState.toggleDesktopWidget(hud.selKey, true);
                event.accepted = true;
                return;
            }
        }
    }

    // ---- Top-Left Title & Contextual Hint Pill ----
    Rectangle {
        id: topLeftPill
        anchors.left: parent.left
        anchors.top: parent.top
        anchors.leftMargin: 24
        anchors.topMargin: 16
        implicitWidth: Math.min(parent.width - topRightPill.width - 72, tlRow.implicitWidth + 28)
        implicitHeight: 46
        radius: 23
        color: Theme.panelBg
        border.width: 1
        border.color: Qt.rgba(Theme.fgSurface.r, Theme.fgSurface.g, Theme.fgSurface.b, 0.14)
        clip: true

        MouseArea { anchors.fill: parent }

        opacity: hud.entered ? 1.0 : 0.0
        transform: Translate {
            y: hud.entered ? 0 : -14
            Behavior on y { NumberAnimation { duration: ShellState.animMs(240); easing.type: Easing.OutExpo } }
        }
        Behavior on opacity { NumberAnimation { duration: ShellState.animMs(200); easing.type: Easing.OutCubic } }

        RowLayout {
            id: tlRow
            anchors.verticalCenter: parent.verticalCenter
            anchors.left: parent.left
            anchors.leftMargin: 12
            anchors.right: parent.right
            anchors.rightMargin: 14
            spacing: 11

            Rectangle {
                implicitWidth: 28; implicitHeight: 28; radius: 14
                color: Theme.primaryContainer
                Text {
                    anchors.centerIn: parent
                    text: hud.activeTab === "lockscreen" ? "󰌾" : (hud.activeTab === "dock" ? "󱂬" : "󰇘")
                    font.family: Theme.fontIcon; font.pixelSize: 15; color: Theme.fgPrimaryContainer
                }
            }

            ColumnLayout {
                Layout.fillWidth: true
                spacing: 0
                Text {
                    text: I18n.t("deskEditTitle") + "  ·  " + (
                        hud.activeTab === "lockscreen" ? I18n.t("studioTabLock")
                        : (hud.activeTab === "dock" ? I18n.t("studioTabDock") : I18n.t("studioTabDesktop"))
                    )
                    font.family: Theme.fontUi
                    font.pixelSize: 13
                    font.weight: Font.Bold
                    color: Theme.fgSurface
                    elide: Text.ElideRight
                    Layout.fillWidth: true
                }
                Text {
                    text: hud.activeTab === "lockscreen"
                        ? I18n.t("studioLockHint")
                        : (hud.activeTab === "dock" ? I18n.t("studioDockHint") : I18n.t("deskEditHint"))
                    font.family: Theme.fontMono
                    font.pixelSize: 9
                    color: Theme.fgSurfaceVariant
                    opacity: 0.84
                    elide: Text.ElideRight
                    Layout.fillWidth: true
                }
            }
        }
    }

    // ---- Top-Right Action Bar (Undo / Redo / Grid Snap / Drawer / Reset / Cancel / Done) ----
    Rectangle {
        id: topRightPill
        anchors.right: parent.right
        anchors.top: parent.top
        anchors.rightMargin: 24
        anchors.topMargin: 16
        implicitWidth: trRow.implicitWidth + 16
        implicitHeight: 46
        radius: 23
        color: Theme.panelBg
        border.width: 1
        border.color: Qt.rgba(Theme.fgSurface.r, Theme.fgSurface.g, Theme.fgSurface.b, 0.14)

        MouseArea { anchors.fill: parent }

        opacity: hud.entered ? 1.0 : 0.0
        transform: Translate {
            y: hud.entered ? 0 : -14
            Behavior on y { NumberAnimation { duration: ShellState.animMs(240); easing.type: Easing.OutExpo } }
        }
        Behavior on opacity { NumberAnimation { duration: ShellState.animMs(200); easing.type: Easing.OutCubic } }

        RowLayout {
            id: trRow
            anchors.centerIn: parent
            spacing: 6

            // Undo
            Rectangle {
                implicitWidth: 32; implicitHeight: 32; radius: 16
                color: (ShellState.desktopUndoCount > 0 && undoM.containsMouse) ? Theme.tonalHigh : Theme.tonalMid
                opacity: ShellState.desktopUndoCount > 0 ? 1.0 : 0.38
                Text { anchors.centerIn: parent; text: "󰕌"; font.family: Theme.fontIcon; font.pixelSize: 15; color: Theme.fgSurface }
                MouseArea {
                    id: undoM; anchors.fill: parent; hoverEnabled: true
                    enabled: ShellState.desktopUndoCount > 0
                    cursorShape: Qt.PointingHandCursor
                    onClicked: ShellState.undoDesktopEdit()
                }
            }

            // Redo
            Rectangle {
                implicitWidth: 32; implicitHeight: 32; radius: 16
                color: (ShellState.desktopRedoCount > 0 && redoM.containsMouse) ? Theme.tonalHigh : Theme.tonalMid
                opacity: ShellState.desktopRedoCount > 0 ? 1.0 : 0.38
                Text { anchors.centerIn: parent; text: "󰑎"; font.family: Theme.fontIcon; font.pixelSize: 15; color: Theme.fgSurface }
                MouseArea {
                    id: redoM; anchors.fill: parent; hoverEnabled: true
                    enabled: ShellState.desktopRedoCount > 0
                    cursorShape: Qt.PointingHandCursor
                    onClicked: ShellState.redoDesktopEdit()
                }
            }

            // Snap to Grid Toggle (Desktop tab)
            Rectangle {
                visible: hud.activeTab === "desktop"
                implicitWidth: 32; implicitHeight: 32; radius: 16
                color: ShellState.desktopSnapGrid ? Theme.primaryContainer : (snapM.containsMouse ? Theme.tonalHigh : Theme.tonalMid)
                Text {
                    anchors.centerIn: parent
                    text: "󰋁"
                    font.family: Theme.fontIcon
                    font.pixelSize: 15
                    color: ShellState.desktopSnapGrid ? Theme.fgPrimaryContainer : Theme.fgSurfaceVariant
                }
                MouseArea {
                    id: snapM; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor
                    onClicked: ShellState.desktopSnapGrid = !ShellState.desktopSnapGrid
                }
            }

            // Toggle Inspector Drawer
            Rectangle {
                implicitWidth: 32; implicitHeight: 32; radius: 16
                color: hud.drawerOpen ? Theme.primaryContainer : (drwM.containsMouse ? Theme.tonalHigh : Theme.tonalMid)
                Text {
                    anchors.centerIn: parent
                    text: "󰖲"
                    font.family: Theme.fontIcon
                    font.pixelSize: 15
                    color: hud.drawerOpen ? Theme.fgPrimaryContainer : Theme.fgSurfaceVariant
                }
                MouseArea {
                    id: drwM; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor
                    onClicked: hud.drawerOpen = !hud.drawerOpen
                }
            }

            // Reset Active Tab
            Rectangle {
                implicitWidth: 32; implicitHeight: 32; radius: 16
                color: rstM.containsMouse ? Theme.tonalHigh : Theme.tonalMid
                Text { anchors.centerIn: parent; text: "󰑐"; font.family: Theme.fontIcon; font.pixelSize: 15; color: Theme.fgSurface }
                MouseArea {
                    id: rstM; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor
                    onClicked: ShellState.resetStudioCurrentTab()
                }
            }

            Rectangle { implicitWidth: 1; implicitHeight: 20; color: Theme.tonalHigh }

            // Cancel (reverts entire 3-tab Studio session!)
            Rectangle {
                implicitWidth: canRow.implicitWidth + 20; implicitHeight: 32; radius: 16
                color: canM.containsMouse ? Qt.rgba(Theme.errorColor.r, Theme.errorColor.g, Theme.errorColor.b, 0.22) : Theme.tonalMid
                RowLayout {
                    id: canRow; anchors.centerIn: parent; spacing: 5
                    Text { text: "󰅖"; font.family: Theme.fontIcon; font.pixelSize: 13; color: canM.containsMouse ? Theme.errorColor : Theme.fgSurfaceVariant }
                    Text { text: I18n.t("deskEditCancel"); font.family: Theme.fontUi; font.pixelSize: 12; font.weight: Font.Medium; color: canM.containsMouse ? Theme.errorColor : Theme.fgSurface }
                }
                MouseArea {
                    id: canM; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor
                    onClicked: ShellState.cancelDesktopEditMode()
                }
            }

            // Done (commits & exits Studio Canvas)
            Rectangle {
                implicitWidth: doneRow.implicitWidth + 24; implicitHeight: 32; radius: 16
                color: Theme.primary
                opacity: doneM.containsMouse ? 0.92 : 1.0
                RowLayout {
                    id: doneRow; anchors.centerIn: parent; spacing: 6
                    Text { text: "󰄬"; font.family: Theme.fontIcon; font.pixelSize: 14; color: Theme.contrastInk(Theme.primary) }
                    Text { text: I18n.t("deskEditDone"); font.family: Theme.fontUi; font.pixelSize: 12; font.weight: Font.Bold; color: Theme.contrastInk(Theme.primary) }
                }
                MouseArea {
                    id: doneM; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor
                    onClicked: ShellState.commitDesktopEditMode()
                }
            }
        }
    }

    // ---- Bottom-Center 3-Mode Switcher Pill (Desktop | Lock Screen | Dock) ----
    Rectangle {
        id: bottomSwitcher
        x: Math.round(hud.stageRect.x + (hud.stageRect.width - width) * 0.5)
        anchors.bottom: parent.bottom
        anchors.bottomMargin: 18
        implicitWidth: swRow.implicitWidth + 12
        implicitHeight: 46
        radius: 23
        color: Theme.panelBg
        border.width: 1
        border.color: Qt.rgba(Theme.fgSurface.r, Theme.fgSurface.g, Theme.fgSurface.b, 0.16)

        Behavior on x { NumberAnimation { duration: ShellState.animMs(240); easing.type: Easing.OutExpo } }
        opacity: hud.entered ? 1.0 : 0.0
        transform: Translate {
            y: hud.entered ? 0 : 18
            Behavior on y { NumberAnimation { duration: ShellState.animMs(240); easing.type: Easing.OutExpo } }
        }
        Behavior on opacity { NumberAnimation { duration: ShellState.animMs(200); easing.type: Easing.OutCubic } }

        MouseArea { anchors.fill: parent }

        RowLayout {
            id: swRow
            anchors.centerIn: parent
            spacing: 4

            Repeater {
                model: [
                    { id: "desktop",    icon: "󰖲", label: I18n.t("studioTabDesktop") },
                    { id: "lockscreen", icon: "󰌾", label: I18n.t("studioTabLock") },
                    { id: "dock",       icon: "󱂬", label: I18n.t("studioTabDock") }
                ]

                Rectangle {
                    id: swBtn
                    required property var modelData
                    readonly property bool isCur: hud.activeTab === modelData.id
                    implicitWidth: swBtnRow.implicitWidth + 24
                    implicitHeight: 34
                    radius: 17
                    color: isCur ? Theme.primary : (swM.containsMouse ? Theme.tonalHigh : "transparent")
                    Behavior on color { ColorAnimation { duration: ShellState.animMs(140) } }

                    RowLayout {
                        id: swBtnRow
                        anchors.centerIn: parent
                        spacing: 7
                        Text {
                            text: swBtn.modelData.icon
                            font.family: Theme.fontIcon
                            font.pixelSize: 14
                            color: swBtn.isCur ? Theme.contrastInk(Theme.primary) : Theme.fgSurfaceVariant
                        }
                        Text {
                            text: swBtn.modelData.label
                            font.family: Theme.fontUi
                            font.pixelSize: 12
                            font.weight: swBtn.isCur ? Font.Bold : Font.Medium
                            color: swBtn.isCur ? Theme.contrastInk(Theme.primary) : Theme.fgSurface
                        }
                    }

                    MouseArea {
                        id: swM
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: hud.switchTab(swBtn.modelData.id)
                    }
                }
            }
        }
    }

    // ---- Smart Anti-Overlap Floating Inline Widget Toolbar (Desktop tab only, 1:1 unscaled crisp UI) ----
    Rectangle {
        id: inlineToolbar
        z: 45
        visible: hud.activeTab === "desktop" && hud.selectedRect !== null && hud.selKey.length > 0 && hud.widgetEnabled(hud.selKey)
        implicitWidth: itRow.implicitWidth + 16
        implicitHeight: 38
        radius: 19
        color: Theme.panelBg
        border.width: 1
        border.color: Qt.rgba(Theme.primary.r, Theme.primary.g, Theme.primary.b, 0.42)

        readonly property bool placeAbove: hud.selectedRect
            ? ((hud.selectedRect.y + hud.selectedRect.h) > (hud.stageRect.y + hud.stageRect.height * 0.65))
            : false
        readonly property real rawX: hud.selectedRect
            ? (hud.selectedRect.x + hud.selectedRect.w * 0.5 - width * 0.5)
            : hud.stageRect.x
        readonly property real rawY: hud.selectedRect
            ? (placeAbove ? (hud.selectedRect.y - height - 10) : (hud.selectedRect.y + hud.selectedRect.h + 10))
            : hud.stageRect.y

        x: Math.round(Math.max(hud.stageRect.x + 10, Math.min(hud.stageRect.x + hud.stageRect.width - width - 10, rawX)))
        y: Math.round(Math.max(hud.stageRect.y + 10, Math.min(hud.stageRect.y + hud.stageRect.height - height - 10, rawY)))

        Behavior on x { NumberAnimation { duration: ShellState.animMs(160); easing.type: Easing.OutCubic } }
        Behavior on y { NumberAnimation { duration: ShellState.animMs(160); easing.type: Easing.OutCubic } }

        MouseArea { anchors.fill: parent }

        RowLayout {
            id: itRow
            anchors.centerIn: parent
            spacing: 5

            // Size & Scale readout chip
            Rectangle {
                implicitWidth: dimTxt.implicitWidth + 12; implicitHeight: 24; radius: 12
                color: Theme.tonalMid
                Text {
                    id: dimTxt; anchors.centerIn: parent
                    text: hud.selectedRect
                        ? (hud.selectedRect.rawW + "×" + hud.selectedRect.rawH + " · " + Math.round(ShellState.widgetScale(hud.selKey) * 100) + "%")
                        : ""
                    font.family: Theme.fontMono; font.pixelSize: 9; font.bold: true; color: Theme.primary
                }
            }

            // Quick Shape Buttons (Card / Pill / Flower / Clean)
            Repeater {
                model: hud.widgetSupportsShapes(hud.selKey) ? hud.shapeOptions : []
                Rectangle {
                    id: shPill
                    required property var modelData
                    readonly property bool isSh: ShellState.widgetShape(hud.selKey) === modelData.id
                    implicitWidth: 26; implicitHeight: 26; radius: 13
                    color: isSh ? Theme.primary : (shM.containsMouse ? Theme.tonalHigh : Theme.tonalMid)
                    Text {
                        anchors.centerIn: parent
                        text: shPill.modelData.icon
                        font.family: Theme.fontIcon; font.pixelSize: 12
                        color: shPill.isSh ? Theme.contrastInk(Theme.primary) : Theme.fgSurface
                    }
                    MouseArea {
                        id: shM; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor
                        onClicked: ShellState.setWidgetShape(hud.selKey, shPill.modelData.id, true)
                    }
                }
            }

            Rectangle { implicitWidth: 1; implicitHeight: 16; color: Theme.tonalHigh }

            // Lock / Unlock position button
            Rectangle {
                readonly property bool isLk: ShellState.widgetLocked(hud.selKey)
                implicitWidth: 26; implicitHeight: 26; radius: 13
                color: isLk ? Theme.tertiaryContainer : (lkM.containsMouse ? Theme.tonalHigh : Theme.tonalMid)
                Text {
                    anchors.centerIn: parent
                    text: parent.isLk ? "󰌾" : "󰌿"
                    font.family: Theme.fontIcon; font.pixelSize: 12
                    color: parent.isLk ? Theme.fgTertiaryContainer : Theme.fgSurface
                }
                MouseArea {
                    id: lkM; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor
                    onClicked: ShellState.setWidgetLocked(hud.selKey, !parent.isLk, true)
                }
            }

            // Reset 100% scale
            Rectangle {
                implicitWidth: 34; implicitHeight: 26; radius: 13
                color: itRstM.containsMouse ? Theme.tonalHigh : Theme.tonalMid
                Text { anchors.centerIn: parent; text: "1:1"; font.family: Theme.fontMono; font.pixelSize: 9; font.bold: true; color: Theme.fgSurface }
                MouseArea {
                    id: itRstM; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor
                    onClicked: ShellState.setWidgetScale(hud.selKey, 1.0, true)
                }
            }

            // Remove widget
            Rectangle {
                implicitWidth: 26; implicitHeight: 26; radius: 13
                color: itDelM.containsMouse ? Theme.errorColor : Theme.tonalMid
                Text {
                    anchors.centerIn: parent; text: "󰅖"; font.family: Theme.fontIcon; font.pixelSize: 12
                    color: itDelM.containsMouse ? Theme.contrastInk(Theme.errorColor) : Theme.fgSurface
                }
                MouseArea {
                    id: itDelM; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor
                    onClicked: ShellState.toggleDesktopWidget(hud.selKey, true)
                }
            }
        }
    }

    // ---- Right-Side Contextual 3-Mode Inspector Drawer ----
    Rectangle {
        id: catalogDrawer
        visible: hud.drawerOpen
        anchors.right: parent.right
        anchors.top: topRightPill.bottom
        anchors.bottom: parent.bottom
        anchors.rightMargin: 24
        anchors.topMargin: 14
        anchors.bottomMargin: 18
        width: 304
        radius: 24
        color: Theme.panelBg
        border.width: 1
        border.color: Qt.rgba(Theme.fgSurface.r, Theme.fgSurface.g, Theme.fgSurface.b, 0.14)
        clip: true

        MouseArea { anchors.fill: parent }

        opacity: (hud.entered && hud.drawerOpen) ? 1.0 : 0.0
        transform: Translate {
            x: (hud.entered && hud.drawerOpen) ? 0 : 22
            Behavior on x { NumberAnimation { duration: ShellState.animMs(240); easing.type: Easing.OutExpo } }
        }
        Behavior on opacity { NumberAnimation { duration: ShellState.animMs(190); easing.type: Easing.OutCubic } }

        Flickable {
            anchors.fill: parent
            anchors.margins: 14
            contentWidth: width
            contentHeight: drawerCol.implicitHeight
            clip: true
            boundsBehavior: Flickable.StopAtBounds

            ColumnLayout {
                id: drawerCol
                width: parent.width
                spacing: 12

                // =============================================================
                // TAB 1 INSPECTOR: DESKTOP WIDGETS CATALOG & SELECTED INSPECTOR
                // =============================================================
                ColumnLayout {
                    visible: hud.activeTab === "desktop"
                    Layout.fillWidth: true
                    spacing: 12

                    RowLayout {
                        Layout.fillWidth: true
                        spacing: 8
                        Text { text: "󰖲"; font.family: Theme.fontIcon; font.pixelSize: 16; color: Theme.primary }
                        ColumnLayout {
                            Layout.fillWidth: true
                            spacing: 0
                            Text {
                                text: I18n.t("deskEditCatalogTitle")
                                font.family: Theme.fontUi; font.pixelSize: 13; font.weight: Font.Bold; color: Theme.fgSurface
                            }
                            Text {
                                text: ShellState.activeDesktopWidgetCount + " / " + (13 + (PluginManager.plugins ? PluginManager.plugins.length : 0)) + " " + I18n.t("deskEditActiveSub")
                                font.family: Theme.fontMono; font.pixelSize: 9; color: Theme.fgSurfaceVariant; opacity: 0.78
                            }
                        }
                    }

                    // Desktop Wallpaper Depth Clock quick toggle (seamless Desktop -> LockScreen hero clock!)
                    VitrumToggle {
                        compact: true
                        icon: "󰋫"
                        accentColor: Theme.primary
                        title: I18n.t("deskDepthClockTitle")
                        checked: ShellState.desktopDepthClock && ShellState.lockDepthEnabled
                        onToggled: {
                            ShellState.pushDesktopUndo();
                            if (!ShellState.lockDepthEnabled) {
                                ShellState.setStudioSetting("lockDepthEnabled", true, false);
                                ShellState.setStudioSetting("desktopDepthClock", true, false);
                            } else {
                                ShellState.setStudioSetting("desktopDepthClock", !ShellState.desktopDepthClock, false);
                            }
                        }
                    }

                    // 3-Column Expressive Widget Tile Grid
                    GridLayout {
                        Layout.fillWidth: true
                        columns: 3
                        rowSpacing: 7
                        columnSpacing: 7

                        Repeater {
                            model: hud.catalogItems

                            Rectangle {
                                id: catTile
                                required property var modelData
                                readonly property bool isOn: hud.widgetEnabled(modelData.key)
                                readonly property bool isSel: hud.selKey === modelData.key
                                Layout.fillWidth: true
                                implicitHeight: 62
                                radius: 15
                                color: isOn
                                    ? (isSel ? Theme.primary : Theme.primaryContainer)
                                    : (tileM.containsMouse ? Theme.tonalHigh : Theme.tonalMid)
                                border.width: isSel ? 1.5 : (isOn ? 1 : 0)
                                border.color: isSel ? Theme.fgPrimary : Qt.rgba(Theme.primary.r, Theme.primary.g, Theme.primary.b, 0.45)
                                Behavior on color { ColorAnimation { duration: 110 } }

                                Rectangle {
                                    visible: catTile.isOn
                                    anchors.top: parent.top; anchors.right: parent.right; anchors.margins: 6
                                    width: 6; height: 6; radius: 3
                                    color: catTile.isSel ? Theme.contrastInk(Theme.primary) : Theme.primary
                                }

                                ColumnLayout {
                                    anchors.centerIn: parent
                                    width: parent.width - 8
                                    spacing: 4
                                    Text {
                                        Layout.alignment: Qt.AlignHCenter
                                        text: catTile.modelData.icon
                                        font.family: Theme.fontIcon; font.pixelSize: 19
                                        color: catTile.isOn
                                            ? (catTile.isSel ? Theme.contrastInk(Theme.primary) : Theme.fgPrimaryContainer)
                                            : Theme.fgSurfaceVariant
                                    }
                                    Text {
                                        Layout.fillWidth: true
                                        horizontalAlignment: Text.AlignHCenter
                                        text: catTile.modelData.label
                                        font.family: Theme.fontUi; font.pixelSize: 10
                                        font.weight: catTile.isOn ? Font.DemiBold : Font.Normal
                                        color: catTile.isOn
                                            ? (catTile.isSel ? Theme.contrastInk(Theme.primary) : Theme.fgPrimaryContainer)
                                            : Theme.fgSurface
                                        elide: Text.ElideRight
                                    }
                                }

                                MouseArea {
                                    id: tileM
                                    anchors.fill: parent
                                    hoverEnabled: true
                                    cursorShape: Qt.PointingHandCursor
                                    onClicked: ShellState.toggleDesktopWidget(catTile.modelData.key, true)
                                }
                            }
                        }
                    }

                    // Custom QML Widget Plugins (~/.config/kova/widgets/ + /usr/share/kova/widgets/)
                    ColumnLayout {
                        Layout.fillWidth: true
                        spacing: 7

                        RowLayout {
                            Layout.fillWidth: true
                            spacing: 6
                            Text { text: "󰏖"; font.family: Theme.fontIcon; font.pixelSize: 13; color: Theme.tertiary }
                            Text {
                                text: "Custom Plugins"
                                font.family: Theme.fontUi; font.pixelSize: 11; font.weight: Font.Bold; color: Theme.fgSurface
                                Layout.fillWidth: true
                            }
                            Rectangle {
                                implicitWidth: plgCntLbl.implicitWidth + 10; implicitHeight: 18; radius: 9
                                color: Theme.tonalMid
                                Text {
                                    id: plgCntLbl; anchors.centerIn: parent
                                    text: String(PluginManager.plugins ? PluginManager.plugins.length : 0)
                                    font.family: Theme.fontMono; font.pixelSize: 9; font.bold: true; color: Theme.tertiary
                                }
                            }
                            Rectangle {
                                implicitWidth: 24; implicitHeight: 20; radius: 10
                                color: plgRelM.containsMouse ? Theme.tonalHigh : Theme.tonalMid
                                Text {
                                    anchors.centerIn: parent
                                    text: "󰑐"
                                    font.family: Theme.fontIcon; font.pixelSize: 11
                                    color: PluginManager.scanning ? Theme.primary : Theme.fgSurfaceVariant
                                }
                                MouseArea {
                                    id: plgRelM; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor
                                    onClicked: PluginManager.reload()
                                }
                            }
                        }

                        GridLayout {
                            visible: PluginManager.plugins && PluginManager.plugins.length > 0
                            Layout.fillWidth: true
                            columns: 2
                            rowSpacing: 7
                            columnSpacing: 7

                            Repeater {
                                model: PluginManager.plugins || []

                                Rectangle {
                                    id: plgTile
                                    required property var modelData
                                    readonly property bool isOn: hud.widgetEnabled(modelData.key)
                                    readonly property bool isSel: hud.selKey === modelData.key
                                    Layout.fillWidth: true
                                    implicitHeight: 68
                                    radius: 15
                                    color: isOn
                                        ? (isSel ? Theme.primary : Theme.primaryContainer)
                                        : (plgM.containsMouse ? Theme.tonalHigh : Theme.tonalMid)
                                    border.width: isSel ? 1.5 : (isOn ? 1 : 0)
                                    border.color: isSel ? Theme.fgPrimary : Qt.rgba(Theme.primary.r, Theme.primary.g, Theme.primary.b, 0.45)
                                    Behavior on color { ColorAnimation { duration: 110 } }

                                    Rectangle {
                                        anchors.top: parent.top; anchors.right: parent.right; anchors.margins: 6
                                        implicitWidth: plgTagTxt.implicitWidth + 8; implicitHeight: 14; radius: 7
                                        color: plgTile.isSel
                                            ? Qt.rgba(Theme.contrastInk(Theme.primary).r, Theme.contrastInk(Theme.primary).g, Theme.contrastInk(Theme.primary).b, 0.18)
                                            : Theme.tonalHigh
                                        Text {
                                            id: plgTagTxt; anchors.centerIn: parent
                                            text: "Plugin"
                                            font.family: Theme.fontMono; font.pixelSize: 8; font.bold: true
                                            color: plgTile.isSel ? Theme.contrastInk(Theme.primary) : Theme.tertiary
                                        }
                                    }

                                    ColumnLayout {
                                        anchors.left: parent.left; anchors.right: parent.right; anchors.bottom: parent.bottom
                                        anchors.margins: 8
                                        spacing: 2
                                        Text {
                                            text: plgTile.modelData.icon || "󰏖"
                                            font.family: Theme.fontIcon; font.pixelSize: 16
                                            color: plgTile.isOn
                                                ? (plgTile.isSel ? Theme.contrastInk(Theme.primary) : Theme.fgPrimaryContainer)
                                                : Theme.tertiary
                                        }
                                        Text {
                                            Layout.fillWidth: true
                                            text: plgTile.modelData.name
                                            font.family: Theme.fontUi; font.pixelSize: 10
                                            font.weight: plgTile.isOn ? Font.DemiBold : Font.Medium
                                            color: plgTile.isOn
                                                ? (plgTile.isSel ? Theme.contrastInk(Theme.primary) : Theme.fgPrimaryContainer)
                                                : Theme.fgSurface
                                            elide: Text.ElideRight
                                        }
                                    }

                                    MouseArea {
                                        id: plgM; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor
                                        onClicked: ShellState.toggleDesktopWidget(plgTile.modelData.key, true)
                                    }
                                }
                            }
                        }

                        Rectangle {
                            visible: !PluginManager.plugins || PluginManager.plugins.length === 0
                            Layout.fillWidth: true
                            implicitHeight: plgEmptyLbl.implicitHeight + 14
                            radius: 12
                            color: Theme.tonalLow
                            Text {
                                id: plgEmptyLbl
                                anchors.fill: parent; anchors.margins: 7
                                text: "Drop QML widgets into ~/.config/kova/widgets/<id>/ (see examples/widgets/hello-kova)"
                                font.family: Theme.fontMono; font.pixelSize: 9
                                color: Theme.fgSurfaceVariant; opacity: 0.78
                                wrapMode: Text.Wrap
                            }
                        }
                    }

                    // Selected Widget Detailed Inspector Card
                    Rectangle {
                        visible: hud.selKey.length > 0 && hud.widgetEnabled(hud.selKey)
                        Layout.fillWidth: true
                        implicitHeight: inspCol.implicitHeight + 20
                        radius: 16
                        color: Theme.tonalLow
                        border.width: 1
                        border.color: Qt.rgba(Theme.primary.r, Theme.primary.g, Theme.primary.b, 0.25)

                        ColumnLayout {
                            id: inspCol
                            anchors.left: parent.left; anchors.right: parent.right; anchors.top: parent.top
                            anchors.margins: 10
                            spacing: 9

                            // Header + Scale 100% Reset
                            RowLayout {
                                Layout.fillWidth: true
                                Text {
                                    text: hud.selectedLabel() + "  ·  " + Math.round(ShellState.widgetScale(hud.selKey) * 100) + "%"
                                    font.family: Theme.fontMono; font.pixelSize: 10; font.bold: true; color: Theme.primary
                                    Layout.fillWidth: true
                                }
                                Rectangle {
                                    implicitWidth: rstScLbl.implicitWidth + 12; implicitHeight: 20; radius: 10
                                    color: rstScM.containsMouse ? Theme.tonalHigh : Theme.tonalMid
                                    Text { id: rstScLbl; anchors.centerIn: parent; text: "100%"; font.family: Theme.fontMono; font.pixelSize: 9; color: Theme.fgSurface }
                                    MouseArea {
                                        id: rstScM; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor
                                        onClicked: ShellState.setWidgetScale(hud.selKey, 1.0, true)
                                    }
                                }
                            }

                            // Custom Plugin Metadata Summary (shown when a plugin widget is selected)
                            ColumnLayout {
                                readonly property var selPlugin: ShellState.isPluginWidgetKey(hud.selKey) ? PluginManager.pluginByKey(hud.selKey) : null
                                visible: selPlugin !== null
                                Layout.fillWidth: true
                                spacing: 2

                                Text {
                                    text: parent.selPlugin
                                        ? ("v" + parent.selPlugin.version + (parent.selPlugin.author ? ("  ·  " + parent.selPlugin.author) : "") + "  ·  " + parent.selPlugin.source)
                                        : ""
                                    font.family: Theme.fontMono; font.pixelSize: 9; color: Theme.tertiary
                                    elide: Text.ElideRight; Layout.fillWidth: true
                                }
                                Text {
                                    visible: text.length > 0
                                    text: parent.selPlugin ? String(parent.selPlugin.description || "") : ""
                                    font.family: Theme.fontUi; font.pixelSize: 10; color: Theme.fgSurfaceVariant
                                    wrapMode: Text.Wrap; Layout.fillWidth: true
                                }
                            }

                            // Scale Slider (70% .. 165%)
                            Item {
                                Layout.fillWidth: true; implicitHeight: 22
                                readonly property real normVal: Math.max(0.0, Math.min(1.0, (ShellState.widgetScale(hud.selKey) - 0.70) / 0.95))
                                Rectangle {
                                    anchors.verticalCenter: parent.verticalCenter; anchors.left: parent.left; anchors.right: parent.right
                                    height: 6; radius: 3; color: Theme.tonalHigh
                                    Rectangle { anchors.left: parent.left; anchors.top: parent.top; anchors.bottom: parent.bottom; width: parent.width * parent.parent.normVal; radius: 3; color: Theme.primary }
                                }
                                Rectangle {
                                    anchors.verticalCenter: parent.verticalCenter
                                    x: Math.max(0, Math.min(parent.width - width, parent.width * parent.normVal - width * 0.5))
                                    width: 14; height: 14; radius: 7; color: Theme.primary; border.width: 2; border.color: Theme.contrastInk(Theme.primary)
                                }
                                MouseArea {
                                    anchors.fill: parent; cursorShape: Qt.PointingHandCursor
                                    function applyAt(mx) {
                                        const frac = Math.max(0.0, Math.min(1.0, mx / Math.max(1, width)));
                                        const sc = Math.round((0.70 + frac * 0.95) * 20) / 20;
                                        ShellState.setWidgetScale(hud.selKey, sc, false);
                                    }
                                    onPressed: mouse => { ShellState.pushDesktopUndo(); applyAt(mouse.x); }
                                    onPositionChanged: mouse => { if (pressed) applyAt(mouse.x); }
                                }
                            }

                            // Widget Shape Selector (Card / Pill / Flower / Clean)
                            ColumnLayout {
                                visible: hud.widgetSupportsShapes(hud.selKey)
                                Layout.fillWidth: true
                                spacing: 5

                                Text {
                                    text: I18n.t("studioShapeLbl")
                                    font.family: Theme.fontUi; font.pixelSize: 10; font.weight: Font.Medium; color: Theme.fgSurfaceVariant
                                }

                                GridLayout {
                                    Layout.fillWidth: true
                                    columns: 2
                                    rowSpacing: 5
                                    columnSpacing: 5

                                    Repeater {
                                        model: hud.shapeOptions
                                        Rectangle {
                                            id: shCard
                                            required property var modelData
                                            readonly property bool act: ShellState.widgetShape(hud.selKey) === modelData.id
                                            Layout.fillWidth: true; implicitHeight: 28; radius: 12
                                            color: act ? Theme.primary : (shCardM.containsMouse ? Theme.tonalHigh : Theme.tonalMid)
                                            RowLayout {
                                                anchors.centerIn: parent; spacing: 5
                                                Text { text: shCard.modelData.icon; font.family: Theme.fontIcon; font.pixelSize: 11; color: shCard.act ? Theme.contrastInk(Theme.primary) : Theme.primary }
                                                Text { text: shCard.modelData.label; font.family: Theme.fontUi; font.pixelSize: 10; font.weight: shCard.act ? Font.Bold : Font.Medium; color: shCard.act ? Theme.contrastInk(Theme.primary) : Theme.fgSurface }
                                            }
                                            MouseArea {
                                                id: shCardM; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor
                                                onClicked: ShellState.setWidgetShape(hud.selKey, shCard.modelData.id, true)
                                            }
                                        }
                                    }
                                }
                            }

                            // Widget Backdrop Opacity Slider (0% .. 100%)
                            ColumnLayout {
                                visible: hud.widgetSupportsShapes(hud.selKey) && ShellState.widgetShape(hud.selKey) !== "frameless"
                                Layout.fillWidth: true
                                spacing: 4
                                readonly property real curOp: {
                                    const v = ShellState.widgetBgOpacity(hud.selKey);
                                    return v >= 0 ? v : Theme.surfaceAlpha;
                                }

                                RowLayout {
                                    Layout.fillWidth: true
                                    Text {
                                        text: I18n.t("studioOpacityLbl") + "  ·  " + Math.round(parent.parent.curOp * 100) + "%"
                                        font.family: Theme.fontUi; font.pixelSize: 10; font.weight: Font.Medium; color: Theme.fgSurfaceVariant
                                        Layout.fillWidth: true
                                    }
                                    Rectangle {
                                        visible: ShellState.widgetBgOpacity(hud.selKey) >= 0
                                        implicitWidth: opRstL.implicitWidth + 10; implicitHeight: 18; radius: 9
                                        color: Theme.tonalMid
                                        Text { id: opRstL; anchors.centerIn: parent; text: "Auto"; font.family: Theme.fontMono; font.pixelSize: 9; color: Theme.fgSurface }
                                        MouseArea {
                                            anchors.fill: parent; cursorShape: Qt.PointingHandCursor
                                            onClicked: ShellState.setWidgetBgOpacity(hud.selKey, -1, true)
                                        }
                                    }
                                }

                                Item {
                                    Layout.fillWidth: true; implicitHeight: 20
                                    readonly property real normVal: Math.max(0.0, Math.min(1.0, parent.curOp))
                                    Rectangle {
                                        anchors.verticalCenter: parent.verticalCenter; anchors.left: parent.left; anchors.right: parent.right
                                        height: 5; radius: 2.5; color: Theme.tonalHigh
                                        Rectangle { anchors.left: parent.left; anchors.top: parent.top; anchors.bottom: parent.bottom; width: parent.width * parent.parent.normVal; radius: 2.5; color: Theme.tertiary }
                                    }
                                    Rectangle {
                                        anchors.verticalCenter: parent.verticalCenter
                                        x: Math.max(0, Math.min(parent.width - width, parent.width * parent.normVal - width * 0.5))
                                        width: 12; height: 12; radius: 6; color: Theme.tertiary; border.width: 2; border.color: Theme.contrastInk(Theme.tertiary)
                                    }
                                    MouseArea {
                                        anchors.fill: parent; cursorShape: Qt.PointingHandCursor
                                        function applyOp(mx) {
                                            const frac = Math.max(0.0, Math.min(1.0, mx / Math.max(1, width)));
                                            ShellState.setWidgetBgOpacity(hud.selKey, Math.round(frac * 20) / 20, false);
                                        }
                                        onPressed: mouse => { ShellState.pushDesktopUndo(); applyOp(mouse.x); }
                                        onPositionChanged: mouse => { if (pressed) applyOp(mouse.x); }
                                    }
                                }
                            }

                            // Lock Position Toggle Chip
                            Rectangle {
                                readonly property bool isLk: ShellState.widgetLocked(hud.selKey)
                                Layout.fillWidth: true; implicitHeight: 30; radius: 12
                                color: isLk ? Theme.tertiaryContainer : (inspLkM.containsMouse ? Theme.tonalHigh : Theme.tonalMid)
                                RowLayout {
                                    anchors.centerIn: parent; spacing: 6
                                    Text { text: parent.parent.isLk ? "󰌾" : "󰌿"; font.family: Theme.fontIcon; font.pixelSize: 12; color: parent.parent.isLk ? Theme.fgTertiaryContainer : Theme.fgSurfaceVariant }
                                    Text {
                                        text: parent.parent.isLk ? I18n.t("studioUnlockWidget") : I18n.t("studioLockWidget")
                                        font.family: Theme.fontUi; font.pixelSize: 11; font.weight: Font.Medium
                                        color: parent.parent.isLk ? Theme.fgTertiaryContainer : Theme.fgSurface
                                    }
                                }
                                MouseArea {
                                    id: inspLkM; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor
                                    onClicked: ShellState.setWidgetLocked(hud.selKey, !parent.isLk, true)
                                }
                            }

                            // Photo Frame quick image picker strip
                            ColumnLayout {
                                visible: hud.selKey === "wPhoto"
                                Layout.fillWidth: true
                                spacing: 6

                                RowLayout {
                                    Layout.fillWidth: true
                                    Text {
                                        text: I18n.t("wPhotoPickLbl")
                                        font.family: Theme.fontUi; font.pixelSize: 10; font.weight: Font.Medium; color: Theme.fgSurfaceVariant
                                        Layout.fillWidth: true
                                    }
                                    Rectangle {
                                        implicitWidth: useWallLbl.implicitWidth + 12; implicitHeight: 20; radius: 10
                                        color: ShellState.wPhotoPath === "" ? Theme.primary : Theme.tonalMid
                                        Text {
                                            id: useWallLbl; anchors.centerIn: parent; text: I18n.t("wPhotoUseWall")
                                            font.family: Theme.fontMono; font.pixelSize: 9; font.bold: true
                                            color: ShellState.wPhotoPath === "" ? Theme.contrastInk(Theme.primary) : Theme.fgSurface
                                        }
                                        MouseArea {
                                            anchors.fill: parent; cursorShape: Qt.PointingHandCursor
                                            onClicked: ShellState.setStudioSetting("wPhotoPath", "", true)
                                        }
                                    }
                                }

                                Flickable {
                                    Layout.fillWidth: true; implicitHeight: 46
                                    contentWidth: photoRow.implicitWidth; contentHeight: 46; clip: true
                                    Row {
                                        id: photoRow; spacing: 6
                                        Repeater {
                                            model: (hud.activeTab === "desktop" && hud.selKey === "wPhoto") ? ShellState.wallpapers.slice(0, 14) : []
                                            Rectangle {
                                                id: phThumb
                                                required property string modelData
                                                readonly property bool isCur: ShellState.wPhotoPath === modelData
                                                width: 44; height: 44; radius: 10; clip: true; color: Theme.tonalMid
                                                border.width: isCur ? 2 : 0; border.color: Theme.primary
                                                Image {
                                                    anchors.fill: parent; anchors.margins: phThumb.isCur ? 2 : 0
                                                    source: "file://" + encodeURI(phThumb.modelData)
                                                    fillMode: Image.PreserveAspectCrop; asynchronous: true; cache: false
                                                    sourceSize.width: 96; sourceSize.height: 96
                                                }
                                                MouseArea {
                                                    anchors.fill: parent; cursorShape: Qt.PointingHandCursor
                                                    onClicked: ShellState.setStudioSetting("wPhotoPath", phThumb.modelData, true)
                                                }
                                            }
                                        }
                                    }
                                }
                            }

                            // Countdown quick inline editor
                            ColumnLayout {
                                visible: hud.selKey === "wCountdown"
                                Layout.fillWidth: true; spacing: 6

                                Rectangle {
                                    Layout.fillWidth: true; implicitHeight: 30; radius: 10; color: Theme.tonalMid
                                    border.width: cdTitleIn.activeFocus ? 1.5 : 0; border.color: Theme.primary
                                    TextInput {
                                        id: cdTitleIn
                                        anchors.fill: parent; anchors.leftMargin: 10; anchors.rightMargin: 10
                                        verticalAlignment: TextInput.AlignVCenter
                                        font.family: Theme.fontUi; font.pixelSize: 11; color: Theme.fgSurface
                                        clip: true
                                        Binding on text { value: ShellState.wCountdownTitle; when: !cdTitleIn.activeFocus }
                                        onEditingFinished: if (text !== ShellState.wCountdownTitle) ShellState.setStudioSetting("wCountdownTitle", text, true)
                                        Keys.onReturnPressed: hud.forceActiveFocus()
                                        Text {
                                            anchors.verticalCenter: parent.verticalCenter
                                            text: I18n.t("wCountdownTitlePh"); font: parent.font; color: Theme.fgSurfaceVariant; opacity: 0.58
                                            visible: parent.text.length === 0
                                        }
                                    }
                                }

                                Rectangle {
                                    Layout.fillWidth: true; implicitHeight: 30; radius: 10; color: Theme.tonalMid
                                    border.width: cdDateIn.activeFocus ? 1.5 : 0; border.color: Theme.primary
                                    TextInput {
                                        id: cdDateIn
                                        anchors.fill: parent; anchors.leftMargin: 10; anchors.rightMargin: 10
                                        verticalAlignment: TextInput.AlignVCenter
                                        font.family: Theme.fontMono; font.pixelSize: 11; color: Theme.fgSurface
                                        clip: true
                                        Binding on text { value: ShellState.wCountdownDate; when: !cdDateIn.activeFocus }
                                        onEditingFinished: if (text !== ShellState.wCountdownDate) ShellState.setStudioSetting("wCountdownDate", text, true)
                                        Keys.onReturnPressed: hud.forceActiveFocus()
                                        Text {
                                            anchors.verticalCenter: parent.verticalCenter
                                            text: "YYYY-MM-DD"; font: parent.font; color: Theme.fgSurfaceVariant; opacity: 0.58
                                            visible: parent.text.length === 0
                                        }
                                    }
                                }
                            }

                            // World Clock quick city toggles
                            Flow {
                                visible: hud.selKey === "wWorldClock"
                                Layout.fillWidth: true; spacing: 5
                                Repeater {
                                    model: hud.worldCityPresets
                                    Rectangle {
                                        id: wcChip
                                        required property var modelData
                                        readonly property bool activeTz: hud.hasWorldZone(modelData.tz)
                                        implicitWidth: wcLbl.implicitWidth + 14; implicitHeight: 24; radius: 12
                                        color: activeTz ? Theme.primary : Theme.tonalMid
                                        Text {
                                            id: wcLbl; anchors.centerIn: parent; text: wcChip.modelData.label
                                            font.family: Theme.fontUi; font.pixelSize: 10
                                            font.weight: wcChip.activeTz ? Font.Bold : Font.Normal
                                            color: wcChip.activeTz ? Theme.contrastInk(Theme.primary) : Theme.fgSurface
                                        }
                                        MouseArea {
                                            anchors.fill: parent; cursorShape: Qt.PointingHandCursor
                                            onClicked: hud.toggleWorldZone(wcChip.modelData.tz)
                                        }
                                    }
                                }
                            }
                        }
                    }
                }

                // =============================================================
                // TAB 2 INSPECTOR: LOCK SCREEN LIVE CONFIGURATOR
                // =============================================================
                ColumnLayout {
                    visible: hud.activeTab === "lockscreen"
                    Layout.fillWidth: true
                    spacing: 10

                    RowLayout {
                        Layout.fillWidth: true; spacing: 8
                        Text { text: "󰌾"; font.family: Theme.fontIcon; font.pixelSize: 16; color: Theme.primary }
                        Text {
                            text: I18n.t("studioTabLock")
                            font.family: Theme.fontUi; font.pixelSize: 13; font.weight: Font.Bold; color: Theme.fgSurface
                            Layout.fillWidth: true
                        }
                        Rectangle {
                            implicitWidth: lkTestRow.implicitWidth + 16; implicitHeight: 24; radius: 12
                            color: Theme.primaryContainer
                            RowLayout {
                                id: lkTestRow; anchors.centerIn: parent; spacing: 4
                                Text { text: "󰌾"; font.family: Theme.fontIcon; font.pixelSize: 10; color: Theme.fgPrimaryContainer }
                                Text { text: I18n.t("lockPreviewBtn"); font.family: Theme.fontUi; font.pixelSize: 10; font.weight: Font.Bold; color: Theme.fgPrimaryContainer }
                            }
                            MouseArea {
                                anchors.fill: parent; cursorShape: Qt.PointingHandCursor
                                onClicked: { ShellState.commitDesktopEditMode(); ShellState.lockScreen(); }
                            }
                        }
                    }

                    // Depth Mode, Desktop Depth Clock & Ambient Stage toggles
                    VitrumToggle {
                        compact: true; icon: "󰋫"; accentColor: Theme.primary
                        title: I18n.t("lockDepthTitle")
                        checked: ShellState.lockDepthEnabled
                        onToggled: ShellState.setStudioSetting("lockDepthEnabled", !ShellState.lockDepthEnabled, true)
                    }

                    VitrumToggle {
                        visible: ShellState.lockDepthEnabled
                        compact: true; icon: "󰥔"; accentColor: Theme.secondary
                        title: I18n.t("deskDepthClockTitle")
                        checked: ShellState.desktopDepthClock
                        onToggled: ShellState.setStudioSetting("desktopDepthClock", !ShellState.desktopDepthClock, true)
                    }

                    VitrumToggle {
                        compact: true; icon: "󰖔"; accentColor: Theme.tertiary
                        title: I18n.t("lockAmbientTitle")
                        checked: ShellState.lockAmbientStage
                        onToggled: ShellState.setStudioSetting("lockAmbientStage", !ShellState.lockAmbientStage, true)
                    }

                    // Depth Mask Regenerate row
                    RowLayout {
                        visible: ShellState.lockDepthEnabled
                        Layout.fillWidth: true; spacing: 6
                        Rectangle {
                            Layout.fillWidth: true; implicitHeight: 28; radius: 12
                            color: Theme.tonalMid
                            RowLayout {
                                anchors.centerIn: parent; spacing: 6
                                Text { text: "󰑐"; font.family: Theme.fontIcon; font.pixelSize: 12; color: Theme.primary }
                                Text {
                                    text: ShellState.lockDepthGenerating ? I18n.t("lockDepthGenerating") : I18n.t("lockDepthRegen")
                                    font.family: Theme.fontUi; font.pixelSize: 11; font.weight: Font.Medium; color: Theme.fgSurface
                                }
                            }
                            MouseArea {
                                anchors.fill: parent; enabled: !ShellState.lockDepthGenerating; cursorShape: Qt.PointingHandCursor
                                onClicked: ShellState.requestDepthMask(true)
                            }
                        }
                    }

                    // Clock Style (5 Expressive Typography Styles)
                    ColumnLayout {
                        Layout.fillWidth: true; spacing: 5
                        Text { text: I18n.t("lockClockStyleLbl"); font.family: Theme.fontUi; font.pixelSize: 10; font.weight: Font.Medium; color: Theme.fgSurfaceVariant }
                        Flow {
                            Layout.fillWidth: true
                            spacing: 5
                            Repeater {
                                model: [
                                    { id: "ios26",      label: I18n.t("lockClockIos26") },
                                    { id: "horizontal", label: I18n.t("lockClockHoriz") },
                                    { id: "stacked",    label: I18n.t("lockClockStack") },
                                    { id: "minimal",    label: I18n.t("lockClockMin") },
                                    { id: "hairline",   label: I18n.t("lockClockHairline") },
                                    { id: "poster",     label: I18n.t("lockClockPoster") }
                                ]
                                Rectangle {
                                    id: csChip
                                    required property var modelData
                                    readonly property bool act: ShellState.lockClockStyle === modelData.id
                                    implicitWidth: csLbl.implicitWidth + 16; implicitHeight: 26; radius: 13
                                    color: act ? Theme.primary : (csM.containsMouse ? Theme.tonalHigh : Theme.tonalMid)
                                    Text {
                                        id: csLbl; anchors.centerIn: parent; text: csChip.modelData.label
                                        font.family: Theme.fontUi; font.pixelSize: 10; font.weight: csChip.act ? Font.Bold : Font.Medium
                                        color: csChip.act ? Theme.contrastInk(Theme.primary) : Theme.fgSurface
                                    }
                                    MouseArea {
                                        id: csM; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor
                                        onClicked: ShellState.setStudioSetting("lockClockStyle", csChip.modelData.id, true)
                                    }
                                }
                            }
                        }
                    }

                    // Big Clock iOS 26 Visual "12" Font & Tapered Weight Picker
                    ClockFontPicker {
                        Layout.fillWidth: true
                        compact: true
                        recordUndo: true
                    }

                    // Depth Mode Sliders (Clock Y, Size, Sensitivity)
                    ColumnLayout {
                        visible: ShellState.lockDepthEnabled
                        Layout.fillWidth: true; spacing: 8

                        SettingSlider {
                            Layout.fillWidth: true; icon: "󰁝"; label: I18n.t("lockDepthClockYLbl")
                            from: 0.04; to: 0.42; step: 0.01; isPercent: true
                            value: ShellState.lockDepthClockY
                            onDragStarted: ShellState.pushDesktopUndo()
                            onChangedValue: v => ShellState.setStudioSetting("lockDepthClockY", v, false)
                        }
                        SettingSlider {
                            Layout.fillWidth: true; icon: "󰥔"; label: I18n.t("lockDepthClockSizeLbl")
                            from: 110; to: 260; step: 4; suffix: " px"
                            value: ShellState.lockDepthClockSize
                            onDragStarted: ShellState.pushDesktopUndo()
                            onChangedValue: v => ShellState.setStudioSetting("lockDepthClockSize", Math.round(v), false)
                        }
                        SettingSlider {
                            visible: ShellState.lockClockStyle === "ios26"
                            Layout.fillWidth: true; icon: "󰡎"; label: I18n.t("lockDepthStretchLbl")
                            from: 1.20; to: 2.60; step: 0.05; suffix: "×"
                            value: ShellState.lockDepthStretch
                            onDragStarted: ShellState.pushDesktopUndo()
                            onChangedValue: v => ShellState.setStudioSetting("lockDepthStretch", v, false)
                        }
                        SettingSlider {
                            Layout.fillWidth: true; icon: "󰗜"; label: I18n.t("lockDepthSensLbl")
                            from: 0.20; to: 0.85; step: 0.05; isPercent: true
                            value: ShellState.lockDepthSensitivity
                            onDragStarted: ShellState.pushDesktopUndo()
                            onChangedValue: v => ShellState.setStudioSetting("lockDepthSensitivity", v, false)
                        }
                    }

                    // Classic Mode Controls (Position, Size, Blur, Dim)
                    ColumnLayout {
                        visible: !ShellState.lockDepthEnabled
                        Layout.fillWidth: true; spacing: 8

                        SegmentedControl {
                            compact: true
                            model: [
                                { id: "top",    label: I18n.t("lockPosTop") },
                                { id: "center", label: I18n.t("lockPosCenter") },
                                { id: "bottom", label: I18n.t("lockPosBottom") }
                            ]
                            currentValue: ShellState.lockClockPosition
                            onSelected: id => ShellState.setStudioSetting("lockClockPosition", id, true)
                        }
                        SettingSlider {
                            Layout.fillWidth: true; icon: "󰥔"; label: I18n.t("lockClockSizeLbl")
                            from: 64; to: 144; step: 4; suffix: " px"
                            value: ShellState.lockClockSize
                            onDragStarted: ShellState.pushDesktopUndo()
                            onChangedValue: v => ShellState.setStudioSetting("lockClockSize", Math.round(v), false)
                        }
                        SettingSlider {
                            Layout.fillWidth: true; icon: "󰂵"; label: I18n.t("lockBlurLbl")
                            from: 0.0; to: 1.0; step: 0.05; isPercent: true
                            value: ShellState.lockBlurStrength
                            onDragStarted: ShellState.pushDesktopUndo()
                            onChangedValue: v => ShellState.setStudioSetting("lockBlurStrength", v, false)
                        }
                        SettingSlider {
                            Layout.fillWidth: true; icon: "󰖔"; label: I18n.t("lockDimLbl")
                            from: 0.10; to: 0.75; step: 0.05; isPercent: true
                            value: ShellState.lockDimAmount
                            onDragStarted: ShellState.pushDesktopUndo()
                            onChangedValue: v => ShellState.setStudioSetting("lockDimAmount", v, false)
                        }
                    }

                    // Date format
                    ColumnLayout {
                        Layout.fillWidth: true; spacing: 4
                        Text { text: I18n.t("lockDateFmtLbl"); font.family: Theme.fontUi; font.pixelSize: 10; font.weight: Font.Medium; color: Theme.fgSurfaceVariant }
                        SegmentedControl {
                            compact: true
                            model: [
                                { id: "full",    label: I18n.t("lockDateFull") },
                                { id: "short",   label: I18n.t("lockDateShort") },
                                { id: "iso",     label: "ISO" },
                                { id: "numeric", label: "DD/MM" }
                            ]
                            currentValue: ShellState.lockDateFormat
                            onSelected: id => ShellState.setStudioSetting("lockDateFormat", id, true)
                        }
                    }

                    // Visibility Chips
                    GridLayout {
                        Layout.fillWidth: true; columns: 2; rowSpacing: 5; columnSpacing: 5
                        VitrumToggle { compact: true; icon: "󰝚"; title: I18n.t("lockShowMediaLbl"); checked: ShellState.lockShowMedia; onToggled: ShellState.setStudioSetting("lockShowMedia", !ShellState.lockShowMedia, true) }
                        VitrumToggle { compact: true; icon: "󰖐"; accentColor: Theme.tertiary; title: I18n.t("lockShowWeatherLbl"); checked: ShellState.lockShowWeather; onToggled: ShellState.setStudioSetting("lockShowWeather", !ShellState.lockShowWeather, true) }
                        VitrumToggle { compact: true; icon: "󰁹"; title: I18n.t("lockShowBatteryLbl"); checked: ShellState.lockShowBattery; onToggled: ShellState.setStudioSetting("lockShowBattery", !ShellState.lockShowBattery, true) }
                        VitrumToggle { compact: true; icon: "󰀄"; accentColor: Theme.secondary; title: I18n.t("lockShowAvatarLbl"); checked: ShellState.lockShowAvatar; onToggled: ShellState.setStudioSetting("lockShowAvatar", !ShellState.lockShowAvatar, true) }
                    }

                    // Custom Greeting Input
                    Rectangle {
                        Layout.fillWidth: true; implicitHeight: 32; radius: 12; color: Theme.tonalMid
                        border.width: lkGreetIn.activeFocus ? 1.5 : 0; border.color: Theme.primary
                        TextInput {
                            id: lkGreetIn
                            anchors.fill: parent; anchors.leftMargin: 10; anchors.rightMargin: 10
                            verticalAlignment: TextInput.AlignVCenter
                            font.family: Theme.fontUi; font.pixelSize: 11; color: Theme.fgSurface
                            clip: true
                            Binding on text { value: ShellState.lockGreeting; when: !lkGreetIn.activeFocus }
                            onEditingFinished: if (text !== ShellState.lockGreeting) ShellState.setStudioSetting("lockGreeting", text, true)
                            Keys.onReturnPressed: hud.forceActiveFocus()
                            Text {
                                anchors.verticalCenter: parent.verticalCenter
                                text: I18n.t("lockGreetingPh"); font: parent.font; color: Theme.fgSurfaceVariant; opacity: 0.58
                                visible: parent.text.length === 0
                            }
                        }
                    }
                }

                // =============================================================
                // TAB 3 INSPECTOR: DOCK & PINNED APPS LIVE CONFIGURATOR
                // =============================================================
                ColumnLayout {
                    visible: hud.activeTab === "dock"
                    Layout.fillWidth: true
                    spacing: 10

                    RowLayout {
                        Layout.fillWidth: true; spacing: 8
                        Text { text: "󱂬"; font.family: Theme.fontIcon; font.pixelSize: 16; color: Theme.primary }
                        Text {
                            text: I18n.t("studioTabDock")
                            font.family: Theme.fontUi; font.pixelSize: 13; font.weight: Font.Bold; color: Theme.fgSurface
                            Layout.fillWidth: true
                        }
                    }

                    SegmentedControl {
                        compact: true
                        model: [
                            { id: "auto",     label: I18n.t("setDockAuto") },
                            { id: "autohide", label: I18n.t("setDockHide") },
                            { id: "always",   label: I18n.t("setDockAlways") }
                        ]
                        currentValue: ShellState.dockMode
                        onSelected: id => ShellState.setStudioSetting("dockMode", id, true)
                    }

                    SegmentedControl {
                        compact: true
                        model: [
                            { id: "auto",     label: I18n.t("setDockStyleAuto") },
                            { id: "sculpted", label: I18n.t("barStyleCrown") },
                            { id: "floating", label: I18n.t("barStyleFloating") }
                        ]
                        currentValue: ShellState.dockStyle
                        onSelected: id => ShellState.setStudioSetting("dockStyle", id, true)
                    }

                    SettingSlider {
                        Layout.fillWidth: true; icon: "󰀻"; label: I18n.t("setDockIconSize")
                        from: 34; to: 54; step: 2; suffix: " px"
                        value: ShellState.dockIconSize
                        onDragStarted: ShellState.pushDesktopUndo()
                        onChangedValue: v => ShellState.setStudioSetting("dockIconSize", Math.round(v), false)
                    }

                    VitrumToggle { compact: true; icon: "󰀻"; title: I18n.t("setDockUtilities"); checked: ShellState.dockShowUtilities; onToggled: ShellState.setStudioSetting("dockShowUtilities", !ShellState.dockShowUtilities, true) }
                    VitrumToggle { compact: true; icon: "󱂬"; title: I18n.t("setDockShowRunning"); checked: ShellState.dockShowRunningUnpinned; onToggled: ShellState.setStudioSetting("dockShowRunningUnpinned", !ShellState.dockShowRunningUnpinned, true) }
                    VitrumToggle { compact: true; icon: "󰍉"; title: I18n.t("setDockLivePreviews"); checked: ShellState.dockLivePreviews; onToggled: ShellState.setStudioSetting("dockLivePreviews", !ShellState.dockLivePreviews, true) }
                    VitrumToggle { compact: true; icon: "󰍹"; title: I18n.t("setDockAllMonitors"); checked: ShellState.dockAllMonitors; onToggled: ShellState.setStudioSetting("dockAllMonitors", !ShellState.dockAllMonitors, true) }

                    // Pinned Apps Reorder List
                    Text {
                        text: I18n.t("studioDockAppsTitle") + " (" + ShellState.dockApps.length + ")"
                        font.family: Theme.fontUi; font.pixelSize: 11; font.weight: Font.Bold; color: Theme.primary
                        Layout.topMargin: 4
                    }

                    ColumnLayout {
                        Layout.fillWidth: true
                        spacing: 5

                        Repeater {
                            model: ShellState.dockApps
                            Rectangle {
                                id: dkAppRow
                                required property var modelData
                                required property int index
                                Layout.fillWidth: true; implicitHeight: 34; radius: 12
                                color: Theme.tonalMid

                                RowLayout {
                                    anchors.fill: parent; anchors.leftMargin: 10; anchors.rightMargin: 6; spacing: 6
                                    Text {
                                        text: dkAppRow.modelData.name || dkAppRow.modelData.match || "?"
                                        font.family: Theme.fontUi; font.pixelSize: 11; font.weight: Font.Medium; color: Theme.fgSurface
                                        elide: Text.ElideRight; Layout.fillWidth: true
                                    }
                                    Rectangle {
                                        implicitWidth: 22; implicitHeight: 22; radius: 11
                                        color: upM.containsMouse ? Theme.tonalHigh : "transparent"
                                        opacity: dkAppRow.index > 0 ? 1.0 : 0.30
                                        Text { anchors.centerIn: parent; text: "󰁍"; font.family: Theme.fontIcon; font.pixelSize: 11; color: Theme.fgSurface }
                                        MouseArea {
                                            id: upM; anchors.fill: parent; hoverEnabled: true; enabled: dkAppRow.index > 0; cursorShape: Qt.PointingHandCursor
                                            onClicked: { ShellState.pushDesktopUndo(); ShellState.moveDockApp(dkAppRow.index, -1); }
                                        }
                                    }
                                    Rectangle {
                                        implicitWidth: 22; implicitHeight: 22; radius: 11
                                        color: dnM.containsMouse ? Theme.tonalHigh : "transparent"
                                        opacity: dkAppRow.index < ShellState.dockApps.length - 1 ? 1.0 : 0.30
                                        Text { anchors.centerIn: parent; text: "󰁔"; font.family: Theme.fontIcon; font.pixelSize: 11; color: Theme.fgSurface }
                                        MouseArea {
                                            id: dnM; anchors.fill: parent; hoverEnabled: true; enabled: dkAppRow.index < ShellState.dockApps.length - 1; cursorShape: Qt.PointingHandCursor
                                            onClicked: { ShellState.pushDesktopUndo(); ShellState.moveDockApp(dkAppRow.index, 1); }
                                        }
                                    }
                                    Rectangle {
                                        implicitWidth: 22; implicitHeight: 22; radius: 11
                                        color: unpM.containsMouse ? Theme.errorColor : "transparent"
                                        Text { anchors.centerIn: parent; text: "󰅖"; font.family: Theme.fontIcon; font.pixelSize: 11; color: unpM.containsMouse ? Theme.contrastInk(Theme.errorColor) : Theme.fgSurfaceVariant }
                                        MouseArea {
                                            id: unpM; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor
                                            onClicked: { ShellState.pushDesktopUndo(); ShellState.unpinDockApp(dkAppRow.index); }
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
