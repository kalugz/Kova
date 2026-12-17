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

    readonly property bool isSolid:  ShellState.glassMode === "solid"
    readonly property bool isLiquid: ShellState.glassMode === "prism" || ShellState.glassMode === "optical"
    readonly property color cardBg: isSolid
        ? Qt.rgba(Theme.surfaceContainerHigh.r, Theme.surfaceContainerHigh.g, Theme.surfaceContainerHigh.b, 0.90)
        : (isLiquid
            ? Qt.rgba(Theme.surfaceContainerHigh.r, Theme.surfaceContainerHigh.g, Theme.surfaceContainerHigh.b, Theme.isDark ? 0.11 : 0.18)
            : Qt.rgba(Theme.surfaceContainerHigh.r, Theme.surfaceContainerHigh.g, Theme.surfaceContainerHigh.b, Theme.isDark ? 0.26 : 0.38))
    readonly property color cardBorder: isSolid
        ? Qt.rgba(Theme.glassBorder.r, Theme.glassBorder.g, Theme.glassBorder.b, 0.50)
        : (isLiquid
            ? Qt.rgba(1, 1, 1, Theme.isDark ? 0.20 : 0.58)
            : Qt.rgba(1, 1, 1, Theme.isDark ? 0.12 : 0.42))

    implicitWidth: 640
    implicitHeight: 218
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
            refractTintAlpha: Theme.isDark ? 0.16 : 0.22
            anchors.centerIn: parent
            width: 616
            height: 196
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
                                    ? Qt.rgba(Theme.errorColor.r, Theme.errorColor.g, Theme.errorColor.b, powerWin.isSolid ? 0.32 : 0.24)
                                    : Qt.rgba(Theme.primaryContainer.r, Theme.primaryContainer.g, Theme.primaryContainer.b, powerWin.isSolid ? 0.92 : (powerWin.isLiquid ? 0.48 : 0.72)))
                                : powerWin.cardBg

                            border.width: isSelected ? 2 : 1
                            border.color: isSelected
                                ? (isDanger
                                    ? Qt.rgba(Theme.errorColor.r, Theme.errorColor.g, Theme.errorColor.b, 0.85)
                                    : Qt.rgba(Theme.primary.r, Theme.primary.g, Theme.primary.b, 0.80))
                                : powerWin.cardBorder

                            scale: isSelected ? 1.04 : 1.0
                            Behavior on scale { NumberAnimation { duration: 180; easing.type: Easing.OutBack } }
                            Behavior on color { ColorAnimation { duration: 160 } }
                            Behavior on border.color { ColorAnimation { duration: 160 } }

                            Rectangle {
                                visible: powerWin.isLiquid
                                anchors.fill: parent
                                radius: 20
                                gradient: Gradient {
                                    GradientStop { position: 0.0; color: Qt.rgba(1, 1, 1, tile.isSelected ? (Theme.isDark ? 0.14 : 0.38) : (Theme.isDark ? 0.08 : 0.26)) }
                                    GradientStop { position: 0.45; color: "transparent" }
                                }
                            }

                            ColumnLayout {
                                anchors.centerIn: parent
                                spacing: 7

                                Rectangle {
                                    Layout.alignment: Qt.AlignHCenter
                                    implicitWidth: 46; implicitHeight: 46; radius: 15
                                    color: tile.isSelected
                                        ? (tile.isDanger ? Theme.errorColor : Theme.primary)
                                        : (tile.isDanger
                                            ? Qt.rgba(Theme.errorColor.r, Theme.errorColor.g, Theme.errorColor.b, 0.16)
                                            : Qt.rgba(Theme.fgSurfaceVariant.r, Theme.fgSurfaceVariant.g, Theme.fgSurfaceVariant.b, 0.14))
                                    Behavior on color { ColorAnimation { duration: 160 } }

                                    Text {
                                        anchors.centerIn: parent
                                        text: tile.modelData.icon
                                        font.family: Theme.fontIcon
                                        font.pixelSize: 22
                                        color: tile.isSelected
                                            ? Theme.fgPrimary
                                            : (tile.isDanger ? Theme.errorColor : Theme.fgSurface)
                                    }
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

                                Rectangle {
                                    Layout.alignment: Qt.AlignHCenter
                                    implicitWidth: 22; implicitHeight: 18; radius: 6
                                    color: tile.isSelected
                                        ? Qt.rgba(tile.isDanger ? Theme.errorColor.r : Theme.primary.r, tile.isDanger ? Theme.errorColor.g : Theme.primary.g, tile.isDanger ? Theme.errorColor.b : Theme.primary.b, 0.24)
                                        : Qt.rgba(Theme.surfaceContainerLow.r, Theme.surfaceContainerLow.g, Theme.surfaceContainerLow.b, 0.45)
                                    border.width: 1
                                    border.color: tile.isSelected
                                        ? Qt.rgba(tile.isDanger ? Theme.errorColor.r : Theme.primary.r, tile.isDanger ? Theme.errorColor.g : Theme.primary.g, tile.isDanger ? Theme.errorColor.b : Theme.primary.b, 0.50)
                                        : powerWin.cardBorder
                                    Text {
                                        anchors.centerIn: parent
                                        text: tile.modelData.key
                                        font.family: Theme.fontMono
                                        font.pixelSize: 10
                                        font.bold: true
                                        color: tile.isSelected ? (tile.isDanger ? Theme.errorColor : Theme.primary) : Theme.fgSurfaceVariant
                                    }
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
