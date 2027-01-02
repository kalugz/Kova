import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import "../services"

PanelWindow {
    id: sheetWin

    // Kova Keybindings Cheat Sheet (live-parsed from ~/.config/hypr/modules/binds.lua)
    WlrLayershell.namespace: "quickshell-glass-cheatsheet"
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.keyboardFocus: WlrKeyboardFocus.Exclusive
    exclusionMode: ExclusionMode.Ignore

    implicitWidth: Math.min(820, Math.max(600, (screen ? screen.width : 1920) - 48))
    implicitHeight: Math.min(560, Math.max(400, (screen ? screen.height : 1080) - 72))
    color: "transparent"

    property string query: ""
    property bool entered: false
    property var parsedSections: []

    FileView {
        id: bindsLuaFile
        path: (Quickshell.env("XDG_CONFIG_HOME") || (Quickshell.env("HOME") + "/.config")) + "/hypr/modules/binds.lua"
        blockLoading: true
        onLoadFailed: {
            if (String(bindsLuaFile.path) !== "/usr/share/kova/config/hypr/modules/binds.lua") {
                bindsLuaFile.path = "/usr/share/kova/config/hypr/modules/binds.lua";
            }
        }
        onLoaded: sheetWin.parsedSections = sheetWin.parseBindsLua(text())
    }

    function prettyKeyToken(tok) {
        const k = String(tok || "").trim();
        const map = {
            "slash": "/", "comma": ",", "period": ".", "grave": "`", "Escape": "Esc",
            "Return": "↵", "SHIFT": "Shift", "CTRL": "Ctrl", "ALT": "Alt",
            "left": "←", "right": "→", "up": "↑", "down": "↓",
            "mouse:272": "LMB", "mouse:273": "RMB",
            "mouse_down": "Scroll↓", "mouse_up": "Scroll↑",
            "XF86AudioRaiseVolume": "Vol+", "XF86AudioLowerVolume": "Vol−",
            "XF86AudioMute": "Mute", "XF86AudioMicMute": "MicMute",
            "XF86MonBrightnessUp": "Bright+", "XF86MonBrightnessDown": "Bright−",
            "XF86AudioNext": "Next", "XF86AudioPrev": "Prev",
            "XF86AudioPlay": "Play", "XF86AudioPause": "Pause"
        };
        return map[k] || k;
    }

    function describeLuaAction(rawAct, vars) {
        const a = String(rawAct || "").trim();
        const knownIpc = {
            "toggleLauncher":        I18n.t("kbLauncher"),
            "toggleControlCenter":   I18n.t("kbControl"),
            "toggleNotifications":   I18n.t("kbNotif"),
            "toggleClipboard":       I18n.t("kbClip"),
            "togglePowerMenu":       I18n.t("kbPower"),
            "toggleCheatSheet":      I18n.t("kbSheet"),
            "toggleAbout":           I18n.t("kbAbout"),
            "toggleSettings":        I18n.t("kbSettings"),
            "toggleOverview":        I18n.t("kbOverview"),
            "altTabNext":            I18n.t("kbAltTab"),
            "toggleEmojiPicker":     I18n.t("kbEmoji"),
            "openFocusPopup":        I18n.t("kbPomodoro"),
            "toggleNotes":           I18n.t("kbNotes"),
            "togglePrismWheel":      I18n.t("kbPrismWheel"),
            "toggleOpticalLoupe":    I18n.t("kbOpticalLoupe"),
            "openWelcome":           I18n.t("kbWelcome"),
            "toggleMediaPopup":      I18n.t("kbIsland"),
            "toggleWallpaperPicker": I18n.t("kbWall"),
            "toggleDesktopEdit":     I18n.t("kbDesktopEdit"),
            "toggleMode":            I18n.t("kbThemeMode"),
            "toggleCaptureHub":      I18n.t("kbCapture"),
            "toggleGameMode":          I18n.t("kbGame"),
            "toggleGameBar":           I18n.t("gameBarTitle"),
            "toggleLiquidGlass":       I18n.t("kbGlass"),
            "toggleActiveWindowSurface": "Toggle Active Window Opaque / No-Blur",
            "toggleDashboard":         "Kova Bento Dashboard",
            "toggleZenMode":           "Toggle Zen Mode",
            "toggleAmbient":           "Kova Ambient StandBy Mode",
            "toggleDisks":             I18n.t("disksAppTitle"),
            "toggleLang":              "Switch Language (EN ↔ PL)",
            "lockScreen":            I18n.t("kbLock"),
            "stepBrightness":        "Screen Brightness"
        };
        const ipcMatch = a.match(/qs ipc call shell\s+([A-Za-z0-9_]+)/);
        if (ipcMatch && knownIpc[ipcMatch[1]]) return knownIpc[ipcMatch[1]];
        if (a.includes("qs-record start-screen")) return I18n.t("kbRec");
        if (a.includes("qs-record start-region")) return I18n.t("kbRec") + " (Region)";
        if (a.includes("qs-capture pick")) return I18n.t("kbPicker");
        if (a.includes("satty")) return I18n.t("kbShot");
        if (a.includes("hyprshutdown") || a.includes("hl.dsp.exit")) return "Exit Hyprland";
        if (a.includes("dsp.window.close")) return I18n.t("kbCloseWin");
        if (a.includes("dsp.window.float")) return I18n.t("kbFloat");
        if (a.includes("dsp.window.fullscreen")) return I18n.t("kbFull");
        if (a.includes("dsp.window.pseudo")) return "Toggle Pseudotile";
        if (a.includes("togglesplit")) return I18n.t("kbSplit");
        if (a.includes("dsp.window.drag")) return I18n.t("kbMouseWin") + " (Move)";
        if (a.includes("dsp.window.resize")) return I18n.t("kbMouseWin") + " (Resize)";
        if (a.includes("toggle_special")) return I18n.t("kbScratch");
        if (a.includes("special:magic")) return "Send Window to Scratchpad";
        if (a.includes("dsp.focus") && a.includes("direction")) {
            const dm = a.match(/direction\s*=\s*["'](\w+)["']/);
            return dm ? ("Focus " + dm[1]) : I18n.t("kbFocus");
        }
        if (a.includes("exec_cmd(terminal)")) return I18n.t("kbTerm");
        if (a.includes("exec_cmd(browser)")) return I18n.t("kbBrowser");
        if (a.includes("exec_cmd(files)")) return I18n.t("ccTileFiles");
        if (a.includes("exec_cmd(editor)")) return I18n.t("kbEditor");
        if (a.includes("qs-scratchpad toggle terminal")) return "Drop-Down Terminal Scratchpad";
        if (a.includes("qs-scratchpad toggle monitor")) return "Drop-Down System Monitor (btop)";
        if (a.includes("qs-scratchpad toggle music")) return "Drop-Down Music Scratchpad";
        if (a.includes("set-volume")) return "Volume Control";
        if (a.includes("set-mute") && a.includes("SOURCE")) return "Toggle Microphone Mute";
        if (a.includes("set-mute")) return "Toggle Audio Mute";
        if (a.includes("playerctl")) {
            const pm = a.match(/playerctl\s+([a-z-]+)/);
            return pm ? ("Media: " + pm[1]) : "Media Control";
        }
        const cmdM = a.match(/exec_cmd\(["']([^"']+)["']\)/);
        if (cmdM) return cmdM[1].slice(0, 44);
        return a.replace(/^hl\.dsp\./, "").slice(0, 44);
    }

    function sectionIconFor(title) {
        const t = title.toLowerCase();
        if (t.includes("app")) return "󰆍";
        if (t.includes("quickshell") || t.includes("shell") || t.includes("ipc")) return ShellState.distroIcon;
        if (t.includes("window") || t.includes("focus") || t.includes("workspace") || t.includes("scratch")) return "󰖲";
        if (t.includes("util") || t.includes("game") || t.includes("glass")) return "󰂵";
        if (t.includes("media") || t.includes("multi")) return "󰝚";
        return "󰌌";
    }

    function parseBindsLua(src) {
        if (!src || src.trim().length === 0) return [];
        const vars = { mainMod: "SUPER" };
        const lines = src.split("\n");
        for (let i = 0; i < lines.length; i++) {
            const vm = lines[i].match(/^\s*local\s+([A-Za-z_]\w*)\s*=\s*["']([^"']+)["']/);
            if (vm) vars[vm[1]] = vm[2];
        }

        const sectionsOut = [];
        let curSec = { title: I18n.t("secShell"), icon: ShellState.distroIcon, items: [] };
        let inWsLoop = false;
        const seenCombo = {};

        for (let i = 0; i < lines.length; i++) {
            const line = lines[i].trim();
            if (line.length === 0) continue;
            if (line.startsWith("--")) {
                const rawTitle = line.replace(/^--+\s*/, "").replace(/\s*\(.*\)\s*$/, "").trim();
                if (rawTitle.length > 0 && i > 0) {
                    if (curSec.items.length > 0) sectionsOut.push(curSec);
                    curSec = { title: rawTitle, icon: sectionIconFor(rawTitle), items: [] };
                }
                continue;
            }
            if (line.startsWith("for i = 1, 10")) {
                inWsLoop = true;
                curSec.items.push({ keys: [vars.mainMod || "SUPER", "1..0"], desc: I18n.t("kbWs") });
                curSec.items.push({ keys: [vars.mainMod || "SUPER", "Shift", "1..0"], desc: "Move Window to Workspace 1..10" });
                continue;
            }
            if (inWsLoop) {
                if (line === "end") inWsLoop = false;
                continue;
            }
            const bm = line.match(/^hl\.bind\(([^,]+),\s*(.+)\)\s*$/);
            if (!bm) continue;
            let keyExpr = bm[1].trim();
            const actExpr = bm[2].trim();
            if (actExpr.includes("altTabConfirm") || actExpr.includes("altTabPrev")) continue;

            // Resolve Lua string concatenation with mainMod/vars
            keyExpr = keyExpr.replace(/\b([A-Za-z_]\w*)\b/g, (m) => vars[m] ? ("\"" + vars[m] + "\"") : m);
            const parts = [];
            const strMatches = keyExpr.match(/"([^"]+)"|'([^']+)'/g) || [];
            const joined = strMatches.map(s => s.slice(1, -1)).join("");
            const rawTokens = joined.split("+").map(t => t.trim()).filter(t => t.length > 0);
            for (let t = 0; t < rawTokens.length; t++) {
                parts.push(prettyKeyToken(rawTokens[t]));
            }
            if (parts.length === 0) continue;
            const sig = parts.join("+");
            if (seenCombo[sig]) continue;
            seenCombo[sig] = true;
            curSec.items.push({ keys: parts, desc: describeLuaAction(actExpr, vars) });
        }
        if (curSec.items.length > 0) sectionsOut.push(curSec);
        return sectionsOut;
    }

    Component.onCompleted: {
        parsedSections = parseBindsLua(bindsLuaFile.text());
        Qt.callLater(() => { entered = true; });
    }

    readonly property var fallbackSections: [
        {
            title: I18n.t("secShell"),
            icon: ShellState.distroIcon,
            items: [
                { keys: ["SUPER", "R"],            desc: I18n.t("kbLauncher") },
                { keys: ["SUPER", "Space"],        desc: I18n.t("kbControl") },
                { keys: ["SUPER", "A"],            desc: I18n.t("kbIsland") },
                { keys: ["SUPER", "W"],            desc: I18n.t("kbWall") },
                { keys: ["SUPER", "G"],            desc: I18n.t("kbNotes") },
                { keys: ["SUPER", "X"],            desc: I18n.t("kbPrismWheel") },
                { keys: ["SUPER", "Z"],            desc: I18n.t("kbOpticalLoupe") },
                { keys: ["Print"],                 desc: I18n.t("kbCapture") },
                { keys: ["SUPER", "Shift", "N"],   desc: I18n.t("kbNotif") },
                { keys: ["SUPER", "Shift", "V"],   desc: I18n.t("kbClip") },
                { keys: ["SUPER", "."],            desc: I18n.t("kbEmoji") },
                { keys: ["SUPER", "O"],            desc: I18n.t("kbPomodoro") },
                { keys: ["SUPER", "Esc"],          desc: I18n.t("kbPower") },
                { keys: ["SUPER", "Tab"],          desc: I18n.t("kbOverview") },
                { keys: ["ALT", "Tab"],            desc: I18n.t("kbAltTab") },
                { keys: ["SUPER", ","],            desc: I18n.t("kbSettings") },
                { keys: ["SUPER", "Shift", "W"],   desc: I18n.t("kbWelcome") },
                { keys: ["SUPER", "I"],            desc: I18n.t("kbAbout") },
                { keys: ["SUPER", "/"],            desc: I18n.t("kbSheet") }
            ]
        },
        {
            title: I18n.t("secLook"),
            icon: "󰂵",
            items: [
                { keys: ["SUPER", "F1"],           desc: I18n.t("kbGame") },
                { keys: ["SUPER", "F2"],           desc: I18n.t("kbGlass") },
                { keys: ["SUPER", "Shift", "T"],   desc: I18n.t("kbThemeMode") },
                { keys: ["SUPER", "Shift", "S"],   desc: I18n.t("kbShot") },
                { keys: ["SUPER", "Shift", "R"],   desc: I18n.t("kbRec") },
                { keys: ["SUPER", "Shift", "C"],   desc: I18n.t("kbPicker") },
                { keys: ["SUPER", "L"],            desc: I18n.t("kbLock") }
            ]
        },
        {
            title: I18n.t("secApps"),
            icon: "󰆍",
            items: [
                { keys: ["SUPER", "Q"],            desc: I18n.t("kbTerm") },
                { keys: ["SUPER", "B"],            desc: I18n.t("kbBrowser") },
                { keys: ["SUPER", "N"],            desc: I18n.t("kbEditor") },
                { keys: ["Scroll", "󰕾"],           desc: I18n.t("kbVolScroll") },
                { keys: ["RMB", "󰂚"],              desc: I18n.t("kbDndClick") }
            ]
        },
        {
            title: I18n.t("secWindows"),
            icon: "󰖲",
            items: [
                { keys: ["SUPER", "C"],            desc: I18n.t("kbCloseWin") },
                { keys: ["SUPER", "V"],            desc: I18n.t("kbFloat") },
                { keys: ["SUPER", "F"],            desc: I18n.t("kbFull") },
                { keys: ["SUPER", "J"],            desc: I18n.t("kbSplit") },
                { keys: ["SUPER", "←↑↓→"],         desc: I18n.t("kbFocus") },
                { keys: ["SUPER", "1..0"],         desc: I18n.t("kbWs") },
                { keys: ["SUPER", "S"],            desc: I18n.t("kbScratch") },
                { keys: ["SUPER", "LMB / RMB"],    desc: I18n.t("kbMouseWin") }
            ]
        }
    ]

    readonly property var sections: (parsedSections && parsedSections.length > 0) ? parsedSections : fallbackSections

    readonly property var filteredSections: {
        const q = query.trim().toLowerCase();
        if (q.length === 0) return sections;
        const out = [];
        for (let i = 0; i < sections.length; i++) {
            const sec = sections[i];
            const matched = sec.items.filter(it =>
                it.desc.toLowerCase().includes(q) ||
                it.keys.join(" ").toLowerCase().includes(q) ||
                sec.title.toLowerCase().includes(q)
            );
            if (matched.length > 0) {
                out.push({ title: sec.title, icon: sec.icon, items: matched });
            }
        }
        return out;
    }

    Rectangle {
        anchors.centerIn: parent
        width: sheetWin.width - 16
        height: sheetWin.height - 16
        radius: Theme.rXl
        color: Theme.panelBg

        opacity: sheetWin.entered ? 1.0 : 0.0
        scale: sheetWin.entered ? 1.0 : 0.95
        Behavior on opacity { NumberAnimation { duration: ShellState.animMs(130); easing.type: Easing.OutCubic } }
        Behavior on scale { NumberAnimation { duration: ShellState.animMs(185); easing.type: Easing.OutExpo } }

        ColumnLayout {
            anchors.fill: parent
            anchors.margins: 20
            spacing: 14

            // Header + search bar (zero icon box slop)
            RowLayout {
                Layout.fillWidth: true
                spacing: 10

                Text { text: "󰌌"; font.family: Theme.fontIcon; font.pixelSize: 20; color: Theme.primary }

                Text {
                    text: I18n.t("cheatTitle")
                    font.family: Theme.fontUi
                    font.pixelSize: 17
                    font.weight: Font.Bold
                    color: Theme.fgSurface
                }

                Item { Layout.fillWidth: true }

                Rectangle {
                    implicitWidth: 278
                    implicitHeight: 36
                    radius: Theme.rMd
                    color: Theme.tonalMid
                    border.width: searchBox.activeFocus ? 2 : 0
                    border.color: Theme.primary

                    RowLayout {
                        anchors.fill: parent
                        anchors.leftMargin: 12
                        anchors.rightMargin: 10
                        spacing: 8

                        Text {
                            text: "󰍉"
                            font.family: Theme.fontIcon
                            font.pixelSize: 14
                            color: searchBox.activeFocus ? Theme.primary : Theme.fgSurfaceVariant
                        }

                        TextInput {
                            id: searchBox
                            Layout.fillWidth: true
                            font.family: Theme.fontUi
                            font.pixelSize: 13
                            color: Theme.fgSurface
                            selectionColor: Theme.primaryContainer
                            selectedTextColor: Theme.fgPrimaryContainer
                            clip: true
                            focus: true

                            onTextChanged: sheetWin.query = text
                            Component.onCompleted: forceActiveFocus()

                            Keys.onEscapePressed: {
                                if (text.length > 0) text = "";
                                else ShellState.closeAll();
                            }

                            Text {
                                anchors.verticalCenter: parent.verticalCenter
                                text: I18n.t("searchShortcut")
                                font.family: Theme.fontUi
                                font.pixelSize: 12
                                color: Theme.fgSurfaceVariant
                                opacity: 0.65
                                visible: searchBox.text.length === 0
                            }
                        }

                        Text {
                            visible: searchBox.text.length > 0
                            text: "󰅖"
                            font.family: Theme.fontIcon
                            font.pixelSize: 12
                            color: Theme.fgSurfaceVariant
                            MouseArea {
                                anchors.fill: parent
                                anchors.margins: -4
                                cursorShape: Qt.PointingHandCursor
                                onClicked: searchBox.text = ""
                            }
                        }
                    }
                }

                Rectangle {
                    implicitWidth: 34
                    implicitHeight: 34
                    radius: 17
                    color: shClsM.containsMouse ? Theme.tonalHover : Theme.tonalMid
                    Behavior on color { ColorAnimation { duration: ShellState.animMs(100) } }

                    Text {
                        anchors.centerIn: parent
                        text: "󰅖"
                        font.family: Theme.fontIcon
                        font.pixelSize: 13
                        color: Theme.fgSurface
                    }

                    MouseArea {
                        id: shClsM
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: ShellState.closeAll()
                    }
                }
            }

            // 2-column category grid
            Flickable {
                Layout.fillWidth: true
                Layout.fillHeight: true
                contentWidth: width
                contentHeight: gridCol.implicitHeight
                clip: true
                boundsBehavior: Flickable.StopAtBounds

                GridLayout {
                    id: gridCol
                    width: parent.width
                    columns: 2
                    rowSpacing: 12
                    columnSpacing: 12

                    Repeater {
                        model: sheetWin.filteredSections

                        delegate: Rectangle {
                            required property var modelData
                            Layout.fillWidth: true
                            Layout.alignment: Qt.AlignTop
                            implicitHeight: secCol.implicitHeight + 24
                            radius: Theme.rLg
                            color: Theme.tonalLow

                            ColumnLayout {
                                id: secCol
                                anchors.left: parent.left
                                anchors.right: parent.right
                                anchors.top: parent.top
                                anchors.margins: 12
                                spacing: 8

                                RowLayout {
                                    Layout.fillWidth: true
                                    spacing: 8

                                    Text {
                                        text: modelData.icon
                                        font.family: Theme.fontIcon
                                        font.pixelSize: 15
                                        color: Theme.primary
                                    }

                                    Text {
                                        text: modelData.title
                                        font.family: Theme.fontUi
                                        font.pixelSize: 13
                                        font.weight: Font.Bold
                                        color: Theme.primary
                                    }
                                }

                                Repeater {
                                    model: modelData.items

                                    delegate: RowLayout {
                                        required property var modelData
                                        Layout.fillWidth: true
                                        spacing: 8

                                        Row {
                                            spacing: 4

                                            Repeater {
                                                model: modelData.keys

                                                delegate: Rectangle {
                                                    required property string modelData
                                                    implicitWidth: keyLbl.implicitWidth + 12
                                                    implicitHeight: 22
                                                    radius: Theme.rXs
                                                    color: Theme.primaryContainer

                                                    Text {
                                                        id: keyLbl
                                                        anchors.centerIn: parent
                                                        text: modelData
                                                        font.family: Theme.fontMono
                                                        font.pixelSize: 10
                                                        font.bold: true
                                                        color: Theme.fgPrimaryContainer
                                                    }
                                                }
                                            }
                                        }

                                        Text {
                                            Layout.fillWidth: true
                                            text: modelData.desc
                                            font.family: Theme.fontUi
                                            font.pixelSize: 12
                                            color: Theme.fgSurface
                                            elide: Text.ElideRight
                                            horizontalAlignment: Text.AlignRight
                                        }
                                    }
                                }
                            }
                        }
                    }
                }
            }

            // Footer
            RowLayout {
                Layout.fillWidth: true

                Text {
                    text: I18n.t("cheatFooter")
                    font.family: Theme.fontMono
                    font.pixelSize: 11
                    color: Theme.fgSurfaceVariant
                    Layout.fillWidth: true
                }

                Text {
                    text: I18n.t("cheatClose")
                    font.family: Theme.fontMono
                    font.pixelSize: 11
                    color: Theme.fgSurfaceVariant
                }
            }
        }
    }
}
