import QtQuick
import QtQuick.Layouts
import "../services"

// Unified Vitrum Tactile Toggle Switch Row (macOS / Material 3 Expressive spring physics)
Rectangle {
    id: root

    property string icon: ""
    property string title: ""
    property string subtitle: ""
    property bool checked: false
    property color accentColor: Theme.primary
    property bool compact: false

    signal toggled()

    readonly property bool isSolid: ShellState.glassMode === "solid"
    readonly property bool isLiquid: ShellState.glassMode === "prism" || ShellState.glassMode === "optical"

    Layout.fillWidth: true
    implicitHeight: Math.max(compact ? 42 : 48, rowContent.implicitHeight + (compact ? 12 : 16))
    radius: compact ? 13 : 15

    color: toggleMouse.containsMouse
        ? Qt.rgba(Theme.surfaceContainerHighest.r, Theme.surfaceContainerHighest.g, Theme.surfaceContainerHighest.b, isSolid ? 0.88 : (isLiquid ? (Theme.isDark ? 0.18 : 0.30) : (Theme.isDark ? 0.42 : 0.56)))
        : (checked
            ? Qt.rgba(accentColor.r, accentColor.g, accentColor.b, isSolid ? 0.14 : (isLiquid ? (Theme.isDark ? 0.14 : 0.12) : (Theme.isDark ? 0.12 : 0.10)))
            : Qt.rgba(Theme.surfaceContainerLow.r, Theme.surfaceContainerLow.g, Theme.surfaceContainerLow.b, isSolid ? 0.55 : (isLiquid ? (Theme.isDark ? 0.06 : 0.12) : (Theme.isDark ? 0.18 : 0.26))))

    border.width: 1
    border.color: checked
        ? Qt.rgba(accentColor.r, accentColor.g, accentColor.b, isLiquid ? 0.46 : 0.36)
        : (toggleMouse.containsMouse
            ? Qt.rgba(1, 1, 1, isLiquid ? (Theme.isDark ? 0.28 : 0.65) : 0.48)
            : Qt.rgba(1, 1, 1, isLiquid ? (Theme.isDark ? 0.13 : 0.40) : (Theme.isDark ? 0.08 : 0.28)))

    Behavior on color { ColorAnimation { duration: ShellState.animMs(150); easing.type: Easing.OutCubic } }
    Behavior on border.color { ColorAnimation { duration: ShellState.animMs(150) } }

    RowLayout {
        id: rowContent
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.verticalCenter: parent.verticalCenter
        anchors.leftMargin: root.compact ? 10 : 12
        anchors.rightMargin: root.compact ? 10 : 12
        spacing: 10

        // Tinted squircle icon badge
        Rectangle {
            visible: root.icon.length > 0
            implicitWidth: root.compact ? 28 : 32
            implicitHeight: root.compact ? 28 : 32
            radius: root.compact ? 9 : 10
            color: root.checked
                ? Qt.rgba(root.accentColor.r, root.accentColor.g, root.accentColor.b, Theme.isDark ? 0.28 : 0.20)
                : Qt.rgba(Theme.fgSurfaceVariant.r, Theme.fgSurfaceVariant.g, Theme.fgSurfaceVariant.b, Theme.isDark ? 0.14 : 0.12)
            Behavior on color { ColorAnimation { duration: ShellState.animMs(160) } }

            Text {
                anchors.centerIn: parent
                text: root.icon
                font.family: Theme.fontIcon
                font.pixelSize: root.compact ? 14 : 16
                color: root.checked ? root.accentColor : Theme.fgSurfaceVariant
                Behavior on color { ColorAnimation { duration: ShellState.animMs(160) } }
            }
        }

        ColumnLayout {
            Layout.fillWidth: true
            spacing: 1

            Text {
                text: root.title
                font.family: Theme.fontUi
                font.pixelSize: root.compact ? 12 : 13
                font.weight: root.checked ? Font.DemiBold : Font.Medium
                color: Theme.fgSurface
                elide: Text.ElideRight
                Layout.fillWidth: true
            }

            Text {
                visible: root.subtitle.length > 0
                text: root.subtitle
                font.family: Theme.fontUi
                font.pixelSize: 11
                color: Theme.fgSurfaceVariant
                opacity: 0.80
                wrapMode: Text.WordWrap
                Layout.fillWidth: true
            }
        }

        // Tactile Apple/M3 spring pill switch
        Rectangle {
            id: track
            implicitWidth: 44
            implicitHeight: 24
            radius: 12
            color: root.checked
                ? root.accentColor
                : Qt.rgba(Theme.fgSurfaceVariant.r, Theme.fgSurfaceVariant.g, Theme.fgSurfaceVariant.b, Theme.isDark ? 0.30 : 0.28)
            border.width: root.checked ? 0 : 1
            border.color: Qt.rgba(1, 1, 1, Theme.isDark ? 0.12 : 0.35)
            Behavior on color { ColorAnimation { duration: ShellState.animMs(180); easing.type: Easing.OutCubic } }

            Rectangle {
                id: thumb
                readonly property real thumbW: toggleMouse.pressed ? 22 : 18
                width: thumbW
                height: 18
                radius: 9
                anchors.verticalCenter: parent.verticalCenter
                x: root.checked ? (track.width - width - 3) : 3
                color: root.checked ? Theme.fgPrimary : "#ffffff"
                border.width: root.checked ? 0 : 1
                border.color: Qt.rgba(0, 0, 0, 0.14)

                Behavior on x { NumberAnimation { duration: ShellState.animMs(190); easing.type: Easing.OutBack; easing.overshoot: 0.65 } }
                Behavior on width { NumberAnimation { duration: ShellState.animMs(120); easing.type: Easing.OutCubic } }
            }
        }
    }

    MouseArea {
        id: toggleMouse
        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onClicked: root.toggled()
    }
}
