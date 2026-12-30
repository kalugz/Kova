import QtQuick
import QtQuick.Layouts
import QtQuick.Effects
import Quickshell
import Quickshell.Wayland
import "../services"

// Kova Ambient / Music StandBy Mode (SUPER + SHIFT + A / kova-ctl ambient)
// Lazy-loaded full-screen desk display (0 MB idle RAM, 0% idle GPU when closed).
// 3 instant layouts: [1] Music + Synced Lyrics, [2] StandBy Hero Clock, [3] Vinyl Art + Wave.
PanelWindow {
    id: ambWin

    property bool isPrimary: true

    WlrLayershell.namespace: "quickshell-glass-ambient"
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.keyboardFocus: isPrimary ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None
    exclusionMode: ExclusionMode.Ignore

    anchors {
        top: true
        bottom: true
        left: true
        right: true
    }

    color: "transparent"

    property bool entered: false
    property bool closing: false
    property bool chromeActive: true
    property real vinylAngle: 0

    readonly property bool shown: entered && !closing
    readonly property string layoutMode: ShellState.ambientLayout || "music"
    readonly property bool nightDim: ShellState.ambientNightDim
    readonly property bool hasArt: MediaService.hasPlayer && MediaService.artUrl.length > 0
    readonly property bool hasSyncedLyrics: MediaService.hasPlayer && MediaService.lyricsSynced && MediaService.lyricsLines.length > 0

    readonly property string screenWallPath: {
        const sName = (ambWin.screen && ambWin.screen.name) ? String(ambWin.screen.name) : "";
        return ShellState.wallpaperForScreen(sName) || ShellState.currentWallpaper || "";
    }
    readonly property url backdropUrl: {
        if (hasArt) return MediaService.artUrl;
        return screenWallPath ? ("file://" + encodeURI(screenWallPath)) : "";
    }

    SystemClock {
        id: ambClock
        precision: SystemClock.Seconds
    }

    readonly property string formattedDate: {
        const d = ambClock.date;
        const wd = I18n.weekdays[(d.getDay() + 6) % 7] || "";
        const mn = I18n.months[d.getMonth()] || "";
        return wd + ", " + d.getDate() + " " + mn;
    }

    function requestClose() {
        if (closing) return;
        closing = true;
        closeAnimTimer.restart();
    }

    function wakeChrome() {
        chromeActive = true;
        idleChromeTimer.restart();
    }

    Timer {
        id: closeAnimTimer
        interval: Math.max(10, ShellState.animMs(190))
        repeat: false
        onTriggered: ShellState.closeAmbient()
    }

    Timer {
        id: idleChromeTimer
        interval: 3600
        repeat: false
        running: true
        onTriggered: ambWin.chromeActive = false
    }

    // Smooth vinyl rotation ONLY on primary monitor in Layout 3 ("vinyl"), pausing cleanly instead of snapping to 0°
    NumberAnimation on vinylAngle {
        from: 0
        to: 360
        duration: 18000
        loops: Animation.Infinite
        running: ambWin.isPrimary && ambWin.shown && ambWin.layoutMode === "vinyl" && !ShellState.gameMode
        paused: !MediaService.isPlaying
    }

    Component.onCompleted: Qt.callLater(() => {
        ambWin.entered = true;
        if (ambWin.isPrimary) keyHandler.forceActiveFocus();
    })

    // Full-screen root container with smooth M3 entrance & keyboard shortcuts
    Item {
        id: keyHandler
        anchors.fill: parent
        focus: ambWin.isPrimary

        Keys.onEscapePressed: ambWin.requestClose()
        Keys.onPressed: event => {
            ambWin.wakeChrome();
            if (event.key === Qt.Key_Q) {
                ambWin.requestClose();
                event.accepted = true;
            } else if (event.key === Qt.Key_Space) {
                MediaService.playPause();
                event.accepted = true;
            } else if (event.key === Qt.Key_1) {
                ShellState.setSetting("ambientLayout", "music");
                event.accepted = true;
            } else if (event.key === Qt.Key_2) {
                ShellState.setSetting("ambientLayout", "clock");
                event.accepted = true;
            } else if (event.key === Qt.Key_3) {
                ShellState.setSetting("ambientLayout", "vinyl");
                event.accepted = true;
            } else if (event.key === Qt.Key_M) {
                ShellState.setSetting("ambientAllScreens", !ShellState.ambientAllScreens);
                event.accepted = true;
            } else if (event.key === Qt.Key_G) {
                ShellState.setSetting("lyricsGlow", !ShellState.lyricsGlow);
                event.accepted = true;
            } else if (event.key === Qt.Key_F) {
                ShellState.cycleLyricsRefreshRate();
                event.accepted = true;
            } else if (event.key === Qt.Key_D) {
                ShellState.setSetting("ambientNightDim", !ShellState.ambientNightDim);
                event.accepted = true;
            } else if (event.key === Qt.Key_A) {
                ShellState.toggleAwake();
                event.accepted = true;
            } else if (event.key === Qt.Key_N || (event.key === Qt.Key_Right && (event.modifiers & Qt.ShiftModifier))) {
                MediaService.next();
                event.accepted = true;
            } else if (event.key === Qt.Key_P || (event.key === Qt.Key_Left && (event.modifiers & Qt.ShiftModifier))) {
                MediaService.previous();
                event.accepted = true;
            } else if (event.key === Qt.Key_Right) {
                if (MediaService.canSeek) MediaService.seekTo(Math.min(MediaService.length || 99999, MediaService.smoothPosition + 5));
                else MediaService.next();
                event.accepted = true;
            } else if (event.key === Qt.Key_Left) {
                if (MediaService.canSeek) MediaService.seekTo(Math.max(0, MediaService.smoothPosition - 5));
                else MediaService.previous();
                event.accepted = true;
            } else if (event.key === Qt.Key_Up) {
                Quickshell.execDetached(["wpctl", "set-volume", "-l", "1", "@DEFAULT_AUDIO_SINK@", "5%+"]);
                event.accepted = true;
            } else if (event.key === Qt.Key_Down) {
                Quickshell.execDetached(["wpctl", "set-volume", "@DEFAULT_AUDIO_SINK@", "5%-"]);
                event.accepted = true;
            }
        }

        // Track subtle pointer movement to wake top HUD
        HoverHandler {
            onPointChanged: ambWin.wakeChrome()
        }

        // 1. Solid dark base surface
        Rectangle {
            anchors.fill: parent
            color: ambWin.nightDim ? "#060608" : Theme.surface
            opacity: ambWin.shown ? 1.0 : 0.0
            Behavior on opacity { NumberAnimation { duration: ShellState.animMs(ambWin.closing ? 180 : 340); easing.type: Easing.OutCubic } }
            Behavior on color { ColorAnimation { duration: 280 } }
        }

        // 2. Deeply blurred ambient artwork / wallpaper backdrop (calm cinematic depth, zero scale jitter)
        Item {
            id: backdropStage
            anchors.fill: parent
            opacity: (ambBgImg.status === Image.Ready && ambWin.shown) ? (ambWin.nightDim ? 0.28 : 0.72) : 0.0
            scale: ambWin.shown ? 1.06 : 1.12
            Behavior on opacity { NumberAnimation { duration: ShellState.animMs(ambWin.closing ? 180 : 480); easing.type: Easing.OutCubic } }
            Behavior on scale { NumberAnimation { duration: ShellState.animMs(ambWin.closing ? 180 : 520); easing.type: Easing.OutExpo } }

            Image {
                id: ambBgImg
                anchors.fill: parent
                source: ambWin.backdropUrl
                fillMode: Image.PreserveAspectCrop
                asynchronous: true
                cache: false
                sourceSize.width: 640
                sourceSize.height: 360
                visible: false
            }

            MultiEffect {
                anchors.fill: parent
                source: ambBgImg
                visible: ambBgImg.status === Image.Ready
                autoPaddingEnabled: false
                blurEnabled: true
                blur: 1.0
                blurMax: 64
                saturation: ambWin.hasArt ? 0.35 : 0.12
            }
        }

        // 3. Soft Material You contrast vignette scrim
        Rectangle {
            id: ambScrim
            anchors.fill: parent
            opacity: ambWin.shown ? 1.0 : 0.0
            Behavior on opacity { NumberAnimation { duration: ShellState.animMs(ambWin.closing ? 180 : 340); easing.type: Easing.OutCubic } }
            gradient: Gradient {
                GradientStop { position: 0.0; color: Qt.rgba(Theme.surface.r, Theme.surface.g, Theme.surface.b, ambWin.nightDim ? 0.72 : 0.44) }
                GradientStop { position: 0.5; color: Qt.rgba(Theme.surface.r, Theme.surface.g, Theme.surface.b, ambWin.nightDim ? 0.80 : 0.56) }
                GradientStop { position: 1.0; color: Qt.rgba(Theme.surface.r, Theme.surface.g, Theme.surface.b, ambWin.nightDim ? 0.92 : 0.78) }
            }
        }

        // 4. Top Auto-Fading HUD (only on primary monitor; secondary shows serene companion clock)
        RowLayout {
            id: topHud
            visible: ambWin.isPrimary
            anchors.left: parent.left
            anchors.right: parent.right
            anchors.top: parent.top
            anchors.margins: 28
            spacing: 12
            z: 20
            opacity: ambWin.shown ? (ambWin.chromeActive ? 1.0 : 0.24) : 0.0
            transform: Translate {
                y: ambWin.shown ? 0 : -14
                Behavior on y { NumberAnimation { duration: ShellState.animMs(340); easing.type: Easing.OutExpo } }
            }
            Behavior on opacity { NumberAnimation { duration: 260; easing.type: Easing.OutCubic } }

            // Compact Clock + Weather Pill (hidden in StandBy Clock mode where clock is already hero-sized)
            Rectangle {
                visible: ambWin.layoutMode !== "clock"
                implicitWidth: topClockRow.implicitWidth + 26
                implicitHeight: 38
                radius: 19
                color: Qt.rgba(Theme.surfaceContainer.r, Theme.surfaceContainer.g, Theme.surfaceContainer.b, 0.70)

                RowLayout {
                    id: topClockRow
                    anchors.centerIn: parent
                    spacing: 10

                    Text {
                        text: Qt.formatDateTime(ambClock.date, ShellState.use12hClock ? "hh:mm" : "HH:mm")
                        font.family: Theme.fontMono
                        font.pixelSize: 14
                        font.bold: true
                        color: Theme.fgSurface
                    }

                    Rectangle { implicitWidth: 4; implicitHeight: 4; radius: 2; color: Theme.primary }

                    Text {
                        text: ambWin.formattedDate
                        font.family: Theme.fontUi
                        font.pixelSize: 12
                        font.weight: Font.Medium
                        color: Theme.fgSurfaceVariant
                    }

                    Rectangle { visible: WeatherService.loaded; implicitWidth: 4; implicitHeight: 4; radius: 2; color: Theme.tertiary }

                    RowLayout {
                        visible: WeatherService.loaded
                        spacing: 4
                        Text { text: WeatherService.icon; font.family: Theme.fontIcon; font.pixelSize: 14; color: Theme.tertiary }
                        Text { text: WeatherService.tempC + "°C"; font.family: Theme.fontMono; font.pixelSize: 12; font.bold: true; color: Theme.fgSurface }
                    }
                }
            }

            Item { Layout.fillWidth: true }

            // Layout Switcher Pill (1: Music & Lyrics | 2: StandBy Clock | 3: Vinyl)
            Rectangle {
                implicitWidth: modeRow.implicitWidth + 8
                implicitHeight: 38
                radius: 19
                color: Qt.rgba(Theme.surfaceContainer.r, Theme.surfaceContainer.g, Theme.surfaceContainer.b, 0.72)

                RowLayout {
                    id: modeRow
                    anchors.centerIn: parent
                    spacing: 4

                    Repeater {
                        model: [
                            { id: "music", icon: "󰲸", label: I18n.t("ambModeMusic") },
                            { id: "clock", icon: "󰥔", label: I18n.t("ambModeClock") },
                            { id: "vinyl", icon: "󰀥", label: I18n.t("ambModeVinyl") }
                        ]

                        delegate: Rectangle {
                            id: mChip
                            required property var modelData
                            readonly property bool isCur: ambWin.layoutMode === modelData.id
                            implicitWidth: mChipRow.implicitWidth + 18
                            implicitHeight: 30
                            radius: 15
                            color: isCur ? Theme.primary : (mChipM.containsMouse ? Theme.tonalHigh : "transparent")
                            Behavior on color { ColorAnimation { duration: 120 } }

                            RowLayout {
                                id: mChipRow
                                anchors.centerIn: parent
                                spacing: 5
                                Text { text: mChip.modelData.icon; font.family: Theme.fontIcon; font.pixelSize: 13; color: mChip.isCur ? Theme.contrastInk(Theme.primary) : Theme.fgSurfaceVariant }
                                Text { text: mChip.modelData.label; font.family: Theme.fontUi; font.pixelSize: 11; font.weight: mChip.isCur ? Font.Bold : Font.Medium; color: mChip.isCur ? Theme.contrastInk(Theme.primary) : Theme.fgSurface }
                            }

                            MouseArea {
                                id: mChipM
                                anchors.fill: parent
                                hoverEnabled: true
                                cursorShape: Qt.PointingHandCursor
                                onClicked: {
                                    ambWin.wakeChrome();
                                    ShellState.setSetting("ambientLayout", mChip.modelData.id);
                                }
                            }
                        }
                    }
                }
            }

            // Active Lyrics Glow toggle (G)
            Rectangle {
                implicitWidth: 38; implicitHeight: 38; radius: 19
                color: ShellState.lyricsGlow ? Theme.primaryContainer : (glowM.containsMouse ? Theme.tonalHigh : Qt.rgba(Theme.surfaceContainer.r, Theme.surfaceContainer.g, Theme.surfaceContainer.b, 0.72))
                Text { anchors.centerIn: parent; text: "󰔎"; font.family: Theme.fontIcon; font.pixelSize: 16; color: ShellState.lyricsGlow ? Theme.fgPrimaryContainer : Theme.fgSurface }
                MouseArea { id: glowM; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: { ambWin.wakeChrome(); ShellState.setSetting("lyricsGlow", !ShellState.lyricsGlow); } }
            }

            // Lyrics Refresh Rate pill (F: Auto / 15Hz / 30Hz / 60Hz)
            Rectangle {
                implicitWidth: fpsPillTxt.implicitWidth + 20; implicitHeight: 38; radius: 19
                color: fpsM.containsMouse ? Theme.tonalHigh : Qt.rgba(Theme.surfaceContainer.r, Theme.surfaceContainer.g, Theme.surfaceContainer.b, 0.72)
                Text {
                    id: fpsPillTxt
                    anchors.centerIn: parent
                    text: ShellState.lyricsRefreshRate === "auto"
                        ? ("AUTO · " + MediaService.effectiveLyricsHz + "Hz")
                        : (ShellState.lyricsRefreshRate + "Hz")
                    font.family: Theme.fontMono
                    font.pixelSize: 10
                    font.bold: true
                    color: Theme.primary
                }
                MouseArea { id: fpsM; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: { ambWin.wakeChrome(); ShellState.cycleLyricsRefreshRate(); } }
            }

            // Multi-monitor toggle (M) — only shown when >1 screen is connected
            Rectangle {
                visible: Quickshell.screens.length > 1
                implicitWidth: 38; implicitHeight: 38; radius: 19
                color: ShellState.ambientAllScreens ? Theme.primaryContainer : (mmM.containsMouse ? Theme.tonalHigh : Qt.rgba(Theme.surfaceContainer.r, Theme.surfaceContainer.g, Theme.surfaceContainer.b, 0.72))
                Text { anchors.centerIn: parent; text: ShellState.ambientAllScreens ? "󰍺" : "󰍹"; font.family: Theme.fontIcon; font.pixelSize: 16; color: ShellState.ambientAllScreens ? Theme.fgPrimaryContainer : Theme.fgSurface }
                MouseArea { id: mmM; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: { ambWin.wakeChrome(); ShellState.setSetting("ambientAllScreens", !ShellState.ambientAllScreens); } }
            }

            // OLED Night Dim toggle (D)
            Rectangle {
                implicitWidth: 38; implicitHeight: 38; radius: 19
                color: ambWin.nightDim ? Theme.primaryContainer : (dimM.containsMouse ? Theme.tonalHigh : Qt.rgba(Theme.surfaceContainer.r, Theme.surfaceContainer.g, Theme.surfaceContainer.b, 0.72))
                Text { anchors.centerIn: parent; text: ambWin.nightDim ? "󰖔" : "󰖙"; font.family: Theme.fontIcon; font.pixelSize: 16; color: ambWin.nightDim ? Theme.fgPrimaryContainer : Theme.fgSurface }
                MouseArea { id: dimM; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: { ambWin.wakeChrome(); ShellState.setSetting("ambientNightDim", !ShellState.ambientNightDim); } }
            }

            // Awake / Caffeine toggle (A)
            Rectangle {
                implicitWidth: 38; implicitHeight: 38; radius: 19
                color: ShellState.awakeMode ? Theme.tertiary : (awkM.containsMouse ? Theme.tonalHigh : Qt.rgba(Theme.surfaceContainer.r, Theme.surfaceContainer.g, Theme.surfaceContainer.b, 0.72))
                Text { anchors.centerIn: parent; text: "󰅶"; font.family: Theme.fontIcon; font.pixelSize: 16; color: ShellState.awakeMode ? Theme.contrastInk(Theme.tertiary) : Theme.fgSurface }
                MouseArea { id: awkM; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: { ambWin.wakeChrome(); ShellState.toggleAwake(); } }
            }

            // Close pill (Esc)
            Rectangle {
                implicitWidth: 38; implicitHeight: 38; radius: 19
                color: clsM.containsMouse ? Qt.rgba(Theme.errorColor.r, Theme.errorColor.g, Theme.errorColor.b, 0.25) : Qt.rgba(Theme.surfaceContainer.r, Theme.surfaceContainer.g, Theme.surfaceContainer.b, 0.72)
                Text { anchors.centerIn: parent; text: "󰅖"; font.family: Theme.fontIcon; font.pixelSize: 16; color: clsM.containsMouse ? Theme.errorColor : Theme.fgSurface }
                MouseArea { id: clsM; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: ambWin.requestClose() }
            }
        }

        // 4b. Secondary Monitor Companion Stage (matching blurred backdrop + serene giant clock + click/double-click exit)
        Item {
            visible: !ambWin.isPrimary
            anchors.fill: parent
            opacity: ambWin.shown ? 1.0 : 0.0
            Behavior on opacity { NumberAnimation { duration: ShellState.animMs(ambWin.closing ? 170 : 340); easing.type: Easing.OutCubic } }

            MouseArea {
                anchors.fill: parent
                onClicked: ambWin.requestClose()
            }

            ColumnLayout {
                anchors.centerIn: parent
                spacing: 14

                RowLayout {
                    Layout.alignment: Qt.AlignHCenter
                    spacing: 8
                    readonly property int secPx: Math.min(168, Math.max(112, Math.round(ambWin.height * 0.17)))

                    Text {
                        text: Qt.formatDateTime(ambClock.date, ShellState.use12hClock ? "hh" : "HH")
                        font.family: Theme.fontUi
                        font.pixelSize: parent.secPx
                        font.weight: Font.Black
                        color: Theme.fgSurface
                        opacity: 0.90
                    }
                    Text {
                        text: ":"
                        font.family: Theme.fontUi
                        font.pixelSize: Math.round(parent.secPx * 0.86)
                        font.weight: Font.Bold
                        color: Theme.primary
                        Layout.bottomMargin: 12
                    }
                    Text {
                        text: Qt.formatDateTime(ambClock.date, "mm")
                        font.family: Theme.fontUi
                        font.pixelSize: parent.secPx
                        font.weight: Font.Light
                        color: Theme.fgSurface
                        opacity: 0.90
                    }
                }

                Text {
                    Layout.alignment: Qt.AlignHCenter
                    text: ambWin.formattedDate + (WeatherService.loaded ? ("  ·  " + WeatherService.icon + " " + WeatherService.tempC + "°C") : "")
                    font.family: Theme.fontUi
                    font.pixelSize: 16
                    font.weight: Font.Medium
                    color: Theme.fgSurfaceVariant
                    opacity: 0.80
                }
            }
        }

        // =========================================================================
        // 5. MAIN STAGE (Primary monitor — 3 seamless layouts, smooth M3 entrance)
        // =========================================================================
        Item {
            id: mainStage
            visible: ambWin.isPrimary
            anchors.fill: parent
            anchors.topMargin: 82
            anchors.bottomMargin: 56
            anchors.leftMargin: Math.max(48, Math.round(parent.width * 0.06))
            anchors.rightMargin: Math.max(48, Math.round(parent.width * 0.06))
            opacity: ambWin.shown ? 1.0 : 0.0
            scale: ambWin.shown ? 1.0 : 0.95
            Behavior on opacity { NumberAnimation { duration: ShellState.animMs(ambWin.closing ? 170 : 340); easing.type: Easing.OutCubic } }
            Behavior on scale { NumberAnimation { duration: ShellState.animMs(ambWin.closing ? 170 : 420); easing.type: Easing.OutExpo } }

            // ---------------------------------------------------------------------
            // LAYOUT 1: MUSIC + SYNCED KARAOKE LYRICS (Fixed-Split 2-Column Cinema Stage)
            // Uses explicit anchored halves (never RowLayout redistribution) so album art
            // & seek bar stay 100% locked in place while lyrics wrap across the full right half.
            // ---------------------------------------------------------------------
            Item {
                visible: ambWin.layoutMode === "music"
                anchors.fill: parent

                // Empty-player graceful StandBy Clock (centered)
                ColumnLayout {
                    visible: !MediaService.hasPlayer
                    anchors.centerIn: parent
                    spacing: 10

                    Text {
                        Layout.alignment: Qt.AlignHCenter
                        text: Qt.formatDateTime(ambClock.date, ShellState.use12hClock ? "hh:mm" : "HH:mm")
                        font.family: Theme.fontUi
                        font.pixelSize: 132
                        font.weight: Font.Black
                        color: Theme.fgSurface
                    }
                    Text {
                        Layout.alignment: Qt.AlignHCenter
                        text: ambWin.formattedDate + (WeatherService.loaded ? ("  ·  " + WeatherService.tempC + "°C  " + WeatherService.description) : "")
                        font.family: Theme.fontUi
                        font.pixelSize: 18
                        font.weight: Font.Medium
                        color: Theme.fgSurfaceVariant
                    }
                    Text {
                        Layout.alignment: Qt.AlignHCenter
                        Layout.topMargin: 12
                        text: "󰝚  " + I18n.t("ambNoMediaHint")
                        font.family: Theme.fontUi
                        font.pixelSize: 13
                        color: Theme.primary
                        opacity: 0.85
                    }
                }

                // Left Deck: Fixed-width Album Art + Metadata + Seek + Controls + Cava
                ColumnLayout {
                    id: leftDeck
                    visible: MediaService.hasPlayer
                    anchors.left: parent.left
                    anchors.verticalCenter: parent.verticalCenter
                    width: Math.min(430, Math.max(320, Math.round(parent.width * 0.36)))
                    spacing: 18

                    // Active Media Album Art with subtle bass halo
                    Item {
                        Layout.alignment: Qt.AlignHCenter
                        readonly property int artSz: Math.min(310, Math.max(220, Math.round(mainStage.height * 0.43)))
                        implicitWidth: artSz
                        implicitHeight: artSz

                        Rectangle {
                            anchors.centerIn: parent
                            width: parent.width + 20 + MediaService.bassEnergy * 16
                            height: parent.height + 20 + MediaService.bassEnergy * 16
                            radius: 36
                            color: Qt.rgba(Theme.primary.r, Theme.primary.g, Theme.primary.b, 0.13 + MediaService.bassEnergy * 0.14)
                            Behavior on width { NumberAnimation { duration: 180; easing.type: Easing.OutCubic } }
                            Behavior on height { NumberAnimation { duration: 180; easing.type: Easing.OutCubic } }
                        }

                        Rectangle {
                            anchors.fill: parent
                            radius: 26
                            color: Theme.surfaceContainerHigh
                        }

                        RoundedImage {
                            id: ambArtImg
                            anchors.fill: parent
                            radius: 26
                            sourceWidth: 512
                            sourceHeight: 512
                            source: MediaService.artUrl
                        }

                        Text {
                            anchors.centerIn: parent
                            visible: ambArtImg.status !== Image.Ready
                            text: "󰝚"
                            font.family: Theme.fontIcon
                            font.pixelSize: 64
                            color: Theme.primary
                        }
                    }

                    // Track Metadata
                    ColumnLayout {
                        Layout.fillWidth: true
                        spacing: 4

                        Text {
                            Layout.fillWidth: true
                            horizontalAlignment: Text.AlignHCenter
                            text: MediaService.title
                            font.family: Theme.fontUi
                            font.pixelSize: 22
                            font.weight: Font.Bold
                            color: Theme.fgSurface
                            elide: Text.ElideRight
                        }

                        Text {
                            Layout.fillWidth: true
                            horizontalAlignment: Text.AlignHCenter
                            text: MediaService.artist || MediaService.playerName
                            font.family: Theme.fontUi
                            font.pixelSize: 14
                            font.weight: Font.Medium
                            color: Theme.fgSurfaceVariant
                            elide: Text.ElideRight
                        }
                    }

                    // Interactive Seek Bar
                    ColumnLayout {
                        Layout.fillWidth: true
                        spacing: 6

                        Item {
                            Layout.fillWidth: true
                            implicitHeight: 16

                            Rectangle {
                                anchors.verticalCenter: parent.verticalCenter
                                width: parent.width
                                height: 5
                                radius: 2.5
                                color: Qt.rgba(Theme.fgSurface.r, Theme.fgSurface.g, Theme.fgSurface.b, 0.16)

                                Rectangle {
                                    width: MediaService.length > 0 ? parent.width * Math.max(0, Math.min(1, MediaService.smoothPosition / MediaService.length)) : 0
                                    height: parent.height
                                    radius: 2.5
                                    color: Theme.primary
                                }
                            }

                            MouseArea {
                                anchors.fill: parent
                                enabled: MediaService.canSeek && MediaService.length > 0
                                cursorShape: enabled ? Qt.PointingHandCursor : Qt.ArrowCursor
                                onClicked: mouse => {
                                    const frac = Math.max(0, Math.min(1, mouse.x / Math.max(1, width)));
                                    MediaService.seekTo(frac * MediaService.length);
                                }
                            }
                        }

                        RowLayout {
                            Layout.fillWidth: true
                            Text { text: MediaService.formatTime(MediaService.smoothPosition); font.family: Theme.fontMono; font.pixelSize: 11; color: Theme.fgSurfaceVariant }
                            Item { Layout.fillWidth: true }
                            Text { text: MediaService.formatTime(MediaService.length); font.family: Theme.fontMono; font.pixelSize: 11; color: Theme.fgSurfaceVariant }
                        }
                    }

                    // Transport Controls
                    RowLayout {
                        Layout.alignment: Qt.AlignHCenter
                        spacing: 16

                        Rectangle {
                            implicitWidth: 44; implicitHeight: 44; radius: 22
                            color: prevM.containsMouse ? Theme.tonalHigh : Qt.rgba(Theme.surfaceContainerHigh.r, Theme.surfaceContainerHigh.g, Theme.surfaceContainerHigh.b, 0.65)
                            Text { anchors.centerIn: parent; text: "󰒮"; font.family: Theme.fontIcon; font.pixelSize: 20; color: Theme.fgSurface }
                            MouseArea { id: prevM; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: MediaService.previous() }
                        }

                        Rectangle {
                            implicitWidth: 60; implicitHeight: 60; radius: 30
                            color: Theme.primary
                            scale: playM.pressed ? 0.92 : (playM.containsMouse ? 1.06 : 1.0)
                            Behavior on scale { NumberAnimation { duration: 120; easing.type: Easing.OutCubic } }
                            Text { anchors.centerIn: parent; text: MediaService.isPlaying ? "󰏤" : "󰐊"; font.family: Theme.fontIcon; font.pixelSize: 26; color: Theme.contrastInk(Theme.primary) }
                            MouseArea { id: playM; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: MediaService.playPause() }
                        }

                        Rectangle {
                            implicitWidth: 44; implicitHeight: 44; radius: 22
                            color: nextM.containsMouse ? Theme.tonalHigh : Qt.rgba(Theme.surfaceContainerHigh.r, Theme.surfaceContainerHigh.g, Theme.surfaceContainerHigh.b, 0.65)
                            Text { anchors.centerIn: parent; text: "󰒭"; font.family: Theme.fontIcon; font.pixelSize: 20; color: Theme.fgSurface }
                            MouseArea { id: nextM; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: MediaService.next() }
                        }
                    }

                    // Smooth 16-bar Cava Visualizer (fixed-height wrapper so ColumnLayout height NEVER jumps!)
                    Item {
                        Layout.alignment: Qt.AlignHCenter
                        implicitWidth: musicCavaRow.implicitWidth
                        implicitHeight: 38
                        Layout.preferredHeight: 38

                        Row {
                            id: musicCavaRow
                            anchors.centerIn: parent
                            height: 36
                            spacing: 5

                            Repeater {
                                model: 16
                                delegate: Rectangle {
                                    required property int index
                                    readonly property real level: (MediaService.bars && index < MediaService.bars.length) ? (MediaService.bars[index] / 100.0) : 0.0
                                    anchors.bottom: parent.bottom
                                    width: 6
                                    height: Math.max(5, Math.round(5 + level * 30))
                                    radius: 3
                                    color: index % 3 === 0 ? Theme.primary : (index % 3 === 1 ? Theme.tertiary : Theme.secondary)
                                    opacity: MediaService.isPlaying ? (0.45 + level * 0.55) : 0.25
                                    Behavior on height { NumberAnimation { duration: 65; easing.type: Easing.OutQuad } }
                                }
                            }
                        }
                    }
                }

                // Right Stage: Full Remaining Width (~58% of screen) for Synced Karaoke Lyrics
                Item {
                    id: rightStage
                    visible: MediaService.hasPlayer
                    anchors.left: leftDeck.right
                    anchors.leftMargin: Math.max(56, Math.round(parent.width * 0.06))
                    anchors.right: parent.right
                    anchors.top: parent.top
                    anchors.bottom: parent.bottom
                    clip: false

                    // Synced Lyrics View (prev + active KaraokeLine + next 2 lines, clickable to seek!)
                    Column {
                        id: lyricsCol
                        visible: ambWin.hasSyncedLyrics
                        anchors.verticalCenter: parent.verticalCenter
                        width: rightStage.width
                        spacing: 24

                        readonly property int curIdx: MediaService.currentLyricIndex
                        readonly property var lines: MediaService.lyricsLines

                        function lineTextAt(idx) {
                            return (idx >= 0 && idx < lines.length && lines[idx]) ? String(lines[idx].text || "") : "";
                        }

                        function seekLine(idx) {
                            if (MediaService.canSeek && idx >= 0 && idx < lines.length && lines[idx]) {
                                MediaService.seekTo(lines[idx].time);
                            }
                        }

                        // Previous line -2
                        Text {
                            width: lyricsCol.width
                            visible: lyricsCol.lineTextAt(lyricsCol.curIdx - 2).length > 0
                            text: lyricsCol.lineTextAt(lyricsCol.curIdx - 2)
                            font.family: Theme.fontUi
                            font.pixelSize: 20
                            font.weight: Font.Medium
                            color: Theme.fgSurfaceVariant
                            opacity: 0.22
                            wrapMode: Text.WordWrap
                            MouseArea {
                                anchors.fill: parent
                                cursorShape: MediaService.canSeek ? Qt.PointingHandCursor : Qt.ArrowCursor
                                onClicked: lyricsCol.seekLine(lyricsCol.curIdx - 2)
                            }
                        }

                        // Previous line -1
                        Text {
                            width: lyricsCol.width
                            visible: lyricsCol.lineTextAt(lyricsCol.curIdx - 1).length > 0
                            text: lyricsCol.lineTextAt(lyricsCol.curIdx - 1)
                            font.family: Theme.fontUi
                            font.pixelSize: 23
                            font.weight: Font.Medium
                            color: Theme.fgSurfaceVariant
                            opacity: 0.38
                            wrapMode: Text.WordWrap
                            MouseArea {
                                anchors.fill: parent
                                cursorShape: MediaService.canSeek ? Qt.PointingHandCursor : Qt.ArrowCursor
                                onClicked: lyricsCol.seekLine(lyricsCol.curIdx - 1)
                            }
                        }

                        // Active Karaoke Sweep Line (with optional Apple Music Sing single-pass bloom)
                        KaraokeLine {
                            width: lyricsCol.width
                            maxWidth: lyricsCol.width
                            singleLine: false
                            pixelSize: 36
                            text: lyricsCol.lineTextAt(lyricsCol.curIdx) || (MediaService.isPlaying ? "♪  ♪  ♪" : MediaService.title)
                            progress: MediaService.currentLineProgress
                            activeColor: Theme.primary
                            dimColor: Theme.fgSurface
                            glowEnabled: ShellState.lyricsGlow
                            glowStrength: 0.92
                        }

                        // Next line +1
                        Text {
                            width: lyricsCol.width
                            visible: lyricsCol.lineTextAt(lyricsCol.curIdx + 1).length > 0
                            text: lyricsCol.lineTextAt(lyricsCol.curIdx + 1)
                            font.family: Theme.fontUi
                            font.pixelSize: 24
                            font.weight: Font.DemiBold
                            color: Theme.fgSurface
                            opacity: 0.50
                            wrapMode: Text.WordWrap
                            MouseArea {
                                anchors.fill: parent
                                cursorShape: MediaService.canSeek ? Qt.PointingHandCursor : Qt.ArrowCursor
                                onClicked: lyricsCol.seekLine(lyricsCol.curIdx + 1)
                            }
                        }

                        // Next line +2
                        Text {
                            width: lyricsCol.width
                            visible: lyricsCol.lineTextAt(lyricsCol.curIdx + 2).length > 0
                            text: lyricsCol.lineTextAt(lyricsCol.curIdx + 2)
                            font.family: Theme.fontUi
                            font.pixelSize: 21
                            font.weight: Font.Medium
                            color: Theme.fgSurfaceVariant
                            opacity: 0.28
                            wrapMode: Text.WordWrap
                            MouseArea {
                                anchors.fill: parent
                                cursorShape: MediaService.canSeek ? Qt.PointingHandCursor : Qt.ArrowCursor
                                onClicked: lyricsCol.seekLine(lyricsCol.curIdx + 2)
                            }
                        }
                    }

                    // Fallback Hero Clock + Weather on right when track has no synced lyrics
                    ColumnLayout {
                        visible: !ambWin.hasSyncedLyrics
                        anchors.centerIn: parent
                        spacing: 12

                        RowLayout {
                            Layout.alignment: Qt.AlignHCenter
                            spacing: 6
                            Text {
                                text: Qt.formatDateTime(ambClock.date, ShellState.use12hClock ? "hh" : "HH")
                                font.family: Theme.fontUi
                                font.pixelSize: 124
                                font.weight: Font.Bold
                                color: Theme.fgSurface
                            }
                            Text {
                                text: ":"
                                font.family: Theme.fontUi
                                font.pixelSize: 108
                                font.weight: Font.Bold
                                color: Theme.primary
                                Layout.bottomMargin: 10
                            }
                            Text {
                                text: Qt.formatDateTime(ambClock.date, "mm")
                                font.family: Theme.fontUi
                                font.pixelSize: 124
                                font.weight: Font.Light
                                color: Theme.fgSurface
                            }
                        }

                        Text {
                            Layout.alignment: Qt.AlignHCenter
                            text: ambWin.formattedDate + (WeatherService.loaded ? ("  ·  " + WeatherService.icon + " " + WeatherService.tempC + "°C") : "")
                            font.family: Theme.fontUi
                            font.pixelSize: 18
                            font.weight: Font.Medium
                            color: Theme.fgSurfaceVariant
                        }

                        Text {
                            Layout.alignment: Qt.AlignHCenter
                            Layout.topMargin: 8
                            text: MediaService.lyricsLoading ? I18n.t("ambLyricsSearching") : I18n.t("ambNoLyrics")
                            font.family: Theme.fontMono
                            font.pixelSize: 11
                            color: Theme.fgSurfaceVariant
                            opacity: 0.65
                        }
                    }
                }
            }

            // ---------------------------------------------------------------------
            // LAYOUT 2: STANDBY HERO CLOCK (Pure Desk Display + Compact Media Strip)
            // ---------------------------------------------------------------------
            ColumnLayout {
                visible: ambWin.layoutMode === "clock"
                anchors.centerIn: parent
                spacing: 18

                // Date + Weather + Battery Meta Pill
                Rectangle {
                    Layout.alignment: Qt.AlignHCenter
                    implicitWidth: sbMetaRow.implicitWidth + 32
                    implicitHeight: 40
                    radius: 20
                    color: Qt.rgba(Theme.surfaceContainer.r, Theme.surfaceContainer.g, Theme.surfaceContainer.b, 0.72)

                    RowLayout {
                        id: sbMetaRow
                        anchors.centerIn: parent
                        spacing: 12

                        Text { text: ambWin.formattedDate; font.family: Theme.fontUi; font.pixelSize: 15; font.weight: Font.Medium; color: Theme.fgSurface }
                        Rectangle { visible: WeatherService.loaded; implicitWidth: 4; implicitHeight: 4; radius: 2; color: Theme.primary }
                        RowLayout {
                            visible: WeatherService.loaded
                            spacing: 5
                            Text { text: WeatherService.icon; font.family: Theme.fontIcon; font.pixelSize: 16; color: Theme.tertiary }
                            Text { text: WeatherService.tempC + "°C · " + WeatherService.description; font.family: Theme.fontUi; font.pixelSize: 14; font.weight: Font.Medium; color: Theme.fgSurfaceVariant }
                        }
                        Rectangle { visible: PowerService.hasBattery; implicitWidth: 4; implicitHeight: 4; radius: 2; color: Theme.primary }
                        RowLayout {
                            visible: PowerService.hasBattery
                            spacing: 4
                            Text { text: PowerService.batteryIcon; font.family: Theme.fontIcon; font.pixelSize: 15; color: Theme.primary }
                            Text { text: PowerService.batteryPercent + "%"; font.family: Theme.fontMono; font.pixelSize: 13; font.bold: true; color: Theme.fgSurface }
                        }
                    }
                }

                // Giant StandBy Clock
                RowLayout {
                    Layout.alignment: Qt.AlignHCenter
                    spacing: 10
                    readonly property int heroPx: Math.min(200, Math.max(132, Math.round(ambWin.height * 0.21)))

                    Text {
                        text: Qt.formatDateTime(ambClock.date, ShellState.use12hClock ? "hh" : "HH")
                        font.family: Theme.fontUi
                        font.pixelSize: parent.heroPx
                        font.weight: Font.Black
                        color: Theme.fgSurface
                    }

                    Text {
                        text: ":"
                        font.family: Theme.fontUi
                        font.pixelSize: Math.round(parent.heroPx * 0.86)
                        font.weight: Font.Bold
                        color: Theme.primary
                        opacity: (ambClock.date.getSeconds() % 2 === 0) ? 1.0 : 0.45
                        Behavior on opacity { NumberAnimation { duration: 280 } }
                        Layout.bottomMargin: 16
                    }

                    Text {
                        text: Qt.formatDateTime(ambClock.date, "mm")
                        font.family: Theme.fontUi
                        font.pixelSize: parent.heroPx
                        font.weight: Font.Light
                        color: Theme.fgSurface
                    }
                }

                // Compact Frosted Now-Playing Strip (when media is active)
                Rectangle {
                    visible: MediaService.hasPlayer
                    Layout.alignment: Qt.AlignHCenter
                    Layout.topMargin: 10
                    implicitWidth: Math.min(540, Math.max(360, sbMediaRow.implicitWidth + 30))
                    implicitHeight: 68
                    radius: 34
                    color: Qt.rgba(Theme.surfaceContainer.r, Theme.surfaceContainer.g, Theme.surfaceContainer.b, 0.78)

                    RowLayout {
                        id: sbMediaRow
                        anchors.fill: parent
                        anchors.leftMargin: 12
                        anchors.rightMargin: 14
                        spacing: 12

                        RoundedImage {
                            implicitWidth: 46; implicitHeight: 46; radius: 23
                            sourceWidth: 128; sourceHeight: 128
                            source: MediaService.artUrl
                        }

                        ColumnLayout {
                            Layout.fillWidth: true
                            spacing: 1
                            Text { Layout.fillWidth: true; text: MediaService.title; font.family: Theme.fontUi; font.pixelSize: 13; font.weight: Font.Bold; color: Theme.fgSurface; elide: Text.ElideRight }
                            Text {
                                Layout.fillWidth: true
                                text: (ambWin.hasSyncedLyrics && MediaService.currentLyricLine.length > 0) ? MediaService.currentLyricLine : (MediaService.artist || MediaService.playerName)
                                font.family: Theme.fontUi
                                font.pixelSize: 11
                                color: (ambWin.hasSyncedLyrics && MediaService.currentLyricLine.length > 0) ? Theme.primary : Theme.fgSurfaceVariant
                                elide: Text.ElideRight
                            }
                        }

                        RowLayout {
                            spacing: 6
                            Rectangle {
                                implicitWidth: 32; implicitHeight: 32; radius: 16; color: "transparent"
                                Text { anchors.centerIn: parent; text: "󰒮"; font.family: Theme.fontIcon; font.pixelSize: 16; color: Theme.fgSurface }
                                MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: MediaService.previous() }
                            }
                            Rectangle {
                                implicitWidth: 40; implicitHeight: 40; radius: 20; color: Theme.primary
                                Text { anchors.centerIn: parent; text: MediaService.isPlaying ? "󰏤" : "󰐊"; font.family: Theme.fontIcon; font.pixelSize: 18; color: Theme.contrastInk(Theme.primary) }
                                MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: MediaService.playPause() }
                            }
                            Rectangle {
                                implicitWidth: 32; implicitHeight: 32; radius: 16; color: "transparent"
                                Text { anchors.centerIn: parent; text: "󰒭"; font.family: Theme.fontIcon; font.pixelSize: 16; color: Theme.fgSurface }
                                MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: MediaService.next() }
                            }
                        }
                    }
                }
            }

            // ---------------------------------------------------------------------
            // LAYOUT 3: VINYL ART + KARAOKE SUBTITLE + WAVE (Minimal Showcase Mode)
            // ---------------------------------------------------------------------
            ColumnLayout {
                visible: ambWin.layoutMode === "vinyl"
                anchors.centerIn: parent
                width: Math.min(760, parent.width)
                spacing: 22

                // Spinning Vinyl Disc with Centered Album Art
                Item {
                    Layout.alignment: Qt.AlignHCenter
                    readonly property int discSz: Math.min(340, Math.max(230, Math.round(mainStage.height * 0.46)))
                    implicitWidth: discSz
                    implicitHeight: discSz

                    // Bass-reactive glow ring
                    Rectangle {
                        anchors.centerIn: parent
                        width: parent.width + 26 + MediaService.bassEnergy * 28
                        height: parent.height + 26 + MediaService.bassEnergy * 28
                        radius: width / 2
                        color: Qt.rgba(Theme.primary.r, Theme.primary.g, Theme.primary.b, 0.14 + MediaService.bassEnergy * 0.18)
                        Behavior on width { NumberAnimation { duration: 110 } }
                        Behavior on height { NumberAnimation { duration: 110 } }
                    }

                    // Rotating vinyl platter
                    Item {
                        anchors.fill: parent
                        rotation: ambWin.vinylAngle

                        Rectangle {
                            anchors.fill: parent
                            radius: width / 2
                            color: "#111114"
                            border.width: 2
                            border.color: Qt.rgba(Theme.fgSurface.r, Theme.fgSurface.g, Theme.fgSurface.b, 0.14)
                        }

                        // Subtle vinyl groove rings
                        Repeater {
                            model: [0.88, 0.78, 0.68]
                            delegate: Rectangle {
                                required property real modelData
                                anchors.centerIn: parent
                                width: parent.width * modelData
                                height: parent.height * modelData
                                radius: width / 2
                                color: "transparent"
                                border.width: 1
                                border.color: Qt.rgba(1, 1, 1, 0.06)
                            }
                        }

                        RoundedImage {
                            id: vinylArtImg
                            anchors.centerIn: parent
                            width: Math.round(parent.width * 0.62)
                            height: Math.round(parent.height * 0.62)
                            radius: width / 2
                            sourceWidth: 420
                            sourceHeight: 420
                            source: MediaService.artUrl
                        }

                        // Center spindle hole
                        Rectangle {
                            anchors.centerIn: parent
                            width: 20; height: 20; radius: 10
                            color: Theme.surface
                            border.width: 2
                            border.color: Theme.primary
                        }
                    }

                    // Click disc to play/pause
                    MouseArea {
                        anchors.fill: parent
                        cursorShape: Qt.PointingHandCursor
                        onClicked: MediaService.playPause()
                    }
                }

                ColumnLayout {
                    Layout.fillWidth: true
                    spacing: 4
                    Text {
                        Layout.fillWidth: true
                        horizontalAlignment: Text.AlignHCenter
                        text: MediaService.hasPlayer ? MediaService.title : Qt.formatDateTime(ambClock.date, ShellState.use12hClock ? "hh:mm" : "HH:mm")
                        font.family: Theme.fontUi
                        font.pixelSize: 28
                        font.weight: Font.Bold
                        color: Theme.fgSurface
                        elide: Text.ElideRight
                    }
                    Text {
                        Layout.fillWidth: true
                        horizontalAlignment: Text.AlignHCenter
                        text: MediaService.hasPlayer ? (MediaService.artist || MediaService.playerName) : ambWin.formattedDate
                        font.family: Theme.fontUi
                        font.pixelSize: 15
                        color: Theme.fgSurfaceVariant
                        elide: Text.ElideRight
                    }
                }

                // Single-line centered Karaoke Subtitle
                Item {
                    visible: ambWin.hasSyncedLyrics && MediaService.currentLyricLine.length > 0
                    Layout.fillWidth: true
                    implicitHeight: 36

                    KaraokeLine {
                        anchors.centerIn: parent
                        singleLine: true
                        maxWidth: parent.width
                        pixelSize: 22
                        text: MediaService.currentLyricLine
                        progress: MediaService.currentLineProgress
                        activeColor: Theme.primary
                        dimColor: Theme.fgSurface
                        glowEnabled: ShellState.lyricsGlow
                        glowStrength: 0.80
                    }
                }

                // Wide 16-bar symmetric Cava Wave (fixed-height wrapper so vinyl disc NEVER shifts!)
                Item {
                    visible: MediaService.hasPlayer
                    Layout.alignment: Qt.AlignHCenter
                    implicitWidth: vinylCavaRow.implicitWidth
                    implicitHeight: 46
                    Layout.preferredHeight: 46

                    Row {
                        id: vinylCavaRow
                        anchors.centerIn: parent
                        height: 44
                        spacing: 7

                        Repeater {
                            model: 16
                            delegate: Rectangle {
                                required property int index
                                readonly property real level: (MediaService.bars && index < MediaService.bars.length) ? (MediaService.bars[index] / 100.0) : 0.0
                                anchors.verticalCenter: parent.verticalCenter
                                width: 7
                                height: Math.max(6, Math.round(6 + level * 38))
                                radius: 3.5
                                color: index % 2 === 0 ? Theme.primary : Theme.tertiary
                                opacity: MediaService.isPlaying ? (0.40 + level * 0.60) : 0.22
                                Behavior on height { NumberAnimation { duration: 65; easing.type: Easing.OutQuad } }
                            }
                        }
                    }
                }
            }
        }

        // 6. Subtle bottom keyboard shortcut legend (primary monitor, fades with top HUD)
        Text {
            visible: ambWin.isPrimary
            anchors.horizontalCenter: parent.horizontalCenter
            anchors.bottom: parent.bottom
            anchors.bottomMargin: 20
            text: I18n.t("ambShortcutsHint")
            font.family: Theme.fontMono
            font.pixelSize: 11
            color: Theme.fgSurfaceVariant
            opacity: ambWin.shown ? (ambWin.chromeActive ? 0.72 : 0.0) : 0.0
            Behavior on opacity { NumberAnimation { duration: 280 } }
        }
    }
}
