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
        title: I18n.t("setCardWifi")
        subtitle: NetworkService.wifiEnabled
            ? (NetworkService.wifiSsid.length > 0 ? (NetworkService.wifiSsid + " (" + NetworkService.wifiSignal + "%)") : I18n.t("netOn"))
            : I18n.t("netOff")
        icon: NetworkService.wifiIcon

        headerExtra: Rectangle {
            implicitWidth: scanWBtn.implicitWidth + 18
            implicitHeight: 28; radius: Theme.rSm; color: Theme.tonalMid
            Text { id: scanWBtn; anchors.centerIn: parent; text: NetworkService.scanningWifi ? I18n.t("netScanning") : ("󰑐 " + I18n.t("netScanWifi")); font.family: Theme.fontUi; font.pixelSize: 11; color: Theme.fgSurface }
            MouseArea { anchors.fill: parent; enabled: NetworkService.wifiEnabled && !NetworkService.scanningWifi; cursorShape: Qt.PointingHandCursor; onClicked: NetworkService.refreshWifi(true) }
        }

        VitrumToggle {
            compact: true
            icon: NetworkService.wifiIcon
            title: I18n.t("netWifi")
            checked: NetworkService.wifiEnabled
            onToggled: NetworkService.toggleWifi()
        }

        // Inline Wi-Fi password input
        Rectangle {
            visible: win.wifiPasswordSsid.length > 0
            Layout.fillWidth: true
            implicitHeight: 74
            radius: Theme.rMd
            color: Theme.tonalMid

            ColumnLayout {
                anchors.fill: parent
                anchors.margins: 10
                spacing: 6
                Text { text: I18n.t("netPasswordFor") + ": " + win.wifiPasswordSsid; font.family: Theme.fontUi; font.pixelSize: 12; font.weight: Font.DemiBold; color: Theme.fgSurface }
                RowLayout {
                    Layout.fillWidth: true
                    spacing: 6
                    Rectangle {
                        Layout.fillWidth: true; implicitHeight: 32; radius: Theme.rSm; color: Theme.tonalLow
                        TextInput {
                            id: wifiPassInput
                            anchors.fill: parent; anchors.margins: 7
                            echoMode: TextInput.Password
                            font.family: Theme.fontUi; font.pixelSize: 12; color: Theme.fgSurface; clip: true
                            Keys.onReturnPressed: {
                                NetworkService.connectWifi(win.wifiPasswordSsid, text);
                                text = ""; win.wifiPasswordSsid = "";
                            }
                        }
                    }
                    Rectangle {
                        implicitWidth: 78; implicitHeight: 32; radius: Theme.rSm; color: Theme.primary
                        Text { anchors.centerIn: parent; text: I18n.t("netConnect"); font.family: Theme.fontUi; font.pixelSize: 11; font.bold: true; color: Theme.fgPrimary }
                        MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: { NetworkService.connectWifi(win.wifiPasswordSsid, wifiPassInput.text); wifiPassInput.text = ""; win.wifiPasswordSsid = ""; } }
                    }
                    Rectangle {
                        implicitWidth: 32; implicitHeight: 32; radius: Theme.rSm; color: Theme.tonalHigh
                        Text { anchors.centerIn: parent; text: "󰅖"; font.family: Theme.fontIcon; font.pixelSize: 12; color: Theme.fgSurface }
                        MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: { wifiPassInput.text = ""; win.wifiPasswordSsid = ""; } }
                    }
                }
            }
        }

        ColumnLayout {
            visible: NetworkService.wifiEnabled
            Layout.fillWidth: true
            spacing: 5

            Repeater {
                model: NetworkService.wifiNetworks.slice(0, 8)
                delegate: Rectangle {
                    id: wifiRow
                    required property var modelData
                    Layout.fillWidth: true
                    implicitHeight: 40
                    radius: Theme.rSm
                    color: modelData.active ? Theme.primaryContainer : Theme.tonalMid

                    RowLayout {
                        anchors.fill: parent
                        anchors.leftMargin: 11; anchors.rightMargin: 9
                        spacing: 9
                        Text { text: "󰤨"; font.family: Theme.fontIcon; font.pixelSize: 15; color: wifiRow.modelData.active ? Theme.fgPrimaryContainer : Theme.fgSurfaceVariant }
                        Text { text: wifiRow.modelData.ssid; font.family: Theme.fontUi; font.pixelSize: 12; font.weight: wifiRow.modelData.active ? Font.DemiBold : Font.Normal; color: wifiRow.modelData.active ? Theme.fgPrimaryContainer : Theme.fgSurface; Layout.fillWidth: true; elide: Text.ElideRight }
                        Text { visible: wifiRow.modelData.secured; text: "󰌾"; font.family: Theme.fontIcon; font.pixelSize: 11; color: wifiRow.modelData.active ? Theme.fgPrimaryContainer : Theme.fgSurfaceVariant }
                        Text { text: wifiRow.modelData.signal + "%"; font.family: Theme.fontMono; font.pixelSize: 10; color: wifiRow.modelData.active ? Theme.fgPrimaryContainer : Theme.fgSurfaceVariant }
                        Rectangle {
                            readonly property bool isConnecting: NetworkService.busy && NetworkService.connectingSsid === wifiRow.modelData.ssid
                            implicitWidth: wifiActLbl.implicitWidth + 16; implicitHeight: 24; radius: Theme.rXs
                            color: wifiRow.modelData.active ? Theme.tonalHigh : Theme.primary
                            opacity: (NetworkService.busy && !isConnecting) ? 0.55 : 1.0
                            Text { id: wifiActLbl; anchors.centerIn: parent; text: parent.isConnecting ? "..." : (wifiRow.modelData.active ? I18n.t("netDisconnect") : I18n.t("netConnect")); font.family: Theme.fontUi; font.pixelSize: 11; font.weight: Font.Medium; color: wifiRow.modelData.active ? Theme.fgSurface : Theme.fgPrimary }
                            MouseArea {
                                anchors.fill: parent; enabled: !NetworkService.busy; cursorShape: Qt.PointingHandCursor
                                onClicked: {
                                    const net = wifiRow.modelData;
                                    if (net.active) NetworkService.disconnectWifi(net.ssid);
                                    else if (net.saved || !net.secured) NetworkService.connectWifi(net.ssid, "");
                                    else { win.wifiPasswordSsid = net.ssid; wifiPassInput.forceActiveFocus(); }
                                }
                            }
                        }
                        Rectangle {
                            visible: wifiRow.modelData.saved
                            implicitWidth: 24; implicitHeight: 24; radius: Theme.rXs; color: Theme.tonalHigh
                            Text { anchors.centerIn: parent; text: "󰆴"; font.family: Theme.fontIcon; font.pixelSize: 11; color: Theme.errorColor }
                            MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: NetworkService.forgetWifi(wifiRow.modelData.ssid) }
                        }
                    }
                }
            }

            Text { visible: NetworkService.wifiNetworks.length === 0; text: I18n.t("netNoWifi"); font.family: Theme.fontUi; font.pixelSize: 12; color: Theme.fgSurfaceVariant }
        }
    }

    SettingsCard {
        title: I18n.t("setCardBt")
        subtitle: NetworkService.btPowered
            ? (NetworkService.btConnectedName.length > 0 ? NetworkService.btConnectedName : I18n.t("netOn"))
            : I18n.t("netOff")
        icon: NetworkService.btIcon
        accentColor: Theme.tertiary

        headerExtra: Rectangle {
            implicitWidth: scanBtBtn.implicitWidth + 18
            implicitHeight: 28; radius: Theme.rSm; color: Theme.tonalMid
            Text { id: scanBtBtn; anchors.centerIn: parent; text: NetworkService.scanningBt ? I18n.t("netScanning") : ("󰑐 " + I18n.t("netScanBt")); font.family: Theme.fontUi; font.pixelSize: 11; color: Theme.fgSurface }
            MouseArea { anchors.fill: parent; enabled: NetworkService.btPowered && !NetworkService.scanningBt; cursorShape: Qt.PointingHandCursor; onClicked: NetworkService.scanBt() }
        }

        VitrumToggle {
            compact: true
            icon: NetworkService.btIcon
            accentColor: Theme.tertiary
            title: I18n.t("netBt")
            checked: NetworkService.btPowered
            onToggled: NetworkService.toggleBluetooth()
        }

        ColumnLayout {
            visible: NetworkService.btPowered
            Layout.fillWidth: true
            spacing: 5

            Repeater {
                model: NetworkService.btDevices
                delegate: Rectangle {
                    id: btRow
                    required property var modelData
                    Layout.fillWidth: true
                    implicitHeight: 40
                    radius: Theme.rSm
                    color: modelData.connected ? Theme.primaryContainer : Theme.tonalMid

                    RowLayout {
                        anchors.fill: parent
                        anchors.leftMargin: 11; anchors.rightMargin: 9
                        spacing: 9
                        Text { text: btRow.modelData.connected ? "󰂱" : "󰂯"; font.family: Theme.fontIcon; font.pixelSize: 15; color: btRow.modelData.connected ? Theme.fgPrimaryContainer : Theme.fgSurfaceVariant }
                        Text { text: btRow.modelData.name; font.family: Theme.fontUi; font.pixelSize: 12; font.weight: btRow.modelData.connected ? Font.DemiBold : Font.Normal; color: btRow.modelData.connected ? Theme.fgPrimaryContainer : Theme.fgSurface; Layout.fillWidth: true; elide: Text.ElideRight }
                        Text {
                            visible: btRow.modelData.connected && btRow.modelData.battery !== undefined && btRow.modelData.battery >= 0
                            text: "󰁹 " + btRow.modelData.battery + "%"
                            font.family: Theme.fontMono; font.pixelSize: 10; font.bold: true; color: Theme.tertiary
                        }
                        Text {
                            text: btRow.modelData.connected ? I18n.t("netConnected") : (btRow.modelData.paired ? I18n.t("netPaired") : "")
                            font.family: Theme.fontMono; font.pixelSize: 10; color: btRow.modelData.connected ? Theme.fgPrimaryContainer : Theme.primary
                        }
                        Rectangle {
                            implicitWidth: btActLbl.implicitWidth + 16; implicitHeight: 24; radius: Theme.rXs
                            color: btRow.modelData.connected ? Theme.tonalHigh : Theme.primary
                            Text { id: btActLbl; anchors.centerIn: parent; text: btRow.modelData.connected ? I18n.t("netDisconnect") : I18n.t("netConnect"); font.family: Theme.fontUi; font.pixelSize: 11; font.weight: Font.Medium; color: btRow.modelData.connected ? Theme.fgSurface : Theme.fgPrimary }
                            MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: NetworkService.toggleBtDevice(btRow.modelData) }
                        }
                        Rectangle {
                            visible: btRow.modelData.paired
                            implicitWidth: 24; implicitHeight: 24; radius: Theme.rXs; color: Theme.tonalHigh
                            Text { anchors.centerIn: parent; text: "󰆴"; font.family: Theme.fontIcon; font.pixelSize: 11; color: Theme.errorColor }
                            MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: NetworkService.removeBtDevice(btRow.modelData) }
                        }
                    }
                }
            }

            Text { visible: NetworkService.btDevices.length === 0; text: I18n.t("netNoBt"); font.family: Theme.fontUi; font.pixelSize: 12; color: Theme.fgSurfaceVariant }
        }
    }
}
