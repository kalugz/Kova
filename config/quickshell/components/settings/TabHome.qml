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

    // Hero Live Desktop Overview Card
    Rectangle {
        Layout.fillWidth: true
        implicitHeight: Math.max(182, homeHeroRow.implicitHeight + 32)
        radius: 24
        color: Theme.tonalLow

        RowLayout {
            id: homeHeroRow
            anchors.fill: parent
            anchors.margins: 16
            spacing: 20

            StudioDesktopThumb {
                implicitWidth: 276
                implicitHeight: 154
                showDock: true
                thumbRadius: 16
            }

            ColumnLayout {
                Layout.fillWidth: true
                Layout.alignment: Qt.AlignVCenter
                spacing: 8

                Text {
                    text: ShellState.distroIcon + "  " + ShellState.distroName + "  ·  v" + UpdateService.kovaCurrentVersion
                    font.family: Theme.fontMono
                    font.pixelSize: 10
                    font.bold: true
                    color: Theme.primary
                }

                Text {
                    text: ShellState.userName + "@" + ShellState.hostName
                    font.family: Theme.fontUi
                    font.pixelSize: 22
                    font.weight: Font.Bold
                    color: Theme.fgSurface
                    elide: Text.ElideRight
                    Layout.fillWidth: true
                }

                Text {
                    text: I18n.t("setHomeHeroSub")
                    font.family: Theme.fontUi
                    font.pixelSize: 12
                    color: Theme.fgSurfaceVariant
                    wrapMode: Text.WordWrap
                    Layout.fillWidth: true
                }

                Flow {
                    Layout.fillWidth: true
                    Layout.topMargin: 4
                    spacing: 7

                    Repeater {
                        model: [
                            { icon: "󰸉", label: I18n.t("wallpapers"),      act: "wall" },
                            { icon: "󰇘", label: I18n.t("deskEditTitle"),   act: "widgets" },
                            { icon: "󰋊", label: I18n.t("disksAppTitle"),   act: "disks" },
                            { icon: "󰌾", label: I18n.t("setTabLockscreen"), act: "lock" },
                            { icon: ShellState.mode === "dark" ? "󰖨" : "󰖔", label: ShellState.mode === "dark" ? I18n.t("lightMode") : I18n.t("darkMode"), act: "mode" }
                        ]

                        Rectangle {
                            id: hhChip
                            required property var modelData
                            implicitWidth: hhChipRow.implicitWidth + 18
                            implicitHeight: 30
                            radius: 15
                            color: hhChipM.containsMouse ? Theme.primaryContainer : Theme.tonalMid
                            Behavior on color { ColorAnimation { duration: 110 } }

                            RowLayout {
                                id: hhChipRow
                                anchors.centerIn: parent
                                spacing: 6
                                Text { text: hhChip.modelData.icon; font.family: Theme.fontIcon; font.pixelSize: 13; color: hhChipM.containsMouse ? Theme.fgPrimaryContainer : Theme.primary }
                                Text { text: hhChip.modelData.label; font.family: Theme.fontUi; font.pixelSize: 11; font.weight: Font.Medium; color: hhChipM.containsMouse ? Theme.fgPrimaryContainer : Theme.fgSurface }
                            }

                            MouseArea {
                                id: hhChipM
                                anchors.fill: parent
                                hoverEnabled: true
                                cursorShape: Qt.PointingHandCursor
                                onClicked: {
                                    const a = hhChip.modelData.act;
                                    if (a === "wall") ShellState.toggleWallpaperPicker();
                                    else if (a === "widgets") ShellState.enterDesktopEditMode();
                                    else if (a === "disks") ShellState.toggleDisks();
                                    else if (a === "lock") win.navigateTo(14);
                                    else if (a === "mode") ShellState.toggleMode();
                                }
                            }
                        }
                    }
                }
            }
        }
    }

    // 3x2 Material You Category Bento Grid
    GridLayout {
        Layout.fillWidth: true
        columns: 3
        rowSpacing: Theme.gapSm + 2
        columnSpacing: Theme.gapSm + 2

        Repeater {
            model: [
                { tab: 0,  sub: -1, icon: "󰂵", title: I18n.t("setTabGlass"),      subTxt: win.activeSurfaceLabel + " · " + ShellState.animSpeed, col: Theme.primary },
                { tab: 1,  sub: -1, icon: "󰏘", title: I18n.t("setTabTheme"),      subTxt: (Theme.isDark ? "Dark" : "Light") + " · " + ShellState.colorPreset + " · " + ShellState.wallpaperTransition, col: Theme.tertiary },
                { tab: 2,  sub: 0,  icon: "󰘮", title: I18n.t("setTabBar"),        subTxt: win.activeBarLabel + " · " + ShellState.barPosition + " · Dock", col: Theme.primary },
                { tab: 14, sub: -1, icon: "󰌾", title: I18n.t("setTabLockscreen"), subTxt: (ShellState.lockDepthEnabled ? "Depth Effect" : ShellState.lockClockStyle) + " · SDDM", col: Theme.secondary },
                { tab: 3,  sub: -1, icon: "󰖲", title: I18n.t("setTabWidgets"),    subTxt: ShellState.activeDesktopWidgetCount + " / 13 · Super+Alt+W", col: Theme.tertiary },
                { tab: 6,  sub: -1, icon: "󰍹", title: I18n.t("setTabDisplay"),    subTxt: "Calibration · Wi-Fi · " + I18n.t("setTabDisks"), col: Theme.primary },
                { tab: 11, sub: -1, icon: "󰌌", title: I18n.t("setTabWindows"),    subTxt: ShellState.windowLayout + " · " + ShellState.userKeybinds.length + " binds", col: Theme.secondary },
                { tab: 15, sub: -1, icon: "󰆍", title: I18n.t("setTabFastfetch"),  subTxt: ShellState.fastfetchPreset + (ShellState.fastfetchUseMatugen ? " · Matugen" : ""), col: Theme.primary },
                { tab: 9,  sub: -1, icon: ShellState.distroIcon, title: I18n.t("setTabSystem"), subTxt: UpdateService.showKovaUpdateBadge ? ("Update v" + UpdateService.kovaLatestVersion) : (ShellState.distroName + " · v" + UpdateService.kovaCurrentVersion), col: UpdateService.showKovaUpdateBadge ? Theme.tertiary : Theme.primary }
            ]

            Rectangle {
                id: bentoTile
                required property var modelData
                Layout.fillWidth: true
                implicitHeight: 92
                radius: 20
                color: bentoM.containsMouse ? Theme.tonalMid : Theme.tonalLow
                border.width: bentoM.containsMouse ? 1 : 0
                border.color: Qt.rgba(Theme.primary.r, Theme.primary.g, Theme.primary.b, 0.35)
                Behavior on color { ColorAnimation { duration: ShellState.animMs(120) } }

                RowLayout {
                    anchors.fill: parent
                    anchors.margins: 14
                    spacing: 12

                    Rectangle {
                        implicitWidth: 42
                        implicitHeight: 42
                        radius: 21
                        color: bentoM.containsMouse ? Theme.primaryContainer : Theme.tonalMid
                        Behavior on color { ColorAnimation { duration: 120 } }
                        Text {
                            anchors.centerIn: parent
                            text: bentoTile.modelData.icon
                            font.family: Theme.fontIcon
                            font.pixelSize: 19
                            color: bentoM.containsMouse ? Theme.fgPrimaryContainer : bentoTile.modelData.col
                        }
                    }

                    ColumnLayout {
                        Layout.fillWidth: true
                        spacing: 2
                        Text {
                            text: bentoTile.modelData.title
                            font.family: Theme.fontUi
                            font.pixelSize: 13
                            font.weight: Font.Bold
                            color: Theme.fgSurface
                            elide: Text.ElideRight
                            Layout.fillWidth: true
                        }
                        Text {
                            text: bentoTile.modelData.subTxt
                            font.family: Theme.fontMono
                            font.pixelSize: 10
                            color: Theme.fgSurfaceVariant
                            opacity: 0.80
                            elide: Text.ElideRight
                            Layout.fillWidth: true
                        }
                    }
                }

                MouseArea {
                    id: bentoM
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: win.navigateTo(bentoTile.modelData.tab, bentoTile.modelData.sub)
                }
            }
        }
    }
}
