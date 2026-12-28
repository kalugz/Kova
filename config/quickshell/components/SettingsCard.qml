import QtQuick
import QtQuick.Layouts
import "../services"

// Kova Tonal Section Container (Material 3 Expressive — pure tonal elevation, ZERO borders, ZERO icon boxes)
Rectangle {
    id: card

    property string title: ""
    property string subtitle: ""
    property string icon: ""
    property color accentColor: Theme.primary
    property real contentSpacing: Theme.gapSm + 2
    property int cardPadding: Theme.padLg
    property int cardRadius: Theme.rLg
    property bool accentBorder: false

    default property alias content: bodyCol.data
    property alias headerExtra: extraSlot.data

    Layout.fillWidth: true
    implicitHeight: outerCol.implicitHeight + cardPadding * 2
    radius: cardRadius
    color: Theme.tonalLow
    border.width: accentBorder ? 1.5 : 0
    border.color: accentBorder ? Theme.primary : "transparent"

    Behavior on radius { NumberAnimation { duration: ShellState.animMs(140); easing.type: Easing.OutCubic } }

    ColumnLayout {
        id: outerCol
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.top: parent.top
        anchors.margins: card.cardPadding
        spacing: Theme.gapSm + 2

        // Material 3 Expressive section header (soft circular tonal icon pill + title + subtitle)
        RowLayout {
            visible: card.title.length > 0 || extraSlot.children.length > 0
            Layout.fillWidth: true
            spacing: Theme.gapSm + 2

            Rectangle {
                visible: card.icon.length > 0
                implicitWidth: 30
                implicitHeight: 30
                radius: 15
                color: Theme.tonalMid
                Layout.alignment: Qt.AlignVCenter

                Text {
                    anchors.centerIn: parent
                    text: card.icon
                    font.family: Theme.fontIcon
                    font.pixelSize: 14
                    color: card.accentColor
                }
            }

            ColumnLayout {
                Layout.fillWidth: true
                spacing: 1

                Text {
                    visible: card.title.length > 0
                    text: card.title
                    font.family: Theme.fontUi
                    font.pixelSize: 13
                    font.weight: Font.DemiBold
                    color: Theme.fgSurface
                    elide: Text.ElideRight
                    Layout.fillWidth: true
                }

                Text {
                    visible: card.subtitle.length > 0
                    text: card.subtitle
                    font.family: Theme.fontUi
                    font.pixelSize: 11
                    color: Theme.fgSurfaceVariant
                    opacity: 0.78
                    wrapMode: Text.WordWrap
                    Layout.fillWidth: true
                }
            }

            RowLayout {
                id: extraSlot
                spacing: 6
            }
        }

        ColumnLayout {
            id: bodyCol
            Layout.fillWidth: true
            spacing: card.contentSpacing
        }
    }
}
