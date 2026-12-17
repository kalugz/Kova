import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Wayland
import "../services"

PanelWindow {
    id: popup

    // Vitrum Dynamic Island — 3 gliding tabs (Media + Cava + Lyrics | Calendar + Weather | Focus Pomodoro + Todo)
    WlrLayershell.namespace: "quickshell-glass-media"
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.keyboardFocus: WlrKeyboardFocus.OnDemand
    exclusionMode: ExclusionMode.Ignore

    readonly property bool isSolid:     ShellState.glassMode === "solid"
    readonly property bool isLiquid:    ShellState.glassMode === "prism" || ShellState.glassMode === "optical"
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
        ? Qt.rgba(Theme.surfaceContainerLow.r, Theme.surfaceContainerLow.g, Theme.surfaceContainerLow.b, 0.90)
        : (isLiquid
            ? Qt.rgba(Theme.surfaceContainerLow.r, Theme.surfaceContainerLow.g, Theme.surfaceContainerLow.b, Theme.isDark ? 0.15 : 0.24)
            : Qt.rgba(Theme.surfaceContainerLow.r, Theme.surfaceContainerLow.g, Theme.surfaceContainerLow.b, Theme.isDark ? 0.38 : 0.48))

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

    readonly property bool isViewingCurrentMonth: {
        const now = new Date();
        return calYear === now.getFullYear() && calMonth === now.getMonth();
    }

    readonly property var monthNames: I18n.months

    readonly property var calendarCells: {
        const y = calYear;
        const m = calMonth;
        const today = new Date();
        const isThisMonth = (today.getFullYear() === y && today.getMonth() === m);
        const todayDate = today.getDate();

        const firstDay = new Date(y, m, 1);
        const startOffset = (firstDay.getDay() + 6) % 7; // Monday = 0 .. Sunday = 6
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

    readonly property bool hasQuickStrip: RecorderService.isRecording || NetworkService.btConnectedCount > 0
    readonly property real cardWidth: 476
    readonly property real cardHeight: (activeTab === 0 ? (showLyrics && MediaService.hasPlayer ? 444 : 282) : (activeTab === 1 ? 396 : 438)) + (hasQuickStrip ? 38 : 0)
    implicitWidth: Math.max(cardWidth, ShellState.centerPillWidth) + 24
    implicitHeight: Math.max(cardHeight + 24, 520)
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

    onActiveTabChanged: tabFadeAnim.restart()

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
                    ? (island.contentProgress * (popup.isLiquid ? (Theme.isDark ? 0.12 : 0.08) : (Theme.isDark ? 0.15 : 0.10)))
                    : 0.0
            }

            // Live 16-bar Cava visualizer along the bottom edge (Media tab)
            Row {
                anchors.left: parent.left
                anchors.right: parent.right
                anchors.bottom: parent.bottom
                anchors.leftMargin: 22
                anchors.rightMargin: 22
                anchors.bottomMargin: 8
                height: 34
                spacing: 4
                opacity: (popup.activeTab === 0 && MediaService.isPlaying) ? (island.contentProgress * 0.42) : 0.0
                Behavior on opacity { NumberAnimation { duration: 220 } }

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
                    anchors.leftMargin: 16
                    anchors.rightMargin: 16
                    anchors.topMargin: 13
                    anchors.bottomMargin: (popup.activeTab === 0 && !popup.showLyrics && MediaService.isPlaying) ? 28 : 15
                    spacing: 11

                    // ======================================================
                    // TOP HEADER: Clock Capsule + Gliding Segmented Tabs + Close
                    // ======================================================
                    RowLayout {
                        Layout.fillWidth: true
                        spacing: 8

                        Rectangle {
                            implicitWidth: clkTxt.implicitWidth + 18
                            implicitHeight: 34
                            radius: 13
                            color: popup.cardBg
                            border.width: 1
                            border.color: popup.cardBorder

                            Text {
                                id: clkTxt
                                anchors.centerIn: parent
                                text: Qt.formatDateTime(clock.date, ShellState.use12hClock ? "h:mm" : "HH:mm")
                                font.family: Theme.fontMono
                                font.pixelSize: 13
                                font.bold: true
                                color: Theme.primary
                            }
                        }

                        SegmentedControl {
                            Layout.fillWidth: true
                            compact: true
                            model: [
                                { id: 0, icon: "󰝚", label: I18n.t("mediaTab") },
                                { id: 1, icon: "󰃭", label: I18n.t("calendarTab") },
                                {
                                    id: 2,
                                    icon: "󱎫",
                                    label: FocusService.pendingCount > 0
                                        ? (I18n.t("focusTab") + " · " + FocusService.pendingCount)
                                        : I18n.t("focusTab")
                                }
                            ]
                            currentValue: popup.activeTab
                            onSelected: tabId => { popup.activeTab = tabId; }
                        }

                        Rectangle {
                            implicitWidth: 32
                            implicitHeight: 32
                            radius: 16
                            scale: clsBtnM.pressed ? 0.92 : 1.0
                            Behavior on scale { NumberAnimation { duration: 110 } }
                            color: clsBtnM.containsMouse
                                ? Qt.rgba(Theme.surfaceContainerHighest.r, Theme.surfaceContainerHighest.g, Theme.surfaceContainerHighest.b, popup.isSolid ? 0.94 : (popup.isLiquid ? 0.30 : 0.56))
                                : popup.cardBg
                            border.width: 1
                            border.color: popup.cardBorder

                            Text {
                                anchors.centerIn: parent
                                text: "󰅖"
                                font.family: Theme.fontIcon
                                font.pixelSize: 13
                                color: Theme.fgSurface
                            }

                            MouseArea {
                                id: clsBtnM
                                anchors.fill: parent
                                hoverEnabled: true
                                cursorShape: Qt.PointingHandCursor
                                onClicked: ShellState.closeAll()
                            }
                        }
                    }

                    // ======================================================
                    // QUICK STATUS STRIP: Active Screen Recording + Connected Bluetooth
                    // ======================================================
                    RowLayout {
                        visible: popup.hasQuickStrip
                        Layout.fillWidth: true
                        spacing: 7

                        // Active screen recording pill with pulsing live dot & 1-click Stop
                        Rectangle {
                            visible: RecorderService.isRecording
                            implicitWidth: islRecRow.implicitWidth + 20
                            implicitHeight: 30
                            radius: 13
                            color: Qt.rgba(Theme.errorColor.r, Theme.errorColor.g, Theme.errorColor.b, recStripM.containsMouse ? 0.34 : 0.22)
                            border.width: 1
                            border.color: Qt.rgba(Theme.errorColor.r, Theme.errorColor.g, Theme.errorColor.b, 0.65)

                            RowLayout {
                                id: islRecRow
                                anchors.centerIn: parent
                                spacing: 7

                                Rectangle {
                                    width: 7; height: 7; radius: 4
                                    color: Theme.errorColor
                                    SequentialAnimation on opacity {
                                        running: RecorderService.isRecording && popup.isExpanded
                                        loops: Animation.Infinite
                                        NumberAnimation { from: 1.0; to: 0.25; duration: 650; easing.type: Easing.InOutSine }
                                        NumberAnimation { from: 0.25; to: 1.0; duration: 650; easing.type: Easing.InOutSine }
                                    }
                                }

                                Text {
                                    text: "REC " + RecorderService.formattedTime + "  •  Stop"
                                    font.family: Theme.fontMono
                                    font.pixelSize: 10
                                    font.bold: true
                                    color: Theme.errorColor
                                }
                            }

                            MouseArea {
                                id: recStripM
                                anchors.fill: parent
                                hoverEnabled: true
                                cursorShape: Qt.PointingHandCursor
                                onClicked: RecorderService.stop()
                            }
                        }

                        // Connected Bluetooth quick-pill with live battery % (LMB = BT Settings, RMB = toggle BT)
                        Rectangle {
                            visible: NetworkService.btConnectedCount > 0
                            Layout.fillWidth: true
                            implicitHeight: 30
                            radius: 13
                            color: btStripM.containsMouse
                                ? Qt.rgba(Theme.surfaceContainerHighest.r, Theme.surfaceContainerHighest.g, Theme.surfaceContainerHighest.b, popup.isSolid ? 0.92 : (popup.isLiquid ? 0.24 : 0.48))
                                : popup.cardBg
                            border.width: 1
                            border.color: popup.cardBorder

                            RowLayout {
                                anchors.fill: parent
                                anchors.leftMargin: 9
                                anchors.rightMargin: 9
                                spacing: 7

                                Rectangle {
                                    implicitWidth: 20
                                    implicitHeight: 20
                                    radius: 6
                                    color: Qt.rgba(Theme.tertiary.r, Theme.tertiary.g, Theme.tertiary.b, 0.20)
                                    Text { anchors.centerIn: parent; text: "󰂱"; font.family: Theme.fontIcon; font.pixelSize: 12; color: Theme.tertiary }
                                }

                                Text {
                                    Layout.fillWidth: true
                                    text: NetworkService.btConnectedName
                                    font.family: Theme.fontUi
                                    font.pixelSize: 11
                                    font.weight: Font.Medium
                                    color: Theme.fgSurface
                                    elide: Text.ElideRight
                                }

                                Rectangle {
                                    visible: NetworkService.btConnectedBattery >= 0
                                    implicitWidth: btBatTxt.implicitWidth + 10
                                    implicitHeight: 19
                                    radius: 9
                                    color: NetworkService.btConnectedBattery <= 20
                                        ? Qt.rgba(Theme.errorColor.r, Theme.errorColor.g, Theme.errorColor.b, 0.22)
                                        : Qt.rgba(Theme.tertiary.r, Theme.tertiary.g, Theme.tertiary.b, 0.20)
                                    Text {
                                        id: btBatTxt
                                        anchors.centerIn: parent
                                        text: "󰁹 " + NetworkService.btConnectedBattery + "%"
                                        font.family: Theme.fontMono
                                        font.pixelSize: 10
                                        font.bold: true
                                        color: NetworkService.btConnectedBattery <= 20 ? Theme.errorColor : Theme.tertiary
                                    }
                                }
                            }

                            MouseArea {
                                id: btStripM
                                anchors.fill: parent
                                hoverEnabled: true
                                acceptedButtons: Qt.LeftButton | Qt.RightButton
                                cursorShape: Qt.PointingHandCursor
                                onClicked: mouse => {
                                    if (mouse.button === Qt.RightButton) NetworkService.toggleBluetooth();
                                    else ShellState.toggleSettings(7);
                                }
                            }
                        }
                    }

                    // ======================================================
                    // TAB CONTENT CONTAINER (smooth reveal fade)
                    // ======================================================
                    Item {
                        id: tabBodyHost
                        Layout.fillWidth: true
                        Layout.fillHeight: true

                        NumberAnimation {
                            id: tabFadeAnim
                            target: tabBodyHost
                            property: "opacity"
                            from: 0.45
                            to: 1.0
                            duration: ShellState.animMs(170)
                            easing.type: Easing.OutCubic
                        }

                        // ==================================================
                        // TAB 0: MEDIA + CAVA + SYNCED KARAOKE LYRICS
                        // ==================================================
                        ColumnLayout {
                            visible: popup.activeTab === 0
                            anchors.fill: parent
                            spacing: 12

                            RowLayout {
                                Layout.fillWidth: true
                                spacing: 15

                                // Framed Album Art (subtle Apple Music play/pause scale breath)
                                Item {
                                    implicitWidth: 96
                                    implicitHeight: 96
                                    scale: MediaService.isPlaying ? 1.0 : 0.95
                                    Behavior on scale { NumberAnimation { duration: ShellState.animMs(260); easing.type: Easing.OutBack; easing.overshoot: 0.45 } }

                                    Rectangle {
                                        anchors.fill: parent
                                        radius: 20
                                        color: Qt.rgba(Theme.primaryContainer.r, Theme.primaryContainer.g, Theme.primaryContainer.b, popup.isSolid ? 0.85 : 0.36)
                                        border.width: 1
                                        border.color: MediaService.isPlaying
                                            ? Qt.rgba(Theme.primary.r, Theme.primary.g, Theme.primary.b, 0.78)
                                            : popup.cardBorder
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

                                        // Active MPRIS Player Pill (click to cycle if multiple players)
                                        Rectangle {
                                            implicitWidth: playerLabel.implicitWidth + 16
                                            implicitHeight: 22
                                            radius: 11
                                            color: MediaService.isPlaying
                                                ? Qt.rgba(Theme.primaryContainer.r, Theme.primaryContainer.g, Theme.primaryContainer.b, popup.isLiquid ? 0.56 : 0.76)
                                                : popup.subPillBg
                                            border.width: 1
                                            border.color: MediaService.isPlaying
                                                ? Qt.rgba(Theme.primary.r, Theme.primary.g, Theme.primary.b, 0.55)
                                                : popup.cardBorder

                                            Text {
                                                id: playerLabel
                                                anchors.centerIn: parent
                                                text: MediaService.hasPlayer
                                                    ? (MediaService.playerName + (MediaService.players.length > 1 ? " · " + MediaService.players.length : ""))
                                                    : I18n.t("noPlayer")
                                                font.family: Theme.fontMono
                                                font.pixelSize: 10
                                                font.bold: true
                                                color: MediaService.isPlaying ? Theme.fgPrimaryContainer : Theme.fgSurfaceVariant
                                            }

                                            MouseArea {
                                                anchors.fill: parent
                                                enabled: MediaService.players.length > 1
                                                cursorShape: enabled ? Qt.PointingHandCursor : Qt.ArrowCursor
                                                onClicked: MediaService.cyclePlayer()
                                            }
                                        }

                                        // Synced Lyrics Toggle Pill
                                        Rectangle {
                                            visible: MediaService.hasPlayer
                                            implicitWidth: lyrBtnRow.implicitWidth + 14
                                            implicitHeight: 22
                                            radius: 11
                                            color: popup.showLyrics
                                                ? Qt.rgba(Theme.primaryContainer.r, Theme.primaryContainer.g, Theme.primaryContainer.b, popup.isLiquid ? 0.62 : 0.84)
                                                : (lyrBtnM.containsMouse ? Qt.rgba(Theme.surfaceContainerHighest.r, Theme.surfaceContainerHighest.g, Theme.surfaceContainerHighest.b, popup.isLiquid ? 0.28 : 0.55) : popup.subPillBg)
                                            border.width: 1
                                            border.color: popup.showLyrics
                                                ? Qt.rgba(Theme.primary.r, Theme.primary.g, Theme.primary.b, 0.65)
                                                : popup.cardBorder
                                            Behavior on color { ColorAnimation { duration: 140 } }

                                            RowLayout {
                                                id: lyrBtnRow
                                                anchors.centerIn: parent
                                                spacing: 5
                                                Rectangle {
                                                    visible: MediaService.lyricsFound
                                                    width: 5; height: 5; radius: 3
                                                    color: popup.showLyrics ? Theme.fgPrimaryContainer : Theme.primary
                                                }
                                                Text {
                                                    text: I18n.t("lyricsBtn")
                                                    font.family: Theme.fontMono
                                                    font.pixelSize: 10
                                                    font.bold: popup.showLyrics || MediaService.lyricsFound
                                                    color: popup.showLyrics ? Theme.fgPrimaryContainer : (MediaService.lyricsFound ? Theme.primary : Theme.fgSurfaceVariant)
                                                }
                                            }

                                            MouseArea {
                                                id: lyrBtnM
                                                anchors.fill: parent
                                                hoverEnabled: true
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

                                    // Transport controls (Prev | Morphing Play/Pause | Next)
                                    RowLayout {
                                        Layout.topMargin: 6
                                        spacing: 10

                                        Rectangle {
                                            implicitWidth: 34
                                            implicitHeight: 34
                                            radius: 17
                                            scale: prevM.pressed ? 0.90 : 1.0
                                            Behavior on scale { NumberAnimation { duration: 110 } }
                                            color: (MediaService.canGoPrevious && prevM.containsMouse)
                                                ? Qt.rgba(Theme.surfaceContainerHighest.r, Theme.surfaceContainerHighest.g, Theme.surfaceContainerHighest.b, popup.isLiquid ? 0.30 : 0.56)
                                                : popup.cardBg
                                            border.width: 1
                                            border.color: popup.cardBorder

                                            Text {
                                                anchors.centerIn: parent
                                                text: "󰒮"
                                                font.family: Theme.fontIcon
                                                font.pixelSize: 17
                                                color: MediaService.canGoPrevious ? Theme.fgSurface : Theme.outline
                                            }

                                            MouseArea {
                                                id: prevM
                                                anchors.fill: parent
                                                hoverEnabled: true
                                                enabled: MediaService.canGoPrevious
                                                cursorShape: Qt.PointingHandCursor
                                                onClicked: MediaService.previous()
                                            }
                                        }

                                        Rectangle {
                                            implicitWidth: 56
                                            implicitHeight: 34
                                            radius: MediaService.isPlaying ? 13 : 17
                                            scale: playM.pressed ? 0.93 : 1.0
                                            color: MediaService.hasPlayer ? Theme.primary : popup.cardBg
                                            Behavior on radius { NumberAnimation { duration: 200; easing.type: Easing.OutBack } }
                                            Behavior on scale { NumberAnimation { duration: 110 } }
                                            Behavior on color { ColorAnimation { duration: 200 } }

                                            Text {
                                                anchors.centerIn: parent
                                                text: MediaService.isPlaying ? "󰏤" : "󰐊"
                                                font.family: Theme.fontIcon
                                                font.pixelSize: 20
                                                color: MediaService.hasPlayer ? Theme.fgPrimary : Theme.fgSurfaceVariant
                                            }

                                            MouseArea {
                                                id: playM
                                                anchors.fill: parent
                                                enabled: MediaService.hasPlayer
                                                cursorShape: Qt.PointingHandCursor
                                                onClicked: MediaService.playPause()
                                            }
                                        }

                                        Rectangle {
                                            implicitWidth: 34
                                            implicitHeight: 34
                                            radius: 17
                                            scale: nextM.pressed ? 0.90 : 1.0
                                            Behavior on scale { NumberAnimation { duration: 110 } }
                                            color: (MediaService.canGoNext && nextM.containsMouse)
                                                ? Qt.rgba(Theme.surfaceContainerHighest.r, Theme.surfaceContainerHighest.g, Theme.surfaceContainerHighest.b, popup.isLiquid ? 0.30 : 0.56)
                                                : popup.cardBg
                                            border.width: 1
                                            border.color: popup.cardBorder

                                            Text {
                                                anchors.centerIn: parent
                                                text: "󰒭"
                                                font.family: Theme.fontIcon
                                                font.pixelSize: 17
                                                color: MediaService.canGoNext ? Theme.fgSurface : Theme.outline
                                            }

                                            MouseArea {
                                                id: nextM
                                                anchors.fill: parent
                                                hoverEnabled: true
                                                enabled: MediaService.canGoNext
                                                cursorShape: Qt.PointingHandCursor
                                                onClicked: MediaService.next()
                                            }
                                        }
                                    }
                                }
                            }

                            // Interactive Draggable Seek Scrubber + Timestamps
                            ColumnLayout {
                                Layout.fillWidth: true
                                spacing: 4
                                visible: MediaService.hasPlayer

                                Item {
                                    id: progressTrack
                                    Layout.fillWidth: true
                                    implicitHeight: 16

                                    readonly property real ratio: MediaService.length > 0
                                        ? Math.min(1.0, Math.max(0.0, MediaService.currentPosition / MediaService.length))
                                        : 0.0

                                    Rectangle {
                                        anchors.verticalCenter: parent.verticalCenter
                                        anchors.left: parent.left
                                        anchors.right: parent.right
                                        height: seekMouse.containsMouse || seekMouse.pressed ? 7 : 5
                                        radius: height / 2
                                        color: Qt.rgba(Theme.fgSurfaceVariant.r, Theme.fgSurfaceVariant.g, Theme.fgSurfaceVariant.b, 0.24)
                                        Behavior on height { NumberAnimation { duration: 130; easing.type: Easing.OutCubic } }

                                        Rectangle {
                                            anchors.left: parent.left
                                            anchors.top: parent.top
                                            anchors.bottom: parent.bottom
                                            width: parent.width * progressTrack.ratio
                                            radius: height / 2
                                            gradient: Gradient {
                                                orientation: Gradient.Horizontal
                                                GradientStop { position: 0.0; color: Theme.primary }
                                                GradientStop { position: 1.0; color: Theme.tertiary }
                                            }
                                            Behavior on width {
                                                enabled: !seekMouse.pressed
                                                NumberAnimation { duration: 220 }
                                            }
                                        }
                                    }

                                    // Floating scrubber knob on hover / drag
                                    Rectangle {
                                        anchors.verticalCenter: parent.verticalCenter
                                        x: Math.max(0, Math.min(parent.width - width, parent.width * progressTrack.ratio - width / 2))
                                        width: seekMouse.pressed ? 14 : (seekMouse.containsMouse ? 12 : 0)
                                        height: width
                                        radius: width / 2
                                        color: "#ffffff"
                                        border.width: width > 0 ? 1 : 0
                                        border.color: Theme.primary
                                        Behavior on width { NumberAnimation { duration: 140; easing.type: Easing.OutBack } }
                                    }

                                    MouseArea {
                                        id: seekMouse
                                        anchors.fill: parent
                                        hoverEnabled: true
                                        enabled: MediaService.canSeek && MediaService.length > 0
                                        cursorShape: enabled ? Qt.PointingHandCursor : Qt.ArrowCursor

                                        function seekAt(mx) {
                                            const frac = Math.min(1.0, Math.max(0.0, mx / Math.max(1, width)));
                                            MediaService.seekTo(frac * MediaService.length);
                                        }

                                        onPressed: mouse => seekAt(mouse.x)
                                        onPositionChanged: mouse => { if (pressed) seekAt(mouse.x); }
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

                            // Expandable Synced Lyrics Viewer (Apple Music / LRCLIB Karaoke)
                            Rectangle {
                                visible: popup.showLyrics && MediaService.hasPlayer
                                Layout.fillWidth: true
                                Layout.fillHeight: true
                                radius: 18
                                color: popup.cardBg
                                border.width: 1
                                border.color: popup.cardBorder
                                clip: true

                                Rectangle {
                                    visible: popup.isLiquid
                                    anchors.fill: parent
                                    radius: 18
                                    gradient: Gradient {
                                        GradientStop { position: 0.0; color: Qt.rgba(1, 1, 1, Theme.isDark ? 0.06 : 0.22) }
                                        GradientStop { position: 0.30; color: "transparent" }
                                    }
                                }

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
                                            ? Qt.rgba(Theme.primaryContainer.r, Theme.primaryContainer.g, Theme.primaryContainer.b, popup.isLiquid ? 0.34 : 0.44)
                                            : (lyrM.containsMouse && modelData.time >= 0
                                                ? Qt.rgba(Theme.surfaceContainerHigh.r, Theme.surfaceContainerHigh.g, Theme.surfaceContainerHigh.b, popup.isLiquid ? 0.20 : 0.36)
                                                : "transparent")
                                        Behavior on color { ColorAnimation { duration: 220 } }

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

                        // ==================================================
                        // TAB 1: CALENDAR + WEATHER BENTO VIEW
                        // ==================================================
                        ColumnLayout {
                            visible: popup.activeTab === 1
                            anchors.fill: parent
                            spacing: 10

                            // Grouped Calendar Card
                            Rectangle {
                                Layout.fillWidth: true
                                Layout.fillHeight: true
                                radius: 18
                                color: popup.cardBg
                                border.width: 1
                                border.color: popup.cardBorder

                                Rectangle {
                                    visible: popup.isLiquid
                                    anchors.fill: parent
                                    radius: 18
                                    gradient: Gradient {
                                        GradientStop { position: 0.0; color: Qt.rgba(1, 1, 1, Theme.isDark ? 0.06 : 0.22) }
                                        GradientStop { position: 0.30; color: "transparent" }
                                    }
                                }

                                ColumnLayout {
                                    anchors.fill: parent
                                    anchors.margins: 12
                                    spacing: 8

                                    // Month navigation + optional Today jump pill
                                    RowLayout {
                                        Layout.fillWidth: true
                                        spacing: 6

                                        Rectangle {
                                            implicitWidth: 28; implicitHeight: 28; radius: 14
                                            color: calPrevM.containsMouse
                                                ? Qt.rgba(Theme.surfaceContainerHighest.r, Theme.surfaceContainerHighest.g, Theme.surfaceContainerHighest.b, popup.isLiquid ? 0.28 : 0.56)
                                                : popup.subPillBg
                                            border.width: 1
                                            border.color: popup.cardBorder
                                            Text { anchors.centerIn: parent; text: "‹"; font.family: Theme.fontUi; font.pixelSize: 16; font.bold: true; color: Theme.fgSurface }
                                            MouseArea { id: calPrevM; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: popup.prevMonth() }
                                        }

                                        RowLayout {
                                            Layout.fillWidth: true
                                            spacing: 6

                                            Item { Layout.fillWidth: true }

                                            Text {
                                                text: popup.monthNames[popup.calMonth] + " " + popup.calYear
                                                font.family: Theme.fontUi
                                                font.pixelSize: 14
                                                font.weight: Font.Bold
                                                color: Theme.fgSurface
                                                MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: popup.resetToday() }
                                            }

                                            Rectangle {
                                                visible: !popup.isViewingCurrentMonth
                                                implicitWidth: tdJumpTxt.implicitWidth + 12
                                                implicitHeight: 20
                                                radius: 10
                                                color: Qt.rgba(Theme.primaryContainer.r, Theme.primaryContainer.g, Theme.primaryContainer.b, 0.72)
                                                border.width: 1
                                                border.color: Qt.rgba(Theme.primary.r, Theme.primary.g, Theme.primary.b, 0.50)
                                                Text { id: tdJumpTxt; anchors.centerIn: parent; text: I18n.t("calToday"); font.family: Theme.fontUi; font.pixelSize: 10; font.weight: Font.DemiBold; color: Theme.fgPrimaryContainer }
                                                MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: popup.resetToday() }
                                            }

                                            Item { Layout.fillWidth: true }
                                        }

                                        Rectangle {
                                            implicitWidth: 28; implicitHeight: 28; radius: 14
                                            color: calNextM.containsMouse
                                                ? Qt.rgba(Theme.surfaceContainerHighest.r, Theme.surfaceContainerHighest.g, Theme.surfaceContainerHighest.b, popup.isLiquid ? 0.28 : 0.56)
                                                : popup.subPillBg
                                            border.width: 1
                                            border.color: popup.cardBorder
                                            Text { anchors.centerIn: parent; text: "›"; font.family: Theme.fontUi; font.pixelSize: 16; font.bold: true; color: Theme.fgSurface }
                                            MouseArea { id: calNextM; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: popup.nextMonth() }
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
                                                font.pixelSize: 10
                                                font.bold: true
                                                color: Theme.primary
                                                opacity: 0.90
                                            }
                                        }
                                    }

                                    // 42-day grid (6 weeks) with hover wash & glowing Today capsule
                                    GridLayout {
                                        Layout.fillWidth: true
                                        Layout.fillHeight: true
                                        columns: 7
                                        rowSpacing: 3
                                        columnSpacing: 4

                                        Repeater {
                                            model: popup.calendarCells

                                            Rectangle {
                                                id: dayCell
                                                required property var modelData
                                                Layout.fillWidth: true
                                                implicitHeight: 26
                                                radius: 13
                                                color: modelData.isToday
                                                    ? Theme.primary
                                                    : (dayM.containsMouse && modelData.inMonth
                                                        ? Qt.rgba(Theme.primary.r, Theme.primary.g, Theme.primary.b, 0.16)
                                                        : "transparent")
                                                Behavior on color { ColorAnimation { duration: 120 } }

                                                Text {
                                                    anchors.centerIn: parent
                                                    text: dayCell.modelData.day
                                                    font.family: Theme.fontMono
                                                    font.pixelSize: 11
                                                    font.bold: dayCell.modelData.isToday
                                                    color: dayCell.modelData.isToday
                                                        ? Theme.fgPrimary
                                                        : (dayCell.modelData.inMonth ? Theme.fgSurface : Theme.outline)
                                                    opacity: dayCell.modelData.inMonth ? 1.0 : 0.42
                                                }

                                                MouseArea {
                                                    id: dayM
                                                    anchors.fill: parent
                                                    hoverEnabled: true
                                                }
                                            }
                                        }
                                    }
                                }
                            }

                            // Weather Bento Card (Open-Meteo, click to refresh)
                            Rectangle {
                                Layout.fillWidth: true
                                implicitHeight: 62
                                radius: 18
                                color: wxM.containsMouse
                                    ? Qt.rgba(Theme.surfaceContainerHighest.r, Theme.surfaceContainerHighest.g, Theme.surfaceContainerHighest.b, popup.isSolid ? 0.94 : (popup.isLiquid ? 0.20 : 0.44))
                                    : popup.cardBg
                                border.width: 1
                                border.color: popup.cardBorder
                                Behavior on color { ColorAnimation { duration: 140 } }

                                Rectangle {
                                    visible: popup.isLiquid
                                    anchors.fill: parent
                                    radius: 18
                                    gradient: Gradient {
                                        GradientStop { position: 0.0; color: Qt.rgba(1, 1, 1, Theme.isDark ? 0.07 : 0.24) }
                                        GradientStop { position: 0.45; color: "transparent" }
                                    }
                                }

                                RowLayout {
                                    anchors.fill: parent
                                    anchors.leftMargin: 12
                                    anchors.rightMargin: 12
                                    spacing: 12

                                    Rectangle {
                                        implicitWidth: 40
                                        implicitHeight: 40
                                        radius: 12
                                        color: Qt.rgba(Theme.tertiary.r, Theme.tertiary.g, Theme.tertiary.b, Theme.isDark ? 0.20 : 0.16)
                                        border.width: 1
                                        border.color: Qt.rgba(Theme.tertiary.r, Theme.tertiary.g, Theme.tertiary.b, 0.36)

                                        Text {
                                            anchors.centerIn: parent
                                            text: WeatherService.icon
                                            font.family: Theme.fontIcon
                                            font.pixelSize: 22
                                            color: Theme.tertiary
                                        }
                                    }

                                    ColumnLayout {
                                        Layout.fillWidth: true
                                        spacing: 2

                                        RowLayout {
                                            spacing: 7
                                            Text {
                                                text: WeatherService.tempC + "°C"
                                                font.family: Theme.fontUi
                                                font.pixelSize: 16
                                                font.weight: Font.Bold
                                                color: Theme.fgSurface
                                            }
                                            Rectangle {
                                                visible: WeatherService.city.length > 0
                                                implicitWidth: wxCityTxt.implicitWidth + 12
                                                implicitHeight: 20
                                                radius: 10
                                                color: Qt.rgba(Theme.primary.r, Theme.primary.g, Theme.primary.b, 0.16)
                                                Text {
                                                    id: wxCityTxt
                                                    anchors.centerIn: parent
                                                    text: WeatherService.city
                                                    font.family: Theme.fontUi
                                                    font.pixelSize: 11
                                                    font.weight: Font.Medium
                                                    color: Theme.primary
                                                }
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

                                    Rectangle {
                                        implicitWidth: 28
                                        implicitHeight: 28
                                        radius: 14
                                        color: popup.subPillBg
                                        border.width: 1
                                        border.color: popup.cardBorder
                                        Text {
                                            anchors.centerIn: parent
                                            text: "󰑐"
                                            font.family: Theme.fontIcon
                                            font.pixelSize: 13
                                            color: Theme.fgSurfaceVariant
                                        }
                                    }
                                }

                                MouseArea {
                                    id: wxM
                                    anchors.fill: parent
                                    hoverEnabled: true
                                    cursorShape: Qt.PointingHandCursor
                                    onClicked: WeatherService.refresh()
                                }
                            }
                        }

                        // ==================================================
                        // TAB 2: FOCUS (POMODORO TIMER + QUICK TODO)
                        // ==================================================
                        ColumnLayout {
                            visible: popup.activeTab === 2
                            anchors.fill: parent
                            spacing: 10

                            // Pomodoro Bento Card
                            Rectangle {
                                Layout.fillWidth: true
                                implicitHeight: 152
                                radius: 18
                                color: popup.cardBg
                                border.width: 1
                                border.color: FocusService.running
                                    ? Qt.rgba(Theme.primary.r, Theme.primary.g, Theme.primary.b, 0.65)
                                    : popup.cardBorder

                                Rectangle {
                                    visible: popup.isLiquid
                                    anchors.fill: parent
                                    radius: 18
                                    gradient: Gradient {
                                        GradientStop { position: 0.0; color: Qt.rgba(1, 1, 1, Theme.isDark ? 0.07 : 0.24) }
                                        GradientStop { position: 0.35; color: "transparent" }
                                    }
                                }

                                ColumnLayout {
                                    anchors.fill: parent
                                    anchors.margins: 12
                                    spacing: 10

                                    // Gliding Pomodoro phase selector + 4-session cycle dots
                                    RowLayout {
                                        Layout.fillWidth: true
                                        spacing: 8

                                        SegmentedControl {
                                            Layout.fillWidth: true
                                            compact: true
                                            model: [
                                                { id: "focus", label: I18n.t("focusModeWork") + " 25m" },
                                                { id: "short", label: I18n.t("focusModeShort") + " 5m" },
                                                { id: "long",  label: I18n.t("focusModeLong") + " 15m" }
                                            ]
                                            currentValue: FocusService.phase
                                            onSelected: ph => FocusService.setPhase(ph)
                                        }

                                        Row {
                                            spacing: 4
                                            Repeater {
                                                model: 4
                                                Rectangle {
                                                    required property int index
                                                    readonly property bool filled: (FocusService.completedSessions % 4) > index || (FocusService.completedSessions > 0 && FocusService.completedSessions % 4 === 0)
                                                    width: 7; height: 7; radius: 4
                                                    color: filled
                                                        ? Theme.primary
                                                        : Qt.rgba(Theme.outline.r, Theme.outline.g, Theme.outline.b, 0.42)
                                                }
                                            }
                                        }
                                    }

                                    // Countdown + Transport controls
                                    RowLayout {
                                        Layout.fillWidth: true
                                        spacing: 8

                                        Text {
                                            text: FocusService.formattedTime
                                            font.family: Theme.fontMono
                                            font.pixelSize: 36
                                            font.bold: true
                                            color: FocusService.phase === "focus" ? Theme.fgSurface : Theme.tertiary
                                        }

                                        Item { Layout.fillWidth: true }

                                        Rectangle {
                                            implicitWidth: 30; implicitHeight: 30; radius: 15
                                            color: adjMinM.containsMouse ? Qt.rgba(Theme.surfaceContainerHighest.r, Theme.surfaceContainerHighest.g, Theme.surfaceContainerHighest.b, popup.isLiquid ? 0.28 : 0.54) : popup.subPillBg
                                            border.width: 1; border.color: popup.cardBorder
                                            Text { anchors.centerIn: parent; text: "-5"; font.family: Theme.fontMono; font.pixelSize: 10; font.bold: true; color: Theme.fgSurfaceVariant }
                                            MouseArea { id: adjMinM; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: FocusService.adjustMinutes(-5) }
                                        }

                                        Rectangle {
                                            implicitWidth: 30; implicitHeight: 30; radius: 15
                                            color: adjPlusM.containsMouse ? Qt.rgba(Theme.surfaceContainerHighest.r, Theme.surfaceContainerHighest.g, Theme.surfaceContainerHighest.b, popup.isLiquid ? 0.28 : 0.54) : popup.subPillBg
                                            border.width: 1; border.color: popup.cardBorder
                                            Text { anchors.centerIn: parent; text: "+5"; font.family: Theme.fontMono; font.pixelSize: 10; font.bold: true; color: Theme.fgSurfaceVariant }
                                            MouseArea { id: adjPlusM; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: FocusService.adjustMinutes(5) }
                                        }

                                        Rectangle {
                                            implicitWidth: playTxt.implicitWidth + 24
                                            implicitHeight: 34
                                            radius: FocusService.running ? 13 : 17
                                            color: FocusService.running ? Theme.tertiary : Theme.primary
                                            Behavior on radius { NumberAnimation { duration: 180; easing.type: Easing.OutBack } }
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

                                        Rectangle {
                                            implicitWidth: 30; implicitHeight: 30; radius: 15
                                            color: rstFocM.containsMouse ? Qt.rgba(Theme.surfaceContainerHighest.r, Theme.surfaceContainerHighest.g, Theme.surfaceContainerHighest.b, popup.isLiquid ? 0.28 : 0.54) : popup.subPillBg
                                            border.width: 1; border.color: popup.cardBorder
                                            Text { anchors.centerIn: parent; text: "󰑐"; font.family: Theme.fontIcon; font.pixelSize: 14; color: Theme.fgSurface }
                                            MouseArea { id: rstFocM; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: FocusService.resetTimer() }
                                        }

                                        Rectangle {
                                            implicitWidth: 30; implicitHeight: 30; radius: 15
                                            color: skipFocM.containsMouse ? Qt.rgba(Theme.surfaceContainerHighest.r, Theme.surfaceContainerHighest.g, Theme.surfaceContainerHighest.b, popup.isLiquid ? 0.28 : 0.54) : popup.subPillBg
                                            border.width: 1; border.color: popup.cardBorder
                                            Text { anchors.centerIn: parent; text: "󰒭"; font.family: Theme.fontIcon; font.pixelSize: 14; color: Theme.fgSurfaceVariant }
                                            MouseArea { id: skipFocM; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: FocusService.skipPhase() }
                                        }
                                    }

                                    // Smooth progress bar
                                    Rectangle {
                                        Layout.fillWidth: true
                                        implicitHeight: 6
                                        radius: 3
                                        color: Qt.rgba(Theme.fgSurfaceVariant.r, Theme.fgSurfaceVariant.g, Theme.fgSurfaceVariant.b, 0.22)

                                        Rectangle {
                                            anchors.left: parent.left; anchors.top: parent.top; anchors.bottom: parent.bottom
                                            width: parent.width * FocusService.progress
                                            radius: 3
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

                            // Unified Recessed Quick Todo Input + Clear Done button
                            RowLayout {
                                Layout.fillWidth: true
                                spacing: 7

                                Rectangle {
                                    Layout.fillWidth: true
                                    implicitHeight: 36
                                    radius: 13
                                    color: popup.subPillBg
                                    border.width: 1
                                    border.color: todoInput.activeFocus ? Theme.primary : popup.cardBorder
                                    Behavior on border.color { ColorAnimation { duration: 140 } }

                                    RowLayout {
                                        anchors.fill: parent
                                        anchors.leftMargin: 11; anchors.rightMargin: 10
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
                                                opacity: 0.65
                                                visible: todoInput.text.length === 0
                                            }
                                        }
                                    }
                                }

                                Rectangle {
                                    visible: FocusService.tasks.length > FocusService.pendingCount
                                    implicitWidth: clrDoneLbl.implicitWidth + 18
                                    implicitHeight: 36
                                    radius: 13
                                    color: clrDoneM.containsMouse
                                        ? Qt.rgba(Theme.errorColor.r, Theme.errorColor.g, Theme.errorColor.b, 0.24)
                                        : popup.cardBg
                                    border.width: 1
                                    border.color: clrDoneM.containsMouse ? Qt.rgba(Theme.errorColor.r, Theme.errorColor.g, Theme.errorColor.b, 0.55) : popup.cardBorder

                                    Text { id: clrDoneLbl; anchors.centerIn: parent; text: I18n.t("todoClearDone"); font.family: Theme.fontUi; font.pixelSize: 11; font.weight: Font.Medium; color: Theme.errorColor }
                                    MouseArea { id: clrDoneM; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: FocusService.clearDoneTasks() }
                                }
                            }

                            // Scrollable Quick Todo Checklist
                            ListView {
                                Layout.fillWidth: true
                                Layout.fillHeight: true
                                spacing: 6
                                clip: true
                                boundsBehavior: Flickable.StopAtBounds
                                model: FocusService.tasks

                                delegate: Rectangle {
                                    id: todoRow
                                    required property var modelData
                                    width: ListView.view.width
                                    height: 36
                                    radius: 13
                                    color: todoRow.modelData.done
                                        ? Qt.rgba(Theme.surfaceContainerLow.r, Theme.surfaceContainerLow.g, Theme.surfaceContainerLow.b, popup.isSolid ? 0.68 : (popup.isLiquid ? 0.08 : 0.16))
                                        : popup.cardBg
                                    border.width: 1
                                    border.color: todoRow.modelData.done ? Qt.rgba(Theme.glassBorder.r, Theme.glassBorder.g, Theme.glassBorder.b, 0.20) : popup.cardBorder

                                    RowLayout {
                                        anchors.fill: parent
                                        anchors.leftMargin: 10; anchors.rightMargin: 10
                                        spacing: 9

                                        Rectangle {
                                            width: 18; height: 18; radius: 6
                                            color: todoRow.modelData.done ? Theme.primary : "transparent"
                                            border.width: 2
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
}
