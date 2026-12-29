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
        title: I18n.t("kbCardAdd")
        subtitle: I18n.t("kbCardAddSub")
        icon: "󰌌"
        accentColor: Theme.primary

        // Modifier chips + Key input
        RowLayout {
            Layout.fillWidth: true
            spacing: 6

            Repeater {
                model: [
                    { id: "SUPER", on: win.kbModSuper },
                    { id: "SHIFT", on: win.kbModShift },
                    { id: "CTRL",  on: win.kbModCtrl  },
                    { id: "ALT",   on: win.kbModAlt   }
                ]
                Rectangle {
                    id: modChip
                    required property var modelData
                    implicitWidth: modLbl.implicitWidth + 20
                    implicitHeight: 34
                    radius: Theme.rPill
                    color: modelData.on ? Theme.primary : Theme.tonalMid
                    Text {
                        id: modLbl
                        anchors.centerIn: parent
                        text: modChip.modelData.id
                        font.family: Theme.fontMono; font.pixelSize: 10; font.bold: true
                        color: modChip.modelData.on ? Theme.contrastInk(Theme.primary) : Theme.fgSurface
                    }
                    MouseArea {
                        anchors.fill: parent; cursorShape: Qt.PointingHandCursor
                        onClicked: {
                            if (modChip.modelData.id === "SUPER") win.kbModSuper = !win.kbModSuper;
                            else if (modChip.modelData.id === "SHIFT") win.kbModShift = !win.kbModShift;
                            else if (modChip.modelData.id === "CTRL") win.kbModCtrl = !win.kbModCtrl;
                            else if (modChip.modelData.id === "ALT") win.kbModAlt = !win.kbModAlt;
                        }
                    }
                }
            }

            Rectangle {
                Layout.fillWidth: true
                implicitHeight: 34
                radius: Theme.rPill
                color: Theme.tonalMid
                border.width: kbKeyIn.activeFocus ? 1.5 : 0
                border.color: Theme.primary
                TextInput {
                    id: kbKeyIn
                    anchors.fill: parent
                    anchors.leftMargin: 12; anchors.rightMargin: 12
                    verticalAlignment: TextInput.AlignVCenter
                    font.family: Theme.fontMono; font.pixelSize: 12; color: Theme.fgSurface
                    clip: true
                    text: win.kbKeyDraft
                    onTextChanged: win.kbKeyDraft = text
                    Text {
                        anchors.verticalCenter: parent.verticalCenter
                        text: I18n.t("kbKeyPh")
                        font: parent.font; color: Theme.fgSurfaceVariant; opacity: 0.60
                        visible: parent.text.length === 0
                    }
                }
            }
        }

        // Action Type + Command + Description + Add Button
        RowLayout {
            Layout.fillWidth: true
            spacing: 8

            SegmentedControl {
                Layout.fillWidth: false
                implicitWidth: 168
                compact: true
                model: [
                    { id: "exec",     label: "Exec" },
                    { id: "dispatch", label: "Dispatch" }
                ]
                currentValue: win.kbActionTypeDraft
                onSelected: id => win.kbActionTypeDraft = id
            }

            Rectangle {
                Layout.fillWidth: true
                implicitHeight: 36
                radius: Theme.rPill
                color: Theme.tonalMid
                border.width: kbCmdIn.activeFocus ? 1.5 : 0
                border.color: Theme.primary
                TextInput {
                    id: kbCmdIn
                    anchors.fill: parent
                    anchors.leftMargin: 14; anchors.rightMargin: 14
                    verticalAlignment: TextInput.AlignVCenter
                    font.family: Theme.fontMono; font.pixelSize: 12; color: Theme.fgSurface
                    clip: true
                    text: win.kbCmdDraft
                    onTextChanged: win.kbCmdDraft = text
                    Text {
                        anchors.verticalCenter: parent.verticalCenter
                        text: I18n.t("kbCmdPh")
                        font: parent.font; color: Theme.fgSurfaceVariant; opacity: 0.60
                        visible: parent.text.length === 0
                    }
                }
            }
        }

        RowLayout {
            Layout.fillWidth: true
            spacing: 8

            Rectangle {
                Layout.fillWidth: true
                implicitHeight: 36
                radius: Theme.rPill
                color: Theme.tonalMid
                TextInput {
                    id: kbDescIn
                    anchors.fill: parent
                    anchors.leftMargin: 14; anchors.rightMargin: 14
                    verticalAlignment: TextInput.AlignVCenter
                    font.family: Theme.fontUi; font.pixelSize: 12; color: Theme.fgSurface
                    clip: true
                    text: win.kbDescDraft
                    onTextChanged: win.kbDescDraft = text
                    Text {
                        anchors.verticalCenter: parent.verticalCenter
                        text: I18n.t("kbDescPh")
                        font: parent.font; color: Theme.fgSurfaceVariant; opacity: 0.60
                        visible: parent.text.length === 0
                    }
                }
            }

            Rectangle {
                implicitWidth: addKbTxt.implicitWidth + 28; implicitHeight: 36; radius: Theme.rPill
                color: Theme.primary
                Text { id: addKbTxt; anchors.centerIn: parent; text: "+ " + I18n.t("kbAddBtn"); font.family: Theme.fontUi; font.pixelSize: 12; font.weight: Font.Bold; color: Theme.contrastInk(Theme.primary) }
                MouseArea {
                    anchors.fill: parent; cursorShape: Qt.PointingHandCursor
                    onClicked: {
                        const ms = [];
                        if (win.kbModSuper) ms.push("SUPER");
                        if (win.kbModShift) ms.push("SHIFT");
                        if (win.kbModCtrl) ms.push("CTRL");
                        if (win.kbModAlt) ms.push("ALT");
                        if (ShellState.addUserKeybind(ms.join("+"), win.kbKeyDraft, win.kbActionTypeDraft, win.kbCmdDraft, win.kbDescDraft)) {
                            win.kbKeyDraft = ""; kbKeyIn.text = "";
                            win.kbCmdDraft = ""; kbCmdIn.text = "";
                            win.kbDescDraft = ""; kbDescIn.text = "";
                        }
                    }
                }
            }
        }
    }

    // Custom Keybinds List
    Text {
        text: I18n.t("kbCustomHeader")
        font.family: Theme.fontMono; font.pixelSize: 10; font.bold: true; font.letterSpacing: 1.3
        color: Theme.fgSurfaceVariant; opacity: 0.72; Layout.leftMargin: 4
    }

    SettingsCard {
        Text {
            visible: ShellState.userKeybinds.length === 0
            text: I18n.t("kbCustomEmpty")
            font.family: Theme.fontUi; font.pixelSize: 12; color: Theme.fgSurfaceVariant; opacity: 0.72
        }

        Repeater {
            model: ShellState.userKeybinds
            Rectangle {
                id: kbItem
                required property var modelData
                Layout.fillWidth: true
                implicitHeight: 46
                radius: Theme.rMd
                color: Theme.tonalMid
                opacity: modelData.enabled ? 1.0 : 0.55

                RowLayout {
                    anchors.fill: parent
                    anchors.leftMargin: 12; anchors.rightMargin: 10
                    spacing: 10

                    Rectangle {
                        implicitWidth: kbComboTxt.implicitWidth + 16; implicitHeight: 26; radius: Theme.rSm
                        color: Theme.primaryContainer
                        Text {
                            id: kbComboTxt
                            anchors.centerIn: parent
                            text: (kbItem.modelData.mods ? (kbItem.modelData.mods + " + ") : "") + kbItem.modelData.key
                            font.family: Theme.fontMono; font.pixelSize: 10; font.bold: true; color: Theme.fgPrimaryContainer
                        }
                    }

                    ColumnLayout {
                        Layout.fillWidth: true
                        spacing: 1
                        Text { text: kbItem.modelData.desc || kbItem.modelData.command; font.family: Theme.fontUi; font.pixelSize: 12; font.weight: Font.DemiBold; color: Theme.fgSurface; elide: Text.ElideRight; Layout.fillWidth: true }
                        Text { text: kbItem.modelData.actionType + ": " + kbItem.modelData.command; font.family: Theme.fontMono; font.pixelSize: 9; color: Theme.fgSurfaceVariant; opacity: 0.76; elide: Text.ElideRight; Layout.fillWidth: true }
                    }

                    Rectangle {
                        implicitWidth: 44; implicitHeight: 26; radius: Theme.rPill
                        color: kbItem.modelData.enabled ? Theme.primary : Theme.tonalHigh
                        Text { anchors.centerIn: parent; text: kbItem.modelData.enabled ? "ON" : "OFF"; font.family: Theme.fontMono; font.pixelSize: 9; font.bold: true; color: kbItem.modelData.enabled ? Theme.contrastInk(Theme.primary) : Theme.fgSurfaceVariant }
                        MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: ShellState.toggleUserKeybind(kbItem.modelData.id) }
                    }

                    Rectangle {
                        implicitWidth: 28; implicitHeight: 28; radius: 14
                        color: kbDelM.containsMouse ? Qt.rgba(Theme.errorColor.r, Theme.errorColor.g, Theme.errorColor.b, 0.22) : "transparent"
                        Text { anchors.centerIn: parent; text: "󰆴"; font.family: Theme.fontIcon; font.pixelSize: 13; color: kbDelM.containsMouse ? Theme.errorColor : Theme.fgSurfaceVariant }
                        MouseArea { id: kbDelM; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: ShellState.deleteUserKeybind(kbItem.modelData.id) }
                    }
                }
            }
        }
    }

    // Built-in Kova Shortcuts Quick Reference
    Text {
        text: I18n.t("kbBuiltinHeader")
        font.family: Theme.fontMono; font.pixelSize: 10; font.bold: true; font.letterSpacing: 1.3
        color: Theme.fgSurfaceVariant; opacity: 0.72; Layout.leftMargin: 4
    }

    SettingsCard {
        Repeater {
            model: [
                { k: "SUPER + R",       d: I18n.t("kbLauncher") },
                { k: "SUPER + Space",   d: I18n.t("kbControl") },
                { k: "SUPER + A",       d: I18n.t("kbIsland") },
                { k: "SUPER + W",       d: I18n.t("kbWall") },
                { k: "SUPER + ALT + W", d: I18n.t("kbDesktopEdit") },
                { k: "SUPER + ,",       d: I18n.t("kbSettings") },
                { k: "SUPER + X",       d: I18n.t("kbPrismWheel") },
                { k: "SUPER + Z",       d: I18n.t("kbOpticalLoupe") },
                { k: "SUPER + Tab",     d: I18n.t("kbOverview") },
                { k: "SUPER + F1",      d: I18n.t("kbGame") },
                { k: "SUPER + F2",      d: I18n.t("kbGlass") },
                { k: "SUPER + F3",      d: I18n.t("kbAppOpaque") },
                { k: "SUPER + /",       d: I18n.t("kbSheet") }
            ]
            RowLayout {
                required property var modelData
                Layout.fillWidth: true
                spacing: 10
                Rectangle {
                    implicitWidth: 122; implicitHeight: 24; radius: Theme.rSm; color: Theme.tonalMid
                    Text { anchors.centerIn: parent; text: parent.parent.modelData.k; font.family: Theme.fontMono; font.pixelSize: 10; font.bold: true; color: Theme.primary }
                }
                Text { text: modelData.d; font.family: Theme.fontUi; font.pixelSize: 12; color: Theme.fgSurface; Layout.fillWidth: true; elide: Text.ElideRight }
            }
        }
    }
}
