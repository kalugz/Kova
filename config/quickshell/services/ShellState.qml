pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Hyprland

QtObject {
    id: root

    property bool controlCenterOpen: false
    property bool controlCenterVisible: false
    property int controlCenterTab: 0 // 0 = Panel, 1 = Alerts, 2 = Clipboard
    property int clipSubTab: 0       // 0 = History, 1 = Emoji, 2 = Nerd Font Icons
    property int mediaTab: -1        // -1 = auto, 0 = Media, 1 = Calendar, 2 = Focus
    property bool wallpaperPickerOpen: false
    property bool launcherOpen: false
    property bool clipboardOpen: false
    property bool powerMenuOpen: false
    property bool cheatSheetOpen: false
    property bool aboutOpen: false
    property bool settingsOpen: false
    property int settingsTab: 0
    property bool overviewOpen: false
    property bool lockScreenOpen: false
    property bool mediaPopupOpen: false
    property bool mediaPopupVisible: false
    property bool audioPopupOpen: false
    property bool audioPopupVisible: false
    property bool gameMode: false
    property real centerPillWidth: 224
    property real rightPillWidth: 128
    property string activeScreen: ""
    property var wallpapers: []
    property var clipboardItems: []

    // Persistent settings saved to state.json (also read by Hyprland appearance.lua)
    property alias mode: stateAdapter.mode
    property alias scheme: stateAdapter.scheme
    property alias currentWallpaper: stateAdapter.wallpaper
    property alias liquidGlass: stateAdapter.liquidGlass
    property alias nightLight: stateAdapter.nightLight
    property alias nightLightTemp: stateAdapter.nightLightTemp
    property alias lang: stateAdapter.lang

    property alias refraction: stateAdapter.refraction
    property alias bulb: stateAdapter.bulb
    property alias blurSize: stateAdapter.blurSize
    property alias rounding: stateAdapter.rounding
    property alias gapsOut: stateAdapter.gapsOut
    property alias gapsIn: stateAdapter.gapsIn
    property alias activeOpacity: stateAdapter.activeOpacity

    property bool desktopEditMode: false
    property alias dockMode: stateAdapter.dockMode             // "auto" | "autohide" | "always"
    property alias showBarStats: stateAdapter.showBarStats
    property alias showBarLyrics: stateAdapter.showBarLyrics
    property alias showClockSeconds: stateAdapter.showClockSeconds
    property alias use12hClock: stateAdapter.use12hClock
    property alias showDesktopWidgets: stateAdapter.showDesktopWidgets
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

    property alias weatherCity: stateAdapter.weatherCity
    property alias weatherLat: stateAdapter.weatherLat
    property alias weatherLon: stateAdapter.weatherLon

    // 10-Band PipeWire Equalizer state
    property alias eqEnabled: stateAdapter.eqEnabled
    property alias eqPreset: stateAdapter.eqPreset
    property alias eqBandsCsv: stateAdapter.eqBandsCsv
    property alias recentSymbolsCsv: stateAdapter.recentSymbolsCsv
    property alias slideshowEnabled: stateAdapter.slideshowEnabled
    property alias slideshowMinutes: stateAdapter.slideshowMinutes
    property alias autoThemeSchedule: stateAdapter.autoThemeSchedule
    property alias autoNightLight: stateAdapter.autoNightLight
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
        settingsOpen = false;
        overviewOpen = false;
    }

    function toggleControlCenter() { openControlCenterTab(0); }
    function toggleNotifications() { openControlCenterTab(1); }
    function toggleClipboard()     { clipSubTab = 0; openControlCenterTab(2); }
    function toggleEmojiPicker()   {
        if (controlCenterOpen && controlCenterTab === 2 && clipSubTab === 1) {
            closeControlCenterSmooth();
            return;
        }
        clipSubTab = 1;
        activeScreen = Hyprland.focusedMonitor ? Hyprland.focusedMonitor.name : "";
        closeModals();
        closeMediaSmooth();
        closeAudioSmooth();
        controlCenterTab = 2;
        ccCloseTimer.stop();
        controlCenterVisible = true;
        controlCenterOpen = true;
    }

    function openFocusPopup() {
        activeScreen = Hyprland.focusedMonitor ? Hyprland.focusedMonitor.name : "";
        closeControlCenterSmooth();
        closeAudioSmooth();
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

    function copySymbol(sym) {
        if (!sym) return;
        Quickshell.execDetached(["wl-copy", sym]);
        const next = [sym].concat(recentSymbols.filter(s => s !== sym)).slice(0, 12);
        recentSymbolsCsv = next.join("\u001f");
        stateFile.writeAdapter();
    }

    function openControlCenterTab(tabIdx) {
        activeScreen = Hyprland.focusedMonitor ? Hyprland.focusedMonitor.name : "";
        closeModals();
        closeMediaSmooth();
        closeAudioSmooth();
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
        activeScreen = Hyprland.focusedMonitor ? Hyprland.focusedMonitor.name : "";
        closeControlCenterSmooth();
        closeMediaSmooth();
        closeAudioSmooth();
        const next = !wallpaperPickerOpen;
        closeModals();
        wallpaperPickerOpen = next;
        if (wallpaperPickerOpen) refreshWallpapers();
    }

    function toggleLauncher() {
        activeScreen = Hyprland.focusedMonitor ? Hyprland.focusedMonitor.name : "";
        closeControlCenterSmooth();
        closeMediaSmooth();
        closeAudioSmooth();
        const next = !launcherOpen;
        closeModals();
        launcherOpen = next;
    }

    function togglePowerMenu() {
        activeScreen = Hyprland.focusedMonitor ? Hyprland.focusedMonitor.name : "";
        closeControlCenterSmooth();
        closeMediaSmooth();
        closeAudioSmooth();
        const next = !powerMenuOpen;
        closeModals();
        powerMenuOpen = next;
    }

    function toggleCheatSheet() {
        activeScreen = Hyprland.focusedMonitor ? Hyprland.focusedMonitor.name : "";
        closeControlCenterSmooth();
        closeMediaSmooth();
        closeAudioSmooth();
        const next = !cheatSheetOpen;
        closeModals();
        cheatSheetOpen = next;
    }

    function toggleAbout() {
        activeScreen = Hyprland.focusedMonitor ? Hyprland.focusedMonitor.name : "";
        closeControlCenterSmooth();
        closeMediaSmooth();
        closeAudioSmooth();
        const next = !aboutOpen;
        closeModals();
        aboutOpen = next;
    }

    function toggleSettings(tabIdx) {
        activeScreen = Hyprland.focusedMonitor ? Hyprland.focusedMonitor.name : "";
        closeControlCenterSmooth();
        closeMediaSmooth();
        closeAudioSmooth();
        if (tabIdx !== undefined && tabIdx >= 0) settingsTab = tabIdx;
        const next = !settingsOpen;
        closeModals();
        settingsOpen = next;
    }

    function toggleOverview() {
        activeScreen = Hyprland.focusedMonitor ? Hyprland.focusedMonitor.name : "";
        closeControlCenterSmooth();
        closeMediaSmooth();
        closeAudioSmooth();
        const next = !overviewOpen;
        closeModals();
        overviewOpen = next;
    }

    function lockScreen() {
        closeAll();
        lockScreenOpen = true;
    }

    function unlockScreen() {
        lockScreenOpen = false;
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

    function checkDayNightSchedule() {
        const h = new Date().getHours();
        const isNight = (h >= 20 || h < 7);
        if (autoThemeSchedule) {
            const wantMode = isNight ? "dark" : "light";
            if (mode !== wantMode) toggleMode();
        }
        if (autoNightLight) {
            if (nightLight !== isNight) toggleNightLight();
        }
    }

    function toggleMediaPopup() {
        activeScreen = Hyprland.focusedMonitor ? Hyprland.focusedMonitor.name : "";
        closeControlCenterSmooth();
        closeAudioSmooth();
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
        activeScreen = Hyprland.focusedMonitor ? Hyprland.focusedMonitor.name : "";
        closeControlCenterSmooth();
        closeMediaSmooth();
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
    }

    // Apply appearance settings live in Hyprland via hyprctl eval
    function applyHyprAppearance() {
        stateFile.writeAdapter();
        if (gameMode) return;
        const variant = liquidGlass ? 8 : 0;
        const passes = liquidGlass ? 2 : 3;
        const vib = liquidGlass ? 0.25 : 0.35;
        const inactOp = Math.max(0.65, Math.round((activeOpacity - 0.06) * 100) / 100);
        const lua =
            "hl.config({" +
            "general={gaps_in=" + Math.round(gapsIn) + ",gaps_out=" + Math.round(gapsOut) + "}," +
            "decoration={" +
                "rounding=" + Math.round(rounding) + "," +
                "active_opacity=" + activeOpacity.toFixed(2) + "," +
                "inactive_opacity=" + inactOp.toFixed(2) + "," +
                "blur={" +
                    "enabled=true," +
                    "variant=" + variant + "," +
                    "size=" + Math.round(blurSize) + "," +
                    "passes=" + passes + "," +
                    "vibrancy=" + vib + "," +
                    "acrylic={refraction=" + Math.round(refraction) + ",bulb=" + Math.round(bulb) + "}" +
                "}" +
            "}" +
            "})";
        Quickshell.execDetached(["hyprctl", "eval", lua]);
    }

    function setSetting(prop, val) {
        stateAdapter[prop] = val;
        stateFile.writeAdapter();
    }

    function setWidgetPos(key, nx, ny) {
        const cx = Math.max(0.0, Math.min(1.0, Math.round(nx * 1000) / 1000));
        const cy = Math.max(0.0, Math.min(1.0, Math.round(ny * 1000) / 1000));
        stateAdapter[key + "X"] = cx;
        stateAdapter[key + "Y"] = cy;
        stateFile.writeAdapter();
    }

    function resetWidgetPositions() {
        stateAdapter.wClockX = 0.50;    stateAdapter.wClockY = 0.04;
        stateAdapter.wWeatherX = 0.02;  stateAdapter.wWeatherY = 0.04;
        stateAdapter.wStatsX = 0.98;    stateAdapter.wStatsY = 0.04;
        stateAdapter.wMediaX = 0.50;    stateAdapter.wMediaY = 0.30;
        stateAdapter.wCalendarX = 0.98; stateAdapter.wCalendarY = 0.26;
        stateFile.writeAdapter();
    }

    function setAppearanceNumber(prop, val) {
        stateAdapter[prop] = val;
        applyHyprAppearance();
    }

    function toggleLiquidGlass() {
        liquidGlass = !liquidGlass;
        blurSize = liquidGlass ? 4 : 6;
        applyHyprAppearance();
    }

    function toggleGameMode() {
        gameMode = !gameMode;
        if (gameMode) {
            const lua = "hl.config({animations={enabled=false},decoration={blur={enabled=false},shadow={enabled=false},rounding=0},general={gaps_in=0,gaps_out=0}})";
            Quickshell.execDetached(["hyprctl", "eval", lua]);
        } else {
            Quickshell.execDetached(["hyprctl", "eval", "hl.config({animations={enabled=true},decoration={shadow={enabled=true}}})"]);
            applyHyprAppearance();
        }
    }

    function applyNightLight() {
        stateFile.writeAdapter();
        const t = Math.round(nightLightTemp);
        const cmd = nightLight
            ? "(pgrep -x hyprsunset >/dev/null || (nohup hyprsunset >/dev/null 2>&1 & sleep 0.3)); hyprctl hyprsunset temperature " + t
            : "(pgrep -x hyprsunset >/dev/null && hyprctl hyprsunset identity) || true";
        Quickshell.execDetached(["bash", "-lc", cmd]);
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

    function toggleEq() {
        eqEnabled = !eqEnabled;
        stateFile.writeAdapter();
        const script = Quickshell.env("HOME") + "/.local/bin/qs-eq";
        if (eqEnabled) {
            Quickshell.execDetached([script, "on"].concat(eqBands.map(v => v.toFixed(1))));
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
        const script = Quickshell.env("HOME") + "/.local/bin/qs-eq";
        if (!eqEnabled && name !== "Flat") {
            eqEnabled = true;
            stateFile.writeAdapter();
            Quickshell.execDetached([script, "on"].concat(arr.map(v => v.toFixed(1))));
        } else {
            stateFile.writeAdapter();
            if (eqEnabled) {
                Quickshell.execDetached([script, "set"].concat(arr.map(v => v.toFixed(1))));
            }
        }
    }

    function applyWallpaper(path) {
        currentWallpaper = path;
        stateFile.writeAdapter();
        Quickshell.execDetached([
            Quickshell.env("HOME") + "/.local/bin/rice-theme",
            "--wallpaper", path,
            "--mode", mode,
            "--scheme", scheme
        ]);
    }

    function toggleMode() {
        mode = (mode === "dark") ? "light" : "dark";
        stateFile.writeAdapter();
        Quickshell.execDetached([
            Quickshell.env("HOME") + "/.local/bin/rice-theme",
            "--mode", mode,
            "--scheme", scheme
        ]);
    }

    function setScheme(newScheme) {
        scheme = newScheme;
        stateFile.writeAdapter();
        Quickshell.execDetached([
            Quickshell.env("HOME") + "/.local/bin/rice-theme",
            "--mode", mode,
            "--scheme", scheme
        ]);
    }

    function toggleLang() {
        lang = (lang === "pl") ? "en" : "pl";
        stateFile.writeAdapter();
        const title = (lang === "pl") ? "Język zmieniony na Polski 🇵🇱" : "Language switched to English 🇬🇧";
        const body = (lang === "pl") ? "Przełącznik języka aktywowany!" : "Language switcher activated!";
        Quickshell.execDetached(["notify-send", "-a", "Vitrum", title, body]);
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
        Quickshell.execDetached([Quickshell.env("HOME") + "/.local/bin/qs-cliphist", "copy", id]);
        closeAll();
    }

    function deleteClipboardItem(id) {
        clipboardItems = clipboardItems.filter(it => it.id !== id);
        Quickshell.execDetached([Quickshell.env("HOME") + "/.local/bin/qs-cliphist", "delete", id]);
    }

    function wipeClipboard() {
        clipboardItems = [];
        Quickshell.execDetached([Quickshell.env("HOME") + "/.local/bin/qs-cliphist", "wipe"]);
    }

    property Timer ccCloseTimer: Timer {
        interval: 230
        repeat: false
        onTriggered: {
            if (!root.controlCenterOpen) root.controlCenterVisible = false;
        }
    }

    property Timer mediaCloseTimer: Timer {
        interval: 230
        repeat: false
        onTriggered: {
            if (!root.mediaPopupOpen) root.mediaPopupVisible = false;
        }
    }

    property Timer audioCloseTimer: Timer {
        interval: 230
        repeat: false
        onTriggered: {
            if (!root.audioPopupOpen) root.audioPopupVisible = false;
        }
    }

    property Timer eqApplyTimer: Timer {
        interval: 45
        repeat: false
        onTriggered: {
            stateFile.writeAdapter();
            if (root.eqEnabled) {
                const script = Quickshell.env("HOME") + "/.local/bin/qs-eq";
                Quickshell.execDetached([script, "set"].concat(root.eqBands.map(v => v.toFixed(1))));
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

    // Populate wallpapers list at startup so slideshow works immediately
    Component.onCompleted: refreshWallpapers()

    property FileView stateFile: FileView {
        id: stateFile
        path: Qt.resolvedUrl("../state.json")
        watchChanges: true
        onFileChanged: reload()

        adapter: JsonAdapter {
            id: stateAdapter
            property string mode: "dark"
            property string scheme: "scheme-tonal-spot"
            property string wallpaper: "/usr/share/hypr/wall0.png"
            property bool liquidGlass: false
            property bool nightLight: false
            property int nightLightTemp: 4200
            property string lang: "en"

            property int refraction: 12
            property int bulb: 26
            property int blurSize: 6
            property int rounding: 18
            property int gapsOut: 12
            property int gapsIn: 6
            property real activeOpacity: 0.94

            property string dockMode: "auto"
            property bool showBarStats: true
            property bool showBarLyrics: true
            property bool showClockSeconds: false
            property bool use12hClock: false
            property bool showDesktopWidgets: true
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

            property string weatherCity: "Gorzów Wlkp."
            property real weatherLat: 52.7325
            property real weatherLon: 15.2369

            property bool eqEnabled: false
            property string eqPreset: "Flat"
            property string eqBandsCsv: "0.0,0.0,0.0,0.0,0.0,0.0,0.0,0.0,0.0,0.0"
            property string recentSymbolsCsv: ""
            property bool slideshowEnabled: false
            property int slideshowMinutes: 30
            property bool autoThemeSchedule: false
            property bool autoNightLight: false
        }
    }

    property Process wallpaperScanner: Process {
        id: wallpaperScanner
        command: [
            "bash", "-lc",
            "mkdir -p \"$HOME/Pictures/Wallpapers\"; " +
            "find \"$HOME/Pictures/Wallpapers\" /usr/share/hypr -maxdepth 2 -type f " +
            "\\( -iname '*.png' -o -iname '*.jpg' -o -iname '*.jpeg' -o -iname '*.webp' \\) " +
            "! -name 'lockdead*' 2>/dev/null | sort"
        ]
        stdout: SplitParser {
            splitMarker: ""
            onRead: data => {
                const lines = data.trim().split("\n").filter(l => l.length > 0);
                root.wallpapers = lines;
            }
        }
    }

    property Process clipboardScanner: Process {
        id: clipboardScanner
        command: [Quickshell.env("HOME") + "/.local/bin/qs-cliphist", "list"]
        stdout: SplitParser {
            splitMarker: ""
            onRead: data => {
                try {
                    const parsed = JSON.parse(data.trim() || "[]");
                    root.clipboardItems = parsed;
                } catch (e) {
                    root.clipboardItems = [];
                }
            }
        }
    }
}
