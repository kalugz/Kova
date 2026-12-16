import QtQuick
import Quickshell
import Quickshell.Wayland
import Quickshell.Hyprland
import "../services"

// Cropped, mipmap-accelerated screen backdrop provider for Vitrum's Snell Refraction GLSL shader.
// - captureWindows: false -> static mipmapped wallpaper region (0% idle GPU, updates on wallpaper change)
// - captureWindows: true  -> composites wallpaper + active-workspace windows via throttled ScreencopyView
//                            snapshots ONLY while `active` is true (0% GPU when hidden/closed).
Item {
    id: bd

    required property var screen
    property bool active: true
    property bool captureWindows: false
    property int refreshMs: 360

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
    readonly property bool enabled: active && isPrism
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

    // Collect active-workspace windows overlapping this backdrop region (only when captureWindows && enabled)
    readonly property var overlappingWindows: {
        if (!enabled || !captureWindows || activeWsId < 0 || !Hyprland.toplevels) return [];
        const raw = Hyprland.toplevels.values;
        const out = [];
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

            // Bounding-box overlap test against cropped backdrop region
            if (lx + lw <= rx0 || lx >= rx1 || ly + lh <= ry0 || ly >= ry1) continue;

            const isFloating = !!ipc.floating;
            const isActive = t.wayland ? !!t.wayland.activated : false;
            out.push({
                wayland: t.wayland,
                lx: lx,
                ly: ly,
                lw: lw,
                lh: lh,
                zOrder: (isFloating ? 10 : 0) + (isActive ? 5 : 0)
            });
        }
        out.sort((a, b) => a.zOrder - b.zOrder);
        return out;
    }

    function captureAllWindows() {
        if (!enabled || !captureWindows) return;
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
            if (captureWindows) Qt.callLater(captureAllWindows);
            else scheduleBake();
        }
    }

    onEnabledChanged: {
        if (enabled) {
            if (captureWindows) captureAllWindows();
            else scheduleBake();
        }
    }
    onClampedXChanged: scheduleBake()
    onClampedYChanged: scheduleBake()
    onClampedWChanged: scheduleBake()
    onClampedHChanged: scheduleBake()
    onOverlappingWindowsChanged: {
        if (enabled && captureWindows) {
            Qt.callLater(captureAllWindows);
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

    // Debounced FBO bake (single GPU pass per update, never 240Hz!)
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

    // Gentle window snapshot refresh ONLY while popup/dock is open over windows
    Timer {
        id: winRefreshTimer
        interval: bd.refreshMs
        repeat: true
        running: bd.enabled && bd.captureWindows && bd.overlappingWindows.length > 0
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

        // Layer 0: Exact monitor wallpaper crop (matches awww PreserveAspectCrop 1:1)
        Image {
            id: wallImg
            x: -bd.clampedX
            y: -bd.clampedY
            width: bd.screenW
            height: bd.screenH
            source: bd.screenWallpaper ? ("file://" + bd.screenWallpaper) : ""
            fillMode: Image.PreserveAspectCrop
            asynchronous: true
            cache: true
            smooth: true
            sourceSize.width: Math.round(bd.screenW)
            sourceSize.height: Math.round(bd.screenH)

            onStatusChanged: {
                if (status === Image.Ready) {
                    bd.scheduleBake();
                }
            }
        }

        // Layer 1: Active-workspace windows overlapping this cropped region (only when captureWindows)
        Repeater {
            id: winRepeater
            model: bd.overlappingWindows

            Item {
                id: winWrap
                required property var modelData
                x: modelData.lx - bd.clampedX
                y: modelData.ly - bd.clampedY
                width: modelData.lw
                height: modelData.lh
                z: modelData.zOrder + 1

                function grabNow() {
                    if (scView.captureSource) {
                        scView.captureFrame();
                    }
                }

                ScreencopyView {
                    id: scView
                    anchors.fill: parent
                    captureSource: winWrap.modelData.wayland
                    live: false
                    onHasContentChanged: {
                        if (hasContent) bd.scheduleBake();
                    }
                    Component.onCompleted: {
                        if (captureSource) {
                            Qt.callLater(() => {
                                if (scView.captureSource) scView.captureFrame();
                            });
                        }
                    }
                }
            }
        }
    }

    // Hardware-mipmapped FBO snapshot consumed by vitrum_refract.frag.qsb
    ShaderEffectSource {
        id: backdropSource
        sourceItem: bd.enabled ? scene : null
        hideSource: true
        live: false
        mipmap: true
        smooth: true
        visible: false
    }
}
