pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Services.Pipewire
import Quickshell.Hyprland

Singleton {
    id: root

    readonly property PwNode sink: Pipewire.defaultAudioSink
    readonly property PwNode source: Pipewire.defaultAudioSource

    readonly property bool ready: sink !== null && sink.ready && sink.audio !== null
    readonly property bool micReady: source !== null && source.ready && source.audio !== null

    readonly property real volume: ready ? (sink.audio.volume ?? 0.0) : 0.0
    readonly property bool muted: ready ? (sink.audio.muted ?? false) : false
    readonly property real micVolume: micReady ? (source.audio.volume ?? 0.0) : 0.0
    readonly property bool micMuted: micReady ? (source.audio.muted ?? false) : false

    // All hardware PipeWire outputs (sinks) and inputs (sources)
    readonly property var sinks: {
        const list = Pipewire.nodes ? Pipewire.nodes.values : [];
        return list.filter(n => n && n.audio && n.isSink && !n.isStream && n.name !== "vitrum_eq_sink");
    }

    readonly property var sources: {
        const list = Pipewire.nodes ? Pipewire.nodes.values : [];
        return list.filter(n => n && n.audio && !n.isSink && !n.isStream);
    }

    // Active per-application playback streams (Firefox, Spotify, Discord, games, etc.)
    readonly property var appStreams: {
        const list = Pipewire.nodes ? Pipewire.nodes.values : [];
        return list.filter(n => {
            if (!n || !n.audio || !n.isStream) return false;
            const props = n.properties || {};
            const mc = props["media.class"] || "";
            if (mc !== "Stream/Output/Audio") return false;
            const nn = (n.name || "").toLowerCase();
            if (nn.includes("vitrum_eq") || nn.includes("cava")) return false;
            return true;
        });
    }

    readonly property string sinkName: nodeLabel(sink, I18n.t("outputFallback"))
    readonly property string sourceName: nodeLabel(source, I18n.t("micFallback"))

    function nodeLabel(node, fallback) {
        if (!node) return fallback;
        return node.nickname || node.description || node.name || fallback;
    }

    function appLabel(node) {
        if (!node) return "App";
        const p = node.properties || {};
        return p["application.name"] || p["media.name"] || node.nickname || node.description || node.name || "App";
    }

    function appIconPath(node) {
        if (!node) return "";
        const p = node.properties || {};
        const iconName = p["application.icon-name"] || p["application.process.binary"] || "";
        return iconName ? Quickshell.iconPath(iconName, true) : "";
    }

    function appFallbackGlyph(node) {
        const lbl = appLabel(node).toLowerCase();
        if (lbl.includes("spotify")) return "󰓇";
        if (lbl.includes("firefox") || lbl.includes("chrom") || lbl.includes("brave")) return "󰈹";
        if (lbl.includes("discord") || lbl.includes("vesktop")) return "󰙯";
        if (lbl.includes("mpv") || lbl.includes("vlc")) return "󰕼";
        if (lbl.includes("steam")) return "󰓓";
        return "󰎈";
    }

    function setStreamVolume(node, val) {
        if (!node || !node.ready || !node.audio) return;
        const clamped = Math.max(0.0, Math.min(1.0, val));
        node.audio.muted = false;
        node.audio.volume = clamped;
    }

    function toggleStreamMute(node) {
        if (!node || !node.ready || !node.audio) return;
        node.audio.muted = !node.audio.muted;
    }

    function setDefaultSink(node) {
        if (!node) return;
        if (ShellState.eqEnabled && node.name && node.name !== "vitrum_eq_sink") {
            Quickshell.execDetached([Quickshell.env("HOME") + "/.local/bin/qs-eq", "retarget", node.name]);
            return;
        }
        Pipewire.preferredDefaultAudioSink = node;
        if (node.id !== undefined) {
            Quickshell.execDetached(["wpctl", "set-default", String(node.id)]);
        }
    }

    function setDefaultSource(node) {
        if (!node) return;
        Pipewire.preferredDefaultAudioSource = node;
        if (node.id !== undefined) {
            Quickshell.execDetached(["wpctl", "set-default", String(node.id)]);
        }
    }

    // OSD state
    property bool osdOpen: false
    property bool osdVisible: false
    property string osdKind: "volume" // "volume" | "mic"
    property string osdScreen: ""
    property bool armed: false

    readonly property string volumeIcon: {
        if (muted || volume <= 0.001) return "󰖁";
        if (volume < 0.34) return "󰕿";
        if (volume < 0.67) return "󰖀";
        return "󰕾";
    }

    readonly property string micIcon: micMuted ? "󰍭" : "󰍬"

    function triggerOsd(kind) {
        if (!armed) return;
        // Avoid duplicate OSD while dragging sliders directly in Control Center or Audio Popup
        if (ShellState.controlCenterOpen || ShellState.audioPopupOpen) return;
        osdKind = kind;
        osdScreen = Hyprland.focusedMonitor ? Hyprland.focusedMonitor.name : "";
        osdCloseTimer.stop();
        osdVisible = true;
        osdOpen = true;
        osdHideTimer.restart();
    }

    function setVolume(val) {
        const clamped = Math.max(0.0, Math.min(1.0, val));
        if (ready) {
            sink.audio.muted = false;
            sink.audio.volume = clamped;
        }
    }

    function stepVolume(delta) {
        setVolume(volume + delta);
    }

    function toggleMute() {
        if (ready) {
            sink.audio.muted = !sink.audio.muted;
        }
    }

    function setMicVolume(val) {
        const clamped = Math.max(0.0, Math.min(1.0, val));
        if (micReady) {
            source.audio.muted = false;
            source.audio.volume = clamped;
        }
    }

    function toggleMicMute() {
        if (micReady) {
            source.audio.muted = !source.audio.muted;
        }
    }

    onVolumeChanged: triggerOsd("volume")
    onMutedChanged: triggerOsd("volume")
    onMicVolumeChanged: triggerOsd("mic")
    onMicMutedChanged: triggerOsd("mic")

    // Actively track default PipeWire sink, source, and per-app audio streams
    PwObjectTracker {
        objects: [root.sink, root.source]
    }

    PwObjectTracker {
        objects: root.appStreams
    }

    // Arm OSD only after startup initialization to prevent a flash on reload
    Timer {
        interval: 800
        running: true
        repeat: false
        onTriggered: root.armed = true
    }

    Timer {
        id: osdHideTimer
        interval: 1500
        repeat: false
        onTriggered: {
            root.osdOpen = false;
            osdCloseTimer.restart();
        }
    }

    Timer {
        id: osdCloseTimer
        interval: 240
        repeat: false
        onTriggered: {
            if (!root.osdOpen) root.osdVisible = false;
        }
    }
}
