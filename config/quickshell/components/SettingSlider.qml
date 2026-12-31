import QtQuick
import QtQuick.Layouts
import "../services"

// Kova Material 3 Expressive Parameter Slider (ZERO shaders, ZERO rainbow gradients)
// Features split active/inactive tracks with iconic M3 vertical pill handle & crisp mono readout.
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
    signal dragStarted()

    readonly property real norm: Math.max(0.0, Math.min(1.0, (value - from) / Math.max(0.0001, to - from)))
    readonly property string formattedValue: isPercent
        ? ((step < 0.01 ? (value * 100).toFixed(1) : Math.round(value * 100)) + "%")
        : ((step < 1 ? value.toFixed(2) : Math.round(value)) + suffix)

    spacing: 5

    RowLayout {
        Layout.fillWidth: true
        spacing: 7

        Text {
            visible: root.icon.length > 0
            text: root.icon
            font.family: Theme.fontIcon
            font.pixelSize: 14
            color: drag.pressed ? Theme.primary : Theme.fgSurfaceVariant
            Behavior on color { ColorAnimation { duration: ShellState.animMs(110) } }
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

        Text {
            text: root.formattedValue
            font.family: Theme.fontMono
            font.pixelSize: 11
            font.bold: true
            color: drag.pressed ? Theme.primary : Theme.fgSurfaceVariant
            Behavior on color { ColorAnimation { duration: ShellState.animMs(110) } }
        }
    }

    Item {
        id: trackBox
        Layout.fillWidth: true
        implicitHeight: 24

        readonly property real handleW: drag.pressed ? 6 : 4
        readonly property real handleGap: 5
        readonly property real handleCenter: Math.max(handleW * 0.5, Math.min(width - handleW * 0.5, width * root.norm))

        // Active left track segment
        Rectangle {
            anchors.verticalCenter: parent.verticalCenter
            x: 0
            width: Math.max(0, trackBox.handleCenter - trackBox.handleW * 0.5 - trackBox.handleGap)
            height: 8
            radius: 4
            color: Theme.primary
        }

        // Inactive right track segment
        Rectangle {
            anchors.verticalCenter: parent.verticalCenter
            x: Math.min(parent.width, trackBox.handleCenter + trackBox.handleW * 0.5 + trackBox.handleGap)
            width: Math.max(0, parent.width - x)
            height: 8
            radius: 4
            color: Theme.tonalHigh
        }

        // Iconic M3 Expressive vertical pill handle
        Rectangle {
            anchors.verticalCenter: parent.verticalCenter
            x: trackBox.handleCenter - width * 0.5
            width: trackBox.handleW
            height: drag.pressed ? 24 : (drag.containsMouse ? 22 : 19)
            radius: width * 0.5
            color: Theme.primary

            Behavior on width { NumberAnimation { duration: ShellState.animMs(110); easing.type: Easing.OutCubic } }
            Behavior on height { NumberAnimation { duration: ShellState.animMs(115); easing.type: Easing.OutCubic } }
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

            onPressed: mouse => { root.dragStarted(); applyPos(mouse.x); }
            onPositionChanged: mouse => { if (pressed) applyPos(mouse.x); }
        }
    }
}
