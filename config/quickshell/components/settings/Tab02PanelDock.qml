import QtQuick
import QtQuick.Layouts
import QtQuick.Effects
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import "../../services"
import ".."

ColumnLayout {
    required property var win
    width: parent ? parent.width : 0
    spacing: Theme.gapMd

    // ---- SUB-TAB 0: PANEL & MODULE SLOT EDITOR ----
    ColumnLayout {
        visible: win.barSubTab === 0
        Layout.fillWidth: true
        spacing: Theme.gapMd

        // Material 3 Hero Bar Showcase Card (live real wallpaper + window + active bar!)
        Rectangle {
            Layout.fillWidth: true
            implicitHeight: Math.max(182, barHeroRow.implicitHeight + 32)
            radius: 24
            color: Theme.tonalLow

            RowLayout {
                id: barHeroRow
                anchors.fill: parent
                anchors.margins: 16
                spacing: 18

                StudioDesktopThumb {
                    implicitWidth: 274
                    implicitHeight: 154
                    thumbRadius: 15
                }

                ColumnLayout {
                    Layout.fillWidth: true
                    Layout.alignment: Qt.AlignVCenter
                    spacing: 6

                    Text {
                        text: I18n.t("setHeroYourBar")
                        font.family: Theme.fontUi
                        font.pixelSize: 11
                        font.weight: Font.Medium
                        color: Theme.fgSurfaceVariant
                    }

                    Text {
                        text: win.activeBarLabel
                        font.family: Theme.fontUi
                        font.pixelSize: 22
                        font.weight: Font.Bold
                        color: Theme.fgSurface
                    }

                    Text {
                        text: win.activeBarDesc
                        font.family: Theme.fontUi
                        font.pixelSize: 12
                        color: Theme.fgSurfaceVariant
                        wrapMode: Text.WordWrap
                        Layout.fillWidth: true
                    }

                    Flow {
                        Layout.fillWidth: true
                        Layout.topMargin: 4
                        spacing: 6

                        Repeater {
                            model: [
                                { icon: "󰘔", label: I18n.t("setBarPos") + ": " + ShellState.barPosition.toUpperCase(), act: "edge" },
                                { icon: "󱂬", label: I18n.t("subTabDock"), act: "dock" },
                                { icon: "󰘮", label: I18n.t("subTabCc"), act: "cc" },
                                { icon: "󰅶", label: ShellState.launcherIconStyle === "kova" ? "Kova Cup" : ShellState.distroName, act: "emblem" }
                            ]

                            Rectangle {
                                id: bhChip
                                required property var modelData
                                implicitWidth: bhRow.implicitWidth + 16
                                implicitHeight: 28
                                radius: 14
                                color: bhM.containsMouse ? Theme.primaryContainer : Theme.tonalMid
                                Behavior on color { ColorAnimation { duration: 110 } }

                                RowLayout {
                                    id: bhRow
                                    anchors.centerIn: parent
                                    spacing: 5
                                    Text { text: bhChip.modelData.icon; font.family: Theme.fontIcon; font.pixelSize: 12; color: bhM.containsMouse ? Theme.fgPrimaryContainer : Theme.primary }
                                    Text { text: bhChip.modelData.label; font.family: Theme.fontUi; font.pixelSize: 10; font.weight: Font.Medium; color: bhM.containsMouse ? Theme.fgPrimaryContainer : Theme.fgSurface }
                                }

                                MouseArea {
                                    id: bhM
                                    anchors.fill: parent
                                    hoverEnabled: true
                                    cursorShape: Qt.PointingHandCursor
                                    onClicked: {
                                        const a = bhChip.modelData.act;
                                        if (a === "dock") win.barSubTab = 1;
                                        else if (a === "cc") win.barSubTab = 2;
                                        else if (a === "emblem") ShellState.setSetting("launcherIconStyle", ShellState.launcherIconStyle === "kova" ? "distro" : "kova");
                                        else if (a === "edge") {
                                            const ord = ["top", "bottom", "left", "right"];
                                            const nxt = ord[(ord.indexOf(ShellState.barPosition) + 1) % ord.length];
                                            ShellState.setSetting("barPosition", nxt);
                                            if (ShellState.barStyle === "island" && (nxt === "left" || nxt === "right")) {
                                                ShellState.setSetting("barStyle", "crown");
                                            }
                                        }
                                    }
                                }
                            }
                        }
                    }
                }
            }
        }

        SettingsCard {
            title: I18n.t("setBarStyle")
            subtitle: I18n.t("setBarVisualSub")
            icon: "󰘔"

            // 3-Column Visual Wallpaper Bar Style Cards (click one to put it on!)
            GridLayout {
                Layout.fillWidth: true
                columns: 3
                rowSpacing: Theme.gapSm + 2
                columnSpacing: Theme.gapSm + 2

                Repeater {
                    model: [
                        { id: "crown",    label: I18n.t("barStyleCrown") },
                        { id: "island",   label: I18n.t("barStyleIsland") },
                        { id: "floating", label: I18n.t("barStyleFloating") },
                        { id: "attached", label: I18n.t("barStyleAttached") },
                        { id: "pills",    label: I18n.t("barStylePills") }
                    ]

                    Rectangle {
                        id: barVisCard
                        required property var modelData
                        readonly property bool isCur: ShellState.barStyle === modelData.id
                        Layout.fillWidth: true
                        implicitHeight: 128
                        radius: 16
                        clip: true
                        color: isCur ? Theme.primaryContainer : (bvcM.containsMouse ? Theme.tonalHigh : Theme.tonalMid)
                        border.width: isCur ? 2 : 1
                        border.color: isCur ? Theme.primary : Qt.rgba(Theme.fgSurface.r, Theme.fgSurface.g, Theme.fgSurface.b, 0.10)
                        Behavior on color { ColorAnimation { duration: ShellState.animMs(115) } }

                        ColumnLayout {
                            anchors.fill: parent
                            anchors.margins: 6
                            spacing: 5

                            StudioDesktopThumb {
                                Layout.fillWidth: true
                                Layout.fillHeight: true
                                barStyleOverride: barVisCard.modelData.id
                                barPosOverride: barVisCard.modelData.id === "island" ? "top" : ShellState.barPosition
                                thumbRadius: 11
                            }

                            RowLayout {
                                Layout.fillWidth: true
                                Layout.leftMargin: 4
                                Layout.rightMargin: 4
                                spacing: 6

                                Text {
                                    text: barVisCard.modelData.label
                                    font.family: Theme.fontUi
                                    font.pixelSize: 11
                                    font.weight: barVisCard.isCur ? Font.Bold : Font.Medium
                                    color: barVisCard.isCur ? Theme.fgPrimaryContainer : Theme.fgSurface
                                    Layout.fillWidth: true
                                    elide: Text.ElideRight
                                }

                                Rectangle {
                                    visible: barVisCard.isCur
                                    implicitWidth: 18
                                    implicitHeight: 18
                                    radius: 9
                                    color: Theme.primary
                                    Text { anchors.centerIn: parent; text: "󰄬"; font.family: Theme.fontIcon; font.pixelSize: 11; color: Theme.contrastInk(Theme.primary) }
                                }
                            }
                        }

                        MouseArea {
                            id: bvcM
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onClicked: {
                                const id = barVisCard.modelData.id;
                                ShellState.setSetting("barStyle", id);
                                if (id === "island" && (ShellState.barPosition === "left" || ShellState.barPosition === "right")) {
                                    ShellState.setSetting("barPosition", "top");
                                }
                            }
                        }
                    }
                }
            }

            Text { text: I18n.t("setBarPos"); font.family: Theme.fontUi; font.pixelSize: 11; color: Theme.fgSurfaceVariant }
            SegmentedControl {
                model: [
                    { id: "top",    icon: "󰁝", label: I18n.t("barPosTop") },
                    { id: "bottom", icon: "󰁅", label: I18n.t("barPosBottom") },
                    { id: "left",   icon: "󰁍", label: I18n.t("barPosLeft") },
                    { id: "right",  icon: "󰁔", label: I18n.t("barPosRight") }
                ]
                currentValue: ShellState.barPosition
                onSelected: id => ShellState.setSetting("barPosition", id)
            }

            Text { text: I18n.t("setLauncherPos"); font.family: Theme.fontUi; font.pixelSize: 11; color: Theme.fgSurfaceVariant }
            SegmentedControl {
                model: [
                    { id: "center", icon: "󰆟", label: I18n.t("launcherCenter") },
                    { id: "bottom", icon: "󰞑", label: I18n.t("launcherBottom") },
                    { id: "left",   icon: "󰞓", label: I18n.t("launcherLeft") },
                    { id: "right",  icon: "󰞔", label: I18n.t("launcherRight") }
                ]
                currentValue: ShellState.launcherPosition
                onSelected: id => ShellState.setGlassProp("launcherPosition", id)
            }

            Text { text: I18n.t("setLauncherStyle"); font.family: Theme.fontUi; font.pixelSize: 11; color: Theme.fgSurfaceVariant }
            SegmentedControl {
                model: [
                    { id: "full",    icon: "󰕮", label: I18n.t("launcherStyleFull") },
                    { id: "compact", icon: "󰘖", label: I18n.t("launcherStyleCompact") },
                    { id: "minimal", icon: "󰍉", label: I18n.t("launcherStyleMinimal") }
                ]
                currentValue: ShellState.launcherStyle
                onSelected: id => ShellState.setSetting("launcherStyle", id)
            }

            SettingSlider {
                Layout.fillWidth: true
                label: I18n.t("setBarHeight")
                from: 34; to: 48; step: 2; suffix: " px"
                value: ShellState.barHeight
                onChangedValue: v => ShellState.setSetting("barHeight", Math.round(v))
            }

            // 7 Visual Workspace Indicator Style Preview Cards
            Text { text: I18n.t("wsStyleTitle"); font.family: Theme.fontUi; font.pixelSize: 11; font.weight: Font.Medium; color: Theme.fgSurfaceVariant }
            GridLayout {
                Layout.fillWidth: true
                columns: 4
                rowSpacing: 8
                columnSpacing: 8

                Repeater {
                    model: [
                        { id: "bars",    label: I18n.t("wsStyleBars") },
                        { id: "dots",    label: I18n.t("wsStyleDots") },
                        { id: "lines",   label: I18n.t("wsStyleLines") },
                        { id: "numbers", label: I18n.t("wsStyleNumbers") },
                        { id: "roman",   label: I18n.t("wsStyleRoman") },
                        { id: "letters", label: I18n.t("wsStyleLetters") },
                        { id: "pacman",  label: I18n.t("wsStylePacman") }
                    ]

                    Rectangle {
                        id: wsCard
                        required property var modelData
                        readonly property bool isCur: (ShellState.workspaceStyle || "bars") === modelData.id
                        readonly property string st: modelData.id

                        Layout.fillWidth: true
                        implicitHeight: 68
                        radius: 14
                        color: isCur ? Theme.primaryContainer : (wscM.containsMouse ? Theme.tonalHigh : Theme.tonalMid)
                        border.width: isCur ? 1.5 : 1
                        border.color: isCur ? Theme.primary : Qt.rgba(Theme.fgSurface.r, Theme.fgSurface.g, Theme.fgSurface.b, 0.08)
                        Behavior on color { ColorAnimation { duration: ShellState.animMs(115) } }

                        ColumnLayout {
                            anchors.fill: parent
                            anchors.margins: 7
                            spacing: 4

                            // Miniature Live Preview Strip
                            Rectangle {
                                Layout.fillWidth: true
                                Layout.fillHeight: true
                                radius: 9
                                color: Qt.rgba(Theme.surface.r, Theme.surface.g, Theme.surface.b, 0.55)

                                Row {
                                    anchors.centerIn: parent
                                    spacing: (wsCard.st === "bars" || wsCard.st === "lines") ? 4 : 5

                                    // Bars preview
                                    Rectangle { visible: wsCard.st === "bars"; width: 18; height: 7; radius: 3.5; color: Theme.primary; anchors.verticalCenter: parent.verticalCenter }
                                    Rectangle { visible: wsCard.st === "bars"; width: 9; height: 6; radius: 3; color: Theme.secondary; anchors.verticalCenter: parent.verticalCenter }
                                    Rectangle { visible: wsCard.st === "bars"; width: 6; height: 6; radius: 3; color: Theme.tonalHigh; anchors.verticalCenter: parent.verticalCenter }

                                    // Dots preview
                                    Rectangle { visible: wsCard.st === "dots"; width: 9; height: 9; radius: 4.5; color: Theme.primary; anchors.verticalCenter: parent.verticalCenter }
                                    Rectangle { visible: wsCard.st === "dots"; width: 6; height: 6; radius: 3; color: Theme.secondary; anchors.verticalCenter: parent.verticalCenter }
                                    Rectangle { visible: wsCard.st === "dots"; width: 4; height: 4; radius: 2; color: Theme.tonalHigh; anchors.verticalCenter: parent.verticalCenter }

                                    // Lines preview
                                    Rectangle { visible: wsCard.st === "lines"; width: 18; height: 3; radius: 1.5; color: Theme.primary; anchors.verticalCenter: parent.verticalCenter }
                                    Rectangle { visible: wsCard.st === "lines"; width: 10; height: 2.5; radius: 1.25; color: Theme.secondary; anchors.verticalCenter: parent.verticalCenter }
                                    Rectangle { visible: wsCard.st === "lines"; width: 6; height: 2; radius: 1; color: Theme.tonalHigh; anchors.verticalCenter: parent.verticalCenter }

                                    // Text styles preview (Numbers / Roman / Letters)
                                    Rectangle {
                                        visible: wsCard.st === "numbers" || wsCard.st === "roman" || wsCard.st === "letters"
                                        width: 17; height: 15; radius: 6; color: Theme.primary; anchors.verticalCenter: parent.verticalCenter
                                        Text {
                                            anchors.centerIn: parent
                                            text: wsCard.st === "roman" ? "I" : (wsCard.st === "letters" ? "A" : "1")
                                            font.family: Theme.fontMono; font.pixelSize: 9; font.bold: true; color: Theme.contrastInk(Theme.primary)
                                        }
                                    }
                                    Text {
                                        visible: wsCard.st === "numbers" || wsCard.st === "roman" || wsCard.st === "letters"
                                        anchors.verticalCenter: parent.verticalCenter
                                        text: wsCard.st === "roman" ? "II  III" : (wsCard.st === "letters" ? "B  C" : "2  3")
                                        font.family: Theme.fontMono; font.pixelSize: 9; font.bold: true; color: Theme.fgSurfaceVariant
                                    }

                                    // Pac-Man preview
                                    Text {
                                        visible: wsCard.st === "pacman"
                                        anchors.verticalCenter: parent.verticalCenter
                                        text: "󰮯"
                                        font.family: Theme.fontIcon; font.pixelSize: 13; color: Theme.primary
                                    }
                                    Rectangle { visible: wsCard.st === "pacman"; width: 5; height: 5; radius: 2.5; color: Theme.secondary; anchors.verticalCenter: parent.verticalCenter }
                                    Rectangle { visible: wsCard.st === "pacman"; width: 4; height: 4; radius: 2; color: Theme.tonalHigh; anchors.verticalCenter: parent.verticalCenter }
                                    Rectangle { visible: wsCard.st === "pacman"; width: 4; height: 4; radius: 2; color: Theme.tonalHigh; anchors.verticalCenter: parent.verticalCenter }
                                }
                            }

                            Text {
                                Layout.fillWidth: true
                                horizontalAlignment: Text.AlignHCenter
                                text: wsCard.modelData.label
                                font.family: Theme.fontUi
                                font.pixelSize: 10
                                font.weight: wsCard.isCur ? Font.Bold : Font.Medium
                                color: wsCard.isCur ? Theme.fgPrimaryContainer : Theme.fgSurface
                                elide: Text.ElideRight
                            }
                        }

                        MouseArea {
                            id: wscM
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onClicked: ShellState.setSetting("workspaceStyle", wsCard.modelData.id)
                        }
                    }
                }
            }

            // 4 Visual Battery Indicator Style Preview Cards (Live BatteryIndicator component!)
            Text { text: I18n.t("batStyleTitle"); font.family: Theme.fontUi; font.pixelSize: 11; font.weight: Font.Medium; color: Theme.fgSurfaceVariant }
            GridLayout {
                Layout.fillWidth: true
                columns: 4
                rowSpacing: 8
                columnSpacing: 8

                Repeater {
                    model: [
                        { id: "pill", label: I18n.t("batStylePill") },
                        { id: "ring", label: I18n.t("batStyleRing") },
                        { id: "bar",  label: I18n.t("batStyleBar") },
                        { id: "icon", label: I18n.t("batStyleIcon") }
                    ]

                    Rectangle {
                        id: batCard
                        required property var modelData
                        readonly property bool isCur: (ShellState.barBatteryStyle || "pill") === modelData.id

                        Layout.fillWidth: true
                        implicitHeight: 68
                        radius: 14
                        color: isCur ? Theme.primaryContainer : (btcM.containsMouse ? Theme.tonalHigh : Theme.tonalMid)
                        border.width: isCur ? 1.5 : 1
                        border.color: isCur ? Theme.primary : Qt.rgba(Theme.fgSurface.r, Theme.fgSurface.g, Theme.fgSurface.b, 0.08)
                        Behavior on color { ColorAnimation { duration: ShellState.animMs(115) } }

                        ColumnLayout {
                            anchors.fill: parent
                            anchors.margins: 7
                            spacing: 4

                            Rectangle {
                                Layout.fillWidth: true
                                Layout.fillHeight: true
                                radius: 9
                                color: Qt.rgba(Theme.surface.r, Theme.surface.g, Theme.surface.b, 0.55)

                                BatteryIndicator {
                                    anchors.centerIn: parent
                                    style: batCard.modelData.id
                                    percent: PowerService.hasBattery ? PowerService.batteryPercent : 78
                                    charging: PowerService.hasBattery ? PowerService.charging : false
                                    iconGlyph: PowerService.hasBattery ? PowerService.batteryIcon : "󰂀"
                                }
                            }

                            Text {
                                Layout.fillWidth: true
                                horizontalAlignment: Text.AlignHCenter
                                text: batCard.modelData.label
                                font.family: Theme.fontUi
                                font.pixelSize: 10
                                font.weight: batCard.isCur ? Font.Bold : Font.Medium
                                color: batCard.isCur ? Theme.fgPrimaryContainer : Theme.fgSurface
                                elide: Text.ElideRight
                            }
                        }

                        MouseArea {
                            id: btcM
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onClicked: ShellState.setSetting("barBatteryStyle", batCard.modelData.id)
                        }
                    }
                }
            }

            VitrumToggle {
                visible: ShellState.barStyle === "crown"
                compact: true
                icon: "󰆤"
                title: "Sculpted Screen Frame Corners"
                subtitle: "Concave architectural fillets framing the top screen edges"
                checked: ShellState.screenFrame
                onToggled: ShellState.setSetting("screenFrame", !ShellState.screenFrame)
            }

            RowLayout {
                Layout.fillWidth: true
                spacing: 10
                Text { text: I18n.t("setBarWsCount"); font.family: Theme.fontUi; font.pixelSize: 12; font.weight: Font.Medium; color: Theme.fgSurface; Layout.fillWidth: true }
                SegmentedControl {
                    Layout.fillWidth: false
                    implicitWidth: 215
                    compact: true
                    model: [
                        { id: 4, label: "4" },
                        { id: 5, label: "5" },
                        { id: 6, label: "6" },
                        { id: 8, label: "8" },
                        { id: 10, label: "10" }
                    ]
                    currentValue: ShellState.barWorkspaceCount
                    onSelected: id => ShellState.setSetting("barWorkspaceCount", id)
                }
            }
        }

        // Interactive Bar Module Slot & Order Editor (Left / Center / Right)
        SettingsCard {
            title: I18n.t("setCardBarSlots")
            icon: "󰇘"
            accentColor: Theme.tertiary

            headerExtra: Rectangle {
                implicitWidth: rstSlotLbl.implicitWidth + 16
                implicitHeight: 26
                radius: Theme.rSm
                color: Theme.tonalMid
                Text { id: rstSlotLbl; anchors.centerIn: parent; text: "󰑐 " + I18n.t("setReset"); font.family: Theme.fontUi; font.pixelSize: 11; color: Theme.fgSurface }
                MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: ShellState.resetBarModules() }
            }

            Repeater {
                model: [
                    { slot: "left",   title: "LEFT",   mods: ShellState.barLeftModules },
                    { slot: "center", title: "CENTER", mods: ShellState.barCenterModules },
                    { slot: "right",  title: "RIGHT",  mods: ShellState.barRightModules }
                ]

                ColumnLayout {
                    id: slotGrp
                    required property var modelData
                    Layout.fillWidth: true
                    spacing: 5

                    Text {
                        text: slotGrp.modelData.title + " (" + slotGrp.modelData.mods.length + ")"
                        font.family: Theme.fontMono
                        font.pixelSize: 10
                        font.bold: true
                        font.letterSpacing: 0.9
                        color: Theme.primary
                    }

                    Repeater {
                        model: slotGrp.modelData.mods

                        Rectangle {
                            id: modRow
                            required property string modelData
                            required property int index
                            readonly property var meta: win.barModuleMeta(modelData)

                            Layout.fillWidth: true
                            implicitHeight: 36
                            radius: Theme.rSm
                            color: Theme.tonalMid

                            RowLayout {
                                anchors.fill: parent
                                anchors.leftMargin: 10
                                anchors.rightMargin: 6
                                spacing: 8

                                Text { text: modRow.meta.icon; font.family: Theme.fontIcon; font.pixelSize: 14; color: Theme.primary }
                                Text { text: modRow.meta.label; font.family: Theme.fontUi; font.pixelSize: 12; font.weight: Font.Medium; color: Theme.fgSurface; Layout.fillWidth: true; elide: Text.ElideRight }

                                // Slot transfer chips (L / C / R)
                                Repeater {
                                    model: [
                                        { s: "left",   t: "L" },
                                        { s: "center", t: "C" },
                                        { s: "right",  t: "R" }
                                    ]
                                    Rectangle {
                                        id: trChip
                                        required property var modelData
                                        readonly property bool same: slotGrp.modelData.slot === modelData.s
                                        implicitWidth: 24
                                        implicitHeight: 24
                                        radius: Theme.rXs
                                        color: same ? Theme.primaryContainer : Theme.tonalHigh
                                        Text {
                                            anchors.centerIn: parent
                                            text: trChip.modelData.t
                                            font.family: Theme.fontMono
                                            font.pixelSize: 10
                                            font.bold: trChip.same
                                            color: trChip.same ? Theme.fgPrimaryContainer : Theme.fgSurfaceVariant
                                        }
                                        MouseArea {
                                            anchors.fill: parent
                                            enabled: !trChip.same
                                            cursorShape: Qt.PointingHandCursor
                                            onClicked: ShellState.transferBarModule(slotGrp.modelData.slot, modRow.index, trChip.modelData.s)
                                        }
                                    }
                                }

                                // Reorder Up / Down
                                Rectangle {
                                    implicitWidth: 24; implicitHeight: 24; radius: Theme.rXs
                                    color: Theme.tonalHigh
                                    opacity: modRow.index > 0 ? 1.0 : 0.32
                                    Text { anchors.centerIn: parent; text: "󰁝"; font.family: Theme.fontIcon; font.pixelSize: 12; color: Theme.fgSurface }
                                    MouseArea { anchors.fill: parent; enabled: modRow.index > 0; cursorShape: Qt.PointingHandCursor; onClicked: ShellState.moveBarModule(slotGrp.modelData.slot, modRow.index, -1) }
                                }
                                Rectangle {
                                    implicitWidth: 24; implicitHeight: 24; radius: Theme.rXs
                                    color: Theme.tonalHigh
                                    opacity: modRow.index < slotGrp.modelData.mods.length - 1 ? 1.0 : 0.32
                                    Text { anchors.centerIn: parent; text: "󰁅"; font.family: Theme.fontIcon; font.pixelSize: 12; color: Theme.fgSurface }
                                    MouseArea { anchors.fill: parent; enabled: modRow.index < slotGrp.modelData.mods.length - 1; cursorShape: Qt.PointingHandCursor; onClicked: ShellState.moveBarModule(slotGrp.modelData.slot, modRow.index, 1) }
                                }
                            }
                        }
                    }
                }
            }
        }

        SettingsCard {
            title: I18n.t("setCardBarMods")
            icon: "󰀻"
            accentColor: Theme.secondary

            GridLayout {
                Layout.fillWidth: true
                columns: 2
                rowSpacing: 4
                columnSpacing: 8

                Repeater {
                    model: [
                        { prop: "barShowLauncher",   icon: ShellState.distroIcon, label: I18n.t("modLauncher"),   val: ShellState.barShowLauncher },
                        { prop: "barShowWorkspaces", icon: "󰖯", label: I18n.t("modWorkspaces"), val: ShellState.barShowWorkspaces },
                        { prop: "showBarStats",      icon: "󰻠", label: I18n.t("modStats"),      val: ShellState.showBarStats },
                        { prop: "barShowCenter",     icon: "󰝚", label: I18n.t("modCenter"),     val: ShellState.barShowCenter },
                        { prop: "barShowTray",       icon: "󰀻", label: I18n.t("modTray"),       val: ShellState.barShowTray },
                        { prop: "barShowNetBt",      icon: "󰤨", label: I18n.t("modNetBt"),      val: ShellState.barShowNetBt },
                        { prop: "barShowVolume",     icon: "󰕾", label: I18n.t("modVolume"),     val: ShellState.barShowVolume },
                        { prop: "barShowNotif",      icon: "󰂚", label: I18n.t("modNotif"),      val: ShellState.barShowNotif },
                        { prop: "barShowUpdates",    icon: "󰏔", label: I18n.t("modUpdates"),    val: ShellState.barShowUpdates },
                        { prop: "barShowBattery",    icon: "󰁹", label: I18n.t("modBattery"),    val: ShellState.barShowBattery },
                        { prop: "barShowWallBtn",    icon: "󰸉", label: I18n.t("modWallBtn"),    val: ShellState.barShowWallBtn },
                        { prop: "barShowThemeBtn",   icon: "󰖔", label: I18n.t("modThemeBtn"),   val: ShellState.barShowThemeBtn }
                    ]

                    VitrumToggle {
                        required property var modelData
                        compact: true
                        icon: modelData.icon
                        title: modelData.label
                        checked: modelData.val
                        onToggled: ShellState.setSetting(modelData.prop, !modelData.val)
                    }
                }
            }

            VitrumToggle { compact: true; icon: "󰲸"; title: I18n.t("setShowBarLyrics"); subtitle: I18n.t("setShowBarLyricsSub"); checked: ShellState.showBarLyrics; onToggled: ShellState.setSetting("showBarLyrics", !ShellState.showBarLyrics) }
            VitrumToggle { compact: true; icon: "󰔎"; accentColor: Theme.primary; title: I18n.t("setLyricsGlow"); subtitle: I18n.t("setLyricsGlowSub"); checked: ShellState.lyricsGlow; onToggled: ShellState.setSetting("lyricsGlow", !ShellState.lyricsGlow) }
            ColumnLayout {
                Layout.fillWidth: true
                spacing: 6
                Text { text: I18n.t("setLyricsFps"); font.family: Theme.fontUi; font.pixelSize: 11; font.weight: Font.Medium; color: Theme.fgSurfaceVariant }
                SegmentedControl {
                    compact: true
                    Layout.fillWidth: true
                    model: [
                        { id: "auto", label: I18n.t("lyricsFpsAuto") },
                        { id: "15",   label: I18n.t("lyricsFps15") },
                        { id: "30",   label: I18n.t("lyricsFps30") },
                        { id: "60",   label: I18n.t("lyricsFps60") }
                    ]
                    currentValue: ShellState.lyricsRefreshRate
                    onSelected: val => ShellState.setSetting("lyricsRefreshRate", val)
                }
            }
            ColumnLayout {
                Layout.fillWidth: true
                spacing: 6
                Text { text: I18n.t("setLauncherEmblem"); font.family: Theme.fontUi; font.pixelSize: 11; font.weight: Font.Medium; color: Theme.fgSurfaceVariant }
                SegmentedControl {
                    compact: true
                    Layout.fillWidth: true
                    model: [
                        { id: "distro", icon: ShellState.distroIcon, label: I18n.t("emblemDistro") },
                        { id: "kova",   icon: "󰅶",                  label: I18n.t("emblemKova") }
                    ]
                    currentValue: ShellState.launcherIconStyle
                    onSelected: val => ShellState.setSetting("launcherIconStyle", val)
                }
            }
            VitrumToggle { compact: true; icon: "󰥔"; title: I18n.t("setShowSec"); checked: ShellState.showClockSeconds; onToggled: ShellState.setSetting("showClockSeconds", !ShellState.showClockSeconds) }
            VitrumToggle { compact: true; icon: "󰔠"; title: I18n.t("setClock12h"); checked: ShellState.use12hClock; onToggled: ShellState.setSetting("use12hClock", !ShellState.use12hClock) }
        }
    }

    // ---- SUB-TAB 1: DOCK & APPS ----
    ColumnLayout {
        visible: win.barSubTab === 1
        Layout.fillWidth: true
        spacing: Theme.gapMd

        SettingsCard {
            title: I18n.t("setCardDockBeh")
            icon: "󱂬"

            headerExtra: Rectangle {
                implicitWidth: studioDkRow.implicitWidth + 18; implicitHeight: 28; radius: Theme.rPill
                color: studioDkM.containsMouse ? Theme.tonalHigh : Theme.tonalMid
                RowLayout {
                    id: studioDkRow
                    anchors.centerIn: parent
                    spacing: 5
                    Text { text: "󰇘"; font.family: Theme.fontIcon; font.pixelSize: 12; color: Theme.primary }
                    Text { text: I18n.t("studioOpenBtn"); font.family: Theme.fontUi; font.pixelSize: 11; font.weight: Font.DemiBold; color: Theme.fgSurface }
                }
                MouseArea {
                    id: studioDkM; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor
                    onClicked: ShellState.enterDesktopEditMode("dock")
                }
            }

            SegmentedControl {
                model: [
                    { id: "auto",     label: I18n.t("setDockAuto") },
                    { id: "autohide", label: I18n.t("setDockHide") },
                    { id: "always",   label: I18n.t("setDockAlways") }
                ]
                currentValue: ShellState.dockMode
                onSelected: id => ShellState.setSetting("dockMode", id)
            }

            SegmentedControl {
                Layout.fillWidth: true
                model: [
                    { id: "auto",     label: I18n.t("setDockStyleAuto") },
                    { id: "sculpted", label: I18n.t("barStyleCrown") },
                    { id: "floating", label: I18n.t("barStyleFloating") }
                ]
                currentValue: ShellState.dockStyle
                onSelected: id => ShellState.setSetting("dockStyle", id)
            }

            SettingSlider {
                Layout.fillWidth: true
                label: I18n.t("setDockIconSize")
                from: 34; to: 54; step: 2; suffix: " px"
                value: ShellState.dockIconSize
                onChangedValue: v => ShellState.setSetting("dockIconSize", Math.round(v))
            }

            VitrumToggle { compact: true; icon: "󰀻"; title: I18n.t("setDockUtilities"); checked: ShellState.dockShowUtilities; onToggled: ShellState.setSetting("dockShowUtilities", !ShellState.dockShowUtilities) }
            VitrumToggle { compact: true; icon: "󱂬"; title: I18n.t("setDockShowRunning"); checked: ShellState.dockShowRunningUnpinned; onToggled: ShellState.setSetting("dockShowRunningUnpinned", !ShellState.dockShowRunningUnpinned) }
            VitrumToggle { compact: true; icon: "󰍉"; title: I18n.t("setDockLivePreviews"); checked: ShellState.dockLivePreviews; onToggled: ShellState.setSetting("dockLivePreviews", !ShellState.dockLivePreviews) }
            VitrumToggle { compact: true; icon: "󰍹"; title: I18n.t("setDockAllMonitors"); checked: ShellState.dockAllMonitors; onToggled: ShellState.setSetting("dockAllMonitors", !ShellState.dockAllMonitors) }
        }

        SettingsCard {
            title: I18n.t("setCardDockApps") + " (" + ShellState.dockApps.length + ")"
            icon: "󰐃"
            accentColor: Theme.tertiary

            headerExtra: Rectangle {
                implicitWidth: rstDockLbl.implicitWidth + 16
                implicitHeight: 26
                radius: Theme.rSm
                color: Theme.tonalMid
                Text { id: rstDockLbl; anchors.centerIn: parent; text: "󰑐 " + I18n.t("setDockReset"); font.family: Theme.fontUi; font.pixelSize: 11; color: Theme.fgSurface }
                MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: ShellState.resetDockApps() }
            }

            ColumnLayout {
                Layout.fillWidth: true
                spacing: 5

                Repeater {
                    model: ShellState.dockApps

                    delegate: Rectangle {
                        id: pinnedRow
                        required property var modelData
                        required property int index
                        readonly property string iconUrl: modelData.icon ? Quickshell.iconPath(modelData.icon, true) : ""

                        Layout.fillWidth: true
                        implicitHeight: 40
                        radius: Theme.rSm
                        color: Theme.tonalMid

                        RowLayout {
                            anchors.fill: parent
                            anchors.leftMargin: 10
                            anchors.rightMargin: 8
                            spacing: 9

                            Item {
                                implicitWidth: 22; implicitHeight: 22
                                Image {
                                    id: pinImg
                                    anchors.fill: parent
                                    source: pinnedRow.iconUrl
                                    sourceSize.width: 32; sourceSize.height: 32
                                    cache: false; asynchronous: true; fillMode: Image.PreserveAspectFit
                                    visible: status === Image.Ready
                                }
                                Text { anchors.centerIn: parent; text: pinnedRow.modelData.fallback || "󰀻"; font.family: Theme.fontIcon; font.pixelSize: 15; color: Theme.primary; visible: pinImg.status !== Image.Ready }
                            }

                            Text { text: pinnedRow.modelData.name; font.family: Theme.fontUi; font.pixelSize: 12; font.weight: Font.Medium; color: Theme.fgSurface; Layout.fillWidth: true; elide: Text.ElideRight }

                            Rectangle {
                                implicitWidth: 26; implicitHeight: 26; radius: Theme.rXs
                                color: Theme.tonalHigh
                                opacity: pinnedRow.index > 0 ? 1.0 : 0.32
                                Text { anchors.centerIn: parent; text: "󰁝"; font.family: Theme.fontIcon; font.pixelSize: 13; color: Theme.fgSurface }
                                MouseArea { anchors.fill: parent; enabled: pinnedRow.index > 0; cursorShape: Qt.PointingHandCursor; onClicked: ShellState.moveDockApp(pinnedRow.index, -1) }
                            }
                            Rectangle {
                                implicitWidth: 26; implicitHeight: 26; radius: Theme.rXs
                                color: Theme.tonalHigh
                                opacity: pinnedRow.index < ShellState.dockApps.length - 1 ? 1.0 : 0.32
                                Text { anchors.centerIn: parent; text: "󰁅"; font.family: Theme.fontIcon; font.pixelSize: 13; color: Theme.fgSurface }
                                MouseArea { anchors.fill: parent; enabled: pinnedRow.index < ShellState.dockApps.length - 1; cursorShape: Qt.PointingHandCursor; onClicked: ShellState.moveDockApp(pinnedRow.index, 1) }
                            }
                            Rectangle {
                                implicitWidth: 26; implicitHeight: 26; radius: Theme.rXs
                                color: Qt.rgba(Theme.errorColor.r, Theme.errorColor.g, Theme.errorColor.b, 0.18)
                                Text { anchors.centerIn: parent; text: "󰅖"; font.family: Theme.fontIcon; font.pixelSize: 13; color: Theme.errorColor }
                                MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: ShellState.unpinDockApp(pinnedRow.index) }
                            }
                        }
                    }
                }
            }

            // Search installed apps to pin
            Rectangle {
                Layout.fillWidth: true
                implicitHeight: 34
                radius: Theme.rSm
                color: Theme.tonalMid
                border.width: dockSearchInput.activeFocus ? 1 : 0
                border.color: Theme.primary

                RowLayout {
                    anchors.fill: parent
                    anchors.leftMargin: 10
                    anchors.rightMargin: 10
                    spacing: 8
                    Text { text: "󰍉"; font.family: Theme.fontIcon; font.pixelSize: 14; color: Theme.primary }
                    TextInput {
                        id: dockSearchInput
                        Layout.fillWidth: true
                        text: win.dockAppQuery
                        onTextChanged: win.dockAppQuery = text
                        color: Theme.fgSurface
                        font.family: Theme.fontUi
                        font.pixelSize: 12
                        clip: true
                        selectByMouse: true
                        Text {
                            anchors.verticalCenter: parent.verticalCenter
                            text: I18n.t("setDockSearchHint")
                            font: parent.font
                            color: Theme.fgSurfaceVariant
                            opacity: 0.65
                            visible: parent.text.length === 0
                        }
                    }
                    Text {
                        visible: win.dockAppQuery.length > 0
                        text: "󰅖"; font.family: Theme.fontIcon; font.pixelSize: 12; color: Theme.fgSurfaceVariant
                        MouseArea { anchors.fill: parent; anchors.margins: -4; cursorShape: Qt.PointingHandCursor; onClicked: win.dockAppQuery = "" }
                    }
                }
            }

            GridLayout {
                Layout.fillWidth: true
                columns: 2
                rowSpacing: 6
                columnSpacing: 6

                Repeater {
                    model: win.availableDockApps
                    delegate: Rectangle {
                        id: addAppCard
                        required property var modelData
                        readonly property bool alreadyPinned: ShellState.isAppPinned(modelData.id || modelData.name)
                        readonly property string appIconUrl: modelData.icon ? Quickshell.iconPath(modelData.icon, true) : ""

                        Layout.fillWidth: true
                        implicitHeight: 38
                        radius: Theme.rSm
                        color: alreadyPinned
                            ? Theme.primaryContainer
                            : (addAppMouse.containsMouse ? Theme.tonalHigh : Theme.tonalMid)

                        RowLayout {
                            anchors.fill: parent
                            anchors.leftMargin: 9
                            anchors.rightMargin: 9
                            spacing: 8
                            Item {
                                implicitWidth: 20; implicitHeight: 20
                                Image { id: candImg; anchors.fill: parent; source: addAppCard.appIconUrl; sourceSize.width: 28; sourceSize.height: 28; cache: false; asynchronous: true; fillMode: Image.PreserveAspectFit; visible: status === Image.Ready }
                                Text { anchors.centerIn: parent; text: "󰀻"; font.family: Theme.fontIcon; font.pixelSize: 14; color: Theme.primary; visible: candImg.status !== Image.Ready }
                            }
                            Text { text: addAppCard.modelData.name; font.family: Theme.fontUi; font.pixelSize: 11; font.weight: Font.Medium; color: addAppCard.alreadyPinned ? Theme.fgPrimaryContainer : Theme.fgSurface; Layout.fillWidth: true; elide: Text.ElideRight }
                            Text { text: addAppCard.alreadyPinned ? "󰄬" : "+"; font.family: Theme.fontIcon; font.pixelSize: 12; font.bold: true; color: addAppCard.alreadyPinned ? Theme.fgPrimaryContainer : Theme.primary }
                        }

                        MouseArea {
                            id: addAppMouse
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onClicked: if (!addAppCard.alreadyPinned) ShellState.pinDockApp(addAppCard.modelData)
                        }
                    }
                }
            }
        }
    }

    // ---- SUB-TAB 2: CONTROL CENTER & CUSTOM QUICK ACTIONS ----
    ColumnLayout {
        visible: win.barSubTab === 2
        Layout.fillWidth: true
        spacing: Theme.gapMd

        SettingsCard {
            title: I18n.t("setCcStyle")
            icon: "󰘮"
            accentColor: Theme.primary

            SegmentedControl {
                compact: true
                model: [
                    { id: "auto",     icon: "󰘖", label: I18n.t("ccStyleAuto") },
                    { id: "standard", icon: "󰘮", label: I18n.t("ccStyleStandard") },
                    { id: "side",     icon: "󰞔", label: I18n.t("ccStyleSide") }
                ]
                currentValue: ShellState.ccStyle
                onSelected: id => ShellState.setSetting("ccStyle", id)
            }
        }

        SettingsCard {
            title: I18n.t("setCardCcActions") + " (" + ShellState.ccCustomActions.length + "/6)"
            icon: "󱐋"
            accentColor: Theme.tertiary

            headerExtra: Rectangle {
                implicitWidth: rstCcActLbl.implicitWidth + 16
                implicitHeight: 26
                radius: Theme.rSm
                color: Theme.tonalMid
                Text { id: rstCcActLbl; anchors.centerIn: parent; text: "󰑐 " + I18n.t("setReset"); font.family: Theme.fontUi; font.pixelSize: 11; color: Theme.fgSurface }
                MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: ShellState.resetCcCustomActions() }
            }

            // Active ordered quick action pills with left/right reorder
            RowLayout {
                Layout.fillWidth: true
                spacing: 6
                Repeater {
                    model: ShellState.ccCustomActions
                    Rectangle {
                        id: actOrdPill
                        required property string modelData
                        required property int index
                        readonly property var meta: win.ccActionMeta(modelData)
                        Layout.fillWidth: true
                        implicitHeight: 34
                        radius: Theme.rSm
                        color: Theme.primaryContainer

                        RowLayout {
                            anchors.fill: parent
                            anchors.leftMargin: 6
                            anchors.rightMargin: 6
                            spacing: 4
                            Text {
                                visible: actOrdPill.index > 0
                                text: "󰁍"
                                font.family: Theme.fontIcon
                                font.pixelSize: 11
                                color: Theme.fgPrimaryContainer
                                MouseArea { anchors.fill: parent; anchors.margins: -3; cursorShape: Qt.PointingHandCursor; onClicked: ShellState.moveCcCustomAction(actOrdPill.index, -1) }
                            }
                            Text {
                                text: actOrdPill.meta.icon + " " + actOrdPill.meta.label
                                font.family: Theme.fontUi
                                font.pixelSize: 11
                                font.weight: Font.DemiBold
                                color: Theme.fgPrimaryContainer
                                elide: Text.ElideRight
                                Layout.fillWidth: true
                                horizontalAlignment: Text.AlignHCenter
                            }
                            Text {
                                visible: actOrdPill.index < ShellState.ccCustomActions.length - 1
                                text: "󰁔"
                                font.family: Theme.fontIcon
                                font.pixelSize: 11
                                color: Theme.fgPrimaryContainer
                                MouseArea { anchors.fill: parent; anchors.margins: -3; cursorShape: Qt.PointingHandCursor; onClicked: ShellState.moveCcCustomAction(actOrdPill.index, 1) }
                            }
                        }
                    }
                }
            }

            // Toggleable quick action catalog
            GridLayout {
                Layout.fillWidth: true
                columns: 4
                rowSpacing: 6
                columnSpacing: 6

                Repeater {
                    model: win.ccActionCatalog
                    Rectangle {
                        id: catPill
                        required property var modelData
                        readonly property bool enabledAct: ShellState.ccCustomActions.indexOf(modelData.id) >= 0
                        Layout.fillWidth: true
                        implicitHeight: 34
                        radius: Theme.rSm
                        color: enabledAct
                            ? Theme.primary
                            : (catMouse.containsMouse ? Theme.tonalHigh : Theme.tonalMid)
                        Behavior on color { ColorAnimation { duration: ShellState.animMs(110) } }

                        RowLayout {
                            anchors.centerIn: parent
                            spacing: 5
                            Text { text: catPill.modelData.icon; font.family: Theme.fontIcon; font.pixelSize: 13; color: catPill.enabledAct ? Theme.fgPrimary : Theme.fgSurfaceVariant }
                            Text { text: catPill.modelData.label; font.family: Theme.fontUi; font.pixelSize: 11; font.weight: catPill.enabledAct ? Font.DemiBold : Font.Medium; color: catPill.enabledAct ? Theme.fgPrimary : Theme.fgSurface }
                        }

                        MouseArea {
                            id: catMouse
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onClicked: ShellState.toggleCcCustomAction(catPill.modelData.id)
                        }
                    }
                }
            }
        }

        SettingsCard {
            title: I18n.t("setCardCcCustom")
            icon: "󰘮"

            GridLayout {
                Layout.fillWidth: true
                columns: 2
                rowSpacing: 4
                columnSpacing: 8

                Repeater {
                    model: [
                        { prop: "ccShowVolume",        icon: "󰕾", label: I18n.t("ccModVolume"),     val: ShellState.ccShowVolume },
                        { prop: "ccShowMic",           icon: "󰍬", label: I18n.t("ccModMic"),        val: ShellState.ccShowMic },
                        { prop: "ccShowMixerEq",       icon: "󰺢", label: I18n.t("ccModMixerEq"),    val: ShellState.ccShowMixerEq },
                        { prop: "ccShowBrightness",    icon: "󰃠", label: I18n.t("ccModBrightness"), val: ShellState.ccShowBrightness },
                        { prop: "ccShowPowerProfiles", icon: "󱐋", label: I18n.t("ccModPowerProf"),  val: ShellState.ccShowPowerProfiles },
                        { prop: "ccShowPalette",       icon: "󰏘", label: I18n.t("ccModPalette"),    val: ShellState.ccShowPalette },
                        { prop: "ccShowFooter",        icon: "󰒓", label: I18n.t("ccModFooter"),     val: ShellState.ccShowFooter },
                        { prop: "ccShowAlertsTab",     icon: "󰂚", label: I18n.t("ccModAlertsTab"),  val: ShellState.ccShowAlertsTab },
                        { prop: "ccShowClipTab",       icon: "󰅍", label: I18n.t("ccModClipTab"),    val: ShellState.ccShowClipTab }
                    ]

                    VitrumToggle {
                        required property var modelData
                        compact: true
                        icon: modelData.icon
                        title: modelData.label
                        checked: modelData.val
                        onToggled: ShellState.setSetting(modelData.prop, !modelData.val)
                    }
                }
            }
        }
    }
}
