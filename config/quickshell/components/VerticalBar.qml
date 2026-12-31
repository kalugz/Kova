import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Wayland
import Quickshell.Hyprland
import Quickshell.Services.SystemTray
import "../services"

PanelWindow {
    id: vbar

    // Kova Architectural Vertical Rail — Pure Frosted (Kawase) & Solid Matte
    // Features Sculpted Screen-Frame Concave Corners, Morphing Vertical Workspace Capsules,
    // Micro-Meter Telemetry, Two-Tone Stacked Clock, and zero shaders.
    WlrLayershell.namespace: "quickshell-glass-bar"
    WlrLayershell.keyboardFocus: WlrKeyboardFocus.None

    readonly property bool isPills:    ShellState.barStyle === "pills"
    readonly property bool isCrown:    ShellState.barStyle === "crown"
    readonly property bool isFloating: ShellState.barStyle === "floating"
    readonly property bool isAttached: ShellState.barStyle === "attached"
    readonly property bool isEdgeBar:  isAttached || isCrown
    readonly property bool isRight:    ShellState.barPosition === "right"
    readonly property bool wsCenter:   ShellState.barCenterMode === "workspaces"
    readonly property int  barW:       Math.max(44, Math.min(54, (ShellState.barHeight || 42) + 4))
    readonly property int  sidePad:    isEdgeBar ? 0 : 10
    readonly property int  vertPad:    isEdgeBar ? 0 : 12
    readonly property int  frameR:     (isCrown && ShellState.screenFrame) ? 16 : 0
    readonly property int  baseBarW:   isEdgeBar ? (barW + frameR) : (barW + sidePad)
    readonly property int  pillRad:    Theme.cornerProfile === "sharp" ? Theme.rSm : (Theme.cornerProfile === "pill" ? Math.round(barW / 2) : Theme.rLg)
    readonly property int  subW:       Math.max(30, barW - 10)
    readonly property int  subRad:     Theme.cornerProfile === "sharp" ? Theme.rXs : Math.round(subW / 2)

    readonly property bool isThisScreenActive: ShellState.resolvedActiveScreen === "" || (screen && ShellState.resolvedActiveScreen === screen.name)
    readonly property bool hasActiveDrawer: isThisScreenActive && (ShellState.controlCenterVisible || ShellState.mediaPopupVisible || ShellState.audioPopupVisible || ShellState.sysMonVisible)
    readonly property bool showSidebarLyrics: ShellState.showBarLyrics && !ShellState.gameMode && MediaService.hasPlayer && MediaService.isPlaying && MediaService.currentLyricLine.length > 0
    readonly property int maxLyricH: Math.max(0, Math.min(220, Math.round(railInner.height - topSec.implicitHeight - botSec.implicitHeight - 196)))

    anchors {
        left: !isRight
        right: isRight
        top: true
        bottom: true
    }

    // Keep Wayland margins permanently 0 so live switching between styles never hits stale layer margins
    margins {
        left: 0
        right: 0
        top: 0
        bottom: 0
    }

    // Keep vertical rail strictly slim (baseBarW ~= 50..64px) so Hyprland Kawase blur never
    // blurs an empty 638x1080 box! Drawers mount in a lazy PanelWindow only when open.
    implicitWidth: baseBarW
    exclusiveZone: isEdgeBar ? barW : (barW + sidePad)
    color: "transparent"

    mask: Region {
        item: vbarHitMask
    }

    Item {
        id: vbarHitMask
        x: vbar.isRight ? (vbar.width - width) : 0
        y: 0
        width: vbar.isEdgeBar ? vbar.barW : (vbar.barW + vbar.sidePad)
        height: vbar.height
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

    // =========================================================================
    // REUSABLE VERTICAL MORPHING WORKSPACES (7 Styles: Bars/Dots/Lines/Numbers/Roman/Letters/Pac-Man)
    // =========================================================================
    component VerticalWorkspaces: ColumnLayout {
        id: vws
        spacing: (wsStyle === "bars" || wsStyle === "dots" || wsStyle === "lines" || wsStyle === "pacman") ? 7 : 4

        readonly property int wsCount: Math.max(4, Math.min(10, ShellState.barWorkspaceCount || 6))
        readonly property string wsStyle: ShellState.workspaceStyle || "bars"
        readonly property bool isTextMode: wsStyle === "numbers" || wsStyle === "roman" || wsStyle === "letters"
        readonly property int activeWsId: vbar.hyprMon?.activeWorkspace?.id ?? (Hyprland.focusedMonitor?.activeWorkspace?.id ?? 1)
        readonly property var romanMap: ["I", "II", "III", "IV", "V", "VI", "VII", "VIII", "IX", "X"]
        readonly property var letterMap: ["A", "B", "C", "D", "E", "F", "G", "H", "I", "J"]
        property int lastActiveWs: 1
        property bool movingUp: false
        onActiveWsIdChanged: {
            if (activeWsId !== lastActiveWs) {
                movingUp = activeWsId < lastActiveWs;
                lastActiveWs = activeWsId;
            }
        }

        Repeater {
            model: vws.wsCount

            Item {
                id: wsItem
                required property int index
                readonly property int wsId: index + 1
                readonly property bool isActive: vws.activeWsId === wsId
                readonly property bool isOccupied: {
                    const list = Hyprland.workspaces ? Hyprland.workspaces.values : [];
                    for (let i = 0; i < list.length; i++) {
                        if (list[i].id === wsId) return true;
                    }
                    return false;
                }

                Layout.alignment: Qt.AlignHCenter
                implicitWidth: vws.isTextMode ? 28 : 26
                implicitHeight: {
                    if (vws.wsStyle === "bars")   return isActive ? 28 : (isOccupied ? 14 : 9);
                    if (vws.wsStyle === "lines")  return isActive ? 26 : (isOccupied ? 13 : 8);
                    if (vws.wsStyle === "dots")   return isActive ? 14 : 10;
                    if (vws.wsStyle === "pacman") return isActive ? 18 : 10;
                    return isActive ? 28 : 22;
                }

                Behavior on implicitHeight {
                    NumberAnimation { duration: ShellState.animMs(170); easing.type: Easing.OutCubic }
                }

                // Mode A: M3 Expressive Morphing Vertical Capsule Bars
                Rectangle {
                    visible: vws.wsStyle === "bars"
                    anchors.centerIn: parent
                    width: wsItem.isActive ? 10 : (wsItem.isOccupied ? 7 : 6)
                    height: wsItem.isActive ? 26 : (wsItem.isOccupied ? 13 : 6)
                    radius: Math.round(width / 2)
                    color: wsItem.isActive
                        ? Theme.primary
                        : (wsItem.isOccupied
                            ? (wsM.containsMouse ? Theme.primary : Theme.secondary)
                            : (wsM.containsMouse ? Theme.fgSurfaceVariant : Theme.tonalHigh))
                    opacity: wsItem.isActive ? 1.0 : (wsItem.isOccupied ? 0.85 : 0.72)
                    Behavior on width { NumberAnimation { duration: ShellState.animMs(150); easing.type: Easing.OutCubic } }
                    Behavior on height { NumberAnimation { duration: ShellState.animMs(170); easing.type: Easing.OutCubic } }
                    Behavior on color { ColorAnimation { duration: ShellState.animMs(120) } }
                }

                // Mode B: Dots
                Rectangle {
                    visible: vws.wsStyle === "dots"
                    anchors.centerIn: parent
                    width: wsItem.isActive ? 11 : (wsItem.isOccupied ? 7 : 5)
                    height: width
                    radius: width / 2
                    color: wsItem.isActive
                        ? Theme.primary
                        : (wsItem.isOccupied
                            ? (wsM.containsMouse ? Theme.primary : Theme.secondary)
                            : (wsM.containsMouse ? Theme.fgSurfaceVariant : Theme.tonalHigh))
                    Behavior on width { NumberAnimation { duration: ShellState.animMs(150); easing.type: Easing.OutCubic } }
                    Behavior on color { ColorAnimation { duration: ShellState.animMs(120) } }
                }

                // Mode C: Sleek Vertical Lines
                Rectangle {
                    visible: vws.wsStyle === "lines"
                    anchors.centerIn: parent
                    width: wsItem.isActive ? 4 : (wsItem.isOccupied ? 3 : 2)
                    height: wsItem.isActive ? 24 : (wsItem.isOccupied ? 12 : 7)
                    radius: width / 2
                    color: wsItem.isActive
                        ? Theme.primary
                        : (wsItem.isOccupied
                            ? (wsM.containsMouse ? Theme.primary : Theme.secondary)
                            : (wsM.containsMouse ? Theme.fgSurfaceVariant : Theme.tonalHigh))
                    Behavior on height { NumberAnimation { duration: ShellState.animMs(170); easing.type: Easing.OutCubic } }
                    Behavior on color { ColorAnimation { duration: ShellState.animMs(120) } }
                }

                // Mode D: Pac-Man
                Item {
                    visible: vws.wsStyle === "pacman"
                    anchors.fill: parent
                    Text {
                        visible: wsItem.isActive
                        anchors.centerIn: parent
                        text: "󰮯"
                        font.family: Theme.fontIcon
                        font.pixelSize: 15
                        color: Theme.primary
                        rotation: vws.movingUp ? -90 : 90
                        Behavior on rotation { NumberAnimation { duration: ShellState.animMs(150); easing.type: Easing.OutCubic } }
                    }
                    Rectangle {
                        visible: !wsItem.isActive
                        anchors.centerIn: parent
                        width: wsItem.isOccupied ? 6 : 4
                        height: width
                        radius: width / 2
                        color: wsItem.isOccupied
                            ? (wsM.containsMouse ? Theme.primary : Theme.secondary)
                            : (wsM.containsMouse ? Theme.fgSurfaceVariant : Theme.tonalHigh)
                    }
                }

                // Mode E/F/G: Numbers / Roman / Letters
                Rectangle {
                    visible: vws.isTextMode
                    anchors.fill: parent
                    radius: Theme.cornerProfile === "sharp" ? Theme.rXs : 11
                    color: wsItem.isActive
                        ? Theme.primary
                        : (wsItem.isOccupied
                            ? Theme.tonalHigh
                            : (wsM.containsMouse ? Theme.tonalHover : "transparent"))
                    Behavior on color { ColorAnimation { duration: ShellState.animMs(120) } }

                    Text {
                        anchors.centerIn: parent
                        text: vws.wsStyle === "roman"
                            ? (vws.romanMap[wsItem.index] || String(wsItem.wsId))
                            : (vws.wsStyle === "letters"
                                ? (vws.letterMap[wsItem.index] || String(wsItem.wsId))
                                : String(wsItem.wsId))
                        font.family: Theme.fontMono
                        font.pixelSize: vws.wsStyle === "roman" ? 9 : 11
                        font.bold: wsItem.isActive || wsItem.isOccupied
                        color: wsItem.isActive
                            ? Theme.contrastInk(Theme.primary)
                            : (wsItem.isOccupied ? Theme.fgSurface : Theme.fgSurfaceVariant)
                    }
                }

                MouseArea {
                    id: wsM
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: Hyprland.dispatch("hl.dsp.focus({ workspace = " + wsItem.wsId + " })")
                }
            }
        }
    }

    // =========================================================================
    // UNIFIED VERTICAL RAIL SURFACE (lazy-loaded Canvas only for Crown frame!)
    // =========================================================================
    Loader {
        id: vbarFrameLoader
        active: vbar.isCrown && vbar.frameR > 0
        x: vbar.isRight ? (vbar.width - width) : 0
        y: 0
        width: vbar.baseBarW
        height: vbar.height
        opacity: ShellState.lockTransitioning ? 0.0 : 1.0
        Behavior on opacity { NumberAnimation { duration: ShellState.animMs(135); easing.type: Easing.OutCubic } }

        sourceComponent: Canvas {
            id: vbarFrameCanvas
            anchors.fill: parent

            readonly property color fillCol: Theme.panelBg
            readonly property bool rightSide: vbar.isRight
            readonly property int bw: vbar.barW
            readonly property int fr: vbar.frameR

            onFillColChanged: requestPaint()
            onRightSideChanged: requestPaint()
            onBwChanged: requestPaint()
            onFrChanged: requestPaint()
            onWidthChanged: requestPaint()
            onHeightChanged: requestPaint()
            Component.onCompleted: requestPaint()

            onPaint: {
                const ctx = getContext("2d");
                const w = width;
                const h = height;
                if (w <= 0 || h <= 0) return;
                ctx.clearRect(0, 0, w, h);

                const r = Math.min(fr, Math.max(0, w - bw), Math.floor(h * 0.25));
                ctx.fillStyle = fillCol;

                if (!rightSide) {
                    // Main left vertical rail
                    ctx.fillRect(0, 0, bw, h);
                    if (r > 1) {
                        // Top concave screen-frame corner curving off the right edge of the rail
                        ctx.beginPath();
                        ctx.moveTo(bw, 0);
                        ctx.lineTo(bw + r, 0);
                        ctx.arc(bw + r, r, r, -Math.PI * 0.5, Math.PI, true);
                        ctx.closePath();
                        ctx.fill();

                        // Bottom concave screen-frame corner
                        ctx.beginPath();
                        ctx.moveTo(bw, h);
                        ctx.lineTo(bw + r, h);
                        ctx.arc(bw + r, h - r, r, Math.PI * 0.5, Math.PI, false);
                        ctx.closePath();
                        ctx.fill();
                    }
                } else {
                    // Main right vertical rail
                    const rx = w - bw;
                    ctx.fillRect(rx, 0, bw, h);
                    if (r > 1) {
                        // Top concave screen-frame corner curving off the left edge of the rail
                        ctx.beginPath();
                        ctx.moveTo(rx, 0);
                        ctx.lineTo(rx - r, 0);
                        ctx.arc(rx - r, r, r, -Math.PI * 0.5, 0, false);
                        ctx.closePath();
                        ctx.fill();

                        // Bottom concave screen-frame corner
                        ctx.beginPath();
                        ctx.moveTo(rx, h);
                        ctx.lineTo(rx - r, h);
                        ctx.arc(rx - r, h - r, r, Math.PI * 0.5, 0, true);
                        ctx.closePath();
                        ctx.fill();
                    }
                }
            }
        }
    }

    // Unified flat/floating backdrop when NOT using Sculpted frame canvas and NOT Pills
    Rectangle {
        visible: !vbar.isPills && !(vbar.isCrown && vbar.frameR > 0)
        x: vbar.isRight ? (vbar.width - vbar.barW - vbar.sidePad) : vbar.sidePad
        y: vbar.vertPad
        width: vbar.barW
        height: vbar.height - vbar.vertPad * 2
        radius: vbar.isEdgeBar ? 0 : vbar.pillRad
        color: Theme.panelBg
        opacity: ShellState.lockTransitioning ? 0.0 : 1.0
        Behavior on opacity { NumberAnimation { duration: ShellState.animMs(135); easing.type: Easing.OutCubic } }
        Behavior on color { ColorAnimation { duration: ShellState.animMs(130) } }
    }

    // =========================================================================
    // CONTENT RAIL CONTAINER (strictly bounded to barW, aligned to active edge)
    // =========================================================================
    Item {
        x: vbar.isRight ? (vbar.width - vbar.barW - vbar.sidePad) : vbar.sidePad
        y: vbar.vertPad
        width: vbar.barW
        height: vbar.height - vbar.vertPad * 2

        Item {
            id: railInner
            anchors.fill: parent
            anchors.topMargin: vbar.isPills ? 0 : 8
            anchors.bottomMargin: vbar.isPills ? 0 : 8
            opacity: ShellState.lockTransitioning ? 0.0 : 1.0
            Behavior on opacity { NumberAnimation { duration: ShellState.animMs(135); easing.type: Easing.OutCubic } }

            // ======================================================
            // TOP SECTION: Distro Launcher + Workspaces/Clock + Micro-Meters
            // ======================================================
            ColumnLayout {
                id: topSec
                anchors.top: parent.top
                anchors.left: parent.left
                anchors.right: parent.right
                spacing: vbar.isPills ? 9 : 6

                // Distro Launcher trigger (LMB = Launcher, RMB = About, 3x click = EN <-> PL)
                GlassPill {
                    visible: ShellState.barShowLauncher
                    flat: !vbar.isPills
                    Layout.fillWidth: true
                    implicitHeight: vbar.barW - (vbar.isPills ? 0 : 6)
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
                        visible: ShellState.launcherIconStyle !== "kova"
                        anchors.centerIn: parent
                        text: ShellState.distroIcon
                        font.family: Theme.fontIcon
                        font.pixelSize: 18
                        color: parent.active ? Theme.fgPrimaryContainer : Theme.primary
                    }

                    KovaIcon {
                        visible: ShellState.launcherIconStyle === "kova"
                        anchors.centerIn: parent
                        size: 19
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

                // Vertical Workspaces pill (TOP when center is Hub)
                GlassPill {
                    visible: ShellState.barShowWorkspaces && !vbar.wsCenter
                    flat: !vbar.isPills
                    Layout.fillWidth: true
                    implicitHeight: (wsColTopLoader.item ? wsColTopLoader.item.implicitHeight : 0) + (vbar.isPills ? 18 : 10)
                    cornerRadius: vbar.pillRad

                    MouseArea {
                        anchors.fill: parent
                        acceptedButtons: Qt.NoButton
                        onWheel: wheel => {
                            if (wheel.angleDelta.y > 0) Hyprland.dispatch("hl.dsp.focus({ workspace = 'r-1' })");
                            else if (wheel.angleDelta.y < 0) Hyprland.dispatch("hl.dsp.focus({ workspace = 'r+1' })");
                        }
                    }

                    Loader {
                        id: wsColTopLoader
                        anchors.centerIn: parent
                        active: ShellState.barShowWorkspaces && !vbar.wsCenter
                        sourceComponent: VerticalWorkspaces {}
                    }
                }

                // Compact vertical two-tone Clock (TOP when center is Workspaces)
                GlassPill {
                    visible: ShellState.barShowCenter && vbar.wsCenter
                    flat: !vbar.isPills
                    Layout.fillWidth: true
                    implicitHeight: topClockCol.implicitHeight + 14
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
                        spacing: 0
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

                // Kova Micro-Meter System Telemetry: CPU & RAM bars + crisp percentages
                GlassPill {
                    visible: ShellState.showBarStats
                    flat: !vbar.isPills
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
                            spacing: 2
                            Text {
                                Layout.alignment: Qt.AlignHCenter
                                text: SystemStatsService.cpuPercent + "%"
                                font.family: Theme.fontMono
                                font.pixelSize: 9
                                font.bold: true
                                color: SystemStatsService.cpuPercent >= 85 ? Theme.errorColor : Theme.fgSurface
                            }
                            Rectangle {
                                Layout.alignment: Qt.AlignHCenter
                                implicitWidth: 26; implicitHeight: 3; radius: 2
                                color: Theme.tonalHigh
                                Rectangle {
                                    anchors.left: parent.left; anchors.top: parent.top; anchors.bottom: parent.bottom
                                    width: Math.max(3, Math.round(parent.width * Math.min(1.0, SystemStatsService.cpuPercent / 100.0)))
                                    radius: 2
                                    color: SystemStatsService.cpuPercent >= 85 ? Theme.errorColor : Theme.primary
                                }
                            }
                        }

                        ColumnLayout {
                            Layout.alignment: Qt.AlignHCenter
                            spacing: 2
                            Text {
                                Layout.alignment: Qt.AlignHCenter
                                text: SystemStatsService.ramPercent + "%"
                                font.family: Theme.fontMono
                                font.pixelSize: 9
                                font.bold: true
                                color: SystemStatsService.ramPercent >= 85 ? Theme.errorColor : Theme.fgSurfaceVariant
                            }
                            Rectangle {
                                Layout.alignment: Qt.AlignHCenter
                                implicitWidth: 26; implicitHeight: 3; radius: 2
                                color: Theme.tonalHigh
                                Rectangle {
                                    anchors.left: parent.left; anchors.top: parent.top; anchors.bottom: parent.bottom
                                    width: Math.max(3, Math.round(parent.width * Math.min(1.0, SystemStatsService.ramPercent / 100.0)))
                                    radius: 2
                                    color: SystemStatsService.ramPercent >= 85 ? Theme.errorColor : Theme.tertiary
                                }
                            }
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
            // CENTER SLOT: KOVA HUB (Clock + Media) OR WORKSPACES
            // ======================================================
            GlassPill {
                visible: ShellState.barShowWorkspaces && vbar.wsCenter
                flat: !vbar.isPills
                anchors.centerIn: parent
                width: parent.width
                implicitHeight: (wsColCenterLoader.item ? wsColCenterLoader.item.implicitHeight : 0) + (vbar.isPills ? 18 : 10)
                height: implicitHeight
                cornerRadius: vbar.pillRad

                MouseArea {
                    anchors.fill: parent
                    acceptedButtons: Qt.NoButton
                    onWheel: wheel => {
                        if (wheel.angleDelta.y > 0) Hyprland.dispatch("hl.dsp.focus({ workspace = 'r-1' })");
                        else if (wheel.angleDelta.y < 0) Hyprland.dispatch("hl.dsp.focus({ workspace = 'r+1' })");
                    }
                }

                Loader {
                    id: wsColCenterLoader
                    anchors.centerIn: parent
                    active: ShellState.barShowWorkspaces && vbar.wsCenter
                    sourceComponent: VerticalWorkspaces {}
                }
            }

            GlassPill {
                id: vIsland
                visible: ShellState.barShowCenter && !vbar.wsCenter
                flat: !vbar.isPills
                anchors.horizontalCenter: parent.horizontalCenter
                y: Math.round(topSec.implicitHeight + 8 + Math.max(0, (railInner.height - topSec.implicitHeight - botSec.implicitHeight - 16 - height) / 2))
                width: parent.width
                implicitHeight: Math.max(66, centerCol.implicitHeight + 18)
                height: implicitHeight
                cornerRadius: vbar.pillRad
                interactive: true
                active: ShellState.mediaPopupOpen

                Behavior on implicitHeight { NumberAnimation { duration: ShellState.animMs(170); easing.type: Easing.OutCubic } }
                Behavior on y { NumberAnimation { duration: ShellState.animMs(170); easing.type: Easing.OutCubic } }

                MouseArea {
                    anchors.fill: parent
                    acceptedButtons: Qt.LeftButton | Qt.RightButton
                    cursorShape: Qt.PointingHandCursor
                    onClicked: mouse => {
                        if (mouse.button === Qt.RightButton && MediaService.hasPlayer) MediaService.playPause();
                        else ShellState.toggleMediaPopup();
                    }
                    onWheel: wheel => {
                        if (!MediaService.hasPlayer) return;
                        if (wheel.angleDelta.y > 0) MediaService.previous();
                        else if (wheel.angleDelta.y < 0) MediaService.next();
                    }
                }

                ColumnLayout {
                    id: centerCol
                    anchors.centerIn: parent
                    spacing: 5

                    // Two-tone stacked mono clock + subtle uppercase day pill
                    ColumnLayout {
                        Layout.alignment: Qt.AlignHCenter
                        spacing: 0

                        Text {
                            Layout.alignment: Qt.AlignHCenter
                            text: Qt.formatDateTime(clock.date, ShellState.use12hClock ? "hh" : "HH")
                            font.family: Theme.fontMono
                            font.pixelSize: 15
                            font.bold: true
                            color: Theme.primary
                        }

                        Text {
                            Layout.alignment: Qt.AlignHCenter
                            text: Qt.formatDateTime(clock.date, "mm")
                            font.family: Theme.fontMono
                            font.pixelSize: 15
                            font.weight: Font.Medium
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

                        Rectangle {
                            visible: !MediaService.hasPlayer
                            Layout.alignment: Qt.AlignHCenter
                            Layout.topMargin: 3
                            implicitWidth: vDateTxt.implicitWidth + 8
                            implicitHeight: 16
                            radius: Theme.rXs
                            color: Theme.tonalMid
                            Text {
                                id: vDateTxt
                                anchors.centerIn: parent
                                text: Qt.formatDateTime(clock.date, "dd") + "/" + Qt.formatDateTime(clock.date, "MM")
                                font.family: Theme.fontMono
                                font.pixelSize: 8
                                font.bold: true
                                color: Theme.fgSurfaceVariant
                            }
                        }
                    }

                    // Active media mini-art + 4-bar cava + play/pause
                    Item {
                        visible: MediaService.hasPlayer
                        Layout.alignment: Qt.AlignHCenter
                        Layout.topMargin: 2
                        implicitWidth: 28; implicitHeight: 28

                        Rectangle {
                            anchors.fill: parent
                            radius: Theme.rXs
                            color: Theme.primaryContainer
                        }

                        RoundedImage {
                            id: vMiniArt
                            anchors.fill: parent
                            radius: Theme.rXs
                            source: MediaService.artUrl
                            sourceWidth: 56
                            sourceHeight: 56
                        }

                        Text {
                            anchors.centerIn: parent
                            text: "󰝚"
                            font.family: Theme.fontIcon
                            font.pixelSize: 13
                            color: Theme.fgPrimaryContainer
                            visible: vMiniArt.status !== Image.Ready
                        }
                    }

                    Row {
                        visible: MediaService.hasPlayer && MediaService.isPlaying
                        Layout.alignment: Qt.AlignHCenter
                        spacing: 2
                        height: 12

                        Repeater {
                            model: 4
                            Item {
                                required property int index
                                width: 3; height: 12
                                Rectangle {
                                    anchors.bottom: parent.bottom
                                    anchors.left: parent.left
                                    anchors.right: parent.right
                                    readonly property real val: MediaService.bars[parent.index * 3 + 2] ?? 0
                                    height: Math.max(3, (val / 100.0) * 12)
                                    radius: 1
                                    color: parent.index % 2 === 0 ? Theme.primary : Theme.tertiary
                                }
                            }
                        }
                    }

                    Rectangle {
                        visible: MediaService.hasPlayer
                        Layout.alignment: Qt.AlignHCenter
                        implicitWidth: 26; implicitHeight: 26; radius: MediaService.isPlaying ? 9 : 13
                        color: MediaService.isPlaying ? Theme.primary : (vPlayMouse.containsMouse ? Theme.tonalHover : Theme.tonalMid)
                        Behavior on radius { NumberAnimation { duration: ShellState.animMs(130) } }
                        Text {
                            anchors.centerIn: parent
                            text: MediaService.isPlaying ? "󰏤" : "󰐊"
                            font.family: Theme.fontIcon
                            font.pixelSize: 13
                            color: MediaService.isPlaying ? Theme.contrastInk(Theme.primary) : Theme.primary
                        }
                        MouseArea { id: vPlayMouse; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: MediaService.playPause() }
                    }

                    // In-rail vertical Live Lyrics (flows top -> bottom inside barW, 0px screen intrusion)
                    Item {
                        id: vLyricSlot
                        visible: vbar.showSidebarLyrics && vbar.maxLyricH >= 52
                        Layout.alignment: Qt.AlignHCenter
                        Layout.topMargin: 3
                        readonly property int slotH: visible
                            ? Math.min(vbar.maxLyricH, Math.max(52, (vLyricLoader.item ? Math.ceil(vLyricLoader.item.implicitWidth) : 52) + 8))
                            : 0
                        implicitWidth: Math.min(24, vbar.barW - 10)
                        implicitHeight: slotH
                        clip: true

                        Behavior on implicitHeight { NumberAnimation { duration: ShellState.animMs(170); easing.type: Easing.OutCubic } }

                        Loader {
                            id: vLyricLoader
                            anchors.centerIn: parent
                            active: vLyricSlot.visible
                            rotation: 90
                            width: vLyricSlot.slotH
                            height: vLyricSlot.implicitWidth
                            sourceComponent: KaraokeLine {
                                anchors.centerIn: parent
                                singleLine: true
                                maxWidth: Math.max(46, vbar.maxLyricH - 8)
                                pixelSize: 11
                                text: MediaService.currentLyricLine
                                progress: MediaService.currentLineProgress
                                activeColor: Theme.primary
                                dimColor: Theme.fgSurface
                            }
                        }
                    }
                }
            }

            // ======================================================
            // BOTTOM SECTION: Focus + REC + Game + Updates + Tray + Controls
            // ======================================================
            ColumnLayout {
                id: botSec
                anchors.bottom: parent.bottom
                anchors.left: parent.left
                anchors.right: parent.right
                spacing: vbar.isPills ? 7 : 5

                // Active Pomodoro / Focus pill
                GlassPill {
                    visible: FocusService.activeOnBar
                    flat: !vbar.isPills
                    Layout.fillWidth: true
                    implicitHeight: vFocusCol.implicitHeight + 12
                    cornerRadius: vbar.pillRad
                    interactive: true
                    active: FocusService.running
                    accentColor: FocusService.phase === "focus" ? Theme.primary : Theme.tertiary

                    ColumnLayout {
                        id: vFocusCol
                        anchors.centerIn: parent
                        spacing: 1
                        Text { Layout.alignment: Qt.AlignHCenter; text: FocusService.phase === "focus" ? "󱎫" : "󰅶"; font.family: Theme.fontIcon; font.pixelSize: 13; color: FocusService.phase === "focus" ? Theme.primary : Theme.tertiary }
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
                    Layout.fillWidth: true
                    implicitHeight: vRecCol.implicitHeight + 12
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
                            width: 8; height: 8; radius: 4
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

                // Active Game Mode badge
                GlassPill {
                    visible: ShellState.gameMode
                    flat: !vbar.isPills
                    Layout.fillWidth: true
                    implicitHeight: vbar.subW
                    cornerRadius: vbar.pillRad
                    interactive: true
                    active: true
                    accentColor: Theme.tertiary

                    Text { anchors.centerIn: parent; text: "󰊗"; font.family: Theme.fontIcon; font.pixelSize: 15; color: Theme.tertiary }
                    MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: ShellState.toggleGameMode() }
                }

                // Multi-distro System Updates pill
                GlassPill {
                    visible: UpdateService.visibleOnBar
                    flat: !vbar.isPills
                    Layout.fillWidth: true
                    implicitHeight: vUpdCol.implicitHeight + 10
                    cornerRadius: vbar.pillRad
                    interactive: true

                    ColumnLayout {
                        id: vUpdCol
                        anchors.centerIn: parent
                        spacing: 1
                        Text { Layout.alignment: Qt.AlignHCenter; text: "󰏔"; font.family: Theme.fontIcon; font.pixelSize: 13; color: Theme.tertiary }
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
                                implicitWidth: 24; implicitHeight: 24

                                QsMenuAnchor {
                                    id: vTrayMenu
                                    anchor.window: vbar
                                    anchor.item: vTrayDelegate
                                    menu: vTrayDelegate.modelData.menu
                                }

                                Rectangle {
                                    anchors.fill: parent
                                    radius: Theme.rSm
                                    color: vTrayMouse.containsMouse ? Theme.tonalHigh : "transparent"
                                    Behavior on color { ColorAnimation { duration: 100 } }
                                }

                                TrayIcon {
                                    anchors.fill: parent
                                    trayItem: vTrayDelegate.modelData
                                    iconSize: 17
                                    hovered: vTrayMouse.containsMouse
                                }

                                MouseArea {
                                    id: vTrayMouse
                                    anchors.fill: parent
                                    hoverEnabled: true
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

                // Main bottom controls rail
                GlassPill {
                    flat: !vbar.isPills
                    Layout.fillWidth: true
                    implicitHeight: bottomCtrlCol.implicitHeight + (vbar.isPills ? 12 : 4)
                    cornerRadius: vbar.pillRad

                    ColumnLayout {
                        id: bottomCtrlCol
                        anchors.centerIn: parent
                        spacing: 4

                        // Laptop Battery indicator (hidden on Desktop PCs, supports 4 styles)
                        GlassPill {
                            visible: PowerService.showBatteryOnBar
                            flat: !vbar.isPills
                            interactive: true
                            Layout.alignment: Qt.AlignHCenter
                            implicitWidth: vbar.subW
                            implicitHeight: 38
                            cornerRadius: vbar.subRad

                            BatteryIndicator {
                                anchors.centerIn: parent
                                vertical: true
                                compact: true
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
                            implicitHeight: 40
                            cornerRadius: vbar.subRad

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
                            implicitHeight: 38
                            cornerRadius: vbar.subRad

                            ColumnLayout {
                                anchors.centerIn: parent
                                spacing: 0
                                Text { Layout.alignment: Qt.AlignHCenter; text: AudioService.volumeIcon; font.family: Theme.fontIcon; font.pixelSize: 14; color: AudioService.muted ? Theme.errorColor : ((ShellState.audioPopupOpen || ShellState.eqEnabled) ? Theme.fgPrimaryContainer : Theme.primary) }
                                Text { Layout.alignment: Qt.AlignHCenter; text: AudioService.muted ? "M" : (Math.round(AudioService.volume * 100) + "%"); font.family: Theme.fontMono; font.pixelSize: 9; font.bold: true; color: AudioService.muted ? Theme.errorColor : ((ShellState.audioPopupOpen || ShellState.eqEnabled) ? Theme.fgPrimaryContainer : Theme.fgSurface) }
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
                            cornerRadius: vbar.subRad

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
                            cornerRadius: vbar.subRad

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
                            cornerRadius: vbar.subRad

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
                            cornerRadius: vbar.subRad

                            Text { anchors.centerIn: parent; text: "󰘮"; font.family: Theme.fontIcon; font.pixelSize: 15; color: parent.active ? Theme.fgPrimaryContainer : Theme.fgSurface }
                            MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: ShellState.toggleControlCenter() }
                        }
                    }
                }
            }
        }
    }

    // =========================================================================
    // UNIFIED SINGLE-SURFACE DRAWERS (One Wayland surface + one live Kawase blur pass = 0.0px seam!)
    // =========================================================================
    Component {
        id: stdCcComp
        ControlCenter { screen: vbar.screen }
    }
    Component {
        id: sideCcComp
        IslandControlCenter { screen: vbar.screen }
    }
    Loader {
        id: vbarDrawerWinLoader
        active: vbar.hasActiveDrawer
        sourceComponent: PanelWindow {
            id: vDrawerWin
            screen: vbar.screen

            WlrLayershell.namespace: "quickshell-glass-drawer"
            WlrLayershell.layer: WlrLayer.Top
            WlrLayershell.keyboardFocus: WlrKeyboardFocus.OnDemand
            exclusionMode: ExclusionMode.Ignore

            anchors {
                top: true
                bottom: true
                left: true
                right: true
            }
            color: "transparent"

            readonly property Item activeDrawerItem: ccDrawerLoader.item || mediaDrawerLoader.item || audioDrawerLoader.item || sysDrawerLoader.item

            mask: Region {
                item: drawerMaskProxy
            }

            Item {
                id: drawerMaskProxy
                readonly property Item tgt: vDrawerWin.activeDrawerItem ? vDrawerWin.activeDrawerItem.hitTarget : null
                x: tgt ? tgt.x : 0
                y: tgt ? tgt.y : 0
                width: tgt ? tgt.width : 0
                height: tgt ? tgt.height : 0
            }

            Loader {
                id: ccDrawerLoader
                anchors.fill: parent
                z: 5
                active: vbar.isThisScreenActive && ShellState.controlCenterVisible
                sourceComponent: ShellState.useSideControlCenter ? sideCcComp : stdCcComp
            }
            Loader {
                id: mediaDrawerLoader
                anchors.fill: parent
                z: 5
                active: vbar.isThisScreenActive && ShellState.mediaPopupVisible
                sourceComponent: MediaPopup { screen: vbar.screen }
            }
            Loader {
                id: audioDrawerLoader
                anchors.fill: parent
                z: 5
                active: vbar.isThisScreenActive && ShellState.audioPopupVisible
                sourceComponent: AudioPopup { screen: vbar.screen }
            }
            Loader {
                id: sysDrawerLoader
                anchors.fill: parent
                z: 5
                active: vbar.isThisScreenActive && ShellState.sysMonVisible
                sourceComponent: SystemMonitorPopup { screen: vbar.screen }
            }
        }
    }
}
