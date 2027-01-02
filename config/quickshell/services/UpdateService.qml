pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

// Multi-distro background system update checker (pacman / dnf / zypper / apt / xbps / portage)
// + lightweight one-shot Kova GitHub Releases checker (~30s after startup, compares against VERSION)
QtObject {
    id: root

    // --- Distro system package updates ---
    property int updateCount: 0
    property string manager: ""
    property var previewList: []
    property bool checking: false

    readonly property bool visibleOnBar: ShellState.barShowUpdates && updateCount > 0

    // --- Kova Shell GitHub release notifications ---
    property string kovaCurrentVersion: "5.0.2"
    property string kovaLatestVersion: ""
    property string kovaReleaseName: ""
    property string kovaReleaseNotes: ""
    property string kovaReleaseUrl: "https://github.com/kalugz/Kova/releases/latest"
    property string kovaPublishedAt: ""
    property bool kovaUpdateAvailable: false
    property bool kovaChecking: false
    property bool kovaCheckedOnce: false
    property string kovaCheckStatus: "" // "" | "up-to-date" | "available" | "offline" | "no-curl" | "disabled"

    readonly property bool showKovaUpdateBadge: ShellState.checkKovaUpdates && kovaUpdateAvailable

    function normalizeVersion(raw) {
        const s = String(raw || "").trim().replace(/^[vV]/, "");
        const m = s.match(/^(\d+(?:\.\d+)*)/);
        return m ? m[1] : "";
    }

    function isVersionNewer(latestRaw, currentRaw) {
        const lStr = normalizeVersion(latestRaw);
        const cStr = normalizeVersion(currentRaw);
        if (!lStr || !cStr) return false;
        const l = lStr.split(".").map(x => parseInt(x, 10) || 0);
        const c = cStr.split(".").map(x => parseInt(x, 10) || 0);
        const len = Math.max(l.length, c.length);
        for (let i = 0; i < len; i++) {
            const lv = i < l.length ? l[i] : 0;
            const cv = i < c.length ? c[i] : 0;
            if (lv > cv) return true;
            if (lv < cv) return false;
        }
        return false;
    }

    function formatReleaseNotes(body) {
        const raw = String(body || "").replace(/\r\n/g, "\n").trim();
        if (!raw) return "";
        return raw.length > 5000 ? (raw.slice(0, 5000).trim() + "\n...") : raw;
    }

    function checkNow() {
        if (checking) return;
        checking = true;
        checkProc.running = false;
        checkProc.running = true;
    }

    function checkKovaRelease(force) {
        if (!force && !ShellState.checkKovaUpdates) {
            kovaCheckStatus = "disabled";
            kovaUpdateAvailable = false;
            return;
        }
        if (kovaChecking) return;
        kovaChecking = true;
        kovaReleaseProc.running = false;
        kovaReleaseProc.running = true;
    }

    function launchUpgrade() {
        Quickshell.execDetached([ShellState.bin("qs-updates"), "upgrade"]);
        // Refresh update count shortly after user finishes upgrading
        postUpgradeTimer.restart();
    }

    function openReleasePage() {
        const safeUrl = /^https:\/\/github\.com\/kalugz\/Kova\//i.test(String(kovaReleaseUrl || ""))
            ? kovaReleaseUrl
            : "https://github.com/kalugz/Kova/releases/latest";
        Quickshell.execDetached(["xdg-open", safeUrl]);
    }

    // Read local VERSION file (user ~/.config/quickshell/VERSION first, fallback to /usr/share/kova/VERSION)
    property FileView versionFile: FileView {
        id: versionFile
        path: Qt.resolvedUrl("../VERSION")
        blockLoading: true
        onLoadFailed: {
            if (String(versionFile.path) !== "/usr/share/kova/VERSION") {
                versionFile.path = "/usr/share/kova/VERSION";
            }
        }
        onLoaded: {
            const v = root.normalizeVersion(text());
            if (v) {
                root.kovaCurrentVersion = v;
                if (root.kovaLatestVersion) {
                    root.kovaUpdateAvailable = root.isVersionNewer(root.kovaLatestVersion, v);
                    root.kovaCheckStatus = root.kovaUpdateAvailable ? "available" : "up-to-date";
                }
            }
        }
    }

    property Connections kovaPrefConn: Connections {
        target: ShellState
        function onCheckKovaUpdatesChanged() {
            if (!ShellState.checkKovaUpdates) {
                kovaInitTimer.stop();
                root.kovaUpdateAvailable = false;
                root.kovaCheckStatus = "disabled";
            } else if (!root.kovaCheckedOnce || !root.kovaLatestVersion) {
                root.checkKovaRelease(false);
            } else {
                root.kovaUpdateAvailable = root.isVersionNewer(root.kovaLatestVersion, root.kovaCurrentVersion);
                root.kovaCheckStatus = root.kovaUpdateAvailable ? "available" : "up-to-date";
            }
        }
    }

    // Auto-retry Kova release check once when network comes online after an offline boot
    property Connections netReconnectConn: Connections {
        target: NetworkService
        function onWifiSsidChanged() {
            if (ShellState.checkKovaUpdates && root.kovaCheckStatus === "offline" && !root.kovaChecking && NetworkService.wifiSsid.length > 0) {
                root.checkKovaRelease(false);
            }
        }
        function onEthernetChanged() {
            if (ShellState.checkKovaUpdates && root.kovaCheckStatus === "offline" && !root.kovaChecking && NetworkService.ethernet) {
                root.checkKovaRelease(false);
            }
        }
    }

    // Initial distro check 15s after startup (zero impact on login speed)
    property Timer initTimer: Timer {
        interval: 15000
        repeat: false
        running: true
        onTriggered: root.checkNow()
    }

    // One-shot lightweight Kova GitHub Releases check ~30s after startup (zero periodic background polling)
    property Timer kovaInitTimer: Timer {
        id: kovaInitTimer
        interval: 30000
        repeat: false
        running: ShellState.checkKovaUpdates
        onTriggered: root.checkKovaRelease(false)
    }

    // Periodic distro check every 2 hours (deferred while locked or gaming)
    property Timer periodicTimer: Timer {
        interval: 7200000
        repeat: true
        running: true
        onTriggered: {
            if (!ShellState.lockScreenOpen && !ShellState.gameMode) root.checkNow();
        }
    }

    property Timer postUpgradeTimer: Timer {
        interval: 45000
        repeat: false
        onTriggered: root.checkNow()
    }

    property Process checkProc: Process {
        command: [ShellState.bin("qs-updates"), "check"]
        stdout: StdioCollector {
            id: updatesCollector
            waitForEnd: true
            onStreamFinished: {
                root.checking = false;
                try {
                    const d = JSON.parse(String(updatesCollector.text || "").trim());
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

    property Process kovaReleaseProc: Process {
        command: [
            "bash", "-c",
            "command -v curl >/dev/null 2>&1 || { printf '__KOVA_NO_CURL__\\n'; exit 0; }\n" +
            "curl -fsSL --connect-timeout 5 --max-time 10 " +
            "-H 'Accept: application/vnd.github+json' " +
            "-H 'User-Agent: Kova-Shell' " +
            "'https://api.github.com/repos/kalugz/Kova/releases/latest' 2>/dev/null || printf '__KOVA_OFFLINE__\\n'"
        ]
        stdout: StdioCollector {
            id: kovaCollector
            waitForEnd: true
            onStreamFinished: {
                root.kovaChecking = false;
                root.kovaCheckedOnce = true;
                const trimmed = String(kovaCollector.text || "").trim();
                if (!trimmed || trimmed === "__KOVA_OFFLINE__") {
                    root.kovaCheckStatus = "offline";
                    return;
                }
                if (trimmed === "__KOVA_NO_CURL__") {
                    root.kovaCheckStatus = "no-curl";
                    return;
                }
                try {
                    const rel = JSON.parse(trimmed);
                    const tag = root.normalizeVersion(rel.tag_name || rel.name || "");
                    if (!tag) {
                        root.kovaCheckStatus = "offline";
                        return;
                    }
                    root.kovaLatestVersion = tag;
                    root.kovaReleaseName = String(rel.name || ("Kova v" + tag)).trim();
                    root.kovaReleaseNotes = root.formatReleaseNotes(rel.body || "");
                    const rawUrl = String(rel.html_url || "").trim();
                    root.kovaReleaseUrl = /^https:\/\/github\.com\/kalugz\/Kova\//i.test(rawUrl)
                        ? rawUrl
                        : "https://github.com/kalugz/Kova/releases/latest";
                    root.kovaPublishedAt = String(rel.published_at || "").slice(0, 10);
                    root.kovaUpdateAvailable = root.isVersionNewer(tag, root.kovaCurrentVersion);
                    root.kovaCheckStatus = root.kovaUpdateAvailable ? "available" : "up-to-date";
                } catch (e) {
                    root.kovaCheckStatus = "offline";
                }
            }
        }
        onRunningChanged: {
            if (!running) root.kovaChecking = false;
        }
    }
}
