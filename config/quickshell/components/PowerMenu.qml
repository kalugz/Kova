import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Wayland
import "../services"

PanelWindow {
    id: powerWin

    // Kova Centered Power Menu — M3 Expressive Tonal (with native Hyprland dim_around)
    WlrLayershell.namespace: "quickshell-glass-power"
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.keyboardFocus: WlrKeyboardFocus.Exclusive
    exclusionMode: ExclusionMode.Ignore

    implicitWidth: 632
    implicitHeight: 208
    color: "transparent"

    property int selectedIndex: 0
    property bool entered: false

    readonly property var actions: [
        { key: "L", icon: "󰌾", label: I18n.t("lock"),     danger: false, cmd: null, action: "lock" },
        { key: "S", icon: "󰒲", label: I18n.t("suspend"),  danger: false, cmd: ["sh", "-c", "[ -d /run/systemd/system ] && command -v systemctl >/dev/null 2>&1 && systemctl suspend || loginctl suspend"] },
        { key: "E", icon: "󰍃", label: I18n.t("logout"),   danger: false, cmd: null, action: "logout" },
        { key: "R", icon: "󰜉", label: I18n.t("reboot"),   danger: false, cmd: ["sh", "-c", "[ -d /run/systemd/system ] && command -v systemctl >/dev/null 2>&1 && systemctl reboot || loginctl reboot"] },
        { key: "P", icon: "󰐥", label: I18n.t("shutdown"), danger: true,  cmd: ["sh", "-c", "[ -d /run/systemd/system ] && command -v systemctl >/dev/null 2>&1 && systemctl poweroff || loginctl poweroff"] }
    ]

    function triggerAction(idx) {
        if (idx < 0 || idx >= actions.length) return;
        const act = actions[idx];
        ShellState.closeAll();
        if (act.action === "lock") {
            ShellState.lockScreen();
        } else if (act.action === "logout") {
            Compositor.exitSession();
        } else if (act.cmd) {
            Quickshell.execDetached(act.cmd);
        }
    }

    Component.onCompleted: Qt.callLater(() => { entered = true; })

    FocusScope {
        anchors.fill: parent
        focus: true

        Keys.onEscapePressed: ShellState.closeAll()
        Keys.onLeftPressed: powerWin.selectedIndex = (powerWin.selectedIndex - 1 + powerWin.actions.length) % powerWin.actions.length
        Keys.onRightPressed: powerWin.selectedIndex = (powerWin.selectedIndex + 1) % powerWin.actions.length
        Keys.onTabPressed: powerWin.selectedIndex = (powerWin.selectedIndex + 1) % powerWin.actions.length
        Keys.onBacktabPressed: powerWin.selectedIndex = (powerWin.selectedIndex - 1 + powerWin.actions.length) % powerWin.actions.length
        Keys.onReturnPressed: powerWin.triggerAction(powerWin.selectedIndex)
        Keys.onEnterPressed: powerWin.triggerAction(powerWin.selectedIndex)
        Keys.onSpacePressed: powerWin.triggerAction(powerWin.selectedIndex)

        Keys.onPressed: event => {
            const k = event.text.toUpperCase();
            if (k === "H") {
                powerWin.selectedIndex = (powerWin.selectedIndex - 1 + powerWin.actions.length) % powerWin.actions.length;
                event.accepted = true;
            } else if (event.key === Qt.Key_L && (event.modifiers & Qt.ControlModifier)) {
                powerWin.selectedIndex = (powerWin.selectedIndex + 1) % powerWin.actions.length;
                event.accepted = true;
            } else {
                for (let i = 0; i < powerWin.actions.length; i++) {
                    if (powerWin.actions[i].key === k) {
                        powerWin.triggerAction(i);
                        event.accepted = true;
                        return;
                    }
                }
            }
        }

        Rectangle {
            anchors.centerIn: parent
            width: 616
            height: 192
            radius: Theme.rXl
            color: Theme.panelBg

            opacity: powerWin.entered ? 1.0 : 0.0
            scale: powerWin.entered ? 1.0 : 0.95
            Behavior on opacity { NumberAnimation { duration: ShellState.animMs(130); easing.type: Easing.OutCubic } }
            Behavior on scale { NumberAnimation { duration: ShellState.animMs(185); easing.type: Easing.OutExpo } }

            ColumnLayout {
                anchors.fill: parent
                anchors.margins: 18
                spacing: 12

                RowLayout {
                    Layout.fillWidth: true
                    Layout.fillHeight: true
                    spacing: 10

                    Repeater {
                        model: powerWin.actions

                        delegate: Rectangle {
                            id: tile
                            required property var modelData
                            required property int index

                            readonly property bool isSelected: index === powerWin.selectedIndex
                            readonly property bool isDanger: modelData.danger
                            readonly property color activeBg: isDanger ? Theme.errorColor : Theme.primary
                            readonly property color activeFg: Theme.contrastInk(activeBg)

                            Layout.fillWidth: true
                            Layout.fillHeight: true
                            radius: isSelected ? Theme.rLg : Theme.rXl
                            color: isSelected ? activeBg : Theme.tonalLow
                            scale: tileM.pressed ? 0.94 : (isSelected ? 1.03 : 1.0)

                            Behavior on radius { NumberAnimation { duration: ShellState.animMs(150); easing.type: Easing.OutCubic } }
                            Behavior on scale { NumberAnimation { duration: ShellState.animMs(130); easing.type: Easing.OutCubic } }
                            Behavior on color { ColorAnimation { duration: ShellState.animMs(120) } }

                            ColumnLayout {
                                anchors.centerIn: parent
                                spacing: 7

                                Text {
                                    Layout.alignment: Qt.AlignHCenter
                                    text: tile.modelData.icon
                                    font.family: Theme.fontIcon
                                    font.pixelSize: 28
                                    color: tile.isSelected
                                        ? tile.activeFg
                                        : (tile.isDanger ? Theme.errorColor : Theme.fgSurface)
                                }

                                Text {
                                    Layout.alignment: Qt.AlignHCenter
                                    text: tile.modelData.label
                                    font.family: Theme.fontUi
                                    font.pixelSize: 12
                                    font.weight: tile.isSelected ? Font.Bold : Font.Medium
                                    color: tile.isSelected ? tile.activeFg : Theme.fgSurface
                                }

                                Rectangle {
                                    Layout.alignment: Qt.AlignHCenter
                                    implicitWidth: 22; implicitHeight: 18; radius: Theme.rXs
                                    color: tile.isSelected
                                        ? Qt.rgba(tile.activeFg.r, tile.activeFg.g, tile.activeFg.b, 0.20)
                                        : Theme.tonalMid
                                    Text {
                                        anchors.centerIn: parent
                                        text: tile.modelData.key
                                        font.family: Theme.fontMono
                                        font.pixelSize: 10
                                        font.bold: true
                                        color: tile.isSelected ? tile.activeFg : Theme.fgSurfaceVariant
                                    }
                                }
                            }

                            MouseArea {
                                id: tileM
                                anchors.fill: parent
                                hoverEnabled: true
                                cursorShape: Qt.PointingHandCursor
                                onEntered: powerWin.selectedIndex = tile.index
                                onClicked: powerWin.triggerAction(tile.index)
                            }
                        }
                    }
                }

                RowLayout {
                    Layout.fillWidth: true

                    Text {
                        text: I18n.t("powerFooter")
                        font.family: Theme.fontMono
                        font.pixelSize: 10
                        color: Theme.fgSurfaceVariant
                        Layout.fillWidth: true
                    }

                    Text {
                        text: I18n.t("cancelHint")
                        font.family: Theme.fontMono
                        font.pixelSize: 10
                        color: Theme.fgSurfaceVariant
                    }
                }
            }
        }
    }
}
