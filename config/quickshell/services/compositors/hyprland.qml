import QtQuick
import Quickshell
import Quickshell.Hyprland

// Hyprland 0.57+ (Lua) Compositor Backend for Kova Multi-WM Layer
// Isolated here so Quickshell.Hyprland is NEVER loaded on non-Hyprland compositors (e.g. Niri).
QtObject {
    id: backend

    readonly property string name: "hyprland"
    property int _rev: 0

    property Timer refreshDebounce: Timer {
        interval: 120
        repeat: false
        onTriggered: {
            Hyprland.refreshToplevels();
            backend._rev += 1;
        }
    }

    property Connections hyprConn: Connections {
        target: Hyprland
        function onRawEvent(event) {
            if (!event || !event.name) return;
            const n = event.name;
            if (n === "openwindow" || n === "closewindow" || n === "movewindow" || n === "movewindowv2"
                || n === "windowtitle" || n === "windowtitlev2" || n === "activewindow" || n === "activewindowv2"
                || n === "fullscreen" || n === "changefloatingmode" || n === "workspace" || n === "workspacev2"
                || n === "focusedmon" || n === "focusedmonv2" || n === "destroyworkspace" || n === "createworkspace") {
                refreshDebounce.restart();
            }
        }
    }

    readonly property string focusedMonitorName: {
        void _rev;
        return (Hyprland.focusedMonitor && Hyprland.focusedMonitor.name) ? String(Hyprland.focusedMonitor.name) : "";
    }

    readonly property int activeWorkspaceId: {
        void _rev;
        return Hyprland.focusedMonitor?.activeWorkspace?.id ?? 1;
    }

    readonly property var monitors: {
        void _rev;
        const raw = Hyprland.monitors ? Hyprland.monitors.values : [];
        const focusedName = focusedMonitorName;
        const out = [];
        for (let i = 0; i < raw.length; i++) {
            const m = raw[i];
            if (!m) continue;
            const ipc = m.lastIpcObject || {};
            out.push({
                name: String(m.name || ""),
                x: ipc.x !== undefined ? Number(ipc.x) : (m.x !== undefined ? Number(m.x) : 0),
                y: ipc.y !== undefined ? Number(ipc.y) : (m.y !== undefined ? Number(m.y) : 0),
                width: ipc.width !== undefined ? Number(ipc.width) : (m.width !== undefined ? Number(m.width) : 0),
                height: ipc.height !== undefined ? Number(ipc.height) : (m.height !== undefined ? Number(m.height) : 0),
                scale: ipc.scale !== undefined ? Number(ipc.scale) : (m.scale !== undefined ? Number(m.scale) : 1.0),
                activeWorkspaceId: m.activeWorkspace ? Number(m.activeWorkspace.id) : (ipc.activeWorkspace ? Number(ipc.activeWorkspace.id) : 1),
                lastWindowTitle: m.activeWorkspace?.lastIpcObject?.lastwindowtitle ? String(m.activeWorkspace.lastIpcObject.lastwindowtitle) : "",
                focused: String(m.name || "") === focusedName
            });
        }
        return out;
    }

    readonly property var workspaces: {
        void _rev;
        const raw = Hyprland.workspaces ? Hyprland.workspaces.values : [];
        const activeId = activeWorkspaceId;
        const out = [];
        for (let i = 0; i < raw.length; i++) {
            const ws = raw[i];
            if (!ws) continue;
            const ipc = ws.lastIpcObject || {};
            const wid = Number(ws.id);
            out.push({
                id: wid,
                idx: wid,
                name: String(ws.name || wid),
                output: ws.monitor ? String(ws.monitor.name || "") : String(ipc.monitor || ""),
                isActive: wid === activeId,
                isFocused: wid === activeId,
                isOccupied: true,
                activeWindowId: String(ipc.lastwindow || ""),
                lastWindowTitle: String(ipc.lastwindowtitle || "")
            });
        }
        return out;
    }

    readonly property var windows: {
        void _rev;
        const raw = Hyprland.toplevels ? Hyprland.toplevels.values : [];
        const out = [];
        for (let i = 0; i < raw.length; i++) {
            const t = raw[i];
            if (!t) continue;
            const ipc = t.lastIpcObject || {};
            const wsId = t.workspace ? Number(t.workspace.id) : (ipc.workspace ? Number(ipc.workspace.id) : 0);
            const wsName = t.workspace ? String(t.workspace.name) : (ipc.workspace ? String(ipc.workspace.name) : String(wsId));
            const appClass = String(ipc.class || (t.wayland ? t.wayland.appId : "") || "");
            const title = String(t.title || ipc.title || (t.wayland ? t.wayland.title : "") || appClass || "Window");
            const addr = String(ipc.address || t.address || "");
            const hist = (ipc.focusHistoryID !== undefined && ipc.focusHistoryID !== null) ? Number(ipc.focusHistoryID) : 999;
            const isFs = (ipc.fullscreen === true || Number(ipc.fullscreen) > 0 || Number(ipc.fullscreenClient) > 0);
            const focused = (t.wayland ? !!t.wayland.activated : false) || hist === 0;
            out.push({
                id: addr || ("hypr-" + i),
                addr: addr,
                title: title,
                appClass: appClass,
                wsId: wsId,
                wsName: wsName,
                output: t.monitor ? String(t.monitor.name || "") : "",
                floating: !!ipc.floating,
                hidden: !!ipc.hidden,
                fullscreen: isFs,
                focused: focused,
                focusHistoryID: hist,
                wayland: t.wayland || null
            });
        }
        return out;
    }

    readonly property string activeWindowTitle: {
        void _rev;
        const fromMon = Hyprland.focusedMonitor?.activeWorkspace?.lastIpcObject?.lastwindowtitle;
        if (fromMon && String(fromMon).length > 0) return String(fromMon);
        const list = windows;
        for (let i = 0; i < list.length; i++) {
            if (list[i] && list[i].focused && !list[i].hidden) return list[i].title;
        }
        return "";
    }

    readonly property string activeWindowClass: {
        void _rev;
        const list = windows;
        for (let i = 0; i < list.length; i++) {
            if (list[i] && list[i].focused && !list[i].hidden) return list[i].appClass;
        }
        return "";
    }

    function activeWindowTitleForScreen(screenName) {
        void _rev;
        if (screenName) {
            const ms = monitors;
            for (let i = 0; i < ms.length; i++) {
                if (ms[i] && ms[i].name === screenName) {
                    if (ms[i].lastWindowTitle && ms[i].lastWindowTitle.length > 0) return ms[i].lastWindowTitle;
                    break;
                }
            }
        }
        return activeWindowTitle;
    }

    function focusWorkspace(id) {
        const n = parseInt(id, 10);
        if (!isFinite(n)) return;
        Hyprland.dispatch("hl.dsp.focus({ workspace = " + n + " })");
    }

    function focusRelativeWorkspace(delta, mode) {
        const prefix = (mode === "r") ? "r" : "e";
        const step = delta < 0 ? (prefix + "-1") : (prefix + "+1");
        Hyprland.dispatch("hl.dsp.focus({ workspace = '" + step + "' })");
    }

    function dispatch(actionOrCmd) {
        if (!actionOrCmd) return;
        Hyprland.dispatch(String(actionOrCmd));
    }

    function focusWindow(idOrAddr, fallbackWsId) {
        const addr = String(idOrAddr || "").trim();
        if (addr.length > 0) {
            const safe = addr.replace(/[^a-zA-Z0-9_:\-]/g, "");
            Hyprland.dispatch("hl.dsp.focus({ window = 'address:" + safe + "' })");
        } else if (fallbackWsId > 0) {
            focusWorkspace(fallbackWsId);
        }
    }

    function closeWindow(idOrAddr) {
        const addr = String(idOrAddr || "").trim();
        if (addr.length === 0) return;
        const safe = addr.replace(/[^a-zA-Z0-9_:\-]/g, "");
        Hyprland.dispatch("hl.dsp.window.close({ window = 'address:" + safe + "' })");
    }

    function exitSession() {
        Quickshell.execDetached(["hyprctl", "dispatch", "hl.dsp.exit()"]);
    }

    function reloadConfig() {
        Quickshell.execDetached(["hyprctl", "reload"]);
    }

    function refreshWindows() {
        Hyprland.refreshToplevels();
        _rev += 1;
    }
}
