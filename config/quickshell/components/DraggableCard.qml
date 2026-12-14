import QtQuick
import "../services"

// Reusable draggable Liquid Glass card wrapper for DesktopWidgets
GlassPill {
    id: card

    required property Item canvasItem
    required property string widgetKey
    required property real normX
    required property real normY

    property bool isDragging: false
    property real liveX: 0
    property real liveY: 0

    readonly property real availW: Math.max(1, (canvasItem ? canvasItem.width : 1920) - width - 48)
    readonly property real availH: Math.max(1, (canvasItem ? canvasItem.height : 1080) - height - 152)

    x: isDragging ? liveX : Math.round((24 + normX * availW) / 8) * 8
    y: isDragging ? liveY : Math.round((68 + normY * availH) / 8) * 8
    z: isDragging ? 50 : 1
    scale: isDragging ? 1.03 : 1.0
    color: Qt.rgba(Theme.surfaceContainer.r, Theme.surfaceContainer.g, Theme.surfaceContainer.b, Theme.isDark ? 0.54 : 0.66)

    border.width: (isDragging || ShellState.desktopEditMode) ? 1.5 : 1
    border.color: isDragging
        ? Theme.primary
        : (ShellState.desktopEditMode
            ? Qt.rgba(Theme.primary.r, Theme.primary.g, Theme.primary.b, 0.72)
            : (ShellState.liquidGlass
                ? Qt.rgba(1, 1, 1, Theme.isDark ? 0.28 : 0.65)
                : Qt.rgba(1, 1, 1, Theme.isDark ? 0.12 : 0.38)))

    Behavior on x { enabled: !card.isDragging; NumberAnimation { duration: 220; easing.type: Easing.OutCubic } }
    Behavior on y { enabled: !card.isDragging; NumberAnimation { duration: 220; easing.type: Easing.OutCubic } }
    Behavior on scale { NumberAnimation { duration: 160; easing.type: Easing.OutCubic } }

    // Background drag surface (interactive child buttons sit above in sibling order)
    MouseArea {
        id: dragArea
        anchors.fill: parent
        hoverEnabled: true
        cursorShape: card.isDragging ? Qt.ClosedHandCursor : Qt.OpenHandCursor

        property real pressCanvasX: 0
        property real pressCanvasY: 0
        property real startItemX: 0
        property real startItemY: 0

        onPressed: mouse => {
            if (!card.canvasItem) return;
            const pt = mapToItem(card.canvasItem, mouse.x, mouse.y);
            pressCanvasX = pt.x;
            pressCanvasY = pt.y;
            startItemX = card.x;
            startItemY = card.y;
            card.liveX = card.x;
            card.liveY = card.y;
            card.isDragging = true;
        }

        onPositionChanged: mouse => {
            if (!card.isDragging || !card.canvasItem) return;
            const pt = mapToItem(card.canvasItem, mouse.x, mouse.y);
            const rawX = startItemX + (pt.x - pressCanvasX);
            const rawY = startItemY + (pt.y - pressCanvasY);
            const snappedX = Math.round(rawX / 8) * 8;
            const snappedY = Math.round(rawY / 8) * 8;
            card.liveX = Math.max(24, Math.min(card.canvasItem.width - card.width - 24, snappedX));
            card.liveY = Math.max(68, Math.min(card.canvasItem.height - card.height - 84, snappedY));
        }

        function finishDrag() {
            if (!card.isDragging) return;
            card.isDragging = false;
            const nx = (card.liveX - 24) / Math.max(1, card.availW);
            const ny = (card.liveY - 68) / Math.max(1, card.availH);
            ShellState.setWidgetPos(card.widgetKey, nx, ny);
        }

        onReleased: finishDrag()
        onCanceled: finishDrag()
    }

    // Subtle drag handle indicator on hover or Arrange Mode
    Text {
        z: 20
        anchors.top: parent.top
        anchors.horizontalCenter: parent.horizontalCenter
        anchors.topMargin: 4
        text: "󰇘"
        font.family: Theme.fontIcon
        font.pixelSize: 13
        color: card.isDragging ? Theme.primary : Theme.fgSurfaceVariant
        opacity: (dragArea.containsMouse || card.isDragging || ShellState.desktopEditMode) ? 0.72 : 0.0
        Behavior on opacity { NumberAnimation { duration: 150 } }
    }
}
