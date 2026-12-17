import QtQuick
import QtQuick.Layouts
import "../services"

// Vitrum Bento Quick-Toggle Tile (macOS Tahoe / Material 3 Expressive)
// Features tinted squircle icon badge, 2-line title + live status hierarchy,
// subtle press physics, and automatic Solid / Frosted / Liquid Glass adaptation.
Rectangle {
    id: tile

    property string icon: ""
    property string title: ""
    property string subtitle: ""
    property bool active: false
    property color accentColor: Theme.primary
    property bool hasSubmenu: false

    signal clicked()
    signal rightClicked()

    readonly property bool isSolid: ShellState.glassMode === "solid"
    readonly property bool isLiquid: ShellState.glassMode === "prism" || ShellState.glassMode === "optical"

    Layout.fillWidth: true
    implicitHeight: 58
    radius: 17

    scale: tileMouse.pressed ? 0.972 : 1.0
    Behavior on scale { NumberAnimation { duration: ShellState.animMs(130); easing.type: Easing.OutCubic } }

    color: {
        if (active) {
            if (tileMouse.containsMouse) {
                return Qt.rgba(Theme.primaryContainer.r, Theme.primaryContainer.g, Theme.primaryContainer.b, isSolid ? 0.98 : (isLiquid ? (Theme.isDark ? 0.56 : 0.68) : (Theme.isDark ? 0.82 : 0.90)));
            }
            return Qt.rgba(Theme.primaryContainer.r, Theme.primaryContainer.g, Theme.primaryContainer.b, isSolid ? 0.92 : (isLiquid ? (Theme.isDark ? 0.44 : 0.56) : (Theme.isDark ? 0.66 : 0.78)));
        }
        if (tileMouse.containsMouse) {
            return Qt.rgba(Theme.surfaceContainerHighest.r, Theme.surfaceContainerHighest.g, Theme.surfaceContainerHighest.b, isSolid ? 0.94 : (isLiquid ? (Theme.isDark ? 0.22 : 0.34) : (Theme.isDark ? 0.44 : 0.58)));
        }
        return Qt.rgba(Theme.surfaceContainerHigh.r, Theme.surfaceContainerHigh.g, Theme.surfaceContainerHigh.b, isSolid ? 0.88 : (isLiquid ? (Theme.isDark ? 0.11 : 0.20) : (Theme.isDark ? 0.28 : 0.42)));
    }

    border.width: 1
    border.color: active
        ? Qt.rgba(accentColor.r, accentColor.g, accentColor.b, tileMouse.containsMouse ? 0.80 : 0.56)
        : (tileMouse.containsMouse
            ? Qt.rgba(1, 1, 1, isLiquid ? (Theme.isDark ? 0.32 : 0.72) : 0.50)
            : Qt.rgba(1, 1, 1, isSolid ? 0.14 : (isLiquid ? (Theme.isDark ? 0.21 : 0.58) : (Theme.isDark ? 0.11 : 0.42))))

    Behavior on color { ColorAnimation { duration: ShellState.animMs(160); easing.type: Easing.OutCubic } }
    Behavior on border.color { ColorAnimation { duration: ShellState.animMs(160) } }

    // Crystal liquid glass top dome sheen in Liquid Glass mode
    Rectangle {
        visible: tile.isLiquid
        anchors.fill: parent
        radius: tile.radius
        gradient: Gradient {
            GradientStop { position: 0.0; color: Qt.rgba(1, 1, 1, tile.active ? (Theme.isDark ? 0.14 : 0.38) : (Theme.isDark ? 0.10 : 0.30)) }
            GradientStop { position: 0.48; color: "transparent" }
            GradientStop { position: 1.0; color: Qt.rgba(1, 1, 1, Theme.isDark ? 0.03 : 0.10) }
        }
    }

    // Top specular highlight edge in Glass modes
    Rectangle {
        visible: !tile.isSolid
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.top: parent.top
        anchors.leftMargin: 14
        anchors.rightMargin: 14
        height: 1
        color: Qt.rgba(1, 1, 1, tile.isLiquid
            ? (tile.active ? (Theme.isDark ? 0.36 : 0.88) : (Theme.isDark ? 0.26 : 0.76))
            : (tile.active ? (Theme.isDark ? 0.24 : 0.72) : (Theme.isDark ? 0.12 : 0.55)))
    }

    RowLayout {
        anchors.fill: parent
        anchors.leftMargin: 10
        anchors.rightMargin: 10
        spacing: 10

        // Squircle Icon Badge
        Rectangle {
            implicitWidth: 34
            implicitHeight: 34
            radius: 11
            color: tile.active
                ? tile.accentColor
                : Qt.rgba(Theme.fgSurfaceVariant.r, Theme.fgSurfaceVariant.g, Theme.fgSurfaceVariant.b, Theme.isDark ? 0.16 : 0.14)
            Behavior on color { ColorAnimation { duration: ShellState.animMs(170); easing.type: Easing.OutCubic } }

            Text {
                anchors.centerIn: parent
                text: tile.icon
                font.family: Theme.fontIcon
                font.pixelSize: 16
                color: tile.active ? Theme.fgPrimary : Theme.fgSurfaceVariant
                Behavior on color { ColorAnimation { duration: ShellState.animMs(170) } }
            }
        }

        // Two-line Title + Live Status Subtitle
        ColumnLayout {
            Layout.fillWidth: true
            spacing: 1

            Text {
                text: tile.title
                font.family: Theme.fontUi
                font.pixelSize: 12
                font.weight: Font.DemiBold
                color: tile.active ? Theme.fgPrimaryContainer : Theme.fgSurface
                elide: Text.ElideRight
                Layout.fillWidth: true
            }

            Text {
                visible: tile.subtitle.length > 0
                text: tile.subtitle
                font.family: Theme.fontUi
                font.pixelSize: 10
                font.weight: Font.Medium
                color: tile.active ? Theme.fgPrimaryContainer : Theme.fgSurfaceVariant
                opacity: tile.active ? 0.85 : 0.78
                elide: Text.ElideRight
                Layout.fillWidth: true
            }
        }

        // Subtle submenu affordance chevron (RMB jumps to Settings)
        Text {
            visible: tile.hasSubmenu
            text: "󰅂"
            font.family: Theme.fontIcon
            font.pixelSize: 13
            color: tile.active ? Theme.fgPrimaryContainer : Theme.fgSurfaceVariant
            opacity: tileMouse.containsMouse ? 0.85 : 0.35
            Behavior on opacity { NumberAnimation { duration: 140 } }
        }
    }

    MouseArea {
        id: tileMouse
        anchors.fill: parent
        hoverEnabled: true
        acceptedButtons: Qt.LeftButton | Qt.RightButton
        cursorShape: Qt.PointingHandCursor
        onClicked: mouse => {
            if (mouse.button === Qt.RightButton) tile.rightClicked();
            else tile.clicked();
        }
    }
}
