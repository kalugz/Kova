import QtQuick
import QtQuick.Layouts
import "../services"

// Unified Vitrum Inset Section Card (macOS Tahoe / Material 3 Expressive)
// Adapts automatically to Solid (No Blur), Silk Frosted, and Liquid Glass across all 10 themes.
Rectangle {
    id: card

    property string title: ""
    property string subtitle: ""
    property string icon: ""
    property color accentColor: Theme.primary
    property real contentSpacing: 11
    property int cardPadding: 14
    property int cardRadius: 20

    default property alias content: bodyCol.data
    property alias headerExtra: extraSlot.data

    readonly property bool isSolid: ShellState.glassMode === "solid"
    readonly property bool isLiquid: ShellState.glassMode === "prism" || ShellState.glassMode === "optical"

    Layout.fillWidth: true
    implicitHeight: outerCol.implicitHeight + cardPadding * 2
    radius: cardRadius

    color: isSolid
        ? Qt.rgba(Theme.surfaceContainerHigh.r, Theme.surfaceContainerHigh.g, Theme.surfaceContainerHigh.b, 0.96)
        : (isLiquid
            ? Qt.rgba(Theme.surfaceContainerHigh.r, Theme.surfaceContainerHigh.g, Theme.surfaceContainerHigh.b, Theme.isDark ? 0.11 : 0.18)
            : Qt.rgba(Theme.surfaceContainerHigh.r, Theme.surfaceContainerHigh.g, Theme.surfaceContainerHigh.b, Theme.isDark ? 0.28 : 0.42))

    border.width: 1
    border.color: isSolid
        ? Qt.rgba(Theme.glassBorder.r, Theme.glassBorder.g, Theme.glassBorder.b, Theme.isDark ? 0.48 : 0.68)
        : (isLiquid
            ? Qt.rgba(1, 1, 1, Theme.isDark ? 0.19 : 0.58)
            : Qt.rgba(1, 1, 1, Theme.isDark ? 0.13 : 0.48))

    // Crystal liquid glass top dome sheen in Liquid Glass mode
    Rectangle {
        visible: card.isLiquid
        anchors.fill: parent
        radius: card.cardRadius
        gradient: Gradient {
            GradientStop { position: 0.0; color: Qt.rgba(1, 1, 1, Theme.isDark ? 0.07 : 0.26) }
            GradientStop { position: 0.32; color: "transparent" }
            GradientStop { position: 1.0; color: Qt.rgba(1, 1, 1, Theme.isDark ? 0.02 : 0.08) }
        }
    }

    // Subtle top optical specular highlight in translucent glass modes
    Rectangle {
        visible: !card.isSolid
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.top: parent.top
        anchors.leftMargin: card.cardRadius * 0.7
        anchors.rightMargin: card.cardRadius * 0.7
        height: 1
        color: Qt.rgba(1, 1, 1, card.isLiquid ? (Theme.isDark ? 0.28 : 0.82) : (Theme.isDark ? 0.14 : 0.65))
    }

    ColumnLayout {
        id: outerCol
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.top: parent.top
        anchors.margins: card.cardPadding
        spacing: 12

        // Optional section header with tinted icon badge + title/subtitle + optional right actions
        RowLayout {
            visible: card.title.length > 0 || extraSlot.children.length > 0
            Layout.fillWidth: true
            spacing: 10

            Rectangle {
                visible: card.icon.length > 0
                implicitWidth: 28
                implicitHeight: 28
                radius: 9
                color: Qt.rgba(card.accentColor.r, card.accentColor.g, card.accentColor.b, Theme.isDark ? 0.18 : 0.14)
                border.width: 1
                border.color: Qt.rgba(card.accentColor.r, card.accentColor.g, card.accentColor.b, 0.30)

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
                    opacity: 0.82
                    wrapMode: Text.WordWrap
                    Layout.fillWidth: true
                }
            }

            RowLayout {
                id: extraSlot
                spacing: 6
            }
        }

        // Hairline separator below header
        Rectangle {
            visible: card.title.length > 0 && bodyCol.children.length > 0
            Layout.fillWidth: true
            height: 1
            color: Theme.glassBorder
            opacity: card.isSolid ? 0.45 : 0.30
        }

        // Card body
        ColumnLayout {
            id: bodyCol
            Layout.fillWidth: true
            spacing: card.contentSpacing
        }
    }
}
