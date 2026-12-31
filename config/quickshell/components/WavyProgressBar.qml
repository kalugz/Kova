import QtQuick
import "../services"

// Android 13+ / Material 3 Expressive animated wavy ("squiggly") media progress bar.
// Faithfully models AOSP SquigglyProgress:
//  - Smoothly scrolling sinusoidal active track while playing
//  - Graceful amplitude flatten/bloom transition on pause/play
//  - Cosine taper into center line near start and before the vertical pill thumb
//  - M3 Expressive split-track gap + vertical pill handle + end-stop dot
//  - Zero idle CPU/GPU when hidden, paused, or in Game Mode
Item {
    id: root

    property real value: 0.0              // 0.0 .. 1.0
    property bool playing: false
    property bool interactive: true
    property color activeColor: Theme.primary
    property color trackColor: Qt.rgba(Theme.fgSurface.r, Theme.fgSurface.g, Theme.fgSurface.b, Theme.isDark ? 0.22 : 0.18)
    property real waveLength: 26.0
    property real maxAmplitude: 3.5

    signal seekRequested(real fraction)

    implicitHeight: 22

    readonly property bool hovered: seekMouse.containsMouse
    readonly property bool pressed: seekMouse.pressed
    readonly property bool shouldAnimateWave: visible && playing && !ShellState.gameMode && ShellState.animSpeed !== "instant"

    property real dragValue: 0.0
    readonly property real displayRatio: Math.min(1.0, Math.max(0.0, pressed ? dragValue : value))

    // Smooth amplitude transition: blooms on play, eases slightly during drag, flattens to straight line on pause
    property real waveAmp: (playing && !ShellState.gameMode)
        ? (pressed ? maxAmplitude * 0.55 : maxAmplitude)
        : 0.0
    Behavior on waveAmp {
        NumberAnimation {
            duration: ShellState.animMs(320)
            easing.type: Easing.OutCubic
        }
    }

    // Smooth continuous phase scroll (zero work when paused / hidden / Game Mode)
    property real phase: 0.0
    NumberAnimation on phase {
        from: 0.0
        to: Math.PI * 2.0
        duration: 1350
        loops: Animation.Infinite
        running: root.shouldAnimateWave
    }

    // Track thickness & thumb gap adapt subtly on hover/press
    property real strokeW: (hovered || pressed) ? 4.0 : 3.4
    Behavior on strokeW { NumberAnimation { duration: ShellState.animMs(110); easing.type: Easing.OutCubic } }

    property real gapHalf: (hovered || pressed) ? 6.5 : 5.0
    Behavior on gapHalf { NumberAnimation { duration: ShellState.animMs(110); easing.type: Easing.OutCubic } }

    readonly property real thumbW: pressed ? 5.0 : 4.0
    readonly property real thumbX: Math.max(thumbW * 0.5, Math.min(width - thumbW * 0.5, displayRatio * width))

    onPhaseChanged: if (visible) waveCanvas.requestPaint()
    onWaveAmpChanged: if (visible) waveCanvas.requestPaint()
    onDisplayRatioChanged: if (visible) waveCanvas.requestPaint()
    onStrokeWChanged: if (visible) waveCanvas.requestPaint()
    onGapHalfChanged: if (visible) waveCanvas.requestPaint()
    onActiveColorChanged: if (visible) waveCanvas.requestPaint()
    onTrackColorChanged: if (visible) waveCanvas.requestPaint()
    onWidthChanged: if (visible) waveCanvas.requestPaint()
    onHeightChanged: if (visible) waveCanvas.requestPaint()
    onVisibleChanged: if (visible) waveCanvas.requestPaint()

    Canvas {
        id: waveCanvas
        anchors.fill: parent
        antialiasing: true
        renderStrategy: Canvas.Cooperative

        onPaint: {
            const ctx = getContext("2d");
            const w = width;
            const h = height;
            if (w <= 2 || h <= 2) return;

            ctx.clearRect(0, 0, w, h);

            const cy = h * 0.5;
            const sw = root.strokeW;
            const padX = sw * 0.5 + 1.0;
            const tx = root.thumbX;
            const gap = root.gapHalf;

            // 1. Right inactive straight track
            const rightStart = tx + gap;
            const rightEnd = w - padX;
            if (rightEnd - rightStart > 1.0) {
                ctx.beginPath();
                ctx.strokeStyle = root.trackColor;
                ctx.lineWidth = sw;
                ctx.lineCap = "round";
                ctx.moveTo(rightStart, cy);
                ctx.lineTo(rightEnd, cy);
                ctx.stroke();

                // M3 Expressive end-stop indicator dot
                if (rightEnd - rightStart > 14.0) {
                    ctx.beginPath();
                    ctx.fillStyle = Qt.rgba(root.activeColor.r, root.activeColor.g, root.activeColor.b, 0.72);
                    ctx.arc(rightEnd, cy, sw * 0.48, 0, Math.PI * 2);
                    ctx.fill();
                }
            }

            // 2. Left active wavy ("squiggly") track with smooth AOSP start/end taper
            const leftStart = padX;
            const leftEnd = tx - gap;
            const span = leftEnd - leftStart;
            if (span > 1.0) {
                const amp = root.waveAmp;
                const wl = Math.max(12.0, root.waveLength);
                const k = (Math.PI * 2.0) / wl;
                const ph = root.phase;
                const startTaper = Math.min(8.0, span * 0.25);
                const endTaper = Math.min(18.0, span * 0.45);

                ctx.beginPath();
                ctx.strokeStyle = root.activeColor;
                ctx.lineWidth = sw;
                ctx.lineCap = "round";
                ctx.lineJoin = "round";

                if (amp < 0.08) {
                    // Perfectly flat straight line when paused
                    ctx.moveTo(leftStart, cy);
                    ctx.lineTo(leftEnd, cy);
                } else {
                    const step = 1.5;
                    let first = true;
                    for (let x = leftStart; x <= leftEnd; x += step) {
                        const dStart = x - leftStart;
                        const dEnd = leftEnd - x;
                        let env = 1.0;
                        if (startTaper > 0.01 && dStart < startTaper) {
                            const t = dStart / startTaper;
                            env *= 0.5 * (1.0 - Math.cos(Math.PI * t));
                        }
                        if (endTaper > 0.01 && dEnd < endTaper) {
                            const t = dEnd / endTaper;
                            env *= 0.5 * (1.0 - Math.cos(Math.PI * t));
                        }
                        const y = cy + Math.sin(x * k - ph) * amp * env;
                        if (first) {
                            ctx.moveTo(x, y);
                            first = false;
                        } else {
                            ctx.lineTo(x, y);
                        }
                    }
                    // Ensure clean endpoint exactly at leftEnd on centerline
                    ctx.lineTo(leftEnd, cy);
                }
                ctx.stroke();
            }
        }
    }

    // M3 Expressive Vertical Pill Handle
    Rectangle {
        id: thumbPill
        anchors.verticalCenter: parent.verticalCenter
        x: Math.round(root.thumbX - width * 0.5)
        width: root.thumbW
        height: root.pressed ? 20 : (root.hovered ? 18 : 15)
        radius: width * 0.5
        color: root.activeColor
        Behavior on height { NumberAnimation { duration: ShellState.animMs(120); easing.type: Easing.OutCubic } }
        Behavior on width  { NumberAnimation { duration: ShellState.animMs(120); easing.type: Easing.OutCubic } }
    }

    MouseArea {
        id: seekMouse
        anchors.fill: parent
        hoverEnabled: true
        enabled: root.interactive
        cursorShape: enabled ? Qt.PointingHandCursor : Qt.ArrowCursor

        function emitSeek(mx) {
            const frac = Math.min(1.0, Math.max(0.0, mx / Math.max(1, width)));
            root.dragValue = frac;
            root.seekRequested(frac);
        }

        onPressed: mouse => emitSeek(mouse.x)
        onPositionChanged: mouse => { if (pressed) emitSeek(mouse.x); }
    }
}
