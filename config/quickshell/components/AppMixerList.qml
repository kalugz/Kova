import QtQuick
import QtQuick.Layouts
import Quickshell
import "../services"

// Per-Application PipeWire Volume Mixer (Spotify, Firefox, Discord, games, etc.)
ColumnLayout {
    id: mixerRoot

    property bool showEmptyHint: true
    spacing: 6

    Repeater {
        model: AudioService.appStreams

        delegate: RowLayout {
            id: appRow
            required property var modelData

            readonly property string iconUrl: AudioService.appIconPath(modelData)
            readonly property string glyph: AudioService.appFallbackGlyph(modelData)
            readonly property string nameText: AudioService.appLabel(modelData)
            readonly property real streamVol: (modelData && modelData.ready && modelData.audio) ? (modelData.audio.volume ?? 1.0) : 1.0
            readonly property bool streamMuted: (modelData && modelData.ready && modelData.audio) ? (modelData.audio.muted ?? false) : false

            Layout.fillWidth: true
            spacing: 8

            // App icon badge (click toggles mute)
            Rectangle {
                implicitWidth: 36
                implicitHeight: 36
                radius: 12
                color: appRow.streamMuted
                    ? Qt.rgba(Theme.errorColor.r, Theme.errorColor.g, Theme.errorColor.b, 0.22)
                    : Qt.rgba(Theme.primaryContainer.r, Theme.primaryContainer.g, Theme.primaryContainer.b, 0.42)
                border.width: 1
                border.color: appRow.streamMuted
                    ? Qt.rgba(Theme.errorColor.r, Theme.errorColor.g, Theme.errorColor.b, 0.55)
                    : Qt.rgba(Theme.primary.r, Theme.primary.g, Theme.primary.b, 0.35)

                Image {
                    id: appIconImg
                    anchors.centerIn: parent
                    width: 22
                    height: 22
                    source: appRow.iconUrl
                    sourceSize.width: 44
                    sourceSize.height: 44
                    fillMode: Image.PreserveAspectFit
                    asynchronous: true
                    visible: status === Image.Ready
                    opacity: appRow.streamMuted ? 0.45 : 1.0
                }

                Text {
                    anchors.centerIn: parent
                    text: appRow.streamMuted ? "󰖁" : appRow.glyph
                    font.family: Theme.fontIcon
                    font.pixelSize: 16
                    color: appRow.streamMuted ? Theme.errorColor : Theme.primary
                    visible: appIconImg.status !== Image.Ready || appRow.streamMuted
                }

                MouseArea {
                    anchors.fill: parent
                    cursorShape: Qt.PointingHandCursor
                    onClicked: AudioService.toggleStreamMute(appRow.modelData)
                }
            }

            GlassSlider {
                Layout.fillWidth: true
                implicitHeight: 36
                icon: appRow.streamMuted ? "󰖁" : "󰕾"
                label: appRow.nameText
                value: appRow.streamVol
                muted: appRow.streamMuted
                onMoved: v => AudioService.setStreamVolume(appRow.modelData, v)
                onIconClicked: AudioService.toggleStreamMute(appRow.modelData)
            }
        }
    }

    // Empty state hint
    Rectangle {
        visible: mixerRoot.showEmptyHint && AudioService.appStreams.length === 0
        Layout.fillWidth: true
        implicitHeight: 42
        radius: 14
        color: Qt.rgba(Theme.surfaceContainerHigh.r, Theme.surfaceContainerHigh.g, Theme.surfaceContainerHigh.b, Theme.isDark ? 0.20 : 0.30)

        RowLayout {
            anchors.centerIn: parent
            spacing: 8
            Text { text: "󰎈"; font.family: Theme.fontIcon; font.pixelSize: 15; color: Theme.outline }
            Text { text: I18n.t("appMixerEmpty"); font.family: Theme.fontUi; font.pixelSize: 12; color: Theme.fgSurfaceVariant }
        }
    }
}
