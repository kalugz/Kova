import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Wayland
import "../services"

PanelWindow {
    id: osd

    // Kova Floating OSD Capsule (Volume / Mic / Brightness) — never steals keyboard focus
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
    implicitHeight: 70
    color: "transparent"

    readonly property bool isBright: PowerService.osdOpen || (PowerService.osdVisible && !AudioService.osdOpen)
    readonly property bool isMic: !isBright && AudioService.osdKind === "mic"
    readonly property bool isMuted: isBright ? false : (isMic ? AudioService.micMuted : AudioService.muted)
    readonly property real level: isBright ? PowerService.brightness : (isMic ? AudioService.micVolume : AudioService.volume)
    readonly property string icon: isBright ? PowerService.brightnessIcon : (isMic ? AudioService.micIcon : AudioService.volumeIcon)

    property bool shown: false
    Component.onCompleted: Qt.callLater(() => { shown = AudioService.osdOpen || PowerService.osdOpen; })

    Connections {
        target: AudioService
        function onOsdOpenChanged() { osd.shown = AudioService.osdOpen || PowerService.osdOpen; }
    }

    Connections {
        target: PowerService
        function onOsdOpenChanged() { osd.shown = AudioService.osdOpen || PowerService.osdOpen; }
    }

    Rectangle {
        id: pill
        anchors.horizontalCenter: parent.horizontalCenter
        anchors.bottom: parent.bottom
        anchors.bottomMargin: osd.shown ? 8 : -10
        width: 268
        height: 52
        radius: Theme.cornerProfile === "sharp" ? Theme.rMd : 26
        color: Theme.panelBg

        opacity: osd.shown ? 1.0 : 0.0
        scale: osd.shown ? 1.0 : 0.94

        Behavior on anchors.bottomMargin { NumberAnimation { duration: ShellState.animMs(osd.shown ? 180 : 120); easing.type: Easing.OutExpo } }
        Behavior on opacity { NumberAnimation { duration: ShellState.animMs(osd.shown ? 130 : 100) } }
        Behavior on scale { NumberAnimation { duration: ShellState.animMs(osd.shown ? 180 : 120); easing.type: Easing.OutExpo } }

        RowLayout {
            anchors.fill: parent
            anchors.leftMargin: 18
            anchors.rightMargin: 18
            spacing: 14

            Text {
                text: osd.icon
                font.family: Theme.fontIcon
                font.pixelSize: 19
                color: osd.isMuted ? Theme.errorColor : Theme.primary
            }

            // M3 Expressive level track
            Rectangle {
                Layout.fillWidth: true
                implicitHeight: 7
                radius: 4
                color: Theme.tonalHigh

                Rectangle {
                    anchors.left: parent.left
                    anchors.top: parent.top
                    anchors.bottom: parent.bottom
                    width: parent.width * (osd.isMuted ? 0.0 : Math.min(1.0, osd.level))
                    radius: 4
                    color: osd.isMuted ? Theme.errorColor : Theme.primary
                    Behavior on width { NumberAnimation { duration: ShellState.animMs(80); easing.type: Easing.OutCubic } }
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
