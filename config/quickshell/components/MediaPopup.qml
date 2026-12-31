import QtQuick
import QtQuick.Layouts
import Quickshell
import "../services"

Item {
    id: popup

    // Kova Hub (Dynamic Island) — Unified Single-Surface M3 Expressive Drawer
    // Hosted inside Bar / VerticalBar for 0.0px seam + true live window blur in Frosted mode.
    required property var screen

    readonly property bool   barTop:        ShellState.barPosition === "top"
    readonly property bool   barBottom:     ShellState.barPosition === "bottom"
    readonly property bool   barLeft:       ShellState.barPosition === "left"
    readonly property bool   barRight:      ShellState.barPosition === "right"
    readonly property bool   barVertical:   barLeft || barRight
    readonly property int    barH:          Math.max(34, Math.min(48, ShellState.barHeight || 42))
    readonly property bool   isIslandBar:   ShellState.barStyle === "island"
    readonly property int    edgeBarH:      isIslandBar ? Math.max(32, Math.min(40, barH - 4)) : (ShellState.barStyle === "crown" ? Math.max(32, barH - 4) : barH)
    readonly property int    edgeBarW:      Math.max(44, Math.min(54, barH + 4))
    readonly property bool   isEdgeBar:     ShellState.barStyle === "crown" || ShellState.barStyle === "attached" || isIslandBar
    readonly property bool   isAttachedPop: isEdgeBar && (isIslandBar || ShellState.popupStyle !== "floating")
    readonly property bool   isHorizAttach: isAttachedPop && !barVertical
    readonly property bool   isVertAttach:  isAttachedPop && barVertical
    readonly property string attachEdgeStr: barTop ? "top" : (barBottom ? "bottom" : (barLeft ? "left" : "right"))
    readonly property int    horizGap:      isIslandBar
        ? 0
        : (isHorizAttach
            ? edgeBarH
            : ((ShellState.barStyle === "pills" && ShellState.barCenterModules.indexOf("island") >= 0)
                ? 10
                : (barH + (ShellState.barStyle === "attached" ? 8 : 16))))
    readonly property int    vertGap:       isVertAttach ? edgeBarW : (edgeBarW + (isEdgeBar ? 8 : 18))

    property int activeTab: ShellState.mediaTab >= 0 ? ShellState.mediaTab : (MediaService.hasPlayer ? 0 : 1)
    property bool showLyrics: false
    property int calYear: new Date().getFullYear()
    property int calMonth: new Date().getMonth()
    property var hoveredHoliday: null

    readonly property bool isViewingCurrentMonth: {
        const now = new Date();
        return calYear === now.getFullYear() && calMonth === now.getMonth();
    }

    readonly property var monthNames: I18n.months
    readonly property var monthHolidaysMap: CalendarService.holidaysForMonth(calYear, calMonth, ShellState.lang)
    readonly property var nextMonthHoliday: CalendarService.nextHolidayInMonth(calYear, calMonth, ShellState.lang)

    readonly property var calendarCells: {
        const y = calYear;
        const m = calMonth;
        const hols = monthHolidaysMap || {};
        const today = new Date();
        const isThisMonth = (today.getFullYear() === y && today.getMonth() === m);
        const todayDate = today.getDate();

        const firstDay = new Date(y, m, 1);
        const startOffset = (firstDay.getDay() + 6) % 7;
        const daysInMonth = new Date(y, m + 1, 0).getDate();
        const daysInPrev = new Date(y, m, 0).getDate();

        const cells = [];
        for (let i = startOffset - 1; i >= 0; i--) {
            cells.push({ day: daysInPrev - i, inMonth: false, isToday: false, holiday: null });
        }
        for (let d = 1; d <= daysInMonth; d++) {
            cells.push({ day: d, inMonth: true, isToday: isThisMonth && d === todayDate, holiday: hols[d] || null });
        }
        while (cells.length < 42) {
            cells.push({ day: cells.length - startOffset - daysInMonth + 1, inMonth: false, isToday: false, holiday: null });
        }
        return cells;
    }

    function prevMonth() {
        hoveredHoliday = null;
        if (calMonth === 0) { calMonth = 11; calYear -= 1; }
        else calMonth -= 1;
    }

    function nextMonth() {
        hoveredHoliday = null;
        if (calMonth === 11) { calMonth = 0; calYear += 1; }
        else calMonth += 1;
    }

    function resetToday() {
        hoveredHoliday = null;
        const now = new Date();
        calYear = now.getFullYear();
        calMonth = now.getMonth();
    }

    readonly property bool hasQuickStrip: RecorderService.isRecording || NetworkService.btConnectedCount > 0
    readonly property real cardWidth: activeTab === 3 ? 548 : 476
    readonly property real cardHeight: (activeTab === 0
        ? (showLyrics && MediaService.hasPlayer ? 444 : 280)
        : (activeTab === 1 ? 426 : (activeTab === 3 ? 496 : 436))) + (hasQuickStrip ? 38 : 0)
    readonly property Item hitTarget: island
    readonly property int  requiredWidth:  Math.ceil(vertGap + 568)
    readonly property int  requiredHeight: Math.ceil(horizGap + 564)

    property bool isExpanded: false
    property int prevTab: 0
    property real tabSlideDir: 1.0
    Component.onCompleted: Qt.callLater(() => { isExpanded = ShellState.mediaPopupOpen; prevTab = activeTab; })

    onActiveTabChanged: {
        hoveredHoliday = null;
        tabSlideDir = (activeTab >= prevTab) ? 1.0 : -1.0;
        prevTab = activeTab;
        tabFadeAnim.restart();
    }

    Connections {
        target: ShellState
        function onMediaPopupOpenChanged() {
            popup.isExpanded = ShellState.mediaPopupOpen;
            if (!ShellState.mediaPopupOpen) {
                popup.hoveredHoliday = null;
                ShellState.mediaTab = -1;
            }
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
            x: popup.barLeft ? popup.vertGap : (popup.barRight ? (parent.width - popup.vertGap - width) : Math.round((parent.width - width) / 2))
            y: popup.barTop ? popup.horizGap : (popup.barBottom ? (parent.height - popup.horizGap - height) : Math.round((parent.height - height) / 2))
            expanded: popup.isExpanded
            crownMode: popup.isAttachedPop
            forceCrown: popup.isIslandBar
            crownEdge: popup.attachEdgeStr
            crownWingR: 18
            crownAttachStart: false
            crownAttachEnd: false
            startWidth: popup.isVertAttach ? 14 : (popup.isHorizAttach ? (ShellState.centerPillWidth + 36) : (popup.barVertical ? popup.edgeBarW : ShellState.centerPillWidth))
            startHeight: popup.isVertAttach ? Math.min(popup.cardHeight + 36, 180) : (popup.isHorizAttach ? 14 : (popup.barVertical ? 76 : popup.barH))
            targetWidth: popup.cardWidth + (popup.isHorizAttach ? 36 : 0)
            targetHeight: popup.cardHeight + (popup.isVertAttach ? 36 : 0)
            startRadius: popup.isAttachedPop ? Theme.rLg : Math.round((popup.barVertical ? popup.edgeBarW : popup.barH) / 2)
            targetRadius: Theme.rXl

            // Inner body clip (keeps concave Crown wings unclipped while clipping expanding content)
            Item {
                anchors.fill: parent
                anchors.leftMargin: popup.isHorizAttach ? 18 : 0
                anchors.rightMargin: popup.isHorizAttach ? 18 : 0
                anchors.topMargin: popup.isVertAttach ? 18 : 0
                anchors.bottomMargin: popup.isVertAttach ? 18 : 0
                clip: true

                // Subtle album art ambient wash (Media tab only — flush with attached bezel edge)
                RoundedImage {
                    anchors.fill: parent
                    anchors.topMargin: (popup.isHorizAttach && popup.barTop) ? -island.radius : 0
                    anchors.bottomMargin: (popup.isHorizAttach && popup.barBottom) ? -island.radius : 0
                    radius: island.radius
                    source: MediaService.artUrl
                    imageOpacity: (popup.activeTab === 0 && MediaService.artUrl.length > 0)
                        ? (island.contentProgress * (Theme.isDark ? 0.13 : 0.08))
                        : 0.0
                }

                // Live 16-bar Cava visualizer along the bottom edge (Media tab — paused when hidden or Game Mode)
                Row {
                    visible: popup.activeTab === 0 && MediaService.isPlaying && !ShellState.gameMode && island.contentProgress > 0.01
                    anchors.left: parent.left
                    anchors.right: parent.right
                    anchors.bottom: parent.bottom
                    anchors.leftMargin: 22
                    anchors.rightMargin: 22
                    anchors.bottomMargin: 8
                    height: 32
                    spacing: 4
                    opacity: (popup.activeTab === 0 && MediaService.isPlaying) ? (island.contentProgress * 0.44) : 0.0
                    Behavior on opacity { NumberAnimation { duration: ShellState.animMs(160) } }

                    Repeater {
                        model: (popup.activeTab === 0 && MediaService.isPlaying && !ShellState.gameMode) ? 16 : 0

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
                                radius: Math.round(width / 2)
                                color: parent.index % 3 === 0 ? Theme.tertiary : Theme.primary
                                Behavior on height { NumberAnimation { duration: 60; easing.type: Easing.OutQuad } }
                            }
                        }
                    }
                }

                // Hub content
                Item {
                    width: popup.cardWidth
                    height: popup.cardHeight
                    x: popup.barLeft ? 0 : (popup.barRight ? (parent.width - width) : Math.round((parent.width - width) / 2))
                    y: popup.barTop ? 0 : (popup.barBottom ? (parent.height - height) : Math.round((parent.height - height) / 2))
                    opacity: island.contentProgress
                    scale: 0.96 + 0.04 * island.contentProgress
                    transformOrigin: popup.barTop ? Item.Top : (popup.barBottom ? Item.Bottom : (popup.barLeft ? Item.Left : Item.Right))

                    ColumnLayout {
                        anchors.fill: parent
                        anchors.leftMargin: Theme.padMd
                        anchors.rightMargin: Theme.padMd
                        anchors.topMargin: 12
                        anchors.bottomMargin: (popup.activeTab === 0 && !popup.showLyrics && MediaService.isPlaying) ? 26 : 14
                        spacing: 10

                        // ======================================================
                        // TOP HEADER: Two-Tone Clock Badge + Gliding Tabs + Close
                        // ======================================================
                        RowLayout {
                            Layout.fillWidth: true
                            spacing: 8

                            Rectangle {
                                implicitWidth: clkRow.implicitWidth + 16
                                implicitHeight: 32
                                radius: Theme.rSm
                                color: Theme.tonalMid

                                RowLayout {
                                    id: clkRow
                                    anchors.centerIn: parent
                                    spacing: 1
                                    Text {
                                        text: Qt.formatDateTime(clock.date, ShellState.use12hClock ? "h" : "HH")
                                        font.family: Theme.fontMono
                                        font.pixelSize: 13
                                        font.bold: true
                                        color: Theme.primary
                                    }
                                    Text {
                                        text: ":"
                                        font.family: Theme.fontMono
                                        font.pixelSize: 12
                                        font.bold: true
                                        color: Theme.outline
                                    }
                                    Text {
                                        text: Qt.formatDateTime(clock.date, "mm")
                                        font.family: Theme.fontMono
                                        font.pixelSize: 13
                                        font.weight: Font.Medium
                                        color: Theme.fgSurface
                                    }
                                }
                            }

                            SegmentedControl {
                                Layout.fillWidth: true
                                compact: true
                                model: [
                                    { id: 0, icon: "󰝚", label: I18n.t("mediaTab") },
                                    { id: 1, icon: "󰃭", label: I18n.t("calendarTab") },
                                    { id: 3, icon: "󰖕", label: I18n.t("weatherTab") },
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
                                scale: clsBtnM.pressed ? 0.90 : 1.0
                                Behavior on scale { NumberAnimation { duration: ShellState.animMs(90) } }
                                color: clsBtnM.containsMouse ? Theme.tonalHover : Theme.tonalMid
                                Behavior on color { ColorAnimation { duration: ShellState.animMs(110) } }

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
                        // QUICK STATUS STRIP: Active Recording + Connected BT
                        // ======================================================
                        RowLayout {
                            visible: popup.hasQuickStrip
                            Layout.fillWidth: true
                            spacing: 7

                            Rectangle {
                                visible: RecorderService.isRecording
                                implicitWidth: islRecRow.implicitWidth + 20
                                implicitHeight: 30
                                radius: Theme.rSm
                                color: Qt.rgba(Theme.errorColor.r, Theme.errorColor.g, Theme.errorColor.b, recStripM.containsMouse ? 0.30 : 0.18)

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
                                            NumberAnimation { from: 1.0; to: 0.25; duration: 600; easing.type: Easing.InOutSine }
                                            NumberAnimation { from: 0.25; to: 1.0; duration: 600; easing.type: Easing.InOutSine }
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

                            Rectangle {
                                visible: NetworkService.btConnectedCount > 0
                                Layout.fillWidth: true
                                implicitHeight: 30
                                radius: Theme.rSm
                                color: btStripM.containsMouse ? Theme.tonalHover : Theme.tonalLow
                                Behavior on color { ColorAnimation { duration: ShellState.animMs(100) } }

                                RowLayout {
                                    anchors.fill: parent
                                    anchors.leftMargin: 10
                                    anchors.rightMargin: 10
                                    spacing: 8

                                    Text {
                                        text: "󰂱"
                                        font.family: Theme.fontIcon
                                        font.pixelSize: 14
                                        color: Theme.tertiary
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
                                        implicitWidth: btBatRow.implicitWidth + 12
                                        implicitHeight: 20
                                        radius: 10
                                        color: NetworkService.btConnectedBattery <= 20
                                            ? Qt.rgba(Theme.errorColor.r, Theme.errorColor.g, Theme.errorColor.b, 0.20)
                                            : Qt.rgba(Theme.tertiary.r, Theme.tertiary.g, Theme.tertiary.b, 0.18)

                                        RowLayout {
                                            id: btBatRow
                                            anchors.centerIn: parent
                                            spacing: 3
                                            Text {
                                                text: "󰁹"
                                                font.family: Theme.fontIcon
                                                font.pixelSize: 10
                                                color: NetworkService.btConnectedBattery <= 20 ? Theme.errorColor : Theme.tertiary
                                            }
                                            Text {
                                                text: NetworkService.btConnectedBattery + "%"
                                                font.family: Theme.fontMono
                                                font.pixelSize: 10
                                                font.bold: true
                                                color: NetworkService.btConnectedBattery <= 20 ? Theme.errorColor : Theme.tertiary
                                            }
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
                        // TAB CONTENT CONTAINER (snappy directional slide)
                        // ======================================================
                        Item {
                            id: tabBodyHost
                            Layout.fillWidth: true
                            Layout.fillHeight: true
                            clip: true

                            transform: Translate { id: mediaSlideTx; x: 0 }

                            ParallelAnimation {
                                id: tabFadeAnim
                                NumberAnimation { target: tabBodyHost; property: "opacity"; from: 0.0; to: 1.0; duration: ShellState.animMs(130); easing.type: Easing.OutCubic }
                                NumberAnimation { target: mediaSlideTx; property: "x"; from: popup.tabSlideDir * 18; to: 0; duration: ShellState.animMs(190); easing.type: Easing.OutExpo }
                            }

                            // ==================================================
                            // TAB 0: MEDIA + CAVA + SYNCED KARAOKE LYRICS
                            // ==================================================
                            ColumnLayout {
                                visible: popup.activeTab === 0
                                anchors.fill: parent
                                spacing: 11

                                RowLayout {
                                    Layout.fillWidth: true
                                    spacing: 14

                                    // Album Art (clean borderless M3 frame, subtle play/pause scale)
                                    Item {
                                        implicitWidth: 94
                                        implicitHeight: 94
                                        scale: MediaService.isPlaying ? 1.0 : 0.94
                                        Behavior on scale { NumberAnimation { duration: ShellState.animMs(180); easing.type: Easing.OutCubic } }

                                        Rectangle {
                                            anchors.fill: parent
                                            radius: Theme.rLg
                                            color: MediaService.isPlaying
                                                ? Qt.rgba(Theme.primary.r, Theme.primary.g, Theme.primary.b, 0.22)
                                                : Theme.tonalMid
                                        }

                                        RoundedImage {
                                            id: coverImg
                                            anchors.fill: parent
                                            radius: Theme.rLg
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

                                            // Active MPRIS Player badge (click to cycle)
                                            Rectangle {
                                                implicitWidth: playerLabel.implicitWidth + 14
                                                implicitHeight: 22
                                                radius: 11
                                                color: MediaService.isPlaying ? Theme.primaryContainer : Theme.tonalMid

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
                                                    ? Theme.primary
                                                    : (lyrBtnM.containsMouse ? Theme.tonalHover : Theme.tonalMid)
                                                Behavior on color { ColorAnimation { duration: ShellState.animMs(110) } }

                                                RowLayout {
                                                    id: lyrBtnRow
                                                    anchors.centerIn: parent
                                                    spacing: 5
                                                    Rectangle {
                                                        visible: MediaService.lyricsFound
                                                        width: 5; height: 5; radius: 3
                                                        color: popup.showLyrics ? Theme.contrastInk(Theme.primary) : Theme.primary
                                                    }
                                                    Text {
                                                        text: I18n.t("lyricsBtn")
                                                        font.family: Theme.fontMono
                                                        font.pixelSize: 10
                                                        font.bold: popup.showLyrics || MediaService.lyricsFound
                                                        color: popup.showLyrics ? Theme.contrastInk(Theme.primary) : (MediaService.lyricsFound ? Theme.primary : Theme.fgSurfaceVariant)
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

                                        // Transport controls (Prev | M3 Morphing Play/Pause Squircle | Next)
                                        RowLayout {
                                            Layout.topMargin: 6
                                            spacing: 8

                                            Rectangle {
                                                implicitWidth: 36
                                                implicitHeight: 36
                                                radius: 18
                                                scale: prevM.pressed ? 0.90 : 1.0
                                                Behavior on scale { NumberAnimation { duration: ShellState.animMs(90) } }
                                                color: (MediaService.canGoPrevious && prevM.containsMouse) ? Theme.tonalHover : Theme.tonalMid
                                                Behavior on color { ColorAnimation { duration: ShellState.animMs(100) } }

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
                                                implicitWidth: 60
                                                implicitHeight: 36
                                                radius: playM.pressed ? 10 : (MediaService.isPlaying ? 12 : 18)
                                                clip: true
                                                scale: playM.pressed ? 0.92 : (playM.containsMouse ? 1.04 : 1.0)
                                                color: MediaService.hasPlayer ? Theme.primary : Theme.tonalMid
                                                Behavior on radius { NumberAnimation { duration: ShellState.animMs(170); easing.type: Easing.OutCubic } }
                                                Behavior on scale { NumberAnimation { duration: ShellState.animMs(110); easing.type: Easing.OutCubic } }
                                                Behavior on color { ColorAnimation { duration: ShellState.animMs(130) } }

                                                StateLayer { rippleColor: Theme.contrastInk(Theme.primary); maxOpacity: 0.22 }

                                                Text {
                                                    anchors.centerIn: parent
                                                    text: MediaService.isPlaying ? "󰏤" : "󰐊"
                                                    font.family: Theme.fontIcon
                                                    font.pixelSize: 20
                                                    color: MediaService.hasPlayer ? Theme.contrastInk(Theme.primary) : Theme.fgSurfaceVariant
                                                }

                                                MouseArea {
                                                    id: playM
                                                    anchors.fill: parent
                                                    hoverEnabled: true
                                                    enabled: MediaService.hasPlayer
                                                    cursorShape: Qt.PointingHandCursor
                                                    onClicked: MediaService.playPause()
                                                }
                                            }

                                            Rectangle {
                                                implicitWidth: 36
                                                implicitHeight: 36
                                                radius: 18
                                                scale: nextM.pressed ? 0.90 : 1.0
                                                Behavior on scale { NumberAnimation { duration: ShellState.animMs(90) } }
                                                color: (MediaService.canGoNext && nextM.containsMouse) ? Theme.tonalHover : Theme.tonalMid
                                                Behavior on color { ColorAnimation { duration: ShellState.animMs(100) } }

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

                                // M3 Expressive Split-Track Seek Scrubber + Timestamps
                                ColumnLayout {
                                    Layout.fillWidth: true
                                    spacing: 4
                                    visible: MediaService.hasPlayer

                                    WavyProgressBar {
                                        id: progressTrack
                                        Layout.fillWidth: true
                                        value: MediaService.length > 0
                                            ? Math.min(1.0, Math.max(0.0, MediaService.currentPosition / MediaService.length))
                                            : 0.0
                                        playing: MediaService.isPlaying
                                        interactive: MediaService.canSeek && MediaService.length > 0
                                        onSeekRequested: frac => MediaService.seekTo(frac * MediaService.length)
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

                                // Expandable Synced Lyrics Viewer (LRCLIB Karaoke)
                                Rectangle {
                                    visible: popup.showLyrics && MediaService.hasPlayer
                                    Layout.fillWidth: true
                                    Layout.fillHeight: true
                                    radius: Theme.rMd
                                    color: Theme.tonalLow
                                    clip: true

                                    ListView {
                                        id: lyricsView
                                        anchors.fill: parent
                                        anchors.leftMargin: 10
                                        anchors.rightMargin: 10
                                        anchors.topMargin: 10
                                        anchors.bottomMargin: 10
                                        spacing: 6
                                        clip: true
                                        boundsBehavior: Flickable.StopAtBounds
                                        model: (popup.activeTab === 0 && popup.showLyrics && MediaService.hasPlayer) ? MediaService.lyricsLines : []
                                        currentIndex: MediaService.lyricsSynced && MediaService.currentLyricIndex >= 0
                                            ? MediaService.currentLyricIndex
                                            : 0
                                        highlightRangeMode: MediaService.lyricsSynced ? ListView.StrictlyEnforceRange : ListView.NoHighlightRange
                                        preferredHighlightBegin: height * 0.36
                                        preferredHighlightEnd: height * 0.56
                                        highlightMoveDuration: 320

                                        delegate: Rectangle {
                                            id: lyrRow
                                            required property var modelData
                                            required property int index

                                            readonly property bool isCurrent: MediaService.lyricsSynced && index === MediaService.currentLyricIndex
                                            readonly property bool isPast: MediaService.lyricsSynced && MediaService.currentLyricIndex >= 0 && index < MediaService.currentLyricIndex
                                            readonly property bool isBlank: !modelData.text || modelData.text.length === 0

                                            width: ListView.view.width
                                            implicitHeight: isBlank ? 20 : (((isCurrent && activeKaraokeLoader.item) ? activeKaraokeLoader.item.implicitHeight : lyrTxt.implicitHeight) + 12)
                                            radius: Theme.rSm
                                            color: isCurrent
                                                ? Qt.rgba(Theme.primary.r, Theme.primary.g, Theme.primary.b, 0.16)
                                                : (lyrM.containsMouse && modelData.time >= 0 ? Theme.tonalHover : "transparent")
                                            Behavior on color { ColorAnimation { duration: ShellState.animMs(150) } }

                                            Loader {
                                                id: activeKaraokeLoader
                                                active: lyrRow.isCurrent && !lyrRow.isBlank
                                                anchors.left: parent.left
                                                anchors.right: parent.right
                                                anchors.verticalCenter: parent.verticalCenter
                                                anchors.leftMargin: 12
                                                anchors.rightMargin: 12
                                                sourceComponent: KaraokeLine {
                                                    width: activeKaraokeLoader.width
                                                    singleLine: false
                                                    pixelSize: 14
                                                    text: lyrRow.modelData.text
                                                    progress: MediaService.currentLineProgress
                                                    activeColor: Theme.primary
                                                    dimColor: Theme.fgSurface
                                                    glowEnabled: ShellState.lyricsGlow
                                                    glowStrength: 0.60
                                                }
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
                                                Behavior on opacity { NumberAnimation { duration: ShellState.animMs(160) } }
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
                            // TAB 1: CALENDAR + WEATHER TONAL VIEW
                            // ==================================================
                            ColumnLayout {
                                visible: popup.activeTab === 1
                                anchors.fill: parent
                                spacing: 10

                                // Calendar Tonal Card
                                Rectangle {
                                    Layout.fillWidth: true
                                    Layout.fillHeight: true
                                    radius: Theme.rMd
                                    color: Theme.tonalLow

                                    ColumnLayout {
                                        anchors.fill: parent
                                        anchors.margins: 12
                                        spacing: 8

                                        RowLayout {
                                            Layout.fillWidth: true
                                            spacing: 6

                                            Rectangle {
                                                implicitWidth: 28; implicitHeight: 28; radius: 14
                                                color: calPrevM.containsMouse ? Theme.tonalHover : Theme.tonalMid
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
                                                    color: Theme.primaryContainer
                                                    Text { id: tdJumpTxt; anchors.centerIn: parent; text: I18n.t("calToday"); font.family: Theme.fontUi; font.pixelSize: 10; font.weight: Font.DemiBold; color: Theme.fgPrimaryContainer }
                                                    MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: popup.resetToday() }
                                                }

                                                Item { Layout.fillWidth: true }
                                            }

                                            Rectangle {
                                                implicitWidth: 28; implicitHeight: 28; radius: 14
                                                color: calNextM.containsMouse ? Theme.tonalHover : Theme.tonalMid
                                                Text { anchors.centerIn: parent; text: "›"; font.family: Theme.fontUi; font.pixelSize: 16; font.bold: true; color: Theme.fgSurface }
                                                MouseArea { id: calNextM; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: popup.nextMonth() }
                                            }
                                        }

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
                                                    readonly property var hol: modelData.holiday || null
                                                    readonly property bool isPubHol: !!(hol && hol.publicHoliday)
                                                    Layout.fillWidth: true
                                                    implicitHeight: 26
                                                    radius: Theme.rSm
                                                    color: modelData.isToday
                                                        ? Theme.primary
                                                        : (dayM.containsMouse && modelData.inMonth
                                                            ? Theme.tonalHover
                                                            : (isPubHol
                                                                ? Qt.rgba(Theme.tertiary.r, Theme.tertiary.g, Theme.tertiary.b, 0.14)
                                                                : "transparent"))
                                                    Behavior on color { ColorAnimation { duration: ShellState.animMs(100) } }

                                                    Text {
                                                        anchors.centerIn: parent
                                                        anchors.verticalCenterOffset: dayCell.hol ? -1.5 : 0
                                                        text: dayCell.modelData.day
                                                        font.family: Theme.fontMono
                                                        font.pixelSize: 11
                                                        font.bold: dayCell.modelData.isToday || dayCell.isPubHol
                                                        color: dayCell.modelData.isToday
                                                            ? Theme.contrastInk(Theme.primary)
                                                            : (dayCell.isPubHol
                                                                ? Theme.tertiary
                                                                : (dayCell.modelData.inMonth ? Theme.fgSurface : Theme.outline))
                                                        opacity: dayCell.modelData.inMonth ? 1.0 : 0.42
                                                    }

                                                    // Holiday indicator dot
                                                    Rectangle {
                                                        visible: dayCell.hol !== null
                                                        anchors.horizontalCenter: parent.horizontalCenter
                                                        anchors.bottom: parent.bottom
                                                        anchors.bottomMargin: 2.5
                                                        width: dayCell.isPubHol ? 4.5 : 3.5
                                                        height: width
                                                        radius: width / 2
                                                        color: dayCell.modelData.isToday
                                                            ? Theme.contrastInk(Theme.primary)
                                                            : (dayCell.isPubHol ? Theme.tertiary : Theme.secondary)
                                                    }

                                                    MouseArea {
                                                        id: dayM
                                                        anchors.fill: parent
                                                        hoverEnabled: true
                                                        onEntered: if (dayCell.hol) popup.hoveredHoliday = dayCell.hol
                                                        onExited: if (popup.hoveredHoliday === dayCell.hol) popup.hoveredHoliday = null
                                                    }
                                                }
                                            }
                                        }

                                        // Local PL / EN Holiday Footer Pill (Hovered date or next upcoming holiday)
                                        Rectangle {
                                            readonly property var shownHol: popup.hoveredHoliday || popup.nextMonthHoliday
                                            Layout.fillWidth: true
                                            implicitHeight: 24
                                            radius: Theme.rSm
                                            color: shownHol
                                                ? Qt.rgba((shownHol.publicHoliday ? Theme.tertiary : Theme.secondary).r,
                                                          (shownHol.publicHoliday ? Theme.tertiary : Theme.secondary).g,
                                                          (shownHol.publicHoliday ? Theme.tertiary : Theme.secondary).b, 0.14)
                                                : Theme.tonalMid

                                            RowLayout {
                                                anchors.fill: parent
                                                anchors.leftMargin: 9
                                                anchors.rightMargin: 9
                                                spacing: 6

                                                Text {
                                                    text: parent.parent.shownHol ? "󰃭" : "󰸗"
                                                    font.family: Theme.fontIcon
                                                    font.pixelSize: 11
                                                    color: parent.parent.shownHol
                                                        ? (parent.parent.shownHol.publicHoliday ? Theme.tertiary : Theme.secondary)
                                                        : Theme.fgSurfaceVariant
                                                }

                                                Text {
                                                    visible: parent.parent.shownHol !== null
                                                    text: parent.parent.shownHol
                                                        ? (parent.parent.shownHol.day + " " + (popup.monthNames[popup.calMonth] || "").slice(0, 3))
                                                        : ""
                                                    font.family: Theme.fontMono
                                                    font.pixelSize: 10
                                                    font.bold: true
                                                    color: parent.parent.shownHol && parent.parent.shownHol.publicHoliday ? Theme.tertiary : Theme.secondary
                                                }

                                                Text {
                                                    Layout.fillWidth: true
                                                    text: parent.parent.shownHol ? parent.parent.shownHol.name : I18n.t("calNoHolidays")
                                                    font.family: Theme.fontUi
                                                    font.pixelSize: 10
                                                    font.weight: parent.parent.shownHol ? Font.DemiBold : Font.Normal
                                                    color: parent.parent.shownHol ? Theme.fgSurface : Theme.fgSurfaceVariant
                                                    elide: Text.ElideRight
                                                }
                                            }
                                        }
                                    }
                                }

                                // Weather Card (Zero icon box — bold expressive icon + temp + city)
                                Rectangle {
                                    Layout.fillWidth: true
                                    implicitHeight: 62
                                    radius: Theme.rMd
                                    color: wxM.containsMouse ? Theme.tonalHover : Theme.tonalLow
                                    Behavior on color { ColorAnimation { duration: ShellState.animMs(110) } }

                                    RowLayout {
                                        anchors.fill: parent
                                        anchors.leftMargin: 14
                                        anchors.rightMargin: 12
                                        spacing: 12

                                        Text {
                                            text: WeatherService.icon
                                            font.family: Theme.fontIcon
                                            font.pixelSize: 28
                                            color: Theme.tertiary
                                        }

                                        ColumnLayout {
                                            Layout.fillWidth: true
                                            spacing: 2

                                            RowLayout {
                                                spacing: 8
                                                Text {
                                                    text: WeatherService.tempC + "°C"
                                                    font.family: Theme.fontMono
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
                                            implicitWidth: 30
                                            implicitHeight: 30
                                            radius: 15
                                            color: wxRefM.containsMouse ? Theme.primaryContainer : Theme.tonalMid
                                            Text {
                                                anchors.centerIn: parent
                                                text: "󰑐"
                                                font.family: Theme.fontIcon
                                                font.pixelSize: 14
                                                color: wxRefM.containsMouse ? Theme.primary : Theme.fgSurfaceVariant
                                            }
                                            MouseArea {
                                                id: wxRefM
                                                anchors.fill: parent
                                                hoverEnabled: true
                                                cursorShape: Qt.PointingHandCursor
                                                onClicked: WeatherService.refresh()
                                            }
                                        }

                                        Text {
                                            text: "›"
                                            font.family: Theme.fontUi
                                            font.pixelSize: 18
                                            font.bold: true
                                            color: wxM.containsMouse ? Theme.primary : Theme.outline
                                        }
                                    }

                                    MouseArea {
                                        id: wxM
                                        anchors.fill: parent
                                        anchors.rightMargin: 46
                                        hoverEnabled: true
                                        cursorShape: Qt.PointingHandCursor
                                        onClicked: popup.activeTab = 3
                                    }
                                }
                            }

                            // ==================================================
                            // TAB 3: SOLAR ARC WEATHER (LAZY-LOADED: 0 MB IDLE)
                            // ==================================================
                            Loader {
                                anchors.fill: parent
                                visible: popup.activeTab === 3
                                active: popup.activeTab === 3
                                sourceComponent: SolarArcWeather {}
                            }

                            // ==================================================
                            // TAB 2: FOCUS (POMODORO TIMER + QUICK TODO)
                            // ==================================================
                            ColumnLayout {
                                visible: popup.activeTab === 2
                                anchors.fill: parent
                                spacing: 10

                                // Pomodoro Card
                                Rectangle {
                                    Layout.fillWidth: true
                                    implicitHeight: 150
                                    radius: Theme.rMd
                                    color: FocusService.running
                                        ? Qt.rgba(Theme.primary.r, Theme.primary.g, Theme.primary.b, 0.12)
                                        : Theme.tonalLow
                                    Behavior on color { ColorAnimation { duration: ShellState.animMs(140) } }

                                    ColumnLayout {
                                        anchors.fill: parent
                                        anchors.margins: 12
                                        spacing: 10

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
                                                        width: filled ? 12 : 6
                                                        height: 6
                                                        radius: 3
                                                        color: filled ? Theme.primary : Theme.tonalHigh
                                                        Behavior on width { NumberAnimation { duration: ShellState.animMs(140); easing.type: Easing.OutCubic } }
                                                    }
                                                }
                                            }
                                        }

                                        RowLayout {
                                            Layout.fillWidth: true
                                            spacing: 7

                                            Text {
                                                text: FocusService.formattedTime
                                                font.family: Theme.fontMono
                                                font.pixelSize: 34
                                                font.bold: true
                                                color: FocusService.phase === "focus" ? Theme.fgSurface : Theme.tertiary
                                            }

                                            Item { Layout.fillWidth: true }

                                            Rectangle {
                                                implicitWidth: 30; implicitHeight: 30; radius: 15
                                                color: adjMinM.containsMouse ? Theme.tonalHover : Theme.tonalMid
                                                Text { anchors.centerIn: parent; text: "-5"; font.family: Theme.fontMono; font.pixelSize: 10; font.bold: true; color: Theme.fgSurfaceVariant }
                                                MouseArea { id: adjMinM; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: FocusService.adjustMinutes(-5) }
                                            }

                                            Rectangle {
                                                implicitWidth: 30; implicitHeight: 30; radius: 15
                                                color: adjPlusM.containsMouse ? Theme.tonalHover : Theme.tonalMid
                                                Text { anchors.centerIn: parent; text: "+5"; font.family: Theme.fontMono; font.pixelSize: 10; font.bold: true; color: Theme.fgSurfaceVariant }
                                                MouseArea { id: adjPlusM; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: FocusService.adjustMinutes(5) }
                                            }

                                            Rectangle {
                                                implicitWidth: focBtnRow.implicitWidth + 22
                                                implicitHeight: 34
                                                radius: FocusService.running ? 11 : 17
                                                color: FocusService.running ? Theme.tertiary : Theme.primary
                                                Behavior on radius { NumberAnimation { duration: ShellState.animMs(150); easing.type: Easing.OutCubic } }
                                                Behavior on color { ColorAnimation { duration: ShellState.animMs(130) } }

                                                RowLayout {
                                                    id: focBtnRow
                                                    anchors.centerIn: parent
                                                    spacing: 5
                                                    Text {
                                                        text: FocusService.running ? "󰏤" : "󰐊"
                                                        font.family: Theme.fontIcon
                                                        font.pixelSize: 14
                                                        color: Theme.contrastInk(FocusService.running ? Theme.tertiary : Theme.primary)
                                                    }
                                                    Text {
                                                        text: FocusService.running ? I18n.t("focusPause") : I18n.t("focusStart")
                                                        font.family: Theme.fontUi
                                                        font.pixelSize: 12
                                                        font.weight: Font.Bold
                                                        color: Theme.contrastInk(FocusService.running ? Theme.tertiary : Theme.primary)
                                                    }
                                                }
                                                MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: FocusService.toggleRunning() }
                                            }

                                            Rectangle {
                                                implicitWidth: 30; implicitHeight: 30; radius: 15
                                                color: rstFocM.containsMouse ? Theme.tonalHover : Theme.tonalMid
                                                Text { anchors.centerIn: parent; text: "󰑐"; font.family: Theme.fontIcon; font.pixelSize: 14; color: Theme.fgSurface }
                                                MouseArea { id: rstFocM; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: FocusService.resetTimer() }
                                            }

                                            Rectangle {
                                                implicitWidth: 30; implicitHeight: 30; radius: 15
                                                color: skipFocM.containsMouse ? Theme.tonalHover : Theme.tonalMid
                                                Text { anchors.centerIn: parent; text: "󰒭"; font.family: Theme.fontIcon; font.pixelSize: 14; color: Theme.fgSurfaceVariant }
                                                MouseArea { id: skipFocM; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: FocusService.skipPhase() }
                                            }
                                        }

                                        Rectangle {
                                            Layout.fillWidth: true
                                            implicitHeight: 5
                                            radius: 3
                                            color: Theme.tonalHigh

                                            Rectangle {
                                                anchors.left: parent.left; anchors.top: parent.top; anchors.bottom: parent.bottom
                                                width: parent.width * FocusService.progress
                                                radius: 3
                                                color: FocusService.phase === "focus" ? Theme.primary : Theme.tertiary
                                                Behavior on width { NumberAnimation { duration: ShellState.animMs(200) } }
                                            }
                                        }
                                    }
                                }

                                // Quick Todo Input + Clear Done
                                RowLayout {
                                    Layout.fillWidth: true
                                    spacing: 7

                                    Rectangle {
                                        Layout.fillWidth: true
                                        implicitHeight: 36
                                        radius: Theme.rSm
                                        color: Theme.tonalMid
                                        border.width: todoInput.activeFocus ? 2 : 0
                                        border.color: Theme.primary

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
                                        radius: Theme.rSm
                                        color: clrDoneM.containsMouse
                                            ? Qt.rgba(Theme.errorColor.r, Theme.errorColor.g, Theme.errorColor.b, 0.24)
                                            : Theme.tonalLow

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
                                        radius: Theme.rSm
                                        color: todoRow.modelData.done ? Theme.tonalLowest : Theme.tonalLow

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
                                                    color: Theme.contrastInk(Theme.primary)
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
}
