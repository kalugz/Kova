import QtQuick
import QtQuick.Layouts
import "../services"

// Precision macOS Tahoe Liquid Glass parameter slider:
// - Header with optional icon + crisp value badge capsule
// - At rest: floating pill thumb over a recessed gradient track
// - While dragging: morphs into a GLSL Fresnel crystal droplet (or crisp solid pill in Solid mode)
ColumnLayout {
    id: root

    property string icon: ""
    property string label: ""
    property real value: 0
    property real from: 0
    property real to: 100
    property real step: 1
    property string suffix: ""
    property bool isPercent: false

    signal changedValue(real newVal)

    readonly property bool isSolid: ShellState.glassMode === "solid"
    readonly property real norm: Math.max(0.0, Math.min(1.0, (value - from) / Math.max(0.0001, to - from)))
    readonly property string formattedValue: isPercent
        ? (Math.round(value * 100) + "%")
        : ((step < 1 ? value.toFixed(2) : Math.round(value)) + suffix)

    spacing: 5

    RowLayout {
        Layout.fillWidth: true
        spacing: 7

        Text {
            visible: root.icon.length > 0
            text: root.icon
            font.family: Theme.fontIcon
            font.pixelSize: 13
            color: drag.pressed ? Theme.primary : Theme.fgSurfaceVariant
            Behavior on color { ColorAnimation { duration: 130 } }
        }

        Text {
            text: root.label
            font.family: Theme.fontUi
            font.pixelSize: 12
            font.weight: Font.Medium
            color: Theme.fgSurface
            elide: Text.ElideRight
            Layout.fillWidth: true
        }

        // Crisp mono value pill badge
        Rectangle {
            implicitWidth: valTxt.implicitWidth + 14
            implicitHeight: 20
            radius: 10
            color: drag.pressed
                ? Qt.rgba(Theme.primary.r, Theme.primary.g, Theme.primary.b, 0.26)
                : Qt.rgba(Theme.primaryContainer.r, Theme.primaryContainer.g, Theme.primaryContainer.b, Theme.isDark ? 0.42 : 0.55)
            border.width: 1
            border.color: drag.pressed
                ? Qt.rgba(Theme.primary.r, Theme.primary.g, Theme.primary.b, 0.65)
                : Qt.rgba(Theme.primary.r, Theme.primary.g, Theme.primary.b, 0.25)
            Behavior on color { ColorAnimation { duration: 140 } }

            Text {
                id: valTxt
                anchors.centerIn: parent
                text: root.formattedValue
                font.family: Theme.fontMono
                font.pixelSize: 11
                font.bold: true
                color: drag.pressed ? Theme.primary : Theme.fgPrimaryContainer
            }
        }
    }

    Item {
        Layout.fillWidth: true
        implicitHeight: 24

        // Recessed track
        Rectangle {
            anchors.verticalCenter: parent.verticalCenter
            anchors.left: parent.left
            anchors.right: parent.right
            height: 6
            radius: 3
            color: Qt.rgba(Theme.fgSurfaceVariant.r, Theme.fgSurfaceVariant.g, Theme.fgSurfaceVariant.b, Theme.isDark ? 0.22 : 0.24)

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
            width: drag.pressed ? 28 : (drag.containsMouse ? 24 : 20)
            height: drag.pressed ? 19 : (drag.containsMouse ? 15 : 14)

            Behavior on width { NumberAnimation { duration: ShellState.animMs(170); easing.type: Easing.OutBack; easing.overshoot: 0.55 } }
            Behavior on height { NumberAnimation { duration: ShellState.animMs(170); easing.type: Easing.OutBack; easing.overshoot: 0.45 } }

            // Rest state (and Solid mode drag state): crisp floating Apple pill
            Rectangle {
                anchors.fill: parent
                radius: height / 2
                opacity: (!root.isSolid && drag.pressed) ? 0.0 : 1.0
                gradient: Gradient {
                    GradientStop { position: 0.0; color: "#ffffff" }
                    GradientStop { position: 1.0; color: Theme.isDark ? "#dce2ea" : "#eef1f6" }
                }
                border.width: 1
                border.color: drag.pressed ? Theme.primary : (Theme.isDark ? Qt.rgba(1, 1, 1, 0.38) : Qt.rgba(0, 0, 0, 0.16))
                Behavior on opacity { NumberAnimation { duration: ShellState.animMs(120) } }
            }

            // Drag state in Glass modes: lazy-loaded GLSL Fresnel droplet lens (0 shaders in Solid mode!)
            Loader {
                anchors.fill: parent
                active: !root.isSolid && drag.pressed && width > 2 && height > 2
                sourceComponent: ShaderEffect {
                    anchors.fill: parent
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
        }

        MouseArea {
            id: drag
            anchors.fill: parent
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor

            function applyPos(mx) {
                const frac = Math.max(0.0, Math.min(1.0, mx / Math.max(1, width)));
                const raw = root.from + frac * (root.to - root.from);
                const snapped = Math.round(raw / root.step) * root.step;
                const clamped = Math.max(root.from, Math.min(root.to, Number(snapped.toFixed(4))));
                if (clamped !== root.value) {
                    root.changedValue(clamped);
                }
            }

            onPressed: mouse => applyPos(mouse.x)
            onPositionChanged: mouse => { if (pressed) applyPos(mouse.x); }
        }
    }
}
