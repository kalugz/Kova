import QtQuick
import QtQuick.Layouts
import "../services"

// Kova Reusable Draggable + Resizable M3 Tonal Card Wrapper for DesktopWidgets
// Supports frameless mode, 0.70x..1.65x corner scaling, magnetic grid + center snap guides, Undo hooks & Edit Mode chrome
GlassPill {
    id: card

    required property Item canvasItem
    required property string widgetKey
    required property real normX
    required property real normY

    property string widgetTitle: ""
    property bool frameless: false

    property bool isDragging: false
    property bool isResizing: false
    property real liveX: 0
    property real liveY: 0
    property real liveScale: 1.0

    signal dragGuideChanged(bool snapCenterX, bool snapCenterY)
    signal interactionChanged(bool busy)

    readonly property bool editMode: ShellState.desktopEditMode
    readonly property bool isSelected: editMode && ShellState.selectedDesktopWidget === widgetKey
    readonly property string effShape: ShellState.widgetShape(widgetKey)
    readonly property real customAlpha: ShellState.widgetBgOpacity(widgetKey)
    readonly property bool isLocked: ShellState.widgetLocked(widgetKey)
    readonly property bool effFrameless: frameless || effShape === "frameless"
    readonly property bool isScallopShape: !frameless && effShape === "scallop"
    readonly property color effectivePanelFill: customAlpha >= 0
        ? Qt.rgba(Theme.surfaceContainer.r, Theme.surfaceContainer.g, Theme.surfaceContainer.b, customAlpha)
        : Theme.panelBg
    readonly property real activeScale: isResizing ? liveScale : ShellState.widgetScale(widgetKey)
    readonly property real effectiveW: width * activeScale
    readonly property real effectiveH: height * activeScale
    readonly property real availW: Math.max(1, (canvasItem ? canvasItem.width : 1920) - effectiveW - 48)
    readonly property real availH: Math.max(1, (canvasItem ? canvasItem.height : 1080) - effectiveH - 152)

    onIsDraggingChanged: interactionChanged(isDragging || isResizing)
    onIsResizingChanged: interactionChanged(isDragging || isResizing)

    transformOrigin: Item.TopLeft
    x: isDragging ? liveX : Math.max(24, Math.min((canvasItem ? canvasItem.width : 1920) - effectiveW - 24, Math.round((24 + normX * availW) / 8) * 8))
    y: isDragging ? liveY : Math.max(68, Math.min((canvasItem ? canvasItem.height : 1080) - effectiveH - 84, Math.round((68 + normY * availH) / 8) * 8))
    z: (isDragging || isResizing) ? 60 : (isSelected ? 40 : 1)
    scale: isDragging ? (activeScale * 1.02) : activeScale

    radius: effShape === "pill" ? Math.round(Math.min(width, height) * 0.5) : cornerRadius
    clip: !isScallopShape
    flat: (effFrameless || isScallopShape) && !editMode
    borderless: (effFrameless || isScallopShape) && !editMode
    customFill: isScallopShape
        ? "transparent"
        : (effFrameless
            ? (editMode
                ? Qt.rgba(Theme.surfaceContainer.r, Theme.surfaceContainer.g, Theme.surfaceContainer.b, isSelected ? 0.24 : 0.14)
                : "transparent")
            : effectivePanelFill)
    interactive: (!effFrameless && !isScallopShape) || editMode
    active: isDragging || isResizing || isSelected || (editMode && !effFrameless && !isScallopShape)

    // Lazy-loaded Material 3 Expressive Scalloped Flower backdrop (0% idle GPU unless widget shape === "scallop")
    Loader {
        z: -1
        active: card.isScallopShape
        anchors.fill: parent
        sourceComponent: ScallopShape {
            anchors.fill: parent
            lobes: 12
            scallopDepth: 0.10
            fitBounds: Math.abs(width - height) > 16
            fillColor: card.effectivePanelFill
            strokeColor: (card.isSelected || card.isDragging || card.isResizing)
                ? Theme.primary
                : Qt.rgba(Theme.primary.r, Theme.primary.g, Theme.primary.b, 0.36)
            strokeWidth: (card.isSelected || card.isDragging || card.isResizing) ? 2.2 : 1.5
        }
    }

    Behavior on x { enabled: !card.isDragging && !card.isResizing; NumberAnimation { duration: ShellState.animMs(170); easing.type: Easing.OutCubic } }
    Behavior on y { enabled: !card.isDragging && !card.isResizing; NumberAnimation { duration: ShellState.animMs(170); easing.type: Easing.OutCubic } }
    Behavior on scale { enabled: !card.isResizing; NumberAnimation { duration: ShellState.animMs(125); easing.type: Easing.OutCubic } }

    // Shared drag logic used by both Normal Mode background grab & Edit Mode full-card grab shield
    function beginDrag(ptX, ptY) {
        if (!card.canvasItem) return;
        if (card.editMode) ShellState.selectedDesktopWidget = card.widgetKey;
        if (card.isLocked) return;
        dragState.pressCanvasX = ptX;
        dragState.pressCanvasY = ptY;
        dragState.startItemX = card.x;
        dragState.startItemY = card.y;
        dragState.moved = false;
        card.liveX = card.x;
        card.liveY = card.y;
        card.isDragging = true;
    }

    function updateDrag(ptX, ptY, altPressed) {
        if (!card.isDragging || !card.canvasItem) return;
        const dx = ptX - dragState.pressCanvasX;
        const dy = ptY - dragState.pressCanvasY;
        if (!dragState.moved && (Math.abs(dx) > 2 || Math.abs(dy) > 2)) {
            dragState.moved = true;
            if (card.editMode) ShellState.pushDesktopUndo();
        }
        const cw = card.canvasItem.width;
        const ch = card.canvasItem.height;
        const freeMove = altPressed || !ShellState.desktopSnapGrid;
        let rx = dragState.startItemX + dx;
        let ry = dragState.startItemY + dy;

        rx = Math.max(24, Math.min(cw - card.effectiveW - 24, rx));
        ry = Math.max(68, Math.min(ch - card.effectiveH - 84, ry));

        let snapCX = false;
        let snapCY = false;
        if (!freeMove) {
            const centerTargetX = (cw - card.effectiveW) * 0.5;
            const centerTargetY = (ch - card.effectiveH) * 0.5;
            if (Math.abs(rx - centerTargetX) <= 12) {
                rx = Math.round(centerTargetX);
                snapCX = true;
            } else {
                rx = Math.round(rx / 8) * 8;
            }
            if (Math.abs(ry - centerTargetY) <= 12) {
                ry = Math.round(centerTargetY);
                snapCY = true;
            } else {
                ry = Math.round(ry / 8) * 8;
            }
        } else {
            rx = Math.round(rx);
            ry = Math.round(ry);
        }

        card.liveX = Math.max(24, Math.min(cw - card.effectiveW - 24, rx));
        card.liveY = Math.max(68, Math.min(ch - card.effectiveH - 84, ry));
        card.dragGuideChanged(snapCX, snapCY);
    }

    function endDrag() {
        if (!card.isDragging) return;
        card.isDragging = false;
        card.dragGuideChanged(false, false);
        if (dragState.moved) {
            const nx = (card.liveX - 24) / Math.max(1, card.availW);
            const ny = (card.liveY - 68) / Math.max(1, card.availH);
            ShellState.setWidgetPos(card.widgetKey, nx, ny);
        }
    }

    QtObject {
        id: dragState
        property real pressCanvasX: 0
        property real pressCanvasY: 0
        property real startItemX: 0
        property real startItemY: 0
        property bool moved: false
    }

    // Normal-mode background drag surface (interactive child buttons sit above in sibling order)
    MouseArea {
        id: dragArea
        anchors.fill: parent
        visible: !card.editMode
        hoverEnabled: true
        cursorShape: card.isLocked ? Qt.ArrowCursor : (card.isDragging ? Qt.ClosedHandCursor : Qt.OpenHandCursor)

        onPressed: mouse => {
            if (!card.canvasItem) return;
            const pt = mapToItem(card.canvasItem, mouse.x, mouse.y);
            card.beginDrag(pt.x, pt.y);
        }
        onPositionChanged: mouse => {
            if (!card.isDragging || !card.canvasItem) return;
            const pt = mapToItem(card.canvasItem, mouse.x, mouse.y);
            card.updateDrag(pt.x, pt.y, (mouse.modifiers & Qt.AltModifier) !== 0);
        }
        onReleased: card.endDrag()
        onCanceled: card.endDrag()
    }

    // Edit-mode full-card grab shield (prevents clicking child widget actions while moving/selecting in Edit Mode!)
    MouseArea {
        id: editGrabShield
        z: 25
        anchors.fill: parent
        visible: card.editMode
        hoverEnabled: true
        cursorShape: card.isLocked ? Qt.PointingHandCursor : (card.isDragging ? Qt.ClosedHandCursor : Qt.OpenHandCursor)

        onPressed: mouse => {
            if (!card.canvasItem) return;
            const pt = mapToItem(card.canvasItem, mouse.x, mouse.y);
            card.beginDrag(pt.x, pt.y);
        }
        onPositionChanged: mouse => {
            if (!card.isDragging || !card.canvasItem) return;
            const pt = mapToItem(card.canvasItem, mouse.x, mouse.y);
            card.updateDrag(pt.x, pt.y, (mouse.modifiers & Qt.AltModifier) !== 0);
        }
        onReleased: card.endDrag()
        onCanceled: card.endDrag()
    }

    // Edit-mode crisp selection outline (works cleanly for both framed & frameless widgets)
    Rectangle {
        z: 26
        visible: card.editMode && !card.isScallopShape
        anchors.fill: parent
        radius: card.radius
        color: "transparent"
        border.width: card.isSelected || card.isDragging || card.isResizing ? 2 : 1
        border.color: (card.isSelected || card.isDragging || card.isResizing)
            ? Theme.primary
            : (editGrabShield.containsMouse
                ? Qt.rgba(Theme.primary.r, Theme.primary.g, Theme.primary.b, 0.70)
                : Qt.rgba(Theme.fgSurface.r, Theme.fgSurface.g, Theme.fgSurface.b, 0.28))
    }

    // Subtle drag handle indicator on hover in Normal Mode
    Text {
        z: 20
        visible: !card.editMode && !card.effFrameless && !card.isLocked
        anchors.top: parent.top
        anchors.horizontalCenter: parent.horizontalCenter
        anchors.topMargin: 4
        text: "󰇘"
        font.family: Theme.fontIcon
        font.pixelSize: 13
        color: card.isDragging ? Theme.primary : Theme.fgSurfaceVariant
        opacity: (dragArea.containsMouse || card.isDragging) ? 0.72 : 0.0
        Behavior on opacity { NumberAnimation { duration: 150 } }
    }

    // Edit-mode top-left widget label & live scale pill (counter-scaled for crisp 1:1 legibility!)
    Rectangle {
        z: 30
        visible: card.editMode
        anchors.left: parent.left
        anchors.top: parent.top
        anchors.margins: 7
        transformOrigin: Item.TopLeft
        scale: 1.0 / Math.max(0.70, card.activeScale)
        implicitWidth: editBadgeLbl.implicitWidth + 14
        implicitHeight: 20
        radius: 10
        color: card.isSelected || card.isResizing ? Theme.primary : Qt.rgba(Theme.surfaceContainer.r, Theme.surfaceContainer.g, Theme.surfaceContainer.b, 0.88)
        border.width: card.isSelected ? 0 : 1
        border.color: Qt.rgba(Theme.fgSurface.r, Theme.fgSurface.g, Theme.fgSurface.b, 0.16)

        Text {
            id: editBadgeLbl
            anchors.centerIn: parent
            text: {
                const nm = card.widgetTitle || card.widgetKey.replace(/^w/, "");
                const pct = Math.round(card.activeScale * 100);
                const lk = card.isLocked ? "󰌾 " : "";
                return lk + ((card.isResizing || pct !== 100) ? (nm + " · " + pct + "%") : nm);
            }
            font.family: Theme.fontMono
            font.pixelSize: 9
            font.bold: true
            color: card.isSelected || card.isResizing ? Theme.contrastInk(Theme.primary) : Theme.fgSurface
        }
    }

    // Edit-mode top-right quick remove badge (undoable via Ctrl+Z!)
    Rectangle {
        z: 30
        visible: card.editMode
        anchors.right: parent.right
        anchors.top: parent.top
        anchors.margins: 7
        transformOrigin: Item.TopRight
        scale: 1.0 / Math.max(0.70, card.activeScale)
        width: 22
        height: 22
        radius: 11
        color: remM.containsMouse ? Theme.errorColor : Qt.rgba(Theme.surfaceContainer.r, Theme.surfaceContainer.g, Theme.surfaceContainer.b, 0.88)
        border.width: remM.containsMouse ? 0 : 1
        border.color: Qt.rgba(Theme.fgSurface.r, Theme.fgSurface.g, Theme.fgSurface.b, 0.18)

        Text {
            anchors.centerIn: parent
            text: "󰅖"
            font.family: Theme.fontIcon
            font.pixelSize: 11
            color: remM.containsMouse ? Theme.contrastInk(Theme.errorColor) : Theme.fgSurface
        }

        MouseArea {
            id: remM
            anchors.fill: parent
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            onClicked: ShellState.toggleDesktopWidget(card.widgetKey, true)
        }
    }

    // Edit-mode bottom-right diagonal corner stretch handle (0.70x..1.65x; double-click resets 100%!)
    Rectangle {
        z: 30
        visible: card.editMode && !card.isLocked
        anchors.right: parent.right
        anchors.bottom: parent.bottom
        anchors.margins: 7
        transformOrigin: Item.BottomRight
        scale: 1.0 / Math.max(0.70, card.activeScale)
        width: 24
        height: 24
        radius: 12
        color: (card.isResizing || resM.containsMouse || card.isSelected)
            ? Theme.primary
            : Qt.rgba(Theme.surfaceContainer.r, Theme.surfaceContainer.g, Theme.surfaceContainer.b, 0.90)
        border.width: (card.isResizing || resM.containsMouse || card.isSelected) ? 0 : 1
        border.color: Qt.rgba(Theme.fgSurface.r, Theme.fgSurface.g, Theme.fgSurface.b, 0.22)

        Text {
            anchors.centerIn: parent
            text: "󰩨"
            font.family: Theme.fontIcon
            font.pixelSize: 12
            color: (card.isResizing || resM.containsMouse || card.isSelected)
                ? Theme.contrastInk(Theme.primary)
                : Theme.fgSurface
        }

        MouseArea {
            id: resM
            anchors.fill: parent
            hoverEnabled: true
            cursorShape: Qt.SizeFDiagCursor

            property real startDist: 100
            property real startScale: 1.0
            property bool moved: false

            onPressed: mouse => {
                if (!card.canvasItem) return;
                const pt = mapToItem(card.canvasItem, mouse.x, mouse.y);
                startDist = Math.max(40, Math.hypot(pt.x - card.x, pt.y - card.y));
                startScale = card.activeScale;
                card.liveScale = startScale;
                moved = false;
                card.isResizing = true;
                ShellState.selectedDesktopWidget = card.widgetKey;
            }

            onPositionChanged: mouse => {
                if (!card.isResizing || !card.canvasItem) return;
                const pt = mapToItem(card.canvasItem, mouse.x, mouse.y);
                const curDist = Math.max(24, Math.hypot(pt.x - card.x, pt.y - card.y));
                let rawSc = startScale * (curDist / startDist);
                const freeSc = (mouse.modifiers & Qt.AltModifier) !== 0;
                rawSc = freeSc ? (Math.round(rawSc * 100) / 100) : (Math.round(rawSc * 20) / 20);
                rawSc = Math.max(0.70, Math.min(1.65, rawSc));
                if (!moved && Math.abs(rawSc - startScale) >= 0.01) {
                    moved = true;
                    ShellState.pushDesktopUndo();
                }
                card.liveScale = rawSc;
            }

            function finishResize() {
                if (!card.isResizing) return;
                card.isResizing = false;
                if (moved) {
                    ShellState.setWidgetScale(card.widgetKey, card.liveScale, false);
                }
            }

            onReleased: finishResize()
            onCanceled: finishResize()
            onDoubleClicked: ShellState.setWidgetScale(card.widgetKey, 1.0, true)
        }
    }
}
