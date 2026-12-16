import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Wayland
import "../services"

PanelWindow {
    id: popup

    // Dynamic Island: 3 tabs (Media + Cava | Calendar + Weather | Focus Pomodoro + Todo)
    WlrLayershell.namespace: "quickshell-glass-media"
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.keyboardFocus: WlrKeyboardFocus.OnDemand
    exclusionMode: ExclusionMode.Ignore

    readonly property bool barTop:      ShellState.barPosition === "top"
    readonly property bool barBottom:   ShellState.barPosition === "bottom"
    readonly property bool barLeft:     ShellState.barPosition === "left"
    readonly property bool barRight:    ShellState.barPosition === "right"
    readonly property bool barVertical: barLeft || barRight
    readonly property int  vertW:       Math.max(44, Math.min(56, (ShellState.barHeight || 42) + 4))
    readonly property int  horizGap:    (ShellState.barStyle === "pills" && ShellState.barCenterMode === "island")
        ? 10
        : (ShellState.barHeight + (ShellState.barStyle === "attached" ? 8 : 16))
    readonly property int  vertGap:     vertW + (ShellState.barStyle === "attached" ? 8 : 18)

    anchors {
        top: barTop
        bottom: barBottom
        left: barLeft
        right: barRight
    }

    margins {
        top: barTop ? horizGap : 0
        bottom: barBottom ? horizGap : 0
        left: barLeft ? vertGap : 0
        right: barRight ? vertGap : 0
    }

    property int activeTab: ShellState.mediaTab >= 0 ? ShellState.mediaTab : (MediaService.hasPlayer ? 0 : 1) // 0 = Media, 1 = Calendar, 2 = Focus
    property bool showLyrics: false
    property int calYear: new Date().getFullYear()
    property int calMonth: new Date().getMonth() // 0..11

    readonly property var monthNames: I18n.months

    readonly property var calendarCells: {
        const y = calYear;
        const m = calMonth;
        const today = new Date();
        const isThisMonth = (today.getFullYear() === y && today.getMonth() === m);
        const todayDate = today.getDate();

        const firstDay = new Date(y, m, 1);
        // Monday = 0 .. Sunday = 6
        const startOffset = (firstDay.getDay() + 6) % 7;
        const daysInMonth = new Date(y, m + 1, 0).getDate();
        const daysInPrev = new Date(y, m, 0).getDate();

        const cells = [];
        for (let i = startOffset - 1; i >= 0; i--) {
            cells.push({ day: daysInPrev - i, inMonth: false, isToday: false });
        }
        for (let d = 1; d <= daysInMonth; d++) {
            cells.push({ day: d, inMonth: true, isToday: isThisMonth && d === todayDate });
        }
        while (cells.length < 42) {
            cells.push({ day: cells.length - startOffset - daysInMonth + 1, inMonth: false, isToday: false });
        }
        return cells;
    }

    function prevMonth() {
        if (calMonth === 0) { calMonth = 11; calYear -= 1; }
        else calMonth -= 1;
    }

    function nextMonth() {
        if (calMonth === 11) { calMonth = 0; calYear += 1; }
        else calMonth += 1;
    }

    function resetToday() {
        const now = new Date();
        calYear = now.getFullYear();
        calMonth = now.getMonth();
    }

    readonly property real cardWidth: 468
    readonly property real cardHeight: activeTab === 0 ? (showLyrics && MediaService.hasPlayer ? 436 : 264) : (activeTab === 1 ? 382 : 426)
    implicitWidth: Math.max(cardWidth, ShellState.centerPillWidth) + 24
    implicitHeight: 462
    color: "transparent"

    readonly property real winScreenX: barLeft
        ? vertGap
        : (barRight
            ? ((screen ? screen.width : 1920) - vertGap - popup.width)
            : Math.round(((screen ? screen.width : 1920) - popup.width) / 2))
    readonly property real winScreenY: barTop
        ? horizGap
        : (barBottom
            ? ((screen ? screen.height : 1080) - horizGap - popup.height)
            : Math.round(((screen ? screen.height : 1080) - popup.height) / 2))

    VitrumBackdrop {
        id: islandBackdrop
        screen: popup.screen
        active: popup.isExpanded || ShellState.mediaPopupVisible
        captureWindows: true
        refreshMs: 360
        regionX: popup.winScreenX - 44
        regionY: popup.winScreenY - 44
        regionW: popup.width + 88
        regionH: popup.height + 88
    }

    property bool isExpanded: false
    Component.onCompleted: Qt.callLater(() => { isExpanded = ShellState.mediaPopupOpen; })

    Connections {
        target: ShellState
        function onMediaPopupOpenChanged() {
            popup.isExpanded = ShellState.mediaPopupOpen;
            if (!ShellState.mediaPopupOpen) ShellState.mediaTab = -1;
        }
        function onMediaTabChanged() {
            if (ShellState.mediaTab >= 0) popup.activeTab = ShellState.mediaTab;
        }
    }

    SystemClock {
        id: clock
        precision: SystemClock.Minutes
    }

    FocusScope {
        anchors.fill: parent
        focus: true
        Keys.onEscapePressed: ShellState.closeAll()

        LiquidMorphSurface {
            id: island
            backdrop: islandBackdrop
            screenX: popup.winScreenX + x
            screenY: popup.winScreenY + y
            x: popup.barLeft ? 0 : (popup.barRight ? (parent.width - width) : Math.round((parent.width - width) / 2))
            y: popup.barTop ? 0 : (popup.barBottom ? (parent.height - height) : Math.round((parent.height - height) / 2))
            expanded: popup.isExpanded
            startWidth: popup.barVertical ? popup.vertW : ShellState.centerPillWidth
            startHeight: popup.barVertical ? 76 : ShellState.barHeight
            targetWidth: popup.cardWidth
            targetHeight: popup.cardHeight
            startRadius: Math.round((popup.barVertical ? popup.vertW : ShellState.barHeight) / 2)
            targetRadius: 26

            // Subtle album art ambient glow (Media tab only)
            RoundedImage {
                anchors.fill: parent
                radius: island.radius
                source: MediaService.artUrl
                imageOpacity: (popup.activeTab === 0 && MediaService.artUrl.length > 0)
                    ? (island.contentProgress * (Theme.isDark ? 0.14 : 0.10))
                    : 0.0
            }

            // Live 16-bar Cava visualizer along the bottom edge (Media tab)
            Row {
                anchors.left: parent.left
                anchors.right: parent.right
                anchors.bottom: parent.bottom
                anchors.leftMargin: 20
                anchors.rightMargin: 20
                anchors.bottomMargin: 8
                height: 36
                spacing: 4
                opacity: (popup.activeTab === 0 && MediaService.isPlaying) ? (island.contentProgress * 0.45) : 0.0

                Repeater {
                    model: 16

                    Item {
                        required property int index
                        width: (parent.width - 15 * 4) / 16
                        height: parent.height

                        Rectangle {
                            anchors.bottom: parent.bottom
                            anchors.left: parent.left
                            anchors.right: parent.right
                            readonly property real val: MediaService.bars[parent.index] ?? 0
                            height: Math.max(3, (val / 100.0) * parent.height)
                            radius: width / 2

                            gradient: Gradient {
                                GradientStop { position: 0.0; color: Theme.tertiary }
                                GradientStop { position: 1.0; color: Theme.primary }
                            }

                            Behavior on height { NumberAnimation { duration: 65; easing.type: Easing.OutQuad } }
                        }
                    }
                }
            }

            // Dynamic Island content
            Item {
                width: popup.cardWidth
                height: popup.cardHeight
                x: popup.barLeft ? 0 : (popup.barRight ? (parent.width - width) : Math.round((parent.width - width) / 2))
                y: popup.barTop ? 0 : (popup.barBottom ? (parent.height - height) : Math.round((parent.height - height) / 2))
                opacity: island.contentProgress
                scale: 0.94 + 0.06 * island.contentProgress
                transformOrigin: popup.barTop ? Item.Top : (popup.barBottom ? Item.Bottom : (popup.barLeft ? Item.Left : Item.Right))

                ColumnLayout {
                    anchors.fill: parent
                    anchors.leftMargin: 18
                    anchors.rightMargin: 18
                    anchors.topMargin: 12
                    anchors.bottomMargin: 16
                    spacing: 12

                    // TOP HEADER: Clock + Tab switcher [Media | Calendar] + Close
                    RowLayout {
                        Layout.fillWidth: true
                        spacing: 8

                        Text {
                            text: Qt.formatDateTime(clock.date, "HH:mm")
                            font.family: Theme.fontUi
                            font.pixelSize: 15
                            font.weight: Font.Bold
                            color: Theme.primary
                        }

                        Item { Layout.fillWidth: true }

                        // Island tab switcher
                        GlassPill {
                            implicitWidth: 282
                            implicitHeight: 30
                            cornerRadius: 15

                            RowLayout {
                                anchors.fill: parent
                                anchors.margins: 3
                                spacing: 3

                                Rectangle {
                                    Layout.fillWidth: true
                                    Layout.fillHeight: true
                                    radius: 12
                                    color: popup.activeTab === 0
                                        ? Qt.rgba(Theme.primaryContainer.r, Theme.primaryContainer.g, Theme.primaryContainer.b, 0.85)
                                        : "transparent"
                                    Behavior on color { ColorAnimation { duration: 150 } }

                                    RowLayout {
                                        anchors.centerIn: parent
                                        spacing: 4
                                        Text { text: "󰝚"; font.family: Theme.fontIcon; font.pixelSize: 12; color: popup.activeTab === 0 ? Theme.fgPrimaryContainer : Theme.fgSurfaceVariant }
                                        Text { text: I18n.t("mediaTab"); font.family: Theme.fontUi; font.pixelSize: 11; font.weight: popup.activeTab === 0 ? Font.DemiBold : Font.Normal; color: popup.activeTab === 0 ? Theme.fgPrimaryContainer : Theme.fgSurfaceVariant }
                                    }

                                    MouseArea {
                                        anchors.fill: parent
                                        cursorShape: Qt.PointingHandCursor
                                        onClicked: popup.activeTab = 0
                                    }
                                }

                                Rectangle {
                                    Layout.fillWidth: true
                                    Layout.fillHeight: true
                                    radius: 12
                                    color: popup.activeTab === 1
                                        ? Qt.rgba(Theme.primaryContainer.r, Theme.primaryContainer.g, Theme.primaryContainer.b, 0.85)
                                        : "transparent"
                                    Behavior on color { ColorAnimation { duration: 150 } }

                                    RowLayout {
                                        anchors.centerIn: parent
                                        spacing: 4
                                        Text { text: "󰃭"; font.family: Theme.fontIcon; font.pixelSize: 12; color: popup.activeTab === 1 ? Theme.fgPrimaryContainer : Theme.fgSurfaceVariant }
                                        Text { text: I18n.t("calendarTab"); font.family: Theme.fontUi; font.pixelSize: 11; font.weight: popup.activeTab === 1 ? Font.DemiBold : Font.Normal; color: popup.activeTab === 1 ? Theme.fgPrimaryContainer : Theme.fgSurfaceVariant }
                                    }

                                    MouseArea {
                                        anchors.fill: parent
                                        cursorShape: Qt.PointingHandCursor
                                        onClicked: popup.activeTab = 1
                                    }
                                }

                                Rectangle {
                                    Layout.fillWidth: true
                                    Layout.fillHeight: true
                                    radius: 12
                                    color: popup.activeTab === 2
                                        ? Qt.rgba(Theme.primaryContainer.r, Theme.primaryContainer.g, Theme.primaryContainer.b, 0.85)
                                        : "transparent"
                                    Behavior on color { ColorAnimation { duration: 150 } }

                                    RowLayout {
                                        anchors.centerIn: parent
                                        spacing: 4
                                        Text { text: "󱎫"; font.family: Theme.fontIcon; font.pixelSize: 12; color: popup.activeTab === 2 ? Theme.fgPrimaryContainer : Theme.fgSurfaceVariant }
                                        Text {
                                            text: FocusService.pendingCount > 0 ? (I18n.t("focusTab") + " (" + FocusService.pendingCount + ")") : I18n.t("focusTab")
                                            font.family: Theme.fontUi
                                            font.pixelSize: 11
                                            font.weight: popup.activeTab === 2 ? Font.DemiBold : Font.Normal
                                            color: popup.activeTab === 2 ? Theme.fgPrimaryContainer : Theme.fgSurfaceVariant
                                        }
                                    }

                                    MouseArea {
                                        anchors.fill: parent
                                        cursorShape: Qt.PointingHandCursor
                                        onClicked: popup.activeTab = 2
                                    }
                                }
                            }
                        }

                        GlassPill {
                            implicitWidth: 28
                            implicitHeight: 28
                            cornerRadius: 14
                            interactive: true

                            Text {
                                anchors.centerIn: parent
                                text: "󰅖"
                                font.family: Theme.fontIcon
                                font.pixelSize: 12
                                color: Theme.fgSurface
                            }

                            MouseArea {
                                anchors.fill: parent
                                cursorShape: Qt.PointingHandCursor
                                onClicked: ShellState.closeAll()
                            }
                        }
                    }

                    Rectangle {
                        Layout.fillWidth: true
                        height: 1
                        color: Theme.glassBorder
                        opacity: 0.45
                    }

                    // ==========================================
                    // TAB 0: MEDIA + CAVA
                    // ==========================================
                    ColumnLayout {
                        visible: popup.activeTab === 0
                        Layout.fillWidth: true
                        Layout.fillHeight: true
                        spacing: 12

                        RowLayout {
                            Layout.fillWidth: true
                            spacing: 16

                            Item {
                                implicitWidth: 94
                                implicitHeight: 94

                                Rectangle {
                                    anchors.fill: parent
                                    radius: 20
                                    color: Qt.rgba(Theme.primaryContainer.r, Theme.primaryContainer.g, Theme.primaryContainer.b, 0.45)
                                    border.width: 1
                                    border.color: MediaService.isPlaying
                                        ? Qt.rgba(Theme.primary.r, Theme.primary.g, Theme.primary.b, 0.80)
                                        : Theme.glassBorder
                                }

                                RoundedImage {
                                    id: coverImg
                                    anchors.fill: parent
                                    anchors.margins: 1
                                    radius: 19
                                    source: MediaService.artUrl
                                }

                                Text {
                                    anchors.centerIn: parent
                                    text: "󰝚"
                                    font.family: Theme.fontIcon
                                    font.pixelSize: 34
                                    color: Theme.primary
                                    visible: coverImg.status !== Image.Ready
                                }
                            }

                            ColumnLayout {
                                Layout.fillWidth: true
                                spacing: 4

                                RowLayout {
                                    Layout.fillWidth: true
                                    spacing: 6

                                    GlassPill {
                                        implicitWidth: playerLabel.implicitWidth + 16
                                        implicitHeight: 22
                                        cornerRadius: 11
                                        interactive: MediaService.players.length > 1
                                        active: MediaService.isPlaying

                                        Text {
                                            id: playerLabel
                                            anchors.centerIn: parent
                                            text: MediaService.hasPlayer
                                                ? (MediaService.playerName + (MediaService.players.length > 1 ? " • " + MediaService.players.length : ""))
                                                : I18n.t("noPlayer")
                                            font.family: Theme.fontMono
                                            font.pixelSize: 10
                                            font.bold: true
                                            color: MediaService.isPlaying ? Theme.fgPrimaryContainer : Theme.fgSurfaceVariant
                                        }

                                        MouseArea {
                                            anchors.fill: parent
                                            enabled: MediaService.players.length > 1
                                            cursorShape: Qt.PointingHandCursor
                                            onClicked: MediaService.cyclePlayer()
                                        }
                                    }

                                    // Synced Lyrics toggle pill
                                    GlassPill {
                                        visible: MediaService.hasPlayer
                                        implicitWidth: lyrBtnLbl.implicitWidth + 16
                                        implicitHeight: 22
                                        cornerRadius: 11
                                        interactive: true
                                        active: popup.showLyrics

                                        Text {
                                            id: lyrBtnLbl
                                            anchors.centerIn: parent
                                            text: I18n.t("lyricsBtn")
                                            font.family: Theme.fontMono
                                            font.pixelSize: 10
                                            font.bold: popup.showLyrics || MediaService.lyricsFound
                                            color: popup.showLyrics ? Theme.fgPrimaryContainer : (MediaService.lyricsFound ? Theme.primary : Theme.fgSurfaceVariant)
                                        }

                                        MouseArea {
                                            anchors.fill: parent
                                            cursorShape: Qt.PointingHandCursor
                                            onClicked: popup.showLyrics = !popup.showLyrics
                                        }
                                    }

                                    Item { Layout.fillWidth: true }
                                }

                                Text {
                                    Layout.fillWidth: true
                                    text: MediaService.hasPlayer ? MediaService.title : I18n.t("nothingPlaying")
                                    font.family: Theme.fontUi
                                    font.pixelSize: 16
                                    font.weight: Font.Bold
                                    color: Theme.fgSurface
                                    elide: Text.ElideRight
                                }

                                Text {
                                    Layout.fillWidth: true
                                    text: MediaService.hasPlayer
                                        ? (MediaService.artist || MediaService.album || I18n.t("mprisPlayer"))
                                        : I18n.t("startMediaHint")
                                    font.family: Theme.fontUi
                                    font.pixelSize: 12
                                    color: Theme.fgSurfaceVariant
                                    elide: Text.ElideRight
                                }

                                RowLayout {
                                    Layout.topMargin: 6
                                    spacing: 10

                                    GlassPill {
                                        implicitWidth: 34
                                        implicitHeight: 34
                                        cornerRadius: 17
                                        interactive: MediaService.canGoPrevious

                                        Text {
                                            anchors.centerIn: parent
                                            text: "󰒮"
                                            font.family: Theme.fontIcon
                                            font.pixelSize: 17
                                            color: MediaService.canGoPrevious ? Theme.fgSurface : Theme.outline
                                        }

                                        MouseArea {
                                            anchors.fill: parent
                                            enabled: MediaService.canGoPrevious
                                            cursorShape: Qt.PointingHandCursor
                                            onClicked: MediaService.previous()
                                        }
                                    }

                                    Rectangle {
                                        implicitWidth: 54
                                        implicitHeight: 34
                                        radius: MediaService.isPlaying ? 13 : 17
                                        color: MediaService.hasPlayer ? Theme.primary : Theme.surfaceContainerHigh
                                        Behavior on radius { NumberAnimation { duration: 200; easing.type: Easing.OutBack } }
                                        Behavior on color { ColorAnimation { duration: 200 } }

                                        Text {
                                            anchors.centerIn: parent
                                            text: MediaService.isPlaying ? "󰏤" : "󰐊"
                                            font.family: Theme.fontIcon
                                            font.pixelSize: 20
                                            color: MediaService.hasPlayer ? Theme.fgPrimary : Theme.fgSurfaceVariant
                                        }

                                        MouseArea {
                                            anchors.fill: parent
                                            enabled: MediaService.hasPlayer
                                            cursorShape: Qt.PointingHandCursor
                                            onClicked: MediaService.playPause()
                                        }
                                    }

                                    GlassPill {
                                        implicitWidth: 34
                                        implicitHeight: 34
                                        cornerRadius: 17
                                        interactive: MediaService.canGoNext

                                        Text {
                                            anchors.centerIn: parent
                                            text: "󰒭"
                                            font.family: Theme.fontIcon
                                            font.pixelSize: 17
                                            color: MediaService.canGoNext ? Theme.fgSurface : Theme.outline
                                        }

                                        MouseArea {
                                            anchors.fill: parent
                                            enabled: MediaService.canGoNext
                                            cursorShape: Qt.PointingHandCursor
                                            onClicked: MediaService.next()
                                        }
                                    }
                                }
                            }
                        }

                        ColumnLayout {
                            Layout.fillWidth: true
                            spacing: 4
                            visible: MediaService.hasPlayer

                            Item {
                                id: progressTrack
                                Layout.fillWidth: true
                                implicitHeight: 14

                                readonly property real ratio: MediaService.length > 0
                                    ? Math.min(1.0, Math.max(0.0, MediaService.currentPosition / MediaService.length))
                                    : 0.0

                                Rectangle {
                                    anchors.verticalCenter: parent.verticalCenter
                                    anchors.left: parent.left
                                    anchors.right: parent.right
                                    height: 5
                                    radius: 3
                                    color: Qt.rgba(Theme.fgSurfaceVariant.r, Theme.fgSurfaceVariant.g, Theme.fgSurfaceVariant.b, 0.25)

                                    Rectangle {
                                        anchors.left: parent.left
                                        anchors.top: parent.top
                                        anchors.bottom: parent.bottom
                                        width: parent.width * progressTrack.ratio
                                        radius: 3
                                        gradient: Gradient {
                                            orientation: Gradient.Horizontal
                                            GradientStop { position: 0.0; color: Theme.primary }
                                            GradientStop { position: 1.0; color: Theme.tertiary }
                                        }
                                        Behavior on width { NumberAnimation { duration: 250 } }
                                    }
                                }

                                MouseArea {
                                    anchors.fill: parent
                                    enabled: MediaService.canSeek && MediaService.length > 0
                                    cursorShape: Qt.PointingHandCursor
                                    onClicked: mouse => {
                                        const frac = Math.min(1.0, Math.max(0.0, mouse.x / width));
                                        MediaService.seekTo(frac * MediaService.length);
                                    }
                                }
                            }

                            RowLayout {
                                Layout.fillWidth: true

                                Text {
                                    text: MediaService.formatTime(MediaService.currentPosition)
                                    font.family: Theme.fontMono
                                    font.pixelSize: 10
                                    color: Theme.fgSurfaceVariant
                                }

                                Item { Layout.fillWidth: true }

                                Text {
                                    text: MediaService.length > 0 ? MediaService.formatTime(MediaService.length) : "LIVE"
                                    font.family: Theme.fontMono
                                    font.pixelSize: 10
                                    color: Theme.fgSurfaceVariant
                                }
                            }
                        }

                        // Expandable Synced Lyrics Viewer (Apple Music / LRCLIB style)
                        Rectangle {
                            visible: popup.showLyrics && MediaService.hasPlayer
                            Layout.fillWidth: true
                            Layout.fillHeight: true
                            radius: 16
                            color: Qt.rgba(Theme.surfaceContainerHigh.r, Theme.surfaceContainerHigh.g, Theme.surfaceContainerHigh.b, Theme.isDark ? 0.28 : 0.36)
                            border.width: 1
                            border.color: Qt.rgba(1, 1, 1, Theme.isDark ? 0.10 : 0.32)
                            clip: true

                            ListView {
                                id: lyricsView
                                anchors.fill: parent
                                anchors.leftMargin: 12
                                anchors.rightMargin: 12
                                anchors.topMargin: 10
                                anchors.bottomMargin: 10
                                spacing: 6
                                clip: true
                                boundsBehavior: Flickable.StopAtBounds
                                model: MediaService.lyricsLines
                                currentIndex: MediaService.lyricsSynced && MediaService.currentLyricIndex >= 0
                                    ? MediaService.currentLyricIndex
                                    : 0
                                highlightRangeMode: MediaService.lyricsSynced ? ListView.StrictlyEnforceRange : ListView.NoHighlightRange
                                preferredHighlightBegin: height * 0.36
                                preferredHighlightEnd: height * 0.56
                                highlightMoveDuration: 380

                                delegate: Rectangle {
                                    id: lyrRow
                                    required property var modelData
                                    required property int index

                                    readonly property bool isCurrent: MediaService.lyricsSynced && index === MediaService.currentLyricIndex
                                    readonly property bool isPast: MediaService.lyricsSynced && MediaService.currentLyricIndex >= 0 && index < MediaService.currentLyricIndex
                                    readonly property bool isBlank: !modelData.text || modelData.text.length === 0

                                    width: ListView.view.width
                                    implicitHeight: isBlank ? 20 : ((isCurrent ? activeKaraoke.implicitHeight : lyrTxt.implicitHeight) + 12)
                                    radius: 12
                                    color: isCurrent
                                        ? Qt.rgba(Theme.primaryContainer.r, Theme.primaryContainer.g, Theme.primaryContainer.b, 0.38)
                                        : (lyrM.containsMouse && modelData.time >= 0
                                            ? Qt.rgba(Theme.surfaceContainerHigh.r, Theme.surfaceContainerHigh.g, Theme.surfaceContainerHigh.b, 0.35)
                                            : "transparent")
                                    Behavior on color { ColorAnimation { duration: 220 } }

                                    // Word-by-word karaoke sweep on the active line
                                    KaraokeLine {
                                        id: activeKaraoke
                                        visible: lyrRow.isCurrent && !lyrRow.isBlank
                                        anchors.left: parent.left
                                        anchors.right: parent.right
                                        anchors.verticalCenter: parent.verticalCenter
                                        anchors.leftMargin: 12
                                        anchors.rightMargin: 12
                                        singleLine: false
                                        pixelSize: 14
                                        text: lyrRow.modelData.text
                                        progress: MediaService.currentLineProgress
                                        activeColor: Theme.primary
                                        dimColor: Theme.fgSurface
                                    }

                                    // Dimmed inactive / instrumental lines
                                    Text {
                                        id: lyrTxt
                                        visible: !lyrRow.isCurrent || lyrRow.isBlank
                                        anchors.left: parent.left
                                        anchors.right: parent.right
                                        anchors.verticalCenter: parent.verticalCenter
                                        anchors.leftMargin: 12
                                        anchors.rightMargin: 12
                                        text: lyrRow.isBlank ? "•  •  •" : lyrRow.modelData.text
                                        horizontalAlignment: lyrRow.isBlank ? Text.AlignHCenter : Text.AlignLeft
                                        wrapMode: Text.WordWrap
                                        font.family: Theme.fontUi
                                        font.pixelSize: 12
                                        font.weight: Font.Medium
                                        color: Theme.fgSurface
                                        opacity: lyrRow.isPast ? 0.34 : 0.68
                                        Behavior on opacity { NumberAnimation { duration: 240 } }
                                    }

                                    MouseArea {
                                        id: lyrM
                                        anchors.fill: parent
                                        hoverEnabled: true
                                        enabled: lyrRow.modelData.time >= 0 && MediaService.canSeek
                                        cursorShape: enabled ? Qt.PointingHandCursor : Qt.ArrowCursor
                                        onClicked: MediaService.seekTo(lyrRow.modelData.time)
                                    }
                                }
                            }

                            // Loading / Not Found status
                            ColumnLayout {
                                anchors.centerIn: parent
                                visible: MediaService.lyricsLoading || MediaService.lyricsLines.length === 0
                                spacing: 6

                                Text {
                                    Layout.alignment: Qt.AlignHCenter
                                    text: MediaService.lyricsLoading ? "󰑐" : "󰝚"
                                    font.family: Theme.fontIcon
                                    font.pixelSize: 22
                                    color: MediaService.lyricsLoading ? Theme.primary : Theme.outline
                                }
                                Text {
                                    Layout.alignment: Qt.AlignHCenter
                                    text: MediaService.lyricsLoading ? I18n.t("lyricsLoading") : I18n.t("lyricsNotFound")
                                    font.family: Theme.fontUi
                                    font.pixelSize: 12
                                    color: Theme.fgSurfaceVariant
                                }
                            }
                        }
                    }

                    // ==========================================
                    // TAB 1: CALENDAR + WEATHER
                    // ==========================================
                    ColumnLayout {
                        visible: popup.activeTab === 1
                        Layout.fillWidth: true
                        Layout.fillHeight: true
                        spacing: 10

                        // Month navigation
                        RowLayout {
                            Layout.fillWidth: true

                            GlassPill {
                                implicitWidth: 28
                                implicitHeight: 28
                                cornerRadius: 14
                                interactive: true
                                Text { anchors.centerIn: parent; text: "‹"; font.family: Theme.fontUi; font.pixelSize: 16; font.bold: true; color: Theme.fgSurface }
                                MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: popup.prevMonth() }
                            }

                            Text {
                                Layout.fillWidth: true
                                horizontalAlignment: Text.AlignHCenter
                                text: popup.monthNames[popup.calMonth] + " " + popup.calYear
                                font.family: Theme.fontUi
                                font.pixelSize: 14
                                font.weight: Font.Bold
                                color: Theme.fgSurface

                                MouseArea {
                                    anchors.fill: parent
                                    cursorShape: Qt.PointingHandCursor
                                    onClicked: popup.resetToday()
                                }
                            }

                            GlassPill {
                                implicitWidth: 28
                                implicitHeight: 28
                                cornerRadius: 14
                                interactive: true
                                Text { anchors.centerIn: parent; text: "›"; font.family: Theme.fontUi; font.pixelSize: 16; font.bold: true; color: Theme.fgSurface }
                                MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: popup.nextMonth() }
                            }
                        }

                        // Weekday headers
                        GridLayout {
                            Layout.fillWidth: true
                            columns: 7
                            columnSpacing: 4

                            Repeater {
                                model: I18n.weekdays
                                Text {
                                    required property string modelData
                                    Layout.fillWidth: true
                                    horizontalAlignment: Text.AlignHCenter
                                    text: modelData
                                    font.family: Theme.fontMono
                                    font.pixelSize: 11
                                    font.bold: true
                                    color: Theme.primary
                                }
                            }
                        }

                        // 42-day grid (6 weeks)
                        GridLayout {
                            Layout.fillWidth: true
                            columns: 7
                            rowSpacing: 3
                            columnSpacing: 4

                            Repeater {
                                model: popup.calendarCells

                                Rectangle {
                                    required property var modelData
                                    Layout.fillWidth: true
                                    implicitHeight: 26
                                    radius: 13
                                    color: modelData.isToday ? Theme.primary : "transparent"

                                    Text {
                                        anchors.centerIn: parent
                                        text: modelData.day
                                        font.family: Theme.fontMono
                                        font.pixelSize: 11
                                        font.bold: modelData.isToday
                                        color: modelData.isToday
                                            ? Theme.fgPrimary
                                            : (modelData.inMonth ? Theme.fgSurface : Theme.outline)
                                        opacity: modelData.inMonth ? 1.0 : 0.45
                                    }
                                }
                            }
                        }

                        // Weather strip (Open-Meteo, click to refresh)
                        Rectangle {
                            Layout.fillWidth: true
                            implicitHeight: 54
                            radius: 16
                            color: Qt.rgba(Theme.surfaceContainerHigh.r, Theme.surfaceContainerHigh.g, Theme.surfaceContainerHigh.b, Theme.isDark ? 0.28 : 0.36)
                            border.width: 1
                            border.color: Qt.rgba(1, 1, 1, Theme.isDark ? 0.12 : 0.35)

                            RowLayout {
                                anchors.fill: parent
                                anchors.leftMargin: 14
                                anchors.rightMargin: 14
                                spacing: 12

                                Text {
                                    text: WeatherService.icon
                                    font.family: Theme.fontIcon
                                    font.pixelSize: 26
                                    color: Theme.tertiary
                                }

                                ColumnLayout {
                                    Layout.fillWidth: true
                                    spacing: 1

                                    RowLayout {
                                        spacing: 6
                                        Text {
                                            text: WeatherService.tempC + "°C"
                                            font.family: Theme.fontUi
                                            font.pixelSize: 15
                                            font.weight: Font.Bold
                                            color: Theme.fgSurface
                                        }
                                        Text {
                                            visible: WeatherService.city.length > 0
                                            text: "• " + WeatherService.city
                                            font.family: Theme.fontUi
                                            font.pixelSize: 12
                                            color: Theme.primary
                                            elide: Text.ElideRight
                                            Layout.fillWidth: true
                                        }
                                    }

                                    Text {
                                        text: WeatherService.loaded
                                            ? (WeatherService.description + "  •  " + I18n.t("feelsLike") + " " + WeatherService.feelsLikeC + "°C  •  " + I18n.t("wind") + " " + WeatherService.windKmh + " km/h")
                                            : WeatherService.description
                                        font.family: Theme.fontUi
                                        font.pixelSize: 11
                                        color: Theme.fgSurfaceVariant
                                        elide: Text.ElideRight
                                        Layout.fillWidth: true
                                    }
                                }

                                Text {
                                    text: "󰑐"
                                    font.family: Theme.fontIcon
                                    font.pixelSize: 14
                                    color: Theme.fgSurfaceVariant
                                }
                            }

                            MouseArea {
                                anchors.fill: parent
                                cursorShape: Qt.PointingHandCursor
                                onClicked: WeatherService.refresh()
                            }
                        }
                    }

                    // ==========================================
                    // TAB 2: FOCUS (POMODORO TIMER + QUICK TODO)
                    // ==========================================
                    ColumnLayout {
                        visible: popup.activeTab === 2
                        Layout.fillWidth: true
                        Layout.fillHeight: true
                        spacing: 10

                        // Pomodoro card
                        Rectangle {
                            Layout.fillWidth: true
                            implicitHeight: 138
                            radius: 18
                            color: Qt.rgba(Theme.surfaceContainerHigh.r, Theme.surfaceContainerHigh.g, Theme.surfaceContainerHigh.b, Theme.isDark ? 0.28 : 0.36)
                            border.width: 1
                            border.color: FocusService.running
                                ? Qt.rgba(Theme.primary.r, Theme.primary.g, Theme.primary.b, 0.60)
                                : Qt.rgba(1, 1, 1, Theme.isDark ? 0.12 : 0.35)

                            ColumnLayout {
                                anchors.fill: parent
                                anchors.margins: 12
                                spacing: 8

                                // Mode pills + session dots
                                RowLayout {
                                    Layout.fillWidth: true
                                    spacing: 6

                                    Repeater {
                                        model: [
                                            { id: "focus", lbl: I18n.t("focusModeWork") + " 25m" },
                                            { id: "short", lbl: I18n.t("focusModeShort") + " 5m" },
                                            { id: "long",  lbl: I18n.t("focusModeLong") + " 15m" }
                                        ]

                                        Rectangle {
                                            required property var modelData
                                            readonly property bool sel: FocusService.phase === modelData.id
                                            implicitWidth: mLbl.implicitWidth + 14
                                            implicitHeight: 22
                                            radius: 11
                                            color: sel
                                                ? Qt.rgba(Theme.primaryContainer.r, Theme.primaryContainer.g, Theme.primaryContainer.b, 0.85)
                                                : Qt.rgba(Theme.surfaceContainer.r, Theme.surfaceContainer.g, Theme.surfaceContainer.b, 0.35)

                                            Text {
                                                id: mLbl
                                                anchors.centerIn: parent
                                                text: parent.modelData.lbl
                                                font.family: Theme.fontUi
                                                font.pixelSize: 10
                                                font.weight: parent.sel ? Font.DemiBold : Font.Normal
                                                color: parent.sel ? Theme.fgPrimaryContainer : Theme.fgSurfaceVariant
                                            }
                                            MouseArea {
                                                anchors.fill: parent
                                                cursorShape: Qt.PointingHandCursor
                                                onClicked: FocusService.setPhase(parent.modelData.id)
                                            }
                                        }
                                    }

                                    Item { Layout.fillWidth: true }

                                    // 4-session Pomodoro cycle indicator dots
                                    Row {
                                        spacing: 4
                                        Repeater {
                                            model: 4
                                            Rectangle {
                                                required property int index
                                                width: 7; height: 7; radius: 3.5
                                                color: (FocusService.completedSessions % 4) > index || (FocusService.completedSessions > 0 && FocusService.completedSessions % 4 === 0)
                                                    ? Theme.primary
                                                    : Qt.rgba(Theme.outline.r, Theme.outline.g, Theme.outline.b, 0.45)
                                            }
                                        }
                                    }
                                }

                                // Big countdown + Start/Pause/Reset/Skip controls
                                RowLayout {
                                    Layout.fillWidth: true
                                    spacing: 10

                                    Text {
                                        text: FocusService.formattedTime
                                        font.family: Theme.fontMono
                                        font.pixelSize: 36
                                        font.bold: true
                                        color: FocusService.phase === "focus" ? Theme.fgSurface : Theme.tertiary
                                    }

                                    Item { Layout.fillWidth: true }

                                    GlassPill {
                                        implicitWidth: 28; implicitHeight: 28; cornerRadius: 14; interactive: true
                                        Text { anchors.centerIn: parent; text: "-5"; font.family: Theme.fontMono; font.pixelSize: 10; color: Theme.fgSurfaceVariant }
                                        MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: FocusService.adjustMinutes(-5) }
                                    }

                                    GlassPill {
                                        implicitWidth: 28; implicitHeight: 28; cornerRadius: 14; interactive: true
                                        Text { anchors.centerIn: parent; text: "+5"; font.family: Theme.fontMono; font.pixelSize: 10; color: Theme.fgSurfaceVariant }
                                        MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: FocusService.adjustMinutes(5) }
                                    }

                                    Rectangle {
                                        implicitWidth: playTxt.implicitWidth + 24
                                        implicitHeight: 32
                                        radius: 16
                                        color: FocusService.running ? Theme.tertiary : Theme.primary
                                        Behavior on color { ColorAnimation { duration: 160 } }

                                        Text {
                                            id: playTxt
                                            anchors.centerIn: parent
                                            text: FocusService.running ? ("󰏤 " + I18n.t("focusPause")) : ("󰐊 " + I18n.t("focusStart"))
                                            font.family: Theme.fontUi
                                            font.pixelSize: 12
                                            font.weight: Font.Bold
                                            color: FocusService.running ? Theme.fgTertiary : Theme.fgPrimary
                                        }
                                        MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: FocusService.toggleRunning() }
                                    }

                                    GlassPill {
                                        implicitWidth: 30; implicitHeight: 30; cornerRadius: 15; interactive: true
                                        Text { anchors.centerIn: parent; text: "󰑐"; font.family: Theme.fontIcon; font.pixelSize: 14; color: Theme.fgSurface }
                                        MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: FocusService.resetTimer() }
                                    }

                                    GlassPill {
                                        implicitWidth: 30; implicitHeight: 30; cornerRadius: 15; interactive: true
                                        Text { anchors.centerIn: parent; text: "󰒭"; font.family: Theme.fontIcon; font.pixelSize: 14; color: Theme.fgSurfaceVariant }
                                        MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: FocusService.skipPhase() }
                                    }
                                }

                                // Smooth progress bar
                                Rectangle {
                                    Layout.fillWidth: true
                                    implicitHeight: 5
                                    radius: 2.5
                                    color: Qt.rgba(Theme.fgSurfaceVariant.r, Theme.fgSurfaceVariant.g, Theme.fgSurfaceVariant.b, 0.22)

                                    Rectangle {
                                        anchors.left: parent.left; anchors.top: parent.top; anchors.bottom: parent.bottom
                                        width: parent.width * FocusService.progress
                                        radius: 2.5
                                        gradient: Gradient {
                                            orientation: Gradient.Horizontal
                                            GradientStop { position: 0.0; color: Theme.primary }
                                            GradientStop { position: 1.0; color: Theme.tertiary }
                                        }
                                        Behavior on width { NumberAnimation { duration: 300 } }
                                    }
                                }
                            }
                        }

                        // Quick Todo add bar + clear done button
                        RowLayout {
                            Layout.fillWidth: true
                            spacing: 6

                            GlassPill {
                                Layout.fillWidth: true
                                implicitHeight: 34
                                cornerRadius: 17
                                active: todoInput.activeFocus

                                RowLayout {
                                    anchors.fill: parent
                                    anchors.leftMargin: 12; anchors.rightMargin: 10
                                    spacing: 8

                                    Text { text: "󰄬"; font.family: Theme.fontIcon; font.pixelSize: 14; color: Theme.primary }

                                    TextInput {
                                        id: todoInput
                                        Layout.fillWidth: true
                                        font.family: Theme.fontUi
                                        font.pixelSize: 12
                                        color: Theme.fgSurface
                                        selectionColor: Theme.primaryContainer
                                        selectedTextColor: Theme.fgPrimaryContainer
                                        clip: true

                                        Keys.onReturnPressed: {
                                            if (text.trim().length > 0) {
                                                FocusService.addTask(text);
                                                text = "";
                                            }
                                        }
                                        Keys.onEnterPressed: {
                                            if (text.trim().length > 0) {
                                                FocusService.addTask(text);
                                                text = "";
                                            }
                                        }
                                        Keys.onEscapePressed: {
                                            if (text.length > 0) text = "";
                                            else ShellState.closeAll();
                                        }

                                        Text {
                                            anchors.verticalCenter: parent.verticalCenter
                                            text: I18n.t("todoPlaceholder")
                                            font.family: Theme.fontUi
                                            font.pixelSize: 12
                                            color: Theme.fgSurfaceVariant
                                            opacity: 0.7
                                            visible: todoInput.text.length === 0
                                        }
                                    }
                                }
                            }

                            GlassPill {
                                visible: FocusService.tasks.length > FocusService.pendingCount
                                implicitWidth: clrDoneLbl.implicitWidth + 18
                                implicitHeight: 34
                                cornerRadius: 17
                                interactive: true

                                Text { id: clrDoneLbl; anchors.centerIn: parent; text: I18n.t("todoClearDone"); font.family: Theme.fontUi; font.pixelSize: 11; color: Theme.errorColor }
                                MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: FocusService.clearDoneTasks() }
                            }
                        }

                        // Scrollable Quick Todo checklist
                        ListView {
                            Layout.fillWidth: true
                            Layout.fillHeight: true
                            spacing: 5
                            clip: true
                            boundsBehavior: Flickable.StopAtBounds
                            model: FocusService.tasks

                            delegate: Rectangle {
                                id: todoRow
                                required property var modelData
                                width: ListView.view.width
                                height: 34
                                radius: 12
                                color: Qt.rgba(Theme.surfaceContainerHigh.r, Theme.surfaceContainerHigh.g, Theme.surfaceContainerHigh.b, modelData.done ? 0.14 : 0.28)
                                border.width: 1
                                border.color: Qt.rgba(1, 1, 1, modelData.done ? 0.06 : 0.14)

                                RowLayout {
                                    anchors.fill: parent
                                    anchors.leftMargin: 10; anchors.rightMargin: 10
                                    spacing: 8

                                    Rectangle {
                                        width: 18; height: 18; radius: 6
                                        color: todoRow.modelData.done ? Theme.primary : "transparent"
                                        border.width: 1.5
                                        border.color: todoRow.modelData.done ? Theme.primary : Theme.outline

                                        Text {
                                            visible: todoRow.modelData.done
                                            anchors.centerIn: parent
                                            text: "󰄬"
                                            font.family: Theme.fontIcon
                                            font.pixelSize: 11
                                            color: Theme.fgPrimary
                                        }

                                        MouseArea {
                                            anchors.fill: parent
                                            cursorShape: Qt.PointingHandCursor
                                            onClicked: FocusService.toggleTask(todoRow.modelData.id)
                                        }
                                    }

                                    Text {
                                        Layout.fillWidth: true
                                        text: todoRow.modelData.text
                                        font.family: Theme.fontUi
                                        font.pixelSize: 12
                                        font.strikeout: todoRow.modelData.done
                                        color: todoRow.modelData.done ? Theme.outline : Theme.fgSurface
                                        elide: Text.ElideRight

                                        MouseArea {
                                            anchors.fill: parent
                                            cursorShape: Qt.PointingHandCursor
                                            onClicked: FocusService.toggleTask(todoRow.modelData.id)
                                        }
                                    }

                                    Text {
                                        text: "󰅖"
                                        font.family: Theme.fontIcon
                                        font.pixelSize: 12
                                        color: Theme.fgSurfaceVariant
                                        MouseArea {
                                            anchors.fill: parent
                                            anchors.margins: -4
                                            cursorShape: Qt.PointingHandCursor
                                            onClicked: FocusService.removeTask(todoRow.modelData.id)
                                        }
                                    }
                                }
                            }

                            Text {
                                anchors.centerIn: parent
                                visible: FocusService.tasks.length === 0
                                text: I18n.t("todoEmpty")
                                font.family: Theme.fontUi
                                font.pixelSize: 12
                                color: Theme.fgSurfaceVariant
                            }
                        }
                    }
                }
            }
        }
    }
}
