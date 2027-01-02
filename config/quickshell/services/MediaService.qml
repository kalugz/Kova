pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Services.Mpris

QtObject {
    id: root

    property int preferredIndex: 0
    property var bars: [0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0]
    property real bassEnergy: 0.0
    // 0..1 smoothed sub-bass energy driving Audio-Reactive Prism Glass (strict 0.0 when paused, silent, Solid, or Game Mode)
    readonly property real glassPulse: (ShellState.audioReactiveGlass && root.isPlaying && !ShellState.gameMode && ShellState.glassMode !== "solid")
        ? root.bassEnergy
        : 0.0
    property real currentPosition: 0
    property real smoothPosition: 0
    property real syncAnchorPos: 0
    property double syncAnchorMs: 0

    // Live synced lyrics state (powered by LRCLIB via qs-lyrics)
    property var lyricsLines: []
    property bool lyricsSynced: false
    property bool lyricsFound: false
    property bool lyricsLoading: false
    property string lastLyricsKey: ""

    readonly property var players: Mpris.players.values

    property bool userSelectedPlayer: false
    property string selectedPlayerKey: ""

    readonly property var activePlayer: {
        const list = players;
        if (!list || list.length === 0) return null;
        if (userSelectedPlayer && selectedPlayerKey.length > 0) {
            for (let k = 0; k < list.length; k++) {
                if (list[k] && (list[k].dbusName || list[k].identity) === selectedPlayerKey) {
                    return list[k];
                }
            }
        }
        // Prefer an actively playing player
        for (let i = 0; i < list.length; i++) {
            if (list[i] && list[i].playbackState === MprisPlaybackState.Playing) {
                return list[i];
            }
        }
        const idx = preferredIndex % list.length;
        return list[idx] || list[0];
    }

    onPlayersChanged: {
        if (!userSelectedPlayer || !selectedPlayerKey) return;
        const list = players || [];
        for (let i = 0; i < list.length; i++) {
            if (list[i] && (list[i].dbusName || list[i].identity) === selectedPlayerKey) return;
        }
        userSelectedPlayer = false;
        selectedPlayerKey = "";
    }

    readonly property bool hasPlayer: activePlayer !== null
    readonly property bool isPlaying: activePlayer !== null && activePlayer.playbackState === MprisPlaybackState.Playing
    readonly property string rawTitle: activePlayer ? String(activePlayer.trackTitle || "").trim() : ""
    readonly property string title: activePlayer ? (rawTitle.length > 0 ? rawTitle : I18n.t("unknownTrack")) : ""
    readonly property string artist: activePlayer ? (activePlayer.trackArtist || "") : ""
    readonly property string album: activePlayer ? (activePlayer.trackAlbum || "") : ""
    readonly property string rawArtUrl: activePlayer ? (activePlayer.trackArtUrl || "") : ""
    property string cachedArtUrl: ""
    property string fetchedArtKey: ""
    property string pendingArtUrl: ""
    readonly property string artUrl: {
        const u = normalizeArtUrl(rawArtUrl);
        if (!u) return "";
        if (u.startsWith("http://") || u.startsWith("https://")) return cachedArtUrl;
        return u;
    }

    function normalizeArtUrl(u) {
        if (!u) return "";
        let s = String(u).trim();
        if (s.startsWith("https://open.spotify.com/image/")) {
            s = "https://i.scdn.co/image/" + s.slice("https://open.spotify.com/image/".length);
        }
        return s;
    }

    function syncArt() {
        const u = normalizeArtUrl(rawArtUrl);
        if (!u) {
            pendingArtUrl = "";
            fetchedArtKey = "";
            cachedArtUrl = "";
            artFetchTimer.stop();
            return;
        }
        if (u.startsWith("http://") || u.startsWith("https://")) {
            if (u === fetchedArtKey && cachedArtUrl.length > 0) return;
            // Clear stale previous-track art immediately so offline/404 never shows the wrong cover
            if (u !== fetchedArtKey) cachedArtUrl = "";
            // Never kill an in-flight download that is already fetching this exact URL!
            if (artFetchProc.running && artFetchProc.targetUrl === u) return;
            pendingArtUrl = u;
            if (artFetchProc.running) {
                artFetchProc.running = false;
            } else {
                artFetchTimer.restart();
            }
        } else {
            pendingArtUrl = "";
            fetchedArtKey = u;
            cachedArtUrl = u;
        }
    }

    function startPendingArtFetch() {
        const u = pendingArtUrl;
        if (!u || artFetchProc.running) return;
        artFetchProc.targetUrl = u;
        artFetchProc.command = [
            "sh", "-c",
            "dir=\"${XDG_RUNTIME_DIR:-$HOME/.cache/kova}/kova-art\"; " +
            "mkdir -p \"$dir\" && chmod 700 \"$dir\"; " +
            "h=$(printf '%s' \"$1\" | sha1sum | awk '{print $1}'); " +
            "f=\"$dir/$h.jpg\"; " +
            "if [ ! -s \"$f\" ]; then " +
            "  tmp=$(mktemp \"$dir/.art-XXXXXX\") || exit 1; " +
            "  if curl -fsSL --proto '=http,https' --proto-redir '=http,https' --max-filesize 10485760 --retry 2 --retry-delay 0 --max-time 8 -A 'KovaShell/5.0' -o \"$tmp\" \"$1\" && [ -s \"$tmp\" ]; then " +
            "    mv -f \"$tmp\" \"$f\"; " +
            "  else rm -f \"$tmp\"; fi; " +
            "  ls -1t \"$dir\"/*.jpg 2>/dev/null | tail -n +61 | while IFS= read -r old; do rm -f \"$old\"; done; " +
            "fi; " +
            "[ -s \"$f\" ] && printf 'file://%s' \"$f\"",
            "_", u
        ];
        artFetchProc.running = true;
    }

    onRawArtUrlChanged: syncArt()
    onActivePlayerChanged: {
        syncArt();
        syncAnchorPos = 0;
        syncAnchorMs = 0;
        if (activePlayer) {
            const p = activePlayer.position || 0;
            currentPosition = p;
            smoothPosition = p;
            syncAnchorPos = p;
            syncAnchorMs = Date.now();
        } else {
            currentPosition = 0;
            smoothPosition = 0;
        }
    }
    Component.onCompleted: syncArt()
    readonly property string playerName: activePlayer ? (activePlayer.identity || activePlayer.dbusName || "Media") : ""
    readonly property real length: activePlayer ? (activePlayer.length || 0) : 0
    readonly property bool canGoNext: activePlayer ? (activePlayer.canGoNext ?? true) : false
    readonly property bool canGoPrevious: activePlayer ? (activePlayer.canGoPrevious ?? true) : false
    readonly property bool canSeek: activePlayer ? (activePlayer.canSeek ?? false) : false

    readonly property string trackKey: hasPlayer && rawTitle.length > 0
        ? (artist + "|" + rawTitle)
        : ""

    readonly property int currentLyricIndex: {
        if (!lyricsSynced || !lyricsLines || lyricsLines.length === 0) return -1;
        const pos = smoothPosition + 0.14;
        let idx = -1;
        for (let i = 0; i < lyricsLines.length; i++) {
            if (lyricsLines[i].time <= pos) idx = i;
            else break;
        }
        return idx;
    }

    readonly property string currentLyricLine: {
        if (!lyricsSynced || currentLyricIndex < 0 || currentLyricIndex >= lyricsLines.length) return "";
        return lyricsLines[currentLyricIndex].text || "";
    }

    // 0.0 .. 1.0 continuous karaoke progress within the currently active lyric line
    readonly property real currentLineProgress: {
        if (!lyricsSynced || currentLyricIndex < 0 || currentLyricIndex >= lyricsLines.length) return 0.0;
        const startT = lyricsLines[currentLyricIndex].time;
        let endT = (currentLyricIndex + 1 < lyricsLines.length)
            ? lyricsLines[currentLyricIndex + 1].time
            : (length > startT ? length : startT + 4.0);
        const dur = Math.max(0.75, Math.min(8.5, endT - startT));
        const elapsed = (smoothPosition + 0.14) - startT;
        return Math.max(0.0, Math.min(1.0, elapsed / (dur * 0.92)));
    }

    readonly property bool needsLyricsFetch: !ShellState.lockScreenOpen && !ShellState.gameMode
        && (ShellState.showBarLyrics || ShellState.mediaPopupOpen || ShellState.ambientOpen || (ShellState.showDesktopWidgets && ShellState.wLyrics))

    onNeedsLyricsFetchChanged: {
        if (needsLyricsFetch && hasPlayer && trackKey.length > 0 && trackKey !== lastLyricsKey) {
            lyricsLoading = true;
            lyricsDebounce.restart();
        }
    }

    onTrackKeyChanged: {
        if (trackKey.length === 0) {
            lyricsDebounce.stop();
            lyricsProc.running = false;
            lyricsLines = [];
            lyricsSynced = false;
            lyricsFound = false;
            lyricsLoading = false;
            lastLyricsKey = "";
            return;
        }
        if (trackKey !== lastLyricsKey) {
            lyricsLines = [];
            lyricsSynced = false;
            lyricsFound = false;
            syncAnchorPos = 0;
            syncAnchorMs = 0;
            smoothPosition = activePlayer ? (activePlayer.position || 0) : 0;
            if (posTimer.running) posTimer.restart();
            if (needsLyricsFetch) {
                lyricsLoading = true;
                lyricsDebounce.restart();
            } else {
                lyricsLoading = false;
            }
        }
    }

    function playPause() {
        if (!activePlayer) return;
        if (activePlayer.canTogglePlaying && typeof activePlayer.togglePlaying === "function") {
            activePlayer.togglePlaying();
        } else if (isPlaying && typeof activePlayer.pause === "function") {
            activePlayer.pause();
        } else if (!isPlaying && typeof activePlayer.play === "function") {
            activePlayer.play();
        } else {
            Quickshell.execDetached(["playerctl", "play-pause"]);
        }
    }

    function next() {
        if (activePlayer && canGoNext) activePlayer.next();
    }

    function previous() {
        if (activePlayer && canGoPrevious) activePlayer.previous();
    }

    function seekTo(seconds) {
        if (activePlayer && canSeek && seconds >= 0) {
            activePlayer.position = seconds;
            currentPosition = seconds;
            syncAnchorPos = seconds;
            syncAnchorMs = Date.now();
            smoothPosition = seconds;
        }
    }

    function cyclePlayer() {
        if (players && players.length > 1) {
            const curIdx = activePlayer ? players.indexOf(activePlayer) : preferredIndex;
            preferredIndex = ((curIdx >= 0 ? curIdx : 0) + 1) % players.length;
            const chosen = players[preferredIndex];
            selectedPlayerKey = chosen ? (chosen.dbusName || chosen.identity || "") : "";
            userSelectedPlayer = true;
        }
    }

    function formatTime(secs) {
        if (!secs || secs < 0 || !isFinite(secs)) return "0:00";
        const total = Math.floor(secs);
        const m = Math.floor(total / 60);
        const s = total % 60;
        return m + ":" + (s < 10 ? "0" + s : s);
    }

    // Sync MPRIS position every 350ms (paused on lockscreen, Game Mode, and Zen Mode)
    property Timer posTimer: Timer {
        interval: 350
        repeat: true
        running: root.hasPlayer && !ShellState.lockScreenOpen && !ShellState.gameMode && !ShellState.zenMode
            && (root.isPlaying || ShellState.mediaPopupOpen || ShellState.ambientOpen || ShellState.dashboardOpen || (ShellState.showDesktopWidgets && ShellState.wLyrics))
        triggeredOnStart: true
        onTriggered: {
            if (root.activePlayer) {
                const p = root.activePlayer.position || 0;
                root.currentPosition = p;
                const now = Date.now();
                const predicted = root.syncAnchorPos + (root.isPlaying ? (now - root.syncAnchorMs) / 1000.0 : 0);
                // Tight resync anchor on seek, pause, track change, or >200ms drift
                if (!root.isPlaying || root.syncAnchorMs === 0 || Math.abs(p - predicted) > 0.20) {
                    root.syncAnchorPos = p;
                    root.syncAnchorMs = now;
                    root.smoothPosition = p;
                } else if (!smoothTicker.running) {
                    // Keep progress bars advancing smoothly even when synced lyrics ticker is inactive
                    root.smoothPosition = p;
                }
            }
        }
    }

    // Adaptive lyrics ticker: Auto uses 60 Hz inside Ambient StandBy / Media Hub and 20 Hz on the compact bar
    // (0 Hz & 0% GPU whenever paused, silent, un-synced, or in Game Mode)
    readonly property int effectiveLyricsHz: {
        const pref = String(ShellState.lyricsRefreshRate || "auto");
        if (pref === "15") return 15;
        if (pref === "30") return 30;
        if (pref === "60") return 60;
        return (ShellState.ambientOpen || ShellState.mediaPopupOpen) ? 60 : 20;
    }

    property Timer smoothTicker: Timer {
        interval: Math.max(16, Math.round(1000 / Math.max(10, root.effectiveLyricsHz)))
        repeat: true
        running: !ShellState.gameMode && !ShellState.lockScreenOpen && !ShellState.zenMode && root.hasPlayer && root.isPlaying && root.lyricsSynced && (ShellState.showBarLyrics || ShellState.mediaPopupOpen || ShellState.ambientOpen || (ShellState.showDesktopWidgets && ShellState.wLyrics))
        onTriggered: {
            if (root.syncAnchorMs > 0) {
                const nextPos = root.syncAnchorPos + (Date.now() - root.syncAnchorMs) / 1000.0;
                root.smoothPosition = root.length > 0 ? Math.min(root.length, nextPos) : nextPos;
            }
        }
    }

    property Timer lyricsDebounce: Timer {
        interval: 300
        repeat: false
        onTriggered: {
            if (!root.hasPlayer || root.trackKey.length === 0) return;
            if (lyricsProc.running) {
                if (lyricsProc.targetKey === root.trackKey) return;
                lyricsProc.running = false;
                return;
            }
            root.lastLyricsKey = root.trackKey;
            lyricsProc.targetKey = root.trackKey;
            lyricsProc.command = [
                ShellState.bin("qs-lyrics"),
                root.artist,
                root.title,
                root.album,
                String(Math.round(root.length))
            ];
            lyricsProc.running = true;
        }
    }

    property Process lyricsProc: Process {
        id: lyricsProc
        property string targetKey: ""
        stdout: StdioCollector {
            id: lyricsCollector
            waitForEnd: true
            onStreamFinished: {
                if (lyricsProc.targetKey !== root.trackKey) return;
                root.lyricsLoading = false;
                try {
                    const obj = JSON.parse(String(lyricsCollector.text || "").trim());
                    root.lyricsFound = !!obj.found;
                    root.lyricsSynced = !!obj.synced;
                    root.lyricsLines = Array.isArray(obj.lines) ? obj.lines : [];
                } catch (e) {
                    root.lyricsFound = false;
                    root.lyricsSynced = false;
                    root.lyricsLines = [];
                }
            }
        }
        onRunningChanged: {
            if (!running) {
                if (root.hasPlayer && root.trackKey.length > 0 && root.trackKey !== lyricsProc.targetKey) {
                    lyricsDebounce.restart();
                } else {
                    root.lyricsLoading = false;
                }
            }
        }
    }

    property Timer artFetchTimer: Timer {
        interval: 60
        repeat: false
        onTriggered: root.startPendingArtFetch()
    }

    // Fetch remote album art via curl to avoid Qt 6.12.1 QHttp2Connection crashes.
    // Queued via pendingArtUrl + onRunningChanged so rapid track skips never drop art.
    property Process artFetchProc: Process {
        id: artFetchProc
        property string targetUrl: ""
        stdout: StdioCollector {
            id: artFetchCollector
            waitForEnd: true
            onStreamFinished: {
                const path = String(artFetchCollector.text || "").trim();
                if (path.startsWith("file://") && artFetchProc.targetUrl === root.pendingArtUrl) {
                    root.fetchedArtKey = artFetchProc.targetUrl;
                    root.cachedArtUrl = path;
                }
            }
        }
        onRunningChanged: {
            if (!running && root.pendingArtUrl.length > 0 && root.pendingArtUrl !== root.fetchedArtKey) {
                artFetchTimer.restart();
            }
        }
    }

    readonly property bool needsCava: root.isPlaying && !ShellState.gameMode && !ShellState.lockScreenOpen && !ShellState.zenMode
        && (ShellState.barShowCenter || ShellState.mediaPopupOpen || ShellState.ambientOpen
            || (ShellState.showDesktopWidgets && (ShellState.wVisualizer || ShellState.wMedia)))

    // Cava runs ONLY while audio is playing AND at least one visualizer UI consumer is active
    property Process cavaProc: Process {
        id: cavaProc
        running: root.needsCava
        command: ["sh", "-c", "cfg=\"${XDG_CONFIG_HOME:-$HOME/.config}/quickshell/cava.conf\"; [ -f \"$cfg\" ] || cfg=/usr/share/kova/config/quickshell/cava.conf; exec cava -p \"$cfg\""]

        stdout: SplitParser {
            onRead: line => {
                const parts = line.trim().split(";").filter(x => x.length > 0);
                if (parts.length >= 16) {
                    const nextBars = [];
                    for (let i = 0; i < 16; i++) {
                        nextBars.push(Math.min(100, Math.max(0, parseInt(parts[i], 10) || 0)));
                    }
                    root.bars = nextBars;

                    // Compute smoothed low-frequency bass energy (bands 0..3) only when Audio-Reactive Glass is active
                    if (ShellState.audioReactiveGlass && !ShellState.gameMode && ShellState.glassMode !== "solid") {
                        const rawBass = (nextBars[0] * 0.36 + nextBars[1] * 0.30 + nextBars[2] * 0.21 + nextBars[3] * 0.13) / 100.0;
                        const gated = rawBass < 0.08 ? 0.0 : Math.min(1.0, (rawBass - 0.08) / 0.78);
                        const alpha = gated > root.bassEnergy ? 0.52 : 0.22;
                        const smoothed = root.bassEnergy + (gated - root.bassEnergy) * alpha;
                        root.bassEnergy = smoothed < 0.005 ? 0.0 : smoothed;
                    } else if (root.bassEnergy !== 0.0) {
                        root.bassEnergy = 0.0;
                    }
                }
            }
        }

        onRunningChanged: {
            if (!running) {
                root.bars = [0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0];
                root.bassEnergy = 0.0;
            }
        }
    }
}
