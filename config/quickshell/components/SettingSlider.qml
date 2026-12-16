import QtQuick
import QtQuick.Layouts
import "../services"

// Precision macOS Tahoe Liquid Glass parameter slider:
// - At rest: crisp floating white/silver pill thumb over a recessed gradient track
// - While dragging: morphs seamlessly into a real GLSL Fresnel crystal droplet showing the track underneath
ColumnLayout {
    id: root

    property string label: ""
    property real value: 0
    property real from: 0
    property real to: 100
    property real step: 1
    property string suffix: ""
    property bool isPercent: false

    signal changedValue(real newVal)

    readonly property real norm: Math.max(0.0, Math.min(1.0, (value - from) / Math.max(0.0001, to - from)))

    spacing: 6

    RowLayout {
        Layout.fillWidth: true

        Text {
            text: root.label
            font.family: Theme.fontUi
            font.pixelSize: 12
            font.weight: Font.Medium
            color: Theme.fgSurface
            Layout.fillWidth: true
        }

        Text {
            text: root.isPercent
                ? (Math.round(root.value * 100) + "%")
                : ((root.step < 1 ? root.value.toFixed(2) : Math.round(root.value)) + root.suffix)
            font.family: Theme.fontMono
            font.pixelSize: 11
            font.bold: true
            color: Theme.primary
        }
    }

    Item {
        Layout.fillWidth: true
        implicitHeight: 24

        // Recessed glass track
        Rectangle {
            anchors.verticalCenter: parent.verticalCenter
            anchors.left: parent.left
            anchors.right: parent.right
            height: 6
            radius: 3
            color: Qt.rgba(Theme.fgSurfaceVariant.r, Theme.fgSurfaceVariant.g, Theme.fgSurfaceVariant.b, Theme.isDark ? 0.20 : 0.24)

            // Active gradient fill
            Rectangle {
                anchors.left: parent.left
                anchors.top: parent.top
                anchors.bottom: parent.bottom
                width: Math.max(6, parent.width * root.norm)
                radius: 3
                gradient: Gradient {
                    orientation: Gradient.Horizontal
                    GradientStop { position: 0.0; color: Theme.primary }
                    GradientStop { position: 1.0; color: Theme.tertiary }
                }
            }
        }

        // Thumb container
        Item {
            id: thumbWrap
            anchors.verticalCenter: parent.verticalCenter
            x: Math.max(0, Math.min(parent.width - width, parent.width * root.norm - width / 2))
            width: drag.pressed ? 30 : (drag.containsMouse ? 24 : 22)
            height: drag.pressed ? 20 : (drag.containsMouse ? 15 : 14)

            Behavior on width { NumberAnimation { duration: ShellState.animMs(170); easing.type: Easing.OutBack; easing.overshoot: 0.6 } }
            Behavior on height { NumberAnimation { duration: ShellState.animMs(170); easing.type: Easing.OutBack; easing.overshoot: 0.5 } }

            // Rest state: ultra-clean crisp floating Apple pill
            Rectangle {
                anchors.fill: parent
                radius: height / 2
                opacity: drag.pressed ? 0.0 : 1.0
                gradient: Gradient {
                    GradientStop { position: 0.0; color: "#ffffff" }
                    GradientStop { position: 1.0; color: Theme.isDark ? "#dce2ea" : "#eef1f6" }
                }
                border.width: 1
                border.color: Theme.isDark ? Qt.rgba(1, 1, 1, 0.35) : Qt.rgba(0, 0, 0, 0.14)
                Behavior on opacity { NumberAnimation { duration: ShellState.animMs(120) } }
            }

            // Drag state: real GLSL Fresnel Liquid Glass lens pill (transparent center shows track through!)
            ShaderEffect {
                anchors.fill: parent
                visible: opacity > 0.01 && width > 2 && height > 2
                opacity: drag.pressed ? 1.0 : 0.0
                Behavior on opacity { NumberAnimation { duration: ShellState.animMs(120) } }

                property color uFillColor: Qt.rgba(1, 1, 1, Theme.isDark ? 0.14 : 0.28)
                property color uAccentColor: Qt.rgba(Theme.primary.r, Theme.primary.g, Theme.primary.b, 0.35)
                property color uTertiaryColor: Theme.tertiary
                property vector4d uRadii: Qt.vector4d(height / 2, height / 2, height / 2, height / 2)
                property vector2d uSize: Qt.vector2d(width, height)
                property vector2d uMouse: Qt.vector2d(width * 0.35, height * 0.3)
                property vector2d uRipplePos: Qt.vector2d(width * 0.5, height * 0.5)
                property real uLiquid: 1.0
                property real uRim: 1.45
                property real uHover: 0.55
                property real uRippleProgress: 0.0
                property real uIsDark: Theme.isDark ? 1.0 : 0.0
                property real uFlat: 0.0

                fragmentShader: Qt.resolvedUrl("../shaders/vitrum_glass.frag.qsb")
            }
        }

        MouseArea {
            id: drag
            anchors.fill: parent
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor

            function applyX(mx) {
                const f = Math.max(0.0, Math.min(1.0, mx / Math.max(1, width)));
                const raw = root.from + f * (root.to - root.from);
                const snapped = Math.round(raw / root.step) * root.step;
                const clamped = Math.max(root.from, Math.min(root.to, snapped));
                root.changedValue(clamped);
            }

            onPressed: mouse => applyX(mouse.x)
            onPositionChanged: mouse => { if (pressed) applyX(mouse.x); }
        }
    }
}
