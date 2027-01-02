pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

QtObject {
    id: root

    // --- System / AUR path fallback helpers (user ~/.local/bin & ~/.config/quickshell first, then /usr/bin & /usr/share/kova) ---
    readonly property string _userBinDir: Quickshell.env("HOME") + "/.local/bin"
    readonly property string userConfigDir: (Quickshell.env("XDG_CONFIG_HOME") || (Quickshell.env("HOME") + "/.config")) + "/quickshell"
    readonly property bool runningFromSystemDir: String(Qt.resolvedUrl("..")).indexOf("/usr/share/kova/") >= 0
    property string binDir: {
        const envDir = String(Quickshell.env("KOVA_BIN_DIR") || "").trim();
        if (envDir.length > 0) return envDir;
        return runningFromSystemDir ? "/usr/bin" : _userBinDir;
    }

    function bin(name) {
        return binDir + "/" + name;
    }

    function userDataPath(relPath) {
        return runningFromSystemDir
            ? (userConfigDir + "/" + relPath)
            : Qt.resolvedUrl("../" + relPath);
    }

    // One-shot startup probe: supports AUR users who ran `kova-init` into ~/.config/quickshell
    // while helper executables live in /usr/bin instead of ~/.local/bin.
    property Process binProbeProc: Process {
        running: !String(Quickshell.env("KOVA_BIN_DIR") || "").trim()
        command: ["sh", "-c", "if [ -x \"$HOME/.local/bin/kova-ctl\" ]; then printf '%s' \"$HOME/.local/bin\"; elif [ -x /usr/bin/kova-ctl ]; then printf '/usr/bin'; fi"]
        stdout: StdioCollector {
            id: binProbeCollector
            waitForEnd: true
            onStreamFinished: {
                const detected = String(binProbeCollector.text || "").trim();
                if (detected.length > 0 && detected !== root.binDir) {
                    root.binDir = detected;
                }
            }
        }
    }

    property bool controlCenterOpen: false
    property bool controlCenterVisible: false
    property int controlCenterTab: 0 // 0 = Panel, 1 = Alerts, 2 = Clipboard
    property int clipSubTab: 0       // 0 = History, 1 = Emoji, 2 = Nerd Font Icons
    property int mediaTab: -1        // -1 = auto, 0 = Media, 1 = Calendar, 2 = Focus, 3 = Weather
    property bool wallpaperPickerOpen: false
    property bool launcherOpen: false
    property bool clipboardOpen: false
    property bool powerMenuOpen: false
    property bool cheatSheetOpen: false
    property bool aboutOpen: false
    property bool settingsOpen: false
    property bool settingsVisible: false
    property bool disksOpen: false
    property bool disksVisible: false
    property int settingsTab: -1
    property bool overviewOpen: false
    property bool lockScreenOpen: false
    property bool lockTransitioning: false
    property bool captureHubOpen: false
    property bool notesOpen: false
    property bool welcomeOpen: false
    property bool dashboardOpen: false
    property bool ambientOpen: false
    property bool gameBarOpen: false
    property var _preBundleSnapshot: null
    readonly property bool hasPreBundleSnapshot: _preBundleSnapshot !== null
    property bool zenMode: false
    property bool statusOsdVisible: false
    property bool statusOsdOpen: false
    property string statusOsdScreen: ""
    property string statusOsdIcon: ""
    property string statusOsdTitle: ""
    property string statusOsdSub: ""
    property bool statusOsdAccent: true
    property bool altTabOpen: false
    property int altTabSelected: 0
    property int altTabTick: 0
    property bool sysMonOpen: false
    property bool sysMonVisible: false
    property bool desktopMenuOpen: false
    property string desktopMenuScreen: ""
    property real desktopMenuX: 0
    property real desktopMenuY: 0
    property bool prismWheelOpen: false
    property bool prismWheelHasCursor: false
    property real prismWheelX: 0
    property real prismWheelY: 0
    property bool opticalLoupeOpen: false
    property string loupeImagePath: ""
    property bool loupeHasCursor: false
    property real loupeCursorX: 0
    property real loupeCursorY: 0
    property string lastCapturePath: ""
    property string lastCaptureScreen: ""
    property string pinnedCapturePath: ""
    property string pinnedCaptureScreen: ""
    property int pinnedCaptureW: 0
    property int pinnedCaptureH: 0
    property int pinnedCaptureRev: 0

    // Returns true if screenName's active workspace has at least one tiled (non-floating) window covering the desktop
    function hasTiledWindowOnScreen(screenName) {
        return Compositor.hasWindowOnScreen(screenName, true);
    }

    // Detect if any floating window exists on any normal workspace (keeps idle polling 0% on tiled workspaces!)
    readonly property bool hasFloatingWindows: {
        const list = Compositor.windows || [];
        for (let i = 0; i < list.length; i++) {
            const w = list[i];
            if (w && w.floating && !w.hidden) return true;
        }
        return false;
    }
    property bool mediaPopupOpen: false
    property bool mediaPopupVisible: false
    property bool audioPopupOpen: false
    property bool audioPopupVisible: false
    property bool gameMode: false
    property bool gameModeAutoTriggered: false
    property string gameModeTriggerApp: ""
    property real centerPillWidth: 224
    property real rightPillWidth: 128
    property string activeScreen: ""
    property bool _loupeRequested: false
    property bool _prismWheelRequested: false
    property string _depthFailedWall: ""

    // Unified hotplug-safe screen resolver: if preferredName was disconnected, falls back to focused or primary screen
    function resolveScreenName(preferredName) {
        const screens = Quickshell.screens || [];
        if (screens.length === 0) return "";
        const want = String(preferredName || "").trim();
        if (want.length > 0) {
            for (let i = 0; i < screens.length; i++) {
                if (screens[i] && screens[i].name === want) return want;
            }
        }
        const fn = Compositor.focusedMonitorName;
        if (fn.length > 0) {
            for (let j = 0; j < screens.length; j++) {
                if (screens[j] && screens[j].name === fn) return fn;
            }
        }
        return screens[0] ? screens[0].name : "";
    }

    readonly property string resolvedActiveScreen: resolveScreenName(activeScreen)
    property var wallpapers: []
    property var clipboardItems: []

    // Auto-detected Linux distribution & user identity
    readonly property string userName: Quickshell.env("USER") || "user"
    property string hostName: "linux"
    property string distroId: "arch"
    property string distroIdLike: ""
    property string distroName: "Arch Linux"
    property string distroLogoName: ""
    readonly property string distroIcon: resolveDistroIcon(distroId, distroIdLike)
    readonly property string launcherIcon: stateAdapter.launcherIconStyle === "kova" ? "󰅶" : distroIcon

    function resolveDistroIcon(id, idLike) {
        const map = {
            "cachyos":             "\uf385",
            "arch":                "󰣇",
            "archlinux":           "󰣇",
            "blackarch":           "󰣇",
            "omarchy":             "󰣇",
            "rebornos":            "󰣇",
            "endeavouros":         "\uf322",
            "manjaro":             "\uf312",
            "garuda":              "\uf337",
            "artix":               "\uf31f",
            "archcraft":           "\uf345",
            "archlabs":            "\uf31e",
            "arcolinux":           "\uf346",
            "xerolinux":           "\uf34a",
            "biglinux":            "\uf347",
            "crystal":             "\uf348",
            "parabola":            "\uf340",
            "hyperbola":           "\uf33a",
            "nobara":              "\uf380",
            "fedora":              "\uf30a",
            "bazzite":             "\uf30a",
            "ultramarine":         "\uf30a",
            "silverblue":          "\uf30a",
            "kinoite":             "\uf30a",
            "nixos":               "\uf313",
            "ubuntu":              "\uf31b",
            "kubuntu":             "\uf333",
            "budgie":              "\uf320",
            "ubuntu-budgie":       "\uf320",
            "vanilla":             "\uf366",
            "debian":              "\uf306",
            "devuan":              "\uf307",
            "linuxmint":           "\uf30e",
            "mint":                "\uf30e",
            "pop":                 "\uf32a",
            "opensuse-tumbleweed": "\uf37d",
            "opensuse-slowroll":   "\uf37d",
            "opensuse-leap":       "\uf37e",
            "opensuse":            "\uf314",
            "suse":                "\uf314",
            "gentoo":              "\uf30d",
            "void":                "\uf32e",
            "alpine":              "\uf300",
            "kali":                "\uf327",
            "elementary":          "\uf309",
            "zorin":               "\uf32f",
            "solus":               "\uf32d",
            "rocky":               "\uf32b",
            "almalinux":           "\uf31d",
            "rhel":                "\uf316",
            "redhat":              "\uf316",
            "centos":              "\uf304",
            "slackware":           "\uf318",
            "mageia":              "\uf310",
            "mx":                  "\uf33f",
            "parrot":              "\uf329",
            "deepin":              "\uf321",
            "neon":                "\uf331",
            "guix":                "\uf325",
            "tails":               "\uf343",
            "qubes":               "\uf342",
            "trisquel":            "\uf344",
            "puppy":               "\uf341",
            "postmarketos":        "\uf374",
            "locos":               "\uf349",
            "freebsd":             "\uf30c",
            "openbsd":             "\uf328"
        };
        const k = String(id || "").toLowerCase().trim().replace(/^["']|["']$/g, "");
        if (map[k]) return map[k];
        if (k.includes("gentoo")) return "\uf30d";
        if (k.includes("cachy")) return "\uf385";
        if (k.includes("endeavour")) return "\uf322";
        if (k.includes("manjaro")) return "\uf312";
        if (k.includes("garuda")) return "\uf337";
        if (k.includes("nobara")) return "\uf380";
        if (k.includes("fedora") || k.includes("bazzite")) return "\uf30a";
        if (k.includes("tumbleweed") || k.includes("slowroll")) return "\uf37d";
        if (k.includes("opensuse")) return "\uf314";
        if (k.includes("ubuntu")) return "\uf31b";
        if (k.includes("mint")) return "\uf30e";
        if (k.includes("nixos")) return "\uf313";
        const likes = String(idLike || "").toLowerCase().split(/\s+/);
        for (let i = 0; i < likes.length; i++) {
            if (map[likes[i]]) return map[likes[i]];
        }
        return "\uf31a"; // Tux fallback
    }

    function parseOsRelease(text) {
        if (!text) return;
        const lines = text.split("\n");
        let id = "", idLike = "", pretty = "", name = "", logo = "";
        for (let i = 0; i < lines.length; i++) {
            const line = lines[i].trim();
            if (!line || line.startsWith("#")) continue;
            const eq = line.indexOf("=");
            if (eq < 0) continue;
            const key = line.slice(0, eq).trim();
            const val = line.slice(eq + 1).trim().replace(/^["']|["']$/g, "");
            if (key === "ID") id = val;
            else if (key === "ID_LIKE") idLike = val;
            else if (key === "PRETTY_NAME") pretty = val;
            else if (key === "NAME") name = val;
            else if (key === "LOGO") logo = val;
        }
        if (id) distroId = id;
        distroIdLike = idLike;
        if (pretty || name) distroName = pretty || name;
        distroLogoName = logo;
    }

    // Persistent settings saved to state.json (also read by Hyprland appearance.lua)
    property alias mode: stateAdapter.mode
    property alias scheme: stateAdapter.scheme
    property alias colorPreset: stateAdapter.colorPreset
    property alias themeAppsJson: stateAdapter.themeAppsJson

    readonly property var themeApps: {
        const defaults = {
            hyprland: true, kitty: true, nvim: true, gtk: true, qt6: true,
            firefox: true, zen: true, spicetify: true, discord: true, vscode: true,
            zed: true, obsidian: true, ghostty: true, alacritty: true, wezterm: true, foot: true,
            btop: true, cava: true
        };
        if (!themeAppsJson || themeAppsJson.trim().length === 0) return defaults;
        try {
            const parsed = JSON.parse(themeAppsJson);
            if (parsed && typeof parsed === "object") {
                const out = Object.assign({}, defaults);
                for (const k in defaults) {
                    if (parsed[k] !== undefined) out[k] = !!parsed[k];
                }
                return out;
            }
        } catch (e) {}
        return defaults;
    }

    function isAppThemed(appId) {
        return themeApps[appId] !== false;
    }

    function setAppThemed(appId, enabled) {
        const next = Object.assign({}, themeApps);
        next[appId] = !!enabled;
        themeAppsJson = JSON.stringify(next);
        stateFile.writeAdapter();
        const args = [root.bin("qs-theme"), "sync-apps"];
        if (enabled) args.push("--reapply");
        Quickshell.execDetached(args);
    }

    function reapplyActiveTheme() {
        Quickshell.execDetached([root.bin("qs-theme"), "sync-apps", "--reapply"]);
    }
    property alias currentWallpaper: stateAdapter.wallpaper
    property alias liquidGlass: stateAdapter.liquidGlass
    property alias glassMode: stateAdapter.glassMode // "frosted" | "solid"
    property alias frostedOpacity: stateAdapter.frostedOpacity // 0.45 .. 0.94
    property alias uiDensity: stateAdapter.uiDensity // "compact" | "comfortable"
    property alias cornerProfile: stateAdapter.cornerProfile // "sharp" | "soft" | "pill"
    property alias workspaceStyle: stateAdapter.workspaceStyle // "bars" | "dots" | "lines" | "numbers" | "roman" | "letters" | "pacman"
    property alias barBatteryStyle: stateAdapter.barBatteryStyle // "pill" | "ring" | "bar" | "icon"
    property alias activeThemeBundle: stateAdapter.activeThemeBundle
    property alias bundleKeepWallColors: stateAdapter.bundleKeepWallColors
    property alias gameKeepBlur: stateAdapter.gameKeepBlur
    property alias gameKeepAnims: stateAdapter.gameKeepAnims
    property alias gameKeepShadows: stateAdapter.gameKeepShadows
    property alias gamePauseLiveWall: stateAdapter.gamePauseLiveWall
    property alias screenFrame: stateAdapter.screenFrame // concave architectural screen-edge corners on Sculpted/Attached bar
    property alias fontUiFamily: stateAdapter.fontUiFamily
    property alias fontMonoFamily: stateAdapter.fontMonoFamily
    property alias cursorTheme: stateAdapter.cursorTheme
    property alias cursorSize: stateAdapter.cursorSize
    property alias cursorColorSync: stateAdapter.cursorColorSync
    property alias cursorColorHex: stateAdapter.cursorColorHex
    property alias cursorOutlineStyle: stateAdapter.cursorOutlineStyle
    property bool cursorTintBusy: false
    signal cursorTintFinished(bool ok)
    property alias iconTheme: stateAdapter.iconTheme
    property alias ambientLayout: stateAdapter.ambientLayout
    property alias ambientNightDim: stateAdapter.ambientNightDim
    property alias ambientAllScreens: stateAdapter.ambientAllScreens
    property alias fastfetchPreset: stateAdapter.fastfetchPreset
    property alias fastfetchUseMatugen: stateAdapter.fastfetchUseMatugen
    property alias fastfetchCustomImage: stateAdapter.fastfetchCustomImage
    property alias customAccent: stateAdapter.customAccent // "" or "#RRGGBB"
    property alias accentVibrancy: stateAdapter.accentVibrancy // 0.65 .. 1.35
    property alias popupStyle: stateAdapter.popupStyle // "attached" | "floating"
    property alias barLeftModulesJson: stateAdapter.barLeftModulesJson
    property alias barCenterModulesJson: stateAdapter.barCenterModulesJson
    property alias barRightModulesJson: stateAdapter.barRightModulesJson
    property alias ccCustomActionsJson: stateAdapter.ccCustomActionsJson
    property alias nightLight: stateAdapter.nightLight
    property alias nightLightTemp: stateAdapter.nightLightTemp
    property alias lang: stateAdapter.lang
    property alias kbLayout: stateAdapter.kbLayout
    property alias kbVariant: stateAdapter.kbVariant
    property alias kbOptions: stateAdapter.kbOptions

    property alias refraction: stateAdapter.refraction
    property alias bulb: stateAdapter.bulb
    property alias blurSize: stateAdapter.blurSize
    property alias blurPasses: stateAdapter.blurPasses
    property alias blurVibrancy: stateAdapter.blurVibrancy
    property alias blurContrast: stateAdapter.blurContrast
    property alias blurBrightness: stateAdapter.blurBrightness
    property alias blurNoise: stateAdapter.blurNoise
    property alias blurPreset: stateAdapter.blurPreset
    property alias glassTint: stateAdapter.glassTint
    property alias glassDispersion: stateAdapter.glassDispersion
    property alias glassRim: stateAdapter.glassRim
    property alias glassVibrancy: stateAdapter.glassVibrancy
    property alias glassCornerRim: stateAdapter.glassCornerRim
    property alias launcherPosition: stateAdapter.launcherPosition // "center" | "bottom" | "left" | "right"
    property alias launcherStyle: stateAdapter.launcherStyle // "full" | "compact" | "minimal"
    property alias liveWindowRefraction: stateAdapter.liveWindowRefraction
    property alias gameModeAutoFullscreen: stateAdapter.gameModeAutoFullscreen
    property alias displayPanelEnabled: stateAdapter.displayPanelEnabled
    property alias rounding: stateAdapter.rounding
    property alias gapsOut: stateAdapter.gapsOut
    property alias gapsIn: stateAdapter.gapsIn
    property alias activeOpacity: stateAdapter.activeOpacity
    property alias animSpeed: stateAdapter.animSpeed // "instant" | "snappy" | "smooth" | "bouncy" | "minimal"
    property alias animDurationScale: stateAdapter.animDurationScale
    property alias animWindowStyle: stateAdapter.animWindowStyle
    property alias animWorkspaceStyle: stateAdapter.animWorkspaceStyle
    property alias animLayerStyle: stateAdapter.animLayerStyle
    property alias springStiffness: stateAdapter.springStiffness
    property alias springDamping: stateAdapter.springDamping
    property alias animWindowsEnabled: stateAdapter.animWindowsEnabled
    property alias animWorkspacesEnabled: stateAdapter.animWorkspacesEnabled
    property alias animLayersEnabled: stateAdapter.animLayersEnabled
    property alias animBorderEnabled: stateAdapter.animBorderEnabled
    property alias animUseBezier: stateAdapter.animUseBezier
    property alias bezierX1: stateAdapter.bezierX1
    property alias bezierY1: stateAdapter.bezierY1
    property alias bezierX2: stateAdapter.bezierX2
    property alias bezierY2: stateAdapter.bezierY2
    property alias borderSize: stateAdapter.borderSize
    property alias borderAngle: stateAdapter.borderAngle
    property alias shadowEnabled: stateAdapter.shadowEnabled
    property alias shadowRange: stateAdapter.shadowRange
    property alias windowLayout: stateAdapter.windowLayout
    property alias focusFollowsMouse: stateAdapter.focusFollowsMouse
    property alias mouseSensitivity: stateAdapter.mouseSensitivity
    property alias touchpadNaturalScroll: stateAdapter.touchpadNaturalScroll
    property alias notifPosition: stateAdapter.notifPosition
    property alias notifTimeoutSec: stateAdapter.notifTimeoutSec
    property alias notifCompact: stateAdapter.notifCompact
    property alias notifPrivacy: stateAdapter.notifPrivacy
    property alias notifSound: stateAdapter.notifSound
    property alias notifGroupByApp: stateAdapter.notifGroupByApp
    property alias notifPersistHistory: stateAdapter.notifPersistHistory
    property alias notifMutedAppsCsv: stateAdapter.notifMutedAppsCsv
    property alias lockClockStyle: stateAdapter.lockClockStyle
    property alias lockClockFont: stateAdapter.lockClockFont
    property alias lockClockWeight: stateAdapter.lockClockWeight
    property alias lockClockSize: stateAdapter.lockClockSize
    property alias lockClockPosition: stateAdapter.lockClockPosition
    property alias lockDateFormat: stateAdapter.lockDateFormat
    property alias lockShowMedia: stateAdapter.lockShowMedia
    property alias lockShowWeather: stateAdapter.lockShowWeather
    property alias lockShowBattery: stateAdapter.lockShowBattery
    property alias lockShowAvatar: stateAdapter.lockShowAvatar
    property alias lockGreeting: stateAdapter.lockGreeting
    property alias lockBlurStrength: stateAdapter.lockBlurStrength
    property alias lockDimAmount: stateAdapter.lockDimAmount
    property alias lockDepthEnabled: stateAdapter.lockDepthEnabled
    property alias desktopDepthClock: stateAdapter.desktopDepthClock
    property alias lockAmbientStage: stateAdapter.lockAmbientStage
    property alias lockDepthClockY: stateAdapter.lockDepthClockY
    property alias lockDepthClockSize: stateAdapter.lockDepthClockSize
    property alias lockDepthStretch: stateAdapter.lockDepthStretch
    property alias lockDepthSensitivity: stateAdapter.lockDepthSensitivity
    property alias lockDepthEngine: stateAdapter.lockDepthEngine
    property string lockDepthMaskPath: ""
    property string lockDepthMaskWallpaper: ""
    property string _lockDepthPendingWallpaper: ""
    property bool lockDepthGenerating: false
    property string lockDepthEngineUsed: ""
    property bool lockDepthHasRembg: false
    property int lockDepthRevision: 0
    property bool _lockDepthForceNext: false
    property alias activeProfileId: stateAdapter.activeProfileId
    property string profileStatusMsg: ""

    // Best installed editorial Serif font for the iOS 26 Serif clock preset (0 subprocesses!)
    readonly property string resolvedSerifFont: {
        const installed = Qt.fontFamilies() || [];
        const map = {};
        for (let i = 0; i < installed.length; i++) {
            const nm = String(installed[i] || "").trim();
            if (nm) map[nm.toLowerCase()] = nm;
        }
        const cands = ["Playfair Display", "Nimbus Roman", "P052", "URW Bookman", "C059", "Georgia", "Liberation Serif", "Noto Serif", "DejaVu Serif", "serif"];
        for (let j = 0; j < cands.length; j++) {
            const hit = map[cands[j].toLowerCase()];
            if (hit) return hit;
        }
        return "serif";
    }

    // Best installed Rounded/Geometric sans font fallback for non-Canvas clock modes
    readonly property string resolvedRoundedFont: {
        const installed = Qt.fontFamilies() || [];
        const map = {};
        for (let i = 0; i < installed.length; i++) {
            const nm = String(installed[i] || "").trim();
            if (nm) map[nm.toLowerCase()] = nm;
        }
        const cands = ["Outfit", "Rubik", "Quicksand", "Nunito", "URW Gothic", "Inter Display", "Inter"];
        for (let j = 0; j < cands.length; j++) {
            const hit = map[cands[j].toLowerCase()];
            if (hit) return hit;
        }
        return Theme.fontUi;
    }

    // Map 0.0..1.0 weight slider cleanly to Qt Font.Weight enum
    function clockQtWeight(w) {
        const levels = [Font.Thin, Font.ExtraLight, Font.Light, Font.Normal, Font.Medium, Font.DemiBold, Font.Bold, Font.ExtraBold, Font.Black];
        const idx = Math.max(0, Math.min(levels.length - 1, Math.round(Math.max(0.0, Math.min(1.0, Number(w))) * (levels.length - 1))));
        return levels[idx];
    }

    // Installed display/editorial/serif/mono font families for Big Clock Font Picker (0 subprocesses!)
    readonly property var clockFontPresets: {
        const installed = Qt.fontFamilies() || [];
        const installedMap = {};
        for (let i = 0; i < installed.length; i++) {
            const nm = String(installed[i] || "").trim();
            if (nm) installedMap[nm.toLowerCase()] = nm;
        }
        const curated = [
            { label: "Inter Display", cands: ["Inter Display"] },
            { label: "Inter",         cands: ["Inter", "Inter Variable"] },
            { label: "Google Sans",   cands: ["Google Sans", "Google Sans Display", "Product Sans"] },
            { label: "Outfit",        cands: ["Outfit"] },
            { label: "Space Grotesk", cands: ["Space Grotesk"] },
            { label: "Jakarta",       cands: ["Plus Jakarta Sans"] },
            { label: "DM Sans",       cands: ["DM Sans"] },
            { label: "SF Pro",        cands: ["SF Pro Display"] },
            { label: "Geist",         cands: ["Geist"] },
            { label: "Bebas Neue",    cands: ["Bebas Neue"] },
            { label: "Oswald",        cands: ["Oswald"] },
            { label: "Playfair",      cands: ["Playfair Display"] },
            { label: "Narrow",        cands: ["Nimbus Sans Narrow"] },
            { label: "Gothic",        cands: ["URW Gothic"] },
            { label: "Bookman",       cands: ["URW Bookman"] },
            { label: "Roman",         cands: ["Nimbus Roman"] },
            { label: "Palatino",      cands: ["P052"] },
            { label: "Century",       cands: ["C059"] },
            { label: "Serif",         cands: ["Liberation Serif", "Noto Serif", "DejaVu Serif"] },
            { label: "Script",        cands: ["Z003"] },
            { label: "JetBrains",     cands: ["JetBrainsMono Nerd Font", "JetBrains Mono"] },
            { label: "FiraCode",      cands: ["FiraCode Nerd Font", "Fira Code"] },
            { label: "Iosevka",       cands: ["Iosevka Nerd Font", "Iosevka"] }
        ];
        const out = [{ id: "", label: "Auto" }];
        const seen = {};
        for (let j = 0; j < curated.length; j++) {
            const c = curated[j];
            for (let k = 0; k < c.cands.length; k++) {
                const hit = installedMap[c.cands[k].toLowerCase()];
                if (hit && !seen[hit.toLowerCase()]) {
                    seen[hit.toLowerCase()] = true;
                    out.push({ id: hit, label: c.label });
                    break;
                }
            }
        }
        return out;
    }

    readonly property var userKeybinds: {
        try {
            const arr = JSON.parse(userKeybindsAdapter.itemsJson || "[]");
            return Array.isArray(arr) ? arr : [];
        } catch (e) { return []; }
    }

    readonly property var userWindowRules: {
        try {
            const arr = JSON.parse(userRulesAdapter.itemsJson || "[]");
            return Array.isArray(arr) ? arr : [];
        } catch (e) { return []; }
    }

    readonly property var notifMutedApps: {
        return String(notifMutedAppsCsv || "")
            .split(",")
            .map(s => s.trim())
            .filter(s => s.length > 0);
    }

    function isNotifAppMuted(appName) {
        const needle = String(appName || "").trim().toLowerCase();
        if (!needle) return false;
        const list = notifMutedApps;
        for (let i = 0; i < list.length; i++) {
            if (list[i].toLowerCase() === needle) return true;
        }
        return false;
    }

    function toggleNotifMutedApp(appName) {
        const clean = String(appName || "").trim().replace(/,/g, "");
        if (!clean) return;
        const lower = clean.toLowerCase();
        const list = notifMutedApps.slice();
        const idx = list.findIndex(x => x.toLowerCase() === lower);
        if (idx >= 0) list.splice(idx, 1);
        else list.push(clean);
        notifMutedAppsCsv = list.join(",");
        stateFile.writeAdapter();
    }

    function sendTestNotification() {
        Quickshell.execDetached([
            "notify-send", "-a", "Kova Studio",
            I18n.t("notifTestTitle"),
            I18n.t("notifTestBody")
        ]);
    }

    readonly property var profilesList: {
        try {
            const arr = JSON.parse(profilesAdapter.itemsJson || "[]");
            return Array.isArray(arr) ? arr : [];
        } catch (e) {
            return [];
        }
    }
    property alias deviceType: stateAdapter.deviceType // "auto" | "desktop" | "laptop"
    property alias firstRunDone: stateAdapter.firstRunDone
    property alias barShowUpdates: stateAdapter.barShowUpdates
    property alias barShowBattery: stateAdapter.barShowBattery
    property alias ccShowBrightness: stateAdapter.ccShowBrightness
    property alias ccShowPowerProfiles: stateAdapter.ccShowPowerProfiles
    property alias recentColorsCsv: stateAdapter.recentColorsCsv
    property alias favoriteWallpapersJson: stateAdapter.favoriteWallpapersJson
    property alias monitorWallpapersJson: stateAdapter.monitorWallpapersJson

    readonly property var monitorWallpapers: {
        try {
            const obj = JSON.parse(monitorWallpapersJson || "{}");
            return (obj && typeof obj === "object") ? obj : {};
        } catch (e) {
            return {};
        }
    }

    function wallpaperForScreen(screenName) {
        if (screenName && monitorWallpapers && monitorWallpapers[screenName]) {
            return monitorWallpapers[screenName];
        }
        return currentWallpaper;
    }

    readonly property var favoriteWallpapers: {
        try {
            const arr = JSON.parse(favoriteWallpapersJson || "[]");
            return Array.isArray(arr) ? arr : [];
        } catch (e) {
            return [];
        }
    }

    function isFavoriteWallpaper(path) {
        return favoriteWallpapers.indexOf(path) >= 0;
    }

    function toggleFavoriteWallpaper(path) {
        if (!path) return;
        const list = favoriteWallpapers.slice();
        const idx = list.indexOf(path);
        if (idx >= 0) list.splice(idx, 1);
        else list.unshift(path);
        favoriteWallpapersJson = JSON.stringify(list);
        stateFile.writeAdapter();
    }

    readonly property var recentColors: {
        const raw = (recentColorsCsv || "").split(",").filter(c => /^#[0-9a-fA-F]{6}$/.test(c));
        return raw;
    }

    function addPickedColor(hex) {
        const clean = String(hex || "").trim().toUpperCase();
        if (!/^#[0-9A-F]{6}$/.test(clean)) return;
        const next = [clean].concat(recentColors.filter(c => c !== clean)).slice(0, 6);
        recentColorsCsv = next.join(",");
        stateFile.writeAdapter();
    }

    readonly property real animScale: {
        if (animSpeed === "instant") return 0.0;
        let base = 0.58; // snappy
        if (animSpeed === "smooth" || animSpeed === "relaxed") base = 0.95;
        else if (animSpeed === "bouncy") base = 0.86;
        else if (animSpeed === "minimal") base = 0.72;
        const mult = Math.max(0.4, Math.min(1.8, Number(animDurationScale || 1.0)));
        return Math.max(0.22, Math.min(2.0, base * mult));
    }
    readonly property int animEase: animSpeed === "bouncy"
        ? Easing.OutBack
        : (animSpeed === "minimal" ? Easing.OutQuad : Easing.OutExpo)
    function animMs(base) {
        if (animScale <= 0.001) return 0;
        return Math.max(30, Math.round(base * animScale));
    }

    // --- Kova Customizable Bar Module Slots (Left / Center / Right) ---
    readonly property var defaultBarLeft:   ["launcher", "workspaces", "stats"]
    readonly property var defaultBarCenter: ["island"]
    readonly property var defaultBarRight:  ["focus", "rec", "game", "updates", "tray", "controls"]

    function parseModuleList(rawJson, fallback) {
        try {
            const arr = JSON.parse(rawJson || "[]");
            if (Array.isArray(arr)) return arr.map(x => String(x));
        } catch (e) {}
        return fallback.slice();
    }

    readonly property var barLeftModules:   parseModuleList(barLeftModulesJson, defaultBarLeft)
    readonly property var barCenterModules: parseModuleList(barCenterModulesJson, defaultBarCenter)
    readonly property var barRightModules:  parseModuleList(barRightModulesJson, defaultBarRight)

    function _slotJsonKey(slot) {
        if (slot === "left") return "barLeftModulesJson";
        if (slot === "center") return "barCenterModulesJson";
        return "barRightModulesJson";
    }

    function _slotArray(slot) {
        if (slot === "left") return barLeftModules.slice();
        if (slot === "center") return barCenterModules.slice();
        return barRightModules.slice();
    }

    function moveBarModule(slot, index, delta) {
        const arr = _slotArray(slot);
        const nextIdx = index + delta;
        if (index < 0 || index >= arr.length || nextIdx < 0 || nextIdx >= arr.length) return;
        const item = arr.splice(index, 1)[0];
        arr.splice(nextIdx, 0, item);
        stateAdapter[_slotJsonKey(slot)] = JSON.stringify(arr);
        stateFile.writeAdapter();
    }

    function transferBarModule(fromSlot, index, toSlot) {
        if (fromSlot === toSlot) return;
        const src = _slotArray(fromSlot);
        if (index < 0 || index >= src.length) return;
        const item = src.splice(index, 1)[0];
        const dst = _slotArray(toSlot).filter(x => x !== item);
        dst.push(item);
        stateAdapter[_slotJsonKey(fromSlot)] = JSON.stringify(src);
        stateAdapter[_slotJsonKey(toSlot)] = JSON.stringify(dst);
        stateFile.writeAdapter();
    }

    function resetBarModules() {
        stateAdapter.barLeftModulesJson = JSON.stringify(defaultBarLeft);
        stateAdapter.barCenterModulesJson = JSON.stringify(defaultBarCenter);
        stateAdapter.barRightModulesJson = JSON.stringify(defaultBarRight);
        stateFile.writeAdapter();
    }

    // --- Kova Customizable Control Center Quick Actions ---
    readonly property var defaultCcActions: ["record", "capture", "wallpapers", "loupe"]
    readonly property var ccCustomActions: {
        try {
            const arr = JSON.parse(ccCustomActionsJson || "[]");
            if (Array.isArray(arr) && arr.length > 0) return arr.map(x => String(x));
        } catch (e) {}
        return defaultCcActions.slice();
    }

    function toggleCcCustomAction(actionId) {
        const id = String(actionId || "");
        if (!id) return;
        let arr = ccCustomActions.slice();
        const idx = arr.indexOf(id);
        if (idx >= 0) {
            if (arr.length <= 1) return; // keep at least 1 action
            arr.splice(idx, 1);
        } else {
            if (arr.length >= 6) arr.pop();
            arr.push(id);
        }
        stateAdapter.ccCustomActionsJson = JSON.stringify(arr);
        stateFile.writeAdapter();
    }

    function moveCcCustomAction(index, delta) {
        const arr = ccCustomActions.slice();
        const nextIdx = index + delta;
        if (index < 0 || index >= arr.length || nextIdx < 0 || nextIdx >= arr.length) return;
        const item = arr.splice(index, 1)[0];
        arr.splice(nextIdx, 0, item);
        stateAdapter.ccCustomActionsJson = JSON.stringify(arr);
        stateFile.writeAdapter();
    }

    function resetCcCustomActions() {
        stateAdapter.ccCustomActionsJson = JSON.stringify(defaultCcActions);
        stateFile.writeAdapter();
    }

    function runCcAction(actionId) {
        const id = String(actionId || "");
        closeControlCenterSmooth();
        if (id === "record") {
            Quickshell.execDetached([root.bin("qs-capture"), "record-toggle"]);
        } else if (id === "capture") {
            toggleCaptureHub();
        } else if (id === "wallpapers") {
            toggleWallpaperPicker();
        } else if (id === "loupe") {
            toggleOpticalLoupe();
        } else if (id === "picker") {
            Quickshell.execDetached([root.bin("qs-capture"), "color"]);
        } else if (id === "notes") {
            toggleNotes();
        } else if (id === "overview") {
            toggleOverview();
        } else if (id === "settings") {
            openSettingsTab(0);
        } else if (id === "lock") {
            lockScreen();
        } else if (id === "wheel") {
            togglePrismWheel();
        } else if (id === "terminal") {
            Quickshell.execDetached(["kitty"]);
        } else if (id === "cheatsheet") {
            toggleCheatSheet();
        }
    }

    property bool desktopEditMode: false
    property string studioEditTab: "desktop"
    property bool studioLockPreviewAuth: false
    property string selectedDesktopWidget: ""
    property bool desktopSnapGrid: true
    property var _desktopUndoStack: []
    property var _desktopRedoStack: []
    property var _desktopCancelSnapshot: null
    readonly property int desktopUndoCount: _desktopUndoStack ? _desktopUndoStack.length : 0
    readonly property int desktopRedoCount: _desktopRedoStack ? _desktopRedoStack.length : 0
    readonly property var desktopWidgetKeys: [
        "wClock", "wWeather", "wStats", "wMedia", "wCalendar",
        "wFocus", "wNotes", "wQuickLaunch",
        "wLyrics", "wVisualizer", "wPhoto", "wCountdown", "wWorldClock"
    ]
    readonly property int activeCustomWidgetCount: {
        const list = PluginManager.plugins || [];
        const map = customWidgetsMap;
        let n = 0;
        for (let i = 0; i < list.length; i++) {
            const p = list[i];
            if (p && map[p.id] && map[p.id].enabled) n++;
        }
        return n;
    }
    readonly property bool anyDesktopWidgetEnabled: (
        (desktopDepthClock && lockDepthEnabled && !liveWallEnabled)
        || wClock || wWeather || wStats || wMedia || wCalendar || wFocus || wNotes || wQuickLaunch
        || wLyrics || wVisualizer || wPhoto || wCountdown || wWorldClock
        || activeCustomWidgetCount > 0
    )
    readonly property int activeDesktopWidgetCount: {
        let n = 0;
        const keys = desktopWidgetKeys;
        for (let i = 0; i < keys.length; i++) {
            if (stateAdapter[keys[i]]) n++;
        }
        return n + activeCustomWidgetCount;
    }
    property alias dockMode: stateAdapter.dockMode             // "auto" | "autohide" | "always"
    property alias dockStyle: stateAdapter.dockStyle           // "auto" | "sculpted" | "floating"
    property alias dockAllMonitors: stateAdapter.dockAllMonitors
    property alias dockAppsJson: stateAdapter.dockAppsJson
    property alias dockIconSize: stateAdapter.dockIconSize
    property alias dockShowUtilities: stateAdapter.dockShowUtilities
    property alias dockShowRunningUnpinned: stateAdapter.dockShowRunningUnpinned
    property alias dockLivePreviews: stateAdapter.dockLivePreviews
    property alias ccShowWifi: stateAdapter.ccShowWifi
    property alias ccShowBt: stateAdapter.ccShowBt
    property alias ccShowGlass: stateAdapter.ccShowGlass
    property alias ccShowNight: stateAdapter.ccShowNight
    property alias ccShowDnd: stateAdapter.ccShowDnd
    property alias ccShowTheme: stateAdapter.ccShowTheme
    property alias ccShowVolume: stateAdapter.ccShowVolume
    property alias ccShowMic: stateAdapter.ccShowMic
    property alias ccShowMixerEq: stateAdapter.ccShowMixerEq
    property alias ccShowPalette: stateAdapter.ccShowPalette
    property alias ccShowFooter: stateAdapter.ccShowFooter
    property alias ccShowAlertsTab: stateAdapter.ccShowAlertsTab
    property alias ccShowClipTab: stateAdapter.ccShowClipTab
    property alias ccGridCols: stateAdapter.ccGridCols
    property alias ccTilesJson: stateAdapter.ccTilesJson

    readonly property var defaultCcTiles: [
        { id: "wifi",      span: 2 },
        { id: "bluetooth", span: 2 },
        { id: "frosted",   span: 1 },
        { id: "night",     span: 1 },
        { id: "dnd",       span: 1 },
        { id: "theme",     span: 1 },
        { id: "gamemode",  span: 1 },
        { id: "awake",     span: 1 },
        { id: "eq",        span: 1 },
        { id: "mic",       span: 1 }
    ]

    readonly property var ccTileCatalogIds: [
        "wifi", "bluetooth", "frosted", "night", "dnd", "theme",
        "gamemode", "awake", "eq", "mic", "livewall", "disks",
        "picker", "capture", "record", "wallpapers", "notes",
        "terminal", "files", "overview", "zen", "lock"
    ]

    readonly property var ccTiles: {
        try {
            if (ccTilesJson && ccTilesJson.trim().length > 0) {
                const arr = JSON.parse(ccTilesJson);
                if (Array.isArray(arr)) {
                    const filtered = arr
                        .filter(t => t && typeof t.id === "string" && ccTileCatalogIds.indexOf(t.id) >= 0)
                        .map(t => ({ id: t.id, span: Number(t.span) >= 2 ? 2 : 1 }));
                    if (filtered.length > 0) return filtered;
                }
            }
        } catch (e) {}
        return defaultCcTiles;
    }

    function saveCcTiles(list) {
        stateAdapter.ccTilesJson = JSON.stringify(list);
        stateFile.writeAdapter();
    }

    function addCcTile(id, span) {
        if (!id || ccTileCatalogIds.indexOf(id) < 0) return;
        const next = ccTiles.slice();
        for (let i = 0; i < next.length; i++) {
            if (next[i].id === id) return;
        }
        next.push({ id: id, span: (span >= 2) ? 2 : 1 });
        saveCcTiles(next);
    }

    function removeCcTile(idx) {
        const next = ccTiles.slice();
        if (idx < 0 || idx >= next.length || next.length <= 1) return;
        next.splice(idx, 1);
        saveCcTiles(next);
    }

    function moveCcTile(idx, delta) {
        const next = ccTiles.slice();
        const target = idx + delta;
        if (idx < 0 || idx >= next.length || target < 0 || target >= next.length) return;
        const tmp = next[idx];
        next[idx] = next[target];
        next[target] = tmp;
        saveCcTiles(next);
    }

    function toggleCcTileSpan(idx) {
        const next = ccTiles.slice();
        if (idx < 0 || idx >= next.length) return;
        next[idx] = { id: next[idx].id, span: next[idx].span >= 2 ? 1 : 2 };
        saveCcTiles(next);
    }

    function resetCcTiles() {
        stateAdapter.ccGridCols = 4;
        stateAdapter.ccTilesJson = "";
        stateFile.writeAdapter();
    }
    property alias barStyle: stateAdapter.barStyle             // "pills" | "crown" | "floating" | "attached" | "island"
    property alias ccStyle: stateAdapter.ccStyle               // "auto" | "standard" | "side"
    readonly property bool useSideControlCenter: ccStyle === "side" || (ccStyle === "auto" && barStyle === "island")
    property bool awakeMode: false
    property alias barPosition: stateAdapter.barPosition       // "top" | "bottom" | "left" | "right"
    property alias barHeight: stateAdapter.barHeight           // 34 .. 48
    property alias barCenterMode: stateAdapter.barCenterMode   // "island" | "workspaces"
    property alias barWorkspaceCount: stateAdapter.barWorkspaceCount
    property alias barShowLauncher: stateAdapter.barShowLauncher
    property alias barShowWorkspaces: stateAdapter.barShowWorkspaces
    property alias barShowCenter: stateAdapter.barShowCenter
    property alias barShowTray: stateAdapter.barShowTray
    property alias barShowNetBt: stateAdapter.barShowNetBt
    property alias barShowVolume: stateAdapter.barShowVolume
    property alias barShowNotif: stateAdapter.barShowNotif
    property alias barShowWallBtn: stateAdapter.barShowWallBtn
    property alias barShowThemeBtn: stateAdapter.barShowThemeBtn
    property alias checkKovaUpdates: stateAdapter.checkKovaUpdates
    property alias showBarStats: stateAdapter.showBarStats
    property alias showBarLyrics: stateAdapter.showBarLyrics
    property alias launcherIconStyle: stateAdapter.launcherIconStyle
    property alias lyricsGlow: stateAdapter.lyricsGlow
    property alias lyricsRefreshRate: stateAdapter.lyricsRefreshRate
    property alias showClockSeconds: stateAdapter.showClockSeconds
    property alias use12hClock: stateAdapter.use12hClock
    property alias showDesktopWidgets: stateAdapter.showDesktopWidgets
    property alias prismWheelEnabled: stateAdapter.prismWheelEnabled
    property alias opticalLoupeEnabled: stateAdapter.opticalLoupeEnabled
    property alias audioReactiveGlass: stateAdapter.audioReactiveGlass
    property alias desktopWidgetsAllMonitors: stateAdapter.desktopWidgetsAllMonitors
    property alias wClock: stateAdapter.wClock
    property alias wClockX: stateAdapter.wClockX
    property alias wClockY: stateAdapter.wClockY
    property alias wWeather: stateAdapter.wWeather
    property alias wWeatherX: stateAdapter.wWeatherX
    property alias wWeatherY: stateAdapter.wWeatherY
    property alias wStats: stateAdapter.wStats
    property alias wStatsX: stateAdapter.wStatsX
    property alias wStatsY: stateAdapter.wStatsY
    property alias wMedia: stateAdapter.wMedia
    property alias wMediaX: stateAdapter.wMediaX
    property alias wMediaY: stateAdapter.wMediaY
    property alias wCalendar: stateAdapter.wCalendar
    property alias wCalendarX: stateAdapter.wCalendarX
    property alias wCalendarY: stateAdapter.wCalendarY
    property alias wFocus: stateAdapter.wFocus
    property alias wFocusX: stateAdapter.wFocusX
    property alias wFocusY: stateAdapter.wFocusY
    property alias wNotes: stateAdapter.wNotes
    property alias wNotesX: stateAdapter.wNotesX
    property alias wNotesY: stateAdapter.wNotesY
    property alias wQuickLaunch: stateAdapter.wQuickLaunch
    property alias wQuickLaunchX: stateAdapter.wQuickLaunchX
    property alias wQuickLaunchY: stateAdapter.wQuickLaunchY
    property alias wLyrics: stateAdapter.wLyrics
    property alias wLyricsX: stateAdapter.wLyricsX
    property alias wLyricsY: stateAdapter.wLyricsY
    property alias wVisualizer: stateAdapter.wVisualizer
    property alias wVisualizerX: stateAdapter.wVisualizerX
    property alias wVisualizerY: stateAdapter.wVisualizerY
    property alias wPhoto: stateAdapter.wPhoto
    property alias wPhotoX: stateAdapter.wPhotoX
    property alias wPhotoY: stateAdapter.wPhotoY
    property alias wPhotoPath: stateAdapter.wPhotoPath
    property alias wCountdown: stateAdapter.wCountdown
    property alias wCountdownX: stateAdapter.wCountdownX
    property alias wCountdownY: stateAdapter.wCountdownY
    property alias wCountdownTitle: stateAdapter.wCountdownTitle
    property alias wCountdownDate: stateAdapter.wCountdownDate
    property alias wWorldClock: stateAdapter.wWorldClock
    property alias wWorldClockX: stateAdapter.wWorldClockX
    property alias wWorldClockY: stateAdapter.wWorldClockY
    property alias wWorldClockZonesCsv: stateAdapter.wWorldClockZonesCsv
    property alias widgetScalesJson: stateAdapter.widgetScalesJson
    property alias widgetShapesJson: stateAdapter.widgetShapesJson
    property alias widgetOpacitiesJson: stateAdapter.widgetOpacitiesJson
    property alias widgetLocksJson: stateAdapter.widgetLocksJson
    property alias customWidgetsJson: stateAdapter.customWidgetsJson

    readonly property var customWidgetsMap: {
        try {
            const o = JSON.parse(customWidgetsJson || "{}");
            return (o && typeof o === "object") ? o : ({});
        } catch (e) { return ({}); }
    }

    function isPluginWidgetKey(key) {
        return String(key || "").indexOf("plugin:") === 0;
    }

    function pluginIdFromKey(key) {
        const s = String(key || "");
        return s.indexOf("plugin:") === 0 ? s.slice(7) : s;
    }

    function customWidgetEntry(idOrKey) {
        const id = pluginIdFromKey(idOrKey);
        const cur = customWidgetsMap[id];
        return (cur && typeof cur === "object") ? cur : ({ enabled: false, x: 0.50, y: 0.50 });
    }

    function isWidgetEnabled(key) {
        if (!key) return false;
        if (isPluginWidgetKey(key)) return !!customWidgetEntry(key).enabled;
        return !!stateAdapter[key];
    }

    function widgetPosX(key) {
        if (!key) return 0.50;
        if (isPluginWidgetKey(key)) {
            const v = Number(customWidgetEntry(key).x);
            return isFinite(v) ? Math.max(0.0, Math.min(1.0, v)) : 0.50;
        }
        return Number(stateAdapter[key + "X"] || 0);
    }

    function widgetPosY(key) {
        if (!key) return 0.50;
        if (isPluginWidgetKey(key)) {
            const v = Number(customWidgetEntry(key).y);
            return isFinite(v) ? Math.max(0.0, Math.min(1.0, v)) : 0.50;
        }
        return Number(stateAdapter[key + "Y"] || 0);
    }

    readonly property var widgetScales: {
        try {
            const o = JSON.parse(widgetScalesJson || "{}");
            return (o && typeof o === "object" && !Array.isArray(o)) ? o : ({});
        } catch (e) { return ({}); }
    }

    readonly property var widgetShapes: {
        try {
            const o = JSON.parse(widgetShapesJson || "{}");
            return (o && typeof o === "object" && !Array.isArray(o)) ? o : ({});
        } catch (e) { return ({}); }
    }

    readonly property var widgetOpacities: {
        try {
            const o = JSON.parse(widgetOpacitiesJson || "{}");
            return (o && typeof o === "object" && !Array.isArray(o)) ? o : ({});
        } catch (e) { return ({}); }
    }

    readonly property var widgetLocks: {
        try {
            const o = JSON.parse(widgetLocksJson || "{}");
            return (o && typeof o === "object" && !Array.isArray(o)) ? o : ({});
        } catch (e) { return ({}); }
    }

    function widgetScale(key) {
        const v = Number(widgetScales[key]);
        if (isNaN(v) || v <= 0) return 1.0;
        return Math.max(0.70, Math.min(1.65, v));
    }

    function widgetShape(key) {
        const s = String(widgetShapes[key] || "default");
        if (s === "pill" || s === "scallop" || s === "frameless") return s;
        return "default";
    }

    function widgetBgOpacity(key) {
        if (widgetOpacities[key] === undefined) return -1.0;
        const v = Number(widgetOpacities[key]);
        if (isNaN(v)) return -1.0;
        return Math.max(0.0, Math.min(1.0, v));
    }

    function widgetLocked(key) {
        return !!widgetLocks[key];
    }

    property alias weatherCity: stateAdapter.weatherCity
    property alias weatherLat: stateAdapter.weatherLat
    property alias weatherLon: stateAdapter.weatherLon

    // 10-Band PipeWire Equalizer state (with per-device auto-profiles & JSON presets)
    property alias eqEnabled: stateAdapter.eqEnabled
    property alias eqPreset: stateAdapter.eqPreset
    property alias eqBandsCsv: stateAdapter.eqBandsCsv
    property alias eqAutoProfile: stateAdapter.eqAutoProfile
    property alias eqDeviceProfilesJson: stateAdapter.eqDeviceProfilesJson
    property alias eqCustomPresetsJson: stateAdapter.eqCustomPresetsJson
    property string eqStatusMessage: ""
    property bool eqStatusError: false

    readonly property var eqDeviceProfiles: {
        try {
            const o = JSON.parse(eqDeviceProfilesJson || "{}");
            return (o && typeof o === "object" && !Array.isArray(o)) ? o : ({});
        } catch (e) { return ({}); }
    }

    readonly property var eqCustomPresets: {
        try {
            const arr = JSON.parse(eqCustomPresetsJson || "[]");
            return Array.isArray(arr) ? arr : [];
        } catch (e) { return []; }
    }
    property alias recentSymbolsCsv: stateAdapter.recentSymbolsCsv
    property alias slideshowEnabled: stateAdapter.slideshowEnabled
    property alias slideshowMinutes: stateAdapter.slideshowMinutes
    property alias wallpaperTransition: stateAdapter.wallpaperTransition
    property alias wallpaperTransitionDuration: stateAdapter.wallpaperTransitionDuration
    property alias wallpaperTransitionFps: stateAdapter.wallpaperTransitionFps
    property alias wallpaperTransitionAngle: stateAdapter.wallpaperTransitionAngle
    property alias wallpaperTransitionPos: stateAdapter.wallpaperTransitionPos
    property alias liveWallEnabled: stateAdapter.liveWallEnabled
    property alias liveWallSource: stateAdapter.liveWallSource
    property alias liveWallKind: stateAdapter.liveWallKind
    property alias liveWallTitle: stateAdapter.liveWallTitle
    property alias liveWallOutput: stateAdapter.liveWallOutput
    property alias liveWallMuted: stateAdapter.liveWallMuted
    property alias liveWallFps: stateAdapter.liveWallFps
    property alias liveWallAutoPause: stateAdapter.liveWallAutoPause
    property alias liveWallPauseOnBattery: stateAdapter.liveWallPauseOnBattery
    property alias liveWallExtraDirs: stateAdapter.liveWallExtraDirs
    property alias liveWallSat: stateAdapter.liveWallSat
    property alias liveWallHue: stateAdapter.liveWallHue
    property alias liveWallBright: stateAdapter.liveWallBright
    readonly property bool hasWallColorGrading: liveWallSat !== 0 || liveWallHue !== 0 || liveWallBright !== 0
    property alias screenShader: stateAdapter.screenShader
    property alias screenShaderStrength: stateAdapter.screenShaderStrength
    property alias calBrightness: stateAdapter.calBrightness
    property alias calContrast: stateAdapter.calContrast
    property alias calGamma: stateAdapter.calGamma
    property alias calVibrance: stateAdapter.calVibrance
    property alias calRed: stateAdapter.calRed
    property alias calGreen: stateAdapter.calGreen
    property alias calBlue: stateAdapter.calBlue
    property alias routineSolarSchedule: stateAdapter.routineSolarSchedule
    property alias routineGameAutoEq: stateAdapter.routineGameAutoEq
    property alias routineGameAutoVibrance: stateAdapter.routineGameAutoVibrance
    property alias routineGameClassesCsv: stateAdapter.routineGameClassesCsv
    property alias routineBatteryEco: stateAdapter.routineBatteryEco
    property bool liveWallPaused: false
    property string _lastSolarPhase: ""
    property var _preGameEqSnap: null
    property var _preGameShaderSnap: null
    property bool _batteryEcoActive: false
    property var _preBatterySnap: null
    property alias autoThemeSchedule: stateAdapter.autoThemeSchedule
    property alias autoNightLight: stateAdapter.autoNightLight
    function _findInstalledApp(candidates, fallbackEntry) {
        for (let i = 0; i < candidates.length; i++) {
            const c = candidates[i];
            const de = DesktopEntries.byId(c.id);
            if (de) {
                const rawCmd = (de.command && de.command.length > 0) ? [...de.command] : c.cmd;
                const execCmd = de.runInTerminal ? ["kitty", "-e"].concat(rawCmd) : rawCmd;
                return {
                    id: de.id || c.id,
                    name: de.name || c.name,
                    match: String(de.startupClass || c.match || c.id).toLowerCase().replace(/\.desktop$/, ""),
                    icon: de.icon || c.icon,
                    fallback: c.fallback,
                    cmd: execCmd,
                    customCmd: false
                };
            }
        }
        return fallbackEntry || null;
    }

    readonly property var defaultDockApps: {
        // Trigger reactive re-evaluation when DesktopEntries populates
        const _apps = DesktopEntries.applications ? DesktopEntries.applications.values : [];
        const _count = _apps ? _apps.length : 0;
        const list = [];

        // 1. Web Browser
        const browser = _findInstalledApp([
            { id: "firefox",         name: "Firefox",  match: "firefox",   icon: "firefox",       fallback: "󰈹", cmd: ["firefox"] },
            { id: "zen",             name: "Zen",      match: "zen",       icon: "zen-browser",   fallback: "󰖟", cmd: ["zen-browser"] },
            { id: "zen-browser",     name: "Zen",      match: "zen",       icon: "zen-browser",   fallback: "󰖟", cmd: ["zen-browser"] },
            { id: "brave-browser",   name: "Brave",    match: "brave",     icon: "brave-desktop", fallback: "󰖟", cmd: ["brave"] },
            { id: "chromium",        name: "Chromium", match: "chromium",  icon: "chromium",      fallback: "󰊯", cmd: ["chromium"] },
            { id: "google-chrome",   name: "Chrome",   match: "chrome",    icon: "google-chrome", fallback: "󰊯", cmd: ["google-chrome-stable"] },
            { id: "librewolf",       name: "LibreWolf",match: "librewolf", icon: "librewolf",     fallback: "󰈹", cmd: ["librewolf"] }
        ], { id: "firefox", name: "Firefox", match: "firefox", icon: "firefox", fallback: "󰈹", cmd: ["firefox"], customCmd: false });
        if (browser) list.push(browser);

        // 2. File Manager
        const files = _findInstalledApp([
            { id: "nemo",               name: "Files",   match: "nemo",     icon: "nemo",                fallback: "󰉋", cmd: ["nemo"] },
            { id: "org.gnome.Nautilus", name: "Files",   match: "nautilus", icon: "org.gnome.Nautilus",  fallback: "󰉋", cmd: ["nautilus"] },
            { id: "org.kde.dolphin",    name: "Dolphin", match: "dolphin",  icon: "system-file-manager", fallback: "󰉋", cmd: ["dolphin"] },
            { id: "thunar",             name: "Files",   match: "thunar",   icon: "thunar",              fallback: "󰉋", cmd: ["thunar"] },
            { id: "pcmanfm",            name: "Files",   match: "pcmanfm",  icon: "system-file-manager", fallback: "󰉋", cmd: ["pcmanfm"] },
            { id: "pcmanfm-qt",         name: "Files",   match: "pcmanfm",  icon: "system-file-manager", fallback: "󰉋", cmd: ["pcmanfm-qt"] }
        ], null);
        if (files) list.push(files);

        // 3. Terminal
        const term = _findInstalledApp([
            { id: "kitty",                 name: "Terminal", match: "kitty",     icon: "kitty",     fallback: "󰆍", cmd: ["kitty"] },
            { id: "com.mitchellh.ghostty", name: "Ghostty",  match: "ghostty",   icon: "ghostty",   fallback: "󰆍", cmd: ["ghostty"] },
            { id: "Alacritty",             name: "Terminal", match: "alacritty", icon: "Alacritty", fallback: "󰆍", cmd: ["alacritty"] },
            { id: "foot",                  name: "Terminal", match: "foot",      icon: "foot",      fallback: "󰆍", cmd: ["foot"] }
        ], { id: "kitty", name: "Terminal", match: "kitty", icon: "kitty", fallback: "󰆍", cmd: ["kitty"], customCmd: false });
        if (term) list.push(term);

        // 4. Editor / IDE (only if installed, else Neovim fallback)
        const editor = _findInstalledApp([
            { id: "code",                  name: "VS Code",  match: "code",        icon: "visual-studio-code", fallback: "󰨞", cmd: ["code"] },
            { id: "codium",                name: "VSCodium", match: "codium",      icon: "vscodium",           fallback: "󰨞", cmd: ["codium"] },
            { id: "dev.zed.Zed",           name: "Zed",      match: "zed",         icon: "zed",                fallback: "󰨞", cmd: ["zeditor"] },
            { id: "org.gnome.TextEditor",  name: "Notes",    match: "text-editor", icon: "org.gnome.TextEditor", fallback: "󰷈", cmd: ["gnome-text-editor"] },
            { id: "org.kde.kate",          name: "Kate",     match: "kate",        icon: "kate",               fallback: "󰷈", cmd: ["kate"] }
        ], { id: "nvim-term", name: "Neovim", match: "nvim", icon: "nvim", fallback: "󰕷", cmd: ["kitty", "-e", "nvim"], customCmd: true });
        if (editor) list.push(editor);

        // 5. Music (optional: only pin if installed)
        const music = _findInstalledApp([
            { id: "spotify",            name: "Spotify", match: "spotify", icon: "spotify", fallback: "󰓇", cmd: ["spotify"] },
            { id: "spotify-launcher",   name: "Spotify", match: "spotify", icon: "spotify", fallback: "󰓇", cmd: ["spotify-launcher"] },
            { id: "com.spotify.Client", name: "Spotify", match: "spotify", icon: "spotify", fallback: "󰓇", cmd: ["flatpak", "run", "com.spotify.Client"] }
        ], null);
        if (music) list.push(music);

        // 6. Chat (optional: only pin if installed)
        const chat = _findInstalledApp([
            { id: "discord",         name: "Discord", match: "discord", icon: "discord", fallback: "󰙯", cmd: ["discord"] },
            { id: "vesktop",         name: "Vesktop", match: "vesktop", icon: "vesktop", fallback: "󰙯", cmd: ["vesktop"] },
            { id: "equibop",         name: "Equibop", match: "equibop", icon: "equibop", fallback: "󰙯", cmd: ["equibop"] }
        ], null);
        if (chat) list.push(chat);

        return _count >= 0 ? list : list;
    }

    readonly property var dockApps: {
        if (!dockAppsJson || dockAppsJson.trim().length === 0) return defaultDockApps;
        try {
            const parsed = JSON.parse(dockAppsJson);
            if (Array.isArray(parsed)) return parsed;
        } catch (e) {}
        return defaultDockApps;
    }

    function saveDockApps(list) {
        dockAppsJson = JSON.stringify(list);
        stateFile.writeAdapter();
    }

    function isAppPinned(desktopId) {
        if (!desktopId) return false;
        const target = String(desktopId).toLowerCase();
        const list = dockApps;
        for (let i = 0; i < list.length; i++) {
            const it = list[i];
            if (it && String(it.id || "").toLowerCase() === target) return true;
        }
        return false;
    }

    function pinDockApp(app) {
        if (!app || !app.name) return;
        const aid = String(app.id || app.name);
        if (isAppPinned(aid)) return;
        const rawCmd = (app.command && app.command.length > 0) ? [...app.command] : [aid];
        const execCmd = app.runInTerminal ? ["kitty", "-e"].concat(rawCmd) : rawCmd;
        const matchKey = String(app.startupClass || app.id || app.name).toLowerCase().replace(/\.desktop$/, "");
        const next = dockApps.slice();
        next.push({
            id: aid,
            name: app.name,
            match: matchKey,
            icon: app.icon || "",
            fallback: "󰀻",
            cmd: execCmd,
            customCmd: false
        });
        saveDockApps(next);
    }

    function unpinDockApp(idx) {
        const list = dockApps.slice();
        if (idx < 0 || idx >= list.length) return;
        list.splice(idx, 1);
        saveDockApps(list);
    }

    function pinRunningAppToDock(entry) {
        if (!entry || !entry.name) return;
        const mKey = String(entry.match || entry.id || entry.name).toLowerCase();
        const list = dockApps.slice();
        for (let i = 0; i < list.length; i++) {
            const it = list[i];
            if (!it) continue;
            if ((entry.id && String(it.id || "").toLowerCase() === String(entry.id).toLowerCase())
                || String(it.match || "").toLowerCase() === mKey) {
                return;
            }
        }
        list.push({
            id: entry.id || mKey,
            name: entry.name,
            match: mKey,
            icon: entry.icon || "",
            fallback: entry.fallback || "󰀻",
            cmd: (entry.cmd && entry.cmd.length > 0) ? entry.cmd : [mKey],
            customCmd: !!entry.customCmd
        });
        saveDockApps(list);
        showStatusOsd("󰐃", I18n.t("dockPinnedOsd"), entry.name, true);
    }

    function unpinDockAppByMatch(matchOrId) {
        if (!matchOrId) return;
        const key = String(matchOrId).toLowerCase();
        const list = dockApps.slice();
        for (let i = 0; i < list.length; i++) {
            const it = list[i];
            if (!it) continue;
            if (String(it.match || "").toLowerCase() === key || String(it.id || "").toLowerCase() === key) {
                const nm = it.name || key;
                list.splice(i, 1);
                saveDockApps(list);
                showStatusOsd("󰐄", I18n.t("dockUnpinnedOsd"), nm, false);
                return;
            }
        }
    }

    function moveDockApp(idx, delta) {
        const list = dockApps.slice();
        const target = idx + delta;
        if (idx < 0 || idx >= list.length || target < 0 || target >= list.length) return;
        const tmp = list[idx];
        list[idx] = list[target];
        list[target] = tmp;
        saveDockApps(list);
    }

    function resetDockApps() {
        dockAppsJson = "";
        dockStyle = "auto";
        dockIconSize = 42;
        dockShowUtilities = true;
        dockShowRunningUnpinned = true;
        dockLivePreviews = true;
        stateFile.writeAdapter();
    }

    function resetControlCenter() {
        ccShowWifi = true;
        ccShowBt = true;
        ccShowGlass = true;
        ccShowNight = true;
        ccShowDnd = true;
        ccShowTheme = true;
        ccShowVolume = true;
        ccShowMic = true;
        ccShowMixerEq = true;
        ccShowPalette = true;
        ccShowFooter = true;
        ccShowAlertsTab = true;
        ccShowClipTab = true;
        stateFile.writeAdapter();
    }

    readonly property var recentSymbols: {
        const raw = (recentSymbolsCsv || "").split("\u001f").filter(s => s.length > 0);
        return raw;
    }
    readonly property var eqBands: {
        const raw = (eqBandsCsv || "0,0,0,0,0,0,0,0,0,0").split(",");
        const out = [];
        for (let i = 0; i < 10; i++) {
            const v = parseFloat(raw[i]);
            out.push(isNaN(v) ? 0.0 : Math.max(-12.0, Math.min(12.0, v)));
        }
        return out;
    }

    function closeModals() {
        wallpaperPickerOpen = false;
        launcherOpen = false;
        clipboardOpen = false;
        powerMenuOpen = false;
        cheatSheetOpen = false;
        aboutOpen = false;
        closeSettingsSmooth();
        closeDisksSmooth();
        overviewOpen = false;
        captureHubOpen = false;
        notesOpen = false;
        welcomeOpen = false;
        dashboardOpen = false;
        ambientOpen = false;
        gameBarOpen = false;
        altTabOpen = false;
        desktopMenuOpen = false;
        _prismWheelRequested = false;
        if (prismCursorProc.running) prismCursorProc.running = false;
        prismWheelOpen = false;
        _loupeRequested = false;
        loupeDelayTimer.stop();
        if (opticalLoupeOpen || loupeSnapProc.running) closeOpticalLoupe();
    }

    function closeSysMonSmooth() {
        if (!sysMonVisible) return;
        sysMonOpen = false;
        sysMonCloseTimer.restart();
    }

    function toggleSysMon() {
        activeScreen = Compositor.focusedMonitorName;
        closeControlCenterSmooth();
        closeMediaSmooth();
        closeAudioSmooth();
        closeModals();
        if (!sysMonOpen) {
            sysMonCloseTimer.stop();
            sysMonVisible = true;
            sysMonOpen = true;
        } else {
            closeSysMonSmooth();
        }
    }

    function openDesktopMenu(screenName, mx, my) {
        closeAll();
        desktopMenuScreen = screenName || "";
        desktopMenuX = mx;
        desktopMenuY = my;
        desktopMenuOpen = true;
    }

    function closeDesktopMenu() {
        desktopMenuOpen = false;
    }

    function showCapturePreview(filePath) {
        if (!filePath || String(filePath).trim().length === 0) return;
        lastCaptureScreen = Compositor.focusedMonitorName;
        lastCapturePath = String(filePath).trim();
    }

    function dismissCapturePreview() {
        lastCapturePath = "";
    }

    function pinCapture(filePath, w, h) {
        const clean = String(filePath || "").trim();
        if (clean.length === 0) return;
        pinnedCaptureScreen = Compositor.focusedMonitorName;
        pinnedCaptureW = Math.max(0, Math.round(Number(w) || 0));
        pinnedCaptureH = Math.max(0, Math.round(Number(h) || 0));
        pinnedCapturePath = clean;
        pinnedCaptureRev += 1;
    }

    function unpinCapture() {
        pinnedCapturePath = "";
        pinnedCaptureW = 0;
        pinnedCaptureH = 0;
    }

    function altTabStep(delta) {
        if (!altTabOpen) {
            activeScreen = Compositor.focusedMonitorName;
            closeControlCenterSmooth();
            closeMediaSmooth();
            closeAudioSmooth();
            closeSysMonSmooth();
            closeModals();
            altTabSelected = delta >= 0 ? 1 : -1;
            altTabOpen = true;
        } else {
            altTabSelected = altTabSelected + delta;
        }
        altTabTick += 1;
    }

    function altTabNext() { altTabStep(1); }
    function altTabPrev() { altTabStep(-1); }

    signal altTabCommitRequested()
    function altTabConfirm() {
        if (altTabOpen) altTabCommitRequested();
    }

    function toggleControlCenter() { openControlCenterTab(0); }
    function toggleNotifications() { openControlCenterTab(1); }
    function toggleClipboard() {
        const was = clipboardOpen;
        closeAll();
        if (!was) {
            activeScreen = Compositor.focusedMonitorName;
            clipboardOpen = true;
            refreshClipboard();
        }
    }
    function toggleEmojiPicker()   {
        if (controlCenterOpen && controlCenterTab === 2 && clipSubTab === 1) {
            closeControlCenterSmooth();
            return;
        }
        clipSubTab = 1;
        activeScreen = Compositor.focusedMonitorName;
        closeModals();
        closeMediaSmooth();
        closeAudioSmooth();
        closeSysMonSmooth();
        controlCenterTab = 2;
        ccCloseTimer.stop();
        controlCenterVisible = true;
        controlCenterOpen = true;
    }

    function openFocusPopup() {
        activeScreen = Compositor.focusedMonitorName;
        closeControlCenterSmooth();
        closeAudioSmooth();
        closeSysMonSmooth();
        closeModals();
        if (mediaPopupOpen && mediaTab === 2) {
            closeMediaSmooth();
        } else {
            mediaTab = 2;
            mediaCloseTimer.stop();
            mediaPopupVisible = true;
            mediaPopupOpen = true;
        }
    }

    function openWeatherPopup() {
        activeScreen = Compositor.focusedMonitorName;
        closeControlCenterSmooth();
        closeAudioSmooth();
        closeSysMonSmooth();
        closeModals();
        if (mediaPopupOpen && mediaTab === 3) {
            closeMediaSmooth();
        } else {
            mediaTab = 3;
            mediaCloseTimer.stop();
            mediaPopupVisible = true;
            mediaPopupOpen = true;
        }
    }

    function copySymbol(sym) {
        if (!sym) return;
        Quickshell.execDetached(["wl-copy", sym]);
        const next = [sym].concat(recentSymbols.filter(s => s !== sym)).slice(0, 12);
        recentSymbolsCsv = next.join("\u001f");
        stateFile.writeAdapter();
    }

    function openControlCenterTab(tabIdx) {
        activeScreen = Compositor.focusedMonitorName;
        closeModals();
        closeMediaSmooth();
        closeAudioSmooth();
        closeSysMonSmooth();
        if (controlCenterOpen && controlCenterTab === tabIdx) {
            closeControlCenterSmooth();
        } else {
            controlCenterTab = tabIdx;
            if (tabIdx === 1) NotificationService.markAllRead();
            if (tabIdx === 2) refreshClipboard();
            ccCloseTimer.stop();
            controlCenterVisible = true;
            controlCenterOpen = true;
        }
    }

    function closeControlCenterSmooth() {
        if (!controlCenterVisible) return;
        controlCenterOpen = false;
        ccCloseTimer.restart();
    }

    function toggleWallpaperPicker() {
        activeScreen = Compositor.focusedMonitorName;
        closeControlCenterSmooth();
        closeMediaSmooth();
        closeAudioSmooth();
        const next = !wallpaperPickerOpen;
        closeModals();
        wallpaperPickerOpen = next;
        if (wallpaperPickerOpen) refreshWallpapers();
    }

    property Timer launcherReopenTimer: Timer {
        interval: 35
        repeat: false
        onTriggered: {
            if (!root.lockScreenOpen && !root.lockTransitioning) {
                root.launcherOpen = true;
            }
        }
    }

    function reopenLauncher() {
        launcherOpen = false;
        launcherReopenTimer.restart();
    }

    function toggleLauncher() {
        activeScreen = Compositor.focusedMonitorName;
        closeControlCenterSmooth();
        closeMediaSmooth();
        closeAudioSmooth();
        const next = !launcherOpen;
        closeModals();
        launcherOpen = next;
    }

    function togglePowerMenu() {
        activeScreen = Compositor.focusedMonitorName;
        closeControlCenterSmooth();
        closeMediaSmooth();
        closeAudioSmooth();
        const next = !powerMenuOpen;
        closeModals();
        powerMenuOpen = next;
    }

    function toggleGameBar() {
        if (lockScreenOpen) return;
        activeScreen = Compositor.focusedMonitorName;
        closeControlCenterSmooth();
        closeMediaSmooth();
        closeAudioSmooth();
        closeSysMonSmooth();
        const next = !gameBarOpen;
        closeModals();
        gameBarOpen = next;
    }

    function toggleCheatSheet() {
        activeScreen = Compositor.focusedMonitorName;
        closeControlCenterSmooth();
        closeMediaSmooth();
        closeAudioSmooth();
        const next = !cheatSheetOpen;
        closeModals();
        cheatSheetOpen = next;
    }

    function toggleAbout() {
        activeScreen = Compositor.focusedMonitorName;
        closeControlCenterSmooth();
        closeMediaSmooth();
        closeAudioSmooth();
        const next = !aboutOpen;
        closeModals();
        aboutOpen = next;
    }

    function closeSettingsSmooth() {
        if (!settingsVisible) {
            settingsOpen = false;
            return;
        }
        settingsOpen = false;
        settingsCloseTimer.restart();
    }

    function closeDisksSmooth() {
        if (!disksVisible) {
            disksOpen = false;
            return;
        }
        disksOpen = false;
        disksCloseTimer.restart();
    }

    function toggleDisks() {
        activeScreen = Compositor.focusedMonitorName;
        closeControlCenterSmooth();
        closeMediaSmooth();
        closeAudioSmooth();
        closeSysMonSmooth();
        if (disksOpen) {
            closeDisksSmooth();
        } else {
            closeModals();
            disksCloseTimer.stop();
            disksVisible = true;
            disksOpen = true;
        }
    }

    function openSettingsTab(tabIdx) {
        activeScreen = Compositor.focusedMonitorName;
        closeControlCenterSmooth();
        closeMediaSmooth();
        closeAudioSmooth();
        closeSysMonSmooth();
        if (tabIdx !== undefined && tabIdx >= -1) settingsTab = tabIdx;
        closeModals();
        settingsCloseTimer.stop();
        settingsVisible = true;
        settingsOpen = true;
    }

    function toggleSettings(tabIdx) {
        activeScreen = Compositor.focusedMonitorName;
        closeControlCenterSmooth();
        closeMediaSmooth();
        closeAudioSmooth();
        closeSysMonSmooth();
        if (tabIdx !== undefined && tabIdx >= -1) settingsTab = tabIdx;
        if (settingsOpen) {
            closeSettingsSmooth();
        } else {
            closeModals();
            settingsCloseTimer.stop();
            settingsVisible = true;
            settingsOpen = true;
        }
    }

    function toggleOverview() {
        activeScreen = Compositor.focusedMonitorName;
        closeControlCenterSmooth();
        closeMediaSmooth();
        closeAudioSmooth();
        const next = !overviewOpen;
        closeModals();
        overviewOpen = next;
    }

    function toggleCaptureHub() {
        activeScreen = Compositor.focusedMonitorName;
        closeControlCenterSmooth();
        closeMediaSmooth();
        closeAudioSmooth();
        const next = !captureHubOpen;
        closeModals();
        captureHubOpen = next;
    }

    function toggleNotes() {
        activeScreen = Compositor.focusedMonitorName;
        closeControlCenterSmooth();
        closeMediaSmooth();
        closeAudioSmooth();
        const next = !notesOpen;
        closeModals();
        notesOpen = next;
    }

    function toggleDashboard() {
        activeScreen = Compositor.focusedMonitorName;
        closeControlCenterSmooth();
        closeMediaSmooth();
        closeAudioSmooth();
        closeSysMonSmooth();
        const next = !dashboardOpen;
        closeModals();
        dashboardOpen = next;
    }

    function toggleAmbient() {
        activeScreen = Compositor.focusedMonitorName;
        closeControlCenterSmooth();
        closeMediaSmooth();
        closeAudioSmooth();
        closeSysMonSmooth();
        const next = !ambientOpen;
        closeModals();
        ambientOpen = next;
    }

    function closeAmbient() {
        ambientOpen = false;
    }

    function cycleLyricsRefreshRate() {
        const order = ["auto", "15", "30", "60"];
        const cur = String(stateAdapter.lyricsRefreshRate || "auto");
        const idx = order.indexOf(cur);
        const next = order[(idx + 1) % order.length];
        stateAdapter.lyricsRefreshRate = next;
        stateFile.writeAdapter();
    }

    function requestDepthMask(force) {
        if (!stateAdapter.lockDepthEnabled) {
            depthGenDebounce.stop();
            if (depthGenProc.running) depthGenProc.running = false;
            lockDepthGenerating = false;
            return;
        }
        const wp = String(stateAdapter.wallpaper || "").trim();
        if (!wp) {
            lockDepthMaskPath = "";
            lockDepthMaskWallpaper = "";
            lockDepthGenerating = false;
            return;
        }
        if (force) {
            _lockDepthForceNext = true;
            _depthFailedWall = "";
        }
        depthGenDebounce.restart();
    }

    onCurrentWallpaperChanged: {
        _depthFailedWall = "";
        if (stateAdapter.lockDepthEnabled) requestDepthMask(false);
    }
    onLockDepthEnabledChanged: {
        if (stateAdapter.lockDepthEnabled) {
            _depthFailedWall = "";
            requestDepthMask(false);
        } else {
            depthGenDebounce.stop();
            if (depthGenProc.running) depthGenProc.running = false;
            lockDepthGenerating = false;
        }
    }
    onLockDepthSensitivityChanged: if (stateAdapter.lockDepthEnabled) { _depthFailedWall = ""; requestDepthMask(false); }
    onLockDepthEngineChanged: if (stateAdapter.lockDepthEnabled) { _depthFailedWall = ""; requestDepthMask(false); }

    property Timer depthGenDebounce: Timer {
        id: depthGenDebounce
        interval: 260
        repeat: false
        onTriggered: {
            if (!stateAdapter.lockDepthEnabled) return;
            const wp = String(stateAdapter.wallpaper || "").trim();
            if (!wp) return;
            const cmd = [
                root.bin("qs-depth"),
                "generate", wp,
                "--sensitivity", String(Number(stateAdapter.lockDepthSensitivity || 0.55).toFixed(2)),
                "--engine", String(stateAdapter.lockDepthEngine || "auto")
            ];
            if (root._lockDepthForceNext) {
                cmd.push("--force");
                root._lockDepthForceNext = false;
            }
            root._lockDepthPendingWallpaper = wp;
            root.lockDepthGenerating = true;
            depthGenProc.running = false;
            depthGenProc.command = cmd;
            depthGenProc.running = true;
        }
    }

    property Process depthGenProc: Process {
        id: depthGenProc
        stdout: StdioCollector {
            id: depthGenCollector
            waitForEnd: true
            onStreamFinished: {
                root.lockDepthGenerating = false;
                if (!stateAdapter.lockDepthEnabled) return;
                const curWp = String(stateAdapter.wallpaper || "").trim();
                const pendWp = String(root._lockDepthPendingWallpaper || curWp);
                if (pendWp && curWp && pendWp !== curWp) return;
                try {
                    const obj = JSON.parse(String(depthGenCollector.text || "{}").trim());
                    if (obj && obj.ok && obj.maskPath) {
                        root._depthFailedWall = "";
                        root.lockDepthMaskPath = String(obj.maskPath);
                        root.lockDepthMaskWallpaper = String(obj.wallpaper || pendWp);
                        root.lockDepthEngineUsed = String(obj.engine || "horizon");
                        root.lockDepthHasRembg = !!obj.hasRembg;
                        root.lockDepthRevision += 1;
                    } else {
                        root._depthFailedWall = curWp;
                        root.lockDepthMaskPath = "";
                        root.lockDepthMaskWallpaper = "";
                        root.lockDepthEngineUsed = "";
                        if (obj && obj.hasRembg !== undefined) root.lockDepthHasRembg = !!obj.hasRembg;
                    }
                } catch (e) {
                    root._depthFailedWall = curWp;
                }
            }
        }
        onRunningChanged: if (!running) root.lockDepthGenerating = false
    }

    function showStatusOsd(iconStr, titleStr, subStr, accentOn) {
        statusOsdScreen = Compositor.focusedMonitorName;
        statusOsdIcon = String(iconStr || "󰒓");
        statusOsdTitle = String(titleStr || "");
        statusOsdSub = String(subStr || "");
        statusOsdAccent = (accentOn !== undefined) ? !!accentOn : true;
        statusOsdCloseTimer.stop();
        statusOsdVisible = true;
        statusOsdOpen = true;
        statusOsdHideTimer.restart();
    }

    property Timer statusOsdHideTimer: Timer {
        interval: 1500
        repeat: false
        onTriggered: {
            root.statusOsdOpen = false;
            statusOsdCloseTimer.restart();
        }
    }

    property Timer statusOsdCloseTimer: Timer {
        interval: 220
        repeat: false
        onTriggered: {
            if (!root.statusOsdOpen) root.statusOsdVisible = false;
        }
    }

    function toggleZenMode() {
        zenMode = !zenMode;
        if (zenMode) {
            if (desktopEditMode) desktopEditMode = false;
            closeAll();
        }
        showStatusOsd(
            zenMode ? "󰈉" : "󰈈",
            zenMode ? "Zen Mode ON" : "Zen Mode OFF",
            zenMode ? "Panel, Dock & Widgets hidden" : "Desktop chrome restored",
            zenMode
        );
    }

    function togglePrismWheel() {
        if (!prismWheelEnabled) return;
        if (prismWheelOpen) {
            _prismWheelRequested = false;
            prismWheelOpen = false;
            return;
        }
        activeScreen = Compositor.focusedMonitorName;
        closeControlCenterSmooth();
        closeMediaSmooth();
        closeAudioSmooth();
        closeSysMonSmooth();
        closeModals();
        _prismWheelRequested = true;
        prismWheelHasCursor = false;
        if (Compositor.isHyprland && !prismCursorProc.running) {
            prismCursorProc.running = true;
        } else {
            prismWheelOpen = true;
        }
    }

    function closeOpticalLoupe() {
        _loupeRequested = false;
        loupeDelayTimer.stop();
        if (loupeSnapProc.running) loupeSnapProc.running = false;
        opticalLoupeOpen = false;
        loupeImagePath = "";
        Quickshell.execDetached(["sh", "-c", "rm -f \"${XDG_RUNTIME_DIR:-$HOME/.cache/kova}/kova-loupe\"/loupe-*.png /tmp/vitrum-loupe-*.png 2>/dev/null || true"]);
    }

    function launchLoupeCapture() {
        if (!root._loupeRequested || root.lockScreenOpen || root.lockTransitioning) return;
        if (loupeSnapProc.running) return;
        loupeHasCursor = false;
        loupeSnapProc.running = true;
    }

    function toggleOpticalLoupe() {
        if (!opticalLoupeEnabled) return;
        if (opticalLoupeOpen) {
            closeOpticalLoupe();
            return;
        }
        activeScreen = Compositor.focusedMonitorName;
        closeControlCenterSmooth();
        closeMediaSmooth();
        closeAudioSmooth();
        closeSysMonSmooth();
        closeModals();
        _loupeRequested = true;
        loupeDelayTimer.restart();
    }

    function refreshOpticalLoupe() {
        opticalLoupeOpen = false;
        _loupeRequested = true;
        loupeDelayTimer.restart();
    }

    function openWelcome() {
        activeScreen = Compositor.focusedMonitorName;
        closeControlCenterSmooth();
        closeMediaSmooth();
        closeAudioSmooth();
        closeModals();
        welcomeOpen = true;
    }

    function finishWelcome() {
        firstRunDone = true;
        welcomeOpen = false;
        stateFile.writeAdapter();
    }

    property Timer lockEnterTimer: Timer {
        interval: Math.max(0, root.animMs(105))
        repeat: false
        onTriggered: {
            root.lockScreenOpen = true;
            root.lockTransitioning = false;
        }
    }

    function lockScreen() {
        if (lockScreenOpen || lockTransitioning) return;
        if (desktopEditMode) desktopEditMode = false;
        closeAll();
        if (animMs(105) <= 0) {
            lockScreenOpen = true;
            return;
        }
        lockTransitioning = true;
        lockEnterTimer.restart();
    }

    function unlockScreen() {
        lockEnterTimer.stop();
        lockTransitioning = false;
        lockScreenOpen = false;
    }

    function applyLiveWallpaper(source, kind, title, output) {
        const src = String(source || "").trim();
        if (!src) return;
        const k = String(kind || "");
        const ttl = String(title || "");
        const out = String(output || "");
        stateAdapter.liveWallEnabled = true;
        stateAdapter.liveWallSource = src;
        stateAdapter.liveWallKind = k;
        stateAdapter.liveWallTitle = ttl;
        stateAdapter.liveWallOutput = out;
        stateFile.writeAdapter();
        liveWallPaused = false;
        const cmd = [
            root.bin("qs-livewall"),
            "apply", src,
            "--kind", k,
            "--title", ttl,
            "--muted", stateAdapter.liveWallMuted ? "1" : "0",
            "--fps", String(stateAdapter.liveWallFps || 60)
        ];
        if (out.length > 0) cmd.push("--output", out);
        Quickshell.execDetached(cmd);
    }

    function stopLiveWallpaper() {
        wallColorTimer.stop();
        if (wallColorProc.running) wallColorProc.running = false;
        stateAdapter.liveWallEnabled = false;
        stateAdapter.liveWallSat = 0;
        stateAdapter.liveWallHue = 0;
        stateAdapter.liveWallBright = 0;
        stateFile.writeAdapter();
        liveWallPaused = false;
        Quickshell.execDetached([root.bin("qs-livewall"), "stop"]);
    }

    function evaluateLiveWallAutoPause() {
        if (!stateAdapter.liveWallEnabled || stateAdapter.liveWallKind === "gif") {
            liveWallPaused = false;
            return;
        }
        let allCovered = false;
        if (stateAdapter.liveWallAutoPause) {
            const targetOut = String(stateAdapter.liveWallOutput || "").trim();
            if (targetOut.length > 0) {
                allCovered = hasTiledWindowOnScreen(targetOut);
            } else {
                const scs = Quickshell.screens || [];
                if (scs.length > 0) {
                    allCovered = true;
                    for (let i = 0; i < scs.length; i++) {
                        if (scs[i] && !hasTiledWindowOnScreen(scs[i].name)) {
                            allCovered = false;
                            break;
                        }
                    }
                }
            }
        }
        const onBattery = PowerService.isLaptopMode && PowerService.hasBattery && !PowerService.charging;
        const shouldPause = lockScreenOpen || (gameMode && stateAdapter.gamePauseLiveWall) || allCovered || (stateAdapter.liveWallPauseOnBattery && onBattery);
        if (shouldPause !== liveWallPaused) {
            liveWallPaused = shouldPause;
            Quickshell.execDetached([
                root.bin("qs-livewall"),
                shouldPause ? "pause" : "resume"
            ]);
        }
    }

    onLockScreenOpenChanged: if (stateAdapter.liveWallEnabled) evaluateLiveWallAutoPause()
    onGameModeChanged: if (stateAdapter.liveWallEnabled) evaluateLiveWallAutoPause()
    onGamePauseLiveWallChanged: if (stateAdapter.liveWallEnabled) evaluateLiveWallAutoPause()
    onLiveWallAutoPauseChanged: if (stateAdapter.liveWallEnabled) evaluateLiveWallAutoPause()
    onLiveWallPauseOnBatteryChanged: if (stateAdapter.liveWallEnabled) evaluateLiveWallAutoPause()

    property Process wallColorProc: Process {
        id: wallColorProc
        property bool dirtyPending: false
        onRunningChanged: {
            if (!running && dirtyPending) {
                dirtyPending = false;
                wallColorTimer.restart();
            }
        }
    }

    property Timer wallColorTimer: Timer {
        interval: stateAdapter.liveWallEnabled ? 70 : 220
        repeat: false
        onTriggered: {
            if (wallColorProc.running) {
                wallColorProc.dirtyPending = true;
                return;
            }
            wallColorProc.command = [
                root.bin("qs-livewall"),
                "color",
                "--no-state",
                "--sat", String(Math.round(stateAdapter.liveWallSat)),
                "--hue", String(Math.round(stateAdapter.liveWallHue)),
                "--bright", String(Math.round(stateAdapter.liveWallBright))
            ];
            wallColorProc.running = true;
        }
    }

    function setWallpaperColor(sat, hue, bright) {
        stateAdapter.liveWallSat = Math.max(-100, Math.min(100, Math.round(Number(sat) || 0)));
        stateAdapter.liveWallHue = Math.max(-100, Math.min(100, Math.round(Number(hue) || 0)));
        stateAdapter.liveWallBright = Math.max(-100, Math.min(100, Math.round(Number(bright) || 0)));
        stateFile.writeAdapter();
        wallColorTimer.restart();
    }

    function resetWallpaperColor() {
        setWallpaperColor(0, 0, 0);
    }

    property Connections liveWallPowerConn: Connections {
        target: PowerService
        function onChargingChanged() {
            if (stateAdapter.liveWallEnabled) root.evaluateLiveWallAutoPause();
            root.evaluateBatteryEcoRoutine();
        }
        function onHasBatteryChanged() {
            if (stateAdapter.liveWallEnabled) root.evaluateLiveWallAutoPause();
            root.evaluateBatteryEcoRoutine();
        }
    }

    function evaluateBatteryEcoRoutine() {
        if (!stateAdapter.routineBatteryEco) {
            if (_batteryEcoActive && _preBatterySnap) {
                const snap = _preBatterySnap;
                _batteryEcoActive = false;
                _preBatterySnap = null;
                if (snap.glassMode && glassMode !== snap.glassMode) setGlassMode(snap.glassMode);
                if (snap.lyricsRefreshRate) setSetting("lyricsRefreshRate", snap.lyricsRefreshRate);
            }
            return;
        }
        const onBat = PowerService.isLaptopMode && PowerService.hasBattery && !PowerService.charging;
        if (onBat && !_batteryEcoActive) {
            _preBatterySnap = {
                glassMode: glassMode,
                lyricsRefreshRate: lyricsRefreshRate
            };
            _batteryEcoActive = true;
            if (glassMode !== "solid") setGlassMode("solid");
            if (String(lyricsRefreshRate) !== "15") setSetting("lyricsRefreshRate", "15");
            showStatusOsd("󰁹", I18n.t("routineBatEcoOn"), "Solid Matte · 15 Hz", true);
        } else if (!onBat && _batteryEcoActive) {
            const snap = _preBatterySnap;
            _batteryEcoActive = false;
            _preBatterySnap = null;
            if (snap && snap.glassMode && glassMode !== snap.glassMode) setGlassMode(snap.glassMode);
            if (snap && snap.lyricsRefreshRate) setSetting("lyricsRefreshRate", snap.lyricsRefreshRate);
            showStatusOsd("󰂄", I18n.t("routineBatEcoOff"), I18n.t("routineRestored"), false);
        }
    }

    function shaderMeta(sid) {
        switch (String(sid || "off")) {
            case "calibrate":     return { id: "calibrate",     name: "Display Calibration", icon: "󰍹", min: 0.50, max: 1.80, step: 0.05, def: 1.00, suffix: "" };
            case "vibrance":      return { id: "vibrance",      name: "Digital Vibrance", icon: "󰏘", min: 1.00, max: 1.60, step: 0.05, def: 1.25, suffix: "x" };
            case "grayscale":     return { id: "grayscale",     name: "Grayscale Focus",  icon: "󰆗", min: 0.20, max: 1.00, step: 0.05, def: 1.00, suffix: "" };
            case "warm_paper":    return { id: "warm_paper",    name: "Warm Paper",       icon: "󰖔", min: 0.15, max: 0.85, step: 0.05, def: 0.45, suffix: "" };
            case "crt":           return { id: "crt",           name: "Retro CRT",        icon: "󰟴", min: 0.20, max: 1.00, step: 0.05, def: 0.55, suffix: "" };
            case "high_contrast": return { id: "high_contrast", name: "High Contrast",    icon: "󰆨", min: 1.05, max: 1.50, step: 0.05, def: 1.20, suffix: "x" };
            case "protanopia":    return { id: "protanopia",    name: "Protanopia",       icon: "󰈈", min: 0.40, max: 1.00, step: 0.05, def: 0.85, suffix: "" };
            case "deuteranopia":  return { id: "deuteranopia",  name: "Deuteranopia",     icon: "󰈈", min: 0.40, max: 1.00, step: 0.05, def: 0.85, suffix: "" };
            case "tritanopia":    return { id: "tritanopia",    name: "Tritanopia",       icon: "󰈈", min: 0.40, max: 1.00, step: 0.05, def: 0.85, suffix: "" };
            default:              return { id: "off",           name: "Off",              icon: "󰈉", min: 0.0,  max: 1.0,  step: 0.05, def: 1.00, suffix: "" };
        }
    }

    function applyScreenShader(shaderId, strengthOpt) {
        if (!Compositor.isHyprland) return;
        const sid = String(shaderId || "off").trim().toLowerCase();
        if (sid === "" || sid === "off" || sid === "none") {
            stateAdapter.screenShader = "off";
            stateFile.writeAdapter();
            Quickshell.execDetached([root.bin("qs-shader"), "off"]);
            showStatusOsd("󰈉", I18n.t("setCardShaders"), I18n.t("shaderOffShort"), false);
            return;
        }
        if (sid === "calibrate") {
            stateAdapter.screenShader = "calibrate";
            stateFile.writeAdapter();
            Quickshell.execDetached([
                root.bin("qs-shader"), "calibrate",
                "--brightness", String(stateAdapter.calBrightness),
                "--contrast", String(stateAdapter.calContrast),
                "--gamma", String(stateAdapter.calGamma),
                "--vibrance", String(stateAdapter.calVibrance),
                "--r", String(stateAdapter.calRed),
                "--g", String(stateAdapter.calGreen),
                "--b", String(stateAdapter.calBlue)
            ]);
            showStatusOsd("󰍹", I18n.t("setCardCalib"), "Restored", true);
            return;
        }
        const meta = shaderMeta(sid);
        const rawVal = (strengthOpt !== undefined && strengthOpt !== null) ? Number(strengthOpt) : meta.def;
        const val = Math.max(meta.min, Math.min(meta.max, Math.round(rawVal * 100) / 100));
        stateAdapter.screenShader = sid;
        stateAdapter.screenShaderStrength = val;
        stateFile.writeAdapter();
        Quickshell.execDetached([
            root.bin("qs-shader"),
            "apply", sid, "--strength", String(val)
        ]);
        showStatusOsd(meta.icon, meta.name, val.toFixed(2) + meta.suffix, true);
    }

    function setScreenShaderStrength(val) {
        const sid = String(stateAdapter.screenShader || "off");
        if (sid === "off" || sid === "" || sid === "calibrate") return;
        const meta = shaderMeta(sid);
        const clamped = Math.max(meta.min, Math.min(meta.max, Math.round(Number(val) * 100) / 100));
        stateAdapter.screenShaderStrength = clamped;
        stateFile.writeAdapter();
        shaderStrengthDebounce.restart();
    }

    property Timer shaderStrengthDebounce: Timer {
        interval: 90
        repeat: false
        onTriggered: {
            if (!Compositor.isHyprland) return;
            const sid = String(stateAdapter.screenShader || "off");
            if (sid !== "off" && sid !== "" && sid !== "calibrate") {
                Quickshell.execDetached([
                    root.bin("qs-shader"),
                    "apply", sid, "--strength", String(stateAdapter.screenShaderStrength)
                ]);
            }
        }
    }

    readonly property bool isDisplayCalibrated:
        Math.abs(calBrightness - 1.0) >= 0.006 || Math.abs(calContrast - 1.0) >= 0.006
        || Math.abs(calGamma - 1.0) >= 0.006 || Math.abs(calVibrance - 1.0) >= 0.006
        || Math.abs(calRed - 1.0) >= 0.006 || Math.abs(calGreen - 1.0) >= 0.006
        || Math.abs(calBlue - 1.0) >= 0.006

    function setDisplayCalProp(key, val) {
        const rounded = Math.round(Number(val) * 100) / 100;
        stateAdapter[key] = rounded;
        stateAdapter.screenShader = isDisplayCalibrated ? "calibrate" : "off";
        stateFile.writeAdapter();
        calShaderDebounce.restart();
    }

    function applyDisplayCalPreset(label, b, c, g, v, r, gr, bl) {
        stateAdapter.calBrightness = b;
        stateAdapter.calContrast = c;
        stateAdapter.calGamma = g;
        stateAdapter.calVibrance = v;
        stateAdapter.calRed = r;
        stateAdapter.calGreen = gr;
        stateAdapter.calBlue = bl;
        const neutral = Math.abs(b - 1.0) < 0.006 && Math.abs(c - 1.0) < 0.006
            && Math.abs(g - 1.0) < 0.006 && Math.abs(v - 1.0) < 0.006
            && Math.abs(r - 1.0) < 0.006 && Math.abs(gr - 1.0) < 0.006 && Math.abs(bl - 1.0) < 0.006;
        stateAdapter.screenShader = neutral ? "off" : "calibrate";
        stateFile.writeAdapter();
        calShaderDebounce.stop();
        if (!Compositor.isHyprland) return;
        Quickshell.execDetached([
            root.bin("qs-shader"), "calibrate",
            "--brightness", String(b), "--contrast", String(c),
            "--gamma", String(g), "--vibrance", String(v),
            "--r", String(r), "--g", String(gr), "--b", String(bl)
        ]);
        showStatusOsd(neutral ? "󰈉" : "󰍹", I18n.t("setCardCalib"), label, !neutral);
    }

    function resetDisplayCalibration() {
        applyDisplayCalPreset(I18n.t("calPresetNeutral"), 1.0, 1.0, 1.0, 1.0, 1.0, 1.0, 1.0);
    }

    property Timer calShaderDebounce: Timer {
        interval: 80
        repeat: false
        onTriggered: {
            if (!Compositor.isHyprland) return;
            Quickshell.execDetached([
                root.bin("qs-shader"), "calibrate",
                "--brightness", String(stateAdapter.calBrightness),
                "--contrast", String(stateAdapter.calContrast),
                "--gamma", String(stateAdapter.calGamma),
                "--vibrance", String(stateAdapter.calVibrance),
                "--r", String(stateAdapter.calRed),
                "--g", String(stateAdapter.calGreen),
                "--b", String(stateAdapter.calBlue)
            ]);
        }
    }

    function cycleWallpaperTransition() {
        const order = ["grow", "wave", "wipe", "outer", "fade", "random", "none"];
        const cur = String(stateAdapter.wallpaperTransition || "grow");
        const idx = order.indexOf(cur);
        stateAdapter.wallpaperTransition = order[(idx + 1) % order.length];
        stateFile.writeAdapter();
    }

    function nextRandomWallpaper() {
        const list = wallpapers || [];
        if (list.length === 0) {
            refreshWallpapers();
            return;
        }
        let idx = Math.floor(Math.random() * list.length);
        if (list.length > 1 && list[idx] === currentWallpaper) {
            idx = (idx + 1) % list.length;
        }
        applyWallpaper(list[idx]);
    }

    function checkDayNightSchedule(forceApply) {
        const now = new Date();
        const nowMin = now.getHours() * 60 + now.getMinutes();
        let isNight = (now.getHours() >= 20 || now.getHours() < 7);
        if (stateAdapter.routineSolarSchedule && WeatherService.loaded) {
            const srMin = WeatherService.hhmmToMinutes(WeatherService.sunriseStr, 420);
            const ssMin = WeatherService.hhmmToMinutes(WeatherService.sunsetStr, 1200);
            if (ssMin > srMin) {
                isNight = (nowMin < srMin || nowMin >= ssMin);
            }
        }
        const phase = isNight ? "night" : "day";
        // Respect manual user overrides within the same half-cycle unless forced
        if (!forceApply && _lastSolarPhase === phase) return;
        _lastSolarPhase = phase;

        if (autoThemeSchedule) {
            const wantMode = isNight ? "dark" : "light";
            if (mode !== wantMode) toggleMode();
        }
        if (autoNightLight) {
            if (nightLight !== isNight) toggleNightLight();
        }
    }

    function toggleMediaPopup() {
        activeScreen = Compositor.focusedMonitorName;
        closeControlCenterSmooth();
        closeAudioSmooth();
        closeSysMonSmooth();
        closeModals();
        if (!mediaPopupOpen) {
            mediaCloseTimer.stop();
            mediaPopupVisible = true;
            mediaPopupOpen = true;
        } else {
            closeMediaSmooth();
        }
    }

    function toggleAudioPopup() {
        activeScreen = Compositor.focusedMonitorName;
        closeControlCenterSmooth();
        closeMediaSmooth();
        closeSysMonSmooth();
        closeModals();
        if (!audioPopupOpen) {
            audioCloseTimer.stop();
            audioPopupVisible = true;
            audioPopupOpen = true;
        } else {
            closeAudioSmooth();
        }
    }

    function closeAudioSmooth() {
        if (!audioPopupVisible) return;
        audioPopupOpen = false;
        audioCloseTimer.restart();
    }

    function closeMediaSmooth() {
        if (!mediaPopupVisible) return;
        mediaPopupOpen = false;
        mediaCloseTimer.restart();
    }

    function closeAll() {
        closeControlCenterSmooth();
        closeModals();
        closeMediaSmooth();
        closeAudioSmooth();
        closeSysMonSmooth();
        gcTimer.restart();
    }

    // Apply appearance settings live in Hyprland via hyprctl eval (Pure Kawase Frosted or Solid matte)
    function applyHyprAppearance() {
        stateFile.writeAdapter();
        if (!Compositor.isHyprland || gameMode) return;
        const isSolid = (glassMode === "solid");
        const actOp = isSolid ? 1.0 : activeOpacity;
        const inactOp = isSolid ? 1.0 : Math.max(0.65, Math.round((activeOpacity - 0.06) * 100) / 100);
        const passes = Math.max(1, Math.min(5, Math.round(blurPasses || 3)));
        const vib = Math.max(0.0, Math.min(0.60, Number(blurVibrancy)));
        const ctr = Math.max(0.80, Math.min(1.40, Number(blurContrast || 1.04)));
        const brt = Math.max(0.70, Math.min(1.25, Number(blurBrightness || 1.0)));
        const nse = Math.max(0.0, Math.min(0.06, Number(blurNoise)));
        const lua =
            "hl.config({" +
            "general={gaps_in=" + Math.round(gapsIn) + ",gaps_out=" + Math.round(gapsOut) + "}," +
            "decoration={" +
                "rounding=" + Math.round(rounding) + "," +
                "active_opacity=" + actOp.toFixed(2) + "," +
                "inactive_opacity=" + inactOp.toFixed(2) + "," +
                "blur={" +
                    "enabled=" + (isSolid ? "false" : "true") + "," +
                    "variant=0," +
                    "size=" + Math.round(blurSize) + "," +
                    "passes=" + passes + "," +
                    "vibrancy=" + vib.toFixed(2) + "," +
                    "vibrancy_darkness=0.12," +
                    "contrast=" + ctr.toFixed(2) + "," +
                    "brightness=" + brt.toFixed(2) + "," +
                    "noise=" + nse.toFixed(3) +
                "}" +
            "}" +
            "})";
        Quickshell.execDetached(["hyprctl", "eval", lua]);
    }

    function setSetting(prop, val) {
        stateAdapter[prop] = val;
        if (prop === "barPosition" && (val === "left" || val === "right") && stateAdapter.barStyle === "island") {
            stateAdapter.barStyle = "crown";
        }
        stateFile.writeAdapter();
    }

    function applyCursor(themeName, sizePx) {
        const cleanTheme = String(themeName || stateAdapter.cursorTheme || "Vimix-cursors").trim();
        const clampedSize = Math.max(16, Math.min(48, Math.round(Number(sizePx) || stateAdapter.cursorSize || 24)));
        if (!cleanTheme) return;
        stateAdapter.cursorTheme = cleanTheme;
        stateAdapter.cursorSize = clampedSize;
        stateFile.writeAdapter();
        if (!Compositor.isHyprland) return;
        Quickshell.execDetached(["hyprctl", "setcursor", cleanTheme, String(clampedSize)]);
        cursorSyncTimer.restart();
    }

    property Timer cursorSyncTimer: Timer {
        id: cursorSyncTimer
        interval: 180
        repeat: false
        onTriggered: Quickshell.execDetached([
            root.bin("qs-hypr-sync"),
            "cursor",
            String(stateAdapter.cursorTheme || "Vimix-cursors"),
            String(stateAdapter.cursorSize || 24),
            "--no-apply"
        ])
    }

    property Process cursorTintProc: Process {
        id: cursorTintProc
        onExited: (code, status) => {
            root.cursorTintBusy = false;
            root.cursorTintFinished(code === 0);
        }
    }

    function applyTintedCursor(useMatugen, hexColor, outlineStyle) {
        const syncMat = !!useMatugen;
        let cleanHex = String(hexColor || stateAdapter.cursorColorHex || "#c4c0ff").trim();
        if (cleanHex.startsWith("#") && cleanHex.length === 9) {
            // Strip #AA alpha prefix from QML color serialization (#AARRGGBB -> #RRGGBB)
            cleanHex = "#" + cleanHex.slice(3);
        }
        if (!cleanHex.startsWith("#")) cleanHex = "#" + cleanHex;
        if (!/^#[0-9a-fA-F]{6}$/.test(cleanHex)) {
            cleanHex = String(stateAdapter.cursorColorHex || "#c4c0ff");
        }
        const cleanOut = ["dark", "light", "accent"].indexOf(String(outlineStyle || "").toLowerCase()) >= 0
            ? String(outlineStyle).toLowerCase()
            : (stateAdapter.cursorOutlineStyle || "dark");
        const sz = Math.max(16, Math.min(48, Math.round(Number(stateAdapter.cursorSize) || 24)));

        stateAdapter.cursorTheme = "Kova-Tinted";
        stateAdapter.cursorColorSync = syncMat;
        stateAdapter.cursorColorHex = cleanHex.toLowerCase();
        stateAdapter.cursorOutlineStyle = cleanOut;
        stateFile.writeAdapter();

        const cmd = [
            root.bin("qs-cursor-tint"),
            "generate",
            "--outline", cleanOut,
            "--size", String(sz)
        ];
        if (syncMat) {
            cmd.push("--matugen");
        } else {
            cmd.push("--color", cleanHex);
        }
        root.cursorTintBusy = true;
        cursorTintProc.running = false;
        cursorTintProc.command = cmd;
        cursorTintProc.running = true;
    }

    function applyIconTheme(themeName) {
        const cleanTheme = String(themeName || stateAdapter.iconTheme || "Adwaita").trim();
        if (!cleanTheme) return;
        stateAdapter.iconTheme = cleanTheme;
        stateFile.writeAdapter();
        Quickshell.execDetached([
            root.bin("qs-hypr-sync"),
            "icons",
            cleanTheme
        ]);
    }

    function applyFastfetch(presetId, useMatugen, customImage) {
        const cleanPreset = String(presetId || stateAdapter.fastfetchPreset || "compact").trim();
        const matOn = (useMatugen !== undefined) ? !!useMatugen : !!stateAdapter.fastfetchUseMatugen;
        const img = (customImage !== undefined) ? String(customImage).trim() : String(stateAdapter.fastfetchCustomImage || "").trim();
        stateAdapter.fastfetchPreset = cleanPreset;
        stateAdapter.fastfetchUseMatugen = matOn;
        stateAdapter.fastfetchCustomImage = img;
        stateFile.writeAdapter();
        Quickshell.execDetached([
            root.bin("qs-fastfetch"),
            "apply",
            cleanPreset,
            "--matugen", matOn ? "1" : "0",
            "--image", img
        ]);
    }

    function captureDesktopSnapshot() {
        const snap = {
            showDesktopWidgets: !!stateAdapter.showDesktopWidgets,
            widgetScalesJson: String(stateAdapter.widgetScalesJson || "{}"),
            widgetShapesJson: String(stateAdapter.widgetShapesJson || "{}"),
            widgetOpacitiesJson: String(stateAdapter.widgetOpacitiesJson || "{}"),
            widgetLocksJson: String(stateAdapter.widgetLocksJson || "{}"),
            customWidgetsJson: String(stateAdapter.customWidgetsJson || "{}"),
            wPhotoPath: String(stateAdapter.wPhotoPath || ""),
            wCountdownTitle: String(stateAdapter.wCountdownTitle || ""),
            wCountdownDate: String(stateAdapter.wCountdownDate || ""),
            wWorldClockZonesCsv: String(stateAdapter.wWorldClockZonesCsv || ""),
            enabled: {},
            pos: {},
            lock: {
                lockDepthEnabled: !!stateAdapter.lockDepthEnabled,
                desktopDepthClock: !!stateAdapter.desktopDepthClock,
                lockAmbientStage: !!stateAdapter.lockAmbientStage,
                lockDepthClockY: Number(stateAdapter.lockDepthClockY || 0.14),
                lockDepthClockSize: Number(stateAdapter.lockDepthClockSize || 196),
                lockDepthStretch: Number(stateAdapter.lockDepthStretch || 2.05),
                lockDepthSensitivity: Number(stateAdapter.lockDepthSensitivity || 0.55),
                lockDepthEngine: String(stateAdapter.lockDepthEngine || "auto"),
                lockClockStyle: String(stateAdapter.lockClockStyle || "horizontal"),
                lockClockFont: String(stateAdapter.lockClockFont || ""),
                lockClockWeight: Number(stateAdapter.lockClockWeight !== undefined ? stateAdapter.lockClockWeight : 0.45),
                lockClockPosition: String(stateAdapter.lockClockPosition || "center"),
                lockClockSize: Number(stateAdapter.lockClockSize || 96),
                lockDateFormat: String(stateAdapter.lockDateFormat || "full"),
                lockBlurStrength: Number(stateAdapter.lockBlurStrength || 0.72),
                lockDimAmount: Number(stateAdapter.lockDimAmount || 0.42),
                lockShowMedia: !!stateAdapter.lockShowMedia,
                lockShowWeather: !!stateAdapter.lockShowWeather,
                lockShowBattery: !!stateAdapter.lockShowBattery,
                lockShowAvatar: !!stateAdapter.lockShowAvatar,
                lockGreeting: String(stateAdapter.lockGreeting || "")
            },
            dock: {
                dockMode: String(stateAdapter.dockMode || "auto"),
                dockStyle: String(stateAdapter.dockStyle || "auto"),
                dockIconSize: Number(stateAdapter.dockIconSize || 42),
                dockShowUtilities: !!stateAdapter.dockShowUtilities,
                dockShowRunningUnpinned: !!stateAdapter.dockShowRunningUnpinned,
                dockLivePreviews: !!stateAdapter.dockLivePreviews,
                dockAllMonitors: !!stateAdapter.dockAllMonitors,
                dockAppsJson: String(stateAdapter.dockAppsJson || "")
            }
        };
        const keys = desktopWidgetKeys;
        for (let i = 0; i < keys.length; i++) {
            const k = keys[i];
            snap.enabled[k] = !!stateAdapter[k];
            snap.pos[k] = [Number(stateAdapter[k + "X"] || 0), Number(stateAdapter[k + "Y"] || 0)];
        }
        return snap;
    }

    function applyDesktopSnapshot(snap) {
        if (!snap) return;
        stateAdapter.showDesktopWidgets = !!snap.showDesktopWidgets;
        stateAdapter.widgetScalesJson = String(snap.widgetScalesJson || "{}");
        stateAdapter.widgetShapesJson = String(snap.widgetShapesJson || "{}");
        stateAdapter.widgetOpacitiesJson = String(snap.widgetOpacitiesJson || "{}");
        stateAdapter.widgetLocksJson = String(snap.widgetLocksJson || "{}");
        if (snap.customWidgetsJson !== undefined) stateAdapter.customWidgetsJson = String(snap.customWidgetsJson || "{}");
        if (snap.wPhotoPath !== undefined) stateAdapter.wPhotoPath = String(snap.wPhotoPath);
        if (snap.wCountdownTitle !== undefined) stateAdapter.wCountdownTitle = String(snap.wCountdownTitle);
        if (snap.wCountdownDate !== undefined) stateAdapter.wCountdownDate = String(snap.wCountdownDate);
        if (snap.wWorldClockZonesCsv !== undefined) stateAdapter.wWorldClockZonesCsv = String(snap.wWorldClockZonesCsv);
        const keys = desktopWidgetKeys;
        for (let i = 0; i < keys.length; i++) {
            const k = keys[i];
            if (snap.enabled && snap.enabled[k] !== undefined) stateAdapter[k] = !!snap.enabled[k];
            if (snap.pos && snap.pos[k]) {
                stateAdapter[k + "X"] = Number(snap.pos[k][0] || 0);
                stateAdapter[k + "Y"] = Number(snap.pos[k][1] || 0);
            }
        }
        if (snap.lock) {
            const lk = snap.lock;
            for (const prop in lk) {
                if (stateAdapter[prop] !== undefined) stateAdapter[prop] = lk[prop];
            }
        }
        if (snap.dock) {
            const dk = snap.dock;
            for (const prop in dk) {
                if (stateAdapter[prop] !== undefined) stateAdapter[prop] = dk[prop];
            }
        }
        stateFile.writeAdapter();
    }

    function pushDesktopUndo() {
        const stack = (_desktopUndoStack || []).slice();
        stack.push(captureDesktopSnapshot());
        if (stack.length > 30) stack.shift();
        _desktopUndoStack = stack;
        _desktopRedoStack = [];
    }

    function undoDesktopEdit() {
        const stack = (_desktopUndoStack || []).slice();
        if (stack.length === 0) return;
        const redo = (_desktopRedoStack || []).slice();
        redo.push(captureDesktopSnapshot());
        if (redo.length > 30) redo.shift();
        const prev = stack.pop();
        _desktopUndoStack = stack;
        _desktopRedoStack = redo;
        applyDesktopSnapshot(prev);
    }

    function redoDesktopEdit() {
        const redo = (_desktopRedoStack || []).slice();
        if (redo.length === 0) return;
        const stack = (_desktopUndoStack || []).slice();
        stack.push(captureDesktopSnapshot());
        if (stack.length > 30) stack.shift();
        const next = redo.pop();
        _desktopUndoStack = stack;
        _desktopRedoStack = redo;
        applyDesktopSnapshot(next);
    }

    function setStudioSetting(prop, val, recordUndo) {
        if (!prop || stateAdapter[prop] === undefined) return;
        if (recordUndo && desktopEditMode) pushDesktopUndo();
        stateAdapter[prop] = val;
        stateFile.writeAdapter();
    }

    function enterDesktopEditMode(initialTab) {
        const targetTab = (initialTab === "lockscreen" || initialTab === "dock") ? initialTab : "desktop";
        if (desktopEditMode) {
            studioEditTab = targetTab;
            if (targetTab === "lockscreen" && stateAdapter.lockDepthEnabled) requestDepthMask(false);
            return;
        }
        closeAll();
        _desktopCancelSnapshot = captureDesktopSnapshot();
        _desktopUndoStack = [];
        _desktopRedoStack = [];
        studioEditTab = targetTab;
        studioLockPreviewAuth = false;
        if (targetTab === "desktop" && !stateAdapter.showDesktopWidgets) {
            stateAdapter.showDesktopWidgets = true;
            stateFile.writeAdapter();
        }
        selectedDesktopWidget = "";
        desktopEditMode = true;
        refreshWallpapers();
        if (targetTab === "lockscreen" && stateAdapter.lockDepthEnabled) {
            requestDepthMask(false);
        }
    }

    function commitDesktopEditMode() {
        _desktopCancelSnapshot = null;
        _desktopUndoStack = [];
        _desktopRedoStack = [];
        selectedDesktopWidget = "";
        studioLockPreviewAuth = false;
        desktopEditMode = false;
        stateFile.writeAdapter();
    }

    function cancelDesktopEditMode() {
        if (_desktopCancelSnapshot) applyDesktopSnapshot(_desktopCancelSnapshot);
        _desktopCancelSnapshot = null;
        _desktopUndoStack = [];
        _desktopRedoStack = [];
        selectedDesktopWidget = "";
        studioLockPreviewAuth = false;
        desktopEditMode = false;
    }

    function toggleDesktopEditMode(initialTab) {
        if (desktopEditMode) commitDesktopEditMode();
        else enterDesktopEditMode(initialTab || "desktop");
    }

    function toggleDesktopWidget(key, recordUndo) {
        if (!key) return;
        if (recordUndo) pushDesktopUndo();
        if (isPluginWidgetKey(key)) {
            const pid = pluginIdFromKey(key);
            const map = Object.assign({}, customWidgetsMap);
            const prev = (map[pid] && typeof map[pid] === "object") ? Object.assign({}, map[pid]) : ({ enabled: false, x: 0.50, y: 0.50 });
            const nextEn = !prev.enabled;
            prev.enabled = nextEn;
            if (prev.x === undefined) prev.x = 0.50;
            if (prev.y === undefined) prev.y = 0.50;
            map[pid] = prev;
            stateAdapter.customWidgetsJson = JSON.stringify(map);
            if (nextEn) selectedDesktopWidget = key;
            else if (selectedDesktopWidget === key) selectedDesktopWidget = "";
            stateFile.writeAdapter();
            return;
        }
        const next = !stateAdapter[key];
        stateAdapter[key] = next;
        if (next) selectedDesktopWidget = key;
        else if (selectedDesktopWidget === key) selectedDesktopWidget = "";
        stateFile.writeAdapter();
    }

    function setWidgetScale(key, sc, recordUndo) {
        if (!key) return;
        if (recordUndo) pushDesktopUndo();
        const clamped = Math.max(0.70, Math.min(1.65, Math.round(Number(sc) * 100) / 100));
        const next = Object.assign({}, widgetScales);
        if (Math.abs(clamped - 1.0) < 0.01) delete next[key];
        else next[key] = clamped;
        stateAdapter.widgetScalesJson = JSON.stringify(next);
        stateFile.writeAdapter();
    }

    function setWidgetShape(key, shape, recordUndo) {
        if (!key) return;
        if (recordUndo) pushDesktopUndo();
        const s = (shape === "pill" || shape === "scallop" || shape === "frameless") ? shape : "default";
        const next = Object.assign({}, widgetShapes);
        if (s === "default") delete next[key];
        else next[key] = s;
        stateAdapter.widgetShapesJson = JSON.stringify(next);
        stateFile.writeAdapter();
    }

    function setWidgetBgOpacity(key, alpha, recordUndo) {
        if (!key) return;
        if (recordUndo) pushDesktopUndo();
        const next = Object.assign({}, widgetOpacities);
        if (alpha < 0) {
            delete next[key];
        } else {
            const clamped = Math.max(0.0, Math.min(1.0, Math.round(Number(alpha) * 100) / 100));
            next[key] = clamped;
        }
        stateAdapter.widgetOpacitiesJson = JSON.stringify(next);
        stateFile.writeAdapter();
    }

    function setWidgetLocked(key, locked, recordUndo) {
        if (!key) return;
        if (recordUndo) pushDesktopUndo();
        const next = Object.assign({}, widgetLocks);
        if (!locked) delete next[key];
        else next[key] = true;
        stateAdapter.widgetLocksJson = JSON.stringify(next);
        stateFile.writeAdapter();
    }

    function setWidgetPos(key, nx, ny) {
        const cx = Math.max(0.0, Math.min(1.0, Math.round(nx * 1000) / 1000));
        const cy = Math.max(0.0, Math.min(1.0, Math.round(ny * 1000) / 1000));
        if (isPluginWidgetKey(key)) {
            const pid = pluginIdFromKey(key);
            const map = Object.assign({}, customWidgetsMap);
            const prev = (map[pid] && typeof map[pid] === "object") ? Object.assign({}, map[pid]) : ({ enabled: true, x: cx, y: cy });
            prev.x = cx;
            prev.y = cy;
            map[pid] = prev;
            stateAdapter.customWidgetsJson = JSON.stringify(map);
            stateFile.writeAdapter();
            return;
        }
        stateAdapter[key + "X"] = cx;
        stateAdapter[key + "Y"] = cy;
        stateFile.writeAdapter();
    }

    function resetWidgetPositions() {
        if (desktopEditMode) pushDesktopUndo();
        stateAdapter.wClockX = 0.50;       stateAdapter.wClockY = 0.04;
        stateAdapter.wWeatherX = 0.02;     stateAdapter.wWeatherY = 0.04;
        stateAdapter.wStatsX = 0.98;       stateAdapter.wStatsY = 0.04;
        stateAdapter.wMediaX = 0.50;       stateAdapter.wMediaY = 0.30;
        stateAdapter.wCalendarX = 0.98;    stateAdapter.wCalendarY = 0.26;
        stateAdapter.wFocusX = 0.02;       stateAdapter.wFocusY = 0.30;
        stateAdapter.wNotesX = 0.02;       stateAdapter.wNotesY = 0.56;
        stateAdapter.wQuickLaunchX = 0.98; stateAdapter.wQuickLaunchY = 0.66;
        stateAdapter.wLyricsX = 0.04;      stateAdapter.wLyricsY = 0.16;
        stateAdapter.wVisualizerX = 0.50;  stateAdapter.wVisualizerY = 0.88;
        stateAdapter.wPhotoX = 0.72;       stateAdapter.wPhotoY = 0.08;
        stateAdapter.wCountdownX = 0.88;   stateAdapter.wCountdownY = 0.08;
        stateAdapter.wWorldClockX = 0.04;  stateAdapter.wWorldClockY = 0.68;
        stateAdapter.widgetScalesJson = "{}";
        stateAdapter.widgetShapesJson = "{}";
        stateAdapter.widgetOpacitiesJson = "{}";
        stateAdapter.widgetLocksJson = "{}";
        // Reset enabled custom plugin positions back to center without removing them
        const curCustom = customWidgetsMap;
        const resetCustom = {};
        const cKeys = Object.keys(curCustom);
        for (let i = 0; i < cKeys.length; i++) {
            const ck = cKeys[i];
            if (curCustom[ck] && curCustom[ck].enabled) {
                resetCustom[ck] = { enabled: true, x: 0.50, y: 0.50 };
            }
        }
        stateAdapter.customWidgetsJson = JSON.stringify(resetCustom);
        stateFile.writeAdapter();
    }

    function resetStudioCurrentTab() {
        if (!desktopEditMode || studioEditTab === "desktop") {
            resetWidgetPositions();
            return;
        }
        pushDesktopUndo();
        if (studioEditTab === "lockscreen") {
            stateAdapter.lockClockStyle = "horizontal";
            stateAdapter.lockClockFont = "";
            stateAdapter.lockClockWeight = 0.45;
            stateAdapter.lockClockSize = 96;
            stateAdapter.lockClockPosition = "center";
            stateAdapter.lockDateFormat = "full";
            stateAdapter.lockShowMedia = true;
            stateAdapter.lockShowWeather = true;
            stateAdapter.lockShowBattery = true;
            stateAdapter.lockShowAvatar = true;
            stateAdapter.lockGreeting = "";
            stateAdapter.lockBlurStrength = 0.72;
            stateAdapter.lockDimAmount = 0.42;
            stateAdapter.lockDepthClockY = 0.14;
            stateAdapter.lockDepthClockSize = 196;
            stateAdapter.lockDepthStretch = 2.05;
            stateAdapter.lockDepthSensitivity = 0.55;
            stateAdapter.lockAmbientStage = true;
            stateAdapter.desktopDepthClock = true;
            stateFile.writeAdapter();
        } else if (studioEditTab === "dock") {
            stateAdapter.dockMode = "auto";
            stateAdapter.dockStyle = "auto";
            stateAdapter.dockIconSize = 42;
            stateAdapter.dockShowUtilities = true;
            stateAdapter.dockShowRunningUnpinned = true;
            stateAdapter.dockLivePreviews = true;
            stateAdapter.dockAppsJson = "";
            stateFile.writeAdapter();
        }
    }

    function setAppearanceNumber(prop, val) {
        stateAdapter[prop] = val;
        if (prop === "blurSize" || prop === "blurPasses" || prop === "blurVibrancy"
            || prop === "blurContrast" || prop === "blurBrightness" || prop === "blurNoise"
            || prop === "activeOpacity") {
            stateAdapter.blurPreset = "custom";
        }
        applyHyprAppearance();
    }

    function setGlassMode(newMode) {
        const m = String(newMode || "frosted").toLowerCase();
        glassMode = (m === "solid") ? "solid" : "frosted";
        liquidGlass = false;
        blurPreset = (glassMode === "solid") ? "solid" : (blurPreset === "solid" ? "silk" : blurPreset);
        applyHyprAppearance();
    }

    function setGlassProp(prop, val) {
        stateAdapter[prop] = val;
        stateFile.writeAdapter();
    }

    function applyBlurPreset(presetId) {
        applyGlassPreset(presetId);
    }

    function applyGlassPreset(presetId) {
        // Kova 6 curated Kawase Frosted & Solid Matte presets (zero Liquid Glass shaders)
        const id = String(presetId || "silk").toLowerCase();
        liquidGlass = false;
        if (id === "solid" || id === "matte") {
            glassMode = "solid";
            blurPreset = "solid";
            activeOpacity = 1.00;
        } else if (id === "airy" || id === "crystal") {
            glassMode = "frosted";
            blurPreset = "airy";
            frostedOpacity = 0.54;
            blurSize = 6;
            blurPasses = 2;
            blurVibrancy = 0.28;
            blurContrast = 1.04;
            blurBrightness = 1.02;
            blurNoise = 0.006;
            activeOpacity = 0.90;
        } else if (id === "velvet") {
            glassMode = "frosted";
            blurPreset = "velvet";
            frostedOpacity = 0.82;
            blurSize = 10;
            blurPasses = 4;
            blurVibrancy = 0.30;
            blurContrast = 1.08;
            blurBrightness = 0.92;
            blurNoise = 0.014;
            activeOpacity = 0.95;
        } else if (id === "smoked" || id === "dense" || id === "obsidian") {
            glassMode = "frosted";
            blurPreset = "smoked";
            frostedOpacity = 0.88;
            blurSize = 8;
            blurPasses = 3;
            blurVibrancy = 0.10;
            blurContrast = 1.14;
            blurBrightness = 0.82;
            blurNoise = 0.028;
            activeOpacity = 0.96;
        } else if (id === "vivid") {
            glassMode = "frosted";
            blurPreset = "vivid";
            frostedOpacity = 0.64;
            blurSize = 9;
            blurPasses = 4;
            blurVibrancy = 0.48;
            blurContrast = 1.16;
            blurBrightness = 1.06;
            blurNoise = 0.008;
            activeOpacity = 0.92;
        } else {
            // "silk" / "balanced" / Kova signature default
            glassMode = "frosted";
            blurPreset = "silk";
            frostedOpacity = 0.74;
            blurSize = 6;
            blurPasses = 3;
            blurVibrancy = 0.22;
            blurContrast = 1.04;
            blurBrightness = 1.00;
            blurNoise = 0.012;
            activeOpacity = 0.94;
        }
        applyHyprAppearance();
    }

    function toggleSurfaceMode() {
        setGlassMode(glassMode === "solid" ? "frosted" : "solid");
        showStatusOsd(
            glassMode === "solid" ? "󰆢" : "󰂵",
            glassMode === "solid" ? "Solid Matte" : "Frosted Blur",
            glassMode === "solid" ? "0% blur GPU" : "Native Kawase",
            glassMode !== "solid"
        );
    }

    function toggleLiquidGlass() {
        toggleSurfaceMode();
    }

    function applyThemeBundle(bundleId) {
        const bundles = {
            expressive: {
                name: I18n.t("bundleExpressive"),
                glassPreset: "silk", barStyle: "crown", barPosition: "top",
                cornerProfile: "pill", uiDensity: "comfortable", workspaceStyle: "bars",
                screenFrame: true, animSpeed: "snappy", rounding: 18, gapsOut: 12, gapsIn: 6,
                fontUiFamily: "Inter", colorPreset: "matugen", mode: "dark"
            },
            terminal: {
                name: I18n.t("bundleTerminal"),
                glassPreset: "solid", barStyle: "attached", barPosition: "top",
                cornerProfile: "sharp", uiDensity: "compact", workspaceStyle: "numbers",
                screenFrame: false, animSpeed: "instant", rounding: 4, gapsOut: 4, gapsIn: 3,
                fontUiFamily: "JetBrainsMono Nerd Font", colorPreset: "tokyo-night", mode: "dark"
            },
            frost: {
                name: I18n.t("bundleFrost"),
                glassPreset: "airy", barStyle: "floating", barPosition: "top",
                cornerProfile: "soft", uiDensity: "comfortable", workspaceStyle: "dots",
                screenFrame: false, animSpeed: "smooth", rounding: 16, gapsOut: 14, gapsIn: 8,
                fontUiFamily: "Inter", colorPreset: "nord", mode: "dark"
            },
            neon: {
                name: I18n.t("bundleNeon"),
                glassPreset: "vivid", barStyle: "island", barPosition: "top",
                cornerProfile: "pill", uiDensity: "comfortable", workspaceStyle: "lines",
                screenFrame: false, animSpeed: "bouncy", rounding: 20, gapsOut: 12, gapsIn: 6,
                fontUiFamily: "Inter", colorPreset: "dracula", mode: "dark"
            },
            minimal: {
                name: I18n.t("bundleMinimal"),
                glassPreset: "smoked", barStyle: "pills", barPosition: "top",
                cornerProfile: "soft", uiDensity: "compact", workspaceStyle: "dots",
                screenFrame: false, animSpeed: "minimal", rounding: 12, gapsOut: 16, gapsIn: 8,
                fontUiFamily: "Inter", colorPreset: "catppuccin-mocha", mode: "dark"
            },
            espresso: {
                name: I18n.t("bundleEspresso"),
                glassPreset: "velvet", barStyle: "crown", barPosition: "top",
                cornerProfile: "soft", uiDensity: "comfortable", workspaceStyle: "roman",
                screenFrame: true, animSpeed: "smooth", rounding: 16, gapsOut: 10, gapsIn: 6,
                fontUiFamily: "Inter", colorPreset: "gruvbox-dark", mode: "dark"
            }
        };
        const b = bundles[String(bundleId || "").toLowerCase()];
        if (!b) return;

        if (!_preBundleSnapshot) {
            _preBundleSnapshot = {
                glassMode: stateAdapter.glassMode,
                blurPreset: stateAdapter.blurPreset,
                frostedOpacity: stateAdapter.frostedOpacity,
                blurSize: stateAdapter.blurSize,
                blurPasses: stateAdapter.blurPasses,
                blurVibrancy: stateAdapter.blurVibrancy,
                blurContrast: stateAdapter.blurContrast,
                blurBrightness: stateAdapter.blurBrightness,
                blurNoise: stateAdapter.blurNoise,
                barStyle: stateAdapter.barStyle,
                barPosition: stateAdapter.barPosition,
                cornerProfile: stateAdapter.cornerProfile,
                uiDensity: stateAdapter.uiDensity,
                workspaceStyle: stateAdapter.workspaceStyle,
                screenFrame: stateAdapter.screenFrame,
                animSpeed: stateAdapter.animSpeed,
                springStiffness: stateAdapter.springStiffness,
                springDamping: stateAdapter.springDamping,
                animDurationScale: stateAdapter.animDurationScale,
                bezierX1: stateAdapter.bezierX1,
                bezierY1: stateAdapter.bezierY1,
                bezierX2: stateAdapter.bezierX2,
                bezierY2: stateAdapter.bezierY2,
                animWindowStyle: stateAdapter.animWindowStyle,
                animLayerStyle: stateAdapter.animLayerStyle,
                rounding: stateAdapter.rounding,
                gapsOut: stateAdapter.gapsOut,
                gapsIn: stateAdapter.gapsIn,
                activeOpacity: stateAdapter.activeOpacity,
                fontUiFamily: stateAdapter.fontUiFamily,
                colorPreset: stateAdapter.colorPreset,
                mode: stateAdapter.mode,
                activeThemeBundle: stateAdapter.activeThemeBundle
            };
        }

        stateAdapter.barStyle = b.barStyle;
        if (b.barStyle === "island" && (stateAdapter.barPosition === "left" || stateAdapter.barPosition === "right")) {
            stateAdapter.barPosition = "top";
        }
        stateAdapter.cornerProfile = b.cornerProfile;
        stateAdapter.uiDensity = b.uiDensity;
        stateAdapter.workspaceStyle = b.workspaceStyle;
        stateAdapter.screenFrame = b.screenFrame;
        stateAdapter.rounding = b.rounding;
        stateAdapter.gapsOut = b.gapsOut;
        stateAdapter.gapsIn = b.gapsIn;
        stateAdapter.fontUiFamily = b.fontUiFamily;
        stateAdapter.activeThemeBundle = String(bundleId).toLowerCase();

        applyGlassPreset(b.glassPreset);
        setAnimSpeed(b.animSpeed);

        if (!stateAdapter.bundleKeepWallColors && b.colorPreset) {
            if (b.colorPreset === "matugen") {
                colorPreset = "matugen";
                mode = b.mode || "dark";
                stateFile.writeAdapter();
                Quickshell.execDetached([
                    root.bin("rice-theme"),
                    "--mode", mode,
                    "--scheme", scheme
                ]);
            } else {
                setColorPreset(b.colorPreset);
            }
        }
        showStatusOsd("󰏘", b.name, stateAdapter.bundleKeepWallColors ? "Matugen kept" : b.colorPreset, true);
    }

    function revertThemeBundle() {
        if (!_preBundleSnapshot) return;
        const s = _preBundleSnapshot;
        _preBundleSnapshot = null;

        const prevPreset = stateAdapter.colorPreset;
        const prevMode = stateAdapter.mode;

        stateAdapter.glassMode = s.glassMode;
        stateAdapter.blurPreset = s.blurPreset;
        stateAdapter.frostedOpacity = s.frostedOpacity;
        stateAdapter.blurSize = s.blurSize;
        stateAdapter.blurPasses = s.blurPasses;
        stateAdapter.blurVibrancy = s.blurVibrancy;
        stateAdapter.blurContrast = s.blurContrast;
        stateAdapter.blurBrightness = s.blurBrightness;
        stateAdapter.blurNoise = s.blurNoise;
        stateAdapter.barStyle = s.barStyle;
        stateAdapter.barPosition = s.barPosition;
        stateAdapter.cornerProfile = s.cornerProfile;
        stateAdapter.uiDensity = s.uiDensity;
        stateAdapter.workspaceStyle = s.workspaceStyle;
        stateAdapter.screenFrame = s.screenFrame;
        stateAdapter.rounding = s.rounding;
        stateAdapter.gapsOut = s.gapsOut;
        stateAdapter.gapsIn = s.gapsIn;
        stateAdapter.activeOpacity = s.activeOpacity;
        stateAdapter.fontUiFamily = s.fontUiFamily;
        stateAdapter.activeThemeBundle = s.activeThemeBundle || "";

        applyHyprAppearance();
        stateAdapter.animSpeed = s.animSpeed || "snappy";
        if (s.springStiffness !== undefined) stateAdapter.springStiffness = s.springStiffness;
        if (s.springDamping !== undefined) stateAdapter.springDamping = s.springDamping;
        if (s.animDurationScale !== undefined) stateAdapter.animDurationScale = s.animDurationScale;
        if (s.bezierX1 !== undefined) stateAdapter.bezierX1 = s.bezierX1;
        if (s.bezierY1 !== undefined) stateAdapter.bezierY1 = s.bezierY1;
        if (s.bezierX2 !== undefined) stateAdapter.bezierX2 = s.bezierX2;
        if (s.bezierY2 !== undefined) stateAdapter.bezierY2 = s.bezierY2;
        if (s.animWindowStyle !== undefined) stateAdapter.animWindowStyle = s.animWindowStyle;
        if (s.animLayerStyle !== undefined) stateAdapter.animLayerStyle = s.animLayerStyle;
        stateFile.writeAdapter();
        hyprAnimReloadTimer.restart();

        if (prevPreset !== s.colorPreset || prevMode !== s.mode) {
            if (s.colorPreset === "matugen") {
                colorPreset = "matugen";
                mode = s.mode || "dark";
                stateFile.writeAdapter();
                Quickshell.execDetached([
                    root.bin("rice-theme"),
                    "--mode", mode,
                    "--scheme", scheme
                ]);
            } else {
                setColorPreset(s.colorPreset);
            }
        }
        showStatusOsd("󰕌", I18n.t("bundleRevert"), "Previous look restored", false);
    }

    function applyGameModeHypr() {
        if (!Compositor.isHyprland || !gameMode) return;
        const animOn = stateAdapter.gameKeepAnims && (animSpeed !== "instant");
        const blurOn = stateAdapter.gameKeepBlur && (glassMode !== "solid");
        const shadowOn = stateAdapter.gameKeepShadows && !!shadowEnabled;
        const rnd = stateAdapter.gameKeepShadows ? Math.round(rounding) : 0;
        const actOp = blurOn ? Math.max(0.75, Math.min(1.0, Number(activeOpacity) || 0.94)) : 1.0;
        const inactOp = blurOn ? Math.max(0.70, Math.min(1.0, actOp - 0.05)) : 1.0;
        const gIn = stateAdapter.gameKeepShadows ? Math.round(gapsIn) : 0;
        const gOut = stateAdapter.gameKeepShadows ? Math.round(gapsOut) : 0;
        const lua = "hl.config({animations={enabled=" + (animOn ? "true" : "false")
            + "},decoration={blur={enabled=" + (blurOn ? "true" : "false")
            + "},shadow={enabled=" + (shadowOn ? "true" : "false")
            + "},rounding=" + rnd
            + ",active_opacity=" + actOp.toFixed(2)
            + ",inactive_opacity=" + inactOp.toFixed(2)
            + "},general={gaps_in=" + gIn + ",gaps_out=" + gOut + "}})";
        Quickshell.execDetached(["hyprctl", "eval", lua]);
    }

    function setGameMode(enable, isAuto, triggerName) {
        const next = !!enable;
        if (next === gameMode) return;
        gameMode = next;
        gameModeAutoTriggered = next && !!isAuto;
        gameModeTriggerApp = next ? (triggerName || "") : "";

        if (gameMode) {
            applyGameModeHypr();

            // Optional Smart Routine: Auto Gaming EQ (saves exact pre-game EQ snapshot)
            if (stateAdapter.routineGameAutoEq) {
                _preGameEqSnap = {
                    enabled: eqEnabled,
                    preset: eqPreset,
                    bands: eqBands.slice()
                };
                applyEqPreset("Gaming", [-2, -1, 0, 1, 2.5, 3, 4.5, 5, 3, 1]);
            }

            // Optional Smart Routine: Auto Digital Vibrance GPU Shader (saves pre-game shader)
            if (stateAdapter.routineGameAutoVibrance) {
                _preGameShaderSnap = {
                    shader: screenShader,
                    strength: screenShaderStrength
                };
                if (screenShader !== "vibrance") {
                    applyScreenShader("vibrance", 1.25);
                }
            }

            showStatusOsd("󰊴", gameModeAutoTriggered ? "Auto Game Mode ON" : "Game Mode ON", (triggerName ? (triggerName + " · ") : "") + "Blur & anims paused", true);
        } else {
            if (Compositor.isHyprland) {
                const animOn = (animSpeed !== "instant") ? "true" : "false";
                Quickshell.execDetached(["hyprctl", "eval", "hl.config({animations={enabled=" + animOn + "},decoration={shadow={enabled=" + (shadowEnabled ? "true" : "false") + "}}})"]);
            }
            applyHyprAppearance();

            // Restore pre-game EQ snapshot cleanly
            if (_preGameEqSnap) {
                const eqS = _preGameEqSnap;
                _preGameEqSnap = null;
                if (eqS.enabled) {
                    applyEqPreset(eqS.preset || "Custom", eqS.bands);
                } else if (eqEnabled) {
                    toggleEq();
                }
            }

            // Restore pre-game GPU Screen Shader cleanly
            if (_preGameShaderSnap) {
                const shS = _preGameShaderSnap;
                _preGameShaderSnap = null;
                applyScreenShader(shS.shader || "off", shS.strength);
            }

            showStatusOsd("󰊴", "Game Mode OFF", "Appearance restored", false);
        }
    }

    function toggleGameMode() {
        setGameMode(!gameMode, false, "");
    }

    function evaluateAutoGameMode() {
        const mons = Compositor.monitors || [];
        const wins = Compositor.windows || [];
        if (!gameModeAutoFullscreen || wins.length === 0) {
            if (gameMode && gameModeAutoTriggered) setGameMode(false, false, "");
            return;
        }
        const activeWsIds = {};
        for (let i = 0; i < mons.length; i++) {
            if (mons[i] && mons[i].activeWorkspaceId > 0) {
                activeWsIds[mons[i].activeWorkspaceId] = true;
            }
        }
        const nonGameRe = /(firefox|chromium|google-chrome|brave|vivaldi|zen|librewolf|mpv|vlc|celluloid|imv|loupe|kitty|alacritty|foot|wezterm|code|obsidian)/i;
        const knownGameRe = /(gamescope|steam_app_|lutris|heroic|retroarch|minecraft|osu!|cs2|dota2|factorio|\.exe$)/i;
        const customNeedles = String(stateAdapter.routineGameClassesCsv || "")
            .split(",")
            .map(s => s.trim().toLowerCase())
            .filter(s => s.length > 0);

        let detectedApp = "";
        for (let j = 0; j < wins.length; j++) {
            const w = wins[j];
            if (!w || w.hidden) continue;
            if (mons.length > 0 && !activeWsIds[w.wsId]) continue;

            const cls = String(w.appClass || "");
            const clsLow = cls.toLowerCase();
            const title = String(w.title || cls || "");

            let customHit = false;
            for (let k = 0; k < customNeedles.length; k++) {
                if (clsLow.includes(customNeedles[k]) || title.toLowerCase().includes(customNeedles[k])) {
                    customHit = true;
                    break;
                }
            }

            if (customHit || clsLow === "gamescope" || knownGameRe.test(cls)) {
                detectedApp = title || cls;
                break;
            }
            if (w.fullscreen && cls.length > 0 && !nonGameRe.test(cls)) {
                detectedApp = title || cls;
                break;
            }
        }

        if (detectedApp.length > 0) {
            if (!gameMode) setGameMode(true, true, detectedApp);
        } else if (gameMode && gameModeAutoTriggered) {
            setGameMode(false, false, "");
        }
    }

    property Timer nightLightTimer: Timer {
        interval: 80
        repeat: false
        onTriggered: {
            if (!Compositor.isHyprland) return;
            const t = Math.max(1500, Math.min(6500, Math.round(Number(root.nightLightTemp) || 4200)));
            const cmd = root.nightLight
                ? "(pgrep -x hyprsunset >/dev/null || (nohup hyprsunset >/dev/null 2>&1 & sleep 0.3)); hyprctl hyprsunset temperature " + t
                : "(pgrep -x hyprsunset >/dev/null && hyprctl hyprsunset identity) || true";
            Quickshell.execDetached(["sh", "-c", cmd]);
        }
    }

    function applyNightLight() {
        stateFile.writeAdapter();
        nightLightTimer.restart();
    }

    function toggleNightLight() {
        nightLight = !nightLight;
        applyNightLight();
    }

    function setNightLightTemp(tempK) {
        nightLightTemp = Math.max(2500, Math.min(6000, Math.round(tempK)));
        if (nightLight) {
            applyNightLight();
        } else {
            stateFile.writeAdapter();
        }
    }

    function setWeatherLocation(city, lat, lon) {
        weatherCity = city;
        weatherLat = lat;
        weatherLon = lon;
        stateFile.writeAdapter();
        WeatherService.refresh();
    }

    function showEqStatus(msg, isErr) {
        eqStatusMessage = msg || "";
        eqStatusError = !!isErr;
        eqStatusTimer.restart();
    }

    function saveCurrentEqForDevice(sinkName) {
        if (!eqAutoProfile || !sinkName || sinkName === "vitrum_eq_sink") return;
        const map = Object.assign({}, eqDeviceProfiles);
        map[sinkName] = {
            preset: eqPreset || "Custom",
            bands: eqBands.slice()
        };
        eqDeviceProfilesJson = JSON.stringify(map);
        stateFile.writeAdapter();
    }

    function getSavedEqForDevice(sinkName) {
        if (!sinkName || sinkName === "vitrum_eq_sink") return null;
        const prof = eqDeviceProfiles[sinkName];
        if (prof && Array.isArray(prof.bands) && prof.bands.length >= 10) {
            return {
                preset: String(prof.preset || "Custom"),
                bands: prof.bands.slice(0, 10).map(v => Math.max(-12.0, Math.min(12.0, Number(v) || 0.0)))
            };
        }
        return null;
    }

    function applySavedEqForDevice(sinkName, silent) {
        if (!eqAutoProfile || !sinkName || sinkName === "vitrum_eq_sink") return null;
        const prof = getSavedEqForDevice(sinkName);
        if (!prof) return null;
        eqPreset = prof.preset;
        eqBandsCsv = prof.bands.map(v => v.toFixed(1)).join(",");
        stateFile.writeAdapter();
        if (!silent) {
            showEqStatus(I18n.t("eqSwitchedProfile") + ": " + prof.preset, false);
        }
        return prof.bands;
    }

    function toggleEqAutoProfile() {
        eqAutoProfile = !eqAutoProfile;
        stateFile.writeAdapter();
        if (eqAutoProfile && AudioService.activeHardwareSinkName.length > 0) {
            saveCurrentEqForDevice(AudioService.activeHardwareSinkName);
        }
    }

    function removeCustomEqPreset(name) {
        const next = eqCustomPresets.filter(p => p && p.name !== name);
        eqCustomPresetsJson = JSON.stringify(next);
        stateFile.writeAdapter();
    }

    function exportEqJson() {
        if (eqExportProc.running) return;
        eqExportProc.running = true;
    }

    function importEqFromClipboard() {
        if (eqImportProc.running) return;
        eqImportProc.running = true;
    }

    function toggleEq() {
        eqEnabled = !eqEnabled;
        stateFile.writeAdapter();
        const script = root.bin("qs-eq");
        if (eqEnabled) {
            if (eqAutoProfile && AudioService.activeHardwareSinkName.length > 0) {
                const loaded = applySavedEqForDevice(AudioService.activeHardwareSinkName, true);
                if (!loaded) saveCurrentEqForDevice(AudioService.activeHardwareSinkName);
            }
            Quickshell.execDetached([script, "on"].concat(eqBands.map(v => v.toFixed(1))));
            AudioService.syncEqTargetDelayed();
        } else {
            Quickshell.execDetached([script, "off"]);
        }
    }

    function setEqBand(idx, dbVal) {
        if (idx < 0 || idx >= 10) return;
        const arr = eqBands.slice();
        arr[idx] = Math.max(-12.0, Math.min(12.0, Math.round(dbVal * 2.0) / 2.0));
        eqPreset = "Custom";
        eqBandsCsv = arr.map(v => v.toFixed(1)).join(",");
        eqApplyTimer.restart();
    }

    function applyEqPreset(name, values) {
        const arr = [];
        for (let i = 0; i < 10; i++) {
            const v = (values && i < values.length) ? values[i] : 0.0;
            arr.push(Math.max(-12.0, Math.min(12.0, v)));
        }
        eqPreset = name;
        eqBandsCsv = arr.map(v => v.toFixed(1)).join(",");
        if (eqAutoProfile && AudioService.activeHardwareSinkName.length > 0) {
            saveCurrentEqForDevice(AudioService.activeHardwareSinkName);
        }
        const script = root.bin("qs-eq");
        if (!eqEnabled && name !== "Flat") {
            eqEnabled = true;
            stateFile.writeAdapter();
            Quickshell.execDetached([script, "on"].concat(arr.map(v => v.toFixed(1))));
            AudioService.syncEqTargetDelayed();
        } else {
            stateFile.writeAdapter();
            if (eqEnabled) {
                Quickshell.execDetached([script, "set"].concat(arr.map(v => v.toFixed(1))));
            }
        }
    }

    function applyWallpaper(path, targetOutput) {
        if (!path || path.length === 0) return;
        wallColorTimer.stop();
        if (wallColorProc.running) wallColorProc.running = false;
        stateAdapter.liveWallSat = 0;
        stateAdapter.liveWallHue = 0;
        stateAdapter.liveWallBright = 0;
        const out = String(targetOutput || "").trim();
        if (out.length > 0) {
            const mw = Object.assign({}, monitorWallpapers);
            mw[out] = path;
            monitorWallpapersJson = JSON.stringify(mw);
            stateFile.writeAdapter();
            Quickshell.execDetached([
                root.bin("rice-theme"),
                "--wallpaper", path,
                "--output", out
            ]);
        } else {
            currentWallpaper = path;
            monitorWallpapersJson = "{}";
            stateFile.writeAdapter();
            Quickshell.execDetached([
                root.bin("rice-theme"),
                "--wallpaper", path
            ]);
        }
    }

    function setColorPreset(presetId) {
        colorPreset = presetId;
        if (presetId === "catppuccin-latte") mode = "light";
        else if (presetId !== "matugen") mode = "dark";
        stateFile.writeAdapter();
        Quickshell.execDetached([
            root.bin("qs-theme"),
            "apply", presetId
        ]);
    }

    function toggleMode() {
        if (colorPreset === "catppuccin-mocha") {
            setColorPreset("catppuccin-latte");
            return;
        }
        if (colorPreset === "catppuccin-latte") {
            setColorPreset("catppuccin-mocha");
            return;
        }
        colorPreset = "matugen";
        mode = (mode === "dark") ? "light" : "dark";
        stateFile.writeAdapter();
        Quickshell.execDetached([
            root.bin("rice-theme"),
            "--mode", mode,
            "--scheme", scheme
        ]);
    }

    function setScheme(newScheme) {
        colorPreset = "matugen";
        scheme = newScheme;
        stateFile.writeAdapter();
        Quickshell.execDetached([
            root.bin("rice-theme"),
            "--mode", mode,
            "--scheme", scheme
        ]);
    }

    function setLang(code) {
        const supported = ["en", "pl", "fr", "de", "es"];
        const target = supported.indexOf(String(code || "en").toLowerCase()) >= 0
            ? String(code).toLowerCase()
            : "en";
        if (lang === target) return;
        lang = target;
        stateFile.writeAdapter();
    }

    function toggleLang() {
        const order = ["en", "pl", "fr", "de", "es"];
        const idx = order.indexOf(lang);
        const next = order[(idx + 1) % order.length];
        setLang(next);
        const labels = {
            en: "Language: English",
            pl: "Język: Polski",
            fr: "Langue : Français",
            de: "Sprache: Deutsch",
            es: "Idioma: Español"
        };
        Quickshell.execDetached(["notify-send", "-a", "Kova", labels[next] || "Language Updated", "Kova UI language applied."]);
    }

    function setKeyboardLayout(layout, variant, options) {
        const cleanLayout = String(layout || "us").trim().replace(/[^a-zA-Z0-9,_-]/g, "");
        if (!cleanLayout) return;
        const cleanVariant = (variant !== undefined && variant !== null)
            ? String(variant).trim().replace(/[^a-zA-Z0-9,_-]/g, "")
            : kbVariant;
        const cleanOptions = (options !== undefined && options !== null)
            ? String(options).trim().replace(/[^a-zA-Z0-9,:_-]/g, "")
            : kbOptions;

        kbLayout = cleanLayout;
        kbVariant = cleanVariant;
        kbOptions = cleanOptions;
        stateFile.writeAdapter();

        if (Compositor.isHyprland) {
            const batch = "keyword input:kb_layout " + cleanLayout
                + " ; keyword input:kb_variant " + cleanVariant
                + " ; keyword input:kb_options " + cleanOptions;
            Quickshell.execDetached(["hyprctl", "--batch", batch]);
        }
        showStatusOsd("󰌌", "Keyboard: " + cleanLayout.toUpperCase(), cleanVariant || "XKB Live", true);
    }

    property Timer hyprAnimReloadTimer: Timer {
        interval: 220
        repeat: false
        onTriggered: {
            if (Compositor.isHyprland) Quickshell.execDetached([root.bin("qs-hypr-sync"), "animations"]);
        }
    }

    property Timer hyprWinReloadTimer: Timer {
        interval: 220
        repeat: false
        onTriggered: {
            if (Compositor.isHyprland) Compositor.reloadConfig();
        }
    }

    function setAnimSpeed(speed) {
        const prev = animSpeed;
        const s = String(speed || "snappy").toLowerCase();
        const valid = ["instant", "snappy", "smooth", "bouncy", "minimal"];
        animSpeed = valid.indexOf(s) >= 0 ? s : "snappy";
        if (animSpeed === "snappy") {
            springStiffness = 420; springDamping = 31; animDurationScale = 1.0;
            bezierX1 = 0.16; bezierY1 = 1.00; bezierX2 = 0.30; bezierY2 = 1.00;
            if (prev === "minimal") { animWindowStyle = "popin"; animLayerStyle = "popin"; }
        } else if (animSpeed === "smooth") {
            springStiffness = 300; springDamping = 26; animDurationScale = 1.0;
            bezierX1 = 0.22; bezierY1 = 1.00; bezierX2 = 0.36; bezierY2 = 1.00;
            if (prev === "minimal") { animWindowStyle = "popin"; animLayerStyle = "popin"; }
        } else if (animSpeed === "bouncy") {
            springStiffness = 390; springDamping = 20; animDurationScale = 1.05;
            bezierX1 = 0.34; bezierY1 = 1.32; bezierX2 = 0.64; bezierY2 = 1.00;
            if (prev === "minimal") { animWindowStyle = "popin"; animLayerStyle = "popin"; }
        } else if (animSpeed === "minimal") {
            springStiffness = 360; springDamping = 36; animDurationScale = 0.85;
            bezierX1 = 0.25; bezierY1 = 0.90; bezierX2 = 0.50; bezierY2 = 1.00;
            animWindowStyle = "fade"; animLayerStyle = "fade";
        }
        stateFile.writeAdapter();
        hyprAnimReloadTimer.restart();
    }

    function setAnimOption(key, value) {
        stateAdapter[key] = value;
        stateFile.writeAdapter();
        hyprAnimReloadTimer.restart();
    }

    function setAnimBezierPreset(x1, y1, x2, y2) {
        stateAdapter.animUseBezier = true;
        stateAdapter.bezierX1 = Math.round(Math.max(0.0, Math.min(1.0, x1)) * 100) / 100;
        stateAdapter.bezierY1 = Math.round(Math.max(-0.4, Math.min(1.6, y1)) * 100) / 100;
        stateAdapter.bezierX2 = Math.round(Math.max(0.0, Math.min(1.0, x2)) * 100) / 100;
        stateAdapter.bezierY2 = Math.round(Math.max(-0.4, Math.min(1.6, y2)) * 100) / 100;
        stateFile.writeAdapter();
        hyprAnimReloadTimer.restart();
    }

    function setHyprWindowOption(key, value) {
        stateAdapter[key] = value;
        stateFile.writeAdapter();
        hyprWinReloadTimer.restart();
    }

    // --- Kova Studio Graphical Keybind Editor (synced to ~/.config/hypr/modules/user_binds.lua) ---
    function syncUserHypr(target) {
        if (!Compositor.isHyprland) return;
        Quickshell.execDetached([root.bin("qs-hypr-sync"), target || "all"]);
    }

    function addUserKeybind(modsStr, keyStr, actionType, commandStr, descStr) {
        const cleanKey = String(keyStr || "").trim().replace(/[^a-zA-Z0-9_]/g, "");
        const cleanCmd = String(commandStr || "").trim();
        if (!cleanKey || !cleanCmd) return false;
        const list = userKeybinds.slice();
        list.unshift({
            id: "kb_" + Date.now(),
            mods: String(modsStr || "SUPER").trim(),
            key: cleanKey,
            actionType: (actionType === "dispatch") ? "dispatch" : "exec",
            command: cleanCmd,
            desc: String(descStr || "").trim() || cleanCmd,
            enabled: true
        });
        userKeybindsAdapter.itemsJson = JSON.stringify(list);
        userKeybindsFile.writeAdapter();
        syncUserHypr("binds");
        return true;
    }

    function toggleUserKeybind(id) {
        const list = userKeybinds.map(b => b && b.id === id ? Object.assign({}, b, { enabled: !b.enabled }) : b);
        userKeybindsAdapter.itemsJson = JSON.stringify(list);
        userKeybindsFile.writeAdapter();
        syncUserHypr("binds");
    }

    function deleteUserKeybind(id) {
        const list = userKeybinds.filter(b => b && b.id !== id);
        userKeybindsAdapter.itemsJson = JSON.stringify(list);
        userKeybindsFile.writeAdapter();
        syncUserHypr("binds");
    }

    // --- Kova Studio Window Rules Editor (synced to ~/.config/hypr/modules/user_rules.lua) ---
    function addWindowRule(matchClass, floating, center, opacityVal, workspaceNum, noBlurVal) {
        const cleanCls = String(matchClass || "").trim();
        if (!cleanCls) return false;
        const list = userWindowRules.slice();
        list.unshift({
            id: "wr_" + Date.now(),
            matchClass: cleanCls,
            floating: !!floating,
            center: !!center,
            pin: false,
            noBlur: !!noBlurVal,
            opacity: Number(opacityVal || 0),
            workspace: parseInt(workspaceNum || 0, 10) || 0,
            enabled: true
        });
        userRulesAdapter.itemsJson = JSON.stringify(list);
        userRulesFile.writeAdapter();
        syncUserHypr("rules");
        return true;
    }

    function toggleActiveWindowSurface() {
        if (!Compositor.isHyprland) return;
        if (activeSurfaceProc.running) return;
        activeSurfaceProc.running = true;
    }

    property Process activeSurfaceProc: Process {
        id: activeSurfaceProc
        command: [root.bin("qs-hypr-sync"), "toggle-active-surface"]
        stdout: StdioCollector {
            id: activeSurfCollector
            waitForEnd: true
            onStreamFinished: {
                try {
                    const d = JSON.parse(String(activeSurfCollector.text || "{}").trim());
                    if (d.ok && d.class) {
                        userRulesFile.reload();
                        root.showStatusOsd(
                            d.solid ? "󰆢" : "󰂵",
                            d.class,
                            d.solid ? "100% Opaque · No Blur" : "Default Frosted Restored",
                            !!d.solid
                        );
                    } else {
                        root.showStatusOsd("󰖲", "No Active Window", "Focus an app window first", false);
                    }
                } catch (e) {}
            }
        }
    }

    function exportStudioProfileFile(filePath) {
        if (studioExportProc.running) return;
        const p = String(filePath || "~/kova-profile.json").trim() || "~/kova-profile.json";
        studioExportProc.command = [root.bin("kova-ctl"), "export-profile", p, "--json"];
        studioExportProc.running = true;
    }

    function importStudioProfileFile(filePath) {
        if (studioImportProc.running) return;
        const p = String(filePath || "~/kova-profile.json").trim() || "~/kova-profile.json";
        studioImportProc.command = [root.bin("kova-ctl"), "import-profile", p, "--json"];
        studioImportProc.running = true;
    }

    property Process studioExportProc: Process {
        id: studioExportProc
        stdout: StdioCollector {
            id: studioExpCollector
            waitForEnd: true
            onStreamFinished: {
                try {
                    const d = JSON.parse(String(studioExpCollector.text || "{}").trim());
                    if (d.ok) {
                        root.showProfileStatus(I18n.t("profFileExported").replace("{path}", d.path || "kova-profile.json"));
                    } else {
                        root.showProfileStatus(I18n.t("profFileWriteErr"));
                    }
                } catch (e) {
                    root.showProfileStatus(I18n.t("profFileWriteErr"));
                }
            }
        }
    }

    property Process studioImportProc: Process {
        id: studioImportProc
        stdout: StdioCollector {
            id: studioImpCollector
            waitForEnd: true
            onStreamFinished: {
                try {
                    const d = JSON.parse(String(studioImpCollector.text || "{}").trim());
                    if (d.ok) {
                        stateFile.reload();
                        profilesFile.reload();
                        userKeybindsFile.reload();
                        userRulesFile.reload();
                        Qt.callLater(() => root.applyHyprAppearance());
                        root.showProfileStatus(I18n.t("profFileImported").replace("{count}", String(d.keys || 0)));
                    } else if (d.error === "not_found") {
                        root.showProfileStatus(I18n.t("profFileMissing").replace("{path}", d.path || ""));
                    } else {
                        root.showProfileStatus(I18n.t("profImportErr"));
                    }
                } catch (e) {
                    root.showProfileStatus(I18n.t("profImportErr"));
                }
            }
        }
    }

    function toggleWindowRule(id) {
        const list = userWindowRules.map(r => r && r.id === id ? Object.assign({}, r, { enabled: !r.enabled }) : r);
        userRulesAdapter.itemsJson = JSON.stringify(list);
        userRulesFile.writeAdapter();
        syncUserHypr("rules");
    }

    function deleteWindowRule(id) {
        const list = userWindowRules.filter(r => r && r.id !== id);
        userRulesAdapter.itemsJson = JSON.stringify(list);
        userRulesFile.writeAdapter();
        syncUserHypr("rules");
    }

    function toggleAwake() {
        awakeMode = !awakeMode;
        if (awakeMode) {
            Quickshell.execDetached(["bash", "-lc", "pkill -x hypridle 2>/dev/null || true"]);
            showStatusOsd("󰅶", "Awake Mode ON", "Screen sleep paused", true);
        } else {
            Quickshell.execDetached(["bash", "-lc", "pgrep -x hypridle >/dev/null 2>&1 || (nohup hypridle >/dev/null 2>&1 &)"]);
            showStatusOsd("󰅶", "Awake Mode OFF", "Idle timer resumed", false);
        }
    }

    // --- Kova Visual Profiles (Saved to ~/.config/quickshell/profiles.json) ---
    function showProfileStatus(msg) {
        profileStatusMsg = String(msg || "");
        profileStatusTimer.restart();
    }

    property Timer profileStatusTimer: Timer {
        interval: 2600
        repeat: false
        onTriggered: root.profileStatusMsg = ""
    }

    function saveProfile(rawName) {
        const clean = String(rawName || "").trim();
        const fallback = "Look " + (profilesList.length + 1);
        const name = clean.length > 0 ? clean.slice(0, 42) : fallback;
        const list = profilesList.slice();
        const existingIdx = list.findIndex(p => p && String(p.name || "").toLowerCase() === name.toLowerCase());
        const id = existingIdx >= 0 ? String(list[existingIdx].id || ("p_" + Date.now())) : ("p_" + Date.now());
        const snap = {
            id: id,
            name: name,
            createdAt: Date.now(),
            wallpaper: currentWallpaper,
            colorPreset: colorPreset,
            mode: mode,
            scheme: scheme,
            customAccent: customAccent,
            accentVibrancy: accentVibrancy,
            glassMode: glassMode,
            blurPreset: blurPreset,
            frostedOpacity: frostedOpacity,
            blurSize: blurSize,
            blurPasses: blurPasses,
            blurVibrancy: blurVibrancy,
            blurContrast: blurContrast,
            blurBrightness: blurBrightness,
            blurNoise: blurNoise,
            activeOpacity: activeOpacity,
            uiDensity: uiDensity,
            cornerProfile: cornerProfile,
            popupStyle: popupStyle,
            fontUiFamily: fontUiFamily,
            fontMonoFamily: fontMonoFamily,
            barStyle: barStyle,
            barPosition: barPosition,
            barHeight: barHeight,
            rounding: rounding,
            gapsIn: gapsIn,
            gapsOut: gapsOut,
            animSpeed: animSpeed,
            animDurationScale: animDurationScale,
            animWindowStyle: animWindowStyle,
            animWorkspaceStyle: animWorkspaceStyle,
            animLayerStyle: animLayerStyle,
            springStiffness: springStiffness,
            springDamping: springDamping,
            animWindowsEnabled: animWindowsEnabled,
            animWorkspacesEnabled: animWorkspacesEnabled,
            animLayersEnabled: animLayersEnabled,
            animBorderEnabled: animBorderEnabled,
            customWidgetsJson: String(stateAdapter.customWidgetsJson || "{}"),
            widgetScalesJson: String(stateAdapter.widgetScalesJson || "{}"),
            widgetShapesJson: String(stateAdapter.widgetShapesJson || "{}"),
            widgetOpacitiesJson: String(stateAdapter.widgetOpacitiesJson || "{}"),
            widgetLocksJson: String(stateAdapter.widgetLocksJson || "{}")
        };
        if (existingIdx >= 0) list.splice(existingIdx, 1);
        list.unshift(snap);
        profilesAdapter.itemsJson = JSON.stringify(list);
        profilesFile.writeAdapter();
        activeProfileId = id;
        stateFile.writeAdapter();
        showProfileStatus(I18n.t("profSavedToast") + ": " + name);
    }

    function applyProfile(id) {
        const p = profilesList.find(it => it && it.id === id);
        if (!p) return;
        const prevWall = currentWallpaper;
        const prevPreset = colorPreset;
        const prevMode = mode;
        const prevScheme = scheme;

        const clampNum = (v, lo, hi, fb) => {
            const n = Number(v);
            return isFinite(n) ? Math.max(lo, Math.min(hi, n)) : fb;
        };
        const enumVal = (v, allowed, fb) => allowed.indexOf(String(v || "")) >= 0 ? String(v) : fb;

        if (p.glassMode !== undefined) glassMode = enumVal(p.glassMode, ["frosted", "solid"], "frosted");
        if (p.blurPreset !== undefined) blurPreset = String(p.blurPreset || "").slice(0, 32);
        if (p.frostedOpacity !== undefined) frostedOpacity = clampNum(p.frostedOpacity, 0.45, 0.99, frostedOpacity);
        if (p.blurSize !== undefined) blurSize = Math.round(clampNum(p.blurSize, 0, 24, blurSize));
        if (p.blurPasses !== undefined) blurPasses = Math.round(clampNum(p.blurPasses, 0, 8, blurPasses));
        if (p.blurVibrancy !== undefined) blurVibrancy = clampNum(p.blurVibrancy, 0.0, 1.0, blurVibrancy);
        if (p.blurContrast !== undefined) blurContrast = clampNum(p.blurContrast, 0.5, 2.0, blurContrast);
        if (p.blurBrightness !== undefined) blurBrightness = clampNum(p.blurBrightness, 0.5, 2.0, blurBrightness);
        if (p.blurNoise !== undefined) blurNoise = clampNum(p.blurNoise, 0.0, 0.15, blurNoise);
        if (p.activeOpacity !== undefined) activeOpacity = clampNum(p.activeOpacity, 0.5, 1.0, activeOpacity);
        if (p.uiDensity !== undefined) uiDensity = enumVal(p.uiDensity, ["compact", "comfortable", "spacious"], uiDensity);
        if (p.cornerProfile !== undefined) cornerProfile = enumVal(p.cornerProfile, ["sharp", "soft", "pill"], cornerProfile);
        if (p.popupStyle !== undefined) popupStyle = enumVal(p.popupStyle, ["attached", "floating"], popupStyle);
        if (p.fontUiFamily !== undefined) fontUiFamily = String(p.fontUiFamily || "Inter").replace(/[\r\n]/g, "").slice(0, 80);
        if (p.fontMonoFamily !== undefined) fontMonoFamily = String(p.fontMonoFamily || "JetBrainsMono Nerd Font").replace(/[\r\n]/g, "").slice(0, 80);
        if (p.barStyle !== undefined) barStyle = enumVal(p.barStyle, ["pills", "crown", "floating", "attached", "island"], barStyle);
        if (p.barPosition !== undefined) barPosition = enumVal(p.barPosition, ["top", "bottom", "left", "right"], barPosition);
        if ((barPosition === "left" || barPosition === "right") && barStyle === "island") barStyle = "crown";
        if (p.barHeight !== undefined) barHeight = Math.round(clampNum(p.barHeight, 28, 64, barHeight));
        if (p.rounding !== undefined) rounding = Math.round(clampNum(p.rounding, 0, 32, rounding));
        if (p.gapsIn !== undefined) gapsIn = Math.round(clampNum(p.gapsIn, 0, 32, gapsIn));
        if (p.gapsOut !== undefined) gapsOut = Math.round(clampNum(p.gapsOut, 0, 48, gapsOut));
        if (p.animSpeed !== undefined) animSpeed = enumVal(p.animSpeed, ["instant", "snappy", "smooth", "bouncy", "minimal"], animSpeed);
        if (p.animDurationScale !== undefined) animDurationScale = clampNum(p.animDurationScale, 0.25, 2.5, animDurationScale);
        if (p.animWindowStyle !== undefined) animWindowStyle = String(p.animWindowStyle || "").replace(/[^a-zA-Z0-9_-]/g, "").slice(0, 32);
        if (p.customWidgetsJson !== undefined) stateAdapter.customWidgetsJson = String(p.customWidgetsJson || "{}");
        if (p.widgetScalesJson !== undefined) stateAdapter.widgetScalesJson = String(p.widgetScalesJson || "{}");
        if (p.widgetShapesJson !== undefined) stateAdapter.widgetShapesJson = String(p.widgetShapesJson || "{}");
        if (p.widgetOpacitiesJson !== undefined) stateAdapter.widgetOpacitiesJson = String(p.widgetOpacitiesJson || "{}");
        if (p.widgetLocksJson !== undefined) stateAdapter.widgetLocksJson = String(p.widgetLocksJson || "{}");
        if (p.animWorkspaceStyle !== undefined) animWorkspaceStyle = String(p.animWorkspaceStyle || "").replace(/[^a-zA-Z0-9_-]/g, "").slice(0, 32);
        if (p.animLayerStyle !== undefined) animLayerStyle = String(p.animLayerStyle || "").replace(/[^a-zA-Z0-9_-]/g, "").slice(0, 32);
        if (p.springStiffness !== undefined) springStiffness = Math.round(clampNum(p.springStiffness, 100, 900, springStiffness));
        if (p.springDamping !== undefined) springDamping = Math.round(clampNum(p.springDamping, 10, 60, springDamping));
        if (p.animWindowsEnabled !== undefined) animWindowsEnabled = !!p.animWindowsEnabled;
        if (p.animWorkspacesEnabled !== undefined) animWorkspacesEnabled = !!p.animWorkspacesEnabled;
        if (p.animLayersEnabled !== undefined) animLayersEnabled = !!p.animLayersEnabled;
        if (p.animBorderEnabled !== undefined) animBorderEnabled = !!p.animBorderEnabled;
        if (p.customAccent !== undefined) {
            const acc = String(p.customAccent || "").trim();
            customAccent = (acc === "" || /^#[0-9a-fA-F]{6}$/.test(acc)) ? acc : "";
        }
        if (p.accentVibrancy !== undefined) accentVibrancy = clampNum(p.accentVibrancy, 0.0, 2.0, accentVibrancy);
        if (p.mode !== undefined) mode = enumVal(p.mode, ["dark", "light"], mode);
        if (p.scheme !== undefined) {
            const sc = String(p.scheme || "").trim();
            if (/^scheme-[a-z0-9-]+$/.test(sc)) scheme = sc;
        }
        if (p.colorPreset !== undefined) {
            const cp = String(p.colorPreset || "").trim();
            if (/^[a-zA-Z0-9_-]{1,40}$/.test(cp)) colorPreset = cp;
        }
        if (p.wallpaper && typeof p.wallpaper === "string") {
            const wp = p.wallpaper.trim();
            if (wp.startsWith("/") && !wp.includes("\n") && !wp.includes("\r")) {
                currentWallpaper = wp;
                wallColorTimer.stop();
                stateAdapter.liveWallSat = 0;
                stateAdapter.liveWallHue = 0;
                stateAdapter.liveWallBright = 0;
            }
        }
        activeProfileId = p.id;

        stateFile.writeAdapter();
        applyHyprAppearance();
        hyprAnimReloadTimer.restart();

        const wallChanged = (currentWallpaper !== prevWall);
        if (colorPreset === "matugen") {
            if (wallChanged || mode !== prevMode || scheme !== prevScheme || prevPreset !== "matugen") {
                Quickshell.execDetached([
                    root.bin("rice-theme"),
                    "--wallpaper", currentWallpaper,
                    "--mode", mode,
                    "--scheme", scheme
                ]);
            }
        } else {
            if (wallChanged && colorPreset !== prevPreset) {
                Quickshell.execDetached([
                    "sh", "-c", "\"$1\" --wallpaper \"$2\" && \"$3\" apply \"$4\"", "_",
                    root.bin("rice-theme"), currentWallpaper,
                    root.bin("qs-theme"), colorPreset
                ]);
            } else if (wallChanged) {
                Quickshell.execDetached([
                    root.bin("rice-theme"),
                    "--wallpaper", currentWallpaper
                ]);
            } else if (colorPreset !== prevPreset) {
                Quickshell.execDetached([
                    root.bin("qs-theme"),
                    "apply", colorPreset
                ]);
            }
        }
        showProfileStatus(I18n.t("profAppliedToast") + ": " + p.name);
        showStatusOsd("󰆓", p.name, (p.mode || "dark") + " · " + (p.barStyle || "pills"), true);
    }

    function deleteProfile(id) {
        const list = profilesList.filter(p => p && p.id !== id);
        profilesAdapter.itemsJson = JSON.stringify(list);
        profilesFile.writeAdapter();
        if (activeProfileId === id) {
            activeProfileId = "";
            stateFile.writeAdapter();
        }
    }

    function exportProfilesToClipboard() {
        const payload = JSON.stringify(profilesList, null, 2);
        Quickshell.execDetached(["wl-copy", "--", payload]);
        showProfileStatus(I18n.t("profExportedToast"));
    }

    function importProfilesFromClipboard() {
        if (profileImportProc.running) return;
        profileImportProc.running = true;
    }

    property Process profileImportProc: Process {
        command: ["wl-paste", "-n"]
        stdout: StdioCollector {
            id: profileImportCollector
            waitForEnd: true
            onStreamFinished: {
                try {
                    const parsed = JSON.parse(String(profileImportCollector.text || "").trim());
                    const incoming = Array.isArray(parsed) ? parsed : (parsed && typeof parsed === "object" ? [parsed] : []);
                    const valid = incoming.filter(p => p && typeof p === "object" && typeof p.name === "string" && p.name.trim().length > 0);
                    if (valid.length === 0) {
                        root.showProfileStatus(I18n.t("profImportErr"));
                        return;
                    }
                    const allowedKeys = [
                        "glassMode", "blurPreset", "frostedOpacity", "blurSize", "blurPasses",
                        "blurVibrancy", "blurContrast", "blurBrightness", "blurNoise", "activeOpacity",
                        "uiDensity", "cornerProfile", "popupStyle", "fontUiFamily", "fontMonoFamily",
                        "barStyle", "barPosition", "barHeight", "rounding", "gapsIn", "gapsOut",
                        "animSpeed", "animDurationScale", "animWindowStyle", "animWorkspaceStyle",
                        "animLayerStyle", "springStiffness", "springDamping", "animWindowsEnabled",
                        "animWorkspacesEnabled", "animLayersEnabled", "animBorderEnabled",
                        "customAccent", "accentVibrancy", "mode", "scheme", "colorPreset", "wallpaper"
                    ];
                    const list = root.profilesList.slice();
                    let added = 0;
                    for (let i = 0; i < valid.length; i++) {
                        const src = valid[i];
                        const item = {
                            id: "p_" + (Date.now() + i),
                            name: String(src.name).trim().slice(0, 42)
                        };
                        for (let k = 0; k < allowedKeys.length; k++) {
                            const key = allowedKeys[k];
                            if (src[key] !== undefined) item[key] = src[key];
                        }
                        const idx = list.findIndex(x => x && String(x.name || "").toLowerCase() === item.name.toLowerCase());
                        if (idx >= 0) list.splice(idx, 1);
                        list.unshift(item);
                        added++;
                    }
                    profilesAdapter.itemsJson = JSON.stringify(list);
                    profilesFile.writeAdapter();
                    root.showProfileStatus(I18n.t("profImportedToast") + " (" + added + ")");
                } catch (e) {
                    root.showProfileStatus(I18n.t("profImportErr"));
                }
            }
        }
    }

    function restartShellClean() {
        Quickshell.execDetached([
            "bash", "-lc",
            "pkill -x quickshell; sleep 0.35; nohup env mesa_glthread=false MALLOC_ARENA_MAX=2 QSG_ATLAS_WIDTH=1024 QSG_ATLAS_HEIGHT=1024 quickshell >/dev/null 2>&1 &"
        ]);
    }

    function runCommand(args) {
        Quickshell.execDetached(args);
    }

    function refreshWallpapers() {
        wallpaperScanner.running = false;
        wallpaperScanner.running = true;
    }

    function refreshClipboard() {
        clipboardScanner.running = false;
        clipboardScanner.running = true;
    }

    function copyClipboardItem(id) {
        Quickshell.execDetached([root.bin("qs-cliphist"), "copy", id]);
        closeAll();
    }

    function pinClipboardItem(id) {
        if (!id) return;
        clipPinProc.running = false;
        clipPinProc.command = [root.bin("qs-cliphist"), "pin", String(id)];
        clipPinProc.running = true;
        showStatusOsd("󰓎", I18n.t("clipPinnedOsd"), I18n.t("clipPinnedOsdSub"), true);
    }

    function unpinClipboardItem(id) {
        if (!id) return;
        clipboardItems = clipboardItems.filter(it => it.id !== id);
        clipPinProc.running = false;
        clipPinProc.command = [root.bin("qs-cliphist"), "unpin", String(id)];
        clipPinProc.running = true;
        showStatusOsd("󰓏", I18n.t("clipUnpinnedOsd"), "", false);
    }

    function deleteClipboardItem(id) {
        clipboardItems = clipboardItems.filter(it => it.id !== id);
        Quickshell.execDetached([root.bin("qs-cliphist"), "delete", id]);
    }

    function wipeClipboard() {
        clipboardItems = (clipboardItems || []).filter(it => it && !!it.pinned);
        Quickshell.execDetached([root.bin("qs-cliphist"), "wipe"]);
    }

    property Timer ccCloseTimer: Timer {
        interval: Math.max(20, root.animMs(170))
        repeat: false
        onTriggered: {
            if (!root.controlCenterOpen) root.controlCenterVisible = false;
        }
    }

    property Timer mediaCloseTimer: Timer {
        interval: Math.max(20, root.animMs(170))
        repeat: false
        onTriggered: {
            if (!root.mediaPopupOpen) root.mediaPopupVisible = false;
        }
    }

    property Timer audioCloseTimer: Timer {
        interval: Math.max(20, root.animMs(170))
        repeat: false
        onTriggered: {
            if (!root.audioPopupOpen) root.audioPopupVisible = false;
        }
    }

    property Timer sysMonCloseTimer: Timer {
        interval: Math.max(20, root.animMs(170))
        repeat: false
        onTriggered: {
            if (!root.sysMonOpen) root.sysMonVisible = false;
        }
    }

    property Timer settingsCloseTimer: Timer {
        interval: Math.max(20, root.animMs(220))
        repeat: false
        onTriggered: {
            if (!root.settingsOpen) root.settingsVisible = false;
        }
    }

    property Timer disksCloseTimer: Timer {
        interval: Math.max(20, root.animMs(220))
        repeat: false
        onTriggered: {
            if (!root.disksOpen) root.disksVisible = false;
        }
    }

    property Timer gameModeCheckTimer: Timer {
        interval: 450
        repeat: false
        onTriggered: root.evaluateAutoGameMode()
    }

    property Timer liveWallPauseTimer: Timer {
        interval: 350
        repeat: false
        onTriggered: root.evaluateLiveWallAutoPause()
    }

    property Connections compositorEventWatcher: Connections {
        target: Compositor
        function onWindowsChanged() {
            if (root.gameModeAutoFullscreen || root.gameModeAutoTriggered) {
                gameModeCheckTimer.restart();
            }
            if (root.liveWallEnabled && root.liveWallAutoPause && root.liveWallKind !== "gif") {
                liveWallPauseTimer.restart();
            }
        }
        function onActiveWorkspaceIdChanged() {
            if (root.gameModeAutoFullscreen || root.gameModeAutoTriggered) {
                gameModeCheckTimer.restart();
            }
            if (root.liveWallEnabled && root.liveWallAutoPause && root.liveWallKind !== "gif") {
                liveWallPauseTimer.restart();
            }
        }
    }

    // Reclaim QML JS/pixmap heap shortly after closing heavy popups
    property Timer gcTimer: Timer {
        interval: 400
        repeat: false
        onTriggered: gc()
    }

    property Timer eqApplyTimer: Timer {
        interval: 45
        repeat: false
        onTriggered: {
            if (root.eqAutoProfile && AudioService.activeHardwareSinkName.length > 0) {
                root.saveCurrentEqForDevice(AudioService.activeHardwareSinkName);
            } else {
                stateFile.writeAdapter();
            }
            if (root.eqEnabled) {
                const script = root.bin("qs-eq");
                Quickshell.execDetached([script, "set"].concat(root.eqBands.map(v => v.toFixed(1))));
            }
        }
    }

    property Timer eqStatusTimer: Timer {
        interval: 2600
        repeat: false
        onTriggered: {
            root.eqStatusMessage = "";
            root.eqStatusError = false;
        }
    }

    property Process eqExportProc: Process {
        command: [root.bin("qs-eq"), "export"]
        stdout: StdioCollector {
            id: eqExportCollector
            waitForEnd: true
            onStreamFinished: {
                try {
                    const res = JSON.parse(String(eqExportCollector.text || "").trim());
                    if (res && res.ok) {
                        root.showEqStatus(I18n.t("eqExported"), false);
                    }
                } catch (e) {}
            }
        }
    }

    property Process eqImportProc: Process {
        command: [root.bin("qs-eq"), "import-clipboard"]
        stdout: StdioCollector {
            id: eqImportCollector
            waitForEnd: true
            onStreamFinished: {
                try {
                    const res = JSON.parse(String(eqImportCollector.text || "").trim());
                    if (res && res.ok && Array.isArray(res.bands) && res.bands.length >= 10) {
                        const presetName = String(res.name || "Imported");
                        const list = root.eqCustomPresets.filter(p => p && p.name !== presetName);
                        list.unshift({ name: presetName, vals: res.bands.slice(0, 10) });
                        root.eqCustomPresetsJson = JSON.stringify(list.slice(0, 8));
                        if (res.deviceProfiles && typeof res.deviceProfiles === "object") {
                            const merged = Object.assign({}, root.eqDeviceProfiles, res.deviceProfiles);
                            root.eqDeviceProfilesJson = JSON.stringify(merged);
                        }
                        root.applyEqPreset(presetName, res.bands);
                        root.showEqStatus(I18n.t("eqImported") + ": " + presetName, false);
                    } else {
                        root.showEqStatus((res && res.error) ? String(res.error) : I18n.t("eqImportFailed"), true);
                    }
                } catch (e) {
                    root.showEqStatus(I18n.t("eqImportFailed"), true);
                }
            }
        }
    }

    // Automatic wallpaper slideshow timer
    property Timer slideshowTimer: Timer {
        interval: Math.max(1, root.slideshowMinutes) * 60000
        repeat: true
        running: root.slideshowEnabled
        onTriggered: root.nextRandomWallpaper()
    }

    // Automatic Day/Night Theme & Night Light schedule check (every 60s)
    property Timer scheduleTimer: Timer {
        interval: 60000
        repeat: true
        running: root.autoThemeSchedule || root.autoNightLight
        triggeredOnStart: true
        onTriggered: root.checkDayNightSchedule()
    }

    // Populate wallpapers list at startup, normalize legacy v3 Liquid Glass state, & check first-run wizard
    Component.onCompleted: {
        let migrated = false;
        if (glassMode !== "frosted" && glassMode !== "solid") {
            glassMode = "frosted";
            migrated = true;
        }
        if (liquidGlass) {
            liquidGlass = false;
            migrated = true;
        }
        if (liveWindowRefraction) {
            liveWindowRefraction = false;
            migrated = true;
        }
        if (audioReactiveGlass) {
            audioReactiveGlass = false;
            migrated = true;
        }
        if (animSpeed === "fast" || animSpeed === "normal") {
            animSpeed = "snappy";
            migrated = true;
        } else if (animSpeed === "relaxed") {
            animSpeed = "smooth";
            migrated = true;
        }
        if (migrated) stateFile.writeAdapter();

        refreshWallpapers();
        parseOsRelease(osReleaseFile.text());
        const h = String(hostNameFile.text() || "").trim();
        if (h.length > 0) hostName = h;
        if (stateAdapter.lockDepthEnabled) {
            requestDepthMask(false);
        }
        if (stateAdapter.nightLight) {
            nightLightTimer.restart();
        }
        firstRunCheckTimer.restart();
    }

    property Timer firstRunCheckTimer: Timer {
        interval: 900
        repeat: false
        onTriggered: {
            if (!root.firstRunDone) {
                root.openWelcome();
            }
        }
    }

    property FileView hostNameFile: FileView {
        id: hostNameFile
        path: "/etc/hostname"
        blockLoading: true
        onLoaded: {
            const h = String(text() || "").trim();
            if (h.length > 0) root.hostName = h;
        }
    }

    property FileView profilesFile: FileView {
        id: profilesFile
        path: root.userDataPath("profiles.json")
        blockLoading: true
        watchChanges: true
        onFileChanged: reload()

        adapter: JsonAdapter {
            id: profilesAdapter
            property string itemsJson: "[]"
        }
    }

    property FileView userKeybindsFile: FileView {
        id: userKeybindsFile
        path: root.userDataPath("user_keybinds.json")
        blockLoading: true
        watchChanges: true
        onFileChanged: reload()

        adapter: JsonAdapter {
            id: userKeybindsAdapter
            property string itemsJson: "[]"
        }
    }

    property FileView userRulesFile: FileView {
        id: userRulesFile
        path: root.userDataPath("user_rules.json")
        blockLoading: true
        watchChanges: true
        onFileChanged: reload()

        adapter: JsonAdapter {
            id: userRulesAdapter
            property string itemsJson: "[]"
        }
    }

    property FileView osReleaseFile: FileView {
        id: osReleaseFile
        path: "/etc/os-release"
        blockLoading: true
        onLoaded: root.parseOsRelease(text())
    }

    property Timer stateReloadDebounce: Timer {
        interval: 80
        repeat: false
        onTriggered: stateFile.reload()
    }

    property FileView stateFile: FileView {
        id: stateFile
        path: root.userDataPath("state.json")
        blockLoading: true
        watchChanges: true
        onFileChanged: stateReloadDebounce.restart()
        onLoaded: {
            let migrated = false;
            if (stateAdapter.glassMode !== "frosted" && stateAdapter.glassMode !== "solid") {
                stateAdapter.glassMode = "frosted";
                migrated = true;
            }
            if (stateAdapter.liquidGlass) {
                stateAdapter.liquidGlass = false;
                migrated = true;
            }
            if (stateAdapter.liveWindowRefraction) {
                stateAdapter.liveWindowRefraction = false;
                migrated = true;
            }
            if (stateAdapter.audioReactiveGlass) {
                stateAdapter.audioReactiveGlass = false;
                migrated = true;
            }
            if ((stateAdapter.barPosition === "left" || stateAdapter.barPosition === "right") && stateAdapter.barStyle === "island") {
                stateAdapter.barStyle = "crown";
                migrated = true;
            }
            if (stateAdapter.animSpeed === "fast" || stateAdapter.animSpeed === "normal") {
                stateAdapter.animSpeed = "snappy";
                migrated = true;
            } else if (stateAdapter.animSpeed === "relaxed") {
                stateAdapter.animSpeed = "smooth";
                migrated = true;
            }
            if (migrated) stateFile.writeAdapter();
            const curWp = String(stateAdapter.wallpaper || "").trim();
            if (stateAdapter.lockDepthEnabled && curWp.length > 0 && root.lockDepthMaskWallpaper !== curWp && root._depthFailedWall !== curWp) {
                root.requestDepthMask(false);
            }
        }

        adapter: JsonAdapter {
            id: stateAdapter
            property string mode: "dark"
            property string scheme: "scheme-tonal-spot"
            property string colorPreset: "matugen"
            property string themeAppsJson: "{\"hyprland\":true,\"kitty\":true,\"nvim\":true,\"gtk\":true,\"qt6\":true,\"firefox\":true,\"zen\":true,\"spicetify\":true,\"discord\":true,\"vscode\":true,\"zed\":true,\"obsidian\":true,\"ghostty\":true,\"alacritty\":true,\"wezterm\":true,\"foot\":true,\"btop\":true,\"cava\":true}"
            property string wallpaper: "/usr/share/hypr/wall0.png"
            property bool liquidGlass: false
            property string glassMode: "frosted"
            property real frostedOpacity: 0.76
            property string uiDensity: "comfortable"
            property string cornerProfile: "soft"
            property string workspaceStyle: "bars"
            property string barBatteryStyle: "pill"
            property string activeThemeBundle: ""
            property bool bundleKeepWallColors: true
            property bool gameKeepBlur: false
            property bool gameKeepAnims: false
            property bool gameKeepShadows: false
            property bool gamePauseLiveWall: true
            property bool screenFrame: true
            property string fontUiFamily: "Inter"
            property string fontMonoFamily: "JetBrainsMono Nerd Font"
            property string cursorTheme: "Vimix-cursors"
            property int cursorSize: 24
            property bool cursorColorSync: false
            property string cursorColorHex: "#c4c0ff"
            property string cursorOutlineStyle: "dark"
            property string iconTheme: "Adwaita"
            property string ambientLayout: "music"
            property bool ambientNightDim: false
            property bool ambientAllScreens: true
            property string fastfetchPreset: "compact"
            property bool fastfetchUseMatugen: false
            property string fastfetchCustomImage: ""
            property string customAccent: ""
            property real accentVibrancy: 1.0
            property string popupStyle: "attached"
            property string barLeftModulesJson: "[\"launcher\",\"workspaces\",\"stats\"]"
            property string barCenterModulesJson: "[\"island\"]"
            property string barRightModulesJson: "[\"focus\",\"rec\",\"game\",\"updates\",\"tray\",\"controls\"]"
            property string ccCustomActionsJson: "[\"record\",\"capture\",\"wallpapers\",\"loupe\"]"
            property bool nightLight: false
            property int nightLightTemp: 4200
            property string lang: "en"
            property string kbLayout: "us"
            property string kbVariant: ""
            property string kbOptions: ""

            property int refraction: 14
            property int bulb: 22
            property int blurSize: 6
            property int blurPasses: 3
            property real blurVibrancy: 0.22
            property real blurContrast: 1.04
            property real blurBrightness: 1.00
            property real blurNoise: 0.012
            property string blurPreset: "silk"
            property real glassTint: 0.22
            property real glassDispersion: 0.55
            property real glassRim: 0.90
            property real glassVibrancy: 1.26
            property bool glassCornerRim: false
            property string launcherPosition: "center"
            property string launcherStyle: "full"
            property bool liveWindowRefraction: false
            property bool gameModeAutoFullscreen: true
            property bool displayPanelEnabled: true
            property int rounding: 16
            property int gapsOut: 12
            property int gapsIn: 6
            property real activeOpacity: 0.94
            property string animSpeed: "snappy"
            property real animDurationScale: 1.0
            property string animWindowStyle: "popin"
            property string animWorkspaceStyle: "slide"
            property string animLayerStyle: "popin"
            property int springStiffness: 420
            property int springDamping: 31
            property bool animWindowsEnabled: true
            property bool animWorkspacesEnabled: true
            property bool animLayersEnabled: true
            property bool animBorderEnabled: true
            property bool animUseBezier: false
            property real bezierX1: 0.22
            property real bezierY1: 1.00
            property real bezierX2: 0.36
            property real bezierY2: 1.00
            property int borderSize: 2
            property int borderAngle: 45
            property bool shadowEnabled: true
            property int shadowRange: 18
            property string windowLayout: "dwindle"
            property bool focusFollowsMouse: true
            property real mouseSensitivity: 0.0
            property bool touchpadNaturalScroll: true
            property string notifPosition: "top-right"
            property int notifTimeoutSec: 5
            property bool notifCompact: false
            property bool notifPrivacy: false
            property bool notifSound: false
            property bool notifGroupByApp: true
            property bool notifPersistHistory: true
            property string notifMutedAppsCsv: ""
            property string lockClockStyle: "horizontal"
            property string lockClockFont: ""
            property real lockClockWeight: 0.45
            property int lockClockSize: 96
            property string lockClockPosition: "center"
            property string lockDateFormat: "full"
            property bool lockShowMedia: true
            property bool lockShowWeather: true
            property bool lockShowBattery: true
            property bool lockShowAvatar: true
            property string lockGreeting: ""
            property real lockBlurStrength: 0.72
            property real lockDimAmount: 0.42
            property bool lockDepthEnabled: false
            property bool desktopDepthClock: true
            property bool lockAmbientStage: true
            property real lockDepthClockY: 0.14
            property int lockDepthClockSize: 196
            property real lockDepthStretch: 2.05
            property real lockDepthSensitivity: 0.55
            property string lockDepthEngine: "auto"
            property string activeProfileId: ""
            property string deviceType: "auto"
            property bool firstRunDone: true
            property bool barShowUpdates: true
            property bool barShowBattery: true
            property bool ccShowBrightness: true
            property bool ccShowPowerProfiles: true
            property string recentColorsCsv: ""
            property string favoriteWallpapersJson: "[]"
            property string monitorWallpapersJson: "{}"

            property string dockMode: "auto"
            property string dockStyle: "auto"
            property bool dockAllMonitors: false
            property string dockAppsJson: ""
            property int dockIconSize: 42
            property bool dockShowUtilities: true
            property bool dockShowRunningUnpinned: true
            property bool dockLivePreviews: true
            property bool ccShowWifi: true
            property bool ccShowBt: true
            property bool ccShowGlass: true
            property bool ccShowNight: true
            property bool ccShowDnd: true
            property bool ccShowTheme: true
            property bool ccShowVolume: true
            property bool ccShowMic: true
            property bool ccShowMixerEq: true
            property bool ccShowPalette: true
            property bool ccShowFooter: true
            property bool ccShowAlertsTab: true
            property bool ccShowClipTab: true
            property int ccGridCols: 4
            property string ccTilesJson: ""
            property string barStyle: "pills"
            property string ccStyle: "auto"
            property string barPosition: "top"
            property int barHeight: 42
            property string barCenterMode: "island"
            property int barWorkspaceCount: 6
            property bool barShowLauncher: true
            property bool barShowWorkspaces: true
            property bool barShowCenter: true
            property bool barShowTray: true
            property bool barShowNetBt: true
            property bool barShowVolume: true
            property bool barShowNotif: true
            property bool barShowWallBtn: true
            property bool barShowThemeBtn: true
            property bool checkKovaUpdates: true
            property bool showBarStats: true
            property bool showBarLyrics: true
            property string launcherIconStyle: "distro"
            property bool lyricsGlow: true
            property string lyricsRefreshRate: "auto"
            property bool showClockSeconds: false
            property bool use12hClock: false
            property bool showDesktopWidgets: true
            property bool desktopWidgetsAllMonitors: false
            property bool wClock: true
            property real wClockX: 0.50
            property real wClockY: 0.04
            property bool wWeather: true
            property real wWeatherX: 0.02
            property real wWeatherY: 0.04
            property bool wStats: true
            property real wStatsX: 0.98
            property real wStatsY: 0.04
            property bool wMedia: true
            property real wMediaX: 0.50
            property real wMediaY: 0.30
            property bool wCalendar: false
            property real wCalendarX: 0.98
            property real wCalendarY: 0.26
            property bool wFocus: false
            property real wFocusX: 0.02
            property real wFocusY: 0.30
            property bool wNotes: false
            property real wNotesX: 0.02
            property real wNotesY: 0.56
            property bool wQuickLaunch: false
            property real wQuickLaunchX: 0.98
            property real wQuickLaunchY: 0.66
            property bool wLyrics: false
            property real wLyricsX: 0.04
            property real wLyricsY: 0.16
            property bool wVisualizer: false
            property real wVisualizerX: 0.50
            property real wVisualizerY: 0.88
            property bool wPhoto: false
            property real wPhotoX: 0.72
            property real wPhotoY: 0.08
            property string wPhotoPath: ""
            property bool wCountdown: false
            property real wCountdownX: 0.88
            property real wCountdownY: 0.08
            property string wCountdownTitle: "New Year"
            property string wCountdownDate: "2027-01-01"
            property bool wWorldClock: false
            property real wWorldClockX: 0.04
            property real wWorldClockY: 0.68
            property string wWorldClockZonesCsv: "Europe/Warsaw,Europe/London,America/New_York,Asia/Tokyo"
            property string widgetScalesJson: "{}"
            property string widgetShapesJson: "{}"
            property string widgetOpacitiesJson: "{}"
            property string widgetLocksJson: "{}"
            property string customWidgetsJson: "{}"

            property string weatherCity: "Gorzów Wlkp."
            property real weatherLat: 52.7325
            property real weatherLon: 15.2369

            property bool eqEnabled: false
            property string eqPreset: "Flat"
            property string eqBandsCsv: "0.0,0.0,0.0,0.0,0.0,0.0,0.0,0.0,0.0,0.0"
            property bool eqAutoProfile: true
            property string eqDeviceProfilesJson: "{}"
            property string eqCustomPresetsJson: "[]"
            property string recentSymbolsCsv: ""
            property bool slideshowEnabled: false
            property int slideshowMinutes: 30
            property string wallpaperTransition: "grow"
            property real wallpaperTransitionDuration: 0.85
            property int wallpaperTransitionFps: 60
            property int wallpaperTransitionAngle: 30
            property string wallpaperTransitionPos: "cursor"
            property bool liveWallEnabled: false
            property string liveWallSource: ""
            property string liveWallKind: ""
            property string liveWallTitle: ""
            property string liveWallOutput: ""
            property bool liveWallMuted: true
            property int liveWallFps: 60
            property bool liveWallAutoPause: true
            property bool liveWallPauseOnBattery: true
            property string liveWallExtraDirs: ""
            property int liveWallSat: 0
            property int liveWallHue: 0
            property int liveWallBright: 0
            property string screenShader: "off"
            property real screenShaderStrength: 1.25
            property real calBrightness: 1.0
            property real calContrast: 1.0
            property real calGamma: 1.0
            property real calVibrance: 1.0
            property real calRed: 1.0
            property real calGreen: 1.0
            property real calBlue: 1.0
            property bool routineSolarSchedule: true
            property bool routineGameAutoEq: false
            property bool routineGameAutoVibrance: false
            property string routineGameClassesCsv: ""
            property bool routineBatteryEco: false
            property bool autoThemeSchedule: false
            property bool autoNightLight: false
            property bool prismWheelEnabled: true
            property bool opticalLoupeEnabled: true
            property bool audioReactiveGlass: false
        }
    }

    property Timer loupeDelayTimer: Timer {
        id: loupeDelayTimer
        interval: 70
        repeat: false
        onTriggered: root.launchLoupeCapture()
    }

    property Process loupeSnapProc: Process {
        id: loupeSnapProc
        command: [
            "python3", "-c",
            "import glob, json, os, shutil, subprocess, tempfile, time\n" +
            "if not shutil.which('grim'):\n" +
            "    print(json.dumps({'error': 'grim missing'})); raise SystemExit(0)\n" +
            "rt = os.environ.get('XDG_RUNTIME_DIR') or os.path.join(os.path.expanduser('~'), '.cache', 'kova')\n" +
            "ldir = os.path.join(rt, 'kova-loupe')\n" +
            "os.makedirs(ldir, mode=0o700, exist_ok=True)\n" +
            "try: os.chmod(ldir, 0o700)\n" +
            "except OSError: pass\n" +
            "for f in glob.glob(os.path.join(ldir, 'loupe-*.png')):\n" +
            "    try: os.remove(f)\n" +
            "    except OSError: pass\n" +
            "mon = ''\n" +
            "cx = cy = None\n" +
            "if os.environ.get('HYPRLAND_INSTANCE_SIGNATURE') and shutil.which('hyprctl'):\n" +
            "    try:\n" +
            "        ms = json.loads(subprocess.check_output(['hyprctl', 'monitors', '-j'], text=True, timeout=2))\n" +
            "        for m in ms:\n" +
            "            if m.get('focused'): mon = m.get('name', ''); break\n" +
            "        if not mon and ms: mon = ms[0].get('name', '')\n" +
            "    except Exception: pass\n" +
            "    try:\n" +
            "        cp = json.loads(subprocess.check_output(['hyprctl', 'cursorpos', '-j'], text=True, timeout=2))\n" +
            "        cx, cy = cp.get('x'), cp.get('y')\n" +
            "    except Exception: pass\n" +
            "elif os.environ.get('NIRI_SOCKET') and shutil.which('niri'):\n" +
            "    try:\n" +
            "        ws = json.loads(subprocess.check_output(['niri', 'msg', '--json', 'workspaces'], text=True, timeout=2))\n" +
            "        for w in ws:\n" +
            "            if w.get('is_focused') and w.get('output'): mon = w['output']; break\n" +
            "    except Exception: pass\n" +
            "fd, out = tempfile.mkstemp(prefix='loupe-', suffix='.png', dir=ldir)\n" +
            "os.close(fd)\n" +
            "cmd = ['grim', '-o', mon, out] if mon else ['grim', out]\n" +
            "r = subprocess.run(cmd, stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)\n" +
            "if r.returncode == 0 and os.path.exists(out) and os.path.getsize(out) > 0:\n" +
            "    os.chmod(out, 0o600)\n" +
            "    print(json.dumps({'path': out, 'mon': mon, 'x': cx, 'y': cy}))\n" +
            "else:\n" +
            "    try: os.remove(out)\n" +
            "    except OSError: pass\n" +
            "    print(json.dumps({'error': 'capture failed'}))\n"
        ]
        stdout: StdioCollector {
            id: loupeSnapCollector
            waitForEnd: true
            onStreamFinished: {
                if (!root._loupeRequested || root.lockScreenOpen || root.lockTransitioning) {
                    root._loupeRequested = false;
                    return;
                }
                root._loupeRequested = false;
                try {
                    const res = JSON.parse(String(loupeSnapCollector.text || "").trim());
                    if (res && res.path) {
                        if (res.mon) root.activeScreen = res.mon;
                        if (res.x !== null && res.x !== undefined && res.y !== null && res.y !== undefined) {
                            root.loupeCursorX = Number(res.x);
                            root.loupeCursorY = Number(res.y);
                            root.loupeHasCursor = true;
                        }
                        root.loupeImagePath = res.path;
                        root.opticalLoupeOpen = true;
                    } else if (res && res.error) {
                        Quickshell.execDetached(["notify-send", "-a", "Kova Loupe", "--", "Optical Loupe", "Missing dependency: grim"]);
                    }
                } catch (e) {}
            }
        }
    }

    property Process prismCursorProc: Process {
        id: prismCursorProc
        command: ["hyprctl", "cursorpos", "-j"]
        stdout: StdioCollector {
            id: prismCursorCollector
            waitForEnd: true
            onStreamFinished: {
                try {
                    const pos = JSON.parse(String(prismCursorCollector.text || "").trim());
                    if (pos && pos.x !== undefined && pos.y !== undefined) {
                        root.prismWheelX = Number(pos.x);
                        root.prismWheelY = Number(pos.y);
                        root.prismWheelHasCursor = true;
                    }
                } catch (e) {}
            }
        }
        onRunningChanged: {
            if (!running && root._prismWheelRequested && !root.lockScreenOpen && !root.lockTransitioning) {
                root._prismWheelRequested = false;
                root.prismWheelOpen = true;
            }
        }
    }

    property Process wallpaperScanner: Process {
        id: wallpaperScanner
        command: [
            "sh", "-c",
            "mkdir -p \"$HOME/Pictures/Wallpapers\"; " +
            "find \"$HOME/Pictures/Wallpapers\" /usr/share/hypr -maxdepth 2 -type f " +
            "\\( -iname '*.png' -o -iname '*.jpg' -o -iname '*.jpeg' -o -iname '*.webp' \\) " +
            "! -name 'lockdead*' 2>/dev/null | sort"
        ]
        stdout: StdioCollector {
            id: wallpaperListCollector
            waitForEnd: true
            onStreamFinished: {
                const lines = String(wallpaperListCollector.text || "").trim().split("\n").filter(l => l.length > 0);
                root.wallpapers = lines;
            }
        }
    }

    property Process clipPinProc: Process {
        onRunningChanged: {
            if (!running) root.refreshClipboard();
        }
    }

    property Process clipboardScanner: Process {
        id: clipboardScanner
        command: [root.bin("qs-cliphist"), "list"]
        stdout: StdioCollector {
            id: clipListCollector
            waitForEnd: true
            onStreamFinished: {
                try {
                    const parsed = JSON.parse(String(clipListCollector.text || "[]").trim() || "[]");
                    root.clipboardItems = Array.isArray(parsed) ? parsed : [];
                } catch (e) {
                    root.clipboardItems = [];
                }
            }
        }
    }
}
