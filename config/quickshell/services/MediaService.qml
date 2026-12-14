pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Services.Mpris

QtObject {
    id: root

    property int preferredIndex: 0
    property var bars: [0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0]
    property real currentPosition: 0

    readonly property var players: Mpris.players.values

    readonly property var activePlayer: {
        const list = players;
        if (!list || list.length === 0) return null;
        // Prefer an actively playing player
        for (let i = 0; i < list.length; i++) {
            if (list[i] && list[i].playbackState === MprisPlaybackState.Playing) {
                return list[i];
            }
        }
        const idx = preferredIndex % list.length;
        return list[idx] || list[0];
    }

    readonly property bool hasPlayer: activePlayer !== null
    readonly property bool isPlaying: activePlayer !== null && activePlayer.playbackState === MprisPlaybackState.Playing
    readonly property string title: activePlayer ? (activePlayer.trackTitle || I18n.t("unknownTrack")) : ""
    readonly property string artist: activePlayer ? (activePlayer.trackArtist || "") : ""
    readonly property string album: activePlayer ? (activePlayer.trackAlbum || "") : ""
    readonly property string artUrl: activePlayer ? (activePlayer.trackArtUrl || "") : ""
    readonly property string playerName: activePlayer ? (activePlayer.identity || activePlayer.dbusName || "Media") : ""
    readonly property real length: activePlayer ? (activePlayer.length || 0) : 0
    readonly property bool canGoNext: activePlayer ? (activePlayer.canGoNext ?? true) : false
    readonly property bool canGoPrevious: activePlayer ? (activePlayer.canGoPrevious ?? true) : false
    readonly property bool canSeek: activePlayer ? (activePlayer.canSeek ?? false) : false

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
        if (activePlayer && canSeek) {
            activePlayer.position = seconds;
            currentPosition = seconds;
        }
    }

    function cyclePlayer() {
        if (players && players.length > 1) {
            preferredIndex = (preferredIndex + 1) % players.length;
        }
    }

    function formatTime(secs) {
        if (!secs || secs < 0 || !isFinite(secs)) return "0:00";
        const total = Math.floor(secs);
        const m = Math.floor(total / 60);
        const s = total % 60;
        return m + ":" + (s < 10 ? "0" + s : s);
    }

    // Update playback progress every second while playing or when popup is open
    property Timer posTimer: Timer {
        interval: 1000
        repeat: true
        running: root.hasPlayer && (root.isPlaying || ShellState.mediaPopupOpen)
        triggeredOnStart: true
        onTriggered: {
            if (root.activePlayer) {
                root.currentPosition = root.activePlayer.position || 0;
            }
        }
    }

    // Cava only runs while audio is playing (0% CPU when idle)
    property Process cavaProc: Process {
        id: cavaProc
        running: root.isPlaying
        command: ["cava", "-p", Quickshell.env("HOME") + "/.config/quickshell/cava.conf"]

        stdout: SplitParser {
            onRead: line => {
                const parts = line.trim().split(";").filter(x => x.length > 0);
                if (parts.length >= 16) {
                    const nextBars = [];
                    for (let i = 0; i < 16; i++) {
                        nextBars.push(Math.min(100, Math.max(0, parseInt(parts[i], 10) || 0)));
                    }
                    root.bars = nextBars;
                }
            }
        }

        onRunningChanged: {
            if (!running) {
                root.bars = [0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0];
            }
        }
    }
}
