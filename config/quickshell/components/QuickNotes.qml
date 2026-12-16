import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import "../services"

PanelWindow {
    id: notesWin

    // Quick Glass Scratchpad (auto-saves to ~/.config/quickshell/notes.txt)
    WlrLayershell.namespace: "quickshell-glass-notes"
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.keyboardFocus: WlrKeyboardFocus.Exclusive
    exclusionMode: ExclusionMode.Ignore

    implicitWidth: 540
    implicitHeight: 416
    color: "transparent"

    readonly property real winScreenX: Math.round(((screen ? screen.width : 1920) - notesWin.width) / 2)
    readonly property real winScreenY: Math.round(((screen ? screen.height : 1080) - notesWin.height) / 2)

    VitrumBackdrop {
        id: notesBackdrop
        screen: notesWin.screen
        active: true
        captureWindows: true
        refreshMs: 420
        regionX: notesWin.winScreenX - 44
        regionY: notesWin.winScreenY - 44
        regionW: notesWin.width + 88
        regionH: notesWin.height + 88
    }

    property bool entered: false
    property bool copied: false
    property bool dirty: false

    FileView {
        id: notesFile
        path: Qt.resolvedUrl("../notes.txt")
        blockLoading: true
        onLoaded: {
            if (!notesWin.dirty) {
                noteEdit.text = text();
            }
        }
    }

    Timer {
        id: saveDebounce
        interval: 350
        repeat: false
        onTriggered: {
            notesFile.setText(noteEdit.text);
            notesWin.dirty = false;
        }
    }

    Timer {
        id: copyReset
        interval: 1200
        repeat: false
        onTriggered: notesWin.copied = false
    }

    Component.onCompleted: {
        const existing = notesFile.text();
        if (existing) noteEdit.text = existing;
        Qt.callLater(() => {
            entered = true;
            noteEdit.forceActiveFocus();
            noteEdit.cursorPosition = noteEdit.text.length;
        });
    }

    Component.onDestruction: {
        if (dirty) {
            notesFile.setText(noteEdit.text);
        }
    }

    FocusScope {
        anchors.fill: parent
        focus: true
        Keys.onEscapePressed: {
            if (notesWin.dirty) notesFile.setText(noteEdit.text);
            ShellState.closeAll();
        }

        GlassPill {
            backdrop: notesBackdrop
            screenX: notesWin.winScreenX + x
            screenY: notesWin.winScreenY + y
            dropShadow: true
            shadowPad: 10
            anchors.centerIn: parent
            width: 516
            height: 392
            cornerRadius: 26

            opacity: notesWin.entered ? 1.0 : 0.0
            scale: notesWin.entered ? 1.0 : 0.93

            Behavior on opacity { NumberAnimation { duration: ShellState.animMs(170); easing.type: Easing.OutCubic } }
            Behavior on scale { NumberAnimation { duration: ShellState.animMs(260); easing.type: Easing.OutBack; easing.overshoot: 0.65 } }

            ColumnLayout {
                anchors.fill: parent
                anchors.margins: 18
                spacing: 12

                // Top Header
                RowLayout {
                    Layout.fillWidth: true
                    spacing: 8

                    Text { text: "󰠮"; font.family: Theme.fontIcon; font.pixelSize: 18; color: Theme.primary }
                    Text {
                        text: I18n.t("notesTitle")
                        font.family: Theme.fontUi
                        font.pixelSize: 15
                        font.weight: Font.Bold
                        color: Theme.fgSurface
                        Layout.fillWidth: true
                    }

                    // Copy all
                    GlassPill {
                        implicitWidth: cpLbl.implicitWidth + 20
                        implicitHeight: 28
                        cornerRadius: 14
                        interactive: true
                        active: notesWin.copied

                        Text {
                            id: cpLbl
                            anchors.centerIn: parent
                            text: notesWin.copied ? ("󰄬 " + I18n.t("notesCopied")) : "󰆏 Copy"
                            font.family: Theme.fontUi
                            font.pixelSize: 11
                            font.weight: Font.Medium
                            color: notesWin.copied ? Theme.fgPrimaryContainer : Theme.fgSurface
                        }
                        MouseArea {
                            anchors.fill: parent
                            cursorShape: Qt.PointingHandCursor
                            onClicked: {
                                if (noteEdit.text.length > 0) {
                                    Quickshell.execDetached(["wl-copy", noteEdit.text]);
                                    notesWin.copied = true;
                                    copyReset.restart();
                                }
                            }
                        }
                    }

                    // Clear
                    GlassPill {
                        implicitWidth: 28; implicitHeight: 28; cornerRadius: 14; interactive: true
                        Text { anchors.centerIn: parent; text: "󰆴"; font.family: Theme.fontIcon; font.pixelSize: 14; color: Theme.errorColor }
                        MouseArea {
                            anchors.fill: parent
                            cursorShape: Qt.PointingHandCursor
                            onClicked: {
                                noteEdit.text = "";
                                notesFile.setText("");
                                notesWin.dirty = false;
                            }
                        }
                    }

                    // Close
                    GlassPill {
                        implicitWidth: 28; implicitHeight: 28; cornerRadius: 14; interactive: true
                        Text { anchors.centerIn: parent; text: "󰅖"; font.family: Theme.fontIcon; font.pixelSize: 13; color: Theme.fgSurface }
                        MouseArea {
                            anchors.fill: parent
                            cursorShape: Qt.PointingHandCursor
                            onClicked: {
                                if (notesWin.dirty) notesFile.setText(noteEdit.text);
                                ShellState.closeAll();
                            }
                        }
                    }
                }

                // Editable note surface
                Rectangle {
                    Layout.fillWidth: true
                    Layout.fillHeight: true
                    radius: 18
                    color: Qt.rgba(Theme.surfaceContainerHigh.r, Theme.surfaceContainerHigh.g, Theme.surfaceContainerHigh.b, Theme.isDark ? 0.34 : 0.44)
                    border.width: 1
                    border.color: noteEdit.activeFocus
                        ? Qt.rgba(Theme.primary.r, Theme.primary.g, Theme.primary.b, 0.55)
                        : Qt.rgba(1, 1, 1, Theme.isDark ? 0.12 : 0.34)

                    Flickable {
                        id: noteFlick
                        anchors.fill: parent
                        anchors.margins: 12
                        contentWidth: width
                        contentHeight: Math.max(height, noteEdit.paintedHeight + 20)
                        clip: true
                        boundsBehavior: Flickable.StopAtBounds

                        TextEdit {
                            id: noteEdit
                            width: noteFlick.width
                            height: Math.max(noteFlick.height, paintedHeight + 20)
                            color: Theme.fgSurface
                            selectionColor: Theme.primaryContainer
                            selectedTextColor: Theme.fgPrimaryContainer
                            font.family: Theme.fontMono
                            font.pixelSize: 13
                            wrapMode: TextEdit.Wrap
                            selectByMouse: true
                            onTextChanged: {
                                notesWin.dirty = true;
                                saveDebounce.restart();
                            }
                            Keys.onEscapePressed: {
                                if (notesWin.dirty) notesFile.setText(noteEdit.text);
                                ShellState.closeAll();
                            }

                            Text {
                                anchors.top: parent.top
                                anchors.left: parent.left
                                text: I18n.t("notesPlaceholder")
                                font.family: Theme.fontUi
                                font.pixelSize: 12
                                color: Theme.fgSurfaceVariant
                                opacity: 0.65
                                visible: noteEdit.text.length === 0
                            }
                        }
                    }
                }

                // Bottom status bar
                RowLayout {
                    Layout.fillWidth: true
                    Text {
                        text: noteEdit.text.length + " " + I18n.t("notesChars") + "  •  ~/.config/quickshell/notes.txt"
                        font.family: Theme.fontMono
                        font.pixelSize: 10
                        color: Theme.fgSurfaceVariant
                        Layout.fillWidth: true
                    }
                    Text {
                        text: notesWin.dirty ? "Saving..." : "󰄬 Saved"
                        font.family: Theme.fontMono
                        font.pixelSize: 10
                        color: notesWin.dirty ? Theme.tertiary : Theme.primary
                    }
                }
            }
        }
    }
}
