import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Wayland
import "../services"

PanelWindow {
    id: powerWin

    // Centered Power Menu in Liquid Glass style (with native Hyprland dim_around)
    WlrLayershell.namespace: "quickshell-glass-power"
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.keyboardFocus: WlrKeyboardFocus.Exclusive
    exclusionMode: ExclusionMode.Ignore

    implicitWidth: 620
    implicitHeight: 204
    color: "transparent"

    readonly property real winScreenX: Math.round(((screen ? screen.width : 1920) - powerWin.width) / 2)
    readonly property real winScreenY: Math.round(((screen ? screen.height : 1080) - powerWin.height) / 2)

    VitrumBackdrop {
        id: powerBackdrop
        screen: powerWin.screen
        active: true
        captureWindows: true
        refreshMs: 500
        regionX: powerWin.winScreenX - 44
        regionY: powerWin.winScreenY - 44
        regionW: powerWin.width + 88
        regionH: powerWin.height + 88
    }

    property int selectedIndex: 0
    property bool entered: false

    readonly property var actions: [
        { key: "L", icon: "󰌾", label: I18n.t("lock"),     danger: false, cmd: null, action: "lock" },
        { key: "S", icon: "󰒲", label: I18n.t("suspend"),  danger: false, cmd: ["systemctl", "suspend"] },
        { key: "E", icon: "󰍃", label: I18n.t("logout"),   danger: false, cmd: ["hyprctl", "dispatch", "hl.dsp.exit()"] },
        { key: "R", icon: "󰜉", label: I18n.t("reboot"),   danger: false, cmd: ["systemctl", "reboot"] },
        { key: "P", icon: "󰐥", label: I18n.t("shutdown"), danger: true,  cmd: ["systemctl", "poweroff"] }
    ]

    function triggerAction(idx) {
        if (idx < 0 || idx >= actions.length) return;
        const act = actions[idx];
        ShellState.closeAll();
        if (act.action === "lock") {
            ShellState.lockScreen();
        } else if (act.cmd) {
            Quickshell.execDetached(act.cmd);
        }
    }

    Component.onCompleted: {
        Qt.callLater(() => { entered = true; });
    }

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
            } else if (k === "L" && (event.modifiers & Qt.ControlModifier)) {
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

        GlassPill {
            backdrop: powerBackdrop
            screenX: powerWin.winScreenX + x
            screenY: powerWin.winScreenY + y
            dropShadow: true
            shadowPad: 10
            refractTintAlpha: Theme.isDark ? 0.26 : 0.34
            anchors.centerIn: parent
            width: 596
            height: 184
            cornerRadius: 28

            opacity: powerWin.entered ? 1.0 : 0.0
            scale: powerWin.entered ? 1.0 : 0.90

            Behavior on opacity { NumberAnimation { duration: ShellState.animMs(170); easing.type: Easing.OutCubic } }
            Behavior on scale { NumberAnimation { duration: ShellState.animMs(280); easing.type: Easing.OutBack; easing.overshoot: 0.75 } }

            ColumnLayout {
                anchors.fill: parent
                anchors.margins: 18
                spacing: 12

                // Power action tiles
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

                            Layout.fillWidth: true
                            Layout.fillHeight: true
                            radius: 20

                            color: isSelected
                                ? (isDanger
                                    ? Qt.rgba(Theme.errorColor.r, Theme.errorColor.g, Theme.errorColor.b, 0.28)
                                    : Qt.rgba(Theme.primaryContainer.r, Theme.primaryContainer.g, Theme.primaryContainer.b, ShellState.liquidGlass ? 0.58 : 0.72))
                                : Qt.rgba(Theme.surfaceContainerHigh.r, Theme.surfaceContainerHigh.g, Theme.surfaceContainerHigh.b, 0.24)

                            border.width: isSelected ? 1.5 : 1
                            border.color: isSelected
                                ? (isDanger
                                    ? Qt.rgba(Theme.errorColor.r, Theme.errorColor.g, Theme.errorColor.b, 0.85)
                                    : Qt.rgba(Theme.primary.r, Theme.primary.g, Theme.primary.b, 0.80))
                                : Qt.rgba(1, 1, 1, Theme.isDark ? 0.12 : 0.35)

                            scale: isSelected ? 1.04 : 1.0
                            Behavior on scale { NumberAnimation { duration: 180; easing.type: Easing.OutBack } }
                            Behavior on color { ColorAnimation { duration: 160 } }
                            Behavior on border.color { ColorAnimation { duration: 160 } }

                            ColumnLayout {
                                anchors.centerIn: parent
                                spacing: 8

                                Text {
                                    Layout.alignment: Qt.AlignHCenter
                                    text: tile.modelData.icon
                                    font.family: Theme.fontIcon
                                    font.pixelSize: 28
                                    color: tile.isDanger
                                        ? Theme.errorColor
                                        : (tile.isSelected ? Theme.primary : Theme.fgSurface)
                                }

                                Text {
                                    Layout.alignment: Qt.AlignHCenter
                                    text: tile.modelData.label
                                    font.family: Theme.fontUi
                                    font.pixelSize: 12
                                    font.weight: tile.isSelected ? Font.DemiBold : Font.Medium
                                    color: tile.isDanger && tile.isSelected
                                        ? Theme.errorColor
                                        : (tile.isSelected ? Theme.fgPrimaryContainer : Theme.fgSurface)
                                }

                                Text {
                                    Layout.alignment: Qt.AlignHCenter
                                    text: "[" + tile.modelData.key + "]"
                                    font.family: Theme.fontMono
                                    font.pixelSize: 10
                                    color: Theme.fgSurfaceVariant
                                    opacity: tile.isSelected ? 0.95 : 0.55
                                }
                            }

                            MouseArea {
                                anchors.fill: parent
                                hoverEnabled: true
                                cursorShape: Qt.PointingHandCursor
                                onEntered: powerWin.selectedIndex = tile.index
                                onClicked: powerWin.triggerAction(tile.index)
                            }
                        }
                    }
                }

                // Subtle footer hints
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
