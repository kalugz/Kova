import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Wayland
import "../services"

PanelWindow {
    id: capWin

    // Kova Capture, Screen Recording & Color Picker Studio HUD — Pure M3 Expressive Tonal
    WlrLayershell.namespace: "quickshell-glass-capture"
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.keyboardFocus: WlrKeyboardFocus.Exclusive
    exclusionMode: ExclusionMode.Ignore

    anchors {
        bottom: true
    }

    readonly property int capMarginBottom: ShellState.barPosition === "bottom" ? (ShellState.barHeight + 24) : 24
    margins {
        bottom: capMarginBottom
    }

    property bool entered: false
    property bool annotateMode: true
    property string copiedHex: ""

    implicitWidth: 656
    implicitHeight: mainCol.implicitHeight + 36
    color: "transparent"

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

    function triggerTool(mode) {
        ShellState.closeAll();
        Quickshell.execDetached([Quickshell.env("HOME") + "/.local/bin/qs-capture", mode]);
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

        Rectangle {
            anchors.horizontalCenter: parent.horizontalCenter
            anchors.bottom: parent.bottom
            anchors.bottomMargin: capWin.entered ? 4 : -14
            width: 636
            height: mainCol.implicitHeight + 28
            radius: Theme.rXl
            color: Theme.panelBg

            opacity: capWin.entered ? 1.0 : 0.0
            scale: capWin.entered ? 1.0 : 0.95

            Behavior on anchors.bottomMargin { NumberAnimation { duration: ShellState.animMs(190); easing.type: Easing.OutExpo } }
            Behavior on opacity { NumberAnimation { duration: ShellState.animMs(130); easing.type: Easing.OutCubic } }
            Behavior on scale { NumberAnimation { duration: ShellState.animMs(190); easing.type: Easing.OutExpo } }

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

                    SegmentedControl {
                        Layout.fillWidth: false
                        implicitWidth: 204
                        compact: true
                        model: [
                            { id: true,  icon: "󰏫", label: I18n.t("capAnnotate") },
                            { id: false, icon: "󰆏", label: I18n.t("capCopyOnly") }
                        ]
                        currentValue: capWin.annotateMode
                        onSelected: v => { capWin.annotateMode = v; }
                    }

                    Rectangle {
                        implicitWidth: 30; implicitHeight: 30; radius: 15
                        color: capClsM.containsMouse ? Theme.tonalHover : Theme.tonalMid
                        Text { anchors.centerIn: parent; text: "󰅖"; font.family: Theme.fontIcon; font.pixelSize: 13; color: Theme.fgSurface }
                        MouseArea { id: capClsM; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: ShellState.closeAll() }
                    }
                }

                // Primary Action Row: Region | Window | Full | 3s Delay | Rec Screen | Rec Region | Color Picker
                RowLayout {
                    Layout.fillWidth: true
                    spacing: 7

                    Repeater {
                        model: [
                            { id: "region", icon: "󰩭", label: I18n.t("capRegion"), col: Theme.primary },
                            { id: "window", icon: "󰖯", label: I18n.t("capWindow"), col: Theme.primary },
                            { id: "full",   icon: "󰍹", label: I18n.t("capFull"),   col: Theme.primary },
                            { id: "delay",  icon: "󱎫", label: I18n.t("capDelay"),  col: Theme.secondary }
                        ]

                        Rectangle {
                            id: shotBtn
                            required property var modelData
                            Layout.fillWidth: true
                            implicitHeight: 56
                            radius: Theme.rMd
                            color: shotM.containsMouse ? Theme.tonalHover : Theme.tonalLow
                            scale: shotM.pressed ? 0.94 : 1.0
                            Behavior on color { ColorAnimation { duration: ShellState.animMs(100) } }
                            Behavior on scale { NumberAnimation { duration: ShellState.animMs(90) } }

                            ColumnLayout {
                                anchors.centerIn: parent
                                spacing: 3
                                Text { Layout.alignment: Qt.AlignHCenter; text: shotBtn.modelData.icon; font.family: Theme.fontIcon; font.pixelSize: 19; color: shotBtn.modelData.col }
                                Text { Layout.alignment: Qt.AlignHCenter; text: shotBtn.modelData.label; font.family: Theme.fontUi; font.pixelSize: 10; font.weight: Font.Medium; color: Theme.fgSurface }
                            }
                            MouseArea { id: shotM; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: capWin.triggerShot(shotBtn.modelData.id) }
                        }
                    }

                    Rectangle { implicitWidth: 1; implicitHeight: 34; color: Theme.tonalHigh }

                    // Record Screen
                    Rectangle {
                        Layout.fillWidth: true
                        implicitHeight: 56
                        radius: Theme.rMd
                        color: RecorderService.isRecording
                            ? Theme.errorColor
                            : (recScrM.containsMouse ? Theme.tonalHover : Theme.tonalLow)
                        scale: recScrM.pressed ? 0.94 : 1.0
                        Behavior on color { ColorAnimation { duration: ShellState.animMs(100) } }
                        Behavior on scale { NumberAnimation { duration: ShellState.animMs(90) } }

                        ColumnLayout {
                            anchors.centerIn: parent
                            spacing: 3
                            Text {
                                Layout.alignment: Qt.AlignHCenter
                                text: RecorderService.isRecording ? "󰓛" : "󰑊"
                                font.family: Theme.fontIcon; font.pixelSize: 19
                                color: RecorderService.isRecording ? Theme.contrastInk(Theme.errorColor) : Theme.errorColor
                            }
                            Text {
                                Layout.alignment: Qt.AlignHCenter
                                text: RecorderService.isRecording ? RecorderService.formattedTime : I18n.t("capRecScreen")
                                font.family: Theme.fontUi; font.pixelSize: 10; font.weight: Font.Medium
                                color: RecorderService.isRecording ? Theme.contrastInk(Theme.errorColor) : Theme.fgSurface
                            }
                        }
                        MouseArea {
                            id: recScrM; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor
                            onClicked: {
                                ShellState.closeAll();
                                if (RecorderService.isRecording) RecorderService.stop();
                                else RecorderService.startScreen();
                            }
                        }
                    }

                    // Record Region
                    Rectangle {
                        visible: !RecorderService.isRecording
                        Layout.fillWidth: true
                        implicitHeight: 56
                        radius: Theme.rMd
                        color: recRegM.containsMouse ? Theme.tonalHover : Theme.tonalLow
                        scale: recRegM.pressed ? 0.94 : 1.0
                        Behavior on color { ColorAnimation { duration: ShellState.animMs(100) } }
                        Behavior on scale { NumberAnimation { duration: ShellState.animMs(90) } }

                        ColumnLayout {
                            anchors.centerIn: parent
                            spacing: 3
                            Text { Layout.alignment: Qt.AlignHCenter; text: "󰻃"; font.family: Theme.fontIcon; font.pixelSize: 19; color: Theme.errorColor }
                            Text { Layout.alignment: Qt.AlignHCenter; text: I18n.t("capRecRegion"); font.family: Theme.fontUi; font.pixelSize: 10; font.weight: Font.Medium; color: Theme.fgSurface }
                        }
                        MouseArea {
                            id: recRegM; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor
                            onClicked: { ShellState.closeAll(); RecorderService.startRegion(); }
                        }
                    }

                    // Color Picker (hyprpicker)
                    Rectangle {
                        Layout.fillWidth: true
                        implicitHeight: 56
                        radius: Theme.rMd
                        color: pickM.containsMouse ? Theme.tonalHover : Theme.tonalLow
                        scale: pickM.pressed ? 0.94 : 1.0
                        Behavior on color { ColorAnimation { duration: ShellState.animMs(100) } }
                        Behavior on scale { NumberAnimation { duration: ShellState.animMs(90) } }

                        ColumnLayout {
                            anchors.centerIn: parent
                            spacing: 3
                            Text { Layout.alignment: Qt.AlignHCenter; text: "󰈊"; font.family: Theme.fontIcon; font.pixelSize: 19; color: Theme.tertiary }
                            Text { Layout.alignment: Qt.AlignHCenter; text: I18n.t("capPickColor"); font.family: Theme.fontUi; font.pixelSize: 10; font.weight: Font.Medium; color: Theme.fgSurface }
                        }
                        MouseArea { id: pickM; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: capWin.triggerPicker() }
                    }
                }

                // Smart Capture Tools Strip: OCR Text | Scan QR | Pin-to-Screen | Optical Loupe
                RowLayout {
                    Layout.fillWidth: true
                    spacing: 7

                    // OCR Text Extractor (tesseract)
                    Rectangle {
                        Layout.fillWidth: true
                        implicitHeight: 36
                        radius: Theme.rMd
                        color: ocrM.containsMouse ? Theme.tonalHover : Theme.tonalLow
                        scale: ocrM.pressed ? 0.96 : 1.0
                        Behavior on color { ColorAnimation { duration: ShellState.animMs(100) } }
                        Behavior on scale { NumberAnimation { duration: ShellState.animMs(90) } }

                        RowLayout {
                            anchors.centerIn: parent
                            spacing: 6
                            Text { text: "󰦨"; font.family: Theme.fontIcon; font.pixelSize: 15; color: Theme.primary }
                            Text { text: I18n.t("capOcr"); font.family: Theme.fontUi; font.pixelSize: 11; font.weight: Font.Medium; color: Theme.fgSurface }
                        }
                        MouseArea { id: ocrM; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: capWin.triggerTool("ocr") }
                    }

                    // QR / Barcode Scanner (zbarimg)
                    Rectangle {
                        Layout.fillWidth: true
                        implicitHeight: 36
                        radius: Theme.rMd
                        color: qrM.containsMouse ? Theme.tonalHover : Theme.tonalLow
                        scale: qrM.pressed ? 0.96 : 1.0
                        Behavior on color { ColorAnimation { duration: ShellState.animMs(100) } }
                        Behavior on scale { NumberAnimation { duration: ShellState.animMs(90) } }

                        RowLayout {
                            anchors.centerIn: parent
                            spacing: 6
                            Text { text: "󰐲"; font.family: Theme.fontIcon; font.pixelSize: 15; color: Theme.secondary }
                            Text { text: I18n.t("capQr"); font.family: Theme.fontUi; font.pixelSize: 11; font.weight: Font.Medium; color: Theme.fgSurface }
                        }
                        MouseArea { id: qrM; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: capWin.triggerTool("qr") }
                    }

                    // Pin Region Always-On-Top (or Unpin if active)
                    Rectangle {
                        Layout.fillWidth: true
                        implicitHeight: 36
                        radius: Theme.rMd
                        color: ShellState.pinnedCapturePath.length > 0
                            ? Theme.primaryContainer
                            : (pinM.containsMouse ? Theme.tonalHover : Theme.tonalLow)
                        scale: pinM.pressed ? 0.96 : 1.0
                        Behavior on color { ColorAnimation { duration: ShellState.animMs(100) } }
                        Behavior on scale { NumberAnimation { duration: ShellState.animMs(90) } }

                        RowLayout {
                            anchors.centerIn: parent
                            spacing: 6
                            Text {
                                text: ShellState.pinnedCapturePath.length > 0 ? "󰐄" : "󰐃"
                                font.family: Theme.fontIcon; font.pixelSize: 15
                                color: ShellState.pinnedCapturePath.length > 0 ? Theme.fgPrimaryContainer : Theme.tertiary
                            }
                            Text {
                                text: ShellState.pinnedCapturePath.length > 0 ? I18n.t("capUnpin") : I18n.t("capPin")
                                font.family: Theme.fontUi; font.pixelSize: 11; font.weight: Font.Medium
                                color: ShellState.pinnedCapturePath.length > 0 ? Theme.fgPrimaryContainer : Theme.fgSurface
                            }
                        }
                        MouseArea {
                            id: pinM; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor
                            onClicked: {
                                if (ShellState.pinnedCapturePath.length > 0) {
                                    ShellState.unpinCapture();
                                    ShellState.closeAll();
                                } else {
                                    capWin.triggerTool("pin");
                                }
                            }
                        }
                    }

                    // Quick Launch Optical Loupe (2x-12x Magnifier)
                    Rectangle {
                        Layout.fillWidth: true
                        implicitHeight: 36
                        radius: Theme.rMd
                        color: lpM.containsMouse ? Theme.tonalHover : Theme.tonalLow
                        scale: lpM.pressed ? 0.96 : 1.0
                        Behavior on color { ColorAnimation { duration: ShellState.animMs(100) } }
                        Behavior on scale { NumberAnimation { duration: ShellState.animMs(90) } }

                        RowLayout {
                            anchors.centerIn: parent
                            spacing: 6
                            Text { text: "󰍉"; font.family: Theme.fontIcon; font.pixelSize: 15; color: Theme.primary }
                            Text { text: I18n.t("capLoupe"); font.family: Theme.fontUi; font.pixelSize: 11; font.weight: Font.Medium; color: Theme.fgSurface }
                        }
                        MouseArea { id: lpM; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: ShellState.toggleOpticalLoupe() }
                    }
                }

                // Recent Picked HEX Swatches Strip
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
                            radius: Theme.rSm
                            color: capWin.copiedHex === modelData ? Theme.primaryContainer : Theme.tonalMid

                            RowLayout {
                                id: swRow
                                anchors.centerIn: parent
                                spacing: 5
                                Rectangle {
                                    width: 12; height: 12; radius: 6
                                    color: swChip.modelData
                                }
                                Text {
                                    text: capWin.copiedHex === swChip.modelData ? I18n.t("notesCopied") : swChip.modelData
                                    font.family: Theme.fontMono
                                    font.pixelSize: 10
                                    font.bold: capWin.copiedHex === swChip.modelData
                                    color: capWin.copiedHex === swChip.modelData ? Theme.fgPrimaryContainer : Theme.fgSurface
                                }
                            }

                            MouseArea {
                                anchors.fill: parent
                                cursorShape: Qt.PointingHandCursor
                                onClicked: {
                                    Quickshell.execDetached(["wl-copy", "--", swChip.modelData]);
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
