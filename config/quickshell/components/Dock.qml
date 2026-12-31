import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Wayland
import Quickshell.Hyprland
import "../services"

PanelWindow {
    id: dockWin

    // Kova Smart Intellihide Dock v2 — Pure Material 3 Expressive Tonal Dock
    // Features: Pinned Apps + Running Unpinned Apps, Lazy Live ScreencopyView Hover Previews (0% idle GPU),
    // Inline Right-Click Context Menu (Pin/Unpin, New Window, Focus, Close All), Cosine Wave Zoom.
    WlrLayershell.namespace: "quickshell-glass-dock"
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.keyboardFocus: WlrKeyboardFocus.None
    exclusionMode: ExclusionMode.Ignore

    anchors {
        bottom: true
    }

    readonly property bool isSculptedDock: {
        const st = ShellState.dockStyle || "auto";
        if (st === "sculpted") return true;
        if (st === "floating") return false;
        return ShellState.barStyle === "crown" || ShellState.barStyle === "attached" || ShellState.barStyle === "island";
    }

    readonly property int dockMarginBottom: ShellState.barPosition === "bottom"
        ? (isSculptedDock
            ? (ShellState.barStyle === "crown" ? Math.max(32, (ShellState.barHeight || 42) - 4) : (ShellState.barHeight || 42))
            : (ShellState.barHeight + (ShellState.barStyle === "attached" ? 4 : 14)))
        : 0

    margins {
        bottom: dockMarginBottom
    }

    property bool hoverRevealed: false
    property string hoveredTooltip: ""
    property string hoveredMatch: ""
    property bool tipCardHovered: false
    property real hoverRowX: -9999
    property real tooltipTargetX: width * 0.5

    // Inline right-click context menu state
    property bool ctxOpen: false
    property bool ctxHovered: false
    property var ctxEntry: null
    property bool ctxIsPinned: false
    property real ctxAnchorX: width * 0.5

    readonly property var hoveredAppWindows: hoveredMatch.length > 0 ? matchingWindows(hoveredMatch) : []
    readonly property var ctxAppWindows: (ctxOpen && ctxEntry && ctxEntry.match) ? matchingWindows(ctxEntry.match) : []

    function matchesWindow(cls, title, matchStr) {
        if (!matchStr) return false;
        const m = String(matchStr).toLowerCase();
        const c = String(cls || "").toLowerCase();
        const t = String(title || "").toLowerCase();
        return c.includes(m) || (m === "nvim" && t.includes("nvim")) || (m === "btop" && t.includes("btop"));
    }

    function matchingWindows(matchStr) {
        if (!matchStr || !Hyprland.toplevels) return [];
        const list = Hyprland.toplevels.values;
        const out = [];
        for (let i = 0; i < list.length; i++) {
            const t = list[i];
            if (!t) continue;
            const ipc = t.lastIpcObject || {};
            if (ipc.hidden) continue;
            const cls = ipc.class || (t.wayland ? t.wayland.appId : "") || "";
            const title = t.title || ipc.title || cls || matchStr;
            if (matchesWindow(cls, title, matchStr)) {
                const ws = t.workspace ? t.workspace.id : (ipc.workspace ? ipc.workspace.id : 1);
                out.push({
                    addr: ipc.address || t.address || "",
                    title: title,
                    appClass: cls,
                    ws: ws,
                    wayland: t.wayland || null
                });
            }
        }
        return out.slice(0, 4);
    }

    function resolveAppIcon(iconKey, fallbackClass) {
        if (iconKey) {
            const p = Quickshell.iconPath(iconKey, true);
            if (p && p.length > 0) return p;
        }
        if (fallbackClass) {
            const de = DesktopEntries.heuristicLookup(fallbackClass);
            if (de && de.icon) {
                const p2 = Quickshell.iconPath(de.icon, true);
                if (p2 && p2.length > 0) return p2;
            }
            const p3 = Quickshell.iconPath(String(fallbackClass).toLowerCase(), true);
            if (p3 && p3.length > 0) return p3;
        }
        return "";
    }

    // Deduplicated open windows whose app class is NOT already pinned on the Dock
    readonly property var runningUnpinnedApps: {
        if (!ShellState.dockShowRunningUnpinned || !Hyprland.toplevels) return [];
        const list = Hyprland.toplevels.values;
        const pinned = pinnedApps || [];
        const seen = {};
        const out = [];
        for (let i = 0; i < list.length; i++) {
            const t = list[i];
            if (!t) continue;
            const ipc = t.lastIpcObject || {};
            if (ipc.hidden) continue;
            const cls = String(ipc.class || (t.wayland ? t.wayland.appId : "") || "").trim();
            if (!cls) continue;
            const title = String(t.title || ipc.title || cls);
            const norm = cls.toLowerCase();
            if (seen[norm]) continue;

            let alreadyPinned = false;
            for (let p = 0; p < pinned.length; p++) {
                if (pinned[p] && matchesWindow(cls, title, pinned[p].match)) {
                    alreadyPinned = true;
                    break;
                }
            }
            if (alreadyPinned) continue;

            seen[norm] = true;
            const de = DesktopEntries.heuristicLookup(cls);
            const appName = (de && de.name) ? de.name : cls;
            const iconKey = (de && de.icon) ? de.icon : norm;
            const cmdArr = (de && de.command && de.command.length > 0) ? [...de.command] : [norm];
            out.push({
                id: de ? (de.id || norm) : norm,
                name: appName,
                match: norm,
                icon: iconKey,
                fallback: appName.slice(0, 1).toUpperCase(),
                cmd: (de && de.runInTerminal) ? ["kitty", "-e"].concat(cmdArr) : cmdArr,
                customCmd: !de
            });
            if (out.length >= 8) break;
        }
        return out;
    }

    function waveFor(item) {
        if (!item || hoverRowX < -1000) return 0.0;
        const cx = item.x + item.width * 0.5;
        const d = Math.abs(hoverRowX - cx);
        const rad = iconBox * 2.35;
        return d < rad ? (0.5 * (1.0 + Math.cos(Math.PI * d / rad))) : 0.0;
    }

    function openContextMenu(entry, isPinnedFlag, anchorXPos) {
        hoveredTooltip = "";
        hoveredMatch = "";
        tipCardHovered = false;
        ctxEntry = entry;
        ctxIsPinned = isPinnedFlag;
        ctxAnchorX = anchorXPos;
        ctxOpen = true;
        hoverRevealed = true;
        hideTimer.stop();
        ctxAutoCloseTimer.stop();
    }

    function closeContextMenu() {
        ctxOpen = false;
        ctxHovered = false;
        ctxEntry = null;
        if (!dockHover.hovered && !sensorHover.hovered) hideTimer.restart();
    }

    Timer {
        id: launchAutoHideTimer
        interval: 220
        repeat: false
        onTriggered: dockWin.hoverRevealed = false
    }

    Timer {
        id: ctxAutoCloseTimer
        interval: 480
        repeat: false
        onTriggered: {
            if (!dockWin.ctxHovered && !dockHover.hovered) {
                dockWin.closeContextMenu();
            }
        }
    }

    readonly property bool workspaceEmpty: {
        if (!screen || !Hyprland.monitors || !Hyprland.toplevels) return true;
        const mons = Hyprland.monitors.values;
        let activeWsId = -1;
        for (let i = 0; i < mons.length; i++) {
            if (mons[i] && mons[i].name === screen.name && mons[i].activeWorkspace) {
                activeWsId = mons[i].activeWorkspace.id;
                break;
            }
        }
        if (activeWsId < 0) return true;

        const wins = Hyprland.toplevels.values;
        for (let j = 0; j < wins.length; j++) {
            const w = wins[j];
            if (!w) continue;
            const wsId = w.workspace ? w.workspace.id : (w.lastIpcObject && w.lastIpcObject.workspace ? w.lastIpcObject.workspace.id : -999);
            if (wsId === activeWsId) return false;
        }
        return true;
    }

    readonly property bool dockShown: {
        if (ShellState.lockTransitioning) return false;
        if (ctxOpen) return true;
        if (ShellState.dockMode === "always") return true;
        if (ShellState.dockMode === "autohide") return hoverRevealed;
        return workspaceEmpty || hoverRevealed;
    }

    readonly property var pinnedApps: ShellState.dockApps
    readonly property int iconBox: Math.max(34, Math.min(54, ShellState.dockIconSize))
    readonly property int iconGlyph: Math.round(iconBox * 0.66)
    readonly property int tileRad: Theme.cornerProfile === "sharp" ? Theme.rSm : Math.round(iconBox * 0.30)

    function launchEntry(entry) {
        if (!entry) return;
        if (entry.id && !entry.customCmd) {
            const de = DesktopEntries.byId(entry.id);
            if (de) { de.execute(); return; }
        }
        if (entry.cmd && entry.cmd.length > 0) {
            Quickshell.execDetached(entry.cmd);
        }
    }

    function focusFirstWindow(matchStr) {
        const wins = matchingWindows(matchStr);
        if (wins.length === 0) return false;
        if (wins[0].addr) Hyprland.dispatch("hl.dsp.focus({ window = 'address:" + wins[0].addr + "' })");
        else Hyprland.dispatch("hl.dsp.focus({ workspace = " + wins[0].ws + " })");
        return true;
    }

    function closeAllAppWindows(matchStr) {
        const wins = matchingWindows(matchStr);
        for (let i = 0; i < wins.length; i++) {
            if (wins[i].addr) Hyprland.dispatch("hl.dsp.window.close({ window = 'address:" + wins[i].addr + "' })");
        }
    }

    function isRunning(matchStr) {
        if (!matchStr || !Hyprland.toplevels) return false;
        const list = Hyprland.toplevels.values;
        for (let i = 0; i < list.length; i++) {
            const t = list[i];
            if (!t) continue;
            const ipc = t.lastIpcObject || {};
            if (ipc.hidden) continue;
            const cls = ipc.class || (t.wayland ? t.wayland.appId : "") || "";
            const title = t.title || ipc.title || "";
            if (matchesWindow(cls, title, matchStr)) return true;
        }
        return false;
    }

    implicitWidth: Math.min(screen ? screen.width : 1920, Math.max(780, dockPill.implicitWidth + 80))
    implicitHeight: dockShown ? (iconBox + 256) : 5
    color: "transparent"

    mask: Region {
        item: dockHitBase
        regions: [
            Region { item: dockPillMask },
            Region { item: dockTipMask },
            Region { item: dockCtxMask }
        ]
    }

    Item {
        id: dockHitBase
        anchors.left: parent.left; anchors.right: parent.right; anchors.bottom: parent.bottom
        height: 6
    }

    Item {
        id: dockPillMask
        x: dockWin.dockShown ? dockPill.x : 0
        y: dockWin.dockShown ? dockPill.y : 0
        width: dockWin.dockShown ? dockPill.width : 0
        height: dockWin.dockShown ? dockPill.height : 0
    }

    Item {
        id: dockTipMask
        x: dockTip.shown ? dockTip.x : 0
        y: dockTip.shown ? dockTip.y : 0
        width: dockTip.shown ? dockTip.width : 0
        height: dockTip.shown ? dockTip.height : 0
    }

    Item {
        id: dockCtxMask
        x: dockWin.ctxOpen ? dockCtxMenu.x : 0
        y: dockWin.ctxOpen ? dockCtxMenu.y : 0
        width: dockWin.ctxOpen ? dockCtxMenu.width : 0
        height: dockWin.ctxOpen ? dockCtxMenu.height : 0
    }

    Timer {
        id: hideTimer
        interval: 340
        repeat: false
        onTriggered: {
            if (!sensorHover.hovered && !dockHover.hovered && !dockWin.tipCardHovered && !dockWin.ctxOpen) {
                dockWin.hoverRevealed = false;
                dockWin.hoveredTooltip = "";
                dockWin.hoveredMatch = "";
            }
        }
    }

    Timer {
        id: tipHideTimer
        interval: 240
        repeat: false
        onTriggered: {
            if (!dockWin.tipCardHovered && !dockHover.hovered) {
                dockWin.hoveredTooltip = "";
                dockWin.hoveredMatch = "";
            }
        }
    }

    // Bottom-edge hover sensor
    Item {
        anchors.left: parent.left; anchors.right: parent.right; anchors.bottom: parent.bottom
        height: 6
        HoverHandler {
            id: sensorHover
            onHoveredChanged: {
                if (hovered) { hideTimer.stop(); dockWin.hoverRevealed = true; }
                else { hideTimer.restart(); }
            }
        }
    }

    // ── GLIDING FLOATING TOOLTIP + LAZY LIVE SCREENCOPYVIEW WINDOW PREVIEWS ──
    Rectangle {
        id: dockTip
        readonly property bool hasWins: dockWin.hoveredAppWindows.length > 0
        readonly property bool liveMode: hasWins && ShellState.dockLivePreviews
        readonly property bool shown: dockWin.dockShown && !dockWin.ctxOpen && dockWin.hoveredTooltip.length > 0
        visible: opacity > 0.01
        opacity: shown ? 1.0 : 0.0
        scale: shown ? 1.0 : 0.93
        x: Math.max(12, Math.min(parent.width - width - 12, Math.round(dockWin.tooltipTargetX - width * 0.5)))
        anchors.bottom: dockPill.top
        anchors.bottomMargin: shown ? 10 : 4
        implicitWidth: liveMode
            ? Math.min(parent.width - 24, liveThumbRow.implicitWidth + 20)
            : (hasWins ? 256 : (tipLbl.implicitWidth + 18))
        implicitHeight: liveMode
            ? (liveCol.implicitHeight + 16)
            : (hasWins ? (dockWinCol.implicitHeight + 16) : 26)
        radius: hasWins ? Theme.rLg : Theme.rSm
        color: Theme.panelBg
        border.width: Theme.isSolid ? 1 : 0
        border.color: Theme.hairline
        clip: true

        Behavior on x { NumberAnimation { duration: ShellState.animMs(155); easing.type: Easing.OutExpo } }
        Behavior on opacity { NumberAnimation { duration: ShellState.animMs(115) } }
        Behavior on scale { NumberAnimation { duration: ShellState.animMs(135); easing.type: Easing.OutCubic } }
        Behavior on anchors.bottomMargin { NumberAnimation { duration: ShellState.animMs(140); easing.type: Easing.OutExpo } }

        HoverHandler {
            onHoveredChanged: {
                dockWin.tipCardHovered = hovered;
                if (hovered) { hideTimer.stop(); tipHideTimer.stop(); }
                else { tipHideTimer.restart(); hideTimer.restart(); }
            }
        }

        // Plain label when app is not running
        Text {
            id: tipLbl
            visible: !dockTip.hasWins
            anchors.centerIn: parent
            text: dockWin.hoveredTooltip
            font.family: Theme.fontUi
            font.pixelSize: 11
            font.weight: Font.Medium
            color: Theme.fgSurface
        }

        // Live ScreencopyView Thumbnails Layout (0% idle GPU: Loader active strictly while hovered)
        ColumnLayout {
            id: liveCol
            visible: dockTip.liveMode
            anchors.left: parent.left
            anchors.right: parent.right
            anchors.top: parent.top
            anchors.margins: 10
            spacing: 7

            RowLayout {
                Layout.fillWidth: true
                spacing: 6
                Text {
                    text: dockWin.hoveredTooltip.toUpperCase() + "  ·  " + dockWin.hoveredAppWindows.length
                    font.family: Theme.fontMono
                    font.pixelSize: 9
                    font.bold: true
                    font.letterSpacing: 0.9
                    color: Theme.primary
                    Layout.leftMargin: 2
                    Layout.fillWidth: true
                }
            }

            Row {
                id: liveThumbRow
                spacing: 8

                Repeater {
                    model: dockTip.liveMode ? dockWin.hoveredAppWindows : []

                    Rectangle {
                        id: liveCard
                        required property var modelData
                        width: 174
                        height: 122
                        radius: Theme.rMd
                        color: lcM.containsMouse ? Theme.primaryContainer : Theme.tonalMid
                        border.width: lcM.containsMouse ? 1 : 0
                        border.color: Qt.rgba(Theme.primary.r, Theme.primary.g, Theme.primary.b, 0.55)
                        clip: true
                        Behavior on color { ColorAnimation { duration: ShellState.animMs(100) } }

                        ColumnLayout {
                            anchors.fill: parent
                            anchors.margins: 5
                            spacing: 4

                            // Compact card header: WS badge + title + close
                            RowLayout {
                                Layout.fillWidth: true
                                spacing: 5

                                Rectangle {
                                    implicitWidth: 18; implicitHeight: 15; radius: 4
                                    color: lcM.containsMouse ? Theme.primary : Theme.tonalHigh
                                    Text {
                                        anchors.centerIn: parent
                                        text: String(liveCard.modelData.ws)
                                        font.family: Theme.fontMono; font.pixelSize: 9; font.bold: true
                                        color: lcM.containsMouse ? Theme.contrastInk(Theme.primary) : Theme.fgSurfaceVariant
                                    }
                                }

                                Text {
                                    text: liveCard.modelData.title
                                    font.family: Theme.fontUi; font.pixelSize: 10
                                    font.weight: lcM.containsMouse ? Font.DemiBold : Font.Normal
                                    color: lcM.containsMouse ? Theme.fgPrimaryContainer : Theme.fgSurface
                                    elide: Text.ElideRight
                                    Layout.fillWidth: true
                                }

                                Rectangle {
                                    implicitWidth: 16; implicitHeight: 16; radius: 8
                                    color: lcClsM.containsMouse ? Qt.rgba(Theme.errorColor.r, Theme.errorColor.g, Theme.errorColor.b, 0.25) : "transparent"
                                    Text {
                                        anchors.centerIn: parent
                                        text: "󰅖"
                                        font.family: Theme.fontIcon; font.pixelSize: 10
                                        color: lcClsM.containsMouse ? Theme.errorColor : Theme.fgSurfaceVariant
                                    }
                                    MouseArea {
                                        id: lcClsM
                                        anchors.fill: parent; anchors.margins: -3
                                        hoverEnabled: true; cursorShape: Qt.PointingHandCursor
                                        onClicked: {
                                            if (liveCard.modelData.addr) Hyprland.dispatch("hl.dsp.window.close({ window = 'address:" + liveCard.modelData.addr + "' })");
                                        }
                                    }
                                }
                            }

                            // Live ScreencopyView viewport (lazy-loaded!)
                            Rectangle {
                                Layout.fillWidth: true
                                Layout.fillHeight: true
                                radius: Theme.rSm
                                clip: true
                                color: Qt.rgba(Theme.surface.r, Theme.surface.g, Theme.surface.b, 0.55)

                                Loader {
                                    id: scLoader
                                    anchors.fill: parent
                                    active: dockTip.shown && dockTip.liveMode && liveCard.modelData.wayland !== null
                                    sourceComponent: ScreencopyView {
                                        anchors.fill: parent
                                        captureSource: liveCard.modelData.wayland
                                        constraintSize: Qt.size(220, 140)
                                        live: true
                                    }
                                }

                                // Fallback app icon while first Wayland frame arrives
                                Image {
                                    readonly property string fbIcon: dockWin.resolveAppIcon("", liveCard.modelData.appClass)
                                    visible: (!scLoader.item || !scLoader.item.hasContent) && fbIcon.length > 0
                                    anchors.centerIn: parent
                                    width: 30; height: 30
                                    source: fbIcon
                                    sourceSize.width: 36; sourceSize.height: 36
                                    fillMode: Image.PreserveAspectFit
                                    asynchronous: true
                                }
                            }
                        }

                        MouseArea {
                            id: lcM
                            anchors.fill: parent
                            anchors.topMargin: 22
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onClicked: {
                                if (liveCard.modelData.addr) Hyprland.dispatch("hl.dsp.focus({ window = 'address:" + liveCard.modelData.addr + "' })");
                                else Hyprland.dispatch("hl.dsp.focus({ workspace = " + liveCard.modelData.ws + " })");
                                dockWin.tipCardHovered = false;
                                dockWin.hoveredTooltip = "";
                                dockWin.hoveredMatch = "";
                                dockWin.hoverRevealed = false;
                            }
                        }
                    }
                }
            }
        }

        // Compact text fallback list when live previews are disabled
        ColumnLayout {
            id: dockWinCol
            visible: dockTip.hasWins && !dockTip.liveMode
            anchors.left: parent.left
            anchors.right: parent.right
            anchors.top: parent.top
            anchors.margins: 8
            spacing: 4

            Text {
                text: dockWin.hoveredTooltip.toUpperCase() + "  ·  " + dockWin.hoveredAppWindows.length
                font.family: Theme.fontMono; font.pixelSize: 9; font.bold: true; font.letterSpacing: 0.9
                color: Theme.primary; Layout.leftMargin: 4
            }

            Repeater {
                model: (dockTip.hasWins && !dockTip.liveMode) ? dockWin.hoveredAppWindows : []
                Rectangle {
                    id: dwItem
                    required property var modelData
                    Layout.fillWidth: true
                    implicitHeight: 28
                    radius: Theme.rSm
                    color: dwM.containsMouse ? Theme.primaryContainer : Theme.tonalMid

                    RowLayout {
                        anchors.fill: parent
                        anchors.leftMargin: 8; anchors.rightMargin: 6
                        spacing: 6
                        Rectangle {
                            implicitWidth: 20; implicitHeight: 16; radius: 4
                            color: dwM.containsMouse ? Theme.primary : Theme.tonalHigh
                            Text {
                                anchors.centerIn: parent
                                text: String(dwItem.modelData.ws)
                                font.family: Theme.fontMono; font.pixelSize: 9; font.bold: true
                                color: dwM.containsMouse ? Theme.contrastInk(Theme.primary) : Theme.fgSurfaceVariant
                            }
                        }
                        Text {
                            text: dwItem.modelData.title
                            font.family: Theme.fontUi; font.pixelSize: 11
                            font.weight: dwM.containsMouse ? Font.DemiBold : Font.Normal
                            color: dwM.containsMouse ? Theme.fgPrimaryContainer : Theme.fgSurface
                            elide: Text.ElideRight; Layout.fillWidth: true
                        }
                        Text {
                            text: "󰅖"
                            font.family: Theme.fontIcon; font.pixelSize: 11
                            color: dwClsM.containsMouse ? Theme.errorColor : Theme.fgSurfaceVariant
                            opacity: 0.72
                            MouseArea {
                                id: dwClsM
                                anchors.fill: parent; anchors.margins: -4
                                hoverEnabled: true; cursorShape: Qt.PointingHandCursor
                                onClicked: {
                                    if (dwItem.modelData.addr) Hyprland.dispatch("hl.dsp.window.close({ window = 'address:" + dwItem.modelData.addr + "' })");
                                }
                            }
                        }
                    }

                    MouseArea {
                        id: dwM
                        anchors.fill: parent
                        anchors.rightMargin: 22
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: {
                            if (dwItem.modelData.addr) Hyprland.dispatch("hl.dsp.focus({ window = 'address:" + dwItem.modelData.addr + "' })");
                            else Hyprland.dispatch("hl.dsp.focus({ workspace = " + dwItem.modelData.ws + " })");
                            dockWin.tipCardHovered = false;
                            dockWin.hoveredTooltip = "";
                            dockWin.hoveredMatch = "";
                            dockWin.hoverRevealed = false;
                        }
                    }
                }
            }
        }
    }

    // ── FLOATING RIGHT-CLICK CONTEXT MENU FOR DOCK APPS ──
    Rectangle {
        id: dockCtxMenu
        visible: opacity > 0.01
        opacity: dockWin.ctxOpen ? 1.0 : 0.0
        scale: dockWin.ctxOpen ? 1.0 : 0.92
        x: Math.max(12, Math.min(parent.width - width - 12, Math.round(dockWin.ctxAnchorX - width * 0.5)))
        anchors.bottom: dockPill.top
        anchors.bottomMargin: dockWin.ctxOpen ? 10 : 4
        implicitWidth: 214
        implicitHeight: ctxCol.implicitHeight + 14
        radius: Theme.rLg
        color: Theme.panelBg
        border.width: Theme.isSolid ? 1 : 0
        border.color: Theme.hairline
        clip: true
        z: 10

        Behavior on opacity { NumberAnimation { duration: ShellState.animMs(115) } }
        Behavior on scale { NumberAnimation { duration: ShellState.animMs(140); easing.type: Easing.OutCubic } }
        Behavior on anchors.bottomMargin { NumberAnimation { duration: ShellState.animMs(140); easing.type: Easing.OutExpo } }

        HoverHandler {
            onHoveredChanged: {
                dockWin.ctxHovered = hovered;
                if (hovered) { hideTimer.stop(); ctxAutoCloseTimer.stop(); }
                else if (dockWin.ctxOpen) { ctxAutoCloseTimer.restart(); }
            }
        }

        ColumnLayout {
            id: ctxCol
            anchors.left: parent.left
            anchors.right: parent.right
            anchors.top: parent.top
            anchors.margins: 7
            spacing: 3

            // Header: App Name + close menu X
            RowLayout {
                Layout.fillWidth: true
                Layout.leftMargin: 7
                Layout.rightMargin: 5
                Layout.bottomMargin: 2
                spacing: 6

                Text {
                    text: dockWin.ctxEntry ? dockWin.ctxEntry.name : ""
                    font.family: Theme.fontUi
                    font.pixelSize: 11
                    font.weight: Font.Bold
                    color: Theme.primary
                    elide: Text.ElideRight
                    Layout.fillWidth: true
                }

                Text {
                    text: "󰅖"
                    font.family: Theme.fontIcon
                    font.pixelSize: 11
                    color: Theme.fgSurfaceVariant
                    MouseArea {
                        anchors.fill: parent; anchors.margins: -4
                        cursorShape: Qt.PointingHandCursor
                        onClicked: dockWin.closeContextMenu()
                    }
                }
            }

            // Action 1: New Window / Launch
            Rectangle {
                Layout.fillWidth: true
                implicitHeight: 30
                radius: Theme.rSm
                color: ctxNewM.containsMouse ? Theme.tonalHover : "transparent"
                RowLayout {
                    anchors.fill: parent; anchors.leftMargin: 8; anchors.rightMargin: 8; spacing: 8
                    Text { text: "󰏌"; font.family: Theme.fontIcon; font.pixelSize: 13; color: Theme.primary }
                    Text { text: I18n.t("dockNewWindow"); font.family: Theme.fontUi; font.pixelSize: 12; color: Theme.fgSurface; Layout.fillWidth: true }
                }
                MouseArea {
                    id: ctxNewM; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor
                    onClicked: {
                        const ent = dockWin.ctxEntry;
                        dockWin.closeContextMenu();
                        dockWin.launchEntry(ent);
                        launchAutoHideTimer.restart();
                    }
                }
            }

            // Action 2: Focus Window (when running)
            Rectangle {
                visible: dockWin.ctxAppWindows.length > 0
                Layout.fillWidth: true
                implicitHeight: 30
                radius: Theme.rSm
                color: ctxFocM.containsMouse ? Theme.tonalHover : "transparent"
                RowLayout {
                    anchors.fill: parent; anchors.leftMargin: 8; anchors.rightMargin: 8; spacing: 8
                    Text { text: "󰖲"; font.family: Theme.fontIcon; font.pixelSize: 13; color: Theme.secondary }
                    Text { text: I18n.t("dockFocusApp"); font.family: Theme.fontUi; font.pixelSize: 12; color: Theme.fgSurface; Layout.fillWidth: true }
                }
                MouseArea {
                    id: ctxFocM; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor
                    onClicked: {
                        const m = dockWin.ctxEntry ? dockWin.ctxEntry.match : "";
                        dockWin.closeContextMenu();
                        dockWin.focusFirstWindow(m);
                        launchAutoHideTimer.restart();
                    }
                }
            }

            // Action 3: Pin to Dock / Unpin from Dock
            Rectangle {
                Layout.fillWidth: true
                implicitHeight: 30
                radius: Theme.rSm
                color: ctxPinM.containsMouse ? Theme.primaryContainer : "transparent"
                RowLayout {
                    anchors.fill: parent; anchors.leftMargin: 8; anchors.rightMargin: 8; spacing: 8
                    Text {
                        text: dockWin.ctxIsPinned ? "󰐄" : "󰐃"
                        font.family: Theme.fontIcon; font.pixelSize: 13
                        color: ctxPinM.containsMouse ? Theme.fgPrimaryContainer : Theme.tertiary
                    }
                    Text {
                        text: dockWin.ctxIsPinned ? I18n.t("dockUnpinApp") : I18n.t("dockPinApp")
                        font.family: Theme.fontUi; font.pixelSize: 12
                        color: ctxPinM.containsMouse ? Theme.fgPrimaryContainer : Theme.fgSurface
                        Layout.fillWidth: true
                    }
                }
                MouseArea {
                    id: ctxPinM; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor
                    onClicked: {
                        const ent = dockWin.ctxEntry;
                        const wasPinned = dockWin.ctxIsPinned;
                        dockWin.closeContextMenu();
                        if (wasPinned && ent) ShellState.unpinDockAppByMatch(ent.match || ent.id);
                        else if (ent) ShellState.pinRunningAppToDock(ent);
                    }
                }
            }

            // Action 4: Close All Windows (when running)
            Rectangle {
                visible: dockWin.ctxAppWindows.length > 0
                Layout.fillWidth: true
                implicitHeight: 30
                radius: Theme.rSm
                color: ctxClsM.containsMouse ? Qt.rgba(Theme.errorColor.r, Theme.errorColor.g, Theme.errorColor.b, 0.22) : "transparent"
                RowLayout {
                    anchors.fill: parent; anchors.leftMargin: 8; anchors.rightMargin: 8; spacing: 8
                    Text { text: "󰅖"; font.family: Theme.fontIcon; font.pixelSize: 13; color: Theme.errorColor }
                    Text {
                        text: I18n.t("dockCloseAll") + " (" + dockWin.ctxAppWindows.length + ")"
                        font.family: Theme.fontUi; font.pixelSize: 12
                        color: Theme.errorColor
                        Layout.fillWidth: true
                    }
                }
                MouseArea {
                    id: ctxClsM; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor
                    onClicked: {
                        const m = dockWin.ctxEntry ? dockWin.ctxEntry.match : "";
                        dockWin.closeContextMenu();
                        dockWin.closeAllAppWindows(m);
                    }
                }
            }

            Rectangle {
                Layout.fillWidth: true
                implicitHeight: 1
                Layout.leftMargin: 6; Layout.rightMargin: 6
                color: Theme.hairline
            }

            // Action 5: Dock Settings
            Rectangle {
                Layout.fillWidth: true
                implicitHeight: 28
                radius: Theme.rSm
                color: ctxSetM.containsMouse ? Theme.tonalHover : "transparent"
                RowLayout {
                    anchors.fill: parent; anchors.leftMargin: 8; anchors.rightMargin: 8; spacing: 8
                    Text { text: "󰒓"; font.family: Theme.fontIcon; font.pixelSize: 13; color: Theme.fgSurfaceVariant }
                    Text { text: I18n.t("dockSettingsAction"); font.family: Theme.fontUi; font.pixelSize: 11; color: Theme.fgSurfaceVariant; Layout.fillWidth: true }
                }
                MouseArea {
                    id: ctxSetM; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor
                    onClicked: {
                        dockWin.closeContextMenu();
                        dockWin.hoverRevealed = false;
                        ShellState.toggleSettings(2);
                    }
                }
            }
        }
    }

    // ── MAIN KOVA M3 EXPRESSIVE DOCK CAPSULE (Sculpted Crown Edge-Fused OR Floating Pill) ──
    Item {
        id: dockPill
        anchors.horizontalCenter: parent.horizontalCenter
        anchors.bottom: parent.bottom
        anchors.bottomMargin: dockWin.dockShown ? (dockWin.isSculptedDock ? 0 : 10) : -(dockWin.iconBox + 34)
        implicitWidth: dockRow.implicitWidth + (dockWin.isSculptedDock ? 56 : 20)
        implicitHeight: dockWin.iconBox + (dockWin.isSculptedDock ? 16 : 18)
        opacity: dockWin.dockShown ? 1.0 : 0.0
        scale: dockWin.isSculptedDock ? 1.0 : (dockWin.dockShown ? 1.0 : 0.94)
        transformOrigin: Item.Bottom

        Behavior on anchors.bottomMargin { NumberAnimation { duration: ShellState.animMs(dockWin.dockShown ? 210 : 150); easing.type: Easing.OutExpo } }
        Behavior on opacity { NumberAnimation { duration: ShellState.animMs(135) } }
        Behavior on scale { NumberAnimation { duration: ShellState.animMs(185); easing.type: Easing.OutExpo } }

        // Mode A: Sculpted C1-Continuous Concave Wings fused flush into the bottom screen edge
        CrownSurface {
            visible: dockWin.isSculptedDock
            anchors.fill: parent
            attachEdge: "bottom"
            attachStart: false
            attachEnd: false
            wingRadius: 18
            outerRadius: Theme.cornerProfile === "sharp" ? Theme.rMd : Theme.rXl
        }

        // Mode B: Classic Floating Material 3 Pill
        Rectangle {
            visible: !dockWin.isSculptedDock
            anchors.fill: parent
            radius: Theme.cornerProfile === "sharp" ? Theme.rMd : Math.round((dockWin.iconBox + 18) * 0.40)
            color: Theme.panelBg
            border.width: Theme.isSolid ? 1 : 0
            border.color: Theme.hairline
        }

        HoverHandler {
            id: dockHover
            onHoveredChanged: {
                if (hovered) { hideTimer.stop(); dockWin.hoverRowX = point.position.x - dockRow.x; }
                else {
                    dockWin.hoverRowX = -9999;
                    hideTimer.restart();
                    if (dockWin.ctxOpen && !dockWin.ctxHovered) ctxAutoCloseTimer.restart();
                }
            }
            onPointChanged: { if (hovered) dockWin.hoverRowX = point.position.x - dockRow.x; }
        }

        RowLayout {
            id: dockRow
            anchors.horizontalCenter: parent.horizontalCenter
            anchors.verticalCenter: parent.verticalCenter
            anchors.verticalCenterOffset: dockWin.isSculptedDock ? 2 : 0
            spacing: 7

            // 1. Pinned Applications
            Repeater {
                model: dockWin.pinnedApps

                delegate: Item {
                    id: appTile
                    required property var modelData
                    readonly property bool runningNow: dockWin.isRunning(modelData.match)
                    readonly property string iconUrl: dockWin.resolveAppIcon(modelData.icon, modelData.match)
                    readonly property real wave: dockWin.waveFor(appTile)

                    implicitWidth: dockWin.iconBox + 4
                    implicitHeight: dockWin.iconBox + 8

                    Rectangle {
                        anchors.horizontalCenter: parent.horizontalCenter
                        anchors.top: parent.top
                        anchors.topMargin: Math.round(4 - appTile.wave * 8)
                        width: dockWin.iconBox
                        height: dockWin.iconBox
                        radius: dockWin.tileRad
                        clip: true
                        color: tileMouse.containsMouse ? Theme.primaryContainer : Theme.tonalMid

                        scale: tileMouse.pressed ? 0.90 : (1.0 + appTile.wave * 0.22)
                        Behavior on scale { NumberAnimation { duration: ShellState.animMs(135); easing.type: Easing.OutCubic } }
                        Behavior on anchors.topMargin { NumberAnimation { duration: ShellState.animMs(130); easing.type: Easing.OutCubic } }
                        Behavior on color { ColorAnimation { duration: ShellState.animMs(115) } }

                        transform: Translate { id: appBounceY; y: 0 }

                        SequentialAnimation {
                            id: launchBounceAnim
                            NumberAnimation { target: appBounceY; property: "y"; to: -10; duration: ShellState.animMs(95); easing.type: Easing.OutQuad }
                            NumberAnimation { target: appBounceY; property: "y"; to: 0; duration: ShellState.animMs(115); easing.type: Easing.InQuad }
                        }

                        StateLayer { rippleColor: Theme.primary }

                        Image {
                            id: dockImg
                            anchors.centerIn: parent
                            width: dockWin.iconGlyph; height: dockWin.iconGlyph
                            source: appTile.iconUrl
                            sourceSize.width: 44; sourceSize.height: 44
                            cache: false; fillMode: Image.PreserveAspectFit; asynchronous: true
                            visible: status === Image.Ready
                        }

                        Text {
                            anchors.centerIn: parent
                            text: appTile.modelData.fallback || "󰀻"
                            font.family: Theme.fontIcon
                            font.pixelSize: Math.round(dockWin.iconBox * 0.5)
                            color: tileMouse.containsMouse ? Theme.fgPrimaryContainer : Theme.primary
                            visible: dockImg.status !== Image.Ready
                        }
                    }

                    Rectangle {
                        anchors.horizontalCenter: parent.horizontalCenter
                        anchors.bottom: parent.bottom
                        width: appTile.runningNow ? (tileMouse.containsMouse ? 16 : 12) : 0
                        height: 3
                        radius: 2
                        color: Theme.primary
                        opacity: appTile.runningNow ? 1.0 : 0.0
                        Behavior on width { NumberAnimation { duration: ShellState.animMs(150); easing.type: Easing.OutExpo } }
                        Behavior on opacity { NumberAnimation { duration: ShellState.animMs(125) } }
                    }

                    MouseArea {
                        id: tileMouse
                        anchors.fill: parent
                        hoverEnabled: true
                        acceptedButtons: Qt.LeftButton | Qt.RightButton
                        cursorShape: Qt.PointingHandCursor
                        onEntered: {
                            tipHideTimer.stop();
                            dockWin.hoveredTooltip = appTile.modelData.name;
                            dockWin.hoveredMatch = appTile.modelData.match || "";
                            dockWin.tooltipTargetX = dockPill.x + dockRow.x + appTile.x + appTile.width * 0.5;
                        }
                        onExited: if (dockWin.hoveredTooltip === appTile.modelData.name) tipHideTimer.restart()
                        onClicked: mouse => {
                            if (mouse.button === Qt.RightButton) {
                                const ax = dockPill.x + dockRow.x + appTile.x + appTile.width * 0.5;
                                dockWin.openContextMenu(appTile.modelData, true, ax);
                            } else {
                                dockWin.closeContextMenu();
                                launchBounceAnim.restart();
                                dockWin.launchEntry(appTile.modelData);
                                launchAutoHideTimer.restart();
                            }
                        }
                    }
                }
            }

            // Hairline separator between Pinned Apps and Running Unpinned Apps
            Rectangle {
                visible: dockWin.runningUnpinnedApps.length > 0 && dockWin.pinnedApps.length > 0
                implicitWidth: 1
                implicitHeight: Math.round(dockWin.iconBox * 0.56)
                color: Theme.hairline
            }

            // 2. Running Unpinned Applications (dynamic — click to focus, right-click to Pin/Close)
            Repeater {
                model: dockWin.runningUnpinnedApps

                delegate: Item {
                    id: runTile
                    required property var modelData
                    readonly property string iconUrl: dockWin.resolveAppIcon(modelData.icon, modelData.match)
                    readonly property real wave: dockWin.waveFor(runTile)

                    implicitWidth: dockWin.iconBox + 4
                    implicitHeight: dockWin.iconBox + 8

                    Rectangle {
                        anchors.horizontalCenter: parent.horizontalCenter
                        anchors.top: parent.top
                        anchors.topMargin: Math.round(4 - runTile.wave * 8)
                        width: dockWin.iconBox
                        height: dockWin.iconBox
                        radius: dockWin.tileRad
                        clip: true
                        color: runMouse.containsMouse ? Theme.primaryContainer : Theme.tonalLow

                        scale: runMouse.pressed ? 0.90 : (1.0 + runTile.wave * 0.22)
                        Behavior on scale { NumberAnimation { duration: ShellState.animMs(135); easing.type: Easing.OutCubic } }
                        Behavior on anchors.topMargin { NumberAnimation { duration: ShellState.animMs(130); easing.type: Easing.OutCubic } }
                        Behavior on color { ColorAnimation { duration: ShellState.animMs(115) } }

                        StateLayer { rippleColor: Theme.tertiary }

                        Image {
                            id: runImg
                            anchors.centerIn: parent
                            width: dockWin.iconGlyph; height: dockWin.iconGlyph
                            source: runTile.iconUrl
                            sourceSize.width: 44; sourceSize.height: 44
                            cache: false; fillMode: Image.PreserveAspectFit; asynchronous: true
                            visible: status === Image.Ready
                        }

                        // Crisp Material You monogram fallback when app has no theme icon
                        Text {
                            anchors.centerIn: parent
                            text: runTile.modelData.fallback || "󰀻"
                            font.family: Theme.fontUi
                            font.pixelSize: Math.round(dockWin.iconBox * 0.42)
                            font.weight: Font.Bold
                            color: runMouse.containsMouse ? Theme.fgPrimaryContainer : Theme.tertiary
                            visible: runImg.status !== Image.Ready
                        }
                    }

                    // Distinct tertiary running pill for unpinned transient apps
                    Rectangle {
                        anchors.horizontalCenter: parent.horizontalCenter
                        anchors.bottom: parent.bottom
                        width: runMouse.containsMouse ? 14 : 8
                        height: 3
                        radius: 2
                        color: Theme.tertiary
                        Behavior on width { NumberAnimation { duration: ShellState.animMs(150); easing.type: Easing.OutExpo } }
                    }

                    MouseArea {
                        id: runMouse
                        anchors.fill: parent
                        hoverEnabled: true
                        acceptedButtons: Qt.LeftButton | Qt.RightButton
                        cursorShape: Qt.PointingHandCursor
                        onEntered: {
                            tipHideTimer.stop();
                            dockWin.hoveredTooltip = runTile.modelData.name;
                            dockWin.hoveredMatch = runTile.modelData.match || "";
                            dockWin.tooltipTargetX = dockPill.x + dockRow.x + runTile.x + runTile.width * 0.5;
                        }
                        onExited: if (dockWin.hoveredTooltip === runTile.modelData.name) tipHideTimer.restart()
                        onClicked: mouse => {
                            if (mouse.button === Qt.RightButton) {
                                const ax = dockPill.x + dockRow.x + runTile.x + runTile.width * 0.5;
                                dockWin.openContextMenu(runTile.modelData, false, ax);
                            } else {
                                dockWin.closeContextMenu();
                                dockWin.focusFirstWindow(runTile.modelData.match);
                                launchAutoHideTimer.restart();
                            }
                        }
                    }
                }
            }

            Rectangle {
                visible: ShellState.dockShowUtilities && (dockWin.pinnedApps.length > 0 || dockWin.runningUnpinnedApps.length > 0)
                implicitWidth: 1
                implicitHeight: Math.round(dockWin.iconBox * 0.60)
                color: Theme.hairline
            }

            // App Launcher
            Item {
                id: launchDockTile
                visible: ShellState.dockShowUtilities
                readonly property real wave: dockWin.waveFor(launchDockTile)
                implicitWidth: dockWin.iconBox + 2
                implicitHeight: dockWin.iconBox + 8

                Rectangle {
                    anchors.horizontalCenter: parent.horizontalCenter
                    anchors.top: parent.top
                    anchors.topMargin: Math.round(4 - launchDockTile.wave * 8)
                    width: dockWin.iconBox; height: dockWin.iconBox; radius: dockWin.tileRad; clip: true
                    color: launchDockMouse.containsMouse ? Theme.primary : Theme.tonalMid
                    scale: launchDockMouse.pressed ? 0.90 : (1.0 + launchDockTile.wave * 0.20)
                    Behavior on scale { NumberAnimation { duration: ShellState.animMs(135); easing.type: Easing.OutCubic } }
                    Behavior on anchors.topMargin { NumberAnimation { duration: ShellState.animMs(130); easing.type: Easing.OutCubic } }
                    Behavior on color { ColorAnimation { duration: ShellState.animMs(115) } }

                    StateLayer { rippleColor: Theme.primary }
                    Text { visible: ShellState.launcherIconStyle !== "kova"; anchors.centerIn: parent; text: ShellState.distroIcon; font.family: Theme.fontIcon; font.pixelSize: Math.round(dockWin.iconBox * 0.46); color: launchDockMouse.containsMouse ? Theme.fgPrimary : Theme.primary }
                    KovaIcon { visible: ShellState.launcherIconStyle === "kova"; anchors.centerIn: parent; size: Math.round(dockWin.iconBox * 0.48); color: launchDockMouse.containsMouse ? Theme.fgPrimary : Theme.primary }
                }

                MouseArea {
                    id: launchDockMouse; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor
                    onEntered: { dockWin.hoveredTooltip = "Command Palette"; dockWin.hoveredMatch = ""; dockWin.tooltipTargetX = dockPill.x + dockRow.x + launchDockTile.x + launchDockTile.width * 0.5; }
                    onExited: if (dockWin.hoveredTooltip === "Command Palette") dockWin.hoveredTooltip = ""
                    onClicked: { dockWin.closeContextMenu(); dockWin.hoverRevealed = false; ShellState.toggleLauncher(); }
                }
            }

            // 3D Wallpapers
            Item {
                id: wallDockTile
                visible: ShellState.dockShowUtilities
                readonly property real wave: dockWin.waveFor(wallDockTile)
                implicitWidth: dockWin.iconBox + 2
                implicitHeight: dockWin.iconBox + 8

                Rectangle {
                    anchors.horizontalCenter: parent.horizontalCenter
                    anchors.top: parent.top
                    anchors.topMargin: Math.round(4 - wallDockTile.wave * 8)
                    width: dockWin.iconBox; height: dockWin.iconBox; radius: dockWin.tileRad; clip: true
                    color: wallDockMouse.containsMouse ? Theme.tertiary : Theme.tonalMid
                    scale: wallDockMouse.pressed ? 0.90 : (1.0 + wallDockTile.wave * 0.20)
                    Behavior on scale { NumberAnimation { duration: ShellState.animMs(135); easing.type: Easing.OutCubic } }
                    Behavior on anchors.topMargin { NumberAnimation { duration: ShellState.animMs(130); easing.type: Easing.OutCubic } }
                    Behavior on color { ColorAnimation { duration: ShellState.animMs(115) } }

                    StateLayer { rippleColor: Theme.tertiary }
                    Text { anchors.centerIn: parent; text: "󰸉"; font.family: Theme.fontIcon; font.pixelSize: Math.round(dockWin.iconBox * 0.46); color: wallDockMouse.containsMouse ? Theme.fgTertiary : Theme.tertiary }
                }

                MouseArea {
                    id: wallDockMouse; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor
                    onEntered: { dockWin.hoveredTooltip = I18n.t("wallpapers"); dockWin.hoveredMatch = ""; dockWin.tooltipTargetX = dockPill.x + dockRow.x + wallDockTile.x + wallDockTile.width * 0.5; }
                    onExited: if (dockWin.hoveredTooltip === I18n.t("wallpapers")) dockWin.hoveredTooltip = ""
                    onClicked: { dockWin.closeContextMenu(); dockWin.hoverRevealed = false; ShellState.toggleWallpaperPicker(); }
                }
            }

            // Kova Studio Settings
            Item {
                id: setDockTile
                visible: ShellState.dockShowUtilities
                readonly property real wave: dockWin.waveFor(setDockTile)
                implicitWidth: dockWin.iconBox + 2
                implicitHeight: dockWin.iconBox + 8

                Rectangle {
                    anchors.horizontalCenter: parent.horizontalCenter
                    anchors.top: parent.top
                    anchors.topMargin: Math.round(4 - setDockTile.wave * 8)
                    width: dockWin.iconBox; height: dockWin.iconBox; radius: dockWin.tileRad; clip: true
                    color: setDockMouse.containsMouse ? Theme.primaryContainer : Theme.tonalMid
                    scale: setDockMouse.pressed ? 0.90 : (1.0 + setDockTile.wave * 0.20)
                    Behavior on scale { NumberAnimation { duration: ShellState.animMs(135); easing.type: Easing.OutCubic } }
                    Behavior on anchors.topMargin { NumberAnimation { duration: ShellState.animMs(130); easing.type: Easing.OutCubic } }
                    Behavior on color { ColorAnimation { duration: ShellState.animMs(115) } }

                    StateLayer { rippleColor: Theme.secondary }
                    Text {
                        anchors.centerIn: parent; text: "󰒓"; font.family: Theme.fontIcon; font.pixelSize: Math.round(dockWin.iconBox * 0.46)
                        color: setDockMouse.containsMouse ? Theme.fgPrimaryContainer : Theme.secondary
                        rotation: setDockMouse.containsMouse ? 90 : 0
                        Behavior on rotation { NumberAnimation { duration: ShellState.animMs(220); easing.type: Easing.OutExpo } }
                    }
                }

                MouseArea {
                    id: setDockMouse; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor
                    onEntered: { dockWin.hoveredTooltip = I18n.t("settingsTitle"); dockWin.hoveredMatch = ""; dockWin.tooltipTargetX = dockPill.x + dockRow.x + setDockTile.x + setDockTile.width * 0.5; }
                    onExited: if (dockWin.hoveredTooltip === I18n.t("settingsTitle")) dockWin.hoveredTooltip = ""
                    onClicked: { dockWin.closeContextMenu(); dockWin.hoverRevealed = false; ShellState.toggleSettings(0); }
                }
            }
        }
    }
}
