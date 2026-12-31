import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import "../services"

Item {
    id: panel

    // Kova Island All-in-One Side Control Center (Umbra / Material You inspired)
    // Lazy-loaded inside Bar / VerticalBar when ShellState.controlCenterVisible && ShellState.useSideControlCenter
    // Single-surface Frosted Kawase blur or Solid Matte • 0 MB idle RAM • 0% idle GPU
    required property var screen

    readonly property bool barLeft:   ShellState.barPosition === "left"
    readonly property bool barRight:  ShellState.barPosition === "right"
    readonly property bool barBottom: ShellState.barPosition === "bottom"
    readonly property int  barH:      Math.max(34, Math.min(48, ShellState.barHeight || 42))
    readonly property int  barW:      Math.max(44, Math.min(54, barH + 4))
    readonly property int  edgePad:   14
    readonly property real cardWidth: 348
    readonly property real topOffset: (!barLeft && !barRight && !barBottom && ShellState.barStyle !== "island") ? (barH + 14) : edgePad
    readonly property real bottomReserve: (barBottom && ShellState.barStyle !== "island") ? (barH + 14) : edgePad
    readonly property real maxCardHeight: Math.max(460, (screen ? screen.height : 1080) - topOffset - bottomReserve)
    readonly property real naturalCardHeight: contentCol.implicitHeight + 36
    readonly property real cardHeight: Math.min(maxCardHeight, Math.max(520, naturalCardHeight))

    readonly property Item hitTarget: ccCard
    readonly property int  requiredWidth:  Math.ceil(barW + cardWidth + edgePad * 2)
    readonly property int  requiredHeight: Math.ceil(topOffset + cardHeight + edgePad)

    property bool isExpanded: false
    property bool ccEditMode: false
    property bool devicesOpen: false
    property int calYear: (new Date()).getFullYear()
    property int calMonth: (new Date()).getMonth() // 0..11

    // On-demand root disk usage (queried ONCE on open — zero background polling)
    property int diskPercent: 0
    property string diskLabel: "--"

    SystemClock {
        id: iccClock
        precision: SystemClock.Minutes
    }

    readonly property string formattedDate: {
        const d = iccClock.date;
        const lang = I18n.lang;
        const fullDays = {
            en: ["sunday", "monday", "tuesday", "wednesday", "thursday", "friday", "saturday"],
            pl: ["niedziela", "poniedziałek", "wtorek", "środa", "czwartek", "piątek", "sobota"],
            fr: ["dimanche", "lundi", "mardi", "mercredi", "jeudi", "vendredi", "samedi"],
            de: ["sonntag", "montag", "dienstag", "mittwoch", "donnerstag", "freitag", "samstag"],
            es: ["domingo", "lunes", "martes", "miércoles", "jueves", "viernes", "sábado"]
        };
        const days = fullDays[lang] || fullDays.en;
        const months = I18n.months;
        return days[d.getDay()] + ", " + d.getDate() + " " + String(months[d.getMonth()] || "").toLowerCase();
    }

    // 42-cell Monday-first calendar model
    readonly property var calendarCells: {
        const y = calYear;
        const m = calMonth;
        const first = new Date(y, m, 1);
        const startOffset = (first.getDay() + 6) % 7; // Mon = 0 .. Sun = 6
        const daysInMonth = new Date(y, m + 1, 0).getDate();
        const prevMonthDays = new Date(y, m, 0).getDate();
        const now = iccClock.date;
        const curY = now.getFullYear();
        const curM = now.getMonth();
        const curD = now.getDate();

        const cells = [];
        for (let i = 0; i < 42; i++) {
            const dayNum = i - startOffset + 1;
            if (dayNum < 1) {
                cells.push({ day: prevMonthDays + dayNum, inMonth: false, isToday: false });
            } else if (dayNum > daysInMonth) {
                cells.push({ day: dayNum - daysInMonth, inMonth: false, isToday: false });
            } else {
                cells.push({
                    day: dayNum,
                    inMonth: true,
                    isToday: (y === curY && m === curM && dayNum === curD)
                });
            }
        }
        return cells;
    }

    function shiftMonth(delta) {
        let nm = calMonth + delta;
        let ny = calYear;
        while (nm < 0) { nm += 12; ny -= 1; }
        while (nm > 11) { nm -= 12; ny += 1; }
        calMonth = nm;
        calYear = ny;
    }

    function resetCalendarToday() {
        const now = new Date();
        calYear = now.getFullYear();
        calMonth = now.getMonth();
    }

    Process {
        id: diskProc
        command: ["sh", "-c", "df -BG --output=pcent,used,size / | tail -n 1"]
        stdout: StdioCollector {
            id: diskCollector
            waitForEnd: true
            onStreamFinished: {
                const parts = String(diskCollector.text || "").trim().split(/\s+/);
                if (parts.length >= 3) {
                    panel.diskPercent = parseInt(parts[0].replace("%", ""), 10) || 0;
                    panel.diskLabel = parts[1] + "/" + parts[2];
                }
            }
        }
    }

    Component.onCompleted: {
        diskProc.running = true;
        NotificationService.markAllRead();
        Qt.callLater(() => { isExpanded = ShellState.controlCenterOpen; });
    }

    Connections {
        target: ShellState
        function onControlCenterOpenChanged() {
            panel.isExpanded = ShellState.controlCenterOpen;
            if (!ShellState.controlCenterOpen) panel.ccEditMode = false;
            if (ShellState.controlCenterOpen) {
                NotificationService.markAllRead();
                if (!diskProc.running) diskProc.running = true;
            }
        }
    }

    // Reusable compact Material You Quick Tile (Screenshot 3 style)
    component QuickTile: Rectangle {
        id: qtTile
        property string icon: ""
        property string label: ""
        property bool active: false
        signal clicked()
        signal rightClicked()

        Layout.fillWidth: true
        implicitHeight: 62
        radius: Theme.rMd
        clip: true
        color: active ? Theme.primary : (qtM.containsMouse ? Theme.tonalHigh : Theme.tonalMid)
        scale: qtM.pressed ? 0.95 : 1.0

        Behavior on color { ColorAnimation { duration: ShellState.animMs(130); easing.type: Easing.OutCubic } }
        Behavior on scale { NumberAnimation { duration: ShellState.animMs(95); easing.type: Easing.OutCubic } }

        StateLayer {
            rippleColor: qtTile.active ? Theme.contrastInk(Theme.primary) : Theme.fgSurface
            maxOpacity: 0.14
        }

        ColumnLayout {
            anchors.centerIn: parent
            spacing: 5
            Text {
                Layout.alignment: Qt.AlignHCenter
                text: qtTile.icon
                font.family: Theme.fontIcon
                font.pixelSize: 17
                color: qtTile.active ? Theme.contrastInk(Theme.primary) : Theme.fgSurface
                Behavior on color { ColorAnimation { duration: ShellState.animMs(120) } }
            }
            Text {
                Layout.alignment: Qt.AlignHCenter
                text: qtTile.label
                font.family: Theme.fontUi
                font.pixelSize: 10
                font.weight: qtTile.active ? Font.Bold : Font.Medium
                color: qtTile.active ? Theme.contrastInk(Theme.primary) : Theme.fgSurfaceVariant
                elide: Text.ElideRight
            }
        }

        MouseArea {
            id: qtM
            anchors.fill: parent
            hoverEnabled: true
            acceptedButtons: Qt.LeftButton | Qt.RightButton
            cursorShape: Qt.PointingHandCursor
            onClicked: mouse => {
                if (mouse.button === Qt.RightButton) qtTile.rightClicked();
                else qtTile.clicked();
            }
        }
    }

    // Reusable Material You Level Slider Row (Icon + Track/Thumb + Monospace %)
    component LevelRow: RowLayout {
        id: lvRow
        property string icon: ""
        property real value: 0.5
        property bool muted: false
        property string extraIcon: ""
        signal valueEdited(real newVal)
        signal iconClicked()
        signal extraClicked()

        Layout.fillWidth: true
        spacing: 10

        Rectangle {
            implicitWidth: 28
            implicitHeight: 28
            radius: Theme.rPill
            color: lvIcoM.containsMouse ? Theme.tonalHigh : "transparent"
            Text {
                anchors.centerIn: parent
                text: lvRow.icon
                font.family: Theme.fontIcon
                font.pixelSize: 15
                color: lvRow.muted ? Theme.errorColor : Theme.fgSurface
            }
            MouseArea {
                id: lvIcoM
                anchors.fill: parent
                hoverEnabled: true
                cursorShape: Qt.PointingHandCursor
                onClicked: lvRow.iconClicked()
            }
        }

        Item {
            id: lvTrack
            Layout.fillWidth: true
            implicitHeight: 22
            readonly property real clamped: Math.max(0.0, Math.min(1.0, lvRow.value))

            Rectangle {
                anchors.verticalCenter: parent.verticalCenter
                width: parent.width
                height: 6
                radius: 3
                color: Theme.tonalHigh
            }

            Rectangle {
                anchors.verticalCenter: parent.verticalCenter
                width: Math.max(6, parent.width * lvTrack.clamped)
                height: 6
                radius: 3
                color: lvRow.muted ? Theme.outline : Theme.primary
            }

            Rectangle {
                anchors.verticalCenter: parent.verticalCenter
                x: Math.max(0, Math.min(parent.width - width, parent.width * lvTrack.clamped - width * 0.5))
                width: lvDrag.pressed ? 16 : 14
                height: lvDrag.pressed ? 16 : 14
                radius: 8
                color: lvRow.muted ? Theme.outline : Theme.primary
                Behavior on width { NumberAnimation { duration: ShellState.animMs(90) } }
                Behavior on height { NumberAnimation { duration: ShellState.animMs(90) } }
            }

            MouseArea {
                id: lvDrag
                anchors.fill: parent
                hoverEnabled: true
                cursorShape: Qt.PointingHandCursor
                function applyX(mx) {
                    const f = Math.max(0.0, Math.min(1.0, mx / Math.max(1, width)));
                    lvRow.valueEdited(f);
                }
                onPressed: mouse => applyX(mouse.x)
                onPositionChanged: mouse => { if (pressed) applyX(mouse.x); }
                onWheel: wheel => {
                    const step = wheel.angleDelta.y > 0 ? 0.05 : -0.05;
                    lvRow.valueEdited(Math.max(0.0, Math.min(1.0, lvRow.value + step)));
                }
            }
        }

        Text {
            text: lvRow.muted ? "MUTE" : (Math.round(lvRow.value * 100) + "%")
            font.family: Theme.fontMono
            font.pixelSize: 10
            font.bold: true
            color: lvRow.muted ? Theme.errorColor : Theme.fgSurfaceVariant
            horizontalAlignment: Text.AlignRight
            Layout.preferredWidth: 34
        }

        Rectangle {
            visible: lvRow.extraIcon.length > 0
            implicitWidth: 24
            implicitHeight: 24
            radius: Theme.rPill
            color: lvExM.containsMouse ? Theme.primaryContainer : Theme.tonalMid
            Text {
                anchors.centerIn: parent
                text: lvRow.extraIcon
                font.family: Theme.fontIcon
                font.pixelSize: 12
                color: lvExM.containsMouse ? Theme.fgPrimaryContainer : Theme.primary
            }
            MouseArea {
                id: lvExM
                anchors.fill: parent
                hoverEnabled: true
                cursorShape: Qt.PointingHandCursor
                onClicked: lvRow.extraClicked()
            }
        }
    }

    // Reusable compact System Meter Row (CPU / RAM / DISK)
    component SysMeterRow: RowLayout {
        id: smRow
        property string label: ""
        property int percent: 0
        property string valueText: ""
        property color barColor: Theme.primary

        Layout.fillWidth: true
        spacing: 10

        Text {
            text: smRow.label
            font.family: Theme.fontMono
            font.pixelSize: 10
            font.bold: true
            color: Theme.fgSurfaceVariant
            Layout.preferredWidth: 34
        }

        Rectangle {
            Layout.fillWidth: true
            implicitHeight: 6
            radius: 3
            color: Theme.tonalHigh
            clip: true

            Rectangle {
                anchors.left: parent.left
                anchors.top: parent.top
                anchors.bottom: parent.bottom
                width: Math.max(4, parent.width * Math.max(0.0, Math.min(1.0, smRow.percent / 100.0)))
                radius: 3
                color: smRow.percent >= 88 ? Theme.errorColor : smRow.barColor
                Behavior on width { NumberAnimation { duration: ShellState.animMs(180); easing.type: Easing.OutCubic } }
            }
        }

        Text {
            text: smRow.valueText
            font.family: Theme.fontMono
            font.pixelSize: 10
            font.bold: true
            color: smRow.percent >= 88 ? Theme.errorColor : Theme.fgSurface
            horizontalAlignment: Text.AlignRight
            Layout.preferredWidth: 66
        }
    }

    // =========================================================================
    // FLOATING ALL-IN-ONE RIGHT-SIDE CONTROL CENTER CARD
    // =========================================================================
    Rectangle {
        id: ccCard
        x: panel.barLeft
            ? (panel.barW + panel.edgePad)
            : (panel.width - width - (panel.barRight ? (panel.barW + panel.edgePad) : panel.edgePad))
        y: panel.barBottom
            ? Math.max(panel.edgePad, panel.height - height - panel.bottomReserve)
            : panel.topOffset
        width: panel.cardWidth
        height: panel.cardHeight
        radius: Theme.rXl
        color: Theme.panelBg
        border.width: Theme.isSolid ? 1 : 0
        border.color: Theme.hairline
        clip: true

        opacity: panel.isExpanded ? 1.0 : 0.0
        scale: panel.isExpanded ? 1.0 : 0.96
        transform: Translate {
            x: panel.isExpanded ? 0 : (panel.barLeft ? -22 : 22)
            Behavior on x { NumberAnimation { duration: ShellState.animMs(210); easing.type: ShellState.animEase } }
        }
        Behavior on opacity { NumberAnimation { duration: ShellState.animMs(140); easing.type: Easing.OutCubic } }
        Behavior on scale { NumberAnimation { duration: ShellState.animMs(195); easing.type: ShellState.animEase } }

        FocusScope {
            anchors.fill: parent
            focus: panel.isExpanded
            Keys.onEscapePressed: {
                if (panel.ccEditMode) panel.ccEditMode = false;
                else ShellState.closeAll();
            }

            Flickable {
                anchors.fill: parent
                anchors.margins: 18
                contentHeight: contentCol.implicitHeight
                clip: true
                boundsBehavior: Flickable.StopAtBounds

                ColumnLayout {
                    id: contentCol
                    width: parent.width
                    spacing: 14

                    // 1. HERO CLOCK & LOCALIZED DATE
                    ColumnLayout {
                        Layout.fillWidth: true
                        spacing: 2

                        Text {
                            text: Qt.formatDateTime(
                                iccClock.date,
                                ShellState.use12hClock ? "hh:mm AP" : "HH:mm"
                            )
                            font.family: Theme.fontMono
                            font.pixelSize: 38
                            font.weight: Font.Bold
                            color: Theme.fgSurface
                        }

                        Text {
                            text: panel.formattedDate
                            font.family: Theme.fontUi
                            font.pixelSize: 12
                            font.weight: Font.Medium
                            color: Theme.fgSurfaceVariant
                            opacity: 0.84
                        }
                    }

                    // 2. EDITABLE QUICK TILES GRID (shared with ControlCenter, live pencil edit mode)
                    ColumnLayout {
                        Layout.fillWidth: true
                        spacing: 7

                        RowLayout {
                            Layout.fillWidth: true
                            Text {
                                text: I18n.t("iccQuick")
                                font.family: Theme.fontMono
                                font.pixelSize: 9
                                font.bold: true
                                font.letterSpacing: 1.3
                                color: Theme.fgSurfaceVariant
                                opacity: 0.68
                                Layout.fillWidth: true
                            }

                            Rectangle {
                                implicitWidth: iccEdRow.implicitWidth + 14
                                implicitHeight: 20
                                radius: 10
                                color: panel.ccEditMode ? Theme.primary : (iccEdM.containsMouse ? Theme.tonalHigh : Theme.tonalMid)
                                RowLayout {
                                    id: iccEdRow; anchors.centerIn: parent; spacing: 4
                                    Text { text: panel.ccEditMode ? "󰄬" : "󰏫"; font.family: Theme.fontIcon; font.pixelSize: 10; color: panel.ccEditMode ? Theme.contrastInk(Theme.primary) : Theme.primary }
                                    Text { text: panel.ccEditMode ? I18n.t("deskEditDone") : I18n.t("ccEditGridBtn"); font.family: Theme.fontUi; font.pixelSize: 9; font.weight: Font.Bold; color: panel.ccEditMode ? Theme.contrastInk(Theme.primary) : Theme.fgSurface }
                                }
                                MouseArea {
                                    id: iccEdM; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor
                                    onClicked: panel.ccEditMode = !panel.ccEditMode
                                }
                            }
                        }

                        ControlCenterTileGrid {
                            Layout.fillWidth: true
                            editMode: panel.ccEditMode
                            compactStyle: true
                            onExitEditRequested: panel.ccEditMode = false
                        }
                    }

                    // 2b. MINI MEDIA PLAYER (Shown automatically whenever MPRIS player is active)
                    Rectangle {
                        visible: MediaService.hasPlayer
                        Layout.fillWidth: true
                        implicitHeight: miniMedCol.implicitHeight + 20
                        radius: Theme.rMd
                        color: Theme.tonalLow
                        clip: true

                        // Subtle ambient album-art wash
                        RoundedImage {
                            anchors.fill: parent
                            radius: Theme.rMd
                            source: MediaService.artUrl
                            imageOpacity: MediaService.artUrl.length > 0 ? (Theme.isDark ? 0.14 : 0.08) : 0.0
                        }

                        ColumnLayout {
                            id: miniMedCol
                            anchors.left: parent.left
                            anchors.right: parent.right
                            anchors.top: parent.top
                            anchors.margins: 10
                            spacing: 6

                            RowLayout {
                                Layout.fillWidth: true
                                spacing: 10

                                // Album art thumbnail (click opens full Kova Hub + Lyrics)
                                Rectangle {
                                    implicitWidth: 44
                                    implicitHeight: 44
                                    radius: Theme.rSm
                                    color: Theme.tonalMid
                                    clip: true

                                    RoundedImage {
                                        anchors.fill: parent
                                        radius: Theme.rSm
                                        source: MediaService.artUrl
                                        sourceWidth: 96
                                        sourceHeight: 96
                                    }
                                    Text {
                                        visible: MediaService.artUrl.length === 0
                                        anchors.centerIn: parent
                                        text: "󰝚"
                                        font.family: Theme.fontIcon
                                        font.pixelSize: 18
                                        color: Theme.primary
                                    }
                                    MouseArea {
                                        anchors.fill: parent
                                        cursorShape: Qt.PointingHandCursor
                                        onClicked: ShellState.toggleMediaPopup()
                                    }
                                }

                                ColumnLayout {
                                    Layout.fillWidth: true
                                    spacing: 1
                                    Text {
                                        text: MediaService.title || I18n.t("unknownTrack")
                                        font.family: Theme.fontUi
                                        font.pixelSize: 12
                                        font.weight: Font.Bold
                                        color: Theme.fgSurface
                                        elide: Text.ElideRight
                                        Layout.fillWidth: true
                                    }
                                    Text {
                                        visible: MediaService.artist.length > 0
                                        text: MediaService.artist
                                        font.family: Theme.fontUi
                                        font.pixelSize: 10
                                        color: Theme.fgSurfaceVariant
                                        opacity: 0.80
                                        elide: Text.ElideRight
                                        Layout.fillWidth: true
                                    }
                                }

                                // Compact transport buttons
                                RowLayout {
                                    spacing: 4
                                    Rectangle {
                                        implicitWidth: 26; implicitHeight: 26; radius: 13
                                        color: icPrevM.containsMouse ? Theme.tonalHigh : "transparent"
                                        Text { anchors.centerIn: parent; text: "󰒮"; font.family: Theme.fontIcon; font.pixelSize: 13; color: Theme.fgSurface }
                                        MouseArea { id: icPrevM; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: MediaService.previous() }
                                    }
                                    Rectangle {
                                        implicitWidth: 32; implicitHeight: 32; radius: 16
                                        color: Theme.primary
                                        scale: icPlayM.pressed ? 0.92 : 1.0
                                        Behavior on scale { NumberAnimation { duration: ShellState.animMs(90) } }
                                        Text {
                                            anchors.centerIn: parent
                                            text: MediaService.isPlaying ? "󰏤" : "󰐊"
                                            font.family: Theme.fontIcon
                                            font.pixelSize: 15
                                            color: Theme.contrastInk(Theme.primary)
                                        }
                                        MouseArea { id: icPlayM; anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: MediaService.playPause() }
                                    }
                                    Rectangle {
                                        implicitWidth: 26; implicitHeight: 26; radius: 13
                                        color: icNextM.containsMouse ? Theme.tonalHigh : "transparent"
                                        Text { anchors.centerIn: parent; text: "󰒭"; font.family: Theme.fontIcon; font.pixelSize: 13; color: Theme.fgSurface }
                                        MouseArea { id: icNextM; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: MediaService.next() }
                                    }
                                }
                            }

                            // Android 13 / Material 3 Expressive Wavy Scrubber
                            WavyProgressBar {
                                visible: MediaService.length > 0
                                Layout.fillWidth: true
                                implicitHeight: 18
                                value: MediaService.length > 0 ? Math.max(0.0, Math.min(1.0, MediaService.smoothPosition / MediaService.length)) : 0.0
                                playing: MediaService.isPlaying
                                interactive: MediaService.canSeek
                                maxAmplitude: 2.8
                                onSeekRequested: frac => MediaService.seekTo(frac * MediaService.length)
                            }
                        }
                    }

                    // 2B. WIRELESS PERIPHERAL BATTERIES (UPower / HID++ — auto-shown when present)
                    ColumnLayout {
                        visible: PowerService.peripheralBatteries.length > 0
                        Layout.fillWidth: true
                        spacing: 6

                        Text {
                            text: I18n.t("ccPeripheralsTitle").toUpperCase()
                            font.family: Theme.fontMono
                            font.pixelSize: 9
                            font.bold: true
                            font.letterSpacing: 1.3
                            color: Theme.fgSurfaceVariant
                            opacity: 0.68
                        }

                        Flow {
                            Layout.fillWidth: true
                            spacing: 6

                            Repeater {
                                model: PowerService.peripheralBatteries

                                Rectangle {
                                    id: ipChip
                                    required property var modelData
                                    readonly property bool isLow: !modelData.charging && modelData.percent <= 20
                                    implicitWidth: ipRow.implicitWidth + 16
                                    implicitHeight: 28
                                    radius: 14
                                    color: isLow
                                        ? Qt.rgba(Theme.errorColor.r, Theme.errorColor.g, Theme.errorColor.b, 0.20)
                                        : Theme.tonalLow

                                    RowLayout {
                                        id: ipRow
                                        anchors.centerIn: parent
                                        spacing: 5
                                        Text {
                                            text: ipChip.modelData.icon || "󰂯"
                                            font.family: Theme.fontIcon
                                            font.pixelSize: 12
                                            color: ipChip.isLow ? Theme.errorColor : (ipChip.modelData.charging ? Theme.primary : Theme.tertiary)
                                        }
                                        Text {
                                            text: ipChip.modelData.name || ""
                                            font.family: Theme.fontUi
                                            font.pixelSize: 10
                                            font.weight: Font.Medium
                                            color: Theme.fgSurface
                                            elide: Text.ElideRight
                                            Layout.maximumWidth: 112
                                        }
                                        Text {
                                            text: (ipChip.modelData.charging ? "󱐋" : "") + ipChip.modelData.percent + "%"
                                            font.family: Theme.fontMono
                                            font.pixelSize: 10
                                            font.bold: true
                                            color: ipChip.isLow ? Theme.errorColor : (ipChip.modelData.charging ? Theme.primary : Theme.fgSurfaceVariant)
                                        }
                                    }
                                }
                            }
                        }
                    }

                    // 3. NOTIFICATIONS INLINE BOX
                    ColumnLayout {
                        Layout.fillWidth: true
                        spacing: 7

                        RowLayout {
                            Layout.fillWidth: true
                            Text {
                                text: I18n.t("iccNotifications")
                                font.family: Theme.fontMono
                                font.pixelSize: 9
                                font.bold: true
                                font.letterSpacing: 1.3
                                color: Theme.fgSurfaceVariant
                                opacity: 0.68
                                Layout.fillWidth: true
                            }
                            Text {
                                visible: NotificationService.history.length > 0
                                text: I18n.t("clear")
                                font.family: Theme.fontUi
                                font.pixelSize: 10
                                font.weight: Font.DemiBold
                                color: Theme.primary
                                MouseArea {
                                    anchors.fill: parent
                                    anchors.margins: -4
                                    cursorShape: Qt.PointingHandCursor
                                    onClicked: NotificationService.clearAll()
                                }
                            }
                        }

                        Rectangle {
                            Layout.fillWidth: true
                            implicitHeight: NotificationService.history.length === 0 ? 74 : (notifListCol.implicitHeight + 16)
                            radius: Theme.rMd
                            color: Theme.tonalLow

                            // Empty state ("You're all caught up")
                            ColumnLayout {
                                visible: NotificationService.history.length === 0
                                anchors.centerIn: parent
                                spacing: 5

                                Text {
                                    Layout.alignment: Qt.AlignHCenter
                                    text: NotificationService.dnd ? "󰂛" : "󰂚"
                                    font.family: Theme.fontIcon
                                    font.pixelSize: 18
                                    color: Theme.fgSurfaceVariant
                                    opacity: 0.68
                                }
                                Text {
                                    Layout.alignment: Qt.AlignHCenter
                                    text: NotificationService.dnd ? I18n.t("dndModeLabel") : I18n.t("iccCaughtUp")
                                    font.family: Theme.fontUi
                                    font.pixelSize: 11
                                    color: Theme.fgSurfaceVariant
                                    opacity: 0.78
                                }
                            }

                            // Latest 3 notifications
                            ColumnLayout {
                                id: notifListCol
                                visible: NotificationService.history.length > 0
                                anchors.left: parent.left
                                anchors.right: parent.right
                                anchors.top: parent.top
                                anchors.margins: 8
                                spacing: 6

                                Repeater {
                                    model: ShellState.notifGroupByApp
                                        ? NotificationService.groupedHistory.slice(0, 4)
                                        : NotificationService.history.slice(0, 4)

                                    Rectangle {
                                        id: nItem
                                        required property var modelData
                                        readonly property bool isGrp: ShellState.notifGroupByApp && Array.isArray(modelData.items)
                                        readonly property var lead: isGrp ? modelData.items[0] : modelData
                                        readonly property int cnt: isGrp ? modelData.items.length : 1

                                        Layout.fillWidth: true
                                        implicitHeight: nItemRow.implicitHeight + 12
                                        radius: Theme.rSm
                                        color: Theme.tonalMid

                                        RowLayout {
                                            id: nItemRow
                                            anchors.left: parent.left
                                            anchors.right: parent.right
                                            anchors.verticalCenter: parent.verticalCenter
                                            anchors.leftMargin: 10
                                            anchors.rightMargin: 8
                                            spacing: 8

                                            // Strictly guarded thumbnail (only visible when status === Image.Ready -> zero missing-texture!)
                                            Rectangle {
                                                readonly property string thumbUrl: !ShellState.notifPrivacy
                                                    ? NotificationService.safeImageUrl(nItem.lead.image, !!nItem.lead.notif)
                                                    : ""
                                                visible: thumbUrl.length > 0 && iccNotifImg.status === Image.Ready
                                                implicitWidth: 36
                                                implicitHeight: 36
                                                radius: Theme.rXs
                                                color: Theme.tonalHigh
                                                clip: true

                                                Image {
                                                    id: iccNotifImg
                                                    anchors.fill: parent
                                                    source: parent.thumbUrl
                                                    visible: status === Image.Ready
                                                    sourceSize.width: 96
                                                    sourceSize.height: 96
                                                    fillMode: Image.PreserveAspectCrop
                                                    asynchronous: true
                                                    cache: false
                                                }
                                            }

                                            ColumnLayout {
                                                Layout.fillWidth: true
                                                spacing: 1
                                                RowLayout {
                                                    Layout.fillWidth: true
                                                    spacing: 6
                                                    Text {
                                                        text: nItem.lead.appName || "Kova"
                                                        font.family: Theme.fontMono
                                                        font.pixelSize: 9
                                                        font.bold: true
                                                        color: Theme.primary
                                                        elide: Text.ElideRight
                                                        Layout.fillWidth: true
                                                    }
                                                    Rectangle {
                                                        visible: nItem.cnt > 1
                                                        implicitWidth: iccGrpCnt.implicitWidth + 10
                                                        implicitHeight: 15
                                                        radius: 8
                                                        color: Theme.primaryContainer
                                                        Text {
                                                            id: iccGrpCnt
                                                            anchors.centerIn: parent
                                                            text: String(nItem.cnt)
                                                            font.family: Theme.fontMono
                                                            font.pixelSize: 9
                                                            font.bold: true
                                                            color: Theme.fgPrimaryContainer
                                                        }
                                                    }
                                                    Text {
                                                        text: nItem.lead.time || ""
                                                        font.family: Theme.fontMono
                                                        font.pixelSize: 9
                                                        color: Theme.fgSurfaceVariant
                                                        opacity: 0.65
                                                    }
                                                }
                                                Text {
                                                    text: nItem.lead.summary || ""
                                                    font.family: Theme.fontUi
                                                    font.pixelSize: 11
                                                    font.weight: Font.DemiBold
                                                    color: Theme.fgSurface
                                                    elide: Text.ElideRight
                                                    Layout.fillWidth: true
                                                }
                                                Text {
                                                    visible: (nItem.lead.body || "").length > 0
                                                    text: nItem.lead.body || ""
                                                    font.family: Theme.fontUi
                                                    font.pixelSize: 10
                                                    color: Theme.fgSurfaceVariant
                                                    opacity: 0.78
                                                    elide: Text.ElideRight
                                                    Layout.fillWidth: true
                                                }
                                            }

                                            Text {
                                                text: "󰅖"
                                                font.family: Theme.fontIcon
                                                font.pixelSize: 12
                                                color: Theme.fgSurfaceVariant
                                                opacity: 0.72
                                                MouseArea {
                                                    anchors.fill: parent
                                                    anchors.margins: -5
                                                    cursorShape: Qt.PointingHandCursor
                                                    onClicked: {
                                                        if (nItem.isGrp && nItem.cnt > 1) NotificationService.clearAppGroup(nItem.modelData.appName);
                                                        else NotificationService.removeFromHistory(nItem.lead.uid);
                                                    }
                                                }
                                            }
                                        }
                                    }
                                }
                            }
                        }
                    }

                    // 4. LEVELS (Volume + EQ + Output/BT Switcher, plus Brightness/Mic)
                    ColumnLayout {
                        Layout.fillWidth: true
                        spacing: 7

                        RowLayout {
                            Layout.fillWidth: true
                            spacing: 6

                            Text {
                                text: I18n.t("iccLevels")
                                font.family: Theme.fontMono
                                font.pixelSize: 9
                                font.bold: true
                                font.letterSpacing: 1.3
                                color: Theme.fgSurfaceVariant
                                opacity: 0.68
                                Layout.fillWidth: true
                            }

                            // Quick Audio Output & Bluetooth Device Switcher toggle pill
                            Rectangle {
                                implicitWidth: Math.min(180, devChipRow.implicitWidth + 16)
                                implicitHeight: 22
                                radius: Theme.rPill
                                color: panel.devicesOpen ? Theme.primaryContainer : (devChipM.containsMouse ? Theme.tonalHigh : Theme.tonalMid)
                                Behavior on color { ColorAnimation { duration: ShellState.animMs(110) } }

                                RowLayout {
                                    id: devChipRow
                                    anchors.centerIn: parent
                                    spacing: 4
                                    Text {
                                        text: NetworkService.btConnectedCount > 0 ? "󰂱" : AudioService.hardwareSinkIcon
                                        font.family: Theme.fontIcon
                                        font.pixelSize: 11
                                        color: panel.devicesOpen ? Theme.fgPrimaryContainer : Theme.primary
                                    }
                                    Text {
                                        text: AudioService.sinkName
                                        font.family: Theme.fontUi
                                        font.pixelSize: 10
                                        font.weight: Font.Medium
                                        color: panel.devicesOpen ? Theme.fgPrimaryContainer : Theme.fgSurface
                                        Layout.maximumWidth: 122
                                        elide: Text.ElideRight
                                    }
                                    Text {
                                        text: panel.devicesOpen ? "󰅃" : "󰅀"
                                        font.family: Theme.fontIcon
                                        font.pixelSize: 11
                                        color: panel.devicesOpen ? Theme.fgPrimaryContainer : Theme.fgSurfaceVariant
                                    }
                                }

                                MouseArea {
                                    id: devChipM
                                    anchors.fill: parent
                                    hoverEnabled: true
                                    cursorShape: Qt.PointingHandCursor
                                    onClicked: {
                                        panel.devicesOpen = !panel.devicesOpen;
                                        if (panel.devicesOpen) NetworkService.refreshBt();
                                    }
                                }
                            }
                        }

                        // Expandable Inline Audio Outputs & Bluetooth Switcher
                        Rectangle {
                            visible: panel.devicesOpen
                            Layout.fillWidth: true
                            implicitHeight: devDropCol.implicitHeight + 16
                            radius: Theme.rMd
                            color: Theme.tonalLow

                            ColumnLayout {
                                id: devDropCol
                                anchors.left: parent.left
                                anchors.right: parent.right
                                anchors.top: parent.top
                                anchors.margins: 8
                                spacing: 5

                                // PipeWire Audio Sinks
                                Repeater {
                                    model: AudioService.sinks
                                    Rectangle {
                                        id: skItem
                                        required property var modelData
                                        readonly property bool isCur: !!(modelData && AudioService.activeHardwareSink && AudioService.activeHardwareSink.name === modelData.name)
                                        Layout.fillWidth: true
                                        implicitHeight: 28
                                        radius: Theme.rSm
                                        color: isCur ? Theme.primaryContainer : (skM.containsMouse ? Theme.tonalHigh : "transparent")

                                        RowLayout {
                                            anchors.fill: parent
                                            anchors.leftMargin: 8; anchors.rightMargin: 8
                                            spacing: 7
                                            Text { text: skItem.isCur ? "󰄬" : "󰓃"; font.family: Theme.fontIcon; font.pixelSize: 12; color: skItem.isCur ? Theme.fgPrimaryContainer : Theme.fgSurfaceVariant }
                                            Text {
                                                text: AudioService.nodeLabel(skItem.modelData, I18n.t("outputFallback"))
                                                font.family: Theme.fontUi; font.pixelSize: 11
                                                font.weight: skItem.isCur ? Font.DemiBold : Font.Normal
                                                color: skItem.isCur ? Theme.fgPrimaryContainer : Theme.fgSurface
                                                elide: Text.ElideRight; Layout.fillWidth: true
                                            }
                                        }
                                        MouseArea { id: skM; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: AudioService.setDefaultSink(skItem.modelData) }
                                    }
                                }

                                // Bluetooth Quick Row + Paired Devices
                                RowLayout {
                                    Layout.fillWidth: true
                                    Layout.topMargin: 3
                                    Layout.leftMargin: 6
                                    Layout.rightMargin: 6
                                    spacing: 6
                                    Text { text: NetworkService.btIcon + " " + I18n.t("netBt"); font.family: Theme.fontMono; font.pixelSize: 9; font.bold: true; color: Theme.fgSurfaceVariant; Layout.fillWidth: true }
                                    Text {
                                        text: NetworkService.btPowered ? I18n.t("netOn") : I18n.t("netOff")
                                        font.family: Theme.fontMono; font.pixelSize: 9; font.bold: true
                                        color: NetworkService.btPowered ? Theme.primary : Theme.outline
                                        MouseArea { anchors.fill: parent; anchors.margins: -4; cursorShape: Qt.PointingHandCursor; onClicked: NetworkService.toggleBluetooth() }
                                    }
                                }

                                Repeater {
                                    model: NetworkService.btPowered ? NetworkService.btDevices.slice(0, 4) : []
                                    Rectangle {
                                        id: btItem
                                        required property var modelData
                                        Layout.fillWidth: true
                                        implicitHeight: 28
                                        radius: Theme.rSm
                                        color: modelData.connected ? Theme.primaryContainer : (btM.containsMouse ? Theme.tonalHigh : "transparent")

                                        RowLayout {
                                            anchors.fill: parent
                                            anchors.leftMargin: 8; anchors.rightMargin: 8
                                            spacing: 7
                                            Text { text: btItem.modelData.connected ? "󰂱" : "󰂯"; font.family: Theme.fontIcon; font.pixelSize: 12; color: btItem.modelData.connected ? Theme.fgPrimaryContainer : Theme.fgSurfaceVariant }
                                            Text {
                                                text: btItem.modelData.name || btItem.modelData.mac
                                                font.family: Theme.fontUi; font.pixelSize: 11
                                                font.weight: btItem.modelData.connected ? Font.DemiBold : Font.Normal
                                                color: btItem.modelData.connected ? Theme.fgPrimaryContainer : Theme.fgSurface
                                                elide: Text.ElideRight; Layout.fillWidth: true
                                            }
                                            Text {
                                                visible: btItem.modelData.battery >= 0
                                                text: btItem.modelData.battery + "%"
                                                font.family: Theme.fontMono; font.pixelSize: 9; font.bold: true
                                                color: btItem.modelData.connected ? Theme.fgPrimaryContainer : Theme.fgSurfaceVariant
                                            }
                                        }
                                        MouseArea { id: btM; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: NetworkService.toggleBtDevice(btItem.modelData) }
                                    }
                                }
                            }
                        }

                        ColumnLayout {
                            Layout.fillWidth: true
                            spacing: 6

                            LevelRow {
                                icon: AudioService.volumeIcon
                                value: AudioService.volume
                                muted: AudioService.muted
                                extraIcon: "󰺢"
                                onValueEdited: v => AudioService.setVolume(v)
                                onIconClicked: AudioService.toggleMute()
                                onExtraClicked: ShellState.toggleAudioPopup()
                            }

                            LevelRow {
                                visible: PowerService.hasBrightness
                                icon: PowerService.brightnessIcon
                                value: PowerService.brightness
                                muted: false
                                onValueEdited: v => PowerService.setBrightness(v)
                                onIconClicked: ShellState.toggleSettings(6)
                            }

                            LevelRow {
                                visible: !PowerService.hasBrightness && AudioService.micReady
                                icon: AudioService.micIcon
                                value: AudioService.micVolume
                                muted: AudioService.micMuted
                                onValueEdited: v => AudioService.setMicVolume(v)
                                onIconClicked: AudioService.toggleMicMute()
                            }
                        }
                    }

                    // 5. INLINE COMPACT CALENDAR
                    ColumnLayout {
                        Layout.fillWidth: true
                        spacing: 8

                        Text {
                            text: I18n.t("iccCalendar")
                            font.family: Theme.fontMono
                            font.pixelSize: 9
                            font.bold: true
                            font.letterSpacing: 1.3
                            color: Theme.fgSurfaceVariant
                            opacity: 0.68
                        }

                        // Month & Year Navulators
                        RowLayout {
                            Layout.fillWidth: true
                            spacing: 6

                            RowLayout {
                                spacing: 8
                                Text {
                                    text: "󰅁"
                                    font.family: Theme.fontIcon
                                    font.pixelSize: 13
                                    color: Theme.fgSurfaceVariant
                                    MouseArea { anchors.fill: parent; anchors.margins: -4; cursorShape: Qt.PointingHandCursor; onClicked: panel.shiftMonth(-1) }
                                }
                                Text {
                                    text: I18n.months[panel.calMonth] || ""
                                    font.family: Theme.fontUi
                                    font.pixelSize: 12
                                    font.weight: Font.DemiBold
                                    color: Theme.fgSurface
                                    MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: panel.resetCalendarToday() }
                                }
                                Text {
                                    text: "󰅂"
                                    font.family: Theme.fontIcon
                                    font.pixelSize: 13
                                    color: Theme.fgSurfaceVariant
                                    MouseArea { anchors.fill: parent; anchors.margins: -4; cursorShape: Qt.PointingHandCursor; onClicked: panel.shiftMonth(1) }
                                }
                            }

                            Item { Layout.fillWidth: true }

                            RowLayout {
                                spacing: 8
                                Text {
                                    text: "󰅁"
                                    font.family: Theme.fontIcon
                                    font.pixelSize: 13
                                    color: Theme.fgSurfaceVariant
                                    MouseArea { anchors.fill: parent; anchors.margins: -4; cursorShape: Qt.PointingHandCursor; onClicked: panel.calYear -= 1 }
                                }
                                Text {
                                    text: String(panel.calYear)
                                    font.family: Theme.fontMono
                                    font.pixelSize: 12
                                    font.bold: true
                                    color: Theme.fgSurface
                                    MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: panel.resetCalendarToday() }
                                }
                                Text {
                                    text: "󰅂"
                                    font.family: Theme.fontIcon
                                    font.pixelSize: 13
                                    color: Theme.fgSurfaceVariant
                                    MouseArea { anchors.fill: parent; anchors.margins: -4; cursorShape: Qt.PointingHandCursor; onClicked: panel.calYear += 1 }
                                }
                            }
                        }

                        // Weekday Header + 6x7 Day Grid
                        GridLayout {
                            Layout.fillWidth: true
                            columns: 7
                            rowSpacing: 3
                            columnSpacing: 2

                            Repeater {
                                model: I18n.weekdays
                                Text {
                                    required property string modelData
                                    Layout.fillWidth: true
                                    horizontalAlignment: Text.AlignHCenter
                                    text: modelData
                                    font.family: Theme.fontMono
                                    font.pixelSize: 9
                                    font.bold: true
                                    color: Theme.fgSurfaceVariant
                                    opacity: 0.60
                                }
                            }

                            Repeater {
                                model: panel.calendarCells
                                Rectangle {
                                    id: dayCell
                                    required property var modelData
                                    Layout.fillWidth: true
                                    implicitHeight: 24
                                    radius: 7
                                    color: modelData.isToday ? Theme.primary : "transparent"

                                    Text {
                                        anchors.centerIn: parent
                                        text: String(dayCell.modelData.day)
                                        font.family: Theme.fontMono
                                        font.pixelSize: 11
                                        font.bold: dayCell.modelData.isToday
                                        color: dayCell.modelData.isToday
                                            ? Theme.contrastInk(Theme.primary)
                                            : Theme.fgSurface
                                        opacity: dayCell.modelData.inMonth ? (dayCell.modelData.isToday ? 1.0 : 0.90) : 0.30
                                    }
                                }
                            }
                        }
                    }

                    // 6. SYSTEM METERS (CPU / RAM / DISK — click opens full System Monitor)
                    ColumnLayout {
                        Layout.fillWidth: true
                        spacing: 7

                        RowLayout {
                            Layout.fillWidth: true
                            Text {
                                text: I18n.t("iccSystem")
                                font.family: Theme.fontMono
                                font.pixelSize: 9
                                font.bold: true
                                font.letterSpacing: 1.3
                                color: Theme.fgSurfaceVariant
                                opacity: 0.68
                                Layout.fillWidth: true
                            }
                            Text {
                                text: "󰍹"
                                font.family: Theme.fontIcon
                                font.pixelSize: 12
                                color: Theme.fgSurfaceVariant
                                opacity: 0.70
                                MouseArea {
                                    anchors.fill: parent
                                    anchors.margins: -4
                                    cursorShape: Qt.PointingHandCursor
                                    onClicked: ShellState.toggleSysMon()
                                }
                            }
                        }

                        ColumnLayout {
                            Layout.fillWidth: true
                            spacing: 6

                            SysMeterRow {
                                label: "CPU"
                                percent: SystemStatsService.cpuPercent
                                valueText: SystemStatsService.cpuPercent + "%"
                                barColor: Theme.primary
                            }

                            SysMeterRow {
                                label: "RAM"
                                percent: SystemStatsService.ramPercent
                                valueText: SystemStatsService.ramUsed + "G"
                                barColor: Theme.secondary
                            }

                            SysMeterRow {
                                label: I18n.t("iccDisk")
                                percent: panel.diskPercent
                                valueText: panel.diskLabel
                                barColor: Theme.tertiary
                            }
                        }
                    }

                    // 7. SETTINGS FOOTER PILL
                    Rectangle {
                        Layout.fillWidth: true
                        Layout.topMargin: 2
                        implicitHeight: 38
                        radius: Theme.rPill
                        color: setFootM.containsMouse ? Theme.primary : Theme.tonalMid
                        Behavior on color { ColorAnimation { duration: ShellState.animMs(120) } }

                        RowLayout {
                            anchors.centerIn: parent
                            spacing: 7
                            Text {
                                text: "󰒓"
                                font.family: Theme.fontIcon
                                font.pixelSize: 14
                                color: setFootM.containsMouse ? Theme.contrastInk(Theme.primary) : Theme.primary
                            }
                            Text {
                                text: I18n.t("iccSettings")
                                font.family: Theme.fontUi
                                font.pixelSize: 12
                                font.weight: Font.DemiBold
                                color: setFootM.containsMouse ? Theme.contrastInk(Theme.primary) : Theme.fgSurface
                            }
                        }

                        MouseArea {
                            id: setFootM
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onClicked: ShellState.toggleSettings(0)
                        }
                    }
                }
            }
        }
    }
}
