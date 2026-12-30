pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io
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

    // Track the real underlying hardware sink even while vitrum_eq_sink is active
    property string eqTargetSinkName: ""
    property var knownSinkNames: []
    property bool hotplugInitialized: false

    readonly property PwNode activeHardwareSink: {
        const list = sinks;
        if (sink && sink.name && sink.name !== "vitrum_eq_sink") return sink;
        if (eqTargetSinkName.length > 0) {
            for (let i = 0; i < list.length; i++) {
                if (list[i] && list[i].name === eqTargetSinkName) return list[i];
            }
        }
        return list.length > 0 ? list[0] : sink;
    }

    readonly property string activeHardwareSinkName: activeHardwareSink ? (activeHardwareSink.name || "") : ""

    readonly property string hardwareSinkIcon: {
        const n = activeHardwareSinkName.toLowerCase();
        const l = nodeLabel(activeHardwareSink, "").toLowerCase();
        if (n.includes("bluez") || l.includes("bluetooth") || l.includes("jbl") || l.includes("airpods") || l.includes("buds")) return "󰂯";
        if (n.includes("usb") || l.includes("head") || l.includes("ear")) return "󰋋";
        if (n.includes("hdmi") || n.includes("displayport")) return "󰍹";
        return "󰓃";
    }

    readonly property string sinkName: {
        const hw = nodeLabel(activeHardwareSink, I18n.t("outputFallback"));
        return (ShellState.eqEnabled && sink && sink.name === "vitrum_eq_sink") ? (hw + " (EQ)") : hw;
    }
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

    function syncEqTargetDelayed() {
        eqTargetQueryTimer.restart();
    }

    function pickBestFallbackSink(list) {
        if (!list || list.length === 0) return null;
        // Prefer Bluetooth/USB/Analog over HDMI when recovering from unplug
        for (let i = 0; i < list.length; i++) {
            const n = (list[i].name || "").toLowerCase();
            if (n.includes("bluez") || n.includes("usb") || n.includes("analog")) return list[i];
        }
        return list[0];
    }

    function handleSinksTopologyChange() {
        const list = sinks || [];
        const curNames = list.map(n => n ? (n.name || "") : "").filter(s => s.length > 0);
        if (!hotplugInitialized) {
            knownSinkNames = curNames;
            hotplugInitialized = true;
            if (ShellState.eqEnabled && eqTargetSinkName.length === 0) {
                eqTargetQueryTimer.restart();
            }
            return;
        }

        const prevSet = {};
        for (let i = 0; i < knownSinkNames.length; i++) prevSet[knownSinkNames[i]] = true;
        const added = curNames.filter(name => !prevSet[name]);
        knownSinkNames = curNames;

        if (!ShellState.eqEnabled) return;

        // 1. Recovery: Active EQ target sink was unplugged/disconnected -> seamlessly retarget (ZERO silence!)
        if (eqTargetSinkName.length > 0 && curNames.indexOf(eqTargetSinkName) < 0) {
            const fb = pickBestFallbackSink(list);
            if (fb && fb.name) {
                eqTargetSinkName = fb.name;
                const gains = ShellState.applySavedEqForDevice(fb.name, false) || ShellState.eqBands;
                const script = Quickshell.env("HOME") + "/.local/bin/qs-eq";
                Quickshell.execDetached([script, "retarget", fb.name].concat(gains.map(v => v.toFixed(1))));
                Quickshell.execDetached([
                    "notify-send", "-a", "Kova Audio", "--",
                    "EQ Output Switched",
                    nodeLabel(fb, fb.name) + (ShellState.eqAutoProfile ? (" • " + ShellState.eqPreset) : "")
                ]);
            }
            return;
        }

        // 2. Smart Auto-Attach: A newly connected Bluetooth/USB device that already has a saved EQ profile!
        for (let j = 0; j < added.length; j++) {
            const newName = added[j];
            const lower = newName.toLowerCase();
            if ((lower.includes("bluez") || lower.includes("usb")) && ShellState.eqAutoProfile) {
                const prof = ShellState.getSavedEqForDevice(newName);
                if (prof) {
                    eqTargetSinkName = newName;
                    const gains = ShellState.applySavedEqForDevice(newName, false) || prof.bands;
                    const script = Quickshell.env("HOME") + "/.local/bin/qs-eq";
                    Quickshell.execDetached([script, "retarget", newName].concat(gains.map(v => v.toFixed(1))));
                    break;
                }
            }
        }
    }

    function setDefaultSink(node) {
        if (!node) return;
        const targetName = node.name || "";
        if (targetName && targetName !== "vitrum_eq_sink") {
            eqTargetSinkName = targetName;
            const loadedGains = ShellState.eqAutoProfile ? ShellState.applySavedEqForDevice(targetName, false) : null;
            if (ShellState.eqEnabled) {
                const gains = loadedGains || ShellState.eqBands;
                Quickshell.execDetached([Quickshell.env("HOME") + "/.local/bin/qs-eq", "retarget", targetName].concat(gains.map(v => v.toFixed(1))));
                return;
            }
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

    onSinksChanged: hotplugDebounce.restart()
    onSinkChanged: {
        if (sink && sink.name && sink.name !== "vitrum_eq_sink") {
            const changed = eqTargetSinkName !== sink.name;
            eqTargetSinkName = sink.name;
            if (changed && armed && ShellState.eqAutoProfile && !ShellState.eqEnabled) {
                ShellState.applySavedEqForDevice(sink.name, true);
            }
        }
    }

    Component.onCompleted: {
        if (ShellState.eqEnabled) {
            eqTargetQueryTimer.restart();
        }
    }

    Timer {
        id: hotplugDebounce
        interval: 350
        repeat: false
        onTriggered: root.handleSinksTopologyChange()
    }

    Timer {
        id: eqTargetQueryTimer
        interval: 450
        repeat: false
        onTriggered: {
            if (!eqTargetProc.running) eqTargetProc.running = true;
        }
    }

    Process {
        id: eqTargetProc
        command: [Quickshell.env("HOME") + "/.local/bin/qs-eq", "target"]
        stdout: SplitParser {
            onRead: line => {
                const name = line.trim();
                if (name.length > 0 && name !== "vitrum_eq_sink") {
                    root.eqTargetSinkName = name;
                }
            }
        }
    }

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
