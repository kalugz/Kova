import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Wayland
import "../services"

// Kova Lazy-loaded Post-Capture Preview Card (0 MB RAM when idle; Copy / Edit / Delete actions)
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
        bottom: ShellState.barPosition === "bottom" ? (ShellState.barHeight + 20) : 20
        right: ShellState.barPosition === "right" ? 70 : 20
    }

    implicitWidth: 304
    implicitHeight: 236
    color: "transparent"

    readonly property string filePath: ShellState.lastCapturePath
    readonly property string fileName: filePath ? filePath.split("/").pop() : ""

    property bool entered: false
    Component.onCompleted: Qt.callLater(() => { entered = true; })

    HoverHandler { id: cardHover }

    Timer {
        interval: 8000
        running: prevWin.filePath.length > 0 && !cardHover.hovered
        repeat: false
        onTriggered: ShellState.dismissCapturePreview()
    }

    Rectangle {
        anchors.centerIn: parent
        width: 296
        height: 228
        radius: Theme.rLg
        color: Theme.panelBg

        opacity: prevWin.entered ? 1.0 : 0.0
        scale: prevWin.entered ? 1.0 : 0.94
        Behavior on opacity { NumberAnimation { duration: ShellState.animMs(130); easing.type: Easing.OutCubic } }
        Behavior on scale { NumberAnimation { duration: ShellState.animMs(180); easing.type: Easing.OutExpo } }

        ColumnLayout {
            anchors.fill: parent
            anchors.margins: 12
            spacing: 8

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
                Rectangle {
                    implicitWidth: 24; implicitHeight: 24; radius: 12
                    color: pClsM.containsMouse ? Theme.tonalHover : Theme.tonalMid
                    Text { anchors.centerIn: parent; text: "󰅖"; font.family: Theme.fontIcon; font.pixelSize: 11; color: Theme.fgSurfaceVariant }
                    MouseArea { id: pClsM; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: ShellState.dismissCapturePreview() }
                }
            }

            Rectangle {
                Layout.fillWidth: true
                Layout.fillHeight: true
                radius: Theme.rMd
                color: Theme.tonalLow

                RoundedImage {
                    anchors.fill: parent
                    radius: Theme.rMd
                    source: prevWin.filePath.length > 0 ? ("file://" + prevWin.filePath) : ""
                    sourceWidth: 320
                    sourceHeight: 180
                    cacheImage: false
                }
            }

            RowLayout {
                Layout.fillWidth: true
                spacing: 6

                Rectangle {
                    Layout.fillWidth: true
                    implicitHeight: 30
                    radius: Theme.rSm
                    color: cpM.containsMouse ? Theme.primary : Theme.primaryContainer
                    Behavior on color { ColorAnimation { duration: ShellState.animMs(100) } }
                    RowLayout {
                        anchors.centerIn: parent
                        spacing: 5
                        Text { text: "󰆏"; font.family: Theme.fontIcon; font.pixelSize: 13; color: cpM.containsMouse ? Theme.contrastInk(Theme.primary) : Theme.fgPrimaryContainer }
                        Text { text: I18n.t("capPrevCopy"); font.family: Theme.fontUi; font.pixelSize: 11; font.weight: Font.DemiBold; color: cpM.containsMouse ? Theme.contrastInk(Theme.primary) : Theme.fgPrimaryContainer }
                    }
                    MouseArea {
                        id: cpM; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor
                        onClicked: {
                            Quickshell.execDetached([Quickshell.env("HOME") + "/.local/bin/qs-capture", "copy-file", prevWin.filePath]);
                            ShellState.dismissCapturePreview();
                        }
                    }
                }

                Rectangle {
                    Layout.fillWidth: true
                    implicitHeight: 30
                    radius: Theme.rSm
                    color: edM.containsMouse ? Theme.tonalHover : Theme.tonalMid
                    RowLayout {
                        anchors.centerIn: parent
                        spacing: 5
                        Text { text: "󰏫"; font.family: Theme.fontIcon; font.pixelSize: 13; color: Theme.primary }
                        Text { text: I18n.t("capPrevEdit"); font.family: Theme.fontUi; font.pixelSize: 11; font.weight: Font.Medium; color: Theme.fgSurface }
                    }
                    MouseArea {
                        id: edM; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor
                        onClicked: {
                            Quickshell.execDetached([Quickshell.env("HOME") + "/.local/bin/qs-capture", "edit-file", prevWin.filePath]);
                            ShellState.dismissCapturePreview();
                        }
                    }
                }

                Rectangle {
                    implicitWidth: 34
                    implicitHeight: 30
                    radius: Theme.rSm
                    color: pinBtnM.containsMouse ? Theme.tonalHover : Theme.tonalMid
                    Text { anchors.centerIn: parent; text: "󰐃"; font.family: Theme.fontIcon; font.pixelSize: 14; color: Theme.tertiary }
                    MouseArea {
                        id: pinBtnM; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor
                        onClicked: {
                            ShellState.pinCapture(prevWin.filePath, 0, 0);
                            ShellState.dismissCapturePreview();
                        }
                    }
                }

                Rectangle {
                    implicitWidth: 34
                    implicitHeight: 30
                    radius: Theme.rSm
                    color: dlM.containsMouse ? Qt.rgba(Theme.errorColor.r, Theme.errorColor.g, Theme.errorColor.b, 0.24) : Theme.tonalMid
                    Text { anchors.centerIn: parent; text: "󰆴"; font.family: Theme.fontIcon; font.pixelSize: 14; color: Theme.errorColor }
                    MouseArea {
                        id: dlM; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor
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
