import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Wayland
import Quickshell.Hyprland
import Quickshell.Services.SystemTray
import "../services"

PanelWindow {
    id: barWindow

    // Kova Horizontal Bar — Pure Frosted (Kawase) & Solid Matte • Dynamic L/C/R Module Slots
    // Supports Sculpted (Crown), Attached, Floating, and Pills layouts on Top or Bottom edge.
    WlrLayershell.namespace: "quickshell-glass-bar"
    WlrLayershell.keyboardFocus: hasActiveDrawer ? WlrKeyboardFocus.OnDemand : WlrKeyboardFocus.None

    readonly property bool isPills:    ShellState.barStyle === "pills"
    readonly property bool isCrown:    ShellState.barStyle === "crown"
    readonly property bool isFloating: ShellState.barStyle === "floating"
    readonly property bool isAttached: ShellState.barStyle === "attached"
    readonly property bool isEdgeBar:  isAttached || isCrown
    readonly property bool isBottom:   ShellState.barPosition === "bottom"
    readonly property int  barH:       Math.max(34, Math.min(48, ShellState.barHeight || 42))
    readonly property int  wingH:      Math.max(32, barH - 4)
    readonly property int  crownH:     barH + 6
    readonly property int  topPad:     isEdgeBar ? 0 : 10
    readonly property int  sidePad:    isEdgeBar ? 0 : 14
    readonly property int  pillRad:    Theme.cornerProfile === "sharp" ? Theme.rSm : (Theme.cornerProfile === "pill" ? Math.round(barH / 2) : Theme.rLg)
    readonly property int  subH:       Math.max(24, (isCrown ? wingH : barH) - 10)
    readonly property int  subRad:     Theme.cornerProfile === "sharp" ? Theme.rXs : Math.round(subH / 2)

    readonly property bool isThisScreenActive: ShellState.resolvedActiveScreen === "" || (screen && ShellState.resolvedActiveScreen === screen.name)
    readonly property bool islandInCenter: ShellState.barCenterModules.indexOf("island") >= 0
    readonly property bool hideCenterForIsland: isPills && islandInCenter && ShellState.mediaPopupVisible && isThisScreenActive
    readonly property bool hideRightForControl: isPills && (ShellState.controlCenterVisible || ShellState.audioPopupVisible) && isThisScreenActive
    readonly property bool crownHasDip: isCrown
        && centerSlotRow.width > 24
        && !(islandInCenter && ShellState.mediaPopupVisible && isThisScreenActive && ShellState.popupStyle !== "floating")

    anchors {
        top: !isBottom
        bottom: isBottom
        left: true
        right: true
    }

    // Keep Wayland layer-surface margins permanently 0 so live switching between
    // Pills / Sculpted / Floating / Attached never hits stale layer-shell margin commits.
    margins {
        top: 0
        bottom: 0
        left: 0
        right: 0
    }

    readonly property int  frameR:          (isCrown && ShellState.screenFrame) ? 16 : 0
    readonly property int  baseBarH:        isCrown ? Math.max(crownH + 4, wingH + frameR + 2) : (barH + topPad)
    readonly property bool hasActiveDrawer: isThisScreenActive && (ShellState.controlCenterVisible || ShellState.mediaPopupVisible || ShellState.audioPopupVisible || ShellState.sysMonVisible)
    readonly property Item activeDrawerItem: ccDrawerLoader.item || mediaDrawerLoader.item || audioDrawerLoader.item || sysDrawerLoader.item

    // Fixed PanelWindow height covers both the bar and docked drawers so opening/closing
    // NEVER triggers a Wayland wl_egl_window_resize (0px bar jump, 240Hz silk, 100% click-through via mask).
    implicitHeight: Math.min(screen ? screen.height : 1080, baseBarH + 860)
    exclusiveZone: isCrown ? wingH : (barH + topPad)
    color: "transparent"

    mask: Region {
        item: barHitMask
        regions: [
            Region { item: drawerMaskProxy }
        ]
    }

    Item {
        id: barHitMask
        x: 0
        y: barWindow.isBottom ? (barWindow.height - height) : 0
        width: barWindow.width
        height: barWindow.isCrown ? barWindow.crownH : (barWindow.barH + barWindow.topPad)
    }

    Item {
        id: drawerMaskProxy
        readonly property Item tgt: barWindow.activeDrawerItem ? barWindow.activeDrawerItem.hitTarget : null
        x: tgt ? tgt.x : 0
        y: tgt ? tgt.y : 0
        width: tgt ? tgt.width : 0
        height: tgt ? tgt.height : 0
    }

    readonly property var hyprMon: {
        if (!screen || !Hyprland.monitors) return null;
        const ms = Hyprland.monitors.values;
        for (let i = 0; i < ms.length; i++) {
            if (ms[i] && ms[i].name === screen.name) return ms[i];
        }
        return null;
    }

    SystemClock {
        id: clock
        precision: ShellState.showClockSeconds ? SystemClock.Seconds : SystemClock.Minutes
    }

    // Live rim cutout in Sculpted mode whenever an attached popup fuses directly into the bar edge
    readonly property bool allowAttachedCutout: isCrown && isThisScreenActive && ShellState.popupStyle !== "floating"
    readonly property real activePopupCutStart: {
        if (!allowAttachedCutout) return 0;
        const w = width > 0 ? width : (screen ? screen.width : 1920);
        if (ShellState.controlCenterOpen) return Math.max(0, w - 440);
        if (ShellState.audioPopupOpen)    return Math.max(0, w - 478);
        if (ShellState.sysMonOpen)        return 0;
        if (ShellState.mediaPopupOpen)    return Math.max(0, Math.round(w * 0.5 - 256));
        return 0;
    }
    readonly property real activePopupCutEnd: {
        if (!allowAttachedCutout) return 0;
        const w = width > 0 ? width : (screen ? screen.width : 1920);
        if (ShellState.controlCenterOpen) return w;
        if (ShellState.audioPopupOpen)    return w;
        if (ShellState.sysMonOpen)        return Math.min(w, 464);
        if (ShellState.mediaPopupOpen)    return Math.min(w, Math.round(w * 0.5 + 256));
        return 0;
    }

    function moduleComponent(modId) {
        switch (String(modId || "")) {
            case "launcher":   return modLauncherComp;
            case "workspaces": return modWorkspacesComp;
            case "stats":      return modStatsComp;
            case "island":     return modIslandComp;
            case "focus":      return modFocusComp;
            case "rec":        return modRecComp;
            case "game":       return modGameComp;
            case "updates":    return modUpdatesComp;
            case "tray":       return modTrayComp;
            case "controls":   return modControlsComp;
            default:           return null;
        }
    }

    // Fixed-height Bar Strip (invariant geometry even when PanelWindow expands for a unified drawer)
    Item {
        id: barStrip
        x: 0
        y: barWindow.isBottom ? (barWindow.height - height) : 0
        width: barWindow.width
        height: barWindow.baseBarH

        // 1. Monolithic Sculpted Edge Bar (zero-shader 2D Canvas over native Kawase blur or Solid)
        CrownBarSurface {
            anchors.fill: parent
            visible: barWindow.isCrown
            wingHeight: barWindow.wingH
            crownHeight: barWindow.crownH
            crownHalfWidth: Math.max(60, (centerSlotRow.width * 0.5) + 10)
            flareWidth: 28
            frameRadius: barWindow.frameR
            hasCrown: barWindow.crownHasDip
            cutoutStart: barWindow.activePopupCutStart
            cutoutEnd: barWindow.activePopupCutEnd
            flipY: barWindow.isBottom
        }

        // 2. Unified Bar Surface (Floating or Attached styles — borderless for seamless drawer fusion)
        GlassPill {
            x: barWindow.sidePad
            y: barWindow.isBottom ? 0 : barWindow.topPad
            width: parent.width - 2 * barWindow.sidePad
            height: barWindow.barH
            visible: !barWindow.isPills && !barWindow.isCrown
            cornerRadius: barWindow.isAttached ? 0 : barWindow.pillRad
            borderless: barWindow.isAttached
        }

        // 3. Dynamic 3-Slot Layout Container (Left / Center / Right)
        Item {
            x: barWindow.sidePad + (barWindow.isPills ? 0 : (barWindow.isCrown ? 12 : 8))
            y: barWindow.isBottom ? 0 : barWindow.topPad
            width: parent.width - 2 * (barWindow.sidePad + (barWindow.isPills ? 0 : (barWindow.isCrown ? 12 : 8)))
            height: barWindow.isCrown ? parent.height : barWindow.barH

        // ---- LEFT SLOT ----
        RowLayout {
            id: leftSlotRow
            anchors.left: parent.left
            y: barWindow.isCrown ? (barWindow.isBottom ? (parent.height - barWindow.wingH) : 0) : 0
            height: barWindow.isCrown ? barWindow.wingH : parent.height
            spacing: barWindow.isPills ? 8 : 6

            Repeater {
                model: ShellState.barLeftModules
                Loader {
                    required property string modelData
                    readonly property string slotName: "left"
                    sourceComponent: barWindow.moduleComponent(modelData)
                    active: sourceComponent !== null
                    visible: item !== null && item.shown
                    Layout.fillHeight: true
                    Layout.preferredWidth: (item && item.shown) ? item.implicitWidth : 0
                }
            }
        }

        // ---- CENTER SLOT ----
        RowLayout {
            id: centerSlotRow
            anchors.horizontalCenter: parent.horizontalCenter
            height: barWindow.isCrown ? (barWindow.crownHasDip ? barWindow.crownH : barWindow.wingH) : parent.height
            Behavior on height { NumberAnimation { duration: ShellState.animMs(170); easing.type: Easing.OutExpo } }
            y: barWindow.isCrown ? (barWindow.isBottom ? (parent.height - height) : 0) : 0
            spacing: barWindow.isPills ? 8 : 6
            visible: !barWindow.hideCenterForIsland

            onWidthChanged: {
                if (width > 60 && barWindow.isThisScreenActive) {
                    ShellState.centerPillWidth = width;
                }
            }

            Repeater {
                model: ShellState.barCenterModules
                Loader {
                    required property string modelData
                    readonly property string slotName: "center"
                    sourceComponent: barWindow.moduleComponent(modelData)
                    active: sourceComponent !== null
                    visible: item !== null && item.shown
                    Layout.fillHeight: true
                    Layout.preferredWidth: (item && item.shown) ? item.implicitWidth : 0
                }
            }
        }

        // ---- RIGHT SLOT ----
        RowLayout {
            id: rightSlotRow
            anchors.right: parent.right
            y: barWindow.isCrown ? (barWindow.isBottom ? (parent.height - barWindow.wingH) : 0) : 0
            height: barWindow.isCrown ? barWindow.wingH : parent.height
            spacing: barWindow.isPills ? 8 : 6
            visible: !barWindow.hideRightForControl

            Repeater {
                model: ShellState.barRightModules
                Loader {
                    required property string modelData
                    readonly property string slotName: "right"
                    sourceComponent: barWindow.moduleComponent(modelData)
                    active: sourceComponent !== null
                    visible: item !== null && item.shown
                    Layout.fillHeight: true
                    Layout.preferredWidth: (item && item.shown) ? item.implicitWidth : 0
                }
                }
            }
        }
    }

    // =========================================================================
    // UNIFIED SINGLE-SURFACE DRAWERS (One Wayland surface + one live Kawase blur pass = 0.0px seam!)
    // =========================================================================
    Loader {
        id: ccDrawerLoader
        anchors.fill: parent
        z: 5
        active: barWindow.isThisScreenActive && ShellState.controlCenterVisible
        sourceComponent: ControlCenter { screen: barWindow.screen }
    }
    Loader {
        id: mediaDrawerLoader
        anchors.fill: parent
        z: 5
        active: barWindow.isThisScreenActive && ShellState.mediaPopupVisible
        sourceComponent: MediaPopup { screen: barWindow.screen }
    }
    Loader {
        id: audioDrawerLoader
        anchors.fill: parent
        z: 5
        active: barWindow.isThisScreenActive && ShellState.audioPopupVisible
        sourceComponent: AudioPopup { screen: barWindow.screen }
    }
    Loader {
        id: sysDrawerLoader
        anchors.fill: parent
        z: 5
        active: barWindow.isThisScreenActive && ShellState.sysMonVisible
        sourceComponent: SystemMonitorPopup { screen: barWindow.screen }
    }

    // =========================================================================
    // REUSABLE BAR MODULE COMPONENTS (move freely across Left / Center / Right)
    // =========================================================================

    // 1. Launcher / Distro Logo (LMB = App Launcher, RMB = About, 3x = EN <-> PL)
    Component {
        id: modLauncherComp
        GlassPill {
            readonly property bool shown: ShellState.barShowLauncher
            flat: !barWindow.isPills
            implicitWidth: barWindow.isCrown ? barWindow.wingH : barWindow.barH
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
                scale: logoMouse.pressed ? 0.86 : (logoMouse.containsMouse ? 1.10 : 1.0)
                Behavior on scale { NumberAnimation { duration: ShellState.animMs(135); easing.type: Easing.OutCubic } }
            }

            MouseArea {
                id: logoMouse
                anchors.fill: parent
                hoverEnabled: true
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
    }

    // 2. Kinetic Workspaces
    Component {
        id: modWorkspacesComp
        GlassPill {
            readonly property bool shown: ShellState.barShowWorkspaces
            flat: !barWindow.isPills
            implicitWidth: wsInner.implicitWidth + (barWindow.isPills ? 18 : 10)
            cornerRadius: barWindow.pillRad

            LiquidWorkspaces {
                id: wsInner
                anchors.centerIn: parent
            }
        }
    }

    // 3. System Stats (CPU · RAM · Temp with Kova micro-meter bars)
    Component {
        id: modStatsComp
        GlassPill {
            readonly property bool shown: ShellState.showBarStats
            flat: !barWindow.isPills
            implicitWidth: statsRow.implicitWidth + (barWindow.isPills ? 20 : 12)
            cornerRadius: barWindow.pillRad
            interactive: true
            active: ShellState.sysMonOpen

            RowLayout {
                id: statsRow
                anchors.centerIn: parent
                spacing: 10

                ColumnLayout {
                    spacing: 2
                    RowLayout {
                        spacing: 4
                        Text { text: "CPU"; font.family: Theme.fontMono; font.pixelSize: 9; font.bold: true; color: Theme.fgSurfaceVariant }
                        Text { text: SystemStatsService.cpuPercent + "%"; font.family: Theme.fontMono; font.pixelSize: 10; font.bold: true; color: SystemStatsService.cpuPercent >= 85 ? Theme.errorColor : Theme.fgSurface }
                    }
                    Rectangle {
                        Layout.fillWidth: true; implicitWidth: 42; height: 3; radius: 2; color: Theme.tonalHigh
                        Rectangle {
                            anchors.left: parent.left; anchors.top: parent.top; anchors.bottom: parent.bottom
                            width: Math.max(3, parent.width * Math.min(1.0, SystemStatsService.cpuPercent / 100.0))
                            radius: 2; color: SystemStatsService.cpuPercent >= 85 ? Theme.errorColor : Theme.primary
                            Behavior on width { NumberAnimation { duration: ShellState.animMs(160) } }
                        }
                    }
                }

                ColumnLayout {
                    spacing: 2
                    RowLayout {
                        spacing: 4
                        Text { text: "RAM"; font.family: Theme.fontMono; font.pixelSize: 9; font.bold: true; color: Theme.fgSurfaceVariant }
                        Text { text: SystemStatsService.ramPercent + "%"; font.family: Theme.fontMono; font.pixelSize: 10; font.bold: true; color: SystemStatsService.ramPercent >= 85 ? Theme.errorColor : Theme.fgSurface }
                    }
                    Rectangle {
                        Layout.fillWidth: true; implicitWidth: 42; height: 3; radius: 2; color: Theme.tonalHigh
                        Rectangle {
                            anchors.left: parent.left; anchors.top: parent.top; anchors.bottom: parent.bottom
                            width: Math.max(3, parent.width * Math.min(1.0, SystemStatsService.ramPercent / 100.0))
                            radius: 2; color: SystemStatsService.ramPercent >= 85 ? Theme.errorColor : Theme.tertiary
                            Behavior on width { NumberAnimation { duration: ShellState.animMs(160) } }
                        }
                    }
                }

                Text {
                    visible: SystemStatsService.cpuTemp > 0
                    text: SystemStatsService.cpuTemp + "°"
                    font.family: Theme.fontMono
                    font.pixelSize: 10
                    font.bold: true
                    color: SystemStatsService.cpuTemp >= 80 ? Theme.errorColor : Theme.secondary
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

    // 4. Dynamic Island (Rolling Clock, Date, Active Window, MPRIS Art + Cava + Karaoke Lyrics)
    Component {
        id: modIslandComp
        GlassPill {
            id: islandPill
            readonly property bool shown: ShellState.barShowCenter
            flat: !barWindow.isPills
            cornerRadius: barWindow.pillRad
            interactive: true
            implicitWidth: Math.min(
                centerRow.implicitWidth + (barWindow.isPills ? 24 : 18),
                MediaService.hasPlayer ? 620 : 420
            )
            Behavior on implicitWidth { NumberAnimation { duration: ShellState.animMs(185); easing.type: Easing.OutExpo } }

            MouseArea {
                anchors.fill: parent
                cursorShape: Qt.PointingHandCursor
                onClicked: ShellState.toggleMediaPopup()
            }

            RowLayout {
                id: centerRow
                anchors.centerIn: parent
                spacing: 9

                RollingClock {
                    text: Qt.formatDateTime(clock.date,
                        ShellState.use12hClock
                            ? (ShellState.showClockSeconds ? "hh:mm:ss AP" : "hh:mm AP")
                            : (ShellState.showClockSeconds ? "HH:mm:ss" : "HH:mm"))
                    fontFamily: Theme.fontMono
                    pixelSize: 13
                    fontWeight: Font.Bold
                    textColor: Theme.primary
                }

                Rectangle {
                    visible: !MediaService.hasPlayer
                    implicitWidth: dateBadgeTxt.implicitWidth + 12
                    implicitHeight: 20
                    radius: Theme.rXs
                    color: Theme.tonalMid
                    Text {
                        id: dateBadgeTxt
                        anchors.centerIn: parent
                        text: Qt.formatDateTime(clock.date, "ddd dd").toUpperCase()
                        font.family: Theme.fontMono
                        font.pixelSize: 9
                        font.bold: true
                        font.letterSpacing: 0.6
                        color: Theme.fgSurfaceVariant
                    }
                }

                Text {
                    id: windowTitle
                    visible: !MediaService.hasPlayer && text.length > 0
                    Layout.maximumWidth: 185
                    text: barWindow.hyprMon?.activeWorkspace?.lastIpcObject?.lastwindowtitle
                        ?? Hyprland.focusedMonitor?.activeWorkspace?.lastIpcObject?.lastwindowtitle
                        ?? ""
                    font.family: Theme.fontUi
                    font.pixelSize: 12
                    font.weight: Font.Medium
                    color: Theme.fgSurface
                    opacity: 0.88
                    elide: Text.ElideRight
                }

                // Active Media Strip
                Rectangle {
                    visible: MediaService.hasPlayer
                    width: 1; height: 14
                    color: Theme.hairline
                }

                Item {
                    visible: MediaService.hasPlayer
                    implicitWidth: 24; implicitHeight: 24

                    Rectangle {
                        anchors.fill: parent
                        radius: Theme.rXs
                        color: Theme.primaryContainer
                    }

                    RoundedImage {
                        id: miniArt
                        anchors.fill: parent
                        radius: Theme.rXs
                        source: MediaService.artUrl
                    }

                    Text {
                        anchors.centerIn: parent
                        text: "󰝚"
                        font.family: Theme.fontIcon
                        font.pixelSize: 12
                        color: Theme.fgPrimaryContainer
                        visible: miniArt.status !== Image.Ready
                    }
                }

                Row {
                    visible: MediaService.hasPlayer && MediaService.isPlaying
                    spacing: 2
                    height: 15

                    Repeater {
                        model: 6
                        Item {
                            required property int index
                            width: 3; height: 15
                            Rectangle {
                                anchors.verticalCenter: parent.verticalCenter
                                anchors.left: parent.left
                                anchors.right: parent.right
                                readonly property real val: MediaService.bars[parent.index * 2 + 2] ?? 0
                                height: Math.max(4, (val / 100.0) * 15)
                                radius: 2
                                color: parent.index % 2 === 0 ? Theme.primary : Theme.tertiary
                            }
                        }
                    }
                }

                Item {
                    readonly property bool showingLyric: MediaService.hasPlayer && ShellState.showBarLyrics && MediaService.isPlaying && MediaService.currentLyricLine.length > 0
                    visible: showingLyric
                    implicitWidth: 255
                    implicitHeight: barKaraoke.implicitHeight
                    clip: true

                    KaraokeLine {
                        id: barKaraoke
                        anchors.centerIn: parent
                        singleLine: true
                        maxWidth: 255
                        pixelSize: 12
                        text: MediaService.currentLyricLine
                        progress: MediaService.currentLineProgress
                        activeColor: Theme.primary
                        dimColor: Theme.fgSurface
                    }
                }

                Text {
                    visible: MediaService.hasPlayer && !(ShellState.showBarLyrics && MediaService.isPlaying && MediaService.currentLyricLine.length > 0)
                    Layout.maximumWidth: 200
                    text: MediaService.artist.length > 0
                        ? (MediaService.title + " — " + MediaService.artist)
                        : MediaService.title
                    font.family: Theme.fontUi
                    font.pixelSize: 12
                    font.weight: Font.Medium
                    color: Theme.fgSurface
                    elide: Text.ElideRight
                }

                RowLayout {
                    visible: MediaService.hasPlayer
                    spacing: 2

                    Rectangle {
                        implicitWidth: 22; implicitHeight: 22; radius: 11
                        color: prevMouse.containsMouse ? Theme.tonalHover : "transparent"
                        Text { anchors.centerIn: parent; text: "󰒮"; font.family: Theme.fontIcon; font.pixelSize: 12; color: Theme.fgSurfaceVariant }
                        MouseArea { id: prevMouse; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: MediaService.previous() }
                    }

                    Rectangle {
                        implicitWidth: 24; implicitHeight: 24; radius: 12
                        color: MediaService.isPlaying ? Theme.primaryContainer : (playMouse.containsMouse ? Theme.tonalHover : "transparent")
                        Text { anchors.centerIn: parent; text: MediaService.isPlaying ? "󰏤" : "󰐊"; font.family: Theme.fontIcon; font.pixelSize: 13; color: MediaService.isPlaying ? Theme.fgPrimaryContainer : Theme.primary }
                        MouseArea { id: playMouse; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: MediaService.playPause() }
                    }

                    Rectangle {
                        implicitWidth: 22; implicitHeight: 22; radius: 11
                        color: nextMouse.containsMouse ? Theme.tonalHover : "transparent"
                        Text { anchors.centerIn: parent; text: "󰒭"; font.family: Theme.fontIcon; font.pixelSize: 12; color: Theme.fgSurfaceVariant }
                        MouseArea { id: nextMouse; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: MediaService.next() }
                    }
                }
            }
        }
    }

    // 5. Pomodoro / Focus Timer Pill
    Component {
        id: modFocusComp
        GlassPill {
            readonly property bool shown: FocusService.activeOnBar
            flat: !barWindow.isPills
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
    }

    // 6. Active Screen Recording Pill
    Component {
        id: modRecComp
        GlassPill {
            readonly property bool shown: RecorderService.isRecording
            flat: !barWindow.isPills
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
                    width: 8; height: 8; radius: 4
                    color: Theme.errorColor
                    SequentialAnimation on opacity {
                        loops: Animation.Infinite
                        running: RecorderService.isRecording
                        NumberAnimation { from: 1.0; to: 0.25; duration: 550; easing.type: Easing.InOutSine }
                        NumberAnimation { from: 0.25; to: 1.0; duration: 550; easing.type: Easing.InOutSine }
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
    }

    // 7. Active Game Mode Indicator Pill
    Component {
        id: modGameComp
        GlassPill {
            readonly property bool shown: ShellState.gameMode
            flat: !barWindow.isPills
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
    }

    // 8. Multi-Distro System Updates Pill
    Component {
        id: modUpdatesComp
        GlassPill {
            readonly property bool shown: UpdateService.visibleOnBar
            flat: !barWindow.isPills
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
    }

    // 9. System Tray
    Component {
        id: modTrayComp
        GlassPill {
            readonly property bool shown: ShellState.barShowTray && SystemTray.items.values.length > 0
            flat: !barWindow.isPills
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
    }

    // 10. System Controls Capsule (Battery, Net/BT, Volume, Notifications, Wallpaper, Theme, CC)
    Component {
        id: modControlsComp
        GlassPill {
            id: rightPill
            readonly property bool shown: true
            flat: !barWindow.isPills
            implicitWidth: rightRow.implicitWidth + (barWindow.isPills ? 16 : 6)
            cornerRadius: barWindow.pillRad

            property Item hoveredModule: null

            onWidthChanged: {
                if (width > 60 && barWindow.isThisScreenActive) {
                    ShellState.rightPillWidth = width;
                }
            }

            // Snappy gliding tonal hover bead flowing smoothly across control icons
            Rectangle {
                id: rightHoverBead
                readonly property bool shown: rightPill.hoveredModule !== null && rightPill.hoveredModule.visible
                x: shown ? (rightRow.x + rightPill.hoveredModule.x) : x
                y: Math.round((parent.height - barWindow.subH) * 0.5)
                width: shown ? rightPill.hoveredModule.width : 32
                height: barWindow.subH
                radius: barWindow.subRad
                opacity: shown ? 1.0 : 0.0
                color: Theme.tonalHover

                Behavior on x { NumberAnimation { duration: ShellState.animMs(155); easing.type: Easing.OutExpo } }
                Behavior on width { NumberAnimation { duration: ShellState.animMs(145); easing.type: Easing.OutExpo } }
                Behavior on opacity { NumberAnimation { duration: ShellState.animMs(115); easing.type: Easing.OutCubic } }
            }

            RowLayout {
                id: rightRow
                anchors.centerIn: parent
                spacing: 4

                // Laptop Battery
                Item {
                    id: batMod
                    visible: PowerService.showBatteryOnBar
                    implicitWidth: batRow.implicitWidth + 14
                    implicitHeight: barWindow.subH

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

                    MouseArea {
                        anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor
                        onEntered: rightPill.hoveredModule = batMod
                        onExited: if (rightPill.hoveredModule === batMod) rightPill.hoveredModule = null
                        onClicked: ShellState.toggleControlCenter()
                    }
                }

                // Wi-Fi + Bluetooth
                Item {
                    id: netMod
                    visible: ShellState.barShowNetBt
                    implicitWidth: netRow.implicitWidth + 14
                    implicitHeight: barWindow.subH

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
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onEntered: rightPill.hoveredModule = netMod
                        onExited: if (rightPill.hoveredModule === netMod) rightPill.hoveredModule = null
                        onClicked: ShellState.toggleSettings(7)
                    }
                }

                // Volume (LMB = EQ & Audio popup, RMB = mute, scroll = volume)
                Rectangle {
                    id: volMod
                    visible: ShellState.barShowVolume
                    implicitWidth: volRow.implicitWidth + 14
                    implicitHeight: barWindow.subH
                    radius: barWindow.subRad
                    color: (ShellState.audioPopupOpen || ShellState.eqEnabled) ? Theme.primaryContainer : "transparent"
                    Behavior on color { ColorAnimation { duration: ShellState.animMs(120) } }

                    RowLayout {
                        id: volRow
                        anchors.centerIn: parent
                        spacing: 5
                        Text {
                            id: volIconTxt
                            text: AudioService.volumeIcon
                            font.family: Theme.fontIcon; font.pixelSize: 15
                            color: AudioService.muted ? Theme.errorColor : ((ShellState.audioPopupOpen || ShellState.eqEnabled) ? Theme.fgPrimaryContainer : Theme.primary)
                            SequentialAnimation {
                                id: volPulseAnim
                                NumberAnimation { target: volIconTxt; property: "scale"; to: 1.20; duration: ShellState.animMs(80); easing.type: Easing.OutQuad }
                                NumberAnimation { target: volIconTxt; property: "scale"; to: 1.0; duration: ShellState.animMs(135); easing.type: Easing.OutCubic }
                            }
                        }
                        Text {
                            text: AudioService.muted ? "MUTE" : (Math.round(AudioService.volume * 100) + "%")
                            font.family: Theme.fontMono; font.pixelSize: 11; font.bold: true
                            color: AudioService.muted ? Theme.errorColor : ((ShellState.audioPopupOpen || ShellState.eqEnabled) ? Theme.fgPrimaryContainer : Theme.fgSurface)
                        }
                    }

                    MouseArea {
                        anchors.fill: parent
                        hoverEnabled: true
                        acceptedButtons: Qt.LeftButton | Qt.RightButton | Qt.MiddleButton
                        cursorShape: Qt.PointingHandCursor
                        onEntered: rightPill.hoveredModule = volMod
                        onExited: if (rightPill.hoveredModule === volMod) rightPill.hoveredModule = null
                        onClicked: mouse => {
                            volPulseAnim.restart();
                            if (mouse.button === Qt.LeftButton) ShellState.toggleAudioPopup();
                            else AudioService.toggleMute();
                        }
                        onWheel: wheel => {
                            volPulseAnim.restart();
                            AudioService.stepVolume(wheel.angleDelta.y > 0 ? 0.05 : -0.05);
                        }
                    }
                }

                // Notifications bell (pendulum ring on new alert or hover)
                Rectangle {
                    id: notifMod
                    visible: ShellState.barShowNotif
                    implicitWidth: notifRow.implicitWidth + 14
                    implicitHeight: barWindow.subH
                    radius: barWindow.subRad
                    color: (NotificationService.unreadCount > 0 && !NotificationService.dnd) ? Theme.primaryContainer : "transparent"
                    Behavior on color { ColorAnimation { duration: ShellState.animMs(120) } }

                    Connections {
                        target: NotificationService
                        function onUnreadCountChanged() {
                            if (NotificationService.unreadCount > 0 && !NotificationService.dnd) bellRingAnim.restart();
                        }
                    }

                    RowLayout {
                        id: notifRow
                        anchors.centerIn: parent
                        spacing: 4
                        Text {
                            id: bellTxt
                            text: NotificationService.dnd ? "󰂛" : (NotificationService.unreadCount > 0 ? "󰂞" : "󰂚")
                            font.family: Theme.fontIcon; font.pixelSize: 15
                            color: NotificationService.dnd ? Theme.outline : (NotificationService.unreadCount > 0 ? Theme.fgPrimaryContainer : Theme.fgSurface)
                            transformOrigin: Item.Top
                            SequentialAnimation {
                                id: bellRingAnim
                                NumberAnimation { target: bellTxt; property: "rotation"; to: 16; duration: ShellState.animMs(70); easing.type: Easing.OutQuad }
                                NumberAnimation { target: bellTxt; property: "rotation"; to: -13; duration: ShellState.animMs(85); easing.type: Easing.InOutQuad }
                                NumberAnimation { target: bellTxt; property: "rotation"; to: 7; duration: ShellState.animMs(75); easing.type: Easing.InOutQuad }
                                NumberAnimation { target: bellTxt; property: "rotation"; to: 0; duration: ShellState.animMs(65); easing.type: Easing.OutQuad }
                            }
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
                        hoverEnabled: true
                        acceptedButtons: Qt.LeftButton | Qt.RightButton
                        cursorShape: Qt.PointingHandCursor
                        onEntered: {
                            rightPill.hoveredModule = notifMod;
                            if (!NotificationService.dnd) bellRingAnim.restart();
                        }
                        onExited: if (rightPill.hoveredModule === notifMod) rightPill.hoveredModule = null
                        onClicked: mouse => {
                            if (mouse.button === Qt.RightButton) NotificationService.toggleDnd();
                            else ShellState.toggleNotifications();
                        }
                    }
                }

                // Wallpaper shortcut
                Rectangle {
                    id: wallMod
                    visible: ShellState.barShowWallBtn
                    implicitWidth: 30
                    implicitHeight: barWindow.subH
                    radius: barWindow.subRad
                    color: ShellState.wallpaperPickerOpen ? Theme.primaryContainer : "transparent"

                    Text {
                        anchors.centerIn: parent; text: "󰸉"; font.family: Theme.fontIcon; font.pixelSize: 15
                        color: ShellState.wallpaperPickerOpen ? Theme.fgPrimaryContainer : Theme.fgSurface
                        scale: wallM.pressed ? 0.86 : (wallM.containsMouse ? 1.10 : 1.0)
                        Behavior on scale { NumberAnimation { duration: ShellState.animMs(125); easing.type: Easing.OutCubic } }
                    }
                    MouseArea {
                        id: wallM; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor
                        onEntered: rightPill.hoveredModule = wallMod
                        onExited: if (rightPill.hoveredModule === wallMod) rightPill.hoveredModule = null
                        onClicked: ShellState.toggleWallpaperPicker()
                    }
                }

                // Dark / Light toggle
                Item {
                    id: themeMod
                    visible: ShellState.barShowThemeBtn
                    implicitWidth: 30
                    implicitHeight: barWindow.subH

                    Text {
                        anchors.centerIn: parent
                        text: Theme.isDark ? "󰖔" : "󰖙"
                        font.family: Theme.fontIcon; font.pixelSize: 15; color: Theme.primary
                        rotation: (Theme.isDark ? 0 : 180) + (themeM.containsMouse ? 18 : 0)
                        scale: themeM.pressed ? 0.86 : (themeM.containsMouse ? 1.10 : 1.0)
                        Behavior on rotation { NumberAnimation { duration: ShellState.animMs(260); easing.type: Easing.OutExpo } }
                        Behavior on scale { NumberAnimation { duration: ShellState.animMs(125); easing.type: Easing.OutCubic } }
                    }
                    MouseArea {
                        id: themeM; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor
                        onEntered: rightPill.hoveredModule = themeMod
                        onExited: if (rightPill.hoveredModule === themeMod) rightPill.hoveredModule = null
                        onClicked: ShellState.toggleMode()
                    }
                }

                // Control Center trigger (always visible)
                Rectangle {
                    id: ccMod
                    implicitWidth: 34
                    implicitHeight: barWindow.subH
                    radius: barWindow.subRad
                    color: ShellState.controlCenterOpen ? Theme.primary : "transparent"
                    Behavior on color { ColorAnimation { duration: ShellState.animMs(120) } }

                    Text {
                        anchors.centerIn: parent; text: "󰘮"; font.family: Theme.fontIcon; font.pixelSize: 15
                        color: ShellState.controlCenterOpen ? Theme.fgPrimary : Theme.fgSurface
                        scale: ccM.pressed ? 0.86 : (ccM.containsMouse ? 1.10 : 1.0)
                        Behavior on scale { NumberAnimation { duration: ShellState.animMs(125); easing.type: Easing.OutCubic } }
                    }
                    MouseArea {
                        id: ccM; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor
                        onEntered: rightPill.hoveredModule = ccMod
                        onExited: if (rightPill.hoveredModule === ccMod) rightPill.hoveredModule = null
                        onClicked: ShellState.toggleControlCenter()
                    }
                }
            }
        }
    }
}
