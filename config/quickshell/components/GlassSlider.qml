import QtQuick
import QtQuick.Layouts
import "../services"

// Capsule slider inspired by Apple Control Center + Material 3 Expressive
Rectangle {
    id: root

    property real value: 0.5        // 0.0 .. 1.0
    property bool muted: false
    property string icon: "󰕾"
    property string label: "Volume"

    signal moved(real newValue)
    signal iconClicked()

    readonly property real displayVal: muted ? 0.0 : Math.max(0.0, Math.min(1.0, value))
    readonly property bool isSolid: ShellState.glassMode === "solid"
    readonly property bool isLiquid: ShellState.liquidGlass && !isSolid

    implicitHeight: 40
    radius: 20
    clip: true
    scale: dragArea.pressed ? 1.012 : 1.0
    Behavior on scale { NumberAnimation { duration: ShellState.animMs(140); easing.type: Easing.OutCubic } }

    color: isSolid
        ? Qt.rgba(Theme.surfaceContainerLow.r, Theme.surfaceContainerLow.g, Theme.surfaceContainerLow.b, 0.96)
        : Qt.rgba(Theme.surfaceContainerLow.r, Theme.surfaceContainerLow.g, Theme.surfaceContainerLow.b, isLiquid ? (Theme.isDark ? 0.16 : 0.24) : 0.56)
    border.width: 1
    border.color: muted
        ? Qt.rgba(Theme.errorColor.r, Theme.errorColor.g, Theme.errorColor.b, 0.55)
        : (dragArea.pressed
            ? Qt.rgba(Theme.primary.r, Theme.primary.g, Theme.primary.b, 0.82)
            : (isLiquid ? Qt.rgba(1, 1, 1, Theme.isDark ? 0.22 : 0.58) : Qt.rgba(Theme.glassBorder.r, Theme.glassBorder.g, Theme.glassBorder.b, isSolid ? 0.55 : 0.40)))

    Behavior on border.color { ColorAnimation { duration: 160 } }

    // Filled level bar
    Rectangle {
        anchors.left: parent.left
        anchors.top: parent.top
        anchors.bottom: parent.bottom
        width: root.displayVal > 0.005 ? Math.max(root.height, parent.width * root.displayVal) : 0
        radius: root.radius
        opacity: root.muted ? 0.0 : 1.0

        gradient: Gradient {
            orientation: Gradient.Horizontal
            GradientStop { position: 0.0; color: Qt.rgba(Theme.primary.r, Theme.primary.g, Theme.primary.b, root.isLiquid ? 0.80 : 0.90) }
            GradientStop { position: 1.0; color: Qt.rgba(Theme.tertiary.r, Theme.tertiary.g, Theme.tertiary.b, root.isLiquid ? 0.78 : 0.88) }
        }

        Behavior on width {
            enabled: !dragArea.pressed
            NumberAnimation { duration: 140; easing.type: Easing.OutCubic }
        }
        Behavior on opacity { NumberAnimation { duration: 150 } }
    }

    // Glass specular highlight across the slider capsule
    Rectangle {
        anchors.fill: parent
        radius: root.radius
        visible: root.isLiquid
        gradient: Gradient {
            GradientStop { position: 0.0; color: Qt.rgba(1, 1, 1, Theme.isDark ? 0.16 : 0.42) }
            GradientStop { position: 0.45; color: "transparent" }
        }
    }

    // Drag area across the capsule (from x=38 to the right edge)
    MouseArea {
        id: dragArea
        anchors.fill: parent
        anchors.leftMargin: 38
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor

        function updateFromX(mx) {
            const total = Math.max(1, root.width - 38);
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

    // Left icon (clickable to mute) + label + percentage on the right
    RowLayout {
        anchors.fill: parent
        anchors.leftMargin: 6
        anchors.rightMargin: 14
        spacing: 8

        Item {
            implicitWidth: 30
            implicitHeight: 30

            Text {
                anchors.centerIn: parent
                text: root.icon
                font.family: Theme.fontIcon
                font.pixelSize: 17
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
