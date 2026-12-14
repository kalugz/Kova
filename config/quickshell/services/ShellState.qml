pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Hyprland

QtObject {
    id: root

    property bool controlCenterOpen: false
    property bool controlCenterVisible: false
    property int controlCenterTab: 0 // 0 = Panel, 1 = Alerty, 2 = Schowek
    property bool wallpaperPickerOpen: false
    property bool launcherOpen: false
    property bool clipboardOpen: false
    property bool powerMenuOpen: false
    property bool cheatSheetOpen: false
    property bool aboutOpen: false
    property bool settingsOpen: false
    property int settingsTab: 0
    property bool mediaPopupOpen: false
    property bool mediaPopupVisible: false
    property bool gameMode: false
    property real centerPillWidth: 224
    property real rightPillWidth: 128
    property string activeScreen: ""
    property var wallpapers: []
    property var clipboardItems: []

    // Trwałe ustawienia zapisywane w state.json (czytane też przez Hyprland appearance.lua!)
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

    property alias dockMode: stateAdapter.dockMode             // "auto" | "autohide" | "always"
    property alias showBarStats: stateAdapter.showBarStats
    property alias showClockSeconds: stateAdapter.showClockSeconds
    property alias use12hClock: stateAdapter.use12hClock

    property alias weatherCity: stateAdapter.weatherCity
    property alias weatherLat: stateAdapter.weatherLat
    property alias weatherLon: stateAdapter.weatherLon

    function closeModals() {
        wallpaperPickerOpen = false;
        launcherOpen = false;
        clipboardOpen = false;
        powerMenuOpen = false;
        cheatSheetOpen = false;
        aboutOpen = false;
        settingsOpen = false;
    }

    function toggleControlCenter() { openControlCenterTab(0); }
    function toggleNotifications() { openControlCenterTab(1); }
    function toggleClipboard()     { openControlCenterTab(2); }

    function openControlCenterTab(tabIdx) {
        activeScreen = Hyprland.focusedMonitor ? Hyprland.focusedMonitor.name : "";
        closeModals();
        closeMediaSmooth();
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
        const next = !wallpaperPickerOpen;
        closeModals();
        wallpaperPickerOpen = next;
        if (wallpaperPickerOpen) refreshWallpapers();
    }

    function toggleLauncher() {
        activeScreen = Hyprland.focusedMonitor ? Hyprland.focusedMonitor.name : "";
        closeControlCenterSmooth();
        closeMediaSmooth();
        const next = !launcherOpen;
        closeModals();
        launcherOpen = next;
    }

    function togglePowerMenu() {
        activeScreen = Hyprland.focusedMonitor ? Hyprland.focusedMonitor.name : "";
        closeControlCenterSmooth();
        closeMediaSmooth();
        const next = !powerMenuOpen;
        closeModals();
        powerMenuOpen = next;
    }

    function toggleCheatSheet() {
        activeScreen = Hyprland.focusedMonitor ? Hyprland.focusedMonitor.name : "";
        closeControlCenterSmooth();
        closeMediaSmooth();
        const next = !cheatSheetOpen;
        closeModals();
        cheatSheetOpen = next;
    }

    function toggleAbout() {
        activeScreen = Hyprland.focusedMonitor ? Hyprland.focusedMonitor.name : "";
        closeControlCenterSmooth();
        closeMediaSmooth();
        const next = !aboutOpen;
        closeModals();
        aboutOpen = next;
    }

    function toggleSettings(tabIdx) {
        activeScreen = Hyprland.focusedMonitor ? Hyprland.focusedMonitor.name : "";
        closeControlCenterSmooth();
        closeMediaSmooth();
        if (tabIdx !== undefined && tabIdx >= 0) settingsTab = tabIdx;
        const next = !settingsOpen;
        closeModals();
        settingsOpen = next;
    }

    function toggleMediaPopup() {
        activeScreen = Hyprland.focusedMonitor ? Hyprland.focusedMonitor.name : "";
        closeControlCenterSmooth();
        closeModals();
        if (!mediaPopupOpen) {
            mediaCloseTimer.stop();
            mediaPopupVisible = true;
            mediaPopupOpen = true;
        } else {
            closeMediaSmooth();
        }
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
    }

    // Zastosowanie ustawień wyglądu w Hyprlandzie na żywo przez hyprctl eval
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
            property bool liquidGlass: true
            property bool nightLight: false
            property int nightLightTemp: 4200
            property string lang: "en"

            property int refraction: 12
            property int bulb: 26
            property int blurSize: 4
            property int rounding: 18
            property int gapsOut: 12
            property int gapsIn: 6
            property real activeOpacity: 0.94

            property string dockMode: "auto"
            property bool showBarStats: true
            property bool showClockSeconds: false
            property bool use12hClock: false

            property string weatherCity: "Gorzów Wlkp."
            property real weatherLat: 52.7325
            property real weatherLon: 15.2369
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
