import QtQuick
import QtQuick.Layouts
import Quickshell
import "../services"

Item {
    id: panel

    // Kova Control Center — Unified Single-Surface M3 Expressive Drawer
    // Hosted directly inside Bar / VerticalBar so Frosted Kawase blur runs in ONE pass (0.0px seam + live window blur).
    required property var screen

    readonly property bool   barTop:        ShellState.barPosition === "top"
    readonly property bool   barBottom:     ShellState.barPosition === "bottom"
    readonly property bool   barLeft:       ShellState.barPosition === "left"
    readonly property bool   barRight:      ShellState.barPosition === "right"
    readonly property bool   barVertical:   barLeft || barRight
    readonly property int    barH:          Math.max(34, Math.min(48, ShellState.barHeight || 42))
    readonly property int    edgeBarH:      ShellState.barStyle === "crown" ? Math.max(32, barH - 4) : barH
    readonly property int    edgeBarW:      Math.max(44, Math.min(54, barH + 4))
    readonly property bool   isEdgeBar:     ShellState.barStyle === "crown" || ShellState.barStyle === "attached"
    readonly property bool   isAttachedPop: isEdgeBar && ShellState.popupStyle !== "floating"
    readonly property bool   isHorizAttach: isAttachedPop && !barVertical
    readonly property bool   isVertAttach:  isAttachedPop && barVertical
    readonly property string attachEdgeStr: barTop ? "top" : (barBottom ? "bottom" : (barLeft ? "left" : "right"))
    readonly property int    horizGap:      isHorizAttach ? edgeBarH : (ShellState.barStyle === "pills" ? 10 : (barH + (ShellState.barStyle === "attached" ? 8 : 16)))
    readonly property int    vertGap:       isVertAttach ? edgeBarW : (edgeBarW + (isEdgeBar ? 8 : 18))

    readonly property real cardWidth: 408
    readonly property real maxCardHeight: Math.min(820, Math.max(440, (screen ? screen.height : 1080) - (isVertAttach ? 120 : 92)))
    readonly property real naturalCardHeight: Math.max(220, headerCol.implicitHeight + tabStackCol.implicitHeight + Theme.padMd * 2 + 12)
    readonly property real cardHeight: Math.min(maxCardHeight, naturalCardHeight)
    readonly property Item hitTarget: ccCard
    readonly property int  requiredWidth:  Math.ceil(vertGap + cardWidth + 16)
    readonly property int  requiredHeight: Math.ceil(horizGap + maxCardHeight + 16)

    readonly property int effectiveTab: {
        if (ShellState.controlCenterTab === 1 && !ShellState.ccShowAlertsTab) return 0;
        if (ShellState.controlCenterTab === 2 && !ShellState.ccShowClipTab) return 0;
        return ShellState.controlCenterTab;
    }

    readonly property var tabModel: {
        const arr = [{ id: 0, icon: "󰘮", label: I18n.t("tabPanel") }];
        if (ShellState.ccShowAlertsTab) {
            const cnt = NotificationService.history.length;
            arr.push({
                id: 1,
                icon: NotificationService.dnd ? "󰂛" : "󰂚",
                label: cnt > 0 ? (I18n.t("tabAlerts") + " · " + cnt) : I18n.t("tabAlerts")
            });
        }
        if (ShellState.ccShowClipTab) {
            arr.push({ id: 2, icon: "󰅍", label: I18n.t("tabClipboard") });
        }
        return arr;
    }

    readonly property string currentUser: Quickshell.env("USER") || "kova"

    function actionMeta(id) {
        const map = {
            record:     { icon: "󰑊", label: I18n.t("record"),      col: Theme.tertiary },
            capture:    { icon: "󰄀", label: I18n.t("capShort"),    col: Theme.secondary },
            wallpapers: { icon: "󰸉", label: I18n.t("wallpapers"),  col: Theme.primary },
            loupe:      { icon: "󰍉", label: "Loupe",               col: Theme.tertiary },
            picker:     { icon: "󰈊", label: "Color",               col: Theme.primary },
            notes:      { icon: "󰠮", label: I18n.t("wNotesLabel"), col: Theme.secondary },
            overview:   { icon: "󰕮", label: "Overview",            col: Theme.primary },
            wheel:      { icon: "󰖨", label: "Wheel",               col: Theme.tertiary },
            terminal:   { icon: "󰆍", label: "Terminal",            col: Theme.primary },
            cheatsheet: { icon: "󰌌", label: "Keybinds",            col: Theme.secondary },
            settings:   { icon: "󰒓", label: "Studio",              col: Theme.primary },
            lock:       { icon: "󰌾", label: "Lock",                col: Theme.errorColor }
        };
        return map[id] || { icon: "󰀻", label: String(id), col: Theme.primary };
    }

    property bool isExpanded: false
    property bool ccEditMode: false
    property int prevTab: 0
    property real tabSlideDir: 1.0
    property string clipQuery: ""
    property bool sinkListOpen: false
    property bool sourceListOpen: false
    property bool mixerListOpen: false

    readonly property var filteredClipboard: {
        const q = clipQuery.trim().toLowerCase();
        const items = ShellState.clipboardItems || [];
        if (q.length === 0) return items;
        return items.filter(it =>
            (it.preview && it.preview.toLowerCase().includes(q)) ||
            (it.isImage && ("image".includes(q) || "png".includes(q)))
        );
    }

    Component.onCompleted: Qt.callLater(() => { isExpanded = ShellState.controlCenterOpen; })

    Connections {
        target: ShellState
        function onControlCenterOpenChanged() {
            panel.isExpanded = ShellState.controlCenterOpen;
            if (!ShellState.controlCenterOpen) panel.ccEditMode = false;
        }
        function onControlCenterTabChanged() {
            const nextT = panel.effectiveTab;
            if (nextT !== 0) panel.ccEditMode = false;
            panel.tabSlideDir = (nextT >= panel.prevTab) ? 1.0 : -1.0;
            panel.prevTab = nextT;
            bodyScroll.contentY = 0;
            tabRevealAnim.restart();
        }
    }

    // Inline M3 Expressive Morphing Icon Button (Circle <-> Squircle)
    component MorphIconToggle: ColumnLayout {
        id: mBtn
        property string icon: ""
        property string label: ""
        property bool active: false
        property color accentColor: Theme.primary
        signal clicked()
        signal rightClicked()

        readonly property color activeInk: Theme.contrastInk(accentColor)

        Layout.fillWidth: true
        spacing: 5

        Rectangle {
            Layout.alignment: Qt.AlignHCenter
            width: Theme.isCompact ? 42 : 46
            height: Theme.isCompact ? 42 : 46
            radius: mMouse.pressed ? 11 : (mBtn.active ? (Theme.cornerProfile === "sharp" ? 6 : 14) : Math.round(height / 2))
            clip: true
            scale: mMouse.pressed ? 0.90 : 1.0
            color: mBtn.active
                ? mBtn.accentColor
                : (mMouse.containsMouse ? Theme.tonalHigh : Theme.tonalMid)

            Behavior on radius { NumberAnimation { duration: ShellState.animMs(170); easing.type: Easing.OutExpo } }
            Behavior on scale  { NumberAnimation { duration: ShellState.animMs(110); easing.type: Easing.OutCubic } }
            Behavior on color  { ColorAnimation  { duration: ShellState.animMs(125); easing.type: Easing.OutCubic } }

            StateLayer {
                rippleColor: mBtn.active ? mBtn.activeInk : Theme.fgSurface
                maxOpacity: 0.18
            }

            Text {
                anchors.centerIn: parent
                text: mBtn.icon
                font.family: Theme.fontIcon
                font.pixelSize: Theme.isCompact ? 17 : 19
                color: mBtn.active ? mBtn.activeInk : Theme.fgSurface
                Behavior on color { ColorAnimation { duration: ShellState.animMs(120) } }
            }

            MouseArea {
                id: mMouse
                anchors.fill: parent
                hoverEnabled: true
                acceptedButtons: Qt.LeftButton | Qt.RightButton
                cursorShape: Qt.PointingHandCursor
                onClicked: mouse => {
                    if (mouse.button === Qt.RightButton) mBtn.rightClicked();
                    else mBtn.clicked();
                }
            }
        }

        Text {
            Layout.alignment: Qt.AlignHCenter
            Layout.maximumWidth: 68
            text: mBtn.label
            font.family: Theme.fontUi
            font.pixelSize: 10
            font.weight: mBtn.active ? Font.DemiBold : Font.Medium
            color: mBtn.active ? mBtn.accentColor : Theme.fgSurfaceVariant
            elide: Text.ElideRight
            Behavior on color { ColorAnimation { duration: ShellState.animMs(120) } }
        }
    }

    FocusScope {
        anchors.fill: parent
        focus: true
        Keys.onEscapePressed: {
            if (panel.ccEditMode) {
                panel.ccEditMode = false;
            } else if (panel.effectiveTab === 2 && panel.clipQuery.length > 0) {
                panel.clipQuery = "";
                clipSearch.text = "";
            } else {
                ShellState.closeAll();
            }
        }

        LiquidMorphSurface {
            id: ccCard
            x: panel.barLeft ? panel.vertGap : (panel.barRight ? (parent.width - panel.vertGap - width) : (parent.width - (panel.isHorizAttach ? 0 : 14) - width))
            y: panel.barTop ? panel.horizGap : (panel.barBottom ? (parent.height - panel.horizGap - height) : (parent.height - (panel.isVertAttach ? 16 : 14) - height))
            expanded: panel.isExpanded
            crownMode: panel.isAttachedPop
            crownEdge: panel.attachEdgeStr
            crownWingR: 18
            crownAttachStart: false
            crownAttachEnd: panel.isHorizAttach
            startWidth: panel.isVertAttach ? 14 : (panel.isHorizAttach ? (ShellState.rightPillWidth + 18) : (panel.barVertical ? panel.edgeBarW : ShellState.rightPillWidth))
            startHeight: panel.isVertAttach ? Math.min(panel.cardHeight + 36, 180) : (panel.isHorizAttach ? 14 : (panel.barVertical ? 52 : panel.barH))
            targetWidth: panel.cardWidth + (panel.isHorizAttach ? 18 : 0)
            targetHeight: panel.cardHeight + (panel.isVertAttach ? 36 : 0)
            startRadius: panel.isAttachedPop ? Theme.rLg : Math.round((panel.barVertical ? panel.edgeBarW : panel.barH) / 2)
            targetRadius: Theme.rXl

            Item {
                anchors.fill: parent
                anchors.leftMargin: panel.isHorizAttach ? 18 : 0
                anchors.rightMargin: 0
                anchors.topMargin: panel.isVertAttach ? 18 : 0
                anchors.bottomMargin: panel.isVertAttach ? 18 : 0
                clip: true

                Item {
                    width: panel.cardWidth
                    height: panel.cardHeight
                    x: panel.barLeft ? 0 : (parent.width - width)
                    y: panel.barTop ? 0 : (parent.height - height)
                    opacity: ccCard.contentProgress
                    scale: 0.96 + 0.04 * ccCard.contentProgress
                    transformOrigin: panel.barTop ? Item.TopRight : (panel.barLeft ? Item.Left : (panel.barRight ? Item.Right : Item.BottomRight))

                    ColumnLayout {
                        anchors.fill: parent
                        anchors.margins: Theme.padMd
                        spacing: Theme.gapSm + 2

                        // ======================================================
                        // COMPACT TOP RAIL: Identity + Utility Trio + Tabs
                        // ======================================================
                        ColumnLayout {
                            id: headerCol
                            Layout.fillWidth: true
                            spacing: Theme.gapSm + 1

                            RowLayout {
                                Layout.fillWidth: true
                                spacing: 8

                                Rectangle {
                                    Layout.fillWidth: true
                                    implicitHeight: 32
                                    radius: Theme.rSm
                                    color: idMouse.containsMouse ? Theme.tonalHover : "transparent"
                                    Behavior on color { ColorAnimation { duration: ShellState.animMs(110) } }

                                    RowLayout {
                                        anchors.fill: parent
                                        anchors.leftMargin: 4; anchors.rightMargin: 6
                                        spacing: 8

                                        Text { text: ShellState.distroIcon; font.family: Theme.fontIcon; font.pixelSize: 17; color: Theme.primary }
                                        Text { text: panel.currentUser; font.family: Theme.fontUi; font.pixelSize: 13; font.weight: Font.Bold; color: Theme.fgSurface }
                                        Text { text: "·  " + ShellState.distroName; font.family: Theme.fontMono; font.pixelSize: 10; color: Theme.fgSurfaceVariant; opacity: 0.72; elide: Text.ElideRight; Layout.fillWidth: true }

                                        Rectangle {
                                            visible: PowerService.isLaptopMode && PowerService.hasBattery
                                            implicitWidth: batRow.implicitWidth + 10
                                            implicitHeight: 20
                                            radius: Theme.rXs
                                            color: (PowerService.batteryPercent <= 20 && !PowerService.charging)
                                                ? Qt.rgba(Theme.errorColor.r, Theme.errorColor.g, Theme.errorColor.b, 0.24)
                                                : Theme.primaryContainer
                                            RowLayout {
                                                id: batRow; anchors.centerIn: parent; spacing: 3
                                                Text { text: PowerService.batteryIcon; font.family: Theme.fontIcon; font.pixelSize: 10; color: PowerService.batteryPercent <= 20 && !PowerService.charging ? Theme.errorColor : Theme.fgPrimaryContainer }
                                                Text { text: PowerService.batteryPercent + "%"; font.family: Theme.fontMono; font.pixelSize: 9; font.bold: true; color: PowerService.batteryPercent <= 20 && !PowerService.charging ? Theme.errorColor : Theme.fgPrimaryContainer }
                                            }
                                        }
                                    }

                                    MouseArea { id: idMouse; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: ShellState.toggleAbout() }
                                }

                                RowLayout {
                                    spacing: 5

                                    // Edit Control Center Tile Grid (pencil toggle)
                                    Rectangle {
                                        visible: panel.effectiveTab === 0
                                        implicitWidth: 30; implicitHeight: 30; radius: 15; clip: true
                                        color: panel.ccEditMode ? Theme.primary : (edGridM.containsMouse ? Theme.primaryContainer : Theme.tonalMid)
                                        Behavior on color { ColorAnimation { duration: ShellState.animMs(115) } }
                                        Text {
                                            anchors.centerIn: parent; text: panel.ccEditMode ? "󰄬" : "󰏫"; font.family: Theme.fontIcon; font.pixelSize: 13
                                            color: panel.ccEditMode ? Theme.contrastInk(Theme.primary) : (edGridM.containsMouse ? Theme.fgPrimaryContainer : Theme.fgSurface)
                                        }
                                        MouseArea {
                                            id: edGridM; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor
                                            onClicked: panel.ccEditMode = !panel.ccEditMode
                                        }
                                    }

                                    Rectangle {
                                        implicitWidth: 30; implicitHeight: 30; radius: 15; clip: true
                                        color: setBtnM.containsMouse ? Theme.primaryContainer : Theme.tonalMid
                                        Behavior on color { ColorAnimation { duration: ShellState.animMs(115) } }
                                        Text {
                                            anchors.centerIn: parent; text: "󰒓"; font.family: Theme.fontIcon; font.pixelSize: 14
                                            color: setBtnM.containsMouse ? Theme.fgPrimaryContainer : Theme.primary
                                            rotation: setBtnM.containsMouse ? 90 : 0
                                            Behavior on rotation { NumberAnimation { duration: ShellState.animMs(220); easing.type: Easing.OutExpo } }
                                        }
                                        MouseArea { id: setBtnM; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: ShellState.toggleSettings(0) }
                                    }

                                    Rectangle {
                                        implicitWidth: 30; implicitHeight: 30; radius: 15; clip: true
                                        color: lockBtnM.containsMouse ? Theme.primaryContainer : Theme.tonalMid
                                        Behavior on color { ColorAnimation { duration: ShellState.animMs(115) } }
                                        Text { anchors.centerIn: parent; text: "󰌾"; font.family: Theme.fontIcon; font.pixelSize: 13; color: lockBtnM.containsMouse ? Theme.fgPrimaryContainer : Theme.fgSurface }
                                        MouseArea { id: lockBtnM; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: ShellState.lockScreen() }
                                    }

                                    Rectangle {
                                        implicitWidth: 30; implicitHeight: 30; radius: 15; clip: true
                                        color: pwrBtnM.containsMouse ? Qt.rgba(Theme.errorColor.r, Theme.errorColor.g, Theme.errorColor.b, 0.28) : Theme.tonalMid
                                        Behavior on color { ColorAnimation { duration: ShellState.animMs(115) } }
                                        Text { anchors.centerIn: parent; text: "󰐥"; font.family: Theme.fontIcon; font.pixelSize: 14; color: Theme.errorColor }
                                        MouseArea { id: pwrBtnM; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: ShellState.togglePowerMenu() }
                                    }
                                }
                            }

                            SegmentedControl {
                                visible: panel.tabModel.length > 1
                                compact: true
                                model: panel.tabModel
                                currentValue: panel.effectiveTab
                                onSelected: tabId => {
                                    ShellState.controlCenterTab = tabId;
                                    if (tabId === 1) NotificationService.markAllRead();
                                    else if (tabId === 2) ShellState.refreshClipboard();
                                }
                            }
                        }

                        // ======================================================
                        // TAB BODY
                        // ======================================================
                        Flickable {
                            id: bodyScroll
                            Layout.fillWidth: true
                            Layout.fillHeight: true
                            clip: true
                            contentWidth: width
                            contentHeight: tabStackCol.implicitHeight
                            boundsBehavior: Flickable.StopAtBounds
                            interactive: contentHeight > height + 2

                            ColumnLayout {
                                id: tabStackCol
                                width: bodyScroll.width
                                spacing: 0

                                transform: Translate { id: ccSlideTx; x: 0 }

                                ParallelAnimation {
                                    id: tabRevealAnim
                                    NumberAnimation { target: tabStackCol; property: "opacity"; from: 0.0; to: 1.0; duration: ShellState.animMs(135); easing.type: Easing.OutCubic }
                                    NumberAnimation { target: ccSlideTx; property: "x"; from: panel.tabSlideDir * 14; to: 0; duration: ShellState.animMs(175); easing.type: Easing.OutExpo }
                                }

                                // ==================================================
                                // TAB 0: ASYMMETRIC KOVA EXPRESSIVE DASHBOARD
                                // ==================================================
                                ColumnLayout {
                                    visible: panel.effectiveTab === 0
                                    Layout.fillWidth: true
                                    spacing: Theme.gapSm + 2

                                    // 1. EDITABLE M3 EXPRESSIVE CONTROL CENTER TILE GRID (2-4 cols, 1x1 <-> 2x1 resize, "+ Add a tile")
                                    ControlCenterTileGrid {
                                        Layout.fillWidth: true
                                        editMode: panel.ccEditMode
                                        compactStyle: false
                                        onExitEditRequested: panel.ccEditMode = false
                                    }

                                    // 3. ADAPTIVE LIVE HERO CARD (Now Playing when music active OR Hardware Telemetry when idle!)
                                    Rectangle {
                                        Layout.fillWidth: true
                                        implicitHeight: MediaService.hasPlayer ? 62 : 48
                                        radius: Theme.rLg
                                        color: Theme.tonalLow
                                        clip: true

                                        // 3A. Mini Now Playing (when MPRIS active)
                                        RowLayout {
                                            visible: MediaService.hasPlayer
                                            anchors.fill: parent
                                            anchors.leftMargin: 9; anchors.rightMargin: 9
                                            spacing: 10

                                            Item {
                                                implicitWidth: 44; implicitHeight: 44
                                                Rectangle { anchors.fill: parent; radius: Theme.rSm; color: Theme.primaryContainer }
                                                RoundedImage { id: ccArt; anchors.fill: parent; radius: Theme.rSm; source: MediaService.artUrl }
                                                Text { anchors.centerIn: parent; text: "󰝚"; font.family: Theme.fontIcon; font.pixelSize: 18; color: Theme.fgPrimaryContainer; visible: ccArt.status !== Image.Ready }
                                                MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: ShellState.toggleMediaPopup() }
                                            }

                                            Item {
                                                Layout.fillWidth: true
                                                implicitHeight: ccMetaCol.implicitHeight
                                                ColumnLayout {
                                                    id: ccMetaCol
                                                    anchors.left: parent.left; anchors.right: parent.right; anchors.verticalCenter: parent.verticalCenter
                                                    spacing: 1
                                                    Text { text: MediaService.title || "Playing"; font.family: Theme.fontUi; font.pixelSize: 12; font.weight: Font.DemiBold; color: Theme.fgSurface; elide: Text.ElideRight; Layout.fillWidth: true }
                                                    Text { text: MediaService.artist || "Media"; font.family: Theme.fontUi; font.pixelSize: 10; color: Theme.fgSurfaceVariant; elide: Text.ElideRight; Layout.fillWidth: true }
                                                }
                                                MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: ShellState.toggleMediaPopup() }
                                            }

                                            RowLayout {
                                                spacing: 3
                                                Rectangle {
                                                    implicitWidth: 28; implicitHeight: 28; radius: 14; color: ccPrevM.containsMouse ? Theme.tonalHigh : "transparent"
                                                    Text { anchors.centerIn: parent; text: "󰒮"; font.family: Theme.fontIcon; font.pixelSize: 14; color: Theme.fgSurface }
                                                    MouseArea { id: ccPrevM; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: MediaService.previous() }
                                                }
                                                Rectangle {
                                                    implicitWidth: 32; implicitHeight: 32; radius: MediaService.isPlaying ? 10 : 16
                                                    color: Theme.primary
                                                    Behavior on radius { NumberAnimation { duration: ShellState.animMs(140) } }
                                                    Text { anchors.centerIn: parent; text: MediaService.isPlaying ? "󰏤" : "󰐊"; font.family: Theme.fontIcon; font.pixelSize: 15; color: Theme.fgPrimary }
                                                    MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: MediaService.playPause() }
                                                }
                                                Rectangle {
                                                    implicitWidth: 28; implicitHeight: 28; radius: 14; color: ccNextM.containsMouse ? Theme.tonalHigh : "transparent"
                                                    Text { anchors.centerIn: parent; text: "󰒭"; font.family: Theme.fontIcon; font.pixelSize: 14; color: Theme.fgSurface }
                                                    MouseArea { id: ccNextM; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: MediaService.next() }
                                                }
                                            }
                                        }

                                        // 3B. Live System Telemetry Strip (when idle — click opens System & GPU Monitor)
                                        Item {
                                            visible: !MediaService.hasPlayer
                                            anchors.fill: parent

                                            MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: ShellState.toggleSysMon() }

                                            RowLayout {
                                                anchors.fill: parent
                                                anchors.leftMargin: 12; anchors.rightMargin: 12
                                                spacing: 12

                                                ColumnLayout {
                                                    Layout.fillWidth: true
                                                    spacing: 3
                                                    RowLayout {
                                                        Layout.fillWidth: true
                                                        Text { text: "CPU"; font.family: Theme.fontMono; font.pixelSize: 9; font.bold: true; color: Theme.fgSurfaceVariant }
                                                        Item { Layout.fillWidth: true }
                                                        Text { text: SystemStatsService.cpuPercent + "%"; font.family: Theme.fontMono; font.pixelSize: 10; font.bold: true; color: SystemStatsService.cpuPercent >= 85 ? Theme.errorColor : Theme.fgSurface }
                                                    }
                                                    Rectangle {
                                                        Layout.fillWidth: true; height: 4; radius: 2; color: Theme.tonalHigh
                                                        Rectangle {
                                                            anchors.left: parent.left; anchors.top: parent.top; anchors.bottom: parent.bottom
                                                            width: Math.max(4, parent.width * Math.min(1.0, SystemStatsService.cpuPercent / 100.0))
                                                            radius: 2; color: SystemStatsService.cpuPercent >= 85 ? Theme.errorColor : Theme.primary
                                                        }
                                                    }
                                                }

                                                ColumnLayout {
                                                    Layout.fillWidth: true
                                                    spacing: 3
                                                    RowLayout {
                                                        Layout.fillWidth: true
                                                        Text { text: "RAM"; font.family: Theme.fontMono; font.pixelSize: 9; font.bold: true; color: Theme.fgSurfaceVariant }
                                                        Item { Layout.fillWidth: true }
                                                        Text { text: SystemStatsService.ramPercent + "%"; font.family: Theme.fontMono; font.pixelSize: 10; font.bold: true; color: SystemStatsService.ramPercent >= 85 ? Theme.errorColor : Theme.fgSurface }
                                                    }
                                                    Rectangle {
                                                        Layout.fillWidth: true; height: 4; radius: 2; color: Theme.tonalHigh
                                                        Rectangle {
                                                            anchors.left: parent.left; anchors.top: parent.top; anchors.bottom: parent.bottom
                                                            width: Math.max(4, parent.width * Math.min(1.0, SystemStatsService.ramPercent / 100.0))
                                                            radius: 2; color: SystemStatsService.ramPercent >= 85 ? Theme.errorColor : Theme.tertiary
                                                        }
                                                    }
                                                }

                                                Rectangle {
                                                    visible: SystemStatsService.cpuTemp > 0
                                                    implicitWidth: tmpRow.implicitWidth + 12
                                                    implicitHeight: 24
                                                    radius: Theme.rSm
                                                    color: Theme.tonalMid
                                                    RowLayout {
                                                        id: tmpRow
                                                        anchors.centerIn: parent
                                                        spacing: 3
                                                        Text {
                                                            text: "󰔏"
                                                            font.family: Theme.fontIcon; font.pixelSize: 11
                                                            color: SystemStatsService.cpuTemp >= 80 ? Theme.errorColor : Theme.secondary
                                                        }
                                                        Text {
                                                            text: SystemStatsService.cpuTemp + "°C"
                                                            font.family: Theme.fontMono; font.pixelSize: 10; font.bold: true
                                                            color: SystemStatsService.cpuTemp >= 80 ? Theme.errorColor : Theme.secondary
                                                        }
                                                    }
                                                }
                                            }
                                        }
                                    }

                                    // 3C. WIRELESS PERIPHERAL BATTERIES (UPower / HID++ — auto-shown when devices report battery)
                                    Rectangle {
                                        visible: PowerService.peripheralBatteries.length > 0
                                        Layout.fillWidth: true
                                        implicitHeight: periphFlow.implicitHeight + 16
                                        radius: Theme.rLg
                                        color: Theme.tonalLow

                                        Flow {
                                            id: periphFlow
                                            anchors.left: parent.left
                                            anchors.right: parent.right
                                            anchors.top: parent.top
                                            anchors.margins: 8
                                            spacing: 6

                                            Repeater {
                                                model: PowerService.peripheralBatteries

                                                Rectangle {
                                                    id: pChip
                                                    required property var modelData
                                                    readonly property bool isLow: !modelData.charging && modelData.percent <= 20
                                                    implicitWidth: pRow.implicitWidth + 16
                                                    implicitHeight: 28
                                                    radius: 14
                                                    color: isLow
                                                        ? Qt.rgba(Theme.errorColor.r, Theme.errorColor.g, Theme.errorColor.b, 0.20)
                                                        : Theme.tonalMid

                                                    RowLayout {
                                                        id: pRow
                                                        anchors.centerIn: parent
                                                        spacing: 5
                                                        Text {
                                                            text: pChip.modelData.icon || "󰂯"
                                                            font.family: Theme.fontIcon
                                                            font.pixelSize: 12
                                                            color: pChip.isLow ? Theme.errorColor : (pChip.modelData.charging ? Theme.primary : Theme.tertiary)
                                                        }
                                                        Text {
                                                            text: pChip.modelData.name || ""
                                                            font.family: Theme.fontUi
                                                            font.pixelSize: 10
                                                            font.weight: Font.Medium
                                                            color: Theme.fgSurface
                                                            elide: Text.ElideRight
                                                            Layout.maximumWidth: 112
                                                        }
                                                        Text {
                                                            text: (pChip.modelData.charging ? "󱐋" : "") + pChip.modelData.percent + "%"
                                                            font.family: Theme.fontMono
                                                            font.pixelSize: 10
                                                            font.bold: true
                                                            color: pChip.isLow ? Theme.errorColor : (pChip.modelData.charging ? Theme.primary : Theme.fgSurfaceVariant)
                                                        }
                                                    }
                                                }
                                            }
                                        }
                                    }

                                    // 4. AUDIO, INPUT, MIXER & EQUALIZER
                                    Rectangle {
                                        visible: ShellState.ccShowVolume || ShellState.ccShowMic || ShellState.ccShowMixerEq
                                        Layout.fillWidth: true
                                        implicitHeight: audioBoxCol.implicitHeight + Theme.padSm * 2
                                        radius: Theme.rLg
                                        color: Theme.tonalLow

                                        ColumnLayout {
                                            id: audioBoxCol
                                            anchors.left: parent.left; anchors.right: parent.right; anchors.top: parent.top
                                            anchors.margins: Theme.padSm
                                            spacing: Theme.gapSm

                                            RowLayout {
                                                visible: ShellState.ccShowVolume
                                                Layout.fillWidth: true
                                                spacing: 6

                                                GlassSlider {
                                                    Layout.fillWidth: true
                                                    icon: AudioService.volumeIcon
                                                    label: AudioService.sinkName
                                                    value: AudioService.volume
                                                    muted: AudioService.muted
                                                    onMoved: v => AudioService.setVolume(v)
                                                    onIconClicked: AudioService.toggleMute()
                                                }

                                                Rectangle {
                                                    implicitWidth: 34; implicitHeight: Theme.isCompact ? 34 : 38; radius: Theme.rMd
                                                    color: panel.sinkListOpen ? Theme.primaryContainer : (sinkBtnM.containsMouse ? Theme.tonalHigh : Theme.tonalMid)
                                                    Text { anchors.centerIn: parent; text: panel.sinkListOpen ? "󰅃" : "󰅀"; font.family: Theme.fontIcon; font.pixelSize: 15; color: panel.sinkListOpen ? Theme.fgPrimaryContainer : Theme.fgSurface }
                                                    MouseArea { id: sinkBtnM; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: { panel.sourceListOpen = false; panel.sinkListOpen = !panel.sinkListOpen; } }
                                                }
                                            }

                                            ColumnLayout {
                                                visible: ShellState.ccShowVolume && panel.sinkListOpen
                                                Layout.fillWidth: true
                                                spacing: 4
                                                Repeater {
                                                    model: AudioService.sinks
                                                    delegate: Rectangle {
                                                        id: sinkRow
                                                        required property var modelData
                                                        readonly property bool isCurrent: AudioService.activeHardwareSink && modelData && AudioService.activeHardwareSink.id === modelData.id
                                                        Layout.fillWidth: true; implicitHeight: 34; radius: Theme.rSm
                                                        color: isCurrent ? Theme.primaryContainer : (sinkMouse.containsMouse ? Theme.tonalHigh : Theme.tonalMid)
                                                        RowLayout {
                                                            anchors.fill: parent; anchors.leftMargin: 10; anchors.rightMargin: 10; spacing: 8
                                                            Text { text: "󰓃"; font.family: Theme.fontIcon; font.pixelSize: 14; color: sinkRow.isCurrent ? Theme.fgPrimaryContainer : Theme.fgSurfaceVariant }
                                                            Text { Layout.fillWidth: true; text: AudioService.nodeLabel(sinkRow.modelData, I18n.t("outputFallback")); font.family: Theme.fontUi; font.pixelSize: 12; font.weight: sinkRow.isCurrent ? Font.DemiBold : Font.Normal; color: sinkRow.isCurrent ? Theme.fgPrimaryContainer : Theme.fgSurface; elide: Text.ElideRight }
                                                            Text { visible: sinkRow.isCurrent; text: "󰄬"; font.family: Theme.fontIcon; font.pixelSize: 14; color: Theme.fgPrimaryContainer }
                                                        }
                                                        MouseArea { id: sinkMouse; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: { AudioService.setDefaultSink(sinkRow.modelData); panel.sinkListOpen = false; } }
                                                    }
                                                }
                                            }

                                            RowLayout {
                                                visible: ShellState.ccShowMic
                                                Layout.fillWidth: true
                                                spacing: 6

                                                GlassSlider {
                                                    Layout.fillWidth: true
                                                    icon: AudioService.micIcon
                                                    label: AudioService.sourceName
                                                    value: AudioService.micVolume
                                                    muted: AudioService.micMuted
                                                    onMoved: v => AudioService.setMicVolume(v)
                                                    onIconClicked: AudioService.toggleMicMute()
                                                }

                                                Rectangle {
                                                    implicitWidth: 34; implicitHeight: Theme.isCompact ? 34 : 38; radius: Theme.rMd
                                                    color: panel.sourceListOpen ? Theme.primaryContainer : (srcBtnM.containsMouse ? Theme.tonalHigh : Theme.tonalMid)
                                                    Text { anchors.centerIn: parent; text: panel.sourceListOpen ? "󰅃" : "󰅀"; font.family: Theme.fontIcon; font.pixelSize: 15; color: panel.sourceListOpen ? Theme.fgPrimaryContainer : Theme.fgSurface }
                                                    MouseArea { id: srcBtnM; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: { panel.sinkListOpen = false; panel.sourceListOpen = !panel.sourceListOpen; } }
                                                }
                                            }

                                            ColumnLayout {
                                                visible: ShellState.ccShowMic && panel.sourceListOpen
                                                Layout.fillWidth: true
                                                spacing: 4
                                                Repeater {
                                                    model: AudioService.sources
                                                    delegate: Rectangle {
                                                        id: srcRow
                                                        required property var modelData
                                                        readonly property bool isCurrent: AudioService.source && modelData && AudioService.source.id === modelData.id
                                                        Layout.fillWidth: true; implicitHeight: 34; radius: Theme.rSm
                                                        color: isCurrent ? Theme.primaryContainer : (srcMouse.containsMouse ? Theme.tonalHigh : Theme.tonalMid)
                                                        RowLayout {
                                                            anchors.fill: parent; anchors.leftMargin: 10; anchors.rightMargin: 10; spacing: 8
                                                            Text { text: "󰍬"; font.family: Theme.fontIcon; font.pixelSize: 14; color: srcRow.isCurrent ? Theme.fgPrimaryContainer : Theme.fgSurfaceVariant }
                                                            Text { Layout.fillWidth: true; text: AudioService.nodeLabel(srcRow.modelData, I18n.t("micFallback")); font.family: Theme.fontUi; font.pixelSize: 12; font.weight: srcRow.isCurrent ? Font.DemiBold : Font.Normal; color: srcRow.isCurrent ? Theme.fgPrimaryContainer : Theme.fgSurface; elide: Text.ElideRight }
                                                            Text { visible: srcRow.isCurrent; text: "󰄬"; font.family: Theme.fontIcon; font.pixelSize: 14; color: Theme.fgPrimaryContainer }
                                                        }
                                                        MouseArea { id: srcMouse; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: { AudioService.setDefaultSource(srcRow.modelData); panel.sourceListOpen = false; } }
                                                    }
                                                }
                                            }

                                            RowLayout {
                                                visible: ShellState.ccShowMixerEq
                                                Layout.fillWidth: true
                                                spacing: 6

                                                Rectangle {
                                                    Layout.fillWidth: true; implicitHeight: 30; radius: Theme.rSm
                                                    color: panel.mixerListOpen ? Theme.primaryContainer : (mixBtnM.containsMouse ? Theme.tonalHigh : Theme.tonalMid)
                                                    RowLayout {
                                                        anchors.centerIn: parent; spacing: 6
                                                        Text { text: "󰎈"; font.family: Theme.fontIcon; font.pixelSize: 13; color: panel.mixerListOpen ? Theme.fgPrimaryContainer : Theme.primary }
                                                        Text { text: I18n.t("ccMixerShort") + (AudioService.appStreams.length > 0 ? (" · " + AudioService.appStreams.length) : ""); font.family: Theme.fontUi; font.pixelSize: 11; font.weight: panel.mixerListOpen ? Font.DemiBold : Font.Medium; color: panel.mixerListOpen ? Theme.fgPrimaryContainer : Theme.fgSurface }
                                                    }
                                                    MouseArea { id: mixBtnM; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: { panel.sinkListOpen = false; panel.sourceListOpen = false; panel.mixerListOpen = !panel.mixerListOpen; } }
                                                }

                                                Rectangle {
                                                    Layout.fillWidth: true; implicitHeight: 30; radius: Theme.rSm
                                                    color: ShellState.eqEnabled ? Theme.primaryContainer : (eqBtnM.containsMouse ? Theme.tonalHigh : Theme.tonalMid)
                                                    RowLayout {
                                                        anchors.centerIn: parent; spacing: 6
                                                        Text { text: "󰺢"; font.family: Theme.fontIcon; font.pixelSize: 14; color: ShellState.eqEnabled ? Theme.fgPrimaryContainer : Theme.tertiary }
                                                        Text { text: ShellState.eqEnabled ? ("EQ · " + ShellState.eqPreset) : "Equalizer"; font.family: Theme.fontUi; font.pixelSize: 11; font.weight: ShellState.eqEnabled ? Font.DemiBold : Font.Medium; color: ShellState.eqEnabled ? Theme.fgPrimaryContainer : Theme.fgSurface }
                                                    }
                                                    MouseArea {
                                                        id: eqBtnM; anchors.fill: parent; hoverEnabled: true; acceptedButtons: Qt.LeftButton | Qt.RightButton; cursorShape: Qt.PointingHandCursor
                                                        onClicked: mouse => { if (mouse.button === Qt.RightButton) ShellState.toggleAudioPopup(); else ShellState.toggleEq(); }
                                                    }
                                                }
                                            }

                                            AppMixerList {
                                                visible: ShellState.ccShowMixerEq && panel.mixerListOpen
                                                Layout.fillWidth: true
                                                showEmptyHint: true
                                            }
                                        }
                                    }

                                    // 5. LAPTOP BRIGHTNESS & POWER PROFILES (auto-hidden on Desktop PCs)
                                    Rectangle {
                                        visible: PowerService.showBrightnessUi || PowerService.showPowerProfilesUi
                                        Layout.fillWidth: true
                                        implicitHeight: laptopCol.implicitHeight + Theme.padSm * 2
                                        radius: Theme.rLg
                                        color: Theme.tonalLow

                                        ColumnLayout {
                                            id: laptopCol
                                            anchors.left: parent.left; anchors.right: parent.right; anchors.top: parent.top
                                            anchors.margins: Theme.padSm
                                            spacing: Theme.gapSm

                                            GlassSlider {
                                                visible: PowerService.showBrightnessUi
                                                Layout.fillWidth: true
                                                icon: PowerService.brightnessIcon
                                                label: "Display"
                                                value: PowerService.brightness
                                                muted: false
                                                onMoved: v => PowerService.setBrightness(v)
                                            }

                                            SegmentedControl {
                                                visible: PowerService.showPowerProfilesUi
                                                compact: true
                                                model: [
                                                    { id: "power-saver", icon: "󰌪", label: I18n.t("ppSaver") },
                                                    { id: "balanced",    icon: "󰾅", label: I18n.t("ppBalanced") },
                                                    { id: "performance", icon: "󰓅", label: I18n.t("ppPerf") }
                                                ]
                                                currentValue: PowerService.powerProfile
                                                onSelected: profId => PowerService.setPowerProfile(profId)
                                            }
                                        }
                                    }

                                    // 6. CUSTOM QUICK ACTIONS DOCK (User-configured in Kova Studio)
                                    GridLayout {
                                        visible: ShellState.ccShowFooter && ShellState.ccCustomActions.length > 0
                                        Layout.fillWidth: true
                                        columns: ShellState.ccCustomActions.length <= 4 ? ShellState.ccCustomActions.length : 3
                                        rowSpacing: Theme.gapSm
                                        columnSpacing: Theme.gapSm

                                        Repeater {
                                            model: ShellState.ccCustomActions

                                            Rectangle {
                                                id: ccActBtn
                                                required property string modelData
                                                readonly property var meta: panel.actionMeta(modelData)
                                                readonly property bool isRecActive: modelData === "record" && RecorderService.isRecording

                                                Layout.fillWidth: true
                                                implicitHeight: Theme.isCompact ? 34 : 38
                                                radius: Theme.rMd
                                                clip: true
                                                scale: actM.pressed ? 0.96 : 1.0
                                                Behavior on scale { NumberAnimation { duration: ShellState.animMs(100) } }
                                                color: isRecActive
                                                    ? Qt.rgba(Theme.errorColor.r, Theme.errorColor.g, Theme.errorColor.b, 0.26)
                                                    : (actM.containsMouse ? Theme.tonalHigh : Theme.tonalLow)
                                                Behavior on color { ColorAnimation { duration: ShellState.animMs(115) } }

                                                StateLayer { rippleColor: ccActBtn.isRecActive ? Theme.errorColor : Theme.primary }

                                                RowLayout {
                                                    anchors.centerIn: parent
                                                    width: Math.min(implicitWidth, parent.width - 12)
                                                    spacing: 5
                                                    Text { text: ccActBtn.meta.icon; font.family: Theme.fontIcon; font.pixelSize: 14; color: ccActBtn.isRecActive ? Theme.errorColor : ccActBtn.meta.col }
                                                    Text {
                                                        text: ccActBtn.isRecActive ? RecorderService.formattedTime : ccActBtn.meta.label
                                                        font.family: ccActBtn.isRecActive ? Theme.fontMono : Theme.fontUi
                                                        font.pixelSize: 11; font.weight: Font.Medium
                                                        color: ccActBtn.isRecActive ? Theme.errorColor : Theme.fgSurface
                                                        elide: Text.ElideRight
                                                    }
                                                }

                                                MouseArea {
                                                    id: actM
                                                    anchors.fill: parent; hoverEnabled: true; acceptedButtons: Qt.LeftButton | Qt.RightButton; cursorShape: Qt.PointingHandCursor
                                                    onClicked: mouse => {
                                                        if (ccActBtn.modelData === "record") {
                                                            ShellState.closeAll();
                                                            if (RecorderService.isRecording) RecorderService.stop();
                                                            else if (mouse.button === Qt.RightButton) RecorderService.startRegion();
                                                            else RecorderService.startScreen();
                                                        } else {
                                                            ShellState.runCcAction(ccActBtn.modelData);
                                                        }
                                                    }
                                                }
                                            }
                                        }
                                    }

                                    // 7. COMPACT COLOR PALETTE BAR
                                    RowLayout {
                                        visible: ShellState.ccShowPalette
                                        Layout.fillWidth: true
                                        spacing: 6

                                        SegmentedControl {
                                            Layout.fillWidth: true
                                            compact: true
                                            model: [
                                                { id: "scheme-tonal-spot", label: "Tonal" },
                                                { id: "scheme-vibrant",    label: "Vibrant" },
                                                { id: "scheme-expressive", label: "Expr." },
                                                { id: "scheme-fidelity",   label: "Fidelity" },
                                                { id: "scheme-monochrome", label: "Mono" }
                                            ]
                                            currentValue: ShellState.colorPreset === "matugen" ? ShellState.scheme : ""
                                            onSelected: schemeId => ShellState.setScheme(schemeId)
                                        }

                                        Rectangle {
                                            implicitWidth: 32; implicitHeight: 32; radius: Theme.rMd
                                            color: palJumpM.containsMouse ? Theme.primaryContainer : Theme.tonalMid
                                            Text { anchors.centerIn: parent; text: "󰏘"; font.family: Theme.fontIcon; font.pixelSize: 14; color: palJumpM.containsMouse ? Theme.fgPrimaryContainer : Theme.primary }
                                            MouseArea { id: palJumpM; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: ShellState.toggleSettings(1) }
                                        }
                                    }
                                }

                                // ==================================================
                                // TAB 1: NOTIFICATION CENTER (Alerts)
                                // ==================================================
                                ColumnLayout {
                                    visible: panel.effectiveTab === 1
                                    Layout.fillWidth: true
                                    spacing: Theme.gapSm + 1

                                    RowLayout {
                                        Layout.fillWidth: true
                                        spacing: 8

                                        Rectangle {
                                            Layout.fillWidth: true; implicitHeight: 36; radius: Theme.rMd
                                            color: NotificationService.dnd ? Theme.primary : (dndTabM.containsMouse ? Theme.tonalHigh : Theme.tonalLow)
                                            Behavior on color { ColorAnimation { duration: ShellState.animMs(120) } }
                                            RowLayout {
                                                anchors.centerIn: parent; spacing: 6
                                                Text { text: NotificationService.dnd ? "󰂛" : "󰂚"; font.family: Theme.fontIcon; font.pixelSize: 14; color: NotificationService.dnd ? Theme.fgPrimary : Theme.primary }
                                                Text { text: NotificationService.dnd ? I18n.t("dndEnabled") : I18n.t("dndOff"); font.family: Theme.fontUi; font.pixelSize: 12; font.weight: Font.DemiBold; color: NotificationService.dnd ? Theme.fgPrimary : Theme.fgSurface }
                                            }
                                            MouseArea { id: dndTabM; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: NotificationService.toggleDnd() }
                                        }

                                        Rectangle {
                                            implicitWidth: 100; implicitHeight: 36; radius: Theme.rMd
                                            color: (NotificationService.history.length > 0 && clrTabM.containsMouse) ? Qt.rgba(Theme.errorColor.r, Theme.errorColor.g, Theme.errorColor.b, 0.24) : Theme.tonalLow
                                            RowLayout {
                                                anchors.centerIn: parent; spacing: 5
                                                Text { text: "󰆴"; font.family: Theme.fontIcon; font.pixelSize: 14; color: NotificationService.history.length > 0 ? Theme.errorColor : Theme.outline }
                                                Text { text: I18n.t("clear"); font.family: Theme.fontUi; font.pixelSize: 12; font.weight: Font.Medium; color: NotificationService.history.length > 0 ? Theme.fgSurface : Theme.outline }
                                            }
                                            MouseArea { id: clrTabM; anchors.fill: parent; hoverEnabled: true; enabled: NotificationService.history.length > 0; cursorShape: Qt.PointingHandCursor; onClicked: NotificationService.clearAll() }
                                        }
                                    }

                                    ListView {
                                        Layout.fillWidth: true; implicitHeight: 344; spacing: 7; clip: true; boundsBehavior: Flickable.StopAtBounds
                                        model: ShellState.notifGroupByApp ? NotificationService.groupedHistory : NotificationService.history

                                        delegate: Rectangle {
                                            id: histCard
                                            required property var modelData
                                            readonly property bool isGroup: ShellState.notifGroupByApp && Array.isArray(modelData.items)
                                            readonly property var grpItems: isGroup ? modelData.items : [modelData]
                                            readonly property var lead: grpItems.length > 0 ? grpItems[0] : modelData
                                            readonly property bool multi: grpItems.length > 1
                                            readonly property bool expanded: isGroup && multi && NotificationService.isGroupExpanded(modelData.appKey)

                                            width: ListView.view.width
                                            implicitHeight: histCol.implicitHeight + 20
                                            radius: Theme.rMd
                                            color: modelData.isCritical
                                                ? Qt.rgba(Theme.errorColor.r, Theme.errorColor.g, Theme.errorColor.b, 0.20)
                                                : Theme.tonalLow

                                            Rectangle {
                                                visible: histCard.modelData.isCritical
                                                anchors.left: parent.left; anchors.top: parent.top; anchors.bottom: parent.bottom
                                                anchors.topMargin: 10; anchors.bottomMargin: 10; anchors.leftMargin: 3
                                                width: 3; radius: 2; color: Theme.errorColor
                                            }

                                            ColumnLayout {
                                                id: histCol
                                                anchors.left: parent.left; anchors.right: parent.right; anchors.top: parent.top
                                                anchors.margins: 10; anchors.leftMargin: histCard.modelData.isCritical ? 13 : 10; spacing: 5

                                                // App header row (click to expand/collapse multi-message stack)
                                                RowLayout {
                                                    Layout.fillWidth: true; spacing: 6

                                                    Text {
                                                        text: histCard.lead.appName || "System"
                                                        font.family: Theme.fontMono; font.pixelSize: 10; font.bold: true
                                                        color: histCard.modelData.isCritical ? Theme.errorColor : Theme.primary
                                                    }

                                                    Rectangle {
                                                        visible: histCard.multi
                                                        implicitWidth: gCntLbl.implicitWidth + 12; implicitHeight: 16; radius: 8
                                                        color: Theme.primaryContainer
                                                        Text {
                                                            id: gCntLbl; anchors.centerIn: parent
                                                            text: histCard.grpItems.length + (histCard.expanded ? " ▾" : " ▸")
                                                            font.family: Theme.fontMono; font.pixelSize: 9; font.bold: true
                                                            color: Theme.fgPrimaryContainer
                                                        }
                                                        MouseArea {
                                                            anchors.fill: parent; cursorShape: Qt.PointingHandCursor
                                                            onClicked: NotificationService.toggleGroupExpanded(histCard.modelData.appKey)
                                                        }
                                                    }

                                                    Item { Layout.fillWidth: true }

                                                    Text {
                                                        text: histCard.lead.time || ""
                                                        font.family: Theme.fontMono; font.pixelSize: 10
                                                        color: Theme.fgSurfaceVariant; opacity: 0.78
                                                    }

                                                    Text {
                                                        text: "󰂛"
                                                        font.family: Theme.fontIcon; font.pixelSize: 11
                                                        color: muteGrpM.containsMouse ? Theme.tertiary : Theme.fgSurfaceVariant
                                                        opacity: muteGrpM.containsMouse ? 1.0 : 0.60
                                                        MouseArea {
                                                            id: muteGrpM; anchors.fill: parent; anchors.margins: -4; hoverEnabled: true; cursorShape: Qt.PointingHandCursor
                                                            onClicked: NotificationService.muteApp(histCard.lead.appName)
                                                        }
                                                    }

                                                    Text {
                                                        text: "󰅖"
                                                        font.family: Theme.fontIcon; font.pixelSize: 12
                                                        color: Theme.fgSurfaceVariant
                                                        MouseArea {
                                                            anchors.fill: parent; anchors.margins: -5; cursorShape: Qt.PointingHandCursor
                                                            onClicked: {
                                                                if (histCard.isGroup && histCard.multi) NotificationService.clearAppGroup(histCard.modelData.appName);
                                                                else NotificationService.removeFromHistory(histCard.lead.uid);
                                                            }
                                                        }
                                                    }
                                                }

                                                // Collapsed lead preview (or single item)
                                                ColumnLayout {
                                                    visible: !histCard.expanded
                                                    Layout.fillWidth: true; spacing: 4
                                                    Text { Layout.fillWidth: true; text: histCard.lead.summary || ""; font.family: Theme.fontUi; font.pixelSize: 12; font.weight: Font.Bold; color: Theme.fgSurface; wrapMode: Text.WordWrap; maximumLineCount: 2; elide: Text.ElideRight }
                                                    Text { Layout.fillWidth: true; visible: (histCard.lead.body || "").length > 0; text: histCard.lead.body || ""; font.family: Theme.fontUi; font.pixelSize: 11; color: Theme.fgSurfaceVariant; wrapMode: Text.WordWrap; maximumLineCount: 3; elide: Text.ElideRight }

                                                    // Strictly guarded notification image attachment (never shows missing-texture checkerboard!)
                                                    Rectangle {
                                                        readonly property string imgUrl: !ShellState.notifPrivacy
                                                            ? NotificationService.safeImageUrl(histCard.lead.image, !!histCard.lead.notif)
                                                            : ""
                                                        visible: imgUrl.length > 0 && histAttImg.status === Image.Ready
                                                        Layout.fillWidth: true
                                                        implicitHeight: 92
                                                        radius: Theme.rSm
                                                        color: Theme.tonalMid
                                                        clip: true

                                                        Image {
                                                            id: histAttImg
                                                            anchors.fill: parent
                                                            source: parent.imgUrl
                                                            visible: status === Image.Ready
                                                            sourceSize.width: 360
                                                            sourceSize.height: 184
                                                            fillMode: Image.PreserveAspectCrop
                                                            asynchronous: true
                                                            cache: false
                                                        }
                                                    }

                                                    MouseArea {
                                                        visible: histCard.multi
                                                        Layout.fillWidth: true; implicitHeight: 16
                                                        cursorShape: Qt.PointingHandCursor
                                                        onClicked: NotificationService.toggleGroupExpanded(histCard.modelData.appKey)
                                                        Text {
                                                            text: "+" + (histCard.grpItems.length - 1) + " " + I18n.t("notifMoreInGroup")
                                                            font.family: Theme.fontMono; font.pixelSize: 9; font.bold: true
                                                            color: Theme.primary; opacity: 0.85
                                                        }
                                                    }
                                                }

                                                // Expanded stack of all notifications in this app group
                                                Repeater {
                                                    model: histCard.expanded ? histCard.grpItems : []
                                                    Rectangle {
                                                        id: subNotif
                                                        required property var modelData
                                                        Layout.fillWidth: true
                                                        implicitHeight: subNCol.implicitHeight + 12
                                                        radius: Theme.rSm
                                                        color: Theme.tonalMid

                                                        ColumnLayout {
                                                            id: subNCol
                                                            anchors.left: parent.left; anchors.right: parent.right; anchors.top: parent.top
                                                            anchors.margins: 6; spacing: 2
                                                            RowLayout {
                                                                Layout.fillWidth: true; spacing: 6
                                                                Text { Layout.fillWidth: true; text: subNotif.modelData.summary || ""; font.family: Theme.fontUi; font.pixelSize: 11; font.weight: Font.Bold; color: Theme.fgSurface; elide: Text.ElideRight }
                                                                Text { text: subNotif.modelData.time || ""; font.family: Theme.fontMono; font.pixelSize: 9; color: Theme.fgSurfaceVariant; opacity: 0.72 }
                                                                Text {
                                                                    text: "󰅖"; font.family: Theme.fontIcon; font.pixelSize: 10; color: Theme.fgSurfaceVariant
                                                                    MouseArea { anchors.fill: parent; anchors.margins: -4; cursorShape: Qt.PointingHandCursor; onClicked: NotificationService.removeFromHistory(subNotif.modelData.uid) }
                                                                }
                                                            }
                                                            Text { Layout.fillWidth: true; visible: (subNotif.modelData.body || "").length > 0; text: subNotif.modelData.body || ""; font.family: Theme.fontUi; font.pixelSize: 10; color: Theme.fgSurfaceVariant; wrapMode: Text.WordWrap; maximumLineCount: 2; elide: Text.ElideRight }
                                                        }
                                                    }
                                                }
                                            }
                                        }

                                        ColumnLayout {
                                            anchors.centerIn: parent; visible: NotificationService.history.length === 0; spacing: 8
                                            Text { Layout.alignment: Qt.AlignHCenter; text: NotificationService.dnd ? "󰂛" : "󰂚"; font.family: Theme.fontIcon; font.pixelSize: 28; color: Theme.outline }
                                            Text { Layout.alignment: Qt.AlignHCenter; text: NotificationService.dnd ? I18n.t("dndModeLabel") : I18n.t("noNotifications"); font.family: Theme.fontUi; font.pixelSize: 12; font.weight: Font.Medium; color: Theme.fgSurfaceVariant }
                                        }
                                    }
                                }

                                // ==================================================
                                // TAB 2: SMART CLIPBOARD + EMOJI + NERD FONT ICONS
                                // ==================================================
                                ColumnLayout {
                                    visible: panel.effectiveTab === 2
                                    Layout.fillWidth: true
                                    spacing: Theme.gapSm + 1

                                    SegmentedControl {
                                        compact: true
                                        model: [
                                            { id: 0, icon: "󰅍", label: I18n.t("clipSubHistory") },
                                            { id: 1, icon: "󰞅", label: I18n.t("clipSubEmoji") },
                                            { id: 2, icon: "󰣇", label: I18n.t("clipSubIcons") }
                                        ]
                                        currentValue: ShellState.clipSubTab
                                        onSelected: subIdx => { ShellState.clipSubTab = subIdx; if (subIdx === 0) ShellState.refreshClipboard(); }
                                    }

                                    Loader {
                                        Layout.fillWidth: true
                                        active: panel.effectiveTab === 2 && (ShellState.clipSubTab === 1 || ShellState.clipSubTab === 2)
                                        visible: active
                                        sourceComponent: EmojiPickerGrid {
                                            mode: ShellState.clipSubTab === 2 ? "icons" : "emoji"
                                        }
                                    }

                                    RowLayout {
                                        visible: ShellState.clipSubTab === 0
                                        Layout.fillWidth: true
                                        spacing: 8

                                        Rectangle {
                                            Layout.fillWidth: true; implicitHeight: 34; radius: Theme.rMd; color: Theme.tonalMid
                                            border.width: clipSearch.activeFocus ? 1 : 0; border.color: Theme.primary
                                            RowLayout {
                                                anchors.fill: parent; anchors.leftMargin: 10; anchors.rightMargin: 10; spacing: 8
                                                Text { text: "󰍉"; font.family: Theme.fontIcon; font.pixelSize: 14; color: clipSearch.activeFocus ? Theme.primary : Theme.fgSurfaceVariant }
                                                TextInput {
                                                    id: clipSearch; Layout.fillWidth: true; font.family: Theme.fontUi; font.pixelSize: 12; color: Theme.fgSurface
                                                    selectionColor: Theme.primaryContainer; selectedTextColor: Theme.fgPrimaryContainer; clip: true
                                                    onTextChanged: panel.clipQuery = text
                                                    Keys.onEscapePressed: { if (text.length > 0) text = ""; else ShellState.closeAll(); }
                                                    Text { anchors.verticalCenter: parent.verticalCenter; text: I18n.t("searchClipboard"); font: parent.font; color: Theme.fgSurfaceVariant; opacity: 0.65; visible: clipSearch.text.length === 0 }
                                                }
                                                Text { visible: clipSearch.text.length > 0; text: "󰅖"; font.family: Theme.fontIcon; font.pixelSize: 12; color: Theme.fgSurfaceVariant; MouseArea { anchors.fill: parent; anchors.margins: -4; cursorShape: Qt.PointingHandCursor; onClicked: clipSearch.text = "" } }
                                            }
                                        }

                                        Rectangle {
                                            implicitWidth: 34; implicitHeight: 34; radius: Theme.rMd
                                            color: ((ShellState.clipboardItems || []).length > 0 && wipeClipM.containsMouse) ? Qt.rgba(Theme.errorColor.r, Theme.errorColor.g, Theme.errorColor.b, 0.24) : Theme.tonalMid
                                            Text { anchors.centerIn: parent; text: "󰆴"; font.family: Theme.fontIcon; font.pixelSize: 15; color: (ShellState.clipboardItems || []).length > 0 ? Theme.errorColor : Theme.outline }
                                            MouseArea { id: wipeClipM; anchors.fill: parent; hoverEnabled: true; enabled: (ShellState.clipboardItems || []).length > 0; cursorShape: Qt.PointingHandCursor; onClicked: ShellState.wipeClipboard() }
                                        }
                                    }

                                    ListView {
                                        visible: ShellState.clipSubTab === 0
                                        Layout.fillWidth: true; implicitHeight: 300; spacing: 6; clip: true; boundsBehavior: Flickable.StopAtBounds
                                        model: panel.filteredClipboard

                                        delegate: Rectangle {
                                            id: clipRow
                                            required property var modelData
                                            width: ListView.view.width; height: modelData.isImage ? 78 : Math.max(44, clipText.implicitHeight + 18); radius: Theme.rMd
                                            color: clipRowMouse.containsMouse ? Theme.primaryContainer : Theme.tonalLow
                                            Behavior on color { ColorAnimation { duration: ShellState.animMs(110) } }

                                            MouseArea { id: clipRowMouse; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: ShellState.copyClipboardItem(clipRow.modelData.id) }

                                            RowLayout {
                                                anchors.fill: parent; anchors.leftMargin: 10; anchors.rightMargin: 10; spacing: 10
                                                Item {
                                                    readonly property string hexSwatch: {
                                                        if (clipRow.modelData.isImage || !clipRow.modelData.preview) return "";
                                                        const s = String(clipRow.modelData.preview).trim();
                                                        const m = s.match(/^#([0-9a-fA-F]{6}|[0-9a-fA-F]{8}|[0-9a-fA-F]{3})$/)
                                                            || s.match(/(?:^|\s)(#[0-9a-fA-F]{6})(?:\b|$)/);
                                                        return m ? (m[1].startsWith("#") ? m[1] : ("#" + m[1])) : "";
                                                    }
                                                    implicitWidth: clipRow.modelData.isImage ? 92 : (hexSwatch.length > 0 ? 22 : 18)
                                                    implicitHeight: clipRow.modelData.isImage ? 60 : 22
                                                    RoundedImage { visible: clipRow.modelData.isImage && clipRow.modelData.imagePath.length > 0; anchors.fill: parent; radius: Theme.rSm; source: clipRow.modelData.imagePath.length > 0 ? ("file://" + encodeURI(clipRow.modelData.imagePath)) : ""; sourceWidth: 192; sourceHeight: 124; cacheImage: false }
                                                    Rectangle { visible: !clipRow.modelData.isImage && parent.hexSwatch.length > 0; anchors.fill: parent; radius: Theme.rXs; color: parent.hexSwatch.length > 0 ? parent.hexSwatch : "transparent" }
                                                    Text { visible: !clipRow.modelData.isImage && parent.hexSwatch.length === 0; anchors.centerIn: parent; text: "󰆏"; font.family: Theme.fontIcon; font.pixelSize: 14; color: clipRowMouse.containsMouse ? Theme.fgPrimaryContainer : Theme.primary }
                                                }
                                                Text {
                                                    id: clipText; Layout.fillWidth: true
                                                    text: clipRow.modelData.isImage ? (I18n.t("imageLabel") + "\n" + clipRow.modelData.preview.replace(/^\[\[ binary data\s*/i, "").replace(/\s*\]\]$/, "")) : clipRow.modelData.preview
                                                    font.family: clipRow.modelData.isImage ? Theme.fontMono : Theme.fontUi; font.pixelSize: clipRow.modelData.isImage ? 10 : 12
                                                    color: clipRowMouse.containsMouse ? Theme.fgPrimaryContainer : Theme.fgSurface
                                                    wrapMode: Text.WordWrap; maximumLineCount: 3; elide: Text.ElideRight
                                                }
                                                Text { text: "󰆴"; font.family: Theme.fontIcon; font.pixelSize: 13; color: Theme.errorColor; opacity: clipRowMouse.containsMouse ? 1.0 : 0.40; MouseArea { anchors.fill: parent; anchors.margins: -5; cursorShape: Qt.PointingHandCursor; onClicked: ShellState.deleteClipboardItem(clipRow.modelData.id) } }
                                            }
                                        }

                                        ColumnLayout {
                                            anchors.centerIn: parent; visible: panel.filteredClipboard.length === 0; spacing: 8
                                            Text { Layout.alignment: Qt.AlignHCenter; text: "󰅍"; font.family: Theme.fontIcon; font.pixelSize: 28; color: Theme.outline }
                                            Text { Layout.alignment: Qt.AlignHCenter; text: panel.clipQuery.length > 0 ? I18n.t("noMatchingItems") : I18n.t("clipboardEmpty"); font.family: Theme.fontUi; font.pixelSize: 12; font.weight: Font.Medium; color: Theme.fgSurfaceVariant }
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
