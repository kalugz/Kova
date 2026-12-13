pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

Singleton {
    id: root

    property int cpuPercent: 0
    property int ramPercent: 0
    property string ramUsed: "0.0"
    property int cpuTemp: 0

    property double prevTotal: 0
    property double prevIdle: 0

    function openBtop() {
        Quickshell.execDetached(["kitty", "-e", "btop"]);
    }

    Timer {
        interval: 2500
        running: true
        repeat: true
        triggeredOnStart: true
        onTriggered: {
            if (!statsProc.running) statsProc.running = true;
        }
    }

    Process {
        id: statsProc
        command: [
            "bash", "-lc",
            "awk '/^cpu /{idle=$5+$6; tot=0; for(i=2;i<=NF;i++) tot+=$i; print tot, idle}' /proc/stat; " +
            "awk '/MemTotal/{t=$2} /MemAvailable/{a=$2} END{u=t-a; printf \"%.0f %.1f\\n\", (u/t)*100, u/1048576}' /proc/meminfo; " +
            "temp=0; for d in /sys/class/hwmon/hwmon*; do n=$(cat \"$d/name\" 2>/dev/null); " +
            "if [[ \"$n\" == \"k10temp\" || \"$n\" == \"coretemp\" || \"$n\" == \"zenpower\" ]]; then " +
            "t=$(cat \"$d/temp1_input\" 2>/dev/null); [[ -n \"$t\" ]] && temp=$((t/1000)) && break; fi; done; echo \"$temp\""
        ]

        stdout: SplitParser {
            splitMarker: ""
            onRead: data => {
                const lines = data.trim().split("\n");
                if (lines.length >= 3) {
                    const cpuParts = lines[0].trim().split(/\s+/);
                    const total = parseFloat(cpuParts[0]) || 0;
                    const idle = parseFloat(cpuParts[1]) || 0;
                    if (root.prevTotal > 0 && total > root.prevTotal) {
                        const dt = total - root.prevTotal;
                        const di = idle - root.prevIdle;
                        root.cpuPercent = Math.max(0, Math.min(100, Math.round(((dt - di) / dt) * 100)));
                    }
                    root.prevTotal = total;
                    root.prevIdle = idle;

                    const memParts = lines[1].trim().split(/\s+/);
                    root.ramPercent = parseInt(memParts[0], 10) || 0;
                    root.ramUsed = memParts[1] || "0.0";

                    root.cpuTemp = parseInt(lines[2].trim(), 10) || 0;
                }
            }
        }
    }
}
