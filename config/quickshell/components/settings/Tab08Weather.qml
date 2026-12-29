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
        title: I18n.t("setCardWeather")
        icon: "󰖐"
        accentColor: Theme.tertiary

        Rectangle {
            Layout.fillWidth: true
            implicitHeight: 60
            radius: Theme.rMd
            color: Theme.tonalMid

            RowLayout {
                anchors.fill: parent
                anchors.margins: 12
                spacing: 12
                Text { text: WeatherService.icon; font.family: Theme.fontIcon; font.pixelSize: 28; color: Theme.tertiary }
                ColumnLayout {
                    Layout.fillWidth: true
                    spacing: 1
                    Text { text: WeatherService.city + "  ·  " + WeatherService.tempC + "°C"; font.family: Theme.fontUi; font.pixelSize: 15; font.weight: Font.Bold; color: Theme.fgSurface }
                    Text { text: WeatherService.description + "  ·  " + I18n.t("wind") + " " + WeatherService.windKmh + " km/h"; font.family: Theme.fontUi; font.pixelSize: 11; color: Theme.fgSurfaceVariant }
                }
            }
        }

        Text { text: I18n.t("setPresets"); font.family: Theme.fontUi; font.pixelSize: 11; color: Theme.fgSurfaceVariant }

        GridLayout {
            Layout.fillWidth: true
            columns: 3
            rowSpacing: 6
            columnSpacing: 6
            Repeater {
                model: [
                    { city: "London",   lat: 51.5074, lon: -0.1278 },
                    { city: "Paris",    lat: 48.8566, lon:  2.3522 },
                    { city: "Berlin",   lat: 52.5200, lon: 13.4050 },
                    { city: "Warsaw",   lat: 52.2297, lon: 21.0122 },
                    { city: "New York", lat: 40.7128, lon: -74.0060 },
                    { city: "Tokyo",    lat: 35.6762, lon: 139.6503 }
                ]
                Rectangle {
                    id: cityPill
                    required property var modelData
                    readonly property bool act: ShellState.weatherCity === modelData.city
                    Layout.fillWidth: true; implicitHeight: 34; radius: Theme.rSm
                    color: act ? Theme.primaryContainer : Theme.tonalMid
                    Text { anchors.centerIn: parent; text: cityPill.modelData.city; font.family: Theme.fontUi; font.pixelSize: 12; font.weight: cityPill.act ? Font.DemiBold : Font.Medium; color: cityPill.act ? Theme.fgPrimaryContainer : Theme.fgSurface }
                    MouseArea {
                        anchors.fill: parent; cursorShape: Qt.PointingHandCursor
                        onClicked: {
                            ShellState.setWeatherLocation(cityPill.modelData.city, cityPill.modelData.lat, cityPill.modelData.lon);
                            cityField.text = cityPill.modelData.city;
                            latField.text = String(cityPill.modelData.lat);
                            lonField.text = String(cityPill.modelData.lon);
                        }
                    }
                }
            }
        }

        Text { text: I18n.t("setCustomCity"); font.family: Theme.fontUi; font.pixelSize: 11; color: Theme.fgSurfaceVariant }

        RowLayout {
            Layout.fillWidth: true
            spacing: 7
            Rectangle {
                Layout.fillWidth: true; implicitHeight: 34; radius: Theme.rSm; color: Theme.tonalMid
                TextInput { id: cityField; anchors.fill: parent; anchors.margins: 8; text: ShellState.weatherCity; font.family: Theme.fontUi; font.pixelSize: 12; color: Theme.fgSurface; clip: true }
            }
            Rectangle {
                Layout.preferredWidth: 88; implicitHeight: 34; radius: Theme.rSm; color: Theme.tonalMid
                TextInput { id: latField; anchors.fill: parent; anchors.margins: 8; text: String(ShellState.weatherLat); font.family: Theme.fontMono; font.pixelSize: 12; color: Theme.fgSurface; clip: true }
            }
            Rectangle {
                Layout.preferredWidth: 88; implicitHeight: 34; radius: Theme.rSm; color: Theme.tonalMid
                TextInput { id: lonField; anchors.fill: parent; anchors.margins: 8; text: String(ShellState.weatherLon); font.family: Theme.fontMono; font.pixelSize: 12; color: Theme.fgSurface; clip: true }
            }
            Rectangle {
                implicitWidth: 104; implicitHeight: 34; radius: Theme.rSm; color: Theme.primary
                Text { anchors.centerIn: parent; text: I18n.t("setApplyLoc"); font.family: Theme.fontUi; font.pixelSize: 11; font.bold: true; color: Theme.fgPrimary }
                MouseArea {
                    anchors.fill: parent; cursorShape: Qt.PointingHandCursor
                    onClicked: {
                        const la = parseFloat(latField.text);
                        const lo = parseFloat(lonField.text);
                        if (!isNaN(la) && !isNaN(lo) && cityField.text.trim().length > 0) {
                            ShellState.setWeatherLocation(cityField.text.trim(), la, lo);
                        }
                    }
                }
            }
        }
    }

    SettingsCard {
        title: I18n.t("setCardRegion")
        icon: "󰗊"

        SegmentedControl {
            model: [
                { id: "en", label: "English" },
                { id: "pl", label: "Polski" },
                { id: "fr", label: "Français" },
                { id: "de", label: "Deutsch" },
                { id: "es", label: "Español" }
            ]
            currentValue: ShellState.lang
            onSelected: id => ShellState.setLang(id)
        }
    }

    SettingsCard {
        title: I18n.t("setCardKeyboard")
        icon: "󰌌"

        Text {
            Layout.fillWidth: true
            text: I18n.t("welcomeKbSub")
            font.family: Theme.fontUi; font.pixelSize: 11; color: Theme.fgSurfaceVariant
            wrapMode: Text.WordWrap
        }

        GridLayout {
            Layout.fillWidth: true
            columns: 6
            rowSpacing: 6
            columnSpacing: 6
            Repeater {
                model: [
                    { id: "us", lbl: "US" },
                    { id: "gb", lbl: "UK (GB)" },
                    { id: "fr", lbl: "FR (AZERTY)" },
                    { id: "de", lbl: "DE (QWERTZ)" },
                    { id: "es", lbl: "ES" },
                    { id: "pl", lbl: "PL" },
                    { id: "it", lbl: "IT" },
                    { id: "pt", lbl: "PT" },
                    { id: "br", lbl: "BR" },
                    { id: "se", lbl: "SE" },
                    { id: "ru", lbl: "RU" },
                    { id: "ua", lbl: "UA" }
                ]
                Rectangle {
                    id: setKbChip
                    required property var modelData
                    readonly property bool act: (ShellState.kbLayout || "us").toLowerCase() === modelData.id
                    Layout.fillWidth: true; implicitHeight: 34; radius: Theme.rSm
                    color: act ? Theme.primaryContainer : Theme.tonalMid
                    Text {
                        anchors.centerIn: parent
                        text: setKbChip.modelData.lbl
                        font.family: Theme.fontUi; font.pixelSize: 11
                        font.weight: setKbChip.act ? Font.Bold : Font.Medium
                        color: setKbChip.act ? Theme.fgPrimaryContainer : Theme.fgSurface
                    }
                    MouseArea {
                        anchors.fill: parent; cursorShape: Qt.PointingHandCursor
                        onClicked: {
                            ShellState.setKeyboardLayout(setKbChip.modelData.id, "", ShellState.kbOptions);
                            setKbField.text = setKbChip.modelData.id;
                        }
                    }
                }
            }
        }

        RowLayout {
            Layout.fillWidth: true
            spacing: 8
            Rectangle {
                Layout.fillWidth: true; implicitHeight: 34; radius: Theme.rSm; color: Theme.tonalMid
                TextInput {
                    id: setKbField
                    anchors.fill: parent; anchors.leftMargin: 10; anchors.rightMargin: 10
                    verticalAlignment: TextInput.AlignVCenter
                    text: ShellState.kbLayout || "us"
                    font.family: Theme.fontMono; font.pixelSize: 12; color: Theme.fgSurface; clip: true
                    onAccepted: ShellState.setKeyboardLayout(text, "", ShellState.kbOptions)
                }
            }
            Rectangle {
                implicitWidth: 96; implicitHeight: 34; radius: Theme.rSm; color: Theme.primary
                Text { anchors.centerIn: parent; text: I18n.t("btnApply"); font.family: Theme.fontUi; font.pixelSize: 11; font.bold: true; color: Theme.contrastInk(Theme.primary) }
                MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: ShellState.setKeyboardLayout(setKbField.text, "", ShellState.kbOptions) }
            }
        }

        Text { text: I18n.t("welcomeKbSwitch"); font.family: Theme.fontUi; font.pixelSize: 11; color: Theme.fgSurfaceVariant }

        SegmentedControl {
            model: [
                { id: "",                      label: I18n.t("kbSwitchNone") },
                { id: "grp:alt_shift_toggle",  label: I18n.t("kbSwitchAltShift") },
                { id: "grp:ctrl_shift_toggle", label: I18n.t("kbSwitchWinSpace") }
            ]
            currentValue: ShellState.kbOptions
            onSelected: opt => ShellState.setKeyboardLayout(ShellState.kbLayout || "us", ShellState.kbVariant, opt)
        }
    }
}
