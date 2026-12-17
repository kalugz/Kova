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

    // Ultra-lightweight pure POSIX shell + /proc streaming loop (~1.5 MB RSS instead of ~12 MB Python!)
    Process {
        id: statsStream
        running: true
        command: [
            "bash", "-c",
            "LC_ALL=C\n" +
            "TEMP_FILE=''\n" +
            "for nf in /sys/class/hwmon/hwmon*/name; do\n" +
            "  [ -r \"$nf\" ] || continue\n" +
            "  read -r nm < \"$nf\" 2>/dev/null || continue\n" +
            "  case \"$nm\" in k10temp|coretemp|zenpower|acpitz) " +
            "    cand=\"${nf%name}temp1_input\"; [ -r \"$cand\" ] && { TEMP_FILE=\"$cand\"; break; } ;; esac\n" +
            "done\n" +
            "read -r _ u1 n1 s1 i1 w1 q1 sq1 st1 _ < /proc/stat\n" +
            "t1=$((u1+n1+s1+i1+w1+q1+sq1+st1)); id1=$((i1+w1))\n" +
            "sleep 0.35\n" +
            "while :; do\n" +
            "  read -r _ u2 n2 s2 i2 w2 q2 sq2 st2 _ < /proc/stat\n" +
            "  t2=$((u2+n2+s2+i2+w2+q2+sq2+st2)); id2=$((i2+w2))\n" +
            "  dt=$((t2-t1)); di=$((id2-id1)); t1=$t2; id1=$id2\n" +
            "  if [ $dt -gt 0 ]; then cpu=$(((dt-di)*100/dt)); else cpu=0; fi\n" +
            "  [ $cpu -lt 0 ] && cpu=0; [ $cpu -gt 100 ] && cpu=100\n" +
            "  mt=1; ma=0\n" +
            "  while read -r k v _; do\n" +
            "    case \"$k\" in MemTotal:) mt=$v ;; MemAvailable:) ma=$v; break ;; esac\n" +
            "  done < /proc/meminfo\n" +
            "  used=$((mt-ma)); [ $used -lt 0 ] && used=0\n" +
            "  rp=$((used*100/mt))\n" +
            "  ug_t=$((used*10/1048576)); ug=\"$((ug_t/10)).$((ug_t%10))\"\n" +
            "  tc=0\n" +
            "  if [ -n \"$TEMP_FILE\" ] && read -r tr < \"$TEMP_FILE\" 2>/dev/null; then tc=$((tr/1000)); fi\n" +
            "  printf '%d %d %s %d\\n' \"$cpu\" \"$rp\" \"$ug\" \"$tc\"\n" +
            "  sleep 2\n" +
            "done"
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
