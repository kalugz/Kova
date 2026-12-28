import QtQuick
import QtQuick.Layouts
import "../services"

// Kova Lazy-Loaded Visual Desktop Edit Mode HUD (0 MB RAM when desktopEditMode === false)
// Top action bar (Undo / Redo / Grid Snap / Reset / Cancel / Done) + Right-side 13-widget catalog & inline inspector
FocusScope {
    id: hud
    anchors.fill: parent
    focus: true

    signal nudgeRequested(int dxPx, int dyPx)

    property bool entered: false
    property bool drawerOpen: true
    readonly property string selKey: ShellState.selectedDesktopWidget
    readonly property bool inputFocused: (cdTitleIn && cdTitleIn.activeFocus) || (cdDateIn && cdDateIn.activeFocus)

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
        return !!ShellState[key];
    }

    function selectedLabel() {
        for (let i = 0; i < catalogItems.length; i++) {
            if (catalogItems[i].key === selKey) return catalogItems[i].label;
        }
        return "";
    }

    function hasWorldZone(tz) {
        const list = String(ShellState.wWorldClockZonesCsv || "").split(",").map(s => s.trim()).filter(s => s.length > 0);
        return list.indexOf(tz) >= 0;
    }

    function toggleWorldZone(tz) {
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
        if (hud.selKey.length > 0) {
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

    // ---- Top-Left Title & Hint Pill ----
    Rectangle {
        id: topLeftPill
        anchors.left: parent.left
        anchors.top: parent.top
        anchors.leftMargin: 22
        anchors.topMargin: ShellState.barPosition === "top" ? (ShellState.barHeight + 16) : 18
        implicitWidth: tlRow.implicitWidth + 28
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
            id: tlRow
            anchors.centerIn: parent
            spacing: 12

            Rectangle {
                implicitWidth: 28; implicitHeight: 28; radius: 14
                color: Theme.primaryContainer
                Text { anchors.centerIn: parent; text: "󰇘"; font.family: Theme.fontIcon; font.pixelSize: 15; color: Theme.fgPrimaryContainer }
            }

            ColumnLayout {
                spacing: 0
                Text {
                    text: I18n.t("deskEditTitle")
                    font.family: Theme.fontUi
                    font.pixelSize: 13
                    font.weight: Font.Bold
                    color: Theme.fgSurface
                }
                Text {
                    text: I18n.t("deskEditHint")
                    font.family: Theme.fontMono
                    font.pixelSize: 9
                    color: Theme.fgSurfaceVariant
                    opacity: 0.85
                }
            }
        }
    }

    // ---- Top-Right Action Bar (Undo / Redo / Grid Snap / Reset / Cancel / Done) ----
    Rectangle {
        id: topRightPill
        anchors.right: parent.right
        anchors.top: parent.top
        anchors.rightMargin: 22
        anchors.topMargin: ShellState.barPosition === "top" ? (ShellState.barHeight + 16) : 18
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

            // Snap to Grid Toggle
            Rectangle {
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

            // Toggle Widget Drawer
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

            // Reset Layout
            Rectangle {
                implicitWidth: 32; implicitHeight: 32; radius: 16
                color: rstM.containsMouse ? Theme.tonalHigh : Theme.tonalMid
                Text { anchors.centerIn: parent; text: "󰑐"; font.family: Theme.fontIcon; font.pixelSize: 15; color: Theme.fgSurface }
                MouseArea {
                    id: rstM; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor
                    onClicked: ShellState.resetWidgetPositions()
                }
            }

            Rectangle { implicitWidth: 1; implicitHeight: 20; color: Theme.tonalHigh }

            // Cancel (reverts entire Edit session!)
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

            // Done (commits & exits Edit Mode)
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

    // ---- Right-Side Floating 13-Widget Catalog & Inspector Drawer ----
    Rectangle {
        id: catalogDrawer
        visible: hud.drawerOpen
        anchors.right: parent.right
        anchors.top: topRightPill.bottom
        anchors.rightMargin: 22
        anchors.topMargin: 12
        width: 294
        height: Math.min(parent.height - topRightPill.y - topRightPill.height - 44, drawerCol.implicitHeight + 28)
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

                // Drawer Header
                RowLayout {
                    Layout.fillWidth: true
                    spacing: 8

                    Text { text: "󰖲"; font.family: Theme.fontIcon; font.pixelSize: 16; color: Theme.primary }
                    ColumnLayout {
                        Layout.fillWidth: true
                        spacing: 0
                        Text {
                            text: I18n.t("deskEditCatalogTitle")
                            font.family: Theme.fontUi
                            font.pixelSize: 13
                            font.weight: Font.Bold
                            color: Theme.fgSurface
                        }
                        Text {
                            text: ShellState.activeDesktopWidgetCount + " / 13 " + I18n.t("deskEditActiveSub")
                            font.family: Theme.fontMono
                            font.pixelSize: 9
                            color: Theme.fgSurfaceVariant
                            opacity: 0.78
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

                            // Active indicator dot
                            Rectangle {
                                visible: catTile.isOn
                                anchors.top: parent.top
                                anchors.right: parent.right
                                anchors.margins: 6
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
                                    font.family: Theme.fontIcon
                                    font.pixelSize: 19
                                    color: catTile.isOn
                                        ? (catTile.isSel ? Theme.contrastInk(Theme.primary) : Theme.fgPrimaryContainer)
                                        : Theme.fgSurfaceVariant
                                }

                                Text {
                                    Layout.fillWidth: true
                                    horizontalAlignment: Text.AlignHCenter
                                    text: catTile.modelData.label
                                    font.family: Theme.fontUi
                                    font.pixelSize: 10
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

                // ---- Selected Widget Quick Inspector ----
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
                        anchors.left: parent.left
                        anchors.right: parent.right
                        anchors.top: parent.top
                        anchors.margins: 10
                        spacing: 8

                        RowLayout {
                            Layout.fillWidth: true
                            Text {
                                text: hud.selectedLabel() + "  ·  " + Math.round(ShellState.widgetScale(hud.selKey) * 100) + "%"
                                font.family: Theme.fontMono
                                font.pixelSize: 10
                                font.bold: true
                                color: Theme.primary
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

                        // Compact Scale Slider (70% .. 165%)
                        Item {
                            Layout.fillWidth: true
                            implicitHeight: 22

                            readonly property real normVal: Math.max(0.0, Math.min(1.0, (ShellState.widgetScale(hud.selKey) - 0.70) / 0.95))

                            Rectangle {
                                anchors.verticalCenter: parent.verticalCenter
                                anchors.left: parent.left; anchors.right: parent.right
                                height: 6; radius: 3
                                color: Theme.tonalHigh

                                Rectangle {
                                    anchors.left: parent.left; anchors.top: parent.top; anchors.bottom: parent.bottom
                                    width: parent.width * parent.parent.normVal
                                    radius: 3
                                    color: Theme.primary
                                }
                            }

                            Rectangle {
                                anchors.verticalCenter: parent.verticalCenter
                                x: Math.max(0, Math.min(parent.width - width, parent.width * parent.normVal - width * 0.5))
                                width: 14; height: 14; radius: 7
                                color: Theme.primary
                                border.width: 2; border.color: Theme.contrastInk(Theme.primary)
                            }

                            MouseArea {
                                anchors.fill: parent
                                cursorShape: Qt.PointingHandCursor
                                function applyAt(mx) {
                                    const frac = Math.max(0.0, Math.min(1.0, mx / Math.max(1, width)));
                                    const sc = Math.round((0.70 + frac * 0.95) * 20) / 20;
                                    ShellState.setWidgetScale(hud.selKey, sc, false);
                                }
                                onPressed: mouse => {
                                    ShellState.pushDesktopUndo();
                                    applyAt(mouse.x);
                                }
                                onPositionChanged: mouse => {
                                    if (pressed) applyAt(mouse.x);
                                }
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
                                        onClicked: ShellState.setSetting("wPhotoPath", "")
                                    }
                                }
                            }

                            Flickable {
                                Layout.fillWidth: true
                                implicitHeight: 46
                                contentWidth: photoRow.implicitWidth
                                contentHeight: 46
                                clip: true

                                Row {
                                    id: photoRow
                                    spacing: 6
                                    Repeater {
                                        model: ShellState.wallpapers.slice(0, 14)
                                        Rectangle {
                                            id: phThumb
                                            required property string modelData
                                            readonly property bool isCur: ShellState.wPhotoPath === modelData
                                            width: 44; height: 44; radius: 10; clip: true
                                            color: Theme.tonalMid
                                            border.width: isCur ? 2 : 0
                                            border.color: Theme.primary

                                            Image {
                                                anchors.fill: parent
                                                anchors.margins: phThumb.isCur ? 2 : 0
                                                source: "file://" + encodeURI(phThumb.modelData)
                                                fillMode: Image.PreserveAspectCrop
                                                asynchronous: true
                                                sourceSize.width: 96
                                                sourceSize.height: 96
                                            }
                                            MouseArea {
                                                anchors.fill: parent; cursorShape: Qt.PointingHandCursor
                                                onClicked: ShellState.setSetting("wPhotoPath", phThumb.modelData)
                                            }
                                        }
                                    }
                                }
                            }
                        }

                        // Countdown quick inline editor (Title + YYYY-MM-DD)
                        ColumnLayout {
                            visible: hud.selKey === "wCountdown"
                            Layout.fillWidth: true
                            spacing: 6

                            Rectangle {
                                Layout.fillWidth: true; implicitHeight: 30; radius: 10
                                color: Theme.tonalMid
                                border.width: cdTitleIn.activeFocus ? 1.5 : 0; border.color: Theme.primary
                                TextInput {
                                    id: cdTitleIn
                                    anchors.fill: parent; anchors.leftMargin: 10; anchors.rightMargin: 10
                                    verticalAlignment: TextInput.AlignVCenter
                                    font.family: Theme.fontUi; font.pixelSize: 11; color: Theme.fgSurface
                                    text: ShellState.wCountdownTitle
                                    clip: true
                                    onTextEdited: ShellState.setSetting("wCountdownTitle", text)
                                    Keys.onReturnPressed: hud.forceActiveFocus()
                                    Text {
                                        anchors.verticalCenter: parent.verticalCenter
                                        text: I18n.t("wCountdownTitlePh")
                                        font: parent.font; color: Theme.fgSurfaceVariant; opacity: 0.58
                                        visible: parent.text.length === 0
                                    }
                                }
                            }

                            Rectangle {
                                Layout.fillWidth: true; implicitHeight: 30; radius: 10
                                color: Theme.tonalMid
                                border.width: cdDateIn.activeFocus ? 1.5 : 0; border.color: Theme.primary
                                TextInput {
                                    id: cdDateIn
                                    anchors.fill: parent; anchors.leftMargin: 10; anchors.rightMargin: 10
                                    verticalAlignment: TextInput.AlignVCenter
                                    font.family: Theme.fontMono; font.pixelSize: 11; color: Theme.fgSurface
                                    text: ShellState.wCountdownDate
                                    clip: true
                                    onTextEdited: ShellState.setSetting("wCountdownDate", text)
                                    Keys.onReturnPressed: hud.forceActiveFocus()
                                    Text {
                                        anchors.verticalCenter: parent.verticalCenter
                                        text: "YYYY-MM-DD"
                                        font: parent.font; color: Theme.fgSurfaceVariant; opacity: 0.58
                                        visible: parent.text.length === 0
                                    }
                                }
                            }
                        }

                        // World Clock quick city toggles (up to 4 cities)
                        Flow {
                            visible: hud.selKey === "wWorldClock"
                            Layout.fillWidth: true
                            spacing: 5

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
        }
    }
}
