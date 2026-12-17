import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Wayland
import "../services"

PanelWindow {
    id: panel

    // Vitrum Control Center — macOS Tahoe / Material 3 Expressive Bento Studio
    // 3 gliding tabs (Panel | Alerts | Clipboard) inside one spring-morphing surface.
    WlrLayershell.namespace: "quickshell-glass-control-center"
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.keyboardFocus: WlrKeyboardFocus.OnDemand
    exclusionMode: ExclusionMode.Ignore

    readonly property bool isSolid:     ShellState.glassMode === "solid"
    readonly property bool isLiquid:    ShellState.glassMode === "prism" || ShellState.glassMode === "optical"
    readonly property color cardBg: isSolid
        ? Qt.rgba(Theme.surfaceContainerHigh.r, Theme.surfaceContainerHigh.g, Theme.surfaceContainerHigh.b, 0.90)
        : (isLiquid
            ? Qt.rgba(Theme.surfaceContainerHigh.r, Theme.surfaceContainerHigh.g, Theme.surfaceContainerHigh.b, Theme.isDark ? 0.10 : 0.18)
            : Qt.rgba(Theme.surfaceContainerHigh.r, Theme.surfaceContainerHigh.g, Theme.surfaceContainerHigh.b, Theme.isDark ? 0.26 : 0.40))
    readonly property color cardBorder: isSolid
        ? Qt.rgba(Theme.glassBorder.r, Theme.glassBorder.g, Theme.glassBorder.b, 0.50)
        : (isLiquid
            ? Qt.rgba(1, 1, 1, Theme.isDark ? 0.20 : 0.58)
            : Qt.rgba(1, 1, 1, Theme.isDark ? 0.12 : 0.44))
    readonly property color subPillBg: isSolid
        ? Qt.rgba(Theme.surfaceContainerLow.r, Theme.surfaceContainerLow.g, Theme.surfaceContainerLow.b, 0.90)
        : (isLiquid
            ? Qt.rgba(Theme.surfaceContainerLow.r, Theme.surfaceContainerLow.g, Theme.surfaceContainerLow.b, Theme.isDark ? 0.14 : 0.24)
            : Qt.rgba(Theme.surfaceContainerLow.r, Theme.surfaceContainerLow.g, Theme.surfaceContainerLow.b, Theme.isDark ? 0.40 : 0.52))
    readonly property bool barTop:      ShellState.barPosition === "top"
    readonly property bool barBottom:   ShellState.barPosition === "bottom"
    readonly property bool barLeft:     ShellState.barPosition === "left"
    readonly property bool barRight:    ShellState.barPosition === "right"
    readonly property bool barVertical: barLeft || barRight
    readonly property int  vertW:       Math.max(44, Math.min(56, (ShellState.barHeight || 42) + 4))
    readonly property int  horizGap:    ShellState.barStyle === "pills" ? 10 : (ShellState.barHeight + (ShellState.barStyle === "attached" ? 8 : 16))
    readonly property int  vertGap:     vertW + (ShellState.barStyle === "attached" ? 8 : 18)

    anchors {
        top: barTop
        bottom: barBottom || barVertical
        left: barLeft
        right: !barLeft
    }

    margins {
        top: barTop ? horizGap : 0
        bottom: barBottom ? horizGap : (barVertical ? 14 : 0)
        left: barLeft ? vertGap : 0
        right: barRight ? vertGap : (!barLeft ? 14 : 0)
    }

    readonly property real cardWidth: 422
    readonly property real maxCardHeight: Math.max(440, (screen ? screen.height : 1080) - 92)
    readonly property real naturalCardHeight: Math.max(220, headerCol.implicitHeight + tabStackCol.implicitHeight + 36)
    readonly property real cardHeight: Math.min(maxCardHeight, naturalCardHeight)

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

    readonly property string currentUser: Quickshell.env("USER") || "vitrum"

    implicitWidth: cardWidth + 20
    implicitHeight: cardHeight + 24
    color: "transparent"

    readonly property real winScreenX: barLeft
        ? vertGap
        : ((screen ? screen.width : 1920) - (barRight ? vertGap : 14) - panel.width)
    readonly property real winScreenY: barTop
        ? horizGap
        : ((screen ? screen.height : 1080) - (barBottom ? horizGap : 14) - panel.height)

    VitrumBackdrop {
        id: ccBackdrop
        screen: panel.screen
        active: panel.isExpanded || ShellState.controlCenterVisible
        captureWindows: true
        refreshMs: 360
        regionX: panel.winScreenX - 44
        regionY: panel.winScreenY - 44
        regionW: panel.width + 88
        regionH: panel.height + 88
    }

    property bool isExpanded: false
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
        }
        function onControlCenterTabChanged() {
            bodyScroll.contentY = 0;
            tabRevealAnim.restart();
        }
    }

    FocusScope {
        anchors.fill: parent
        focus: true
        Keys.onEscapePressed: {
            if (panel.effectiveTab === 2 && panel.clipQuery.length > 0) {
                panel.clipQuery = "";
                clipSearch.text = "";
            } else {
                ShellState.closeAll();
            }
        }

        LiquidMorphSurface {
            id: ccCard
            backdrop: ccBackdrop
            screenX: panel.winScreenX + x
            screenY: panel.winScreenY + y
            x: panel.barLeft ? 0 : (parent.width - width)
            y: panel.barTop ? 0 : (parent.height - height)
            expanded: panel.isExpanded
            startWidth: panel.barVertical ? panel.vertW : ShellState.rightPillWidth
            startHeight: panel.barVertical ? 52 : ShellState.barHeight
            targetWidth: panel.cardWidth
            targetHeight: panel.cardHeight
            startRadius: Math.round((panel.barVertical ? panel.vertW : ShellState.barHeight) / 2)
            targetRadius: 26

            Item {
                width: panel.cardWidth
                height: panel.cardHeight
                x: panel.barLeft ? 0 : (parent.width - width)
                y: panel.barTop ? 0 : (parent.height - height)
                opacity: ccCard.contentProgress
                scale: 0.94 + 0.06 * ccCard.contentProgress
                transformOrigin: panel.barTop ? Item.TopRight : (panel.barLeft ? Item.BottomLeft : Item.BottomRight)

                ColumnLayout {
                    anchors.fill: parent
                    anchors.leftMargin: 14
                    anchors.rightMargin: 14
                    anchors.topMargin: 13
                    anchors.bottomMargin: 13
                    spacing: 10

                    // ======================================================
                    // PINNED HEADER: User/Distro Identity + Action Trio + Gliding Tabs
                    // ======================================================
                    ColumnLayout {
                        id: headerCol
                        Layout.fillWidth: true
                        spacing: 10

                        RowLayout {
                            Layout.fillWidth: true
                            spacing: 8

                            // Distro & User Identity Pill (click -> About System)
                            Rectangle {
                                Layout.fillWidth: true
                                implicitHeight: 38
                                radius: 13
                                color: idMouse.containsMouse
                                    ? Qt.rgba(Theme.surfaceContainerHigh.r, Theme.surfaceContainerHigh.g, Theme.surfaceContainerHigh.b, panel.isSolid ? 0.92 : 0.44)
                                    : "transparent"
                                Behavior on color { ColorAnimation { duration: 140 } }

                                RowLayout {
                                    anchors.fill: parent
                                    anchors.leftMargin: 3
                                    anchors.rightMargin: 6
                                    spacing: 9

                                    Rectangle {
                                        implicitWidth: 32
                                        implicitHeight: 32
                                        radius: 10
                                        color: Qt.rgba(Theme.primary.r, Theme.primary.g, Theme.primary.b, Theme.isDark ? 0.22 : 0.16)
                                        border.width: 1
                                        border.color: Qt.rgba(Theme.primary.r, Theme.primary.g, Theme.primary.b, 0.36)

                                        Text {
                                            anchors.centerIn: parent
                                            text: ShellState.distroIcon
                                            font.family: Theme.fontIcon
                                            font.pixelSize: 16
                                            color: Theme.primary
                                        }
                                    }

                                    ColumnLayout {
                                        Layout.fillWidth: true
                                        spacing: 0

                                        Text {
                                            text: panel.currentUser
                                            font.family: Theme.fontUi
                                            font.pixelSize: 13
                                            font.weight: Font.Bold
                                            color: Theme.fgSurface
                                            elide: Text.ElideRight
                                            Layout.fillWidth: true
                                        }

                                        Text {
                                            text: ShellState.distroName
                                            font.family: Theme.fontMono
                                            font.pixelSize: 10
                                            color: Theme.fgSurfaceVariant
                                            opacity: 0.80
                                            elide: Text.ElideRight
                                            Layout.fillWidth: true
                                        }
                                    }

                                    // Compact laptop battery chip when available
                                    Rectangle {
                                        visible: PowerService.isLaptopMode && PowerService.hasBattery
                                        implicitWidth: batRow.implicitWidth + 12
                                        implicitHeight: 22
                                        radius: 11
                                        color: PowerService.batteryPercent <= 20 && !PowerService.charging
                                            ? Qt.rgba(Theme.errorColor.r, Theme.errorColor.g, Theme.errorColor.b, 0.22)
                                            : Qt.rgba(Theme.primaryContainer.r, Theme.primaryContainer.g, Theme.primaryContainer.b, 0.55)
                                        border.width: 1
                                        border.color: PowerService.batteryPercent <= 20 && !PowerService.charging
                                            ? Qt.rgba(Theme.errorColor.r, Theme.errorColor.g, Theme.errorColor.b, 0.50)
                                            : Qt.rgba(Theme.primary.r, Theme.primary.g, Theme.primary.b, 0.30)

                                        RowLayout {
                                            id: batRow
                                            anchors.centerIn: parent
                                            spacing: 3
                                            Text {
                                                text: PowerService.batteryIcon
                                                font.family: Theme.fontIcon
                                                font.pixelSize: 11
                                                color: PowerService.batteryPercent <= 20 && !PowerService.charging ? Theme.errorColor : Theme.primary
                                            }
                                            Text {
                                                text: PowerService.batteryPercent + "%"
                                                font.family: Theme.fontMono
                                                font.pixelSize: 10
                                                font.bold: true
                                                color: Theme.fgPrimaryContainer
                                            }
                                        }
                                    }
                                }

                                MouseArea {
                                    id: idMouse
                                    anchors.fill: parent
                                    hoverEnabled: true
                                    cursorShape: Qt.PointingHandCursor
                                    onClicked: ShellState.toggleAbout()
                                }
                            }

                            // Quick Action Circular Trio: Settings | Lock | Power
                            RowLayout {
                                spacing: 5

                                // Vitrum Settings
                                Rectangle {
                                    implicitWidth: 32
                                    implicitHeight: 32
                                    radius: 16
                                    scale: setBtnM.pressed ? 0.92 : 1.0
                                    Behavior on scale { NumberAnimation { duration: 110 } }
                                    color: setBtnM.containsMouse
                                        ? Qt.rgba(Theme.primaryContainer.r, Theme.primaryContainer.g, Theme.primaryContainer.b, 0.85)
                                        : panel.cardBg
                                    border.width: 1
                                    border.color: setBtnM.containsMouse
                                        ? Qt.rgba(Theme.primary.r, Theme.primary.g, Theme.primary.b, 0.55)
                                        : panel.cardBorder
                                    Behavior on color { ColorAnimation { duration: 140 } }

                                    Text {
                                        anchors.centerIn: parent
                                        text: "󰒓"
                                        font.family: Theme.fontIcon
                                        font.pixelSize: 15
                                        color: setBtnM.containsMouse ? Theme.fgPrimaryContainer : Theme.primary
                                    }

                                    MouseArea {
                                        id: setBtnM
                                        anchors.fill: parent
                                        hoverEnabled: true
                                        cursorShape: Qt.PointingHandCursor
                                        onClicked: ShellState.toggleSettings(0)
                                    }
                                }

                                // Instant Lock Screen
                                Rectangle {
                                    implicitWidth: 32
                                    implicitHeight: 32
                                    radius: 16
                                    scale: lockBtnM.pressed ? 0.92 : 1.0
                                    Behavior on scale { NumberAnimation { duration: 110 } }
                                    color: lockBtnM.containsMouse
                                        ? Qt.rgba(Theme.primaryContainer.r, Theme.primaryContainer.g, Theme.primaryContainer.b, 0.85)
                                        : panel.cardBg
                                    border.width: 1
                                    border.color: lockBtnM.containsMouse
                                        ? Qt.rgba(Theme.primary.r, Theme.primary.g, Theme.primary.b, 0.55)
                                        : panel.cardBorder
                                    Behavior on color { ColorAnimation { duration: 140 } }

                                    Text {
                                        anchors.centerIn: parent
                                        text: "󰌾"
                                        font.family: Theme.fontIcon
                                        font.pixelSize: 14
                                        color: lockBtnM.containsMouse ? Theme.fgPrimaryContainer : Theme.fgSurface
                                    }

                                    MouseArea {
                                        id: lockBtnM
                                        anchors.fill: parent
                                        hoverEnabled: true
                                        cursorShape: Qt.PointingHandCursor
                                        onClicked: ShellState.lockScreen()
                                    }
                                }

                                // Power Menu
                                Rectangle {
                                    implicitWidth: 32
                                    implicitHeight: 32
                                    radius: 16
                                    scale: pwrBtnM.pressed ? 0.92 : 1.0
                                    Behavior on scale { NumberAnimation { duration: 110 } }
                                    color: pwrBtnM.containsMouse
                                        ? Qt.rgba(Theme.errorColor.r, Theme.errorColor.g, Theme.errorColor.b, 0.28)
                                        : panel.cardBg
                                    border.width: 1
                                    border.color: pwrBtnM.containsMouse
                                        ? Qt.rgba(Theme.errorColor.r, Theme.errorColor.g, Theme.errorColor.b, 0.65)
                                        : panel.cardBorder
                                    Behavior on color { ColorAnimation { duration: 140 } }

                                    Text {
                                        anchors.centerIn: parent
                                        text: "󰐥"
                                        font.family: Theme.fontIcon
                                        font.pixelSize: 15
                                        color: Theme.errorColor
                                    }

                                    MouseArea {
                                        id: pwrBtnM
                                        anchors.fill: parent
                                        hoverEnabled: true
                                        cursorShape: Qt.PointingHandCursor
                                        onClicked: ShellState.togglePowerMenu()
                                    }
                                }
                            }
                        }

                        // Gliding-Pill Tab Switcher (Panel | Alerts | Clipboard)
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
                    // SCROLL-SAFE TAB BODY (Auto-fits tightly, scrolls only on overflow)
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

                            SequentialAnimation {
                                id: tabRevealAnim
                                NumberAnimation { target: tabStackCol; property: "opacity"; from: 0.45; to: 1.0; duration: ShellState.animMs(170); easing.type: Easing.OutCubic }
                            }

                            // ==================================================
                            // TAB 0: BENTO CONTROL PANEL
                            // ==================================================
                            ColumnLayout {
                                visible: panel.effectiveTab === 0
                                Layout.fillWidth: true
                                spacing: 10

                                // 2-Column Bento Quick Tiles Grid
                                GridLayout {
                                    visible: ShellState.ccShowWifi || ShellState.ccShowBt || ShellState.ccShowGlass || ShellState.ccShowNight || ShellState.ccShowDnd || ShellState.ccShowTheme
                                    Layout.fillWidth: true
                                    columns: 2
                                    rowSpacing: 8
                                    columnSpacing: 8

                                    // Wi-Fi Tile (LMB toggle, RMB Wi-Fi Settings)
                                    BentoTile {
                                        visible: ShellState.ccShowWifi
                                        icon: NetworkService.wifiIcon
                                        title: I18n.t("netWifi")
                                        subtitle: NetworkService.wifiEnabled
                                            ? (NetworkService.wifiSsid.length > 0
                                                ? NetworkService.wifiSsid
                                                : (NetworkService.ethernet ? "Ethernet" : I18n.t("netOn")))
                                            : I18n.t("netOff")
                                        active: NetworkService.wifiEnabled && (NetworkService.wifiSsid.length > 0 || NetworkService.ethernet)
                                        hasSubmenu: true
                                        onClicked: NetworkService.toggleWifi()
                                        onRightClicked: ShellState.toggleSettings(7)
                                    }

                                    // Bluetooth Tile with live Battery % (LMB toggle, RMB BT Settings)
                                    BentoTile {
                                        visible: ShellState.ccShowBt
                                        icon: NetworkService.btIcon
                                        title: I18n.t("netBt")
                                        subtitle: NetworkService.btPowered
                                            ? (NetworkService.btConnectedName.length > 0
                                                ? (NetworkService.btConnectedName + (NetworkService.btConnectedBattery >= 0 ? (" · " + NetworkService.btConnectedBattery + "%") : ""))
                                                : I18n.t("netOn"))
                                            : I18n.t("netOff")
                                        active: NetworkService.btPowered
                                        hasSubmenu: true
                                        onClicked: NetworkService.toggleBluetooth()
                                        onRightClicked: ShellState.toggleSettings(7)
                                    }

                                    // Surface / Glass Mode Tile (LMB cycle Solid/Frosted/Liquid, RMB Glass Settings)
                                    BentoTile {
                                        visible: ShellState.ccShowGlass
                                        icon: ShellState.glassMode === "solid" ? "󰆢" : (ShellState.glassMode === "frosted" ? "󰂵" : "󰖨")
                                        title: ShellState.glassMode === "solid"
                                            ? I18n.t("glassSolid")
                                            : (ShellState.glassMode === "optical"
                                                ? I18n.t("glassOptical")
                                                : (ShellState.glassMode === "prism" ? I18n.t("glassPrism") : I18n.t("glassSilk")))
                                        subtitle: ShellState.glassMode === "solid"
                                            ? I18n.t("ccGpuMatte")
                                            : (ShellState.glassMode === "frosted" ? I18n.t("ccBlurKawase") : I18n.t("ccSnellRefract"))
                                        active: ShellState.glassMode !== "solid"
                                        hasSubmenu: true
                                        onClicked: ShellState.toggleLiquidGlass()
                                        onRightClicked: ShellState.toggleSettings(0)
                                    }

                                    // Night Light Tile (LMB toggle, RMB Display Settings)
                                    BentoTile {
                                        visible: ShellState.ccShowNight
                                        icon: "󰈈"
                                        title: I18n.t("nightLight")
                                        subtitle: ShellState.nightLight ? (ShellState.nightLightTemp + "K") : I18n.t("netOff")
                                        active: ShellState.nightLight
                                        accentColor: Theme.tertiary
                                        hasSubmenu: true
                                        onClicked: ShellState.toggleNightLight()
                                        onRightClicked: ShellState.toggleSettings(6)
                                    }

                                    // Do Not Disturb Tile (LMB toggle, RMB Alerts Tab)
                                    BentoTile {
                                        visible: ShellState.ccShowDnd
                                        icon: NotificationService.dnd ? "󰂛" : "󰂚"
                                        title: NotificationService.dnd ? I18n.t("dndOn") : I18n.t("dndOff")
                                        subtitle: NotificationService.dnd
                                            ? I18n.t("ccSilenced")
                                            : (NotificationService.history.length > 0
                                                ? (NotificationService.history.length + " " + I18n.t("ccAlertsUnit"))
                                                : I18n.t("ccActive"))
                                        active: NotificationService.dnd
                                        onClicked: NotificationService.toggleDnd()
                                        onRightClicked: {
                                            if (ShellState.ccShowAlertsTab) {
                                                ShellState.controlCenterTab = 1;
                                                NotificationService.markAllRead();
                                            }
                                        }
                                    }

                                    // Dark / Light Appearance Tile (LMB toggle, RMB Theme Settings)
                                    BentoTile {
                                        visible: ShellState.ccShowTheme
                                        icon: Theme.isDark ? "󰖔" : "󰖙"
                                        title: Theme.isDark ? I18n.t("darkMode") : I18n.t("lightMode")
                                        subtitle: ShellState.colorPreset === "matugen" ? I18n.t("themeMatugenAuto") : ShellState.colorPreset
                                        active: !Theme.isDark
                                        hasSubmenu: true
                                        onClicked: ShellState.toggleMode()
                                        onRightClicked: ShellState.toggleSettings(1)
                                    }
                                }

                                // Game Mode Performance Banner Pill
                                Rectangle {
                                    Layout.fillWidth: true
                                    implicitHeight: 46
                                    radius: 16
                                    scale: gmMouse.pressed ? 0.98 : 1.0
                                    Behavior on scale { NumberAnimation { duration: 120 } }

                                    color: ShellState.gameMode
                                        ? Qt.rgba(Theme.tertiary.r, Theme.tertiary.g, Theme.tertiary.b, panel.isSolid ? 0.28 : (Theme.isDark ? 0.24 : 0.20))
                                        : (gmMouse.containsMouse
                                            ? Qt.rgba(Theme.surfaceContainerHighest.r, Theme.surfaceContainerHighest.g, Theme.surfaceContainerHighest.b, panel.isSolid ? 0.92 : (panel.isLiquid ? 0.22 : 0.44))
                                            : panel.cardBg)
                                    border.width: 1
                                    border.color: ShellState.gameMode
                                        ? Qt.rgba(Theme.tertiary.r, Theme.tertiary.g, Theme.tertiary.b, 0.68)
                                        : panel.cardBorder
                                    Behavior on color { ColorAnimation { duration: ShellState.animMs(160) } }
                                    Behavior on border.color { ColorAnimation { duration: ShellState.animMs(160) } }

                                    RowLayout {
                                        anchors.fill: parent
                                        anchors.leftMargin: 10
                                        anchors.rightMargin: 12
                                        spacing: 10

                                        Rectangle {
                                            implicitWidth: 30
                                            implicitHeight: 30
                                            radius: 10
                                            color: ShellState.gameMode
                                                ? Theme.tertiary
                                                : Qt.rgba(Theme.tertiary.r, Theme.tertiary.g, Theme.tertiary.b, 0.16)
                                            Text {
                                                anchors.centerIn: parent
                                                text: "󰊴"
                                                font.family: Theme.fontIcon
                                                font.pixelSize: 15
                                                color: ShellState.gameMode ? Theme.fgTertiary : Theme.tertiary
                                            }
                                        }

                                        ColumnLayout {
                                            Layout.fillWidth: true
                                            spacing: 0
                                            Text {
                                                text: I18n.t("gameMode")
                                                font.family: Theme.fontUi
                                                font.pixelSize: 12
                                                font.weight: Font.DemiBold
                                                color: Theme.fgSurface
                                                elide: Text.ElideRight
                                                Layout.fillWidth: true
                                            }
                                            Text {
                                                text: ShellState.gameMode
                                                    ? (ShellState.gameModeAutoTriggered && ShellState.gameModeTriggerApp.length > 0
                                                        ? ("Auto · " + ShellState.gameModeTriggerApp)
                                                        : I18n.t("ccGameActiveSub"))
                                                    : "SUPER + F1"
                                                font.family: Theme.fontMono
                                                font.pixelSize: 10
                                                color: Theme.fgSurfaceVariant
                                                opacity: 0.78
                                                elide: Text.ElideRight
                                                Layout.fillWidth: true
                                            }
                                        }

                                        Rectangle {
                                            implicitWidth: gmStateTxt.implicitWidth + 14
                                            implicitHeight: 22
                                            radius: 11
                                            color: ShellState.gameMode
                                                ? Theme.tertiary
                                                : Qt.rgba(Theme.surfaceContainerLow.r, Theme.surfaceContainerLow.g, Theme.surfaceContainerLow.b, 0.75)
                                            border.width: ShellState.gameMode ? 0 : 1
                                            border.color: Qt.rgba(Theme.glassBorder.r, Theme.glassBorder.g, Theme.glassBorder.b, 0.35)

                                            Text {
                                                id: gmStateTxt
                                                anchors.centerIn: parent
                                                text: ShellState.gameMode
                                                    ? (ShellState.gameModeAutoTriggered ? "AUTO • ON" : "ON")
                                                    : "OFF"
                                                font.family: Theme.fontMono
                                                font.pixelSize: 10
                                                font.bold: true
                                                color: ShellState.gameMode ? Theme.fgTertiary : Theme.fgSurfaceVariant
                                            }
                                        }
                                    }

                                    MouseArea {
                                        id: gmMouse
                                        anchors.fill: parent
                                        hoverEnabled: true
                                        cursorShape: Qt.PointingHandCursor
                                        onClicked: ShellState.toggleGameMode()
                                    }
                                }

                                // Grouped Audio, Input, Per-App Mixer & Equalizer Bento Module
                                Rectangle {
                                    visible: ShellState.ccShowVolume || ShellState.ccShowMic || ShellState.ccShowMixerEq
                                    Layout.fillWidth: true
                                    implicitHeight: audioBoxCol.implicitHeight + 20
                                    radius: 18
                                    color: panel.cardBg
                                    border.width: 1
                                    border.color: panel.cardBorder

                                    Rectangle {
                                        visible: panel.isLiquid
                                        anchors.fill: parent
                                        radius: 18
                                        gradient: Gradient {
                                            GradientStop { position: 0.0; color: Qt.rgba(1, 1, 1, Theme.isDark ? 0.07 : 0.24) }
                                            GradientStop { position: 0.35; color: "transparent" }
                                        }
                                    }

                                    Rectangle {
                                        visible: !panel.isSolid
                                        anchors.left: parent.left
                                        anchors.right: parent.right
                                        anchors.top: parent.top
                                        anchors.leftMargin: 16
                                        anchors.rightMargin: 16
                                        height: 1
                                        color: Qt.rgba(1, 1, 1, panel.isLiquid ? (Theme.isDark ? 0.28 : 0.80) : (Theme.isDark ? 0.14 : 0.62))
                                    }

                                    ColumnLayout {
                                        id: audioBoxCol
                                        anchors.left: parent.left
                                        anchors.right: parent.right
                                        anchors.top: parent.top
                                        anchors.margins: 10
                                        spacing: 7

                                        // Speaker volume + expandable output selector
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
                                                implicitWidth: 36
                                                implicitHeight: 40
                                                radius: 18
                                                color: panel.sinkListOpen
                                                    ? Theme.primaryContainer
                                                    : (sinkBtnM.containsMouse
                                                        ? Qt.rgba(Theme.surfaceContainerHighest.r, Theme.surfaceContainerHighest.g, Theme.surfaceContainerHighest.b, panel.isLiquid ? 0.32 : 0.72)
                                                        : panel.subPillBg)
                                                border.width: 1
                                                border.color: panel.sinkListOpen
                                                    ? Qt.rgba(Theme.primary.r, Theme.primary.g, Theme.primary.b, 0.60)
                                                    : panel.cardBorder
                                                Behavior on color { ColorAnimation { duration: 140 } }

                                                Text {
                                                    anchors.centerIn: parent
                                                    text: panel.sinkListOpen ? "󰅃" : "󰅀"
                                                    font.family: Theme.fontIcon
                                                    font.pixelSize: 15
                                                    color: panel.sinkListOpen ? Theme.fgPrimaryContainer : Theme.fgSurface
                                                }

                                                MouseArea {
                                                    id: sinkBtnM
                                                    anchors.fill: parent
                                                    hoverEnabled: true
                                                    cursorShape: Qt.PointingHandCursor
                                                    onClicked: {
                                                        panel.sourceListOpen = false;
                                                        panel.sinkListOpen = !panel.sinkListOpen;
                                                    }
                                                }
                                            }
                                        }

                                        // Expandable audio outputs list (sinks)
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

                                                    Layout.fillWidth: true
                                                    implicitHeight: 34
                                                    radius: 11
                                                    color: isCurrent
                                                        ? Qt.rgba(Theme.primaryContainer.r, Theme.primaryContainer.g, Theme.primaryContainer.b, 0.65)
                                                        : (sinkMouse.containsMouse
                                                            ? Qt.rgba(Theme.surfaceContainerHighest.r, Theme.surfaceContainerHighest.g, Theme.surfaceContainerHighest.b, 0.55)
                                                            : Qt.rgba(Theme.surfaceContainerLow.r, Theme.surfaceContainerLow.g, Theme.surfaceContainerLow.b, panel.isSolid ? 0.72 : 0.32))
                                                    border.width: isCurrent ? 1 : 0
                                                    border.color: Qt.rgba(Theme.primary.r, Theme.primary.g, Theme.primary.b, 0.62)

                                                    RowLayout {
                                                        anchors.fill: parent
                                                        anchors.leftMargin: 10
                                                        anchors.rightMargin: 10
                                                        spacing: 8

                                                        Text {
                                                            text: "󰓃"
                                                            font.family: Theme.fontIcon
                                                            font.pixelSize: 14
                                                            color: sinkRow.isCurrent ? Theme.primary : Theme.fgSurfaceVariant
                                                        }

                                                        Text {
                                                            Layout.fillWidth: true
                                                            text: AudioService.nodeLabel(sinkRow.modelData, I18n.t("outputFallback"))
                                                            font.family: Theme.fontUi
                                                            font.pixelSize: 12
                                                            font.weight: sinkRow.isCurrent ? Font.DemiBold : Font.Normal
                                                            color: sinkRow.isCurrent ? Theme.fgPrimaryContainer : Theme.fgSurface
                                                            elide: Text.ElideRight
                                                        }

                                                        Text {
                                                            visible: sinkRow.isCurrent
                                                            text: "󰄬"
                                                            font.family: Theme.fontIcon
                                                            font.pixelSize: 14
                                                            color: Theme.primary
                                                        }
                                                    }

                                                    MouseArea {
                                                        id: sinkMouse
                                                        anchors.fill: parent
                                                        hoverEnabled: true
                                                        cursorShape: Qt.PointingHandCursor
                                                        onClicked: {
                                                            AudioService.setDefaultSink(sinkRow.modelData);
                                                            panel.sinkListOpen = false;
                                                        }
                                                    }
                                                }
                                            }
                                        }

                                        // Microphone volume + expandable input selector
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
                                                implicitWidth: 36
                                                implicitHeight: 40
                                                radius: 18
                                                color: panel.sourceListOpen
                                                    ? Theme.primaryContainer
                                                    : (srcBtnM.containsMouse
                                                        ? Qt.rgba(Theme.surfaceContainerHighest.r, Theme.surfaceContainerHighest.g, Theme.surfaceContainerHighest.b, panel.isLiquid ? 0.32 : 0.72)
                                                        : panel.subPillBg)
                                                border.width: 1
                                                border.color: panel.sourceListOpen
                                                    ? Qt.rgba(Theme.primary.r, Theme.primary.g, Theme.primary.b, 0.60)
                                                    : panel.cardBorder
                                                Behavior on color { ColorAnimation { duration: 140 } }

                                                Text {
                                                    anchors.centerIn: parent
                                                    text: panel.sourceListOpen ? "󰅃" : "󰅀"
                                                    font.family: Theme.fontIcon
                                                    font.pixelSize: 15
                                                    color: panel.sourceListOpen ? Theme.fgPrimaryContainer : Theme.fgSurface
                                                }

                                                MouseArea {
                                                    id: srcBtnM
                                                    anchors.fill: parent
                                                    hoverEnabled: true
                                                    cursorShape: Qt.PointingHandCursor
                                                    onClicked: {
                                                        panel.sinkListOpen = false;
                                                        panel.sourceListOpen = !panel.sourceListOpen;
                                                    }
                                                }
                                            }
                                        }

                                        // Expandable audio inputs / microphones list (sources)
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

                                                    Layout.fillWidth: true
                                                    implicitHeight: 34
                                                    radius: 11
                                                    color: isCurrent
                                                        ? Qt.rgba(Theme.primaryContainer.r, Theme.primaryContainer.g, Theme.primaryContainer.b, 0.65)
                                                        : (srcMouse.containsMouse
                                                            ? Qt.rgba(Theme.surfaceContainerHighest.r, Theme.surfaceContainerHighest.g, Theme.surfaceContainerHighest.b, 0.55)
                                                            : Qt.rgba(Theme.surfaceContainerLow.r, Theme.surfaceContainerLow.g, Theme.surfaceContainerLow.b, panel.isSolid ? 0.72 : 0.32))
                                                    border.width: isCurrent ? 1 : 0
                                                    border.color: Qt.rgba(Theme.primary.r, Theme.primary.g, Theme.primary.b, 0.62)

                                                    RowLayout {
                                                        anchors.fill: parent
                                                        anchors.leftMargin: 10
                                                        anchors.rightMargin: 10
                                                        spacing: 8

                                                        Text {
                                                            text: "󰍬"
                                                            font.family: Theme.fontIcon
                                                            font.pixelSize: 14
                                                            color: srcRow.isCurrent ? Theme.primary : Theme.fgSurfaceVariant
                                                        }

                                                        Text {
                                                            Layout.fillWidth: true
                                                            text: AudioService.nodeLabel(srcRow.modelData, I18n.t("micFallback"))
                                                            font.family: Theme.fontUi
                                                            font.pixelSize: 12
                                                            font.weight: srcRow.isCurrent ? Font.DemiBold : Font.Normal
                                                            color: srcRow.isCurrent ? Theme.fgPrimaryContainer : Theme.fgSurface
                                                            elide: Text.ElideRight
                                                        }

                                                        Text {
                                                            visible: srcRow.isCurrent
                                                            text: "󰄬"
                                                            font.family: Theme.fontIcon
                                                            font.pixelSize: 14
                                                            color: Theme.primary
                                                        }
                                                    }

                                                    MouseArea {
                                                        id: srcMouse
                                                        anchors.fill: parent
                                                        hoverEnabled: true
                                                        cursorShape: Qt.PointingHandCursor
                                                        onClicked: {
                                                            AudioService.setDefaultSource(srcRow.modelData);
                                                            panel.sourceListOpen = false;
                                                        }
                                                    }
                                                }
                                            }
                                        }

                                        // Quick Per-App Mixer + 10-Band EQ Pills
                                        RowLayout {
                                            visible: ShellState.ccShowMixerEq
                                            Layout.fillWidth: true
                                            spacing: 6

                                            Rectangle {
                                                Layout.fillWidth: true
                                                implicitHeight: 32
                                                radius: 12
                                                color: panel.mixerListOpen
                                                    ? Theme.primaryContainer
                                                    : (mixBtnM.containsMouse
                                                        ? Qt.rgba(Theme.surfaceContainerHighest.r, Theme.surfaceContainerHighest.g, Theme.surfaceContainerHighest.b, panel.isLiquid ? 0.30 : 0.72)
                                                        : panel.subPillBg)
                                                border.width: 1
                                                border.color: panel.mixerListOpen
                                                    ? Qt.rgba(Theme.primary.r, Theme.primary.g, Theme.primary.b, 0.58)
                                                    : panel.cardBorder
                                                Behavior on color { ColorAnimation { duration: 140 } }

                                                RowLayout {
                                                    anchors.centerIn: parent
                                                    spacing: 6
                                                    Text {
                                                        text: "󰎈"
                                                        font.family: Theme.fontIcon
                                                        font.pixelSize: 13
                                                        color: panel.mixerListOpen ? Theme.fgPrimaryContainer : Theme.primary
                                                    }
                                                    Text {
                                                        text: I18n.t("ccMixerShort") + (AudioService.appStreams.length > 0 ? (" · " + AudioService.appStreams.length) : "")
                                                        font.family: Theme.fontUi
                                                        font.pixelSize: 11
                                                        font.weight: panel.mixerListOpen ? Font.DemiBold : Font.Medium
                                                        color: panel.mixerListOpen ? Theme.fgPrimaryContainer : Theme.fgSurface
                                                    }
                                                }

                                                MouseArea {
                                                    id: mixBtnM
                                                    anchors.fill: parent
                                                    hoverEnabled: true
                                                    cursorShape: Qt.PointingHandCursor
                                                    onClicked: {
                                                        panel.sinkListOpen = false;
                                                        panel.sourceListOpen = false;
                                                        panel.mixerListOpen = !panel.mixerListOpen;
                                                    }
                                                }
                                            }

                                            Rectangle {
                                                Layout.fillWidth: true
                                                implicitHeight: 32
                                                radius: 12
                                                color: ShellState.eqEnabled
                                                    ? Theme.primaryContainer
                                                    : (eqBtnM.containsMouse
                                                        ? Qt.rgba(Theme.surfaceContainerHighest.r, Theme.surfaceContainerHighest.g, Theme.surfaceContainerHighest.b, panel.isLiquid ? 0.30 : 0.72)
                                                        : panel.subPillBg)
                                                border.width: 1
                                                border.color: ShellState.eqEnabled
                                                    ? Qt.rgba(Theme.primary.r, Theme.primary.g, Theme.primary.b, 0.58)
                                                    : panel.cardBorder
                                                Behavior on color { ColorAnimation { duration: 140 } }

                                                RowLayout {
                                                    anchors.centerIn: parent
                                                    spacing: 6
                                                    Text {
                                                        text: "󰺢"
                                                        font.family: Theme.fontIcon
                                                        font.pixelSize: 14
                                                        color: ShellState.eqEnabled ? Theme.fgPrimaryContainer : Theme.tertiary
                                                    }
                                                    Text {
                                                        text: ShellState.eqEnabled ? ("EQ · " + ShellState.eqPreset) : "Equalizer"
                                                        font.family: Theme.fontUi
                                                        font.pixelSize: 11
                                                        font.weight: ShellState.eqEnabled ? Font.DemiBold : Font.Medium
                                                        color: ShellState.eqEnabled ? Theme.fgPrimaryContainer : Theme.fgSurface
                                                    }
                                                }

                                                MouseArea {
                                                    id: eqBtnM
                                                    anchors.fill: parent
                                                    hoverEnabled: true
                                                    acceptedButtons: Qt.LeftButton | Qt.RightButton
                                                    cursorShape: Qt.PointingHandCursor
                                                    onClicked: mouse => {
                                                        if (mouse.button === Qt.RightButton) ShellState.toggleAudioPopup();
                                                        else ShellState.toggleEq();
                                                    }
                                                }
                                            }
                                        }

                                        // Inline Expandable Per-App Mixer
                                        AppMixerList {
                                            visible: ShellState.ccShowMixerEq && panel.mixerListOpen
                                            Layout.fillWidth: true
                                            showEmptyHint: true
                                        }
                                    }
                                }

                                // Grouped Laptop Display Brightness + Power Profiles Module (auto-hidden on Desktop PCs)
                                Rectangle {
                                    visible: PowerService.showBrightnessUi || PowerService.showPowerProfilesUi
                                    Layout.fillWidth: true
                                    implicitHeight: laptopCol.implicitHeight + 20
                                    radius: 18
                                    color: panel.cardBg
                                    border.width: 1
                                    border.color: panel.cardBorder

                                    ColumnLayout {
                                        id: laptopCol
                                        anchors.left: parent.left
                                        anchors.right: parent.right
                                        anchors.top: parent.top
                                        anchors.margins: 10
                                        spacing: 8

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

                                // Palette Bento Card (Matugen Live Scheme Selector)
                                Rectangle {
                                    visible: ShellState.ccShowPalette
                                    Layout.fillWidth: true
                                    implicitHeight: palCol.implicitHeight + 18
                                    radius: 18
                                    color: panel.cardBg
                                    border.width: 1
                                    border.color: panel.cardBorder

                                    Rectangle {
                                        visible: panel.isLiquid
                                        anchors.fill: parent
                                        radius: 18
                                        gradient: Gradient {
                                            GradientStop { position: 0.0; color: Qt.rgba(1, 1, 1, Theme.isDark ? 0.07 : 0.24) }
                                            GradientStop { position: 0.40; color: "transparent" }
                                        }
                                    }

                                    ColumnLayout {
                                        id: palCol
                                        anchors.left: parent.left
                                        anchors.right: parent.right
                                        anchors.top: parent.top
                                        anchors.margins: 9
                                        spacing: 7

                                        RowLayout {
                                            Layout.fillWidth: true
                                            spacing: 6

                                            Text {
                                                text: "󰏘"
                                                font.family: Theme.fontIcon
                                                font.pixelSize: 13
                                                color: Theme.primary
                                            }
                                            Text {
                                                text: I18n.t("paletteTitle")
                                                font.family: Theme.fontUi
                                                font.pixelSize: 11
                                                font.weight: Font.DemiBold
                                                color: Theme.fgSurfaceVariant
                                                Layout.fillWidth: true
                                            }
                                            Rectangle {
                                                implicitWidth: presetChipTxt.implicitWidth + 12
                                                implicitHeight: 20
                                                radius: 10
                                                color: presetChipM.containsMouse
                                                    ? Qt.rgba(Theme.primary.r, Theme.primary.g, Theme.primary.b, 0.24)
                                                    : Qt.rgba(Theme.surfaceContainerLow.r, Theme.surfaceContainerLow.g, Theme.surfaceContainerLow.b, 0.70)
                                                border.width: 1
                                                border.color: Qt.rgba(Theme.primary.r, Theme.primary.g, Theme.primary.b, 0.30)

                                                Text {
                                                    id: presetChipTxt
                                                    anchors.centerIn: parent
                                                    text: ShellState.colorPreset === "matugen" ? "Matugen" : ShellState.colorPreset
                                                    font.family: Theme.fontMono
                                                    font.pixelSize: 10
                                                    color: Theme.primary
                                                }
                                                MouseArea {
                                                    id: presetChipM
                                                    anchors.fill: parent
                                                    hoverEnabled: true
                                                    cursorShape: Qt.PointingHandCursor
                                                    onClicked: ShellState.toggleSettings(1)
                                                }
                                            }
                                        }

                                        SegmentedControl {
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
                                    }
                                }

                                // Utility Action Footer Strip (Record | Capture | Wallpapers)
                                RowLayout {
                                    visible: ShellState.ccShowFooter
                                    Layout.fillWidth: true
                                    spacing: 8

                                    // Screen Recorder (LMB Screen / Stop, RMB Region)
                                    Rectangle {
                                        Layout.fillWidth: true
                                        implicitHeight: 40
                                        radius: 14
                                        scale: recFootM.pressed ? 0.96 : 1.0
                                        Behavior on scale { NumberAnimation { duration: 110 } }
                                        color: RecorderService.isRecording
                                            ? Qt.rgba(Theme.errorColor.r, Theme.errorColor.g, Theme.errorColor.b, 0.26)
                                            : (recFootM.containsMouse
                                                ? Qt.rgba(Theme.surfaceContainerHighest.r, Theme.surfaceContainerHighest.g, Theme.surfaceContainerHighest.b, panel.isSolid ? 0.94 : (panel.isLiquid ? 0.24 : 0.48))
                                                : panel.cardBg)
                                        border.width: 1
                                        border.color: RecorderService.isRecording
                                            ? Qt.rgba(Theme.errorColor.r, Theme.errorColor.g, Theme.errorColor.b, 0.65)
                                            : panel.cardBorder
                                        Behavior on color { ColorAnimation { duration: 140 } }

                                        RowLayout {
                                            anchors.centerIn: parent
                                            spacing: 6
                                            Text {
                                                text: "󰑊"
                                                font.family: Theme.fontIcon
                                                font.pixelSize: 15
                                                color: RecorderService.isRecording ? Theme.errorColor : Theme.tertiary
                                            }
                                            Text {
                                                text: RecorderService.isRecording ? RecorderService.formattedTime : I18n.t("record")
                                                font.family: RecorderService.isRecording ? Theme.fontMono : Theme.fontUi
                                                font.pixelSize: 12
                                                font.weight: Font.Medium
                                                color: RecorderService.isRecording ? Theme.errorColor : Theme.fgSurface
                                            }
                                        }

                                        MouseArea {
                                            id: recFootM
                                            anchors.fill: parent
                                            hoverEnabled: true
                                            acceptedButtons: Qt.LeftButton | Qt.RightButton
                                            cursorShape: Qt.PointingHandCursor
                                            onClicked: mouse => {
                                                ShellState.closeAll();
                                                if (RecorderService.isRecording) RecorderService.stop();
                                                else if (mouse.button === Qt.RightButton) RecorderService.startRegion();
                                                else RecorderService.startScreen();
                                            }
                                        }
                                    }

                                    // Capture Studio HUD (Screenshot + Color Picker)
                                    Rectangle {
                                        Layout.fillWidth: true
                                        implicitHeight: 40
                                        radius: 14
                                        scale: capFootM.pressed ? 0.96 : 1.0
                                        Behavior on scale { NumberAnimation { duration: 110 } }
                                        color: capFootM.containsMouse
                                            ? Qt.rgba(Theme.surfaceContainerHighest.r, Theme.surfaceContainerHighest.g, Theme.surfaceContainerHighest.b, panel.isSolid ? 0.94 : (panel.isLiquid ? 0.24 : 0.48))
                                            : panel.cardBg
                                        border.width: 1
                                        border.color: panel.cardBorder
                                        Behavior on color { ColorAnimation { duration: 140 } }

                                        RowLayout {
                                            anchors.centerIn: parent
                                            spacing: 6
                                            Text { text: "󰹑"; font.family: Theme.fontIcon; font.pixelSize: 15; color: Theme.secondary }
                                            Text { text: I18n.t("capShort"); font.family: Theme.fontUi; font.pixelSize: 12; font.weight: Font.Medium; color: Theme.fgSurface }
                                        }

                                        MouseArea {
                                            id: capFootM
                                            anchors.fill: parent
                                            hoverEnabled: true
                                            cursorShape: Qt.PointingHandCursor
                                            onClicked: ShellState.toggleCaptureHub()
                                        }
                                    }

                                    // 3D Wallpaper Carousel & Wallhaven Browser
                                    Rectangle {
                                        Layout.fillWidth: true
                                        implicitHeight: 40
                                        radius: 14
                                        scale: wallFootM.pressed ? 0.96 : 1.0
                                        Behavior on scale { NumberAnimation { duration: 110 } }
                                        color: wallFootM.containsMouse
                                            ? Qt.rgba(Theme.surfaceContainerHighest.r, Theme.surfaceContainerHighest.g, Theme.surfaceContainerHighest.b, panel.isSolid ? 0.94 : (panel.isLiquid ? 0.24 : 0.48))
                                            : panel.cardBg
                                        border.width: 1
                                        border.color: panel.cardBorder
                                        Behavior on color { ColorAnimation { duration: 140 } }

                                        RowLayout {
                                            anchors.centerIn: parent
                                            spacing: 6
                                            Text { text: "󰸉"; font.family: Theme.fontIcon; font.pixelSize: 15; color: Theme.primary }
                                            Text { text: I18n.t("wallpapers"); font.family: Theme.fontUi; font.pixelSize: 12; font.weight: Font.Medium; color: Theme.fgSurface }
                                        }

                                        MouseArea {
                                            id: wallFootM
                                            anchors.fill: parent
                                            hoverEnabled: true
                                            cursorShape: Qt.PointingHandCursor
                                            onClicked: ShellState.toggleWallpaperPicker()
                                        }
                                    }
                                }
                            }

                            // ==================================================
                            // TAB 1: NOTIFICATION CENTER (Alerts)
                            // ==================================================
                            ColumnLayout {
                                visible: panel.effectiveTab === 1
                                Layout.fillWidth: true
                                spacing: 10

                                RowLayout {
                                    Layout.fillWidth: true
                                    spacing: 8

                                    Rectangle {
                                        Layout.fillWidth: true
                                        implicitHeight: 36
                                        radius: 14
                                        color: NotificationService.dnd
                                            ? Theme.primaryContainer
                                            : (dndTabM.containsMouse
                                                ? Qt.rgba(Theme.surfaceContainerHighest.r, Theme.surfaceContainerHighest.g, Theme.surfaceContainerHighest.b, 0.56)
                                                : Qt.rgba(Theme.surfaceContainerHigh.r, Theme.surfaceContainerHigh.g, Theme.surfaceContainerHigh.b, panel.isSolid ? 0.88 : 0.34))
                                        border.width: 1
                                        border.color: NotificationService.dnd
                                            ? Qt.rgba(Theme.primary.r, Theme.primary.g, Theme.primary.b, 0.58)
                                            : Qt.rgba(Theme.glassBorder.r, Theme.glassBorder.g, Theme.glassBorder.b, 0.32)
                                        Behavior on color { ColorAnimation { duration: 150 } }

                                        RowLayout {
                                            anchors.centerIn: parent
                                            spacing: 6
                                            Text {
                                                text: NotificationService.dnd ? "󰂛" : "󰂚"
                                                font.family: Theme.fontIcon
                                                font.pixelSize: 14
                                                color: NotificationService.dnd ? Theme.fgPrimaryContainer : Theme.primary
                                            }
                                            Text {
                                                text: NotificationService.dnd ? I18n.t("dndEnabled") : I18n.t("dndOff")
                                                font.family: Theme.fontUi
                                                font.pixelSize: 12
                                                font.weight: Font.Medium
                                                color: NotificationService.dnd ? Theme.fgPrimaryContainer : Theme.fgSurface
                                            }
                                        }

                                        MouseArea {
                                            id: dndTabM
                                            anchors.fill: parent
                                            hoverEnabled: true
                                            cursorShape: Qt.PointingHandCursor
                                            onClicked: NotificationService.toggleDnd()
                                        }
                                    }

                                    Rectangle {
                                        implicitWidth: 108
                                        implicitHeight: 36
                                        radius: 14
                                        color: (NotificationService.history.length > 0 && clrTabM.containsMouse)
                                            ? Qt.rgba(Theme.errorColor.r, Theme.errorColor.g, Theme.errorColor.b, 0.24)
                                            : Qt.rgba(Theme.surfaceContainerHigh.r, Theme.surfaceContainerHigh.g, Theme.surfaceContainerHigh.b, panel.isSolid ? 0.88 : 0.34)
                                        border.width: 1
                                        border.color: (NotificationService.history.length > 0 && clrTabM.containsMouse)
                                            ? Qt.rgba(Theme.errorColor.r, Theme.errorColor.g, Theme.errorColor.b, 0.55)
                                            : Qt.rgba(Theme.glassBorder.r, Theme.glassBorder.g, Theme.glassBorder.b, 0.32)
                                        Behavior on color { ColorAnimation { duration: 140 } }

                                        RowLayout {
                                            anchors.centerIn: parent
                                            spacing: 5
                                            Text {
                                                text: "󰆴"
                                                font.family: Theme.fontIcon
                                                font.pixelSize: 14
                                                color: NotificationService.history.length > 0 ? Theme.errorColor : Theme.outline
                                            }
                                            Text {
                                                text: I18n.t("clear")
                                                font.family: Theme.fontUi
                                                font.pixelSize: 12
                                                font.weight: Font.Medium
                                                color: NotificationService.history.length > 0 ? Theme.fgSurface : Theme.outline
                                            }
                                        }

                                        MouseArea {
                                            id: clrTabM
                                            anchors.fill: parent
                                            hoverEnabled: true
                                            enabled: NotificationService.history.length > 0
                                            cursorShape: Qt.PointingHandCursor
                                            onClicked: NotificationService.clearAll()
                                        }
                                    }
                                }

                                ListView {
                                    Layout.fillWidth: true
                                    implicitHeight: 344
                                    spacing: 8
                                    clip: true
                                    boundsBehavior: Flickable.StopAtBounds
                                    model: NotificationService.history

                                    delegate: Rectangle {
                                        id: histCard
                                        required property var modelData
                                        width: ListView.view.width
                                        implicitHeight: histCol.implicitHeight + 20
                                        radius: 16
                                        color: histCard.modelData.isCritical
                                            ? Qt.rgba(Theme.errorColor.r, Theme.errorColor.g, Theme.errorColor.b, panel.isSolid ? 0.24 : 0.18)
                                            : panel.cardBg
                                        border.width: 1
                                        border.color: histCard.modelData.isCritical
                                            ? Qt.rgba(Theme.errorColor.r, Theme.errorColor.g, Theme.errorColor.b, 0.58)
                                            : panel.cardBorder

                                        // Critical left accent stripe
                                        Rectangle {
                                            visible: histCard.modelData.isCritical
                                            anchors.left: parent.left
                                            anchors.top: parent.top
                                            anchors.bottom: parent.bottom
                                            anchors.topMargin: 10
                                            anchors.bottomMargin: 10
                                            anchors.leftMargin: 3
                                            width: 3
                                            radius: 2
                                            color: Theme.errorColor
                                        }

                                        ColumnLayout {
                                            id: histCol
                                            anchors.left: parent.left
                                            anchors.right: parent.right
                                            anchors.top: parent.top
                                            anchors.margins: 10
                                            anchors.leftMargin: histCard.modelData.isCritical ? 13 : 10
                                            spacing: 4

                                            RowLayout {
                                                Layout.fillWidth: true
                                                spacing: 6

                                                Rectangle {
                                                    implicitWidth: appNmTxt.implicitWidth + 10
                                                    implicitHeight: 18
                                                    radius: 6
                                                    color: histCard.modelData.isCritical
                                                        ? Qt.rgba(Theme.errorColor.r, Theme.errorColor.g, Theme.errorColor.b, 0.22)
                                                        : Qt.rgba(Theme.primary.r, Theme.primary.g, Theme.primary.b, 0.16)
                                                    Text {
                                                        id: appNmTxt
                                                        anchors.centerIn: parent
                                                        text: histCard.modelData.appName
                                                        font.family: Theme.fontUi
                                                        font.pixelSize: 10
                                                        font.weight: Font.DemiBold
                                                        color: histCard.modelData.isCritical ? Theme.errorColor : Theme.primary
                                                    }
                                                }

                                                Item { Layout.fillWidth: true }

                                                Text {
                                                    text: histCard.modelData.time
                                                    font.family: Theme.fontMono
                                                    font.pixelSize: 10
                                                    color: Theme.fgSurfaceVariant
                                                    opacity: 0.78
                                                }

                                                Text {
                                                    text: "󰅖"
                                                    font.family: Theme.fontIcon
                                                    font.pixelSize: 12
                                                    color: Theme.fgSurfaceVariant

                                                    MouseArea {
                                                        anchors.fill: parent
                                                        anchors.margins: -5
                                                        cursorShape: Qt.PointingHandCursor
                                                        onClicked: NotificationService.removeFromHistory(histCard.modelData.uid)
                                                    }
                                                }
                                            }

                                            Text {
                                                Layout.fillWidth: true
                                                text: histCard.modelData.summary
                                                font.family: Theme.fontUi
                                                font.pixelSize: 12
                                                font.weight: Font.Bold
                                                color: Theme.fgSurface
                                                wrapMode: Text.WordWrap
                                                maximumLineCount: 2
                                                elide: Text.ElideRight
                                            }

                                            Text {
                                                Layout.fillWidth: true
                                                visible: histCard.modelData.body.length > 0
                                                text: histCard.modelData.body
                                                font.family: Theme.fontUi
                                                font.pixelSize: 11
                                                color: Theme.fgSurfaceVariant
                                                wrapMode: Text.WordWrap
                                                maximumLineCount: 3
                                                elide: Text.ElideRight
                                            }
                                        }
                                    }

                                    // Empty notification state
                                    ColumnLayout {
                                        anchors.centerIn: parent
                                        visible: NotificationService.history.length === 0
                                        spacing: 10

                                        Rectangle {
                                            Layout.alignment: Qt.AlignHCenter
                                            implicitWidth: 56
                                            implicitHeight: 56
                                            radius: 18
                                            color: Qt.rgba(Theme.surfaceContainerHigh.r, Theme.surfaceContainerHigh.g, Theme.surfaceContainerHigh.b, panel.isSolid ? 0.86 : 0.35)
                                            border.width: 1
                                            border.color: Qt.rgba(Theme.glassBorder.r, Theme.glassBorder.g, Theme.glassBorder.b, 0.30)

                                            Text {
                                                anchors.centerIn: parent
                                                text: NotificationService.dnd ? "󰂛" : "󰂚"
                                                font.family: Theme.fontIcon
                                                font.pixelSize: 26
                                                color: Theme.outline
                                            }
                                        }

                                        Text {
                                            Layout.alignment: Qt.AlignHCenter
                                            text: NotificationService.dnd ? I18n.t("dndModeLabel") : I18n.t("noNotifications")
                                            font.family: Theme.fontUi
                                            font.pixelSize: 12
                                            font.weight: Font.Medium
                                            color: Theme.fgSurfaceVariant
                                        }
                                    }
                                }
                            }

                            // ==================================================
                            // TAB 2: SMART CLIPBOARD + EMOJI + NERD FONT ICONS
                            // ==================================================
                            ColumnLayout {
                                visible: panel.effectiveTab === 2
                                Layout.fillWidth: true
                                spacing: 10

                                // Gliding Sub-tab Switcher: History | Emoji | Icons
                                SegmentedControl {
                                    compact: true
                                    model: [
                                        { id: 0, icon: "󰅍", label: I18n.t("clipSubHistory") },
                                        { id: 1, icon: "󰞅", label: I18n.t("clipSubEmoji") },
                                        { id: 2, icon: "󰣇", label: I18n.t("clipSubIcons") }
                                    ]
                                    currentValue: ShellState.clipSubTab
                                    onSelected: subIdx => {
                                        ShellState.clipSubTab = subIdx;
                                        if (subIdx === 0) ShellState.refreshClipboard();
                                    }
                                }

                                // Sub-tab 1 & 2: Emoji / Nerd Font Picker
                                EmojiPickerGrid {
                                    visible: ShellState.clipSubTab === 1 || ShellState.clipSubTab === 2
                                    Layout.fillWidth: true
                                    mode: ShellState.clipSubTab === 2 ? "icons" : "emoji"
                                }

                                // Sub-tab 0: Unified Recessed Search Bar + Wipe Button
                                RowLayout {
                                    visible: ShellState.clipSubTab === 0
                                    Layout.fillWidth: true
                                    spacing: 8

                                    Rectangle {
                                        Layout.fillWidth: true
                                        implicitHeight: 36
                                        radius: 13
                                        color: Qt.rgba(Theme.surfaceContainerLow.r, Theme.surfaceContainerLow.g, Theme.surfaceContainerLow.b, panel.isSolid ? 0.94 : (Theme.isDark ? 0.50 : 0.62))
                                        border.width: 1
                                        border.color: clipSearch.activeFocus
                                            ? Theme.primary
                                            : Qt.rgba(Theme.glassBorder.r, Theme.glassBorder.g, Theme.glassBorder.b, 0.38)
                                        Behavior on border.color { ColorAnimation { duration: 140 } }

                                        RowLayout {
                                            anchors.fill: parent
                                            anchors.leftMargin: 11
                                            anchors.rightMargin: 10
                                            spacing: 8

                                            Text {
                                                text: "󰍉"
                                                font.family: Theme.fontIcon
                                                font.pixelSize: 14
                                                color: clipSearch.activeFocus ? Theme.primary : Theme.fgSurfaceVariant
                                            }

                                            TextInput {
                                                id: clipSearch
                                                Layout.fillWidth: true
                                                font.family: Theme.fontUi
                                                font.pixelSize: 12
                                                color: Theme.fgSurface
                                                selectionColor: Theme.primaryContainer
                                                selectedTextColor: Theme.fgPrimaryContainer
                                                clip: true

                                                onTextChanged: panel.clipQuery = text
                                                Keys.onEscapePressed: {
                                                    if (text.length > 0) text = "";
                                                    else ShellState.closeAll();
                                                }

                                                Text {
                                                    anchors.verticalCenter: parent.verticalCenter
                                                    text: I18n.t("searchClipboard")
                                                    font.family: Theme.fontUi
                                                    font.pixelSize: 12
                                                    color: Theme.fgSurfaceVariant
                                                    opacity: 0.65
                                                    visible: clipSearch.text.length === 0
                                                }
                                            }

                                            Text {
                                                visible: clipSearch.text.length > 0
                                                text: "󰅖"
                                                font.family: Theme.fontIcon
                                                font.pixelSize: 12
                                                color: Theme.fgSurfaceVariant
                                                MouseArea {
                                                    anchors.fill: parent
                                                    anchors.margins: -4
                                                    cursorShape: Qt.PointingHandCursor
                                                    onClicked: clipSearch.text = ""
                                                }
                                            }
                                        }
                                    }

                                    Rectangle {
                                        implicitWidth: 36
                                        implicitHeight: 36
                                        radius: 13
                                        color: ((ShellState.clipboardItems || []).length > 0 && wipeClipM.containsMouse)
                                            ? Qt.rgba(Theme.errorColor.r, Theme.errorColor.g, Theme.errorColor.b, 0.24)
                                            : Qt.rgba(Theme.surfaceContainerHigh.r, Theme.surfaceContainerHigh.g, Theme.surfaceContainerHigh.b, panel.isSolid ? 0.88 : 0.36)
                                        border.width: 1
                                        border.color: ((ShellState.clipboardItems || []).length > 0 && wipeClipM.containsMouse)
                                            ? Qt.rgba(Theme.errorColor.r, Theme.errorColor.g, Theme.errorColor.b, 0.55)
                                            : Qt.rgba(Theme.glassBorder.r, Theme.glassBorder.g, Theme.glassBorder.b, 0.32)

                                        Text {
                                            anchors.centerIn: parent
                                            text: "󰆴"
                                            font.family: Theme.fontIcon
                                            font.pixelSize: 15
                                            color: (ShellState.clipboardItems || []).length > 0 ? Theme.errorColor : Theme.outline
                                        }

                                        MouseArea {
                                            id: wipeClipM
                                            anchors.fill: parent
                                            hoverEnabled: true
                                            enabled: (ShellState.clipboardItems || []).length > 0
                                            cursorShape: Qt.PointingHandCursor
                                            onClicked: ShellState.wipeClipboard()
                                        }
                                    }
                                }

                                // Clipboard entries list (text + live HEX color swatches + image thumbnails)
                                ListView {
                                    visible: ShellState.clipSubTab === 0
                                    Layout.fillWidth: true
                                    implicitHeight: 300
                                    spacing: 7
                                    clip: true
                                    boundsBehavior: Flickable.StopAtBounds
                                    model: panel.filteredClipboard

                                    delegate: Rectangle {
                                        id: clipRow
                                        required property var modelData
                                        width: ListView.view.width
                                        height: modelData.isImage ? 80 : Math.max(46, clipText.implicitHeight + 20)
                                        radius: 15
                                        color: clipRowMouse.containsMouse
                                            ? Qt.rgba(Theme.primaryContainer.r, Theme.primaryContainer.g, Theme.primaryContainer.b, panel.isLiquid ? 0.36 : 0.52)
                                            : panel.cardBg
                                        border.width: 1
                                        border.color: clipRowMouse.containsMouse
                                            ? Qt.rgba(Theme.primary.r, Theme.primary.g, Theme.primary.b, 0.62)
                                            : panel.cardBorder
                                        Behavior on color { ColorAnimation { duration: 130 } }

                                        MouseArea {
                                            id: clipRowMouse
                                            anchors.fill: parent
                                            hoverEnabled: true
                                            cursorShape: Qt.PointingHandCursor
                                            onClicked: ShellState.copyClipboardItem(clipRow.modelData.id)
                                        }

                                        RowLayout {
                                            anchors.fill: parent
                                            anchors.leftMargin: 10
                                            anchors.rightMargin: 10
                                            spacing: 10

                                            Item {
                                                readonly property string hexSwatch: {
                                                    if (clipRow.modelData.isImage || !clipRow.modelData.preview) return "";
                                                    const s = String(clipRow.modelData.preview).trim();
                                                    const m = s.match(/^#([0-9a-fA-F]{6}|[0-9a-fA-F]{8}|[0-9a-fA-F]{3})$/)
                                                        || s.match(/(?:^|\s)(#[0-9a-fA-F]{6})(?:\b|$)/);
                                                    return m ? (m[1].startsWith("#") ? m[1] : ("#" + m[1])) : "";
                                                }
                                                implicitWidth: clipRow.modelData.isImage ? 96 : 28
                                                implicitHeight: clipRow.modelData.isImage ? 62 : 28

                                                RoundedImage {
                                                    visible: clipRow.modelData.isImage && clipRow.modelData.imagePath.length > 0
                                                    anchors.fill: parent
                                                    radius: 10
                                                    source: clipRow.modelData.imagePath.length > 0 ? ("file://" + clipRow.modelData.imagePath) : ""
                                                    sourceWidth: 192
                                                    sourceHeight: 124
                                                }

                                                Rectangle {
                                                    visible: !clipRow.modelData.isImage && parent.hexSwatch.length > 0
                                                    anchors.fill: parent
                                                    radius: 9
                                                    color: parent.hexSwatch.length > 0 ? parent.hexSwatch : "transparent"
                                                    border.width: 1
                                                    border.color: Qt.rgba(1, 1, 1, Theme.isDark ? 0.50 : 0.80)
                                                }

                                                Rectangle {
                                                    visible: !clipRow.modelData.isImage && parent.hexSwatch.length === 0
                                                    anchors.fill: parent
                                                    radius: 9
                                                    color: Qt.rgba(Theme.primary.r, Theme.primary.g, Theme.primary.b, 0.16)

                                                    Text {
                                                        anchors.centerIn: parent
                                                        text: "󰆏"
                                                        font.family: Theme.fontIcon
                                                        font.pixelSize: 13
                                                        color: Theme.primary
                                                    }
                                                }
                                            }

                                            Text {
                                                id: clipText
                                                Layout.fillWidth: true
                                                text: clipRow.modelData.isImage
                                                    ? (I18n.t("imageLabel") + "\n" + clipRow.modelData.preview.replace(/^\[\[ binary data\s*/i, "").replace(/\s*\]\]$/, ""))
                                                    : clipRow.modelData.preview
                                                font.family: clipRow.modelData.isImage ? Theme.fontMono : Theme.fontUi
                                                font.pixelSize: clipRow.modelData.isImage ? 10 : 12
                                                color: Theme.fgSurface
                                                wrapMode: Text.WordWrap
                                                maximumLineCount: 3
                                                elide: Text.ElideRight
                                            }

                                            Text {
                                                text: "󰆴"
                                                font.family: Theme.fontIcon
                                                font.pixelSize: 13
                                                color: Theme.errorColor
                                                opacity: clipRowMouse.containsMouse ? 1.0 : 0.42
                                                Behavior on opacity { NumberAnimation { duration: 120 } }

                                                MouseArea {
                                                    anchors.fill: parent
                                                    anchors.margins: -5
                                                    cursorShape: Qt.PointingHandCursor
                                                    onClicked: ShellState.deleteClipboardItem(clipRow.modelData.id)
                                                }
                                            }
                                        }
                                    }

                                    // Empty clipboard state
                                    ColumnLayout {
                                        anchors.centerIn: parent
                                        visible: panel.filteredClipboard.length === 0
                                        spacing: 10

                                        Rectangle {
                                            Layout.alignment: Qt.AlignHCenter
                                            implicitWidth: 56
                                            implicitHeight: 56
                                            radius: 18
                                            color: Qt.rgba(Theme.surfaceContainerHigh.r, Theme.surfaceContainerHigh.g, Theme.surfaceContainerHigh.b, panel.isSolid ? 0.86 : 0.35)
                                            border.width: 1
                                            border.color: Qt.rgba(Theme.glassBorder.r, Theme.glassBorder.g, Theme.glassBorder.b, 0.30)

                                            Text {
                                                anchors.centerIn: parent
                                                text: "󰅍"
                                                font.family: Theme.fontIcon
                                                font.pixelSize: 26
                                                color: Theme.outline
                                            }
                                        }

                                        Text {
                                            Layout.alignment: Qt.AlignHCenter
                                            text: panel.clipQuery.length > 0 ? I18n.t("noMatchingItems") : I18n.t("clipboardEmpty")
                                            font.family: Theme.fontUi
                                            font.pixelSize: 12
                                            font.weight: Font.Medium
                                            color: Theme.fgSurfaceVariant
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
