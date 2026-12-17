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

    readonly property bool isPills:    ShellState.barStyle === "pills"
    readonly property bool isFloating: ShellState.barStyle === "floating"
    readonly property bool isAttached: ShellState.barStyle === "attached"
    readonly property bool isBottom:   ShellState.barPosition === "bottom"
    readonly property bool wsCenter:   ShellState.barCenterMode === "workspaces"
    readonly property int  barH:       Math.max(34, Math.min(48, ShellState.barHeight || 42))
    readonly property real pillRad:    Math.round(barH / 2)
    readonly property int  subH:       Math.max(24, barH - 12)

    anchors {
        top: !isBottom
        bottom: isBottom
        left: true
        right: true
    }

    margins {
        top: isBottom ? 0 : (isAttached ? 0 : 10)
        bottom: isBottom ? (isAttached ? 0 : 10) : 0
        left: isAttached ? 0 : 14
        right: isAttached ? 0 : 14
    }

    implicitHeight: barH
    color: "transparent"

    readonly property real winScreenX: isAttached ? 0 : 14
    readonly property real winScreenY: isBottom
        ? ((screen ? screen.height : 1080) - barH - (isAttached ? 0 : 10))
        : (isAttached ? 0 : 10)

    // Cropped edge-strip live backdrop (0% idle GPU over wallpaper; auto-streams 60Hz+ live window
    // refraction the instant any floating window slides underneath the Bar!)
    VitrumBackdrop {
        id: barBackdrop
        screen: barWindow.screen
        active: true
        captureWindows: true
        liveStreaming: true
        regionX: 0
        regionY: barWindow.isBottom
            ? Math.max(0, (barWindow.screen ? barWindow.screen.height : 1080) - barWindow.barH - (barWindow.isAttached ? 14 : 22))
            : 0
        regionW: barWindow.screen ? barWindow.screen.width : 1920
        regionH: barWindow.barH + (barWindow.isAttached ? 14 : 22)
    }

    Item {
        id: barCoordRoot
        anchors.fill: parent
        visible: false
    }

    readonly property var hyprMon: {
        if (!screen || !Hyprland.monitors) return null;
        const ms = Hyprland.monitors.values;
        for (let i = 0; i < ms.length; i++) {
            if (ms[i] && ms[i].name === screen.name) return ms[i];
        }
        return null;
    }

    readonly property bool isThisScreenActive: ShellState.resolvedActiveScreen === "" || (screen && ShellState.resolvedActiveScreen === screen.name)
    readonly property bool hideCenterForIsland: isPills && !wsCenter && ShellState.mediaPopupVisible && isThisScreenActive
    readonly property bool hideRightForControl: isPills && (ShellState.controlCenterVisible || ShellState.audioPopupVisible) && isThisScreenActive

    SystemClock {
        id: clock
        precision: ShellState.showClockSeconds ? SystemClock.Seconds : SystemClock.Minutes
    }

    // Unified Bar Backdrop (visible in "floating" and "attached" styles)
    GlassPill {
        anchors.fill: parent
        visible: !barWindow.isPills
        backdrop: barBackdrop
        screenX: barWindow.winScreenX
        screenY: barWindow.winScreenY
        cornerRadius: barWindow.isAttached ? 0 : barWindow.pillRad
        borderless: barWindow.isAttached

        // Crisp edge hairline in Attached mode
        Rectangle {
            visible: barWindow.isAttached
            anchors.left: parent.left
            anchors.right: parent.right
            anchors.bottom: barWindow.isBottom ? undefined : parent.bottom
            anchors.top: barWindow.isBottom ? parent.top : undefined
            height: 1
            color: Theme.glassBorder
            opacity: 0.75
        }
    }

    Item {
        anchors.fill: parent
        anchors.leftMargin: barWindow.isPills ? 0 : 8
        anchors.rightMargin: barWindow.isPills ? 0 : 8

        // ======================================================
        // LEFT SECTION
        // ======================================================
        RowLayout {
            anchors.left: parent.left
            anchors.top: parent.top
            anchors.bottom: parent.bottom
            spacing: barWindow.isPills ? 10 : 6

            // Arch Launcher button (RMB = About, 3x click = EN <-> PL)
            GlassPill {
                visible: ShellState.barShowLauncher
                flat: !barWindow.isPills
                backdrop: barBackdrop
                coordRoot: barCoordRoot
                rootScreenX: barWindow.winScreenX
                rootScreenY: barWindow.winScreenY
                Layout.fillHeight: true
                implicitWidth: barWindow.barH
                cornerRadius: barWindow.pillRad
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

            // Workspaces pill (shown on LEFT when barCenterMode === "island")
            GlassPill {
                visible: ShellState.barShowWorkspaces && !barWindow.wsCenter
                flat: !barWindow.isPills
                backdrop: barBackdrop
                coordRoot: barCoordRoot
                rootScreenX: barWindow.winScreenX
                rootScreenY: barWindow.winScreenY
                Layout.fillHeight: true
                implicitWidth: wsRowLeft.implicitWidth + (barWindow.isPills ? 18 : 10)
                cornerRadius: barWindow.pillRad

                RowLayout {
                    id: wsRowLeft
                    anchors.centerIn: parent
                    spacing: 6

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

                            implicitWidth: isActive ? 30 : 22
                            implicitHeight: 22
                            radius: 11
                            color: isActive
                                ? Theme.primary
                                : (isOccupied
                                    ? Qt.rgba(Theme.primaryContainer.r, Theme.primaryContainer.g, Theme.primaryContainer.b, 0.55)
                                    : "transparent")
                            Behavior on implicitWidth { NumberAnimation { duration: ShellState.animMs(210); easing.type: Easing.OutBack; easing.overshoot: 0.75 } }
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

            // Compact Clock/Media pill (shown on LEFT when barCenterMode === "workspaces")
            GlassPill {
                visible: ShellState.barShowCenter && barWindow.wsCenter
                flat: !barWindow.isPills
                backdrop: barBackdrop
                coordRoot: barCoordRoot
                rootScreenX: barWindow.winScreenX
                rootScreenY: barWindow.winScreenY
                Layout.fillHeight: true
                implicitWidth: leftIslandRow.implicitWidth + 18
                cornerRadius: barWindow.pillRad
                interactive: true

                MouseArea {
                    anchors.fill: parent
                    cursorShape: Qt.PointingHandCursor
                    onClicked: ShellState.toggleMediaPopup()
                }

                RowLayout {
                    id: leftIslandRow
                    anchors.centerIn: parent
                    spacing: 8

                    Text {
                        text: Qt.formatDateTime(clock.date,
                            ShellState.use12hClock
                                ? (ShellState.showClockSeconds ? "hh:mm:ss AP" : "hh:mm AP")
                                : (ShellState.showClockSeconds ? "HH:mm:ss" : "HH:mm"))
                        font.family: Theme.fontUi
                        font.pixelSize: 13
                        font.weight: Font.DemiBold
                        color: Theme.primary
                    }

                    Text {
                        visible: !MediaService.hasPlayer
                        text: "• " + Qt.formatDateTime(clock.date, "ddd, dd MMM")
                        font.family: Theme.fontUi
                        font.pixelSize: 12
                        color: Theme.fgSurfaceVariant
                    }

                    Text {
                        visible: MediaService.hasPlayer
                        Layout.maximumWidth: 210
                        text: "󰝚 " + (MediaService.artist.length > 0 ? (MediaService.title + " — " + MediaService.artist) : MediaService.title)
                        font.family: Theme.fontUi
                        font.pixelSize: 12
                        font.weight: Font.Medium
                        color: Theme.fgSurface
                        elide: Text.ElideRight
                    }
                }
            }

            // System stats: CPU · RAM · Temp (LMB = System & GPU Monitor popup, RMB = btop)
            GlassPill {
                visible: ShellState.showBarStats
                flat: !barWindow.isPills
                backdrop: barBackdrop
                coordRoot: barCoordRoot
                rootScreenX: barWindow.winScreenX
                rootScreenY: barWindow.winScreenY
                Layout.fillHeight: true
                implicitWidth: statsRow.implicitWidth + (barWindow.isPills ? 20 : 12)
                cornerRadius: barWindow.pillRad
                interactive: true
                active: ShellState.sysMonOpen

                RowLayout {
                    id: statsRow
                    anchors.centerIn: parent
                    spacing: 9

                    RowLayout {
                        spacing: 4
                        Text { text: "󰻠"; font.family: Theme.fontIcon; font.pixelSize: 13; color: SystemStatsService.cpuPercent >= 85 ? Theme.errorColor : Theme.primary }
                        Text { text: SystemStatsService.cpuPercent + "%"; font.family: Theme.fontMono; font.pixelSize: 11; color: SystemStatsService.cpuPercent >= 85 ? Theme.errorColor : Theme.fgSurface }
                    }

                    RowLayout {
                        spacing: 4
                        Text { text: "󰍛"; font.family: Theme.fontIcon; font.pixelSize: 13; color: SystemStatsService.ramPercent >= 85 ? Theme.errorColor : Theme.tertiary }
                        Text { text: SystemStatsService.ramPercent + "%"; font.family: Theme.fontMono; font.pixelSize: 11; color: SystemStatsService.ramPercent >= 85 ? Theme.errorColor : Theme.fgSurface }
                    }

                    RowLayout {
                        visible: SystemStatsService.cpuTemp > 0
                        spacing: 3
                        Text { text: "󰔏"; font.family: Theme.fontIcon; font.pixelSize: 13; color: SystemStatsService.cpuTemp >= 80 ? Theme.errorColor : Theme.secondary }
                        Text { text: SystemStatsService.cpuTemp + "°"; font.family: Theme.fontMono; font.pixelSize: 11; color: SystemStatsService.cpuTemp >= 80 ? Theme.errorColor : Theme.fgSurface }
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

        // Option A: Centered Workspaces (when barCenterMode === "workspaces")
        GlassPill {
            visible: ShellState.barShowWorkspaces && barWindow.wsCenter
            flat: !barWindow.isPills
            backdrop: barBackdrop
            coordRoot: barCoordRoot
            rootScreenX: barWindow.winScreenX
            rootScreenY: barWindow.winScreenY
            anchors.centerIn: parent
            height: parent.height
            implicitWidth: wsRowCenter.implicitWidth + (barWindow.isPills ? 20 : 12)
            width: implicitWidth
            cornerRadius: barWindow.pillRad

            RowLayout {
                id: wsRowCenter
                anchors.centerIn: parent
                spacing: 6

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

                        implicitWidth: isActive ? 30 : 22
                        implicitHeight: 22
                        radius: 11
                        color: isActive
                            ? Theme.primary
                            : (isOccupied
                                ? Qt.rgba(Theme.primaryContainer.r, Theme.primaryContainer.g, Theme.primaryContainer.b, 0.55)
                                : "transparent")
                        Behavior on implicitWidth { NumberAnimation { duration: ShellState.animMs(210); easing.type: Easing.OutBack; easing.overshoot: 0.75 } }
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

        // Option B: Centered Dynamic Island (default when barCenterMode === "island")
        GlassPill {
            id: dynamicIsland
            visible: ShellState.barShowCenter && !barWindow.wsCenter && !barWindow.hideCenterForIsland
            flat: !barWindow.isPills
            backdrop: barBackdrop
            coordRoot: barCoordRoot
            rootScreenX: barWindow.winScreenX
            rootScreenY: barWindow.winScreenY
            anchors.centerIn: parent
            height: parent.height
            implicitWidth: Math.min(centerRow.implicitWidth + 24, MediaService.hasPlayer ? 640 : 420)
            width: implicitWidth
            cornerRadius: barWindow.pillRad
            interactive: true

            onWidthChanged: {
                if (width > 60 && barWindow.isThisScreenActive) {
                    ShellState.centerPillWidth = width;
                }
            }

            Behavior on implicitWidth { NumberAnimation { duration: ShellState.animMs(240); easing.type: Easing.OutExpo } }

            MouseArea {
                anchors.fill: parent
                cursorShape: Qt.PointingHandCursor
                onClicked: ShellState.toggleMediaPopup()
            }

            RowLayout {
                id: centerRow
                anchors.centerIn: parent
                spacing: 10

                // Clock (24h/12h + optional seconds)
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
                    width: 4; height: 4; radius: 2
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
                    width: 1; height: 14
                    color: Theme.glassBorder
                }

                Text {
                    id: windowTitle
                    visible: !MediaService.hasPlayer
                    Layout.maximumWidth: 200
                    text: barWindow.hyprMon?.activeWorkspace?.lastIpcObject?.lastwindowtitle
                        ?? Hyprland.focusedMonitor?.activeWorkspace?.lastIpcObject?.lastwindowtitle
                        ?? ""
                    font.family: Theme.fontUi
                    font.pixelSize: 13
                    color: Theme.fgSurface
                    elide: Text.ElideRight
                }

                // Dynamic Island media mode (when MPRIS player is active)
                Rectangle {
                    visible: MediaService.hasPlayer
                    width: 1; height: 16
                    color: Theme.glassBorder
                }

                Item {
                    visible: MediaService.hasPlayer
                    implicitWidth: 26; implicitHeight: 26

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
                            width: 3; height: 16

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

                // Live word-by-word karaoke lyric line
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

                // Inline mini media controls
                RowLayout {
                    visible: MediaService.hasPlayer
                    spacing: 2

                    Rectangle {
                        implicitWidth: 24; implicitHeight: 24; radius: 12
                        color: prevMouse.containsMouse ? Theme.glassFillHover : "transparent"
                        Text { anchors.centerIn: parent; text: "󰒮"; font.family: Theme.fontIcon; font.pixelSize: 13; color: Theme.fgSurfaceVariant }
                        MouseArea { id: prevMouse; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: MediaService.previous() }
                    }

                    Rectangle {
                        implicitWidth: 26; implicitHeight: 26; radius: 13
                        color: MediaService.isPlaying
                            ? Qt.rgba(Theme.primary.r, Theme.primary.g, Theme.primary.b, 0.25)
                            : (playMouse.containsMouse ? Theme.glassFillHover : "transparent")
                        Text { anchors.centerIn: parent; text: MediaService.isPlaying ? "󰏤" : "󰐊"; font.family: Theme.fontIcon; font.pixelSize: 14; color: Theme.primary }
                        MouseArea { id: playMouse; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: MediaService.playPause() }
                    }

                    Rectangle {
                        implicitWidth: 24; implicitHeight: 24; radius: 12
                        color: nextMouse.containsMouse ? Theme.glassFillHover : "transparent"
                        Text { anchors.centerIn: parent; text: "󰒭"; font.family: Theme.fontIcon; font.pixelSize: 13; color: Theme.fgSurfaceVariant }
                        MouseArea { id: nextMouse; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: MediaService.next() }
                    }
                }
            }
        }

        // ======================================================
        // RIGHT SECTION: [FOCUS HUD] + [REC HUD] + [SystemTray] + [Controls]
        // ======================================================
        RowLayout {
            anchors.right: parent.right
            anchors.top: parent.top
            anchors.bottom: parent.bottom
            spacing: barWindow.isPills ? 8 : 6
            visible: !barWindow.hideRightForControl

            // Active Pomodoro / Focus countdown pill
            GlassPill {
                visible: FocusService.activeOnBar
                flat: !barWindow.isPills
                backdrop: barBackdrop
                coordRoot: barCoordRoot
                rootScreenX: barWindow.winScreenX
                rootScreenY: barWindow.winScreenY
                Layout.fillHeight: true
                implicitWidth: focusRow.implicitWidth + (barWindow.isPills ? 20 : 12)
                cornerRadius: barWindow.pillRad
                interactive: true
                active: FocusService.running
                accentColor: FocusService.phase === "focus" ? Theme.primary : Theme.tertiary

                RowLayout {
                    id: focusRow
                    anchors.centerIn: parent
                    spacing: 6
                    Text { text: FocusService.phase === "focus" ? "󱎫" : "󰅶"; font.family: Theme.fontIcon; font.pixelSize: 14; color: FocusService.phase === "focus" ? Theme.primary : Theme.tertiary }
                    Text { text: FocusService.formattedTime; font.family: Theme.fontMono; font.pixelSize: 11; font.bold: true; color: FocusService.running ? Theme.fgPrimaryContainer : Theme.fgSurface }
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
                flat: !barWindow.isPills
                backdrop: barBackdrop
                coordRoot: barCoordRoot
                rootScreenX: barWindow.winScreenX
                rootScreenY: barWindow.winScreenY
                Layout.fillHeight: true
                implicitWidth: recRow.implicitWidth + 20
                cornerRadius: barWindow.pillRad
                interactive: true
                active: true
                accentColor: Theme.errorColor

                RowLayout {
                    id: recRow
                    anchors.centerIn: parent
                    spacing: 6

                    Rectangle {
                        width: 9; height: 9; radius: 4.5
                        color: Theme.errorColor
                        SequentialAnimation on opacity {
                            loops: Animation.Infinite
                            running: RecorderService.isRecording
                            NumberAnimation { from: 1.0; to: 0.25; duration: 600; easing.type: Easing.InOutSine }
                            NumberAnimation { from: 0.25; to: 1.0; duration: 600; easing.type: Easing.InOutSine }
                        }
                    }

                    Text { text: "REC " + RecorderService.formattedTime; font.family: Theme.fontMono; font.pixelSize: 11; font.bold: true; color: Theme.errorColor }
                }

                MouseArea {
                    anchors.fill: parent
                    cursorShape: Qt.PointingHandCursor
                    onClicked: RecorderService.stop()
                }
            }

            // Active Game Mode indicator pill (click to exit Game Mode and restore glass/blur)
            GlassPill {
                visible: ShellState.gameMode
                flat: !barWindow.isPills
                backdrop: barBackdrop
                coordRoot: barCoordRoot
                rootScreenX: barWindow.winScreenX
                rootScreenY: barWindow.winScreenY
                Layout.fillHeight: true
                implicitWidth: gameRow.implicitWidth + 18
                cornerRadius: barWindow.pillRad
                interactive: true
                active: true
                accentColor: Theme.tertiary

                RowLayout {
                    id: gameRow
                    anchors.centerIn: parent
                    spacing: 5
                    Text { text: "󰊴"; font.family: Theme.fontIcon; font.pixelSize: 14; color: Theme.fgPrimaryContainer }
                    Text { text: "GAME"; font.family: Theme.fontMono; font.pixelSize: 10; font.bold: true; color: Theme.fgPrimaryContainer }
                }

                MouseArea {
                    anchors.fill: parent
                    cursorShape: Qt.PointingHandCursor
                    onClicked: ShellState.toggleGameMode()
                }
            }

            // Multi-distro System Updates pill (only visible when updates are available)
            GlassPill {
                visible: UpdateService.visibleOnBar
                flat: !barWindow.isPills
                backdrop: barBackdrop
                coordRoot: barCoordRoot
                rootScreenX: barWindow.winScreenX
                rootScreenY: barWindow.winScreenY
                Layout.fillHeight: true
                implicitWidth: updRow.implicitWidth + (barWindow.isPills ? 18 : 10)
                cornerRadius: barWindow.pillRad
                interactive: true

                RowLayout {
                    id: updRow
                    anchors.centerIn: parent
                    spacing: 5
                    Text { text: "󰏔"; font.family: Theme.fontIcon; font.pixelSize: 14; color: Theme.tertiary }
                    Text { text: String(UpdateService.updateCount); font.family: Theme.fontMono; font.pixelSize: 11; font.bold: true; color: Theme.fgSurface }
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

            // System tray
            GlassPill {
                visible: ShellState.barShowTray && SystemTray.items.values.length > 0
                flat: !barWindow.isPills
                backdrop: barBackdrop
                coordRoot: barCoordRoot
                rootScreenX: barWindow.winScreenX
                rootScreenY: barWindow.winScreenY
                Layout.fillHeight: true
                implicitWidth: trayRow.implicitWidth + (barWindow.isPills ? 16 : 8)
                cornerRadius: barWindow.pillRad

                RowLayout {
                    id: trayRow
                    anchors.centerIn: parent
                    spacing: 4

                    Repeater {
                        model: SystemTray.items

                        delegate: Item {
                            id: trayDelegate
                            required property var modelData
                            implicitWidth: 26; implicitHeight: 26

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
                                        if (trayDelegate.modelData.onlyMenu && trayDelegate.modelData.hasMenu) trayMenu.open();
                                        else trayDelegate.modelData.activate(0, 0);
                                    }
                                }
                            }
                        }
                    }
                }
            }

            // Main right capsule (Wi-Fi/BT, Volume, Notifications, Wallpapers, Dark/Light, Control Center)
            GlassPill {
                id: rightPill
                flat: !barWindow.isPills
                backdrop: barBackdrop
                coordRoot: barCoordRoot
                rootScreenX: barWindow.winScreenX
                rootScreenY: barWindow.winScreenY
                Layout.fillHeight: true
                implicitWidth: rightRow.implicitWidth + (barWindow.isPills ? 16 : 6)
                width: implicitWidth
                cornerRadius: barWindow.pillRad

                onWidthChanged: {
                    if (width > 60 && barWindow.isThisScreenActive) {
                        ShellState.rightPillWidth = width;
                    }
                }

                RowLayout {
                    id: rightRow
                    anchors.centerIn: parent
                    spacing: 5

                    // Laptop Battery indicator (100% hidden on Desktop PCs)
                    GlassPill {
                        visible: PowerService.showBatteryOnBar
                        flat: !barWindow.isPills
                        interactive: true
                        implicitWidth: batRow.implicitWidth + 14
                        implicitHeight: barWindow.subH
                        cornerRadius: barWindow.subH / 2

                        RowLayout {
                            id: batRow
                            anchors.centerIn: parent
                            spacing: 4
                            Text {
                                text: PowerService.batteryIcon
                                font.family: Theme.fontIcon
                                font.pixelSize: 15
                                color: (!PowerService.charging && PowerService.batteryPercent <= 15) ? Theme.errorColor : (PowerService.charging ? Theme.primary : Theme.tertiary)
                            }
                            Text {
                                text: PowerService.batteryPercent + "%"
                                font.family: Theme.fontMono
                                font.pixelSize: 11
                                font.bold: true
                                color: (!PowerService.charging && PowerService.batteryPercent <= 15) ? Theme.errorColor : Theme.fgSurface
                            }
                        }

                        MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: ShellState.toggleControlCenter() }
                    }

                    // Wi-Fi + Bluetooth
                    GlassPill {
                        visible: ShellState.barShowNetBt
                        flat: !barWindow.isPills
                        interactive: true
                        implicitWidth: netRow.implicitWidth + 14
                        implicitHeight: barWindow.subH
                        cornerRadius: barWindow.subH / 2

                        RowLayout {
                            id: netRow
                            anchors.centerIn: parent
                            spacing: 6
                            Text { text: NetworkService.wifiIcon; font.family: Theme.fontIcon; font.pixelSize: 14; color: NetworkService.wifiEnabled ? Theme.primary : Theme.outline }
                            Text { text: NetworkService.btIcon; font.family: Theme.fontIcon; font.pixelSize: 14; color: NetworkService.btConnectedCount > 0 ? Theme.tertiary : (NetworkService.btPowered ? Theme.fgSurface : Theme.outline) }
                            Text {
                                visible: NetworkService.btConnectedCount > 0 && NetworkService.btConnectedBattery >= 0
                                text: NetworkService.btConnectedBattery + "%"
                                font.family: Theme.fontMono
                                font.pixelSize: 10
                                font.bold: true
                                color: NetworkService.btConnectedBattery <= 20 ? Theme.errorColor : Theme.tertiary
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
                        visible: ShellState.barShowVolume
                        flat: !barWindow.isPills
                        interactive: true
                        active: ShellState.audioPopupOpen || ShellState.eqEnabled
                        implicitWidth: volRow.implicitWidth + 14
                        implicitHeight: barWindow.subH
                        cornerRadius: barWindow.subH / 2

                        RowLayout {
                            id: volRow
                            anchors.centerIn: parent
                            spacing: 5
                            Text { text: AudioService.volumeIcon; font.family: Theme.fontIcon; font.pixelSize: 15; color: AudioService.muted ? Theme.errorColor : (ShellState.eqEnabled ? Theme.fgPrimaryContainer : Theme.primary) }
                            Text { text: AudioService.muted ? "MUTE" : (Math.round(AudioService.volume * 100) + "%"); font.family: Theme.fontMono; font.pixelSize: 11; font.bold: true; color: AudioService.muted ? Theme.errorColor : (ShellState.eqEnabled ? Theme.fgPrimaryContainer : Theme.fgSurface) }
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
                        flat: !barWindow.isPills
                        interactive: true
                        active: NotificationService.unreadCount > 0 && !NotificationService.dnd
                        implicitWidth: notifRow.implicitWidth + 14
                        implicitHeight: barWindow.subH
                        cornerRadius: barWindow.subH / 2

                        RowLayout {
                            id: notifRow
                            anchors.centerIn: parent
                            spacing: 4
                            Text {
                                text: NotificationService.dnd ? "󰂛" : (NotificationService.unreadCount > 0 ? "󰂞" : "󰂚")
                                font.family: Theme.fontIcon; font.pixelSize: 15
                                color: NotificationService.dnd ? Theme.outline : (NotificationService.unreadCount > 0 ? Theme.fgPrimaryContainer : Theme.fgSurface)
                            }
                            Text {
                                visible: NotificationService.unreadCount > 0 && !NotificationService.dnd
                                text: NotificationService.unreadCount > 9 ? "9+" : String(NotificationService.unreadCount)
                                font.family: Theme.fontMono; font.pixelSize: 10; font.bold: true
                                color: Theme.fgPrimaryContainer
                            }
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

                    // Wallpaper shortcut
                    GlassPill {
                        visible: ShellState.barShowWallBtn
                        flat: !barWindow.isPills
                        interactive: true
                        active: ShellState.wallpaperPickerOpen
                        implicitWidth: 32
                        implicitHeight: barWindow.subH
                        cornerRadius: barWindow.subH / 2

                        Text { anchors.centerIn: parent; text: "󰸉"; font.family: Theme.fontIcon; font.pixelSize: 16; color: parent.active ? Theme.fgPrimaryContainer : Theme.fgSurface }
                        MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: ShellState.toggleWallpaperPicker() }
                    }

                    // Dark / Light toggle
                    GlassPill {
                        visible: ShellState.barShowThemeBtn
                        flat: !barWindow.isPills
                        interactive: true
                        implicitWidth: 32
                        implicitHeight: barWindow.subH
                        cornerRadius: barWindow.subH / 2

                        Text { anchors.centerIn: parent; text: Theme.isDark ? "󰖔" : "󰖙"; font.family: Theme.fontIcon; font.pixelSize: 16; color: Theme.primary }
                        MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: ShellState.toggleMode() }
                    }

                    // Control Center trigger (always visible so user can never lock themselves out)
                    GlassPill {
                        flat: !barWindow.isPills
                        interactive: true
                        active: ShellState.controlCenterOpen
                        implicitWidth: 36
                        implicitHeight: barWindow.subH
                        cornerRadius: barWindow.subH / 2

                        Text { anchors.centerIn: parent; text: "󰘮"; font.family: Theme.fontIcon; font.pixelSize: 16; color: parent.active ? Theme.fgPrimaryContainer : Theme.fgSurface }
                        MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: ShellState.toggleControlCenter() }
                    }
                }
            }
        }
    }
}
