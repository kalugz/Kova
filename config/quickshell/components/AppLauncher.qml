import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import "../services"

PanelWindow {
    id: launcher

    // Raycast-style Liquid Glass Super-Launcher:
    // Apps | = calc | > cmd | ? web search | ~ file search (fd) | @ quick actions
    WlrLayershell.namespace: "quickshell-glass-launcher"
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.keyboardFocus: WlrKeyboardFocus.Exclusive
    exclusionMode: ExclusionMode.Ignore

    readonly property bool isSolid:  ShellState.glassMode === "solid"
    readonly property bool isLiquid: ShellState.glassMode === "prism" || ShellState.glassMode === "optical"
    readonly property color cardBg: isSolid
        ? Qt.rgba(Theme.surfaceContainerHigh.r, Theme.surfaceContainerHigh.g, Theme.surfaceContainerHigh.b, 0.90)
        : (isLiquid
            ? Qt.rgba(Theme.surfaceContainerHigh.r, Theme.surfaceContainerHigh.g, Theme.surfaceContainerHigh.b, Theme.isDark ? 0.11 : 0.18)
            : Qt.rgba(Theme.surfaceContainerHigh.r, Theme.surfaceContainerHigh.g, Theme.surfaceContainerHigh.b, Theme.isDark ? 0.26 : 0.38))
    readonly property color cardBorder: isSolid
        ? Qt.rgba(Theme.glassBorder.r, Theme.glassBorder.g, Theme.glassBorder.b, 0.50)
        : (isLiquid
            ? Qt.rgba(1, 1, 1, Theme.isDark ? 0.20 : 0.58)
            : Qt.rgba(1, 1, 1, Theme.isDark ? 0.12 : 0.42))
    readonly property color subPillBg: isSolid
        ? Qt.rgba(Theme.surfaceContainerLow.r, Theme.surfaceContainerLow.g, Theme.surfaceContainerLow.b, 0.92)
        : (isLiquid
            ? Qt.rgba(Theme.surfaceContainerLow.r, Theme.surfaceContainerLow.g, Theme.surfaceContainerLow.b, Theme.isDark ? 0.16 : 0.24)
            : Qt.rgba(Theme.surfaceContainerLow.r, Theme.surfaceContainerLow.g, Theme.surfaceContainerLow.b, Theme.isDark ? 0.42 : 0.52))

    readonly property string pos: ShellState.launcherPosition || "center"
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

    implicitWidth: isSide ? 456 : (isBottom ? 684 : 624)
    implicitHeight: isSide ? (screen ? screen.height : 1080) : (isBottom ? 508 : 516)
    color: "transparent"

    readonly property real screenW: screen ? screen.width : 1920
    readonly property real screenH: screen ? screen.height : 1080
    readonly property real winScreenX: isLeft ? 0 : (isRight ? (screenW - launcher.width) : Math.round((screenW - launcher.width) / 2))
    readonly property real winScreenY: isSide ? 0 : (isBottom ? (screenH - launcher.height) : Math.round((screenH - launcher.height) / 2))

    VitrumBackdrop {
        id: launcherBackdrop
        screen: launcher.screen
        active: true
        captureWindows: true
        refreshMs: 420
        regionX: Math.max(0, launcher.winScreenX - 44)
        regionY: Math.max(0, launcher.winScreenY - 44)
        regionW: launcher.width + 88
        regionH: launcher.height + 88
    }

    property string query: ""
    property int selectedIndex: 0
    property var fileResults: []
    property bool searchingFiles: false
    property bool entered: false

    Component.onCompleted: Qt.callLater(() => { entered = true; })

    readonly property bool isCalcMode:   query.trim().startsWith("=")
    readonly property bool isCmdMode:    query.trim().startsWith(">")
    readonly property bool isWebMode:    query.trim().startsWith("?")
    readonly property bool isFileMode:   query.trim().startsWith("~")
    readonly property bool isActionMode: query.trim().startsWith("@")
    readonly property bool isSpecialList: isWebMode || isFileMode || isActionMode

    readonly property string calcResult: {
        if (!isCalcMode) return "";
        const expr = query.trim().slice(1).trim();
        if (expr.length === 0) return "";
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

    // Web search engines (? mode)
    readonly property var webItems: {
        if (!isWebMode) return [];
        const q = query.trim().slice(1).trim();
        const enc = encodeURIComponent(q);
        return [
            { id: "google",  icon: "󰊭", title: q.length > 0 ? ("Google: " + q) : "Google Search",      desc: "https://www.google.com",            url: "https://www.google.com/search?q=" + enc },
            { id: "yt",      icon: "󰗃", title: q.length > 0 ? ("YouTube: " + q) : "YouTube Search",    desc: "https://www.youtube.com",           url: "https://www.youtube.com/results?search_query=" + enc },
            { id: "arch",    icon: "󰣇", title: q.length > 0 ? ("Arch Wiki: " + q) : "Arch Wiki",       desc: "https://wiki.archlinux.org",        url: "https://wiki.archlinux.org/index.php?search=" + enc },
            { id: "github",  icon: "󰊢", title: q.length > 0 ? ("GitHub: " + q) : "GitHub Search",      desc: "https://github.com",                url: "https://github.com/search?q=" + enc },
            { id: "ddg",     icon: "󰇥", title: q.length > 0 ? ("DuckDuckGo: " + q) : "DuckDuckGo",     desc: "https://duckduckgo.com",            url: "https://duckduckgo.com/?q=" + enc }
        ];
    }

    // Quick Vitrum & Hyprland command palette (@ mode)
    readonly property var allActions: [
        { id: "glass",     icon: "󰂵", title: "Toggle Liquid Glass / Frosted Blur", desc: "Switch Hyprland acrylic & kawase",     k: "glass blur acrylic frosted" },
        { id: "theme",     icon: "󰖔", title: "Toggle Dark / Light Mode",           desc: "Switch Matugen palette mode",          k: "dark light mode theme matugen" },
        { id: "night",     icon: "󰈈", title: "Toggle Night Light",                 desc: "Toggle hyprsunset warm filter",        k: "night light sunset warm" },
        { id: "game",      icon: "󰊗", title: "Toggle Game Mode",                   desc: "Disable blur, shadows & animations",   k: "game fps performance" },
        { id: "eq",        icon: "󰺢", title: "Toggle 10-Band Equalizer",           desc: "Enable/disable PipeWire EQ",           k: "eq equalizer audio sound" },
        { id: "eq-bass",   icon: "󰺢", title: "EQ Preset: Bass Boost",              desc: "Apply Bass Boost PipeWire EQ",         k: "eq bass boost audio" },
        { id: "eq-gaming", icon: "󰺢", title: "EQ Preset: Gaming (Footsteps)",      desc: "Apply Gaming PipeWire EQ",             k: "eq gaming footsteps audio" },
        { id: "eq-flat",   icon: "󰺢", title: "EQ Preset: Flat (Reset)",            desc: "Reset Equalizer bands to 0 dB",        k: "eq flat reset" },
        { id: "dnd",       icon: "󰂛", title: "Toggle Do Not Disturb",              desc: "Mute incoming notification toasts",    k: "dnd notifications mute" },
        { id: "wall",      icon: "󰸉", title: "Open 3D Wallpaper Picker",           desc: "Local 3D carousel & Wallhaven",        k: "wallpaper wallhaven background" },
        { id: "settings",  icon: "󰒓", title: "Open Vitrum Settings",               desc: "Configure glass, dock, audio, wifi",   k: "settings config preferences" },
        { id: "overview",  icon: "󰖲", title: "Open Workspace Overview",            desc: "Mission Control window switcher",      k: "overview windows mission control" },
        { id: "focus",     icon: "󱎫", title: "Open Focus / Pomodoro & Todo",       desc: "Start timer or manage tasks",          k: "focus pomodoro timer todo" },
        { id: "capture",   icon: "󰄀", title: "Open Capture & Color Studio",        desc: "Screenshot, record & HEX picker HUD",  k: "capture screenshot record color picker" },
        { id: "notes",     icon: "󰠮", title: "Open Quick Scratchpad / Notes",      desc: "Glass auto-saved quick notes",         k: "notes scratchpad memo text" },
        { id: "welcome",   icon: "󱁿", title: "Launch Vitrum Welcome Wizard",       desc: "Interactive glass style setup tour",   k: "welcome wizard onboarding tour setup" },
        { id: "sysupd",    icon: "󰏔", title: "Upgrade System Packages",            desc: "Run distro package upgrade in Kitty",  k: "upgrade pacman dnf zypper apt packages" },
        { id: "about",     icon: "󰣇", title: "About This System",                  desc: "Show distro & hardware specs",         k: "about system specs info" },
        { id: "reload",    icon: "󰑐", title: "Reload Hyprland Config",             desc: "Run hyprctl reload",                   k: "reload hyprland refresh" },
        { id: "sync",      icon: "󰓦", title: "Sync Configs to ~/Vitrum",           desc: "Run sync-from-system.sh",              k: "sync dotfiles git vitrum" },
        { id: "update",    icon: "󰚰", title: "Update Vitrum Shell",                desc: "Pull latest Vitrum safely from GitHub", k: "update upgrade git pull vitrum" },
        { id: "restart",   icon: "󰜉", title: "Restart Quickshell (Free RAM)",      desc: "Clean restart with low-RAM tuning",    k: "restart ram memory reload shell" },
        { id: "doctor",    icon: "󰓙", title: "Copy Diagnostics Report (Doctor)",   desc: "Run vitrum-ctl --doctor --copy",       k: "doctor diagnostics debug report copy" },
        { id: "lock",      icon: "󰌾", title: "Lock Screen",                        desc: "Launch lockscreen",                    k: "lock hyprlock session" }
    ]

    readonly property var filteredActions: {
        if (!isActionMode) return [];
        const q = query.trim().slice(1).trim().toLowerCase();
        if (q.length === 0) return allActions;
        return allActions.filter(a => a.title.toLowerCase().includes(q) || a.k.includes(q) || a.id.includes(q));
    }

    // Sorted list of matching applications (default mode)
    readonly property var filteredApps: {
        if (isCalcMode || isCmdMode || isSpecialList) return [];
        const q = query.trim().toLowerCase();
        const all = [...DesktopEntries.applications.values].filter(a => a && !a.noDisplay && a.name);

        if (q.length === 0) {
            return all.sort((a, b) => a.name.localeCompare(b.name));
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

            if (score > 0) scored.push({ app: app, score: score });
        }

        scored.sort((a, b) => (b.score !== a.score) ? (b.score - a.score) : a.app.name.localeCompare(b.app.name));
        return scored.map(x => x.app);
    }

    readonly property var activeSpecialModel: isWebMode ? webItems : (isFileMode ? fileResults : (isActionMode ? filteredActions : []))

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
                fq, Quickshell.env("HOME")
            ];
            fdProc.running = true;
        }
    }

    Process {
        id: fdProc
        stdout: SplitParser {
            splitMarker: ""
            onRead: data => {
                launcher.searchingFiles = false;
                const home = Quickshell.env("HOME");
                const lines = data.trim().split("\n").filter(l => l.length > 0);
                launcher.fileResults = lines.map(p => {
                    const clean = p.replace(/\/+$/, "");
                    const isDir = p.endsWith("/");
                    const name = clean.split("/").pop() || clean;
                    const rel = clean.startsWith(home) ? ("~" + clean.slice(home.length)) : clean;
                    return {
                        id: p,
                        icon: isDir ? "󰉋" : "󰈙",
                        title: name,
                        desc: rel,
                        path: clean
                    };
                });
            }
        }
        onRunningChanged: {
            if (!running) launcher.searchingFiles = false;
        }
    }

    function runActionId(aid) {
        ShellState.closeAll();
        switch (aid) {
            case "glass":     ShellState.toggleLiquidGlass(); break;
            case "theme":     ShellState.toggleMode(); break;
            case "night":     ShellState.toggleNightLight(); break;
            case "game":      ShellState.toggleGameMode(); break;
            case "eq":        ShellState.toggleEq(); break;
            case "eq-bass":   ShellState.applyEqPreset("Bass", [6, 5, 3.5, 1.5, 0, 0, 0.5, 1, 1.5, 1]); break;
            case "eq-gaming": ShellState.applyEqPreset("Gaming", [-2, -1, 0, 1, 2.5, 3, 4.5, 5, 3, 1]); break;
            case "eq-flat":   ShellState.applyEqPreset("Flat", [0, 0, 0, 0, 0, 0, 0, 0, 0, 0]); break;
            case "dnd":       NotificationService.toggleDnd(); break;
            case "wall":      ShellState.toggleWallpaperPicker(); break;
            case "settings":  ShellState.toggleSettings(0); break;
            case "overview":  ShellState.toggleOverview(); break;
            case "focus":     ShellState.openFocusPopup(); break;
            case "capture":   ShellState.toggleCaptureHub(); break;
            case "notes":     ShellState.toggleNotes(); break;
            case "welcome":   ShellState.openWelcome(); break;
            case "sysupd":    UpdateService.launchUpgrade(); break;
            case "about":     ShellState.toggleAbout(); break;
            case "reload":    Quickshell.execDetached(["hyprctl", "reload"]); break;
            case "sync":      Quickshell.execDetached(["bash", "-lc", "$HOME/Vitrum/sync-from-system.sh && notify-send -a 'Vitrum' 'Synced to ~/Vitrum' 'Ready to commit & push!'"]); break;
            case "update":    Quickshell.execDetached([Quickshell.env("HOME") + "/.local/bin/vitrum-update"]); break;
            case "restart":   ShellState.restartShellClean(); break;
            case "doctor":    Quickshell.execDetached(["bash", "-lc", "$HOME/.local/bin/vitrum-ctl --doctor --copy && notify-send -a 'Vitrum' 'Diagnostics Copied' 'vitrum-ctl --doctor copied to clipboard!'"]); break;
            case "lock":      ShellState.lockScreen(); break;
        }
    }

    function triggerSpecialItem(item) {
        if (!item) return;
        if (isWebMode) {
            const q = query.trim().slice(1).trim();
            const targetUrl = q.length > 0 ? item.url : item.desc;
            Quickshell.execDetached(["firefox", targetUrl]);
            ShellState.closeAll();
        } else if (isFileMode) {
            Quickshell.execDetached(["xdg-open", item.path]);
            ShellState.closeAll();
        } else if (isActionMode) {
            runActionId(item.id);
        }
    }

    function launchSelected() {
        if (isCalcMode) {
            if (calcResult.length > 0) {
                Quickshell.execDetached(["wl-copy", calcResult]);
                ShellState.closeAll();
            }
            return;
        }
        if (isCmdMode) {
            const cmd = query.trim().slice(1).trim();
            if (cmd.length > 0) {
                Quickshell.execDetached(["bash", "-lc", cmd]);
                ShellState.closeAll();
            }
            return;
        }
        if (isSpecialList) {
            const list = activeSpecialModel;
            if (list.length > 0 && selectedIndex >= 0 && selectedIndex < list.length) {
                triggerSpecialItem(list[selectedIndex]);
            }
            return;
        }
        if (filteredApps.length > 0 && selectedIndex >= 0 && selectedIndex < filteredApps.length) {
            launchApp(filteredApps[selectedIndex]);
        }
    }

    function launchApp(app) {
        if (!app) return;
        if (app.runInTerminal && app.command && app.command.length > 0) {
            Quickshell.execDetached(["kitty", "-e"].concat(app.command));
        } else {
            app.execute();
        }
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

    GlassPill {
        id: launcherCard
        backdrop: launcherBackdrop
        screenX: launcher.winScreenX + x
        screenY: launcher.winScreenY + y
        dropShadow: true
        shadowPad: 12
        refractTintAlpha: Theme.isDark ? 0.17 : 0.24

        width: launcher.isSide ? (parent.width - 16) : (parent.width - 24)
        height: launcher.isSide ? parent.height : (launcher.isBottom ? (parent.height - 14) : (parent.height - 24))
        x: launcher.isLeft
            ? (launcher.entered ? 0 : -width)
            : (launcher.isRight ? (launcher.entered ? 16 : parent.width) : 12)
        y: launcher.isSide
            ? 0
            : (launcher.isBottom ? (launcher.entered ? 14 : parent.height) : 12)

        cornerRadius: 28
        cornerRadii: launcher.isLeft
            ? Qt.vector4d(0, 28, 28, 0)
            : (launcher.isRight
                ? Qt.vector4d(28, 0, 0, 28)
                : (launcher.isBottom
                    ? Qt.vector4d(28, 28, 0, 0)
                    : Qt.vector4d(26, 26, 26, 26)))
        edgeAttach: launcher.isLeft
            ? Qt.vector4d(1, 0, 1, 1)
            : (launcher.isRight
                ? Qt.vector4d(0, 1, 1, 1)
                : (launcher.isBottom
                    ? Qt.vector4d(0, 0, 0, 1)
                    : Qt.vector4d(0, 0, 0, 0)))

        opacity: launcher.entered ? 1.0 : (launcher.isCenter ? 0.0 : 0.92)
        scale: launcher.isCenter ? (launcher.entered ? 1.0 : 0.94) : 1.0
        Behavior on x { NumberAnimation { duration: ShellState.animMs(320); easing.type: Easing.OutExpo } }
        Behavior on y { NumberAnimation { duration: ShellState.animMs(320); easing.type: Easing.OutExpo } }
        Behavior on opacity { NumberAnimation { duration: ShellState.animMs(170); easing.type: Easing.OutCubic } }
        Behavior on scale { NumberAnimation { duration: ShellState.animMs(250); easing.type: Easing.OutBack; easing.overshoot: 0.65 } }

        ColumnLayout {
            anchors.fill: parent
            anchors.leftMargin: 18
            anchors.rightMargin: 18
            anchors.topMargin: (launcher.isSide && ShellState.barPosition === "top") ? (ShellState.barHeight + 22) : 18
            anchors.bottomMargin: (launcher.isSide && ShellState.barPosition === "bottom") ? (ShellState.barHeight + 22) : (launcher.isBottom ? 22 : 18)
            spacing: 12

            // Unified Recessed Search Capsule
            Rectangle {
                Layout.fillWidth: true
                implicitHeight: 50
                radius: 17
                color: launcher.subPillBg
                border.width: 1
                border.color: searchInput.activeFocus ? Theme.primary : launcher.cardBorder
                Behavior on border.color { ColorAnimation { duration: 150 } }

                RowLayout {
                    anchors.fill: parent
                    anchors.leftMargin: 10
                    anchors.rightMargin: 12
                    spacing: 11

                    Rectangle {
                        implicitWidth: 32
                        implicitHeight: 32
                        radius: 10
                        color: Qt.rgba(Theme.primary.r, Theme.primary.g, Theme.primary.b, Theme.isDark ? 0.20 : 0.16)
                        border.width: 1
                        border.color: Qt.rgba(Theme.primary.r, Theme.primary.g, Theme.primary.b, 0.34)

                        Text {
                            anchors.centerIn: parent
                            text: launcher.isCalcMode ? "󰃬"
                                : (launcher.isCmdMode ? "󰆍"
                                : (launcher.isWebMode ? "󰖟"
                                : (launcher.isFileMode ? "󰉋"
                                : (launcher.isActionMode ? "󱐋" : "󰍉"))))
                            font.family: Theme.fontIcon
                            font.pixelSize: 17
                            color: Theme.primary
                        }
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
                            else ShellState.closeAll();
                        }
                        Keys.onDownPressed: launcher.moveSelection(1)
                        Keys.onUpPressed: launcher.moveSelection(-1)
                        Keys.onTabPressed: launcher.moveSelection(1)
                        Keys.onBacktabPressed: launcher.moveSelection(-1)
                        Keys.onReturnPressed: launcher.launchSelected()
                        Keys.onEnterPressed: launcher.launchSelected()

                        Keys.onPressed: event => {
                            if ((event.modifiers & Qt.ControlModifier) && event.key === Qt.Key_J) {
                                launcher.moveSelection(1);
                                event.accepted = true;
                            } else if ((event.modifiers & Qt.ControlModifier) && event.key === Qt.Key_K) {
                                launcher.moveSelection(-1);
                                event.accepted = true;
                            }
                        }

                        Text {
                            anchors.verticalCenter: parent.verticalCenter
                            text: I18n.t("searchApps")
                            font.family: Theme.fontUi
                            font.pixelSize: 13
                            color: Theme.fgSurfaceVariant
                            opacity: 0.68
                            visible: searchInput.text.length === 0
                        }
                    }

                    Rectangle {
                        visible: !launcher.isCalcMode && !launcher.isCmdMode && !launcher.isSpecialList && launcher.query.length === 0
                        implicitWidth: appCntTxt.implicitWidth + 14
                        implicitHeight: 22
                        radius: 11
                        color: launcher.cardBg
                        border.width: 1
                        border.color: launcher.cardBorder

                        Text {
                            id: appCntTxt
                            anchors.centerIn: parent
                            text: launcher.filteredApps.length + " " + I18n.t("appsCount")
                            font.family: Theme.fontMono
                            font.pixelSize: 10
                            color: Theme.fgSurfaceVariant
                        }
                    }

                    Rectangle {
                        visible: searchInput.text.length > 0
                        implicitWidth: 26
                        implicitHeight: 26
                        radius: 13
                        color: clrLaunchM.containsMouse
                            ? Qt.rgba(Theme.surfaceContainerHighest.r, Theme.surfaceContainerHighest.g, Theme.surfaceContainerHighest.b, launcher.isLiquid ? 0.28 : 0.56)
                            : launcher.cardBg
                        border.width: 1
                        border.color: launcher.cardBorder

                        Text {
                            anchors.centerIn: parent
                            text: "󰅖"
                            font.family: Theme.fontIcon
                            font.pixelSize: 12
                            color: Theme.fgSurface
                        }

                        MouseArea {
                            id: clrLaunchM
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onClicked: {
                                searchInput.text = "";
                                searchInput.forceActiveFocus();
                            }
                        }
                    }
                }
            }

            // Quick Clickable Prefix Mode Bar (= Calc | > Cmd | ? Web | ~ Files | @ Actions)
            RowLayout {
                Layout.fillWidth: true
                spacing: 6

                Repeater {
                    model: [
                        { pfx: "=", icon: "󰃬", label: "Calc",    on: launcher.isCalcMode },
                        { pfx: ">", icon: "󰆍", label: "Shell",   on: launcher.isCmdMode },
                        { pfx: "?", icon: "󰖟", label: "Web",     on: launcher.isWebMode },
                        { pfx: "~", icon: "󰉋", label: "Files",   on: launcher.isFileMode },
                        { pfx: "@", icon: "󱐋", label: "Actions", on: launcher.isActionMode }
                    ]

                    Rectangle {
                        id: pfxChip
                        required property var modelData
                        Layout.fillWidth: true
                        implicitHeight: 26
                        radius: 11
                        color: modelData.on
                            ? Qt.rgba(Theme.primaryContainer.r, Theme.primaryContainer.g, Theme.primaryContainer.b, launcher.isSolid ? 0.92 : (launcher.isLiquid ? 0.52 : 0.76))
                            : (pfxM.containsMouse
                                ? Qt.rgba(Theme.surfaceContainerHighest.r, Theme.surfaceContainerHighest.g, Theme.surfaceContainerHighest.b, launcher.isLiquid ? 0.24 : 0.48)
                                : launcher.cardBg)
                        border.width: 1
                        border.color: modelData.on
                            ? Qt.rgba(Theme.primary.r, Theme.primary.g, Theme.primary.b, 0.65)
                            : launcher.cardBorder
                        Behavior on color { ColorAnimation { duration: 130 } }

                        RowLayout {
                            anchors.centerIn: parent
                            spacing: 5
                            Text {
                                text: pfxChip.modelData.pfx
                                font.family: Theme.fontMono
                                font.pixelSize: 10
                                font.bold: true
                                color: pfxChip.modelData.on ? Theme.fgPrimaryContainer : Theme.primary
                            }
                            Text {
                                text: pfxChip.modelData.label
                                font.family: Theme.fontUi
                                font.pixelSize: 11
                                font.weight: pfxChip.modelData.on ? Font.DemiBold : Font.Medium
                                color: pfxChip.modelData.on ? Theme.fgPrimaryContainer : Theme.fgSurfaceVariant
                            }
                        }

                        MouseArea {
                            id: pfxM
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onClicked: {
                                if (pfxChip.modelData.on) searchInput.text = "";
                                else searchInput.text = pfxChip.modelData.pfx + " ";
                                searchInput.forceActiveFocus();
                            }
                        }
                    }
                }
            }

            // Calculator card ("=" mode)
            GlassPill {
                visible: launcher.isCalcMode
                Layout.fillWidth: true
                implicitHeight: 84
                cornerRadius: 18
                active: launcher.calcResult.length > 0
                interactive: launcher.calcResult.length > 0

                RowLayout {
                    anchors.fill: parent
                    anchors.margins: 18
                    spacing: 14

                    Text { text: "󰃬"; font.family: Theme.fontIcon; font.pixelSize: 28; color: Theme.primary }

                    ColumnLayout {
                        Layout.fillWidth: true
                        spacing: 2

                        Text {
                            text: launcher.calcResult.length > 0 ? launcher.calcResult : I18n.t("calcHint")
                            font.family: Theme.fontMono
                            font.pixelSize: launcher.calcResult.length > 0 ? 22 : 14
                            font.bold: launcher.calcResult.length > 0
                            color: launcher.calcResult.length > 0 ? Theme.fgPrimaryContainer : Theme.fgSurfaceVariant
                        }
                        Text {
                            visible: launcher.calcResult.length > 0
                            text: I18n.t("calcCopy")
                            font.family: Theme.fontUi
                            font.pixelSize: 11
                            color: Theme.fgSurfaceVariant
                        }
                    }
                }

                MouseArea {
                    anchors.fill: parent
                    cursorShape: Qt.PointingHandCursor
                    onClicked: launcher.launchSelected()
                }
            }

            // Command card (">" mode)
            GlassPill {
                visible: launcher.isCmdMode
                Layout.fillWidth: true
                implicitHeight: 74
                cornerRadius: 18
                active: launcher.query.trim().length > 1
                interactive: launcher.query.trim().length > 1

                RowLayout {
                    anchors.fill: parent
                    anchors.margins: 18
                    spacing: 14

                    Text { text: "󰆍"; font.family: Theme.fontIcon; font.pixelSize: 24; color: Theme.tertiary }

                    ColumnLayout {
                        Layout.fillWidth: true
                        spacing: 2

                        Text {
                            text: launcher.query.trim().length > 1 ? launcher.query.trim().slice(1).trim() : I18n.t("cmdHint")
                            font.family: Theme.fontMono
                            font.pixelSize: 14
                            font.bold: launcher.query.trim().length > 1
                            color: Theme.fgSurface
                            elide: Text.ElideRight
                            Layout.fillWidth: true
                        }
                        Text { text: I18n.t("cmdRun"); font.family: Theme.fontUi; font.pixelSize: 11; color: Theme.fgSurfaceVariant }
                    }
                }

                MouseArea {
                    anchors.fill: parent
                    cursorShape: Qt.PointingHandCursor
                    onClicked: launcher.launchSelected()
                }
            }

            // Special list view: Web search (?), File search (~), Quick actions (@)
            ListView {
                id: specialList
                visible: launcher.isSpecialList
                Layout.fillWidth: true
                Layout.fillHeight: true
                spacing: 6
                clip: true
                boundsBehavior: Flickable.StopAtBounds
                model: launcher.activeSpecialModel

                delegate: Rectangle {
                    id: spRow
                    required property var modelData
                    required property int index
                    readonly property bool isSelected: index === launcher.selectedIndex

                    width: ListView.view.width
                    height: 50
                    radius: 15
                    color: isSelected
                        ? Qt.rgba(Theme.primaryContainer.r, Theme.primaryContainer.g, Theme.primaryContainer.b, launcher.isSolid ? 0.92 : (launcher.isLiquid ? 0.46 : 0.74))
                        : (spMouse.containsMouse
                            ? Qt.rgba(Theme.surfaceContainerHigh.r, Theme.surfaceContainerHigh.g, Theme.surfaceContainerHigh.b, launcher.isLiquid ? 0.18 : 0.40)
                            : "transparent")
                    border.width: isSelected ? 1 : 0
                    border.color: Qt.rgba(Theme.primary.r, Theme.primary.g, Theme.primary.b, 0.65)
                    Behavior on color { ColorAnimation { duration: 130 } }

                    RowLayout {
                        anchors.fill: parent
                        anchors.leftMargin: 12; anchors.rightMargin: 14
                        spacing: 12

                        Rectangle {
                            implicitWidth: 32; implicitHeight: 32; radius: 10
                            color: Qt.rgba(Theme.primary.r, Theme.primary.g, Theme.primary.b, 0.18)
                            Text {
                                anchors.centerIn: parent
                                text: spRow.modelData.icon
                                font.family: Theme.fontIcon
                                font.pixelSize: 16
                                color: Theme.primary
                            }
                        }

                        ColumnLayout {
                            Layout.fillWidth: true
                            spacing: 1
                            Text {
                                Layout.fillWidth: true
                                text: spRow.modelData.title
                                font.family: Theme.fontUi
                                font.pixelSize: 13
                                font.weight: spRow.isSelected ? Font.DemiBold : Font.Medium
                                color: spRow.isSelected ? Theme.fgPrimaryContainer : Theme.fgSurface
                                elide: Text.ElideRight
                            }
                            Text {
                                Layout.fillWidth: true
                                text: spRow.modelData.desc
                                font.family: Theme.fontMono
                                font.pixelSize: 10
                                color: Theme.fgSurfaceVariant
                                elide: Text.ElideMiddle
                            }
                        }

                        Rectangle {
                            visible: spRow.isSelected
                            implicitWidth: 26; implicitHeight: 22; radius: 7
                            color: Qt.rgba(Theme.primary.r, Theme.primary.g, Theme.primary.b, 0.22)
                            Text { anchors.centerIn: parent; text: "󰌑"; font.family: Theme.fontIcon; font.pixelSize: 13; color: Theme.primary }
                        }
                    }

                    MouseArea {
                        id: spMouse
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onEntered: launcher.selectedIndex = spRow.index
                        onClicked: launcher.triggerSpecialItem(spRow.modelData)
                    }
                }

                Text {
                    anchors.centerIn: parent
                    visible: launcher.isFileMode && launcher.fileResults.length === 0
                    text: launcher.searchingFiles
                        ? I18n.t("fileSearching")
                        : (launcher.query.trim().length <= 1 ? I18n.t("fileSearchHint") : I18n.t("noFilesFound"))
                    font.family: Theme.fontUi
                    font.pixelSize: 13
                    color: Theme.fgSurfaceVariant
                }
            }

            // Application list (default mode)
            ListView {
                id: appList
                visible: !launcher.isCalcMode && !launcher.isCmdMode && !launcher.isSpecialList
                Layout.fillWidth: true
                Layout.fillHeight: true
                spacing: 6
                clip: true
                boundsBehavior: Flickable.StopAtBounds
                model: launcher.filteredApps

                delegate: Rectangle {
                    id: appRow
                    required property var modelData
                    required property int index

                    readonly property bool isSelected: index === launcher.selectedIndex
                    readonly property string resolvedIcon: modelData.icon ? Quickshell.iconPath(modelData.icon, true) : ""

                    width: ListView.view.width
                    height: 54
                    radius: 16

                    color: isSelected
                        ? Qt.rgba(Theme.primaryContainer.r, Theme.primaryContainer.g, Theme.primaryContainer.b, launcher.isSolid ? 0.92 : (launcher.isLiquid ? 0.46 : 0.74))
                        : (rowMouse.containsMouse
                            ? Qt.rgba(Theme.surfaceContainerHigh.r, Theme.surfaceContainerHigh.g, Theme.surfaceContainerHigh.b, launcher.isLiquid ? 0.18 : 0.40)
                            : "transparent")

                    border.width: isSelected ? 1 : 0
                    border.color: Qt.rgba(Theme.primary.r, Theme.primary.g, Theme.primary.b, 0.65)
                    Behavior on color { ColorAnimation { duration: 140 } }

                    RowLayout {
                        anchors.fill: parent
                        anchors.leftMargin: 12; anchors.rightMargin: 14
                        spacing: 12

                        Item {
                            implicitWidth: 34; implicitHeight: 34

                            Image {
                                id: appImg
                                anchors.fill: parent
                                source: appRow.resolvedIcon
                                sourceSize.width: 64; sourceSize.height: 64
                                fillMode: Image.PreserveAspectFit
                                asynchronous: true
                                visible: status === Image.Ready
                            }

                            Rectangle {
                                anchors.fill: parent
                                radius: 10
                                visible: appImg.status !== Image.Ready
                                color: Qt.rgba(Theme.primary.r, Theme.primary.g, Theme.primary.b, 0.18)

                                Text {
                                    anchors.centerIn: parent
                                    text: appRow.modelData.runInTerminal ? "󰆍" : "󰣆"
                                    font.family: Theme.fontIcon
                                    font.pixelSize: 18
                                    color: Theme.primary
                                }
                            }
                        }

                        ColumnLayout {
                            Layout.fillWidth: true
                            spacing: 1

                            Text {
                                Layout.fillWidth: true
                                text: appRow.modelData.name
                                font.family: Theme.fontUi
                                font.pixelSize: 14
                                font.weight: appRow.isSelected ? Font.DemiBold : Font.Medium
                                color: appRow.isSelected ? Theme.fgPrimaryContainer : Theme.fgSurface
                                elide: Text.ElideRight
                            }

                            Text {
                                Layout.fillWidth: true
                                readonly property string desc: appRow.modelData.comment || appRow.modelData.genericName || ""
                                visible: desc.length > 0
                                text: desc
                                font.family: Theme.fontUi
                                font.pixelSize: 11
                                color: Theme.fgSurfaceVariant
                                elide: Text.ElideRight
                            }
                        }

                        Rectangle {
                            visible: appRow.isSelected
                            implicitWidth: 26; implicitHeight: 22; radius: 7
                            color: Qt.rgba(Theme.primary.r, Theme.primary.g, Theme.primary.b, 0.22)

                            Text { anchors.centerIn: parent; text: "󰌑"; font.family: Theme.fontIcon; font.pixelSize: 13; color: Theme.primary }
                        }
                    }

                    MouseArea {
                        id: rowMouse
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onEntered: launcher.selectedIndex = appRow.index
                        onClicked: launcher.launchApp(appRow.modelData)
                    }
                }
            }

            // Empty search state
            Item {
                visible: !launcher.isCalcMode && !launcher.isCmdMode && !launcher.isSpecialList && launcher.filteredApps.length === 0
                Layout.fillWidth: true
                Layout.fillHeight: true

                Text {
                    anchors.centerIn: parent
                    text: I18n.t("noApps")
                    font.family: Theme.fontUi
                    font.pixelSize: 14
                    color: Theme.fgSurfaceVariant
                }
            }

            // Spacer for calculator / command mode
            Item {
                visible: launcher.isCalcMode || launcher.isCmdMode
                Layout.fillHeight: true
            }

            // Footer with keyboard hints & quick edge-position switcher
            RowLayout {
                Layout.fillWidth: true
                spacing: 10

                Text { text: I18n.t("navHint"); font.family: Theme.fontMono; font.pixelSize: 10; color: Theme.fgSurfaceVariant }
                Text { visible: !launcher.isSide; text: I18n.t("launchHint"); font.family: Theme.fontMono; font.pixelSize: 10; color: Theme.fgSurfaceVariant }
                Item { Layout.fillWidth: true }

                // Gliding 4-position edge switcher (Left | Bottom | Center | Right)
                SegmentedControl {
                    Layout.fillWidth: false
                    implicitWidth: 128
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
                        ShellState.launcherOpen = false;
                        Qt.callLater(() => { ShellState.launcherOpen = true; });
                    }
                }

                Text { text: I18n.t("closeHint"); font.family: Theme.fontMono; font.pixelSize: 10; color: Theme.fgSurfaceVariant }
            }
        }
    }
}
