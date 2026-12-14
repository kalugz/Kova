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

    function openBtop() {
        Quickshell.execDetached(["kitty", "-e", "btop"]);
    }

    // Jeden lekki proces strumieniujący (bez forka co 2s i bez problemów z locale / splitMarker!)
    Process {
        id: statsStream
        running: true
        command: [
            "python3", "-u", "-c",
            "import time, glob\n" +
            "def read_cpu():\n" +
            "    p = list(map(int, open('/proc/stat').readline().split()[1:]))\n" +
            "    return sum(p), p[3] + p[4]\n" +
            "def read_temp():\n" +
            "    for nf in glob.glob('/sys/class/hwmon/hwmon*/name'):\n" +
            "        try:\n" +
            "            if open(nf).read().strip() in ('k10temp','coretemp','zenpower'):\n" +
            "                return int(open(nf[:-4] + 'temp1_input').read().strip()) // 1000\n" +
            "        except: pass\n" +
            "    return 0\n" +
            "t1, i1 = read_cpu()\n" +
            "time.sleep(0.35)\n" +
            "while True:\n" +
            "    t2, i2 = read_cpu()\n" +
            "    dt, di = t2 - t1, i2 - i1\n" +
            "    cpu = max(0, min(100, round(((dt - di) / dt) * 100))) if dt > 0 else 0\n" +
            "    t1, i1 = t2, i2\n" +
            "    mem = {}\n" +
            "    for l in open('/proc/meminfo'):\n" +
            "        if ':' in l:\n" +
            "            k, v = l.split(':', 1)\n" +
            "            if k in ('MemTotal','MemAvailable'): mem[k] = int(v.strip().split()[0])\n" +
            "    used = max(0, mem.get('MemTotal',1) - mem.get('MemAvailable',0))\n" +
            "    rp = round(used / max(1, mem.get('MemTotal',1)) * 100)\n" +
            "    ug = round(used / 1048576.0, 1)\n" +
            "    print(f'{cpu} {rp} {ug} {read_temp()}', flush=True)\n" +
            "    time.sleep(2.0)\n"
        ]

        stdout: SplitParser {
            onRead: line => {
                const parts = line.trim().split(/\s+/);
                if (parts.length >= 4) {
                    root.cpuPercent = parseInt(parts[0], 10) || 0;
                    root.ramPercent = parseInt(parts[1], 10) || 0;
                    root.ramUsed = parts[2] || "0.0";
                    root.cpuTemp = parseInt(parts[3], 10) || 0;
                }
            }
        }
    }
}
