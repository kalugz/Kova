import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Wayland
import "../services"

// Standalone Kova Disks & Storage Studio App
// Launched via SUPER+R ("Kova Disks" / "@disks"), `kova-ctl disks`, or Kova Studio -> Hardware -> Disks
// Lazy-loaded via ShellState.disksVisible (0 MB idle RAM, smooth open & close fade)
PanelWindow {
    id: dWin

    WlrLayershell.namespace: "quickshell-glass-disks"
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.keyboardFocus: ShellState.disksOpen ? WlrKeyboardFocus.OnDemand : WlrKeyboardFocus.None
    exclusionMode: ExclusionMode.Ignore

    implicitWidth: Math.min(780, Math.max(540, (screen ? screen.width : 1920) - 96))
    implicitHeight: Math.min(640, Math.max(460, (screen ? screen.height : 1080) - 96))
    color: "transparent"

    property bool entered: false
    readonly property bool isShown: dWin.entered && ShellState.disksOpen

    Component.onCompleted: Qt.callLater(() => { entered = true; })

    FocusScope {
        anchors.fill: parent
        focus: true
        Keys.onEscapePressed: ShellState.closeDisksSmooth()

        Rectangle {
            id: disksShell
            anchors.centerIn: parent
            width: dWin.width - 16
            height: dWin.height - 16
            radius: 26
            color: Theme.panelBg
            border.width: 1
            border.color: Qt.rgba(Theme.primary.r, Theme.primary.g, Theme.primary.b, Theme.isDark ? 0.24 : 0.18)
            clip: true
            enabled: dWin.isShown

            opacity: dWin.isShown ? 1.0 : 0.0
            scale: dWin.isShown ? 1.0 : 0.962

            transform: Translate {
                y: dWin.isShown ? 0 : 10
                Behavior on y { NumberAnimation { duration: ShellState.animMs(175); easing.type: Easing.OutCubic } }
            }
            Behavior on opacity { NumberAnimation { duration: ShellState.animMs(155); easing.type: Easing.OutCubic } }
            Behavior on scale { NumberAnimation { duration: ShellState.animMs(180); easing.type: Easing.OutCubic } }

            ColumnLayout {
                anchors.fill: parent
                anchors.margins: 16
                spacing: 12

                // App Header
                RowLayout {
                    Layout.fillWidth: true
                    spacing: 10

                    Rectangle {
                        implicitWidth: 36; implicitHeight: 36; radius: 18
                        color: Theme.primary
                        Text { anchors.centerIn: parent; text: "󰋊"; font.family: Theme.fontIcon; font.pixelSize: 18; color: Theme.contrastInk(Theme.primary) }
                    }

                    ColumnLayout {
                        Layout.fillWidth: true
                        spacing: 1
                        Text {
                            text: I18n.t("disksAppTitle")
                            font.family: Theme.fontUi; font.pixelSize: 17; font.weight: Font.Bold
                            color: Theme.fgSurface
                        }
                        Text {
                            text: I18n.t("disksAppSub")
                            font.family: Theme.fontUi; font.pixelSize: 11
                            color: Theme.fgSurfaceVariant
                        }
                    }

                    // Jump to Kova Studio Settings
                    Rectangle {
                        implicitWidth: toSetRow.implicitWidth + 16; implicitHeight: 30; radius: 15
                        color: toSetM.containsMouse ? Theme.tonalHigh : Theme.tonalMid
                        RowLayout {
                            id: toSetRow; anchors.centerIn: parent; spacing: 5
                            Text { text: "󰒓"; font.family: Theme.fontIcon; font.pixelSize: 13; color: Theme.primary }
                            Text { text: I18n.t("setTitle"); font.family: Theme.fontUi; font.pixelSize: 11; font.weight: Font.Medium; color: Theme.fgSurface }
                        }
                        MouseArea {
                            id: toSetM; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor
                            onClicked: ShellState.openSettingsTab(16)
                        }
                    }

                    // Close Button
                    Rectangle {
                        implicitWidth: 30; implicitHeight: 30; radius: 15
                        color: clsDM.containsMouse ? Theme.errorColor : Theme.tonalMid
                        Text { anchors.centerIn: parent; text: "󰅖"; font.family: Theme.fontIcon; font.pixelSize: 14; color: clsDM.containsMouse ? Theme.contrastInk(Theme.errorColor) : Theme.fgSurface }
                        MouseArea {
                            id: clsDM; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor
                            onClicked: ShellState.closeDisksSmooth()
                        }
                    }
                }

                // Scrollable Disks & Storage Studio body
                Flickable {
                    Layout.fillWidth: true
                    Layout.fillHeight: true
                    contentWidth: width
                    contentHeight: standalonePanel.implicitHeight + 8
                    clip: true
                    boundsBehavior: Flickable.StopAtBounds

                    DisksPanel {
                        id: standalonePanel
                        width: parent.width
                        standalone: true
                    }
                }
            }
        }
    }
}
