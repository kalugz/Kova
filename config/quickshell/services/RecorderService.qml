pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

Singleton {
    id: root

    property bool isRecording: false
    property int elapsedSeconds: 0
    property real startTimeMs: 0
    property int probeGraceTicks: 0

    readonly property string formattedTime: {
        const m = Math.floor(elapsedSeconds / 60);
        const s = elapsedSeconds % 60;
        return (m < 10 ? "0" + m : m) + ":" + (s < 10 ? "0" + s : s);
    }

    function pollNow() {
        if (!pollProc.running) pollProc.running = true;
    }

    // Woken on-demand by qs-record IPC (`qs ipc call shell syncRecorder`) — 0 idle subprocess forks!
    function notifyExternalEvent() {
        probeGraceTicks = 5;
        pollNow();
    }

    function startScreen() {
        Quickshell.execDetached([Quickshell.env("HOME") + "/.local/bin/qs-record", "start-screen"]);
        probeGraceTicks = 5;
        pollNow();
    }

    function startRegion() {
        Quickshell.execDetached([Quickshell.env("HOME") + "/.local/bin/qs-record", "start-region"]);
        probeGraceTicks = 12; // Allow time for slurp region selection
        pollNow();
    }

    function stop() {
        Quickshell.execDetached([Quickshell.env("HOME") + "/.local/bin/qs-record", "stop"]);
        isRecording = false;
        elapsedSeconds = 0;
        startTimeMs = 0;
        probeGraceTicks = 2;
    }

    function toggleScreen() {
        if (isRecording) stop();
        else startScreen();
    }

    function toggleRegion() {
        if (isRecording) stop();
        else startRegion();
    }

    Component.onCompleted: pollNow()

    // Active 1s tick ONLY while recording or briefly probing after start/stop (0% CPU & 0 forks when idle!)
    Timer {
        id: checkTimer
        interval: 1000
        running: root.isRecording || root.probeGraceTicks > 0
        repeat: true
        onTriggered: {
            if (root.probeGraceTicks > 0) root.probeGraceTicks -= 1;
            root.pollNow();
        }
    }

    Process {
        id: pollProc
        command: ["pgrep", "-x", "wf-recorder|wl-screenrec"]
        onExited: (code, status) => {
            const active = (code === 0);
            if (active) {
                root.probeGraceTicks = 0;
                if (!root.isRecording) {
                    root.isRecording = true;
                    root.startTimeMs = Date.now();
                    root.elapsedSeconds = 0;
                } else if (root.startTimeMs > 0) {
                    root.elapsedSeconds = Math.max(0, Math.floor((Date.now() - root.startTimeMs) / 1000));
                }
            } else if (root.isRecording) {
                root.isRecording = false;
                root.startTimeMs = 0;
                root.elapsedSeconds = 0;
            }
        }
    }
}
