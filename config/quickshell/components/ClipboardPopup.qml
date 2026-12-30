import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import "../services"

PanelWindow {
    id: clipWin

    // Kova Clipboard Studio v2 — 2-Pane Material 3 Expressive Manager
    // Persistent Pinned Snippets + Category Filters + On-Demand Full Multi-line / Image / HEX Color Preview
    WlrLayershell.namespace: "quickshell-glass-clipboard"
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.keyboardFocus: WlrKeyboardFocus.Exclusive
    exclusionMode: ExclusionMode.Ignore

    implicitWidth: 804
    implicitHeight: 522
    color: "transparent"

    property string query: ""
    property string activeFilter: "all" // "all" | "pinned" | "image" | "link" | "color" | "multiline"
    property int selectedIndex: 0
    property bool entered: false

    // Lazy on-demand preview state for the currently selected item
    property string previewLoadedId: ""
    property string previewFullText: ""
    property bool previewTruncated: false
    property int previewLines: 1
    property int previewChars: 0
    property string previewHex: ""
    property string previewKind: "text"
    property bool previewLoading: false

    function extractHexColor(txt) {
        if (!txt) return "";
        const m = String(txt).trim().match(/^#([0-9a-fA-F]{6}|[0-9a-fA-F]{8}|[0-9a-fA-F]{3})$/)
            || String(txt).match(/(?:^|\s)(#[0-9a-fA-F]{6})(?:\b|$)/);
        return m ? (m[1] ? (m[1].startsWith("#") ? m[1] : ("#" + m[1])) : m[0]) : "";
    }

    function hexDetails(hexStr) {
        if (!hexStr) return null;
        let h = String(hexStr).trim().replace(/^#/, "");
        if (h.length === 3) h = h[0] + h[0] + h[1] + h[1] + h[2] + h[2];
        if (h.length < 6) return null;
        const r = parseInt(h.slice(0, 2), 16);
        const g = parseInt(h.slice(2, 4), 16);
        const b = parseInt(h.slice(4, 6), 16);
        if (isNaN(r) || isNaN(g) || isNaN(b)) return null;
        const hsl = Theme.rgbToHsl(r / 255.0, g / 255.0, b / 255.0);
        return {
            hex: "#" + h.slice(0, 6).toUpperCase(),
            rgb: "rgb(" + r + ", " + g + ", " + b + ")",
            hsl: "hsl(" + Math.round(hsl[0] * 360) + "°, " + Math.round(hsl[1] * 100) + "%, " + Math.round(hsl[2] * 100) + "%)"
        };
    }

    readonly property int pinnedCount: {
        const items = ShellState.clipboardItems || [];
        let c = 0;
        for (let i = 0; i < items.length; i++) if (items[i] && items[i].pinned) c++;
        return c;
    }

    readonly property int historyCount: {
        const items = ShellState.clipboardItems || [];
        let c = 0;
        for (let i = 0; i < items.length; i++) if (items[i] && !items[i].pinned) c++;
        return c;
    }

    readonly property var filteredItems: {
        const q = query.trim().toLowerCase();
        const f = activeFilter;
        const items = ShellState.clipboardItems || [];
        return items.filter(it => {
            if (!it) return false;
            if (f === "pinned" && !it.pinned) return false;
            if (f === "image" && !it.isImage) return false;
            if (f === "link" && it.kind !== "link") return false;
            if (f === "color" && it.kind !== "color" && !it.hexColor) return false;
            if (f === "multiline" && it.kind !== "multiline") return false;
            if (q.length === 0) return true;
            const prev = String(it.preview || "").toLowerCase();
            const full = String(it.fullText || "").toLowerCase();
            return prev.includes(q) || full.includes(q) || (it.isImage && ("image".includes(q) || "png".includes(q)));
        });
    }

    readonly property var selectedItem: (filteredItems.length > 0 && selectedIndex >= 0 && selectedIndex < filteredItems.length)
        ? filteredItems[selectedIndex]
        : null

    function loadPreviewForSelected() {
        const it = selectedItem;
        if (!it) {
            previewLoadedId = "";
            previewFullText = "";
            previewHex = "";
            previewLines = 0;
            previewChars = 0;
            previewLoading = false;
            return;
        }
        if (it.id === previewLoadedId) return;
        previewLoadedId = it.id;
        previewKind = it.kind || (it.isImage ? "image" : "text");
        previewHex = it.hexColor || (!it.isImage ? extractHexColor(it.preview) : "");

        if (it.isImage) {
            previewFullText = "";
            previewLoading = false;
            return;
        }
        if (it.pinned && it.fullText && it.fullText.length > 0) {
            previewFullText = it.fullText;
            previewTruncated = false;
            previewLines = it.lines || 1;
            previewChars = it.chars || it.fullText.length;
            previewLoading = false;
            return;
        }
        // Fetch full decoded multi-line text lazily from qs-cliphist (~3 ms, debounced for rapid hover)
        previewFullText = it.preview || "";
        previewLines = 1;
        previewChars = (it.preview || "").length;
        previewLoading = true;
        previewDebounce.targetId = String(it.id);
        previewDebounce.restart();
    }

    Timer {
        id: previewDebounce
        property string targetId: ""
        interval: 35
        repeat: false
        onTriggered: {
            if (!targetId) return;
            previewProc.running = false;
            previewProc.command = [Quickshell.env("HOME") + "/.local/bin/qs-cliphist", "preview", targetId];
            previewProc.running = true;
        }
    }

    Process {
        id: previewProc
        stdout: StdioCollector {
            id: previewCollector
            waitForEnd: true
            onStreamFinished: {
                clipWin.previewLoading = false;
                try {
                    const obj = JSON.parse(String(previewCollector.text || "{}").trim() || "{}");
                    if (obj && String(obj.id || "") === clipWin.previewLoadedId) {
                        clipWin.previewFullText = String(obj.text || "");
                        clipWin.previewTruncated = !!obj.truncated;
                        clipWin.previewLines = Number(obj.lines) || 1;
                        clipWin.previewChars = Number(obj.chars) || clipWin.previewFullText.length;
                        clipWin.previewKind = String(obj.kind || clipWin.previewKind);
                        clipWin.previewHex = String(obj.hexColor || clipWin.extractHexColor(clipWin.previewFullText));
                    }
                } catch (e) {}
            }
        }
        onRunningChanged: if (!running) clipWin.previewLoading = false
    }

    onQueryChanged: {
        selectedIndex = 0;
        if (clipList) clipList.positionViewAtBeginning();
        loadPreviewForSelected();
    }

    onActiveFilterChanged: {
        selectedIndex = 0;
        if (clipList) clipList.positionViewAtBeginning();
        loadPreviewForSelected();
    }

    onSelectedIndexChanged: loadPreviewForSelected()
    onFilteredItemsChanged: {
        if (selectedIndex >= filteredItems.length) selectedIndex = Math.max(0, filteredItems.length - 1);
        previewLoadedId = "";
        loadPreviewForSelected();
    }

    function moveSelection(delta) {
        const count = filteredItems.length;
        if (count === 0) return;
        selectedIndex = (selectedIndex + delta + count) % count;
        clipList.positionViewAtIndex(selectedIndex, ListView.Contain);
    }

    function selectCurrent() {
        if (selectedItem) {
            ShellState.copyClipboardItem(selectedItem.id);
        }
    }

    function togglePinCurrent() {
        const it = selectedItem;
        if (!it || it.isImage) return;
        if (it.pinned) ShellState.unpinClipboardItem(it.id);
        else ShellState.pinClipboardItem(it.id);
    }

    function deleteCurrent() {
        if (!selectedItem) return;
        const id = selectedItem.id;
        ShellState.deleteClipboardItem(id);
        if (selectedIndex >= filteredItems.length - 1 && selectedIndex > 0) {
            selectedIndex -= 1;
        }
    }

    Component.onCompleted: {
        ShellState.refreshClipboard();
        Qt.callLater(() => {
            entered = true;
            loadPreviewForSelected();
        });
    }

    Rectangle {
        anchors.fill: parent
        radius: Theme.rXl
        color: Theme.panelBg
        border.width: Theme.isSolid ? 1 : 0
        border.color: Theme.hairline
        opacity: clipWin.entered ? 1.0 : 0.0
        scale: clipWin.entered ? 1.0 : 0.96
        Behavior on opacity { NumberAnimation { duration: ShellState.animMs(130); easing.type: Easing.OutCubic } }
        Behavior on scale { NumberAnimation { duration: ShellState.animMs(180); easing.type: Easing.OutExpo } }

        ColumnLayout {
            anchors.fill: parent
            anchors.margins: 18
            spacing: 11

            // ── TOP ROW: Search + Wipe History (preserves Pinned Snippets) ──
            RowLayout {
                Layout.fillWidth: true
                spacing: 8

                Rectangle {
                    Layout.fillWidth: true
                    implicitHeight: 44
                    radius: Theme.rLg
                    color: Theme.tonalMid
                    border.width: searchInput.activeFocus ? 1 : 0
                    border.color: Theme.primary

                    RowLayout {
                        anchors.fill: parent
                        anchors.leftMargin: 14
                        anchors.rightMargin: 12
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
                                } else if ((event.modifiers & Qt.ControlModifier) && event.key === Qt.Key_P) {
                                    clipWin.togglePinCurrent();
                                    event.accepted = true;
                                }
                            }

                            Text {
                                anchors.verticalCenter: parent.verticalCenter
                                text: I18n.t("searchClipboard")
                                font.family: Theme.fontUi
                                font.pixelSize: 13
                                color: Theme.fgSurfaceVariant
                                opacity: 0.70
                                visible: searchInput.text.length === 0
                            }
                        }

                        Text {
                            visible: searchInput.text.length === 0
                            text: clipWin.filteredItems.length + " items"
                            font.family: Theme.fontMono
                            font.pixelSize: 10
                            color: Theme.fgSurfaceVariant
                            opacity: 0.78
                        }

                        Rectangle {
                            visible: searchInput.text.length > 0
                            implicitWidth: 22; implicitHeight: 22; radius: 11
                            color: clrClipM.containsMouse ? Theme.tonalHigh : Theme.tonalLow
                            Text { anchors.centerIn: parent; text: "󰅖"; font.family: Theme.fontIcon; font.pixelSize: 11; color: Theme.fgSurface }
                            MouseArea { id: clrClipM; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: { searchInput.text = ""; searchInput.forceActiveFocus(); } }
                        }
                    }
                }

                // Wipe history button (pinned snippets survive!)
                Rectangle {
                    implicitWidth: 44
                    implicitHeight: 44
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
                        color: clipWin.historyCount > 0 ? Theme.errorColor : Theme.outline
                    }

                    MouseArea {
                        id: wipeM
                        anchors.fill: parent
                        hoverEnabled: true
                        enabled: clipWin.historyCount > 0
                        cursorShape: Qt.PointingHandCursor
                        onClicked: ShellState.wipeClipboard()
                    }
                }
            }

            // ── CATEGORY FILTER CHIPS ──
            RowLayout {
                Layout.fillWidth: true
                spacing: 6

                Repeater {
                    model: [
                        { id: "all",       icon: "󰅍", label: I18n.t("clipFilterAll") },
                        { id: "pinned",    icon: "󰓎", label: I18n.t("clipFilterPinned") + (clipWin.pinnedCount > 0 ? (" · " + clipWin.pinnedCount) : "") },
                        { id: "image",     icon: "󰋩", label: I18n.t("clipFilterImages") },
                        { id: "link",      icon: "󰌷", label: I18n.t("clipFilterLinks") },
                        { id: "color",     icon: "󰏘", label: I18n.t("clipFilterColors") },
                        { id: "multiline", icon: "󰉿", label: I18n.t("clipFilterMulti") }
                    ]

                    Rectangle {
                        id: fChip
                        required property var modelData
                        readonly property bool isOn: clipWin.activeFilter === modelData.id
                        implicitWidth: fChipRow.implicitWidth + 18
                        implicitHeight: 28
                        radius: 14
                        color: isOn ? Theme.primaryContainer : (fChipM.containsMouse ? Theme.tonalHover : Theme.tonalLow)
                        Behavior on color { ColorAnimation { duration: ShellState.animMs(105) } }

                        RowLayout {
                            id: fChipRow
                            anchors.centerIn: parent
                            spacing: 5
                            Text {
                                text: fChip.modelData.icon
                                font.family: Theme.fontIcon
                                font.pixelSize: 12
                                color: fChip.isOn ? Theme.primary : (fChip.modelData.id === "pinned" ? Theme.tertiary : Theme.fgSurfaceVariant)
                            }
                            Text {
                                text: fChip.modelData.label
                                font.family: Theme.fontUi
                                font.pixelSize: 11
                                font.weight: fChip.isOn ? Font.Bold : Font.Medium
                                color: fChip.isOn ? Theme.fgPrimaryContainer : Theme.fgSurfaceVariant
                            }
                        }

                        MouseArea {
                            id: fChipM
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onClicked: clipWin.activeFilter = fChip.modelData.id
                        }
                    }
                }

                Item { Layout.fillWidth: true }
            }

            // ── MAIN 2-PANE SPLIT: Left List (356 px) + Right Live Preview Studio ──
            RowLayout {
                Layout.fillWidth: true
                Layout.fillHeight: true
                spacing: 12

                // LEFT PANE: Compact searchable clipboard list
                ListView {
                    id: clipList
                    Layout.preferredWidth: 356
                    Layout.fillHeight: true
                    spacing: 5
                    clip: true
                    boundsBehavior: Flickable.StopAtBounds
                    model: clipWin.filteredItems

                    delegate: Rectangle {
                        id: rowItem
                        required property var modelData
                        required property int index

                        readonly property bool isSelected: index === clipWin.selectedIndex
                        readonly property string hexSwatch: !modelData.isImage ? (modelData.hexColor || clipWin.extractHexColor(modelData.preview)) : ""

                        width: ListView.view.width
                        height: modelData.isImage ? 62 : 50
                        radius: Theme.rMd
                        color: isSelected
                            ? Theme.primaryContainer
                            : (rowMouse.containsMouse ? Theme.tonalHover : Theme.tonalLow)
                        border.width: rowItem.modelData.pinned && !isSelected ? 1 : 0
                        border.color: Qt.rgba(Theme.tertiary.r, Theme.tertiary.g, Theme.tertiary.b, 0.35)
                        Behavior on color { ColorAnimation { duration: ShellState.animMs(95) } }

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
                            anchors.leftMargin: 10
                            anchors.rightMargin: 8
                            spacing: 10

                            // Thumbnail / HEX swatch / Type glyph
                            Item {
                                implicitWidth: rowItem.modelData.isImage ? 64 : 24
                                implicitHeight: rowItem.modelData.isImage ? 44 : 24

                                RoundedImage {
                                    visible: rowItem.modelData.isImage && rowItem.modelData.imagePath.length > 0
                                    anchors.fill: parent
                                    radius: Theme.rXs
                                    source: rowItem.modelData.imagePath.length > 0 ? ("file://" + encodeURI(rowItem.modelData.imagePath)) : ""
                                    sourceWidth: 128
                                    sourceHeight: 88
                                    cacheImage: false
                                }

                                Rectangle {
                                    visible: !rowItem.modelData.isImage && rowItem.hexSwatch.length > 0
                                    anchors.fill: parent
                                    radius: 7
                                    color: rowItem.hexSwatch.length > 0 ? rowItem.hexSwatch : "transparent"
                                    border.width: 1
                                    border.color: Qt.rgba(1, 1, 1, 0.25)
                                }

                                Text {
                                    visible: !rowItem.modelData.isImage && rowItem.hexSwatch.length === 0
                                    anchors.centerIn: parent
                                    text: rowItem.modelData.pinned ? "󰓎"
                                        : (rowItem.modelData.kind === "link" ? "󰌷"
                                        : (rowItem.modelData.kind === "multiline" ? "󰉿" : "󰆏"))
                                    font.family: Theme.fontIcon
                                    font.pixelSize: 15
                                    color: rowItem.modelData.pinned
                                        ? Theme.tertiary
                                        : (rowItem.isSelected ? Theme.fgPrimaryContainer : Theme.primary)
                                }
                            }

                            Text {
                                Layout.fillWidth: true
                                text: rowItem.modelData.isImage
                                    ? (I18n.t("imageLabel") + "  ·  " + rowItem.modelData.preview.replace(/^\[\[ binary data\s*/i, "").replace(/\s*\]\]$/, ""))
                                    : rowItem.modelData.preview
                                font.family: rowItem.modelData.isImage ? Theme.fontMono : Theme.fontUi
                                font.pixelSize: rowItem.modelData.isImage ? 10 : 12
                                font.weight: rowItem.isSelected ? Font.DemiBold : Font.Normal
                                color: rowItem.isSelected ? Theme.fgPrimaryContainer : Theme.fgSurface
                                wrapMode: Text.WordWrap
                                maximumLineCount: 2
                                elide: Text.ElideRight
                            }

                            // Quick Pin / Unpin micro-button (text snippets)
                            Rectangle {
                                visible: !rowItem.modelData.isImage && (rowItem.isSelected || rowMouse.containsMouse || rowItem.modelData.pinned)
                                implicitWidth: 24; implicitHeight: 24; radius: 12
                                color: pinRowM.containsMouse ? Qt.rgba(Theme.tertiary.r, Theme.tertiary.g, Theme.tertiary.b, 0.22) : "transparent"
                                Text {
                                    anchors.centerIn: parent
                                    text: rowItem.modelData.pinned ? "󰓎" : "󰓏"
                                    font.family: Theme.fontIcon; font.pixelSize: 13
                                    color: rowItem.modelData.pinned ? Theme.tertiary : (rowItem.isSelected ? Theme.fgPrimaryContainer : Theme.fgSurfaceVariant)
                                }
                                MouseArea {
                                    id: pinRowM
                                    anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor
                                    onClicked: {
                                        if (rowItem.modelData.pinned) ShellState.unpinClipboardItem(rowItem.modelData.id);
                                        else ShellState.pinClipboardItem(rowItem.modelData.id);
                                    }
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
                            font.pixelSize: 32
                            color: Theme.outline
                        }
                        Text {
                            Layout.alignment: Qt.AlignHCenter
                            text: (clipWin.query.length > 0 || clipWin.activeFilter !== "all") ? I18n.t("noMatchingItems") : I18n.t("clipboardEmpty")
                            font.family: Theme.fontUi
                            font.pixelSize: 12
                            color: Theme.fgSurfaceVariant
                        }
                    }
                }

                // RIGHT PANE: Rich Live Preview Studio
                Rectangle {
                    Layout.fillWidth: true
                    Layout.fillHeight: true
                    radius: Theme.rLg
                    color: Theme.tonalLow
                    clip: true

                    ColumnLayout {
                        visible: clipWin.selectedItem !== null
                        anchors.fill: parent
                        anchors.margins: 14
                        spacing: 10

                        // Preview Header: Kind Badge + Stats (Lines · Chars)
                        RowLayout {
                            Layout.fillWidth: true
                            spacing: 8

                            Rectangle {
                                implicitWidth: kindChipRow.implicitWidth + 14
                                implicitHeight: 24
                                radius: 12
                                color: (clipWin.selectedItem && clipWin.selectedItem.pinned)
                                    ? Qt.rgba(Theme.tertiary.r, Theme.tertiary.g, Theme.tertiary.b, 0.22)
                                    : Theme.primaryContainer

                                RowLayout {
                                    id: kindChipRow
                                    anchors.centerIn: parent
                                    spacing: 5
                                    Text {
                                        text: (clipWin.selectedItem && clipWin.selectedItem.pinned) ? "󰓎"
                                            : (clipWin.previewKind === "image" ? "󰋩"
                                            : (clipWin.previewKind === "link" ? "󰌷"
                                            : (clipWin.previewKind === "color" ? "󰏘" : "󰉿")))
                                        font.family: Theme.fontIcon; font.pixelSize: 11
                                        color: (clipWin.selectedItem && clipWin.selectedItem.pinned) ? Theme.tertiary : Theme.primary
                                    }
                                    Text {
                                        text: (clipWin.selectedItem && clipWin.selectedItem.pinned)
                                            ? I18n.t("clipFilterPinned")
                                            : String(clipWin.previewKind || "text").toUpperCase()
                                        font.family: Theme.fontMono; font.pixelSize: 9; font.bold: true
                                        color: (clipWin.selectedItem && clipWin.selectedItem.pinned) ? Theme.tertiary : Theme.fgPrimaryContainer
                                    }
                                }
                            }

                            Item { Layout.fillWidth: true }

                            Text {
                                visible: clipWin.selectedItem && !clipWin.selectedItem.isImage
                                text: clipWin.previewLines + " L  ·  " + clipWin.previewChars + " ch"
                                font.family: Theme.fontMono
                                font.pixelSize: 10
                                color: Theme.fgSurfaceVariant
                            }
                        }

                        // A) IMAGE PREVIEW
                        Item {
                            visible: clipWin.selectedItem !== null && clipWin.selectedItem.isImage
                            Layout.fillWidth: true
                            Layout.fillHeight: true

                            ColumnLayout {
                                anchors.fill: parent
                                spacing: 8

                                Rectangle {
                                    Layout.fillWidth: true
                                    Layout.fillHeight: true
                                    radius: Theme.rMd
                                    color: Theme.tonalMid
                                    clip: true

                                    Image {
                                        anchors.fill: parent
                                        anchors.margins: 8
                                        source: (clipWin.selectedItem && clipWin.selectedItem.imagePath) ? ("file://" + encodeURI(clipWin.selectedItem.imagePath)) : ""
                                        sourceSize.width: 640
                                        sourceSize.height: 480
                                        fillMode: Image.PreserveAspectFit
                                        asynchronous: true
                                        cache: false
                                    }
                                }

                                Text {
                                    Layout.fillWidth: true
                                    horizontalAlignment: Text.AlignHCenter
                                    text: clipWin.selectedItem ? clipWin.selectedItem.preview.replace(/^\[\[ binary data\s*/i, "").replace(/\s*\]\]$/, "") : ""
                                    font.family: Theme.fontMono
                                    font.pixelSize: 10
                                    color: Theme.fgSurfaceVariant
                                }
                            }
                        }

                        // B) HEX COLOR CARD (when color detected)
                        Rectangle {
                            readonly property var cInfo: clipWin.hexDetails(clipWin.previewHex)
                            visible: clipWin.selectedItem !== null && !clipWin.selectedItem.isImage && cInfo !== null && clipWin.previewChars <= 60
                            Layout.fillWidth: true
                            implicitHeight: 158
                            radius: Theme.rMd
                            color: Theme.tonalMid
                            clip: true

                            ColumnLayout {
                                anchors.fill: parent
                                spacing: 0

                                Rectangle {
                                    Layout.fillWidth: true
                                    Layout.preferredHeight: 88
                                    color: parent.parent.cInfo ? parent.parent.cInfo.hex : "transparent"

                                    Text {
                                        anchors.right: parent.right
                                        anchors.bottom: parent.bottom
                                        anchors.margins: 10
                                        text: parent.parent.parent.cInfo ? parent.parent.parent.cInfo.hex : ""
                                        font.family: Theme.fontMono
                                        font.pixelSize: 15
                                        font.bold: true
                                        color: parent.parent.parent.cInfo ? Theme.contrastInk(parent.parent.parent.cInfo.hex) : Theme.fgSurface
                                    }
                                }

                                ColumnLayout {
                                    Layout.fillWidth: true
                                    Layout.margins: 10
                                    spacing: 3
                                    Text {
                                        text: parent.parent.parent.cInfo ? parent.parent.parent.cInfo.rgb : ""
                                        font.family: Theme.fontMono; font.pixelSize: 11; color: Theme.fgSurface
                                    }
                                    Text {
                                        text: parent.parent.parent.cInfo ? parent.parent.parent.cInfo.hsl : ""
                                        font.family: Theme.fontMono; font.pixelSize: 11; color: Theme.fgSurfaceVariant
                                    }
                                }
                            }
                        }

                        // C) SCROLLABLE FULL MULTI-LINE TEXT PREVIEW (preserves every real \n)
                        Rectangle {
                            visible: clipWin.selectedItem !== null && !clipWin.selectedItem.isImage
                            Layout.fillWidth: true
                            Layout.fillHeight: true
                            radius: Theme.rMd
                            color: Theme.tonalMid
                            clip: true

                            Flickable {
                                id: previewFlick
                                anchors.fill: parent
                                anchors.margins: 12
                                contentWidth: width
                                contentHeight: fullTextDisplay.implicitHeight
                                clip: true
                                boundsBehavior: Flickable.StopAtBounds

                                TextEdit {
                                    id: fullTextDisplay
                                    width: previewFlick.width
                                    readOnly: true
                                    selectByMouse: true
                                    wrapMode: TextEdit.Wrap
                                    text: clipWin.previewFullText + (clipWin.previewTruncated ? "\n\n… (truncated at 16 KB)" : "")
                                    font.family: clipWin.previewLines > 1 ? Theme.fontMono : Theme.fontUi
                                    font.pixelSize: clipWin.previewLines > 1 ? 11.5 : 13
                                    color: Theme.fgSurface
                                    selectionColor: Theme.primaryContainer
                                    selectedTextColor: Theme.fgPrimaryContainer
                                }
                            }
                        }

                        // D) PREVIEW ACTION FOOTER
                        RowLayout {
                            Layout.fillWidth: true
                            spacing: 7

                            // Primary Copy button
                            Rectangle {
                                implicitWidth: cpActRow.implicitWidth + 20
                                implicitHeight: 32
                                radius: 16
                                color: cpActM.containsMouse ? Theme.primary : Theme.primaryContainer
                                Behavior on color { ColorAnimation { duration: ShellState.animMs(100) } }

                                RowLayout {
                                    id: cpActRow; anchors.centerIn: parent; spacing: 6
                                    Text { text: "󰆏"; font.family: Theme.fontIcon; font.pixelSize: 13; color: cpActM.containsMouse ? Theme.contrastInk(Theme.primary) : Theme.fgPrimaryContainer }
                                    Text { text: I18n.t("clipCopyBtn"); font.family: Theme.fontUi; font.pixelSize: 11; font.weight: Font.Bold; color: cpActM.containsMouse ? Theme.contrastInk(Theme.primary) : Theme.fgPrimaryContainer }
                                }
                                MouseArea { id: cpActM; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: clipWin.selectCurrent() }
                            }

                            // Pin / Unpin button (text snippets)
                            Rectangle {
                                visible: clipWin.selectedItem !== null && !clipWin.selectedItem.isImage
                                implicitWidth: pinActRow.implicitWidth + 18
                                implicitHeight: 32
                                radius: 16
                                color: pinActM.containsMouse ? Theme.tonalHover : Theme.tonalMid
                                Behavior on color { ColorAnimation { duration: ShellState.animMs(100) } }

                                RowLayout {
                                    id: pinActRow; anchors.centerIn: parent; spacing: 5
                                    Text {
                                        text: (clipWin.selectedItem && clipWin.selectedItem.pinned) ? "󰓎" : "󰓏"
                                        font.family: Theme.fontIcon; font.pixelSize: 13
                                        color: Theme.tertiary
                                    }
                                    Text {
                                        text: (clipWin.selectedItem && clipWin.selectedItem.pinned) ? I18n.t("clipUnpinBtn") : I18n.t("clipPinBtn")
                                        font.family: Theme.fontUi; font.pixelSize: 11; font.weight: Font.DemiBold
                                        color: Theme.fgSurface
                                    }
                                }
                                MouseArea { id: pinActM; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: clipWin.togglePinCurrent() }
                            }

                            // Open URL button (when Link detected)
                            Rectangle {
                                visible: clipWin.previewKind === "link" && clipWin.previewFullText.trim().length > 0
                                implicitWidth: urlActRow.implicitWidth + 16
                                implicitHeight: 32
                                radius: 16
                                color: urlActM.containsMouse ? Theme.tonalHover : Theme.tonalMid
                                RowLayout {
                                    id: urlActRow; anchors.centerIn: parent; spacing: 5
                                    Text { text: "󰏌"; font.family: Theme.fontIcon; font.pixelSize: 13; color: Theme.primary }
                                    Text { text: I18n.t("clipOpenUrlBtn"); font.family: Theme.fontUi; font.pixelSize: 11; font.weight: Font.DemiBold; color: Theme.fgSurface }
                                }
                                MouseArea {
                                    id: urlActM; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor
                                    onClicked: {
                                        const u = clipWin.previewFullText.trim();
                                        const target = /^https?:\/\//i.test(u) ? u : ("https://" + u);
                                        if (/^https?:\/\/[^\s]+$/i.test(target)) {
                                            Quickshell.execDetached(["xdg-open", target]);
                                        }
                                        ShellState.closeAll();
                                    }
                                }
                            }

                            Item { Layout.fillWidth: true }

                            // Delete button
                            Rectangle {
                                implicitWidth: 32; implicitHeight: 32; radius: 16
                                color: delActM.containsMouse ? Qt.rgba(Theme.errorColor.r, Theme.errorColor.g, Theme.errorColor.b, 0.24) : Theme.tonalMid
                                Text { anchors.centerIn: parent; text: "󰆴"; font.family: Theme.fontIcon; font.pixelSize: 14; color: Theme.errorColor }
                                MouseArea { id: delActM; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: clipWin.deleteCurrent() }
                            }
                        }
                    }

                    // Empty right pane placeholder
                    ColumnLayout {
                        visible: clipWin.selectedItem === null
                        anchors.centerIn: parent
                        spacing: 8
                        Text { Layout.alignment: Qt.AlignHCenter; text: "󰆏"; font.family: Theme.fontIcon; font.pixelSize: 30; color: Theme.outline }
                        Text { Layout.alignment: Qt.AlignHCenter; text: I18n.t("clipSelectHint"); font.family: Theme.fontUi; font.pixelSize: 12; color: Theme.fgSurfaceVariant }
                    }
                }
            }

            // ── KEYBOARD SHORTCUT FOOTER ──
            RowLayout {
                Layout.fillWidth: true
                spacing: 14

                Text { text: I18n.t("navHint"); font.family: Theme.fontMono; font.pixelSize: 10; color: Theme.fgSurfaceVariant }
                Text { text: "↵ " + I18n.t("clipCopyBtn"); font.family: Theme.fontMono; font.pixelSize: 10; color: Theme.fgSurfaceVariant }
                Text { text: "Ctrl+P " + I18n.t("clipPinBtn"); font.family: Theme.fontMono; font.pixelSize: 10; color: Theme.fgSurfaceVariant }
                Text { text: "Del Delete"; font.family: Theme.fontMono; font.pixelSize: 10; color: Theme.fgSurfaceVariant }
                Item { Layout.fillWidth: true }
                Text { text: I18n.t("closeHint"); font.family: Theme.fontMono; font.pixelSize: 10; color: Theme.fgSurfaceVariant }
            }
        }
    }
}
