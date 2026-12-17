import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Wayland
import "../services"

PanelWindow {
    id: clipWin

    // Floating centered Clipboard Manager (text + image previews)
    WlrLayershell.namespace: "quickshell-glass-clipboard"
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.keyboardFocus: WlrKeyboardFocus.Exclusive
    exclusionMode: ExclusionMode.Ignore

    implicitWidth: 580
    implicitHeight: 480
    color: "transparent"

    readonly property real winScreenX: Math.round(((screen ? screen.width : 1920) - clipWin.width) / 2)
    readonly property real winScreenY: Math.round(((screen ? screen.height : 1080) - clipWin.height) / 2)

    VitrumBackdrop {
        id: clipBackdrop
        screen: clipWin.screen
        active: true
        captureWindows: true
        refreshMs: 420
        regionX: Math.max(0, clipWin.winScreenX - 44)
        regionY: Math.max(0, clipWin.winScreenY - 44)
        regionW: clipWin.width + 88
        regionH: clipWin.height + 88
    }

    property string query: ""
    property int selectedIndex: 0

    // Detect standalone or embedded HEX color codes (#RGB, #RRGGBB, #RRGGBBAA) for live swatch preview
    function extractHexColor(txt) {
        if (!txt) return "";
        const m = String(txt).trim().match(/^#([0-9a-fA-F]{6}|[0-9a-fA-F]{8}|[0-9a-fA-F]{3})$/)
            || String(txt).match(/(?:^|\s)(#[0-9a-fA-F]{6})(?:\b|$)/);
        return m ? (m[1] ? (m[1].startsWith("#") ? m[1] : ("#" + m[1])) : m[0]) : "";
    }

    readonly property var filteredItems: {
        const q = query.trim().toLowerCase();
        const items = ShellState.clipboardItems || [];
        if (q.length === 0) return items;
        return items.filter(it =>
            (it.preview && it.preview.toLowerCase().includes(q)) ||
            (it.isImage && ("image".includes(q) || "png".includes(q)))
        );
    }

    onQueryChanged: {
        selectedIndex = 0;
        if (clipList) clipList.positionViewAtBeginning();
    }

    function moveSelection(delta) {
        const count = filteredItems.length;
        if (count === 0) return;
        selectedIndex = (selectedIndex + delta + count) % count;
        clipList.positionViewAtIndex(selectedIndex, ListView.Contain);
    }

    function selectCurrent() {
        if (filteredItems.length > 0 && selectedIndex >= 0 && selectedIndex < filteredItems.length) {
            ShellState.copyClipboardItem(filteredItems[selectedIndex].id);
        }
    }

    function deleteCurrent() {
        if (filteredItems.length > 0 && selectedIndex >= 0 && selectedIndex < filteredItems.length) {
            const id = filteredItems[selectedIndex].id;
            ShellState.deleteClipboardItem(id);
            if (selectedIndex >= filteredItems.length - 1 && selectedIndex > 0) {
                selectedIndex -= 1;
            }
        }
    }

    GlassPill {
        backdrop: clipBackdrop
        screenX: clipWin.winScreenX + x
        screenY: clipWin.winScreenY + y
        refractTintAlpha: Theme.isDark ? 0.30 : 0.36
        anchors.fill: parent
        cornerRadius: 26

        ColumnLayout {
            anchors.fill: parent
            anchors.margins: 18
            spacing: 12

            // Top row: search bar + Clear All button
            RowLayout {
                Layout.fillWidth: true
                spacing: 8

                GlassPill {
                    Layout.fillWidth: true
                    implicitHeight: 48
                    cornerRadius: 24
                    active: searchInput.activeFocus

                    RowLayout {
                        anchors.fill: parent
                        anchors.leftMargin: 16
                        anchors.rightMargin: 14
                        spacing: 10

                        Text {
                            text: "󰅍"
                            font.family: Theme.fontIcon
                            font.pixelSize: 18
                            color: Theme.primary
                        }

                        TextInput {
                            id: searchInput
                            Layout.fillWidth: true
                            font.family: Theme.fontUi
                            font.pixelSize: 14
                            color: Theme.fgSurface
                            selectionColor: Theme.primaryContainer
                            selectedTextColor: Theme.fgPrimaryContainer
                            clip: true
                            focus: true

                            onTextChanged: clipWin.query = text
                            Component.onCompleted: forceActiveFocus()

                            Keys.onEscapePressed: {
                                if (text.length > 0) text = "";
                                else ShellState.closeAll();
                            }
                            Keys.onDownPressed: clipWin.moveSelection(1)
                            Keys.onUpPressed: clipWin.moveSelection(-1)
                            Keys.onTabPressed: clipWin.moveSelection(1)
                            Keys.onBacktabPressed: clipWin.moveSelection(-1)
                            Keys.onReturnPressed: clipWin.selectCurrent()
                            Keys.onEnterPressed: clipWin.selectCurrent()
                            Keys.onDeletePressed: {
                                if (text.length === 0) clipWin.deleteCurrent();
                            }
                            Keys.onPressed: event => {
                                if ((event.modifiers & Qt.ControlModifier) && event.key === Qt.Key_J) {
                                    clipWin.moveSelection(1);
                                    event.accepted = true;
                                } else if ((event.modifiers & Qt.ControlModifier) && event.key === Qt.Key_K) {
                                    clipWin.moveSelection(-1);
                                    event.accepted = true;
                                }
                            }

                            Text {
                                anchors.verticalCenter: parent.verticalCenter
                                text: I18n.t("searchClipboard")
                                font.family: Theme.fontUi
                                font.pixelSize: 14
                                color: Theme.fgSurfaceVariant
                                opacity: 0.72
                                visible: searchInput.text.length === 0
                            }
                        }

                        Text {
                            visible: searchInput.text.length === 0
                            text: clipWin.filteredItems.length + " items"
                            font.family: Theme.fontMono
                            font.pixelSize: 11
                            color: Theme.fgSurfaceVariant
                        }
                    }
                }

                // Wipe entire clipboard history
                GlassPill {
                    implicitWidth: 48
                    implicitHeight: 48
                    cornerRadius: 24
                    interactive: (ShellState.clipboardItems || []).length > 0

                    Text {
                        anchors.centerIn: parent
                        text: "󰆴"
                        font.family: Theme.fontIcon
                        font.pixelSize: 18
                        color: (ShellState.clipboardItems || []).length > 0 ? Theme.errorColor : Theme.outline
                    }

                    MouseArea {
                        anchors.fill: parent
                        enabled: (ShellState.clipboardItems || []).length > 0
                        cursorShape: Qt.PointingHandCursor
                        onClicked: ShellState.wipeClipboard()
                    }
                }
            }

            // Clipboard entries list
            ListView {
                id: clipList
                Layout.fillWidth: true
                Layout.fillHeight: true
                spacing: 7
                clip: true
                boundsBehavior: Flickable.StopAtBounds
                model: clipWin.filteredItems

                delegate: Rectangle {
                    id: rowItem
                    required property var modelData
                    required property int index

                    readonly property bool isSelected: index === clipWin.selectedIndex

                    width: ListView.view.width
                    height: modelData.isImage ? 92 : Math.max(50, previewText.implicitHeight + 24)
                    radius: 16

                    color: isSelected
                        ? Qt.rgba(Theme.primaryContainer.r, Theme.primaryContainer.g, Theme.primaryContainer.b, ShellState.liquidGlass ? 0.58 : 0.72)
                        : (rowMouse.containsMouse
                            ? Qt.rgba(Theme.surfaceContainerHigh.r, Theme.surfaceContainerHigh.g, Theme.surfaceContainerHigh.b, 0.40)
                            : Qt.rgba(Theme.surfaceContainerLow.r, Theme.surfaceContainerLow.g, Theme.surfaceContainerLow.b, 0.22))

                    border.width: isSelected ? 1 : 0
                    border.color: Qt.rgba(Theme.primary.r, Theme.primary.g, Theme.primary.b, 0.65)
                    Behavior on color { ColorAnimation { duration: 130 } }

                    MouseArea {
                        id: rowMouse
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onEntered: clipWin.selectedIndex = rowItem.index
                        onClicked: ShellState.copyClipboardItem(rowItem.modelData.id)
                    }

                    RowLayout {
                        anchors.fill: parent
                        anchors.leftMargin: 12
                        anchors.rightMargin: 12
                        spacing: 12

                        // Image preview OR live HEX color swatch OR text icon
                        Item {
                            readonly property string hexSwatch: !rowItem.modelData.isImage ? clipWin.extractHexColor(rowItem.modelData.preview) : ""
                            implicitWidth: rowItem.modelData.isImage ? 120 : 30
                            implicitHeight: rowItem.modelData.isImage ? 72 : 30

                            RoundedImage {
                                visible: rowItem.modelData.isImage && rowItem.modelData.imagePath.length > 0
                                anchors.fill: parent
                                radius: 12
                                source: rowItem.modelData.imagePath.length > 0 ? ("file://" + rowItem.modelData.imagePath) : ""
                                sourceWidth: 240
                                sourceHeight: 144
                            }

                            // Live HEX color swatch preview (#RRGGBB / #RGB)
                            Rectangle {
                                visible: !rowItem.modelData.isImage && parent.hexSwatch.length > 0
                                anchors.fill: parent
                                radius: 9
                                color: parent.hexSwatch.length > 0 ? parent.hexSwatch : "transparent"
                                border.width: 1.5
                                border.color: Qt.rgba(1, 1, 1, Theme.isDark ? 0.45 : 0.75)
                            }

                            Rectangle {
                                visible: !rowItem.modelData.isImage && parent.hexSwatch.length === 0
                                anchors.fill: parent
                                radius: 9
                                color: Qt.rgba(Theme.primary.r, Theme.primary.g, Theme.primary.b, 0.16)

                                Text {
                                    anchors.centerIn: parent
                                    text: "󰆏"
                                    font.family: Theme.fontIcon
                                    font.pixelSize: 15
                                    color: Theme.primary
                                }
                            }
                        }

                        // Text / image metadata
                        Text {
                            id: previewText
                            Layout.fillWidth: true
                            text: rowItem.modelData.isImage
                                ? (I18n.t("imageLabel") + "\n" + rowItem.modelData.preview.replace(/^\[\[ binary data\s*/i, "").replace(/\s*\]\]$/, ""))
                                : rowItem.modelData.preview
                            font.family: rowItem.modelData.isImage ? Theme.fontMono : Theme.fontUi
                            font.pixelSize: rowItem.modelData.isImage ? 11 : 13
                            color: rowItem.isSelected ? Theme.fgPrimaryContainer : Theme.fgSurface
                            wrapMode: Text.WordWrap
                            maximumLineCount: 3
                            elide: Text.ElideRight
                        }

                        // Single-entry delete button
                        GlassPill {
                            implicitWidth: 28
                            implicitHeight: 28
                            cornerRadius: 14
                            interactive: true
                            opacity: rowItem.isSelected || rowMouse.containsMouse ? 1.0 : 0.45

                            Text {
                                anchors.centerIn: parent
                                text: "󰆴"
                                font.family: Theme.fontIcon
                                font.pixelSize: 13
                                color: Theme.errorColor
                            }

                            MouseArea {
                                anchors.fill: parent
                                cursorShape: Qt.PointingHandCursor
                                onClicked: ShellState.deleteClipboardItem(rowItem.modelData.id)
                            }
                        }
                    }
                }

                // Empty state
                ColumnLayout {
                    anchors.centerIn: parent
                    visible: clipWin.filteredItems.length === 0
                    spacing: 8

                    Text {
                        Layout.alignment: Qt.AlignHCenter
                        text: "󰅍"
                        font.family: Theme.fontIcon
                        font.pixelSize: 34
                        color: Theme.outline
                    }

                    Text {
                        Layout.alignment: Qt.AlignHCenter
                        text: clipWin.query.length > 0 ? I18n.t("noMatchingItems") : I18n.t("clipboardEmpty")
                        font.family: Theme.fontUi
                        font.pixelSize: 13
                        color: Theme.fgSurfaceVariant
                    }
                }
            }

            // Footer
            RowLayout {
                Layout.fillWidth: true
                spacing: 14

                Text {
                    text: I18n.t("navHint")
                    font.family: Theme.fontMono
                    font.pixelSize: 11
                    color: Theme.fgSurfaceVariant
                }
                Text {
                    text: "↵ Copy"
                    font.family: Theme.fontMono
                    font.pixelSize: 11
                    color: Theme.fgSurfaceVariant
                }
                Text {
                    text: "Del Delete"
                    font.family: Theme.fontMono
                    font.pixelSize: 11
                    color: Theme.fgSurfaceVariant
                }
                Item { Layout.fillWidth: true }
                Text {
                    text: I18n.t("closeHint")
                    font.family: Theme.fontMono
                    font.pixelSize: 11
                    color: Theme.fgSurfaceVariant
                }
            }
        }
    }
}
