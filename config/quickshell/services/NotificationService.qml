pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Services.Notifications
import Quickshell.Hyprland

Singleton {
    id: root

    property bool dnd: false
    property var popups: []
    property var history: []
    property int unreadCount: 0
    property int nextSeq: 1
    property string activeScreen: ""
    property var expandedGroups: ({})

    readonly property int maxPopups: 4
    readonly property int maxHistory: 50

    // Persistent notification history store (~/.config/quickshell/notif_history.json)
    FileView {
        id: histFile
        path: ShellState.userDataPath("notif_history.json")
        blockLoading: true
        onLoaded: root.loadPersistedHistory()
    }

    Timer {
        id: saveDebounce
        interval: 420
        repeat: false
        onTriggered: root.persistHistoryNow()
    }

    Component.onCompleted: loadPersistedHistory()

    function loadPersistedHistory() {
        if (!ShellState.notifPersistHistory) return;
        try {
            const raw = String(histFile.text() || "").trim();
            if (!raw) return;
            const arr = JSON.parse(raw);
            if (!Array.isArray(arr) || arr.length === 0) return;
            const restored = [];
            let maxUid = nextSeq;
            for (let i = 0; i < arr.length && i < maxHistory; i++) {
                const it = arr[i];
                if (!it || typeof it !== "object") continue;
                const uid = Number(it.uid) || (maxUid + 1);
                if (uid >= maxUid) maxUid = uid + 1;
                restored.push({
                    uid: uid,
                    appName: String(it.appName || "System"),
                    appIcon: String(it.appIcon || ""),
                    image: String(it.image || ""),
                    summary: String(it.summary || "Notification"),
                    body: String(it.body || ""),
                    time: String(it.time || ""),
                    isCritical: !!it.isCritical,
                    timeoutMs: 5000,
                    actions: [],
                    notif: null
                });
            }
            nextSeq = maxUid;
            if (history.length === 0 && restored.length > 0) {
                history = restored;
            }
        } catch (e) {}
    }

    property real lastSoundMs: 0

    function schedulePersist() {
        if (!ShellState.notifPersistHistory) return;
        saveDebounce.restart();
    }

    Connections {
        target: ShellState
        function onNotifPersistHistoryChanged() {
            if (!ShellState.notifPersistHistory) {
                try { histFile.setText("[]"); } catch (e) {}
            } else {
                root.schedulePersist();
            }
        }
        // Opening Control Center hides NotificationToasts; clear active popup stack so old toasts never resurrect on close
        function onControlCenterOpenChanged() {
            if (ShellState.controlCenterOpen && root.popups.length > 0) {
                root.popups = [];
            }
        }
    }

    function persistHistoryNow() {
        if (!ShellState.notifPersistHistory) return;
        try {
            const serial = (history || []).slice(0, maxHistory).map(h => ({
                uid: h.uid,
                appName: h.appName || "System",
                appIcon: h.appIcon || "",
                image: (h.image && !String(h.image).startsWith("image://")) ? h.image : "",
                summary: h.summary || "",
                body: h.body || "",
                time: h.time || "",
                isCritical: !!h.isCritical
            }));
            histFile.setText(JSON.stringify(serial));
        } catch (e) {}
    }

    // Grouped notification stacks by application (most recent app first)
    readonly property var groupedHistory: {
        const list = history || [];
        const byKey = Object.create(null);
        const groups = [];
        for (let i = 0; i < list.length; i++) {
            const it = list[i];
            if (!it) continue;
            const appName = String(it.appName || "System");
            const key = appName.toLowerCase();
            if (!byKey[key]) {
                const g = {
                    appKey: key,
                    appName: appName,
                    appIcon: it.appIcon || "",
                    latestTime: it.time || "",
                    isCritical: !!it.isCritical,
                    items: [it]
                };
                byKey[key] = g;
                groups.push(g);
            } else {
                byKey[key].items.push(it);
                if (it.isCritical) byKey[key].isCritical = true;
            }
        }
        return groups;
    }

    function isGroupExpanded(appKey) {
        return !!(expandedGroups && expandedGroups[String(appKey || "").toLowerCase()]);
    }

    function toggleGroupExpanded(appKey) {
        const k = String(appKey || "").toLowerCase();
        if (!k) return;
        const next = Object.assign({}, expandedGroups || {});
        next[k] = !next[k];
        expandedGroups = next;
    }

    function formatNow() {
        return Qt.formatDateTime(new Date(), "HH:mm");
    }

    function toggleDnd() {
        dnd = !dnd;
        if (dnd) {
            popups = [];
        }
        ShellState.showStatusOsd(dnd ? "󰂛" : "󰂚", dnd ? "Do Not Disturb ON" : "Notifications Active", dnd ? "Toasts silenced" : "Alerts resumed", dnd);
    }

    function markAllRead() {
        unreadCount = 0;
    }

    function dismissPopup(uid) {
        popups = popups.filter(p => p.uid !== uid);
    }

    function muteApp(appName) {
        const clean = String(appName || "").trim();
        if (!clean) return;
        if (!ShellState.isNotifAppMuted(clean)) {
            ShellState.toggleNotifMutedApp(clean);
        }
        const low = clean.toLowerCase();
        popups = popups.filter(p => String(p.appName || "").toLowerCase() !== low);
        ShellState.showStatusOsd("󰂛", I18n.t("notifAppMutedOsd"), clean, false);
    }

    function removeFromHistory(uid) {
        const found = history.find(h => h.uid === uid);
        if (found && found.notif) {
            try { found.notif.dismiss(); } catch (e) {}
        }
        popups = popups.filter(p => p.uid !== uid);
        history = history.filter(h => h.uid !== uid);
        schedulePersist();
    }

    function clearAppGroup(appName) {
        const low = String(appName || "").toLowerCase();
        if (!low) return;
        for (let i = 0; i < history.length; i++) {
            if (String(history[i].appName || "").toLowerCase() === low && history[i].notif) {
                try { history[i].notif.dismiss(); } catch (e) {}
            }
        }
        popups = popups.filter(p => String(p.appName || "").toLowerCase() !== low);
        history = history.filter(h => String(h.appName || "").toLowerCase() !== low);
        const next = Object.assign({}, expandedGroups || {});
        delete next[low];
        expandedGroups = next;
        schedulePersist();
    }

    function clearAll() {
        for (let i = 0; i < history.length; i++) {
            if (history[i].notif) {
                try { history[i].notif.dismiss(); } catch (e) {}
            }
        }
        popups = [];
        history = [];
        expandedGroups = ({});
        unreadCount = 0;
        schedulePersist();
    }

    function safeImageUrl(raw, allowLiveProvider) {
        const s = String(raw || "").trim();
        if (s.length === 0) return "";
        if (s.startsWith("image://")) return allowLiveProvider ? s : "";
        if (s.startsWith("file://")) return s;
        if (s.startsWith("/")) return "file://" + encodeURI(s);
        return "";
    }

    function invokeAction(uid, actionObj) {
        if (actionObj) {
            try { actionObj.invoke(); } catch (e) {}
        }
        dismissPopup(uid);
    }

    function handleIncoming(notif) {
        const uid = nextSeq++;
        const isCritical = notif.urgency === NotificationUrgency.Critical;
        const userTimeoutMs = Math.max(2000, Math.min(15000, (ShellState.notifTimeoutSec || 5) * 1000));
        const timeoutMs = notif.expireTimeout > 0
            ? Math.max(2000, Math.min(15000, notif.expireTimeout))
            : (isCritical ? Math.max(8000, userTimeoutMs) : userTimeoutMs);

        const appNameStr = notif.appName || "System";
        const entry = {
            uid: uid,
            appName: appNameStr,
            appIcon: notif.appIcon || "",
            image: notif.image || "",
            summary: notif.summary || "Notification",
            body: notif.body || "",
            time: formatNow(),
            isCritical: isCritical,
            timeoutMs: timeoutMs,
            actions: notif.actions ? [...notif.actions] : [],
            notif: notif
        };

        // Always store in notification history + untrack evicted entries to avoid C++ memory leaks
        const combined = [entry].concat(history);
        if (combined.length > maxHistory) {
            const evicted = combined.slice(maxHistory);
            for (let ei = 0; ei < evicted.length; ei++) {
                if (evicted[ei] && evicted[ei].notif) {
                    try { evicted[ei].notif.tracked = false; } catch (e) {}
                }
            }
        }
        history = combined.slice(0, maxHistory);
        schedulePersist();

        if (!(ShellState.controlCenterOpen && ShellState.controlCenterTab === 1)) {
            unreadCount += 1;
        }

        const isMutedApp = ShellState.isNotifAppMuted(appNameStr);

        // Show floating toast unless DND or muted app is enabled (critical alerts bypass DND)
        if ((!dnd && !isMutedApp) || isCritical) {
            activeScreen = Hyprland.focusedMonitor ? Hyprland.focusedMonitor.name : "";
            popups = [entry].concat(popups).slice(0, maxPopups);
            const nowMs = Date.now();
            if (ShellState.notifSound && !dnd && (nowMs - root.lastSoundMs) > 300) {
                root.lastSoundMs = nowMs;
                Quickshell.execDetached([
                    "sh", "-c",
                    "command -v canberra-gtk-play >/dev/null 2>&1 && canberra-gtk-play -i message-new-instant || " +
                    "(command -v paplay >/dev/null 2>&1 && [ -f /usr/share/sounds/freedesktop/stereo/message.oga ] && paplay /usr/share/sounds/freedesktop/stereo/message.oga)"
                ]);
            }
        }
    }

    NotificationServer {
        id: server
        keepOnReload: false
        actionsSupported: true
        bodySupported: true
        bodyMarkupSupported: false
        imageSupported: true
        persistenceSupported: true

        onNotification: notification => {
            notification.tracked = true;
            try {
                notification.closed.connect(() => {
                    root.popups = root.popups.filter(p => p.notif !== notification);
                });
            } catch (e) {}
            root.handleIncoming(notification);
        }
    }
}
