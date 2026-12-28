import QtQuick

// Material 3 Expressive Scalloped Medallion / Flower Mask (painted once per size/color change — 0% idle GPU)
Canvas {
    id: scallop

    property int lobes: 12
    property real scallopDepth: 0.13
    property color fillColor: "#ffffff"
    property color strokeColor: "transparent"
    property real strokeWidth: 0

    antialiasing: true
    renderStrategy: Canvas.Threaded

    onWidthChanged: requestPaint()
    onHeightChanged: requestPaint()
    onFillColorChanged: requestPaint()
    onStrokeColorChanged: requestPaint()
    onStrokeWidthChanged: requestPaint()
    onLobesChanged: requestPaint()
    onScallopDepthChanged: requestPaint()

    onPaint: {
        const ctx = getContext("2d");
        ctx.reset();
        const w = width;
        const h = height;
        if (w <= 2 || h <= 2) return;

        const cx = w * 0.5;
        const cy = h * 0.5;
        const pad = Math.max(2, strokeWidth + 1.5);
        const maxR = Math.min(cx, cy) - pad;
        if (maxR <= 2) return;

        const n = Math.max(6, lobes);
        const amp = Math.max(0.02, Math.min(0.24, scallopDepth)) * 0.5;
        const steps = n * 16;

        ctx.beginPath();
        for (let i = 0; i <= steps; i++) {
            const theta = (i / steps) * Math.PI * 2.0;
            const r = maxR * ((1.0 - amp) + amp * Math.cos(n * theta));
            const px = cx + r * Math.cos(theta);
            const py = cy + r * Math.sin(theta);
            if (i === 0) ctx.moveTo(px, py);
            else ctx.lineTo(px, py);
        }
        ctx.closePath();

        if (fillColor.a > 0.001) {
            ctx.fillStyle = fillColor;
            ctx.fill();
        }
        if (strokeWidth > 0 && strokeColor.a > 0.001) {
            ctx.lineWidth = strokeWidth;
            ctx.strokeStyle = strokeColor;
            ctx.stroke();
        }
    }
}
