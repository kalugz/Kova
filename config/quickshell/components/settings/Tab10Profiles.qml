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

    // Status Toast Banner (Save / Apply / Import / Export)
    Rectangle {
        visible: ShellState.profileStatusMsg.length > 0
        Layout.fillWidth: true
        implicitHeight: 34
        radius: Theme.rMd
        color: Theme.primaryContainer

        RowLayout {
            anchors.fill: parent
            anchors.leftMargin: 14
            anchors.rightMargin: 14
            spacing: 8
            Text { text: "󰄬"; font.family: Theme.fontIcon; font.pixelSize: 14; color: Theme.fgPrimaryContainer }
            Text {
                text: ShellState.profileStatusMsg
                font.family: Theme.fontUi
                font.pixelSize: 12
                font.weight: Font.Medium
                color: Theme.fgPrimaryContainer
                Layout.fillWidth: true
                elide: Text.ElideRight
            }
        }
    }

    // SAVE Micro-Header
    RowLayout {
        Layout.fillWidth: true
        Layout.leftMargin: 4
        Layout.rightMargin: 4
        spacing: 8
        Text {
            text: I18n.t("profSaveHeader")
            font.family: Theme.fontMono
            font.pixelSize: 10
            font.bold: true
            font.letterSpacing: 1.3
            color: Theme.fgSurfaceVariant
            opacity: 0.72
            Layout.fillWidth: true
        }
        Rectangle {
            implicitWidth: expProfRow.implicitWidth + 18
            implicitHeight: 26
            radius: Theme.rPill
            color: expProfM.containsMouse ? Theme.tonalHigh : Theme.tonalMid
            RowLayout {
                id: expProfRow
                anchors.centerIn: parent
                spacing: 5
                Text { text: "󰈇"; font.family: Theme.fontIcon; font.pixelSize: 12; color: Theme.primary }
                Text { text: I18n.t("profExport"); font.family: Theme.fontUi; font.pixelSize: 11; color: Theme.fgSurface }
            }
            MouseArea {
                id: expProfM
                anchors.fill: parent
                hoverEnabled: true
                cursorShape: Qt.PointingHandCursor
                onClicked: ShellState.exportProfilesToClipboard()
            }
        }
        Rectangle {
            implicitWidth: impProfRow.implicitWidth + 18
            implicitHeight: 26
            radius: Theme.rPill
            color: impProfM.containsMouse ? Theme.tonalHigh : Theme.tonalMid
            RowLayout {
                id: impProfRow
                anchors.centerIn: parent
                spacing: 5
                Text { text: "󰋺"; font.family: Theme.fontIcon; font.pixelSize: 12; color: Theme.tertiary }
                Text { text: I18n.t("profImport"); font.family: Theme.fontUi; font.pixelSize: 11; color: Theme.fgSurface }
            }
            MouseArea {
                id: impProfM
                anchors.fill: parent
                hoverEnabled: true
                cursorShape: Qt.PointingHandCursor
                onClicked: ShellState.importProfilesFromClipboard()
            }
        }
    }

    // Save Current Look Card
    SettingsCard {
        RowLayout {
            Layout.fillWidth: true
            spacing: 14

            ColumnLayout {
                Layout.fillWidth: true
                spacing: 3
                Text {
                    text: I18n.t("profSaveTitle")
                    font.family: Theme.fontUi
                    font.pixelSize: 14
                    font.weight: Font.DemiBold
                    color: Theme.fgSurface
                }
                Text {
                    text: I18n.t("profSaveSub")
                    font.family: Theme.fontUi
                    font.pixelSize: 11
                    color: Theme.fgSurfaceVariant
                    opacity: 0.78
                    wrapMode: Text.WordWrap
                    Layout.fillWidth: true
                }
            }

            Rectangle {
                implicitWidth: 170
                implicitHeight: 36
                radius: Theme.rPill
                color: Theme.tonalMid
                border.width: profNameIn.activeFocus ? 1.5 : 0
                border.color: Theme.primary

                TextInput {
                    id: profNameIn
                    anchors.fill: parent
                    anchors.leftMargin: 14
                    anchors.rightMargin: 14
                    verticalAlignment: TextInput.AlignVCenter
                    font.family: Theme.fontUi
                    font.pixelSize: 12
                    color: Theme.fgSurface
                    selectionColor: Theme.primaryContainer
                    selectedTextColor: Theme.fgPrimaryContainer
                    clip: true
                    text: win.profileNameDraft
                    onTextChanged: win.profileNameDraft = text
                    Keys.onReturnPressed: {
                        ShellState.saveProfile(win.profileNameDraft);
                        win.profileNameDraft = "";
                        text = "";
                    }
                    Text {
                        anchors.verticalCenter: parent.verticalCenter
                        text: I18n.t("profNamePlaceholder")
                        font: parent.font
                        color: Theme.fgSurfaceVariant
                        opacity: 0.60
                        visible: parent.text.length === 0
                    }
                }
            }

            Rectangle {
                implicitWidth: saveProfTxt.implicitWidth + 28
                implicitHeight: 36
                radius: Theme.rPill
                color: saveProfM.containsMouse ? Theme.primary : Theme.tonalHigh
                Behavior on color { ColorAnimation { duration: ShellState.animMs(115) } }
                Text {
                    id: saveProfTxt
                    anchors.centerIn: parent
                    text: I18n.t("profSaveBtn")
                    font.family: Theme.fontUi
                    font.pixelSize: 12
                    font.weight: Font.DemiBold
                    color: saveProfM.containsMouse ? Theme.contrastInk(Theme.primary) : Theme.fgSurface
                }
                MouseArea {
                    id: saveProfM
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: {
                        ShellState.saveProfile(win.profileNameDraft);
                        win.profileNameDraft = "";
                        profNameIn.text = "";
                    }
                }
            }
        }
    }

    // Full Kova Studio Backup (.json file export/import with safe missing-file fallback)
    SettingsCard {
        title: I18n.t("profBackupCardTitle")
        subtitle: I18n.t("profBackupCardSub")
        icon: "󰈇"
        accentColor: Theme.secondary

        RowLayout {
            Layout.fillWidth: true
            spacing: 8

            Rectangle {
                Layout.fillWidth: true
                implicitHeight: 36
                radius: Theme.rPill
                color: Theme.tonalMid
                border.width: profPathIn.activeFocus ? 1.5 : 0
                border.color: Theme.primary

                TextInput {
                    id: profPathIn
                    anchors.fill: parent
                    anchors.leftMargin: 14
                    anchors.rightMargin: 14
                    verticalAlignment: TextInput.AlignVCenter
                    font.family: Theme.fontMono
                    font.pixelSize: 11
                    color: Theme.fgSurface
                    clip: true
                    text: win.studioBackupPathDraft
                    onTextChanged: win.studioBackupPathDraft = text
                }
            }

            Rectangle {
                implicitWidth: expJsonRow.implicitWidth + 20
                implicitHeight: 36
                radius: Theme.rPill
                color: Theme.primary
                RowLayout {
                    id: expJsonRow
                    anchors.centerIn: parent
                    spacing: 5
                    Text { text: "󰈇"; font.family: Theme.fontIcon; font.pixelSize: 13; color: Theme.contrastInk(Theme.primary) }
                    Text { text: I18n.t("profExportFile"); font.family: Theme.fontUi; font.pixelSize: 11; font.bold: true; color: Theme.contrastInk(Theme.primary) }
                }
                MouseArea {
                    anchors.fill: parent
                    cursorShape: Qt.PointingHandCursor
                    onClicked: ShellState.exportStudioProfileFile(win.studioBackupPathDraft)
                }
            }

            Rectangle {
                implicitWidth: impJsonRow.implicitWidth + 20
                implicitHeight: 36
                radius: Theme.rPill
                color: impJsonM.containsMouse ? Theme.tonalHigh : Theme.tonalMid
                RowLayout {
                    id: impJsonRow
                    anchors.centerIn: parent
                    spacing: 5
                    Text { text: "󰋺"; font.family: Theme.fontIcon; font.pixelSize: 13; color: Theme.tertiary }
                    Text { text: I18n.t("profImportFile"); font.family: Theme.fontUi; font.pixelSize: 11; font.weight: Font.Medium; color: Theme.fgSurface }
                }
                MouseArea {
                    id: impJsonM
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: ShellState.importStudioProfileFile(win.studioBackupPathDraft)
                }
            }
        }
    }

    // YOUR PROFILES Micro-Header
    Text {
        text: I18n.t("profYourHeader")
        font.family: Theme.fontMono
        font.pixelSize: 10
        font.bold: true
        font.letterSpacing: 1.3
        color: Theme.fgSurfaceVariant
        opacity: 0.72
        Layout.leftMargin: 4
        Layout.topMargin: 4
    }

    // Empty State Card
    SettingsCard {
        visible: ShellState.profilesList.length === 0

        ColumnLayout {
            Layout.fillWidth: true
            Layout.topMargin: 12
            Layout.bottomMargin: 12
            spacing: 10

            Text {
                Layout.alignment: Qt.AlignHCenter
                text: "󰆓"
                font.family: Theme.fontIcon
                font.pixelSize: 30
                color: Theme.primary
                opacity: 0.85
            }
            Text {
                Layout.alignment: Qt.AlignHCenter
                text: I18n.t("profEmptyTitle")
                font.family: Theme.fontUi
                font.pixelSize: 14
                font.weight: Font.DemiBold
                color: Theme.fgSurface
            }
            Text {
                Layout.alignment: Qt.AlignHCenter
                Layout.maximumWidth: 420
                horizontalAlignment: Text.AlignHCenter
                wrapMode: Text.WordWrap
                text: I18n.t("profEmptySub")
                font.family: Theme.fontUi
                font.pixelSize: 12
                color: Theme.fgSurfaceVariant
                opacity: 0.78
            }
            Rectangle {
                Layout.alignment: Qt.AlignHCenter
                Layout.topMargin: 4
                implicitWidth: emptySaveTxt.implicitWidth + 32
                implicitHeight: 36
                radius: Theme.rPill
                color: Theme.primary
                Text {
                    id: emptySaveTxt
                    anchors.centerIn: parent
                    text: I18n.t("profSaveDefault")
                    font.family: Theme.fontUi
                    font.pixelSize: 12
                    font.weight: Font.Bold
                    color: Theme.contrastInk(Theme.primary)
                }
                MouseArea {
                    anchors.fill: parent
                    cursorShape: Qt.PointingHandCursor
                    onClicked: ShellState.saveProfile("Default")
                }
            }
        }
    }

    // Wide Visual Profile Banner Cards (Umbra / Material You inspired)
    Repeater {
        model: ShellState.profilesList

        Rectangle {
            id: profCard
            required property var modelData
            readonly property bool isCurrent: ShellState.activeProfileId === modelData.id

            Layout.fillWidth: true
            implicitHeight: profCardCol.implicitHeight + 24
            radius: Theme.rLg
            color: Theme.tonalLow
            border.width: isCurrent ? 1.5 : 0
            border.color: isCurrent ? Theme.primary : "transparent"

            ColumnLayout {
                id: profCardCol
                anchors.left: parent.left
                anchors.right: parent.right
                anchors.top: parent.top
                anchors.margins: 12
                spacing: 11

                // Wide Wallpaper Preview Banner
                Rectangle {
                    Layout.fillWidth: true
                    implicitHeight: 126
                    radius: Theme.rMd
                    color: Theme.tonalMid
                    clip: true

                    RoundedImage {
                        anchors.fill: parent
                        source: profCard.modelData.wallpaper ? ("file://" + encodeURI(profCard.modelData.wallpaper)) : ""
                        radius: Theme.rMd
                        sourceWidth: 680
                        sourceHeight: 220
                        cacheImage: false
                        fillMode: Image.PreserveAspectCrop
                    }

                    // Subtle bottom legibility gradient + style tags
                    Rectangle {
                        anchors.left: parent.left
                        anchors.right: parent.right
                        anchors.bottom: parent.bottom
                        height: 44
                        radius: Theme.rMd
                        gradient: Gradient {
                            GradientStop { position: 0.0; color: "transparent" }
                            GradientStop { position: 1.0; color: Qt.rgba(0, 0, 0, 0.42) }
                        }
                    }

                    RowLayout {
                        anchors.top: parent.top
                        anchors.right: parent.right
                        anchors.margins: 10
                        spacing: 6

                        Repeater {
                            model: [
                                String(profCard.modelData.glassMode || "frosted").toUpperCase(),
                                String(profCard.modelData.barStyle || "pills").toUpperCase(),
                                String(profCard.modelData.animSpeed || "snappy").toUpperCase()
                            ]
                            Rectangle {
                                required property string modelData
                                implicitWidth: bTagTxt.implicitWidth + 14
                                implicitHeight: 22
                                radius: Theme.rPill
                                color: Qt.rgba(0.06, 0.07, 0.09, 0.72)
                                Text {
                                    id: bTagTxt
                                    anchors.centerIn: parent
                                    text: parent.modelData
                                    font.family: Theme.fontMono
                                    font.pixelSize: 9
                                    font.bold: true
                                    color: "#f2f4f8"
                                }
                            }
                        }
                    }
                }

                // Profile Meta + Apply / Delete Pills
                RowLayout {
                    Layout.fillWidth: true
                    Layout.leftMargin: 4
                    Layout.rightMargin: 2
                    spacing: 10

                    ColumnLayout {
                        Layout.fillWidth: true
                        spacing: 2

                        Text {
                            text: profCard.modelData.name || "Profile"
                            font.family: Theme.fontUi
                            font.pixelSize: 14
                            font.weight: Font.Bold
                            color: Theme.fgSurface
                            elide: Text.ElideRight
                            Layout.fillWidth: true
                        }

                        RowLayout {
                            spacing: 6
                            Text {
                                text: (profCard.modelData.mode || "dark") + "  ·  " + (profCard.modelData.colorPreset || "matugen")
                                font.family: Theme.fontMono
                                font.pixelSize: 10
                                color: Theme.fgSurfaceVariant
                                opacity: 0.80
                            }
                            Text {
                                visible: profCard.isCurrent
                                text: "·  " + I18n.t("profCurrentBadge")
                                font.family: Theme.fontMono
                                font.pixelSize: 10
                                font.bold: true
                                color: Theme.primary
                            }
                        }
                    }

                    Rectangle {
                        implicitWidth: applyProfTxt.implicitWidth + 28
                        implicitHeight: 34
                        radius: Theme.rPill
                        color: Theme.primary
                        scale: applyProfM.pressed ? 0.96 : 1.0
                        Behavior on scale { NumberAnimation { duration: ShellState.animMs(90) } }

                        Text {
                            id: applyProfTxt
                            anchors.centerIn: parent
                            text: I18n.t("profApply")
                            font.family: Theme.fontUi
                            font.pixelSize: 12
                            font.weight: Font.Bold
                            color: Theme.contrastInk(Theme.primary)
                        }
                        MouseArea {
                            id: applyProfM
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onClicked: ShellState.applyProfile(profCard.modelData.id)
                        }
                    }

                    Rectangle {
                        implicitWidth: delProfTxt.implicitWidth + 24
                        implicitHeight: 34
                        radius: Theme.rPill
                        color: delProfM.containsMouse ? Qt.rgba(Theme.errorColor.r, Theme.errorColor.g, Theme.errorColor.b, 0.22) : Theme.tonalMid
                        Behavior on color { ColorAnimation { duration: ShellState.animMs(110) } }

                        Text {
                            id: delProfTxt
                            anchors.centerIn: parent
                            text: I18n.t("profDelete")
                            font.family: Theme.fontUi
                            font.pixelSize: 12
                            font.weight: Font.Medium
                            color: delProfM.containsMouse ? Theme.errorColor : Theme.fgSurfaceVariant
                        }
                        MouseArea {
                            id: delProfM
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onClicked: ShellState.deleteProfile(profCard.modelData.id)
                        }
                    }
                }
            }
        }
    }
}
