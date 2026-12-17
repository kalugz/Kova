import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import "../services"

PanelWindow {
    id: sheetWin

    // Centered keybindings cheat sheet in Liquid Glass style (with search and dim_around)
    WlrLayershell.namespace: "quickshell-glass-cheatsheet"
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

    implicitWidth: Math.min(820, Math.max(600, (screen ? screen.width : 1920) - 48))
    implicitHeight: Math.min(560, Math.max(400, (screen ? screen.height : 1080) - 72))
    color: "transparent"

    readonly property real winScreenX: Math.round(((screen ? screen.width : 1920) - sheetWin.width) / 2)
    readonly property real winScreenY: Math.round(((screen ? screen.height : 1080) - sheetWin.height) / 2)

    VitrumBackdrop {
        id: sheetBackdrop
        screen: sheetWin.screen
        active: true
        captureWindows: true
        refreshMs: 500
        regionX: sheetWin.winScreenX - 44
        regionY: sheetWin.winScreenY - 44
        regionW: sheetWin.width + 88
        regionH: sheetWin.height + 88
    }

    property string query: ""
    property bool entered: false
    property var parsedSections: []

    FileView {
        id: bindsLuaFile
        path: Quickshell.env("HOME") + "/.config/hypr/modules/binds.lua"
        blockLoading: true
        onLoaded: sheetWin.parsedSections = sheetWin.parseBindsLua(text())
    }

    function prettyKeyToken(tok) {
        const k = String(tok || "").trim();
        const map = {
            "slash": "/", "comma": ",", "period": ".", "Escape": "Esc",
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
            "openWelcome":           I18n.t("kbWelcome"),
            "toggleMediaPopup":      I18n.t("kbIsland"),
            "toggleWallpaperPicker": I18n.t("kbWall"),
            "toggleMode":            I18n.t("kbThemeMode"),
            "toggleCaptureHub":      I18n.t("kbCapture"),
            "toggleGameMode":        I18n.t("kbGame"),
            "toggleLiquidGlass":     I18n.t("kbGlass"),
            "toggleLang":            "Switch Language (EN ↔ PL)",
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
        if (a.includes("exec_cmd(editor)")) return I18n.t("kbEditor");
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

    GlassPill {
        backdrop: sheetBackdrop
        screenX: sheetWin.winScreenX + x
        screenY: sheetWin.winScreenY + y
        dropShadow: true
        shadowPad: 10
        refractTintAlpha: Theme.isDark ? 0.17 : 0.24
        anchors.centerIn: parent
        width: sheetWin.width - 24
        height: sheetWin.height - 20
        cornerRadius: 28

        opacity: sheetWin.entered ? 1.0 : 0.0
        scale: sheetWin.entered ? 1.0 : 0.93

        Behavior on opacity { NumberAnimation { duration: 180 } }
        Behavior on scale { NumberAnimation { duration: 280; easing.type: Easing.OutBack; easing.overshoot: 0.7 } }

        ColumnLayout {
            anchors.fill: parent
            anchors.margins: 20
            spacing: 14

            // Header + search bar
            RowLayout {
                Layout.fillWidth: true
                spacing: 12

                Rectangle {
                    implicitWidth: 34; implicitHeight: 34; radius: 11
                    color: Qt.rgba(Theme.primary.r, Theme.primary.g, Theme.primary.b, Theme.isDark ? 0.20 : 0.16)
                    border.width: 1
                    border.color: Qt.rgba(Theme.primary.r, Theme.primary.g, Theme.primary.b, 0.36)
                    Text { anchors.centerIn: parent; text: "󰌌"; font.family: Theme.fontIcon; font.pixelSize: 18; color: Theme.primary }
                }

                Text {
                    text: I18n.t("cheatTitle")
                    font.family: Theme.fontUi
                    font.pixelSize: 17
                    font.weight: Font.Bold
                    color: Theme.fgSurface
                }

                Item { Layout.fillWidth: true }

                // Unified recessed filter bar
                Rectangle {
                    implicitWidth: 278
                    implicitHeight: 36
                    radius: 13
                    color: sheetWin.subPillBg
                    border.width: 1
                    border.color: searchBox.activeFocus ? Theme.primary : sheetWin.cardBorder
                    Behavior on border.color { ColorAnimation { duration: 140 } }

                    RowLayout {
                        anchors.fill: parent
                        anchors.leftMargin: 11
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
                    color: shClsM.containsMouse
                        ? Qt.rgba(Theme.surfaceContainerHighest.r, Theme.surfaceContainerHighest.g, Theme.surfaceContainerHighest.b, sheetWin.isLiquid ? 0.28 : 0.56)
                        : sheetWin.cardBg
                    border.width: 1
                    border.color: sheetWin.cardBorder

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
                            radius: 20
                            color: sheetWin.cardBg
                            border.width: 1
                            border.color: sheetWin.cardBorder

                            Rectangle {
                                visible: sheetWin.isLiquid
                                anchors.fill: parent
                                radius: 20
                                gradient: Gradient {
                                    GradientStop { position: 0.0; color: Qt.rgba(1, 1, 1, Theme.isDark ? 0.07 : 0.24) }
                                    GradientStop { position: 0.35; color: "transparent" }
                                }
                            }

                            ColumnLayout {
                                id: secCol
                                anchors.left: parent.left
                                anchors.right: parent.right
                                anchors.top: parent.top
                                anchors.margins: 12
                                spacing: 8

                                // Category title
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

                                // Keybinding rows
                                Repeater {
                                    model: modelData.items

                                    delegate: RowLayout {
                                        required property var modelData
                                        Layout.fillWidth: true
                                        spacing: 8

                                        // Keycap pills
                                        Row {
                                            spacing: 4

                                            Repeater {
                                                model: modelData.keys

                                                delegate: Rectangle {
                                                    required property string modelData
                                                    implicitWidth: keyLbl.implicitWidth + 12
                                                    implicitHeight: 22
                                                    radius: 7
                                                    color: Qt.rgba(Theme.primaryContainer.r, Theme.primaryContainer.g, Theme.primaryContainer.b, 0.55)
                                                    border.width: 1
                                                    border.color: Qt.rgba(Theme.primary.r, Theme.primary.g, Theme.primary.b, 0.45)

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
