import QtQuick
import Quickshell
import Quickshell.Io

// Niri Wayland Compositor Backend for Kova Multi-WM Layer
// Push-driven via `niri msg --json event-stream` (0% background polling, 0 Hyprland imports).
QtObject {
    id: backend

    readonly property string name: "niri"

    // Raw internal Niri state maps (updated incrementally from event-stream)
    property var _rawWorkspaces: []
    property var _rawWindows: []
    property var _rawOutputs: ({})
    property var _focusOrder: [] // MRU window IDs (index 0 = most recently focused)
    property int _restartAttempts: 0

    // Normalized public API consumed by Compositor.qml
    property var workspaces: []
    property int activeWorkspaceId: 1
    property string activeWindowTitle: ""
    property string activeWindowClass: ""
    property string focusedMonitorName: ""
    property var monitors: []
    property var windows: []

    function _rebuildDerived() {
        const rawWs = _rawWorkspaces || [];
        const rawWin = _rawWindows || [];
        const rawOut = _rawOutputs || {};

        // Map internal Niri workspace id -> normalized { idx, output, name }
        const wsByNiriId = {};
        const occupiedNiriIds = {};
        for (let i = 0; i < rawWin.length; i++) {
            const w = rawWin[i];
            if (w && w.workspace_id !== null && w.workspace_id !== undefined) {
                occupiedNiriIds[String(w.workspace_id)] = true;
            }
        }

        let focusedMon = "";
        let focusedWsIdx = 1;
        const activeWsByOutput = {};
        const activeWinIdByOutput = {};

        const normWs = [];
        for (let i = 0; i < rawWs.length; i++) {
            const ws = rawWs[i];
            if (!ws) continue;
            const nid = String(ws.id);
            const idx = Number(ws.idx || 1);
            const outName = String(ws.output || "");
            const isAct = !!ws.is_active;
            const isFoc = !!ws.is_focused;
            const hasActiveWin = ws.active_window_id !== null && ws.active_window_id !== undefined;
            const isOcc = hasActiveWin || !!occupiedNiriIds[nid];

            wsByNiriId[nid] = { idx: idx, output: outName, name: ws.name ? String(ws.name) : String(idx) };
            if (isAct && outName) {
                activeWsByOutput[outName] = idx;
                if (hasActiveWin) activeWinIdByOutput[outName] = String(ws.active_window_id);
            }
            if (isFoc) {
                focusedWsIdx = idx;
                if (outName) focusedMon = outName;
            }

            normWs.push({
                id: idx,
                niriId: ws.id,
                idx: idx,
                name: ws.name ? String(ws.name) : String(idx),
                output: outName,
                isActive: isAct,
                isFocused: isFoc,
                isOccupied: isOcc,
                activeWindowId: hasActiveWin ? String(ws.active_window_id) : ""
            });
        }

        // Build focus history rank map for Alt+Tab MRU ordering
        const rankMap = {};
        for (let i = 0; i < _focusOrder.length; i++) {
            rankMap[String(_focusOrder[i])] = i;
        }

        let actTitle = "";
        let actClass = "";
        const winTitleById = {};
        const normWins = [];
        for (let i = 0; i < rawWin.length; i++) {
            const w = rawWin[i];
            if (!w) continue;
            const widStr = String(w.id);
            const wsMeta = (w.workspace_id !== null && w.workspace_id !== undefined) ? wsByNiriId[String(w.workspace_id)] : null;
            const appClass = String(w.app_id || "");
            const title = String(w.title || appClass || "Window");
            const isFocused = !!w.is_focused;
            const layout = w.layout || {};
            const isFullscreen = !!(w.is_fullscreen || layout.is_fullscreen);

            winTitleById[widStr] = title;
            if (isFocused) {
                actTitle = title;
                actClass = appClass;
                if (!focusedMon && wsMeta && wsMeta.output) focusedMon = wsMeta.output;
            }

            normWins.push({
                id: widStr,
                addr: widStr,
                title: title,
                appClass: appClass,
                wsId: wsMeta ? wsMeta.idx : 1,
                wsName: wsMeta ? wsMeta.name : "1",
                output: wsMeta ? wsMeta.output : "",
                floating: !!w.is_floating,
                hidden: false,
                fullscreen: isFullscreen,
                focused: isFocused,
                focusHistoryID: isFocused ? 0 : (rankMap[widStr] !== undefined ? rankMap[widStr] + 1 : 999),
                wayland: null
            });
        }

        // Build normalized monitor list from `niri msg --json outputs` (with fallback from workspaces)
        const normMons = [];
        const seenMons = {};
        const outKeys = Object.keys(rawOut);
        for (let i = 0; i < outKeys.length; i++) {
            const o = rawOut[outKeys[i]];
            if (!o) continue;
            const nm = String(o.name || outKeys[i]);
            seenMons[nm] = true;
            const log = o.logical || {};
            const actWinId = activeWinIdByOutput[nm] || "";
            normMons.push({
                name: nm,
                x: Number(log.x || 0),
                y: Number(log.y || 0),
                width: Number(log.width || 0),
                height: Number(log.height || 0),
                scale: Number(log.scale || 1.0),
                activeWorkspaceId: activeWsByOutput[nm] || 1,
                lastWindowTitle: actWinId ? (winTitleById[actWinId] || "") : "",
                focused: nm === focusedMon
            });
        }
        for (let i = 0; i < normWs.length; i++) {
            const nm = normWs[i].output;
            if (nm && !seenMons[nm]) {
                seenMons[nm] = true;
                const actWinId = activeWinIdByOutput[nm] || "";
                normMons.push({
                    name: nm,
                    x: 0, y: 0, width: 0, height: 0, scale: 1.0,
                    activeWorkspaceId: activeWsByOutput[nm] || 1,
                    lastWindowTitle: actWinId ? (winTitleById[actWinId] || "") : "",
                    focused: nm === focusedMon
                });
            }
        }

        workspaces = normWs;
        activeWorkspaceId = focusedWsIdx;
        focusedMonitorName = focusedMon;
        windows = normWins;
        monitors = normMons;
        activeWindowTitle = actTitle;
        activeWindowClass = actClass;
    }

    function _bumpFocusOrder(winId) {
        if (winId === null || winId === undefined) return;
        const s = String(winId);
        const next = [s];
        for (let i = 0; i < _focusOrder.length && next.length < 32; i++) {
            if (String(_focusOrder[i]) !== s) next.push(_focusOrder[i]);
        }
        _focusOrder = next;
    }

    function handleEventLine(line) {
        const trimmed = String(line || "").trim();
        if (!trimmed || trimmed[0] !== "{") return;
        let ev;
        try {
            ev = JSON.parse(trimmed);
        } catch (e) {
            return;
        }
        if (!ev || typeof ev !== "object") return;

        if (ev.WorkspacesChanged && Array.isArray(ev.WorkspacesChanged.workspaces)) {
            _rawWorkspaces = ev.WorkspacesChanged.workspaces;
            _rebuildDerived();
        } else if (ev.WorkspaceActivated) {
            const targetId = ev.WorkspaceActivated.id;
            const focused = !!ev.WorkspaceActivated.focused;
            let targetOutput = "";
            for (let i = 0; i < _rawWorkspaces.length; i++) {
                if (_rawWorkspaces[i] && _rawWorkspaces[i].id === targetId) {
                    targetOutput = String(_rawWorkspaces[i].output || "");
                    break;
                }
            }
            const next = [];
            for (let i = 0; i < _rawWorkspaces.length; i++) {
                const ws = Object.assign({}, _rawWorkspaces[i]);
                if (ws.id === targetId) {
                    ws.is_active = true;
                    if (focused) ws.is_focused = true;
                } else {
                    if (targetOutput && String(ws.output || "") === targetOutput) ws.is_active = false;
                    if (focused) ws.is_focused = false;
                }
                next.push(ws);
            }
            _rawWorkspaces = next;
            _rebuildDerived();
        } else if (ev.WorkspaceActiveWindowChanged) {
            const wsid = ev.WorkspaceActiveWindowChanged.workspace_id;
            const awid = ev.WorkspaceActiveWindowChanged.active_window_id;
            const next = [];
            for (let i = 0; i < _rawWorkspaces.length; i++) {
                const ws = Object.assign({}, _rawWorkspaces[i]);
                if (ws.id === wsid) ws.active_window_id = awid;
                next.push(ws);
            }
            _rawWorkspaces = next;
            _rebuildDerived();
        } else if (ev.WindowsChanged && Array.isArray(ev.WindowsChanged.windows)) {
            _rawWindows = ev.WindowsChanged.windows;
            for (let i = 0; i < _rawWindows.length; i++) {
                if (_rawWindows[i] && _rawWindows[i].is_focused) {
                    _bumpFocusOrder(_rawWindows[i].id);
                }
            }
            _rebuildDerived();
        } else if (ev.WindowOpenedOrChanged && ev.WindowOpenedOrChanged.window) {
            const win = ev.WindowOpenedOrChanged.window;
            const next = [];
            let replaced = false;
            for (let i = 0; i < _rawWindows.length; i++) {
                const cur = Object.assign({}, _rawWindows[i]);
                if (cur.id === win.id) {
                    next.push(win);
                    replaced = true;
                } else {
                    if (win.is_focused) cur.is_focused = false;
                    next.push(cur);
                }
            }
            if (!replaced) next.push(win);
            if (win.is_focused) _bumpFocusOrder(win.id);
            _rawWindows = next;
            _rebuildDerived();
        } else if (ev.WindowClosed) {
            const closedId = ev.WindowClosed.id;
            _rawWindows = (_rawWindows || []).filter(w => w && w.id !== closedId);
            _focusOrder = (_focusOrder || []).filter(id => String(id) !== String(closedId));
            _rebuildDerived();
        } else if (ev.WindowFocusChanged) {
            const focId = ev.WindowFocusChanged.id;
            const next = [];
            for (let i = 0; i < _rawWindows.length; i++) {
                const cur = Object.assign({}, _rawWindows[i]);
                cur.is_focused = (focId !== null && focId !== undefined && cur.id === focId);
                next.push(cur);
            }
            if (focId !== null && focId !== undefined) _bumpFocusOrder(focId);
            _rawWindows = next;
            _rebuildDerived();
        } else if (ev.OutputsChanged || ev.ConfigLoaded) {
            if (!outputsProc.running) outputsProc.running = true;
        }
    }

    // One-shot output geometry query on startup (refreshed only on OutputsChanged)
    property Process outputsProc: Process {
        id: outputsProc
        running: true
        command: ["niri", "msg", "--json", "outputs"]
        stdout: StdioCollector {
            id: outputsCollector
            waitForEnd: true
            onStreamFinished: {
                try {
                    const parsed = JSON.parse(String(outputsCollector.text || "").trim());
                    if (parsed && typeof parsed === "object") {
                        backend._rawOutputs = parsed;
                        backend._rebuildDerived();
                    }
                } catch (e) {}
            }
        }
    }

    // Push-driven live event stream (zero polling!)
    property Process eventStreamProc: Process {
        id: eventStreamProc
        running: true
        command: ["niri", "msg", "--json", "event-stream"]
        stdout: SplitParser {
            onRead: line => {
                backend._restartAttempts = 0;
                backend.handleEventLine(line);
            }
        }
        onRunningChanged: {
            if (!running && backend._restartAttempts < 5) {
                backend._restartAttempts += 1;
                streamRetryTimer.restart();
            }
        }
    }

    property Timer streamRetryTimer: Timer {
        id: streamRetryTimer
        interval: 3000
        repeat: false
        onTriggered: {
            if (!eventStreamProc.running) eventStreamProc.running = true;
        }
    }

    function activeWindowTitleForScreen(screenName) {
        if (screenName) {
            const ms = monitors;
            for (let i = 0; i < ms.length; i++) {
                if (ms[i] && ms[i].name === screenName && ms[i].lastWindowTitle) {
                    return ms[i].lastWindowTitle;
                }
            }
        }
        return activeWindowTitle;
    }

    function focusWorkspace(id) {
        const n = parseInt(id, 10);
        if (!isFinite(n) || n < 1) return;
        Quickshell.execDetached(["niri", "msg", "action", "focus-workspace", String(n)]);
    }

    function focusRelativeWorkspace(delta, mode) {
        const act = delta < 0 ? "focus-workspace-up" : "focus-workspace-down";
        Quickshell.execDetached(["niri", "msg", "action", act]);
    }

    function dispatch(actionOrCmd) {
        if (!actionOrCmd) return;
        if (Array.isArray(actionOrCmd)) {
            if (actionOrCmd.length === 0) return;
            Quickshell.execDetached(["niri", "msg", "action"].concat(actionOrCmd.map(x => String(x))));
            return;
        }
        const parts = String(actionOrCmd).trim().split(/\s+/).filter(s => s.length > 0);
        if (parts.length === 0) return;
        Quickshell.execDetached(["niri", "msg", "action"].concat(parts));
    }

    function focusWindow(idOrAddr, fallbackWsId) {
        const raw = String(idOrAddr || "").trim();
        if (/^\d+$/.test(raw)) {
            Quickshell.execDetached(["niri", "msg", "action", "focus-window", "--id", raw]);
        } else if (fallbackWsId > 0) {
            focusWorkspace(fallbackWsId);
        }
    }

    function closeWindow(idOrAddr) {
        const raw = String(idOrAddr || "").trim();
        if (/^\d+$/.test(raw)) {
            Quickshell.execDetached(["niri", "msg", "action", "close-window", "--id", raw]);
        }
    }

    function exitSession() {
        Quickshell.execDetached(["niri", "msg", "action", "quit", "--skip-confirmation"]);
    }

    function reloadConfig() {
        // Niri automatically reloads ~/.config/niri/config.kdl on save; trigger explicit reload if supported
        Quickshell.execDetached(["niri", "msg", "action", "load-config-file"]);
    }

    function refreshWindows() {
        // Push-driven via event-stream — no polling needed
    }
}
