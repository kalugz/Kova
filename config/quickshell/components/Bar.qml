import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Wayland
import Quickshell.Hyprland
import Quickshell.Services.SystemTray
import "../services"

PanelWindow {
    id: barWindow

    WlrLayershell.namespace: "quickshell-glass-bar"

    anchors {
        top: true
        left: true
        right: true
    }

    margins {
        top: 10
        left: 14
        right: 14
    }

    implicitHeight: 42
    color: "transparent"

    readonly property bool isThisScreenActive: ShellState.activeScreen === "" || (screen && ShellState.activeScreen === screen.name)
    readonly property bool hideCenterForIsland: ShellState.mediaPopupVisible && isThisScreenActive
    readonly property bool hideRightForControl: (ShellState.controlCenterVisible || ShellState.audioPopupVisible) && isThisScreenActive

    SystemClock {
        id: clock
        precision: ShellState.showClockSeconds ? SystemClock.Seconds : SystemClock.Minutes
    }

    Item {
        anchors.fill: parent

        // LEFT SIDE: Launcher button (Arch) + Workspaces + System Stats
        RowLayout {
            anchors.left: parent.left
            anchors.top: parent.top
            anchors.bottom: parent.bottom
            spacing: 10

            // App Launcher button (right-click = About, triple-click = EN <-> PL toggle)
            GlassPill {
                Layout.fillHeight: true
                implicitWidth: 42
                cornerRadius: 21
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
                    text: "󰣇"
                    font.family: Theme.fontIcon
                    font.pixelSize: 17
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

            // Hyprland workspaces (Material You pills)
            GlassPill {
                Layout.fillHeight: true
                implicitWidth: wsRow.implicitWidth + 18
                cornerRadius: 21

                RowLayout {
                    id: wsRow
                    anchors.centerIn: parent
                    spacing: 6

                    Repeater {
                        model: 6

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

                            implicitWidth: isActive ? 30 : 22
                            implicitHeight: 22
                            radius: 11

                            color: isActive
                                ? Theme.primary
                                : (isOccupied
                                    ? Qt.rgba(Theme.primaryContainer.r, Theme.primaryContainer.g, Theme.primaryContainer.b, 0.55)
                                    : "transparent")

                            Behavior on implicitWidth { NumberAnimation { duration: 200; easing.type: Easing.OutBack } }
                            Behavior on color { ColorAnimation { duration: 200 } }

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

            // System stats: CPU · RAM · Temp (click launches btop in Kitty)
            GlassPill {
                visible: ShellState.showBarStats
                Layout.fillHeight: true
                implicitWidth: statsRow.implicitWidth + 20
                cornerRadius: 21
                interactive: true

                RowLayout {
                    id: statsRow
                    anchors.centerIn: parent
                    spacing: 9

                    RowLayout {
                        spacing: 4
                        Text {
                            text: "󰻠"
                            font.family: Theme.fontIcon
                            font.pixelSize: 13
                            color: SystemStatsService.cpuPercent >= 85 ? Theme.errorColor : Theme.primary
                        }
                        Text {
                            text: SystemStatsService.cpuPercent + "%"
                            font.family: Theme.fontMono
                            font.pixelSize: 11
                            color: SystemStatsService.cpuPercent >= 85 ? Theme.errorColor : Theme.fgSurface
                        }
                    }

                    RowLayout {
                        spacing: 4
                        Text {
                            text: "󰍛"
                            font.family: Theme.fontIcon
                            font.pixelSize: 13
                            color: SystemStatsService.ramPercent >= 85 ? Theme.errorColor : Theme.tertiary
                        }
                        Text {
                            text: SystemStatsService.ramPercent + "%"
                            font.family: Theme.fontMono
                            font.pixelSize: 11
                            color: SystemStatsService.ramPercent >= 85 ? Theme.errorColor : Theme.fgSurface
                        }
                    }

                    RowLayout {
                        visible: SystemStatsService.cpuTemp > 0
                        spacing: 3
                        Text {
                            text: "󰔏"
                            font.family: Theme.fontIcon
                            font.pixelSize: 13
                            color: SystemStatsService.cpuTemp >= 80 ? Theme.errorColor : Theme.secondary
                        }
                        Text {
                            text: SystemStatsService.cpuTemp + "°"
                            font.family: Theme.fontMono
                            font.pixelSize: 11
                            color: SystemStatsService.cpuTemp >= 80 ? Theme.errorColor : Theme.fgSurface
                        }
                    }
                }

                MouseArea {
                    anchors.fill: parent
                    cursorShape: Qt.PointingHandCursor
                    onClicked: SystemStatsService.openBtop()
                }
            }
        }

        // CENTER DYNAMIC ISLAND — centered on screen; hides while MediaPopup morphs open from this exact pill
        GlassPill {
            id: dynamicIsland
            anchors.centerIn: parent
            height: parent.height
            implicitWidth: Math.min(centerRow.implicitWidth + 24, MediaService.hasPlayer ? 640 : 420)
            width: implicitWidth
            cornerRadius: 21
            interactive: true
            visible: !barWindow.hideCenterForIsland

            onWidthChanged: {
                if (width > 60 && barWindow.isThisScreenActive) {
                    ShellState.centerPillWidth = width;
                }
            }

            Behavior on implicitWidth { NumberAnimation { duration: 260; easing.type: Easing.OutCubic } }

            MouseArea {
                anchors.fill: parent
                cursorShape: Qt.PointingHandCursor
                onClicked: ShellState.toggleMediaPopup()
            }

            RowLayout {
                id: centerRow
                anchors.centerIn: parent
                spacing: 10

                // Clock (24h/12h + optional seconds from Vitrum Settings)
                Text {
                    text: Qt.formatDateTime(clock.date,
                        ShellState.use12hClock
                            ? (ShellState.showClockSeconds ? "hh:mm:ss AP" : "hh:mm AP")
                            : (ShellState.showClockSeconds ? "HH:mm:ss" : "HH:mm"))
                    font.family: Theme.fontUi
                    font.pixelSize: 14
                    font.weight: Font.DemiBold
                    color: Theme.primary
                }

                // Idle mode (when nothing is playing)
                Rectangle {
                    visible: !MediaService.hasPlayer
                    width: 4
                    height: 4
                    radius: 2
                    color: Theme.outline
                }

                Text {
                    visible: !MediaService.hasPlayer
                    text: Qt.formatDateTime(clock.date, "ddd, dd MMM")
                    font.family: Theme.fontUi
                    font.pixelSize: 13
                    color: Theme.fgSurfaceVariant
                }

                Rectangle {
                    visible: !MediaService.hasPlayer && windowTitle.text.length > 0
                    width: 1
                    height: 14
                    color: Theme.glassBorder
                }

                Text {
                    id: windowTitle
                    visible: !MediaService.hasPlayer
                    Layout.maximumWidth: 200
                    text: Hyprland.focusedMonitor?.activeWorkspace?.lastIpcObject?.lastwindowtitle ?? ""
                    font.family: Theme.fontUi
                    font.pixelSize: 13
                    color: Theme.fgSurface
                    elide: Text.ElideRight
                }

                // Dynamic Island media mode (when an MPRIS player is active)
                Rectangle {
                    visible: MediaService.hasPlayer
                    width: 1
                    height: 16
                    color: Theme.glassBorder
                }

                // Rounded mini album cover
                Item {
                    visible: MediaService.hasPlayer
                    implicitWidth: 26
                    implicitHeight: 26

                    Rectangle {
                        anchors.fill: parent
                        radius: 8
                        color: Qt.rgba(Theme.primaryContainer.r, Theme.primaryContainer.g, Theme.primaryContainer.b, 0.55)
                        border.width: 1
                        border.color: MediaService.isPlaying ? Theme.primary : Theme.glassBorder
                    }

                    RoundedImage {
                        id: miniArt
                        anchors.fill: parent
                        anchors.margins: 1
                        radius: 7
                        source: MediaService.artUrl
                    }

                    Text {
                        anchors.centerIn: parent
                        text: "󰝚"
                        font.family: Theme.fontIcon
                        font.pixelSize: 13
                        color: Theme.primary
                        visible: miniArt.status !== Image.Ready
                    }
                }

                // Mini 6-bar Cava visualizer
                Row {
                    visible: MediaService.hasPlayer && MediaService.isPlaying
                    spacing: 2
                    height: 16

                    Repeater {
                        model: 6

                        Item {
                            required property int index
                            width: 3
                            height: 16

                            Rectangle {
                                anchors.verticalCenter: parent.verticalCenter
                                anchors.left: parent.left
                                anchors.right: parent.right
                                readonly property real val: MediaService.bars[parent.index * 2 + 2] ?? 0
                                height: Math.max(4, (val / 100.0) * 16)
                                radius: 1.5
                                color: parent.index % 2 === 0 ? Theme.primary : Theme.tertiary
                            }
                        }
                    }
                }

                // Live word-by-word karaoke lyric line (fixed width prevents 240Hz bar-resize jitter on every line)
                Item {
                    readonly property bool showingLyric: MediaService.hasPlayer && ShellState.showBarLyrics && MediaService.isPlaying && MediaService.currentLyricLine.length > 0
                    visible: showingLyric
                    implicitWidth: 270
                    implicitHeight: barKaraoke.implicitHeight
                    clip: true

                    KaraokeLine {
                        id: barKaraoke
                        anchors.centerIn: parent
                        singleLine: true
                        maxWidth: 270
                        pixelSize: 12
                        text: MediaService.currentLyricLine
                        progress: MediaService.currentLineProgress
                        activeColor: Theme.primary
                        dimColor: Theme.fgSurface
                    }
                }

                Text {
                    visible: MediaService.hasPlayer && !(ShellState.showBarLyrics && MediaService.isPlaying && MediaService.currentLyricLine.length > 0)
                    Layout.maximumWidth: 210
                    text: MediaService.artist.length > 0
                        ? (MediaService.title + " — " + MediaService.artist)
                        : MediaService.title
                    font.family: Theme.fontUi
                    font.pixelSize: 12
                    font.weight: Font.Medium
                    color: Theme.fgSurface
                    elide: Text.ElideRight
                }

                // Inline mini media controls on the island
                RowLayout {
                    visible: MediaService.hasPlayer
                    spacing: 2

                    Rectangle {
                        implicitWidth: 24
                        implicitHeight: 24
                        radius: 12
                        color: prevMouse.containsMouse ? Theme.glassFillHover : "transparent"

                        Text {
                            anchors.centerIn: parent
                            text: "󰒮"
                            font.family: Theme.fontIcon
                            font.pixelSize: 13
                            color: Theme.fgSurfaceVariant
                        }

                        MouseArea {
                            id: prevMouse
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onClicked: MediaService.previous()
                        }
                    }

                    Rectangle {
                        implicitWidth: 26
                        implicitHeight: 26
                        radius: 13
                        color: MediaService.isPlaying
                            ? Qt.rgba(Theme.primary.r, Theme.primary.g, Theme.primary.b, 0.25)
                            : (playMouse.containsMouse ? Theme.glassFillHover : "transparent")

                        Text {
                            anchors.centerIn: parent
                            text: MediaService.isPlaying ? "󰏤" : "󰐊"
                            font.family: Theme.fontIcon
                            font.pixelSize: 14
                            color: Theme.primary
                        }

                        MouseArea {
                            id: playMouse
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onClicked: MediaService.playPause()
                        }
                    }

                    Rectangle {
                        implicitWidth: 24
                        implicitHeight: 24
                        radius: 12
                        color: nextMouse.containsMouse ? Theme.glassFillHover : "transparent"

                        Text {
                            anchors.centerIn: parent
                            text: "󰒭"
                            font.family: Theme.fontIcon
                            font.pixelSize: 13
                            color: Theme.fgSurfaceVariant
                        }

                        MouseArea {
                            id: nextMouse
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onClicked: MediaService.next()
                        }
                    }
                }
            }
        }

        // RIGHT SIDE: [FOCUS HUD] + [REC HUD] + [SystemTray] + [Main right pill]
        RowLayout {
            anchors.right: parent.right
            anchors.top: parent.top
            anchors.bottom: parent.bottom
            spacing: 8
            visible: !barWindow.hideRightForControl

            // Active Pomodoro / Focus countdown pill (visible only while timer is active)
            GlassPill {
                visible: FocusService.activeOnBar
                Layout.fillHeight: true
                implicitWidth: focusRow.implicitWidth + 20
                cornerRadius: 21
                interactive: true
                active: FocusService.running
                border.color: FocusService.phase === "focus"
                    ? Qt.rgba(Theme.primary.r, Theme.primary.g, Theme.primary.b, 0.78)
                    : Qt.rgba(Theme.tertiary.r, Theme.tertiary.g, Theme.tertiary.b, 0.78)

                RowLayout {
                    id: focusRow
                    anchors.centerIn: parent
                    spacing: 6

                    Text {
                        text: FocusService.phase === "focus" ? "󱎫" : "󰅶"
                        font.family: Theme.fontIcon
                        font.pixelSize: 14
                        color: FocusService.phase === "focus" ? Theme.primary : Theme.tertiary
                    }

                    Text {
                        text: FocusService.formattedTime
                        font.family: Theme.fontMono
                        font.pixelSize: 11
                        font.bold: true
                        color: FocusService.running ? Theme.fgPrimaryContainer : Theme.fgSurface
                    }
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

            // Pulsing red recording pill (visible only while recording)
            GlassPill {
                visible: RecorderService.isRecording
                Layout.fillHeight: true
                implicitWidth: recRow.implicitWidth + 20
                cornerRadius: 21
                interactive: true
                border.color: Qt.rgba(Theme.errorColor.r, Theme.errorColor.g, Theme.errorColor.b, 0.85)

                RowLayout {
                    id: recRow
                    anchors.centerIn: parent
                    spacing: 6

                    Rectangle {
                        id: recDot
                        width: 9
                        height: 9
                        radius: 4.5
                        color: Theme.errorColor

                        SequentialAnimation on opacity {
                            loops: Animation.Infinite
                            running: RecorderService.isRecording
                            NumberAnimation { from: 1.0; to: 0.25; duration: 600; easing.type: Easing.InOutSine }
                            NumberAnimation { from: 0.25; to: 1.0; duration: 600; easing.type: Easing.InOutSine }
                        }
                    }

                    Text {
                        text: "REC " + RecorderService.formattedTime
                        font.family: Theme.fontMono
                        font.pixelSize: 11
                        font.bold: true
                        color: Theme.errorColor
                    }
                }

                MouseArea {
                    anchors.fill: parent
                    cursorShape: Qt.PointingHandCursor
                    onClicked: RecorderService.stop()
                }
            }

            // System tray (visible only when background tray apps are running)
            GlassPill {
                visible: SystemTray.items.values.length > 0
                Layout.fillHeight: true
                implicitWidth: trayRow.implicitWidth + 16
                cornerRadius: 21

                RowLayout {
                    id: trayRow
                    anchors.centerIn: parent
                    spacing: 4

                    Repeater {
                        model: SystemTray.items

                        delegate: Item {
                            id: trayDelegate
                            required property var modelData
                            implicitWidth: 26
                            implicitHeight: 26

                            QsMenuAnchor {
                                id: trayMenu
                                anchor.window: barWindow
                                anchor.item: trayDelegate
                                menu: trayDelegate.modelData.menu
                            }

                            Image {
                                anchors.fill: parent
                                anchors.margins: 4
                                source: trayDelegate.modelData.icon
                                fillMode: Image.PreserveAspectFit
                                asynchronous: true
                            }

                            MouseArea {
                                anchors.fill: parent
                                acceptedButtons: Qt.LeftButton | Qt.RightButton
                                cursorShape: Qt.PointingHandCursor
                                onClicked: mouse => {
                                    if (mouse.button === Qt.RightButton) {
                                        if (trayDelegate.modelData.hasMenu) trayMenu.open();
                                    } else {
                                        if (trayDelegate.modelData.onlyMenu && trayDelegate.modelData.hasMenu) {
                                            trayMenu.open();
                                        } else {
                                            trayDelegate.modelData.activate(0, 0);
                                        }
                                    }
                                }
                            }
                        }
                    }
                }
            }

            // Main right pill (Wi-Fi/BT, Volume, Notifications, Wallpapers, Dark/Light, Control Center)
            GlassPill {
                id: rightPill
                Layout.fillHeight: true
                implicitWidth: rightRow.implicitWidth + 16
                width: implicitWidth
                cornerRadius: 21

                onWidthChanged: {
                    if (width > 60 && barWindow.isThisScreenActive) {
                        ShellState.rightPillWidth = width;
                    }
                }

            RowLayout {
                id: rightRow
                anchors.centerIn: parent
                spacing: 6

                // Wi-Fi + Bluetooth indicator (click opens Settings -> Wi-Fi & Bluetooth)
                GlassPill {
                    interactive: true
                    implicitWidth: netRow.implicitWidth + 14
                    implicitHeight: 30
                    cornerRadius: 15

                    RowLayout {
                        id: netRow
                        anchors.centerIn: parent
                        spacing: 6

                        Text {
                            text: NetworkService.wifiIcon
                            font.family: Theme.fontIcon
                            font.pixelSize: 14
                            color: NetworkService.wifiEnabled ? Theme.primary : Theme.outline
                        }

                        Text {
                            text: NetworkService.btIcon
                            font.family: Theme.fontIcon
                            font.pixelSize: 14
                            color: NetworkService.btConnectedCount > 0 ? Theme.tertiary : (NetworkService.btPowered ? Theme.fgSurface : Theme.outline)
                        }
                    }

                    MouseArea {
                        anchors.fill: parent
                        cursorShape: Qt.PointingHandCursor
                        onClicked: ShellState.toggleSettings(7)
                    }
                }

                // Volume (LMB = Connected Surface EQ & Audio popup, RMB = mute, scroll = volume)
                GlassPill {
                    interactive: true
                    active: ShellState.audioPopupOpen || ShellState.eqEnabled
                    implicitWidth: volRow.implicitWidth + 14
                    implicitHeight: 30
                    cornerRadius: 15

                    RowLayout {
                        id: volRow
                        anchors.centerIn: parent
                        spacing: 5

                        Text {
                            text: AudioService.volumeIcon
                            font.family: Theme.fontIcon
                            font.pixelSize: 15
                            color: AudioService.muted ? Theme.errorColor : (ShellState.eqEnabled ? Theme.fgPrimaryContainer : Theme.primary)
                        }

                        Text {
                            text: AudioService.muted ? "MUTE" : (Math.round(AudioService.volume * 100) + "%")
                            font.family: Theme.fontMono
                            font.pixelSize: 11
                            font.bold: true
                            color: AudioService.muted ? Theme.errorColor : (ShellState.eqEnabled ? Theme.fgPrimaryContainer : Theme.fgSurface)
                        }
                    }

                    MouseArea {
                        anchors.fill: parent
                        acceptedButtons: Qt.LeftButton | Qt.RightButton | Qt.MiddleButton
                        cursorShape: Qt.PointingHandCursor
                        onClicked: mouse => {
                            if (mouse.button === Qt.LeftButton) {
                                ShellState.toggleAudioPopup();
                            } else {
                                AudioService.toggleMute();
                            }
                        }
                        onWheel: wheel => {
                            AudioService.stepVolume(wheel.angleDelta.y > 0 ? 0.05 : -0.05);
                        }
                    }
                }

                // Notifications button (bell + unread badge + right-click DND)
                GlassPill {
                    interactive: true
                    active: NotificationService.unreadCount > 0 && !NotificationService.dnd
                    implicitWidth: notifRow.implicitWidth + 14
                    implicitHeight: 30
                    cornerRadius: 15

                    RowLayout {
                        id: notifRow
                        anchors.centerIn: parent
                        spacing: 4

                        Text {
                            text: NotificationService.dnd
                                ? "󰂛"
                                : (NotificationService.unreadCount > 0 ? "󰂞" : "󰂚")
                            font.family: Theme.fontIcon
                            font.pixelSize: 15
                            color: NotificationService.dnd
                                ? Theme.outline
                                : (NotificationService.unreadCount > 0 ? Theme.fgPrimaryContainer : Theme.fgSurface)
                        }

                        Text {
                            visible: NotificationService.unreadCount > 0 && !NotificationService.dnd
                            text: NotificationService.unreadCount > 9 ? "9+" : String(NotificationService.unreadCount)
                            font.family: Theme.fontMono
                            font.pixelSize: 10
                            font.bold: true
                            color: Theme.fgPrimaryContainer
                        }
                    }

                    MouseArea {
                        anchors.fill: parent
                        acceptedButtons: Qt.LeftButton | Qt.RightButton
                        cursorShape: Qt.PointingHandCursor
                        onClicked: mouse => {
                            if (mouse.button === Qt.RightButton) {
                                NotificationService.toggleDnd();
                            } else {
                                ShellState.toggleNotifications();
                            }
                        }
                    }
                }

                GlassPill {
                    interactive: true
                    active: ShellState.wallpaperPickerOpen
                    implicitWidth: 32
                    implicitHeight: 30
                    cornerRadius: 15

                    Text {
                        anchors.centerIn: parent
                        text: "󰸉"
                        font.family: Theme.fontIcon
                        font.pixelSize: 16
                        color: parent.active ? Theme.fgPrimaryContainer : Theme.fgSurface
                    }

                    MouseArea {
                        anchors.fill: parent
                        cursorShape: Qt.PointingHandCursor
                        onClicked: ShellState.toggleWallpaperPicker()
                    }
                }

                GlassPill {
                    interactive: true
                    implicitWidth: 32
                    implicitHeight: 30
                    cornerRadius: 15

                    Text {
                        anchors.centerIn: parent
                        text: Theme.isDark ? "󰖔" : "󰖙"
                        font.family: Theme.fontIcon
                        font.pixelSize: 16
                        color: Theme.primary
                    }

                    MouseArea {
                        anchors.fill: parent
                        cursorShape: Qt.PointingHandCursor
                        onClicked: ShellState.toggleMode()
                    }
                }

                GlassPill {
                    interactive: true
                    active: ShellState.controlCenterOpen
                    implicitWidth: 36
                    implicitHeight: 30
                    cornerRadius: 15

                    Text {
                        anchors.centerIn: parent
                        text: "󰘮"
                        font.family: Theme.fontIcon
                        font.pixelSize: 16
                        color: parent.active ? Theme.fgPrimaryContainer : Theme.fgSurface
                    }

                    MouseArea {
                        anchors.fill: parent
                        cursorShape: Qt.PointingHandCursor
                        onClicked: ShellState.toggleControlCenter()
                    }
                }
            }
            }
        }
    }
}
