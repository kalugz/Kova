pragma Singleton
import QtQuick
import Quickshell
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

    readonly property int maxPopups: 4
    readonly property int maxHistory: 30

    function formatNow() {
        return Qt.formatDateTime(new Date(), "HH:mm");
    }

    function toggleDnd() {
        dnd = !dnd;
        if (dnd) {
            popups = [];
        }
    }

    function markAllRead() {
        unreadCount = 0;
    }

    function dismissPopup(uid) {
        popups = popups.filter(p => p.uid !== uid);
    }

    function removeFromHistory(uid) {
        const found = history.find(h => h.uid === uid);
        if (found && found.notif) {
            try { found.notif.dismiss(); } catch (e) {}
        }
        popups = popups.filter(p => p.uid !== uid);
        history = history.filter(h => h.uid !== uid);
    }

    function clearAll() {
        for (let i = 0; i < history.length; i++) {
            if (history[i].notif) {
                try { history[i].notif.dismiss(); } catch (e) {}
            }
        }
        popups = [];
        history = [];
        unreadCount = 0;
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
        const timeoutMs = notif.expireTimeout > 0
            ? Math.max(2000, Math.min(15000, notif.expireTimeout))
            : (isCritical ? 8000 : 5000);

        const entry = {
            uid: uid,
            appName: notif.appName || "System",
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

        // Always store in notification history
        history = [entry].concat(history).slice(0, maxHistory);

        if (!(ShellState.controlCenterOpen && ShellState.controlCenterTab === 1)) {
            unreadCount += 1;
        }

        // Show floating toast unless DND is enabled (critical alerts bypass DND)
        if (!dnd || isCritical) {
            activeScreen = Hyprland.focusedMonitor ? Hyprland.focusedMonitor.name : "";
            popups = [entry].concat(popups).slice(0, maxPopups);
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
            root.handleIncoming(notification);
        }
    }
}
