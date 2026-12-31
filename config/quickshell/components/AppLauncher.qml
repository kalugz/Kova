import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import Quickshell.Hyprland
import "../services"

PanelWindow {
    id: launcher

    // Kova Command Palette v3 — Pure M3 Expressive Fuzzy Launcher
    // MRU App Ranking | = calc/units/HEX | > shell | / windows | ; clipboard | : emoji | ! kill proc | ? web | ~ files | @ actions
    WlrLayershell.namespace: "quickshell-glass-launcher"
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.keyboardFocus: WlrKeyboardFocus.Exclusive
    exclusionMode: ExclusionMode.Ignore

    readonly property string pos: ShellState.launcherPosition || "center"
    readonly property string lStyle: ShellState.launcherStyle || "full"
    readonly property bool isMinimal: lStyle === "minimal"
    readonly property bool isCompact: lStyle === "compact"
    readonly property bool isCenter: pos === "center"
    readonly property bool isBottom: pos === "bottom"
    readonly property bool isLeft:   pos === "left"
    readonly property bool isRight:  pos === "right"
    readonly property bool isSide:   isLeft || isRight

    anchors {
        left: isLeft
        right: isRight
        top: isSide
        bottom: isSide || isBottom
    }

    implicitWidth: isSide
        ? (isMinimal ? 392 : 452)
        : (isBottom ? (isMinimal ? 560 : 696) : (isMinimal ? 520 : (isCompact ? 564 : 644)))
    implicitHeight: isSide
        ? (screen ? screen.height : 1080)
        : (isBottom ? (isMinimal ? 396 : 512) : (isMinimal ? 392 : (isCompact ? 452 : 522)))
    color: "transparent"

    property string query: ""
    property string activeCategory: "all"
    property int selectedIndex: 0
    property var fileResults: []
    property bool searchingFiles: false
    property var procResults: []
    property bool loadingProcs: false
    property var appFreqMap: ({})
    property bool entered: false

    // Lightweight MRU app usage store (~/.config/quickshell/app_freq.json)
    FileView {
        id: freqFile
        path: Qt.resolvedUrl("../app_freq.json")
        blockLoading: true
        onLoaded: launcher.loadFreqMap()
    }

    function loadFreqMap() {
        try {
            const raw = String(freqFile.text() || "").trim();
            if (raw.length > 0) {
                const parsed = JSON.parse(raw);
                if (parsed && typeof parsed === "object") {
                    appFreqMap = parsed;
                }
            }
        } catch (e) {}
    }

    function recordAppLaunch(app) {
        if (!app) return;
        const key = String(app.id || app.name || "").toLowerCase();
        if (!key) return;
        const next = Object.assign({}, appFreqMap);
        const prev = next[key] || { c: 0, t: 0 };
        next[key] = { c: (Number(prev.c) || 0) + 1, t: Date.now() };
        // Keep compact (max 100 entries)
        const keys = Object.keys(next);
        if (keys.length > 100) {
            keys.sort((a, b) => (Number(next[b].t) || 0) - (Number(next[a].t) || 0));
            const trimmed = {};
            for (let i = 0; i < 80; i++) trimmed[keys[i]] = next[keys[i]];
            appFreqMap = trimmed;
        } else {
            appFreqMap = next;
        }
        try { freqFile.setText(JSON.stringify(appFreqMap)); } catch (e) {}
    }

    function freqScoreFor(app) {
        if (!app || !appFreqMap) return 0;
        const key = String(app.id || app.name || "").toLowerCase();
        const rec = appFreqMap[key];
        if (!rec) return 0;
        const cnt = Number(rec.c) || 0;
        const ageDays = Math.max(0, (Date.now() - (Number(rec.t) || 0)) / 86400000.0);
        const recency = ageDays < 1 ? 6 : (ageDays < 7 ? 3 : 1);
        return Math.min(24, cnt * 3 + recency);
    }

    function isRecentApp(app) {
        if (!app || !appFreqMap) return false;
        const key = String(app.id || app.name || "").toLowerCase();
        return !!(appFreqMap[key] && Number(appFreqMap[key].c) > 0);
    }

    Component.onCompleted: {
        loadFreqMap();
        Qt.callLater(() => { entered = true; });
    }

    readonly property bool isCalcMode:   query.trim().startsWith("=")
    readonly property bool isCmdMode:    query.trim().startsWith(">")
    readonly property bool isWinMode:    query.trim().startsWith("/")
    readonly property bool isClipMode:   query.trim().startsWith(";")
    readonly property bool isEmojiMode:  query.trim().startsWith(":")
    readonly property bool isProcMode:   query.trim().startsWith("!")
    readonly property bool isWebMode:    query.trim().startsWith("?")
    readonly property bool isFileMode:   query.trim().startsWith("~")
    readonly property bool isActionMode: query.trim().startsWith("@")
    readonly property bool isSpecialList: isWebMode || isFileMode || isActionMode || isWinMode || isClipMode || isEmojiMode || isProcMode

    readonly property string calcResult: {
        if (!isCalcMode) return "";
        const expr = query.trim().slice(1).trim();
        if (expr.length === 0) return "";

        // 1. Live HEX color inspector (= #aac7ff -> rgb + hsl)
        const hexM = expr.match(/^#?([0-9a-fA-F]{6})$/);
        if (hexM && expr.startsWith("#")) {
            const h = hexM[1];
            const r = parseInt(h.slice(0, 2), 16);
            const g = parseInt(h.slice(2, 4), 16);
            const b = parseInt(h.slice(4, 6), 16);
            const hsl = Theme.rgbToHsl(r / 255.0, g / 255.0, b / 255.0);
            return "rgb(" + r + ", " + g + ", " + b + ")  ·  hsl("
                + Math.round(hsl[0] * 360) + "°, "
                + Math.round(hsl[1] * 100) + "%, "
                + Math.round(hsl[2] * 100) + "%)";
        }

        // 2. Unit converter (= 100 km to mi, = 72 f to c, = 25 cm in, = 2 gb to mb)
        const uM = expr.match(/^(-?\d+(?:[.,]\d+)?)\s*([a-zA-Z]+)\s+(?:to|in|->)\s+([a-zA-Z]+)$/i);
        if (uM) {
            const v = parseFloat(uM[1].replace(",", "."));
            const f = uM[2].toLowerCase();
            const t = uM[3].toLowerCase();
            const fmt = (n, unit) => (Math.round(n * 1000) / 1000) + " " + unit;
            if (f === "c" && t === "f") return fmt(v * 9 / 5 + 32, "°F");
            if (f === "f" && t === "c") return fmt((v - 32) * 5 / 9, "°C");
            if (f === "c" && t === "k") return fmt(v + 273.15, "K");
            if (f === "k" && t === "c") return fmt(v - 273.15, "°C");
            const lenMap = { mm: 0.001, cm: 0.01, m: 1.0, km: 1000.0, in: 0.0254, ft: 0.3048, yd: 0.9144, mi: 1609.344 };
            if (lenMap[f] && lenMap[t]) return fmt(v * lenMap[f] / lenMap[t], t);
            const wtMap = { mg: 0.001, g: 1.0, kg: 1000.0, oz: 28.349523, lb: 453.59237, lbs: 453.59237 };
            if (wtMap[f] && wtMap[t]) return fmt(v * wtMap[f] / wtMap[t], t);
            const datMap = { kb: 0.001, mb: 1.0, gb: 1000.0, tb: 1000000.0, kib: 0.001024, mib: 1.048576, gib: 1073.741824 };
            if (datMap[f] && datMap[t]) return fmt(v * datMap[f] / datMap[t], t.toUpperCase());
        }

        // 3. Standard math expression
        if (!/^[0-9+\-*/().,%\s^]+$/.test(expr)) return "";
        try {
            const safeExpr = expr.replace(/,/g, ".").replace(/\^/g, "**");
            const val = Function('"use strict"; return (' + safeExpr + ')')();
            if (typeof val === "number" && isFinite(val)) {
                return Number.isInteger(val) ? String(val) : String(Math.round(val * 100000) / 100000);
            }
        } catch (e) {}
        return "";
    }

    // Distro-aware Web Search (? prefix) with Gentoo Wiki + Arch Wiki
    readonly property var webItems: {
        if (!isWebMode) return [];
        const q = query.trim().slice(1).trim();
        const enc = encodeURIComponent(q);
        const isGentoo = String(ShellState.distroName || "").toLowerCase().includes("gentoo");
        const gentooEntry = { id: "gentoo", icon: "", title: q.length > 0 ? ("Gentoo Wiki: " + q) : "Gentoo Wiki", desc: "https://wiki.gentoo.org", url: "https://wiki.gentoo.org/index.php?search=" + enc };
        const archEntry   = { id: "arch",   icon: "󰣇", title: q.length > 0 ? ("Arch Wiki: " + q) : "Arch Wiki",     desc: "https://wiki.archlinux.org", url: "https://wiki.archlinux.org/index.php?search=" + enc };
        const base = [
            { id: "google", icon: "󰊭", title: q.length > 0 ? ("Google: " + q) : "Google Search",       desc: "https://www.google.com",    url: "https://www.google.com/search?q=" + enc },
            { id: "yt",     icon: "󰗃", title: q.length > 0 ? ("YouTube: " + q) : "YouTube Search",     desc: "https://www.youtube.com",   url: "https://www.youtube.com/results?search_query=" + enc },
            { id: "github", icon: "󰊢", title: q.length > 0 ? ("GitHub: " + q) : "GitHub Search",       desc: "https://github.com",        url: "https://github.com/search?q=" + enc }
        ];
        if (isGentoo) {
            base.splice(2, 0, gentooEntry, archEntry);
        } else {
            base.splice(2, 0, archEntry, gentooEntry);
        }
        base.push({ id: "ddg", icon: "󰇥", title: q.length > 0 ? ("DuckDuckGo: " + q) : "DuckDuckGo", desc: "https://duckduckgo.com", url: "https://duckduckgo.com/?q=" + enc });
        return base;
    }

    // Open Hyprland Windows (/ prefix)
    readonly property var filteredWindows: {
        if (!isWinMode || !Hyprland.toplevels) return [];
        const q = query.trim().slice(1).trim().toLowerCase();
        const raw = Hyprland.toplevels.values;
        const out = [];
        for (let i = 0; i < raw.length; i++) {
            const t = raw[i];
            if (!t) continue;
            const ipc = t.lastIpcObject || {};
            if (ipc.hidden) continue;
            const cls = String(ipc.class || (t.wayland ? t.wayland.appId : "") || "");
            const title = String(t.title || ipc.title || cls || "Window");
            const wsId = t.workspace ? t.workspace.id : (ipc.workspace ? ipc.workspace.id : 0);
            const mon = t.monitor ? t.monitor.name : "";
            const addr = ipc.address || t.address || "";
            const hay = (title + " " + cls + " ws " + wsId + " " + mon).toLowerCase();
            if (q.length === 0 || hay.includes(q)) {
                out.push({
                    id: addr || ("win-" + i),
                    icon: "󰖲",
                    title: title,
                    desc: (wsId < 0 ? "Special" : ("WS " + wsId)) + (cls ? ("  ·  " + cls) : "") + (mon ? ("  ·  " + mon) : ""),
                    addr: addr,
                    wsId: wsId,
                    wayland: t.wayland || null
                });
            }
        }
        return out;
    }

    // Clipboard History (; prefix)
    readonly property var filteredClips: {
        if (!isClipMode) return [];
        const q = query.trim().slice(1).trim().toLowerCase();
        const items = ShellState.clipboardItems || [];
        const out = [];
        for (let i = 0; i < items.length; i++) {
            const it = items[i];
            if (!it) continue;
            const prev = String(it.preview || "");
            if (q.length === 0 || prev.toLowerCase().includes(q) || (it.isImage && ("image".includes(q) || "png".includes(q)))) {
                out.push({
                    id: String(it.id),
                    icon: it.isImage ? "󰋩" : "󰅍",
                    title: it.isImage ? ("Image  ·  " + prev) : prev.replace(/\s+/g, " ").slice(0, 90),
                    desc: "Clipboard #" + it.id + "  ·  Enter to copy",
                    clipId: String(it.id)
                });
            }
            if (out.length >= 35) break;
        }
        return out;
    }

    // Curated Instant Emoji Catalog (: prefix)
    readonly property var emojiCatalog: [
        { s: "🔥", k: "fire lit hot flame" },
        { s: "✨", k: "sparkles magic shiny" },
        { s: "☕", k: "coffee kova cup cafe" },
        { s: "🚀", k: "rocket launch ship fast" },
        { s: "⚡", k: "lightning bolt fast zap" },
        { s: "❤️", k: "heart love red" },
        { s: "💜", k: "purple heart love" },
        { s: "👍", k: "thumbs up ok yes" },
        { s: "👎", k: "thumbs down no" },
        { s: "👋", k: "wave hi hello bye" },
        { s: "🙏", k: "please thanks pray" },
        { s: "🤝", k: "handshake deal agree" },
        { s: "🎉", k: "party tada celebrate" },
        { s: "🥳", k: "party face celebrate" },
        { s: "😀", k: "grin smile happy" },
        { s: "😂", k: "joy laugh lol xd" },
        { s: "😍", k: "love heart eyes" },
        { s: "😎", k: "cool sunglasses" },
        { s: "🤩", k: "star struck wow" },
        { s: "🤔", k: "think hmm" },
        { s: "😏", k: "smirk sly" },
        { s: "🤯", k: "mind blown explode" },
        { s: "😭", k: "cry sob sad" },
        { s: "😡", k: "angry mad rage" },
        { s: "💀", k: "skull dead rip" },
        { s: "👻", k: "ghost boo" },
        { s: "🤖", k: "robot bot ai" },
        { s: "👀", k: "eyes look watch" },
        { s: "🧠", k: "brain smart think" },
        { s: "💪", k: "muscle strong flex" },
        { s: "🫡", k: "salute respect" },
        { s: "✅", k: "check yes done ok" },
        { s: "❌", k: "cross x no error" },
        { s: "⚠️", k: "warning alert caution" },
        { s: "💡", k: "bulb idea tip light" },
        { s: "📌", k: "pin tack" },
        { s: "🔒", k: "lock security private" },
        { s: "🔑", k: "key password secret" },
        { s: "🐧", k: "penguin linux tux gentoo" },
        { s: "💻", k: "laptop computer code dev" },
        { s: "🖥️", k: "desktop monitor screen" },
        { s: "⌨️", k: "keyboard type" },
        { s: "🎮", k: "gaming controller game" },
        { s: "🎧", k: "headphones music audio" },
        { s: "🎵", k: "music note song" },
        { s: "⚙️", k: "gear settings config" },
        { s: "🛠️", k: "tools wrench fix build" },
        { s: "🐛", k: "bug debug fix" },
        { s: "📦", k: "package box release ship" },
        { s: "🌙", k: "moon night dark" },
        { s: "☀️", k: "sun light day weather" },
        { s: "🌧️", k: "rain cloud weather" },
        { s: "❄️", k: "snow cold winter ice" },
        { s: "🌊", k: "wave ocean water" },
        { s: "🌸", k: "sakura blossom flower" },
        { s: "🐱", k: "cat kitty" },
        { s: "🦊", k: "fox firefox" },
        { s: "💎", k: "gem diamond prism" },
        { s: "👑", k: "crown king queen" },
        { s: "🎯", k: "target bullseye goal" }
    ]

    readonly property var filteredEmojis: {
        if (!isEmojiMode) return [];
        const q = query.trim().slice(1).trim().toLowerCase();
        const out = [];
        for (let i = 0; i < emojiCatalog.length; i++) {
            const e = emojiCatalog[i];
            if (q.length === 0 || e.k.includes(q) || e.s.includes(q)) {
                out.push({
                    id: "em-" + i,
                    icon: e.s,
                    isEmojiIcon: true,
                    title: e.s + "   " + e.k.split(" ")[0],
                    desc: e.k + "  ·  Enter to copy",
                    sym: e.s
                });
            }
        }
        return out;
    }

    // Running Processes (! prefix)
    readonly property var filteredProcs: {
        if (!isProcMode) return [];
        const q = query.trim().slice(1).trim().toLowerCase();
        const list = procResults || [];
        if (q.length === 0) return list;
        return list.filter(p => p.comm.toLowerCase().includes(q) || String(p.pid).includes(q));
    }

    readonly property var allActions: [
        { id: "weather",   icon: "󰖕", title: "Open Solar Arc Weather",            desc: "5-day forecast, solar arc & 3h wave",  k: "weather forecast solar arc pogoda" },
        { id: "widgets",   icon: "󰕮", title: "Edit Desktop Widgets (SUPER+ALT+W)",desc: "Visual full-screen widget layout mode",k: "widgets edit desktop layout" },
        { id: "shader-off",icon: "󰈉", title: "GPU Shader: Off (0% GPU)",          desc: "Disable Hyprland screen shader",       k: "shader filter off reset gpu clear" },
        { id: "shader-vib",icon: "󰏘", title: "GPU Shader: Digital Vibrance",      desc: "Boost gaming color vibrance (1.25x)",  k: "shader vibrance gaming saturation gpu" },
        { id: "shader-gry",icon: "󰆗", title: "GPU Shader: Grayscale Focus",       desc: "Monochrome desktop for deep focus",    k: "shader grayscale monochrome focus bw" },
        { id: "shader-pap",icon: "󰖔", title: "GPU Shader: Warm Paper",            desc: "Warm reading screen shader",           k: "shader warm paper reading night" },
        { id: "shader-crt",icon: "󰟴", title: "GPU Shader: Retro CRT",             desc: "Retro scanlines & phosphor vignette",  k: "shader crt retro scanlines" },
        { id: "glass",     icon: "󰂵", title: "Toggle Frosted Blur / Solid Matte", desc: "Switch native Kawase blur vs matte",   k: "frosted solid blur surface matte" },
        { id: "theme",     icon: "󰖔", title: "Toggle Dark / Light Mode",          desc: "Switch Matugen palette mode",          k: "dark light mode theme matugen" },
        { id: "night",     icon: "󰈈", title: "Toggle Night Light",                desc: "Toggle hyprsunset warm filter",        k: "night light sunset warm" },
        { id: "game",      icon: "󰊗", title: "Toggle Game Mode",                  desc: "Pause blur, shadows & animations",     k: "game fps performance" },
        { id: "gamebar",   icon: "󰊴", title: "Open Kova Game Bar (SUPER+SHIFT+G)",desc: "Live CPU/GPU/VRAM/Ping HUD, Vibrance & EQ", k: "gamebar game bar hud overlay fps gpu ping vibrance gaming" },
        { id: "eq",        icon: "󰺢", title: "Toggle 10-Band Equalizer",          desc: "Enable/disable PipeWire EQ",           k: "eq equalizer audio sound" },
        { id: "eq-bass",   icon: "󰺢", title: "EQ Preset: Bass Boost",             desc: "Apply Bass Boost PipeWire EQ",         k: "eq bass boost audio" },
        { id: "eq-gaming", icon: "󰺢", title: "EQ Preset: Gaming (Footsteps)",     desc: "Apply Gaming PipeWire EQ",             k: "eq gaming footsteps audio" },
        { id: "eq-flat",   icon: "󰺢", title: "EQ Preset: Flat (Reset)",           desc: "Reset Equalizer bands to 0 dB",        k: "eq flat reset" },
        { id: "dnd",       icon: "󰂛", title: "Toggle Do Not Disturb",             desc: "Mute incoming notification toasts",    k: "dnd notifications mute" },
        { id: "wall",      icon: "󰸉", title: "Open Wallpaper & Live Picker",      desc: "3D carousel, Wallhaven & Live/Steam",  k: "wallpaper wallhaven live workshop" },
        { id: "settings",  icon: "󰒓", title: "Open Kova Studio",                  desc: "Configure surface, colors, slots, hw", k: "settings config studio kova preferences" },
        { id: "overview",  icon: "󰖲", title: "Open Workspace Overview",           desc: "Mission Control window switcher",      k: "overview windows mission control" },
        { id: "focus",     icon: "󱎫", title: "Open Focus / Pomodoro & Todo",      desc: "Start timer or manage tasks",          k: "focus pomodoro timer todo" },
        { id: "capture",   icon: "󰄀", title: "Open Capture & Color Studio",       desc: "Screenshot, record, OCR, QR & Pin",    k: "capture screenshot record ocr qr pin" },
        { id: "notes",     icon: "󰠮", title: "Open Multi-Tab Markdown Notes",     desc: "Checklists, Markdown preview & tabs",  k: "notes scratchpad memo text markdown checklist todo" },
        { id: "scr-term",  icon: "󰆍", title: "Scratchpad: Drop-Down Terminal",    desc: "Toggle floating Quake Kitty (SUPER+~)",k: "scratchpad quake dropdown terminal kitty" },
        { id: "scr-mon",   icon: "󰻠", title: "Scratchpad: Drop-Down btop Monitor",desc: "Toggle floating btop (SUPER+SHIFT+B)", k: "scratchpad quake dropdown btop monitor cpu" },
        { id: "scr-music", icon: "󰓇", title: "Scratchpad: Drop-Down Music",       desc: "Toggle floating music (SUPER+SHIFT+M)",k: "scratchpad quake dropdown spotify music" },
        { id: "prism",     icon: "󰖨", title: "Open Kova Radial Wheel",            desc: "Segmented radial pie menu at cursor",  k: "wheel radial pie menu cursor kova" },
        { id: "loupe",     icon: "󰍉", title: "Open Kova Loupe",                   desc: "2x–12x lens, HEX/OKLCH & px ruler",    k: "loupe magnifier zoom color picker ruler pixel" },
        { id: "welcome",   icon: "󱁿", title: "Launch Kova Welcome Wizard",        desc: "Interactive setup tour",               k: "welcome wizard onboarding tour setup" },
        { id: "sysupd",    icon: "󰏔", title: "Upgrade System Packages",           desc: "Run distro package upgrade in Kitty",  k: "upgrade pacman emerge dnf zypper packages" },
        { id: "about",     icon: "󰣇", title: "About This System",                 desc: "Show distro & hardware specs",         k: "about system specs info" },
        { id: "reload",    icon: "󰑐", title: "Reload Hyprland Config",            desc: "Run hyprctl reload",                   k: "reload hyprland refresh" },
        { id: "sync",      icon: "󰓦", title: "Sync Configs to Repo",              desc: "Run sync-from-system.sh",              k: "sync dotfiles git kova" },
        { id: "update",    icon: "󰚰", title: "Update Kova Shell",                 desc: "Pull latest Kova safely from GitHub",  k: "update upgrade git pull kova" },
        { id: "restart",   icon: "󰜉", title: "Restart Quickshell (Free RAM)",     desc: "Clean restart with low-RAM tuning",    k: "restart ram memory reload shell" },
        { id: "doctor",    icon: "󰓙", title: "Copy Diagnostics Report (Doctor)",  desc: "Copy system diagnostics to clipboard", k: "doctor diagnostics debug report copy" },
        { id: "lock",      icon: "󰌾", title: "Lock Screen",                       desc: "Launch lockscreen",                    k: "lock hyprlock session" },
        { id: "awake",     icon: "󰅶", title: "Toggle Awake / Caffeine Mode",      desc: "Pause or resume hypridle screen sleep",k: "awake caffeine hypridle sleep keep" },
        { id: "zen",       icon: "󰈉", title: "Toggle Zen Mode (Hide All Chrome)", desc: "Hide panel, dock & desktop widgets",   k: "zen mode focus clean hide bar dock" },
        { id: "dashboard", icon: "󰕮", title: "Open Kova Bento Dashboard",         desc: "Home hub: weather, media, todo, stats",k: "dashboard home bento hub overview" },
        { id: "ambient",   icon: "󰲸", title: "Open Kova Ambient StandBy Mode",    desc: "Fullscreen clock, lyrics & vinyl mode",k: "ambient standby music lyrics vinyl clock desk" },
        { id: "bar-island",icon: "󰘖", title: "Bar Style: Island (Notch)",         desc: "Compact centered sculpted notch bar",  k: "bar island notch compact top" },
        { id: "bar-crown", icon: "󰆤", title: "Bar Style: Sculpted Crown",         desc: "Full-width sculpted edge bar",         k: "bar crown sculpted" },
        { id: "bar-pills", icon: "󱂬", title: "Bar Style: Pills",                  desc: "Floating segmented pill clusters",     k: "bar pills floating" },
        { id: "bar-float", icon: "󰘔", title: "Bar Style: Floating Bar",           desc: "Unified floating rounded bar",         k: "bar floating" },
        { id: "bar-att",   icon: "󰜷", title: "Bar Style: Attached Edge",          desc: "Edge-to-edge flush bar",               k: "bar attached" },
        { id: "anim-bouncy",  icon: "󰔡", title: "Motion: Bouncy M3 Expressive",   desc: "Lively spring overshoot physics",      k: "motion anim bouncy spring" },
        { id: "anim-snappy",  icon: "󱐋", title: "Motion: Snappy (Default)",       desc: "Crisp fast Material 3 curves",         k: "motion anim snappy fast" },
        { id: "anim-smooth",  icon: "󰓅", title: "Motion: Smooth Fluid",           desc: "Relaxed fluid springs",                k: "motion anim smooth fluid" },
        { id: "anim-minimal", icon: "󰘖", title: "Motion: Minimal Fade",           desc: "Subtle fade-only transitions",         k: "motion anim minimal fade" },
        { id: "anim-instant", icon: "󰅙", title: "Motion: Instant (0ms)",          desc: "Disable all animations",               k: "motion anim instant off zero" },
        { id: "disks",           icon: "󰋊", title: "Kova Disks & Storage Studio",    desc: "Inspect NVMe/SSD/USB drives, temps, mount & eject", k: "disks dyski storage drives usb nvme ssd hdd mount unmount eject" },
        { id: "launcher-full",   icon: "󰕮", title: "Launcher Style: Full Palette",   desc: "Show mode chips, descriptions & footer",            k: "launcher style full palette" },
        { id: "launcher-compact",icon: "󰘖", title: "Launcher Style: Compact",        desc: "Tighter single-line list with mode chips",          k: "launcher style compact" },
        { id: "launcher-minimal",icon: "󰍉", title: "Launcher Style: Minimal Zen",    desc: "Clean Spotlight search bar & minimal list",         k: "launcher style minimal zen spotlight clean" }
    ]

    readonly property var dynamicActions: {
        const profs = (ShellState.profilesList || []).map(p => ({
            id: "profile:" + p.id,
            icon: "󰆓",
            title: "Profile: " + (p.name || "Saved Look"),
            desc: "Apply saved look (" + (p.mode || "dark") + " · " + (p.barStyle || "pills") + " · " + (p.glassMode || "frosted") + ")",
            k: "profile look preset " + String(p.name || "").toLowerCase()
        }));
        return profs.concat(allActions);
    }

    readonly property var filteredActions: {
        if (!isActionMode) return [];
        const q = query.trim().slice(1).trim().toLowerCase();
        if (q.length === 0) return dynamicActions;
        return dynamicActions.filter(a => a.title.toLowerCase().includes(q) || a.k.includes(q) || a.id.includes(q));
    }

    // Smart Freedesktop Category classifier for App Launcher filter pills
    function classifyApp(app) {
        if (!app) return "utilities";
        const rawCats = Array.isArray(app.categories) ? app.categories.map(c => String(c).toLowerCase()) : [];
        const hay = ((app.id || "") + " " + (app.name || "") + " " + (app.genericName || "") + " " + rawCats.join(" ")).toLowerCase();

        function hasCat(list) {
            for (let i = 0; i < list.length; i++) {
                if (rawCats.indexOf(list[i]) >= 0) return true;
            }
            return false;
        }

        if (hasCat(["game", "amusement", "actiongame", "adventuregame", "arcadegame", "emulator"])
            || /\b(steam|lutris|heroic|minecraft|prism|retroarch|gamescope|bottles)\b/.test(hay)) return "games";
        if (hasCat(["development", "ide", "debugger", "revisioncontrol", "building", "webdevelopment", "terminalemulator"])
            || /\b(vscode|vscodium|code|zed|kitty|ghostty|alacritty|foot|wezterm|neovim|nvim|vim|git|docker|jetbrains|android studio)\b/.test(hay)) return "dev";
        if (hasCat(["network", "webbrowser", "email", "chat", "instantmessaging", "p2p", "ircclient", "filetransfer"])
            || /\b(firefox|chromium|chrome|brave|zen|vivaldi|discord|vesktop|vencord|equibop|telegram|signal|slack|thunderbird|qbittorrent)\b/.test(hay)) return "internet";
        if (hasCat(["audiovideo", "audio", "video", "music", "player", "recorder", "mixer", "tv"])
            || /\b(spotify|vlc|mpv|obs|audacity|kdenlive|easyeffects|pavucontrol|celluloid|rhythmbox|elisa|cider)\b/.test(hay)) return "media";
        if (hasCat(["graphics", "photography", "2dgraphics", "3dgraphics", "rastergraphics", "vectorgraphics", "scanning"])
            || /\b(gimp|inkscape|blender|krita|darktable|rawtherapee|aseprite|loupe|imv|sxiv|feh)\b/.test(hay)) return "graphics";
        if (hasCat(["office", "wordprocessor", "spreadsheet", "presentation", "publishing", "education", "science"])
            || /\b(libreoffice|obsidian|onlyoffice|zathura|okular|evince|anki|notion|calibre)\b/.test(hay)) return "office";
        if (hasCat(["system", "settings", "hardwaresettings", "monitor", "packagemanager", "security", "desktopsettings"])
            || /\b(btop|htop|gparted|disks|kova|nwg|kvantum|qt6ct|qt5ct|lxappearance|blueman|nm-connection|timeshift|firewall)\b/.test(hay)) return "system";
        return "utilities";
    }

    readonly property var allVisibleApps: {
        return [...DesktopEntries.applications.values].filter(a => a && !a.noDisplay && a.name);
    }

    // Top 6 Most-Used apps from persistent app_freq.json (shown in quick launch strip!)
    readonly property var mostUsedApps: {
        const list = [];
        const all = allVisibleApps;
        for (let i = 0; i < all.length; i++) {
            const sc = freqScoreFor(all[i]);
            if (sc > 0) list.push({ app: all[i], score: sc });
        }
        list.sort((a, b) => (b.score !== a.score) ? (b.score - a.score) : a.app.name.localeCompare(b.app.name));
        return list.slice(0, 6).map(x => x.app);
    }

    // Dynamic Category Filter Pills (only displays categories that have >= 1 installed app!)
    readonly property var availableCategories: {
        const defs = [
            { id: "internet",  icon: "󰖟", label: I18n.t("launcherCatInternet") },
            { id: "media",     icon: "󰝚", label: I18n.t("launcherCatMedia") },
            { id: "games",     icon: "󰊴", label: I18n.t("launcherCatGames") },
            { id: "dev",       icon: "󰆍", label: I18n.t("launcherCatDev") },
            { id: "graphics",  icon: "󰏘", label: I18n.t("launcherCatGraphics") },
            { id: "office",    icon: "󰈙", label: I18n.t("launcherCatOffice") },
            { id: "system",    icon: "󰒓", label: I18n.t("launcherCatSystem") },
            { id: "utilities", icon: "󰖲", label: I18n.t("launcherCatUtilities") }
        ];
        const counts = {};
        const all = allVisibleApps;
        for (let i = 0; i < all.length; i++) {
            const c = classifyApp(all[i]);
            counts[c] = (counts[c] || 0) + 1;
        }
        const out = [{ id: "all", icon: "󰀻", label: I18n.t("launcherCatAll"), count: all.length }];
        for (let j = 0; j < defs.length; j++) {
            const cnt = counts[defs[j].id] || 0;
            if (cnt > 0) out.push({ id: defs[j].id, icon: defs[j].icon, label: defs[j].label, count: cnt });
        }
        return out;
    }

    function cycleCategory(delta) {
        const cats = availableCategories;
        if (cats.length <= 1) return;
        let idx = 0;
        for (let i = 0; i < cats.length; i++) {
            if (cats[i].id === activeCategory) { idx = i; break; }
        }
        const nxt = (idx + delta + cats.length) % cats.length;
        activeCategory = cats[nxt].id;
        selectedIndex = 0;
    }

    // MRU-ranked & Category-filtered Applications List
    readonly property var filteredApps: {
        if (isCalcMode || isCmdMode || isSpecialList) return [];
        const q = query.trim().toLowerCase();
        const all = allVisibleApps;
        if (q.length === 0) {
            const subset = (activeCategory === "all")
                ? all.slice()
                : all.filter(a => classifyApp(a) === activeCategory);
            return subset.sort((a, b) => {
                const fa = freqScoreFor(a);
                const fb = freqScoreFor(b);
                if (fa !== fb) return fb - fa;
                return a.name.localeCompare(b.name);
            });
        }

        const scored = [];
        for (let i = 0; i < all.length; i++) {
            const app = all[i];
            const name = (app.name || "").toLowerCase();
            const generic = (app.genericName || "").toLowerCase();
            const comment = (app.comment || "").toLowerCase();
            const id = (app.id || "").toLowerCase();
            const keywords = app.keywords ? app.keywords.join(" ").toLowerCase() : "";

            let score = 0;
            if (name === q) score = 100;
            else if (name.startsWith(q)) score = 80;
            else if (name.includes(q)) score = 60;
            else if (id.includes(q)) score = 45;
            else if (generic.includes(q) || keywords.includes(q)) score = 30;
            else if (comment.includes(q)) score = 15;

            if (score > 0) {
                score += Math.round(freqScoreFor(app) * 0.75);
                scored.push({ app: app, score: score });
            }
        }

        scored.sort((a, b) => (b.score !== a.score) ? (b.score - a.score) : a.app.name.localeCompare(b.app.name));
        return scored.map(x => x.app);
    }

    readonly property var activeSpecialModel: {
        if (isWebMode)    return webItems;
        if (isFileMode)   return fileResults;
        if (isActionMode) return filteredActions;
        if (isWinMode)    return filteredWindows;
        if (isClipMode)   return filteredClips;
        if (isEmojiMode)  return filteredEmojis;
        if (isProcMode)   return filteredProcs;
        return [];
    }

    function refreshProcs() {
        loadingProcs = true;
        procListProc.running = false;
        procListProc.running = true;
    }

    onIsClipModeChanged: {
        if (isClipMode) ShellState.refreshClipboard();
    }

    onIsProcModeChanged: {
        if (isProcMode) refreshProcs();
        else { procListProc.running = false; loadingProcs = false; }
    }

    onQueryChanged: {
        selectedIndex = 0;
        if (appList) appList.positionViewAtBeginning();
        if (specialList) specialList.positionViewAtBeginning();
        if (isFileMode) {
            const fq = query.trim().slice(1).trim();
            if (fq.length > 0) {
                searchingFiles = true;
                fdDebounce.restart();
            } else {
                fdDebounce.stop();
                fdProc.running = false;
                searchingFiles = false;
                fileResults = [];
            }
        } else {
            fdDebounce.stop();
            if (fdProc.running) fdProc.running = false;
            searchingFiles = false;
        }
    }

    Timer {
        id: fdDebounce
        interval: 140
        repeat: false
        onTriggered: {
            const fq = launcher.query.trim().slice(1).trim();
            if (fq.length === 0) return;
            fdProc.running = false;
            fdProc.command = [
                "fd", "--max-results", "25", "--max-depth", "5",
                "--exclude", ".git", "--exclude", "node_modules", "--exclude", ".cache",
                "--", fq, Quickshell.env("HOME")
            ];
            fdProc.running = true;
        }
    }

    Process {
        id: fdProc
        stdout: StdioCollector {
            id: fdCollector
            waitForEnd: true
            onStreamFinished: {
                launcher.searchingFiles = false;
                const home = Quickshell.env("HOME");
                const lines = String(fdCollector.text || "").trim().split("\n").filter(l => l.length > 0);
                launcher.fileResults = lines.map(p => {
                    const clean = p.replace(/\/+$/, "");
                    const isDir = p.endsWith("/");
                    const name = clean.split("/").pop() || clean;
                    const rel = clean.startsWith(home) ? ("~" + clean.slice(home.length)) : clean;
                    return { id: p, icon: isDir ? "󰉋" : "󰈙", title: name, desc: rel, path: clean };
                });
            }
        }
        onRunningChanged: if (!running) launcher.searchingFiles = false
    }

    // One-shot process snapshot (! prefix — zero background polling)
    Process {
        id: procListProc
        command: ["ps", "-eo", "pid=,pcpu=,pmem=,comm=", "--sort=-pcpu"]
        stdout: StdioCollector {
            id: procCollector
            waitForEnd: true
            onStreamFinished: {
                launcher.loadingProcs = false;
                const lines = String(procCollector.text || "").trim().split("\n");
                const out = [];
                for (let i = 0; i < lines.length && out.length < 30; i++) {
                    const m = lines[i].trim().match(/^(\d+)\s+([\d.]+)\s+([\d.]+)\s+(.+)$/);
                    if (!m) continue;
                    const pid = parseInt(m[1], 10);
                    const cpu = m[2];
                    const mem = m[3];
                    const comm = m[4].trim();
                    if (comm === "ps" || comm.startsWith("kworker") || comm.startsWith("ksoftirqd") || comm.startsWith("migration")) continue;
                    out.push({
                        id: "pid-" + pid,
                        icon: "󰚌",
                        title: comm + "  (PID " + pid + ")",
                        desc: "CPU " + cpu + "%  ·  RAM " + mem + "%  ·  Enter: SIGTERM  |  Shift+Enter: SIGKILL",
                        pid: pid,
                        comm: comm
                    });
                }
                launcher.procResults = out;
            }
        }
        onRunningChanged: if (!running) launcher.loadingProcs = false
    }

    function runActionId(aid) {
        ShellState.closeAll();
        if (String(aid || "").startsWith("profile:")) {
            ShellState.applyProfile(String(aid).slice("profile:".length));
            return;
        }
        switch (aid) {
            case "weather":   ShellState.openWeatherPopup(); break;
            case "widgets":   ShellState.toggleDesktopEditMode(); break;
            case "shader-off": ShellState.applyScreenShader("off"); break;
            case "shader-vib": ShellState.applyScreenShader("vibrance", 1.25); break;
            case "shader-gry": ShellState.applyScreenShader("grayscale", 1.0); break;
            case "shader-pap": ShellState.applyScreenShader("warm_paper", 0.45); break;
            case "shader-crt": ShellState.applyScreenShader("crt", 0.55); break;
            case "glass":     ShellState.toggleSurfaceMode(); break;
            case "theme":     ShellState.toggleMode(); break;
            case "night":     ShellState.toggleNightLight(); break;
            case "game":      ShellState.toggleGameMode(); break;
            case "gamebar":   ShellState.toggleGameBar(); break;
            case "awake":     ShellState.toggleAwake(); break;
            case "zen":       ShellState.toggleZenMode(); break;
            case "dashboard": ShellState.toggleDashboard(); break;
            case "ambient":   ShellState.toggleAmbient(); break;
            case "bar-island":
                ShellState.setSetting("barStyle", "island");
                if (ShellState.barPosition === "left" || ShellState.barPosition === "right") ShellState.setSetting("barPosition", "top");
                break;
            case "bar-crown": ShellState.setSetting("barStyle", "crown"); break;
            case "bar-pills": ShellState.setSetting("barStyle", "pills"); break;
            case "bar-float": ShellState.setSetting("barStyle", "floating"); break;
            case "bar-att":   ShellState.setSetting("barStyle", "attached"); break;
            case "anim-bouncy":  ShellState.setAnimSpeed("bouncy"); break;
            case "anim-snappy":  ShellState.setAnimSpeed("snappy"); break;
            case "anim-smooth":  ShellState.setAnimSpeed("smooth"); break;
            case "anim-minimal": ShellState.setAnimSpeed("minimal"); break;
            case "anim-instant": ShellState.setAnimSpeed("instant"); break;
            case "eq":        ShellState.toggleEq(); break;
            case "eq-bass":   ShellState.applyEqPreset("Bass", [6, 5, 3.5, 1.5, 0, 0, 0.5, 1, 1.5, 1]); break;
            case "eq-gaming": ShellState.applyEqPreset("Gaming", [-2, -1, 0, 1, 2.5, 3, 4.5, 5, 3, 1]); break;
            case "eq-flat":   ShellState.applyEqPreset("Flat", [0, 0, 0, 0, 0, 0, 0, 0, 0, 0]); break;
            case "dnd":       NotificationService.toggleDnd(); break;
            case "wall":      ShellState.toggleWallpaperPicker(); break;
            case "settings":  ShellState.toggleSettings(-1); break;
            case "disks":            ShellState.toggleDisks(); break;
            case "launcher-full":    ShellState.setSetting("launcherStyle", "full"); break;
            case "launcher-compact": ShellState.setSetting("launcherStyle", "compact"); break;
            case "launcher-minimal": ShellState.setSetting("launcherStyle", "minimal"); break;
            case "overview":  ShellState.toggleOverview(); break;
            case "focus":     ShellState.openFocusPopup(); break;
            case "capture":   ShellState.toggleCaptureHub(); break;
            case "notes":     ShellState.toggleNotes(); break;
            case "scr-term":  Quickshell.execDetached([Quickshell.env("HOME") + "/.local/bin/qs-scratchpad", "toggle", "terminal"]); break;
            case "scr-mon":   Quickshell.execDetached([Quickshell.env("HOME") + "/.local/bin/qs-scratchpad", "toggle", "monitor"]); break;
            case "scr-music": Quickshell.execDetached([Quickshell.env("HOME") + "/.local/bin/qs-scratchpad", "toggle", "music"]); break;
            case "prism":     ShellState.togglePrismWheel(); break;
            case "loupe":     ShellState.toggleOpticalLoupe(); break;
            case "welcome":   ShellState.openWelcome(); break;
            case "sysupd":    UpdateService.launchUpgrade(); break;
            case "about":     ShellState.toggleAbout(); break;
            case "reload":    Quickshell.execDetached(["hyprctl", "reload"]); break;
            case "sync":      Quickshell.execDetached(["bash", "-lc", "R=\"$HOME/Kova\"; [ -x \"$R/sync-from-system.sh\" ] || R=\"$HOME/Vitrum\"; \"$R/sync-from-system.sh\" && notify-send -a 'Kova' 'Synced to Repo' 'Ready to commit & push!'"]); break;
            case "update":    Quickshell.execDetached([Quickshell.env("HOME") + "/.local/bin/kova-update"]); break;
            case "restart":   ShellState.restartShellClean(); break;
            case "doctor":    Quickshell.execDetached(["bash", "-lc", "$HOME/.local/bin/kova-ctl --doctor --copy && notify-send -a 'Kova' 'Diagnostics Copied' 'Doctor report copied to clipboard!'"]); break;
            case "lock":      ShellState.lockScreen(); break;
        }
    }

    function triggerSpecialItem(item, forceKill) {
        if (!item) return;
        if (isWebMode) {
            const q = query.trim().slice(1).trim();
            Quickshell.execDetached(["xdg-open", q.length > 0 ? item.url : item.desc]);
            ShellState.closeAll();
        } else if (isFileMode) {
            Quickshell.execDetached(["xdg-open", item.path]);
            ShellState.closeAll();
        } else if (isActionMode) {
            runActionId(item.id);
        } else if (isWinMode) {
            ShellState.closeAll();
            if (item.addr) Hyprland.dispatch("hl.dsp.focus({ window = 'address:" + item.addr + "' })");
            else if (item.wsId > 0) Hyprland.dispatch("hl.dsp.focus({ workspace = " + item.wsId + " })");
            if (item.wayland) item.wayland.activate();
        } else if (isClipMode) {
            ShellState.copyClipboardItem(item.clipId);
            ShellState.showStatusOsd("󰅍", "Clipboard", "Copied item #" + item.clipId, true);
            ShellState.closeAll();
        } else if (isEmojiMode) {
            ShellState.copySymbol(item.sym);
            ShellState.showStatusOsd(item.sym, "Emoji Copied", item.title, true);
            ShellState.closeAll();
        } else if (isProcMode && item.pid) {
            const sig = forceKill ? "-KILL" : "-TERM";
            Quickshell.execDetached(["kill", sig, String(item.pid)]);
            ShellState.showStatusOsd("󰚌", forceKill ? "SIGKILL Sent" : "SIGTERM Sent", item.comm + " (PID " + item.pid + ")", false);
            ShellState.closeAll();
        }
    }

    function closeSelectedWindow() {
        if (!isWinMode) return;
        const list = filteredWindows;
        if (list.length > 0 && selectedIndex >= 0 && selectedIndex < list.length) {
            const it = list[selectedIndex];
            if (it && it.addr) Hyprland.dispatch("hl.dsp.window.close({ window = 'address:" + it.addr + "' })");
            else if (it && it.wayland) it.wayland.close();
        }
    }

    function launchSelected(shiftHeld) {
        if (isCalcMode) {
            if (calcResult.length > 0) { Quickshell.execDetached(["wl-copy", "--", calcResult]); ShellState.closeAll(); }
            return;
        }
        if (isCmdMode) {
            const cmd = query.trim().slice(1).trim();
            if (cmd.length > 0) { Quickshell.execDetached(["bash", "-lc", cmd]); ShellState.closeAll(); }
            return;
        }
        if (isSpecialList) {
            const list = activeSpecialModel;
            if (list.length > 0 && selectedIndex >= 0 && selectedIndex < list.length) triggerSpecialItem(list[selectedIndex], !!shiftHeld);
            return;
        }
        if (filteredApps.length > 0 && selectedIndex >= 0 && selectedIndex < filteredApps.length) launchApp(filteredApps[selectedIndex]);
    }

    function launchApp(app) {
        if (!app) return;
        recordAppLaunch(app);
        if (app.runInTerminal && app.command && app.command.length > 0) Quickshell.execDetached(["kitty", "-e"].concat(app.command));
        else app.execute();
        ShellState.closeAll();
    }

    function moveSelection(delta) {
        const list = isSpecialList ? activeSpecialModel : filteredApps;
        const count = list.length;
        if (count === 0) return;
        selectedIndex = (selectedIndex + delta + count) % count;
        if (isSpecialList && specialList) specialList.positionViewAtIndex(selectedIndex, ListView.Contain);
        else if (appList) appList.positionViewAtIndex(selectedIndex, ListView.Contain);
    }

    Rectangle {
        id: launcherCard
        width: launcher.isSide ? (parent.width - 12) : (parent.width - 16)
        height: launcher.isSide ? parent.height : (launcher.isBottom ? (parent.height - 10) : (parent.height - 16))
        x: launcher.isLeft ? (launcher.entered ? 0 : -width) : (launcher.isRight ? (launcher.entered ? 12 : parent.width) : 8)
        y: launcher.isSide ? 0 : (launcher.isBottom ? (launcher.entered ? 10 : parent.height) : 8)

        radius: launcher.isSide ? 0 : Theme.rXl
        color: Theme.panelBg
        border.width: Theme.isSolid ? 1 : 0
        border.color: Theme.hairline
        clip: true

        opacity: launcher.entered ? 1.0 : (launcher.isCenter ? 0.0 : 0.92)
        scale: launcher.isCenter ? (launcher.entered ? 1.0 : 0.96) : 1.0
        Behavior on x { NumberAnimation { duration: ShellState.animMs(195); easing.type: Easing.OutExpo } }
        Behavior on y { NumberAnimation { duration: ShellState.animMs(195); easing.type: Easing.OutExpo } }
        Behavior on opacity { NumberAnimation { duration: ShellState.animMs(135); easing.type: Easing.OutCubic } }
        Behavior on scale { NumberAnimation { duration: ShellState.animMs(170); easing.type: Easing.OutExpo } }

        ColumnLayout {
            anchors.fill: parent
            anchors.leftMargin: Theme.padLg
            anchors.rightMargin: Theme.padLg
            anchors.topMargin: (launcher.isSide && ShellState.barPosition === "top") ? (ShellState.barHeight + 20) : Theme.padLg
            anchors.bottomMargin: (launcher.isSide && ShellState.barPosition === "bottom") ? (ShellState.barHeight + 20) : (launcher.isBottom ? 20 : Theme.padLg)
            spacing: Theme.gapSm + 2

            // Pure M3 Tonal Search Bar
            Rectangle {
                Layout.fillWidth: true
                implicitHeight: 46
                radius: Theme.rLg
                color: Theme.tonalMid
                border.width: searchInput.activeFocus ? 1 : 0
                border.color: Theme.primary

                RowLayout {
                    anchors.fill: parent
                    anchors.leftMargin: 14; anchors.rightMargin: 12
                    spacing: 11

                    Text {
                        text: launcher.isCalcMode ? "󰃬"
                            : (launcher.isCmdMode ? "󰆍"
                            : (launcher.isWinMode ? "󰖲"
                            : (launcher.isClipMode ? "󰅍"
                            : (launcher.isEmojiMode ? "󰞅"
                            : (launcher.isProcMode ? "󰚌"
                            : (launcher.isWebMode ? "󰖟"
                            : (launcher.isFileMode ? "󰉋"
                            : (launcher.isActionMode ? "󱐋" : "󰍉"))))))))
                        font.family: Theme.fontIcon
                        font.pixelSize: 18
                        color: launcher.isProcMode ? Theme.errorColor : Theme.primary
                    }

                    TextInput {
                        id: searchInput
                        Layout.fillWidth: true
                        font.family: Theme.fontUi
                        font.pixelSize: 15
                        color: Theme.fgSurface
                        selectionColor: Theme.primaryContainer
                        selectedTextColor: Theme.fgPrimaryContainer
                        clip: true
                        focus: true

                        onTextChanged: launcher.query = text
                        Component.onCompleted: forceActiveFocus()

                        Keys.onEscapePressed: {
                            if (text.length > 0) text = "";
                            else if (launcher.activeCategory !== "all") { launcher.activeCategory = "all"; launcher.selectedIndex = 0; }
                            else ShellState.closeAll();
                        }
                        Keys.onDownPressed: launcher.moveSelection(1)
                        Keys.onUpPressed: launcher.moveSelection(-1)
                        Keys.onTabPressed: launcher.moveSelection(1)
                        Keys.onBacktabPressed: launcher.moveSelection(-1)

                        Keys.onPressed: event => {
                            if (event.key === Qt.Key_Return || event.key === Qt.Key_Enter) {
                                launcher.launchSelected(!!(event.modifiers & Qt.ShiftModifier));
                                event.accepted = true;
                            } else if ((event.modifiers & Qt.ControlModifier) && event.key === Qt.Key_Delete && launcher.isWinMode) {
                                launcher.closeSelectedWindow();
                                event.accepted = true;
                            } else if ((event.modifiers & Qt.ControlModifier) && event.key === Qt.Key_J) {
                                launcher.moveSelection(1);
                                event.accepted = true;
                            } else if ((event.modifiers & Qt.ControlModifier) && event.key === Qt.Key_K) {
                                launcher.moveSelection(-1);
                                event.accepted = true;
                            } else if ((event.modifiers & Qt.ControlModifier) && event.key === Qt.Key_Right && launcher.query.length === 0) {
                                launcher.cycleCategory(1);
                                event.accepted = true;
                            } else if ((event.modifiers & Qt.ControlModifier) && event.key === Qt.Key_Left && launcher.query.length === 0) {
                                launcher.cycleCategory(-1);
                                event.accepted = true;
                            }
                        }

                        Text {
                            anchors.verticalCenter: parent.verticalCenter
                            text: I18n.t("searchApps")
                            font.family: Theme.fontUi; font.pixelSize: 12
                            color: Theme.fgSurfaceVariant; opacity: 0.65
                            visible: searchInput.text.length === 0
                        }
                    }

                    Text {
                        visible: !launcher.isMinimal && !launcher.isCalcMode && !launcher.isCmdMode && !launcher.isSpecialList && launcher.query.length === 0
                        text: launcher.filteredApps.length + " " + I18n.t("appsCount")
                        font.family: Theme.fontMono; font.pixelSize: 10; color: Theme.fgSurfaceVariant; opacity: 0.72
                    }

                    // Quick Launcher Style cycle pill (Full -> Compact -> Minimal)
                    Rectangle {
                        visible: searchInput.text.length === 0
                        implicitWidth: 26; implicitHeight: 26; radius: 13
                        color: stCycM.containsMouse ? Theme.primaryContainer : Theme.tonalLow
                        Text {
                            anchors.centerIn: parent
                            text: launcher.isMinimal ? "󰍉" : (launcher.isCompact ? "󰘖" : "󰕮")
                            font.family: Theme.fontIcon; font.pixelSize: 12
                            color: stCycM.containsMouse ? Theme.fgPrimaryContainer : Theme.fgSurfaceVariant
                        }
                        MouseArea {
                            id: stCycM
                            anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor
                            onClicked: {
                                const ord = ["full", "compact", "minimal"];
                                const nxt = ord[(ord.indexOf(launcher.lStyle) + 1) % ord.length];
                                ShellState.setSetting("launcherStyle", nxt);
                                searchInput.forceActiveFocus();
                            }
                        }
                    }

                    Rectangle {
                        visible: searchInput.text.length > 0
                        implicitWidth: 24; implicitHeight: 24; radius: 12
                        color: clrLaunchM.containsMouse ? Theme.tonalHigh : Theme.tonalLow
                        Text { anchors.centerIn: parent; text: "󰅖"; font.family: Theme.fontIcon; font.pixelSize: 11; color: Theme.fgSurface }
                        MouseArea { id: clrLaunchM; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: { searchInput.text = ""; searchInput.forceActiveFocus(); } }
                    }
                }
            }

            // Quick Mode Chips (= Calc | > Shell | / Win | ; Clip | : Emoji | ! Kill | ? Web | ~ Files | @ Act)
            RowLayout {
                visible: !launcher.isMinimal
                Layout.fillWidth: true
                spacing: 4

                Repeater {
                    model: [
                        { pfx: "=", label: "Calc",  on: launcher.isCalcMode },
                        { pfx: ">", label: "Cmd",   on: launcher.isCmdMode },
                        { pfx: "/", label: "Win",   on: launcher.isWinMode },
                        { pfx: ";", label: "Clip",  on: launcher.isClipMode },
                        { pfx: ":", label: "Emoji", on: launcher.isEmojiMode },
                        { pfx: "!", label: "Kill",  on: launcher.isProcMode },
                        { pfx: "?", label: "Web",   on: launcher.isWebMode },
                        { pfx: "~", label: "Files", on: launcher.isFileMode },
                        { pfx: "@", label: "Act",   on: launcher.isActionMode }
                    ]

                    Rectangle {
                        id: pfxChip
                        required property var modelData
                        Layout.fillWidth: true
                        implicitHeight: 25
                        radius: Theme.rSm
                        color: modelData.on ? Theme.primaryContainer : (pfxM.containsMouse ? Theme.tonalHigh : Theme.tonalLow)
                        Behavior on color { ColorAnimation { duration: ShellState.animMs(110) } }

                        RowLayout {
                            anchors.centerIn: parent
                            spacing: 3
                            Text {
                                text: pfxChip.modelData.pfx
                                font.family: Theme.fontMono; font.pixelSize: 10; font.bold: true
                                color: pfxChip.modelData.on ? Theme.fgPrimaryContainer : (pfxChip.modelData.pfx === "!" ? Theme.errorColor : Theme.primary)
                            }
                            Text {
                                visible: !launcher.isSide
                                text: pfxChip.modelData.label
                                font.family: Theme.fontUi; font.pixelSize: 10
                                font.weight: pfxChip.modelData.on ? Font.DemiBold : Font.Medium
                                color: pfxChip.modelData.on ? Theme.fgPrimaryContainer : Theme.fgSurfaceVariant
                            }
                        }

                        MouseArea {
                            id: pfxM
                            anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor
                            onClicked: {
                                searchInput.text = pfxChip.modelData.on ? "" : (pfxChip.modelData.pfx + (pfxChip.modelData.pfx === ":" ? "" : " "));
                                searchInput.forceActiveFocus();
                            }
                        }
                    }
                }
            }

            // Calculator card ("=" mode)
            Rectangle {
                visible: launcher.isCalcMode
                Layout.fillWidth: true
                implicitHeight: 82
                radius: Theme.rLg
                color: launcher.calcResult.length > 0 ? Theme.primaryContainer : Theme.tonalLow

                RowLayout {
                    anchors.fill: parent; anchors.margins: 18; spacing: 14
                    Text { text: "󰃬"; font.family: Theme.fontIcon; font.pixelSize: 26; color: launcher.calcResult.length > 0 ? Theme.fgPrimaryContainer : Theme.primary }
                    ColumnLayout {
                        Layout.fillWidth: true; spacing: 2
                        Text { text: launcher.calcResult.length > 0 ? launcher.calcResult : I18n.t("calcHint"); font.family: Theme.fontMono; font.pixelSize: launcher.calcResult.length > 0 ? 22 : 14; font.bold: launcher.calcResult.length > 0; color: launcher.calcResult.length > 0 ? Theme.fgPrimaryContainer : Theme.fgSurfaceVariant }
                        Text { visible: launcher.calcResult.length > 0; text: I18n.t("calcCopy"); font.family: Theme.fontUi; font.pixelSize: 11; color: Theme.fgPrimaryContainer; opacity: 0.78 }
                    }
                }
                MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: launcher.launchSelected(false) }
            }

            // Command card (">" mode)
            Rectangle {
                visible: launcher.isCmdMode
                Layout.fillWidth: true
                implicitHeight: 72
                radius: Theme.rLg
                color: launcher.query.trim().length > 1 ? Theme.primaryContainer : Theme.tonalLow

                RowLayout {
                    anchors.fill: parent; anchors.margins: 16; spacing: 14
                    Text { text: "󰆍"; font.family: Theme.fontIcon; font.pixelSize: 24; color: launcher.query.trim().length > 1 ? Theme.fgPrimaryContainer : Theme.tertiary }
                    ColumnLayout {
                        Layout.fillWidth: true; spacing: 2
                        Text { text: launcher.query.trim().length > 1 ? launcher.query.trim().slice(1).trim() : I18n.t("cmdHint"); font.family: Theme.fontMono; font.pixelSize: 14; font.bold: launcher.query.trim().length > 1; color: launcher.query.trim().length > 1 ? Theme.fgPrimaryContainer : Theme.fgSurface; elide: Text.ElideRight; Layout.fillWidth: true }
                        Text { text: I18n.t("cmdRun"); font.family: Theme.fontUi; font.pixelSize: 11; color: launcher.query.trim().length > 1 ? Theme.fgPrimaryContainer : Theme.fgSurfaceVariant; opacity: 0.78 }
                    }
                }
                MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: launcher.launchSelected(false) }
            }

            // Special list view: Web (?), Files (~), Actions (@), Windows (/), Clipboard (;), Emoji (:), Processes (!)
            ListView {
                id: specialList
                visible: launcher.isSpecialList
                Layout.fillWidth: true; Layout.fillHeight: true
                spacing: 4; clip: true; boundsBehavior: Flickable.StopAtBounds
                model: launcher.activeSpecialModel

                delegate: Rectangle {
                    id: spRow
                    required property var modelData
                    required property int index
                    readonly property bool isSelected: index === launcher.selectedIndex

                    width: ListView.view.width
                    height: 46
                    radius: Theme.rMd
                    color: isSelected ? Theme.primaryContainer : (spMouse.containsMouse ? Theme.tonalHover : "transparent")
                    Behavior on color { ColorAnimation { duration: ShellState.animMs(105) } }

                    RowLayout {
                        anchors.fill: parent
                        anchors.leftMargin: 12; anchors.rightMargin: 12
                        spacing: 12

                        Text {
                            text: spRow.modelData.icon
                            font.family: spRow.modelData.isEmojiIcon ? Theme.fontUi : Theme.fontIcon
                            font.pixelSize: spRow.modelData.isEmojiIcon ? 20 : 17
                            color: spRow.isSelected ? Theme.fgPrimaryContainer : (launcher.isProcMode ? Theme.errorColor : Theme.primary)
                        }

                        ColumnLayout {
                            Layout.fillWidth: true; spacing: 1
                            Text { Layout.fillWidth: true; text: spRow.modelData.title; font.family: Theme.fontUi; font.pixelSize: 13; font.weight: spRow.isSelected ? Font.DemiBold : Font.Medium; color: spRow.isSelected ? Theme.fgPrimaryContainer : Theme.fgSurface; elide: Text.ElideRight }
                            Text { Layout.fillWidth: true; text: spRow.modelData.desc; font.family: Theme.fontMono; font.pixelSize: 10; color: spRow.isSelected ? Theme.fgPrimaryContainer : Theme.fgSurfaceVariant; opacity: 0.78; elide: Text.ElideMiddle }
                        }

                        Text { visible: spRow.isSelected; text: "󰌑"; font.family: Theme.fontIcon; font.pixelSize: 14; color: Theme.fgPrimaryContainer }
                    }

                    MouseArea {
                        id: spMouse; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor
                        onEntered: launcher.selectedIndex = spRow.index
                        onClicked: mouse => launcher.triggerSpecialItem(spRow.modelData, !!(mouse.modifiers & Qt.ShiftModifier))
                    }
                }

                Text {
                    anchors.centerIn: parent
                    visible: launcher.isFileMode && launcher.fileResults.length === 0
                    text: launcher.searchingFiles ? I18n.t("fileSearching") : (launcher.query.trim().length <= 1 ? I18n.t("fileSearchHint") : I18n.t("noFilesFound"))
                    font.family: Theme.fontUi; font.pixelSize: 13; color: Theme.fgSurfaceVariant
                }

                Text {
                    anchors.centerIn: parent
                    visible: launcher.isProcMode && launcher.filteredProcs.length === 0
                    text: launcher.loadingProcs ? "Scanning processes…" : "No matching processes"
                    font.family: Theme.fontUi; font.pixelSize: 13; color: Theme.fgSurfaceVariant
                }

                Text {
                    anchors.centerIn: parent
                    visible: launcher.isClipMode && launcher.filteredClips.length === 0
                    text: I18n.t("clipboardEmpty")
                    font.family: Theme.fontUi; font.pixelSize: 13; color: Theme.fgSurfaceVariant
                }
            }

            // Category Filter Pills (shown in browse mode when query is empty; skipped in Minimal Zen)
            Flickable {
                visible: !launcher.isMinimal && !launcher.isCalcMode && !launcher.isCmdMode && !launcher.isSpecialList && launcher.query.length === 0 && launcher.availableCategories.length > 2
                Layout.fillWidth: true
                implicitHeight: 28
                contentWidth: catPillRow.implicitWidth
                contentHeight: 28
                clip: true
                boundsBehavior: Flickable.StopAtBounds

                Row {
                    id: catPillRow
                    spacing: 5

                    Repeater {
                        model: launcher.availableCategories

                        Rectangle {
                            id: catChip
                            required property var modelData
                            readonly property bool isCur: launcher.activeCategory === modelData.id
                            implicitWidth: catChipRow.implicitWidth + 16
                            height: 26
                            radius: 13
                            color: isCur ? Theme.primary : (catM.containsMouse ? Theme.tonalHigh : Theme.tonalLow)
                            Behavior on color { ColorAnimation { duration: ShellState.animMs(115) } }

                            RowLayout {
                                id: catChipRow
                                anchors.centerIn: parent
                                spacing: 5
                                Text {
                                    text: catChip.modelData.icon
                                    font.family: Theme.fontIcon
                                    font.pixelSize: 11
                                    color: catChip.isCur ? Theme.contrastInk(Theme.primary) : Theme.primary
                                }
                                Text {
                                    text: catChip.modelData.label
                                    font.family: Theme.fontUi
                                    font.pixelSize: 10
                                    font.weight: catChip.isCur ? Font.Bold : Font.Medium
                                    color: catChip.isCur ? Theme.contrastInk(Theme.primary) : Theme.fgSurface
                                }
                                Text {
                                    visible: catChip.modelData.id !== "all"
                                    text: String(catChip.modelData.count)
                                    font.family: Theme.fontMono
                                    font.pixelSize: 9
                                    color: catChip.isCur ? Theme.contrastInk(Theme.primary) : Theme.fgSurfaceVariant
                                    opacity: 0.72
                                }
                            }

                            MouseArea {
                                id: catM
                                anchors.fill: parent
                                hoverEnabled: true
                                cursorShape: Qt.PointingHandCursor
                                onClicked: {
                                    launcher.activeCategory = catChip.modelData.id;
                                    launcher.selectedIndex = 0;
                                    searchInput.forceActiveFocus();
                                }
                            }
                        }
                    }
                }
            }

            // Most Used Quick-Launch Strip (persistent MRU from app_freq.json — 1-click squircle icons!)
            ColumnLayout {
                visible: !launcher.isMinimal && !launcher.isCompact && !launcher.isCalcMode && !launcher.isCmdMode && !launcher.isSpecialList
                    && launcher.query.length === 0 && launcher.activeCategory === "all" && launcher.mostUsedApps.length > 0
                Layout.fillWidth: true
                spacing: 5

                Text {
                    text: I18n.t("launcherMostUsed")
                    font.family: Theme.fontMono
                    font.pixelSize: 9
                    font.bold: true
                    font.letterSpacing: 1.1
                    color: Theme.fgSurfaceVariant
                    opacity: 0.72
                }

                RowLayout {
                    Layout.fillWidth: true
                    spacing: 6

                    Repeater {
                        model: launcher.mostUsedApps

                        Rectangle {
                            id: muTile
                            required property var modelData
                            readonly property string resolvedIcon: modelData.icon ? Quickshell.iconPath(modelData.icon, true) : ""
                            Layout.fillWidth: true
                            implicitHeight: 62
                            radius: Theme.rMd
                            color: muM.containsMouse ? Theme.primaryContainer : Theme.tonalLow
                            scale: muM.pressed ? 0.94 : 1.0
                            Behavior on color { ColorAnimation { duration: ShellState.animMs(115) } }
                            Behavior on scale { NumberAnimation { duration: ShellState.animMs(95) } }

                            ColumnLayout {
                                anchors.centerIn: parent
                                width: parent.width - 8
                                spacing: 4

                                Item {
                                    Layout.alignment: Qt.AlignHCenter
                                    implicitWidth: 28; implicitHeight: 28
                                    Image { id: muImg; anchors.fill: parent; source: muTile.resolvedIcon; sourceSize.width: 64; sourceSize.height: 64; fillMode: Image.PreserveAspectFit; asynchronous: true; visible: status === Image.Ready }
                                    Text { anchors.centerIn: parent; visible: muImg.status !== Image.Ready; text: muTile.modelData.runInTerminal ? "󰆍" : "󰣆"; font.family: Theme.fontIcon; font.pixelSize: 18; color: muM.containsMouse ? Theme.fgPrimaryContainer : Theme.primary }
                                }

                                Text {
                                    Layout.fillWidth: true
                                    horizontalAlignment: Text.AlignHCenter
                                    text: muTile.modelData.name
                                    font.family: Theme.fontUi
                                    font.pixelSize: 9
                                    font.weight: Font.Medium
                                    color: muM.containsMouse ? Theme.fgPrimaryContainer : Theme.fgSurface
                                    elide: Text.ElideRight
                                }
                            }

                            MouseArea {
                                id: muM
                                anchors.fill: parent
                                hoverEnabled: true
                                cursorShape: Qt.PointingHandCursor
                                onClicked: launcher.launchApp(muTile.modelData)
                            }
                        }
                    }
                }
            }

            // Applications List (MRU-ranked)
            ListView {
                id: appList
                visible: !launcher.isCalcMode && !launcher.isCmdMode && !launcher.isSpecialList
                Layout.fillWidth: true; Layout.fillHeight: true
                spacing: 4; clip: true; boundsBehavior: Flickable.StopAtBounds
                model: launcher.filteredApps

                delegate: Rectangle {
                    id: appRow
                    required property var modelData
                    required property int index
                    readonly property bool isSelected: index === launcher.selectedIndex
                    readonly property bool isRecent: launcher.isRecentApp(modelData)
                    readonly property string resolvedIcon: modelData.icon ? Quickshell.iconPath(modelData.icon, true) : ""

                    width: ListView.view.width
                    height: (launcher.isMinimal || launcher.isCompact) ? 38 : 50
                    radius: Theme.rMd
                    color: isSelected ? Theme.primaryContainer : (rowMouse.containsMouse ? Theme.tonalHover : "transparent")
                    Behavior on color { ColorAnimation { duration: ShellState.animMs(105) } }

                    RowLayout {
                        anchors.fill: parent
                        anchors.leftMargin: 12; anchors.rightMargin: 12
                        spacing: (launcher.isMinimal || launcher.isCompact) ? 10 : 12

                        Item {
                            implicitWidth: (launcher.isMinimal || launcher.isCompact) ? 22 : 30
                            implicitHeight: (launcher.isMinimal || launcher.isCompact) ? 22 : 30
                            Image { id: appImg; anchors.fill: parent; source: appRow.resolvedIcon; sourceSize.width: 64; sourceSize.height: 64; fillMode: Image.PreserveAspectFit; asynchronous: true; visible: status === Image.Ready }
                            Text { anchors.centerIn: parent; visible: appImg.status !== Image.Ready; text: appRow.modelData.runInTerminal ? "󰆍" : "󰣆"; font.family: Theme.fontIcon; font.pixelSize: (launcher.isMinimal || launcher.isCompact) ? 15 : 18; color: appRow.isSelected ? Theme.fgPrimaryContainer : Theme.primary }
                        }

                        ColumnLayout {
                            Layout.fillWidth: true; spacing: 1
                            RowLayout {
                                Layout.fillWidth: true
                                spacing: 6
                                Text { Layout.fillWidth: true; text: appRow.modelData.name; font.family: Theme.fontUi; font.pixelSize: 13; font.weight: appRow.isSelected ? Font.DemiBold : Font.Medium; color: appRow.isSelected ? Theme.fgPrimaryContainer : Theme.fgSurface; elide: Text.ElideRight }
                                Text { visible: !launcher.isMinimal && appRow.isRecent && launcher.query.length === 0; text: "󰥔"; font.family: Theme.fontIcon; font.pixelSize: 11; color: appRow.isSelected ? Theme.fgPrimaryContainer : Theme.primary; opacity: 0.72 }
                            }
                            Text { Layout.fillWidth: true; readonly property string desc: appRow.modelData.comment || appRow.modelData.genericName || ""; visible: !launcher.isMinimal && !launcher.isCompact && desc.length > 0; text: desc; font.family: Theme.fontUi; font.pixelSize: 11; color: appRow.isSelected ? Theme.fgPrimaryContainer : Theme.fgSurfaceVariant; opacity: 0.78; elide: Text.ElideRight }
                        }

                        Text { visible: appRow.isSelected; text: "󰌑"; font.family: Theme.fontIcon; font.pixelSize: 14; color: Theme.fgPrimaryContainer }
                    }

                    MouseArea {
                        id: rowMouse; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor
                        onEntered: launcher.selectedIndex = appRow.index
                        onClicked: launcher.launchApp(appRow.modelData)
                    }
                }
            }

            Item {
                visible: !launcher.isCalcMode && !launcher.isCmdMode && !launcher.isSpecialList && launcher.filteredApps.length === 0
                Layout.fillWidth: true; Layout.fillHeight: true
                Text { anchors.centerIn: parent; text: I18n.t("noApps"); font.family: Theme.fontUi; font.pixelSize: 14; color: Theme.fgSurfaceVariant }
            }

            Item { visible: launcher.isCalcMode || launcher.isCmdMode; Layout.fillHeight: true }

            // Footer + 4-position edge switcher (hidden in Minimal Zen mode)
            RowLayout {
                visible: !launcher.isMinimal
                Layout.fillWidth: true
                spacing: 10

                Text { text: I18n.t("navHint"); font.family: Theme.fontMono; font.pixelSize: 10; color: Theme.fgSurfaceVariant }
                Text { visible: !launcher.isSide; text: I18n.t("launchHint"); font.family: Theme.fontMono; font.pixelSize: 10; color: Theme.fgSurfaceVariant }
                Text { visible: !launcher.isSide && launcher.query.length === 0; text: I18n.t("launcherKeyCat"); font.family: Theme.fontMono; font.pixelSize: 10; color: Theme.primary; opacity: 0.85 }
                Item { Layout.fillWidth: true }

                SegmentedControl {
                    Layout.fillWidth: false
                    implicitWidth: 124
                    compact: true
                    model: [
                        { id: "left",   icon: "󰞓" },
                        { id: "bottom", icon: "󰞑" },
                        { id: "center", icon: "󰆟" },
                        { id: "right",  icon: "󰞔" }
                    ]
                    currentValue: ShellState.launcherPosition
                    onSelected: newPos => {
                        if (ShellState.launcherPosition === newPos) return;
                        ShellState.setGlassProp("launcherPosition", newPos);
                        ShellState.reopenLauncher();
                    }
                }

                Text { text: I18n.t("closeHint"); font.family: Theme.fontMono; font.pixelSize: 10; color: Theme.fgSurfaceVariant }
            }
        }
    }
}
