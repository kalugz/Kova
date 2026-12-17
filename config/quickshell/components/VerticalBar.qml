import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Wayland
import Quickshell.Hyprland
import Quickshell.Services.SystemTray
import "../services"

PanelWindow {
    id: vbar

    WlrLayershell.namespace: "quickshell-glass-bar"

    readonly property bool isPills:    ShellState.barStyle === "pills"
    readonly property bool isFloating: ShellState.barStyle === "floating"
    readonly property bool isAttached: ShellState.barStyle === "attached"
    readonly property bool isRight:    ShellState.barPosition === "right"
    readonly property bool wsCenter:   ShellState.barCenterMode === "workspaces"
    readonly property int  barW:       Math.max(44, Math.min(56, (ShellState.barHeight || 42) + 4))
    readonly property real pillRad:    Math.round(barW / 2)
    readonly property int  subW:       Math.max(30, barW - 10)

    anchors {
        left: !isRight
        right: isRight
        top: true
        bottom: true
    }

    margins {
        left: isRight ? 0 : (isAttached ? 0 : 10)
        right: isRight ? (isAttached ? 0 : 10) : 0
        top: isAttached ? 0 : 12
        bottom: isAttached ? 0 : 12
    }

    implicitWidth: barW
    color: "transparent"

    readonly property real winScreenX: isRight
        ? ((screen ? screen.width : 1920) - barW - (isAttached ? 0 : 10))
        : (isAttached ? 0 : 10)
    readonly property real winScreenY: isAttached ? 0 : 12

    // Cropped vertical-edge live backdrop (0% idle GPU over wallpaper; streams live window refraction when overlapped!)
    VitrumBackdrop {
        id: vbarBackdrop
        screen: vbar.screen
        active: true
        captureWindows: true
        liveStreaming: true
        regionX: vbar.isRight
            ? Math.max(0, (vbar.screen ? vbar.screen.width : 1920) - vbar.barW - (vbar.isAttached ? 14 : 22))
            : 0
        regionY: 0
        regionW: vbar.barW + (vbar.isAttached ? 14 : 22)
        regionH: vbar.screen ? vbar.screen.height : 1080
    }

    Item {
        id: vbarCoordRoot
        anchors.fill: parent
        visible: false
    }

    SystemClock {
        id: clock
        precision: ShellState.showClockSeconds ? SystemClock.Seconds : SystemClock.Minutes
    }

    // Unified Vertical Bar Backdrop (visible in "floating" and "attached" styles)
    GlassPill {
        anchors.fill: parent
        visible: !vbar.isPills
        backdrop: vbarBackdrop
        screenX: vbar.winScreenX
        screenY: vbar.winScreenY
        cornerRadius: vbar.isAttached ? 0 : vbar.pillRad
        borderless: vbar.isAttached

        // Crisp inner edge hairline in Attached mode
        Rectangle {
            visible: vbar.isAttached
            anchors.top: parent.top
            anchors.bottom: parent.bottom
            anchors.right: vbar.isRight ? undefined : parent.right
            anchors.left: vbar.isRight ? parent.left : undefined
            width: 1
            color: Theme.glassBorder
            opacity: 0.75
        }
    }

    Item {
        anchors.fill: parent
        anchors.topMargin: vbar.isPills ? 0 : 8
        anchors.bottomMargin: vbar.isPills ? 0 : 8

        // ======================================================
        // TOP SECTION: Distro Logo + Workspaces/Clock + Stats
        // ======================================================
        ColumnLayout {
            anchors.top: parent.top
            anchors.left: parent.left
            anchors.right: parent.right
            spacing: vbar.isPills ? 10 : 6

            // Distro Launcher button (LMB = Launcher, RMB = About, 3x click = EN <-> PL)
            GlassPill {
                visible: ShellState.barShowLauncher
                flat: !vbar.isPills
                backdrop: vbarBackdrop
                coordRoot: vbarCoordRoot
                rootScreenX: vbar.winScreenX
                rootScreenY: vbar.winScreenY
                Layout.fillWidth: true
                implicitHeight: vbar.barW
                cornerRadius: vbar.pillRad
                interactive: true
                active: ShellState.launcherOpen

                property int secretClicks: 0
                Timer {
                    id: secretReset
                    interval: 750
                    repeat: false
                    onTriggered: parent.secretClicks = 0
                }

                Text {
                    anchors.centerIn: parent
                    text: ShellState.distroIcon
                    font.family: Theme.fontIcon
                    font.pixelSize: 18
                    color: parent.active ? Theme.fgPrimaryContainer : Theme.primary
                }

                MouseArea {
                    anchors.fill: parent
                    acceptedButtons: Qt.LeftButton | Qt.RightButton
                    cursorShape: Qt.PointingHandCursor
                    onClicked: mouse => {
                        if (mouse.button === Qt.RightButton) {
                            ShellState.toggleAbout();
                            return;
                        }
                        parent.secretClicks += 1;
                        secretReset.restart();
                        if (parent.secretClicks >= 3) {
                            parent.secretClicks = 0;
                            secretReset.stop();
                            ShellState.closeAll();
                            ShellState.toggleLang();
                        } else {
                            ShellState.toggleLauncher();
                        }
                    }
                }
            }

            // Vertical Workspaces pill (shown at TOP when barCenterMode === "island")
            GlassPill {
                visible: ShellState.barShowWorkspaces && !vbar.wsCenter
                flat: !vbar.isPills
                backdrop: vbarBackdrop
                coordRoot: vbarCoordRoot
                rootScreenX: vbar.winScreenX
                rootScreenY: vbar.winScreenY
                Layout.fillWidth: true
                implicitHeight: wsColTop.implicitHeight + (vbar.isPills ? 16 : 8)
                cornerRadius: vbar.pillRad

                ColumnLayout {
                    id: wsColTop
                    anchors.centerIn: parent
                    spacing: 5

                    Repeater {
                        model: Math.max(4, Math.min(10, ShellState.barWorkspaceCount || 6))

                        Rectangle {
                            required property int index
                            readonly property int wsId: index + 1
                            readonly property bool isActive: Hyprland.focusedMonitor?.activeWorkspace?.id === wsId
                            readonly property bool isOccupied: {
                                const list = Hyprland.workspaces.values;
                                for (let i = 0; i < list.length; i++) {
                                    if (list[i].id === wsId) return true;
                                }
                                return false;
                            }

                            Layout.alignment: Qt.AlignHCenter
                            implicitWidth: 24
                            implicitHeight: isActive ? 30 : 22
                            radius: 12
                            color: isActive
                                ? Theme.primary
                                : (isOccupied
                                    ? Qt.rgba(Theme.primaryContainer.r, Theme.primaryContainer.g, Theme.primaryContainer.b, 0.55)
                                    : "transparent")
                            Behavior on implicitHeight { NumberAnimation { duration: ShellState.animMs(210); easing.type: Easing.OutBack; easing.overshoot: 0.75 } }
                            Behavior on color { ColorAnimation { duration: ShellState.animMs(180); easing.type: Easing.OutCubic } }

                            Text {
                                anchors.centerIn: parent
                                text: parent.wsId
                                font.family: Theme.fontMono
                                font.pixelSize: 11
                                font.bold: parent.isActive
                                color: parent.isActive
                                    ? Theme.fgPrimary
                                    : (parent.isOccupied ? Theme.fgPrimaryContainer : Theme.fgSurfaceVariant)
                            }

                            MouseArea {
                                anchors.fill: parent
                                cursorShape: Qt.PointingHandCursor
                                onClicked: Hyprland.dispatch("hl.dsp.focus({ workspace = " + parent.wsId + " })")
                            }
                        }
                    }
                }
            }

            // Compact vertical Clock pill (shown at TOP when barCenterMode === "workspaces")
            GlassPill {
                visible: ShellState.barShowCenter && vbar.wsCenter
                flat: !vbar.isPills
                backdrop: vbarBackdrop
                coordRoot: vbarCoordRoot
                rootScreenX: vbar.winScreenX
                rootScreenY: vbar.winScreenY
                Layout.fillWidth: true
                implicitHeight: topClockCol.implicitHeight + 16
                cornerRadius: vbar.pillRad
                interactive: true

                MouseArea {
                    anchors.fill: parent
                    cursorShape: Qt.PointingHandCursor
                    onClicked: ShellState.toggleMediaPopup()
                }

                ColumnLayout {
                    id: topClockCol
                    anchors.centerIn: parent
                    spacing: 1
                    Text {
                        Layout.alignment: Qt.AlignHCenter
                        text: Qt.formatDateTime(clock.date, ShellState.use12hClock ? "hh" : "HH")
                        font.family: Theme.fontMono
                        font.pixelSize: 13
                        font.bold: true
                        color: Theme.primary
                    }
                    Text {
                        Layout.alignment: Qt.AlignHCenter
                        text: Qt.formatDateTime(clock.date, "mm")
                        font.family: Theme.fontMono
                        font.pixelSize: 13
                        font.weight: Font.Medium
                        color: Theme.fgSurface
                    }
                }
            }

            // Compact vertical System stats: CPU · RAM (LMB = System & GPU Monitor popup, RMB = btop)
            GlassPill {
                visible: ShellState.showBarStats
                flat: !vbar.isPills
                backdrop: vbarBackdrop
                coordRoot: vbarCoordRoot
                rootScreenX: vbar.winScreenX
                rootScreenY: vbar.winScreenY
                Layout.fillWidth: true
                implicitHeight: statsCol.implicitHeight + (vbar.isPills ? 16 : 8)
                cornerRadius: vbar.pillRad
                interactive: true
                active: ShellState.sysMonOpen

                ColumnLayout {
                    id: statsCol
                    anchors.centerIn: parent
                    spacing: 6

                    ColumnLayout {
                        Layout.alignment: Qt.AlignHCenter
                        spacing: 1
                        Text { Layout.alignment: Qt.AlignHCenter; text: "󰻠"; font.family: Theme.fontIcon; font.pixelSize: 13; color: SystemStatsService.cpuPercent >= 85 ? Theme.errorColor : Theme.primary }
                        Text { Layout.alignment: Qt.AlignHCenter; text: SystemStatsService.cpuPercent + "%"; font.family: Theme.fontMono; font.pixelSize: 9; color: SystemStatsService.cpuPercent >= 85 ? Theme.errorColor : Theme.fgSurface }
                    }

                    ColumnLayout {
                        Layout.alignment: Qt.AlignHCenter
                        spacing: 1
                        Text { Layout.alignment: Qt.AlignHCenter; text: "󰍛"; font.family: Theme.fontIcon; font.pixelSize: 13; color: SystemStatsService.ramPercent >= 85 ? Theme.errorColor : Theme.tertiary }
                        Text { Layout.alignment: Qt.AlignHCenter; text: SystemStatsService.ramPercent + "%"; font.family: Theme.fontMono; font.pixelSize: 9; color: SystemStatsService.ramPercent >= 85 ? Theme.errorColor : Theme.fgSurface }
                    }
                }

                MouseArea {
                    anchors.fill: parent
                    acceptedButtons: Qt.LeftButton | Qt.RightButton
                    cursorShape: Qt.PointingHandCursor
                    onClicked: mouse => {
                        if (mouse.button === Qt.RightButton) SystemStatsService.openBtop();
                        else ShellState.toggleSysMon();
                    }
                }
            }
        }

        // ======================================================
        // CENTER SLOT: DYNAMIC ISLAND (default) OR WORKSPACES
        // ======================================================

        // Option A: Centered Vertical Workspaces
        GlassPill {
            visible: ShellState.barShowWorkspaces && vbar.wsCenter
            flat: !vbar.isPills
            backdrop: vbarBackdrop
            coordRoot: vbarCoordRoot
            rootScreenX: vbar.winScreenX
            rootScreenY: vbar.winScreenY
            anchors.centerIn: parent
            width: parent.width
            implicitHeight: wsColCenter.implicitHeight + (vbar.isPills ? 18 : 10)
            height: implicitHeight
            cornerRadius: vbar.pillRad

            ColumnLayout {
                id: wsColCenter
                anchors.centerIn: parent
                spacing: 5

                Repeater {
                    model: Math.max(4, Math.min(10, ShellState.barWorkspaceCount || 6))

                    Rectangle {
                        required property int index
                        readonly property int wsId: index + 1
                        readonly property bool isActive: Hyprland.focusedMonitor?.activeWorkspace?.id === wsId
                        readonly property bool isOccupied: {
                            const list = Hyprland.workspaces.values;
                            for (let i = 0; i < list.length; i++) {
                                if (list[i].id === wsId) return true;
                            }
                            return false;
                        }

                        Layout.alignment: Qt.AlignHCenter
                        implicitWidth: 24
                        implicitHeight: isActive ? 30 : 22
                        radius: 12
                        color: isActive
                            ? Theme.primary
                            : (isOccupied
                                ? Qt.rgba(Theme.primaryContainer.r, Theme.primaryContainer.g, Theme.primaryContainer.b, 0.55)
                                : "transparent")
                        Behavior on implicitHeight { NumberAnimation { duration: ShellState.animMs(210); easing.type: Easing.OutBack; easing.overshoot: 0.75 } }
                        Behavior on color { ColorAnimation { duration: ShellState.animMs(180); easing.type: Easing.OutCubic } }

                        Text {
                            anchors.centerIn: parent
                            text: parent.wsId
                            font.family: Theme.fontMono
                            font.pixelSize: 11
                            font.bold: parent.isActive
                            color: parent.isActive
                                ? Theme.fgPrimary
                                : (parent.isOccupied ? Theme.fgPrimaryContainer : Theme.fgSurfaceVariant)
                        }

                        MouseArea {
                            anchors.fill: parent
                            cursorShape: Qt.PointingHandCursor
                            onClicked: Hyprland.dispatch("hl.dsp.focus({ workspace = " + parent.wsId + " })")
                        }
                    }
                }
            }
        }

        // Option B: Centered Vertical Dynamic Island (Clock + Media/Cava)
        GlassPill {
            id: vIsland
            visible: ShellState.barShowCenter && !vbar.wsCenter
            flat: !vbar.isPills
            backdrop: vbarBackdrop
            coordRoot: vbarCoordRoot
            rootScreenX: vbar.winScreenX
            rootScreenY: vbar.winScreenY
            anchors.centerIn: parent
            width: parent.width
            implicitHeight: Math.max(66, centerCol.implicitHeight + 20)
            height: implicitHeight
            cornerRadius: vbar.pillRad
            interactive: true
            active: ShellState.mediaPopupOpen

            Behavior on implicitHeight { NumberAnimation { duration: ShellState.animMs(240); easing.type: Easing.OutExpo } }

            MouseArea {
                anchors.fill: parent
                cursorShape: Qt.PointingHandCursor
                onClicked: ShellState.toggleMediaPopup()
            }

            ColumnLayout {
                id: centerCol
                anchors.centerIn: parent
                spacing: 6

                // Stacked vertical clock
                ColumnLayout {
                    Layout.alignment: Qt.AlignHCenter
                    spacing: 0

                    Text {
                        Layout.alignment: Qt.AlignHCenter
                        text: Qt.formatDateTime(clock.date, ShellState.use12hClock ? "hh" : "HH")
                        font.family: Theme.fontMono
                        font.pixelSize: 14
                        font.bold: true
                        color: Theme.primary
                    }

                    Text {
                        Layout.alignment: Qt.AlignHCenter
                        text: Qt.formatDateTime(clock.date, "mm")
                        font.family: Theme.fontMono
                        font.pixelSize: 14
                        font.weight: Font.DemiBold
                        color: Theme.fgSurface
                    }

                    Text {
                        visible: ShellState.showClockSeconds
                        Layout.alignment: Qt.AlignHCenter
                        text: Qt.formatDateTime(clock.date, "ss")
                        font.family: Theme.fontMono
                        font.pixelSize: 10
                        color: Theme.fgSurfaceVariant
                    }

                    Text {
                        visible: !MediaService.hasPlayer
                        Layout.alignment: Qt.AlignHCenter
                        Layout.topMargin: 2
                        text: Qt.formatDateTime(clock.date, "dd") + "/" + Qt.formatDateTime(clock.date, "MM")
                        font.family: Theme.fontMono
                        font.pixelSize: 9
                        color: Theme.fgSurfaceVariant
                    }
                }

                // Media compact indicator when playing
                Rectangle {
                    visible: MediaService.hasPlayer
                    Layout.alignment: Qt.AlignHCenter
                    width: 20; height: 1
                    color: Theme.glassBorder
                }

                Item {
                    visible: MediaService.hasPlayer
                    Layout.alignment: Qt.AlignHCenter
                    implicitWidth: 28; implicitHeight: 28

                    Rectangle {
                        anchors.fill: parent
                        radius: 9
                        color: Qt.rgba(Theme.primaryContainer.r, Theme.primaryContainer.g, Theme.primaryContainer.b, 0.55)
                        border.width: 1
                        border.color: MediaService.isPlaying ? Theme.primary : Theme.glassBorder
                    }

                    RoundedImage {
                        id: vMiniArt
                        anchors.fill: parent
                        anchors.margins: 1
                        radius: 8
                        source: MediaService.artUrl
                    }

                    Text {
                        anchors.centerIn: parent
                        text: "󰝚"
                        font.family: Theme.fontIcon
                        font.pixelSize: 13
                        color: Theme.primary
                        visible: vMiniArt.status !== Image.Ready
                    }
                }

                // Mini 4-bar Cava visualizer
                Row {
                    visible: MediaService.hasPlayer && MediaService.isPlaying
                    Layout.alignment: Qt.AlignHCenter
                    spacing: 2
                    height: 14

                    Repeater {
                        model: 4
                        Item {
                            required property int index
                            width: 3; height: 14
                            Rectangle {
                                anchors.bottom: parent.bottom
                                anchors.left: parent.left
                                anchors.right: parent.right
                                readonly property real val: MediaService.bars[parent.index * 3 + 2] ?? 0
                                height: Math.max(3, (val / 100.0) * 14)
                                radius: 1.5
                                color: parent.index % 2 === 0 ? Theme.primary : Theme.tertiary
                            }
                        }
                    }
                }

                // Quick Play/Pause circle
                Rectangle {
                    visible: MediaService.hasPlayer
                    Layout.alignment: Qt.AlignHCenter
                    implicitWidth: 26; implicitHeight: 26; radius: 13
                    color: MediaService.isPlaying
                        ? Qt.rgba(Theme.primary.r, Theme.primary.g, Theme.primary.b, 0.25)
                        : (vPlayMouse.containsMouse ? Theme.glassFillHover : "transparent")
                    Text { anchors.centerIn: parent; text: MediaService.isPlaying ? "󰏤" : "󰐊"; font.family: Theme.fontIcon; font.pixelSize: 14; color: Theme.primary }
                    MouseArea { id: vPlayMouse; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: MediaService.playPause() }
                }
            }
        }

        // ======================================================
        // BOTTOM SECTION: Focus + REC + Tray + Quick Controls
        // ======================================================
        ColumnLayout {
            anchors.bottom: parent.bottom
            anchors.left: parent.left
            anchors.right: parent.right
            spacing: vbar.isPills ? 8 : 5

            // Active Pomodoro / Focus pill
            GlassPill {
                visible: FocusService.activeOnBar
                flat: !vbar.isPills
                backdrop: vbarBackdrop
                coordRoot: vbarCoordRoot
                rootScreenX: vbar.winScreenX
                rootScreenY: vbar.winScreenY
                Layout.fillWidth: true
                implicitHeight: vFocusCol.implicitHeight + 14
                cornerRadius: vbar.pillRad
                interactive: true
                active: FocusService.running
                accentColor: FocusService.phase === "focus" ? Theme.primary : Theme.tertiary

                ColumnLayout {
                    id: vFocusCol
                    anchors.centerIn: parent
                    spacing: 2
                    Text { Layout.alignment: Qt.AlignHCenter; text: FocusService.phase === "focus" ? "󱎫" : "󰅶"; font.family: Theme.fontIcon; font.pixelSize: 14; color: FocusService.phase === "focus" ? Theme.primary : Theme.tertiary }
                    Text { Layout.alignment: Qt.AlignHCenter; text: FocusService.formattedTime; font.family: Theme.fontMono; font.pixelSize: 9; font.bold: true; color: FocusService.running ? Theme.fgPrimaryContainer : Theme.fgSurface }
                }

                MouseArea {
                    anchors.fill: parent
                    acceptedButtons: Qt.LeftButton | Qt.RightButton
                    cursorShape: Qt.PointingHandCursor
                    onClicked: mouse => {
                        if (mouse.button === Qt.RightButton) FocusService.toggleRunning();
                        else ShellState.openFocusPopup();
                    }
                }
            }

            // Pulsing red recording pill
            GlassPill {
                visible: RecorderService.isRecording
                flat: !vbar.isPills
                backdrop: vbarBackdrop
                coordRoot: vbarCoordRoot
                rootScreenX: vbar.winScreenX
                rootScreenY: vbar.winScreenY
                Layout.fillWidth: true
                implicitHeight: vRecCol.implicitHeight + 14
                cornerRadius: vbar.pillRad
                interactive: true
                active: true
                accentColor: Theme.errorColor

                ColumnLayout {
                    id: vRecCol
                    anchors.centerIn: parent
                    spacing: 3
                    Rectangle {
                        Layout.alignment: Qt.AlignHCenter
                        width: 9; height: 9; radius: 4.5
                        color: Theme.errorColor
                        SequentialAnimation on opacity {
                            loops: Animation.Infinite
                            running: RecorderService.isRecording
                            NumberAnimation { from: 1.0; to: 0.25; duration: 600; easing.type: Easing.InOutSine }
                            NumberAnimation { from: 0.25; to: 1.0; duration: 600; easing.type: Easing.InOutSine }
                        }
                    }
                    Text { Layout.alignment: Qt.AlignHCenter; text: RecorderService.formattedTime; font.family: Theme.fontMono; font.pixelSize: 9; font.bold: true; color: Theme.errorColor }
                }

                MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: RecorderService.stop() }
            }

            // Multi-distro System Updates pill (only visible when updates are available)
            GlassPill {
                visible: UpdateService.visibleOnBar
                flat: !vbar.isPills
                backdrop: vbarBackdrop
                coordRoot: vbarCoordRoot
                rootScreenX: vbar.winScreenX
                rootScreenY: vbar.winScreenY
                Layout.fillWidth: true
                implicitHeight: vUpdCol.implicitHeight + 12
                cornerRadius: vbar.pillRad
                interactive: true

                ColumnLayout {
                    id: vUpdCol
                    anchors.centerIn: parent
                    spacing: 1
                    Text { Layout.alignment: Qt.AlignHCenter; text: "󰏔"; font.family: Theme.fontIcon; font.pixelSize: 14; color: Theme.tertiary }
                    Text { Layout.alignment: Qt.AlignHCenter; text: String(UpdateService.updateCount); font.family: Theme.fontMono; font.pixelSize: 9; font.bold: true; color: Theme.fgSurface }
                }

                MouseArea {
                    anchors.fill: parent
                    acceptedButtons: Qt.LeftButton | Qt.RightButton
                    cursorShape: Qt.PointingHandCursor
                    onClicked: mouse => {
                        if (mouse.button === Qt.RightButton) UpdateService.checkNow();
                        else UpdateService.launchUpgrade();
                    }
                }
            }

            // Vertical System Tray
            GlassPill {
                visible: ShellState.barShowTray && SystemTray.items.values.length > 0
                flat: !vbar.isPills
                backdrop: vbarBackdrop
                coordRoot: vbarCoordRoot
                rootScreenX: vbar.winScreenX
                rootScreenY: vbar.winScreenY
                Layout.fillWidth: true
                implicitHeight: vTrayCol.implicitHeight + (vbar.isPills ? 14 : 6)
                cornerRadius: vbar.pillRad

                ColumnLayout {
                    id: vTrayCol
                    anchors.centerIn: parent
                    spacing: 4

                    Repeater {
                        model: SystemTray.items

                        delegate: Item {
                            id: vTrayDelegate
                            required property var modelData
                            Layout.alignment: Qt.AlignHCenter
                            implicitWidth: 26; implicitHeight: 26

                            QsMenuAnchor {
                                id: vTrayMenu
                                anchor.window: vbar
                                anchor.item: vTrayDelegate
                                menu: vTrayDelegate.modelData.menu
                            }

                            Image {
                                anchors.fill: parent
                                anchors.margins: 4
                                source: vTrayDelegate.modelData.icon
                                fillMode: Image.PreserveAspectFit
                                asynchronous: true
                            }

                            MouseArea {
                                anchors.fill: parent
                                acceptedButtons: Qt.LeftButton | Qt.RightButton
                                cursorShape: Qt.PointingHandCursor
                                onClicked: mouse => {
                                    if (mouse.button === Qt.RightButton) {
                                        if (vTrayDelegate.modelData.hasMenu) vTrayMenu.open();
                                    } else {
                                        if (vTrayDelegate.modelData.onlyMenu && vTrayDelegate.modelData.hasMenu) vTrayMenu.open();
                                        else vTrayDelegate.modelData.activate(0, 0);
                                    }
                                }
                            }
                        }
                    }
                }
            }

            // Main bottom controls capsule
            GlassPill {
                flat: !vbar.isPills
                backdrop: vbarBackdrop
                coordRoot: vbarCoordRoot
                rootScreenX: vbar.winScreenX
                rootScreenY: vbar.winScreenY
                Layout.fillWidth: true
                implicitHeight: bottomCtrlCol.implicitHeight + (vbar.isPills ? 14 : 6)
                cornerRadius: vbar.pillRad

                ColumnLayout {
                    id: bottomCtrlCol
                    anchors.centerIn: parent
                    spacing: 5

                    // Laptop Battery indicator (hidden on Desktop PCs)
                    GlassPill {
                        visible: PowerService.showBatteryOnBar
                        flat: !vbar.isPills
                        interactive: true
                        Layout.alignment: Qt.AlignHCenter
                        implicitWidth: vbar.subW
                        implicitHeight: 40
                        cornerRadius: vbar.subW / 2

                        ColumnLayout {
                            anchors.centerIn: parent
                            spacing: 0
                            Text {
                                Layout.alignment: Qt.AlignHCenter
                                text: PowerService.batteryIcon
                                font.family: Theme.fontIcon
                                font.pixelSize: 14
                                color: (!PowerService.charging && PowerService.batteryPercent <= 15) ? Theme.errorColor : (PowerService.charging ? Theme.primary : Theme.tertiary)
                            }
                            Text {
                                Layout.alignment: Qt.AlignHCenter
                                text: PowerService.batteryPercent + "%"
                                font.family: Theme.fontMono
                                font.pixelSize: 9
                                font.bold: true
                                color: (!PowerService.charging && PowerService.batteryPercent <= 15) ? Theme.errorColor : Theme.fgSurface
                            }
                        }

                        MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: ShellState.toggleControlCenter() }
                    }

                    // Wi-Fi + Bluetooth
                    GlassPill {
                        visible: ShellState.barShowNetBt
                        flat: !vbar.isPills
                        interactive: true
                        Layout.alignment: Qt.AlignHCenter
                        implicitWidth: vbar.subW
                        implicitHeight: 42
                        cornerRadius: vbar.subW / 2

                        ColumnLayout {
                            anchors.centerIn: parent
                            spacing: 2
                            Text { Layout.alignment: Qt.AlignHCenter; text: NetworkService.wifiIcon; font.family: Theme.fontIcon; font.pixelSize: 13; color: NetworkService.wifiEnabled ? Theme.primary : Theme.outline }
                            Text { Layout.alignment: Qt.AlignHCenter; text: NetworkService.btIcon; font.family: Theme.fontIcon; font.pixelSize: 13; color: NetworkService.btConnectedCount > 0 ? Theme.tertiary : (NetworkService.btPowered ? Theme.fgSurface : Theme.outline) }
                        }

                        MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: ShellState.toggleSettings(7) }
                    }

                    // Volume (LMB = EQ & Audio popup, RMB = mute, scroll = volume)
                    GlassPill {
                        visible: ShellState.barShowVolume
                        flat: !vbar.isPills
                        interactive: true
                        active: ShellState.audioPopupOpen || ShellState.eqEnabled
                        Layout.alignment: Qt.AlignHCenter
                        implicitWidth: vbar.subW
                        implicitHeight: 40
                        cornerRadius: vbar.subW / 2

                        ColumnLayout {
                            anchors.centerIn: parent
                            spacing: 0
                            Text { Layout.alignment: Qt.AlignHCenter; text: AudioService.volumeIcon; font.family: Theme.fontIcon; font.pixelSize: 14; color: AudioService.muted ? Theme.errorColor : (ShellState.eqEnabled ? Theme.fgPrimaryContainer : Theme.primary) }
                            Text { Layout.alignment: Qt.AlignHCenter; text: AudioService.muted ? "M" : (Math.round(AudioService.volume * 100) + "%"); font.family: Theme.fontMono; font.pixelSize: 9; font.bold: true; color: AudioService.muted ? Theme.errorColor : (ShellState.eqEnabled ? Theme.fgPrimaryContainer : Theme.fgSurface) }
                        }

                        MouseArea {
                            anchors.fill: parent
                            acceptedButtons: Qt.LeftButton | Qt.RightButton | Qt.MiddleButton
                            cursorShape: Qt.PointingHandCursor
                            onClicked: mouse => {
                                if (mouse.button === Qt.LeftButton) ShellState.toggleAudioPopup();
                                else AudioService.toggleMute();
                            }
                            onWheel: wheel => AudioService.stepVolume(wheel.angleDelta.y > 0 ? 0.05 : -0.05)
                        }
                    }

                    // Notifications bell
                    GlassPill {
                        visible: ShellState.barShowNotif
                        flat: !vbar.isPills
                        interactive: true
                        active: NotificationService.unreadCount > 0 && !NotificationService.dnd
                        Layout.alignment: Qt.AlignHCenter
                        implicitWidth: vbar.subW
                        implicitHeight: vbar.subW
                        cornerRadius: vbar.subW / 2

                        Text {
                            anchors.centerIn: parent
                            text: NotificationService.dnd ? "󰂛" : (NotificationService.unreadCount > 0 ? "󰂞" : "󰂚")
                            font.family: Theme.fontIcon
                            font.pixelSize: 15
                            color: NotificationService.dnd ? Theme.outline : (NotificationService.unreadCount > 0 ? Theme.fgPrimaryContainer : Theme.fgSurface)
                        }

                        MouseArea {
                            anchors.fill: parent
                            acceptedButtons: Qt.LeftButton | Qt.RightButton
                            cursorShape: Qt.PointingHandCursor
                            onClicked: mouse => {
                                if (mouse.button === Qt.RightButton) NotificationService.toggleDnd();
                                else ShellState.toggleNotifications();
                            }
                        }
                    }

                    // Wallpapers
                    GlassPill {
                        visible: ShellState.barShowWallBtn
                        flat: !vbar.isPills
                        interactive: true
                        active: ShellState.wallpaperPickerOpen
                        Layout.alignment: Qt.AlignHCenter
                        implicitWidth: vbar.subW
                        implicitHeight: vbar.subW
                        cornerRadius: vbar.subW / 2

                        Text { anchors.centerIn: parent; text: "󰸉"; font.family: Theme.fontIcon; font.pixelSize: 15; color: parent.active ? Theme.fgPrimaryContainer : Theme.fgSurface }
                        MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: ShellState.toggleWallpaperPicker() }
                    }

                    // Dark / Light toggle
                    GlassPill {
                        visible: ShellState.barShowThemeBtn
                        flat: !vbar.isPills
                        interactive: true
                        Layout.alignment: Qt.AlignHCenter
                        implicitWidth: vbar.subW
                        implicitHeight: vbar.subW
                        cornerRadius: vbar.subW / 2

                        Text { anchors.centerIn: parent; text: Theme.isDark ? "󰖔" : "󰖙"; font.family: Theme.fontIcon; font.pixelSize: 15; color: Theme.primary }
                        MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: ShellState.toggleMode() }
                    }

                    // Control Center trigger (always visible)
                    GlassPill {
                        flat: !vbar.isPills
                        interactive: true
                        active: ShellState.controlCenterOpen
                        Layout.alignment: Qt.AlignHCenter
                        implicitWidth: vbar.subW
                        implicitHeight: vbar.subW
                        cornerRadius: vbar.subW / 2

                        Text { anchors.centerIn: parent; text: "󰘮"; font.family: Theme.fontIcon; font.pixelSize: 15; color: parent.active ? Theme.fgPrimaryContainer : Theme.fgSurface }
                        MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: ShellState.toggleControlCenter() }
                    }
                }
            }
        }
    }
}
