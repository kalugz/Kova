pragma Singleton
import QtQuick
import Quickshell

// Multi-WM Compositor Abstraction Layer (Hyprland + Niri)
// Detects the active Wayland compositor from environment variables and lazily loads
// ONLY the matching backend from services/compositors/<name>.qml (0 overhead for unused WMs).
QtObject {
    id: root

    readonly property string name: {
        const forced = String(Quickshell.env("KOVA_COMPOSITOR") || "").trim().toLowerCase();
        if (forced === "hyprland" || forced === "niri") return forced;
        if (String(Quickshell.env("HYPRLAND_INSTANCE_SIGNATURE") || "").trim().length > 0) return "hyprland";
        if (String(Quickshell.env("NIRI_SOCKET") || "").trim().length > 0) return "niri";
        return "unknown";
    }

    readonly property bool isHyprland: name === "hyprland"
    readonly property bool isNiri: name === "niri"
    readonly property bool available: backend !== null

    property Loader backendLoader: Loader {
        id: backendLoader
        active: root.name === "hyprland" || root.name === "niri"
        asynchronous: false
        source: active ? Qt.resolvedUrl("compositors/" + root.name + ".qml") : ""
        onStatusChanged: {
            if (status === Loader.Error) {
                console.warn("[Kova Compositor] Failed to load backend:", root.name);
            }
        }
    }

    readonly property var backend: backendLoader.item || null

    // --- Common Reactive State API ---
    readonly property var workspaces: backend ? (backend.workspaces || []) : []
    readonly property int activeWorkspaceId: backend ? Number(backend.activeWorkspaceId || 1) : 1
    readonly property string activeWindowTitle: backend ? String(backend.activeWindowTitle || "") : ""
    readonly property string activeWindowClass: backend ? String(backend.activeWindowClass || "") : ""
    readonly property string focusedMonitorName: backend ? String(backend.focusedMonitorName || "") : ""
    readonly property var monitors: backend ? (backend.monitors || []) : []
    readonly property var windows: backend ? (backend.windows || []) : []

    // --- Common Actions API ---
    function focusWorkspace(id) {
        if (backend && typeof backend.focusWorkspace === "function") {
            backend.focusWorkspace(id);
        }
    }

    function focusRelativeWorkspace(delta, mode) {
        if (backend && typeof backend.focusRelativeWorkspace === "function") {
            backend.focusRelativeWorkspace(delta, mode || "e");
        }
    }

    function dispatch(actionOrCmd) {
        if (backend && typeof backend.dispatch === "function") {
            backend.dispatch(actionOrCmd);
        }
    }

    function focusWindow(idOrAddr, fallbackWsId) {
        if (backend && typeof backend.focusWindow === "function") {
            backend.focusWindow(idOrAddr, fallbackWsId || 0);
        }
    }

    function closeWindow(idOrAddr) {
        if (backend && typeof backend.closeWindow === "function") {
            backend.closeWindow(idOrAddr);
        }
    }

    function exitSession() {
        if (backend && typeof backend.exitSession === "function") {
            backend.exitSession();
        }
    }

    function reloadConfig() {
        if (backend && typeof backend.reloadConfig === "function") {
            backend.reloadConfig();
        }
    }

    function refreshWindows() {
        if (backend && typeof backend.refreshWindows === "function") {
            backend.refreshWindows();
        }
    }

    // --- Shared Query Helpers (screen-aware across Hyprland & Niri) ---
    function monitorForScreen(screenName) {
        if (!screenName) return null;
        const ms = monitors || [];
        for (let i = 0; i < ms.length; i++) {
            if (ms[i] && ms[i].name === screenName) return ms[i];
        }
        return null;
    }

    function activeWorkspaceIdForScreen(screenName) {
        const m = monitorForScreen(screenName);
        if (m && m.activeWorkspaceId > 0) return m.activeWorkspaceId;
        return activeWorkspaceId;
    }

    function activeWindowTitleForScreen(screenName) {
        if (backend && typeof backend.activeWindowTitleForScreen === "function") {
            return backend.activeWindowTitleForScreen(screenName);
        }
        return activeWindowTitle;
    }

    function isWorkspaceOccupied(wsId, screenName) {
        const list = workspaces || [];
        if (isNiri && screenName) {
            for (let i = 0; i < list.length; i++) {
                const w = list[i];
                if (w && w.id === wsId && w.output === screenName) return !!w.isOccupied;
            }
            return false;
        }
        for (let i = 0; i < list.length; i++) {
            const w = list[i];
            if (w && w.id === wsId && w.isOccupied) return true;
        }
        return false;
    }

    function windowsForWorkspace(wsId, screenName) {
        if (wsId <= 0) return [];
        const list = windows || [];
        const out = [];
        for (let i = 0; i < list.length; i++) {
            const w = list[i];
            if (!w || w.hidden) continue;
            if (w.wsId !== wsId) continue;
            if (isNiri && screenName && w.output && w.output !== screenName) continue;
            out.push(w);
        }
        return out;
    }

    function hasWindowOnScreen(screenName, tiledOnly) {
        if (!screenName) return false;
        const m = monitorForScreen(screenName);
        const wsId = (m && m.activeWorkspaceId > 0) ? m.activeWorkspaceId : -1;
        if (wsId < 0) return false;
        const list = windows || [];
        for (let i = 0; i < list.length; i++) {
            const w = list[i];
            if (!w || w.hidden) continue;
            if (tiledOnly && w.floating) continue;
            if (w.wsId !== wsId) continue;
            if (isNiri && w.output && w.output !== screenName) continue;
            return true;
        }
        return false;
    }

    function hasFullscreenWindow() {
        const list = windows || [];
        for (let i = 0; i < list.length; i++) {
            if (list[i] && list[i].fullscreen) return true;
        }
        return false;
    }
}
