import QtQuick
import QtQuick.Layouts
import "../services"

// Kova M3 Expressive Switch Row (ZERO icon boxes, expanding M3 thumb, snappy motion)
Rectangle {
    id: root

    property string icon: ""
    property string title: ""
    property string subtitle: ""
    property bool checked: false
    property color accentColor: Theme.primary
    property bool compact: false

    signal toggled()

    readonly property color checkedInk: Theme.contrastInk(accentColor)

    Layout.fillWidth: true
    implicitHeight: Math.max(compact ? Theme.rowH - 6 : Theme.rowH, rowContent.implicitHeight + (compact ? 10 : 14))
    radius: Theme.rMd
    clip: true
    border.width: 0

    color: toggleMouse.containsMouse ? Theme.tonalHover : "transparent"
    Behavior on color { ColorAnimation { duration: ShellState.animMs(115); easing.type: Easing.OutCubic } }

    StateLayer {
        rippleColor: root.checked ? root.accentColor : Theme.fgSurface
        maxOpacity: Theme.isDark ? 0.16 : 0.12
    }

    RowLayout {
        id: rowContent
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.verticalCenter: parent.verticalCenter
        anchors.leftMargin: root.compact ? Theme.padSm : Theme.padSm + 2
        anchors.rightMargin: root.compact ? Theme.padSm : Theme.padSm + 2
        spacing: Theme.gapSm + 2

        // Clean direct Nerd Font glyph (no icon badge box!)
        Text {
            visible: root.icon.length > 0
            text: root.icon
            font.family: Theme.fontIcon
            font.pixelSize: root.compact ? 15 : 17
            color: root.checked ? root.accentColor : Theme.fgSurfaceVariant
            Layout.alignment: Qt.AlignVCenter
            Behavior on color { ColorAnimation { duration: ShellState.animMs(125) } }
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
                opacity: 0.78
                wrapMode: Text.WordWrap
                Layout.fillWidth: true
            }
        }

        // Authentic Material 3 Expressive pill switch (thumb scales 14px -> 18px -> 21px on press)
        Rectangle {
            id: track
            implicitWidth: 44
            implicitHeight: 24
            radius: 12
            color: root.checked ? root.accentColor : Theme.tonalHigh
            border.width: root.checked ? 0 : 1
            border.color: Qt.rgba(Theme.outline.r, Theme.outline.g, Theme.outline.b, 0.55)
            Behavior on color { ColorAnimation { duration: ShellState.animMs(135); easing.type: Easing.OutCubic } }

            Rectangle {
                id: thumb
                readonly property int sz: toggleMouse.pressed ? 20 : (root.checked ? 18 : 14)
                width: sz
                height: sz
                radius: sz / 2
                anchors.verticalCenter: parent.verticalCenter
                x: root.checked ? (track.width - width - 3) : Math.max(3, (24 - width) / 2)
                color: root.checked ? root.checkedInk : Theme.outline

                Behavior on x { NumberAnimation { duration: ShellState.animMs(145); easing.type: Easing.OutCubic } }
                Behavior on width { NumberAnimation { duration: ShellState.animMs(110); easing.type: Easing.OutCubic } }
                Behavior on height { NumberAnimation { duration: ShellState.animMs(110); easing.type: Easing.OutCubic } }
                Behavior on color { ColorAnimation { duration: ShellState.animMs(120) } }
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
