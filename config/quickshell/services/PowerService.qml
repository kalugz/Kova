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
            "        cur = float(rtxt(bls[0] + '/brightness'))\n" +
            "        mx = float(rtxt(bls[0] + '/max_brightness'))\n" +
            "        if mx > 0: br = max(0.05, min(1.0, cur / mx))\n" +
            "    except:\n" +
            "        try:\n" +
            "            cur = float(subprocess.check_output(['brightnessctl', 'g'], text=True, timeout=2).strip())\n" +
            "            mx = float(subprocess.check_output(['brightnessctl', 'm'], text=True, timeout=2).strip())\n" +
            "            if mx > 0: br = max(0.05, min(1.0, cur / mx))\n" +
            "        except: pass\n" +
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
}
