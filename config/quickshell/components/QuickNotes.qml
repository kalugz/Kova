import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import "../services"

PanelWindow {
    id: notesWin

    // Kova Quick Scratchpad (auto-saves to ~/.config/quickshell/notes.txt)
    WlrLayershell.namespace: "quickshell-glass-notes"
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.keyboardFocus: WlrKeyboardFocus.Exclusive
    exclusionMode: ExclusionMode.Ignore

    implicitWidth: 532
    implicitHeight: 408
    color: "transparent"

    property bool entered: false
    property bool copied: false
    property bool dirty: false

    FileView {
        id: notesFile
        path: Qt.resolvedUrl("../notes.txt")
        blockLoading: true
        onLoaded: {
            if (!notesWin.dirty) noteEdit.text = text();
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
        if (dirty) notesFile.setText(noteEdit.text);
    }

    FocusScope {
        anchors.fill: parent
        focus: true
        Keys.onEscapePressed: {
            if (notesWin.dirty) notesFile.setText(noteEdit.text);
            ShellState.closeAll();
        }

        Rectangle {
            anchors.centerIn: parent
            width: 516
            height: 392
            radius: Theme.rXl
            color: Theme.panelBg

            opacity: notesWin.entered ? 1.0 : 0.0
            scale: notesWin.entered ? 1.0 : 0.95
            Behavior on opacity { NumberAnimation { duration: ShellState.animMs(130); easing.type: Easing.OutCubic } }
            Behavior on scale { NumberAnimation { duration: ShellState.animMs(180); easing.type: Easing.OutExpo } }

            ColumnLayout {
                anchors.fill: parent
                anchors.margins: 18
                spacing: 12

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

                    Rectangle {
                        implicitWidth: cpRow.implicitWidth + 20
                        implicitHeight: 30
                        radius: Theme.rSm
                        color: notesWin.copied
                            ? Theme.primary
                            : (cpNoteM.containsMouse ? Theme.tonalHover : Theme.tonalMid)
                        Behavior on color { ColorAnimation { duration: ShellState.animMs(100) } }

                        RowLayout {
                            id: cpRow
                            anchors.centerIn: parent
                            spacing: 5
                            Text {
                                text: notesWin.copied ? "󰄬" : "󰆏"
                                font.family: Theme.fontIcon; font.pixelSize: 12
                                color: notesWin.copied ? Theme.contrastInk(Theme.primary) : Theme.fgSurface
                            }
                            Text {
                                text: notesWin.copied ? I18n.t("notesCopied") : "Copy"
                                font.family: Theme.fontUi; font.pixelSize: 11; font.weight: Font.DemiBold
                                color: notesWin.copied ? Theme.contrastInk(Theme.primary) : Theme.fgSurface
                            }
                        }
                        MouseArea {
                            id: cpNoteM; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor
                            onClicked: {
                                if (noteEdit.text.length > 0) {
                                    Quickshell.execDetached(["wl-copy", noteEdit.text]);
                                    notesWin.copied = true;
                                    copyReset.restart();
                                }
                            }
                        }
                    }

                    Rectangle {
                        implicitWidth: 30; implicitHeight: 30; radius: 15
                        color: clrNoteM.containsMouse ? Qt.rgba(Theme.errorColor.r, Theme.errorColor.g, Theme.errorColor.b, 0.22) : Theme.tonalMid
                        Text { anchors.centerIn: parent; text: "󰆴"; font.family: Theme.fontIcon; font.pixelSize: 14; color: Theme.errorColor }
                        MouseArea {
                            id: clrNoteM; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor
                            onClicked: {
                                noteEdit.text = "";
                                notesFile.setText("");
                                notesWin.dirty = false;
                            }
                        }
                    }

                    Rectangle {
                        implicitWidth: 30; implicitHeight: 30; radius: 15
                        color: clsNoteM.containsMouse ? Theme.tonalHover : Theme.tonalMid
                        Text { anchors.centerIn: parent; text: "󰅖"; font.family: Theme.fontIcon; font.pixelSize: 13; color: Theme.fgSurface }
                        MouseArea {
                            id: clsNoteM; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor
                            onClicked: {
                                if (notesWin.dirty) notesFile.setText(noteEdit.text);
                                ShellState.closeAll();
                            }
                        }
                    }
                }

                Rectangle {
                    Layout.fillWidth: true
                    Layout.fillHeight: true
                    radius: Theme.rMd
                    color: Theme.tonalLow
                    border.width: noteEdit.activeFocus ? 2 : 0
                    border.color: Theme.primary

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

                RowLayout {
                    Layout.fillWidth: true
                    Text {
                        text: noteEdit.text.length + " " + I18n.t("notesChars") + "  •  ~/.config/quickshell/notes.txt"
                        font.family: Theme.fontMono
                        font.pixelSize: 10
                        color: Theme.fgSurfaceVariant
                        Layout.fillWidth: true
                    }
                    RowLayout {
                        spacing: 4
                        Text {
                            visible: !notesWin.dirty
                            text: "󰄬"
                            font.family: Theme.fontIcon; font.pixelSize: 11; color: Theme.primary
                        }
                        Text {
                            text: notesWin.dirty ? "Saving..." : "Saved"
                            font.family: Theme.fontMono
                            font.pixelSize: 10
                            color: notesWin.dirty ? Theme.tertiary : Theme.primary
                        }
                    }
                }
            }
        }
    }
}
