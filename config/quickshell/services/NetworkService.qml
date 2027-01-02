pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

Singleton {
    id: root

    readonly property string helper: ShellState.bin("qs-netbt")

    Connections {
        target: ShellState
        function onBinDirChanged() {
            root.refreshStatus();
        }
    }

    property bool wifiEnabled: true
    property string wifiSsid: ""
    property int wifiSignal: 0
    property bool ethernet: false

    property bool btPowered: false
    property int btConnectedCount: 0
    property string btConnectedName: ""
    property int btConnectedBattery: -1

    property var wifiNetworks: []
    property var btDevices: []

    property bool scanningWifi: false
    property bool scanningBt: false
    property bool busy: false
    property string connectingSsid: ""
    property double lastWifiScanMs: 0

    readonly property string wifiIcon: {
        if (ethernet) return "󰈀";
        if (!wifiEnabled) return "󰖪";
        return "󰖩";
    }

    readonly property string btIcon: {
        if (!btPowered) return "󰂲";
        if (btConnectedCount > 0) return "󰂱";
        return "󰂯";
    }

    function refreshStatus() {
        if (!statusProc.running) statusProc.running = true;
    }

    function refreshWifi(rescan) {
        if (wifiListProc.running) return;
        const now = Date.now();
        // Auto-rescan if list is empty or cache is older than 30s so Connect works immediately
        const needScan = !!rescan || (wifiEnabled && (wifiNetworks.length === 0 || (now - lastWifiScanMs) > 30000));
        scanningWifi = needScan;
        if (needScan) lastWifiScanMs = now;
        wifiListProc.command = needScan ? [helper, "wifi-list", "--rescan"] : [helper, "wifi-list"];
        wifiListProc.running = true;
    }

    function refreshBt() {
        if (!btListProc.running) btListProc.running = true;
    }

    function scanBt() {
        if (btScanProc.running) return;
        scanningBt = true;
        btScanProc.running = true;
    }

    function runAction(args, afterRefreshWifi, afterRefreshBt, stdinPayload) {
        if (actionProc.running) return;
        busy = true;
        actionProc.afterWifi = !!afterRefreshWifi;
        actionProc.afterBt = !!afterRefreshBt;
        actionProc.pendingStdin = (stdinPayload !== undefined && stdinPayload !== null) ? String(stdinPayload) : "";
        actionProc.command = [helper].concat(args);
        actionProc.running = true;
        if (actionProc.pendingStdin.length > 0) {
            actionProc.write(actionProc.pendingStdin + "\n");
            actionProc.pendingStdin = "";
        }
    }

    function toggleWifi() {
        if (actionProc.running) return;
        wifiEnabled = !wifiEnabled;
        runAction(["wifi-toggle"], true, false);
    }

    function connectWifi(ssid, password) {
        if (actionProc.running) return;
        connectingSsid = ssid || "";
        if (password && password.length > 0) {
            runAction(["wifi-connect-stdin", ssid], true, false, password);
        } else {
            runAction(["wifi-connect", ssid], true, false);
        }
    }

    function disconnectWifi(ssid) {
        runAction(["wifi-disconnect", ssid], true, false);
    }

    function forgetWifi(ssid) {
        runAction(["wifi-forget", ssid], true, false);
    }

    function toggleBluetooth() {
        if (actionProc.running) return;
        btPowered = !btPowered;
        runAction(["bt-toggle"], false, true);
    }

    function toggleBtDevice(dev) {
        if (!dev) return;
        if (dev.connected) {
            runAction(["bt-disconnect", dev.mac, dev.name], false, true);
        } else {
            runAction(["bt-connect", dev.mac, dev.name], false, true);
        }
    }

    function removeBtDevice(dev) {
        if (!dev) return;
        runAction(["bt-remove", dev.mac, dev.name], false, true);
    }

    Timer {
        interval: (ShellState.controlCenterVisible || ShellState.settingsVisible) ? 15000 : 45000
        running: !ShellState.lockScreenOpen && !ShellState.gameMode && (!ShellState.zenMode || ShellState.controlCenterVisible || ShellState.settingsVisible)
        repeat: true
        triggeredOnStart: true
        onTriggered: root.refreshStatus()
    }

    Process {
        id: statusProc
        command: [root.helper, "status"]
        stdout: StdioCollector {
            id: netStatusCollector
            waitForEnd: true
            onStreamFinished: {
                if (actionProc.running) return;
                try {
                    const d = JSON.parse(String(netStatusCollector.text || "").trim());
                    root.wifiEnabled = !!d.wifiEnabled;
                    root.wifiSsid = d.wifiSsid || "";
                    root.wifiSignal = d.wifiSignal || 0;
                    root.ethernet = !!d.ethernet;
                    root.btPowered = !!d.btPowered;
                    root.btConnectedCount = d.btConnectedCount || 0;
                    root.btConnectedName = d.btConnectedName || "";
                    root.btConnectedBattery = (d.btConnectedBattery !== undefined && d.btConnectedBattery !== null) ? Number(d.btConnectedBattery) : -1;
                } catch (e) {}
            }
        }
    }

    Process {
        id: wifiListProc
        command: [root.helper, "wifi-list"]
        stdout: StdioCollector {
            id: wifiListCollector
            waitForEnd: true
            onStreamFinished: {
                try {
                    const parsed = JSON.parse(String(wifiListCollector.text || "[]").trim());
                    if (Array.isArray(parsed)) root.wifiNetworks = parsed;
                } catch (e) {}
            }
        }
        onRunningChanged: {
            if (!running) root.scanningWifi = false;
        }
    }

    Process {
        id: btListProc
        command: [root.helper, "bt-list"]
        stdout: StdioCollector {
            id: btListCollector
            waitForEnd: true
            onStreamFinished: {
                try {
                    const parsed = JSON.parse(String(btListCollector.text || "[]").trim());
                    if (Array.isArray(parsed)) root.btDevices = parsed;
                } catch (e) {}
            }
        }
    }

    Process {
        id: btScanProc
        command: [root.helper, "bt-scan"]
        stdout: StdioCollector {
            id: btScanCollector
            waitForEnd: true
            onStreamFinished: {
                try {
                    const parsed = JSON.parse(String(btScanCollector.text || "[]").trim());
                    if (Array.isArray(parsed)) root.btDevices = parsed;
                } catch (e) {}
            }
        }
        onRunningChanged: {
            if (!running) root.scanningBt = false;
        }
    }

    Process {
        id: actionProc
        stdinEnabled: true
        property bool afterWifi: false
        property bool afterBt: false
        property string pendingStdin: ""
        onRunningChanged: {
            if (!running) {
                root.busy = false;
                root.connectingSsid = "";
                root.refreshStatus();
                if (afterWifi) root.refreshWifi(false);
                if (afterBt) root.refreshBt();
            }
        }
    }
}
