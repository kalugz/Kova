import QtQuick
import "../services"

// Morphing Liquid Glass capsule with 2-axis spring physics (Dynamic Island style):
// Starts pixel-matched to the bar pill and organically expands into a card
// (width slightly leads height with a subtle overshoot + specular light sweep).
Rectangle {
    id: root

    property bool expanded: false
    property real startWidth: 224
    property real startHeight: 42
    property real targetWidth: 452
    property real targetHeight: 256
    property real startRadius: 21
    property real targetRadius: 26

    readonly property bool isLiquid: ShellState.liquidGlass
    readonly property real fillAlpha: isLiquid
        ? (Theme.isDark ? 0.26 : 0.34)
        : (Theme.isDark ? 0.30 : 0.40)

    // 0..1 progress value for smooth content reveal
    property real contentProgress: expanded ? 1.0 : 0.0
    Behavior on contentProgress {
        NumberAnimation {
            duration: ShellState.animMs(root.expanded ? 260 : 130)
            easing.type: root.expanded ? Easing.OutExpo : Easing.InQuad
        }
    }

    // Coupled X/Y axes with slightly staggered timing for a fluid glass feel
    width: expanded ? targetWidth : startWidth
    height: expanded ? targetHeight : startHeight
    radius: expanded ? targetRadius : startRadius
    clip: true

    Behavior on width {
        NumberAnimation {
            duration: ShellState.animMs(root.expanded ? 320 : 195)
            easing.type: root.expanded ? Easing.OutBack : Easing.OutExpo
            easing.overshoot: 0.45
        }
    }

    Behavior on height {
        NumberAnimation {
            duration: ShellState.animMs(root.expanded ? 370 : 210)
            easing.type: root.expanded ? Easing.OutBack : Easing.OutExpo
            easing.overshoot: 0.62
        }
    }

    Behavior on radius {
        NumberAnimation {
            duration: ShellState.animMs(root.expanded ? 320 : 195)
            easing.type: Easing.OutExpo
        }
    }

    color: Qt.rgba(Theme.surfaceContainer.r, Theme.surfaceContainer.g, Theme.surfaceContainer.b, fillAlpha)
    border.width: isLiquid ? 1.5 : 1.0
    border.color: isLiquid
        ? Qt.rgba(1, 1, 1, Theme.isDark ? 0.34 : 0.80)
        : Qt.rgba(Theme.outlineVariant.r, Theme.outlineVariant.g, Theme.outlineVariant.b, 0.50)

    Behavior on color { ColorAnimation { duration: ShellState.animMs(200) } }
    Behavior on border.color { ColorAnimation { duration: ShellState.animMs(200) } }

    // Persistent optical specular rim highlight
    Rectangle {
        anchors.fill: parent
        radius: root.radius
        visible: root.isLiquid

        gradient: Gradient {
            GradientStop { position: 0.0;  color: Qt.rgba(1, 1, 1, Theme.isDark ? 0.22 : 0.52) }
            GradientStop { position: 0.22; color: Qt.rgba(1, 1, 1, 0.03) }
            GradientStop { position: 0.84; color: "transparent" }
            GradientStop { position: 1.0;  color: Qt.rgba(Theme.primary.r, Theme.primary.g, Theme.primary.b, 0.14) }
        }
    }

    // Passing light sweep during expansion (Liquid Glass refraction glint)
    Rectangle {
        id: lightSweep
        visible: root.isLiquid
        width: parent.width * 0.65
        height: parent.height * 1.4
        anchors.verticalCenter: parent.verticalCenter
        rotation: 18
        x: root.expanded ? parent.width * 1.15 : -width * 1.2
        opacity: root.expanded ? 0.0 : 0.0

        gradient: Gradient {
            orientation: Gradient.Horizontal
            GradientStop { position: 0.0; color: "transparent" }
            GradientStop { position: 0.5; color: Qt.rgba(1, 1, 1, Theme.isDark ? 0.18 : 0.40) }
            GradientStop { position: 1.0; color: "transparent" }
        }

        Connections {
            target: root
            function onExpandedChanged() {
                if (root.expanded && root.isLiquid) {
                    sweepAnim.restart();
                }
            }
        }

        ParallelAnimation {
            id: sweepAnim
            NumberAnimation {
                target: lightSweep
                property: "x"
                from: -lightSweep.width
                to: root.targetWidth + 40
                duration: ShellState.animMs(440)
                easing.type: Easing.OutExpo
            }
            SequentialAnimation {
                NumberAnimation { target: lightSweep; property: "opacity"; from: 0.0; to: 1.0; duration: ShellState.animMs(130) }
                NumberAnimation { target: lightSweep; property: "opacity"; from: 1.0; to: 0.0; duration: ShellState.animMs(300) }
            }
        }
    }
}
