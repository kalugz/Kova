import QtQuick
import QtQuick.Layouts
import "../"
import "../../services"

ColumnLayout {
    id: tabRoot
    required property var win
    width: parent ? parent.width : 600
    spacing: 14

    DisksPanel {
        Layout.fillWidth: true
        standalone: false
    }
}
