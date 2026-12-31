import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import "../services"

// Kova Lazy-Loaded In-Game HUD Game Bar (SUPER + SHIFT + G)
// Mounted ONLY while ShellState.gameBarOpen === true -> 0 MB idle RAM & 0 background processes!
// Features: Live CPU/GPU/VRAM/Temp/RAM/Ping telemetry, Game Mode, Digital Vibrance slider,
// Gaming EQ preset, Screenshot, Record (with timer), Mic Mute & Master Volume slider.
PanelWindow {
    id: gbWin

    WlrLayershell.namespace: "quickshell-glass-gamebar"
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.keyboardFocus: WlrKeyboardFocus.OnDemand
    exclusionMode: ExclusionMode.Ignore

    anchors {
        top: true
        left: true
        right: true
    }

    implicitHeight: gbCard.implicitHeight + gbCard.anchors.topMargin + 16
    color: "transparent"

    mask: Region {
        item: gbCard
    }

    property bool entered: false
    property int gpuPct: 0
    property int gpuTemp: 0
    property bool gpuAvail: false
    property int vramUsedMb: 0
    property int vramTotalMb: 0
    property int pingMs: -1

    readonly property bool vibActive: ShellState.screenShader === "vibrance"
    readonly property bool eqGaming: ShellState.eqEnabled && ShellState.eqPreset === "Gaming"

    Process {
        id: gpuMonProc
        command: [Quickshell.env("HOME") + "/.local/bin/qs-sysmon", "cpu"]
        stdout: StdioCollector {
            id: gpuCollector
            waitForEnd: true
            onStreamFinished: {
                try {
                    const obj = JSON.parse(String(gpuCollector.text || "").trim());
                    if (obj && typeof obj === "object") {
                        gbWin.gpuAvail = !!obj.gpuAvail;
                        gbWin.gpuPct = Math.round(Number(obj.gpuPct) || 0);
                        gbWin.gpuTemp = Math.round(Number(obj.gpuTemp) || 0);
                        gbWin.vramUsedMb = Math.round(Number(obj.vramUsedMb) || 0);
                        gbWin.vramTotalMb = Math.round(Number(obj.vramTotalMb) || 0);
                    }
                } catch (e) {}
            }
        }
    }

    Process {
        id: pingProc
        command: ["sh", "-c", "ping -c 1 -W 1 1.1.1.1 2>/dev/null | sed -n 's/.*time=\\([0-9.]*\\).*/\\1/p' | head -n 1"]
        stdout: StdioCollector {
            id: pingCollector
            waitForEnd: true
            onStreamFinished: {
                const raw = String(pingCollector.text || "").trim();
                const val = parseFloat(raw);
                gbWin.pingMs = isFinite(val) ? Math.round(val) : -1;
            }
        }
    }

    Timer {
        id: gbPollTimer
        interval: 2500
        repeat: true
        running: true
        triggeredOnStart: true
        onTriggered: {
            if (!gpuMonProc.running) gpuMonProc.running = true;
            if (NetworkService.wifiEnabled || NetworkService.ethernet) {
                if (!pingProc.running) pingProc.running = true;
            } else {
                gbWin.pingMs = -1;
            }
        }
    }

    Component.onDestruction: {
        gbPollTimer.stop();
        if (gpuMonProc.running) gpuMonProc.running = false;
        if (pingProc.running) pingProc.running = false;
    }

    Component.onCompleted: Qt.callLater(() => {
        gbWin.entered = true;
        gbFocus.forceActiveFocus();
    })

    Rectangle {
        id: gbCard
        anchors.horizontalCenter: parent.horizontalCenter
        anchors.top: parent.top
        anchors.topMargin: ShellState.barPosition === "top" ? (ShellState.barHeight + 12) : 14
        width: Math.min(parent.width - 28, 706)
        implicitHeight: gbCol.implicitHeight + 24
        radius: 24
        color: Theme.panelBg
        border.width: 1.5
        border.color: ShellState.gameMode
            ? Qt.rgba(Theme.tertiary.r, Theme.tertiary.g, Theme.tertiary.b, 0.55)
            : Qt.rgba(Theme.primary.r, Theme.primary.g, Theme.primary.b, 0.34)
        clip: true

        opacity: gbWin.entered ? 1.0 : 0.0
        scale: gbWin.entered ? 1.0 : 0.95
        transform: Translate {
            y: gbWin.entered ? 0 : -18
            Behavior on y { NumberAnimation { duration: ShellState.animMs(220); easing.type: Easing.OutExpo } }
        }
        Behavior on opacity { NumberAnimation { duration: ShellState.animMs(170); easing.type: Easing.OutCubic } }
        Behavior on scale { NumberAnimation { duration: ShellState.animMs(200); easing.type: Easing.OutExpo } }

        FocusScope {
            id: gbFocus
            anchors.fill: parent
            focus: true
            Keys.onEscapePressed: ShellState.gameBarOpen = false

            ColumnLayout {
                id: gbCol
                anchors.left: parent.left
                anchors.right: parent.right
                anchors.top: parent.top
                anchors.margins: 12
                spacing: 10

                // ---- ROW 1: Header + Live Telemetry Badges + Close ----
                RowLayout {
                    Layout.fillWidth: true
                    spacing: 8

                    Rectangle {
                        implicitWidth: 28; implicitHeight: 28; radius: 14
                        color: ShellState.gameMode ? Theme.tertiary : Theme.primaryContainer
                        Text {
                            anchors.centerIn: parent; text: "󰊴"; font.family: Theme.fontIcon; font.pixelSize: 15
                            color: ShellState.gameMode ? Theme.contrastInk(Theme.tertiary) : Theme.fgPrimaryContainer
                        }
                    }

                    Text {
                        text: I18n.t("gameBarTitle")
                        font.family: Theme.fontMono; font.pixelSize: 11; font.bold: true; font.letterSpacing: 0.9
                        color: Theme.fgSurface
                    }

                    // Live Telemetry Pills (CPU / GPU / RAM / PING)
                    Rectangle {
                        implicitWidth: cpuRow.implicitWidth + 14; implicitHeight: 24; radius: 12
                        color: Theme.tonalMid
                        RowLayout {
                            id: cpuRow; anchors.centerIn: parent; spacing: 5
                            Text { text: "CPU"; font.family: Theme.fontMono; font.pixelSize: 9; font.bold: true; color: Theme.primary }
                            Text {
                                text: SystemStatsService.cpuPercent + "%" + (SystemStatsService.cpuTemp > 0 ? (" · " + SystemStatsService.cpuTemp + "°") : "")
                                font.family: Theme.fontMono; font.pixelSize: 10; font.bold: true
                                color: SystemStatsService.cpuTemp >= 82 ? Theme.errorColor : Theme.fgSurface
                            }
                        }
                    }

                    Rectangle {
                        visible: gbWin.gpuAvail
                        implicitWidth: gpuRow.implicitWidth + 14; implicitHeight: 24; radius: 12
                        color: Theme.tonalMid
                        RowLayout {
                            id: gpuRow; anchors.centerIn: parent; spacing: 5
                            Text { text: "GPU"; font.family: Theme.fontMono; font.pixelSize: 9; font.bold: true; color: Theme.tertiary }
                            Text {
                                text: gbWin.gpuPct + "%" + (gbWin.gpuTemp > 0 ? (" · " + gbWin.gpuTemp + "°") : "")
                                    + (gbWin.vramTotalMb > 0 ? (" · " + (gbWin.vramUsedMb / 1024.0).toFixed(1) + "G") : "")
                                font.family: Theme.fontMono; font.pixelSize: 10; font.bold: true
                                color: gbWin.gpuTemp >= 85 ? Theme.errorColor : Theme.fgSurface
                            }
                        }
                    }

                    Rectangle {
                        implicitWidth: ramRow.implicitWidth + 14; implicitHeight: 24; radius: 12
                        color: Theme.tonalMid
                        RowLayout {
                            id: ramRow; anchors.centerIn: parent; spacing: 5
                            Text { text: "RAM"; font.family: Theme.fontMono; font.pixelSize: 9; font.bold: true; color: Theme.secondary }
                            Text { text: SystemStatsService.ramPercent + "%"; font.family: Theme.fontMono; font.pixelSize: 10; font.bold: true; color: Theme.fgSurface }
                        }
                    }

                    Rectangle {
                        implicitWidth: pngRow.implicitWidth + 14; implicitHeight: 24; radius: 12
                        color: Theme.tonalMid
                        RowLayout {
                            id: pngRow; anchors.centerIn: parent; spacing: 5
                            Text { text: I18n.t("gameBarPing"); font.family: Theme.fontMono; font.pixelSize: 9; font.bold: true; color: Theme.fgSurfaceVariant }
                            Text {
                                text: gbWin.pingMs >= 0 ? (gbWin.pingMs + " ms") : "--"
                                font.family: Theme.fontMono; font.pixelSize: 10; font.bold: true
                                color: gbWin.pingMs >= 100 ? Theme.errorColor : (gbWin.pingMs >= 0 ? Theme.primary : Theme.fgSurfaceVariant)
                            }
                        }
                    }

                    Item { Layout.fillWidth: true }

                    Rectangle {
                        implicitWidth: 26; implicitHeight: 26; radius: 13
                        color: gbClsM.containsMouse ? Theme.tonalHigh : Theme.tonalMid
                        Text { anchors.centerIn: parent; text: "󰅖"; font.family: Theme.fontIcon; font.pixelSize: 12; color: Theme.fgSurface }
                        MouseArea { id: gbClsM; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: ShellState.gameBarOpen = false }
                    }
                }

                // ---- ROW 2: Quick In-Game Action Pills ----
                RowLayout {
                    Layout.fillWidth: true
                    spacing: 6

                    // Game Mode Toggle
                    Rectangle {
                        Layout.fillWidth: true; implicitHeight: 34; radius: 14
                        color: ShellState.gameMode ? Theme.tertiary : (gmM.containsMouse ? Theme.tonalHigh : Theme.tonalMid)
                        RowLayout {
                            anchors.centerIn: parent; spacing: 6
                            Text { text: "󰊴"; font.family: Theme.fontIcon; font.pixelSize: 14; color: ShellState.gameMode ? Theme.contrastInk(Theme.tertiary) : Theme.tertiary }
                            Text { text: ShellState.gameMode ? (I18n.t("gameMode") + " ON") : I18n.t("gameMode"); font.family: Theme.fontUi; font.pixelSize: 11; font.weight: Font.Bold; color: ShellState.gameMode ? Theme.contrastInk(Theme.tertiary) : Theme.fgSurface }
                        }
                        MouseArea { id: gmM; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: ShellState.toggleGameMode() }
                    }

                    // Digital Vibrance Toggle
                    Rectangle {
                        Layout.fillWidth: true; implicitHeight: 34; radius: 14
                        color: gbWin.vibActive ? Theme.primary : (vbM.containsMouse ? Theme.tonalHigh : Theme.tonalMid)
                        RowLayout {
                            anchors.centerIn: parent; spacing: 6
                            Text { text: "󰏘"; font.family: Theme.fontIcon; font.pixelSize: 14; color: gbWin.vibActive ? Theme.contrastInk(Theme.primary) : Theme.primary }
                            Text { text: I18n.t("gameBarVibrance"); font.family: Theme.fontUi; font.pixelSize: 11; font.weight: Font.Medium; color: gbWin.vibActive ? Theme.contrastInk(Theme.primary) : Theme.fgSurface }
                        }
                        MouseArea {
                            id: vbM; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor
                            onClicked: {
                                if (gbWin.vibActive) ShellState.applyScreenShader("off");
                                else ShellState.applyScreenShader("vibrance", Math.max(1.15, ShellState.screenShaderStrength || 1.25));
                            }
                        }
                    }

                    // Gaming EQ Preset Toggle
                    Rectangle {
                        Layout.fillWidth: true; implicitHeight: 34; radius: 14
                        color: gbWin.eqGaming ? Theme.primary : (eqM.containsMouse ? Theme.tonalHigh : Theme.tonalMid)
                        RowLayout {
                            anchors.centerIn: parent; spacing: 6
                            Text { text: "󰺢"; font.family: Theme.fontIcon; font.pixelSize: 14; color: gbWin.eqGaming ? Theme.contrastInk(Theme.primary) : Theme.secondary }
                            Text { text: I18n.t("gameBarEq"); font.family: Theme.fontUi; font.pixelSize: 11; font.weight: Font.Medium; color: gbWin.eqGaming ? Theme.contrastInk(Theme.primary) : Theme.fgSurface }
                        }
                        MouseArea {
                            id: eqM; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor
                            onClicked: {
                                if (gbWin.eqGaming) ShellState.toggleEq();
                                else ShellState.applyEqPreset("Gaming", [-2, -1, 0, 1, 2.5, 3, 4.5, 5, 3, 1]);
                            }
                        }
                    }

                    // Instant Screenshot
                    Rectangle {
                        Layout.fillWidth: true; implicitHeight: 34; radius: 14
                        color: shM.containsMouse ? Theme.tonalHigh : Theme.tonalMid
                        RowLayout {
                            anchors.centerIn: parent; spacing: 6
                            Text { text: "󰄀"; font.family: Theme.fontIcon; font.pixelSize: 14; color: Theme.primary }
                            Text { text: I18n.t("gameBarShot"); font.family: Theme.fontUi; font.pixelSize: 11; font.weight: Font.Medium; color: Theme.fgSurface }
                        }
                        MouseArea {
                            id: shM; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor
                            onClicked: {
                                ShellState.gameBarOpen = false;
                                Quickshell.execDetached([Quickshell.env("HOME") + "/.local/bin/qs-capture", "full", "copy"]);
                            }
                        }
                    }

                    // Screen Recording Toggle
                    Rectangle {
                        Layout.fillWidth: true; implicitHeight: 34; radius: 14
                        color: RecorderService.isRecording
                            ? Qt.rgba(Theme.errorColor.r, Theme.errorColor.g, Theme.errorColor.b, 0.28)
                            : (rcM.containsMouse ? Theme.tonalHigh : Theme.tonalMid)
                        RowLayout {
                            anchors.centerIn: parent; spacing: 6
                            Text { text: "󰑊"; font.family: Theme.fontIcon; font.pixelSize: 14; color: RecorderService.isRecording ? Theme.errorColor : Theme.tertiary }
                            Text {
                                text: RecorderService.isRecording ? RecorderService.formattedTime : I18n.t("gameBarRec")
                                font.family: RecorderService.isRecording ? Theme.fontMono : Theme.fontUi
                                font.pixelSize: 11; font.weight: Font.Medium
                                color: RecorderService.isRecording ? Theme.errorColor : Theme.fgSurface
                            }
                        }
                        MouseArea {
                            id: rcM; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor
                            onClicked: {
                                if (RecorderService.isRecording) {
                                    RecorderService.stop();
                                } else {
                                    ShellState.gameBarOpen = false;
                                    RecorderService.startScreen();
                                }
                            }
                        }
                    }

                    // Mic Mute Toggle
                    Rectangle {
                        implicitWidth: 74; implicitHeight: 34; radius: 14
                        color: AudioService.micMuted
                            ? Qt.rgba(Theme.errorColor.r, Theme.errorColor.g, Theme.errorColor.b, 0.26)
                            : (mcM.containsMouse ? Theme.tonalHigh : Theme.tonalMid)
                        RowLayout {
                            anchors.centerIn: parent; spacing: 5
                            Text { text: AudioService.micIcon; font.family: Theme.fontIcon; font.pixelSize: 14; color: AudioService.micMuted ? Theme.errorColor : Theme.primary }
                            Text { text: I18n.t("gameBarMic"); font.family: Theme.fontUi; font.pixelSize: 11; font.weight: Font.Medium; color: AudioService.micMuted ? Theme.errorColor : Theme.fgSurface }
                        }
                        MouseArea { id: mcM; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: AudioService.toggleMicMute() }
                    }
                }

                // ---- ROW 3: Master Volume + Optional Vibrance Strength Sliders ----
                RowLayout {
                    Layout.fillWidth: true
                    spacing: 10

                    GlassSlider {
                        Layout.fillWidth: true
                        icon: AudioService.volumeIcon
                        label: AudioService.sinkName
                        value: AudioService.volume
                        muted: AudioService.muted
                        onMoved: v => AudioService.setVolume(v)
                        onIconClicked: AudioService.toggleMute()
                    }

                    Rectangle {
                        visible: gbWin.vibActive
                        Layout.preferredWidth: 210
                        implicitHeight: 38
                        radius: Theme.rMd
                        color: Theme.tonalMid

                        RowLayout {
                            anchors.fill: parent; anchors.leftMargin: 10; anchors.rightMargin: 10; spacing: 8
                            Text { text: "󰏘"; font.family: Theme.fontIcon; font.pixelSize: 13; color: Theme.primary }
                            Item {
                                Layout.fillWidth: true; implicitHeight: 20
                                readonly property real norm: Math.max(0.0, Math.min(1.0, ((ShellState.screenShaderStrength || 1.25) - 1.0) / 0.60))
                                Rectangle {
                                    anchors.verticalCenter: parent.verticalCenter; anchors.left: parent.left; anchors.right: parent.right
                                    height: 5; radius: 2.5; color: Theme.tonalHigh
                                    Rectangle { anchors.left: parent.left; anchors.top: parent.top; anchors.bottom: parent.bottom; width: parent.width * parent.parent.norm; radius: 2.5; color: Theme.primary }
                                }
                                MouseArea {
                                    anchors.fill: parent; cursorShape: Qt.PointingHandCursor
                                    function applyV(mx) {
                                        const f = Math.max(0.0, Math.min(1.0, mx / Math.max(1, width)));
                                        const st = Math.round((1.0 + f * 0.60) * 20) / 20;
                                        ShellState.setScreenShaderStrength(st);
                                    }
                                    onPressed: mouse => applyV(mouse.x)
                                    onPositionChanged: mouse => { if (pressed) applyV(mouse.x); }
                                }
                            }
                            Text {
                                text: Math.round((ShellState.screenShaderStrength || 1.25) * 100) + "%"
                                font.family: Theme.fontMono; font.pixelSize: 10; font.bold: true; color: Theme.primary
                            }
                        }
                    }
                }
            }
        }
    }
}
