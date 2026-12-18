import QtQuick
import QtQuick.Layouts
import "../services"

// Kova M3 Expressive Capsule Slider (Audio / Brightness — pure solid accent fill, ZERO glass sheen)
Rectangle {
    id: root

    property real value: 0.5        // 0.0 .. 1.0
    property bool muted: false
    property string icon: "󰕾"
    property string label: "Volume"

    signal moved(real newValue)
    signal iconClicked()

    readonly property real displayVal: muted ? 0.0 : Math.max(0.0, Math.min(1.0, value))

    implicitHeight: Theme.isCompact ? 34 : 38
    radius: Theme.rMd
    clip: true
    color: Theme.tonalMid
    border.width: muted ? 1 : 0
    border.color: Qt.rgba(Theme.errorColor.r, Theme.errorColor.g, Theme.errorColor.b, 0.55)

    Behavior on radius { NumberAnimation { duration: ShellState.animMs(140); easing.type: Easing.OutCubic } }

    // Solid Material 3 accent level fill
    Rectangle {
        anchors.left: parent.left
        anchors.top: parent.top
        anchors.bottom: parent.bottom
        width: root.displayVal > 0.005 ? Math.max(root.height, parent.width * root.displayVal) : 0
        radius: root.radius
        opacity: root.muted ? 0.0 : 1.0
        color: Theme.primary

        Behavior on width {
            enabled: !dragArea.pressed
            NumberAnimation { duration: ShellState.animMs(110); easing.type: Easing.OutCubic }
        }
        Behavior on opacity { NumberAnimation { duration: ShellState.animMs(120) } }
    }

    // Drag & wheel area across the capsule (right of the mute button)
    MouseArea {
        id: dragArea
        anchors.fill: parent
        anchors.leftMargin: 36
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor

        function updateFromX(mx) {
            const total = Math.max(1, root.width - 36);
            const frac = Math.max(0.0, Math.min(1.0, mx / total));
            root.moved(frac);
        }

        onPressed: mouse => updateFromX(mouse.x)
        onPositionChanged: mouse => {
            if (pressed) updateFromX(mouse.x);
        }
        onWheel: wheel => {
            const step = wheel.angleDelta.y > 0 ? 0.05 : -0.05;
            root.moved(Math.max(0.0, Math.min(1.0, root.value + step)));
        }
    }

    RowLayout {
        anchors.fill: parent
        anchors.leftMargin: 5
        anchors.rightMargin: 12
        spacing: 6

        Item {
            implicitWidth: 28
            implicitHeight: 28

            Text {
                anchors.centerIn: parent
                text: root.icon
                font.family: Theme.fontIcon
                font.pixelSize: 16
                color: root.muted
                    ? Theme.errorColor
                    : (root.displayVal > 0.12 ? Theme.fgPrimary : Theme.fgSurface)
            }

            MouseArea {
                anchors.fill: parent
                cursorShape: Qt.PointingHandCursor
                onClicked: root.iconClicked()
            }
        }

        Text {
            text: root.label
            font.family: Theme.fontUi
            font.pixelSize: 12
            font.weight: Font.Medium
            color: root.displayVal > 0.35 ? Theme.fgPrimary : Theme.fgSurface
            Layout.fillWidth: true
            elide: Text.ElideRight
        }

        Text {
            text: root.muted ? "MUTE" : (Math.round(root.value * 100) + "%")
            font.family: Theme.fontMono
            font.pixelSize: 11
            font.bold: true
            color: root.muted
                ? Theme.errorColor
                : (root.displayVal > 0.82 ? Theme.fgPrimary : Theme.fgSurface)
        }
    }
}
