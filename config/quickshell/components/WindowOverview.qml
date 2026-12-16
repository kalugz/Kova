import QtQuick
import QtQuick.Layouts
import QtQuick.Effects
import Quickshell
import Quickshell.Wayland
import Quickshell.Hyprland
import "../services"

PanelWindow {
    id: overWin

    // Mission Control / Workspace Overview with live ScreencopyView thumbnails
    WlrLayershell.namespace: "quickshell-glass-overview"
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.keyboardFocus: WlrKeyboardFocus.Exclusive
    exclusionMode: ExclusionMode.Ignore

    implicitWidth: 1060
    implicitHeight: 620
    color: "transparent"

    readonly property real winScreenX: Math.round(((screen ? screen.width : 1920) - overWin.width) / 2)
    readonly property real winScreenY: Math.round(((screen ? screen.height : 1080) - overWin.height) / 2)

    // Wallpaper-only cropped backdrop (avoids duplicating active ScreencopyView streams already in Mission Control grid!)
    VitrumBackdrop {
        id: overBackdrop
        screen: overWin.screen
        active: true
        captureWindows: false
        regionX: Math.max(0, overWin.winScreenX - 44)
        regionY: Math.max(0, overWin.winScreenY - 44)
        regionW: overWin.width + 88
        regionH: overWin.height + 88
    }

    property string query: ""
    property int filterWs: 0 // 0 = All workspaces
    property int selectedIndex: 0
    property bool entered: false

    Component.onCompleted: {
        Qt.callLater(() => { entered = true; });
    }

    // Collect and sort all open Hyprland toplevels
    readonly property var allWindows: {
        const raw = Hyprland.toplevels ? Hyprland.toplevels.values : [];
        const out = [];
        for (let i = 0; i < raw.length; i++) {
            const t = raw[i];
            if (!t) continue;
            const ipc = t.lastIpcObject || {};
            const wsId = t.workspace ? t.workspace.id : (ipc.workspace ? ipc.workspace.id : 0);
            const wsName = t.workspace ? t.workspace.name : (ipc.workspace ? ipc.workspace.name : String(wsId));
            const appClass = ipc.class || (t.wayland ? t.wayland.appId : "") || "";
            const title = t.title || (t.wayland ? t.wayland.title : "") || appClass || "Window";
            const monName = t.monitor ? t.monitor.name : "";
            const isActive = t.wayland ? !!t.wayland.activated : false;
            out.push({
                toplevel: t,
                wayland: t.wayland,
                wsId: wsId,
                wsName: wsName,
                appClass: appClass,
                title: title,
                monitor: monName,
                isActive: isActive,
                address: t.address || ""
            });
        }
        out.sort((a, b) => {
            if (a.wsId !== b.wsId) return a.wsId - b.wsId;
            if (a.isActive !== b.isActive) return a.isActive ? -1 : 1;
            return a.title.localeCompare(b.title);
        });
        return out;
    }

    // Unique occupied workspaces for filter tabs
    readonly property var occupiedWorkspaces: {
        const seen = {};
        const list = [];
        for (let i = 0; i < allWindows.length; i++) {
            const w = allWindows[i];
            if (!seen[w.wsId]) {
                seen[w.wsId] = true;
                list.push({ id: w.wsId, name: w.wsId < 0 ? "Special" : ("WS " + w.wsId) });
            }
        }
        list.sort((a, b) => a.id - b.id);
        return list;
    }

    readonly property var filteredWindows: {
        const q = query.trim().toLowerCase();
        return allWindows.filter(w => {
            if (filterWs !== 0 && w.wsId !== filterWs) return false;
            if (q.length === 0) return true;
            return w.title.toLowerCase().includes(q)
                || w.appClass.toLowerCase().includes(q)
                || ("ws " + w.wsId).includes(q)
                || w.monitor.toLowerCase().includes(q);
        });
    }

    onQueryChanged: selectedIndex = 0
    onFilterWsChanged: selectedIndex = 0

    function resolveIcon(appClass) {
        if (!appClass) return "";
        const entry = DesktopEntries.heuristicLookup(appClass);
        if (entry && entry.icon) {
            const p = Quickshell.iconPath(entry.icon, true);
            if (p && p.length > 0) return p;
        }
        return Quickshell.iconPath(appClass.toLowerCase(), true) || "";
    }

    function moveSelection(delta) {
        const count = filteredWindows.length;
        if (count === 0) return;
        selectedIndex = (selectedIndex + delta + count) % count;
        winGrid.positionViewAtIndex(selectedIndex, GridView.Contain);
    }

    function activateWindow(item) {
        if (!item) return;
        ShellState.closeAll();
        if (item.wsId > 0) {
            Hyprland.dispatch("hl.dsp.focus({ workspace = " + item.wsId + " })");
        }
        if (item.wayland) {
            item.wayland.activate();
        }
    }

    function closeWindow(item) {
        if (!item || !item.wayland) return;
        item.wayland.close();
        if (selectedIndex >= filteredWindows.length - 1 && selectedIndex > 0) {
            selectedIndex -= 1;
        }
    }

    function activateSelected() {
        if (filteredWindows.length > 0 && selectedIndex >= 0 && selectedIndex < filteredWindows.length) {
            activateWindow(filteredWindows[selectedIndex]);
        }
    }

    function closeSelected() {
        if (filteredWindows.length > 0 && selectedIndex >= 0 && selectedIndex < filteredWindows.length) {
            closeWindow(filteredWindows[selectedIndex]);
        }
    }

    FocusScope {
        anchors.fill: parent
        focus: true
        Keys.onEscapePressed: ShellState.closeAll()

        GlassPill {
            backdrop: overBackdrop
            screenX: overWin.winScreenX + x
            screenY: overWin.winScreenY + y
            dropShadow: true
            shadowPad: 12
            refractTintAlpha: Theme.isDark ? 0.30 : 0.36
            anchors.centerIn: parent
            width: 1036
            height: 596
            cornerRadius: 30

            opacity: overWin.entered ? 1.0 : 0.0
            scale: overWin.entered ? 1.0 : 0.93

            Behavior on opacity { NumberAnimation { duration: 180 } }
            Behavior on scale { NumberAnimation { duration: 280; easing.type: Easing.OutBack; easing.overshoot: 0.65 } }

            ColumnLayout {
                anchors.fill: parent
                anchors.margins: 20
                spacing: 14

                // TOP HEADER: Title + Workspace Filters + Search + Close
                RowLayout {
                    Layout.fillWidth: true
                    spacing: 10

                    Text {
                        text: "󰖲"
                        font.family: Theme.fontIcon
                        font.pixelSize: 20
                        color: Theme.primary
                    }

                    Text {
                        text: I18n.t("overviewTitle")
                        font.family: Theme.fontUi
                        font.pixelSize: 16
                        font.weight: Font.Bold
                        color: Theme.fgSurface
                    }

                    // Window count badge
                    Rectangle {
                        implicitWidth: cntLbl.implicitWidth + 14
                        implicitHeight: 22
                        radius: 11
                        color: Qt.rgba(Theme.primary.r, Theme.primary.g, Theme.primary.b, 0.22)
                        Text {
                            id: cntLbl
                            anchors.centerIn: parent
                            text: String(overWin.filteredWindows.length)
                            font.family: Theme.fontMono
                            font.pixelSize: 11
                            font.bold: true
                            color: Theme.primary
                        }
                    }

                    // Workspace filter pills
                    Row {
                        spacing: 5
                        Layout.leftMargin: 6

                        GlassPill {
                            implicitWidth: allLbl.implicitWidth + 18
                            implicitHeight: 28
                            cornerRadius: 14
                            interactive: true
                            active: overWin.filterWs === 0
                            Text {
                                id: allLbl
                                anchors.centerIn: parent
                                text: I18n.t("overviewAll")
                                font.family: Theme.fontUi
                                font.pixelSize: 11
                                font.weight: parent.active ? Font.DemiBold : Font.Normal
                                color: parent.active ? Theme.fgPrimaryContainer : Theme.fgSurface
                            }
                            MouseArea {
                                anchors.fill: parent
                                cursorShape: Qt.PointingHandCursor
                                onClicked: overWin.filterWs = 0
                            }
                        }

                        Repeater {
                            model: overWin.occupiedWorkspaces

                            GlassPill {
                                required property var modelData
                                implicitWidth: wsBtnLbl.implicitWidth + 16
                                implicitHeight: 28
                                cornerRadius: 14
                                interactive: true
                                active: overWin.filterWs === modelData.id

                                Text {
                                    id: wsBtnLbl
                                    anchors.centerIn: parent
                                    text: parent.modelData.name
                                    font.family: Theme.fontMono
                                    font.pixelSize: 10
                                    font.bold: parent.active
                                    color: parent.active ? Theme.fgPrimaryContainer : Theme.fgSurface
                                }
                                MouseArea {
                                    anchors.fill: parent
                                    cursorShape: Qt.PointingHandCursor
                                    onClicked: overWin.filterWs = parent.modelData.id
                                }
                            }
                        }
                    }

                    Item { Layout.fillWidth: true }

                    // Search box
                    GlassPill {
                        implicitWidth: 230
                        implicitHeight: 36
                        cornerRadius: 18
                        active: searchInput.activeFocus

                        RowLayout {
                            anchors.fill: parent
                            anchors.leftMargin: 12
                            anchors.rightMargin: 12
                            spacing: 8

                            Text { text: "󰍉"; font.family: Theme.fontIcon; font.pixelSize: 15; color: Theme.primary }

                            TextInput {
                                id: searchInput
                                Layout.fillWidth: true
                                font.family: Theme.fontUi
                                font.pixelSize: 13
                                color: Theme.fgSurface
                                selectionColor: Theme.primaryContainer
                                selectedTextColor: Theme.fgPrimaryContainer
                                clip: true
                                focus: true

                                onTextChanged: overWin.query = text
                                Component.onCompleted: forceActiveFocus()

                                Keys.onEscapePressed: {
                                    if (text.length > 0) text = "";
                                    else ShellState.closeAll();
                                }
                                Keys.onTabPressed: overWin.moveSelection(1)
                                Keys.onBacktabPressed: overWin.moveSelection(-1)
                                Keys.onRightPressed: overWin.moveSelection(1)
                                Keys.onLeftPressed: overWin.moveSelection(-1)
                                Keys.onDownPressed: overWin.moveSelection(3)
                                Keys.onUpPressed: overWin.moveSelection(-3)
                                Keys.onReturnPressed: overWin.activateSelected()
                                Keys.onEnterPressed: overWin.activateSelected()
                                Keys.onDeletePressed: {
                                    if (text.length === 0) overWin.closeSelected();
                                }

                                Text {
                                    anchors.verticalCenter: parent.verticalCenter
                                    text: I18n.t("overviewSearch")
                                    font.family: Theme.fontUi
                                    font.pixelSize: 12
                                    color: Theme.fgSurfaceVariant
                                    opacity: 0.72
                                    visible: searchInput.text.length === 0
                                }
                            }
                        }
                    }

                    // Close overview button
                    GlassPill {
                        implicitWidth: 36
                        implicitHeight: 36
                        cornerRadius: 18
                        interactive: true
                        Text { anchors.centerIn: parent; text: "󰅖"; font.family: Theme.fontIcon; font.pixelSize: 14; color: Theme.fgSurface }
                        MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: ShellState.closeAll() }
                    }
                }

                // 3-COLUMN LIVE WINDOW PREVIEW GRID
                GridView {
                    id: winGrid
                    Layout.fillWidth: true
                    Layout.fillHeight: true
                    cellWidth: Math.floor(width / 3)
                    cellHeight: 224
                    clip: true
                    boundsBehavior: Flickable.StopAtBounds
                    model: overWin.filteredWindows

                    delegate: Item {
                        id: cellWrap
                        required property var modelData
                        required property int index

                        readonly property bool isSelected: index === overWin.selectedIndex
                        readonly property string iconSrc: overWin.resolveIcon(modelData.appClass)

                        width: winGrid.cellWidth
                        height: winGrid.cellHeight

                        Rectangle {
                            id: winCard
                            anchors.fill: parent
                            anchors.margins: 6
                            radius: 20
                            color: cellWrap.isSelected
                                ? Qt.rgba(Theme.primaryContainer.r, Theme.primaryContainer.g, Theme.primaryContainer.b, ShellState.liquidGlass ? 0.56 : 0.72)
                                : (cardMouse.containsMouse
                                    ? Qt.rgba(Theme.surfaceContainerHigh.r, Theme.surfaceContainerHigh.g, Theme.surfaceContainerHigh.b, 0.45)
                                    : Qt.rgba(Theme.surfaceContainerHigh.r, Theme.surfaceContainerHigh.g, Theme.surfaceContainerHigh.b, Theme.isDark ? 0.24 : 0.34))
                            border.width: cellWrap.isSelected ? 1.8 : 1
                            border.color: cellWrap.isSelected
                                ? Theme.primary
                                : (cellWrap.modelData.isActive
                                    ? Qt.rgba(Theme.tertiary.r, Theme.tertiary.g, Theme.tertiary.b, 0.55)
                                    : Qt.rgba(1, 1, 1, Theme.isDark ? 0.14 : 0.38))

                            scale: cellWrap.isSelected ? 1.02 : 1.0
                            Behavior on scale { NumberAnimation { duration: 160; easing.type: Easing.OutCubic } }
                            Behavior on color { ColorAnimation { duration: 140 } }

                            MouseArea {
                                id: cardMouse
                                anchors.fill: parent
                                hoverEnabled: true
                                cursorShape: Qt.PointingHandCursor
                                onEntered: overWin.selectedIndex = cellWrap.index
                                onClicked: overWin.activateWindow(cellWrap.modelData)
                            }

                            ColumnLayout {
                                anchors.fill: parent
                                anchors.margins: 10
                                spacing: 8

                                // Live ScreencopyView Thumbnail Area
                                Rectangle {
                                    id: previewBox
                                    Layout.fillWidth: true
                                    Layout.fillHeight: true
                                    radius: 14
                                    color: Qt.rgba(Theme.surface.r, Theme.surface.g, Theme.surface.b, Theme.isDark ? 0.48 : 0.36)
                                    clip: true

                                    // Fallback centered icon while screencopy loads or if unavailable
                                    Item {
                                        anchors.centerIn: parent
                                        width: 48
                                        height: 48
                                        visible: !scView.hasContent

                                        Image {
                                            id: fbIcon
                                            anchors.fill: parent
                                            source: cellWrap.iconSrc
                                            sourceSize.width: 96
                                            sourceSize.height: 96
                                            fillMode: Image.PreserveAspectFit
                                            asynchronous: true
                                            visible: status === Image.Ready
                                        }
                                        Text {
                                            anchors.centerIn: parent
                                            text: "󰖲"
                                            font.family: Theme.fontIcon
                                            font.pixelSize: 32
                                            color: Theme.primary
                                            visible: fbIcon.status !== Image.Ready
                                        }
                                    }

                                    // Live rounded window thumbnail via Wayland screencopy
                                    Item {
                                        anchors.centerIn: parent
                                        width: Math.min(previewBox.width, scView.implicitWidth > 0 ? scView.implicitWidth : previewBox.width)
                                        height: Math.min(previewBox.height, scView.implicitHeight > 0 ? scView.implicitHeight : previewBox.height)
                                        visible: scView.hasContent

                                        ScreencopyView {
                                            id: scView
                                            anchors.fill: parent
                                            captureSource: cellWrap.modelData.wayland
                                            live: true
                                            constraintSize: Qt.size(previewBox.width, previewBox.height)
                                            visible: false
                                        }

                                        Rectangle {
                                            id: pMask
                                            anchors.fill: parent
                                            radius: 12
                                            visible: false
                                            layer.enabled: true
                                            layer.smooth: true
                                        }

                                        MultiEffect {
                                            anchors.fill: parent
                                            source: scView
                                            maskEnabled: true
                                            maskSource: pMask
                                            maskThresholdMin: 0.5
                                            maskSpreadAtMin: 1.0
                                        }
                                    }

                                    // Top-left Workspace & Monitor badge
                                    Rectangle {
                                        anchors.top: parent.top
                                        anchors.left: parent.left
                                        anchors.margins: 7
                                        implicitWidth: wsBadgeRow.implicitWidth + 14
                                        implicitHeight: 20
                                        radius: 10
                                        color: Qt.rgba(Theme.surfaceContainer.r, Theme.surfaceContainer.g, Theme.surfaceContainer.b, 0.80)
                                        border.width: 1
                                        border.color: Qt.rgba(1, 1, 1, 0.16)

                                        RowLayout {
                                            id: wsBadgeRow
                                            anchors.centerIn: parent
                                            spacing: 5
                                            Text {
                                                text: cellWrap.modelData.wsId < 0 ? "Special" : ("WS " + cellWrap.modelData.wsId)
                                                font.family: Theme.fontMono
                                                font.pixelSize: 9
                                                font.bold: true
                                                color: Theme.primary
                                            }
                                            Text {
                                                visible: cellWrap.modelData.monitor.length > 0
                                                text: "• " + cellWrap.modelData.monitor
                                                font.family: Theme.fontMono
                                                font.pixelSize: 9
                                                color: Theme.fgSurfaceVariant
                                            }
                                        }
                                    }

                                    // Top-right Close Window button
                                    Rectangle {
                                        anchors.top: parent.top
                                        anchors.right: parent.right
                                        anchors.margins: 7
                                        width: 24
                                        height: 24
                                        radius: 12
                                        color: closeWinMouse.containsMouse
                                            ? Theme.errorColor
                                            : Qt.rgba(Theme.surfaceContainer.r, Theme.surfaceContainer.g, Theme.surfaceContainer.b, 0.82)
                                        opacity: (cardMouse.containsMouse || cellWrap.isSelected || closeWinMouse.containsMouse) ? 1.0 : 0.0
                                        Behavior on opacity { NumberAnimation { duration: 140 } }
                                        Behavior on color { ColorAnimation { duration: 120 } }

                                        Text {
                                            anchors.centerIn: parent
                                            text: "󰅖"
                                            font.family: Theme.fontIcon
                                            font.pixelSize: 11
                                            color: closeWinMouse.containsMouse ? Theme.surface : Theme.fgSurface
                                        }

                                        MouseArea {
                                            id: closeWinMouse
                                            anchors.fill: parent
                                            hoverEnabled: true
                                            cursorShape: Qt.PointingHandCursor
                                            onClicked: overWin.closeWindow(cellWrap.modelData)
                                        }
                                    }
                                }

                                // Bottom Window Icon + Title + App Class
                                RowLayout {
                                    Layout.fillWidth: true
                                    spacing: 8

                                    Item {
                                        implicitWidth: 24
                                        implicitHeight: 24

                                        Image {
                                            id: smIcon
                                            anchors.fill: parent
                                            source: cellWrap.iconSrc
                                            sourceSize.width: 48
                                            sourceSize.height: 48
                                            fillMode: Image.PreserveAspectFit
                                            asynchronous: true
                                            visible: status === Image.Ready
                                        }
                                        Text {
                                            anchors.centerIn: parent
                                            text: "󰣆"
                                            font.family: Theme.fontIcon
                                            font.pixelSize: 16
                                            color: Theme.primary
                                            visible: smIcon.status !== Image.Ready
                                        }
                                    }

                                    ColumnLayout {
                                        Layout.fillWidth: true
                                        spacing: 0

                                        Text {
                                            Layout.fillWidth: true
                                            text: cellWrap.modelData.title
                                            font.family: Theme.fontUi
                                            font.pixelSize: 12
                                            font.weight: Font.DemiBold
                                            color: cellWrap.isSelected ? Theme.fgPrimaryContainer : Theme.fgSurface
                                            elide: Text.ElideRight
                                        }

                                        Text {
                                            Layout.fillWidth: true
                                            text: cellWrap.modelData.appClass
                                            font.family: Theme.fontMono
                                            font.pixelSize: 9
                                            color: Theme.fgSurfaceVariant
                                            elide: Text.ElideRight
                                        }
                                    }
                                }
                            }
                        }
                    }

                    // Empty state
                    ColumnLayout {
                        anchors.centerIn: parent
                        visible: overWin.filteredWindows.length === 0
                        spacing: 8

                        Text {
                            Layout.alignment: Qt.AlignHCenter
                            text: "󰖲"
                            font.family: Theme.fontIcon
                            font.pixelSize: 38
                            color: Theme.outline
                        }

                        Text {
                            Layout.alignment: Qt.AlignHCenter
                            text: overWin.allWindows.length === 0 ? I18n.t("overviewEmpty") : I18n.t("overviewNoMatch")
                            font.family: Theme.fontUi
                            font.pixelSize: 14
                            color: Theme.fgSurfaceVariant
                        }
                    }
                }

                // Footer hints
                RowLayout {
                    Layout.fillWidth: true

                    Text {
                        text: I18n.t("overviewFooter")
                        font.family: Theme.fontMono
                        font.pixelSize: 11
                        color: Theme.fgSurfaceVariant
                        Layout.fillWidth: true
                    }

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
}
