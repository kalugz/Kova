import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Wayland
import "../services"

PanelWindow {
    id: osd

    // Kova Floating Universal OSD Capsule (Volume / Mic / Brightness / Zen / GameMode / Awake / Layout / Profile)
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

    implicitWidth: 332
    implicitHeight: 72
    color: "transparent"

    readonly property bool isStatus: ShellState.statusOsdOpen || (ShellState.statusOsdVisible && !AudioService.osdOpen && !PowerService.osdOpen)
    readonly property bool isBright: !isStatus && (PowerService.osdOpen || (PowerService.osdVisible && !AudioService.osdOpen))
    readonly property bool isMic: !isStatus && !isBright && AudioService.osdKind === "mic"
    readonly property bool isMuted: isBright ? false : (isMic ? AudioService.micMuted : AudioService.muted)
    readonly property real level: isBright ? PowerService.brightness : (isMic ? AudioService.micVolume : AudioService.volume)
    readonly property string icon: isStatus ? ShellState.statusOsdIcon : (isBright ? PowerService.brightnessIcon : (isMic ? AudioService.micIcon : AudioService.volumeIcon))

    property bool shown: false
    function syncShown() {
        shown = AudioService.osdOpen || PowerService.osdOpen || ShellState.statusOsdOpen;
    }

    Component.onCompleted: Qt.callLater(() => syncShown())

    Connections { target: AudioService; function onOsdOpenChanged() { osd.syncShown(); } }
    Connections { target: PowerService; function onOsdOpenChanged() { osd.syncShown(); } }
    Connections { target: ShellState;   function onStatusOsdOpenChanged() { osd.syncShown(); } }

    Rectangle {
        id: pill
        anchors.horizontalCenter: parent.horizontalCenter
        anchors.bottom: parent.bottom
        anchors.bottomMargin: osd.shown ? 8 : -10
        width: osd.isStatus ? Math.min(316, Math.max(210, statusRow.implicitWidth + 36)) : 268
        height: 52
        radius: Theme.cornerProfile === "sharp" ? Theme.rMd : 26
        color: Theme.panelBg
        border.width: Theme.isSolid ? 1 : 0
        border.color: Theme.hairline

        opacity: osd.shown ? 1.0 : 0.0
        scale: osd.shown ? 1.0 : 0.94

        Behavior on width { NumberAnimation { duration: ShellState.animMs(150); easing.type: ShellState.animEase } }
        Behavior on anchors.bottomMargin { NumberAnimation { duration: ShellState.animMs(osd.shown ? 180 : 120); easing.type: ShellState.animEase } }
        Behavior on opacity { NumberAnimation { duration: ShellState.animMs(osd.shown ? 130 : 100) } }
        Behavior on scale { NumberAnimation { duration: ShellState.animMs(osd.shown ? 180 : 120); easing.type: ShellState.animEase } }

        // MODE A: Level Slider OSD (Volume / Mic / Brightness)
        RowLayout {
            visible: !osd.isStatus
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

        // MODE B: Universal Status Pill OSD (Zen / Game / Awake / Frosted / Layout / DND / Profile)
        RowLayout {
            id: statusRow
            visible: osd.isStatus
            anchors.centerIn: parent
            spacing: 12

            Rectangle {
                implicitWidth: 32
                implicitHeight: 32
                radius: 16
                color: ShellState.statusOsdAccent ? Theme.primary : Theme.tonalMid

                Text {
                    anchors.centerIn: parent
                    text: ShellState.statusOsdIcon
                    font.family: Theme.fontIcon
                    font.pixelSize: 16
                    color: ShellState.statusOsdAccent ? Theme.contrastInk(Theme.primary) : Theme.fgSurfaceVariant
                }
            }

            ColumnLayout {
                spacing: 0
                Text {
                    text: ShellState.statusOsdTitle
                    font.family: Theme.fontUi
                    font.pixelSize: 12
                    font.weight: Font.Bold
                    color: Theme.fgSurface
                }
                Text {
                    visible: ShellState.statusOsdSub.length > 0
                    text: ShellState.statusOsdSub
                    font.family: Theme.fontMono
                    font.pixelSize: 9
                    color: Theme.fgSurfaceVariant
                    opacity: 0.78
                }
            }
        }
    }
}
