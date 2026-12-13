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
    property bool mediaPopupOpen: false
    property bool mediaPopupVisible: false
    property real centerPillWidth: 224
    property real rightPillWidth: 128
    property string activeScreen: ""
    property var wallpapers: []
    property var clipboardItems: []

    property alias mode: stateAdapter.mode
    property alias scheme: stateAdapter.scheme
    property alias currentWallpaper: stateAdapter.wallpaper
    property alias liquidGlass: stateAdapter.liquidGlass
    property alias nightLight: stateAdapter.nightLight
    property alias lang: stateAdapter.lang

    function toggleControlCenter() {
        openControlCenterTab(0);
    }

    function toggleNotifications() {
        openControlCenterTab(1);
    }

    function toggleClipboard() {
        openControlCenterTab(2);
    }

    function openControlCenterTab(tabIdx) {
        activeScreen = Hyprland.focusedMonitor ? Hyprland.focusedMonitor.name : "";
        wallpaperPickerOpen = false;
        launcherOpen = false;
        clipboardOpen = false;
        powerMenuOpen = false;
        cheatSheetOpen = false;
        aboutOpen = false;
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
        launcherOpen = false;
        clipboardOpen = false;
        powerMenuOpen = false;
        cheatSheetOpen = false;
        aboutOpen = false;
        closeMediaSmooth();
        wallpaperPickerOpen = !wallpaperPickerOpen;
        if (wallpaperPickerOpen) {
            refreshWallpapers();
        }
    }

    function toggleLauncher() {
        activeScreen = Hyprland.focusedMonitor ? Hyprland.focusedMonitor.name : "";
        closeControlCenterSmooth();
        wallpaperPickerOpen = false;
        clipboardOpen = false;
        powerMenuOpen = false;
        cheatSheetOpen = false;
        aboutOpen = false;
        closeMediaSmooth();
        launcherOpen = !launcherOpen;
    }

    function togglePowerMenu() {
        activeScreen = Hyprland.focusedMonitor ? Hyprland.focusedMonitor.name : "";
        closeControlCenterSmooth();
        wallpaperPickerOpen = false;
        launcherOpen = false;
        clipboardOpen = false;
        cheatSheetOpen = false;
        aboutOpen = false;
        closeMediaSmooth();
        powerMenuOpen = !powerMenuOpen;
    }

    function toggleCheatSheet() {
        activeScreen = Hyprland.focusedMonitor ? Hyprland.focusedMonitor.name : "";
        closeControlCenterSmooth();
        wallpaperPickerOpen = false;
        launcherOpen = false;
        clipboardOpen = false;
        powerMenuOpen = false;
        aboutOpen = false;
        closeMediaSmooth();
        cheatSheetOpen = !cheatSheetOpen;
    }

    function toggleAbout() {
        activeScreen = Hyprland.focusedMonitor ? Hyprland.focusedMonitor.name : "";
        closeControlCenterSmooth();
        wallpaperPickerOpen = false;
        launcherOpen = false;
        clipboardOpen = false;
        powerMenuOpen = false;
        cheatSheetOpen = false;
        closeMediaSmooth();
        aboutOpen = !aboutOpen;
    }

    function toggleMediaPopup() {
        activeScreen = Hyprland.focusedMonitor ? Hyprland.focusedMonitor.name : "";
        closeControlCenterSmooth();
        wallpaperPickerOpen = false;
        launcherOpen = false;
        clipboardOpen = false;
        powerMenuOpen = false;
        cheatSheetOpen = false;
        aboutOpen = false;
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
        wallpaperPickerOpen = false;
        launcherOpen = false;
        clipboardOpen = false;
        powerMenuOpen = false;
        cheatSheetOpen = false;
        aboutOpen = false;
        closeMediaSmooth();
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

    function toggleLiquidGlass() {
        liquidGlass = !liquidGlass;
        stateFile.writeAdapter();
        const lua = liquidGlass
            ? "hl.config({ decoration = { blur = { variant = 8, size = 4, passes = 2, vibrancy = 0.25 } } })"
            : "hl.config({ decoration = { blur = { variant = 0, size = 6, passes = 3, vibrancy = 0.35 } } })";
        Quickshell.execDetached(["hyprctl", "eval", lua]);
    }

    function toggleNightLight() {
        nightLight = !nightLight;
        stateFile.writeAdapter();
        const cmd = nightLight
            ? "(pgrep -x hyprsunset >/dev/null || (nohup hyprsunset >/dev/null 2>&1 & sleep 0.3)); hyprctl hyprsunset temperature 4200"
            : "(pgrep -x hyprsunset >/dev/null && hyprctl hyprsunset identity) || true";
        Quickshell.execDetached(["bash", "-lc", cmd]);
    }

    // Secret live language switcher (EN <-> PL)
    function toggleLang() {
        lang = (lang === "pl") ? "en" : "pl";
        stateFile.writeAdapter();
        const title = (lang === "pl") ? "Język zmieniony na Polski 🇵🇱" : "Language switched to English 🇬🇧";
        const body = (lang === "pl") ? "Sekretny przełącznik aktywowany!" : "Secret language toggle activated!";
        Quickshell.execDetached(["notify-send", "-a", "Quickshell", title, body]);
    }

    function runCommand(args) {
        Quickshell.execDetached(args);
    }

    function refreshWallpapers() {
        wallpaperScanner.running = false;
        wallpaperScanner.running = true;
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
            property string lang: "en"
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
