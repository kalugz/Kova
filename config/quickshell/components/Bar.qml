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
    WlrLayershell.keyboardFocus: WlrKeyboardFocus.None

    readonly property bool isPills:    ShellState.barStyle === "pills"
    readonly property bool isCrown:    ShellState.barStyle === "crown"
    readonly property bool isFloating: ShellState.barStyle === "floating"
    readonly property bool isAttached: ShellState.barStyle === "attached"
    readonly property bool isIsland:   ShellState.barStyle === "island"
    readonly property bool isEdgeBar:  isAttached || isCrown || isIsland
    readonly property bool isBottom:   ShellState.barPosition === "bottom"
    readonly property int  barH:       Math.max(34, Math.min(48, ShellState.barHeight || 42))
    readonly property int  islandH:    Math.max(32, Math.min(40, barH - 4))
    readonly property int  wingH:      Math.max(32, barH - 4)
    readonly property int  crownH:     barH + 4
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
    readonly property int  baseBarH:        isIsland ? islandH : (isCrown ? Math.max(crownH + 4, wingH + frameR + 2) : (barH + topPad))
    readonly property bool hasActiveDrawer: isThisScreenActive && (ShellState.controlCenterVisible || ShellState.mediaPopupVisible || ShellState.audioPopupVisible || ShellState.sysMonVisible)

    // Keep the bar layer strictly slim (baseBarH ~= 38..56px) so Hyprland Kawase blur never
    // blurs an empty 1920x916 box across the screen! Drawers & peek mount in a lazy PanelWindow.
    implicitHeight: baseBarH
    exclusiveZone: isIsland ? islandH : (isCrown ? crownH : (barH + topPad))
    color: "transparent"

    mask: Region {
        item: barHitMask
    }

    Item {
        id: barHitMask
        readonly property real islandW: islandNotchLoader.item ? islandNotchLoader.item.width : barWindow.width
        x: barWindow.isIsland ? Math.round((barWindow.width - islandW) * 0.5) : 0
        y: barWindow.isBottom ? (barWindow.height - height) : 0
        width: barWindow.isIsland ? islandW : barWindow.width
        height: barWindow.isIsland ? barWindow.islandH : (barWindow.isCrown ? barWindow.crownH : (barWindow.barH + barWindow.topPad))
    }

    // Workspace Hover Window Peek state & click-through mask proxy
    property int pendingPeekWsId: -1
    property int peekWsId: -1
    property real peekAnchorX: width * 0.5
    property bool peekCardHovered: false
    readonly property var peekWindows: peekWsId > 0 ? windowsForWorkspace(peekWsId) : []
    readonly property bool wsPeekShown: peekWsId > 0 && peekWindows.length > 0 && !hasActiveDrawer
    onHasActiveDrawerChanged: if (hasActiveDrawer) { pendingPeekWsId = -1; peekWsId = -1; peekCardHovered = false; }

    function windowsForWorkspace(wsId) {
        if (!Hyprland.toplevels || wsId <= 0) return [];
        const list = Hyprland.toplevels.values;
        const out = [];
        for (let i = 0; i < list.length; i++) {
            const t = list[i];
            if (!t) continue;
            const ipc = t.lastIpcObject || {};
            if (ipc.hidden) continue;
            const wid = t.workspace ? t.workspace.id : (ipc.workspace ? ipc.workspace.id : -999);
            if (wid === wsId) {
                out.push({
                    addr: ipc.address || "",
                    cls: ipc.class || "Window",
                    title: t.title || ipc.title || ipc.class || "Window",
                    floating: !!ipc.floating
                });
            }
        }
        return out.slice(0, 6);
    }

    function requestWorkspacePeek(wsId, centerX) {
        if (hasActiveDrawer) return;
        peekHideTimer.stop();
        pendingPeekWsId = wsId;
        peekAnchorX = centerX;
        if (peekWsId > 0) {
            peekWsId = wsId;
        } else {
            peekShowTimer.restart();
        }
    }

    function cancelWorkspacePeek() {
        peekShowTimer.stop();
        peekHideTimer.restart();
    }

    Timer {
        id: peekShowTimer
        interval: 165
        repeat: false
        onTriggered: {
            if (!barWindow.hasActiveDrawer && barWindow.pendingPeekWsId > 0) {
                barWindow.peekWsId = barWindow.pendingPeekWsId;
            }
        }
    }

    Timer {
        id: peekHideTimer
        interval: 180
        repeat: false
        onTriggered: {
            if (!barWindow.peekCardHovered) {
                barWindow.peekWsId = -1;
                barWindow.pendingPeekWsId = -1;
            }
        }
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
        if (ShellState.controlCenterOpen && !ShellState.useSideControlCenter) return Math.max(0, w - 440);
        if (ShellState.audioPopupOpen)    return Math.max(0, w - 478);
        if (ShellState.sysMonOpen)        return 0;
        if (ShellState.mediaPopupOpen) {
            const cw = (barDrawerWinLoader.item && barDrawerWinLoader.item.mediaCardWidth > 0) ? barDrawerWinLoader.item.mediaCardWidth : 476;
            const halfW = Math.round(cw * 0.5 + 18);
            return Math.max(0, Math.round(w * 0.5 - halfW));
        }
        return 0;
    }
    readonly property real activePopupCutEnd: {
        if (!allowAttachedCutout) return 0;
        const w = width > 0 ? width : (screen ? screen.width : 1920);
        if (ShellState.controlCenterOpen && !ShellState.useSideControlCenter) return w;
        if (ShellState.audioPopupOpen)    return w;
        if (ShellState.sysMonOpen)        return Math.min(w, 464);
        if (ShellState.mediaPopupOpen) {
            const cw = (barDrawerWinLoader.item && barDrawerWinLoader.item.mediaCardWidth > 0) ? barDrawerWinLoader.item.mediaCardWidth : 476;
            const halfW = Math.round(cw * 0.5 + 18);
            return Math.min(w, Math.round(w * 0.5 + halfW));
        }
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
        opacity: ShellState.lockTransitioning ? 0.0 : 1.0
        transform: Translate {
            y: ShellState.lockTransitioning ? (barWindow.isBottom ? 12 : -12) : 0
            Behavior on y { NumberAnimation { duration: ShellState.animMs(135); easing.type: Easing.OutCubic } }
        }
        Behavior on opacity { NumberAnimation { duration: ShellState.animMs(135); easing.type: Easing.OutCubic } }

        // 1. Monolithic Sculpted Edge Bar (lazy-loaded 2D Canvas: 0 KB when non-Crown!)
        Loader {
            anchors.fill: parent
            active: barWindow.isCrown
            sourceComponent: CrownBarSurface {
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
        }

        // 2. Unified Bar Surface (Floating or Attached styles — borderless for seamless drawer fusion)
        GlassPill {
            x: barWindow.sidePad
            y: barWindow.isBottom ? 0 : barWindow.topPad
            width: parent.width - 2 * barWindow.sidePad
            height: barWindow.barH
            visible: !barWindow.isPills && !barWindow.isCrown && !barWindow.isIsland
            cornerRadius: barWindow.isAttached ? 0 : barWindow.pillRad
            borderless: barWindow.isAttached
        }

        // 2b. Compact Centered Sculpted Island / Notch Bar (strictly lazy-loaded when barStyle === "island")
        Loader {
            id: islandNotchLoader
            active: barWindow.isIsland
            visible: active && !(ShellState.mediaPopupVisible && barWindow.isThisScreenActive)
            anchors.horizontalCenter: parent.horizontalCenter
            y: barWindow.isBottom ? (parent.height - height) : 0
            height: barWindow.islandH
            sourceComponent: Item {
                id: islandNotch
                width: Math.min(Math.max(272, barStrip.width - 24), islandRow.implicitWidth + 56)
                height: barWindow.islandH

            onWidthChanged: {
                if (barWindow.isIsland && width > 80 && barWindow.isThisScreenActive) {
                    ShellState.centerPillWidth = Math.max(140, width - 36);
                }
            }

            Behavior on width { NumberAnimation { duration: ShellState.animMs(190); easing.type: ShellState.animEase } }

            readonly property int activeWsId: barWindow.hyprMon?.activeWorkspace?.id ?? (Hyprland.focusedMonitor?.activeWorkspace?.id ?? 1)
            readonly property int wsCount: Math.max(4, Math.min(8, Math.max(ShellState.barWorkspaceCount || 4, activeWsId)))

            function isWsOccupied(wsId) {
                const list = Hyprland.workspaces ? Hyprland.workspaces.values : [];
                for (let i = 0; i < list.length; i++) {
                    if (list[i].id === wsId) return true;
                }
                return false;
            }

            // Sculpted C1 concave edge-fusing notch (identical silhouette to Dynamic Island / MediaPopup)
            CrownSurface {
                anchors.fill: parent
                attachEdge: barWindow.isBottom ? "bottom" : "top"
                attachStart: false
                attachEnd: false
                wingRadius: 15
                outerRadius: 15
            }

            RowLayout {
                id: islandRow
                anchors.centerIn: parent
                spacing: 8

                // 1. Distro Logo (LMB = Launcher, RMB = About, 3x = Language)
                Item {
                    id: islLogo
                    implicitWidth: 24
                    implicitHeight: 24
                    property int secretClicks: 0
                    Timer {
                        id: islSecretReset
                        interval: 750
                        repeat: false
                        onTriggered: islLogo.secretClicks = 0
                    }

                    Text {
                        visible: ShellState.launcherIconStyle !== "kova"
                        anchors.centerIn: parent
                        text: ShellState.distroIcon
                        font.family: Theme.fontIcon
                        font.pixelSize: 15
                        color: ShellState.launcherOpen ? Theme.tertiary : Theme.primary
                        scale: islLogoM.pressed ? 0.86 : (islLogoM.containsMouse ? 1.12 : 1.0)
                        Behavior on scale { NumberAnimation { duration: ShellState.animMs(120); easing.type: Easing.OutCubic } }
                    }

                    KovaIcon {
                        visible: ShellState.launcherIconStyle === "kova"
                        anchors.centerIn: parent
                        size: 16
                        color: ShellState.launcherOpen ? Theme.tertiary : Theme.primary
                        scale: islLogoM.pressed ? 0.86 : (islLogoM.containsMouse ? 1.12 : 1.0)
                        Behavior on scale { NumberAnimation { duration: ShellState.animMs(120); easing.type: Easing.OutCubic } }
                    }

                    MouseArea {
                        id: islLogoM
                        anchors.fill: parent
                        hoverEnabled: true
                        acceptedButtons: Qt.LeftButton | Qt.RightButton
                        cursorShape: Qt.PointingHandCursor
                        onClicked: mouse => {
                            if (mouse.button === Qt.RightButton) {
                                ShellState.toggleAbout();
                                return;
                            }
                            islLogo.secretClicks += 1;
                            islSecretReset.restart();
                            if (islLogo.secretClicks >= 3) {
                                islLogo.secretClicks = 0;
                                islSecretReset.stop();
                                ShellState.closeAll();
                                ShellState.toggleLang();
                            } else {
                                ShellState.toggleLauncher();
                            }
                        }
                    }
                }

                // 2. Compact Workspaces Strip (Vivid primary active pill + crisp digits, scroll switches)
                Item {
                    implicitWidth: islWsRow.implicitWidth
                    implicitHeight: 24

                    MouseArea {
                        anchors.fill: parent
                        onWheel: wheel => {
                            Hyprland.dispatch(wheel.angleDelta.y > 0 ? "hl.dsp.focus({ workspace = 'e-1' })" : "hl.dsp.focus({ workspace = 'e+1' })");
                        }
                    }

                    Row {
                        id: islWsRow
                        anchors.centerIn: parent
                        spacing: 3

                        Repeater {
                            model: islandNotch.wsCount

                            Rectangle {
                                id: islWsPill
                                required property int index
                                readonly property int wsId: index + 1
                                readonly property bool isAct: islandNotch.activeWsId === wsId
                                readonly property bool isOcc: islandNotch.isWsOccupied(wsId)

                                width: isAct ? 28 : 20
                                height: 22
                                radius: Theme.cornerProfile === "sharp" ? 4 : 7
                                color: isAct ? Theme.primary : (islWsM.containsMouse ? Theme.tonalHover : "transparent")

                                Behavior on width { NumberAnimation { duration: ShellState.animMs(160); easing.type: ShellState.animEase } }
                                Behavior on color { ColorAnimation { duration: ShellState.animMs(120) } }

                                Text {
                                    anchors.centerIn: parent
                                    text: String(islWsPill.wsId)
                                    font.family: Theme.fontMono
                                    font.pixelSize: 11
                                    font.bold: islWsPill.isAct || islWsPill.isOcc
                                    color: islWsPill.isAct
                                        ? Theme.contrastInk(Theme.primary)
                                        : (islWsPill.isOcc ? Theme.fgSurface : Theme.fgSurfaceVariant)
                                    opacity: islWsPill.isAct ? 1.0 : (islWsPill.isOcc ? 0.90 : 0.48)
                                }

                                MouseArea {
                                    id: islWsM
                                    anchors.fill: parent
                                    hoverEnabled: true
                                    cursorShape: Qt.PointingHandCursor
                                    onEntered: {
                                        if (islWsPill.isOcc) {
                                            const pt = islWsPill.mapToItem(barWindow.contentItem, islWsPill.width * 0.5, 0);
                                            barWindow.requestWorkspacePeek(islWsPill.wsId, pt.x);
                                        }
                                    }
                                    onExited: barWindow.cancelWorkspacePeek()
                                    onClicked: {
                                        barWindow.peekWsId = -1;
                                        Hyprland.dispatch("hl.dsp.focus({ workspace = " + islWsPill.wsId + " })");
                                    }
                                }
                            }
                        }
                    }
                }

                // 3. Compact Date & Clock (Click opens Kova Hub / Media / Calendar / Weather)
                Rectangle {
                    implicitWidth: islClockRow.implicitWidth + 12
                    implicitHeight: 24
                    radius: Theme.rSm
                    color: ShellState.mediaPopupOpen
                        ? Theme.primaryContainer
                        : (islClkM.containsMouse ? Theme.tonalHover : "transparent")
                    Behavior on color { ColorAnimation { duration: ShellState.animMs(120) } }

                    RowLayout {
                        id: islClockRow
                        anchors.centerIn: parent
                        spacing: 8

                        RowLayout {
                            spacing: 4
                            Text {
                                text: "󰃭"
                                font.family: Theme.fontIcon
                                font.pixelSize: 12
                                color: ShellState.mediaPopupOpen ? Theme.fgPrimaryContainer : Theme.fgSurfaceVariant
                            }
                            Text {
                                text: Qt.formatDate(clock.date, "ddd, dd MMM")
                                font.family: Theme.fontUi
                                font.pixelSize: 11
                                font.weight: Font.Medium
                                color: ShellState.mediaPopupOpen ? Theme.fgPrimaryContainer : Theme.fgSurface
                            }
                        }

                        RowLayout {
                            spacing: 4
                            Text {
                                text: "󰥔"
                                font.family: Theme.fontIcon
                                font.pixelSize: 12
                                color: ShellState.mediaPopupOpen ? Theme.fgPrimaryContainer : Theme.primary
                            }
                            Text {
                                text: Qt.formatDateTime(
                                    clock.date,
                                    ShellState.use12hClock
                                        ? (ShellState.showClockSeconds ? "hh:mm:ss AP" : "hh:mm AP")
                                        : (ShellState.showClockSeconds ? "HH:mm:ss" : "HH:mm")
                                )
                                font.family: Theme.fontMono
                                font.pixelSize: 11
                                font.bold: true
                                color: ShellState.mediaPopupOpen ? Theme.fgPrimaryContainer : Theme.fgSurface
                            }
                        }
                    }

                    MouseArea {
                        id: islClkM
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: ShellState.toggleMediaPopup()
                    }
                }

                // 4. Live Dynamic Island Activity Pill (Recording / Focus / Live Art + 4-Bar Cava + Lyrics)
                Rectangle {
                    id: islLivePill
                    readonly property bool showMusic: !RecorderService.isRecording && !FocusService.running && MediaService.hasPlayer && MediaService.isPlaying
                    readonly property bool showLyricsText: showMusic && ShellState.showBarLyrics && MediaService.currentLyricLine.length > 0
                    visible: RecorderService.isRecording || FocusService.running || showMusic
                    implicitWidth: Math.min(showMusic ? 228 : 138, islActRow.implicitWidth + 14)
                    implicitHeight: 24
                    radius: Theme.rPill
                    color: RecorderService.isRecording
                        ? Qt.rgba(Theme.errorColor.r, Theme.errorColor.g, Theme.errorColor.b, 0.24)
                        : Theme.primaryContainer
                    clip: true
                    Behavior on implicitWidth { NumberAnimation { duration: ShellState.animMs(170); easing.type: ShellState.animEase } }

                    RowLayout {
                        id: islActRow
                        anchors.centerIn: parent
                        spacing: 6

                        // Mini rounded album art when music is playing
                        Rectangle {
                            visible: islLivePill.showMusic
                            implicitWidth: 18
                            implicitHeight: 18
                            radius: 9
                            color: Theme.tonalMid
                            clip: true

                            RoundedImage {
                                id: islArt
                                anchors.fill: parent
                                radius: 9
                                source: MediaService.artUrl
                                sourceWidth: 40
                                sourceHeight: 40
                            }
                            Text {
                                visible: islArt.status !== Image.Ready
                                anchors.centerIn: parent
                                text: "󰝚"
                                font.family: Theme.fontIcon
                                font.pixelSize: 10
                                color: Theme.fgPrimaryContainer
                            }
                        }

                        // Icon for Recording / Focus
                        Text {
                            visible: !islLivePill.showMusic
                            text: RecorderService.isRecording ? "󰑊" : "󱎫"
                            font.family: Theme.fontIcon
                            font.pixelSize: 11
                            color: RecorderService.isRecording ? Theme.errorColor : Theme.fgPrimaryContainer
                        }

                        // Live Synced Lyrics or Track Title / Timer
                        Text {
                            text: RecorderService.isRecording
                                ? ("REC " + RecorderService.formattedTime)
                                : (FocusService.running
                                    ? FocusService.formattedTime
                                    : (islLivePill.showLyricsText ? MediaService.currentLyricLine : (MediaService.title || "Playing")))
                            font.family: (RecorderService.isRecording || FocusService.running) ? Theme.fontMono : Theme.fontUi
                            font.pixelSize: 10
                            font.weight: (RecorderService.isRecording || FocusService.running || islLivePill.showLyricsText) ? Font.Bold : Font.DemiBold
                            font.italic: islLivePill.showLyricsText
                            color: RecorderService.isRecording ? Theme.errorColor : Theme.fgPrimaryContainer
                            Layout.maximumWidth: islLivePill.showMusic ? 156 : 96
                            elide: Text.ElideRight
                        }

                        // 4-Bar Live Cava Micro-Equalizer (0% GPU when paused or Game Mode!)
                        Row {
                            visible: islLivePill.showMusic && !ShellState.gameMode
                            spacing: 2
                            Layout.alignment: Qt.AlignVCenter
                            Repeater {
                                model: [2, 5, 9, 12]
                                Rectangle {
                                    required property int modelData
                                    readonly property real lvl: (MediaService.bars && MediaService.bars.length > modelData)
                                        ? Math.max(0.15, Math.min(1.0, MediaService.bars[modelData] / 100.0))
                                        : 0.25
                                    width: 2
                                    height: Math.max(4, Math.round(lvl * 13))
                                    radius: 1
                                    anchors.verticalCenter: parent.verticalCenter
                                    color: Theme.fgPrimaryContainer
                                    Behavior on height { NumberAnimation { duration: 75 } }
                                }
                            }
                        }
                    }

                    MouseArea {
                        anchors.fill: parent
                        acceptedButtons: Qt.LeftButton | Qt.MiddleButton
                        cursorShape: Qt.PointingHandCursor
                        onClicked: mouse => {
                            if (RecorderService.isRecording) {
                                RecorderService.stop();
                            } else if (mouse.button === Qt.MiddleButton && MediaService.hasPlayer) {
                                MediaService.playPause();
                            } else {
                                ShellState.toggleMediaPopup();
                            }
                        }
                        onWheel: wheel => {
                            if (islLivePill.showMusic) {
                                if (wheel.angleDelta.y > 0) MediaService.previous();
                                else MediaService.next();
                            }
                        }
                    }
                }

                // 5. Compact Battery Readout (Laptop only — supports 4 styles)
                BatteryIndicator {
                    visible: PowerService.showBatteryOnBar
                    compact: true
                }

                // 6. Compact Volume Readout (Scroll adjusts, LMB Audio/EQ, RMB/MMB mute)
                Rectangle {
                    visible: ShellState.barShowVolume
                    implicitWidth: islVolRow.implicitWidth + 10
                    implicitHeight: 24
                    radius: Theme.rSm
                    color: (ShellState.audioPopupOpen || ShellState.eqEnabled)
                        ? Theme.primaryContainer
                        : (islVolM.containsMouse ? Theme.tonalHover : "transparent")
                    Behavior on color { ColorAnimation { duration: ShellState.animMs(110) } }

                    RowLayout {
                        id: islVolRow
                        anchors.centerIn: parent
                        spacing: 4
                        Text {
                            text: AudioService.volumeIcon
                            font.family: Theme.fontIcon
                            font.pixelSize: 13
                            color: AudioService.muted ? Theme.errorColor : ((ShellState.audioPopupOpen || ShellState.eqEnabled) ? Theme.fgPrimaryContainer : Theme.primary)
                        }
                        Text {
                            text: AudioService.muted ? "MUTE" : (Math.round(AudioService.volume * 100) + "%")
                            font.family: Theme.fontMono
                            font.pixelSize: 10
                            font.bold: true
                            color: AudioService.muted ? Theme.errorColor : ((ShellState.audioPopupOpen || ShellState.eqEnabled) ? Theme.fgPrimaryContainer : Theme.fgSurface)
                        }
                    }

                    MouseArea {
                        id: islVolM
                        anchors.fill: parent
                        hoverEnabled: true
                        acceptedButtons: Qt.LeftButton | Qt.RightButton | Qt.MiddleButton
                        cursorShape: Qt.PointingHandCursor
                        onClicked: mouse => {
                            if (mouse.button === Qt.LeftButton) ShellState.toggleAudioPopup();
                            else AudioService.toggleMute();
                        }
                        onWheel: wheel => AudioService.stepVolume(wheel.angleDelta.y > 0 ? 0.05 : -0.05)
                    }
                }

                // 7. Notification Bell & Control Center Trigger (LMB = Island Control Center, RMB = DND)
                Rectangle {
                    implicitWidth: 26
                    implicitHeight: 24
                    radius: Theme.rSm
                    color: ShellState.controlCenterOpen
                        ? Theme.primary
                        : (islBellM.containsMouse ? Theme.tonalHover : "transparent")
                    Behavior on color { ColorAnimation { duration: ShellState.animMs(115) } }

                    Text {
                        anchors.centerIn: parent
                        text: NotificationService.dnd ? "󰂛" : (NotificationService.unreadCount > 0 ? "󰂞" : "󰂚")
                        font.family: Theme.fontIcon
                        font.pixelSize: 13
                        color: ShellState.controlCenterOpen
                            ? Theme.contrastInk(Theme.primary)
                            : (NotificationService.dnd ? Theme.outline : (NotificationService.unreadCount > 0 ? Theme.primary : Theme.fgSurface))
                    }

                    Rectangle {
                        visible: NotificationService.unreadCount > 0 && !NotificationService.dnd && !ShellState.controlCenterOpen
                        anchors.top: parent.top
                        anchors.right: parent.right
                        anchors.topMargin: 4
                        anchors.rightMargin: 4
                        width: 6
                        height: 6
                        radius: 3
                        color: Theme.primary
                    }

                    MouseArea {
                        id: islBellM
                        anchors.fill: parent
                        hoverEnabled: true
                        acceptedButtons: Qt.LeftButton | Qt.RightButton
                        cursorShape: Qt.PointingHandCursor
                        onClicked: mouse => {
                            if (mouse.button === Qt.RightButton) NotificationService.toggleDnd();
                            else ShellState.toggleControlCenter();
                        }
                    }
                }

                // 8. Power Menu Button
                Rectangle {
                    implicitWidth: 24
                    implicitHeight: 24
                    radius: Theme.rSm
                    color: islPwrM.containsMouse ? Qt.rgba(Theme.errorColor.r, Theme.errorColor.g, Theme.errorColor.b, 0.22) : "transparent"
                    Behavior on color { ColorAnimation { duration: ShellState.animMs(110) } }

                    Text {
                        anchors.centerIn: parent
                        text: "󰐥"
                        font.family: Theme.fontIcon
                        font.pixelSize: 13
                        color: islPwrM.containsMouse ? Theme.errorColor : Theme.tertiary
                    }

                    MouseArea {
                        id: islPwrM
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: ShellState.togglePowerMenu()
                    }
                }
            }
            }
        }

        // 3. Dynamic 3-Slot Layout Container (Left / Center / Right)
        Item {
            visible: !barWindow.isIsland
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
    // LAZY ON-DEMAND DRAWER & WORKSPACE-PEEK WINDOW (0px blur & 0% GPU when closed!)
    // =========================================================================
    Component {
        id: stdCcComp
        ControlCenter { screen: barWindow.screen }
    }
    Component {
        id: sideCcComp
        IslandControlCenter { screen: barWindow.screen }
    }

    Loader {
        id: barDrawerWinLoader
        active: barWindow.hasActiveDrawer || barWindow.wsPeekShown
        sourceComponent: PanelWindow {
            id: drawerWin
            screen: barWindow.screen

            WlrLayershell.namespace: "quickshell-glass-drawer"
            WlrLayershell.layer: WlrLayer.Top
            WlrLayershell.keyboardFocus: barWindow.hasActiveDrawer ? WlrKeyboardFocus.OnDemand : WlrKeyboardFocus.None
            exclusionMode: ExclusionMode.Ignore

            anchors {
                top: true
                bottom: true
                left: true
                right: true
            }
            color: "transparent"

            readonly property Item activeDrawerItem: ccDrawerLoader.item || mediaDrawerLoader.item || audioDrawerLoader.item || sysDrawerLoader.item
            readonly property real mediaCardWidth: mediaDrawerLoader.item ? mediaDrawerLoader.item.cardWidth : 476

            mask: Region {
                item: drawerMaskProxy
                regions: [
                    Region { item: peekMaskProxy }
                ]
            }

            Item {
                id: drawerMaskProxy
                readonly property Item tgt: drawerWin.activeDrawerItem ? drawerWin.activeDrawerItem.hitTarget : null
                x: tgt ? tgt.x : 0
                y: tgt ? tgt.y : 0
                width: tgt ? tgt.width : 0
                height: tgt ? tgt.height : 0
            }

            Item {
                id: peekMaskProxy
                x: barWindow.wsPeekShown ? wsPeekCard.x : 0
                y: barWindow.wsPeekShown ? wsPeekCard.y : 0
                width: barWindow.wsPeekShown ? wsPeekCard.width : 0
                height: barWindow.wsPeekShown ? wsPeekCard.height : 0
            }

            // WORKSPACE HOVER WINDOW PEEK CARD (click any window to focus)
            Rectangle {
                id: wsPeekCard
                z: 10
                visible: opacity > 0.01
                opacity: barWindow.wsPeekShown ? 1.0 : 0.0
                scale: barWindow.wsPeekShown ? 1.0 : 0.94
                width: 268
                height: peekCol.implicitHeight + 20
                x: Math.max(12, Math.min(drawerWin.width - width - 12, Math.round(barWindow.peekAnchorX - width * 0.5)))
                y: barWindow.isBottom
                    ? (drawerWin.height - barWindow.baseBarH - height - 8)
                    : (barWindow.baseBarH + 8)
                radius: Theme.rLg
                color: Theme.panelBg
                border.width: Theme.isSolid ? 1 : 0
                border.color: Theme.hairline
                clip: true

                Behavior on x { NumberAnimation { duration: ShellState.animMs(140); easing.type: ShellState.animEase } }
                Behavior on opacity { NumberAnimation { duration: ShellState.animMs(120) } }
                Behavior on scale { NumberAnimation { duration: ShellState.animMs(140); easing.type: ShellState.animEase } }

                HoverHandler {
                    onHoveredChanged: {
                        barWindow.peekCardHovered = hovered;
                        if (hovered) peekHideTimer.stop();
                        else peekHideTimer.restart();
                    }
                }

                ColumnLayout {
                    id: peekCol
                    anchors.left: parent.left
                    anchors.right: parent.right
                    anchors.top: parent.top
                    anchors.margins: 10
                    spacing: 5

                    RowLayout {
                        Layout.fillWidth: true
                        spacing: 6
                        Text {
                            text: "WORKSPACE " + barWindow.peekWsId
                            font.family: Theme.fontMono; font.pixelSize: 9; font.bold: true; font.letterSpacing: 1.1
                            color: Theme.primary; Layout.fillWidth: true
                        }
                        Text {
                            text: barWindow.peekWindows.length + " win"
                            font.family: Theme.fontMono; font.pixelSize: 9; color: Theme.fgSurfaceVariant; opacity: 0.72
                        }
                    }

                    Repeater {
                        model: barWindow.peekWindows
                        Rectangle {
                            id: pwRow
                            required property var modelData
                            Layout.fillWidth: true
                            implicitHeight: 30
                            radius: Theme.rSm
                            color: pwM.containsMouse ? Theme.primaryContainer : Theme.tonalMid
                            Behavior on color { ColorAnimation { duration: ShellState.animMs(100) } }

                            RowLayout {
                                anchors.fill: parent
                                anchors.leftMargin: 9; anchors.rightMargin: 9
                                spacing: 7
                                Text {
                                    text: pwRow.modelData.floating ? "󱂬" : "󰖲"
                                    font.family: Theme.fontIcon; font.pixelSize: 12
                                    color: pwM.containsMouse ? Theme.fgPrimaryContainer : Theme.primary
                                }
                                Text {
                                    text: pwRow.modelData.title
                                    font.family: Theme.fontUi; font.pixelSize: 11
                                    font.weight: pwM.containsMouse ? Font.DemiBold : Font.Medium
                                    color: pwM.containsMouse ? Theme.fgPrimaryContainer : Theme.fgSurface
                                    elide: Text.ElideRight; Layout.fillWidth: true
                                }
                            }

                            MouseArea {
                                id: pwM
                                anchors.fill: parent
                                hoverEnabled: true
                                cursorShape: Qt.PointingHandCursor
                                onClicked: {
                                    const addr = pwRow.modelData.addr;
                                    const wid = barWindow.peekWsId;
                                    barWindow.peekCardHovered = false;
                                    barWindow.peekWsId = -1;
                                    if (addr && addr.length > 0) {
                                        Hyprland.dispatch("hl.dsp.focus({ window = 'address:" + addr + "' })");
                                    } else {
                                        Hyprland.dispatch("hl.dsp.focus({ workspace = " + wid + " })");
                                    }
                                }
                            }
                        }
                    }
                }
            }

            Loader {
                id: ccDrawerLoader
                anchors.fill: parent
                z: 5
                active: barWindow.isThisScreenActive && ShellState.controlCenterVisible
                sourceComponent: ShellState.useSideControlCenter ? sideCcComp : stdCcComp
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
        }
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
                visible: ShellState.launcherIconStyle !== "kova"
                anchors.centerIn: parent
                text: ShellState.distroIcon
                font.family: Theme.fontIcon
                font.pixelSize: 17
                color: parent.active ? Theme.fgPrimaryContainer : Theme.primary
                scale: logoMouse.pressed ? 0.86 : (logoMouse.containsMouse ? 1.10 : 1.0)
                Behavior on scale { NumberAnimation { duration: ShellState.animMs(135); easing.type: Easing.OutCubic } }
            }

            KovaIcon {
                visible: ShellState.launcherIconStyle === "kova"
                anchors.centerIn: parent
                size: 18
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
                targetMonitor: barWindow.hyprMon
                onWorkspaceHovered: (wsId, lx) => {
                    const pt = wsInner.mapToItem(barWindow.contentItem, lx, 0);
                    barWindow.requestWorkspacePeek(wsId, pt.x);
                }
                onWorkspaceExited: barWindow.cancelWorkspacePeek()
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
                        sourceWidth: 48
                        sourceHeight: 48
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
                    implicitHeight: barKaraokeLoader.item ? barKaraokeLoader.item.implicitHeight : 16
                    clip: true

                    Loader {
                        id: barKaraokeLoader
                        anchors.centerIn: parent
                        active: parent.showingLyric
                        sourceComponent: KaraokeLine {
                            singleLine: true
                            maxWidth: 255
                            pixelSize: 12
                            text: MediaService.currentLyricLine
                            progress: MediaService.currentLineProgress
                            activeColor: Theme.primary
                            dimColor: Theme.fgSurface
                        }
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

                        Rectangle {
                            anchors.fill: parent
                            radius: Theme.rSm
                            color: trayMouse.containsMouse ? Theme.tonalHigh : "transparent"
                            Behavior on color { ColorAnimation { duration: 100 } }
                        }

                        TrayIcon {
                            anchors.fill: parent
                            trayItem: trayDelegate.modelData
                            iconSize: 18
                            hovered: trayMouse.containsMouse
                        }

                        MouseArea {
                            id: trayMouse
                            anchors.fill: parent
                            hoverEnabled: true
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
                property real lastX: 0
                onShownChanged: {
                    if (shown && rightPill.hoveredModule) lastX = rightRow.x + rightPill.hoveredModule.x;
                }
                x: shown ? (rightRow.x + rightPill.hoveredModule.x) : lastX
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

                // Laptop Battery (supports 4 visual styles: pill | ring | bar | icon)
                Item {
                    id: batMod
                    visible: PowerService.showBatteryOnBar
                    implicitWidth: batInd.implicitWidth + 10
                    implicitHeight: barWindow.subH

                    BatteryIndicator {
                        id: batInd
                        anchors.centerIn: parent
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
