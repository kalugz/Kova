import QtQuick
import "../services"

// Kova Snappy Radial Ripple Layer (Material 3 Expressive)
// Non-blocking PointHandler captures exact click pixel without stealing MouseArea events.
// 0% idle GPU — hidden whenever prog is 0 or 1.
Item {
    id: root

    property color rippleColor: Theme.fgSurface
    property real maxOpacity: Theme.isDark ? 0.20 : 0.15
    property real clipRadius: parent && parent.radius !== undefined ? parent.radius : Theme.rMd

    anchors.fill: parent
    clip: true

    property real rx: width * 0.5
    property real ry: height * 0.5
    property real prog: 0.0
    readonly property real maxR: Math.max(width, height) * 1.15

    function burst(px, py) {
        if (ShellState.animScale <= 0.001) return;
        rx = px;
        ry = py;
        rippleAnim.restart();
    }

    NumberAnimation {
        id: rippleAnim
        target: root
        property: "prog"
        from: 0.0
        to: 1.0
        duration: ShellState.animMs(270)
        easing.type: Easing.OutCubic
        onStopped: root.prog = 0.0
    }

    Rectangle {
        visible: root.prog > 0.002 && root.prog < 0.998
        readonly property real curR: root.maxR * root.prog
        x: root.rx - curR
        y: root.ry - curR
        width: curR * 2
        height: curR * 2
        radius: curR
        color: root.rippleColor
        opacity: root.maxOpacity * Math.pow(1.0 - root.prog, 1.4)
    }

    PointHandler {
        acceptedButtons: Qt.LeftButton | Qt.RightButton
        grabPermissions: PointerHandler.ApprovesTakeOverByAnything
        onActiveChanged: {
            if (active) {
                root.burst(point.position.x, point.position.y);
            }
        }
    }
}
