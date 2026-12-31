import QtQuick
import "../services"

// Kova iOS 26 Adaptive Tall Stretch Clock (Zero-Shader Uniform-Stroke Vector Canvas, 0% idle GPU)
// - Uniform stroke width at any vertical stretch (1.1x..2.6x) — zero horizontal/vertical distortion!
// - Supports live staggered stroke-by-stroke draw-in animation (`drawProgress: 0.0 -> 1.0`) on LockScreen!
Canvas {
    id: canvas

    property string timeText: "10:36"
    property int baseSize: 196
    property real stretch: 2.05
    property real drawProgress: 1.0
    property color hourColor: "#d9f4f2"
    property color minColor: "#eefaf9"
    property color colonColor: "#ffffff"
    property color shadowColor: Qt.rgba(0, 0, 0, 0.22)

    readonly property real clampedStretch: Math.max(1.05, Math.min(2.65, stretch))
    readonly property int digitW: Math.max(12, Math.round(baseSize * 0.42))
    readonly property int digitH: Math.max(20, Math.round(baseSize * clampedStretch))
    readonly property int strokeW: Math.max(3, Math.round(digitW * 0.23))
    readonly property int digitGap: Math.max(3, Math.round(digitW * 0.16))
    readonly property int colonW: Math.max(6, Math.round(digitW * 0.30))
    readonly property int padX: Math.max(8, Math.round(strokeW * 0.9))
    readonly property int padY: Math.max(6, Math.round(strokeW * 0.7))

    function measureTextWidth() {
        const s = String(timeText || "");
        let total = padX * 2;
        for (let i = 0; i < s.length; i++) {
            const ch = s.charAt(i);
            total += (ch === ":") ? colonW : digitW;
            if (i < s.length - 1) total += digitGap;
        }
        return Math.max(40, total);
    }

    implicitWidth: measureTextWidth()
    implicitHeight: digitH + padY * 2
    width: implicitWidth
    height: implicitHeight

    antialiasing: true
    renderStrategy: Canvas.Threaded

    onTimeTextChanged: requestPaint()
    onBaseSizeChanged: requestPaint()
    onStretchChanged: requestPaint()
    onDrawProgressChanged: requestPaint()
    onHourColorChanged: requestPaint()
    onMinColorChanged: requestPaint()
    onColonColorChanged: requestPaint()
    onWidthChanged: requestPaint()
    onHeightChanged: requestPaint()

    onPaint: {
        const ctx = getContext("2d");
        ctx.reset();
        const s = String(timeText || "");
        if (s.length === 0 || width <= 4 || height <= 4) return;
        const globalP = Math.max(0.0, Math.min(1.0, drawProgress));
        if (globalP <= 0.002) return;

        const sw = strokeW;
        const dw = digitW;
        const dh = digitH;
        const cw = colonW;
        const gap = digitGap;

        function smoothstep(x) {
            const t = Math.max(0.0, Math.min(1.0, x));
            return t * t * (3.0 - 2.0 * t);
        }

        function strokePartial(estLen, prog) {
            if (prog <= 0.005) return;
            if (prog >= 0.995) {
                ctx.setLineDash([]);
                ctx.stroke();
                return;
            }
            const drawn = Math.max(0.5, estLen * prog);
            ctx.setLineDash([drawn, estLen + 80.0]);
            ctx.lineDashOffset = 0;
            ctx.stroke();
            ctx.setLineDash([]);
        }

        function roundedRectPath(x, y, w, h, r) {
            const rr = Math.max(1, Math.min(r, w * 0.5, h * 0.5));
            ctx.beginPath();
            ctx.moveTo(x + rr, y);
            ctx.lineTo(x + w - rr, y);
            ctx.quadraticCurveTo(x + w, y, x + w, y + rr);
            ctx.lineTo(x + w, y + h - rr);
            ctx.quadraticCurveTo(x + w, y + h, x + w - rr, y + h);
            ctx.lineTo(x + rr, y + h);
            ctx.quadraticCurveTo(x, y + h, x, y + h - rr);
            ctx.lineTo(x, y + rr);
            ctx.quadraticCurveTo(x, y, x + rr, y);
            ctx.closePath();
        }

        function drawDigit(ch, ox, oy, col, prog) {
            if (prog <= 0.005) return;
            const L = ox + sw * 0.5;
            const R = ox + dw - sw * 0.5;
            const T = oy + sw * 0.5;
            const B = oy + dh - sw * 0.5;
            const W = Math.max(4, R - L);
            const H = Math.max(8, B - T);
            const r = Math.min(W * 0.48, H * 0.20);
            const mHi = T + H * 0.47;
            const mLo = T + H * 0.53;

            ctx.strokeStyle = col;
            ctx.fillStyle = col;
            ctx.lineWidth = sw;
            ctx.lineCap = "round";
            ctx.lineJoin = "round";

            if (ch === "0") {
                roundedRectPath(L, T, W, H, r);
                const len = 2.0 * (W - 2 * r) + 2.0 * (H - 2 * r) + 2.0 * Math.PI * r;
                strokePartial(len, prog);
            } else if (ch === "1") {
                const stemX = L + W * 0.64;
                const beakY = T + Math.min(H * 0.14, W * 0.48);
                ctx.beginPath();
                ctx.moveTo(L + W * 0.14, beakY);
                ctx.lineTo(stemX, T);
                ctx.lineTo(stemX, B);
                const beakLen = Math.hypot(stemX - (L + W * 0.14), beakY - T);
                strokePartial(beakLen + H, prog);
            } else if (ch === "2") {
                ctx.beginPath();
                ctx.moveTo(L, T + r * 0.92);
                ctx.quadraticCurveTo(L, T, L + r, T);
                ctx.lineTo(R - r, T);
                ctx.quadraticCurveTo(R, T, R, T + r);
                ctx.lineTo(R, T + H * 0.34);
                ctx.quadraticCurveTo(R, T + H * 0.46, R - W * 0.22, T + H * 0.56);
                ctx.lineTo(L + W * 0.02, B - H * 0.06);
                ctx.quadraticCurveTo(L, B, L + W * 0.08, B);
                ctx.lineTo(R, B);
                const len = W * 2.1 + H * 1.25;
                strokePartial(len, prog);
            } else if (ch === "3") {
                // Continuous top-arch -> waist -> bottom-arch split cleanly into 2 flowing pen strokes
                const rMid = Math.min(r * 0.85, (mHi - T) * 0.44);
                const p1 = smoothstep(prog / 0.54);
                const p2 = smoothstep((prog - 0.46) / 0.54);
                if (p1 > 0.005) {
                    ctx.beginPath();
                    ctx.moveTo(L + W * 0.04, T + r * 0.84);
                    ctx.quadraticCurveTo(L + W * 0.04, T, L + r, T);
                    ctx.lineTo(R - r, T);
                    ctx.quadraticCurveTo(R, T, R, T + r);
                    ctx.lineTo(R, mHi - rMid);
                    ctx.quadraticCurveTo(R, mHi, R - rMid, mHi);
                    ctx.lineTo(L + W * 0.34, mHi);
                    strokePartial(W * 1.65 + (mHi - T) * 1.15, p1);
                }
                if (p2 > 0.005) {
                    ctx.beginPath();
                    ctx.moveTo(L + W * 0.34, mHi);
                    ctx.lineTo(R - rMid, mHi);
                    ctx.quadraticCurveTo(R, mHi, R, mHi + rMid);
                    ctx.lineTo(R, B - r);
                    ctx.quadraticCurveTo(R, B, R - r, B);
                    ctx.lineTo(L + r, B);
                    ctx.quadraticCurveTo(L + W * 0.04, B, L + W * 0.04, B - r * 0.84);
                    strokePartial(W * 1.65 + (B - mHi) * 1.15, p2);
                }
            } else if (ch === "4") {
                const barY = T + H * 0.67;
                const stemX = R - W * 0.14;
                ctx.beginPath();
                ctx.moveTo(stemX, B);
                ctx.lineTo(stemX, T);
                ctx.lineTo(L, barY);
                ctx.lineTo(R, barY);
                const len = H + Math.hypot(stemX - L, barY - T) + W;
                strokePartial(len, prog);
            } else if (ch === "5") {
                const rLow = Math.min(r, (B - mHi) * 0.42);
                ctx.beginPath();
                ctx.moveTo(R, T);
                ctx.lineTo(L + W * 0.04, T);
                ctx.lineTo(L + W * 0.04, mHi);
                ctx.lineTo(R - rLow, mHi);
                ctx.quadraticCurveTo(R, mHi, R, mHi + rLow);
                ctx.lineTo(R, B - rLow);
                ctx.quadraticCurveTo(R, B, R - rLow, B);
                ctx.lineTo(L + rLow, B);
                ctx.quadraticCurveTo(L, B, L, B - rLow * 0.85);
                const len = W * 2.9 + H * 1.25;
                strokePartial(len, prog);
            } else if (ch === "6") {
                const rLow = Math.min(r, (B - mHi) * 0.42);
                ctx.beginPath();
                ctx.moveTo(R - W * 0.02, T + r * 0.84);
                ctx.quadraticCurveTo(R - W * 0.02, T, R - r, T);
                ctx.lineTo(L + r, T);
                ctx.quadraticCurveTo(L, T, L, T + r);
                ctx.lineTo(L, B - rLow);
                ctx.quadraticCurveTo(L, B, L + rLow, B);
                ctx.lineTo(R - rLow, B);
                ctx.quadraticCurveTo(R, B, R, B - rLow);
                ctx.lineTo(R, mHi + rLow);
                ctx.quadraticCurveTo(R, mHi, R - rLow, mHi);
                ctx.lineTo(L + rLow, mHi);
                ctx.quadraticCurveTo(L, mHi, L, mHi + rLow);
                const len = W * 3.1 + H * 1.65;
                strokePartial(len, prog);
            } else if (ch === "7") {
                ctx.beginPath();
                ctx.moveTo(L, T);
                ctx.lineTo(R, T);
                ctx.quadraticCurveTo(R - W * 0.04, T + H * 0.16, L + W * 0.34, B);
                const len = W + Math.hypot(R - (L + W * 0.34), H) * 1.05;
                strokePartial(len, prog);
            } else if (ch === "8") {
                const insetTop = W * 0.035;
                const rTop = Math.min(r * 0.90, (mHi - T) * 0.45);
                const rBot = Math.min(r, (B - mHi) * 0.45);
                const p1 = smoothstep(prog / 0.54);
                const p2 = smoothstep((prog - 0.46) / 0.54);
                if (p1 > 0.005) {
                    roundedRectPath(L + insetTop, T, W - insetTop * 2, mHi - T, rTop);
                    strokePartial(2.0 * (W + (mHi - T)), p1);
                }
                if (p2 > 0.005) {
                    roundedRectPath(L, mHi, W, B - mHi, rBot);
                    strokePartial(2.0 * (W + (B - mHi)), p2);
                }
            } else if (ch === "9") {
                const rTop = Math.min(r, (mLo - T) * 0.42);
                ctx.beginPath();
                ctx.moveTo(L + W * 0.02, B - r * 0.84);
                ctx.quadraticCurveTo(L + W * 0.02, B, L + r, B);
                ctx.lineTo(R - r, B);
                ctx.quadraticCurveTo(R, B, R, B - r);
                ctx.lineTo(R, T + rTop);
                ctx.quadraticCurveTo(R, T, R - rTop, T);
                ctx.lineTo(L + rTop, T);
                ctx.quadraticCurveTo(L, T, L, T + rTop);
                ctx.lineTo(L, mLo - rTop);
                ctx.quadraticCurveTo(L, mLo, L + rTop, mLo);
                ctx.lineTo(R - rTop, mLo);
                ctx.quadraticCurveTo(R, mLo, R, mLo - rTop);
                const len = W * 3.1 + H * 1.65;
                strokePartial(len, prog);
            } else if (ch === ":") {
                const dotR = Math.max(2.5, sw * 0.56) * prog;
                const cx = ox + cw * 0.5;
                ctx.save();
                ctx.globalAlpha = Math.min(1.0, prog * 1.4);
                ctx.beginPath();
                ctx.arc(cx, T + H * 0.36, dotR, 0, Math.PI * 2);
                ctx.fill();
                ctx.beginPath();
                ctx.arc(cx, T + H * 0.64, dotR, 0, Math.PI * 2);
                ctx.fill();
                ctx.restore();
            }
        }

        function renderPass(dxOff, dyOff, useShadow) {
            let curX = padX + dxOff;
            const curY = padY + dyOff;
            let seenColon = false;
            const n = s.length;
            for (let i = 0; i < n; i++) {
                const ch = s.charAt(i);
                const cStart = (i / Math.max(1, n)) * 0.42;
                const cProg = (globalP >= 0.999) ? 1.0 : smoothstep((globalP - cStart) / 0.58);
                const col = useShadow ? shadowColor : (ch === ":" ? colonColor : (seenColon ? minColor : hourColor));
                if (ch === ":") seenColon = true;
                drawDigit(ch, curX, curY, col, cProg);
                curX += ((ch === ":") ? cw : dw) + gap;
            }
        }

        // Subtle soft lift shadow + crisp foreground vector stroke
        if (shadowColor.a > 0.01) {
            renderPass(0, Math.max(1.5, sw * 0.14), true);
        }
        renderPass(0, 0, false);
    }
}
