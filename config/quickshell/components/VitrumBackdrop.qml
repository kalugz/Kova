import QtQuick
import Quickshell
import Quickshell.Wayland
import Quickshell.Hyprland
import "../services"

// Cropped, mipmap-accelerated screen backdrop provider for Vitrum's Snell Refraction GLSL shader.
// Uses persistent Hyprland.toplevels delegates so dragging a window NEVER recreates ScreencopyView
// (eliminates black frame flicker completely!) and hides any delegate until scView.hasContent is true.
Item {
    id: bd

    required property var screen
    property bool active: true
    property bool captureWindows: false
    property bool liveStreaming: false
    property int refreshMs: 360
    // Wallpaper-only backdrops (e.g. full-screen DesktopWidgets) use 0.5x FBO (75% less RAM/VRAM,
    // visually identical through Gaussian glass blur); live window-capturing strips stay 1.0x crisp!
    property real textureScale: captureWindows ? 1.0 : 0.5

    // Monitor-local screen region to capture (cropped to keep VRAM tiny!)
    property real regionX: 0
    property real regionY: 0
    property real regionW: screenW
    property real regionH: screenH

    readonly property real screenW: (screen && screen.width > 0) ? screen.width : 1920
    readonly property real screenH: (screen && screen.height > 0) ? screen.height : 1080

    readonly property real clampedX: Math.max(0, Math.min(screenW - 2, Math.floor(regionX)))
    readonly property real clampedY: Math.max(0, Math.min(screenH - 2, Math.floor(regionY)))
    readonly property real clampedW: Math.max(2, Math.min(screenW - clampedX, Math.ceil(regionW)))
    readonly property real clampedH: Math.max(2, Math.min(screenH - clampedY, Math.ceil(regionH)))

    readonly property bool isPrism: ShellState.glassMode === "prism"
    readonly property bool enabled: active && isPrism && !ShellState.gameMode
    readonly property bool effectiveCapture: captureWindows && (!liveStreaming || ShellState.liveWindowRefraction)
    readonly property alias texture: backdropSource
    readonly property size srcSize: Qt.size(clampedW, clampedH)
    property bool bakedOnce: false
    readonly property bool ready: enabled && bakedOnce && wallImg.status === Image.Ready
    readonly property string screenWallpaper: ShellState.wallpaperForScreen(bd.screen ? bd.screen.name : "")

    // Resolve Hyprland monitor global origin & active workspace
    readonly property var hyprMon: {
        if (!screen || !Hyprland.monitors) return null;
        const ms = Hyprland.monitors.values;
        for (let i = 0; i < ms.length; i++) {
            if (ms[i] && ms[i].name === screen.name) return ms[i];
        }
        return null;
    }
    readonly property real monX: (hyprMon && hyprMon.lastIpcObject && hyprMon.lastIpcObject.x !== undefined)
        ? Number(hyprMon.lastIpcObject.x)
        : (hyprMon && hyprMon.x !== undefined ? Number(hyprMon.x) : 0)
    readonly property real monY: (hyprMon && hyprMon.lastIpcObject && hyprMon.lastIpcObject.y !== undefined)
        ? Number(hyprMon.lastIpcObject.y)
        : (hyprMon && hyprMon.y !== undefined ? Number(hyprMon.y) : 0)
    readonly property int activeWsId: (hyprMon && hyprMon.activeWorkspace) ? hyprMon.activeWorkspace.id : -1

    // Lightweight boolean check: does ANY active-workspace window currently overlap this strip?
    readonly property bool hasOverlap: {
        if (!enabled || !effectiveCapture || activeWsId < 0 || !Hyprland.toplevels) return false;
        const raw = Hyprland.toplevels.values;
        const rx0 = clampedX;
        const ry0 = clampedY;
        const rx1 = clampedX + clampedW;
        const ry1 = clampedY + clampedH;

        for (let i = 0; i < raw.length; i++) {
            const t = raw[i];
            if (!t || !t.wayland) continue;
            const ipc = t.lastIpcObject || {};
            if (ipc.hidden) continue;
            const wsId = t.workspace ? t.workspace.id : (ipc.workspace ? ipc.workspace.id : -999);
            if (wsId !== activeWsId) continue;
            if (!ipc.at || !ipc.size || ipc.size[0] <= 0 || ipc.size[1] <= 0) continue;

            const lx = Number(ipc.at[0]) - monX;
            const ly = Number(ipc.at[1]) - monY;
            const lw = Number(ipc.size[0]);
            const lh = Number(ipc.size[1]);

            if (lx + lw > rx0 && lx < rx1 && ly + lh > ry0 && ly < ry1) return true;
        }
        return false;
    }

    // Active real-time live FBO ONLY when liveStreaming is on AND a window actually overlaps the glass
    readonly property bool isStreamingLive: enabled && effectiveCapture && liveStreaming && hasOverlap

    function captureAllWindows() {
        if (!enabled || !effectiveCapture || isStreamingLive) return;
        for (let i = 0; i < winRepeater.count; i++) {
            const item = winRepeater.itemAt(i);
            if (item && item.grabNow) item.grabNow();
        }
        bakeTimer.restart();
    }

    function scheduleBake() {
        if (!enabled) return;
        bakeTimer.restart();
    }

    visible: true
    width: 0
    height: 0

    Component.onCompleted: {
        if (enabled) {
            if (effectiveCapture && !isStreamingLive) Qt.callLater(captureAllWindows);
            else scheduleBake();
        }
    }

    onEnabledChanged: {
        if (enabled) {
            if (effectiveCapture && !isStreamingLive) captureAllWindows();
            else scheduleBake();
        }
    }
    onEffectiveCaptureChanged: scheduleBake()
    onScreenWChanged: scheduleBake()
    onScreenHChanged: scheduleBake()
    onMonXChanged: scheduleBake()
    onMonYChanged: scheduleBake()
    onClampedXChanged: scheduleBake()
    onClampedYChanged: scheduleBake()
    onClampedWChanged: scheduleBake()
    onClampedHChanged: scheduleBake()
    onHasOverlapChanged: {
        if (!enabled) return;
        if (!hasOverlap) {
            scheduleBake();
        } else if (effectiveCapture && !isStreamingLive) {
            Qt.callLater(captureAllWindows);
        }
    }
    onIsStreamingLiveChanged: {
        if (isStreamingLive) {
            bakedOnce = true;
        } else if (enabled) {
            Qt.callLater(() => {
                if (bd.enabled && !bd.isStreamingLive) {
                    backdropSource.scheduleUpdate();
                }
            });
            scheduleBake();
        }
    }

    Connections {
        target: ShellState
        function onCurrentWallpaperChanged() {
            bd.scheduleBake();
        }
        function onMonitorWallpapersJsonChanged() {
            bd.scheduleBake();
        }
    }

    Timer {
        id: bakeTimer
        interval: 45
        repeat: false
        onTriggered: {
            if (!bd.enabled) return;
            backdropSource.scheduleUpdate();
            bd.bakedOnce = true;
        }
    }

    Timer {
        id: winRefreshTimer
        interval: bd.refreshMs
        repeat: true
        running: bd.enabled && bd.effectiveCapture && !bd.liveStreaming && bd.hasOverlap
        onTriggered: bd.captureAllWindows()
    }

    // Offscreen compositing scene matching screen coordinates 1:1
    Item {
        id: scene
        width: bd.clampedW
        height: bd.clampedH
        clip: true
        visible: bd.enabled

        Rectangle {
            anchors.fill: parent
            color: Theme.surface
        }

        // Layer 0: Exact monitor wallpaper crop (decoded at 0.5x, uncached, cleared when disabled -> 75% less RAM!)
        Image {
            id: wallImg
            x: -bd.clampedX
            y: -bd.clampedY
            width: bd.screenW
            height: bd.screenH
            source: (bd.enabled && bd.screenWallpaper) ? ("file://" + bd.screenWallpaper) : ""
            fillMode: Image.PreserveAspectCrop
            asynchronous: true
            cache: true
            smooth: true
            sourceSize.width: Math.max(2, Math.round(bd.screenW * 0.5))
            sourceSize.height: Math.max(2, Math.round(bd.screenH * 0.5))

            onStatusChanged: {
                if (status === Image.Ready) {
                    bd.scheduleBake();
                }
            }
        }

        // Layer 1: Persistent Hyprland.toplevels delegates (NEVER destroyed/recreated while dragging!)
        Repeater {
            id: winRepeater
            model: (bd.enabled && bd.effectiveCapture) ? Hyprland.toplevels : null

            Item {
                id: winWrap
                required property var modelData

                readonly property var ipc: (modelData && modelData.lastIpcObject) ? modelData.lastIpcObject : ({})
                readonly property int wsId: modelData
                    ? (modelData.workspace ? modelData.workspace.id : (ipc.workspace ? ipc.workspace.id : -999))
                    : -999
                readonly property bool hasGeo: !!(ipc.at && ipc.size && ipc.size[0] > 0 && ipc.size[1] > 0)
                readonly property real lx: hasGeo ? (Number(ipc.at[0]) - bd.monX) : -99999
                readonly property real ly: hasGeo ? (Number(ipc.at[1]) - bd.monY) : -99999
                readonly property real lw: hasGeo ? Number(ipc.size[0]) : 0
                readonly property real lh: hasGeo ? Number(ipc.size[1]) : 0

                readonly property bool isOverlapping: bd.enabled
                    && bd.effectiveCapture
                    && modelData !== null
                    && modelData.wayland !== null
                    && !ipc.hidden
                    && wsId === bd.activeWsId
                    && hasGeo
                    && (lx + lw > bd.clampedX && lx < bd.clampedX + bd.clampedW)
                    && (ly + lh > bd.clampedY && ly < bd.clampedY + bd.clampedH)

                readonly property bool isFloating: !!ipc.floating
                readonly property bool isAct: (modelData && modelData.wayland) ? !!modelData.wayland.activated : false
                readonly property int hist: (ipc.focusHistoryID !== undefined && ipc.focusHistoryID !== null) ? Number(ipc.focusHistoryID) : 50

                x: lx - bd.clampedX
                y: ly - bd.clampedY
                width: lw
                height: lh
                z: (isFloating ? 100 : 0) + (isAct ? 50 : Math.max(0, 40 - hist)) + 1
                // Keep item visible when overlapping so ScreencopyView stays active in Qt Scene Graph,
                // while keeping scView visually transparent until hasContent is true (ZERO black flash!).
                visible: isOverlapping

                function grabNow() {
                    if (isOverlapping && scView.captureSource && !bd.isStreamingLive) {
                        scView.captureFrame();
                    }
                }

                onIsOverlappingChanged: {
                    if (isOverlapping && !bd.isStreamingLive && scView.captureSource) {
                        Qt.callLater(() => {
                            if (winWrap.isOverlapping && !bd.isStreamingLive && scView.captureSource) {
                                scView.captureFrame();
                            }
                        });
                    }
                }

                ScreencopyView {
                    id: scView
                    anchors.fill: parent
                    opacity: hasContent ? 1.0 : 0.004
                    captureSource: winWrap.isOverlapping ? winWrap.modelData.wayland : null
                    live: winWrap.isOverlapping && bd.isStreamingLive
                    onHasContentChanged: {
                        if (hasContent && !bd.isStreamingLive) bd.scheduleBake();
                    }
                }
            }
        }
    }

    ShaderEffectSource {
        id: backdropSource
        sourceItem: bd.enabled ? scene : null
        textureSize: Qt.size(
            Math.max(2, Math.round(bd.clampedW * bd.textureScale)),
            Math.max(2, Math.round(bd.clampedH * bd.textureScale))
        )
        hideSource: true
        live: bd.isStreamingLive
        mipmap: true
        smooth: true
        visible: false
    }
}
