import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Wayland
import Quickshell.Hyprland
import "../services"

PanelWindow {
    id: dockWin

    // Kova Smart Intellihide Dock — Pure Material 3 Expressive Tonal Dock
    // Zero Liquid Glass, zero VitrumBackdrop, snappy cosine wave + launch bounce.
    WlrLayershell.namespace: "quickshell-glass-dock"
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.keyboardFocus: WlrKeyboardFocus.None
    exclusionMode: ExclusionMode.Ignore

    anchors {
        bottom: true
    }

    readonly property int dockMarginBottom: ShellState.barPosition === "bottom"
        ? (ShellState.barHeight + (ShellState.barStyle === "attached" ? 4 : 14))
        : 0

    margins {
        bottom: dockMarginBottom
    }

    property bool hoverRevealed: false
    property string hoveredTooltip: ""
    property string hoveredMatch: ""
    property bool tipCardHovered: false
    property real hoverRowX: -9999
    property real tooltipTargetX: width * 0.5

    readonly property var hoveredAppWindows: hoveredMatch.length > 0 ? matchingWindows(hoveredMatch) : []

    function matchingWindows(matchStr) {
        if (!matchStr || !Hyprland.toplevels) return [];
        const list = Hyprland.toplevels.values;
        const m = String(matchStr).toLowerCase();
        const out = [];
        for (let i = 0; i < list.length; i++) {
            const t = list[i];
            if (!t) continue;
            const ipc = t.lastIpcObject || {};
            if (ipc.hidden) continue;
            const cls = (ipc.class || "").toLowerCase();
            const title = (t.title || ipc.title || "").toLowerCase();
            if (cls.includes(m) || (m === "nvim" && title.includes("nvim")) || (m === "btop" && title.includes("btop"))) {
                const ws = t.workspace ? t.workspace.id : (ipc.workspace ? ipc.workspace.id : 1);
                out.push({
                    addr: ipc.address || "",
                    title: t.title || ipc.title || ipc.class || matchStr,
                    ws: ws
                });
            }
        }
        return out.slice(0, 4);
    }

    function waveFor(item) {
        if (!item || hoverRowX < -1000) return 0.0;
        const cx = item.x + item.width * 0.5;
        const d = Math.abs(hoverRowX - cx);
        const rad = iconBox * 2.35;
        return d < rad ? (0.5 * (1.0 + Math.cos(Math.PI * d / rad))) : 0.0;
    }

    Timer {
        id: launchAutoHideTimer
        interval: 220
        repeat: false
        onTriggered: dockWin.hoverRevealed = false
    }

    readonly property bool workspaceEmpty: {
        if (!screen || !Hyprland.monitors || !Hyprland.toplevels) return true;
        const mons = Hyprland.monitors.values;
        let activeWsId = -1;
        for (let i = 0; i < mons.length; i++) {
            if (mons[i] && mons[i].name === screen.name && mons[i].activeWorkspace) {
                activeWsId = mons[i].activeWorkspace.id;
                break;
            }
        }
        if (activeWsId < 0) return true;

        const wins = Hyprland.toplevels.values;
        for (let j = 0; j < wins.length; j++) {
            const w = wins[j];
            if (!w) continue;
            const wsId = w.workspace ? w.workspace.id : (w.lastIpcObject && w.lastIpcObject.workspace ? w.lastIpcObject.workspace.id : -999);
            if (wsId === activeWsId) return false;
        }
        return true;
    }

    readonly property bool dockShown: {
        if (ShellState.dockMode === "always") return true;
        if (ShellState.dockMode === "autohide") return hoverRevealed;
        return workspaceEmpty || hoverRevealed;
    }

    readonly property var pinnedApps: ShellState.dockApps
    readonly property int iconBox: Math.max(34, Math.min(54, ShellState.dockIconSize))
    readonly property int iconGlyph: Math.round(iconBox * 0.66)
    readonly property int tileRad: Theme.cornerProfile === "sharp" ? Theme.rSm : Math.round(iconBox * 0.30)

    function launchEntry(entry) {
        if (!entry) return;
        if (entry.id && !entry.customCmd) {
            const de = DesktopEntries.byId(entry.id);
            if (de) { de.execute(); return; }
        }
        if (entry.cmd && entry.cmd.length > 0) {
            Quickshell.execDetached(entry.cmd);
        }
    }

    function isRunning(matchStr) {
        if (!matchStr) return false;
        const list = Hyprland.toplevels ? Hyprland.toplevels.values : [];
        const m = String(matchStr).toLowerCase();
        for (let i = 0; i < list.length; i++) {
            const t = list[i];
            const cls = (t && t.lastIpcObject && t.lastIpcObject.class ? t.lastIpcObject.class : "").toLowerCase();
            const title = (t && t.title ? t.title : "").toLowerCase();
            if (cls.includes(m) || (m === "nvim" && title.includes("nvim")) || (m === "btop" && title.includes("btop"))) {
                return true;
            }
        }
        return false;
    }

    implicitWidth: Math.max(460, dockPill.implicitWidth + 44)
    implicitHeight: dockShown ? (iconBox + 210) : 5
    color: "transparent"

    mask: Region {
        item: dockHitBase
        regions: [
            Region { item: dockPillMask },
            Region { item: dockTipMask }
        ]
    }

    Item {
        id: dockHitBase
        anchors.left: parent.left; anchors.right: parent.right; anchors.bottom: parent.bottom
        height: 6
    }

    Item {
        id: dockPillMask
        x: dockWin.dockShown ? dockPill.x : 0
        y: dockWin.dockShown ? dockPill.y : 0
        width: dockWin.dockShown ? dockPill.width : 0
        height: dockWin.dockShown ? dockPill.height : 0
    }

    Item {
        id: dockTipMask
        x: dockTip.shown ? dockTip.x : 0
        y: dockTip.shown ? dockTip.y : 0
        width: dockTip.shown ? dockTip.width : 0
        height: dockTip.shown ? dockTip.height : 0
    }

    Timer {
        id: hideTimer
        interval: 340
        repeat: false
        onTriggered: {
            if (!sensorHover.hovered && !dockHover.hovered && !dockWin.tipCardHovered) {
                dockWin.hoverRevealed = false;
                dockWin.hoveredTooltip = "";
                dockWin.hoveredMatch = "";
            }
        }
    }

    Timer {
        id: tipHideTimer
        interval: 220
        repeat: false
        onTriggered: {
            if (!dockWin.tipCardHovered && !dockHover.hovered) {
                dockWin.hoveredTooltip = "";
                dockWin.hoveredMatch = "";
            }
        }
    }

    // Bottom-edge hover sensor
    Item {
        anchors.left: parent.left; anchors.right: parent.right; anchors.bottom: parent.bottom
        height: 6
        HoverHandler {
            id: sensorHover
            onHoveredChanged: {
                if (hovered) { hideTimer.stop(); dockWin.hoverRevealed = true; }
                else { hideTimer.restart(); }
            }
        }
    }

    // Gliding floating tooltip + interactive Running Windows Peek card
    Rectangle {
        id: dockTip
        readonly property bool hasWins: dockWin.hoveredAppWindows.length > 0
        readonly property bool shown: dockWin.dockShown && dockWin.hoveredTooltip.length > 0
        visible: opacity > 0.01
        opacity: shown ? 1.0 : 0.0
        scale: shown ? 1.0 : 0.92
        x: Math.max(12, Math.min(parent.width - width - 12, Math.round(dockWin.tooltipTargetX - width * 0.5)))
        anchors.bottom: dockPill.top
        anchors.bottomMargin: shown ? 10 : 4
        implicitWidth: hasWins ? 248 : (tipLbl.implicitWidth + 18)
        implicitHeight: hasWins ? (dockWinCol.implicitHeight + 16) : 24
        radius: hasWins ? Theme.rMd : Theme.rSm
        color: Theme.panelBg
        border.width: Theme.isSolid ? 1 : 0
        border.color: Theme.hairline
        clip: true

        Behavior on x { NumberAnimation { duration: ShellState.animMs(155); easing.type: Easing.OutExpo } }
        Behavior on opacity { NumberAnimation { duration: ShellState.animMs(115) } }
        Behavior on scale { NumberAnimation { duration: ShellState.animMs(135); easing.type: Easing.OutCubic } }
        Behavior on anchors.bottomMargin { NumberAnimation { duration: ShellState.animMs(140); easing.type: Easing.OutExpo } }

        HoverHandler {
            onHoveredChanged: {
                dockWin.tipCardHovered = hovered;
                if (hovered) { hideTimer.stop(); tipHideTimer.stop(); }
                else { tipHideTimer.restart(); hideTimer.restart(); }
            }
        }

        Text {
            id: tipLbl
            visible: !dockTip.hasWins
            anchors.centerIn: parent
            text: dockWin.hoveredTooltip
            font.family: Theme.fontUi
            font.pixelSize: 11
            font.weight: Font.Medium
            color: Theme.fgSurface
        }

        ColumnLayout {
            id: dockWinCol
            visible: dockTip.hasWins
            anchors.left: parent.left
            anchors.right: parent.right
            anchors.top: parent.top
            anchors.margins: 8
            spacing: 4

            Text {
                text: dockWin.hoveredTooltip.toUpperCase() + "  ·  " + dockWin.hoveredAppWindows.length
                font.family: Theme.fontMono; font.pixelSize: 9; font.bold: true; font.letterSpacing: 0.9
                color: Theme.primary; Layout.leftMargin: 4
            }

            Repeater {
                model: dockWin.hoveredAppWindows
                Rectangle {
                    id: dwItem
                    required property var modelData
                    Layout.fillWidth: true
                    implicitHeight: 28
                    radius: Theme.rSm
                    color: dwM.containsMouse ? Theme.primaryContainer : Theme.tonalMid

                    RowLayout {
                        anchors.fill: parent
                        anchors.leftMargin: 8; anchors.rightMargin: 6
                        spacing: 6
                        Rectangle {
                            implicitWidth: 20; implicitHeight: 16; radius: 4
                            color: dwM.containsMouse ? Theme.primary : Theme.tonalHigh
                            Text {
                                anchors.centerIn: parent
                                text: String(dwItem.modelData.ws)
                                font.family: Theme.fontMono; font.pixelSize: 9; font.bold: true
                                color: dwM.containsMouse ? Theme.contrastInk(Theme.primary) : Theme.fgSurfaceVariant
                            }
                        }
                        Text {
                            text: dwItem.modelData.title
                            font.family: Theme.fontUi; font.pixelSize: 11
                            font.weight: dwM.containsMouse ? Font.DemiBold : Font.Normal
                            color: dwM.containsMouse ? Theme.fgPrimaryContainer : Theme.fgSurface
                            elide: Text.ElideRight; Layout.fillWidth: true
                        }
                        Text {
                            text: "󰅖"
                            font.family: Theme.fontIcon; font.pixelSize: 11
                            color: dwClsM.containsMouse ? Theme.errorColor : Theme.fgSurfaceVariant
                            opacity: 0.72
                            MouseArea {
                                id: dwClsM
                                anchors.fill: parent; anchors.margins: -4
                                hoverEnabled: true; cursorShape: Qt.PointingHandCursor
                                onClicked: {
                                    if (dwItem.modelData.addr) Hyprland.dispatch("closewindow address:" + dwItem.modelData.addr);
                                }
                            }
                        }
                    }

                    MouseArea {
                        id: dwM
                        anchors.fill: parent
                        anchors.rightMargin: 22
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: {
                            if (dwItem.modelData.addr) Hyprland.dispatch("focuswindow address:" + dwItem.modelData.addr);
                            else Hyprland.dispatch("workspace " + dwItem.modelData.ws);
                            dockWin.tipCardHovered = false;
                            dockWin.hoveredTooltip = "";
                            dockWin.hoveredMatch = "";
                            dockWin.hoverRevealed = false;
                        }
                    }
                }
            }
        }
    }

    // Main Kova M3 Expressive Dock Capsule
    Rectangle {
        id: dockPill
        anchors.horizontalCenter: parent.horizontalCenter
        anchors.bottom: parent.bottom
        anchors.bottomMargin: dockWin.dockShown ? 10 : -(dockWin.iconBox + 34)
        implicitWidth: dockRow.implicitWidth + 20
        implicitHeight: dockWin.iconBox + 18
        radius: Theme.cornerProfile === "sharp" ? Theme.rMd : Math.round((dockWin.iconBox + 18) * 0.40)
        color: Theme.panelBg
        border.width: Theme.isSolid ? 1 : 0
        border.color: Theme.hairline
        opacity: dockWin.dockShown ? 1.0 : 0.0
        scale: dockWin.dockShown ? 1.0 : 0.94

        Behavior on anchors.bottomMargin { NumberAnimation { duration: ShellState.animMs(dockWin.dockShown ? 210 : 150); easing.type: Easing.OutExpo } }
        Behavior on opacity { NumberAnimation { duration: ShellState.animMs(135) } }
        Behavior on scale { NumberAnimation { duration: ShellState.animMs(185); easing.type: Easing.OutExpo } }

        HoverHandler {
            id: dockHover
            onHoveredChanged: {
                if (hovered) { hideTimer.stop(); dockWin.hoverRowX = point.position.x - dockRow.x; }
                else { dockWin.hoverRowX = -9999; hideTimer.restart(); }
            }
            onPointChanged: { if (hovered) dockWin.hoverRowX = point.position.x - dockRow.x; }
        }

        RowLayout {
            id: dockRow
            anchors.centerIn: parent
            spacing: 7

            Repeater {
                model: dockWin.pinnedApps

                delegate: Item {
                    id: appTile
                    required property var modelData
                    readonly property bool runningNow: dockWin.isRunning(modelData.match)
                    readonly property string iconUrl: modelData.icon ? Quickshell.iconPath(modelData.icon, true) : ""
                    readonly property real wave: dockWin.waveFor(appTile)

                    implicitWidth: dockWin.iconBox + 4
                    implicitHeight: dockWin.iconBox + 8

                    Rectangle {
                        anchors.horizontalCenter: parent.horizontalCenter
                        anchors.top: parent.top
                        anchors.topMargin: Math.round(4 - appTile.wave * 8)
                        width: dockWin.iconBox
                        height: dockWin.iconBox
                        radius: dockWin.tileRad
                        clip: true
                        color: tileMouse.containsMouse ? Theme.primaryContainer : Theme.tonalMid

                        scale: tileMouse.pressed ? 0.90 : (1.0 + appTile.wave * 0.22)
                        Behavior on scale { NumberAnimation { duration: ShellState.animMs(135); easing.type: Easing.OutCubic } }
                        Behavior on anchors.topMargin { NumberAnimation { duration: ShellState.animMs(130); easing.type: Easing.OutCubic } }
                        Behavior on color { ColorAnimation { duration: ShellState.animMs(115) } }

                        transform: Translate { id: appBounceY; y: 0 }

                        SequentialAnimation {
                            id: launchBounceAnim
                            NumberAnimation { target: appBounceY; property: "y"; to: -10; duration: ShellState.animMs(95); easing.type: Easing.OutQuad }
                            NumberAnimation { target: appBounceY; property: "y"; to: 0; duration: ShellState.animMs(115); easing.type: Easing.InQuad }
                        }

                        StateLayer { rippleColor: Theme.primary }

                        Image {
                            id: dockImg
                            anchors.centerIn: parent
                            width: dockWin.iconGlyph; height: dockWin.iconGlyph
                            source: appTile.iconUrl
                            sourceSize.width: 44; sourceSize.height: 44
                            cache: false; fillMode: Image.PreserveAspectFit; asynchronous: true
                            visible: status === Image.Ready
                        }

                        Text {
                            anchors.centerIn: parent
                            text: appTile.modelData.fallback || "󰀻"
                            font.family: Theme.fontIcon
                            font.pixelSize: Math.round(dockWin.iconBox * 0.5)
                            color: tileMouse.containsMouse ? Theme.fgPrimaryContainer : Theme.primary
                            visible: dockImg.status !== Image.Ready
                        }
                    }

                    Rectangle {
                        anchors.horizontalCenter: parent.horizontalCenter
                        anchors.bottom: parent.bottom
                        width: appTile.runningNow ? (tileMouse.containsMouse ? 16 : 12) : 0
                        height: 3
                        radius: 2
                        color: Theme.primary
                        opacity: appTile.runningNow ? 1.0 : 0.0
                        Behavior on width { NumberAnimation { duration: ShellState.animMs(150); easing.type: Easing.OutExpo } }
                        Behavior on opacity { NumberAnimation { duration: ShellState.animMs(125) } }
                    }

                    MouseArea {
                        id: tileMouse
                        anchors.fill: parent
                        hoverEnabled: true
                        acceptedButtons: Qt.LeftButton | Qt.RightButton
                        cursorShape: Qt.PointingHandCursor
                        onEntered: {
                            tipHideTimer.stop();
                            dockWin.hoveredTooltip = appTile.modelData.name;
                            dockWin.hoveredMatch = appTile.modelData.match || "";
                            dockWin.tooltipTargetX = dockPill.x + dockRow.x + appTile.x + appTile.width * 0.5;
                        }
                        onExited: if (dockWin.hoveredTooltip === appTile.modelData.name) tipHideTimer.restart()
                        onClicked: mouse => {
                            if (mouse.button === Qt.RightButton) {
                                dockWin.hoverRevealed = false;
                                ShellState.toggleSettings(2);
                            } else {
                                launchBounceAnim.restart();
                                dockWin.launchEntry(appTile.modelData);
                                launchAutoHideTimer.restart();
                            }
                        }
                    }
                }
            }

            Rectangle {
                visible: ShellState.dockShowUtilities && dockWin.pinnedApps.length > 0
                implicitWidth: 1
                implicitHeight: Math.round(dockWin.iconBox * 0.60)
                color: Theme.hairline
            }

            // App Launcher
            Item {
                id: launchDockTile
                visible: ShellState.dockShowUtilities
                readonly property real wave: dockWin.waveFor(launchDockTile)
                implicitWidth: dockWin.iconBox + 2
                implicitHeight: dockWin.iconBox + 8

                Rectangle {
                    anchors.horizontalCenter: parent.horizontalCenter
                    anchors.top: parent.top
                    anchors.topMargin: Math.round(4 - launchDockTile.wave * 8)
                    width: dockWin.iconBox; height: dockWin.iconBox; radius: dockWin.tileRad; clip: true
                    color: launchDockMouse.containsMouse ? Theme.primary : Theme.tonalMid
                    scale: launchDockMouse.pressed ? 0.90 : (1.0 + launchDockTile.wave * 0.20)
                    Behavior on scale { NumberAnimation { duration: ShellState.animMs(135); easing.type: Easing.OutCubic } }
                    Behavior on anchors.topMargin { NumberAnimation { duration: ShellState.animMs(130); easing.type: Easing.OutCubic } }
                    Behavior on color { ColorAnimation { duration: ShellState.animMs(115) } }

                    StateLayer { rippleColor: Theme.primary }
                    Text { visible: ShellState.launcherIconStyle !== "kova"; anchors.centerIn: parent; text: ShellState.distroIcon; font.family: Theme.fontIcon; font.pixelSize: Math.round(dockWin.iconBox * 0.46); color: launchDockMouse.containsMouse ? Theme.fgPrimary : Theme.primary }
                    KovaIcon { visible: ShellState.launcherIconStyle === "kova"; anchors.centerIn: parent; size: Math.round(dockWin.iconBox * 0.48); color: launchDockMouse.containsMouse ? Theme.fgPrimary : Theme.primary }
                }

                MouseArea {
                    id: launchDockMouse; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor
                    onEntered: { dockWin.hoveredTooltip = "Command Palette"; dockWin.tooltipTargetX = dockPill.x + dockRow.x + launchDockTile.x + launchDockTile.width * 0.5; }
                    onExited: if (dockWin.hoveredTooltip === "Command Palette") dockWin.hoveredTooltip = ""
                    onClicked: { dockWin.hoverRevealed = false; ShellState.toggleLauncher(); }
                }
            }

            // 3D Wallpapers
            Item {
                id: wallDockTile
                visible: ShellState.dockShowUtilities
                readonly property real wave: dockWin.waveFor(wallDockTile)
                implicitWidth: dockWin.iconBox + 2
                implicitHeight: dockWin.iconBox + 8

                Rectangle {
                    anchors.horizontalCenter: parent.horizontalCenter
                    anchors.top: parent.top
                    anchors.topMargin: Math.round(4 - wallDockTile.wave * 8)
                    width: dockWin.iconBox; height: dockWin.iconBox; radius: dockWin.tileRad; clip: true
                    color: wallDockMouse.containsMouse ? Theme.tertiary : Theme.tonalMid
                    scale: wallDockMouse.pressed ? 0.90 : (1.0 + wallDockTile.wave * 0.20)
                    Behavior on scale { NumberAnimation { duration: ShellState.animMs(135); easing.type: Easing.OutCubic } }
                    Behavior on anchors.topMargin { NumberAnimation { duration: ShellState.animMs(130); easing.type: Easing.OutCubic } }
                    Behavior on color { ColorAnimation { duration: ShellState.animMs(115) } }

                    StateLayer { rippleColor: Theme.tertiary }
                    Text { anchors.centerIn: parent; text: "󰸉"; font.family: Theme.fontIcon; font.pixelSize: Math.round(dockWin.iconBox * 0.46); color: wallDockMouse.containsMouse ? Theme.fgTertiary : Theme.tertiary }
                }

                MouseArea {
                    id: wallDockMouse; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor
                    onEntered: { dockWin.hoveredTooltip = I18n.t("wallpapers"); dockWin.tooltipTargetX = dockPill.x + dockRow.x + wallDockTile.x + wallDockTile.width * 0.5; }
                    onExited: if (dockWin.hoveredTooltip === I18n.t("wallpapers")) dockWin.hoveredTooltip = ""
                    onClicked: { dockWin.hoverRevealed = false; ShellState.toggleWallpaperPicker(); }
                }
            }

            // Kova Studio Settings
            Item {
                id: setDockTile
                visible: ShellState.dockShowUtilities
                readonly property real wave: dockWin.waveFor(setDockTile)
                implicitWidth: dockWin.iconBox + 2
                implicitHeight: dockWin.iconBox + 8

                Rectangle {
                    anchors.horizontalCenter: parent.horizontalCenter
                    anchors.top: parent.top
                    anchors.topMargin: Math.round(4 - setDockTile.wave * 8)
                    width: dockWin.iconBox; height: dockWin.iconBox; radius: dockWin.tileRad; clip: true
                    color: setDockMouse.containsMouse ? Theme.primaryContainer : Theme.tonalMid
                    scale: setDockMouse.pressed ? 0.90 : (1.0 + setDockTile.wave * 0.20)
                    Behavior on scale { NumberAnimation { duration: ShellState.animMs(135); easing.type: Easing.OutCubic } }
                    Behavior on anchors.topMargin { NumberAnimation { duration: ShellState.animMs(130); easing.type: Easing.OutCubic } }
                    Behavior on color { ColorAnimation { duration: ShellState.animMs(115) } }

                    StateLayer { rippleColor: Theme.secondary }
                    Text {
                        anchors.centerIn: parent; text: "󰒓"; font.family: Theme.fontIcon; font.pixelSize: Math.round(dockWin.iconBox * 0.46)
                        color: setDockMouse.containsMouse ? Theme.fgPrimaryContainer : Theme.secondary
                        rotation: setDockMouse.containsMouse ? 90 : 0
                        Behavior on rotation { NumberAnimation { duration: ShellState.animMs(220); easing.type: Easing.OutExpo } }
                    }
                }

                MouseArea {
                    id: setDockMouse; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor
                    onEntered: { dockWin.hoveredTooltip = I18n.t("settingsTitle"); dockWin.tooltipTargetX = dockPill.x + dockRow.x + setDockTile.x + setDockTile.width * 0.5; }
                    onExited: if (dockWin.hoveredTooltip === I18n.t("settingsTitle")) dockWin.hoveredTooltip = ""
                    onClicked: { dockWin.hoverRevealed = false; ShellState.toggleSettings(0); }
                }
            }
        }
    }
}
