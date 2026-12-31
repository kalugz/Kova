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
        Quickshell.execDetached([
            "sh", "-c",
            "for t in kitty foot ghostty alacritty wezterm; do command -v \"$t\" >/dev/null 2>&1 && exec \"$t\" -e btop; done"
        ]);
    }

    // Ultra-lightweight pure POSIX shell + /proc streaming loop (~1.5 MB RSS, 0 forks in hot loop)
    // Prioritizes CPU die/package sensors (coretemp/k10temp/zenpower -> x86_pkg_temp -> EC/acpitz)
    // and recovers gracefully from missing temp1_input, transient sysfs errors, or suspend/resume.
    property bool _backoffPause: false
    readonly property bool needsPolling: !ShellState.lockScreenOpen
        && (ShellState.gameBarOpen
            || (!ShellState.gameMode
                && !ShellState.zenMode
                && (ShellState.showBarStats || (ShellState.showDesktopWidgets && ShellState.wStats) || ShellState.sysMonVisible || ShellState.dashboardOpen || ShellState.controlCenterVisible)))

    Timer {
        id: restartTimer
        interval: 5000
        repeat: false
        onTriggered: root._backoffPause = false
    }

    Process {
        id: statsStream
        running: root.needsPolling && !root._backoffPause
        onRunningChanged: {
            if (!running && root.needsPolling && !root._backoffPause) {
                root._backoffPause = true;
                restartTimer.restart();
            }
        }
        command: [
            "bash", "-c",
            "LC_ALL=C\n" +
            "TEMP_FILE=''\n" +
            "TEMP_FAILS=0\n" +
            "REPROBE_TICKS=0\n" +
            "pick_hwmon_temp() {\n" +
            "  local d=\"$1\" best='' tf lf lbl raw\n" +
            "  for tf in \"${d}\"temp*_input; do\n" +
            "    [ -r \"$tf\" ] || continue\n" +
            "    read -r raw < \"$tf\" 2>/dev/null || continue\n" +
            "    case \"$raw\" in ''|*[!0-9]*) continue ;; esac\n" +
            "    [ \"$raw\" -ge 1000 ] && [ \"$raw\" -le 130000 ] || continue\n" +
            "    lf=\"${tf%_input}_label\"\n" +
            "    if [ -r \"$lf\" ] && read -r lbl < \"$lf\" 2>/dev/null; then\n" +
            "      case \"$lbl\" in Package*|Tctl|Tdie|Core\\ 0|CPU*) TEMP_FILE=\"$tf\"; return 0 ;; esac\n" +
            "    fi\n" +
            "    [ -z \"$best\" ] && best=\"$tf\"\n" +
            "  done\n" +
            "  [ -n \"$best\" ] && { TEMP_FILE=\"$best\"; return 0; }\n" +
            "  return 1\n" +
            "}\n" +
            "find_temp_file() {\n" +
            "  TEMP_FILE=''\n" +
            "  local nf nm tz ttype raw\n" +
            "  for nf in /sys/class/hwmon/hwmon*/name; do\n" +
            "    [ -r \"$nf\" ] || continue\n" +
            "    read -r nm < \"$nf\" 2>/dev/null || continue\n" +
            "    case \"$nm\" in coretemp|k10temp|zenpower|zenpower3|k8temp|fam15h_power|cpu_thermal|soc_thermal)\n" +
            "      pick_hwmon_temp \"${nf%name}\" && return 0 ;; esac\n" +
            "  done\n" +
            "  for tz in /sys/class/thermal/thermal_zone*; do\n" +
            "    [ -r \"$tz/type\" ] && [ -r \"$tz/temp\" ] || continue\n" +
            "    read -r ttype < \"$tz/type\" 2>/dev/null || continue\n" +
            "    case \"$ttype\" in x86_pkg_temp|TCPU|CPU*|cpu*|B0D4|soc_thermal|k10temp)\n" +
            "      if read -r raw < \"$tz/temp\" 2>/dev/null; then\n" +
            "        case \"$raw\" in ''|*[!0-9]*) continue ;; esac\n" +
            "        if [ \"$raw\" -ge 1000 ] && [ \"$raw\" -le 130000 ]; then TEMP_FILE=\"$tz/temp\"; return 0; fi\n" +
            "      fi ;; esac\n" +
            "  done\n" +
            "  for nf in /sys/class/hwmon/hwmon*/name; do\n" +
            "    [ -r \"$nf\" ] || continue\n" +
            "    read -r nm < \"$nf\" 2>/dev/null || continue\n" +
            "    case \"$nm\" in thinkpad|dell_smm|asus-ec-sensors|nct6775|it87|acpitz)\n" +
            "      pick_hwmon_temp \"${nf%name}\" && return 0 ;; esac\n" +
            "  done\n" +
            "  for tz in /sys/class/thermal/thermal_zone*; do\n" +
            "    [ -r \"$tz/temp\" ] || continue\n" +
            "    if read -r raw < \"$tz/temp\" 2>/dev/null; then\n" +
            "      case \"$raw\" in ''|*[!0-9]*) continue ;; esac\n" +
            "      if [ \"$raw\" -ge 1000 ] && [ \"$raw\" -le 130000 ]; then TEMP_FILE=\"$tz/temp\"; return 0; fi\n" +
            "    fi\n" +
            "  done\n" +
            "  return 1\n" +
            "}\n" +
            "find_temp_file || true\n" +
            "read -r _ u1 n1 s1 i1 w1 q1 sq1 st1 _ < /proc/stat 2>/dev/null || true\n" +
            "t1=$(( ${u1:-0}+${n1:-0}+${s1:-0}+${i1:-0}+${w1:-0}+${q1:-0}+${sq1:-0}+${st1:-0} ))\n" +
            "id1=$(( ${i1:-0}+${w1:-0} ))\n" +
            "sleep 0.35\n" +
            "while :; do\n" +
            "  cpu=0\n" +
            "  if read -r _ u2 n2 s2 i2 w2 q2 sq2 st2 _ < /proc/stat 2>/dev/null; then\n" +
            "    t2=$(( ${u2:-0}+${n2:-0}+${s2:-0}+${i2:-0}+${w2:-0}+${q2:-0}+${sq2:-0}+${st2:-0} ))\n" +
            "    id2=$(( ${i2:-0}+${w2:-0} ))\n" +
            "    dt=$((t2-t1)); di=$((id2-id1)); t1=$t2; id1=$id2\n" +
            "    if [ $dt -gt 0 ]; then cpu=$(((dt-di)*100/dt)); fi\n" +
            "    [ $cpu -lt 0 ] && cpu=0; [ $cpu -gt 100 ] && cpu=100\n" +
            "  fi\n" +
            "  mt=1; ma=0\n" +
            "  while read -r k v _; do\n" +
            "    case \"$k\" in MemTotal:) mt=${v:-1} ;; MemAvailable:) ma=${v:-0}; break ;; esac\n" +
            "  done < /proc/meminfo 2>/dev/null\n" +
            "  [ \"${mt:-0}\" -gt 0 ] || mt=1\n" +
            "  used=$((mt-ma)); [ $used -lt 0 ] && used=0\n" +
            "  rp=$((used*100/mt))\n" +
            "  ug_t=$((used*10/1048576)); ug=\"$((ug_t/10)).$((ug_t%10))\"\n" +
            "  tc=0\n" +
            "  if [ -n \"$TEMP_FILE\" ] && read -r tr < \"$TEMP_FILE\" 2>/dev/null; then\n" +
            "    case \"$tr\" in\n" +
            "      ''|*[!0-9]*) TEMP_FAILS=$((TEMP_FAILS+1)) ;;\n" +
            "      *) if [ \"$tr\" -ge 1000 ] && [ \"$tr\" -le 130000 ]; then tc=$((tr/1000)); TEMP_FAILS=0; else TEMP_FAILS=$((TEMP_FAILS+1)); fi ;;\n" +
            "    esac\n" +
            "  else\n" +
            "    TEMP_FAILS=$((TEMP_FAILS+1))\n" +
            "  fi\n" +
            "  if [ -n \"$TEMP_FILE\" ] && [ $TEMP_FAILS -ge 3 ]; then\n" +
            "    TEMP_FAILS=0; find_temp_file || true\n" +
            "  elif [ -z \"$TEMP_FILE\" ]; then\n" +
            "    REPROBE_TICKS=$((REPROBE_TICKS+1))\n" +
            "    if [ $REPROBE_TICKS -ge 30 ]; then REPROBE_TICKS=0; find_temp_file || true; fi\n" +
            "  fi\n" +
            "  printf '%d %d %s %d\\n' \"$cpu\" \"$rp\" \"$ug\" \"$tc\"\n" +
            "  sleep 2\n" +
            "done"
        ]

        stdout: SplitParser {
            onRead: line => {
                const parts = line.trim().split(/\s+/);
                if (parts.length >= 4) {
                    const cpu = parseInt(parts[0], 10);
                    const ram = parseInt(parts[1], 10);
                    const temp = parseInt(parts[3], 10);
                    root.cpuPercent = isNaN(cpu) ? 0 : Math.max(0, Math.min(100, cpu));
                    root.ramPercent = isNaN(ram) ? 0 : Math.max(0, Math.min(100, ram));
                    root.ramUsed = parts[2] || "0.0";
                    root.cpuTemp = isNaN(temp) ? 0 : Math.max(0, Math.min(130, temp));
                }
            }
        }
    }
}
