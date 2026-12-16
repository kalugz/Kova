import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Wayland
import "../services"

PanelWindow {
    id: panel

    // Control Center: 3 tabs (Panel | Alerts | Clipboard) in one morphing Liquid Glass card
    WlrLayershell.namespace: "quickshell-glass-control-center"
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.keyboardFocus: WlrKeyboardFocus.OnDemand
    exclusionMode: ExclusionMode.Ignore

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

    readonly property real cardWidth: 404
    readonly property real cardHeight: Math.max(220, contentCol.implicitHeight + 28)
    readonly property int effectiveTab: {
        if (ShellState.controlCenterTab === 1 && !ShellState.ccShowAlertsTab) return 0;
        if (ShellState.controlCenterTab === 2 && !ShellState.ccShowClipTab) return 0;
        return ShellState.controlCenterTab;
    }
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
    }

    FocusScope {
        anchors.fill: parent
        focus: true
        Keys.onEscapePressed: ShellState.closeAll()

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
                    id: contentCol
                    anchors.left: parent.left
                    anchors.right: parent.right
                    anchors.top: parent.top
                    anchors.leftMargin: 16
                    anchors.rightMargin: 16
                    anchors.topMargin: 12
                    spacing: 12

                    // TOP HEADER: 3 tabs (Panel | Alerts | Clipboard) + Settings + Close
                    RowLayout {
                        Layout.fillWidth: true
                        spacing: 6

                        GlassPill {
                            Layout.fillWidth: true
                            implicitHeight: 34
                            cornerRadius: 17

                            RowLayout {
                                anchors.fill: parent
                                anchors.margins: 3
                                spacing: 3

                                // Tab 0: Panel
                                Rectangle {
                                    Layout.fillWidth: true
                                    Layout.fillHeight: true
                                    radius: 14
                                    color: ShellState.controlCenterTab === 0
                                        ? Qt.rgba(Theme.primaryContainer.r, Theme.primaryContainer.g, Theme.primaryContainer.b, 0.85)
                                        : "transparent"
                                    Behavior on color { ColorAnimation { duration: 160 } }

                                    RowLayout {
                                        anchors.centerIn: parent
                                        spacing: 5
                                        Text {
                                            text: "󰘮"
                                            font.family: Theme.fontIcon
                                            font.pixelSize: 13
                                            color: ShellState.controlCenterTab === 0 ? Theme.fgPrimaryContainer : Theme.fgSurfaceVariant
                                        }
                                        Text {
                                            text: I18n.t("tabPanel")
                                            font.family: Theme.fontUi
                                            font.pixelSize: 12
                                            font.weight: ShellState.controlCenterTab === 0 ? Font.DemiBold : Font.Normal
                                            color: ShellState.controlCenterTab === 0 ? Theme.fgPrimaryContainer : Theme.fgSurfaceVariant
                                        }
                                    }

                                    MouseArea {
                                        anchors.fill: parent
                                        cursorShape: Qt.PointingHandCursor
                                        onClicked: ShellState.controlCenterTab = 0
                                    }
                                }

                                // Tab 1: Alerts
                                Rectangle {
                                    visible: ShellState.ccShowAlertsTab
                                    Layout.fillWidth: true
                                    Layout.fillHeight: true
                                    radius: 14
                                    color: ShellState.controlCenterTab === 1
                                        ? Qt.rgba(Theme.primaryContainer.r, Theme.primaryContainer.g, Theme.primaryContainer.b, 0.85)
                                        : "transparent"
                                    Behavior on color { ColorAnimation { duration: 160 } }

                                    RowLayout {
                                        anchors.centerIn: parent
                                        spacing: 5
                                        Text {
                                            text: NotificationService.dnd ? "󰂛" : "󰂚"
                                            font.family: Theme.fontIcon
                                            font.pixelSize: 13
                                            color: ShellState.controlCenterTab === 1 ? Theme.fgPrimaryContainer : Theme.fgSurfaceVariant
                                        }
                                        Text {
                                            text: NotificationService.history.length > 0
                                                ? (I18n.t("tabAlerts") + " (" + NotificationService.history.length + ")")
                                                : I18n.t("tabAlerts")
                                            font.family: Theme.fontUi
                                            font.pixelSize: 12
                                            font.weight: ShellState.controlCenterTab === 1 ? Font.DemiBold : Font.Normal
                                            color: ShellState.controlCenterTab === 1 ? Theme.fgPrimaryContainer : Theme.fgSurfaceVariant
                                        }
                                    }

                                    MouseArea {
                                        anchors.fill: parent
                                        cursorShape: Qt.PointingHandCursor
                                        onClicked: {
                                            ShellState.controlCenterTab = 1;
                                            NotificationService.markAllRead();
                                        }
                                    }
                                }

                                // Tab 2: Clipboard
                                Rectangle {
                                    visible: ShellState.ccShowClipTab
                                    Layout.fillWidth: true
                                    Layout.fillHeight: true
                                    radius: 14
                                    color: ShellState.controlCenterTab === 2
                                        ? Qt.rgba(Theme.primaryContainer.r, Theme.primaryContainer.g, Theme.primaryContainer.b, 0.85)
                                        : "transparent"
                                    Behavior on color { ColorAnimation { duration: 160 } }

                                    RowLayout {
                                        anchors.centerIn: parent
                                        spacing: 5
                                        Text {
                                            text: "󰅍"
                                            font.family: Theme.fontIcon
                                            font.pixelSize: 13
                                            color: ShellState.controlCenterTab === 2 ? Theme.fgPrimaryContainer : Theme.fgSurfaceVariant
                                        }
                                        Text {
                                            text: I18n.t("tabClipboard")
                                            font.family: Theme.fontUi
                                            font.pixelSize: 12
                                            font.weight: ShellState.controlCenterTab === 2 ? Font.DemiBold : Font.Normal
                                            color: ShellState.controlCenterTab === 2 ? Theme.fgPrimaryContainer : Theme.fgSurfaceVariant
                                        }
                                    }

                                    MouseArea {
                                        anchors.fill: parent
                                        cursorShape: Qt.PointingHandCursor
                                        onClicked: {
                                            ShellState.controlCenterTab = 2;
                                            ShellState.refreshClipboard();
                                        }
                                    }
                                }
                            }
                        }

                        // Vitrum Settings button (gear icon)
                        GlassPill {
                            implicitWidth: 34
                            implicitHeight: 34
                            cornerRadius: 17
                            interactive: true

                            Text {
                                anchors.centerIn: parent
                                text: "󰒓"
                                font.family: Theme.fontIcon
                                font.pixelSize: 15
                                color: Theme.primary
                            }

                            MouseArea {
                                anchors.fill: parent
                                cursorShape: Qt.PointingHandCursor
                                onClicked: ShellState.toggleSettings(0)
                            }
                        }

                        // Close button
                        GlassPill {
                            implicitWidth: 34
                            implicitHeight: 34
                            cornerRadius: 17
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

                    // ==========================================
                    // TAB 0: CONTROL PANEL
                    // ==========================================
                    ColumnLayout {
                        visible: panel.effectiveTab === 0
                        Layout.fillWidth: true
                        spacing: 12

                        GridLayout {
                            visible: ShellState.ccShowWifi || ShellState.ccShowBt || ShellState.ccShowGlass || ShellState.ccShowNight || ShellState.ccShowDnd || ShellState.ccShowTheme
                            Layout.fillWidth: true
                            columns: 2
                            rowSpacing: 8
                            columnSpacing: 8

                            // Quick Wi-Fi tile (LMB = toggle, RMB = Wi-Fi Settings)
                            GlassPill {
                                visible: ShellState.ccShowWifi
                                Layout.fillWidth: true
                                implicitHeight: 50
                                cornerRadius: 16
                                interactive: true
                                active: NetworkService.wifiEnabled && (NetworkService.wifiSsid.length > 0 || NetworkService.ethernet)

                                RowLayout {
                                    anchors.fill: parent
                                    anchors.margins: 12
                                    spacing: 10
                                    Text {
                                        text: NetworkService.wifiIcon
                                        font.family: Theme.fontIcon
                                        font.pixelSize: 18
                                        color: parent.parent.active ? Theme.fgPrimaryContainer : Theme.fgSurfaceVariant
                                    }
                                    Text {
                                        text: NetworkService.wifiEnabled
                                            ? (NetworkService.wifiSsid.length > 0 ? NetworkService.wifiSsid : I18n.t("netWifi"))
                                            : (I18n.t("netWifi") + " " + I18n.t("netOff"))
                                        font.family: Theme.fontUi
                                        font.pixelSize: 12
                                        font.weight: Font.Medium
                                        color: parent.parent.active ? Theme.fgPrimaryContainer : Theme.fgSurface
                                        Layout.fillWidth: true
                                        elide: Text.ElideRight
                                    }
                                }

                                MouseArea {
                                    anchors.fill: parent
                                    acceptedButtons: Qt.LeftButton | Qt.RightButton
                                    cursorShape: Qt.PointingHandCursor
                                    onClicked: mouse => {
                                        if (mouse.button === Qt.RightButton) ShellState.toggleSettings(7);
                                        else NetworkService.toggleWifi();
                                    }
                                }
                            }

                            // Quick Bluetooth tile (LMB = toggle, RMB = Bluetooth Settings)
                            GlassPill {
                                visible: ShellState.ccShowBt
                                Layout.fillWidth: true
                                implicitHeight: 50
                                cornerRadius: 16
                                interactive: true
                                active: NetworkService.btPowered

                                RowLayout {
                                    anchors.fill: parent
                                    anchors.margins: 12
                                    spacing: 10
                                    Text {
                                        text: NetworkService.btIcon
                                        font.family: Theme.fontIcon
                                        font.pixelSize: 18
                                        color: NetworkService.btPowered ? Theme.fgPrimaryContainer : Theme.fgSurfaceVariant
                                    }
                                    Text {
                                        text: NetworkService.btPowered
                                            ? (NetworkService.btConnectedName.length > 0 ? NetworkService.btConnectedName : I18n.t("netBt"))
                                            : (I18n.t("netBt") + " " + I18n.t("netOff"))
                                        font.family: Theme.fontUi
                                        font.pixelSize: 12
                                        font.weight: Font.Medium
                                        color: NetworkService.btPowered ? Theme.fgPrimaryContainer : Theme.fgSurface
                                        Layout.fillWidth: true
                                        elide: Text.ElideRight
                                    }
                                }

                                MouseArea {
                                    anchors.fill: parent
                                    acceptedButtons: Qt.LeftButton | Qt.RightButton
                                    cursorShape: Qt.PointingHandCursor
                                    onClicked: mouse => {
                                        if (mouse.button === Qt.RightButton) ShellState.toggleSettings(7);
                                        else NetworkService.toggleBluetooth();
                                    }
                                }
                            }

                            GlassPill {
                                visible: ShellState.ccShowGlass
                                Layout.fillWidth: true
                                implicitHeight: 50
                                cornerRadius: 16
                                interactive: true
                                active: ShellState.glassMode !== "frosted"

                                RowLayout {
                                    anchors.fill: parent
                                    anchors.margins: 12
                                    spacing: 10
                                    Text {
                                        text: ShellState.glassMode === "frosted" ? "󰂵" : "󰖨"
                                        font.family: Theme.fontIcon
                                        font.pixelSize: 18
                                        color: ShellState.glassMode !== "frosted" ? Theme.fgPrimaryContainer : Theme.fgSurfaceVariant
                                    }
                                    Text {
                                        text: ShellState.glassMode === "optical"
                                            ? I18n.t("glassOptical")
                                            : (ShellState.glassMode === "prism" ? I18n.t("glassPrism") : I18n.t("glassSilk"))
                                        font.family: Theme.fontUi
                                        font.pixelSize: 12
                                        font.weight: Font.Medium
                                        color: ShellState.glassMode !== "frosted" ? Theme.fgPrimaryContainer : Theme.fgSurface
                                        Layout.fillWidth: true
                                        elide: Text.ElideRight
                                    }
                                }

                                MouseArea {
                                    anchors.fill: parent
                                    cursorShape: Qt.PointingHandCursor
                                    onClicked: ShellState.toggleLiquidGlass()
                                }
                            }

                            GlassPill {
                                visible: ShellState.ccShowNight
                                Layout.fillWidth: true
                                implicitHeight: 50
                                cornerRadius: 16
                                interactive: true
                                active: ShellState.nightLight

                                RowLayout {
                                    anchors.fill: parent
                                    anchors.margins: 12
                                    spacing: 10
                                    Text {
                                        text: "󰈈"
                                        font.family: Theme.fontIcon
                                        font.pixelSize: 18
                                        color: ShellState.nightLight ? Theme.fgPrimaryContainer : Theme.fgSurfaceVariant
                                    }
                                    Text {
                                        text: I18n.t("nightLight")
                                        font.family: Theme.fontUi
                                        font.pixelSize: 13
                                        font.weight: Font.Medium
                                        color: ShellState.nightLight ? Theme.fgPrimaryContainer : Theme.fgSurface
                                        Layout.fillWidth: true
                                        elide: Text.ElideRight
                                    }
                                }

                                MouseArea {
                                    anchors.fill: parent
                                    cursorShape: Qt.PointingHandCursor
                                    onClicked: ShellState.toggleNightLight()
                                }
                            }

                            GlassPill {
                                visible: ShellState.ccShowDnd
                                Layout.fillWidth: true
                                implicitHeight: 50
                                cornerRadius: 16
                                interactive: true
                                active: NotificationService.dnd

                                RowLayout {
                                    anchors.fill: parent
                                    anchors.margins: 12
                                    spacing: 10
                                    Text {
                                        text: NotificationService.dnd ? "󰂛" : "󰂚"
                                        font.family: Theme.fontIcon
                                        font.pixelSize: 18
                                        color: NotificationService.dnd ? Theme.fgPrimaryContainer : Theme.fgSurfaceVariant
                                    }
                                    Text {
                                        text: NotificationService.dnd ? I18n.t("dndOn") : I18n.t("dndOff")
                                        font.family: Theme.fontUi
                                        font.pixelSize: 13
                                        font.weight: Font.Medium
                                        color: NotificationService.dnd ? Theme.fgPrimaryContainer : Theme.fgSurface
                                        Layout.fillWidth: true
                                        elide: Text.ElideRight
                                    }
                                }

                                MouseArea {
                                    anchors.fill: parent
                                    cursorShape: Qt.PointingHandCursor
                                    onClicked: NotificationService.toggleDnd()
                                }
                            }

                            GlassPill {
                                visible: ShellState.ccShowTheme
                                Layout.fillWidth: true
                                implicitHeight: 50
                                cornerRadius: 16
                                interactive: true
                                active: !Theme.isDark

                                RowLayout {
                                    anchors.fill: parent
                                    anchors.margins: 12
                                    spacing: 10
                                    Text {
                                        text: Theme.isDark ? "󰖔" : "󰖙"
                                        font.family: Theme.fontIcon
                                        font.pixelSize: 18
                                        color: Theme.primary
                                    }
                                    Text {
                                        text: Theme.isDark ? I18n.t("darkMode") : I18n.t("lightMode")
                                        font.family: Theme.fontUi
                                        font.pixelSize: 13
                                        font.weight: Font.Medium
                                        color: Theme.fgSurface
                                        Layout.fillWidth: true
                                        elide: Text.ElideRight
                                    }
                                }

                                MouseArea {
                                    anchors.fill: parent
                                    cursorShape: Qt.PointingHandCursor
                                    onClicked: ShellState.toggleMode()
                                }
                            }
                        }

                        // Audio sliders + expandable output (sink) and microphone (source) selectors
                        ColumnLayout {
                            visible: ShellState.ccShowVolume || ShellState.ccShowMic || ShellState.ccShowMixerEq
                            Layout.fillWidth: true
                            spacing: 6

                            // Volume row + output selector toggle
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

                                GlassPill {
                                    implicitWidth: 36
                                    implicitHeight: 40
                                    cornerRadius: 18
                                    interactive: true
                                    active: panel.sinkListOpen

                                    Text {
                                        anchors.centerIn: parent
                                        text: panel.sinkListOpen ? "󰅃" : "󰅀"
                                        font.family: Theme.fontIcon
                                        font.pixelSize: 16
                                        color: panel.sinkListOpen ? Theme.fgPrimaryContainer : Theme.fgSurface
                                    }

                                    MouseArea {
                                        anchors.fill: parent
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
                                        readonly property bool isCurrent: AudioService.sink && modelData && AudioService.sink.id === modelData.id

                                        Layout.fillWidth: true
                                        implicitHeight: 34
                                        radius: 12
                                        color: isCurrent
                                            ? Qt.rgba(Theme.primaryContainer.r, Theme.primaryContainer.g, Theme.primaryContainer.b, 0.55)
                                            : (sinkMouse.containsMouse
                                                ? Qt.rgba(Theme.surfaceContainerHigh.r, Theme.surfaceContainerHigh.g, Theme.surfaceContainerHigh.b, 0.40)
                                                : Qt.rgba(Theme.surfaceContainerHigh.r, Theme.surfaceContainerHigh.g, Theme.surfaceContainerHigh.b, 0.18))
                                        border.width: isCurrent ? 1 : 0
                                        border.color: Qt.rgba(Theme.primary.r, Theme.primary.g, Theme.primary.b, 0.65)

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

                            // Microphone row + input selector toggle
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

                                GlassPill {
                                    implicitWidth: 36
                                    implicitHeight: 40
                                    cornerRadius: 18
                                    interactive: true
                                    active: panel.sourceListOpen

                                    Text {
                                        anchors.centerIn: parent
                                        text: panel.sourceListOpen ? "󰅃" : "󰅀"
                                        font.family: Theme.fontIcon
                                        font.pixelSize: 16
                                        color: panel.sourceListOpen ? Theme.fgPrimaryContainer : Theme.fgSurface
                                    }

                                    MouseArea {
                                        anchors.fill: parent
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
                                        radius: 12
                                        color: isCurrent
                                            ? Qt.rgba(Theme.primaryContainer.r, Theme.primaryContainer.g, Theme.primaryContainer.b, 0.55)
                                            : (srcMouse.containsMouse
                                                ? Qt.rgba(Theme.surfaceContainerHigh.r, Theme.surfaceContainerHigh.g, Theme.surfaceContainerHigh.b, 0.40)
                                                : Qt.rgba(Theme.surfaceContainerHigh.r, Theme.surfaceContainerHigh.g, Theme.surfaceContainerHigh.b, 0.18))
                                        border.width: isCurrent ? 1 : 0
                                        border.color: Qt.rgba(Theme.primary.r, Theme.primary.g, Theme.primary.b, 0.65)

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

                            // Compact Per-App Mixer + Equalizer quick row
                            RowLayout {
                                visible: ShellState.ccShowMixerEq
                                Layout.fillWidth: true
                                spacing: 6

                                GlassPill {
                                    Layout.fillWidth: true
                                    implicitHeight: 32
                                    cornerRadius: 14
                                    interactive: true
                                    active: panel.mixerListOpen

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
                                            text: I18n.t("appMixerTitle").split(" ")[0] + (AudioService.appStreams.length > 0 ? (" (" + AudioService.appStreams.length + ")") : "")
                                            font.family: Theme.fontUi
                                            font.pixelSize: 11
                                            font.weight: Font.Medium
                                            color: panel.mixerListOpen ? Theme.fgPrimaryContainer : Theme.fgSurface
                                        }
                                    }

                                    MouseArea {
                                        anchors.fill: parent
                                        cursorShape: Qt.PointingHandCursor
                                        onClicked: {
                                            panel.sinkListOpen = false;
                                            panel.sourceListOpen = false;
                                            panel.mixerListOpen = !panel.mixerListOpen;
                                        }
                                    }
                                }

                                GlassPill {
                                    Layout.fillWidth: true
                                    implicitHeight: 32
                                    cornerRadius: 14
                                    interactive: true
                                    active: ShellState.eqEnabled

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
                                            text: ShellState.eqEnabled ? ("EQ • " + ShellState.eqPreset) : "Equalizer"
                                            font.family: Theme.fontUi
                                            font.pixelSize: 11
                                            font.weight: Font.Medium
                                            color: ShellState.eqEnabled ? Theme.fgPrimaryContainer : Theme.fgSurface
                                        }
                                    }

                                    MouseArea {
                                        anchors.fill: parent
                                        acceptedButtons: Qt.LeftButton | Qt.RightButton
                                        cursorShape: Qt.PointingHandCursor
                                        onClicked: mouse => {
                                            if (mouse.button === Qt.RightButton) ShellState.toggleAudioPopup();
                                            else ShellState.toggleEq();
                                        }
                                    }
                                }
                            }

                            // Expandable inline Per-App Volume Mixer
                            AppMixerList {
                                visible: ShellState.ccShowMixerEq && panel.mixerListOpen
                                Layout.fillWidth: true
                                showEmptyHint: true
                            }
                        }

                        // Laptop Screen Brightness slider (hidden on Desktop PCs)
                        GlassSlider {
                            visible: PowerService.showBrightnessUi
                            Layout.fillWidth: true
                            icon: PowerService.brightnessIcon
                            label: "Display"
                            value: PowerService.brightness
                            muted: false
                            onMoved: v => PowerService.setBrightness(v)
                        }

                        // Laptop Power Profiles 3-way selector (hidden on Desktop PCs)
                        RowLayout {
                            visible: PowerService.showPowerProfilesUi
                            Layout.fillWidth: true
                            spacing: 6

                            Repeater {
                                model: [
                                    { id: "power-saver", icon: "󰌪", label: I18n.t("ppSaver") },
                                    { id: "balanced",    icon: "󰾅", label: I18n.t("ppBalanced") },
                                    { id: "performance", icon: "󰓅", label: I18n.t("ppPerf") }
                                ]

                                GlassPill {
                                    required property var modelData
                                    Layout.fillWidth: true
                                    implicitHeight: 32
                                    cornerRadius: 14
                                    interactive: true
                                    active: PowerService.powerProfile === modelData.id

                                    RowLayout {
                                        anchors.centerIn: parent
                                        spacing: 4
                                        Text { text: parent.parent.modelData.icon; font.family: Theme.fontIcon; font.pixelSize: 13; color: parent.parent.active ? Theme.fgPrimaryContainer : Theme.primary }
                                        Text { text: parent.parent.modelData.label; font.family: Theme.fontUi; font.pixelSize: 11; font.weight: parent.parent.active ? Font.DemiBold : Font.Normal; color: parent.parent.active ? Theme.fgPrimaryContainer : Theme.fgSurface }
                                    }

                                    MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: PowerService.setPowerProfile(parent.modelData.id) }
                                }
                            }
                        }

                        Text {
                            visible: ShellState.ccShowPalette
                            text: I18n.t("paletteTitle")
                            font.family: Theme.fontUi
                            font.pixelSize: 12
                            font.weight: Font.Medium
                            color: Theme.fgSurfaceVariant
                        }

                        RowLayout {
                            visible: ShellState.ccShowPalette
                            Layout.fillWidth: true
                            spacing: 6

                            Repeater {
                                model: [
                                    { id: "scheme-tonal-spot", label: "Tonal" },
                                    { id: "scheme-vibrant",    label: "Vibrant" },
                                    { id: "scheme-expressive", label: "Expr." },
                                    { id: "scheme-fidelity",   label: "Fidelity" },
                                    { id: "scheme-monochrome", label: "Mono" }
                                ]

                                GlassPill {
                                    required property var modelData
                                    Layout.fillWidth: true
                                    implicitHeight: 30
                                    cornerRadius: 15
                                    interactive: true
                                    active: ShellState.colorPreset === "matugen" && ShellState.scheme === modelData.id

                                    Text {
                                        anchors.centerIn: parent
                                        text: parent.modelData.label
                                        font.family: Theme.fontUi
                                        font.pixelSize: 11
                                        font.weight: parent.active ? Font.DemiBold : Font.Normal
                                        color: parent.active ? Theme.fgPrimaryContainer : Theme.fgSurface
                                    }

                                    MouseArea {
                                        anchors.fill: parent
                                        cursorShape: Qt.PointingHandCursor
                                        onClicked: ShellState.setScheme(parent.modelData.id)
                                    }
                                }
                            }
                        }

                        RowLayout {
                            visible: ShellState.ccShowFooter
                            Layout.fillWidth: true
                            spacing: 6

                            GlassPill {
                                Layout.fillWidth: true
                                implicitHeight: 38
                                cornerRadius: 14
                                interactive: true
                                active: RecorderService.isRecording

                                RowLayout {
                                    anchors.centerIn: parent
                                    spacing: 5
                                    Text {
                                        text: "󰑊"
                                        font.family: Theme.fontIcon
                                        font.pixelSize: 15
                                        color: RecorderService.isRecording ? Theme.errorColor : Theme.tertiary
                                    }
                                    Text {
                                        text: RecorderService.isRecording ? RecorderService.formattedTime : I18n.t("record")
                                        font.family: Theme.fontUi
                                        font.pixelSize: 12
                                        font.weight: Font.Medium
                                        color: RecorderService.isRecording ? Theme.errorColor : Theme.fgSurface
                                    }
                                }

                                MouseArea {
                                    anchors.fill: parent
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

                            GlassPill {
                                Layout.fillWidth: true
                                implicitHeight: 38
                                cornerRadius: 14
                                interactive: true

                                RowLayout {
                                    anchors.centerIn: parent
                                    spacing: 5
                                    Text { text: "󰸉"; font.family: Theme.fontIcon; font.pixelSize: 15; color: Theme.primary }
                                    Text { text: I18n.t("wallpapers"); font.family: Theme.fontUi; font.pixelSize: 12; font.weight: Font.Medium; color: Theme.fgSurface }
                                }

                                MouseArea {
                                    anchors.fill: parent
                                    cursorShape: Qt.PointingHandCursor
                                    onClicked: ShellState.toggleWallpaperPicker()
                                }
                            }

                            GlassPill {
                                Layout.fillWidth: true
                                implicitHeight: 38
                                cornerRadius: 14
                                interactive: true

                                RowLayout {
                                    anchors.centerIn: parent
                                    spacing: 5
                                    Text { text: "󰐥"; font.family: Theme.fontIcon; font.pixelSize: 15; color: Theme.errorColor }
                                    Text { text: I18n.t("power"); font.family: Theme.fontUi; font.pixelSize: 12; font.weight: Font.Medium; color: Theme.fgSurface }
                                }

                                MouseArea {
                                    anchors.fill: parent
                                    acceptedButtons: Qt.LeftButton | Qt.RightButton
                                    cursorShape: Qt.PointingHandCursor
                                    onClicked: mouse => {
                                        if (mouse.button === Qt.RightButton) {
                                            ShellState.lockScreen();
                                        } else {
                                            ShellState.togglePowerMenu();
                                        }
                                    }
                                }
                            }
                        }
                    }

                    // ==========================================
                    // TAB 1: NOTIFICATION CENTER
                    // ==========================================
                    ColumnLayout {
                        visible: panel.effectiveTab === 1
                        Layout.fillWidth: true
                        spacing: 10

                        RowLayout {
                            Layout.fillWidth: true
                            spacing: 8

                            GlassPill {
                                Layout.fillWidth: true
                                implicitHeight: 34
                                cornerRadius: 17
                                interactive: true
                                active: NotificationService.dnd

                                RowLayout {
                                    anchors.centerIn: parent
                                    spacing: 6
                                    Text {
                                        text: NotificationService.dnd ? "󰂛" : "󰂚"
                                        font.family: Theme.fontIcon
                                        font.pixelSize: 14
                                        color: NotificationService.dnd ? Theme.fgPrimaryContainer : Theme.fgSurface
                                    }
                                    Text {
                                        text: NotificationService.dnd ? I18n.t("dndEnabled") : I18n.t("dndOff")
                                        font.family: Theme.fontUi
                                        font.pixelSize: 12
                                        color: NotificationService.dnd ? Theme.fgPrimaryContainer : Theme.fgSurface
                                    }
                                }

                                MouseArea {
                                    anchors.fill: parent
                                    cursorShape: Qt.PointingHandCursor
                                    onClicked: NotificationService.toggleDnd()
                                }
                            }

                            GlassPill {
                                implicitWidth: 104
                                implicitHeight: 34
                                cornerRadius: 17
                                interactive: NotificationService.history.length > 0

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
                                        color: NotificationService.history.length > 0 ? Theme.fgSurface : Theme.outline
                                    }
                                }

                                MouseArea {
                                    anchors.fill: parent
                                    enabled: NotificationService.history.length > 0
                                    cursorShape: Qt.PointingHandCursor
                                    onClicked: NotificationService.clearAll()
                                }
                            }
                        }

                        ListView {
                            Layout.fillWidth: true
                            implicitHeight: 332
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
                                    ? Qt.rgba(Theme.errorColor.r, Theme.errorColor.g, Theme.errorColor.b, 0.18)
                                    : Qt.rgba(Theme.surfaceContainerHigh.r, Theme.surfaceContainerHigh.g, Theme.surfaceContainerHigh.b, Theme.isDark ? 0.24 : 0.34)
                                border.width: 1
                                border.color: histCard.modelData.isCritical
                                    ? Qt.rgba(Theme.errorColor.r, Theme.errorColor.g, Theme.errorColor.b, 0.55)
                                    : Qt.rgba(1, 1, 1, Theme.isDark ? 0.10 : 0.35)

                                ColumnLayout {
                                    id: histCol
                                    anchors.left: parent.left
                                    anchors.right: parent.right
                                    anchors.top: parent.top
                                    anchors.margins: 10
                                    spacing: 3

                                    RowLayout {
                                        Layout.fillWidth: true
                                        spacing: 6

                                        Text {
                                            text: histCard.modelData.appName
                                            font.family: Theme.fontUi
                                            font.pixelSize: 11
                                            font.weight: Font.DemiBold
                                            color: histCard.modelData.isCritical ? Theme.errorColor : Theme.primary
                                            Layout.fillWidth: true
                                            elide: Text.ElideRight
                                        }

                                        Text {
                                            text: histCard.modelData.time
                                            font.family: Theme.fontMono
                                            font.pixelSize: 10
                                            color: Theme.fgSurfaceVariant
                                        }

                                        Text {
                                            text: "󰅖"
                                            font.family: Theme.fontIcon
                                            font.pixelSize: 12
                                            color: Theme.fgSurfaceVariant

                                            MouseArea {
                                                anchors.fill: parent
                                                anchors.margins: -4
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

                            ColumnLayout {
                                anchors.centerIn: parent
                                visible: NotificationService.history.length === 0
                                spacing: 8

                                Text {
                                    Layout.alignment: Qt.AlignHCenter
                                    text: NotificationService.dnd ? "󰂛" : "󰂚"
                                    font.family: Theme.fontIcon
                                    font.pixelSize: 32
                                    color: Theme.outline
                                }

                                Text {
                                    Layout.alignment: Qt.AlignHCenter
                                    text: NotificationService.dnd ? I18n.t("dndModeLabel") : I18n.t("noNotifications")
                                    font.family: Theme.fontUi
                                    font.pixelSize: 13
                                    color: Theme.fgSurfaceVariant
                                }
                            }
                        }
                    }

                    // ==========================================
                    // TAB 2: CLIPBOARD + EMOJI + NERD FONT ICONS
                    // ==========================================
                    ColumnLayout {
                        visible: panel.effectiveTab === 2
                        Layout.fillWidth: true
                        spacing: 10

                        // Sub-tab switcher: History | Emoji | Icons
                        RowLayout {
                            Layout.fillWidth: true
                            spacing: 6

                            Repeater {
                                model: [
                                    { idx: 0, icon: "󰅍", label: I18n.t("clipSubHistory") },
                                    { idx: 1, icon: "󰞅", label: I18n.t("clipSubEmoji") },
                                    { idx: 2, icon: "󰣇", label: I18n.t("clipSubIcons") }
                                ]

                                GlassPill {
                                    required property var modelData
                                    Layout.fillWidth: true
                                    implicitHeight: 30
                                    cornerRadius: 15
                                    interactive: true
                                    active: ShellState.clipSubTab === modelData.idx

                                    RowLayout {
                                        anchors.centerIn: parent
                                        spacing: 5
                                        Text {
                                            text: parent.parent.modelData.icon
                                            font.family: Theme.fontIcon
                                            font.pixelSize: 13
                                            color: parent.parent.active ? Theme.fgPrimaryContainer : Theme.fgSurfaceVariant
                                        }
                                        Text {
                                            text: parent.parent.modelData.label
                                            font.family: Theme.fontUi
                                            font.pixelSize: 11
                                            font.weight: parent.parent.active ? Font.DemiBold : Font.Normal
                                            color: parent.parent.active ? Theme.fgPrimaryContainer : Theme.fgSurface
                                        }
                                    }

                                    MouseArea {
                                        anchors.fill: parent
                                        cursorShape: Qt.PointingHandCursor
                                        onClicked: {
                                            ShellState.clipSubTab = parent.modelData.idx;
                                            if (parent.modelData.idx === 0) ShellState.refreshClipboard();
                                        }
                                    }
                                }
                            }
                        }

                        // Sub-tab 1 & 2: Emoji / Nerd Font Picker
                        EmojiPickerGrid {
                            visible: ShellState.clipSubTab === 1 || ShellState.clipSubTab === 2
                            Layout.fillWidth: true
                            mode: ShellState.clipSubTab === 2 ? "icons" : "emoji"
                        }

                        // Sub-tab 0: Search bar + Wipe clipboard
                        RowLayout {
                            visible: ShellState.clipSubTab === 0
                            Layout.fillWidth: true
                            spacing: 8

                            GlassPill {
                                Layout.fillWidth: true
                                implicitHeight: 34
                                cornerRadius: 17
                                active: clipSearch.activeFocus

                                RowLayout {
                                    anchors.fill: parent
                                    anchors.leftMargin: 12
                                    anchors.rightMargin: 12
                                    spacing: 8

                                    Text {
                                        text: "󰍉"
                                        font.family: Theme.fontIcon
                                        font.pixelSize: 14
                                        color: Theme.primary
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
                                            opacity: 0.7
                                            visible: clipSearch.text.length === 0
                                        }
                                    }
                                }
                            }

                            GlassPill {
                                implicitWidth: 34
                                implicitHeight: 34
                                cornerRadius: 17
                                interactive: (ShellState.clipboardItems || []).length > 0

                                Text {
                                    anchors.centerIn: parent
                                    text: "󰆴"
                                    font.family: Theme.fontIcon
                                    font.pixelSize: 15
                                    color: (ShellState.clipboardItems || []).length > 0 ? Theme.errorColor : Theme.outline
                                }

                                MouseArea {
                                    anchors.fill: parent
                                    enabled: (ShellState.clipboardItems || []).length > 0
                                    cursorShape: Qt.PointingHandCursor
                                    onClicked: ShellState.wipeClipboard()
                                }
                            }
                        }

                        // Clipboard entries list (text + image previews)
                        ListView {
                            visible: ShellState.clipSubTab === 0
                            Layout.fillWidth: true
                            implicitHeight: 294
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
                                    ? Qt.rgba(Theme.primaryContainer.r, Theme.primaryContainer.g, Theme.primaryContainer.b, 0.45)
                                    : Qt.rgba(Theme.surfaceContainerHigh.r, Theme.surfaceContainerHigh.g, Theme.surfaceContainerHigh.b, Theme.isDark ? 0.24 : 0.34)
                                border.width: 1
                                border.color: clipRowMouse.containsMouse
                                    ? Qt.rgba(Theme.primary.r, Theme.primary.g, Theme.primary.b, 0.55)
                                    : Qt.rgba(1, 1, 1, Theme.isDark ? 0.10 : 0.35)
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
                                        implicitWidth: clipRow.modelData.isImage ? 96 : 26
                                        implicitHeight: clipRow.modelData.isImage ? 62 : 26

                                        RoundedImage {
                                            visible: clipRow.modelData.isImage && clipRow.modelData.imagePath.length > 0
                                            anchors.fill: parent
                                            radius: 10
                                            source: clipRow.modelData.imagePath.length > 0 ? ("file://" + clipRow.modelData.imagePath) : ""
                                            sourceWidth: 192
                                            sourceHeight: 124
                                        }

                                        Rectangle {
                                            visible: !clipRow.modelData.isImage
                                            anchors.fill: parent
                                            radius: 8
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
                                        opacity: clipRowMouse.containsMouse ? 1.0 : 0.45

                                        MouseArea {
                                            anchors.fill: parent
                                            anchors.margins: -5
                                            cursorShape: Qt.PointingHandCursor
                                            onClicked: ShellState.deleteClipboardItem(clipRow.modelData.id)
                                        }
                                    }
                                }
                            }

                            ColumnLayout {
                                anchors.centerIn: parent
                                visible: panel.filteredClipboard.length === 0
                                spacing: 8

                                Text {
                                    Layout.alignment: Qt.AlignHCenter
                                    text: "󰅍"
                                    font.family: Theme.fontIcon
                                    font.pixelSize: 32
                                    color: Theme.outline
                                }

                                Text {
                                    Layout.alignment: Qt.AlignHCenter
                                    text: panel.clipQuery.length > 0 ? I18n.t("noMatchingItems") : I18n.t("clipboardEmpty")
                                    font.family: Theme.fontUi
                                    font.pixelSize: 13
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
