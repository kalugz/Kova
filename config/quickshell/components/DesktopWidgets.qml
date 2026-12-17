import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import Quickshell.Hyprland
import "../services"

PanelWindow {
    id: deskWin

    // Modular draggable Desktop Layer Widgets (WlrLayer.Bottom — dedicated non-FBO-blur namespace for 0% idle GPU)
    WlrLayershell.namespace: "quickshell-desktop"
    WlrLayershell.layer: WlrLayer.Bottom
    WlrLayershell.keyboardFocus: WlrKeyboardFocus.None
    exclusionMode: ExclusionMode.Ignore

    anchors {
        top: true
        bottom: true
        left: true
        right: true
    }

    color: "transparent"

    readonly property bool activeDrag: clockCard.isDragging || weatherCard.isDragging || statsCard.isDragging || mediaCard.isDragging || calCard.isDragging || focusCard.isDragging || notesCard.isDragging || launchCard.isDragging
    property int calYear: new Date().getFullYear()
    property int calMonth: new Date().getMonth()
    property string notePreviewText: ""

    FileView {
        id: deskNotesFile
        path: Quickshell.env("HOME") + "/.config/quickshell/notes.txt"
        watchChanges: true
        onFileChanged: reload()
        onLoaded: deskWin.notePreviewText = text().trim()
        Component.onCompleted: {
            if (ShellState.wNotes) reload();
        }
    }

    // Pause behind-window Cava animations whenever any window covers this monitor's workspace (prevents full-screen GPU re-blur!)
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
            if (wsId === activeWsId) return false;
        }
        return true;
    }

    // No restrictive mask needed on WlrLayer.Bottom: normal windows sit above natively,
    // and catching empty-desktop clicks right here eliminates a duplicate full-screen DesktopClickCatcher EGL swapchain!

    SystemClock {
        id: clock
        precision: ShellState.showClockSeconds ? SystemClock.Seconds : SystemClock.Minutes
    }

    readonly property string greeting: {
        const h = clock.date.getHours();
        if (h >= 5 && h < 12) return I18n.t("desktopGreetingMorning");
        if (h >= 12 && h < 18) return I18n.t("desktopGreetingAfternoon");
        if (h >= 18 && h < 22) return I18n.t("desktopGreetingEvening");
        return I18n.t("desktopGreetingNight");
    }

    readonly property string hoursStr: Qt.formatDateTime(clock.date, ShellState.use12hClock ? "hh" : "HH")
    readonly property string minsStr: Qt.formatDateTime(clock.date, "mm")
    readonly property string secsStr: Qt.formatDateTime(clock.date, "ss")
    readonly property string ampmStr: ShellState.use12hClock ? Qt.formatDateTime(clock.date, "AP") : ""
    readonly property string dateStr: {
        const d = clock.date;
        const wd = I18n.weekdays[(d.getDay() + 6) % 7] || "";
        const mn = I18n.months[d.getMonth()] || "";
        return wd + ", " + d.getDate() + " " + mn + " " + d.getFullYear();
    }

    readonly property var calendarCells: {
        const y = calYear;
        const m = calMonth;
        const today = new Date();
        const isThisMonth = (today.getFullYear() === y && today.getMonth() === m);
        const todayDate = today.getDate();
        const firstDay = new Date(y, m, 1);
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

    Item {
        id: deskCanvas
        anchors.fill: parent

        // Shared full-screen wallpaper backdrop for true 240Hz Snell refraction on all 5 desktop widgets (0% idle GPU!)
        VitrumBackdrop {
            id: deskBackdrop
            screen: deskWin.screen
            active: ShellState.wClock || ShellState.wWeather || ShellState.wStats || ShellState.wMedia || ShellState.wCalendar || ShellState.wFocus || ShellState.wNotes || ShellState.wQuickLaunch || ShellState.desktopEditMode
            captureWindows: false
        }

        // Integrated empty-desktop click handler (RMB = Glass Context Menu, LMB = dismiss open popups)
        MouseArea {
            anchors.fill: parent
            acceptedButtons: Qt.LeftButton | Qt.RightButton
            onClicked: mouse => {
                if (mouse.button === Qt.RightButton) {
                    ShellState.openDesktopMenu(deskWin.screen ? deskWin.screen.name : "", mouse.x, mouse.y);
                } else {
                    if (ShellState.desktopMenuOpen || ShellState.controlCenterOpen || ShellState.mediaPopupOpen || ShellState.audioPopupOpen || ShellState.sysMonOpen) {
                        ShellState.closeAll();
                    }
                }
            }
        }

        // ======================================================
        // 1. HERO CLOCK WIDGET
        // ======================================================
        DraggableCard {
            id: clockCard
            canvasItem: deskCanvas
            backdrop: deskBackdrop
            visible: ShellState.wClock
            widgetKey: "wClock"
            normX: ShellState.wClockX
            normY: ShellState.wClockY
            width: 392
            height: 156
            cornerRadius: 30

            ColumnLayout {
                anchors.fill: parent
                anchors.leftMargin: 22
                anchors.rightMargin: 22
                anchors.topMargin: 18
                anchors.bottomMargin: 16
                spacing: 6

                RowLayout {
                    Layout.fillWidth: true
                    spacing: 8

                    Rectangle { width: 7; height: 7; radius: 3.5; color: Theme.primary }
                    Text {
                        text: deskWin.greeting
                        font.family: Theme.fontUi
                        font.pixelSize: 12
                        font.weight: Font.DemiBold
                        color: Theme.primary
                    }
                    Item { Layout.fillWidth: true }
                    Text {
                        text: deskWin.dateStr
                        font.family: Theme.fontUi
                        font.pixelSize: 12
                        font.weight: Font.Medium
                        color: Theme.fgSurfaceVariant
                    }
                }

                RowLayout {
                    Layout.alignment: Qt.AlignHCenter
                    spacing: 2

                    Text {
                        text: deskWin.hoursStr
                        font.family: Theme.fontUi
                        font.pixelSize: 74
                        font.weight: Font.Bold
                        color: Theme.fgSurface
                    }

                    Text {
                        text: ":"
                        font.family: Theme.fontUi
                        font.pixelSize: 66
                        font.weight: Font.Bold
                        color: Theme.primary
                        Layout.bottomMargin: 6
                    }

                    Text {
                        text: deskWin.minsStr
                        font.family: Theme.fontUi
                        font.pixelSize: 74
                        font.weight: Font.Light
                        color: Theme.fgSurface
                    }

                    ColumnLayout {
                        visible: ShellState.showClockSeconds || ShellState.use12hClock
                        Layout.alignment: Qt.AlignBottom
                        Layout.bottomMargin: 12
                        Layout.leftMargin: 6
                        spacing: 2

                        Text {
                            visible: ShellState.use12hClock
                            text: deskWin.ampmStr
                            font.family: Theme.fontMono
                            font.pixelSize: 13
                            font.bold: true
                            color: Theme.tertiary
                        }
                        Text {
                            visible: ShellState.showClockSeconds
                            text: deskWin.secsStr
                            font.family: Theme.fontMono
                            font.pixelSize: 18
                            font.bold: true
                            color: Theme.primary
                        }
                    }
                }
            }
        }

        // ======================================================
        // 2. WEATHER WIDGET
        // ======================================================
        DraggableCard {
            id: weatherCard
            canvasItem: deskCanvas
            backdrop: deskBackdrop
            visible: ShellState.wWeather
            widgetKey: "wWeather"
            normX: ShellState.wWeatherX
            normY: ShellState.wWeatherY
            width: 278
            height: 118
            cornerRadius: 26

            ColumnLayout {
                anchors.fill: parent
                anchors.margins: 16
                spacing: 8

                RowLayout {
                    Layout.fillWidth: true
                    spacing: 12

                    Text {
                        text: WeatherService.icon
                        font.family: Theme.fontIcon
                        font.pixelSize: 34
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
                                font.pixelSize: 22
                                font.weight: Font.Bold
                                color: Theme.fgSurface
                            }
                            Text {
                                text: WeatherService.city
                                font.family: Theme.fontUi
                                font.pixelSize: 12
                                font.weight: Font.Medium
                                color: Theme.primary
                                Layout.fillWidth: true
                                elide: Text.ElideRight
                            }
                        }

                        Text {
                            text: WeatherService.description
                            font.family: Theme.fontUi
                            font.pixelSize: 11
                            color: Theme.fgSurfaceVariant
                            Layout.fillWidth: true
                            elide: Text.ElideRight
                        }
                    }

                    Rectangle {
                        z: 10
                        implicitWidth: 28
                        implicitHeight: 28
                        radius: 14
                        color: wRefMouse.containsMouse ? Theme.glassFillHover : Qt.rgba(Theme.surfaceContainerHigh.r, Theme.surfaceContainerHigh.g, Theme.surfaceContainerHigh.b, 0.28)
                        Text { anchors.centerIn: parent; text: "󰑐"; font.family: Theme.fontIcon; font.pixelSize: 13; color: Theme.fgSurfaceVariant }
                        MouseArea {
                            id: wRefMouse
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onClicked: WeatherService.refresh()
                        }
                    }
                }

                Rectangle { Layout.fillWidth: true; height: 1; color: Theme.glassBorder; opacity: 0.35 }

                RowLayout {
                    Layout.fillWidth: true
                    spacing: 10

                    Text {
                        text: I18n.t("feelsLike") + " " + WeatherService.feelsLikeC + "°"
                        font.family: Theme.fontMono
                        font.pixelSize: 10
                        color: Theme.fgSurfaceVariant
                    }
                    Item { Layout.fillWidth: true }
                    Text {
                        text: "󰖎 " + WeatherService.humidity + "%"
                        font.family: Theme.fontMono
                        font.pixelSize: 10
                        color: Theme.primary
                    }
                    Text {
                        text: "󰖝 " + WeatherService.windKmh + " km/h"
                        font.family: Theme.fontMono
                        font.pixelSize: 10
                        color: Theme.tertiary
                    }
                }
            }
        }

        // ======================================================
        // 3. SYSTEM MONITOR WIDGET
        // ======================================================
        DraggableCard {
            id: statsCard
            canvasItem: deskCanvas
            backdrop: deskBackdrop
            visible: ShellState.wStats
            widgetKey: "wStats"
            normX: ShellState.wStatsX
            normY: ShellState.wStatsY
            width: 278
            height: 132
            cornerRadius: 26

            ColumnLayout {
                anchors.fill: parent
                anchors.margins: 16
                spacing: 9

                RowLayout {
                    Layout.fillWidth: true
                    spacing: 8

                    Text { text: "󰻠"; font.family: Theme.fontIcon; font.pixelSize: 15; color: Theme.primary }
                    Text {
                        text: I18n.t("wStatsLabel")
                        font.family: Theme.fontUi
                        font.pixelSize: 12
                        font.weight: Font.DemiBold
                        color: Theme.fgSurface
                        Layout.fillWidth: true
                    }

                    Rectangle {
                        visible: SystemStatsService.cpuTemp > 0
                        implicitWidth: tempLbl.implicitWidth + 12
                        implicitHeight: 20
                        radius: 10
                        color: Qt.rgba(Theme.secondaryContainer.r, Theme.secondaryContainer.g, Theme.secondaryContainer.b, 0.55)
                        Text {
                            id: tempLbl
                            anchors.centerIn: parent
                            text: "󰔏 " + SystemStatsService.cpuTemp + "°C"
                            font.family: Theme.fontMono
                            font.pixelSize: 10
                            font.bold: true
                            color: SystemStatsService.cpuTemp >= 80 ? Theme.errorColor : Theme.fgSecondaryContainer
                        }
                    }

                    Rectangle {
                        z: 10
                        implicitWidth: 26
                        implicitHeight: 26
                        radius: 13
                        color: btopBtnMouse.containsMouse ? Theme.glassFillHover : Qt.rgba(Theme.primary.r, Theme.primary.g, Theme.primary.b, 0.16)
                        Text { anchors.centerIn: parent; text: "󰆍"; font.family: Theme.fontIcon; font.pixelSize: 12; color: Theme.primary }
                        MouseArea {
                            id: btopBtnMouse
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onClicked: SystemStatsService.openBtop()
                        }
                    }
                }

                // CPU bar
                ColumnLayout {
                    Layout.fillWidth: true
                    spacing: 4

                    RowLayout {
                        Layout.fillWidth: true
                        Text { text: "CPU"; font.family: Theme.fontMono; font.pixelSize: 10; font.bold: true; color: Theme.fgSurfaceVariant }
                        Item { Layout.fillWidth: true }
                        Text {
                            text: SystemStatsService.cpuPercent + "%"
                            font.family: Theme.fontMono
                            font.pixelSize: 10
                            font.bold: true
                            color: SystemStatsService.cpuPercent >= 85 ? Theme.errorColor : Theme.primary
                        }
                    }

                    Rectangle {
                        Layout.fillWidth: true
                        implicitHeight: 6
                        radius: 3
                        color: Qt.rgba(Theme.fgSurfaceVariant.r, Theme.fgSurfaceVariant.g, Theme.fgSurfaceVariant.b, 0.22)
                        Rectangle {
                            anchors.left: parent.left; anchors.top: parent.top; anchors.bottom: parent.bottom
                            width: parent.width * Math.min(1.0, SystemStatsService.cpuPercent / 100.0)
                            radius: 3
                            color: SystemStatsService.cpuPercent >= 85 ? Theme.errorColor : Theme.primary
                            Behavior on width { NumberAnimation { duration: 300; easing.type: Easing.OutCubic } }
                        }
                    }
                }

                // RAM bar
                ColumnLayout {
                    Layout.fillWidth: true
                    spacing: 4

                    RowLayout {
                        Layout.fillWidth: true
                        Text { text: "RAM"; font.family: Theme.fontMono; font.pixelSize: 10; font.bold: true; color: Theme.fgSurfaceVariant }
                        Item { Layout.fillWidth: true }
                        Text {
                            text: SystemStatsService.ramUsed + " GiB  (" + SystemStatsService.ramPercent + "%)"
                            font.family: Theme.fontMono
                            font.pixelSize: 10
                            font.bold: true
                            color: SystemStatsService.ramPercent >= 85 ? Theme.errorColor : Theme.tertiary
                        }
                    }

                    Rectangle {
                        Layout.fillWidth: true
                        implicitHeight: 6
                        radius: 3
                        color: Qt.rgba(Theme.fgSurfaceVariant.r, Theme.fgSurfaceVariant.g, Theme.fgSurfaceVariant.b, 0.22)
                        Rectangle {
                            anchors.left: parent.left; anchors.top: parent.top; anchors.bottom: parent.bottom
                            width: parent.width * Math.min(1.0, SystemStatsService.ramPercent / 100.0)
                            radius: 3
                            color: SystemStatsService.ramPercent >= 85 ? Theme.errorColor : Theme.tertiary
                            Behavior on width { NumberAnimation { duration: 300; easing.type: Easing.OutCubic } }
                        }
                    }
                }
            }
        }

        // ======================================================
        // 4. NOW PLAYING / MEDIA WIDGET
        // ======================================================
        DraggableCard {
            id: mediaCard
            canvasItem: deskCanvas
            backdrop: deskBackdrop
            visible: ShellState.wMedia && (MediaService.hasPlayer || ShellState.desktopEditMode)
            widgetKey: "wMedia"
            normX: ShellState.wMediaX
            normY: ShellState.wMediaY
            width: 372
            height: 92
            cornerRadius: 26

            RoundedImage {
                anchors.fill: parent
                radius: 26
                source: MediaService.artUrl
                imageOpacity: MediaService.artUrl.length > 0 ? (Theme.isDark ? 0.14 : 0.10) : 0.0
            }

            RowLayout {
                anchors.fill: parent
                anchors.leftMargin: 14
                anchors.rightMargin: 14
                spacing: 12

                Item {
                    implicitWidth: 62
                    implicitHeight: 62

                    Rectangle {
                        anchors.fill: parent
                        radius: 16
                        color: Qt.rgba(Theme.primaryContainer.r, Theme.primaryContainer.g, Theme.primaryContainer.b, 0.50)
                        border.width: 1
                        border.color: MediaService.isPlaying ? Theme.primary : Theme.glassBorder
                    }

                    RoundedImage {
                        id: deskCover
                        anchors.fill: parent
                        anchors.margins: 1
                        radius: 15
                        source: MediaService.artUrl
                    }

                    Text {
                        anchors.centerIn: parent
                        text: "󰝚"
                        font.family: Theme.fontIcon
                        font.pixelSize: 24
                        color: Theme.primary
                        visible: deskCover.status !== Image.Ready
                    }
                }

                ColumnLayout {
                    Layout.fillWidth: true
                    spacing: 2

                    Text {
                        Layout.fillWidth: true
                        text: MediaService.hasPlayer ? MediaService.title : I18n.t("nothingPlaying")
                        font.family: Theme.fontUi
                        font.pixelSize: 13
                        font.weight: Font.Bold
                        color: Theme.fgSurface
                        elide: Text.ElideRight
                    }

                    Text {
                        Layout.fillWidth: true
                        text: MediaService.hasPlayer ? (MediaService.artist || MediaService.playerName) : I18n.t("startMediaHint")
                        font.family: Theme.fontUi
                        font.pixelSize: 11
                        color: Theme.fgSurfaceVariant
                        elide: Text.ElideRight
                    }

                    Row {
                        visible: MediaService.isPlaying && deskWin.workspaceEmpty
                        Layout.topMargin: 3
                        spacing: 3
                        height: 12

                        Repeater {
                            model: (MediaService.isPlaying && deskWin.workspaceEmpty) ? 12 : 0

                            Item {
                                required property int index
                                width: 3
                                height: 12

                                Rectangle {
                                    anchors.bottom: parent.bottom
                                    anchors.left: parent.left
                                    anchors.right: parent.right
                                    readonly property real val: MediaService.bars[parent.index + 2] ?? 0
                                    height: Math.max(3, (val / 100.0) * 12)
                                    radius: 1.5
                                    color: parent.index % 2 === 0 ? Theme.primary : Theme.tertiary
                                }
                            }
                        }
                    }
                }

                RowLayout {
                    z: 10
                    spacing: 4

                    Rectangle {
                        implicitWidth: 28; implicitHeight: 28; radius: 14
                        color: dPrevMouse.containsMouse ? Theme.glassFillHover : "transparent"
                        Text { anchors.centerIn: parent; text: "󰒮"; font.family: Theme.fontIcon; font.pixelSize: 14; color: Theme.fgSurfaceVariant }
                        MouseArea { id: dPrevMouse; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: MediaService.previous() }
                    }

                    Rectangle {
                        implicitWidth: 34; implicitHeight: 34
                        radius: MediaService.isPlaying ? 12 : 17
                        color: MediaService.hasPlayer ? Theme.primary : Theme.surfaceContainerHigh
                        Behavior on radius { NumberAnimation { duration: 180; easing.type: Easing.OutBack } }
                        Text { anchors.centerIn: parent; text: MediaService.isPlaying ? "󰏤" : "󰐊"; font.family: Theme.fontIcon; font.pixelSize: 16; color: MediaService.hasPlayer ? Theme.fgPrimary : Theme.fgSurfaceVariant }
                        MouseArea { anchors.fill: parent; enabled: MediaService.hasPlayer; cursorShape: Qt.PointingHandCursor; onClicked: MediaService.playPause() }
                    }

                    Rectangle {
                        implicitWidth: 28; implicitHeight: 28; radius: 14
                        color: dNextMouse.containsMouse ? Theme.glassFillHover : "transparent"
                        Text { anchors.centerIn: parent; text: "󰒭"; font.family: Theme.fontIcon; font.pixelSize: 14; color: Theme.fgSurfaceVariant }
                        MouseArea { id: dNextMouse; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: MediaService.next() }
                    }
                }
            }
        }

        // ======================================================
        // 5. MINI CALENDAR WIDGET
        // ======================================================
        DraggableCard {
            id: calCard
            canvasItem: deskCanvas
            backdrop: deskBackdrop
            visible: ShellState.wCalendar
            widgetKey: "wCalendar"
            normX: ShellState.wCalendarX
            normY: ShellState.wCalendarY
            width: 278
            height: 244
            cornerRadius: 26

            ColumnLayout {
                anchors.fill: parent
                anchors.margins: 16
                spacing: 8

                RowLayout {
                    Layout.fillWidth: true

                    Rectangle {
                        z: 10
                        implicitWidth: 24; implicitHeight: 24; radius: 12
                        color: cPrevM.containsMouse ? Theme.glassFillHover : "transparent"
                        Text { anchors.centerIn: parent; text: "‹"; font.family: Theme.fontUi; font.pixelSize: 15; font.bold: true; color: Theme.fgSurface }
                        MouseArea {
                            id: cPrevM; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor
                            onClicked: {
                                if (deskWin.calMonth === 0) { deskWin.calMonth = 11; deskWin.calYear -= 1; }
                                else deskWin.calMonth -= 1;
                            }
                        }
                    }

                    Text {
                        Layout.fillWidth: true
                        horizontalAlignment: Text.AlignHCenter
                        text: (I18n.months[deskWin.calMonth] || "") + " " + deskWin.calYear
                        font.family: Theme.fontUi
                        font.pixelSize: 13
                        font.weight: Font.Bold
                        color: Theme.fgSurface
                    }

                    Rectangle {
                        z: 10
                        implicitWidth: 24; implicitHeight: 24; radius: 12
                        color: cNextM.containsMouse ? Theme.glassFillHover : "transparent"
                        Text { anchors.centerIn: parent; text: "›"; font.family: Theme.fontUi; font.pixelSize: 15; font.bold: true; color: Theme.fgSurface }
                        MouseArea {
                            id: cNextM; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor
                            onClicked: {
                                if (deskWin.calMonth === 11) { deskWin.calMonth = 0; deskWin.calYear += 1; }
                                else deskWin.calMonth += 1;
                            }
                        }
                    }
                }

                GridLayout {
                    Layout.fillWidth: true
                    columns: 7
                    columnSpacing: 2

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
                        }
                    }
                }

                GridLayout {
                    Layout.fillWidth: true
                    columns: 7
                    rowSpacing: 2
                    columnSpacing: 2

                    Repeater {
                        model: deskWin.calendarCells

                        Rectangle {
                            required property var modelData
                            Layout.fillWidth: true
                            implicitHeight: 23
                            radius: 11.5
                            color: modelData.isToday ? Theme.primary : "transparent"

                            Text {
                                anchors.centerIn: parent
                                text: modelData.day
                                font.family: Theme.fontMono
                                font.pixelSize: 10
                                font.bold: modelData.isToday
                                color: modelData.isToday
                                    ? Theme.fgPrimary
                                    : (modelData.inMonth ? Theme.fgSurface : Theme.outline)
                                opacity: modelData.inMonth ? 1.0 : 0.40
                            }
                        }
                    }
                }
            }
        }

        // ======================================================
        // 6. FOCUS & POMODORO DESKTOP WIDGET
        // ======================================================
        DraggableCard {
            id: focusCard
            canvasItem: deskCanvas
            backdrop: deskBackdrop
            visible: ShellState.wFocus
            widgetKey: "wFocus"
            normX: ShellState.wFocusX
            normY: ShellState.wFocusY
            width: 280
            height: 150
            cornerRadius: 26

            ColumnLayout {
                anchors.fill: parent
                anchors.margins: 16
                spacing: 8

                RowLayout {
                    Layout.fillWidth: true
                    spacing: 7
                    Text {
                        text: FocusService.phase === "focus" ? "󱎫" : "󰅶"
                        font.family: Theme.fontIcon
                        font.pixelSize: 16
                        color: FocusService.phase === "focus" ? Theme.primary : Theme.tertiary
                    }
                    Text {
                        text: I18n.t("wFocusLabel")
                        font.family: Theme.fontUi
                        font.pixelSize: 12
                        font.weight: Font.DemiBold
                        color: Theme.fgSurface
                        Layout.fillWidth: true
                    }
                    Text {
                        text: FocusService.phase.toUpperCase()
                        font.family: Theme.fontMono
                        font.pixelSize: 9
                        font.bold: true
                        color: FocusService.running ? Theme.primary : Theme.fgSurfaceVariant
                    }
                }

                RowLayout {
                    Layout.fillWidth: true
                    spacing: 10

                    Text {
                        text: FocusService.formattedTime
                        font.family: Theme.fontMono
                        font.pixelSize: 32
                        font.bold: true
                        color: Theme.fgSurface
                        Layout.fillWidth: true
                    }

                    GlassPill {
                        implicitWidth: 34; implicitHeight: 34; cornerRadius: 17
                        interactive: true; active: FocusService.running
                        Text { anchors.centerIn: parent; text: FocusService.running ? "󰏤" : "󰐊"; font.family: Theme.fontIcon; font.pixelSize: 15; color: FocusService.running ? Theme.fgPrimaryContainer : Theme.primary }
                        MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: FocusService.toggleRunning() }
                    }

                    GlassPill {
                        implicitWidth: 32; implicitHeight: 32; cornerRadius: 16
                        interactive: true
                        Text { anchors.centerIn: parent; text: "󰑐"; font.family: Theme.fontIcon; font.pixelSize: 14; color: Theme.fgSurfaceVariant }
                        MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: FocusService.resetTimer() }
                    }
                }

                // Slim progress track
                Rectangle {
                    Layout.fillWidth: true
                    implicitHeight: 5
                    radius: 2.5
                    color: Qt.rgba(Theme.fgSurfaceVariant.r, Theme.fgSurfaceVariant.g, Theme.fgSurfaceVariant.b, 0.22)
                    Rectangle {
                        anchors.left: parent.left; anchors.top: parent.top; anchors.bottom: parent.bottom
                        width: parent.width * Math.max(0.0, Math.min(1.0, FocusService.progress || 0.0))
                        radius: 2.5
                        color: FocusService.phase === "focus" ? Theme.primary : Theme.tertiary
                    }
                }

                Text {
                    Layout.fillWidth: true
                    text: FocusService.pendingCount > 0
                        ? ("󰄲  " + FocusService.pendingCount + " todo  •  " + I18n.t("focusTab"))
                        : ("󰄬  " + I18n.t("focusTab"))
                    font.family: Theme.fontUi
                    font.pixelSize: 10
                    color: Theme.fgSurfaceVariant
                    elide: Text.ElideRight
                    MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: ShellState.openFocusPopup() }
                }
            }
        }

        // ======================================================
        // 7. STICKY NOTE DESKTOP WIDGET (live synced with Super+G notes.txt!)
        // ======================================================
        DraggableCard {
            id: notesCard
            canvasItem: deskCanvas
            backdrop: deskBackdrop
            visible: ShellState.wNotes
            widgetKey: "wNotes"
            normX: ShellState.wNotesX
            normY: ShellState.wNotesY
            width: 280
            height: 164
            cornerRadius: 26

            ColumnLayout {
                anchors.fill: parent
                anchors.margins: 16
                spacing: 8

                RowLayout {
                    Layout.fillWidth: true
                    spacing: 7
                    Text { text: "󰠮"; font.family: Theme.fontIcon; font.pixelSize: 16; color: Theme.tertiary }
                    Text {
                        text: I18n.t("wNotesLabel")
                        font.family: Theme.fontUi
                        font.pixelSize: 12
                        font.weight: Font.DemiBold
                        color: Theme.fgSurface
                        Layout.fillWidth: true
                    }
                    GlassPill {
                        implicitWidth: 26; implicitHeight: 26; cornerRadius: 13; interactive: true
                        Text { anchors.centerIn: parent; text: "󰏫"; font.family: Theme.fontIcon; font.pixelSize: 12; color: Theme.primary }
                        MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: ShellState.toggleNotes() }
                    }
                }

                Text {
                    Layout.fillWidth: true
                    Layout.fillHeight: true
                    text: deskWin.notePreviewText.length > 0 ? deskWin.notePreviewText : I18n.t("wNotesEmpty")
                    font.family: Theme.fontUi
                    font.pixelSize: 11
                    color: deskWin.notePreviewText.length > 0 ? Theme.fgSurface : Theme.fgSurfaceVariant
                    opacity: deskWin.notePreviewText.length > 0 ? 0.92 : 0.72
                    wrapMode: Text.WordWrap
                    elide: Text.ElideRight
                    maximumLineCount: 6

                    MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: ShellState.toggleNotes() }
                }
            }
        }

        // ======================================================
        // 8. QUICK LAUNCH PAD DESKTOP WIDGET
        // ======================================================
        DraggableCard {
            id: launchCard
            canvasItem: deskCanvas
            backdrop: deskBackdrop
            visible: ShellState.wQuickLaunch
            widgetKey: "wQuickLaunch"
            normX: ShellState.wQuickLaunchX
            normY: ShellState.wQuickLaunchY
            width: 280
            height: 122
            cornerRadius: 26

            ColumnLayout {
                anchors.fill: parent
                anchors.margins: 15
                spacing: 10

                RowLayout {
                    Layout.fillWidth: true
                    spacing: 7
                    Text { text: ShellState.distroIcon; font.family: Theme.fontIcon; font.pixelSize: 14; color: Theme.primary }
                    Text {
                        text: I18n.t("wQuickLaunchLabel")
                        font.family: Theme.fontUi
                        font.pixelSize: 12
                        font.weight: Font.DemiBold
                        color: Theme.fgSurface
                        Layout.fillWidth: true
                    }
                }

                RowLayout {
                    Layout.fillWidth: true
                    spacing: 8

                    Repeater {
                        model: [
                            { icon: "󰆍", tip: "Terminal",   act: "term" },
                            { icon: "󰈹", tip: "Browser",    act: "browser" },
                            { icon: "󰸉", tip: "Wallpapers", act: "wall" },
                            { icon: "󰒓", tip: "Settings",   act: "settings" }
                        ]

                        GlassPill {
                            id: qlTile
                            required property var modelData
                            Layout.fillWidth: true
                            implicitHeight: 52
                            cornerRadius: 16
                            interactive: true

                            Text {
                                anchors.centerIn: parent
                                text: qlTile.modelData.icon
                                font.family: Theme.fontIcon
                                font.pixelSize: 21
                                color: Theme.primary
                            }

                            MouseArea {
                                anchors.fill: parent
                                cursorShape: Qt.PointingHandCursor
                                onClicked: {
                                    const a = qlTile.modelData.act;
                                    if (a === "term") Quickshell.execDetached(["kitty"]);
                                    else if (a === "browser") Quickshell.execDetached(["firefox"]);
                                    else if (a === "wall") ShellState.toggleWallpaperPicker();
                                    else if (a === "settings") ShellState.toggleSettings(0);
                                }
                            }
                        }
                    }
                }
            }
        }

        // ======================================================
        // FLOATING ARRANGE MODE BANNER (only when Arrange Mode is active)
        // ======================================================
        GlassPill {
            id: editBar
            visible: ShellState.desktopEditMode
            backdrop: deskBackdrop
            screenX: x
            screenY: y
            dropShadow: true
            anchors.horizontalCenter: parent.horizontalCenter
            anchors.bottom: parent.bottom
            anchors.bottomMargin: 88
            width: editRow.implicitWidth + 24
            height: 40
            cornerRadius: 20
            z: 80
            active: true

            RowLayout {
                id: editRow
                anchors.centerIn: parent
                spacing: 12

                Text {
                    text: "󰇘  " + I18n.t("dragHint")
                    font.family: Theme.fontUi
                    font.pixelSize: 12
                    font.weight: Font.Medium
                    color: Theme.fgSurface
                }

                GlassPill {
                    implicitWidth: resetBtnLbl.implicitWidth + 18
                    implicitHeight: 26
                    cornerRadius: 13
                    interactive: true
                    Text { id: resetBtnLbl; anchors.centerIn: parent; text: I18n.t("setResetLayout"); font.family: Theme.fontUi; font.pixelSize: 11; color: Theme.fgSurface }
                    MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: ShellState.resetWidgetPositions() }
                }

                GlassPill {
                    implicitWidth: 68
                    implicitHeight: 26
                    cornerRadius: 13
                    interactive: true
                    active: true
                    Text { anchors.centerIn: parent; text: "OK"; font.family: Theme.fontUi; font.pixelSize: 11; font.bold: true; color: Theme.fgPrimaryContainer }
                    MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: ShellState.desktopEditMode = false }
                }
            }
        }
    }
}
