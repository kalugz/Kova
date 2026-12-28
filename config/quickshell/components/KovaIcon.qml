import QtQuick
import "../services"

// Crisp custom geometric Kova Coffee Cup vector icon (matches assets/kova-logo.svg 1:1).
// Pure lightweight Canvas repainted ONLY on color/size change (0 FBO shaders, 0% idle GPU).
Canvas {
    id: root

    property real size: 18
    property color color: Theme.primary

    implicitWidth: size
    implicitHeight: size
    width: size
    height: size
    antialiasing: true
    renderStrategy: Canvas.Cooperative

    onColorChanged: requestPaint()
    onWidthChanged: requestPaint()
    onHeightChanged: requestPaint()
    Component.onCompleted: requestPaint()

    onPaint: {
        const ctx = getContext("2d");
        ctx.reset();
        ctx.clearRect(0, 0, width, height);

        const s = Math.min(width, height) / 128.0;
        const ox = (width - 128.0 * s) * 0.5;
        const oy = (height - 128.0 * s) * 0.5;
        ctx.translate(ox, oy);
        ctx.scale(s, s);

        const col = String(root.color);
        ctx.strokeStyle = col;
        ctx.fillStyle = col;
        ctx.lineCap = "round";
        ctx.lineJoin = "round";

        // 1. Two angled geometric steam strokes (CLI slash motif)
        ctx.lineWidth = 8.0;
        ctx.beginPath();
        ctx.moveTo(42, 32); ctx.lineTo(48, 16);
        ctx.moveTo(62, 32); ctx.lineTo(68, 16);
        ctx.stroke();

        // 2. Cup body silhouette
        ctx.beginPath();
        ctx.moveTo(23, 44);
        ctx.lineTo(85, 44);
        ctx.quadraticCurveTo(89, 44, 89, 48);
        ctx.lineTo(89, 75);
        ctx.bezierCurveTo(89, 93, 75, 103, 54, 103);
        ctx.bezierCurveTo(33, 103, 19, 93, 19, 75);
        ctx.lineTo(19, 48);
        ctx.quadraticCurveTo(19, 44, 23, 44);
        ctx.closePath();
        ctx.fill();

        // Punch out crisp negative-space crema pill inside the cup
        ctx.save();
        ctx.globalCompositeOperation = "destination-out";
        ctx.beginPath();
        ctx.moveTo(35, 55);
        ctx.lineTo(73, 55);
        ctx.arc(73, 59, 4, -Math.PI / 2, Math.PI / 2, false);
        ctx.lineTo(35, 63);
        ctx.arc(35, 59, 4, Math.PI / 2, -Math.PI / 2, false);
        ctx.closePath();
        ctx.fill();
        ctx.restore();

        // 3. Geometric C-ring handle
        ctx.lineWidth = 10.0;
        ctx.beginPath();
        ctx.moveTo(87, 52);
        ctx.lineTo(98, 52);
        ctx.bezierCurveTo(107, 52, 111, 58, 111, 66);
        ctx.bezierCurveTo(111, 74, 107, 80, 98, 80);
        ctx.lineTo(87, 80);
        ctx.stroke();

        // 4. Minimalist saucer bar
        ctx.lineWidth = 8.5;
        ctx.beginPath();
        ctx.moveTo(18, 115);
        ctx.lineTo(90, 115);
        ctx.stroke();
    }
}
