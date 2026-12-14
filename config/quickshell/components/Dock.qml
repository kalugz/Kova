import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Wayland
import Quickshell.Hyprland
import "../services"

PanelWindow {
    id: dockWin

    // Smart Intellihide Liquid Glass Dock:
    // - "auto" (domyślny): widoczny automatycznie gdy obszar roboczy jest pusty (nic go nie zasłania!),
    //   chowa się gdy otworzysz okno i wysuwa po najechaniu na dolną krawędź.
    // - "autohide": zawsze chowany do krawędzi
    // - "always": zawsze widoczny
    WlrLayershell.namespace: "quickshell-glass-dock"
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.keyboardFocus: WlrKeyboardFocus.None
    exclusionMode: ExclusionMode.Ignore

    anchors {
        bottom: true
    }

    margins {
        bottom: 0
    }

    property bool hoverRevealed: false
    property string hoveredTooltip: ""

    // Sprawdza czy aktywny workspace NA TYM MONITORZE ma jakiekolwiek widoczne okna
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
        // Tryb "auto" (Intellihide): pokazuj gdy pusty pulpit LUB gdy kursor najeżdża!
        return workspaceEmpty || hoverRevealed;
    }

    readonly property var pinnedApps: [
        { name: "Kitty",    match: "kitty",        icon: "kitty",                       fallback: "󰆍", cmd: ["kitty"] },
        { name: "Firefox",  match: "firefox",      icon: "firefox",                     fallback: "󰈹", cmd: ["firefox"] },
        { name: "Neovim",   match: "nvim",         icon: "nvim",                        fallback: "󰕷", cmd: ["kitty", "-e", "nvim"] },
        { name: "btop",     match: "btop",         icon: "utilities-system-monitor",    fallback: "󰻠", cmd: ["kitty", "-e", "btop"] },
        { name: "Displays", match: "nwg-displays", icon: "preferences-desktop-display", fallback: "󰍹", cmd: ["nwg-displays"] }
    ]

    function isRunning(matchStr) {
        const list = Hyprland.toplevels ? Hyprland.toplevels.values : [];
        const m = matchStr.toLowerCase();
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

    implicitWidth: Math.max(520, dockPill.implicitWidth + 48)
    implicitHeight: dockShown ? 104 : 5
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

    // Niewidzialny czujnik u dołu ekranu (6px)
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

    // Pływający tooltip nad najechaną ikoną
    GlassPill {
        visible: dockWin.dockShown && dockWin.hoveredTooltip.length > 0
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

    // Główna kapsuła Docka Liquid Glass
    GlassPill {
        id: dockPill
        anchors.horizontalCenter: parent.horizontalCenter
        anchors.bottom: parent.bottom
        anchors.bottomMargin: dockWin.dockShown ? 12 : -72
        implicitWidth: dockRow.implicitWidth + 24
        implicitHeight: 62
        cornerRadius: 24
        opacity: dockWin.dockShown ? 1.0 : 0.0
        scale: dockWin.dockShown ? 1.0 : 0.90

        Behavior on anchors.bottomMargin {
            NumberAnimation {
                duration: dockWin.dockShown ? 300 : 210
                easing.type: dockWin.dockShown ? Easing.OutBack : Easing.InCubic
                easing.overshoot: 0.75
            }
        }
        Behavior on opacity { NumberAnimation { duration: 180 } }
        Behavior on scale {
            NumberAnimation {
                duration: dockWin.dockShown ? 280 : 190
                easing.type: dockWin.dockShown ? Easing.OutBack : Easing.InCubic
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
                    readonly property string iconUrl: Quickshell.iconPath(modelData.icon, true)

                    implicitWidth: 46
                    implicitHeight: 50

                    Rectangle {
                        anchors.horizontalCenter: parent.horizontalCenter
                        anchors.top: parent.top
                        anchors.topMargin: tileMouse.containsMouse ? 0 : 4
                        width: 42
                        height: 42
                        radius: 14
                        color: tileMouse.containsMouse
                            ? Qt.rgba(Theme.primaryContainer.r, Theme.primaryContainer.g, Theme.primaryContainer.b, 0.55)
                            : Qt.rgba(Theme.surfaceContainerHigh.r, Theme.surfaceContainerHigh.g, Theme.surfaceContainerHigh.b, 0.25)
                        border.width: tileMouse.containsMouse ? 1 : 0
                        border.color: Qt.rgba(Theme.primary.r, Theme.primary.g, Theme.primary.b, 0.70)

                        scale: tileMouse.containsMouse ? 1.16 : 1.0
                        Behavior on scale { NumberAnimation { duration: 180; easing.type: Easing.OutBack } }
                        Behavior on anchors.topMargin { NumberAnimation { duration: 180; easing.type: Easing.OutCubic } }
                        Behavior on color { ColorAnimation { duration: 150 } }

                        Image {
                            id: dockImg
                            anchors.centerIn: parent
                            width: 28
                            height: 28
                            source: appTile.iconUrl
                            sourceSize.width: 56
                            sourceSize.height: 56
                            fillMode: Image.PreserveAspectFit
                            asynchronous: true
                            visible: status === Image.Ready
                        }

                        Text {
                            anchors.centerIn: parent
                            text: appTile.modelData.fallback
                            font.family: Theme.fontIcon
                            font.pixelSize: 21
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
                        cursorShape: Qt.PointingHandCursor
                        onEntered: dockWin.hoveredTooltip = appTile.modelData.name
                        onExited: if (dockWin.hoveredTooltip === appTile.modelData.name) dockWin.hoveredTooltip = ""
                        onClicked: {
                            Quickshell.execDetached(appTile.modelData.cmd);
                            dockWin.hoverRevealed = false;
                        }
                    }
                }
            }

            Rectangle {
                implicitWidth: 1
                implicitHeight: 28
                color: Theme.glassBorder
                opacity: 0.6
            }

            // App Launcher
            Item {
                implicitWidth: 44
                implicitHeight: 50

                Rectangle {
                    anchors.horizontalCenter: parent.horizontalCenter
                    anchors.top: parent.top
                    anchors.topMargin: launchDockMouse.containsMouse ? 0 : 4
                    width: 42
                    height: 42
                    radius: 14
                    color: launchDockMouse.containsMouse
                        ? Qt.rgba(Theme.primaryContainer.r, Theme.primaryContainer.g, Theme.primaryContainer.b, 0.60)
                        : Qt.rgba(Theme.primary.r, Theme.primary.g, Theme.primary.b, 0.16)
                    scale: launchDockMouse.containsMouse ? 1.15 : 1.0
                    Behavior on scale { NumberAnimation { duration: 180; easing.type: Easing.OutBack } }
                    Behavior on anchors.topMargin { NumberAnimation { duration: 180; easing.type: Easing.OutCubic } }

                    Text { anchors.centerIn: parent; text: "󰣇"; font.family: Theme.fontIcon; font.pixelSize: 20; color: Theme.primary }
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

            // Tapety 3D
            Item {
                implicitWidth: 44
                implicitHeight: 50

                Rectangle {
                    anchors.horizontalCenter: parent.horizontalCenter
                    anchors.top: parent.top
                    anchors.topMargin: wallDockMouse.containsMouse ? 0 : 4
                    width: 42
                    height: 42
                    radius: 14
                    color: wallDockMouse.containsMouse
                        ? Qt.rgba(Theme.primaryContainer.r, Theme.primaryContainer.g, Theme.primaryContainer.b, 0.60)
                        : Qt.rgba(Theme.tertiary.r, Theme.tertiary.g, Theme.tertiary.b, 0.16)
                    scale: wallDockMouse.containsMouse ? 1.15 : 1.0
                    Behavior on scale { NumberAnimation { duration: 180; easing.type: Easing.OutBack } }
                    Behavior on anchors.topMargin { NumberAnimation { duration: 180; easing.type: Easing.OutCubic } }

                    Text { anchors.centerIn: parent; text: "󰸉"; font.family: Theme.fontIcon; font.pixelSize: 20; color: Theme.tertiary }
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

            // Ustawienia Vitrum
            Item {
                implicitWidth: 44
                implicitHeight: 50

                Rectangle {
                    anchors.horizontalCenter: parent.horizontalCenter
                    anchors.top: parent.top
                    anchors.topMargin: setDockMouse.containsMouse ? 0 : 4
                    width: 42
                    height: 42
                    radius: 14
                    color: setDockMouse.containsMouse
                        ? Qt.rgba(Theme.primaryContainer.r, Theme.primaryContainer.g, Theme.primaryContainer.b, 0.60)
                        : Qt.rgba(Theme.secondary.r, Theme.secondary.g, Theme.secondary.b, 0.16)
                    scale: setDockMouse.containsMouse ? 1.15 : 1.0
                    Behavior on scale { NumberAnimation { duration: 180; easing.type: Easing.OutBack } }
                    Behavior on anchors.topMargin { NumberAnimation { duration: 180; easing.type: Easing.OutCubic } }

                    Text { anchors.centerIn: parent; text: "󰒓"; font.family: Theme.fontIcon; font.pixelSize: 20; color: Theme.secondary }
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
