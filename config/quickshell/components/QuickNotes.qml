import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import "../services"

PanelWindow {
    id: notesWin

    // Kova Multi-Tab Markdown & Checklist Notes v2 (SUPER + G, lazy-loaded = 0 MB idle)
    // Auto-migrates legacy notes.txt into notes.json while keeping notes.txt untouched as backup.
    WlrLayershell.namespace: "quickshell-glass-notes"
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.keyboardFocus: WlrKeyboardFocus.Exclusive
    exclusionMode: ExclusionMode.Ignore

    implicitWidth: 664
    implicitHeight: 486
    color: "transparent"

    property bool entered: false
    property bool copied: false
    property bool exported: false
    property bool dirty: false
    property bool previewMode: false
    property bool renamingTab: false

    property var notesList: []
    property int activeIdx: 0
    property bool _syncingEditor: false

    readonly property var activeNote: (notesList.length > 0 && activeIdx >= 0 && activeIdx < notesList.length)
        ? notesList[activeIdx]
        : null

    FileView {
        id: notesJsonFile
        path: ShellState.userDataPath("notes.json")
        blockLoading: true
    }

    FileView {
        id: legacyNotesFile
        path: ShellState.userDataPath("notes.txt")
        blockLoading: true
    }

    Timer {
        id: saveDebounce
        interval: 320
        repeat: false
        onTriggered: notesWin.saveAllNotes()
    }

    Timer {
        id: feedbackReset
        interval: 1400
        repeat: false
        onTriggered: {
            notesWin.copied = false;
            notesWin.exported = false;
        }
    }

    function makeDefaultNotes(legacyContent) {
        const txt = (legacyContent && legacyContent.trim().length > 0)
            ? legacyContent
            : ("# " + I18n.t("notesTitle") + "\n\n- [ ] " + I18n.t("notesSampleTask") + "\n- [x] Kova v4.6 Multi-Tab Notes\n");
        return [
            { id: "n-" + Date.now(), title: I18n.t("notesDefaultTab"), content: txt, updatedAt: Date.now() }
        ];
    }

    function loadNotes() {
        let loaded = null;
        try {
            const raw = String(notesJsonFile.text() || "").trim();
            if (raw.length > 0) {
                const obj = JSON.parse(raw);
                if (obj && Array.isArray(obj.notes) && obj.notes.length > 0) {
                    loaded = obj;
                }
            }
        } catch (e) {}

        if (loaded) {
            notesList = loaded.notes;
            activeIdx = Math.max(0, Math.min(notesList.length - 1, Number(loaded.activeIdx) || 0));
        } else {
            let legacy = "";
            try { legacy = String(legacyNotesFile.text() || ""); } catch (e) {}
            notesList = makeDefaultNotes(legacy);
            activeIdx = 0;
            syncEditorFromActive();
            saveAllNotes();
            return;
        }
        syncEditorFromActive();
    }

    function syncEditorFromActive() {
        _syncingEditor = true;
        noteEdit.text = activeNote ? String(activeNote.content || "") : "";
        _syncingEditor = false;
    }

    function commitEditorToActive() {
        if (!activeNote) return;
        const copy = notesList.slice();
        copy[activeIdx] = Object.assign({}, copy[activeIdx], {
            content: noteEdit.text,
            updatedAt: Date.now()
        });
        notesList = copy;
    }

    function saveAllNotes() {
        commitEditorToActive();
        try {
            notesJsonFile.setText(JSON.stringify({
                activeIdx: activeIdx,
                notes: notesList
            }, null, 2));
            dirty = false;
        } catch (e) {}
    }

    function switchTab(idx) {
        if (idx < 0 || idx >= notesList.length || idx === activeIdx) return;
        commitEditorToActive();
        renamingTab = false;
        activeIdx = idx;
        syncEditorFromActive();
        saveDebounce.restart();
    }

    function addTab() {
        if (notesList.length >= 10) return;
        commitEditorToActive();
        const nNum = notesList.length + 1;
        const copy = notesList.slice();
        copy.push({
            id: "n-" + Date.now() + "-" + nNum,
            title: I18n.t("notesNewTabPrefix") + " " + nNum,
            content: "# " + I18n.t("notesNewTabPrefix") + " " + nNum + "\n\n- [ ] \n",
            updatedAt: Date.now()
        });
        notesList = copy;
        activeIdx = copy.length - 1;
        previewMode = false;
        syncEditorFromActive();
        saveAllNotes();
        noteEdit.forceActiveFocus();
        noteEdit.cursorPosition = noteEdit.text.length;
    }

    function deleteTab(idx) {
        if (notesList.length <= 1 || idx < 0 || idx >= notesList.length) return;
        commitEditorToActive();
        const copy = notesList.slice();
        copy.splice(idx, 1);
        notesList = copy;
        activeIdx = Math.max(0, Math.min(copy.length - 1, activeIdx >= idx ? activeIdx - 1 : activeIdx));
        syncEditorFromActive();
        saveAllNotes();
    }

    function renameActiveTab(newTitle) {
        const clean = String(newTitle || "").trim().slice(0, 24);
        renamingTab = false;
        if (!clean || !activeNote) return;
        const copy = notesList.slice();
        copy[activeIdx] = Object.assign({}, copy[activeIdx], { title: clean, updatedAt: Date.now() });
        notesList = copy;
        saveAllNotes();
    }

    function insertTaskLine() {
        previewMode = false;
        const cur = noteEdit.text;
        const prefix = (cur.length > 0 && !cur.endsWith("\n")) ? "\n" : "";
        noteEdit.text = cur + prefix + "- [ ] ";
        noteEdit.forceActiveFocus();
        noteEdit.cursorPosition = noteEdit.text.length;
    }

    // Parse active note into interactive Markdown / Checklist line blocks
    readonly property var parsedBlocks: {
        const txt = noteEdit.text || "";
        const lines = txt.split("\n");
        const out = [];
        for (let i = 0; i < lines.length; i++) {
            const raw = lines[i];
            const trim = raw.trim();
            const chkM = raw.match(/^(\s*[-*]\s*)\[([ xX])\]\s*(.*)$/);
            if (chkM) {
                out.push({ lineIdx: i, kind: "check", checked: chkM[2].toLowerCase() === "x", text: chkM[3] });
            } else if (/^###\s+/.test(trim)) {
                out.push({ lineIdx: i, kind: "h3", text: trim.replace(/^###\s+/, "") });
            } else if (/^##\s+/.test(trim)) {
                out.push({ lineIdx: i, kind: "h2", text: trim.replace(/^##\s+/, "") });
            } else if (/^#\s+/.test(trim)) {
                out.push({ lineIdx: i, kind: "h1", text: trim.replace(/^#\s+/, "") });
            } else if (/^---+$/.test(trim)) {
                out.push({ lineIdx: i, kind: "hr", text: "" });
            } else if (/^[-*]\s+/.test(trim)) {
                out.push({ lineIdx: i, kind: "bullet", text: trim.replace(/^[-*]\s+/, "") });
            } else {
                out.push({ lineIdx: i, kind: "para", text: raw });
            }
        }
        return out;
    }

    readonly property var checklistStats: {
        let total = 0;
        let done = 0;
        const blks = parsedBlocks || [];
        for (let i = 0; i < blks.length; i++) {
            if (blks[i].kind === "check") {
                total++;
                if (blks[i].checked) done++;
            }
        }
        return { total: total, done: done };
    }

    function escapeHtml(s) {
        return String(s || "").replace(/&/g, "&amp;").replace(/</g, "&lt;").replace(/>/g, "&gt;");
    }

    function formatInlineMd(s) {
        let h = escapeHtml(s);
        h = h.replace(/\*\*([^*]+)\*\*/g, "<b>$1</b>");
        h = h.replace(/`([^`]+)`/g, "<font color='" + Theme.primary + "'><code>$1</code></font>");
        return h;
    }

    function toggleCheckboxAtLine(lineIdx) {
        const lines = (noteEdit.text || "").split("\n");
        if (lineIdx < 0 || lineIdx >= lines.length) return;
        const ln = lines[lineIdx];
        if (/^(\s*[-*]\s*)\[ \]/.test(ln)) {
            lines[lineIdx] = ln.replace(/^(\s*[-*]\s*)\[ \]/, "$1[x]");
        } else if (/^(\s*[-*]\s*)\[[xX]\]/.test(ln)) {
            lines[lineIdx] = ln.replace(/^(\s*[-*]\s*)\[[xX]\]/, "$1[ ]");
        } else {
            return;
        }
        noteEdit.text = lines.join("\n");
        saveAllNotes();
    }

    function exportActiveMarkdown() {
        if (!activeNote) return;
        const safeName = String(activeNote.title || "note").toLowerCase().replace(/[^a-z0-9_-]+/g, "-").replace(/^-|-$/g, "") || "note";
        const content = noteEdit.text || "";
        const py = "import os, sys; d=os.path.expanduser('~/Documents/KovaNotes'); os.makedirs(d, exist_ok=True); p=os.path.join(d, sys.argv[1]+'.md'); open(p,'w',encoding='utf-8').write(sys.argv[2]); print(p)";
        Quickshell.execDetached(["python3", "-c", py, safeName, content]);
        exported = true;
        feedbackReset.restart();
        ShellState.showStatusOsd("󰆓", I18n.t("notesExported"), "~/Documents/KovaNotes/" + safeName + ".md", true);
    }

    onPreviewModeChanged: {
        Qt.callLater(() => {
            if (previewMode) notesFocusScope.forceActiveFocus();
            else noteEdit.forceActiveFocus();
        });
    }

    Component.onCompleted: {
        loadNotes();
        Qt.callLater(() => {
            entered = true;
            noteEdit.forceActiveFocus();
            noteEdit.cursorPosition = noteEdit.text.length;
        });
    }

    Component.onDestruction: {
        if (dirty) saveAllNotes();
    }

    FocusScope {
        id: notesFocusScope
        anchors.fill: parent
        focus: true
        Keys.onEscapePressed: {
            if (notesWin.renamingTab) { notesWin.renamingTab = false; return; }
            if (notesWin.dirty) notesWin.saveAllNotes();
            ShellState.closeAll();
        }
        Keys.onPressed: event => {
            if ((event.modifiers & Qt.ControlModifier) && event.key === Qt.Key_E) {
                notesWin.previewMode = !notesWin.previewMode;
                event.accepted = true;
            } else if ((event.modifiers & Qt.ControlModifier) && event.key === Qt.Key_T) {
                notesWin.addTab();
                event.accepted = true;
            }
        }

        Rectangle {
            anchors.centerIn: parent
            width: 648
            height: 470
            radius: Theme.rXl
            color: Theme.panelBg
            border.width: Theme.isSolid ? 1 : 0
            border.color: Theme.hairline

            opacity: notesWin.entered ? 1.0 : 0.0
            scale: notesWin.entered ? 1.0 : 0.95
            Behavior on opacity { NumberAnimation { duration: ShellState.animMs(130); easing.type: Easing.OutCubic } }
            Behavior on scale { NumberAnimation { duration: ShellState.animMs(180); easing.type: Easing.OutExpo } }

            ColumnLayout {
                anchors.fill: parent
                anchors.margins: 18
                spacing: 10

                // ── HEADER BAR: Title + Edit/Preview Toggle + Quick Actions ──
                RowLayout {
                    Layout.fillWidth: true
                    spacing: 7

                    Text { text: "󰠮"; font.family: Theme.fontIcon; font.pixelSize: 18; color: Theme.primary }
                    Text {
                        text: I18n.t("notesTitle")
                        font.family: Theme.fontUi
                        font.pixelSize: 15
                        font.weight: Font.Bold
                        color: Theme.fgSurface
                    }

                    Item { Layout.fillWidth: true }

                    // Edit / Preview segmented switch
                    SegmentedControl {
                        Layout.fillWidth: false
                        implicitWidth: 164
                        compact: true
                        model: [
                            { id: "edit",    icon: "󰏫", label: I18n.t("notesEditMode") },
                            { id: "preview", icon: "󰈈", label: I18n.t("notesPreviewMode") }
                        ]
                        currentValue: notesWin.previewMode ? "preview" : "edit"
                        onSelected: v => { notesWin.previewMode = (v === "preview"); }
                    }

                    // + Task checkbox button
                    Rectangle {
                        implicitWidth: tskBtnRow.implicitWidth + 14
                        implicitHeight: 28
                        radius: Theme.rSm
                        color: tskBtnM.containsMouse ? Theme.tonalHover : Theme.tonalMid
                        RowLayout {
                            id: tskBtnRow; anchors.centerIn: parent; spacing: 4
                            Text { text: "󰄲"; font.family: Theme.fontIcon; font.pixelSize: 12; color: Theme.primary }
                            Text { text: "+ [ ]"; font.family: Theme.fontMono; font.pixelSize: 10; font.bold: true; color: Theme.fgSurface }
                        }
                        MouseArea { id: tskBtnM; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: notesWin.insertTaskLine() }
                    }

                    // Export .md
                    Rectangle {
                        implicitWidth: 28; implicitHeight: 28; radius: 14
                        color: notesWin.exported ? Theme.primary : (expM.containsMouse ? Theme.tonalHover : Theme.tonalMid)
                        Text { anchors.centerIn: parent; text: notesWin.exported ? "󰄬" : "󰆓"; font.family: Theme.fontIcon; font.pixelSize: 13; color: notesWin.exported ? Theme.contrastInk(Theme.primary) : Theme.fgSurface }
                        MouseArea { id: expM; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: notesWin.exportActiveMarkdown() }
                    }

                    // Copy
                    Rectangle {
                        implicitWidth: 28; implicitHeight: 28; radius: 14
                        color: notesWin.copied ? Theme.primary : (cpNoteM.containsMouse ? Theme.tonalHover : Theme.tonalMid)
                        Text { anchors.centerIn: parent; text: notesWin.copied ? "󰄬" : "󰆏"; font.family: Theme.fontIcon; font.pixelSize: 13; color: notesWin.copied ? Theme.contrastInk(Theme.primary) : Theme.fgSurface }
                        MouseArea {
                            id: cpNoteM; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor
                            onClicked: {
                                if (noteEdit.text.length > 0) {
                                    Quickshell.execDetached(["wl-copy", "--type", "text/plain;charset=utf-8", "--", noteEdit.text]);
                                    notesWin.copied = true;
                                    feedbackReset.restart();
                                }
                            }
                        }
                    }

                    // Close
                    Rectangle {
                        implicitWidth: 28; implicitHeight: 28; radius: 14
                        color: clsNoteM.containsMouse ? Theme.tonalHover : Theme.tonalMid
                        Text { anchors.centerIn: parent; text: "󰅖"; font.family: Theme.fontIcon; font.pixelSize: 12; color: Theme.fgSurface }
                        MouseArea {
                            id: clsNoteM; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor
                            onClicked: {
                                if (notesWin.dirty) notesWin.saveAllNotes();
                                ShellState.closeAll();
                            }
                        }
                    }
                }

                // ── MULTI-TAB NOTE BAR (+ New Tab, Double-Click/Icon Rename, Close Tab) ──
                RowLayout {
                    Layout.fillWidth: true
                    spacing: 6

                    Flickable {
                        Layout.fillWidth: true
                        implicitHeight: 30
                        contentWidth: tabsRow.implicitWidth
                        clip: true
                        boundsBehavior: Flickable.StopAtBounds

                        Row {
                            id: tabsRow
                            spacing: 6

                            Repeater {
                                model: notesWin.notesList

                                Rectangle {
                                    id: tabPill
                                    required property var modelData
                                    required property int index
                                    readonly property bool isAct: index === notesWin.activeIdx
                                    implicitWidth: tabInner.implicitWidth + 16
                                    implicitHeight: 28
                                    radius: 14
                                    color: isAct ? Theme.primaryContainer : (tabM.containsMouse ? Theme.tonalHover : Theme.tonalLow)
                                    Behavior on color { ColorAnimation { duration: ShellState.animMs(100) } }

                                    RowLayout {
                                        id: tabInner
                                        anchors.centerIn: parent
                                        spacing: 6

                                        Text {
                                            text: tabPill.modelData.title || ("Note " + (tabPill.index + 1))
                                            font.family: Theme.fontUi
                                            font.pixelSize: 11
                                            font.weight: tabPill.isAct ? Font.Bold : Font.Medium
                                            color: tabPill.isAct ? Theme.fgPrimaryContainer : Theme.fgSurfaceVariant
                                        }

                                        Text {
                                            visible: tabPill.isAct && notesWin.notesList.length > 1
                                            text: "󰅖"
                                            font.family: Theme.fontIcon
                                            font.pixelSize: 10
                                            color: tabDelM.containsMouse ? Theme.errorColor : Theme.fgPrimaryContainer
                                            opacity: 0.75
                                            MouseArea {
                                                id: tabDelM; anchors.fill: parent; anchors.margins: -3; hoverEnabled: true; cursorShape: Qt.PointingHandCursor
                                                onClicked: notesWin.deleteTab(tabPill.index)
                                            }
                                        }
                                    }

                                    MouseArea {
                                        id: tabM
                                        anchors.fill: parent
                                        anchors.rightMargin: (tabPill.isAct && notesWin.notesList.length > 1) ? 18 : 0
                                        hoverEnabled: true
                                        cursorShape: Qt.PointingHandCursor
                                        onClicked: notesWin.switchTab(tabPill.index)
                                        onDoubleClicked: {
                                            notesWin.switchTab(tabPill.index);
                                            notesWin.renamingTab = true;
                                            renameInput.text = tabPill.modelData.title || "";
                                            renameInput.forceActiveFocus();
                                            renameInput.selectAll();
                                        }
                                    }
                                }
                            }
                        }
                    }

                    // Rename active tab button
                    Rectangle {
                        implicitWidth: 28; implicitHeight: 28; radius: 14
                        color: renBtnM.containsMouse ? Theme.tonalHover : Theme.tonalMid
                        Text { anchors.centerIn: parent; text: "󰏫"; font.family: Theme.fontIcon; font.pixelSize: 12; color: Theme.fgSurfaceVariant }
                        MouseArea {
                            id: renBtnM; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor
                            onClicked: {
                                notesWin.renamingTab = !notesWin.renamingTab;
                                if (notesWin.renamingTab && notesWin.activeNote) {
                                    renameInput.text = notesWin.activeNote.title || "";
                                    renameInput.forceActiveFocus();
                                    renameInput.selectAll();
                                }
                            }
                        }
                    }

                    // + New Tab button
                    Rectangle {
                        visible: notesWin.notesList.length < 10
                        implicitWidth: 28; implicitHeight: 28; radius: 14
                        color: addTabM.containsMouse ? Theme.primary : Theme.primaryContainer
                        Text { anchors.centerIn: parent; text: "+"; font.family: Theme.fontUi; font.pixelSize: 15; font.bold: true; color: addTabM.containsMouse ? Theme.contrastInk(Theme.primary) : Theme.fgPrimaryContainer }
                        MouseArea { id: addTabM; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: notesWin.addTab() }
                    }
                }

                // Inline tab rename bar
                Rectangle {
                    visible: notesWin.renamingTab
                    Layout.fillWidth: true
                    implicitHeight: 34
                    radius: Theme.rMd
                    color: Theme.tonalMid
                    border.width: 1
                    border.color: Theme.primary

                    RowLayout {
                        anchors.fill: parent; anchors.leftMargin: 10; anchors.rightMargin: 8; spacing: 8
                        Text { text: "󰏫"; font.family: Theme.fontIcon; font.pixelSize: 13; color: Theme.primary }
                        TextInput {
                            id: renameInput
                            Layout.fillWidth: true
                            font.family: Theme.fontUi; font.pixelSize: 12; color: Theme.fgSurface
                            Keys.onReturnPressed: notesWin.renameActiveTab(text)
                            Keys.onEscapePressed: notesWin.renamingTab = false
                        }
                        Rectangle {
                            implicitWidth: okRenLbl.implicitWidth + 14; implicitHeight: 22; radius: 11; color: Theme.primary
                            Text { id: okRenLbl; anchors.centerIn: parent; text: I18n.t("btnApply"); font.family: Theme.fontUi; font.pixelSize: 10; font.bold: true; color: Theme.contrastInk(Theme.primary) }
                            MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: notesWin.renameActiveTab(renameInput.text) }
                        }
                    }
                }

                // ── EDITOR / INTERACTIVE MARKDOWN PREVIEW SURFACE ──
                Rectangle {
                    Layout.fillWidth: true
                    Layout.fillHeight: true
                    radius: Theme.rMd
                    color: Theme.tonalLow
                    border.width: (!notesWin.previewMode && noteEdit.activeFocus) ? 1 : 0
                    border.color: Theme.primary
                    clip: true

                    // A) RAW MARKDOWN EDITOR
                    Flickable {
                        id: noteFlick
                        visible: !notesWin.previewMode
                        anchors.fill: parent
                        anchors.margins: 12
                        contentWidth: width
                        contentHeight: Math.max(height, noteEdit.paintedHeight + 24)
                        clip: true
                        boundsBehavior: Flickable.StopAtBounds

                        TextEdit {
                            id: noteEdit
                            width: noteFlick.width
                            height: Math.max(noteFlick.height, paintedHeight + 24)
                            color: Theme.fgSurface
                            selectionColor: Theme.primaryContainer
                            selectedTextColor: Theme.fgPrimaryContainer
                            font.family: Theme.fontMono
                            font.pixelSize: 13
                            wrapMode: TextEdit.Wrap
                            selectByMouse: true
                            onTextChanged: {
                                if (notesWin._syncingEditor) return;
                                notesWin.dirty = true;
                                saveDebounce.restart();
                            }
                            Keys.priority: Keys.BeforeItem
                            Keys.onPressed: event => {
                                if ((event.modifiers & Qt.ControlModifier) && event.key === Qt.Key_E) {
                                    notesWin.previewMode = !notesWin.previewMode;
                                    event.accepted = true;
                                } else if ((event.modifiers & Qt.ControlModifier) && event.key === Qt.Key_T) {
                                    notesWin.addTab();
                                    event.accepted = true;
                                }
                            }
                            Keys.onEscapePressed: {
                                if (notesWin.dirty) notesWin.saveAllNotes();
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

                    // B) INTERACTIVE MARKDOWN & CLICKABLE CHECKLIST PREVIEW
                    Flickable {
                        id: prevFlick
                        visible: notesWin.previewMode
                        anchors.fill: parent
                        anchors.margins: 14
                        contentWidth: width
                        contentHeight: prevCol.implicitHeight + 16
                        clip: true
                        boundsBehavior: Flickable.StopAtBounds

                        ColumnLayout {
                            id: prevCol
                            width: prevFlick.width
                            spacing: 6

                            Repeater {
                                model: notesWin.previewMode ? notesWin.parsedBlocks : []

                                Item {
                                    id: blkWrap
                                    required property var modelData
                                    Layout.fillWidth: true
                                    implicitHeight: {
                                        if (modelData.kind === "hr") return 10;
                                        if (modelData.kind === "check") return chkRow.implicitHeight + 6;
                                        if (modelData.kind === "bullet") return bulRow.implicitHeight + 2;
                                        return txtBlk.implicitHeight + (modelData.kind === "h1" ? 6 : 2);
                                    }

                                    // Horizontal divider
                                    Rectangle {
                                        visible: blkWrap.modelData.kind === "hr"
                                        anchors.verticalCenter: parent.verticalCenter
                                        anchors.left: parent.left; anchors.right: parent.right
                                        height: 1; color: Theme.hairline
                                    }

                                    // Interactive clickable checkbox row (- [ ] / - [x])
                                    Rectangle {
                                        visible: blkWrap.modelData.kind === "check"
                                        anchors.fill: parent
                                        radius: Theme.rSm
                                        color: chkM.containsMouse ? Theme.tonalHover : "transparent"

                                        RowLayout {
                                            id: chkRow
                                            anchors.left: parent.left; anchors.right: parent.right; anchors.verticalCenter: parent.verticalCenter
                                            anchors.leftMargin: 4; anchors.rightMargin: 4
                                            spacing: 10

                                            Rectangle {
                                                implicitWidth: 18; implicitHeight: 18; radius: 5
                                                color: blkWrap.modelData.checked ? Theme.primary : "transparent"
                                                border.width: 2
                                                border.color: blkWrap.modelData.checked ? Theme.primary : Theme.outline
                                                Text {
                                                    visible: blkWrap.modelData.checked
                                                    anchors.centerIn: parent
                                                    text: "󰄬"
                                                    font.family: Theme.fontIcon; font.pixelSize: 11
                                                    color: Theme.contrastInk(Theme.primary)
                                                }
                                            }

                                            Text {
                                                Layout.fillWidth: true
                                                text: notesWin.formatInlineMd(blkWrap.modelData.text)
                                                textFormat: Text.StyledText
                                                font.family: Theme.fontUi
                                                font.pixelSize: 13
                                                font.strikeout: blkWrap.modelData.checked
                                                color: blkWrap.modelData.checked ? Theme.outline : Theme.fgSurface
                                                wrapMode: Text.WordWrap
                                            }
                                        }

                                        MouseArea {
                                            id: chkM
                                            anchors.fill: parent
                                            hoverEnabled: true
                                            cursorShape: Qt.PointingHandCursor
                                            onClicked: notesWin.toggleCheckboxAtLine(blkWrap.modelData.lineIdx)
                                        }
                                    }

                                    // Bullet point
                                    RowLayout {
                                        id: bulRow
                                        visible: blkWrap.modelData.kind === "bullet"
                                        anchors.left: parent.left; anchors.right: parent.right
                                        anchors.leftMargin: 6
                                        spacing: 8
                                        Rectangle { implicitWidth: 5; implicitHeight: 5; radius: 3; color: Theme.primary; Layout.alignment: Qt.AlignTop; Layout.topMargin: 7 }
                                        Text {
                                            Layout.fillWidth: true
                                            text: notesWin.formatInlineMd(blkWrap.modelData.text)
                                            textFormat: Text.StyledText
                                            font.family: Theme.fontUi; font.pixelSize: 13; color: Theme.fgSurface
                                            wrapMode: Text.WordWrap
                                        }
                                    }

                                    // Headings & regular paragraphs
                                    Text {
                                        id: txtBlk
                                        visible: blkWrap.modelData.kind === "h1" || blkWrap.modelData.kind === "h2" || blkWrap.modelData.kind === "h3" || blkWrap.modelData.kind === "para"
                                        anchors.left: parent.left; anchors.right: parent.right
                                        text: blkWrap.modelData.text.length > 0 ? notesWin.formatInlineMd(blkWrap.modelData.text) : " "
                                        textFormat: Text.StyledText
                                        font.family: Theme.fontUi
                                        font.pixelSize: blkWrap.modelData.kind === "h1" ? 19 : (blkWrap.modelData.kind === "h2" ? 16 : (blkWrap.modelData.kind === "h3" ? 14 : 13))
                                        font.weight: (blkWrap.modelData.kind === "h1" || blkWrap.modelData.kind === "h2" || blkWrap.modelData.kind === "h3") ? Font.Bold : Font.Normal
                                        color: blkWrap.modelData.kind === "h1" ? Theme.primary : Theme.fgSurface
                                        wrapMode: Text.WordWrap
                                    }
                                }
                            }
                        }
                    }
                }

                // ── FOOTER: Checklist Progress + Stats + Shortcuts + Save State ──
                RowLayout {
                    Layout.fillWidth: true
                    spacing: 10

                    Rectangle {
                        visible: notesWin.checklistStats.total > 0
                        implicitWidth: chkStatLbl.implicitWidth + 12
                        implicitHeight: 20
                        radius: 10
                        color: notesWin.checklistStats.done === notesWin.checklistStats.total ? Theme.primaryContainer : Theme.tonalMid
                        Text {
                            id: chkStatLbl
                            anchors.centerIn: parent
                            text: "󰄲 " + notesWin.checklistStats.done + "/" + notesWin.checklistStats.total
                            font.family: Theme.fontMono; font.pixelSize: 9; font.bold: true
                            color: notesWin.checklistStats.done === notesWin.checklistStats.total ? Theme.fgPrimaryContainer : Theme.primary
                        }
                    }

                    Text {
                        text: noteEdit.text.length + " " + I18n.t("notesChars") + "  ·  Ctrl+E Preview  ·  Ctrl+T New Tab"
                        font.family: Theme.fontMono
                        font.pixelSize: 10
                        color: Theme.fgSurfaceVariant
                        Layout.fillWidth: true
                        elide: Text.ElideRight
                    }

                    RowLayout {
                        spacing: 4
                        Text { visible: !notesWin.dirty; text: "󰄬"; font.family: Theme.fontIcon; font.pixelSize: 11; color: Theme.primary }
                        Text {
                            text: notesWin.dirty ? "Saving..." : "Saved"
                            font.family: Theme.fontMono; font.pixelSize: 10
                            color: notesWin.dirty ? Theme.tertiary : Theme.primary
                        }
                    }
                }
            }
        }
    }
}
