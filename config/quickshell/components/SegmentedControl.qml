import QtQuick
import QtQuick.Layouts
import "../services"

// Apple macOS / Material 3 Gliding-Pill Segmented Control
// Expects `model` = array of { id: "...", label: "...", icon?: "..." }
Rectangle {
    id: seg

    property var model: []
    property var currentValue: ""
    property bool compact: false
    property color accentColor: Theme.primary

    signal selected(var itemId, int index)

    readonly property bool isSolid: ShellState.glassMode === "solid"
    readonly property bool isLiquid: ShellState.glassMode === "prism" || ShellState.glassMode === "optical"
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
    implicitHeight: compact ? 34 : 42
    radius: compact ? 13 : 15

    color: isSolid
        ? Qt.rgba(Theme.surfaceContainerLow.r, Theme.surfaceContainerLow.g, Theme.surfaceContainerLow.b, 0.95)
        : (isLiquid
            ? Qt.rgba(Theme.surfaceContainerLow.r, Theme.surfaceContainerLow.g, Theme.surfaceContainerLow.b, Theme.isDark ? 0.15 : 0.24)
            : Qt.rgba(Theme.surfaceContainerLow.r, Theme.surfaceContainerLow.g, Theme.surfaceContainerLow.b, Theme.isDark ? 0.36 : 0.45))

    border.width: 1
    border.color: isLiquid
        ? Qt.rgba(1, 1, 1, Theme.isDark ? 0.20 : 0.55)
        : Qt.rgba(Theme.glassBorder.r, Theme.glassBorder.g, Theme.glassBorder.b, isSolid ? 0.50 : 0.35)

    // Smoothly gliding active indicator pill
    Rectangle {
        id: sliderPill
        visible: seg.count > 0 && seg.activeIndex >= 0
        readonly property real pad: 3
        readonly property real segW: seg.count > 0 ? ((seg.width - pad * 2) / seg.count) : 0

        y: pad
        height: seg.height - pad * 2
        x: pad + Math.max(0, seg.activeIndex) * segW
        width: Math.max(0, segW)
        radius: seg.radius - 2.5

        color: seg.isSolid
            ? Theme.primaryContainer
            : (seg.isLiquid
                ? Qt.rgba(Theme.primaryContainer.r, Theme.primaryContainer.g, Theme.primaryContainer.b, Theme.isDark ? 0.66 : 0.76)
                : Qt.rgba(Theme.primaryContainer.r, Theme.primaryContainer.g, Theme.primaryContainer.b, Theme.isDark ? 0.86 : 0.90))
        border.width: 1
        border.color: Qt.rgba(seg.accentColor.r, seg.accentColor.g, seg.accentColor.b, seg.isLiquid ? 0.72 : 0.55)

        // Subtle glass top highlight on active gliding capsule
        Rectangle {
            visible: seg.isLiquid
            anchors.left: parent.left
            anchors.right: parent.right
            anchors.top: parent.top
            anchors.leftMargin: 8
            anchors.rightMargin: 8
            height: 1
            color: Qt.rgba(1, 1, 1, Theme.isDark ? 0.36 : 0.85)
        }

        Behavior on x {
            NumberAnimation {
                duration: ShellState.animMs(230)
                easing.type: Easing.OutBack
                easing.overshoot: 0.42
            }
        }
        Behavior on width {
            NumberAnimation {
                duration: ShellState.animMs(180)
                easing.type: Easing.OutExpo
            }
        }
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

                // Subtle hover wash on inactive segments
                Rectangle {
                    anchors.fill: parent
                    anchors.margins: 1
                    radius: seg.radius - 3
                    color: (!optItem.isActive && optMouse.containsMouse)
                        ? Qt.rgba(Theme.fgSurface.r, Theme.fgSurface.g, Theme.fgSurface.b, Theme.isDark ? 0.08 : 0.07)
                        : "transparent"
                    Behavior on color { ColorAnimation { duration: 120 } }
                }

                RowLayout {
                    anchors.centerIn: parent
                    width: Math.min(implicitWidth, parent.width - 10)
                    spacing: 5

                    Text {
                        visible: optItem.itemIcon.length > 0
                        text: optItem.itemIcon
                        font.family: Theme.fontIcon
                        font.pixelSize: seg.compact ? 13 : 15
                        color: optItem.isActive ? Theme.fgPrimaryContainer : (optMouse.containsMouse ? Theme.primary : Theme.fgSurfaceVariant)
                        Behavior on color { ColorAnimation { duration: 140 } }
                    }

                    Text {
                        visible: optItem.itemLabel.length > 0
                        text: optItem.itemLabel
                        font.family: Theme.fontUi
                        font.pixelSize: seg.compact ? 11 : 12
                        font.weight: optItem.isActive ? Font.DemiBold : Font.Medium
                        color: optItem.isActive ? Theme.fgPrimaryContainer : Theme.fgSurface
                        elide: Text.ElideRight
                        Layout.maximumWidth: optItem.width - (optItem.itemIcon.length > 0 ? 28 : 12)
                        Behavior on color { ColorAnimation { duration: 140 } }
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
