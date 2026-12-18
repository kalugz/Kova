import QtQuick
import QtQuick.Layouts
import "../services"

// Kova Expressive Tonal Toggle Pill (Material 3 Expressive — ZERO icon boxes, ZERO borders)
// Active pills flip cleanly to bold tonal accent fill with WCAG-safe ink and morph corner radius.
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

    readonly property color activeInk: Theme.contrastInk(accentColor)

    Layout.fillWidth: true
    implicitHeight: Theme.tileH
    radius: tileMouse.pressed ? Theme.rSm : (active ? Theme.rLg : Theme.rMd)
    clip: true

    scale: tileMouse.pressed ? 0.968 : 1.0
    Behavior on scale { NumberAnimation { duration: ShellState.animMs(115); easing.type: Easing.OutCubic } }
    Behavior on radius { NumberAnimation { duration: ShellState.animMs(160); easing.type: Easing.OutCubic } }

    onActiveChanged: glyphPop.restart()

    StateLayer {
        rippleColor: tile.active ? tile.activeInk : Theme.fgSurface
        maxOpacity: Theme.isDark ? 0.20 : 0.14
    }

    color: {
        if (active) {
            return tileMouse.containsMouse
                ? (Theme.isDark ? Qt.lighter(accentColor, 1.07) : Qt.darker(accentColor, 1.06))
                : accentColor;
        }
        if (tileMouse.containsMouse) return Theme.tonalHigh;
        return Theme.tonalMid;
    }

    border.width: 0
    Behavior on color { ColorAnimation { duration: ShellState.animMs(125); easing.type: Easing.OutCubic } }

    RowLayout {
        anchors.fill: parent
        anchors.leftMargin: Theme.padMd
        anchors.rightMargin: Theme.padSm
        spacing: Theme.gapSm + 2

        // Direct crisp Nerd Font glyph — no square icon badge clutter!
        Text {
            id: glyphTxt
            visible: tile.icon.length > 0
            text: tile.icon
            font.family: Theme.fontIcon
            font.pixelSize: Theme.isCompact ? 17 : 19
            color: tile.active ? tile.activeInk : Theme.fgSurfaceVariant
            Layout.alignment: Qt.AlignVCenter
            Behavior on color { ColorAnimation { duration: ShellState.animMs(120) } }

            SequentialAnimation {
                id: glyphPop
                NumberAnimation { target: glyphTxt; property: "scale"; to: 1.15; duration: ShellState.animMs(80); easing.type: Easing.OutQuad }
                NumberAnimation { target: glyphTxt; property: "scale"; to: 1.0; duration: ShellState.animMs(140); easing.type: Easing.OutBack; easing.overshoot: 0.9 }
            }
        }

        // Crisp 2-line typographic hierarchy
        ColumnLayout {
            Layout.fillWidth: true
            spacing: 1

            Text {
                text: tile.title
                font.family: Theme.fontUi
                font.pixelSize: Theme.isCompact ? 12 : 13
                font.weight: Font.DemiBold
                color: tile.active ? tile.activeInk : Theme.fgSurface
                elide: Text.ElideRight
                Layout.fillWidth: true
                Behavior on color { ColorAnimation { duration: ShellState.animMs(120) } }
            }

            Text {
                visible: tile.subtitle.length > 0
                text: tile.subtitle
                font.family: Theme.fontUi
                font.pixelSize: 10
                font.weight: Font.Medium
                color: tile.active ? tile.activeInk : Theme.fgSurfaceVariant
                opacity: tile.active ? 0.82 : 0.78
                elide: Text.ElideRight
                Layout.fillWidth: true
            }
        }

        // Quiet submenu chevron (RMB jumps straight to Settings tab)
        Text {
            visible: tile.hasSubmenu
            text: "󰅂"
            font.family: Theme.fontIcon
            font.pixelSize: 13
            color: tile.active ? tile.activeInk : Theme.fgSurfaceVariant
            opacity: tileMouse.containsMouse ? 0.90 : 0.38
            Behavior on opacity { NumberAnimation { duration: ShellState.animMs(110) } }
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
