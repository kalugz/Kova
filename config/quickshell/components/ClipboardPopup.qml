import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Wayland
import "../services"

PanelWindow {
    id: clipWin

    // Kova Clipboard Manager (text + image previews + live HEX color swatches)
    WlrLayershell.namespace: "quickshell-glass-clipboard"
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.keyboardFocus: WlrKeyboardFocus.Exclusive
    exclusionMode: ExclusionMode.Ignore

    implicitWidth: 580
    implicitHeight: 480
    color: "transparent"

    property string query: ""
    property int selectedIndex: 0
    property bool entered: false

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

    Component.onCompleted: Qt.callLater(() => { entered = true; })

    Rectangle {
        anchors.fill: parent
        radius: Theme.rXl
        color: Theme.panelBg
        opacity: clipWin.entered ? 1.0 : 0.0
        scale: clipWin.entered ? 1.0 : 0.96
        Behavior on opacity { NumberAnimation { duration: ShellState.animMs(130); easing.type: Easing.OutCubic } }
        Behavior on scale { NumberAnimation { duration: ShellState.animMs(180); easing.type: Easing.OutExpo } }

        ColumnLayout {
            anchors.fill: parent
            anchors.margins: 18
            spacing: 12

            // Top row: Search field + Wipe All
            RowLayout {
                Layout.fillWidth: true
                spacing: 8

                Rectangle {
                    Layout.fillWidth: true
                    implicitHeight: 46
                    radius: Theme.rLg
                    color: Theme.tonalMid
                    border.width: searchInput.activeFocus ? 2 : 0
                    border.color: Theme.primary

                    RowLayout {
                        anchors.fill: parent
                        anchors.leftMargin: 15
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
                                opacity: 0.70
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

                Rectangle {
                    implicitWidth: 46
                    implicitHeight: 46
                    radius: Theme.rLg
                    color: wipeM.containsMouse && wipeM.enabled
                        ? Qt.rgba(Theme.errorColor.r, Theme.errorColor.g, Theme.errorColor.b, 0.22)
                        : Theme.tonalMid
                    Behavior on color { ColorAnimation { duration: ShellState.animMs(100) } }

                    Text {
                        anchors.centerIn: parent
                        text: "󰆴"
                        font.family: Theme.fontIcon
                        font.pixelSize: 18
                        color: (ShellState.clipboardItems || []).length > 0 ? Theme.errorColor : Theme.outline
                    }

                    MouseArea {
                        id: wipeM
                        anchors.fill: parent
                        hoverEnabled: true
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
                spacing: 6
                clip: true
                boundsBehavior: Flickable.StopAtBounds
                model: clipWin.filteredItems

                delegate: Rectangle {
                    id: rowItem
                    required property var modelData
                    required property int index

                    readonly property bool isSelected: index === clipWin.selectedIndex

                    width: ListView.view.width
                    height: modelData.isImage ? 92 : Math.max(48, previewText.implicitHeight + 22)
                    radius: Theme.rMd

                    color: isSelected
                        ? Theme.primaryContainer
                        : (rowMouse.containsMouse ? Theme.tonalHover : Theme.tonalLow)
                    Behavior on color { ColorAnimation { duration: ShellState.animMs(100) } }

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

                        // Image preview OR live HEX color swatch OR clean glyph (no boxed icon slop)
                        Item {
                            readonly property string hexSwatch: !rowItem.modelData.isImage ? clipWin.extractHexColor(rowItem.modelData.preview) : ""
                            implicitWidth: rowItem.modelData.isImage ? 120 : 24
                            implicitHeight: rowItem.modelData.isImage ? 72 : 24

                            RoundedImage {
                                visible: rowItem.modelData.isImage && rowItem.modelData.imagePath.length > 0
                                anchors.fill: parent
                                radius: Theme.rSm
                                source: rowItem.modelData.imagePath.length > 0 ? ("file://" + rowItem.modelData.imagePath) : ""
                                sourceWidth: 240
                                sourceHeight: 144
                            }

                            Rectangle {
                                visible: !rowItem.modelData.isImage && parent.hexSwatch.length > 0
                                anchors.fill: parent
                                radius: Theme.rXs
                                color: parent.hexSwatch.length > 0 ? parent.hexSwatch : "transparent"
                            }

                            Text {
                                visible: !rowItem.modelData.isImage && parent.hexSwatch.length === 0
                                anchors.centerIn: parent
                                text: "󰆏"
                                font.family: Theme.fontIcon
                                font.pixelSize: 16
                                color: rowItem.isSelected ? Theme.fgPrimaryContainer : Theme.primary
                            }
                        }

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

                        Rectangle {
                            implicitWidth: 28
                            implicitHeight: 28
                            radius: 14
                            color: delM.containsMouse
                                ? Qt.rgba(Theme.errorColor.r, Theme.errorColor.g, Theme.errorColor.b, 0.24)
                                : "transparent"
                            opacity: rowItem.isSelected || rowMouse.containsMouse ? 1.0 : 0.45

                            Text {
                                anchors.centerIn: parent
                                text: "󰆴"
                                font.family: Theme.fontIcon
                                font.pixelSize: 13
                                color: Theme.errorColor
                            }

                            MouseArea {
                                id: delM
                                anchors.fill: parent
                                hoverEnabled: true
                                cursorShape: Qt.PointingHandCursor
                                onClicked: ShellState.deleteClipboardItem(rowItem.modelData.id)
                            }
                        }
                    }
                }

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

            RowLayout {
                Layout.fillWidth: true
                spacing: 14

                Text { text: I18n.t("navHint"); font.family: Theme.fontMono; font.pixelSize: 11; color: Theme.fgSurfaceVariant }
                Text { text: "↵ Copy"; font.family: Theme.fontMono; font.pixelSize: 11; color: Theme.fgSurfaceVariant }
                Text { text: "Del Delete"; font.family: Theme.fontMono; font.pixelSize: 11; color: Theme.fgSurfaceVariant }
                Item { Layout.fillWidth: true }
                Text { text: I18n.t("closeHint"); font.family: Theme.fontMono; font.pixelSize: 11; color: Theme.fgSurfaceVariant }
            }
        }
    }
}
