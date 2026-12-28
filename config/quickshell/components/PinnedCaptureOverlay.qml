import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Wayland
import "../services"

// Kova Lazy-Loaded Floating Always-On-Top Pinned Screenshot Reference (0 MB idle RAM)
// Uses Region mask so clicks everywhere outside the pinned card pass straight through to apps!
PanelWindow {
    id: pinWin

    WlrLayershell.namespace: "quickshell-glass-capture-pin"
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.keyboardFocus: WlrKeyboardFocus.None
    exclusionMode: ExclusionMode.Ignore

    anchors {
        top: true
        bottom: true
        left: true
        right: true
    }

    color: "transparent"

    mask: Region {
        item: pinCard
    }

    readonly property real screenW: screen ? screen.width : 1920
    readonly property real screenH: screen ? screen.height : 1080
    readonly property string imgPath: ShellState.pinnedCapturePath
    readonly property url imgUrl: imgPath.length > 0 ? ("file://" + encodeURI(imgPath) + "?rev=" + ShellState.pinnedCaptureRev) : ""

    property bool entered: false
    property real zoom: 1.0
    property bool ghostMode: false
    property bool posInitialized: false
    property real cardX: Math.max(24, screenW - 380)
    property real cardY: ShellState.barPosition === "top" ? (ShellState.barHeight + 24) : 28

    readonly property real baseW: {
        const srcW = ShellState.pinnedCaptureW > 0 ? ShellState.pinnedCaptureW : (pinImg.implicitWidth > 0 ? pinImg.implicitWidth : 340);
        const srcH = ShellState.pinnedCaptureH > 0 ? ShellState.pinnedCaptureH : (pinImg.implicitHeight > 0 ? pinImg.implicitHeight : 220);
        const maxW = Math.min(680, screenW * 0.45);
        const maxH = Math.min(520, screenH * 0.48);
        const scale = Math.min(1.0, maxW / Math.max(1, srcW), maxH / Math.max(1, srcH));
        return Math.max(160, Math.round(srcW * scale));
    }

    readonly property real baseH: {
        const srcW = ShellState.pinnedCaptureW > 0 ? ShellState.pinnedCaptureW : (pinImg.implicitWidth > 0 ? pinImg.implicitWidth : 340);
        const srcH = ShellState.pinnedCaptureH > 0 ? ShellState.pinnedCaptureH : (pinImg.implicitHeight > 0 ? pinImg.implicitHeight : 220);
        const maxW = Math.min(680, screenW * 0.45);
        const maxH = Math.min(520, screenH * 0.48);
        const scale = Math.min(1.0, maxW / Math.max(1, srcW), maxH / Math.max(1, srcH));
        return Math.max(100, Math.round(srcH * scale));
    }

    readonly property real displayW: Math.max(140, Math.min(screenW - 48, Math.round(baseW * zoom)))
    readonly property real displayH: Math.max(90, Math.min(screenH - 80, Math.round(baseH * zoom)))

    function resetPlacement() {
        zoom = 1.0;
        ghostMode = false;
        cardX = Math.max(20, screenW - displayW - 28);
        cardY = ShellState.barPosition === "top" ? (ShellState.barHeight + 24) : 28;
        posInitialized = true;
    }

    Component.onCompleted: Qt.callLater(() => {
        resetPlacement();
        entered = true;
    })

    Connections {
        target: ShellState
        function onPinnedCaptureRevChanged() {
            pinWin.resetPlacement();
        }
    }

    Item {
        id: pinStage
        anchors.fill: parent

        Rectangle {
            id: pinCard
            x: Math.max(12, Math.min(pinStage.width - width - 12, pinWin.cardX))
            y: Math.max(12, Math.min(pinStage.height - height - 12, pinWin.cardY))
            width: pinWin.displayW + 10
            height: pinWin.displayH + 10
            radius: 16
            color: Theme.panelBg
            border.width: 1.5
            border.color: pinDrag.isDragging ? Theme.primary : Qt.rgba(Theme.primary.r, Theme.primary.g, Theme.primary.b, 0.55)
            clip: true

            opacity: pinWin.entered ? (pinWin.ghostMode ? 0.62 : 1.0) : 0.0
            scale: pinWin.entered ? (pinDrag.isDragging ? 1.015 : 1.0) : 0.92
            Behavior on opacity { NumberAnimation { duration: ShellState.animMs(150); easing.type: Easing.OutCubic } }
            Behavior on scale { NumberAnimation { duration: ShellState.animMs(150); easing.type: Easing.OutExpo } }

            HoverHandler { id: cardHover }

            // Crisp pinned screenshot image
            RoundedImage {
                id: pinImg
                anchors.fill: parent
                anchors.margins: 5
                radius: 11
                source: pinWin.imgUrl
                sourceWidth: 1600
                sourceHeight: 1200
                cacheImage: false
            }

            // Drag anywhere to reposition + Scroll wheel to zoom (40%..240%)
            MouseArea {
                id: pinDrag
                anchors.fill: parent
                acceptedButtons: Qt.LeftButton | Qt.MiddleButton
                cursorShape: isDragging ? Qt.ClosedHandCursor : Qt.OpenHandCursor

                property bool isDragging: false
                property real pressX: 0
                property real pressY: 0
                property real startX: 0
                property real startY: 0

                onPressed: mouse => {
                    if (mouse.button === Qt.MiddleButton) {
                        ShellState.unpinCapture();
                        return;
                    }
                    const pt = mapToItem(pinStage, mouse.x, mouse.y);
                    pressX = pt.x;
                    pressY = pt.y;
                    startX = pinCard.x;
                    startY = pinCard.y;
                    isDragging = true;
                }

                onPositionChanged: mouse => {
                    if (!isDragging) return;
                    const pt = mapToItem(pinStage, mouse.x, mouse.y);
                    pinWin.cardX = Math.max(12, Math.min(pinStage.width - pinCard.width - 12, startX + (pt.x - pressX)));
                    pinWin.cardY = Math.max(12, Math.min(pinStage.height - pinCard.height - 12, startY + (pt.y - pressY)));
                }

                onReleased: isDragging = false
                onCanceled: isDragging = false

                onWheel: wheel => {
                    const step = wheel.angleDelta.y > 0 ? 0.10 : -0.10;
                    pinWin.zoom = Math.max(0.40, Math.min(2.40, Math.round((pinWin.zoom + step) * 100) / 100));
                }
            }

            // Hover-only Floating Action Bar (keeps pinned reference spotless at rest!)
            Rectangle {
                z: 20
                anchors.top: parent.top
                anchors.right: parent.right
                anchors.margins: 10
                implicitWidth: tbRow.implicitWidth + 12
                implicitHeight: 30
                radius: 15
                color: Qt.rgba(Theme.surfaceContainer.r, Theme.surfaceContainer.g, Theme.surfaceContainer.b, 0.90)
                border.width: 1
                border.color: Qt.rgba(Theme.fgSurface.r, Theme.fgSurface.g, Theme.fgSurface.b, 0.16)
                opacity: (cardHover.hovered || tbHover.hovered) ? 1.0 : 0.0
                visible: opacity > 0.01
                Behavior on opacity { NumberAnimation { duration: 120 } }

                HoverHandler { id: tbHover }

                RowLayout {
                    id: tbRow
                    anchors.centerIn: parent
                    spacing: 4

                    // Zoom readout (click to reset 100%)
                    Rectangle {
                        implicitWidth: zLbl.implicitWidth + 10
                        implicitHeight: 22
                        radius: 11
                        color: zM.containsMouse ? Theme.tonalHigh : "transparent"
                        Text {
                            id: zLbl
                            anchors.centerIn: parent
                            text: Math.round(pinWin.zoom * 100) + "%"
                            font.family: Theme.fontMono
                            font.pixelSize: 9
                            font.bold: true
                            color: Theme.primary
                        }
                        MouseArea { id: zM; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: pinWin.zoom = 1.0 }
                    }

                    // Translucent Ghost Mode toggle (100% <-> 62%)
                    Rectangle {
                        implicitWidth: 22; implicitHeight: 22; radius: 11
                        color: pinWin.ghostMode ? Theme.primaryContainer : (opM.containsMouse ? Theme.tonalHigh : "transparent")
                        Text { anchors.centerIn: parent; text: "󰂵"; font.family: Theme.fontIcon; font.pixelSize: 12; color: pinWin.ghostMode ? Theme.fgPrimaryContainer : Theme.fgSurface }
                        MouseArea { id: opM; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: pinWin.ghostMode = !pinWin.ghostMode }
                    }

                    // Copy pinned image to clipboard
                    Rectangle {
                        implicitWidth: 22; implicitHeight: 22; radius: 11
                        color: cpyM.containsMouse ? Theme.tonalHigh : "transparent"
                        Text { anchors.centerIn: parent; text: "󰆏"; font.family: Theme.fontIcon; font.pixelSize: 12; color: Theme.fgSurface }
                        MouseArea {
                            id: cpyM; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor
                            onClicked: Quickshell.execDetached([Quickshell.env("HOME") + "/.local/bin/qs-capture", "copy-file", pinWin.imgPath])
                        }
                    }

                    // OCR text straight from pinned image
                    Rectangle {
                        implicitWidth: 22; implicitHeight: 22; radius: 11
                        color: ocrM.containsMouse ? Theme.tonalHigh : "transparent"
                        Text { anchors.centerIn: parent; text: "󰦨"; font.family: Theme.fontIcon; font.pixelSize: 12; color: Theme.tertiary }
                        MouseArea {
                            id: ocrM; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor
                            onClicked: Quickshell.execDetached([Quickshell.env("HOME") + "/.local/bin/qs-capture", "ocr-file", pinWin.imgPath])
                        }
                    }

                    // Close / Unpin
                    Rectangle {
                        implicitWidth: 22; implicitHeight: 22; radius: 11
                        color: clsM.containsMouse ? Theme.errorColor : "transparent"
                        Text { anchors.centerIn: parent; text: "󰅖"; font.family: Theme.fontIcon; font.pixelSize: 12; color: clsM.containsMouse ? Theme.contrastInk(Theme.errorColor) : Theme.fgSurface }
                        MouseArea { id: clsM; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: ShellState.unpinCapture() }
                    }
                }
            }
        }
    }
}
