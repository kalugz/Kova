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
        title: I18n.t("notifCardPos")
        icon: "󰂚"
        accentColor: Theme.primary

        headerExtra: Rectangle {
            implicitWidth: testNotifRow.implicitWidth + 22
            implicitHeight: 28
            radius: Theme.rPill
            color: Theme.primary
            RowLayout {
                id: testNotifRow
                anchors.centerIn: parent
                spacing: 5
                Text { text: "󰂞"; font.family: Theme.fontIcon; font.pixelSize: 12; color: Theme.contrastInk(Theme.primary) }
                Text { text: I18n.t("notifTestBtn"); font.family: Theme.fontUi; font.pixelSize: 11; font.weight: Font.Bold; color: Theme.contrastInk(Theme.primary) }
            }
            MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: ShellState.sendTestNotification() }
        }

        ColumnLayout {
            Layout.fillWidth: true
            spacing: 5
            Text { text: I18n.t("notifPosLabel"); font.family: Theme.fontUi; font.pixelSize: 11; font.weight: Font.Medium; color: Theme.fgSurfaceVariant }
            SegmentedControl {
                compact: true
                model: [
                    { id: "top-right",    label: I18n.t("notifPosTR") },
                    { id: "top-center",   label: I18n.t("notifPosTC") },
                    { id: "bottom-right", label: I18n.t("notifPosBR") },
                    { id: "bottom-left",  label: I18n.t("notifPosBL") }
                ]
                currentValue: ShellState.notifPosition
                onSelected: id => ShellState.setSetting("notifPosition", id)
            }
        }

        SettingSlider {
            Layout.fillWidth: true
            icon: "󰥔"
            label: I18n.t("notifTimeout")
            from: 2; to: 15; step: 1; suffix: " s"
            value: ShellState.notifTimeoutSec
            onChangedValue: v => ShellState.setSetting("notifTimeoutSec", Math.round(v))
        }

        VitrumToggle {
            icon: "󰂛"
            accentColor: Theme.tertiary
            title: I18n.t("dndOff")
            checked: NotificationService.dnd
            onToggled: NotificationService.toggleDnd()
        }

        VitrumToggle {
            icon: "󰘖"
            title: I18n.t("notifCompactLabel")
            subtitle: I18n.t("notifCompactSub")
            checked: ShellState.notifCompact
            onToggled: ShellState.setSetting("notifCompact", !ShellState.notifCompact)
        }

        VitrumToggle {
            icon: "󰈉"
            accentColor: Theme.secondary
            title: I18n.t("notifPrivacyLabel")
            subtitle: I18n.t("notifPrivacySub")
            checked: ShellState.notifPrivacy
            onToggled: ShellState.setSetting("notifPrivacy", !ShellState.notifPrivacy)
        }

        VitrumToggle {
            icon: "󰕾"
            title: I18n.t("notifSoundLabel")
            subtitle: I18n.t("notifSoundSub")
            checked: ShellState.notifSound
            onToggled: ShellState.setSetting("notifSound", !ShellState.notifSound)
        }

        VitrumToggle {
            icon: "󰓩"
            title: I18n.t("notifGroupLabel")
            subtitle: I18n.t("notifGroupSub")
            checked: ShellState.notifGroupByApp
            onToggled: ShellState.setSetting("notifGroupByApp", !ShellState.notifGroupByApp)
        }

        VitrumToggle {
            icon: "󰆓"
            title: I18n.t("notifPersistLabel")
            subtitle: I18n.t("notifPersistSub")
            checked: ShellState.notifPersistHistory
            onToggled: ShellState.setSetting("notifPersistHistory", !ShellState.notifPersistHistory)
        }
    }

    // Muted Applications Filter
    SettingsCard {
        title: I18n.t("notifCardMuted")
        icon: "󰂛"
        accentColor: Theme.secondary

        RowLayout {
            Layout.fillWidth: true
            spacing: 8

            Rectangle {
                Layout.fillWidth: true
                implicitHeight: 36
                radius: Theme.rPill
                color: Theme.tonalMid
                border.width: muteAppIn.activeFocus ? 1.5 : 0
                border.color: Theme.primary

                TextInput {
                    id: muteAppIn
                    anchors.fill: parent
                    anchors.leftMargin: 14; anchors.rightMargin: 14
                    verticalAlignment: TextInput.AlignVCenter
                    font.family: Theme.fontUi; font.pixelSize: 12; color: Theme.fgSurface
                    clip: true
                    text: win.notifMuteAppDraft
                    onTextChanged: win.notifMuteAppDraft = text
                    Keys.onReturnPressed: {
                        ShellState.toggleNotifMutedApp(win.notifMuteAppDraft);
                        win.notifMuteAppDraft = ""; text = "";
                    }
                    Text {
                        anchors.verticalCenter: parent.verticalCenter
                        text: I18n.t("notifMutedPh")
                        font: parent.font; color: Theme.fgSurfaceVariant; opacity: 0.60
                        visible: parent.text.length === 0
                    }
                }
            }

            Rectangle {
                implicitWidth: addMuteTxt.implicitWidth + 24; implicitHeight: 36; radius: Theme.rPill
                color: Theme.primary
                Text { id: addMuteTxt; anchors.centerIn: parent; text: I18n.t("notifMuteAdd"); font.family: Theme.fontUi; font.pixelSize: 12; font.weight: Font.Bold; color: Theme.contrastInk(Theme.primary) }
                MouseArea {
                    anchors.fill: parent; cursorShape: Qt.PointingHandCursor
                    onClicked: {
                        ShellState.toggleNotifMutedApp(win.notifMuteAppDraft);
                        win.notifMuteAppDraft = ""; muteAppIn.text = "";
                    }
                }
            }
        }

        Text {
            visible: ShellState.notifMutedApps.length === 0
            text: I18n.t("notifMutedEmpty")
            font.family: Theme.fontUi; font.pixelSize: 12; color: Theme.fgSurfaceVariant; opacity: 0.72
        }

        Flow {
            visible: ShellState.notifMutedApps.length > 0
            Layout.fillWidth: true
            spacing: 8
            Repeater {
                model: ShellState.notifMutedApps
                Rectangle {
                    id: mChip
                    required property string modelData
                    implicitWidth: mChipRow.implicitWidth + 20
                    implicitHeight: 30
                    radius: Theme.rPill
                    color: Theme.primaryContainer
                    RowLayout {
                        id: mChipRow
                        anchors.centerIn: parent
                        spacing: 6
                        Text { text: mChip.modelData; font.family: Theme.fontUi; font.pixelSize: 11; font.weight: Font.DemiBold; color: Theme.fgPrimaryContainer }
                        Text { text: "󰅖"; font.family: Theme.fontIcon; font.pixelSize: 11; color: Theme.fgPrimaryContainer }
                    }
                    MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: ShellState.toggleNotifMutedApp(mChip.modelData) }
                }
            }
        }
    }
}
