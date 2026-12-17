import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Wayland
import Quickshell.Hyprland
import "../services"

PanelWindow {
    id: dockWin

    // Smart Intellihide Liquid Glass Dock:
    // - "auto" (default): visible automatically when the workspace is empty,
    //   hides when a window opens and reveals on bottom-edge hover.
    // - "autohide": always hidden until edge hover
    // - "always": always visible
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

    readonly property real winScreenX: Math.round(((screen ? screen.width : 1920) - dockWin.width) / 2)
    readonly property real winScreenY: (screen ? screen.height : 1080) - dockMarginBottom - dockWin.height

    // Cropped bottom-edge live backdrop (0% idle GPU on empty desktop; streams live window refraction when overlapped!)
    VitrumBackdrop {
        id: dockBackdrop
        screen: dockWin.screen
        active: dockWin.dockShown
        captureWindows: true
        liveStreaming: true
        regionX: 0
        regionY: Math.max(0, (dockWin.screen ? dockWin.screen.height : 1080) - dockWin.dockMarginBottom - dockWin.iconBox - 130)
        regionW: dockWin.screen ? dockWin.screen.width : 1920
        regionH: dockWin.iconBox + 130
    }

    property bool hoverRevealed: false
    property string hoveredTooltip: ""

    // Checks whether the active workspace on this monitor has any visible windows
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
            if (wsId === activeWsId) {
                return false;
            }
        }
        return true;
    }

    readonly property bool dockShown: {
        if (ShellState.dockMode === "always") return true;
        if (ShellState.dockMode === "autohide") return hoverRevealed;
        // "auto" mode (Intellihide): show on empty desktop OR on bottom-edge hover
        return workspaceEmpty || hoverRevealed;
    }

    readonly property var pinnedApps: ShellState.dockApps
    readonly property int iconBox: Math.max(34, Math.min(54, ShellState.dockIconSize))
    readonly property int iconGlyph: Math.round(iconBox * 0.66)

    function launchEntry(entry) {
        if (!entry) return;
        if (entry.id && !entry.customCmd) {
            const de = DesktopEntries.byId(entry.id);
            if (de) {
                de.execute();
                return;
            }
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

    implicitWidth: Math.max(460, dockPill.implicitWidth + 48)
    implicitHeight: dockShown ? (iconBox + 62) : 5
    color: "transparent"

    Timer {
        id: hideTimer
        interval: 380
        repeat: false
        onTriggered: {
            if (!sensorHover.hovered && !dockHover.hovered) {
                dockWin.hoverRevealed = false;
                dockWin.hoveredTooltip = "";
            }
        }
    }

    // Invisible bottom-edge hover sensor (6px)
    Item {
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.bottom: parent.bottom
        height: 6

        HoverHandler {
            id: sensorHover
            onHoveredChanged: {
                if (hovered) {
                    hideTimer.stop();
                    dockWin.hoverRevealed = true;
                } else {
                    hideTimer.restart();
                }
            }
        }
    }

    // Floating tooltip above hovered dock icon
    GlassPill {
        visible: dockWin.dockShown && dockWin.hoveredTooltip.length > 0
        backdrop: dockBackdrop
        screenX: dockWin.winScreenX + x
        screenY: dockWin.winScreenY + y
        dropShadow: true
        shadowPad: 8
        anchors.horizontalCenter: parent.horizontalCenter
        anchors.bottom: dockPill.top
        anchors.bottomMargin: 8
        implicitWidth: tipLbl.implicitWidth + 20
        implicitHeight: 24
        cornerRadius: 12

        Text {
            id: tipLbl
            anchors.centerIn: parent
            text: dockWin.hoveredTooltip
            font.family: Theme.fontUi
            font.pixelSize: 11
            font.weight: Font.Medium
            color: Theme.fgSurface
        }
    }

    // Main Liquid Glass Dock capsule
    GlassPill {
        id: dockPill
        backdrop: dockBackdrop
        screenX: dockWin.winScreenX + x
        screenY: dockWin.winScreenY + y
        dropShadow: true
        shadowPad: 12
        refractTintAlpha: Theme.isDark ? 0.20 : 0.28
        anchors.horizontalCenter: parent.horizontalCenter
        anchors.bottom: parent.bottom
        anchors.bottomMargin: dockWin.dockShown ? 12 : -(dockWin.iconBox + 34)
        implicitWidth: dockRow.implicitWidth + 24
        implicitHeight: dockWin.iconBox + 20
        cornerRadius: Math.round((dockWin.iconBox + 20) * 0.39)
        opacity: dockWin.dockShown ? 1.0 : 0.0
        scale: dockWin.dockShown ? 1.0 : 0.90

        Behavior on anchors.bottomMargin {
            NumberAnimation {
                duration: ShellState.animMs(dockWin.dockShown ? 290 : 190)
                easing.type: dockWin.dockShown ? Easing.OutBack : Easing.OutExpo
                easing.overshoot: 0.65
            }
        }
        Behavior on opacity { NumberAnimation { duration: ShellState.animMs(170) } }
        Behavior on scale {
            NumberAnimation {
                duration: ShellState.animMs(dockWin.dockShown ? 270 : 180)
                easing.type: dockWin.dockShown ? Easing.OutBack : Easing.OutExpo
            }
        }

        HoverHandler {
            id: dockHover
            onHoveredChanged: {
                if (hovered) hideTimer.stop();
                else hideTimer.restart();
            }
        }

        RowLayout {
            id: dockRow
            anchors.centerIn: parent
            spacing: 8

            Repeater {
                model: dockWin.pinnedApps

                delegate: Item {
                    id: appTile
                    required property var modelData
                    readonly property bool runningNow: dockWin.isRunning(modelData.match)
                    readonly property string iconUrl: modelData.icon ? Quickshell.iconPath(modelData.icon, true) : ""

                    implicitWidth: dockWin.iconBox + 4
                    implicitHeight: dockWin.iconBox + 8

                    Rectangle {
                        anchors.horizontalCenter: parent.horizontalCenter
                        anchors.top: parent.top
                        anchors.topMargin: tileMouse.containsMouse ? 0 : 4
                        width: dockWin.iconBox
                        height: dockWin.iconBox
                        radius: Math.round(dockWin.iconBox * 0.33)
                        color: tileMouse.containsMouse
                            ? Qt.rgba(Theme.primaryContainer.r, Theme.primaryContainer.g, Theme.primaryContainer.b, 0.55)
                            : Qt.rgba(Theme.surfaceContainerHigh.r, Theme.surfaceContainerHigh.g, Theme.surfaceContainerHigh.b, 0.25)
                        border.width: tileMouse.containsMouse ? 1 : 0
                        border.color: Qt.rgba(Theme.primary.r, Theme.primary.g, Theme.primary.b, 0.70)

                        scale: tileMouse.containsMouse ? 1.18 : 1.0
                        Behavior on scale { NumberAnimation { duration: ShellState.animMs(180); easing.type: Easing.OutBack; easing.overshoot: 1.1 } }
                        Behavior on anchors.topMargin { NumberAnimation { duration: ShellState.animMs(180); easing.type: Easing.OutExpo } }
                        Behavior on color { ColorAnimation { duration: ShellState.animMs(150) } }

                        Image {
                            id: dockImg
                            anchors.centerIn: parent
                            width: dockWin.iconGlyph
                            height: dockWin.iconGlyph
                            source: appTile.iconUrl
                            sourceSize.width: 44
                            sourceSize.height: 44
                            cache: false
                            fillMode: Image.PreserveAspectFit
                            asynchronous: true
                            visible: status === Image.Ready
                        }

                        Text {
                            anchors.centerIn: parent
                            text: appTile.modelData.fallback || "󰀻"
                            font.family: Theme.fontIcon
                            font.pixelSize: Math.round(dockWin.iconBox * 0.5)
                            color: Theme.primary
                            visible: dockImg.status !== Image.Ready
                        }
                    }

                    Rectangle {
                        anchors.horizontalCenter: parent.horizontalCenter
                        anchors.bottom: parent.bottom
                        width: appTile.runningNow ? 12 : 0
                        height: 3.5
                        radius: 2
                        color: Theme.primary
                        opacity: appTile.runningNow ? 1.0 : 0.0
                        Behavior on width { NumberAnimation { duration: 180; easing.type: Easing.OutCubic } }
                        Behavior on opacity { NumberAnimation { duration: 160 } }
                    }

                    MouseArea {
                        id: tileMouse
                        anchors.fill: parent
                        hoverEnabled: true
                        acceptedButtons: Qt.LeftButton | Qt.RightButton
                        cursorShape: Qt.PointingHandCursor
                        onEntered: dockWin.hoveredTooltip = appTile.modelData.name
                        onExited: if (dockWin.hoveredTooltip === appTile.modelData.name) dockWin.hoveredTooltip = ""
                        onClicked: mouse => {
                            if (mouse.button === Qt.RightButton) {
                                dockWin.hoverRevealed = false;
                                ShellState.toggleSettings(2);
                            } else {
                                dockWin.launchEntry(appTile.modelData);
                                dockWin.hoverRevealed = false;
                            }
                        }
                    }
                }
            }

            Rectangle {
                visible: ShellState.dockShowUtilities && dockWin.pinnedApps.length > 0
                implicitWidth: 1
                implicitHeight: Math.round(dockWin.iconBox * 0.66)
                color: Theme.glassBorder
                opacity: 0.6
            }

            // App Launcher
            Item {
                visible: ShellState.dockShowUtilities
                implicitWidth: dockWin.iconBox + 2
                implicitHeight: dockWin.iconBox + 8

                Rectangle {
                    anchors.horizontalCenter: parent.horizontalCenter
                    anchors.top: parent.top
                    anchors.topMargin: launchDockMouse.containsMouse ? 0 : 4
                    width: dockWin.iconBox
                    height: dockWin.iconBox
                    radius: Math.round(dockWin.iconBox * 0.33)
                    color: launchDockMouse.containsMouse
                        ? Qt.rgba(Theme.primaryContainer.r, Theme.primaryContainer.g, Theme.primaryContainer.b, 0.60)
                        : Qt.rgba(Theme.primary.r, Theme.primary.g, Theme.primary.b, 0.16)
                    scale: launchDockMouse.containsMouse ? 1.15 : 1.0
                    Behavior on scale { NumberAnimation { duration: 180; easing.type: Easing.OutBack } }
                    Behavior on anchors.topMargin { NumberAnimation { duration: 180; easing.type: Easing.OutCubic } }

                    Text { anchors.centerIn: parent; text: ShellState.distroIcon; font.family: Theme.fontIcon; font.pixelSize: Math.round(dockWin.iconBox * 0.48); color: Theme.primary }
                }

                MouseArea {
                    id: launchDockMouse
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onEntered: dockWin.hoveredTooltip = "App Launcher"
                    onExited: if (dockWin.hoveredTooltip === "App Launcher") dockWin.hoveredTooltip = ""
                    onClicked: { dockWin.hoverRevealed = false; ShellState.toggleLauncher(); }
                }
            }

            // 3D Wallpapers
            Item {
                visible: ShellState.dockShowUtilities
                implicitWidth: dockWin.iconBox + 2
                implicitHeight: dockWin.iconBox + 8

                Rectangle {
                    anchors.horizontalCenter: parent.horizontalCenter
                    anchors.top: parent.top
                    anchors.topMargin: wallDockMouse.containsMouse ? 0 : 4
                    width: dockWin.iconBox
                    height: dockWin.iconBox
                    radius: Math.round(dockWin.iconBox * 0.33)
                    color: wallDockMouse.containsMouse
                        ? Qt.rgba(Theme.primaryContainer.r, Theme.primaryContainer.g, Theme.primaryContainer.b, 0.60)
                        : Qt.rgba(Theme.tertiary.r, Theme.tertiary.g, Theme.tertiary.b, 0.16)
                    scale: wallDockMouse.containsMouse ? 1.15 : 1.0
                    Behavior on scale { NumberAnimation { duration: 180; easing.type: Easing.OutBack } }
                    Behavior on anchors.topMargin { NumberAnimation { duration: 180; easing.type: Easing.OutCubic } }

                    Text { anchors.centerIn: parent; text: "󰸉"; font.family: Theme.fontIcon; font.pixelSize: Math.round(dockWin.iconBox * 0.48); color: Theme.tertiary }
                }

                MouseArea {
                    id: wallDockMouse
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onEntered: dockWin.hoveredTooltip = I18n.t("wallpapers")
                    onExited: if (dockWin.hoveredTooltip === I18n.t("wallpapers")) dockWin.hoveredTooltip = ""
                    onClicked: { dockWin.hoverRevealed = false; ShellState.toggleWallpaperPicker(); }
                }
            }

            // Vitrum Settings
            Item {
                visible: ShellState.dockShowUtilities
                implicitWidth: dockWin.iconBox + 2
                implicitHeight: dockWin.iconBox + 8

                Rectangle {
                    anchors.horizontalCenter: parent.horizontalCenter
                    anchors.top: parent.top
                    anchors.topMargin: setDockMouse.containsMouse ? 0 : 4
                    width: dockWin.iconBox
                    height: dockWin.iconBox
                    radius: Math.round(dockWin.iconBox * 0.33)
                    color: setDockMouse.containsMouse
                        ? Qt.rgba(Theme.primaryContainer.r, Theme.primaryContainer.g, Theme.primaryContainer.b, 0.60)
                        : Qt.rgba(Theme.secondary.r, Theme.secondary.g, Theme.secondary.b, 0.16)
                    scale: setDockMouse.containsMouse ? 1.15 : 1.0
                    Behavior on scale { NumberAnimation { duration: 180; easing.type: Easing.OutBack } }
                    Behavior on anchors.topMargin { NumberAnimation { duration: 180; easing.type: Easing.OutCubic } }

                    Text { anchors.centerIn: parent; text: "󰒓"; font.family: Theme.fontIcon; font.pixelSize: Math.round(dockWin.iconBox * 0.48); color: Theme.secondary }
                }

                MouseArea {
                    id: setDockMouse
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onEntered: dockWin.hoveredTooltip = I18n.t("settingsTitle")
                    onExited: if (dockWin.hoveredTooltip === I18n.t("settingsTitle")) dockWin.hoveredTooltip = ""
                    onClicked: { dockWin.hoverRevealed = false; ShellState.toggleSettings(0); }
                }
            }
        }
    }
}
