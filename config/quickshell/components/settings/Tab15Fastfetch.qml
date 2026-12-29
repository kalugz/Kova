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

    // Missing fastfetch graceful fallback banner
    Rectangle {
        visible: !win.fastfetchInstalled
        Layout.fillWidth: true
        implicitHeight: ffMissRow.implicitHeight + 20
        radius: Theme.rMd
        color: Qt.rgba(Theme.errorColor.r, Theme.errorColor.g, Theme.errorColor.b, 0.16)

        RowLayout {
            id: ffMissRow
            anchors.left: parent.left
            anchors.right: parent.right
            anchors.verticalCenter: parent.verticalCenter
            anchors.margins: 12
            spacing: 10
            Text { text: "󰀪"; font.family: Theme.fontIcon; font.pixelSize: 18; color: Theme.errorColor }
            ColumnLayout {
                Layout.fillWidth: true
                spacing: 2
                Text { text: I18n.t("ffMissingTitle"); font.family: Theme.fontUi; font.pixelSize: 12; font.weight: Font.Bold; color: Theme.fgSurface }
                Text { text: I18n.t("ffMissingSub"); font.family: Theme.fontMono; font.pixelSize: 10; color: Theme.fgSurfaceVariant; wrapMode: Text.Wrap; Layout.fillWidth: true }
            }
        }
    }

    // Status Toast Banner (Saved / Restored)
    Rectangle {
        visible: win.fastfetchStatusMsg.length > 0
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
            Text { text: win.fastfetchStatusMsg; font.family: Theme.fontUi; font.pixelSize: 12; font.weight: Font.Medium; color: Theme.fgPrimaryContainer; Layout.fillWidth: true; elide: Text.ElideRight }
        }
    }

    // Card 1: Presets & Matugen Color Integration
    SettingsCard {
        title: I18n.t("ffCardPresets")
        subtitle: I18n.t("ffCardPresetsSub")
        icon: "󰆍"
        accentColor: Theme.primary

        GridLayout {
            Layout.fillWidth: true
            columns: 2
            rowSpacing: 8
            columnSpacing: 8

            Repeater {
                model: [
                    { id: "minimal", icon: "󰘔", title: I18n.t("ffPreMinimal"), desc: I18n.t("ffPreMinimalDesc") },
                    { id: "compact", icon: "󰆍", title: I18n.t("ffPreCompact"), desc: I18n.t("ffPreCompactDesc") },
                    { id: "kova",    icon: "󰂵", title: I18n.t("ffPreKova"),    desc: I18n.t("ffPreKovaDesc") },
                    { id: "full",    icon: "󰍛", title: I18n.t("ffPreFull"),    desc: I18n.t("ffPreFullDesc") },
                    { id: "image",   icon: "󰋩", title: I18n.t("ffPreImage"),   desc: I18n.t("ffPreImageDesc") }
                ]

                delegate: Rectangle {
                    id: ffPreCard
                    required property var modelData
                    required property int index
                    readonly property bool isCur: ShellState.fastfetchPreset === modelData.id
                    Layout.fillWidth: true
                    Layout.columnSpan: index === 4 ? 2 : 1
                    implicitHeight: 54
                    radius: Theme.rMd
                    color: isCur ? Theme.primary : (ffPreM.containsMouse ? Theme.tonalHigh : Theme.tonalMid)
                    Behavior on color { ColorAnimation { duration: ShellState.animMs(115) } }

                    RowLayout {
                        anchors.fill: parent
                        anchors.leftMargin: 13
                        anchors.rightMargin: 13
                        spacing: 10

                        Text {
                            text: ffPreCard.modelData.icon
                            font.family: Theme.fontIcon
                            font.pixelSize: 18
                            color: ffPreCard.isCur ? Theme.contrastInk(Theme.primary) : Theme.primary
                        }

                        ColumnLayout {
                            Layout.fillWidth: true
                            spacing: 1
                            Text {
                                text: ffPreCard.modelData.title
                                font.family: Theme.fontUi
                                font.pixelSize: 12
                                font.weight: ffPreCard.isCur ? Font.Bold : Font.DemiBold
                                color: ffPreCard.isCur ? Theme.contrastInk(Theme.primary) : Theme.fgSurface
                            }
                            Text {
                                text: ffPreCard.modelData.desc
                                font.family: Theme.fontUi
                                font.pixelSize: 10
                                color: ffPreCard.isCur ? Theme.contrastInk(Theme.primary) : Theme.fgSurfaceVariant
                                opacity: ffPreCard.isCur ? 0.85 : 0.78
                                elide: Text.ElideRight
                                Layout.fillWidth: true
                            }
                        }
                    }

                    MouseArea {
                        id: ffPreM
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: win.applyFastfetchChoice(ffPreCard.modelData.id, ShellState.fastfetchUseMatugen, win.fastfetchImageDraft)
                    }
                }
            }
        }

        // Optional Custom Image selector (visible in Custom Image preset)
        Rectangle {
            visible: ShellState.fastfetchPreset === "image"
            Layout.fillWidth: true
            implicitHeight: ffImgCol.implicitHeight + 22
            radius: Theme.rMd
            color: Theme.tonalLow

            ColumnLayout {
                id: ffImgCol
                anchors.left: parent.left
                anchors.right: parent.right
                anchors.top: parent.top
                anchors.margins: 11
                spacing: 8

                RowLayout {
                    Layout.fillWidth: true
                    spacing: 10

                    Rectangle {
                        implicitWidth: 46
                        implicitHeight: 46
                        radius: Theme.rSm
                        color: Theme.tonalMid
                        clip: true

                        RoundedImage {
                            id: ffThumbImg
                            anchors.fill: parent
                            radius: Theme.rSm
                            sourceWidth: 120
                            sourceHeight: 120
                            source: {
                                const p = win.fastfetchImageResolved || ShellState.fastfetchCustomImage || ShellState.currentWallpaper;
                                return p ? ("file://" + encodeURI(p)) : "";
                            }
                        }

                        Text {
                            anchors.centerIn: parent
                            text: "󰋩"
                            font.family: Theme.fontIcon
                            font.pixelSize: 18
                            color: Theme.primary
                            visible: ffThumbImg.status !== Image.Ready
                        }
                    }

                    ColumnLayout {
                        Layout.fillWidth: true
                        spacing: 4

                        Text {
                            text: I18n.t("ffCustomImageLbl")
                            font.family: Theme.fontUi
                            font.pixelSize: 11
                            font.weight: Font.Medium
                            color: Theme.fgSurfaceVariant
                        }

                        RowLayout {
                            Layout.fillWidth: true
                            spacing: 6

                            Rectangle {
                                Layout.fillWidth: true
                                implicitHeight: 32
                                radius: Theme.rSm
                                color: Theme.tonalMid
                                border.width: ffImgIn.activeFocus ? 1.5 : 0
                                border.color: Theme.primary

                                TextInput {
                                    id: ffImgIn
                                    anchors.fill: parent
                                    anchors.leftMargin: 10
                                    anchors.rightMargin: 10
                                    verticalAlignment: TextInput.AlignVCenter
                                    font.family: Theme.fontMono
                                    font.pixelSize: 11
                                    color: Theme.fgSurface
                                    clip: true
                                    text: win.fastfetchImageDraft
                                    onTextChanged: win.fastfetchImageDraft = text
                                    Keys.onReturnPressed: win.applyFastfetchChoice("image", ShellState.fastfetchUseMatugen, win.fastfetchImageDraft)
                                    Text {
                                        anchors.verticalCenter: parent.verticalCenter
                                        text: I18n.t("ffCustomImagePh")
                                        font: parent.font
                                        color: Theme.fgSurfaceVariant
                                        opacity: 0.58
                                        visible: parent.text.length === 0
                                    }
                                }
                            }

                            Rectangle {
                                implicitWidth: ffUseWallTxt.implicitWidth + 14
                                implicitHeight: 32
                                radius: Theme.rSm
                                color: Theme.tonalMid
                                Text { id: ffUseWallTxt; anchors.centerIn: parent; text: I18n.t("ffUseWallpaper"); font.family: Theme.fontUi; font.pixelSize: 11; color: Theme.fgSurface }
                                MouseArea {
                                    anchors.fill: parent
                                    cursorShape: Qt.PointingHandCursor
                                    onClicked: win.applyFastfetchChoice("image", ShellState.fastfetchUseMatugen, ShellState.currentWallpaper || "")
                                }
                            }

                            Rectangle {
                                implicitWidth: ffImgApplyTxt.implicitWidth + 16
                                implicitHeight: 32
                                radius: Theme.rSm
                                color: Theme.primary
                                Text { id: ffImgApplyTxt; anchors.centerIn: parent; text: I18n.t("btnApply"); font.family: Theme.fontUi; font.pixelSize: 11; font.bold: true; color: Theme.contrastInk(Theme.primary) }
                                MouseArea {
                                    anchors.fill: parent
                                    cursorShape: Qt.PointingHandCursor
                                    onClicked: win.applyFastfetchChoice("image", ShellState.fastfetchUseMatugen, win.fastfetchImageDraft)
                                }
                            }
                        }
                    }
                }
            }
        }

        // Optional Matugen truecolor sync toggle + live palette dots
        RowLayout {
            Layout.fillWidth: true
            spacing: 10

            VitrumToggle {
                Layout.fillWidth: true
                compact: true
                icon: "󰏘"
                accentColor: Theme.tertiary
                title: I18n.t("ffMatugenToggle")
                subtitle: I18n.t("ffMatugenToggleSub")
                checked: ShellState.fastfetchUseMatugen
                onToggled: win.applyFastfetchChoice(ShellState.fastfetchPreset, !ShellState.fastfetchUseMatugen, win.fastfetchImageDraft)
            }

            Row {
                spacing: 5
                opacity: ShellState.fastfetchUseMatugen ? 1.0 : 0.35
                Rectangle { width: 12; height: 12; radius: 6; color: Theme.primary }
                Rectangle { width: 12; height: 12; radius: 6; color: Theme.tertiary }
                Rectangle { width: 12; height: 12; radius: 6; color: Theme.secondary }
            }
        }
    }

    // Card 2: Lightweight Live Terminal Preview
    SettingsCard {
        title: I18n.t("ffCardPreview")
        subtitle: win.fastfetchVersion ? (win.fastfetchVersion + "  ·  ~/.config/fastfetch/config.jsonc") : "~/.config/fastfetch/config.jsonc"
        icon: "󰄛"
        accentColor: Theme.secondary

        headerExtra: RowLayout {
            spacing: 6

            Rectangle {
                visible: win.fastfetchHasBackup
                implicitWidth: ffRestTxt.implicitWidth + 14
                implicitHeight: 26
                radius: Theme.rSm
                color: ffRestM.containsMouse ? Theme.tonalHigh : Theme.tonalMid
                Text { id: ffRestTxt; anchors.centerIn: parent; text: "󰁯 " + I18n.t("ffRestoreBak"); font.family: Theme.fontUi; font.pixelSize: 10; color: Theme.fgSurfaceVariant }
                MouseArea {
                    id: ffRestM
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: {
                        win.restoreFastfetchBackup();
                    }
                }
            }

            Rectangle {
                visible: win.fastfetchInstalled
                implicitWidth: ffKittyTxt.implicitWidth + 14
                implicitHeight: 26
                radius: Theme.rSm
                color: ffKittyM.containsMouse ? Theme.primaryContainer : Theme.tonalMid
                Text { id: ffKittyTxt; anchors.centerIn: parent; text: "󰆍 " + I18n.t("ffOpenKitty"); font.family: Theme.fontUi; font.pixelSize: 10; font.weight: Font.Medium; color: ffKittyM.containsMouse ? Theme.fgPrimaryContainer : Theme.fgSurface }
                MouseArea {
                    id: ffKittyM
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: Quickshell.execDetached(["kitty", "--hold", "fastfetch"])
                }
            }

            Rectangle {
                visible: win.fastfetchInstalled
                implicitWidth: 26
                implicitHeight: 26
                radius: Theme.rSm
                color: ffRefM.containsMouse ? Theme.tonalHigh : Theme.tonalMid
                Text { anchors.centerIn: parent; text: "󰑐"; font.family: Theme.fontIcon; font.pixelSize: 13; color: Theme.primary }
                MouseArea {
                    id: ffRefM
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: win.refreshFastfetchPreview()
                }
            }
        }

        Rectangle {
            Layout.fillWidth: true
            implicitHeight: Math.min(300, Math.max(136, ffPrevTxt.implicitHeight + 52))
            radius: Theme.rMd
            color: "#0b0c10"
            border.width: 1
            border.color: Qt.rgba(1, 1, 1, 0.08)
            clip: true

            ColumnLayout {
                anchors.fill: parent
                spacing: 0

                // Dark obsidian terminal titlebar
                Rectangle {
                    Layout.fillWidth: true
                    implicitHeight: 28
                    color: "#15171e"

                    RowLayout {
                        anchors.fill: parent
                        anchors.leftMargin: 10
                        anchors.rightMargin: 10
                        spacing: 6

                        Rectangle { width: 8; height: 8; radius: 4; color: "#f38ba8" }
                        Rectangle { width: 8; height: 8; radius: 4; color: "#f9e2af" }
                        Rectangle { width: 8; height: 8; radius: 4; color: "#a6e3a1" }

                        Text {
                            text: "kitty — fastfetch (" + ShellState.fastfetchPreset + (ShellState.fastfetchUseMatugen ? " · matugen" : "") + ")"
                            font.family: Theme.fontMono
                            font.pixelSize: 9
                            color: "#a6adc8"
                            Layout.leftMargin: 6
                            Layout.fillWidth: true
                            elide: Text.ElideRight
                        }
                    }
                }

                Flickable {
                    Layout.fillWidth: true
                    Layout.fillHeight: true
                    Layout.margins: 12
                    contentWidth: Math.max(width, ffPrevTxt.implicitWidth)
                    contentHeight: ffPrevTxt.implicitHeight
                    clip: true
                    boundsBehavior: Flickable.StopAtBounds

                    Text {
                        id: ffPrevTxt
                        textFormat: (!win.fastfetchPreviewLoading && win.fastfetchPreviewHtml.length > 0) ? Text.RichText : Text.PlainText
                        text: win.fastfetchPreviewLoading
                            ? I18n.t("ffPreviewLoading")
                            : (win.fastfetchPreviewHtml.length > 0
                                ? win.fastfetchPreviewHtml
                                : (win.fastfetchPreviewText.length > 0 ? win.fastfetchPreviewText : I18n.t("ffPreviewEmpty")))
                        font.family: Theme.fontMono
                        font.pixelSize: 10
                        lineHeight: 1.24
                        color: "#e6e8ef"
                    }
                }
            }
        }
    }
}
