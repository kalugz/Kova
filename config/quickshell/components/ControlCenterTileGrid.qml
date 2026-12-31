import QtQuick
import QtQuick.Layouts
import Quickshell
import "../services"

// Kova Editable Material 3 Expressive Control Center Tile Grid
// Shared between ControlCenter.qml & IslandControlCenter.qml.
// Features: 2/3/4 columns, 1x1 <-> 2x1 live tile resizing, reorder arrows, remove, and lazy "+ Add a tile" palette (0 MB when not editing).
ColumnLayout {
    id: gridRoot

    property bool editMode: false
    property bool compactStyle: false
    signal exitEditRequested()

    Layout.fillWidth: true
    spacing: Theme.gapSm

    readonly property int effCols: Math.max(2, Math.min(compactStyle ? 3 : 4, ShellState.ccGridCols || 4))

    readonly property var availableToAdd: {
        const curIds = {};
        const activeList = ShellState.ccTiles || [];
        for (let i = 0; i < activeList.length; i++) curIds[activeList[i].id] = true;
        const out = [];
        const all = ShellState.ccTileCatalogIds || [];
        for (let j = 0; j < all.length; j++) {
            if (!curIds[all[j]]) out.push(all[j]);
        }
        return out;
    }

    function tileMeta(id) {
        switch (id) {
            case "wifi":
                return {
                    icon: NetworkService.wifiIcon,
                    label: I18n.t("ccTileWifi"),
                    sub: NetworkService.wifiEnabled
                        ? (NetworkService.wifiSsid.length > 0 ? NetworkService.wifiSsid : (NetworkService.ethernet ? "Ethernet" : I18n.t("netOn")))
                        : I18n.t("netOff"),
                    active: NetworkService.wifiEnabled || NetworkService.ethernet,
                    accent: Theme.primary
                };
            case "bluetooth":
                return {
                    icon: NetworkService.btIcon,
                    label: I18n.t("ccTileBt"),
                    sub: NetworkService.btPowered
                        ? (NetworkService.btConnectedName.length > 0
                            ? (NetworkService.btConnectedName + (NetworkService.btConnectedBattery >= 0 ? (" · " + NetworkService.btConnectedBattery + "%") : ""))
                            : I18n.t("netOn"))
                        : I18n.t("netOff"),
                    active: NetworkService.btPowered,
                    accent: Theme.primary
                };
            case "frosted":
                return {
                    icon: Theme.isSolid ? "󰆢" : "󰂵",
                    label: Theme.isSolid ? I18n.t("ccTileSolid") : I18n.t("ccTileFrosted"),
                    sub: Theme.isSolid ? "Matte" : "Kawase Blur",
                    active: !Theme.isSolid,
                    accent: Theme.primary
                };
            case "night":
                return {
                    icon: "󰈈",
                    label: I18n.t("ccTileNight"),
                    sub: ShellState.nightLight ? (ShellState.nightLightTemp + "K") : I18n.t("netOff"),
                    active: ShellState.nightLight,
                    accent: Theme.tertiary
                };
            case "dnd":
                return {
                    icon: NotificationService.dnd ? "󰂛" : "󰂚",
                    label: I18n.t("ccTileDnd"),
                    sub: NotificationService.dnd ? I18n.t("dndEnabled") : I18n.t("dndOff"),
                    active: NotificationService.dnd,
                    accent: Theme.primary
                };
            case "theme":
                return {
                    icon: Theme.isDark ? "󰖔" : "󰖙",
                    label: Theme.isDark ? "Dark" : "Light",
                    sub: I18n.t("ccTileTheme"),
                    active: !Theme.isDark,
                    accent: Theme.secondary
                };
            case "gamemode":
                return {
                    icon: "󰊴",
                    label: I18n.t("ccTileGame"),
                    sub: ShellState.gameMode ? (ShellState.gameModeTriggerApp || "Active") : I18n.t("netOff"),
                    active: ShellState.gameMode,
                    accent: Theme.tertiary
                };
            case "awake":
                return {
                    icon: ShellState.awakeMode ? "󰅶" : "󰾪",
                    label: I18n.t("ccTileAwake"),
                    sub: ShellState.awakeMode ? "Caffeine ON" : "Auto sleep",
                    active: ShellState.awakeMode,
                    accent: Theme.tertiary
                };
            case "eq":
                return {
                    icon: "󰺢",
                    label: I18n.t("ccTileEq"),
                    sub: ShellState.eqEnabled ? ShellState.eqPreset : I18n.t("netOff"),
                    active: ShellState.eqEnabled,
                    accent: Theme.primary
                };
            case "mic":
                return {
                    icon: AudioService.micIcon,
                    label: I18n.t("ccTileMic"),
                    sub: AudioService.micMuted ? "Muted" : (Math.round(AudioService.micVolume * 100) + "%"),
                    active: AudioService.micMuted,
                    accent: AudioService.micMuted ? Theme.errorColor : Theme.primary
                };
            case "livewall":
                return {
                    icon: "󰐊",
                    label: I18n.t("ccTileLiveWall"),
                    sub: ShellState.liveWallEnabled ? (ShellState.liveWallTitle || "Playing") : I18n.t("netOff"),
                    active: ShellState.liveWallEnabled,
                    accent: Theme.secondary
                };
            case "disks":
                return { icon: "󰋊", label: I18n.t("ccTileDisks"), sub: "Storage Studio", active: ShellState.disksVisible, accent: Theme.primary };
            case "picker":
                return { icon: "󰍉", label: I18n.t("ccTilePicker"), sub: "Optical Loupe", active: ShellState.opticalLoupeOpen, accent: Theme.tertiary };
            case "capture":
                return { icon: "󰄀", label: I18n.t("ccTileCapture"), sub: "Screenshot / OCR", active: ShellState.captureHubOpen, accent: Theme.secondary };
            case "record":
                return {
                    icon: "󰑊",
                    label: RecorderService.isRecording ? RecorderService.formattedTime : I18n.t("ccTileRecord"),
                    sub: RecorderService.isRecording ? "Recording…" : "Screen / Region",
                    active: RecorderService.isRecording,
                    accent: Theme.errorColor
                };
            case "wallpapers":
                return { icon: "󰸉", label: I18n.t("ccTileWallpapers"), sub: "Wallhaven & Local", active: ShellState.wallpaperPickerOpen, accent: Theme.primary };
            case "notes":
                return { icon: "󰠮", label: I18n.t("ccTileNotes"), sub: "Markdown Notes", active: ShellState.notesOpen, accent: Theme.secondary };
            case "terminal":
                return { icon: "󰆍", label: I18n.t("ccTileTerminal"), sub: "Kitty", active: false, accent: Theme.primary };
            case "files":
                return { icon: "󰉋", label: I18n.t("ccTileFiles"), sub: "Home folder", active: false, accent: Theme.secondary };
            case "overview":
                return { icon: "󰕮", label: I18n.t("ccTileOverview"), sub: "Workspaces", active: ShellState.overviewOpen, accent: Theme.primary };
            case "zen":
                return { icon: "󰈉", label: I18n.t("ccTileZen"), sub: ShellState.zenMode ? "Active" : "Hide chrome", active: ShellState.zenMode, accent: Theme.tertiary };
            case "lock":
                return { icon: "󰌾", label: I18n.t("ccTileLock"), sub: "Session Lock", active: false, accent: Theme.errorColor };
            default:
                return { icon: "󰀻", label: String(id), sub: "", active: false, accent: Theme.primary };
        }
    }

    function activateTile(id, isRight) {
        if (id === "wifi") {
            if (isRight) ShellState.toggleSettings(7);
            else NetworkService.toggleWifi();
        } else if (id === "bluetooth") {
            if (isRight) ShellState.toggleSettings(7);
            else NetworkService.toggleBluetooth();
        } else if (id === "frosted") {
            if (isRight) ShellState.toggleSettings(0);
            else ShellState.toggleSurfaceMode();
        } else if (id === "night") {
            if (isRight) ShellState.toggleSettings(6);
            else ShellState.toggleNightLight();
        } else if (id === "dnd") {
            if (isRight && ShellState.ccShowAlertsTab) { ShellState.controlCenterTab = 1; NotificationService.markAllRead(); }
            else NotificationService.toggleDnd();
        } else if (id === "theme") {
            if (isRight) ShellState.toggleSettings(1);
            else ShellState.toggleMode();
        } else if (id === "gamemode") {
            if (isRight) ShellState.toggleSettings(9);
            else ShellState.toggleGameMode();
        } else if (id === "awake") {
            ShellState.toggleAwake();
        } else if (id === "eq") {
            if (isRight) ShellState.toggleAudioPopup();
            else ShellState.toggleEq();
        } else if (id === "mic") {
            if (isRight) ShellState.toggleSettings(4);
            else AudioService.toggleMicMute();
        } else if (id === "livewall") {
            if (isRight || !ShellState.liveWallEnabled) ShellState.toggleWallpaperPicker();
            else ShellState.stopLiveWallpaper();
        } else if (id === "disks") {
            ShellState.toggleDisks();
        } else if (id === "picker") {
            ShellState.toggleOpticalLoupe();
        } else if (id === "capture") {
            ShellState.toggleCaptureHub();
        } else if (id === "record") {
            ShellState.closeAll();
            if (RecorderService.isRecording) RecorderService.stop();
            else if (isRight) RecorderService.startRegion();
            else RecorderService.startScreen();
        } else if (id === "wallpapers") {
            ShellState.toggleWallpaperPicker();
        } else if (id === "notes") {
            ShellState.toggleNotes();
        } else if (id === "terminal") {
            ShellState.closeAll();
            Quickshell.execDetached(["kitty"]);
        } else if (id === "files") {
            ShellState.closeAll();
            Quickshell.execDetached(["xdg-open", Quickshell.env("HOME") || "/"]);
        } else if (id === "overview") {
            ShellState.toggleOverview();
        } else if (id === "zen") {
            ShellState.toggleZenMode();
        } else if (id === "lock") {
            ShellState.lockScreen();
        }
    }

    // ---- LAZY-LOADED EDIT TOOLBAR (0 MB when editMode === false) ----
    Loader {
        active: gridRoot.editMode
        visible: active
        Layout.fillWidth: true
        sourceComponent: Rectangle {
            implicitHeight: 36
            radius: Theme.rMd
            color: Theme.tonalMid
            border.width: 1
            border.color: Qt.rgba(Theme.primary.r, Theme.primary.g, Theme.primary.b, 0.36)

            RowLayout {
                anchors.fill: parent
                anchors.leftMargin: 10
                anchors.rightMargin: 6
                spacing: 6

                Text {
                    text: I18n.t("ccEditColsLbl")
                    font.family: Theme.fontMono
                    font.pixelSize: 9
                    font.bold: true
                    color: Theme.fgSurfaceVariant
                }

                // Column count selector (2 | 3 | 4 — or 2 | 3 in compact side panel)
                RowLayout {
                    spacing: 3
                    Repeater {
                        model: gridRoot.compactStyle ? [2, 3] : [2, 3, 4]
                        Rectangle {
                            id: colPill
                            required property int modelData
                            readonly property bool isCur: gridRoot.effCols === modelData
                            implicitWidth: 24; implicitHeight: 22; radius: 11
                            color: isCur ? Theme.primary : (cmM.containsMouse ? Theme.tonalHigh : Theme.tonalLow)
                            Text {
                                anchors.centerIn: parent; text: String(colPill.modelData)
                                font.family: Theme.fontMono; font.pixelSize: 10; font.bold: true
                                color: colPill.isCur ? Theme.contrastInk(Theme.primary) : Theme.fgSurface
                            }
                            MouseArea {
                                id: cmM; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor
                                onClicked: ShellState.setSetting("ccGridCols", colPill.modelData)
                            }
                        }
                    }
                }

                Item { Layout.fillWidth: true }

                // Reset default grid
                Rectangle {
                    implicitWidth: rstL.implicitWidth + 14; implicitHeight: 24; radius: 12
                    color: rstGridM.containsMouse ? Theme.tonalHigh : Theme.tonalLow
                    Text { id: rstL; anchors.centerIn: parent; text: I18n.t("ccEditReset"); font.family: Theme.fontUi; font.pixelSize: 10; font.weight: Font.Medium; color: Theme.fgSurface }
                    MouseArea { id: rstGridM; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: ShellState.resetCcTiles() }
                }

                // Done button
                Rectangle {
                    implicitWidth: dnL.implicitWidth + 16; implicitHeight: 24; radius: 12
                    color: Theme.primary
                    Text { id: dnL; anchors.centerIn: parent; text: I18n.t("deskEditDone"); font.family: Theme.fontUi; font.pixelSize: 10; font.weight: Font.Bold; color: Theme.contrastInk(Theme.primary) }
                    MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: gridRoot.exitEditRequested() }
                }
            }
        }
    }

    // ---- LIVE DYNAMIC TILE GRID (Matugen tonal containers + 1x1 / 2x1 morphing spans) ----
    GridLayout {
        Layout.fillWidth: true
        columns: gridRoot.effCols
        rowSpacing: Theme.gapSm
        columnSpacing: Theme.gapSm

        Repeater {
            model: ShellState.ccTiles

            Rectangle {
                id: tileBox
                required property var modelData
                required property int index

                readonly property var meta: gridRoot.tileMeta(modelData.id)
                readonly property int effSpan: Math.min(gridRoot.effCols, Number(modelData.span) >= 2 ? 2 : 1)
                readonly property bool isWide: effSpan >= 2
                readonly property bool isActive: !!meta.active
                readonly property color accentCol: meta.accent || Theme.primary
                readonly property color activeInk: Theme.contrastInk(accentCol)

                Layout.fillWidth: true
                Layout.columnSpan: effSpan
                implicitHeight: gridRoot.compactStyle ? (isWide ? 56 : 58) : (isWide ? 58 : 62)
                radius: tileM.pressed && !gridRoot.editMode
                    ? Theme.rSm
                    : (isWide ? Theme.rLg : (isActive ? Theme.rMd : Theme.rLg))
                clip: true
                scale: (tileM.pressed && !gridRoot.editMode) ? 0.96 : 1.0

                color: isActive
                    ? accentCol
                    : (tileM.containsMouse ? Theme.tonalHigh : Theme.tonalMid)
                border.width: gridRoot.editMode ? 1.5 : 0
                border.color: gridRoot.editMode
                    ? (isActive ? Qt.rgba(activeInk.r, activeInk.g, activeInk.b, 0.55) : Qt.rgba(Theme.primary.r, Theme.primary.g, Theme.primary.b, 0.58))
                    : "transparent"

                Behavior on color  { ColorAnimation  { duration: ShellState.animMs(135); easing.type: Easing.OutCubic } }
                Behavior on radius { NumberAnimation { duration: ShellState.animMs(155); easing.type: Easing.OutExpo } }
                Behavior on scale  { NumberAnimation { duration: ShellState.animMs(100); easing.type: Easing.OutCubic } }

                StateLayer {
                    visible: !gridRoot.editMode
                    rippleColor: tileBox.isActive ? tileBox.activeInk : Theme.fgSurface
                    maxOpacity: 0.16
                }

                // Wide 2x1 Hero Bento Pill Layout
                RowLayout {
                    visible: tileBox.isWide
                    anchors.fill: parent
                    anchors.leftMargin: 12
                    anchors.rightMargin: 12
                    spacing: 10
                    opacity: gridRoot.editMode ? 0.72 : 1.0

                    Rectangle {
                        implicitWidth: 34; implicitHeight: 34; radius: 17
                        color: tileBox.isActive
                            ? Qt.rgba(tileBox.activeInk.r, tileBox.activeInk.g, tileBox.activeInk.b, 0.16)
                            : Theme.tonalHigh
                        Text {
                            anchors.centerIn: parent
                            text: tileBox.meta.icon
                            font.family: Theme.fontIcon
                            font.pixelSize: 16
                            color: tileBox.isActive ? tileBox.activeInk : tileBox.accentCol
                        }
                    }

                    ColumnLayout {
                        Layout.fillWidth: true
                        spacing: 1
                        Text {
                            Layout.fillWidth: true
                            text: tileBox.meta.label
                            font.family: Theme.fontUi
                            font.pixelSize: 12
                            font.weight: Font.Bold
                            color: tileBox.isActive ? tileBox.activeInk : Theme.fgSurface
                            elide: Text.ElideRight
                        }
                        Text {
                            Layout.fillWidth: true
                            visible: String(tileBox.meta.sub || "").length > 0
                            text: tileBox.meta.sub
                            font.family: Theme.fontUi
                            font.pixelSize: 10
                            color: tileBox.isActive ? tileBox.activeInk : Theme.fgSurfaceVariant
                            opacity: tileBox.isActive ? 0.84 : 0.78
                            elide: Text.ElideRight
                        }
                    }
                }

                // Compact 1x1 Expressive Squircle Tile Layout
                ColumnLayout {
                    visible: !tileBox.isWide
                    anchors.centerIn: parent
                    width: parent.width - 10
                    spacing: 4
                    opacity: gridRoot.editMode ? 0.72 : 1.0

                    Text {
                        Layout.alignment: Qt.AlignHCenter
                        text: tileBox.meta.icon
                        font.family: Theme.fontIcon
                        font.pixelSize: gridRoot.compactStyle ? 17 : 18
                        color: tileBox.isActive ? tileBox.activeInk : tileBox.accentCol
                    }

                    Text {
                        Layout.fillWidth: true
                        horizontalAlignment: Text.AlignHCenter
                        text: tileBox.meta.label
                        font.family: Theme.fontUi
                        font.pixelSize: 10
                        font.weight: tileBox.isActive ? Font.Bold : Font.Medium
                        color: tileBox.isActive ? tileBox.activeInk : Theme.fgSurface
                        elide: Text.ElideRight
                    }
                }

                // Normal-mode click & right-click handler
                MouseArea {
                    id: tileM
                    anchors.fill: parent
                    visible: !gridRoot.editMode
                    hoverEnabled: true
                    acceptedButtons: Qt.LeftButton | Qt.RightButton
                    cursorShape: Qt.PointingHandCursor
                    onClicked: mouse => gridRoot.activateTile(tileBox.modelData.id, mouse.button === Qt.RightButton)
                }

                // Lazy-loaded Edit-mode overlay controls (0 overhead when editMode === false)
                Loader {
                    active: gridRoot.editMode
                    visible: active
                    anchors.fill: parent
                    z: 10
                    sourceComponent: Item {
                        anchors.fill: parent

                        // Top-left Reorder arrows (‹ ›)
                        Row {
                            anchors.left: parent.left
                            anchors.top: parent.top
                            anchors.margins: 4
                            spacing: 3

                            Rectangle {
                                width: 20; height: 20; radius: 10
                                color: mvLM.containsMouse ? Theme.primary : Qt.rgba(Theme.surfaceContainer.r, Theme.surfaceContainer.g, Theme.surfaceContainer.b, 0.90)
                                opacity: tileBox.index > 0 ? 1.0 : 0.32
                                Text { anchors.centerIn: parent; text: "󰁍"; font.family: Theme.fontIcon; font.pixelSize: 10; color: mvLM.containsMouse ? Theme.contrastInk(Theme.primary) : Theme.fgSurface }
                                MouseArea {
                                    id: mvLM; anchors.fill: parent; hoverEnabled: true; enabled: tileBox.index > 0; cursorShape: Qt.PointingHandCursor
                                    onClicked: ShellState.moveCcTile(tileBox.index, -1)
                                }
                            }

                            Rectangle {
                                width: 20; height: 20; radius: 10
                                color: mvRM.containsMouse ? Theme.primary : Qt.rgba(Theme.surfaceContainer.r, Theme.surfaceContainer.g, Theme.surfaceContainer.b, 0.90)
                                opacity: tileBox.index < (ShellState.ccTiles.length - 1) ? 1.0 : 0.32
                                Text { anchors.centerIn: parent; text: "󰁔"; font.family: Theme.fontIcon; font.pixelSize: 10; color: mvRM.containsMouse ? Theme.contrastInk(Theme.primary) : Theme.fgSurface }
                                MouseArea {
                                    id: mvRM; anchors.fill: parent; hoverEnabled: true; enabled: tileBox.index < (ShellState.ccTiles.length - 1); cursorShape: Qt.PointingHandCursor
                                    onClicked: ShellState.moveCcTile(tileBox.index, 1)
                                }
                            }
                        }

                        // Top-right Remove badge (×)
                        Rectangle {
                            anchors.right: parent.right
                            anchors.top: parent.top
                            anchors.margins: 4
                            width: 20; height: 20; radius: 10
                            color: rmTileM.containsMouse ? Theme.errorColor : Qt.rgba(Theme.surfaceContainer.r, Theme.surfaceContainer.g, Theme.surfaceContainer.b, 0.90)
                            opacity: ShellState.ccTiles.length > 1 ? 1.0 : 0.30
                            Text { anchors.centerIn: parent; text: "󰅖"; font.family: Theme.fontIcon; font.pixelSize: 10; color: rmTileM.containsMouse ? Theme.contrastInk(Theme.errorColor) : Theme.fgSurface }
                            MouseArea {
                                id: rmTileM; anchors.fill: parent; hoverEnabled: true; enabled: ShellState.ccTiles.length > 1; cursorShape: Qt.PointingHandCursor
                                onClicked: ShellState.removeCcTile(tileBox.index)
                            }
                        }

                        // Bottom-right Span Resize pill (1×1 ↔ 2×1)
                        Rectangle {
                            anchors.right: parent.right
                            anchors.bottom: parent.bottom
                            anchors.margins: 4
                            implicitWidth: spnLbl.implicitWidth + 10
                            implicitHeight: 18
                            radius: 9
                            color: spnM.containsMouse ? Theme.primary : Qt.rgba(Theme.surfaceContainer.r, Theme.surfaceContainer.g, Theme.surfaceContainer.b, 0.92)
                            border.width: 1; border.color: Qt.rgba(Theme.primary.r, Theme.primary.g, Theme.primary.b, 0.55)
                            Text {
                                id: spnLbl; anchors.centerIn: parent
                                text: tileBox.isWide ? "2×1" : "1×1"
                                font.family: Theme.fontMono; font.pixelSize: 8; font.bold: true
                                color: spnM.containsMouse ? Theme.contrastInk(Theme.primary) : Theme.primary
                            }
                            MouseArea {
                                id: spnM; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor
                                onClicked: ShellState.toggleCcTileSpan(tileBox.index)
                            }
                        }
                    }
                }
            }
        }
    }

    // ---- LAZY-LOADED "+ ADD A TILE" PALETTE (0 MB when editMode === false) ----
    Loader {
        active: gridRoot.editMode && gridRoot.availableToAdd.length > 0
        visible: active
        Layout.fillWidth: true
        sourceComponent: Rectangle {
            implicitHeight: addCol.implicitHeight + 18
            radius: Theme.rLg
            color: Theme.tonalLow
            border.width: 1
            border.color: Qt.rgba(Theme.primary.r, Theme.primary.g, Theme.primary.b, 0.28)

            ColumnLayout {
                id: addCol
                anchors.left: parent.left; anchors.right: parent.right; anchors.top: parent.top
                anchors.margins: 9
                spacing: 7

                RowLayout {
                    Layout.fillWidth: true; spacing: 6
                    Text { text: "󰐕"; font.family: Theme.fontIcon; font.pixelSize: 13; color: Theme.primary }
                    Text { text: I18n.t("ccEditAddTile"); font.family: Theme.fontUi; font.pixelSize: 11; font.weight: Font.Bold; color: Theme.fgSurface }
                }

                Flow {
                    Layout.fillWidth: true
                    spacing: 5

                    Repeater {
                        model: gridRoot.availableToAdd
                        Rectangle {
                            id: addChip
                            required property string modelData
                            readonly property var meta: gridRoot.tileMeta(modelData)
                            implicitWidth: addChipRow.implicitWidth + 16
                            implicitHeight: 28
                            radius: 14
                            color: addChipM.containsMouse ? Theme.primaryContainer : Theme.tonalMid

                            RowLayout {
                                id: addChipRow; anchors.centerIn: parent; spacing: 5
                                Text { text: addChip.meta.icon; font.family: Theme.fontIcon; font.pixelSize: 12; color: addChipM.containsMouse ? Theme.fgPrimaryContainer : addChip.meta.accent }
                                Text { text: addChip.meta.label; font.family: Theme.fontUi; font.pixelSize: 10; font.weight: Font.Medium; color: addChipM.containsMouse ? Theme.fgPrimaryContainer : Theme.fgSurface }
                            }

                            MouseArea {
                                id: addChipM; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor
                                onClicked: {
                                    const defSpan = (addChip.modelData === "wifi" || addChip.modelData === "bluetooth") ? 2 : 1;
                                    ShellState.addCcTile(addChip.modelData, defSpan);
                                }
                            }
                        }
                    }
                }
            }
        }
    }
}
