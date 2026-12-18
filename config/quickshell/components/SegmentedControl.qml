import QtQuick
import QtQuick.Layouts
import "../services"

// Kova M3 Tonal Gliding Segmented Control (ZERO borders, snappy OutExpo glide)
// Expects `model` = array of { id: "...", label: "...", icon?: "..." }
Rectangle {
    id: seg

    property var model: []
    property var currentValue: ""
    property bool compact: false
    property color accentColor: Theme.primary

    signal selected(var itemId, int index)

    readonly property int count: Array.isArray(model) ? model.length : 0
    readonly property int activeIndex: {
        if (!Array.isArray(model)) return -1;
        for (let i = 0; i < model.length; i++) {
            const it = model[i];
            const val = (typeof it === "object" && it !== null) ? (it.id !== undefined ? it.id : it.value) : it;
            if (val === currentValue) return i;
        }
        return -1;
    }

    Layout.fillWidth: true
    implicitHeight: compact ? Math.max(30, Theme.controlH - 4) : Theme.controlH
    radius: Theme.rMd
    color: Theme.tonalLow
    border.width: 0

    Behavior on radius { NumberAnimation { duration: ShellState.animMs(140); easing.type: Easing.OutCubic } }

    // Snappy gliding M3 tonal active pill
    Rectangle {
        id: sliderPill
        visible: seg.count > 0 && seg.activeIndex >= 0
        readonly property real pad: 3
        readonly property real segW: seg.count > 0 ? ((seg.width - pad * 2) / seg.count) : 0

        y: pad
        height: seg.height - pad * 2
        x: pad + Math.max(0, seg.activeIndex) * segW
        width: Math.max(0, segW)
        radius: Math.max(2, seg.radius - 2)

        color: Theme.primaryContainer
        border.width: 0

        Behavior on x { NumberAnimation { duration: ShellState.animMs(165); easing.type: Easing.OutExpo } }
        Behavior on width { NumberAnimation { duration: ShellState.animMs(150); easing.type: Easing.OutExpo } }
        Behavior on color { ColorAnimation { duration: ShellState.animMs(130) } }
    }

    Row {
        anchors.fill: parent
        anchors.margins: 3

        Repeater {
            model: seg.model

            Item {
                id: optItem
                required property var modelData
                required property int index

                readonly property bool isObj: typeof modelData === "object" && modelData !== null
                readonly property var itemId: isObj ? (modelData.id !== undefined ? modelData.id : modelData.value) : modelData
                readonly property string itemLabel: isObj ? String(modelData.label || "") : String(modelData)
                readonly property string itemIcon: isObj ? String(modelData.icon || "") : ""
                readonly property bool isActive: index === seg.activeIndex

                width: seg.count > 0 ? (parent.width / seg.count) : 0
                height: parent.height

                Rectangle {
                    anchors.fill: parent
                    radius: Math.max(2, seg.radius - 3)
                    color: (!optItem.isActive && optMouse.containsMouse) ? Theme.tonalHover : "transparent"
                    Behavior on color { ColorAnimation { duration: ShellState.animMs(100) } }
                }

                RowLayout {
                    anchors.centerIn: parent
                    width: Math.min(implicitWidth, parent.width - 8)
                    spacing: 5

                    Text {
                        visible: optItem.itemIcon.length > 0
                        text: optItem.itemIcon
                        font.family: Theme.fontIcon
                        font.pixelSize: seg.compact ? 13 : 14
                        color: optItem.isActive ? Theme.fgPrimaryContainer : (optMouse.containsMouse ? Theme.fgSurface : Theme.fgSurfaceVariant)
                        Behavior on color { ColorAnimation { duration: ShellState.animMs(115) } }
                    }

                    Text {
                        visible: optItem.itemLabel.length > 0
                        text: optItem.itemLabel
                        font.family: Theme.fontUi
                        font.pixelSize: seg.compact ? 11 : 12
                        font.weight: optItem.isActive ? Font.DemiBold : Font.Medium
                        color: optItem.isActive ? Theme.fgPrimaryContainer : Theme.fgSurface
                        elide: Text.ElideRight
                        Layout.maximumWidth: optItem.width - (optItem.itemIcon.length > 0 ? 24 : 10)
                        Behavior on color { ColorAnimation { duration: ShellState.animMs(115) } }
                    }
                }

                MouseArea {
                    id: optMouse
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: seg.selected(optItem.itemId, optItem.index)
                }
            }
        }
    }
}
