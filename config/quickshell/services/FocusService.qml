pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

Singleton {
    id: root

    // Pomodoro Timer state
    property string phase: "focus" // "focus" | "short" | "long"
    property bool running: false
    property int focusMinutes: 25
    property int shortBreakMinutes: 5
    property int longBreakMinutes: 15
    property int totalSeconds: focusMinutes * 60
    property int remainingSeconds: focusMinutes * 60
    property int completedSessions: 0

    readonly property bool activeOnBar: running || remainingSeconds < totalSeconds
    readonly property real progress: totalSeconds > 0 ? Math.max(0.0, Math.min(1.0, 1.0 - (remainingSeconds / totalSeconds))) : 0.0
    readonly property string formattedTime: {
        const m = Math.floor(remainingSeconds / 60);
        const s = remainingSeconds % 60;
        return (m < 10 ? "0" + m : m) + ":" + (s < 10 ? "0" + s : s);
    }

    // Quick Todo tasks persisted in todos.json
    property alias tasksJson: todoAdapter.tasksJson
    readonly property var tasks: {
        try {
            const parsed = JSON.parse(tasksJson || "[]");
            return Array.isArray(parsed) ? parsed : [];
        } catch (e) {
            return [];
        }
    }
    readonly property int pendingCount: tasks.filter(t => t && !t.done).length

    function phaseDuration(p) {
        if (p === "short") return shortBreakMinutes * 60;
        if (p === "long") return longBreakMinutes * 60;
        return focusMinutes * 60;
    }

    function setPhase(p) {
        running = false;
        phase = p;
        totalSeconds = phaseDuration(p);
        remainingSeconds = totalSeconds;
    }

    function toggleRunning() {
        if (remainingSeconds <= 0) {
            remainingSeconds = phaseDuration(phase);
            totalSeconds = remainingSeconds;
        }
        running = !running;
    }

    function resetTimer() {
        running = false;
        totalSeconds = phaseDuration(phase);
        remainingSeconds = totalSeconds;
    }

    function adjustMinutes(delta) {
        const next = Math.max(60, Math.min(90 * 60, remainingSeconds + delta * 60));
        remainingSeconds = next;
        if (!running || next > totalSeconds) totalSeconds = next;
    }

    function skipPhase() {
        completeCurrentPhase(false);
    }

    function completeCurrentPhase(notifyUser) {
        running = false;
        if (phase === "focus") {
            completedSessions += 1;
            const nextP = (completedSessions % 4 === 0) ? "long" : "short";
            phase = nextP;
            totalSeconds = phaseDuration(nextP);
            remainingSeconds = totalSeconds;
            if (notifyUser) {
                Quickshell.execDetached([
                    "notify-send", "-a", "Kova Focus", "--",
                    I18n.t("focusDoneTitle"),
                    nextP === "long" ? I18n.t("focusLongBreakBody") : I18n.t("focusShortBreakBody")
                ]);
            }
        } else {
            phase = "focus";
            totalSeconds = phaseDuration("focus");
            remainingSeconds = totalSeconds;
            if (notifyUser) {
                Quickshell.execDetached([
                    "notify-send", "-a", "Kova Focus", "--",
                    I18n.t("breakDoneTitle"),
                    I18n.t("breakDoneBody")
                ]);
            }
        }
    }

    function saveTasks(arr) {
        tasksJson = JSON.stringify(arr);
        todoFile.writeAdapter();
    }

    property int _taskSeq: 0

    function addTask(text) {
        const trimmed = (text || "").trim();
        if (trimmed.length === 0) return;
        _taskSeq = (_taskSeq + 1) % 1000;
        const next = [{ id: Date.now() * 1000 + _taskSeq, text: trimmed, done: false }].concat(tasks);
        saveTasks(next);
    }

    function toggleTask(id) {
        const next = tasks.map(t => t.id === id ? { id: t.id, text: t.text, done: !t.done } : t);
        saveTasks(next);
    }

    function removeTask(id) {
        const next = tasks.filter(t => t.id !== id);
        saveTasks(next);
    }

    function clearDoneTasks() {
        const next = tasks.filter(t => !t.done);
        saveTasks(next);
    }

    Timer {
        interval: 1000
        repeat: true
        running: root.running
        onTriggered: {
            if (root.remainingSeconds > 1) {
                root.remainingSeconds -= 1;
            } else {
                root.remainingSeconds = 0;
                root.completeCurrentPhase(true);
            }
        }
    }

    FileView {
        id: todoFile
        path: ShellState.userDataPath("todos.json")
        watchChanges: true
        onFileChanged: reload()

        adapter: JsonAdapter {
            id: todoAdapter
            property string tasksJson: "[]"
        }
    }
}
