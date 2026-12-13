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

    // Wszystkie sprzętowe wyjścia (Sinks) i wejścia (Sources) PipeWire
    readonly property var sinks: {
        const list = Pipewire.nodes ? Pipewire.nodes.values : [];
        return list.filter(n => n && n.audio && n.isSink && !n.isStream);
    }

    readonly property var sources: {
        const list = Pipewire.nodes ? Pipewire.nodes.values : [];
        return list.filter(n => n && n.audio && !n.isSink && !n.isStream);
    }

    readonly property string sinkName: nodeLabel(sink, I18n.t("outputFallback"))
    readonly property string sourceName: nodeLabel(source, I18n.t("micFallback"))

    function nodeLabel(node, fallback) {
        if (!node) return fallback;
        return node.nickname || node.description || node.name || fallback;
    }

    function setDefaultSink(node) {
        if (!node) return;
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

    // Stan OSD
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
        // Nie dubluj OSD gdy użytkownik przesuwa suwak bezpośrednio w Control Center
        if (ShellState.controlCenterOpen) return;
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

    // Aktywne śledzenie domyślnego wyjścia i wejścia PipeWire
    PwObjectTracker {
        objects: [root.sink, root.source]
    }

    // Uzbrojenie OSD dopiero po inicjalizacji (żeby nie mignęło przy starcie / reloadzie)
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
