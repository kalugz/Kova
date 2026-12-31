import QtQuick
import "../services"

// Kova iOS 26 Adaptive Tall Stretch Clock (Zero-Shader Uniform-Stroke Vector Canvas, 0% idle GPU)
// - 5 vector font presets: "modern" | "rounded" | "stencil" | "slab" | "outline"
// - Continuous variable stroke weight (`weight: 0.0 -> 1.0`, ultra-thin hairline to chunky bold!)
// - Uniform stroke width at any vertical stretch (1.05x..2.65x) — zero aspect-ratio distortion!
// - Supports live staggered stroke-by-stroke draw-in animation (`drawProgress: 0.0 -> 1.0`) on LockScreen!
Canvas {
    id: canvas

    property string timeText: "10:36"
    property int baseSize: 196
    property real stretch: 2.05
    property string fontPreset: "modern" // "modern" | "rounded" | "stencil" | "slab" | "outline"
    property real weight: 0.45           // 0.0 (ultra-thin) .. 1.0 (chunky bold)
    property real drawProgress: 1.0
    property color hourColor: "#d9f4f2"
    property color minColor: "#eefaf9"
    property color colonColor: "#ffffff"
    property color shadowColor: Qt.rgba(0, 0, 0, 0.22)

    readonly property string effPreset: {
        const p = String(fontPreset || "modern").toLowerCase();
        if (p === "rounded" || p === "stencil" || p === "slab" || p === "outline") return p;
        return "modern";
    }
    readonly property real clampedStretch: Math.max(1.00, Math.min(2.65, stretch))
    readonly property real clampedWeight: Math.max(0.0, Math.min(1.0, isFinite(weight) ? weight : 0.45))
    readonly property int digitW: Math.max(10, Math.round(baseSize * (effPreset === "rounded" ? 0.44 : (effPreset === "slab" ? 0.44 : 0.42))))
    readonly property int digitH: Math.max(16, Math.round(baseSize * clampedStretch))
    readonly property int strokeW: {
        const minF = effPreset === "outline" ? 0.20 : 0.11;
        const maxF = effPreset === "outline" ? 0.38 : 0.35;
        return Math.max(2, Math.round(digitW * (minF + clampedWeight * (maxF - minF))));
    }
    readonly property int digitGap: Math.max(2, Math.round(digitW * (effPreset === "slab" ? 0.18 : 0.15)))
    readonly property int colonW: Math.max(5, Math.round(digitW * 0.28))
    readonly property int padX: Math.max(4, Math.round(strokeW * 0.85))
    readonly property int padY: Math.max(4, Math.round(strokeW * 0.65))

    function measureTextWidth() {
        const s = String(timeText || "");
        let total = padX * 2;
        for (let i = 0; i < s.length; i++) {
            const ch = s.charAt(i);
            total += (ch === ":") ? colonW : digitW;
            if (i < s.length - 1) total += digitGap;
        }
        return Math.max(28, total);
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
    onFontPresetChanged: requestPaint()
    onWeightChanged: requestPaint()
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

        const preset = effPreset;
        const sw = strokeW;
        const dw = digitW;
        const dh = digitH;
        const cw = colonW;
        const gap = digitGap;
        const isRounded = preset === "rounded";
        const isSlab    = preset === "slab";
        const isStencil = preset === "stencil";
        const isOutline = preset === "outline";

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

        function drawDigit(ch, ox, oy, col, prog, lineWOverride) {
            if (prog <= 0.005) return;
            const lw = lineWOverride > 0 ? lineWOverride : sw;
            const L = ox + sw * 0.5;
            const R = ox + dw - sw * 0.5;
            const T = oy + sw * 0.5;
            const B = oy + dh - sw * 0.5;
            const W = Math.max(4, R - L);
            const H = Math.max(8, B - T);
            const rFactorW = isRounded ? 0.50 : (isSlab ? 0.22 : 0.44);
            const rFactorH = isRounded ? 0.24 : (isSlab ? 0.09 : 0.18);
            const r = Math.min(W * rFactorW, H * rFactorH);
            const mHi = T + H * 0.47;
            const mLo = T + H * 0.53;

            ctx.strokeStyle = col;
            ctx.fillStyle = col;
            ctx.lineWidth = lw;
            ctx.lineCap = isRounded ? "round" : "butt";
            ctx.lineJoin = isSlab ? "miter" : "round";
            ctx.miterLimit = 2.6;

            if (ch === "0") {
                roundedRectPath(L, T, W, H, r);
                const len = 2.0 * (W - 2 * r) + 2.0 * (H - 2 * r) + 2.0 * Math.PI * r;
                strokePartial(len, prog);
            } else if (ch === "1") {
                const stemX = isSlab ? (L + W * 0.54) : (L + W * 0.64);
                const beakY = T + Math.min(H * 0.14, W * 0.48);
                ctx.beginPath();
                ctx.moveTo(L + W * 0.14, beakY);
                ctx.lineTo(stemX, T);
                ctx.lineTo(stemX, B);
                const beakLen = Math.hypot(stemX - (L + W * 0.14), beakY - T);
                strokePartial(beakLen + H, prog);
                // Bold horizontal slab foot for Slab preset
                if (isSlab && prog > 0.65) {
                    const fp = smoothstep((prog - 0.65) / 0.35);
                    ctx.beginPath();
                    ctx.moveTo(L + W * 0.12, B);
                    ctx.lineTo(R - W * 0.04, B);
                    strokePartial(W * 0.84, fp);
                }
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
                if (isSlab && prog > 0.72) {
                    ctx.beginPath();
                    ctx.moveTo(stemX - W * 0.24, B);
                    ctx.lineTo(R, B);
                    strokePartial(W * 0.4, smoothstep((prog - 0.72) / 0.28));
                }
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
                if (isSlab && prog > 0.72) {
                    ctx.beginPath();
                    ctx.moveTo(L + W * 0.14, B);
                    ctx.lineTo(L + W * 0.56, B);
                    strokePartial(W * 0.42, smoothstep((prog - 0.72) / 0.28));
                }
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
                const dotR = Math.max(2.0, lw * 0.52) * prog;
                const cx = ox + cw * 0.5;
                ctx.save();
                ctx.globalAlpha = Math.min(1.0, prog * 1.4);
                if (isSlab) {
                    ctx.fillRect(cx - dotR, T + H * 0.36 - dotR, dotR * 2, dotR * 2);
                    ctx.fillRect(cx - dotR, T + H * 0.64 - dotR, dotR * 2, dotR * 2);
                } else {
                    ctx.beginPath();
                    ctx.arc(cx, T + H * 0.36, dotR, 0, Math.PI * 2);
                    ctx.fill();
                    ctx.beginPath();
                    ctx.arc(cx, T + H * 0.64, dotR, 0, Math.PI * 2);
                    ctx.fill();
                }
                ctx.restore();
            }
        }

        // Iconic iOS 26 Stencil precision cutouts carved transparently through the strokes
        function carveStencilCuts(ch, ox, oy) {
            if (ch === ":") return;
            const cutW = Math.max(2.2, sw * 0.42);
            const L = ox;
            const R = ox + dw;
            const T = oy;
            const B = oy + dh;
            const cx = ox + dw * 0.5;
            const midY = oy + dh * 0.47;

            ctx.save();
            ctx.globalCompositeOperation = "destination-out";
            ctx.strokeStyle = "#000000";
            ctx.lineWidth = cutW;
            ctx.lineCap = "butt";

            function cut(x1, y1, x2, y2) {
                ctx.beginPath();
                ctx.moveTo(x1, y1);
                ctx.lineTo(x2, y2);
                ctx.stroke();
            }

            if (ch === "0") {
                cut(cx, T - 4, cx, T + sw * 1.45);
                cut(cx, B - sw * 1.45, cx, B + 4);
            } else if (ch === "1") {
                const stemX = L + sw * 0.5 + (dw - sw) * 0.64;
                cut(stemX - sw * 0.58, T - 2, stemX - sw * 0.58, T + dh * 0.28);
            } else if (ch === "2") {
                cut(cx - dw * 0.08, T - 4, cx - dw * 0.08, T + sw * 1.45);
                cut(L + dw * 0.34, B - sw * 1.45, L + dw * 0.34, B + 4);
            } else if (ch === "3") {
                cut(cx - dw * 0.04, T - 4, cx - dw * 0.04, T + sw * 1.45);
                cut(cx + dw * 0.02, midY - sw * 0.9, cx + dw * 0.02, midY + sw * 0.9);
                cut(cx - dw * 0.04, B - sw * 1.45, cx - dw * 0.04, B + 4);
            } else if (ch === "4") {
                const stemX = R - sw * 0.5 - (dw - sw) * 0.14;
                const barY = oy + sw * 0.5 + (dh - sw) * 0.67;
                cut(stemX - sw * 0.55, T - 2, stemX - sw * 0.55, barY - sw * 0.55);
                cut(stemX - sw * 0.55, barY - sw * 0.75, stemX - sw * 0.55, barY + sw * 0.75);
            } else if (ch === "5") {
                cut(L + sw * 1.25, T - 4, L + sw * 1.25, T + sw * 1.45);
                cut(cx, midY - sw * 0.85, cx, midY + sw * 0.85);
                cut(cx, B - sw * 1.45, cx, B + 4);
            } else if (ch === "6") {
                cut(cx, T - 4, cx, T + sw * 1.45);
                cut(L + sw * 1.35, midY - sw * 0.85, L + sw * 1.35, midY + sw * 0.85);
                cut(cx, B - sw * 1.45, cx, B + 4);
            } else if (ch === "7") {
                cut(R - sw * 1.35, T - 4, R - sw * 1.35, T + sw * 1.45);
            } else if (ch === "8") {
                cut(cx, T - 4, cx, T + sw * 1.45);
                cut(L - 2, midY, L + sw * 1.35, midY);
                cut(R - sw * 1.35, midY, R + 2, midY);
                cut(cx, B - sw * 1.45, cx, B + 4);
            } else if (ch === "9") {
                cut(cx, T - 4, cx, T + sw * 1.45);
                cut(R - sw * 1.35, oy + dh * 0.53 - sw * 0.85, R - sw * 1.35, oy + dh * 0.53 + sw * 0.85);
                cut(cx, B - sw * 1.45, cx, B + 4);
            }
            ctx.restore();
        }

        function renderPass(dxOff, dyOff, useShadow, lineWOverride, compOp) {
            ctx.save();
            if (compOp) ctx.globalCompositeOperation = compOp;
            let curX = padX + dxOff;
            const curY = padY + dyOff;
            let seenColon = false;
            const n = s.length;
            for (let i = 0; i < n; i++) {
                const ch = s.charAt(i);
                const cStart = (i / Math.max(1, n)) * 0.42;
                const cProg = (globalP >= 0.999) ? 1.0 : smoothstep((globalP - cStart) / 0.58);
                const col = compOp === "destination-out"
                    ? "#000000"
                    : (useShadow ? shadowColor : (ch === ":" ? colonColor : (seenColon ? minColor : hourColor)));
                if (ch === ":") seenColon = true;
                drawDigit(ch, curX, curY, col, cProg, lineWOverride);
                curX += ((ch === ":") ? cw : dw) + gap;
            }
            ctx.restore();
        }

        // 1. Soft drop shadow (skipped for hollow outline so interior stays crystal clean)
        if (!isOutline && shadowColor.a > 0.01) {
            renderPass(0, Math.max(1.5, sw * 0.14), true, 0, "");
        }
        // 2. Main crisp foreground vector stroke
        renderPass(0, 0, false, 0, "");

        // 3. Stencil cutouts OR Outline hollow interior carve
        if (isStencil) {
            let curX = padX;
            const curY = padY;
            for (let i = 0; i < s.length; i++) {
                const ch = s.charAt(i);
                carveStencilCuts(ch, curX, curY);
                curX += ((ch === ":") ? cw : dw) + gap;
            }
        } else if (isOutline) {
            const wall = Math.max(1.8, sw * (0.20 + (1.0 - clampedWeight) * 0.10));
            const innerW = Math.max(1.5, sw - wall * 2.0);
            if (innerW >= 1.5) {
                renderPass(0, 0, false, innerW, "destination-out");
            }
        }
    }
}
