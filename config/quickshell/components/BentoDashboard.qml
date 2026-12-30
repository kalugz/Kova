import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import "../services"

PanelWindow {
    id: dashWin

    // Kova Bento Dashboard (SUPER + H) — Caelestia / Material 3 Expressive Home Hub
    // Lazy-loaded via ShellState.dashboardOpen (0 MB idle RAM, 0% idle GPU, pure Qt Quick)
    WlrLayershell.namespace: "quickshell-glass-dashboard"
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.keyboardFocus: WlrKeyboardFocus.Exclusive
    exclusionMode: ExclusionMode.Ignore

    implicitWidth: Math.min(960, Math.max(820, (screen ? screen.width : 1920) - 48))
    implicitHeight: Math.min(572, Math.max(460, (screen ? screen.height : 1080) - 64))
    color: "transparent"

    property bool entered: false
    property string uptimeStr: ""
    property int diskPercent: 0
    property string diskLabel: "--"
    property string todoDraft: ""
    property int calYear: (new Date()).getFullYear()
    property int calMonth: (new Date()).getMonth()

    SystemClock {
        id: dashClock
        precision: SystemClock.Minutes
    }

    readonly property string greetingText: {
        const h = dashClock.date.getHours();
        if (h < 5 || h >= 22) return I18n.t("desktopGreetingNight");
        if (h < 12) return I18n.t("desktopGreetingMorning");
        if (h < 18) return I18n.t("desktopGreetingAfternoon");
        return I18n.t("desktopGreetingEvening");
    }

    readonly property string fullDateText: {
        const d = dashClock.date;
        const wd = I18n.weekdays[(d.getDay() + 6) % 7] || "";
        const mn = I18n.months[d.getMonth()] || "";
        return wd + ", " + d.getDate() + " " + mn + " " + d.getFullYear();
    }

    readonly property var calCells: {
        const y = calYear;
        const m = calMonth;
        const first = new Date(y, m, 1);
        const startOff = (first.getDay() + 6) % 7;
        const dim = new Date(y, m + 1, 0).getDate();
        const prevDim = new Date(y, m, 0).getDate();
        const now = dashClock.date;
        const out = [];
        for (let i = 0; i < 42; i++) {
            const dn = i - startOff + 1;
            if (dn < 1) out.push({ d: prevDim + dn, cur: false, today: false });
            else if (dn > dim) out.push({ d: dn - dim, cur: false, today: false });
            else out.push({ d: dn, cur: true, today: (y === now.getFullYear() && m === now.getMonth() && dn === now.getDate()) });
        }
        return out;
    }

    Process {
        id: dashInfoProc
        command: ["sh", "-c", "up=$(uptime -p 2>/dev/null | sed 's/^up //'); dfLine=$(df -BG --output=pcent,used,size / | tail -n 1); echo \"$up|$dfLine\""]
        stdout: StdioCollector {
            id: dashInfoCollector
            waitForEnd: true
            onStreamFinished: {
                const segs = String(dashInfoCollector.text || "").trim().split("|");
                if (segs.length >= 1) dashWin.uptimeStr = segs[0].trim();
                if (segs.length >= 2) {
                    const p = segs[1].trim().split(/\s+/);
                    if (p.length >= 3) {
                        dashWin.diskPercent = parseInt(p[0].replace("%", ""), 10) || 0;
                        dashWin.diskLabel = p[1] + "/" + p[2];
                    }
                }
            }
        }
    }

    Component.onCompleted: {
        dashInfoProc.running = true;
        Qt.callLater(() => { entered = true; });
    }

    component DashTile: Rectangle {
        id: dt
        property string icon: ""
        property string label: ""
        property bool active: false
        signal clicked()

        Layout.fillWidth: true
        implicitHeight: 40
        radius: Theme.rMd
        color: active ? Theme.primary : (dtM.containsMouse ? Theme.tonalHigh : Theme.tonalMid)
        Behavior on color { ColorAnimation { duration: ShellState.animMs(115) } }

        RowLayout {
            anchors.centerIn: parent
            spacing: 6
            Text {
                text: dt.icon
                font.family: Theme.fontIcon; font.pixelSize: 14
                color: dt.active ? Theme.contrastInk(Theme.primary) : Theme.primary
            }
            Text {
                text: dt.label
                font.family: Theme.fontUi; font.pixelSize: 11
                font.weight: dt.active ? Font.Bold : Font.Medium
                color: dt.active ? Theme.contrastInk(Theme.primary) : Theme.fgSurface
            }
        }
        MouseArea { id: dtM; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: dt.clicked() }
    }

    component DashMeter: RowLayout {
        id: dm
        property string label: ""
        property int pct: 0
        property string valStr: ""
        property color fillCol: Theme.primary
        Layout.fillWidth: true
        spacing: 8
        Text { text: dm.label; font.family: Theme.fontMono; font.pixelSize: 10; font.bold: true; color: Theme.fgSurfaceVariant; Layout.preferredWidth: 34 }
        Rectangle {
            Layout.fillWidth: true; implicitHeight: 6; radius: 3; color: Theme.tonalHigh; clip: true
            Rectangle {
                anchors.left: parent.left; anchors.top: parent.top; anchors.bottom: parent.bottom
                width: Math.max(4, parent.width * Math.max(0.0, Math.min(1.0, dm.pct / 100.0)))
                radius: 3; color: dm.pct >= 88 ? Theme.errorColor : dm.fillCol
                Behavior on width { NumberAnimation { duration: ShellState.animMs(180) } }
            }
        }
        Text { text: dm.valStr; font.family: Theme.fontMono; font.pixelSize: 10; font.bold: true; color: Theme.fgSurface; horizontalAlignment: Text.AlignRight; Layout.preferredWidth: 56 }
    }

    FocusScope {
        anchors.fill: parent
        focus: true
        Keys.onEscapePressed: ShellState.closeAll()

        Rectangle {
            anchors.centerIn: parent
            width: dashWin.width - 16
            height: dashWin.height - 16
            radius: Theme.rXl
            color: Theme.panelBg
            border.width: Theme.isSolid ? 1 : 0
            border.color: Theme.hairline
            clip: true

            opacity: dashWin.entered ? 1.0 : 0.0
            scale: dashWin.entered ? 1.0 : 0.95
            Behavior on opacity { NumberAnimation { duration: ShellState.animMs(140); easing.type: Easing.OutCubic } }
            Behavior on scale { NumberAnimation { duration: ShellState.animMs(200); easing.type: ShellState.animEase } }

            RowLayout {
                anchors.fill: parent
                anchors.margins: 16
                spacing: 12

                // ======================================================
                // COLUMN 1: PROFILE, MODES & SYSTEM TELEMETRY
                // ======================================================
                ColumnLayout {
                    Layout.fillWidth: false
                    Layout.minimumWidth: 252
                    Layout.preferredWidth: 252
                    Layout.maximumWidth: 252
                    Layout.fillHeight: true
                    spacing: 12

                    // Profile & Quick Modes Bento Card
                    Rectangle {
                        Layout.fillWidth: true
                        implicitHeight: profBentoCol.implicitHeight + 28
                        radius: Theme.rLg
                        color: Theme.tonalLow

                        ColumnLayout {
                            id: profBentoCol
                            anchors.left: parent.left; anchors.right: parent.right; anchors.top: parent.top
                            anchors.margins: 14
                            spacing: 12

                            RowLayout {
                                Layout.fillWidth: true
                                spacing: 11

                                Rectangle {
                                    implicitWidth: 46; implicitHeight: 46; radius: 23
                                    color: Theme.primary
                                    Text {
                                        anchors.centerIn: parent
                                        text: ShellState.userName.charAt(0).toUpperCase()
                                        font.family: Theme.fontUi; font.pixelSize: 20; font.weight: Font.Bold
                                        color: Theme.contrastInk(Theme.primary)
                                    }
                                }

                                ColumnLayout {
                                    Layout.fillWidth: true
                                    spacing: 1
                                    Text {
                                        text: dashWin.greetingText + ","
                                        font.family: Theme.fontUi; font.pixelSize: 11
                                        color: Theme.fgSurfaceVariant; opacity: 0.80
                                    }
                                    Text {
                                        text: ShellState.userName
                                        font.family: Theme.fontUi; font.pixelSize: 16; font.weight: Font.Bold
                                        color: Theme.fgSurface; elide: Text.ElideRight; Layout.fillWidth: true
                                    }
                                    Text {
                                        text: ShellState.distroIcon + " " + ShellState.distroName
                                        font.family: Theme.fontMono; font.pixelSize: 9
                                        color: Theme.primary; elide: Text.ElideRight; Layout.fillWidth: true
                                    }
                                }
                            }

                            Text {
                                visible: dashWin.uptimeStr.length > 0
                                text: "󰥔 " + dashWin.uptimeStr
                                font.family: Theme.fontMono; font.pixelSize: 10
                                color: Theme.fgSurfaceVariant; opacity: 0.78
                                elide: Text.ElideRight; Layout.fillWidth: true
                            }

                            GridLayout {
                                Layout.fillWidth: true
                                columns: 2
                                rowSpacing: 7
                                columnSpacing: 7

                                DashTile { icon: "󰈉"; label: "Zen";     active: ShellState.zenMode;   onClicked: ShellState.toggleZenMode() }
                                DashTile { icon: "󰊴"; label: "Game";    active: ShellState.gameMode;  onClicked: ShellState.toggleGameMode() }
                                DashTile { icon: "󰅶"; label: "Awake";   active: ShellState.awakeMode; onClicked: ShellState.toggleAwake() }
                                DashTile { icon: Theme.isDark ? "󰖔" : "󰖙"; label: Theme.isDark ? "Dark" : "Light"; active: !Theme.isDark; onClicked: ShellState.toggleMode() }
                            }
                        }
                    }

                    // System Telemetry & Quick Actions Card
                    Rectangle {
                        Layout.fillWidth: true
                        Layout.fillHeight: true
                        radius: Theme.rLg
                        color: Theme.tonalLow

                        ColumnLayout {
                            anchors.fill: parent
                            anchors.margins: 14
                            spacing: 10

                            RowLayout {
                                Layout.fillWidth: true
                                Text { text: I18n.t("iccSystem"); font.family: Theme.fontMono; font.pixelSize: 9; font.bold: true; font.letterSpacing: 1.2; color: Theme.fgSurfaceVariant; opacity: 0.72; Layout.fillWidth: true }
                                Text {
                                    visible: SystemStatsService.cpuTemp > 0
                                    text: SystemStatsService.cpuTemp + "°C"
                                    font.family: Theme.fontMono; font.pixelSize: 10; font.bold: true; color: Theme.tertiary
                                }
                            }

                            DashMeter { label: "CPU";  pct: SystemStatsService.cpuPercent; valStr: SystemStatsService.cpuPercent + "%"; fillCol: Theme.primary }
                            DashMeter { label: "RAM";  pct: SystemStatsService.ramPercent; valStr: SystemStatsService.ramUsed + "G";     fillCol: Theme.secondary }
                            DashMeter { label: "DISK"; pct: dashWin.diskPercent;           valStr: dashWin.diskLabel;                    fillCol: Theme.tertiary }

                            Item { Layout.fillHeight: true }

                            // Quick App / Panel Dock Row
                            RowLayout {
                                Layout.fillWidth: true
                                spacing: 6
                                Repeater {
                                    model: [
                                        { i: "󰒓", a: "settings" },
                                        { i: "󰸉", a: "walls" },
                                        { i: "󰄀", a: "capture" },
                                        { i: "󰠮", a: "notes" },
                                        { i: "󰐥", a: "power" }
                                    ]
                                    Rectangle {
                                        id: qAct
                                        required property var modelData
                                        Layout.fillWidth: true; implicitHeight: 36; radius: Theme.rMd
                                        color: qaM.containsMouse ? Theme.primary : Theme.tonalMid
                                        Behavior on color { ColorAnimation { duration: ShellState.animMs(110) } }
                                        Text {
                                            anchors.centerIn: parent; text: qAct.modelData.i
                                            font.family: Theme.fontIcon; font.pixelSize: 15
                                            color: qaM.containsMouse ? Theme.contrastInk(Theme.primary) : (qAct.modelData.a === "power" ? Theme.errorColor : Theme.fgSurface)
                                        }
                                        MouseArea {
                                            id: qaM; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor
                                            onClicked: {
                                                const a = qAct.modelData.a;
                                                if (a === "settings") ShellState.toggleSettings(0);
                                                else if (a === "walls") ShellState.toggleWallpaperPicker();
                                                else if (a === "capture") ShellState.toggleCaptureHub();
                                                else if (a === "notes") ShellState.toggleNotes();
                                                else if (a === "power") ShellState.togglePowerMenu();
                                            }
                                        }
                                    }
                                }
                            }
                        }
                    }
                }

                // ======================================================
                // COLUMN 2: HERO CLOCK + WEATHER & LIVE MEDIA + LYRICS
                // ======================================================
                ColumnLayout {
                    Layout.fillWidth: true
                    Layout.minimumWidth: 340
                    Layout.fillHeight: true
                    spacing: 12

                    // Hero Clock & Live Weather Card
                    Rectangle {
                        Layout.fillWidth: true
                        implicitHeight: 152
                        radius: Theme.rLg
                        color: Theme.tonalLow
                        clip: true

                        RowLayout {
                            anchors.fill: parent
                            anchors.margins: 16
                            spacing: 12

                            ColumnLayout {
                                Layout.fillWidth: true
                                spacing: 2

                                Text {
                                    text: Qt.formatDateTime(dashClock.date, ShellState.use12hClock ? "hh:mm AP" : "HH:mm")
                                    font.family: Theme.fontMono; font.pixelSize: 42; font.weight: Font.Bold
                                    color: Theme.fgSurface
                                }
                                Text {
                                    text: dashWin.fullDateText
                                    font.family: Theme.fontUi; font.pixelSize: 13; font.weight: Font.Medium
                                    color: Theme.primary
                                }
                                Text {
                                    text: WeatherService.city + "  ·  " + WeatherService.description
                                    font.family: Theme.fontUi; font.pixelSize: 11
                                    color: Theme.fgSurfaceVariant; opacity: 0.80
                                    elide: Text.ElideRight; Layout.fillWidth: true
                                }
                            }

                            ColumnLayout {
                                Layout.alignment: Qt.AlignVCenter
                                spacing: 4
                                RowLayout {
                                    Layout.alignment: Qt.AlignRight
                                    spacing: 8
                                    Text { text: WeatherService.icon; font.family: Theme.fontIcon; font.pixelSize: 34; color: Theme.tertiary }
                                    Text { text: WeatherService.tempC + "°"; font.family: Theme.fontMono; font.pixelSize: 32; font.weight: Font.Bold; color: Theme.fgSurface }
                                }
                                Text {
                                    Layout.alignment: Qt.AlignRight
                                    text: I18n.t("feelsLike") + " " + WeatherService.feelsLikeC + "°  ·  " + WeatherService.windKmh + " km/h"
                                    font.family: Theme.fontMono; font.pixelSize: 10; color: Theme.fgSurfaceVariant; opacity: 0.78
                                }
                                Text {
                                    Layout.alignment: Qt.AlignRight
                                    text: I18n.t("humidity") + " " + WeatherService.humidity + "%"
                                    font.family: Theme.fontMono; font.pixelSize: 10; color: Theme.fgSurfaceVariant; opacity: 0.72
                                }
                            }
                        }
                    }

                    // Live Media & Karaoke Lyrics Card
                    Rectangle {
                        Layout.fillWidth: true
                        Layout.fillHeight: true
                        radius: Theme.rLg
                        color: Theme.tonalLow
                        clip: true

                        RoundedImage {
                            anchors.fill: parent
                            radius: Theme.rLg
                            source: MediaService.artUrl
                            imageOpacity: (MediaService.hasPlayer && MediaService.artUrl.length > 0) ? (Theme.isDark ? 0.16 : 0.09) : 0.0
                        }

                        // Empty state when no media player is active
                        ColumnLayout {
                            visible: !MediaService.hasPlayer
                            anchors.centerIn: parent
                            spacing: 8
                            Text { Layout.alignment: Qt.AlignHCenter; text: "󰝚"; font.family: Theme.fontIcon; font.pixelSize: 34; color: Theme.primary; opacity: 0.75 }
                            Text { Layout.alignment: Qt.AlignHCenter; text: I18n.t("nothingPlaying"); font.family: Theme.fontUi; font.pixelSize: 14; font.weight: Font.DemiBold; color: Theme.fgSurface }
                            Text { Layout.alignment: Qt.AlignHCenter; text: I18n.t("startMediaHint"); font.family: Theme.fontUi; font.pixelSize: 11; color: Theme.fgSurfaceVariant; opacity: 0.75 }
                        }

                        // Active Media Player + Live Lyrics + Wavy Scrubber
                        ColumnLayout {
                            visible: MediaService.hasPlayer
                            anchors.fill: parent
                            anchors.margins: 18
                            spacing: 12

                            RowLayout {
                                Layout.fillWidth: true
                                spacing: 14

                                Rectangle {
                                    implicitWidth: 92; implicitHeight: 92; radius: Theme.rMd; color: Theme.tonalMid; clip: true
                                    RoundedImage { anchors.fill: parent; radius: Theme.rMd; source: MediaService.artUrl; sourceWidth: 180; sourceHeight: 180 }
                                    Text { visible: MediaService.artUrl.length === 0; anchors.centerIn: parent; text: "󰝚"; font.family: Theme.fontIcon; font.pixelSize: 30; color: Theme.primary }
                                }

                                ColumnLayout {
                                    Layout.fillWidth: true
                                    spacing: 3
                                    Text {
                                        text: (MediaService.playerName || "MEDIA").toUpperCase()
                                        font.family: Theme.fontMono; font.pixelSize: 9; font.bold: true; font.letterSpacing: 1.1; color: Theme.primary
                                    }
                                    Text {
                                        text: MediaService.title || I18n.t("unknownTrack")
                                        font.family: Theme.fontUi; font.pixelSize: 16; font.weight: Font.Bold; color: Theme.fgSurface
                                        elide: Text.ElideRight; Layout.fillWidth: true
                                    }
                                    Text {
                                        visible: MediaService.artist.length > 0
                                        text: MediaService.artist
                                        font.family: Theme.fontUi; font.pixelSize: 12; color: Theme.fgSurfaceVariant
                                        elide: Text.ElideRight; Layout.fillWidth: true
                                    }
                                    Text {
                                        visible: MediaService.currentLyricLine.length > 0
                                        Layout.topMargin: 4
                                        text: "“" + MediaService.currentLyricLine + "”"
                                        font.family: Theme.fontUi; font.pixelSize: 12; font.italic: true; font.weight: Font.DemiBold
                                        color: Theme.primary; elide: Text.ElideRight; Layout.fillWidth: true
                                    }
                                }
                            }

                            Item { Layout.fillHeight: true }

                            WavyProgressBar {
                                visible: MediaService.length > 0
                                Layout.fillWidth: true
                                value: MediaService.length > 0 ? Math.max(0.0, Math.min(1.0, MediaService.smoothPosition / MediaService.length)) : 0.0
                                playing: MediaService.isPlaying
                                interactive: MediaService.canSeek
                                onSeekRequested: frac => MediaService.seekTo(frac * MediaService.length)
                            }

                            RowLayout {
                                Layout.fillWidth: true
                                spacing: 10
                                Text {
                                    text: MediaService.formatTime(MediaService.smoothPosition) + " / " + MediaService.formatTime(MediaService.length)
                                    font.family: Theme.fontMono; font.pixelSize: 10; color: Theme.fgSurfaceVariant
                                }
                                Item { Layout.fillWidth: true }
                                Rectangle {
                                    implicitWidth: 34; implicitHeight: 34; radius: 17; color: dmPrevM.containsMouse ? Theme.tonalHigh : Theme.tonalMid
                                    Text { anchors.centerIn: parent; text: "󰒮"; font.family: Theme.fontIcon; font.pixelSize: 15; color: Theme.fgSurface }
                                    MouseArea { id: dmPrevM; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: MediaService.previous() }
                                }
                                Rectangle {
                                    implicitWidth: 42; implicitHeight: 42; radius: 21; color: Theme.primary
                                    Text { anchors.centerIn: parent; text: MediaService.isPlaying ? "󰏤" : "󰐊"; font.family: Theme.fontIcon; font.pixelSize: 19; color: Theme.contrastInk(Theme.primary) }
                                    MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: MediaService.playPause() }
                                }
                                Rectangle {
                                    implicitWidth: 34; implicitHeight: 34; radius: 17; color: dmNextM.containsMouse ? Theme.tonalHigh : Theme.tonalMid
                                    Text { anchors.centerIn: parent; text: "󰒭"; font.family: Theme.fontIcon; font.pixelSize: 15; color: Theme.fgSurface }
                                    MouseArea { id: dmNextM; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: MediaService.next() }
                                }
                            }
                        }
                    }
                }

                // ======================================================
                // COLUMN 3: COMPACT CALENDAR + QUICK TODO LIST
                // ======================================================
                ColumnLayout {
                    Layout.fillWidth: false
                    Layout.minimumWidth: 252
                    Layout.preferredWidth: 252
                    Layout.maximumWidth: 252
                    Layout.fillHeight: true
                    spacing: 12

                    // Calendar Bento Card
                    Rectangle {
                        Layout.fillWidth: true
                        implicitHeight: calBentoCol.implicitHeight + 24
                        radius: Theme.rLg
                        color: Theme.tonalLow

                        ColumnLayout {
                            id: calBentoCol
                            anchors.left: parent.left; anchors.right: parent.right; anchors.top: parent.top
                            anchors.margins: 12
                            spacing: 6

                            RowLayout {
                                Layout.fillWidth: true
                                Text {
                                    text: (I18n.months[dashWin.calMonth] || "") + " " + dashWin.calYear
                                    font.family: Theme.fontUi; font.pixelSize: 12; font.weight: Font.Bold; color: Theme.fgSurface
                                    Layout.fillWidth: true
                                }
                                Text {
                                    text: "󰅁"; font.family: Theme.fontIcon; font.pixelSize: 13; color: Theme.fgSurfaceVariant
                                    MouseArea { anchors.fill: parent; anchors.margins: -4; cursorShape: Qt.PointingHandCursor; onClicked: { if (dashWin.calMonth === 0) { dashWin.calMonth = 11; dashWin.calYear -= 1; } else dashWin.calMonth -= 1; } }
                                }
                                Text {
                                    text: "󰅂"; font.family: Theme.fontIcon; font.pixelSize: 13; color: Theme.fgSurfaceVariant
                                    MouseArea { anchors.fill: parent; anchors.margins: -4; cursorShape: Qt.PointingHandCursor; onClicked: { if (dashWin.calMonth === 11) { dashWin.calMonth = 0; dashWin.calYear += 1; } else dashWin.calMonth += 1; } }
                                }
                            }

                            GridLayout {
                                Layout.fillWidth: true
                                columns: 7; rowSpacing: 2; columnSpacing: 2
                                Repeater {
                                    model: I18n.weekdays
                                    Text { required property string modelData; Layout.fillWidth: true; horizontalAlignment: Text.AlignHCenter; text: modelData; font.family: Theme.fontMono; font.pixelSize: 9; font.bold: true; color: Theme.fgSurfaceVariant; opacity: 0.60 }
                                }
                                Repeater {
                                    model: dashWin.calCells
                                    Rectangle {
                                        required property var modelData
                                        Layout.fillWidth: true; implicitHeight: 22; radius: 6
                                        color: modelData.today ? Theme.primary : "transparent"
                                        Text {
                                            anchors.centerIn: parent; text: String(parent.modelData.d)
                                            font.family: Theme.fontMono; font.pixelSize: 10; font.bold: parent.modelData.today
                                            color: parent.modelData.today ? Theme.contrastInk(Theme.primary) : Theme.fgSurface
                                            opacity: parent.modelData.cur ? (parent.modelData.today ? 1.0 : 0.90) : 0.28
                                        }
                                    }
                                }
                            }
                        }
                    }

                    // Quick Focus Todo Card
                    Rectangle {
                        Layout.fillWidth: true
                        Layout.fillHeight: true
                        radius: Theme.rLg
                        color: Theme.tonalLow

                        ColumnLayout {
                            anchors.fill: parent
                            anchors.margins: 12
                            spacing: 8

                            RowLayout {
                                Layout.fillWidth: true
                                Text { text: "TASKS (" + FocusService.pendingCount + ")"; font.family: Theme.fontMono; font.pixelSize: 9; font.bold: true; font.letterSpacing: 1.1; color: Theme.primary; Layout.fillWidth: true }
                                Text {
                                    visible: FocusService.tasks.length > 0
                                    text: I18n.t("todoClearDone")
                                    font.family: Theme.fontUi; font.pixelSize: 10; color: Theme.fgSurfaceVariant
                                    MouseArea { anchors.fill: parent; anchors.margins: -4; cursorShape: Qt.PointingHandCursor; onClicked: FocusService.clearDoneTasks() }
                                }
                            }

                            Rectangle {
                                Layout.fillWidth: true; implicitHeight: 32; radius: Theme.rPill; color: Theme.tonalMid
                                TextInput {
                                    id: todoIn
                                    anchors.fill: parent; anchors.leftMargin: 12; anchors.rightMargin: 12
                                    verticalAlignment: TextInput.AlignVCenter
                                    font.family: Theme.fontUi; font.pixelSize: 11; color: Theme.fgSurface; clip: true
                                    text: dashWin.todoDraft
                                    onTextChanged: dashWin.todoDraft = text
                                    Keys.onReturnPressed: {
                                        if (dashWin.todoDraft.trim().length > 0) {
                                            FocusService.addTask(dashWin.todoDraft);
                                            dashWin.todoDraft = ""; text = "";
                                        }
                                    }
                                    Text { anchors.verticalCenter: parent.verticalCenter; text: I18n.t("todoPlaceholder"); font: parent.font; color: Theme.fgSurfaceVariant; opacity: 0.60; visible: parent.text.length === 0 }
                                }
                            }

                            Flickable {
                                Layout.fillWidth: true
                                Layout.fillHeight: true
                                contentHeight: todoCol.implicitHeight
                                clip: true
                                boundsBehavior: Flickable.StopAtBounds

                                ColumnLayout {
                                    id: todoCol
                                    width: parent.width
                                    spacing: 5

                                    Text {
                                        visible: FocusService.tasks.length === 0
                                        Layout.fillWidth: true; Layout.topMargin: 14
                                        horizontalAlignment: Text.AlignHCenter
                                        text: I18n.t("todoEmpty")
                                        font.family: Theme.fontUi; font.pixelSize: 11; color: Theme.fgSurfaceVariant; opacity: 0.72
                                        wrapMode: Text.WordWrap
                                    }

                                    Repeater {
                                        model: FocusService.tasks
                                        Rectangle {
                                            id: tdRow
                                            required property var modelData
                                            Layout.fillWidth: true; implicitHeight: 30; radius: Theme.rSm
                                            color: Theme.tonalMid
                                            RowLayout {
                                                anchors.fill: parent; anchors.leftMargin: 8; anchors.rightMargin: 8; spacing: 7
                                                Text {
                                                    text: tdRow.modelData.done ? "󰄬" : "󰄰"
                                                    font.family: Theme.fontIcon; font.pixelSize: 13
                                                    color: tdRow.modelData.done ? Theme.primary : Theme.fgSurfaceVariant
                                                    MouseArea { anchors.fill: parent; anchors.margins: -4; cursorShape: Qt.PointingHandCursor; onClicked: FocusService.toggleTask(tdRow.modelData.id) }
                                                }
                                                Text {
                                                    text: tdRow.modelData.text
                                                    font.family: Theme.fontUi; font.pixelSize: 11
                                                    font.strikeout: tdRow.modelData.done
                                                    color: Theme.fgSurface; opacity: tdRow.modelData.done ? 0.52 : 1.0
                                                    elide: Text.ElideRight; Layout.fillWidth: true
                                                    MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: FocusService.toggleTask(tdRow.modelData.id) }
                                                }
                                                Text {
                                                    text: "󰅖"; font.family: Theme.fontIcon; font.pixelSize: 11; color: Theme.fgSurfaceVariant; opacity: 0.65
                                                    MouseArea { anchors.fill: parent; anchors.margins: -4; cursorShape: Qt.PointingHandCursor; onClicked: FocusService.removeTask(tdRow.modelData.id) }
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
        }
    }
}
