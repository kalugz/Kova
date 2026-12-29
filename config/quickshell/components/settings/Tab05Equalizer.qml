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
        title: I18n.t("eqTitle")
        icon: "󰺢"

        EqualizerPanel {
            Layout.fillWidth: true
        }
    }
}
