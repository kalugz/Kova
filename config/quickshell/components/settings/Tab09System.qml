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

    SettingsCard {
        title: I18n.t("gamingHubTitle")
        subtitle: I18n.t("gamingHubSub")
        icon: "󰊴"
        accentColor: Theme.tertiary

        headerExtra: Rectangle {
            implicitWidth: gbBtnRow.implicitWidth + 16
            implicitHeight: 28
            radius: 14
            color: gbBtnM.containsMouse ? Theme.tertiary : Theme.primaryContainer
            Behavior on color { ColorAnimation { duration: 110 } }

            RowLayout {
                id: gbBtnRow
                anchors.centerIn: parent
                spacing: 6
                Text {
                    text: "󰊴"
                    font.family: Theme.fontIcon
                    font.pixelSize: 13
                    color: gbBtnM.containsMouse ? Theme.contrastInk(Theme.tertiary) : Theme.fgPrimaryContainer
                }
                Text {
                    text: I18n.t("gameBarOpenBtn")
                    font.family: Theme.fontUi
                    font.pixelSize: 10
                    font.weight: Font.Bold
                    color: gbBtnM.containsMouse ? Theme.contrastInk(Theme.tertiary) : Theme.fgPrimaryContainer
                }
            }

            MouseArea {
                id: gbBtnM
                anchors.fill: parent
                hoverEnabled: true
                cursorShape: Qt.PointingHandCursor
                onClicked: ShellState.toggleGameBar()
            }
        }

        VitrumToggle {
            icon: "󰊴"
            accentColor: Theme.tertiary
            title: I18n.t("setGameMode")
            subtitle: ShellState.gameModeAutoTriggered
                ? ("AUTO · ON" + (ShellState.gameModeTriggerApp ? (" (" + ShellState.gameModeTriggerApp + ")") : ""))
                : ""
            checked: ShellState.gameMode
            onToggled: ShellState.toggleGameMode()
        }

        Text {
            text: I18n.t("gameWhilePlaying")
            font.family: Theme.fontMono
            font.pixelSize: 10
            font.bold: true
            font.letterSpacing: 1.0
            color: Theme.tertiary
        }

        GridLayout {
            Layout.fillWidth: true
            columns: 2
            rowSpacing: Theme.gapSm
            columnSpacing: Theme.gapSm

            VitrumToggle {
                Layout.fillWidth: true
                compact: true
                icon: "󰂵"
                accentColor: Theme.tertiary
                title: I18n.t("gameKeepBlurLbl")
                checked: ShellState.gameKeepBlur
                onToggled: {
                    ShellState.setSetting("gameKeepBlur", !ShellState.gameKeepBlur);
                    if (ShellState.gameMode) ShellState.applyGameModeHypr();
                }
            }

            VitrumToggle {
                Layout.fillWidth: true
                compact: true
                icon: "󱐋"
                accentColor: Theme.tertiary
                title: I18n.t("gameKeepAnimsLbl")
                checked: ShellState.gameKeepAnims
                onToggled: {
                    ShellState.setSetting("gameKeepAnims", !ShellState.gameKeepAnims);
                    if (ShellState.gameMode) ShellState.applyGameModeHypr();
                }
            }

            VitrumToggle {
                Layout.fillWidth: true
                compact: true
                icon: "󰆤"
                accentColor: Theme.tertiary
                title: I18n.t("gameKeepShadowsLbl")
                checked: ShellState.gameKeepShadows
                onToggled: {
                    ShellState.setSetting("gameKeepShadows", !ShellState.gameKeepShadows);
                    if (ShellState.gameMode) ShellState.applyGameModeHypr();
                }
            }

            VitrumToggle {
                Layout.fillWidth: true
                compact: true
                icon: "󰸉"
                accentColor: Theme.tertiary
                title: I18n.t("gamePauseLiveWallLbl")
                checked: ShellState.gamePauseLiveWall
                onToggled: ShellState.setSetting("gamePauseLiveWall", !ShellState.gamePauseLiveWall)
            }
        }

        Rectangle { Layout.fillWidth: true; implicitHeight: 1; color: Theme.hairline; opacity: 0.55 }

        Text { text: I18n.t("setDeviceType"); font.family: Theme.fontUi; font.pixelSize: 11; color: Theme.fgSurfaceVariant }

        SegmentedControl {
            model: [
                { id: "auto",    icon: "󰁹", label: I18n.t("devAuto") },
                { id: "desktop", icon: "󰍹", label: I18n.t("devDesktop") },
                { id: "laptop",  icon: "󰌢", label: I18n.t("devLaptop") }
            ]
            currentValue: ShellState.deviceType
            onSelected: id => ShellState.setSetting("deviceType", id)
        }
    }

    // Kova Smart Routines (Event-Driven Automations — 0% Polling Overhead)
    SettingsCard {
        title: I18n.t("setCardRoutines")
        subtitle: I18n.t("setCardRoutinesSub")
        icon: "󱐋"
        accentColor: Theme.primary

        headerExtra: Rectangle {
            visible: WeatherService.loaded
            implicitWidth: solPillLbl.implicitWidth + 14
            implicitHeight: 24
            radius: 12
            color: Theme.tonalMid
            Text {
                id: solPillLbl
                anchors.centerIn: parent
                text: "󰖜 " + WeatherService.sunriseStr + "  ·  󰖛 " + WeatherService.sunsetStr
                font.family: Theme.fontMono
                font.pixelSize: 10
                color: Theme.tertiary
            }
        }

        VitrumToggle {
            compact: true
            icon: "󰖔"
            title: I18n.t("routineAutoThemeLbl")
            subtitle: ShellState.routineSolarSchedule && WeatherService.loaded
                ? (I18n.t("routineSolarActive") + " (" + WeatherService.sunriseStr + " / " + WeatherService.sunsetStr + ")")
                : I18n.t("routineSolarFallback")
            checked: ShellState.autoThemeSchedule
            onToggled: {
                ShellState.setSetting("autoThemeSchedule", !ShellState.autoThemeSchedule);
                if (ShellState.autoThemeSchedule) ShellState.checkDayNightSchedule(true);
            }
        }

        VitrumToggle {
            compact: true
            icon: "󰖜"
            title: I18n.t("routineUseSolarLbl")
            subtitle: I18n.t("routineUseSolarSub")
            checked: ShellState.routineSolarSchedule
            onToggled: {
                ShellState.setSetting("routineSolarSchedule", !ShellState.routineSolarSchedule);
                if (ShellState.autoThemeSchedule || ShellState.autoNightLight) ShellState.checkDayNightSchedule(true);
            }
        }

        Rectangle { Layout.fillWidth: true; implicitHeight: 1; color: Theme.hairline; opacity: 0.6 }

        VitrumToggle {
            compact: true
            icon: "󰊴"
            accentColor: Theme.tertiary
            title: I18n.t("routineAutoGameLbl")
            subtitle: I18n.t("routineAutoGameSub")
            checked: ShellState.gameModeAutoFullscreen
            onToggled: {
                ShellState.setSetting("gameModeAutoFullscreen", !ShellState.gameModeAutoFullscreen);
                ShellState.evaluateAutoGameMode();
            }
        }

        VitrumToggle {
            compact: true
            icon: "󰺢"
            title: I18n.t("routineGameEqLbl")
            subtitle: I18n.t("routineGameEqSub")
            checked: ShellState.routineGameAutoEq
            onToggled: ShellState.setSetting("routineGameAutoEq", !ShellState.routineGameAutoEq)
        }

        VitrumToggle {
            compact: true
            icon: "󰏘"
            title: I18n.t("routineGameVibLbl")
            subtitle: I18n.t("routineGameVibSub")
            checked: ShellState.routineGameAutoVibrance
            onToggled: ShellState.setSetting("routineGameAutoVibrance", !ShellState.routineGameAutoVibrance)
        }

        RowLayout {
            Layout.fillWidth: true
            spacing: 8

            Rectangle {
                Layout.fillWidth: true
                implicitHeight: 34
                radius: Theme.rMd
                color: Theme.tonalMid
                RowLayout {
                    anchors.fill: parent
                    anchors.leftMargin: 10
                    anchors.rightMargin: 10
                    spacing: 6
                    Text { text: "󰊗"; font.family: Theme.fontIcon; font.pixelSize: 13; color: Theme.primary }
                    TextInput {
                        id: customGameInput
                        Layout.fillWidth: true
                        text: ShellState.routineGameClassesCsv || ""
                        font.family: Theme.fontMono
                        font.pixelSize: 11
                        color: Theme.fgSurface
                        clip: true
                        Keys.onReturnPressed: ShellState.setSetting("routineGameClassesCsv", text.trim())
                        Text {
                            anchors.verticalCenter: parent.verticalCenter
                            visible: customGameInput.text.length === 0
                            text: I18n.t("routineGameClassesHint")
                            font.family: Theme.fontUi
                            font.pixelSize: 11
                            color: Theme.fgSurfaceVariant
                            opacity: 0.65
                        }
                    }
                }
            }

            Rectangle {
                implicitWidth: svGameClsLbl.implicitWidth + 18
                implicitHeight: 34
                radius: Theme.rMd
                color: Theme.primaryContainer
                Text { id: svGameClsLbl; anchors.centerIn: parent; text: I18n.t("btnApply"); font.family: Theme.fontUi; font.pixelSize: 11; font.weight: Font.Bold; color: Theme.fgPrimaryContainer }
                MouseArea {
                    anchors.fill: parent
                    cursorShape: Qt.PointingHandCursor
                    onClicked: ShellState.setSetting("routineGameClassesCsv", customGameInput.text.trim())
                }
            }
        }

        Rectangle { Layout.fillWidth: true; implicitHeight: 1; color: Theme.hairline; opacity: 0.6 }

        VitrumToggle {
            compact: true
            icon: "󰁹"
            accentColor: Theme.secondary
            title: I18n.t("routineBatEcoLbl")
            subtitle: I18n.t("routineBatEcoSub")
            checked: ShellState.routineBatteryEco
            onToggled: {
                ShellState.setSetting("routineBatteryEco", !ShellState.routineBatteryEco);
                ShellState.evaluateBatteryEcoRoutine();
            }
        }
    }

    SettingsCard {
        id: sysToolsCard
        title: I18n.t("setCardTools")
        icon: ShellState.distroIcon
        property bool changelogExpanded: false

        GridLayout {
            Layout.fillWidth: true
            columns: 2
            rowSpacing: Theme.gapSm
            columnSpacing: Theme.gapSm

            Rectangle {
                Layout.fillWidth: true; implicitHeight: 42; radius: Theme.rMd; color: Theme.primary
                RowLayout {
                    anchors.centerIn: parent
                    spacing: 8
                    Text { text: "󰚰"; font.family: Theme.fontIcon; font.pixelSize: 16; color: Theme.contrastInk(Theme.primary) }
                    Text { text: I18n.t("setUpdateVitrum"); font.family: Theme.fontUi; font.pixelSize: 12; font.weight: Font.DemiBold; color: Theme.contrastInk(Theme.primary) }
                    Rectangle {
                        visible: UpdateService.showKovaUpdateBadge
                        implicitWidth: updBtnBadge.implicitWidth + 10
                        implicitHeight: 18
                        radius: 9
                        color: Theme.contrastInk(Theme.primary)
                        Text {
                            id: updBtnBadge
                            anchors.centerIn: parent
                            text: "v" + UpdateService.kovaLatestVersion
                            font.family: Theme.fontMono
                            font.pixelSize: 9
                            font.bold: true
                            color: Theme.primary
                        }
                    }
                }
                MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: ShellState.runCommand([Quickshell.env("HOME") + "/.local/bin/kova-update"]) }
            }
            Rectangle {
                Layout.fillWidth: true; implicitHeight: 42; radius: Theme.rMd; color: Theme.tonalMid
                RowLayout { anchors.centerIn: parent; spacing: 8; Text { text: "󰜉"; font.family: Theme.fontIcon; font.pixelSize: 16; color: Theme.tertiary } Text { text: I18n.t("setRestartShell"); font.family: Theme.fontUi; font.pixelSize: 12; font.weight: Font.Medium; color: Theme.fgSurface } }
                MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: ShellState.restartShellClean() }
            }
            Rectangle {
                Layout.fillWidth: true; implicitHeight: 40; radius: Theme.rMd; color: Theme.tonalMid
                RowLayout { anchors.centerIn: parent; spacing: 8; Text { text: ShellState.distroIcon; font.family: Theme.fontIcon; font.pixelSize: 15; color: Theme.primary } Text { text: I18n.t("aboutTitle"); font.family: Theme.fontUi; font.pixelSize: 12; color: Theme.fgSurface } }
                MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: ShellState.toggleAbout() }
            }
            Rectangle {
                Layout.fillWidth: true; implicitHeight: 40; radius: Theme.rMd; color: Theme.tonalMid
                RowLayout { anchors.centerIn: parent; spacing: 8; Text { text: "󰌌"; font.family: Theme.fontIcon; font.pixelSize: 15; color: Theme.tertiary } Text { text: I18n.t("cheatTitle"); font.family: Theme.fontUi; font.pixelSize: 12; color: Theme.fgSurface } }
                MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: ShellState.toggleCheatSheet() }
            }
            Rectangle {
                Layout.fillWidth: true; implicitHeight: 40; radius: Theme.rMd; color: Theme.tonalMid
                RowLayout { anchors.centerIn: parent; spacing: 8; Text { text: "󰑐"; font.family: Theme.fontIcon; font.pixelSize: 15; color: Theme.primary } Text { text: I18n.t("setReloadHypr"); font.family: Theme.fontUi; font.pixelSize: 12; color: Theme.fgSurface } }
                MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: ShellState.runCommand(["hyprctl", "reload"]) }
            }
            Rectangle {
                Layout.fillWidth: true; implicitHeight: 40; radius: Theme.rMd; color: Theme.tonalMid
                RowLayout { anchors.centerIn: parent; spacing: 8; Text { text: "󰓦"; font.family: Theme.fontIcon; font.pixelSize: 15; color: Theme.secondary } Text { text: I18n.t("setSyncDots"); font.family: Theme.fontUi; font.pixelSize: 12; color: Theme.fgSurface } }
                MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: ShellState.runCommand(["bash", "-lc", "R=\"$HOME/Kova\"; [ -x \"$R/sync-from-system.sh\" ] || R=\"$HOME/Vitrum\"; \"$R/sync-from-system.sh\" && notify-send -a 'Kova' 'Synced to Repo' 'Ready to commit & push!'"]) }
            }
            Rectangle {
                Layout.fillWidth: true; implicitHeight: 40; radius: Theme.rMd; color: Theme.tonalMid
                opacity: UpdateService.kovaChecking ? 0.65 : 1.0
                RowLayout {
                    anchors.centerIn: parent; spacing: 8
                    Text { text: "󰓂"; font.family: Theme.fontIcon; font.pixelSize: 15; color: Theme.primary }
                    Text {
                        text: UpdateService.kovaChecking ? I18n.t("updChecking") : I18n.t("setCheckUpdate")
                        font.family: Theme.fontUi; font.pixelSize: 12; color: Theme.fgSurface
                    }
                }
                MouseArea {
                    anchors.fill: parent
                    cursorShape: Qt.PointingHandCursor
                    enabled: !UpdateService.kovaChecking
                    onClicked: UpdateService.checkKovaRelease(true)
                }
            }
            Rectangle {
                Layout.fillWidth: true; implicitHeight: 40; radius: Theme.rMd; color: Theme.tonalMid
                RowLayout { anchors.centerIn: parent; spacing: 8; Text { text: "󱁿"; font.family: Theme.fontIcon; font.pixelSize: 15; color: Theme.tertiary } Text { text: I18n.t("setLaunchWelcome"); font.family: Theme.fontUi; font.pixelSize: 12; color: Theme.fgSurface } }
                MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: ShellState.openWelcome() }
            }
        }

        // Integrated GitHub Release Notifications strip + inline Changelog preview
        RowLayout {
            Layout.fillWidth: true
            spacing: 8

            VitrumToggle {
                Layout.fillWidth: true
                compact: true
                icon: "󰓂"
                accentColor: UpdateService.showKovaUpdateBadge ? Theme.tertiary : Theme.primary
                title: I18n.t("setCheckKovaUpdates")
                subtitle: {
                    const cur = "v" + UpdateService.kovaCurrentVersion;
                    if (UpdateService.kovaChecking) return cur + "  ·  " + I18n.t("updChecking");
                    if (UpdateService.showKovaUpdateBadge) return cur + "  →  " + I18n.t("updAvailable").replace("{ver}", "v" + UpdateService.kovaLatestVersion);
                    if (UpdateService.kovaCheckStatus === "up-to-date") return cur + "  ·  " + I18n.t("updUpToDate");
                    if (UpdateService.kovaCheckStatus === "no-curl") return cur + "  ·  " + I18n.t("updNoCurl");
                    if (UpdateService.kovaCheckStatus === "offline") return cur + "  ·  " + I18n.t("updOffline");
                    if (!ShellState.checkKovaUpdates) return cur + "  ·  " + I18n.t("updDisabled");
                    return cur + "  ·  " + I18n.t("setCheckKovaUpdatesSub");
                }
                checked: ShellState.checkKovaUpdates
                onToggled: ShellState.setSetting("checkKovaUpdates", !ShellState.checkKovaUpdates)
            }

            Rectangle {
                visible: UpdateService.kovaReleaseNotes.length > 0
                implicitWidth: clBtnRow.implicitWidth + 16
                implicitHeight: 30
                radius: Theme.rSm
                color: (sysToolsCard.changelogExpanded || UpdateService.showKovaUpdateBadge) ? Theme.primaryContainer : Theme.tonalMid
                RowLayout {
                    id: clBtnRow
                    anchors.centerIn: parent
                    spacing: 5
                    Text { text: "󰈙"; font.family: Theme.fontIcon; font.pixelSize: 13; color: (sysToolsCard.changelogExpanded || UpdateService.showKovaUpdateBadge) ? Theme.fgPrimaryContainer : Theme.primary }
                    Text { text: I18n.t("updChangelog"); font.family: Theme.fontUi; font.pixelSize: 11; font.weight: Font.Medium; color: (sysToolsCard.changelogExpanded || UpdateService.showKovaUpdateBadge) ? Theme.fgPrimaryContainer : Theme.fgSurface }
                }
                MouseArea {
                    anchors.fill: parent
                    cursorShape: Qt.PointingHandCursor
                    onClicked: sysToolsCard.changelogExpanded = !sysToolsCard.changelogExpanded
                }
            }
        }

        Rectangle {
            visible: (UpdateService.showKovaUpdateBadge || sysToolsCard.changelogExpanded) && UpdateService.kovaReleaseNotes.length > 0
            Layout.fillWidth: true
            implicitHeight: clCol.implicitHeight + 22
            radius: Theme.rMd
            color: Theme.tonalLow

            ColumnLayout {
                id: clCol
                anchors.left: parent.left
                anchors.right: parent.right
                anchors.top: parent.top
                anchors.margins: 11
                spacing: 8

                RowLayout {
                    Layout.fillWidth: true
                    spacing: 8
                    Text {
                        text: UpdateService.kovaReleaseName || ("Kova v" + UpdateService.kovaLatestVersion)
                        font.family: Theme.fontUi
                        font.pixelSize: 12
                        font.weight: Font.Bold
                        color: Theme.fgSurface
                        Layout.fillWidth: true
                        elide: Text.ElideRight
                    }
                    Text {
                        visible: UpdateService.kovaPublishedAt.length > 0
                        text: UpdateService.kovaPublishedAt
                        font.family: Theme.fontMono
                        font.pixelSize: 10
                        color: Theme.fgSurfaceVariant
                        opacity: 0.75
                    }
                    Rectangle {
                        implicitWidth: ghRelRow.implicitWidth + 14
                        implicitHeight: 24
                        radius: Theme.rXs
                        color: Theme.tonalMid
                        RowLayout {
                            id: ghRelRow
                            anchors.centerIn: parent
                            spacing: 5
                            Text { text: "󰊤"; font.family: Theme.fontIcon; font.pixelSize: 12; color: Theme.primary }
                            Text { text: I18n.t("updOpenGithub"); font.family: Theme.fontUi; font.pixelSize: 10; font.weight: Font.Medium; color: Theme.fgSurface }
                        }
                        MouseArea {
                            anchors.fill: parent
                            cursorShape: Qt.PointingHandCursor
                            onClicked: UpdateService.openReleasePage()
                        }
                    }
                }

                Flickable {
                    Layout.fillWidth: true
                    implicitHeight: Math.min(185, Math.max(48, clNotesText.implicitHeight + 4))
                    contentWidth: width
                    contentHeight: clNotesText.implicitHeight
                    clip: true
                    boundsBehavior: Flickable.StopAtBounds

                    Text {
                        id: clNotesText
                        width: parent.width
                        text: UpdateService.kovaReleaseNotes
                        textFormat: Text.MarkdownText
                        wrapMode: Text.Wrap
                        font.family: Theme.fontUi
                        font.pixelSize: 11
                        lineHeight: 1.32
                        color: Theme.fgSurfaceVariant
                        linkColor: Theme.primary
                        onLinkActivated: link => {
                            if (/^https?:\/\//i.test(String(link || "").trim())) {
                                Quickshell.execDetached(["xdg-open", String(link).trim()]);
                            }
                        }
                    }
                }
            }
        }

        Rectangle {
            Layout.fillWidth: true
            implicitHeight: 38
            radius: Theme.rMd
            color: Theme.tonalMid
            RowLayout {
                anchors.centerIn: parent
                spacing: 8
                Text { text: "󰒓"; font.family: Theme.fontIcon; font.pixelSize: 15; color: Theme.primary }
                Text { text: I18n.t("setCopyDoctor"); font.family: Theme.fontUi; font.pixelSize: 12; font.weight: Font.Medium; color: Theme.fgSurface }
            }
            MouseArea {
                anchors.fill: parent
                cursorShape: Qt.PointingHandCursor
                onClicked: ShellState.runCommand(["bash", "-lc", "$HOME/.local/bin/kova-ctl --doctor --copy && notify-send -a 'Kova' 'Doctor Report Copied' 'Ready to paste into a GitHub Issue.'"])
            }
        }
    }
}
