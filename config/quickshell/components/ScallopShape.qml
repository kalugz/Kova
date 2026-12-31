import QtQuick

// Material 3 Expressive Scalloped Surface (painted once per size/color change — 0% idle GPU)
// - Square / near-square (|w - h| <= 24 or !fitBounds): iconic circular M3 Flower medallion
// - Wide / rectangular (fitBounds && |w - h| > 24): uniform arc-length scalloped rounded-rectangle
//   so petals are evenly spaced around the whole perimeter and corner text is never cut off!
Canvas {
    id: scallop

    property int lobes: 12
    property real scallopDepth: 0.13
    property bool fitBounds: false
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
    onFitBoundsChanged: requestPaint()

    onPaint: {
        const ctx = getContext("2d");
        ctx.reset();
        const w = width;
        const h = height;
        if (w <= 4 || h <= 4) return;

        const pad = Math.max(2, strokeWidth + 1.5);
        const useRectScallop = fitBounds && Math.abs(w - h) > 24;

        ctx.beginPath();

        if (!useRectScallop) {
            // Circular M3 Expressive Flower Medallion
            const cx = w * 0.5;
            const cy = h * 0.5;
            const maxR = Math.min(cx, cy) - pad;
            if (maxR <= 2) return;

            const n = Math.max(6, lobes);
            const amp = Math.max(0.02, Math.min(0.24, scallopDepth)) * 0.5;
            const steps = n * 16;

            for (let i = 0; i <= steps; i++) {
                const theta = (i / steps) * Math.PI * 2.0;
                const r = maxR * ((1.0 - amp) + amp * Math.cos(n * theta));
                const px = cx + r * Math.cos(theta);
                const py = cy + r * Math.sin(theta);
                if (i === 0) ctx.moveTo(px, py);
                else ctx.lineTo(px, py);
            }
        } else {
            // Uniform Arc-Length Scalloped Rounded-Rectangle (true M3 Expressive card contour)
            const waveAmp = Math.max(2.5, Math.min(4.8, Math.min(w, h) * 0.034));
            const inset = pad + waveAmp;
            const iw = w - inset * 2.0;
            const ih = h - inset * 2.0;
            if (iw <= 8 || ih <= 8) return;

            const cr = Math.min(28.0, Math.min(iw, ih) * 0.36);
            const straightX = Math.max(0.0, iw - 2.0 * cr);
            const straightY = Math.max(0.0, ih - 2.0 * cr);
            const arcLen = Math.PI * 0.5 * cr;
            const totalPerim = 2.0 * straightX + 2.0 * straightY + 4.0 * arcLen;
            if (totalPerim <= 10) return;

            // Even integer petal count scaled smoothly to perimeter (~46px per soft scallop)
            const rawN = Math.max(10, Math.round(totalPerim / 46.0));
            const n = rawN % 2 === 0 ? rawN : (rawN + 1);
            const steps = n * 14;

            // Cumulative segment lengths around clockwise rounded rectangle starting top-left after corner
            const segs = [
                straightX, // 0: top straight
                arcLen,    // 1: top-right arc
                straightY, // 2: right straight
                arcLen,    // 3: bottom-right arc
                straightX, // 4: bottom straight
                arcLen,    // 5: bottom-left arc
                straightY, // 6: left straight
                arcLen     // 7: top-left arc
            ];

            const x0 = inset;
            const y0 = inset;
            const x1 = inset + iw;
            const y1 = inset + ih;

            for (let i = 0; i <= steps; i++) {
                const frac = i / steps;
                let s = frac * totalPerim;
                let bx = x0 + cr;
                let by = y0;
                let nx = 0.0;
                let ny = -1.0;

                if (s <= segs[0]) {
                    bx = x0 + cr + s;
                    by = y0;
                    nx = 0.0; ny = -1.0;
                } else if ((s -= segs[0]) <= segs[1]) {
                    const a = -Math.PI * 0.5 + (segs[1] > 0 ? (s / segs[1]) * Math.PI * 0.5 : 0);
                    nx = Math.cos(a); ny = Math.sin(a);
                    bx = (x1 - cr) + cr * nx;
                    by = (y0 + cr) + cr * ny;
                } else if ((s -= segs[1]) <= segs[2]) {
                    bx = x1;
                    by = y0 + cr + s;
                    nx = 1.0; ny = 0.0;
                } else if ((s -= segs[2]) <= segs[3]) {
                    const a = (segs[3] > 0 ? (s / segs[3]) * Math.PI * 0.5 : 0);
                    nx = Math.cos(a); ny = Math.sin(a);
                    bx = (x1 - cr) + cr * nx;
                    by = (y1 - cr) + cr * ny;
                } else if ((s -= segs[3]) <= segs[4]) {
                    bx = x1 - cr - s;
                    by = y1;
                    nx = 0.0; ny = 1.0;
                } else if ((s -= segs[4]) <= segs[5]) {
                    const a = Math.PI * 0.5 + (segs[5] > 0 ? (s / segs[5]) * Math.PI * 0.5 : 0);
                    nx = Math.cos(a); ny = Math.sin(a);
                    bx = (x0 + cr) + cr * nx;
                    by = (y1 - cr) + cr * ny;
                } else if ((s -= segs[5]) <= segs[6]) {
                    bx = x0;
                    by = y1 - cr - s;
                    nx = -1.0; ny = 0.0;
                } else {
                    s -= segs[6];
                    const a = Math.PI + (segs[7] > 0 ? Math.min(1.0, s / segs[7]) * Math.PI * 0.5 : 0);
                    nx = Math.cos(a); ny = Math.sin(a);
                    bx = (x0 + cr) + cr * nx;
                    by = (y0 + cr) + cr * ny;
                }

                const disp = waveAmp * Math.cos(2.0 * Math.PI * n * frac);
                const px = bx + nx * disp;
                const py = by + ny * disp;
                if (i === 0) ctx.moveTo(px, py);
                else ctx.lineTo(px, py);
            }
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
