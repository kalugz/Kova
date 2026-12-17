import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Wayland
import "../services"

// Lazy-loaded Post-Capture Liquid Glass Preview Card (0 MB RAM when idle; Copy / Edit / Delete actions)
PanelWindow {
    id: prevWin

    WlrLayershell.namespace: "quickshell-glass-capture-preview"
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.keyboardFocus: WlrKeyboardFocus.None
    exclusionMode: ExclusionMode.Ignore

    anchors {
        bottom: true
        right: true
    }

    margins {
        bottom: ShellState.barPosition === "bottom" ? (ShellState.barHeight + 22) : 22
        right: ShellState.barPosition === "right" ? 72 : 20
    }

    implicitWidth: 316
    implicitHeight: 248
    color: "transparent"

    readonly property real winScreenX: (screen ? screen.width : 1920) - margins.right - prevWin.width
    readonly property real winScreenY: (screen ? screen.height : 1080) - margins.bottom - prevWin.height
    readonly property string filePath: ShellState.lastCapturePath
    readonly property string fileName: filePath ? filePath.split("/").pop() : ""

    property bool entered: false
    Component.onCompleted: Qt.callLater(() => { entered = true; })

    VitrumBackdrop {
        id: prevBackdrop
        screen: prevWin.screen
        active: true
        captureWindows: true
        refreshMs: 500
        regionX: Math.max(0, prevWin.winScreenX - 36)
        regionY: Math.max(0, prevWin.winScreenY - 36)
        regionW: prevWin.width + 72
        regionH: prevWin.height + 72
    }

    HoverHandler { id: cardHover }

    Timer {
        interval: 8000
        running: prevWin.filePath.length > 0 && !cardHover.hovered
        repeat: false
        onTriggered: ShellState.dismissCapturePreview()
    }

    GlassPill {
        backdrop: prevBackdrop
        screenX: prevWin.winScreenX + x
        screenY: prevWin.winScreenY + y
        dropShadow: true
        shadowPad: 10
        anchors.centerIn: parent
        width: 296
        height: 228
        cornerRadius: 22

        opacity: prevWin.entered ? 1.0 : 0.0
        scale: prevWin.entered ? 1.0 : 0.90
        Behavior on opacity { NumberAnimation { duration: ShellState.animMs(170); easing.type: Easing.OutCubic } }
        Behavior on scale { NumberAnimation { duration: ShellState.animMs(250); easing.type: Easing.OutBack; easing.overshoot: 0.7 } }

        ColumnLayout {
            anchors.fill: parent
            anchors.margins: 12
            spacing: 8

            // Header: Title + Close
            RowLayout {
                Layout.fillWidth: true
                spacing: 6
                Text { text: "󰄀"; font.family: Theme.fontIcon; font.pixelSize: 14; color: Theme.primary }
                Text {
                    Layout.fillWidth: true
                    text: prevWin.fileName
                    font.family: Theme.fontMono
                    font.pixelSize: 10
                    color: Theme.fgSurface
                    elide: Text.ElideMiddle
                }
                GlassPill {
                    implicitWidth: 24; implicitHeight: 24; cornerRadius: 12; interactive: true
                    Text { anchors.centerIn: parent; text: "󰅖"; font.family: Theme.fontIcon; font.pixelSize: 11; color: Theme.fgSurfaceVariant }
                    MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: ShellState.dismissCapturePreview() }
                }
            }

            // Rounded Screenshot Thumbnail
            Rectangle {
                Layout.fillWidth: true
                Layout.fillHeight: true
                radius: 14
                color: Qt.rgba(Theme.surfaceContainerHigh.r, Theme.surfaceContainerHigh.g, Theme.surfaceContainerHigh.b, 0.35)
                border.width: 1
                border.color: Qt.rgba(1, 1, 1, Theme.isDark ? 0.16 : 0.42)

                RoundedImage {
                    anchors.fill: parent
                    anchors.margins: 2
                    radius: 12
                    source: prevWin.filePath.length > 0 ? ("file://" + prevWin.filePath) : ""
                    sourceWidth: 320
                    sourceHeight: 180
                    cacheImage: false
                }
            }

            // Actions: Copy | Edit (Satty) | Delete
            RowLayout {
                Layout.fillWidth: true
                spacing: 6

                GlassPill {
                    Layout.fillWidth: true
                    implicitHeight: 30
                    cornerRadius: 14
                    interactive: true
                    active: true
                    RowLayout {
                        anchors.centerIn: parent
                        spacing: 5
                        Text { text: "󰆏"; font.family: Theme.fontIcon; font.pixelSize: 13; color: Theme.fgPrimaryContainer }
                        Text { text: I18n.t("capPrevCopy"); font.family: Theme.fontUi; font.pixelSize: 11; font.weight: Font.DemiBold; color: Theme.fgPrimaryContainer }
                    }
                    MouseArea {
                        anchors.fill: parent
                        cursorShape: Qt.PointingHandCursor
                        onClicked: {
                            Quickshell.execDetached([Quickshell.env("HOME") + "/.local/bin/qs-capture", "copy-file", prevWin.filePath]);
                            ShellState.dismissCapturePreview();
                        }
                    }
                }

                GlassPill {
                    Layout.fillWidth: true
                    implicitHeight: 30
                    cornerRadius: 14
                    interactive: true
                    RowLayout {
                        anchors.centerIn: parent
                        spacing: 5
                        Text { text: "󰏫"; font.family: Theme.fontIcon; font.pixelSize: 13; color: Theme.primary }
                        Text { text: I18n.t("capPrevEdit"); font.family: Theme.fontUi; font.pixelSize: 11; color: Theme.fgSurface }
                    }
                    MouseArea {
                        anchors.fill: parent
                        cursorShape: Qt.PointingHandCursor
                        onClicked: {
                            Quickshell.execDetached([Quickshell.env("HOME") + "/.local/bin/qs-capture", "edit-file", prevWin.filePath]);
                            ShellState.dismissCapturePreview();
                        }
                    }
                }

                GlassPill {
                    implicitWidth: 34
                    implicitHeight: 30
                    cornerRadius: 14
                    interactive: true
                    Text { anchors.centerIn: parent; text: "󰆴"; font.family: Theme.fontIcon; font.pixelSize: 14; color: Theme.errorColor }
                    MouseArea {
                        anchors.fill: parent
                        cursorShape: Qt.PointingHandCursor
                        onClicked: {
                            Quickshell.execDetached([Quickshell.env("HOME") + "/.local/bin/qs-capture", "delete-file", prevWin.filePath]);
                            ShellState.dismissCapturePreview();
                        }
                    }
                }
            }
        }
    }
}
