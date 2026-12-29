import QtQuick
import QtQuick.Layouts
import QtQuick.Effects
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import "../../services"
import ".."

ColumnLayout {
    required property var win
    width: parent ? parent.width : 0
    spacing: Theme.gapMd

    SettingsCard {
        title: I18n.t("setCardAudioIO")
        icon: "󰕾"
        accentColor: Theme.tertiary

        GlassSlider {
            Layout.fillWidth: true
            icon: AudioService.volumeIcon
            label: AudioService.sinkName
            value: AudioService.volume
            muted: AudioService.muted
            onMoved: v => AudioService.setVolume(v)
            onIconClicked: AudioService.toggleMute()
        }

        GlassSlider {
            Layout.fillWidth: true
            icon: AudioService.micIcon
            label: AudioService.sourceName
            value: AudioService.micVolume
            muted: AudioService.micMuted
            onMoved: v => AudioService.setMicVolume(v)
            onIconClicked: AudioService.toggleMicMute()
        }
    }

    SettingsCard {
        title: I18n.t("appMixerTitle")
        icon: "󰎈"

        AppMixerList {
            Layout.fillWidth: true
            showEmptyHint: true
        }
    }
}
