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
        title: I18n.t("setCardWidgets")
        icon: "󰖲"

        headerExtra: Rectangle {
            implicitWidth: wEditHdrRow.implicitWidth + 22
            implicitHeight: 28
            radius: Theme.rPill
            color: Theme.primary
            RowLayout {
                id: wEditHdrRow
                anchors.centerIn: parent
                spacing: 5
                Text { text: "󰇘"; font.family: Theme.fontIcon; font.pixelSize: 12; color: Theme.contrastInk(Theme.primary) }
                Text { text: I18n.t("deskEditTitle") + "  (Super+Alt+W)"; font.family: Theme.fontUi; font.pixelSize: 10; font.weight: Font.Bold; color: Theme.contrastInk(Theme.primary) }
            }
            MouseArea {
                anchors.fill: parent
                cursorShape: Qt.PointingHandCursor
                onClicked: ShellState.enterDesktopEditMode()
            }
        }

        VitrumToggle {
            icon: "󰖲"
            title: I18n.t("setShowDesktopWidgets")
            checked: ShellState.showDesktopWidgets
            onToggled: ShellState.setSetting("showDesktopWidgets", !ShellState.showDesktopWidgets)
        }

        GridLayout {
            visible: ShellState.showDesktopWidgets
            Layout.fillWidth: true
            columns: 2
            rowSpacing: 4
            columnSpacing: 8

            Repeater {
                model: [
                    { prop: "wClock",       icon: "󰥔", label: I18n.t("wClockLabel"),       val: ShellState.wClock },
                    { prop: "wWeather",     icon: "󰖐", label: I18n.t("wWeatherLabel"),     val: ShellState.wWeather },
                    { prop: "wStats",       icon: "󰻠", label: I18n.t("wStatsLabel"),       val: ShellState.wStats },
                    { prop: "wMedia",       icon: "󰝚", label: I18n.t("wMediaLabel"),       val: ShellState.wMedia },
                    { prop: "wCalendar",    icon: "󰃭", label: I18n.t("wCalendarLabel"),    val: ShellState.wCalendar },
                    { prop: "wFocus",       icon: "󱎫", label: I18n.t("wFocusLabel"),       val: ShellState.wFocus },
                    { prop: "wNotes",       icon: "󰠮", label: I18n.t("wNotesLabel"),       val: ShellState.wNotes },
                    { prop: "wQuickLaunch", icon: "󰀻", label: I18n.t("wQuickLaunchLabel"), val: ShellState.wQuickLaunch }
                ]

                VitrumToggle {
                    required property var modelData
                    compact: true
                    icon: modelData.icon
                    title: modelData.label
                    checked: modelData.val
                    onToggled: ShellState.setSetting(modelData.prop, !modelData.val)
                }
            }
        }

        Text {
            visible: ShellState.showDesktopWidgets
            text: I18n.t("setWidgetsExpressive")
            font.family: Theme.fontMono
            font.pixelSize: 10
            font.bold: true
            font.letterSpacing: 1.1
            color: Theme.primary
            Layout.topMargin: 4
            Layout.leftMargin: 4
        }

        GridLayout {
            visible: ShellState.showDesktopWidgets
            Layout.fillWidth: true
            columns: 2
            rowSpacing: 4
            columnSpacing: 8

            Repeater {
                model: [
                    { prop: "wLyrics",     icon: "󰲸", label: I18n.t("wLyricsLabel"),     val: ShellState.wLyrics },
                    { prop: "wVisualizer", icon: "󰐰", label: I18n.t("wVisualizerLabel"), val: ShellState.wVisualizer },
                    { prop: "wPhoto",      icon: "󰋩", label: I18n.t("wPhotoLabel"),      val: ShellState.wPhoto },
                    { prop: "wCountdown",  icon: "󰔟", label: I18n.t("wCountdownLabel"),  val: ShellState.wCountdown },
                    { prop: "wWorldClock", icon: "󰅐", label: I18n.t("wWorldClockLabel"), val: ShellState.wWorldClock }
                ]

                VitrumToggle {
                    required property var modelData
                    compact: true
                    icon: modelData.icon
                    accentColor: Theme.tertiary
                    title: modelData.label
                    checked: modelData.val
                    onToggled: ShellState.setSetting(modelData.prop, !modelData.val)
                }
            }
        }

        VitrumToggle {
            visible: ShellState.showDesktopWidgets
            compact: true
            icon: "󰍹"
            title: I18n.t("setWidgetsAllMons")
            checked: ShellState.desktopWidgetsAllMonitors
            onToggled: ShellState.setSetting("desktopWidgetsAllMonitors", !ShellState.desktopWidgetsAllMonitors)
        }

        RowLayout {
            visible: ShellState.showDesktopWidgets
            Layout.fillWidth: true
            spacing: 10

            Rectangle {
                Layout.fillWidth: true
                implicitHeight: 40
                radius: Theme.rMd
                color: ShellState.desktopEditMode ? Theme.primary : Theme.tonalMid
                RowLayout {
                    anchors.centerIn: parent
                    spacing: 8
                    Text { text: "󰇘"; font.family: Theme.fontIcon; font.pixelSize: 15; color: ShellState.desktopEditMode ? Theme.contrastInk(Theme.primary) : Theme.primary }
                    Text { text: I18n.t("setArrangeMode"); font.family: Theme.fontUi; font.pixelSize: 12; font.weight: Font.DemiBold; color: ShellState.desktopEditMode ? Theme.contrastInk(Theme.primary) : Theme.fgSurface }
                }
                MouseArea {
                    anchors.fill: parent
                    cursorShape: Qt.PointingHandCursor
                    onClicked: ShellState.toggleDesktopEditMode()
                }
            }

            Rectangle {
                implicitWidth: resetWPosLbl.implicitWidth + 28
                implicitHeight: 40
                radius: Theme.rMd
                color: Theme.tonalMid
                Text { id: resetWPosLbl; anchors.centerIn: parent; text: "󰑐  " + I18n.t("setResetLayout"); font.family: Theme.fontUi; font.pixelSize: 12; color: Theme.fgSurface }
                MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: ShellState.resetWidgetPositions() }
            }
        }
    }

    // Expressive Widget Customization Card (Photo Path, Countdown Target, World Clock Cities)
    SettingsCard {
        visible: ShellState.showDesktopWidgets && (ShellState.wPhoto || ShellState.wCountdown || ShellState.wWorldClock)
        title: I18n.t("setWidgetExtraCard")
        icon: "󰋩"
        accentColor: Theme.tertiary

        // M3 Photo Frame path
        ColumnLayout {
            visible: ShellState.wPhoto
            Layout.fillWidth: true
            spacing: 6
            Text { text: I18n.t("wPhotoLabel"); font.family: Theme.fontUi; font.pixelSize: 11; font.weight: Font.Medium; color: Theme.fgSurfaceVariant }
            RowLayout {
                Layout.fillWidth: true
                spacing: 8
                Rectangle {
                    Layout.fillWidth: true; implicitHeight: 34; radius: Theme.rPill
                    color: Theme.tonalMid
                    border.width: stPhotoIn.activeFocus ? 1.5 : 0; border.color: Theme.primary
                    TextInput {
                        id: stPhotoIn
                        anchors.fill: parent; anchors.leftMargin: 12; anchors.rightMargin: 12
                        verticalAlignment: TextInput.AlignVCenter
                        font.family: Theme.fontMono; font.pixelSize: 11; color: Theme.fgSurface
                        clip: true
                        text: ShellState.wPhotoPath
                        onTextEdited: ShellState.setSetting("wPhotoPath", text)
                        Text {
                            anchors.verticalCenter: parent.verticalCenter
                            text: I18n.t("wPhotoPathPh")
                            font: parent.font; color: Theme.fgSurfaceVariant; opacity: 0.60
                            visible: parent.text.length === 0
                        }
                    }
                }
                Rectangle {
                    implicitWidth: stPhWallLbl.implicitWidth + 18; implicitHeight: 34; radius: Theme.rPill
                    color: ShellState.wPhotoPath === "" ? Theme.primary : Theme.tonalMid
                    Text { id: stPhWallLbl; anchors.centerIn: parent; text: I18n.t("wPhotoUseWall"); font.family: Theme.fontUi; font.pixelSize: 11; font.weight: Font.DemiBold; color: ShellState.wPhotoPath === "" ? Theme.contrastInk(Theme.primary) : Theme.fgSurface }
                    MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: ShellState.setSetting("wPhotoPath", "") }
                }
            }
        }

        // M3 Countdown Event Title & Date
        ColumnLayout {
            visible: ShellState.wCountdown
            Layout.fillWidth: true
            spacing: 6
            Text { text: I18n.t("wCountdownLabel"); font.family: Theme.fontUi; font.pixelSize: 11; font.weight: Font.Medium; color: Theme.fgSurfaceVariant }
            RowLayout {
                Layout.fillWidth: true
                spacing: 8
                Rectangle {
                    Layout.fillWidth: true; implicitHeight: 34; radius: Theme.rPill
                    color: Theme.tonalMid
                    border.width: stCdTitleIn.activeFocus ? 1.5 : 0; border.color: Theme.primary
                    TextInput {
                        id: stCdTitleIn
                        anchors.fill: parent; anchors.leftMargin: 12; anchors.rightMargin: 12
                        verticalAlignment: TextInput.AlignVCenter
                        font.family: Theme.fontUi; font.pixelSize: 12; color: Theme.fgSurface
                        clip: true
                        text: ShellState.wCountdownTitle
                        onTextEdited: ShellState.setSetting("wCountdownTitle", text)
                        Text { anchors.verticalCenter: parent.verticalCenter; text: I18n.t("wCountdownTitlePh"); font: parent.font; color: Theme.fgSurfaceVariant; opacity: 0.60; visible: parent.text.length === 0 }
                    }
                }
                Rectangle {
                    implicitWidth: 132; implicitHeight: 34; radius: Theme.rPill
                    color: Theme.tonalMid
                    border.width: stCdDateIn.activeFocus ? 1.5 : 0; border.color: Theme.primary
                    TextInput {
                        id: stCdDateIn
                        anchors.fill: parent; anchors.leftMargin: 12; anchors.rightMargin: 12
                        verticalAlignment: TextInput.AlignVCenter
                        font.family: Theme.fontMono; font.pixelSize: 11; color: Theme.fgSurface
                        clip: true
                        text: ShellState.wCountdownDate
                        onTextEdited: ShellState.setSetting("wCountdownDate", text)
                        Text { anchors.verticalCenter: parent.verticalCenter; text: "YYYY-MM-DD"; font: parent.font; color: Theme.fgSurfaceVariant; opacity: 0.60; visible: parent.text.length === 0 }
                    }
                }
            }
        }

        // World Clock Cities
        ColumnLayout {
            visible: ShellState.wWorldClock
            Layout.fillWidth: true
            spacing: 6
            Text { text: I18n.t("wWorldClockLabel"); font.family: Theme.fontUi; font.pixelSize: 11; font.weight: Font.Medium; color: Theme.fgSurfaceVariant }
            Flow {
                Layout.fillWidth: true
                spacing: 6
                Repeater {
                    model: [
                        { tz: "Europe/Warsaw",       label: "Warsaw" },
                        { tz: "Europe/London",       label: "London" },
                        { tz: "Europe/Berlin",       label: "Berlin" },
                        { tz: "America/New_York",    label: "New York" },
                        { tz: "America/Los_Angeles", label: "Los Angeles" },
                        { tz: "Asia/Tokyo",          label: "Tokyo" },
                        { tz: "Asia/Seoul",          label: "Seoul" },
                        { tz: "Australia/Sydney",    label: "Sydney" }
                    ]
                    Rectangle {
                        id: stWcChip
                        required property var modelData
                        readonly property var curList: String(ShellState.wWorldClockZonesCsv || "").split(",").map(s => s.trim()).filter(s => s.length > 0)
                        readonly property bool onTz: curList.indexOf(modelData.tz) >= 0
                        implicitWidth: stWcTxt.implicitWidth + 18; implicitHeight: 28; radius: Theme.rPill
                        color: onTz ? Theme.primary : Theme.tonalMid
                        Text { id: stWcTxt; anchors.centerIn: parent; text: stWcChip.modelData.label; font.family: Theme.fontUi; font.pixelSize: 11; font.weight: stWcChip.onTz ? Font.Bold : Font.Normal; color: stWcChip.onTz ? Theme.contrastInk(Theme.primary) : Theme.fgSurface }
                        MouseArea {
                            anchors.fill: parent; cursorShape: Qt.PointingHandCursor
                            onClicked: {
                                const list = stWcChip.curList.slice();
                                const idx = list.indexOf(stWcChip.modelData.tz);
                                if (idx >= 0) {
                                    if (list.length <= 1) return;
                                    list.splice(idx, 1);
                                } else {
                                    if (list.length >= 4) list.shift();
                                    list.push(stWcChip.modelData.tz);
                                }
                                ShellState.setSetting("wWorldClockZonesCsv", list.join(","));
                            }
                        }
                    }
                }
            }
        }
    }
}
