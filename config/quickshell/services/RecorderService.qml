pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

Singleton {
    id: root

    property bool isRecording: false
    property int elapsedSeconds: 0

    readonly property string formattedTime: {
        const m = Math.floor(elapsedSeconds / 60);
        const s = elapsedSeconds % 60;
        return (m < 10 ? "0" + m : m) + ":" + (s < 10 ? "0" + s : s);
    }

    function startScreen() {
        Quickshell.execDetached([Quickshell.env("HOME") + "/.local/bin/qs-record", "start-screen"]);
        checkTimer.restart();
    }

    function startRegion() {
        Quickshell.execDetached([Quickshell.env("HOME") + "/.local/bin/qs-record", "start-region"]);
        checkTimer.restart();
    }

    function stop() {
        Quickshell.execDetached([Quickshell.env("HOME") + "/.local/bin/qs-record", "stop"]);
        isRecording = false;
        elapsedSeconds = 0;
    }

    function toggleScreen() {
        if (isRecording) stop();
        else startScreen();
    }

    function toggleRegion() {
        if (isRecording) stop();
        else startRegion();
    }

    // Poll wf-recorder status every second and increment elapsed timer
    Timer {
        id: checkTimer
        interval: 1000
        running: true
        repeat: true
        onTriggered: {
            if (!pollProc.running) pollProc.running = true;
        }
    }

    Process {
        id: pollProc
        command: ["bash", "-lc", "pgrep -x wf-recorder >/dev/null && echo 1 || echo 0"]
        stdout: SplitParser {
            onRead: line => {
                const active = line.trim() === "1";
                if (active) {
                    if (!root.isRecording) {
                        root.isRecording = true;
                        root.elapsedSeconds = 0;
                    } else {
                        root.elapsedSeconds += 1;
                    }
                } else if (root.isRecording) {
                    root.isRecording = false;
                    root.elapsedSeconds = 0;
                }
            }
        }
    }
}
