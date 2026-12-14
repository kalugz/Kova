import QtQuick
import QtQuick.Layouts
import "../services"

// Płynny suwak parametrów do Ustawień Vitrum (z opisem, wartością i płynnym przeciąganiem)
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
        implicitHeight: 22

        Rectangle {
            anchors.verticalCenter: parent.verticalCenter
            anchors.left: parent.left
            anchors.right: parent.right
            height: 7
            radius: 3.5
            color: Qt.rgba(Theme.fgSurfaceVariant.r, Theme.fgSurfaceVariant.g, Theme.fgSurfaceVariant.b, 0.22)

            Rectangle {
                anchors.left: parent.left
                anchors.top: parent.top
                anchors.bottom: parent.bottom
                width: Math.max(7, parent.width * root.norm)
                radius: 3.5
                gradient: Gradient {
                    orientation: Gradient.Horizontal
                    GradientStop { position: 0.0; color: Theme.primary }
                    GradientStop { position: 1.0; color: Theme.tertiary }
                }
            }
        }

        // Uchwyt (Material 3 thumb)
        Rectangle {
            anchors.verticalCenter: parent.verticalCenter
            x: Math.max(0, Math.min(parent.width - width, parent.width * root.norm - width / 2))
            width: drag.pressed ? 20 : 16
            height: drag.pressed ? 20 : 16
            radius: width / 2
            color: Theme.primary
            border.width: 2
            border.color: Theme.fgPrimary
            Behavior on width { NumberAnimation { duration: 120 } }
            Behavior on height { NumberAnimation { duration: 120 } }
        }

        MouseArea {
            id: drag
            anchors.fill: parent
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
