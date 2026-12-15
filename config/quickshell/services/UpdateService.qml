pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

// Multi-distro background system update checker (pacman / dnf / zypper / apt / xbps)
QtObject {
    id: root

    property int updateCount: 0
    property string manager: ""
    property var previewList: []
    property bool checking: false

    readonly property bool visibleOnBar: ShellState.barShowUpdates && updateCount > 0

    function checkNow() {
        if (checking) return;
        checking = true;
        checkProc.running = false;
        checkProc.running = true;
    }

    function launchUpgrade() {
        Quickshell.execDetached([Quickshell.env("HOME") + "/.local/bin/qs-updates", "upgrade"]);
        // Refresh update count shortly after user finishes upgrading
        postUpgradeTimer.restart();
    }

    // Initial check 15s after startup (zero impact on login speed)
    property Timer initTimer: Timer {
        interval: 15000
        repeat: false
        running: true
        onTriggered: root.checkNow()
    }

    // Periodic check every 2 hours
    property Timer periodicTimer: Timer {
        interval: 7200000
        repeat: true
        running: true
        onTriggered: root.checkNow()
    }

    property Timer postUpgradeTimer: Timer {
        interval: 45000
        repeat: false
        onTriggered: root.checkNow()
    }

    property Process checkProc: Process {
        command: [Quickshell.env("HOME") + "/.local/bin/qs-updates", "check"]
        stdout: SplitParser {
            splitMarker: ""
            onRead: data => {
                root.checking = false;
                try {
                    const d = JSON.parse(data.trim());
                    root.updateCount = d.count || 0;
                    root.manager = d.manager || "";
                    root.previewList = d.preview || [];
                } catch (e) {
                    root.updateCount = 0;
                }
            }
        }
        onRunningChanged: {
            if (!running) root.checking = false;
        }
    }
}
