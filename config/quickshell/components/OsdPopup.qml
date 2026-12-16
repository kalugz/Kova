import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Wayland
import "../services"

PanelWindow {
    id: osd

    // Floating OSD capsule at the bottom of the screen — never steals keyboard focus
    WlrLayershell.namespace: "quickshell-glass-osd"
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.keyboardFocus: WlrKeyboardFocus.None
    exclusionMode: ExclusionMode.Ignore

    anchors {
        bottom: true
    }

    readonly property int osdMarginBottom: ShellState.barPosition === "bottom" ? (ShellState.barHeight + 56) : 48
    margins {
        bottom: osdMarginBottom
    }

    implicitWidth: 288
    implicitHeight: 74
    color: "transparent"

    readonly property real winScreenX: Math.round(((screen ? screen.width : 1920) - osd.width) / 2)
    readonly property real winScreenY: (screen ? screen.height : 1080) - osdMarginBottom - osd.height

    VitrumBackdrop {
        id: osdBackdrop
        screen: osd.screen
        active: osd.shown || AudioService.osdVisible || PowerService.osdVisible
        captureWindows: true
        refreshMs: 400
        regionX: osd.winScreenX - 40
        regionY: osd.winScreenY - 40
        regionW: osd.width + 80
        regionH: osd.height + 80
    }

    readonly property bool isBright: PowerService.osdOpen || (PowerService.osdVisible && !AudioService.osdOpen)
    readonly property bool isMic: !isBright && AudioService.osdKind === "mic"
    readonly property bool isMuted: isBright ? false : (isMic ? AudioService.micMuted : AudioService.muted)
    readonly property real level: isBright ? PowerService.brightness : (isMic ? AudioService.micVolume : AudioService.volume)
    readonly property string icon: isBright ? PowerService.brightnessIcon : (isMic ? AudioService.micIcon : AudioService.volumeIcon)

    property bool shown: false
    Component.onCompleted: Qt.callLater(() => { shown = AudioService.osdOpen || PowerService.osdOpen; })

    Connections {
        target: AudioService
        function onOsdOpenChanged() {
            osd.shown = AudioService.osdOpen || PowerService.osdOpen;
        }
    }

    Connections {
        target: PowerService
        function onOsdOpenChanged() {
            osd.shown = AudioService.osdOpen || PowerService.osdOpen;
        }
    }

    GlassPill {
        id: pill
        backdrop: osdBackdrop
        screenX: osd.winScreenX + x
        screenY: osd.winScreenY + y
        dropShadow: true
        shadowPad: 8
        anchors.horizontalCenter: parent.horizontalCenter
        anchors.bottom: parent.bottom
        anchors.bottomMargin: shown ? 10 : -8
        width: 268
        height: 54
        cornerRadius: 27

        opacity: shown ? 1.0 : 0.0
        scale: shown ? 1.0 : 0.90

        Behavior on anchors.bottomMargin {
            NumberAnimation {
                duration: ShellState.animMs(osd.shown ? 260 : 180)
                easing.type: osd.shown ? Easing.OutBack : Easing.OutExpo
                easing.overshoot: 0.78
            }
        }
        Behavior on opacity { NumberAnimation { duration: ShellState.animMs(osd.shown ? 170 : 150) } }
        Behavior on scale {
            NumberAnimation {
                duration: ShellState.animMs(osd.shown ? 260 : 170)
                easing.type: osd.shown ? Easing.OutBack : Easing.OutExpo
            }
        }

        RowLayout {
            anchors.fill: parent
            anchors.leftMargin: 18
            anchors.rightMargin: 18
            spacing: 14

            Text {
                text: osd.icon
                font.family: Theme.fontIcon
                font.pixelSize: 20
                color: osd.isMuted ? Theme.errorColor : Theme.primary
            }

            // Level bar in Material You accent colors
            Rectangle {
                Layout.fillWidth: true
                implicitHeight: 8
                radius: 4
                color: Qt.rgba(Theme.fgSurfaceVariant.r, Theme.fgSurfaceVariant.g, Theme.fgSurfaceVariant.b, 0.24)

                Rectangle {
                    anchors.left: parent.left
                    anchors.top: parent.top
                    anchors.bottom: parent.bottom
                    width: parent.width * (osd.isMuted ? 0.0 : Math.min(1.0, osd.level))
                    radius: 4

                    gradient: Gradient {
                        orientation: Gradient.Horizontal
                        GradientStop { position: 0.0; color: osd.isMuted ? Theme.errorColor : Theme.primary }
                        GradientStop { position: 1.0; color: osd.isMuted ? Theme.errorColor : Theme.tertiary }
                    }

                    Behavior on width { NumberAnimation { duration: 110; easing.type: Easing.OutCubic } }
                }
            }

            Text {
                Layout.preferredWidth: 40
                horizontalAlignment: Text.AlignRight
                text: osd.isMuted ? "MUTE" : (Math.round(osd.level * 100) + "%")
                font.family: Theme.fontMono
                font.pixelSize: 12
                font.bold: true
                color: osd.isMuted ? Theme.errorColor : Theme.fgSurface
            }
        }
    }
}
