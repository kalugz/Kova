import QtQuick
import "../services"

// Kova Sculpted Edge Bar — Zero-Shader Full-Width Monolithic C1 Concave Bar + Screen Frame Corners
// Pure borderless fill matching CrownSurface so attached drawers fuse with zero hairline cut.
Item {
    id: root

    property real wingHeight: 38
    property real crownHeight: 48
    property real crownHalfWidth: 160
    property real flareWidth: 28
    property real frameRadius: 16
    property bool hasCrown: true
    property real cutoutStart: 0
    property real cutoutEnd: 0
    property bool flipY: false

    property real smoothHasCrown: hasCrown ? 1.0 : 0.0
    Behavior on smoothHasCrown { NumberAnimation { duration: ShellState.animMs(160); easing.type: Easing.OutExpo } }

    property real smoothCrownHalfW: crownHalfWidth
    Behavior on smoothCrownHalfW { NumberAnimation { duration: ShellState.animMs(170); easing.type: Easing.OutExpo } }

    Loader {
        id: barCanvasLoader
        active: root.visible && root.width > 16 && root.height > 8
        anchors.fill: parent
        z: -1

        sourceComponent: Canvas {
            anchors.fill: parent

            readonly property color cFill: Theme.panelBg
            readonly property bool flipFlag: root.flipY
            readonly property real wH: root.wingHeight
            readonly property real cH: root.wingHeight + (root.crownHeight - root.wingHeight) * root.smoothHasCrown
            readonly property real halfW: root.smoothCrownHalfW
            readonly property real fW: root.flareWidth
            readonly property real fR: Math.max(0, Math.min(22, root.frameRadius))
            readonly property real cutS: root.cutoutStart
            readonly property real cutE: root.cutoutEnd

            onWidthChanged: requestPaint()
            onHeightChanged: requestPaint()
            onCFillChanged: requestPaint()
            onFlipFlagChanged: requestPaint()
            onWHChanged: requestPaint()
            onCHChanged: requestPaint()
            onHalfWChanged: requestPaint()
            onFWChanged: requestPaint()
            onFRChanged: requestPaint()
            onCutSChanged: requestPaint()
            onCutEChanged: requestPaint()
            Component.onCompleted: requestPaint()

            onPaint: {
                const ctx = getContext("2d");
                ctx.clearRect(0, 0, width, height);
                if (width <= 16 || height <= 8) return;

                const w = width;
                const h = height;
                const cx = w * 0.5;
                const hw = Math.max(20, Math.min(cx - fW - fR - 4, halfW));
                const lx0 = cx - hw - fW;
                const lx1 = cx - hw;
                const rx0 = cx + hw;
                const rx1 = cx + hw + fW;

                // Suppress outer screen-frame corner fillet if a corner-attached drawer is fused at that edge
                const rL = (cutS <= 2 && cutE > 10) ? 0 : fR;
                const rR = (cutE >= w - 2 && cutE > cutS + 10) ? 0 : fR;

                ctx.save();
                if (flipFlag) {
                    ctx.translate(0, h);
                    ctx.scale(1, -1);
                }

                // Borderless monolithic sculpted bar + concave screen-frame outer corners
                ctx.beginPath();
                ctx.moveTo(0, 0);
                ctx.lineTo(w, 0);
                if (rR > 0.5) {
                    ctx.lineTo(w, wH + rR);
                    ctx.arc(w - rR, wH + rR, rR, 0, -Math.PI * 0.5, true);
                } else {
                    ctx.lineTo(w, wH);
                }
                ctx.lineTo(rx1, wH);
                ctx.bezierCurveTo(rx1 - fW / 3.0, wH, rx0 + fW / 3.0, cH, rx0, cH);
                ctx.lineTo(lx1, cH);
                ctx.bezierCurveTo(lx1 - fW / 3.0, cH, lx0 + fW / 3.0, wH, lx0, wH);
                if (rL > 0.5) {
                    ctx.lineTo(rL, wH);
                    ctx.arc(rL, wH + rL, rL, -Math.PI * 0.5, Math.PI, true);
                } else {
                    ctx.lineTo(0, wH);
                }
                ctx.closePath();

                ctx.fillStyle = cFill;
                ctx.fill();
                ctx.restore();
            }
        }
    }
}
