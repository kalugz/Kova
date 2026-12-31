pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Hyprland

// Laptop Power, Battery, Brightness & Power-Profiles service.
// Completely dormant (0 timers, 0 subprocesses) when ShellState.deviceType === "desktop".
QtObject {
    id: root

    property bool detectedBattery: false
    property bool hasBattery: false
    property int batteryPercent: 100
    property bool charging: false
    property string batteryStatus: ""
    property bool lowNotified: false

    property bool hasBrightness: false
    property real brightness: 1.0 // 0.05 .. 1.0

    property bool hasPowerProfiles: false
    property string powerProfile: "balanced" // "power-saver" | "balanced" | "performance"

    // Peripheral batteries (wireless mice, keyboards, headsets, gamepads via UPower / HID++)
    // Works on BOTH Desktop PCs and Laptops; polled strictly on-demand while Control Center is open (0% idle CPU!)
    property var peripheralBatteries: []

    // Brightness OSD state
    property bool osdVisible: false
    property bool osdOpen: false
    property string osdScreen: ""

    readonly property bool isLaptopMode: {
        if (ShellState.deviceType === "desktop") return false;
        if (ShellState.deviceType === "laptop") return true;
        return detectedBattery;
    }

    readonly property bool showBatteryOnBar: isLaptopMode && hasBattery && ShellState.barShowBattery
    readonly property bool showBrightnessUi: isLaptopMode && hasBrightness && ShellState.ccShowBrightness
    readonly property bool showPowerProfilesUi: isLaptopMode && hasPowerProfiles && ShellState.ccShowPowerProfiles

    readonly property string batteryIcon: {
        if (charging) return "󰂄";
        if (batteryPercent >= 95) return "󰁹";
        if (batteryPercent >= 85) return "󰂂";
        if (batteryPercent >= 75) return "󰂁";
        if (batteryPercent >= 65) return "󰂀";
        if (batteryPercent >= 55) return "󰁿";
        if (batteryPercent >= 45) return "󰁾";
        if (batteryPercent >= 35) return "󰁽";
        if (batteryPercent >= 25) return "󰁼";
        if (batteryPercent >= 15) return "󰁻";
        return "󰁺";
    }

    readonly property string brightnessIcon: {
        if (brightness <= 0.30) return "󰃞";
        if (brightness <= 0.65) return "󰃟";
        return "󰃠";
    }

    function refresh() {
        if (ShellState.deviceType === "desktop") {
            if (probeProc.running) probeProc.running = false;
            hasBattery = false;
            hasBrightness = false;
            hasPowerProfiles = false;
            return;
        }
        if (probeProc.running) return;
        probeProc.running = true;
    }

    function showBrightnessOsd() {
        if (ShellState.controlCenterOpen || ShellState.lockScreenOpen) return;
        osdScreen = Hyprland.focusedMonitor ? Hyprland.focusedMonitor.name : "";
        osdCloseTimer.stop();
        osdVisible = true;
        osdOpen = true;
        osdHideTimer.restart();
    }

    function showExternalBrightnessOsd(pctVal) {
        brightness = Math.max(0.0, Math.min(1.0, pctVal / 100.0));
        showBrightnessOsd();
    }

    function setBrightness(val) {
        const clamped = Math.max(0.05, Math.min(1.0, val));
        brightness = clamped;
        const pct = Math.round(clamped * 100);
        Quickshell.execDetached(["brightnessctl", "-e4", "set", pct + "%"]);
        showBrightnessOsd();
    }

    function stepBrightness(deltaPct) {
        if (!hasBrightness || ShellState.deviceType === "desktop") return;
        const next = Math.max(0.05, Math.min(1.0, brightness + (deltaPct / 100.0)));
        setBrightness(next);
    }

    function setPowerProfile(profile) {
        const clean = String(profile || "").trim();
        if (["power-saver", "balanced", "performance"].indexOf(clean) < 0) return;
        powerProfile = clean;
        Quickshell.execDetached(["powerprofilesctl", "set", clean]);
    }

    function refreshPeripherals() {
        if (peripheralProc.running) return;
        peripheralProc.running = true;
    }

    property Timer peripheralPollTimer: Timer {
        interval: 60000
        repeat: true
        running: ShellState.controlCenterOpen && !ShellState.lockScreenOpen
        onTriggered: root.refreshPeripherals()
    }

    property Timer pollTimer: Timer {
        interval: 25000
        repeat: true
        running: !ShellState.lockScreenOpen && ShellState.deviceType !== "desktop" && (root.detectedBattery || ShellState.deviceType === "laptop")
        onTriggered: root.refresh()
    }

    property Timer osdHideTimer: Timer {
        interval: 1450
        repeat: false
        onTriggered: {
            root.osdOpen = false;
            osdCloseTimer.restart();
        }
    }

    property Timer osdCloseTimer: Timer {
        interval: 220
        repeat: false
        onTriggered: {
            if (!root.osdOpen) root.osdVisible = false;
        }
    }

    property Connections deviceConn: Connections {
        target: ShellState
        function onDeviceTypeChanged() {
            root.refresh();
        }
        function onControlCenterOpenChanged() {
            if (ShellState.controlCenterOpen) root.refreshPeripherals();
        }
    }

    Component.onCompleted: refresh()

    property Process probeProc: Process {
        command: [
            "python3", "-c",
            "import glob, json, os, shutil, subprocess\n" +
            "def rtxt(p):\n" +
            "    try:\n" +
            "        with open(p, encoding='utf-8', errors='ignore') as f: return f.read().strip()\n" +
            "    except: return ''\n" +
            "bats = sorted(glob.glob('/sys/class/power_supply/BAT*'))\n" +
            "has_bat = len(bats) > 0\n" +
            "pct, chg, st = 100, False, ''\n" +
            "if has_bat:\n" +
            "    tot_now = tot_full = 0.0\n" +
            "    caps = []\n" +
            "    sts = []\n" +
            "    for b in bats:\n" +
            "        st_b = rtxt(b + '/status')\n" +
            "        if st_b: sts.append(st_b)\n" +
            "        try: caps.append(max(0, min(100, int(rtxt(b + '/capacity')))))\n" +
            "        except: pass\n" +
            "        for kn, kf in (('energy_now','energy_full'), ('charge_now','charge_full')):\n" +
            "            try:\n" +
            "                en = float(rtxt(b + '/' + kn)); ef = float(rtxt(b + '/' + kf))\n" +
            "                if ef > 0: tot_now += en; tot_full += ef; break\n" +
            "            except: pass\n" +
            "    if tot_full > 0:\n" +
            "        pct = max(0, min(100, int(round((tot_now / tot_full) * 100.0))))\n" +
            "    elif caps:\n" +
            "        pct = int(round(sum(caps) / len(caps)))\n" +
            "    st = next((s for s in sts if s.lower() == 'charging'), sts[0] if sts else '')\n" +
            "    chg = any(s.lower() in ('charging', 'full') for s in sts)\n" +
            "has_br, br = False, 1.0\n" +
            "bls = sorted(glob.glob('/sys/class/backlight/*'))\n" +
            "if bls and shutil.which('brightnessctl'):\n" +
            "    has_br = True\n" +
            "    try:\n" +
            "        # Query brightnessctl -e4 -m so readback matches perceptual -e4 set scale 1:1\n" +
            "        out_m = subprocess.check_output(['brightnessctl', '-e4', '-m'], text=True, stderr=subprocess.DEVNULL, timeout=2).strip()\n" +
            "        parts = out_m.splitlines()[0].split(',') if out_m else []\n" +
            "        if len(parts) >= 4 and parts[3].endswith('%'):\n" +
            "            br = max(0.05, min(1.0, float(parts[3].rstrip('%')) / 100.0))\n" +
            "        else:\n" +
            "            cur = float(rtxt(bls[0] + '/brightness'))\n" +
            "            mx = float(rtxt(bls[0] + '/max_brightness'))\n" +
            "            if mx > 0: br = max(0.05, min(1.0, (cur / mx) ** 0.25))\n" +
            "    except Exception:\n" +
            "        try:\n" +
            "            cur = float(rtxt(bls[0] + '/brightness'))\n" +
            "            mx = float(rtxt(bls[0] + '/max_brightness'))\n" +
            "            if mx > 0: br = max(0.05, min(1.0, (cur / mx) ** 0.25))\n" +
            "        except Exception: pass\n" +
            "has_pp, pp = False, 'balanced'\n" +
            "if shutil.which('powerprofilesctl'):\n" +
            "    try:\n" +
            "        out = subprocess.check_output(['powerprofilesctl', 'get'], text=True, stderr=subprocess.DEVNULL, timeout=2).strip()\n" +
            "        if out: has_pp, pp = True, out\n" +
            "    except: pass\n" +
            "print(json.dumps({'hasBat':has_bat,'pct':pct,'chg':chg,'st':st,'hasBr':has_br,'br':br,'hasPp':has_pp,'pp':pp}))"
        ]
        stdout: StdioCollector {
            id: powerProbeCollector
            waitForEnd: true
            onStreamFinished: {
                if (ShellState.deviceType === "desktop") return;
                try {
                    const d = JSON.parse(String(powerProbeCollector.text || "").trim());
                    root.detectedBattery = !!d.hasBat;
                    root.hasBattery = !!d.hasBat;
                    root.batteryPercent = d.pct ?? 100;
                    root.charging = !!d.chg;
                    root.batteryStatus = d.st || "";
                    root.hasBrightness = !!d.hasBr;
                    root.brightness = d.br ?? 1.0;
                    root.hasPowerProfiles = !!d.hasPp;
                    root.powerProfile = d.pp || "balanced";

                    if (root.isLaptopMode && root.hasBattery && !root.charging && root.batteryPercent <= 15) {
                        if (!root.lowNotified) {
                            root.lowNotified = true;
                            Quickshell.execDetached([
                                "notify-send", "-u", "critical", "-a", "Kova", "--",
                                "Low Battery (" + root.batteryPercent + "%)",
                                "Plug in your charger soon."
                            ]);
                        }
                    } else if (root.charging || root.batteryPercent > 20) {
                        root.lowNotified = false;
                    }
                } catch (e) {}
            }
        }
    }

    // On-demand UPower + /sys/class/power_supply HID++ peripheral battery probe (0% idle overhead)
    property Process peripheralProc: Process {
        command: [
            "python3", "-c",
            "import glob, json, os, re, shutil, subprocess\n" +
            "def icon_for(kind, name):\n" +
            "    s = (kind + ' ' + name).lower()\n" +
            "    if any(k in s for k in ('mouse', 'trackball', 'trackpad', 'mx master', 'g pro', 'viper', 'deathadder', 'superlight', 'basilisk', 'aerox')):\n" +
            "        return '󰍽', 'mouse'\n" +
            "    if any(k in s for k in ('keyboard', 'kbd', 'keychron', 'wooting', 'anne')):\n" +
            "        return '󰌌', 'keyboard'\n" +
            "    if any(k in s for k in ('gaming', 'gamepad', 'controller', 'dualsense', 'dualshock', 'xbox', 'joy-con', 'pro controller')):\n" +
            "        return '󰊴', 'gamepad'\n" +
            "    if any(k in s for k in ('headset', 'headphone', 'audio', 'earbud', 'airpod', 'buds', 'wh-1000', 'arctis', 'hyperx', 'cloud', 'sony', 'bose', 'jbl', 'sennheiser')):\n" +
            "        return '󰋋', 'audio'\n" +
            "    if any(k in s for k in ('tablet', 'pen', 'stylus', 'wacom')):\n" +
            "        return '󰏫', 'pen'\n" +
            "    return '󰂯', 'device'\n" +
            "devs = []\n" +
            "seen = set()\n" +
            "if shutil.which('upower'):\n" +
            "    try:\n" +
            "        paths = subprocess.check_output(['upower', '--enumerate'], text=True, stderr=subprocess.DEVNULL, timeout=2).splitlines()\n" +
            "        for p in paths:\n" +
            "            pl = p.lower()\n" +
            "            if not p.strip() or 'displaydevice' in pl or 'line_power' in pl or '/battery_bat' in pl:\n" +
            "                continue\n" +
            "            try:\n" +
            "                info = subprocess.check_output(['upower', '-i', p], text=True, stderr=subprocess.DEVNULL, timeout=2)\n" +
            "            except Exception:\n" +
            "                continue\n" +
            "            pm = re.search(r'percentage:\\s*(\\d+)', info)\n" +
            "            if not pm: continue\n" +
            "            pct = max(0, min(100, int(pm.group(1))))\n" +
            "            mm = re.search(r'^\\s*model:\\s*(.+)$', info, re.M)\n" +
            "            nm = mm.group(1).strip() if mm else os.path.basename(p).replace('_', ' ')\n" +
            "            sm = re.search(r'^\\s*state:\\s*(.+)$', info, re.M)\n" +
            "            chg = bool(sm and 'charging' in sm.group(1).lower() and 'discharging' not in sm.group(1).lower())\n" +
            "            kind = os.path.basename(p).split('_')[0]\n" +
            "            key = nm.lower()\n" +
            "            if key in seen: continue\n" +
            "            seen.add(key)\n" +
            "            ic, ktag = icon_for(kind, nm)\n" +
            "            devs.append({'name': nm[:20], 'icon': ic, 'kind': ktag, 'percent': pct, 'charging': chg})\n" +
            "    except Exception: pass\n" +
            "for sp in sorted(glob.glob('/sys/class/power_supply/*')):\n" +
            "    bn = os.path.basename(sp)\n" +
            "    if re.match(r'^(BAT|AC|ADP|CMB|ucsi|USB|tcpm)', bn, re.I): continue\n" +
            "    try:\n" +
            "        with open(sp + '/capacity', encoding='utf-8', errors='ignore') as _f: cap = _f.read().strip()\n" +
            "        pct = max(0, min(100, int(cap)))\n" +
            "    except Exception: continue\n" +
            "    try:\n" +
            "        with open(sp + '/model_name', encoding='utf-8', errors='ignore') as _f: nm = _f.read().strip()\n" +
            "    except Exception: nm = bn.replace('_', ' ')\n" +
            "    try:\n" +
            "        with open(sp + '/status', encoding='utf-8', errors='ignore') as _f: st = _f.read().strip().lower()\n" +
            "    except Exception: st = ''\n" +
            "    key = nm.lower()\n" +
            "    if key in seen: continue\n" +
            "    seen.add(key)\n" +
            "    ic, ktag = icon_for(bn, nm)\n" +
            "    devs.append({'name': nm[:20], 'icon': ic, 'kind': ktag, 'percent': pct, 'charging': st == 'charging'})\n" +
            "print(json.dumps(devs[:6]))"
        ]
        stdout: StdioCollector {
            id: periphCollector
            waitForEnd: true
            onStreamFinished: {
                try {
                    const parsed = JSON.parse(String(periphCollector.text || "[]").trim() || "[]");
                    root.peripheralBatteries = Array.isArray(parsed) ? parsed : [];
                } catch (e) {
                    root.peripheralBatteries = [];
                }
            }
        }
    }
}
