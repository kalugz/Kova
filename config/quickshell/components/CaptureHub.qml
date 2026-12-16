import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Wayland
import "../services"

PanelWindow {
    id: capWin

    // macOS Cmd+Shift+5 style Liquid Glass Capture, Recording & Color Picker Studio HUD
    WlrLayershell.namespace: "quickshell-glass-capture"
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.keyboardFocus: WlrKeyboardFocus.Exclusive
    exclusionMode: ExclusionMode.Ignore

    anchors {
        bottom: true
    }

    readonly property int capMarginBottom: ShellState.barPosition === "bottom" ? (ShellState.barHeight + 28) : 26
    margins {
        bottom: capMarginBottom
    }

    property bool entered: false
    property bool annotateMode: true
    property string copiedHex: ""

    implicitWidth: 660
    implicitHeight: mainCol.implicitHeight + 44
    color: "transparent"

    readonly property real winScreenX: Math.round(((screen ? screen.width : 1920) - capWin.width) / 2)
    readonly property real winScreenY: (screen ? screen.height : 1080) - capMarginBottom - capWin.height

    VitrumBackdrop {
        id: capBackdrop
        screen: capWin.screen
        active: true
        captureWindows: true
        refreshMs: 400
        regionX: capWin.winScreenX - 44
        regionY: capWin.winScreenY - 44
        regionW: capWin.width + 88
        regionH: capWin.height + 88
    }

    Component.onCompleted: Qt.callLater(() => { entered = true; })

    function triggerShot(mode) {
        const action = annotateMode ? "annotate" : "copy";
        ShellState.closeAll();
        Quickshell.execDetached([Quickshell.env("HOME") + "/.local/bin/qs-capture", mode, action]);
    }

    function triggerPicker() {
        ShellState.closeAll();
        Quickshell.execDetached([Quickshell.env("HOME") + "/.local/bin/qs-capture", "pick"]);
    }

    Timer {
        id: copyToastReset
        interval: 1200
        repeat: false
        onTriggered: capWin.copiedHex = ""
    }

    FocusScope {
        anchors.fill: parent
        focus: true
        Keys.onEscapePressed: ShellState.closeAll()

        GlassPill {
            backdrop: capBackdrop
            screenX: capWin.winScreenX + x
            screenY: capWin.winScreenY + y
            dropShadow: true
            shadowPad: 10
            anchors.horizontalCenter: parent.horizontalCenter
            anchors.bottom: parent.bottom
            anchors.bottomMargin: capWin.entered ? 6 : -18
            width: 636
            height: mainCol.implicitHeight + 28
            cornerRadius: 26

            opacity: capWin.entered ? 1.0 : 0.0
            scale: capWin.entered ? 1.0 : 0.92

            Behavior on anchors.bottomMargin { NumberAnimation { duration: ShellState.animMs(280); easing.type: Easing.OutBack; easing.overshoot: 0.7 } }
            Behavior on opacity { NumberAnimation { duration: ShellState.animMs(170); easing.type: Easing.OutCubic } }
            Behavior on scale { NumberAnimation { duration: ShellState.animMs(260); easing.type: Easing.OutBack; easing.overshoot: 0.6 } }

            ColumnLayout {
                id: mainCol
                anchors.left: parent.left
                anchors.right: parent.right
                anchors.top: parent.top
                anchors.margins: 14
                spacing: 10

                // Header: Title + Annotate/Copy switch + Close
                RowLayout {
                    Layout.fillWidth: true
                    spacing: 8

                    Text { text: "󰄀"; font.family: Theme.fontIcon; font.pixelSize: 17; color: Theme.primary }
                    Text {
                        text: I18n.t("capTitle")
                        font.family: Theme.fontUi
                        font.pixelSize: 13
                        font.weight: Font.Bold
                        color: Theme.fgSurface
                        Layout.fillWidth: true
                    }

                    // Toggle: Annotate (Satty) vs Copy Only
                    GlassPill {
                        implicitWidth: modeRow.implicitWidth + 10
                        implicitHeight: 28
                        cornerRadius: 14

                        RowLayout {
                            id: modeRow
                            anchors.centerIn: parent
                            spacing: 3

                            Rectangle {
                                implicitWidth: annLbl.implicitWidth + 14; implicitHeight: 22; radius: 11
                                color: capWin.annotateMode ? Qt.rgba(Theme.primaryContainer.r, Theme.primaryContainer.g, Theme.primaryContainer.b, 0.85) : "transparent"
                                Text { id: annLbl; anchors.centerIn: parent; text: "󰏫 " + I18n.t("capAnnotate"); font.family: Theme.fontUi; font.pixelSize: 10; font.weight: capWin.annotateMode ? Font.DemiBold : Font.Normal; color: capWin.annotateMode ? Theme.fgPrimaryContainer : Theme.fgSurfaceVariant }
                                MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: capWin.annotateMode = true }
                            }
                            Rectangle {
                                implicitWidth: cpyLbl.implicitWidth + 14; implicitHeight: 22; radius: 11
                                color: !capWin.annotateMode ? Qt.rgba(Theme.primaryContainer.r, Theme.primaryContainer.g, Theme.primaryContainer.b, 0.85) : "transparent"
                                Text { id: cpyLbl; anchors.centerIn: parent; text: "󰆏 " + I18n.t("capCopyOnly"); font.family: Theme.fontUi; font.pixelSize: 10; font.weight: !capWin.annotateMode ? Font.DemiBold : Font.Normal; color: !capWin.annotateMode ? Theme.fgPrimaryContainer : Theme.fgSurfaceVariant }
                                MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: capWin.annotateMode = false }
                            }
                        }
                    }

                    GlassPill {
                        implicitWidth: 28; implicitHeight: 28; cornerRadius: 14; interactive: true
                        Text { anchors.centerIn: parent; text: "󰅖"; font.family: Theme.fontIcon; font.pixelSize: 13; color: Theme.fgSurface }
                        MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: ShellState.closeAll() }
                    }
                }

                // Primary Action Row: Region | Window | Full | 3s Delay | Rec Screen | Rec Region | Color Picker
                RowLayout {
                    Layout.fillWidth: true
                    spacing: 7

                    Repeater {
                        model: [
                            { id: "region", icon: "󰩭", label: I18n.t("capRegion"),    col: Theme.primary },
                            { id: "window", icon: "󰖯", label: I18n.t("capWindow"),    col: Theme.primary },
                            { id: "full",   icon: "󰍹", label: I18n.t("capFull"),      col: Theme.primary },
                            { id: "delay",  icon: "󱎫", label: I18n.t("capDelay"),     col: Theme.secondary }
                        ]

                        GlassPill {
                            required property var modelData
                            Layout.fillWidth: true
                            implicitHeight: 56
                            cornerRadius: 16
                            interactive: true

                            ColumnLayout {
                                anchors.centerIn: parent
                                spacing: 3
                                Text { Layout.alignment: Qt.AlignHCenter; text: parent.parent.modelData.icon; font.family: Theme.fontIcon; font.pixelSize: 19; color: parent.parent.modelData.col }
                                Text { Layout.alignment: Qt.AlignHCenter; text: parent.parent.modelData.label; font.family: Theme.fontUi; font.pixelSize: 10; font.weight: Font.Medium; color: Theme.fgSurface }
                            }
                            MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: capWin.triggerShot(parent.modelData.id) }
                        }
                    }

                    Rectangle { implicitWidth: 1; implicitHeight: 38; color: Theme.glassBorder; opacity: 0.6 }

                    // Record Screen
                    GlassPill {
                        Layout.fillWidth: true
                        implicitHeight: 56
                        cornerRadius: 16
                        interactive: true
                        active: RecorderService.isRecording

                        ColumnLayout {
                            anchors.centerIn: parent
                            spacing: 3
                            Text { Layout.alignment: Qt.AlignHCenter; text: RecorderService.isRecording ? "󰓛" : "󰑊"; font.family: Theme.fontIcon; font.pixelSize: 19; color: Theme.errorColor }
                            Text { Layout.alignment: Qt.AlignHCenter; text: RecorderService.isRecording ? RecorderService.formattedTime : I18n.t("capRecScreen"); font.family: Theme.fontUi; font.pixelSize: 10; font.weight: Font.Medium; color: RecorderService.isRecording ? Theme.errorColor : Theme.fgSurface }
                        }
                        MouseArea {
                            anchors.fill: parent; cursorShape: Qt.PointingHandCursor
                            onClicked: {
                                ShellState.closeAll();
                                if (RecorderService.isRecording) RecorderService.stop();
                                else RecorderService.startScreen();
                            }
                        }
                    }

                    // Record Region
                    GlassPill {
                        visible: !RecorderService.isRecording
                        Layout.fillWidth: true
                        implicitHeight: 56
                        cornerRadius: 16
                        interactive: true

                        ColumnLayout {
                            anchors.centerIn: parent
                            spacing: 3
                            Text { Layout.alignment: Qt.AlignHCenter; text: "󰻃"; font.family: Theme.fontIcon; font.pixelSize: 19; color: Theme.errorColor }
                            Text { Layout.alignment: Qt.AlignHCenter; text: I18n.t("capRecRegion"); font.family: Theme.fontUi; font.pixelSize: 10; font.weight: Font.Medium; color: Theme.fgSurface }
                        }
                        MouseArea {
                            anchors.fill: parent; cursorShape: Qt.PointingHandCursor
                            onClicked: { ShellState.closeAll(); RecorderService.startRegion(); }
                        }
                    }

                    // Color Picker (hyprpicker)
                    GlassPill {
                        Layout.fillWidth: true
                        implicitHeight: 56
                        cornerRadius: 16
                        interactive: true

                        ColumnLayout {
                            anchors.centerIn: parent
                            spacing: 3
                            Text { Layout.alignment: Qt.AlignHCenter; text: "󰈊"; font.family: Theme.fontIcon; font.pixelSize: 19; color: Theme.tertiary }
                            Text { Layout.alignment: Qt.AlignHCenter; text: I18n.t("capPickColor"); font.family: Theme.fontUi; font.pixelSize: 10; font.weight: Font.Medium; color: Theme.fgSurface }
                        }
                        MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: capWin.triggerPicker() }
                    }
                }

                // Recent Picked HEX Swatches Strip (auto-appears once user picks colors)
                RowLayout {
                    visible: ShellState.recentColors.length > 0
                    Layout.fillWidth: true
                    spacing: 6

                    Text {
                        text: I18n.t("capRecentColors")
                        font.family: Theme.fontUi
                        font.pixelSize: 10
                        font.weight: Font.Medium
                        color: Theme.fgSurfaceVariant
                    }

                    Repeater {
                        model: ShellState.recentColors

                        Rectangle {
                            id: swChip
                            required property string modelData
                            implicitWidth: swRow.implicitWidth + 14
                            implicitHeight: 24
                            radius: 12
                            color: Qt.rgba(Theme.surfaceContainerHigh.r, Theme.surfaceContainerHigh.g, Theme.surfaceContainerHigh.b, 0.45)
                            border.width: 1
                            border.color: capWin.copiedHex === modelData ? Theme.primary : Qt.rgba(1, 1, 1, 0.16)

                            RowLayout {
                                id: swRow
                                anchors.centerIn: parent
                                spacing: 5
                                Rectangle {
                                    width: 12; height: 12; radius: 6
                                    color: swChip.modelData
                                    border.width: 1
                                    border.color: Qt.rgba(1, 1, 1, 0.45)
                                }
                                Text {
                                    text: capWin.copiedHex === swChip.modelData ? I18n.t("notesCopied") : swChip.modelData
                                    font.family: Theme.fontMono
                                    font.pixelSize: 10
                                    color: capWin.copiedHex === swChip.modelData ? Theme.primary : Theme.fgSurface
                                }
                            }

                            MouseArea {
                                anchors.fill: parent
                                cursorShape: Qt.PointingHandCursor
                                onClicked: {
                                    Quickshell.execDetached(["wl-copy", swChip.modelData]);
                                    capWin.copiedHex = swChip.modelData;
                                    copyToastReset.restart();
                                }
                            }
                        }
                    }

                    Item { Layout.fillWidth: true }
                }
            }
        }
    }
}
