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
        title: I18n.t("winCardStyle")
        icon: "󰖲"
        accentColor: Theme.primary

        RowLayout {
            Layout.fillWidth: true
            spacing: Theme.gapMd

            SettingSlider {
                Layout.fillWidth: true
                icon: "󰗘"
                label: I18n.t("winBorderSize")
                from: 0; to: 6; step: 1; suffix: " px"
                value: ShellState.borderSize
                onChangedValue: v => ShellState.setHyprWindowOption("borderSize", Math.round(v))
            }

            SettingSlider {
                Layout.fillWidth: true
                icon: "󰆟"
                label: I18n.t("winBorderAngle")
                from: 0; to: 360; step: 15; suffix: "°"
                value: ShellState.borderAngle
                onChangedValue: v => ShellState.setHyprWindowOption("borderAngle", Math.round(v))
            }
        }

        ColumnLayout {
            Layout.fillWidth: true
            spacing: 5
            Text { text: I18n.t("winLayout"); font.family: Theme.fontUi; font.pixelSize: 11; font.weight: Font.Medium; color: Theme.fgSurfaceVariant }
            SegmentedControl {
                compact: true
                model: [
                    { id: "dwindle", icon: "󰕮", label: "Dwindle (Binary Tree)" },
                    { id: "master",  icon: "󰘔", label: "Master / Stack" }
                ]
                currentValue: ShellState.windowLayout
                onSelected: id => ShellState.setHyprWindowOption("windowLayout", id)
            }
        }

        VitrumToggle {
            icon: "󰌁"
            title: I18n.t("winShadows")
            checked: ShellState.shadowEnabled
            onToggled: ShellState.setHyprWindowOption("shadowEnabled", !ShellState.shadowEnabled)
        }

        SettingSlider {
            visible: ShellState.shadowEnabled
            Layout.fillWidth: true
            icon: "󰂵"
            label: I18n.t("winShadowRange")
            from: 4; to: 40; step: 2; suffix: " px"
            value: ShellState.shadowRange
            onChangedValue: v => ShellState.setHyprWindowOption("shadowRange", Math.round(v))
        }

        VitrumToggle {
            icon: "󰍽"
            accentColor: Theme.secondary
            title: I18n.t("winFocusMouse")
            subtitle: I18n.t("winFocusMouseSub")
            checked: ShellState.focusFollowsMouse
            onToggled: ShellState.setHyprWindowOption("focusFollowsMouse", !ShellState.focusFollowsMouse)
        }

        VitrumToggle {
            icon: "󰟸"
            accentColor: Theme.tertiary
            title: I18n.t("winNaturalScroll")
            checked: ShellState.touchpadNaturalScroll
            onToggled: ShellState.setHyprWindowOption("touchpadNaturalScroll", !ShellState.touchpadNaturalScroll)
        }

        SettingSlider {
            Layout.fillWidth: true
            icon: "󰍽"
            label: I18n.t("winMouseSens")
            from: -0.8; to: 0.8; step: 0.1
            value: ShellState.mouseSensitivity
            onChangedValue: v => ShellState.setHyprWindowOption("mouseSensitivity", v)
        }
    }

    // Per-App Window Rules Editor
    SettingsCard {
        title: I18n.t("winCardRules")
        subtitle: I18n.t("winRulesSub")
        icon: "󰣆"
        accentColor: Theme.tertiary

        RowLayout {
            Layout.fillWidth: true
            spacing: 8

            Rectangle {
                Layout.fillWidth: true
                implicitHeight: 36
                radius: Theme.rPill
                color: Theme.tonalMid
                border.width: ruleClsIn.activeFocus ? 1.5 : 0
                border.color: Theme.primary

                TextInput {
                    id: ruleClsIn
                    anchors.fill: parent
                    anchors.leftMargin: 14; anchors.rightMargin: 14
                    verticalAlignment: TextInput.AlignVCenter
                    font.family: Theme.fontUi; font.pixelSize: 12; color: Theme.fgSurface
                    clip: true
                    text: win.ruleClassDraft
                    onTextChanged: win.ruleClassDraft = text
                    Text {
                        anchors.verticalCenter: parent.verticalCenter
                        text: I18n.t("winRuleClassPh")
                        font: parent.font; color: Theme.fgSurfaceVariant; opacity: 0.60
                        visible: parent.text.length === 0
                    }
                }
            }

            Rectangle {
                implicitWidth: rFlTxt.implicitWidth + 20; implicitHeight: 36; radius: Theme.rPill
                color: win.ruleFloatDraft ? Theme.primary : Theme.tonalMid
                Text { id: rFlTxt; anchors.centerIn: parent; text: I18n.t("winRuleFloat"); font.family: Theme.fontUi; font.pixelSize: 11; font.weight: win.ruleFloatDraft ? Font.Bold : Font.Medium; color: win.ruleFloatDraft ? Theme.contrastInk(Theme.primary) : Theme.fgSurface }
                MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: win.ruleFloatDraft = !win.ruleFloatDraft }
            }

            Rectangle {
                implicitWidth: rCtTxt.implicitWidth + 20; implicitHeight: 36; radius: Theme.rPill
                color: win.ruleCenterDraft ? Theme.primary : Theme.tonalMid
                Text { id: rCtTxt; anchors.centerIn: parent; text: I18n.t("winRuleCenter"); font.family: Theme.fontUi; font.pixelSize: 11; font.weight: win.ruleCenterDraft ? Font.Bold : Font.Medium; color: win.ruleCenterDraft ? Theme.contrastInk(Theme.primary) : Theme.fgSurface }
                MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: win.ruleCenterDraft = !win.ruleCenterDraft }
            }

            Rectangle {
                implicitWidth: rNbTxt.implicitWidth + 20; implicitHeight: 36; radius: Theme.rPill
                color: win.ruleNoBlurDraft ? Theme.tertiary : Theme.tonalMid
                Text { id: rNbTxt; anchors.centerIn: parent; text: I18n.t("winRuleNoBlur"); font.family: Theme.fontUi; font.pixelSize: 11; font.weight: win.ruleNoBlurDraft ? Font.Bold : Font.Medium; color: win.ruleNoBlurDraft ? Theme.contrastInk(Theme.tertiary) : Theme.fgSurface }
                MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: win.ruleNoBlurDraft = !win.ruleNoBlurDraft }
            }

            Rectangle {
                implicitWidth: addWrTxt.implicitWidth + 26; implicitHeight: 36; radius: Theme.rPill
                color: Theme.primary
                Text { id: addWrTxt; anchors.centerIn: parent; text: "+ " + I18n.t("winRuleAdd"); font.family: Theme.fontUi; font.pixelSize: 12; font.weight: Font.Bold; color: Theme.contrastInk(Theme.primary) }
                MouseArea {
                    anchors.fill: parent; cursorShape: Qt.PointingHandCursor
                    onClicked: {
                        if (ShellState.addWindowRule(win.ruleClassDraft, win.ruleFloatDraft, win.ruleCenterDraft, win.ruleOpacityDraft, win.ruleWsDraft, win.ruleNoBlurDraft)) {
                            win.ruleClassDraft = ""; ruleClsIn.text = ""; win.ruleOpacityDraft = 0.0; win.ruleWsDraft = 0; win.ruleNoBlurDraft = false;
                        }
                    }
                }
            }
        }

        // Quick per-app active window toggle hint (SUPER + F3)
        Rectangle {
            Layout.fillWidth: true
            implicitHeight: 34
            radius: Theme.rSm
            color: Theme.tonalLow
            RowLayout {
                anchors.fill: parent
                anchors.leftMargin: 12
                anchors.rightMargin: 12
                spacing: 8
                Text { text: "󰆢"; font.family: Theme.fontIcon; font.pixelSize: 14; color: Theme.tertiary }
                Text {
                    text: I18n.t("winQuickOpaqueHint")
                    font.family: Theme.fontUi; font.pixelSize: 11; color: Theme.fgSurfaceVariant
                    Layout.fillWidth: true; elide: Text.ElideRight
                }
                Rectangle {
                    implicitWidth: f3KeyTxt.implicitWidth + 12; implicitHeight: 20; radius: Theme.rXs
                    color: Theme.primaryContainer
                    Text { id: f3KeyTxt; anchors.centerIn: parent; text: "SUPER + F3"; font.family: Theme.fontMono; font.pixelSize: 9; font.bold: true; color: Theme.fgPrimaryContainer }
                }
            }
        }

        // Optional Opacity & Target Workspace pickers for the new rule
        RowLayout {
            Layout.fillWidth: true
            spacing: Theme.gapMd

            RowLayout {
                Layout.fillWidth: true
                spacing: 6
                Text { text: I18n.t("winRuleOpLabel"); font.family: Theme.fontUi; font.pixelSize: 11; color: Theme.fgSurfaceVariant }
                SegmentedControl {
                    compact: true
                    model: [
                        { id: 0.0,  label: "Auto" },
                        { id: 1.0,  label: "100%" },
                        { id: 0.92, label: "92%" },
                        { id: 0.85, label: "85%" }
                    ]
                    currentValue: win.ruleOpacityDraft
                    onSelected: v => win.ruleOpacityDraft = v
                }
            }

            RowLayout {
                Layout.fillWidth: true
                spacing: 6
                Text { text: I18n.t("winRuleWsLabel"); font.family: Theme.fontUi; font.pixelSize: 11; color: Theme.fgSurfaceVariant }
                SegmentedControl {
                    compact: true
                    model: [
                        { id: 0, label: "Any" },
                        { id: 1, label: "1" },
                        { id: 2, label: "2" },
                        { id: 3, label: "3" },
                        { id: 4, label: "4" },
                        { id: 5, label: "5" }
                    ]
                    currentValue: win.ruleWsDraft
                    onSelected: v => win.ruleWsDraft = v
                }
            }
        }

        Text {
            visible: ShellState.userWindowRules.length === 0
            text: I18n.t("winRulesEmpty")
            font.family: Theme.fontUi; font.pixelSize: 12; color: Theme.fgSurfaceVariant; opacity: 0.72
            Layout.topMargin: 4
        }

        Repeater {
            model: ShellState.userWindowRules
            Rectangle {
                id: wrItem
                required property var modelData
                Layout.fillWidth: true
                implicitHeight: 44
                radius: Theme.rMd
                color: Theme.tonalMid
                opacity: modelData.enabled ? 1.0 : 0.55

                RowLayout {
                    anchors.fill: parent
                    anchors.leftMargin: 14; anchors.rightMargin: 10
                    spacing: 10

                    Text {
                        text: wrItem.modelData.matchClass
                        font.family: Theme.fontMono; font.pixelSize: 12; font.bold: true; color: Theme.fgSurface
                        Layout.fillWidth: true; elide: Text.ElideRight
                    }

                    Text {
                        text: {
                            const tags = [];
                            if (wrItem.modelData.floating) tags.push("FLOAT");
                            if (wrItem.modelData.center) tags.push("CENTER");
                            if (wrItem.modelData.noBlur) tags.push("NO BLUR");
                            if (wrItem.modelData.opacity > 0) tags.push(Math.round(wrItem.modelData.opacity * 100) + "%");
                            if (wrItem.modelData.workspace > 0) tags.push("WS " + wrItem.modelData.workspace);
                            return tags.join(" · ");
                        }
                        font.family: Theme.fontMono; font.pixelSize: 10; font.bold: true; color: Theme.primary
                    }

                    Rectangle {
                        implicitWidth: 44; implicitHeight: 26; radius: Theme.rPill
                        color: wrItem.modelData.enabled ? Theme.primary : Theme.tonalHigh
                        Text { anchors.centerIn: parent; text: wrItem.modelData.enabled ? "ON" : "OFF"; font.family: Theme.fontMono; font.pixelSize: 9; font.bold: true; color: wrItem.modelData.enabled ? Theme.contrastInk(Theme.primary) : Theme.fgSurfaceVariant }
                        MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: ShellState.toggleWindowRule(wrItem.modelData.id) }
                    }

                    Rectangle {
                        implicitWidth: 28; implicitHeight: 28; radius: 14
                        color: wrDelM.containsMouse ? Qt.rgba(Theme.errorColor.r, Theme.errorColor.g, Theme.errorColor.b, 0.22) : "transparent"
                        Text { anchors.centerIn: parent; text: "󰆴"; font.family: Theme.fontIcon; font.pixelSize: 13; color: wrDelM.containsMouse ? Theme.errorColor : Theme.fgSurfaceVariant }
                        MouseArea { id: wrDelM; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: ShellState.deleteWindowRule(wrItem.modelData.id) }
                    }
                }
            }
        }
    }
}
