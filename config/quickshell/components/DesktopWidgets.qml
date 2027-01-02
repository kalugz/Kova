import QtQuick
import QtQuick.Layouts
import QtQuick.Effects
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import "../services"

PanelWindow {
    id: deskWin

    // Modular draggable & scalable Desktop Layer Widgets
    // Normal mode: WlrLayer.Bottom (0% idle GPU, non-FBO-blur namespace).
    // Visual Edit Mode (SUPER + ALT + W): elevates cleanly to WlrLayer.Overlay with Exclusive keyboard shortcuts.
    WlrLayershell.namespace: "quickshell-glass-desktop"
    WlrLayershell.layer: deskWin.isStudioHost ? WlrLayer.Overlay : WlrLayer.Bottom
    WlrLayershell.keyboardFocus: deskWin.isStudioHost ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None
    exclusionMode: ExclusionMode.Ignore

    anchors {
        top: true
        bottom: true
        left: true
        right: true
    }

    color: "transparent"

    readonly property bool isStudioHost: ShellState.desktopEditMode
        && (!ShellState.desktopWidgetsAllMonitors || (Quickshell.screens.length > 0 && screen && Quickshell.screens[0].name === screen.name))
    property bool studioDrawerOpen: true

    readonly property string screenWallPath: {
        const sName = (deskWin.screen && deskWin.screen.name) ? String(deskWin.screen.name) : "";
        return ShellState.wallpaperForScreen(sName) || ShellState.currentWallpaper || "";
    }
    readonly property bool desktopDepthActive: ShellState.desktopDepthClock
        && ShellState.lockDepthEnabled
        && !ShellState.liveWallEnabled
        && ShellState.lockDepthMaskPath.length > 0
        && ShellState.lockDepthMaskWallpaper === screenWallPath
    readonly property url desktopDepthMaskUrl: desktopDepthActive
        ? ("file://" + encodeURI(ShellState.lockDepthMaskPath) + "?rev=" + ShellState.lockDepthRevision)
        : ""

    // Zoomed-out Studio Canvas viewport geometry (1:1 fullscreen in normal mode; exact aspect-fitted frame in Studio mode)
    readonly property real stageAvailLeft: 24
    readonly property real stageAvailTop: 76
    readonly property real stageAvailRight: studioDrawerOpen ? 344 : 24
    readonly property real stageAvailBottom: 82
    readonly property real stageBoxW: Math.max(320, width - stageAvailLeft - stageAvailRight)
    readonly property real stageBoxH: Math.max(200, height - stageAvailTop - stageAvailBottom)
    readonly property real stageAspect: width / Math.max(1, height)
    readonly property real stageFitW: Math.min(stageBoxW, stageBoxH * stageAspect)
    readonly property real stageFitH: stageFitW / Math.max(0.1, stageAspect)
    readonly property real stageX: isStudioHost ? Math.round(stageAvailLeft + (stageBoxW - stageFitW) * 0.5) : 0
    readonly property real stageY: isStudioHost ? Math.round(stageAvailTop + (stageBoxH - stageFitH) * 0.5) : 0
    readonly property real stageW: isStudioHost ? Math.round(stageFitW) : width
    readonly property real stageH: isStudioHost ? Math.round(stageFitH) : height
    readonly property real stageScale: stageW / Math.max(1, width)

    function widgetDimsFor(key) {
        if (!key) return null;
        if (widgetDims[key]) return widgetDims[key];
        if (ShellState.isPluginWidgetKey(key)) {
            const p = PluginManager.pluginByKey(key);
            if (p) return [Number(p.defaultWidth || 280), Number(p.defaultHeight || 140)];
        }
        return null;
    }

    readonly property var activePluginManifests: {
        const list = PluginManager.plugins || [];
        const out = [];
        for (let i = 0; i < list.length; i++) {
            const p = list[i];
            if (p && ShellState.isWidgetEnabled(p.key)) out.push(p);
        }
        return out;
    }

    readonly property var selectedWidgetStageRect: {
        const k = ShellState.selectedDesktopWidget;
        const dims = widgetDimsFor(k);
        if (!isStudioHost || ShellState.studioEditTab !== "desktop" || !k || !dims || !ShellState.isWidgetEnabled(k)) return null;
        const sc = ShellState.widgetScale(k);
        const effW = dims[0] * sc;
        const effH = dims[1] * sc;
        const cw = Math.max(1, width);
        const ch = Math.max(1, height);
        const availW = Math.max(1, cw - effW - 48);
        const availH = Math.max(1, ch - effH - 152);
        const normX = ShellState.widgetPosX(k);
        const normY = ShellState.widgetPosY(k);
        const cx = Math.max(24, Math.min(cw - effW - 24, Math.round((24 + normX * availW) / 8) * 8));
        const cy = Math.max(68, Math.min(ch - effH - 84, Math.round((68 + normY * availH) / 8) * 8));
        return {
            x: stageX + cx * stageScale,
            y: stageY + cy * stageScale,
            w: effW * stageScale,
            h: effH * stageScale,
            rawW: Math.round(effW),
            rawH: Math.round(effH)
        };
    }

    property bool guideCenterX: false
    property bool guideCenterY: false
    property int calYear: new Date().getFullYear()
    property int calMonth: new Date().getMonth()
    property string notePreviewText: ""

    readonly property var widgetDims: ({
        wClock: [392, 156],
        wWeather: [278, 118],
        wStats: [278, 132],
        wMedia: [372, 92],
        wCalendar: [278, 266],
        wFocus: [280, 150],
        wNotes: [280, 164],
        wQuickLaunch: [280, 122],
        wLyrics: [460, 132],
        wVisualizer: [380, 76],
        wPhoto: [196, 196],
        wCountdown: [176, 176],
        wWorldClock: [364, 114]
    })

    function nudgeSelectedWidget(dxPx, dyPx) {
        const k = ShellState.selectedDesktopWidget;
        const dims = widgetDimsFor(k);
        if (!k || !dims || ShellState.widgetLocked(k)) return;
        const sc = ShellState.widgetScale(k);
        const effW = dims[0] * sc;
        const effH = dims[1] * sc;
        const availW = Math.max(1, deskCanvas.width - effW - 48);
        const availH = Math.max(1, deskCanvas.height - effH - 152);
        const curX = 24 + ShellState.widgetPosX(k) * availW;
        const curY = 68 + ShellState.widgetPosY(k) * availH;
        const nextX = Math.max(24, Math.min(deskCanvas.width - effW - 24, curX + dxPx));
        const nextY = Math.max(68, Math.min(deskCanvas.height - effH - 84, curY + dyPx));
        ShellState.pushDesktopUndo();
        ShellState.setWidgetPos(k, (nextX - 24) / availW, (nextY - 68) / availH);
    }

    function countdownInfo(dateStr, nowDate) {
        const raw = String(dateStr || "").trim();
        const m = raw.match(/^(\d{4})-(\d{1,2})-(\d{1,2})$/);
        const now = nowDate || new Date();
        const todayUtc = Date.UTC(now.getFullYear(), now.getMonth(), now.getDate());
        let targetUtc = Date.UTC(now.getFullYear() + 1, 0, 1);
        if (m) {
            targetUtc = Date.UTC(parseInt(m[1], 10), parseInt(m[2], 10) - 1, parseInt(m[3], 10));
        }
        const diffDays = Math.round((targetUtc - todayUtc) / 86400000);
        if (diffDays > 0) return { num: String(diffDays), unit: diffDays === 1 ? I18n.t("wCountdownDay") : I18n.t("wCountdownDays") };
        if (diffDays === 0) return { num: "0", unit: I18n.t("wCountdownToday") };
        return { num: "+" + Math.abs(diffDays), unit: I18n.t("wCountdownAgo") };
    }

    function formatWorldEntry(tz, nowDate) {
        const cleanTz = String(tz || "UTC").trim();
        const parts = cleanTz.split("/");
        const city = (parts[parts.length - 1] || cleanTz).replace(/_/g, " ");
        const d = nowDate || new Date();
        try {
            const tf = new Intl.DateTimeFormat("en-GB", {
                timeZone: cleanTz,
                hour: "2-digit",
                minute: "2-digit",
                hour12: ShellState.use12hClock
            });
            const hf = new Intl.DateTimeFormat("en-GB", {
                timeZone: cleanTz,
                hour: "2-digit",
                hour12: false
            });
            const timeStr = tf.format(d);
            const hr = parseInt(hf.format(d), 10);
            const isDay = !isNaN(hr) && hr >= 6 && hr < 19;
            return { city: city, time: timeStr, isDay: isDay };
        } catch (e) {
            return { city: city, time: Qt.formatDateTime(d, "HH:mm"), isDay: true };
        }
    }

    FileView {
        id: deskNotesFile
        path: ShellState.wNotes ? (Quickshell.env("HOME") + "/.config/quickshell/notes.json") : ""
        watchChanges: ShellState.wNotes
        onFileChanged: reload()
        onLoaded: {
            const raw = text().trim();
            if (raw.length === 0) {
                deskWin.notePreviewText = "";
                return;
            }
            try {
                const parsed = JSON.parse(raw);
                if (parsed && Array.isArray(parsed.notes) && parsed.notes.length > 0) {
                    const idx = Math.max(0, Math.min(parsed.notes.length - 1, Number(parsed.activeIndex) || 0));
                    deskWin.notePreviewText = String(parsed.notes[idx].content || "").trim();
                    return;
                }
            } catch (e) {}
            deskWin.notePreviewText = raw;
        }
        onLoadFailed: {
            deskLegacyNotesFile.path = Quickshell.env("HOME") + "/.config/quickshell/notes.txt";
        }
        Component.onCompleted: {
            if (ShellState.wNotes) reload();
        }
    }

    FileView {
        id: deskLegacyNotesFile
        path: ""
        onLoaded: {
            if (deskWin.notePreviewText.length === 0) deskWin.notePreviewText = text().trim();
        }
    }

    Connections {
        target: ShellState
        function onWNotesChanged() {
            if (ShellState.wNotes) deskNotesFile.reload();
        }
        function onDesktopEditModeChanged() {
            if (!ShellState.desktopEditMode) {
                deskWin.guideCenterX = false;
                deskWin.guideCenterY = false;
            }
        }
    }

    // Pause behind-window Cava animations whenever any window covers this monitor's workspace (prevents full-screen GPU re-blur!)
    readonly property bool workspaceEmpty: !Compositor.hasWindowOnScreen(screen ? screen.name : "", false)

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

    readonly property var nextDeskHoliday: CalendarService.nextHolidayInMonth(calYear, calMonth, ShellState.lang)

    readonly property var calendarCells: {
        const y = calYear;
        const m = calMonth;
        const hols = CalendarService.holidaysForMonth(y, m, ShellState.lang) || {};
        const today = clock.date || new Date();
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

    // Lazy-loaded dark Studio Chrome backdrop (0 MB idle when desktopEditMode === false)
    Loader {
        active: deskWin.isStudioHost
        anchors.fill: parent
        z: 0
        sourceComponent: Rectangle {
            anchors.fill: parent
            color: Qt.rgba(Theme.surfaceContainerLowest.r, Theme.surfaceContainerLowest.g, Theme.surfaceContainerLowest.b, 0.94)

            MouseArea {
                anchors.fill: parent
                onClicked: {
                    ShellState.selectedDesktopWidget = "";
                    if (editHudLoader.item) editHudLoader.item.forceActiveFocus();
                }
            }
        }
    }

    // Zoomed-Out Interactive Studio Stage Frame (1:1 fullscreen with zero transform in normal mode!)
    Rectangle {
        id: deskStageFrame
        z: 10
        x: deskWin.stageX
        y: deskWin.stageY
        width: deskWin.stageW
        height: deskWin.stageH
        radius: deskWin.isStudioHost ? 24 : 0
        color: "transparent"
        clip: deskWin.isStudioHost

        Behavior on x { NumberAnimation { duration: ShellState.animMs(240); easing.type: Easing.OutExpo } }
        Behavior on y { NumberAnimation { duration: ShellState.animMs(240); easing.type: Easing.OutExpo } }
        Behavior on width { NumberAnimation { duration: ShellState.animMs(240); easing.type: Easing.OutExpo } }
        Behavior on height { NumberAnimation { duration: ShellState.animMs(240); easing.type: Easing.OutExpo } }
        Behavior on radius { NumberAnimation { duration: ShellState.animMs(220); easing.type: Easing.OutCubic } }

        // Lazy wallpaper preview inside the zoomed-out Desktop stage (cache: false -> 0 MB idle!)
        Loader {
            z: 0
            active: deskWin.isStudioHost && ShellState.studioEditTab === "desktop"
            anchors.fill: parent
            sourceComponent: Item {
                anchors.fill: parent
                Rectangle { anchors.fill: parent; color: Theme.surface }
                Image {
                    anchors.fill: parent
                    source: ShellState.currentWallpaper ? ("file://" + encodeURI(ShellState.currentWallpaper)) : ""
                    fillMode: Image.PreserveAspectCrop
                    asynchronous: true
                    cache: false
                    sourceSize.width: 1280
                    sourceSize.height: 720
                }
            }
        }

        // Lazy Lock Screen interactive live preview stage (mounted ONLY while on Lock Screen tab!)
        Loader {
            id: lockPreviewLoader
            z: 6
            active: deskWin.isStudioHost && ShellState.studioEditTab === "lockscreen"
            anchors.fill: parent
            sourceComponent: StudioLockPreview {}
        }

        // Lazy Dock interactive live preview stage (mounted ONLY while on Dock tab!)
        Loader {
            id: dockPreviewLoader
            z: 6
            active: deskWin.isStudioHost && ShellState.studioEditTab === "dock"
            anchors.fill: parent
            sourceComponent: StudioDockPreview {}
        }

        // Subtle crisp Studio stage border
        Rectangle {
            z: 20
            visible: deskWin.isStudioHost
            anchors.fill: parent
            radius: deskStageFrame.radius
            color: "transparent"
            border.width: 1.5
            border.color: Qt.rgba(Theme.primary.r, Theme.primary.g, Theme.primary.b, 0.36)
        }

        Item {
            id: deskCanvas
            z: 5
            visible: !deskWin.isStudioHost || ShellState.studioEditTab === "desktop"
            width: deskWin.width
            height: deskWin.height
            transformOrigin: ShellState.lockTransitioning ? Item.Center : Item.TopLeft
            scale: (deskStageFrame.width / Math.max(1, deskWin.width)) * (ShellState.lockTransitioning ? 0.965 : 1.0)
            opacity: ShellState.lockTransitioning ? 0.0 : 1.0
            Behavior on opacity { NumberAnimation { duration: ShellState.animMs(135); easing.type: Easing.OutCubic } }
            Behavior on scale { enabled: ShellState.lockTransitioning; NumberAnimation { duration: ShellState.animMs(135); easing.type: Easing.OutCubic } }

            // Lazy-loaded Desktop Wallpaper Depth Clock (sits BEHIND foreground wallpaper cutout with 0.00px LockScreen parity!)
            Loader {
                id: desktopDepthLoader
                active: deskWin.desktopDepthActive
                anchors.fill: parent
                z: 0
                sourceComponent: Item {
                    anchors.fill: parent

                    // Layer 1: Sculptural Giant Depth Clock (exact shared DepthClockView geometry as LockScreen.qml!)
                    DepthClockView {
                        z: 1
                        dateObj: clock.date
                        scaleFactor: 1.0
                        containerWidth: deskCanvas.width
                        showMetaLine: true
                        showGreeting: false
                        showBattery: true
                        anchors.horizontalCenter: parent.horizontalCenter
                        y: Math.max(16, Math.round(parent.height * Math.max(0.04, Math.min(0.42, ShellState.lockDepthClockY || 0.14))))
                    }

                    // Layer 2: Pre-computed Foreground Wallpaper Cutout PNG (transparent sky lets real wallpaper show through!)
                    Image {
                        z: 2
                        anchors.fill: parent
                        source: deskWin.desktopDepthMaskUrl
                        fillMode: Image.PreserveAspectCrop
                        asynchronous: true
                        cache: false
                        smooth: true
                        sourceSize.width: 1920
                        sourceSize.height: 1080
                    }
                }
            }

            // Lazy-loaded Visual Edit Mode backdrop + architectural 32px dot grid (z: 0 behind all widgets)
            Loader {
                active: deskWin.isStudioHost && ShellState.studioEditTab === "desktop"
                anchors.fill: parent
                z: 0.5
            sourceComponent: Item {
                anchors.fill: parent

                Rectangle {
                    anchors.fill: parent
                    color: Qt.rgba(Theme.surface.r, Theme.surface.g, Theme.surface.b, 0.22)
                }

                Canvas {
                    id: dotGridCanvas
                    anchors.fill: parent
                    visible: ShellState.desktopSnapGrid
                    property color dotCol: Qt.rgba(Theme.fgSurface.r, Theme.fgSurface.g, Theme.fgSurface.b, 0.16)
                    onWidthChanged: requestPaint()
                    onHeightChanged: requestPaint()
                    onDotColChanged: requestPaint()
                    onPaint: {
                        const ctx = getContext("2d");
                        ctx.reset();
                        ctx.fillStyle = dotCol;
                        const step = 32;
                        for (let y = 68; y < height - 64; y += step) {
                            for (let x = 24; x < width - 24; x += step) {
                                ctx.fillRect(x, y, 2, 2);
                            }
                        }
                    }
                }
            }
        }

        // Integrated empty-desktop click handler (RMB = Context Menu, LMB = dismiss open popups / deselect in Edit Mode)
        MouseArea {
            anchors.fill: parent
            z: 0
            acceptedButtons: Qt.LeftButton | Qt.RightButton
            onClicked: mouse => {
                if (ShellState.desktopEditMode) {
                    ShellState.selectedDesktopWidget = "";
                    if (editHudLoader.item) editHudLoader.item.forceActiveFocus();
                    return;
                }
                if (mouse.button === Qt.RightButton) {
                    ShellState.openDesktopMenu(deskWin.screen ? deskWin.screen.name : "", mouse.x, mouse.y);
                } else {
                    if (ShellState.desktopMenuOpen || ShellState.controlCenterOpen || ShellState.mediaPopupOpen || ShellState.audioPopupOpen || ShellState.sysMonOpen) {
                        ShellState.closeAll();
                    }
                }
            }
        }

        // Center Alignment Snap Guide Lines (only illuminated while dragging near exact canvas center)
        Rectangle {
            z: 70
            visible: ShellState.desktopEditMode && deskWin.guideCenterX
            anchors.top: parent.top
            anchors.bottom: parent.bottom
            x: Math.round(parent.width * 0.5)
            width: 1
            color: Theme.primary
            opacity: 0.78
        }

        Rectangle {
            z: 70
            visible: ShellState.desktopEditMode && deskWin.guideCenterY
            anchors.left: parent.left
            anchors.right: parent.right
            y: Math.round(parent.height * 0.5)
            height: 1
            color: Theme.primary
            opacity: 0.78
        }

        // ======================================================
        // 1. HERO CLOCK WIDGET (Lazy-loaded: 0 MB when disabled)
        // ======================================================
        Loader {
            active: ShellState.wClock
            anchors.fill: parent
            z: item ? item.cardZ : 1
            sourceComponent: Item {
                anchors.fill: parent
                readonly property real cardZ: clockCard.z
        DraggableCard {
            id: clockCard
            canvasItem: deskCanvas
            widgetKey: "wClock"
            widgetTitle: I18n.t("wClockShort")
            normX: ShellState.wClockX
            normY: ShellState.wClockY
            width: 392
            height: 156
            cornerRadius: 30
            onDragGuideChanged: (cx, cy) => { deskWin.guideCenterX = cx; deskWin.guideCenterY = cy; }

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

                    RollingClock {
                        text: deskWin.hoursStr
                        fontFamily: Theme.fontUi
                        pixelSize: 74
                        fontWeight: Font.Bold
                        textColor: Theme.fgSurface
                        animDuration: 360
                    }

                    Text {
                        text: ":"
                        font.family: Theme.fontUi
                        font.pixelSize: 66
                        font.weight: Font.Bold
                        color: Theme.primary
                        Layout.bottomMargin: 6
                    }

                    RollingClock {
                        text: deskWin.minsStr
                        fontFamily: Theme.fontUi
                        pixelSize: 74
                        fontWeight: Font.Light
                        textColor: Theme.fgSurface
                        animDuration: 360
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
                        RollingClock {
                            visible: ShellState.showClockSeconds
                            text: deskWin.secsStr
                            fontFamily: Theme.fontMono
                            pixelSize: 18
                            fontWeight: Font.Bold
                            textColor: Theme.primary
                            animDuration: 220
                        }
                    }
                }
            }
        }
            }
        }

        // ======================================================
        // 2. WEATHER WIDGET (Lazy-loaded: 0 MB when disabled)
        // ======================================================
        Loader {
            active: ShellState.wWeather
            anchors.fill: parent
            z: item ? item.cardZ : 1
            sourceComponent: Item {
                anchors.fill: parent
                readonly property real cardZ: weatherCard.z
        DraggableCard {
            id: weatherCard
            canvasItem: deskCanvas
            widgetKey: "wWeather"
            widgetTitle: I18n.t("wWeatherShort")
            normX: ShellState.wWeatherX
            normY: ShellState.wWeatherY
            width: 278
            height: 118
            cornerRadius: 26
            onDragGuideChanged: (cx, cy) => { deskWin.guideCenterX = cx; deskWin.guideCenterY = cy; }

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

                Rectangle { Layout.fillWidth: true; height: 1; color: Theme.tonalHigh }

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
            }
        }

        // ======================================================
        // 3. SYSTEM MONITOR WIDGET (Lazy-loaded: 0 MB when disabled)
        // ======================================================
        Loader {
            active: ShellState.wStats
            anchors.fill: parent
            z: item ? item.cardZ : 1
            sourceComponent: Item {
                anchors.fill: parent
                readonly property real cardZ: statsCard.z
        DraggableCard {
            id: statsCard
            canvasItem: deskCanvas
            widgetKey: "wStats"
            widgetTitle: I18n.t("wStatsShort")
            normX: ShellState.wStatsX
            normY: ShellState.wStatsY
            width: 278
            height: 132
            cornerRadius: 26
            onDragGuideChanged: (cx, cy) => { deskWin.guideCenterX = cx; deskWin.guideCenterY = cy; }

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
            }
        }

        // ======================================================
        // 4. NOW PLAYING / MEDIA WIDGET (Lazy-loaded: 0 MB & 0 Cava when disabled)
        // ======================================================
        Loader {
            active: ShellState.wMedia && (MediaService.hasPlayer || ShellState.desktopEditMode)
            anchors.fill: parent
            z: item ? item.cardZ : 1
            sourceComponent: Item {
                anchors.fill: parent
                readonly property real cardZ: mediaCard.z
        DraggableCard {
            id: mediaCard
            canvasItem: deskCanvas
            widgetKey: "wMedia"
            widgetTitle: I18n.t("wMediaShort")
            normX: ShellState.wMediaX
            normY: ShellState.wMediaY
            width: 372
            height: 92
            cornerRadius: 26
            onDragGuideChanged: (cx, cy) => { deskWin.guideCenterX = cx; deskWin.guideCenterY = cy; }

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
                        border.color: MediaService.isPlaying ? Theme.primary : Theme.tonalHigh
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
            }
        }

        // ======================================================
        // 5. MINI CALENDAR WIDGET (Lazy-loaded: 0 MB when disabled)
        // ======================================================
        Loader {
            active: ShellState.wCalendar
            anchors.fill: parent
            z: item ? item.cardZ : 1
            sourceComponent: Item {
                anchors.fill: parent
                readonly property real cardZ: calCard.z
        DraggableCard {
            id: calCard
            canvasItem: deskCanvas
            widgetKey: "wCalendar"
            widgetTitle: I18n.t("wCalendarShort")
            normX: ShellState.wCalendarX
            normY: ShellState.wCalendarY
            width: 278
            height: 266
            cornerRadius: 26
            onDragGuideChanged: (cx, cy) => { deskWin.guideCenterX = cx; deskWin.guideCenterY = cy; }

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
                            id: dCalCell
                            required property var modelData
                            readonly property var hol: modelData.holiday || null
                            readonly property bool isPubHol: !!(hol && hol.publicHoliday)
                            Layout.fillWidth: true
                            implicitHeight: 23
                            radius: 11.5
                            color: modelData.isToday
                                ? Theme.primary
                                : (isPubHol ? Qt.rgba(Theme.tertiary.r, Theme.tertiary.g, Theme.tertiary.b, 0.16) : "transparent")

                            Text {
                                anchors.centerIn: parent
                                anchors.verticalCenterOffset: dCalCell.hol ? -1 : 0
                                text: dCalCell.modelData.day
                                font.family: Theme.fontMono
                                font.pixelSize: 10
                                font.bold: dCalCell.modelData.isToday || dCalCell.isPubHol
                                color: dCalCell.modelData.isToday
                                    ? Theme.fgPrimary
                                    : (dCalCell.isPubHol ? Theme.tertiary : (dCalCell.modelData.inMonth ? Theme.fgSurface : Theme.outline))
                                opacity: dCalCell.modelData.inMonth ? 1.0 : 0.40
                            }

                            Rectangle {
                                visible: dCalCell.hol !== null
                                anchors.horizontalCenter: parent.horizontalCenter
                                anchors.bottom: parent.bottom
                                anchors.bottomMargin: 1.5
                                width: 3.5; height: 3.5; radius: 1.75
                                color: dCalCell.modelData.isToday ? Theme.fgPrimary : (dCalCell.isPubHol ? Theme.tertiary : Theme.secondary)
                            }
                        }
                    }
                }

                // Upcoming holiday footer inside Mini Calendar Widget
                RowLayout {
                    visible: deskWin.nextDeskHoliday !== null
                    Layout.fillWidth: true
                    spacing: 5
                    Text {
                        text: "󰃭"
                        font.family: Theme.fontIcon
                        font.pixelSize: 10
                        color: deskWin.nextDeskHoliday && deskWin.nextDeskHoliday.publicHoliday ? Theme.tertiary : Theme.secondary
                    }
                    Text {
                        text: deskWin.nextDeskHoliday ? (deskWin.nextDeskHoliday.day + " · " + deskWin.nextDeskHoliday.name) : ""
                        font.family: Theme.fontUi
                        font.pixelSize: 9
                        font.weight: Font.Medium
                        color: Theme.fgSurfaceVariant
                        elide: Text.ElideRight
                        Layout.fillWidth: true
                    }
                }
            }
        }
            }
        }

        // ======================================================
        // 6. FOCUS & POMODORO DESKTOP WIDGET (Lazy-loaded: 0 MB when disabled)
        // ======================================================
        Loader {
            active: ShellState.wFocus
            anchors.fill: parent
            z: item ? item.cardZ : 1
            sourceComponent: Item {
                anchors.fill: parent
                readonly property real cardZ: focusCard.z
        DraggableCard {
            id: focusCard
            canvasItem: deskCanvas
            widgetKey: "wFocus"
            widgetTitle: I18n.t("wFocusShort")
            normX: ShellState.wFocusX
            normY: ShellState.wFocusY
            width: 280
            height: 150
            cornerRadius: 26
            onDragGuideChanged: (cx, cy) => { deskWin.guideCenterX = cx; deskWin.guideCenterY = cy; }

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
            }
        }

        // ======================================================
        // 7. STICKY NOTE DESKTOP WIDGET (Lazy-loaded: 0 MB when disabled)
        // ======================================================
        Loader {
            active: ShellState.wNotes
            anchors.fill: parent
            z: item ? item.cardZ : 1
            sourceComponent: Item {
                anchors.fill: parent
                readonly property real cardZ: notesCard.z
        DraggableCard {
            id: notesCard
            canvasItem: deskCanvas
            widgetKey: "wNotes"
            widgetTitle: I18n.t("wNotesShort")
            normX: ShellState.wNotesX
            normY: ShellState.wNotesY
            width: 280
            height: 164
            cornerRadius: 26
            onDragGuideChanged: (cx, cy) => { deskWin.guideCenterX = cx; deskWin.guideCenterY = cy; }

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
            }
        }

        // ======================================================
        // 8. QUICK LAUNCH PAD DESKTOP WIDGET (Lazy-loaded: 0 MB when disabled)
        // ======================================================
        Loader {
            active: ShellState.wQuickLaunch
            anchors.fill: parent
            z: item ? item.cardZ : 1
            sourceComponent: Item {
                anchors.fill: parent
                readonly property real cardZ: launchCard.z
        DraggableCard {
            id: launchCard
            canvasItem: deskCanvas
            widgetKey: "wQuickLaunch"
            widgetTitle: I18n.t("wQuickLaunchShort")
            normX: ShellState.wQuickLaunchX
            normY: ShellState.wQuickLaunchY
            width: 280
            height: 122
            cornerRadius: 26
            onDragGuideChanged: (cx, cy) => { deskWin.guideCenterX = cx; deskWin.guideCenterY = cy; }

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
            }
        }

        // ======================================================
        // 9. BIG DESKTOP LYRICS WIDGET (Lazy-loaded, live synced karaoke typography, 0% extra GPU!)
        // ======================================================
        Loader {
            active: ShellState.wLyrics
            anchors.fill: parent
            z: item ? item.cardZ : 1
            sourceComponent: Item {
                anchors.fill: parent
                readonly property real cardZ: lyricsCard.z

                DraggableCard {
                    id: lyricsCard
                    canvasItem: deskCanvas
                    widgetKey: "wLyrics"
                    widgetTitle: I18n.t("wLyricsShort")
                    frameless: true
                    normX: ShellState.wLyricsX
                    normY: ShellState.wLyricsY
                    width: 520
                    height: 156
                    cornerRadius: 22
                    readonly property bool hasLive: MediaService.hasPlayer && MediaService.lyricsSynced && MediaService.currentLyricLine.length > 0
                    readonly property string prevLine: {
                        const idx = MediaService.currentLyricIndex;
                        if (!MediaService.lyricsSynced || idx <= 0 || !MediaService.lyricsLines) return "";
                        return MediaService.lyricsLines[idx - 1].text || "";
                    }
                    readonly property string nextLine: {
                        const idx = MediaService.currentLyricIndex;
                        if (!MediaService.lyricsSynced || idx < 0 || !MediaService.lyricsLines || idx + 1 >= MediaService.lyricsLines.length) return "";
                        return MediaService.lyricsLines[idx + 1].text || "";
                    }
                    visible: ShellState.desktopEditMode || (hasLive && deskWin.workspaceEmpty)
                    onDragGuideChanged: (cx, cy) => { deskWin.guideCenterX = cx; deskWin.guideCenterY = cy; }

                    Item {
                        id: deskLyricBox
                        anchors.fill: parent
                        anchors.leftMargin: 16
                        anchors.rightMargin: 16
                        anchors.topMargin: 16
                        anchors.bottomMargin: 12
                        clip: true

                        property real lineSlideY: 0
                        property real lineOpacity: 1.0
                        readonly property string curLineText: lyricsCard.hasLive ? MediaService.currentLyricLine : "We drive until the colors last"

                        onCurLineTextChanged: {
                            deskLyricAnim.stop();
                            if (lyricsCard.hasLive && curLineText.length > 0 && ShellState.animMs(1) > 0) {
                                deskLyricBox.lineSlideY = 7;
                                deskLyricBox.lineOpacity = 0.0;
                                deskLyricAnim.start();
                            } else {
                                deskLyricBox.lineSlideY = 0;
                                deskLyricBox.lineOpacity = 1.0;
                            }
                        }

                        ParallelAnimation {
                            id: deskLyricAnim
                            NumberAnimation { target: deskLyricBox; property: "lineSlideY"; from: 7; to: 0; duration: ShellState.animMs(210); easing.type: Easing.OutCubic }
                            NumberAnimation { target: deskLyricBox; property: "lineOpacity"; from: 0.0; to: 1.0; duration: ShellState.animMs(190); easing.type: Easing.OutCubic }
                        }

                        ColumnLayout {
                            anchors.left: parent.left
                            anchors.right: parent.right
                            anchors.verticalCenter: parent.verticalCenter
                            spacing: 6

                            // Subtle previous line context
                            Text {
                                visible: lyricsCard.hasLive && lyricsCard.prevLine.length > 0
                                Layout.fillWidth: true
                                text: lyricsCard.prevLine
                                font.family: Theme.fontUi
                                font.pixelSize: 13
                                font.weight: Font.Medium
                                color: Qt.rgba(1.0, 1.0, 1.0, 0.46)
                                wrapMode: Text.NoWrap
                                maximumLineCount: 1
                                elide: Text.ElideRight
                                style: Text.Raised
                                styleColor: Qt.rgba(0, 0, 0, 0.48)
                            }

                            // Active synced karaoke line (word-by-word sweep, crisp shadow, 0% extra GPU FBO!)
                            KaraokeLine {
                                Layout.fillWidth: true
                                width: deskLyricBox.width
                                singleLine: false
                                pixelSize: 25
                                text: deskLyricBox.curLineText
                                progress: lyricsCard.hasLive ? MediaService.currentLineProgress : 0.62
                                activeColor: Qt.tint("#ffffff", Qt.rgba(Theme.primary.r, Theme.primary.g, Theme.primary.b, 0.16))
                                dimColor: "#ffffff"
                                glowEnabled: false
                                textShadow: true
                                opacity: deskLyricBox.lineOpacity
                                transform: Translate { y: deskLyricBox.lineSlideY }
                            }

                            // Upcoming next line (or track meta at end of song)
                            Text {
                                Layout.fillWidth: true
                                text: lyricsCard.hasLive
                                    ? (lyricsCard.nextLine.length > 0 ? lyricsCard.nextLine : ("󰝚  " + MediaService.artist + "  ·  " + MediaService.title))
                                    : "Hold the quiet, let it glow"
                                font.family: Theme.fontUi
                                font.pixelSize: 14
                                font.weight: Font.Medium
                                color: Qt.rgba(1.0, 1.0, 1.0, 0.68)
                                wrapMode: Text.NoWrap
                                maximumLineCount: 1
                                elide: Text.ElideRight
                                style: Text.Raised
                                styleColor: Qt.rgba(0, 0, 0, 0.48)
                            }
                        }
                    }
                }
            }
        }

        // ======================================================
        // 10. TRANSPARENT DESKTOP CAVA VISUALIZER (Lazy-loaded, 0% idle GPU)
        // ======================================================
        Loader {
            active: ShellState.wVisualizer
            anchors.fill: parent
            z: item ? item.cardZ : 1
            sourceComponent: Item {
                anchors.fill: parent
                readonly property real cardZ: vizCard.z

                DraggableCard {
                    id: vizCard
                    canvasItem: deskCanvas
                    widgetKey: "wVisualizer"
                    widgetTitle: I18n.t("wVisualizerShort")
                    frameless: true
                    normX: ShellState.wVisualizerX
                    normY: ShellState.wVisualizerY
                    width: 380
                    height: 76
                    cornerRadius: 20
                    readonly property bool liveAudio: MediaService.isPlaying && deskWin.workspaceEmpty && !ShellState.gameMode
                    readonly property var demoWave: [24, 46, 70, 52, 86, 64, 92, 74, 80, 56, 88, 62, 72, 48, 38, 22]
                    visible: ShellState.desktopEditMode || liveAudio
                    onDragGuideChanged: (cx, cy) => { deskWin.guideCenterX = cx; deskWin.guideCenterY = cy; }

                    Row {
                        anchors.horizontalCenter: parent.horizontalCenter
                        anchors.bottom: parent.bottom
                        anchors.bottomMargin: 12
                        spacing: 9
                        height: 52

                        Repeater {
                            model: (vizCard.liveAudio || ShellState.desktopEditMode) ? 16 : 0

                            Item {
                                required property int index
                                width: 12
                                height: 52

                                Rectangle {
                                    anchors.bottom: parent.bottom
                                    anchors.left: parent.left
                                    anchors.right: parent.right
                                    readonly property real val: vizCard.liveAudio
                                        ? (MediaService.bars[parent.index] ?? 0)
                                        : (vizCard.demoWave[parent.index] ?? 30)
                                    height: Math.max(6, (val / 100.0) * 50)
                                    radius: 6
                                    gradient: Gradient {
                                        GradientStop { position: 0.0; color: Qt.rgba(Theme.primary.r, Theme.primary.g, Theme.primary.b, 0.94) }
                                        GradientStop { position: 1.0; color: Qt.rgba(Theme.tertiary.r, Theme.tertiary.g, Theme.tertiary.b, 0.72) }
                                    }
                                    Behavior on height { enabled: vizCard.liveAudio; NumberAnimation { duration: 65; easing.type: Easing.OutQuad } }
                                }
                            }
                        }
                    }
                }
            }
        }

        // ======================================================
        // 11. M3 EXPRESSIVE SCALLOPED PHOTO FRAME (Lazy-loaded, 0% idle GPU)
        // ======================================================
        Loader {
            active: ShellState.wPhoto
            anchors.fill: parent
            z: item ? item.cardZ : 1
            sourceComponent: Item {
                anchors.fill: parent
                readonly property real cardZ: photoCard.z

                DraggableCard {
                    id: photoCard
                    canvasItem: deskCanvas
                    widgetKey: "wPhoto"
                    widgetTitle: I18n.t("wPhotoShort")
                    frameless: true
                    normX: ShellState.wPhotoX
                    normY: ShellState.wPhotoY
                    width: 196
                    height: 196
                    cornerRadius: 28
                    readonly property string imgPath: String(ShellState.wPhotoPath || ShellState.currentWallpaper || "").trim()
                    onDragGuideChanged: (cx, cy) => { deskWin.guideCenterX = cx; deskWin.guideCenterY = cy; }

                    Item {
                        anchors.fill: parent
                        anchors.margins: 4

                        Image {
                            id: photoImg
                            anchors.fill: parent
                            source: photoCard.imgPath ? ("file://" + encodeURI(photoCard.imgPath)) : ""
                            fillMode: Image.PreserveAspectCrop
                            sourceSize.width: 420
                            sourceSize.height: 420
                            asynchronous: true
                            cache: false
                            visible: false
                        }

                        ScallopShape {
                            id: photoMask
                            anchors.fill: parent
                            lobes: 12
                            scallopDepth: 0.13
                            fillColor: "#ffffff"
                            visible: false
                            layer.enabled: true
                            layer.smooth: true
                        }

                        MultiEffect {
                            anchors.fill: parent
                            source: photoImg
                            maskEnabled: true
                            maskSource: photoMask
                            maskThresholdMin: 0.5
                            maskSpreadAtMin: 1.0
                            visible: photoImg.status === Image.Ready
                        }

                        // Fallback medallion when no image path is ready
                        ScallopShape {
                            anchors.fill: parent
                            visible: photoImg.status !== Image.Ready
                            lobes: 12
                            scallopDepth: 0.13
                            fillColor: Theme.panelBg
                        }

                        Text {
                            anchors.centerIn: parent
                            visible: photoImg.status !== Image.Ready
                            text: "󰋩"
                            font.family: Theme.fontIcon
                            font.pixelSize: 38
                            color: Theme.primary
                        }

                        // Crisp Matugen scalloped rim stroke
                        ScallopShape {
                            anchors.fill: parent
                            lobes: 12
                            scallopDepth: 0.13
                            fillColor: "transparent"
                            strokeColor: Qt.rgba(Theme.primary.r, Theme.primary.g, Theme.primary.b, 0.72)
                            strokeWidth: 2.5
                        }
                    }
                }
            }
        }

        // ======================================================
        // 12. M3 SCALLOPED COUNTDOWN MEDALLION (Lazy-loaded)
        // ======================================================
        Loader {
            active: ShellState.wCountdown
            anchors.fill: parent
            z: item ? item.cardZ : 1
            sourceComponent: Item {
                anchors.fill: parent
                readonly property real cardZ: cdCard.z

                DraggableCard {
                    id: cdCard
                    canvasItem: deskCanvas
                    widgetKey: "wCountdown"
                    widgetTitle: I18n.t("wCountdownShort")
                    frameless: true
                    normX: ShellState.wCountdownX
                    normY: ShellState.wCountdownY
                    width: 176
                    height: 176
                    cornerRadius: 28
                    readonly property var cdData: deskWin.countdownInfo(ShellState.wCountdownDate, clock.date)
                    onDragGuideChanged: (cx, cy) => { deskWin.guideCenterX = cx; deskWin.guideCenterY = cy; }

                    ScallopShape {
                        anchors.fill: parent
                        anchors.margins: 4
                        lobes: 12
                        scallopDepth: 0.12
                        fillColor: Theme.panelBg
                        strokeColor: Qt.rgba(Theme.primary.r, Theme.primary.g, Theme.primary.b, 0.48)
                        strokeWidth: 2
                    }

                    ColumnLayout {
                        anchors.centerIn: parent
                        width: parent.width - 42
                        spacing: 1

                        Text {
                            Layout.alignment: Qt.AlignHCenter
                            text: cdCard.cdData.num
                            font.family: Theme.fontUi
                            font.pixelSize: 42
                            font.weight: Font.Black
                            color: Theme.fgSurface
                        }

                        Text {
                            Layout.alignment: Qt.AlignHCenter
                            text: cdCard.cdData.unit
                            font.family: Theme.fontMono
                            font.pixelSize: 10
                            font.bold: true
                            color: Theme.primary
                        }

                        Text {
                            Layout.fillWidth: true
                            horizontalAlignment: Text.AlignHCenter
                            text: ShellState.wCountdownTitle || "Countdown"
                            font.family: Theme.fontUi
                            font.pixelSize: 11
                            font.weight: Font.DemiBold
                            color: Theme.fgSurfaceVariant
                            elide: Text.ElideRight
                        }
                    }
                }
            }
        }

        // ======================================================
        // 13. WORLD CLOCK WIDGET (Lazy-loaded, zero subprocesses)
        // ======================================================
        Loader {
            active: ShellState.wWorldClock
            anchors.fill: parent
            z: item ? item.cardZ : 1
            sourceComponent: Item {
                anchors.fill: parent
                readonly property real cardZ: wcCard.z

                DraggableCard {
                    id: wcCard
                    canvasItem: deskCanvas
                    widgetKey: "wWorldClock"
                    widgetTitle: I18n.t("wWorldClockShort")
                    normX: ShellState.wWorldClockX
                    normY: ShellState.wWorldClockY
                    width: 364
                    height: 114
                    cornerRadius: 26
                    readonly property var zoneList: String(ShellState.wWorldClockZonesCsv || "Europe/Warsaw,Europe/London,America/New_York,Asia/Tokyo")
                        .split(",")
                        .map(s => s.trim())
                        .filter(s => s.length > 0)
                        .slice(0, 4)
                    onDragGuideChanged: (cx, cy) => { deskWin.guideCenterX = cx; deskWin.guideCenterY = cy; }

                    ColumnLayout {
                        anchors.fill: parent
                        anchors.margins: 14
                        spacing: 8

                        RowLayout {
                            Layout.fillWidth: true
                            spacing: 6
                            Text { text: "󰅐"; font.family: Theme.fontIcon; font.pixelSize: 14; color: Theme.primary }
                            Text {
                                text: I18n.t("wWorldClockLabel")
                                font.family: Theme.fontUi
                                font.pixelSize: 11
                                font.weight: Font.DemiBold
                                color: Theme.fgSurface
                                Layout.fillWidth: true
                            }
                        }

                        RowLayout {
                            Layout.fillWidth: true
                            Layout.fillHeight: true
                            spacing: 6

                            Repeater {
                                model: wcCard.zoneList

                                Rectangle {
                                    id: wcTile
                                    required property string modelData
                                    readonly property var entry: deskWin.formatWorldEntry(modelData, clock.date)
                                    Layout.fillWidth: true
                                    Layout.fillHeight: true
                                    radius: 14
                                    color: Theme.tonalMid

                                    ColumnLayout {
                                        anchors.centerIn: parent
                                        width: parent.width - 8
                                        spacing: 2

                                        RowLayout {
                                            Layout.alignment: Qt.AlignHCenter
                                            spacing: 3
                                            Text {
                                                text: wcTile.entry.isDay ? "󰖨" : "󰖔"
                                                font.family: Theme.fontIcon
                                                font.pixelSize: 10
                                                color: wcTile.entry.isDay ? Theme.tertiary : Theme.primary
                                            }
                                            Text {
                                                text: wcTile.entry.city
                                                font.family: Theme.fontUi
                                                font.pixelSize: 10
                                                font.weight: Font.Medium
                                                color: Theme.fgSurfaceVariant
                                                elide: Text.ElideRight
                                                Layout.maximumWidth: wcTile.width - 22
                                            }
                                        }

                                        Text {
                                            Layout.alignment: Qt.AlignHCenter
                                            text: wcTile.entry.time
                                            font.family: Theme.fontMono
                                            font.pixelSize: 15
                                            font.bold: true
                                            color: Theme.fgSurface
                                        }
                                    }
                                }
                            }
                        }
                    }
                }
            }
        }

        // ======================================================
        // 14. CUSTOM QML WIDGET PLUGINS (Strictly lazy-loaded: ONLY active plugins mounted!)
        // ======================================================
        Repeater {
            model: deskWin.activePluginManifests

            Item {
                id: plugWrap
                required property var modelData
                readonly property string pKey: modelData.key
                anchors.fill: parent
                z: plugCard.z

                DraggableCard {
                    id: plugCard
                    canvasItem: deskCanvas
                    widgetKey: plugWrap.pKey
                    widgetTitle: plugWrap.modelData.name
                    normX: ShellState.widgetPosX(plugWrap.pKey)
                    normY: ShellState.widgetPosY(plugWrap.pKey)
                    width: plugWrap.modelData.defaultWidth
                    height: plugWrap.modelData.defaultHeight
                    cornerRadius: 24
                    onDragGuideChanged: (cx, cy) => { deskWin.guideCenterX = cx; deskWin.guideCenterY = cy; }

                    readonly property var pluginApi: PluginManager.buildPluginApi(
                        plugWrap.modelData,
                        plugCard.width,
                        plugCard.height,
                        ShellState.desktopEditMode
                    )

                    onPluginApiChanged: {
                        if (plugLoader.item && "kova" in plugLoader.item) {
                            plugLoader.item.kova = pluginApi;
                        }
                    }

                    Loader {
                        id: plugLoader
                        anchors.fill: parent
                        active: true
                        asynchronous: true
                        source: "file://" + encodeURI(plugWrap.modelData.entryPath) + "?rev=" + PluginManager.reloadRev
                        onLoaded: {
                            if (item && "kova" in item) {
                                item.kova = plugCard.pluginApi;
                            }
                        }
                        onStatusChanged: {
                            if (status === Loader.Error) {
                                console.warn("[Kova PluginManager] Failed to load plugin:", plugWrap.modelData.id, plugWrap.modelData.entryPath);
                            }
                        }
                    }

                    // Safe error fallback card — a broken plugin never crashes Kova Shell or the Bar
                    ColumnLayout {
                        visible: plugLoader.status === Loader.Error
                        anchors.fill: parent
                        anchors.margins: 14
                        spacing: 4

                        RowLayout {
                            Layout.fillWidth: true
                            spacing: 6
                            Text { text: "󰀦"; font.family: Theme.fontIcon; font.pixelSize: 15; color: Theme.errorColor }
                            Text {
                                text: plugWrap.modelData.name + " · Plugin Error"
                                font.family: Theme.fontUi; font.pixelSize: 12; font.bold: true
                                color: Theme.errorColor
                                elide: Text.ElideRight; Layout.fillWidth: true
                            }
                        }
                        Text {
                            text: "Check QML syntax in " + plugWrap.modelData.entry
                            font.family: Theme.fontMono; font.pixelSize: 10
                            color: Theme.fgSurfaceVariant
                            wrapMode: Text.Wrap
                            Layout.fillWidth: true
                        }
                    }
                }
            }
        }

        }
    }

    // ======================================================
    // LAZY-LOADED UNIFIED STUDIO CANVAS HUD (1:1 crisp overlay; 0 MB when closed!)
    // ======================================================
    Loader {
        id: editHudLoader
        active: deskWin.isStudioHost
        anchors.fill: parent
        z: 80
        sourceComponent: DesktopEditHud {
            drawerOpen: deskWin.studioDrawerOpen
            stageRect: Qt.rect(deskWin.stageX, deskWin.stageY, deskWin.stageW, deskWin.stageH)
            selectedRect: deskWin.selectedWidgetStageRect
            onDrawerOpenChanged: deskWin.studioDrawerOpen = drawerOpen
            onNudgeRequested: (dx, dy) => deskWin.nudgeSelectedWidget(dx, dy)
        }
    }
}
