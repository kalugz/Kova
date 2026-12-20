pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

Singleton {
    id: root

    readonly property string helper: Quickshell.env("HOME") + "/.local/bin/qs-netbt"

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

    function runAction(args, afterRefreshWifi, afterRefreshBt) {
        if (actionProc.running) return;
        busy = true;
        actionProc.afterWifi = !!afterRefreshWifi;
        actionProc.afterBt = !!afterRefreshBt;
        actionProc.command = [helper].concat(args);
        actionProc.running = true;
    }

    function toggleWifi() {
        wifiEnabled = !wifiEnabled;
        runAction(["wifi-toggle"], true, false);
    }

    function connectWifi(ssid, password) {
        connectingSsid = ssid || "";
        const args = password && password.length > 0 ? ["wifi-connect", ssid, password] : ["wifi-connect", ssid];
        runAction(args, true, false);
    }

    function disconnectWifi(ssid) {
        runAction(["wifi-disconnect", ssid], true, false);
    }

    function forgetWifi(ssid) {
        runAction(["wifi-forget", ssid], true, false);
    }

    function toggleBluetooth() {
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
        interval: 15000
        running: true
        repeat: true
        triggeredOnStart: true
        onTriggered: root.refreshStatus()
    }

    Process {
        id: statusProc
        command: [root.helper, "status"]
        stdout: SplitParser {
            onRead: line => {
                try {
                    const d = JSON.parse(line.trim());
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
        stdout: SplitParser {
            onRead: line => {
                try {
                    root.wifiNetworks = JSON.parse(line.trim());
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
        stdout: SplitParser {
            onRead: line => {
                try {
                    root.btDevices = JSON.parse(line.trim());
                } catch (e) {}
            }
        }
    }

    Process {
        id: btScanProc
        command: [root.helper, "bt-scan"]
        stdout: SplitParser {
            onRead: line => {
                try {
                    root.btDevices = JSON.parse(line.trim());
                } catch (e) {}
            }
        }
        onRunningChanged: {
            if (!running) root.scanningBt = false;
        }
    }

    Process {
        id: actionProc
        property bool afterWifi: false
        property bool afterBt: false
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
