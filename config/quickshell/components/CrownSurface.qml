import QtQuick
import "../services"

// Kova Sculpted Edge Surface — Zero-Shader 4-Edge Concave Inverted-Fillet Drawer
// Pure 2D Canvas rendering C1 concave shoulders that fuse seamlessly into ANY bar edge
// ("top" | "bottom" | "left" | "right") with ZERO hairline borders and ZERO overlap seams.
Item {
    id: root

    property string attachEdge: "top" // "top" | "bottom" | "left" | "right"
    property bool attachStart: false  // flush to start screen edge (Left for horiz, Top for vert)
    property bool attachEnd: false    // flush to end screen edge (Right for horiz, Bottom for vert)
    property real wingRadius: 18
    property real outerRadius: Theme.rXl
    property real bottomRadius: outerRadius

    // Retained compatibility properties
    property var backdrop: null
    property Item coordRoot: null
    property real rootScreenX: 0
    property real rootScreenY: 0
    property real screenX: 0
    property real screenY: 0
    property bool attachLeft: false
    property bool attachRight: false
    property bool flipY: false
    property bool interactive: false
    property bool active: false
    property bool dropShadow: true
    property real shadowPad: 10
    property color accentColor: Theme.primary

    readonly property bool isSolid: Theme.isSolid
    readonly property string effEdge: (attachEdge === "top" && flipY) ? "bottom" : attachEdge
    readonly property bool effStart: attachStart || ((effEdge === "top" || effEdge === "bottom") && attachLeft)
    readonly property bool effEnd: attachEnd || ((effEdge === "top" || effEdge === "bottom") && attachRight)
    readonly property point resolvedScreenPos: Qt.point(screenX, screenY)

    function triggerRipple(rx, ry) {}

    Loader {
        id: crownCanvasLoader
        active: root.visible && root.width > 6 && root.height > 6
        anchors.fill: parent
        z: -1

        sourceComponent: Canvas {
            id: crownCanvas
            anchors.fill: parent

            readonly property color cFill: root.active
                ? Qt.rgba(Theme.primaryContainer.r, Theme.primaryContainer.g, Theme.primaryContainer.b,
                    root.isSolid ? 0.99 : Math.min(0.92, Theme.surfaceAlpha + 0.08))
                : Theme.panelBg
            readonly property string edge: root.effEdge
            readonly property bool attS: root.effStart
            readonly property bool attE: root.effEnd
            readonly property real wRad: root.wingRadius
            readonly property real oRad: root.bottomRadius

            onWidthChanged: requestPaint()
            onHeightChanged: requestPaint()
            onCFillChanged: requestPaint()
            onEdgeChanged: requestPaint()
            onAttSChanged: requestPaint()
            onAttEChanged: requestPaint()
            onWRadChanged: requestPaint()
            onORadChanged: requestPaint()
            Component.onCompleted: requestPaint()

            onPaint: {
                const ctx = getContext("2d");
                ctx.clearRect(0, 0, width, height);
                if (width <= 6 || height <= 6) return;

                const w = width;
                const h = height;
                const isVert = (edge === "left" || edge === "right");
                // Canonical coordinates: LW runs along the attached bar edge, LH extends outward into the screen
                const LW = isVert ? h : w;
                const LH = isVert ? w : h;

                const wing = Math.max(2, Math.min(wRad, LH * 0.48, LW * 0.30));
                const ws = attS ? 0 : wing;
                const we = attE ? 0 : wing;
                const bodySpan = Math.max(4, LW - ws - we);
                const br = Math.max(2, Math.min(oRad, LH - wing - 0.5, bodySpan * 0.48));
                const brS = attS ? 0 : br;
                const brE = attE ? 0 : br;

                ctx.save();
                if (edge === "bottom") {
                    ctx.translate(0, h);
                    ctx.scale(1, -1);
                } else if (edge === "left") {
                    // Maps canonical (u, v) -> screen (v, u)
                    ctx.rotate(Math.PI * 0.5);
                    ctx.scale(1, -1);
                } else if (edge === "right") {
                    // Maps canonical (u, v) -> screen (w - v, u)
                    ctx.translate(w, 0);
                    ctx.rotate(Math.PI * 0.5);
                }

                // Pure borderless monolithic silhouette (zero hairline strokes -> seamless bar fusion)
                ctx.beginPath();
                ctx.moveTo(0, 0);
                if (!attS) {
                    ctx.arc(0, ws, ws, -Math.PI * 0.5, 0, false);
                    ctx.lineTo(ws, LH - brS);
                    ctx.arc(ws + brS, LH - brS, brS, Math.PI, Math.PI * 0.5, true);
                } else {
                    ctx.lineTo(0, LH);
                }
                if (!attE) {
                    ctx.lineTo(LW - we - brE, LH);
                    ctx.arc(LW - we - brE, LH - brE, brE, Math.PI * 0.5, 0, true);
                    ctx.lineTo(LW - we, we);
                    ctx.arc(LW, we, we, Math.PI, Math.PI * 1.5, false);
                } else {
                    ctx.lineTo(LW, LH);
                    ctx.lineTo(LW, 0);
                }
                ctx.closePath();

                ctx.fillStyle = cFill;
                ctx.fill();
                ctx.restore();
            }
        }
    }
}
