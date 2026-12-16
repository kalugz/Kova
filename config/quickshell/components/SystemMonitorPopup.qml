import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import "../services"

PanelWindow {
    id: sysWin

    // Connected Surface Liquid Glass System & GPU Task Monitor popup (clicks from CPU/RAM/Temp pill)
    WlrLayershell.namespace: "quickshell-glass-sysmon"
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.keyboardFocus: WlrKeyboardFocus.OnDemand
    exclusionMode: ExclusionMode.Ignore

    readonly property bool barTop:      ShellState.barPosition === "top"
    readonly property bool barBottom:   ShellState.barPosition === "bottom"
    readonly property bool barLeft:     ShellState.barPosition === "left"
    readonly property bool barRight:    ShellState.barPosition === "right"
    readonly property bool barVertical: barLeft || barRight
    readonly property int  vertW:       Math.max(44, Math.min(56, (ShellState.barHeight || 42) + 4))
    readonly property int  horizGap:    ShellState.barHeight + (ShellState.barStyle === "attached" ? 8 : 18)
    readonly property int  vertGap:     vertW + (ShellState.barStyle === "attached" ? 8 : 18)

    anchors {
        top: barTop || barVertical
        bottom: barBottom
        left: !barRight
        right: barRight
    }

    margins {
        top: barTop ? horizGap : (barVertical ? 14 : 0)
        bottom: barBottom ? horizGap : 0
        left: barLeft ? vertGap : (!barRight ? 14 : 0)
        right: barRight ? vertGap : 0
    }

    readonly property real cardWidth: 446
    readonly property real cardHeight: Math.max(420, mainCol.implicitHeight + 28)
    implicitWidth: cardWidth + 20
    implicitHeight: cardHeight + 24
    color: "transparent"

    readonly property real winScreenX: barRight
        ? ((screen ? screen.width : 1920) - vertGap - sysWin.width)
        : (barLeft ? vertGap : 14)
    readonly property real winScreenY: barBottom
        ? ((screen ? screen.height : 1080) - horizGap - sysWin.height)
        : (barTop ? horizGap : 14)

    property bool isExpanded: false
    property string sortBy: "cpu" // "cpu" | "ram"
    property var snap: ({
        cpuTemp: SystemStatsService.cpuTemp,
        load1: "0.00",
        ramUsedGb: SystemStatsService.ramUsed,
        ramTotalGb: "16.0",
        ramPct: SystemStatsService.ramPercent,
        swapUsedGb: "0.0",
        swapTotalGb: "0.0",
        gpuAvail: false,
        gpuPct: 0,
        gpuTemp: 0,
        vramUsedMb: 0,
        vramTotalMb: 0,
        vramPct: 0,
        diskUsedGb: "0",
        diskTotalGb: "0",
        diskPct: 0,
        uptime: "",
        procs: []
    })
    property var cpuHistory: [0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0]

    function refreshNow() {
        monProc.running = false;
        monProc.command = [Quickshell.env("HOME") + "/.local/bin/qs-sysmon", sortBy];
        monProc.running = true;
    }

    function killPid(pid, force) {
        Quickshell.execDetached([Quickshell.env("HOME") + "/.local/bin/qs-sysmon", force ? "kill9" : "kill", String(pid)]);
        killRefreshTimer.restart();
    }

    Component.onCompleted: {
        Qt.callLater(() => {
            isExpanded = ShellState.sysMonOpen;
            refreshNow();
        });
    }

    Connections {
        target: ShellState
        function onSysMonOpenChanged() {
            sysWin.isExpanded = ShellState.sysMonOpen;
            if (ShellState.sysMonOpen) sysWin.refreshNow();
        }
    }

    Timer {
        interval: 1500
        repeat: true
        running: sysWin.isExpanded
        onTriggered: sysWin.refreshNow()
    }

    Timer {
        id: killRefreshTimer
        interval: 260
        repeat: false
        onTriggered: sysWin.refreshNow()
    }

    Process {
        id: monProc
        stdout: SplitParser {
            splitMarker: ""
            onRead: data => {
                try {
                    const obj = JSON.parse(data.trim());
                    sysWin.snap = obj;
                    const hist = sysWin.cpuHistory.slice(1);
                    hist.push(SystemStatsService.cpuPercent);
                    sysWin.cpuHistory = hist;
                    sparkCanvas.requestPaint();
                } catch (e) {}
            }
        }
    }

    VitrumBackdrop {
        id: sysBackdrop
        screen: sysWin.screen
        active: sysWin.isExpanded || ShellState.sysMonVisible
        captureWindows: true
        refreshMs: 420
        regionX: Math.max(0, sysWin.winScreenX - 44)
        regionY: Math.max(0, sysWin.winScreenY - 44)
        regionW: sysWin.width + 88
        regionH: sysWin.height + 88
    }

    FocusScope {
        anchors.fill: parent
        focus: true
        Keys.onEscapePressed: ShellState.closeAll()

        LiquidMorphSurface {
            id: sysCard
            backdrop: sysBackdrop
            screenX: sysWin.winScreenX + x
            screenY: sysWin.winScreenY + y
            x: sysWin.barRight ? (parent.width - width) : 0
            y: sysWin.barBottom ? (parent.height - height) : 0
            expanded: sysWin.isExpanded
            startWidth: 180
            startHeight: ShellState.barHeight
            targetWidth: sysWin.cardWidth
            targetHeight: sysWin.cardHeight
            startRadius: Math.round(ShellState.barHeight / 2)
            targetRadius: 26

            Item {
                width: sysWin.cardWidth
                height: sysWin.cardHeight
                x: sysWin.barRight ? (parent.width - width) : 0
                y: sysWin.barBottom ? (parent.height - height) : 0
                opacity: sysCard.contentProgress
                scale: 0.94 + 0.06 * sysCard.contentProgress
                transformOrigin: sysWin.barBottom ? Item.BottomLeft : Item.TopLeft

                ColumnLayout {
                    id: mainCol
                    anchors.left: parent.left
                    anchors.right: parent.right
                    anchors.top: parent.top
                    anchors.margins: 16
                    spacing: 12

                    // HEADER: Title + Uptime + btop + Close
                    RowLayout {
                        Layout.fillWidth: true
                        spacing: 8

                        Text { text: "󰍛"; font.family: Theme.fontIcon; font.pixelSize: 18; color: Theme.primary }
                        ColumnLayout {
                            Layout.fillWidth: true
                            spacing: 0
                            Text { text: I18n.t("sysMonTitle"); font.family: Theme.fontUi; font.pixelSize: 14; font.weight: Font.Bold; color: Theme.fgSurface }
                            Text {
                                visible: (sysWin.snap.uptime || "").length > 0
                                text: I18n.t("sysUptime") + " " + sysWin.snap.uptime + "  •  Load " + sysWin.snap.load1
                                font.family: Theme.fontMono
                                font.pixelSize: 10
                                color: Theme.fgSurfaceVariant
                            }
                        }

                        GlassPill {
                            implicitWidth: btopRow.implicitWidth + 18
                            implicitHeight: 28
                            cornerRadius: 14
                            interactive: true
                            RowLayout {
                                id: btopRow
                                anchors.centerIn: parent
                                spacing: 5
                                Text { text: "󰆍"; font.family: Theme.fontIcon; font.pixelSize: 13; color: Theme.primary }
                                Text { text: "btop"; font.family: Theme.fontMono; font.pixelSize: 11; font.bold: true; color: Theme.fgSurface }
                            }
                            MouseArea {
                                anchors.fill: parent
                                cursorShape: Qt.PointingHandCursor
                                onClicked: {
                                    ShellState.closeAll();
                                    SystemStatsService.openBtop();
                                }
                            }
                        }

                        GlassPill {
                            implicitWidth: 28; implicitHeight: 28; cornerRadius: 14
                            interactive: true
                            Text { anchors.centerIn: parent; text: "󰅖"; font.family: Theme.fontIcon; font.pixelSize: 13; color: Theme.fgSurface }
                            MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: ShellState.closeAll() }
                        }
                    }

                    // 2x2 TELEMETRY GRID (CPU + Sparkline | GPU & VRAM | RAM | Storage)
                    GridLayout {
                        Layout.fillWidth: true
                        columns: 2
                        columnSpacing: 10
                        rowSpacing: 10

                        // 1. CPU + Live Sparkline
                        GlassPill {
                            Layout.fillWidth: true
                            implicitHeight: 96
                            cornerRadius: 18

                            ColumnLayout {
                                anchors.fill: parent
                                anchors.margins: 11
                                spacing: 4

                                RowLayout {
                                    Layout.fillWidth: true
                                    Text { text: "󰻠  CPU"; font.family: Theme.fontUi; font.pixelSize: 11; font.weight: Font.DemiBold; color: Theme.primary }
                                    Item { Layout.fillWidth: true }
                                    Text {
                                        text: SystemStatsService.cpuPercent + "%" + (SystemStatsService.cpuTemp > 0 ? (" · " + SystemStatsService.cpuTemp + "°C") : "")
                                        font.family: Theme.fontMono
                                        font.pixelSize: 11
                                        font.bold: true
                                        color: SystemStatsService.cpuPercent >= 85 ? Theme.errorColor : Theme.fgSurface
                                    }
                                }

                                Canvas {
                                    id: sparkCanvas
                                    Layout.fillWidth: true
                                    Layout.fillHeight: true
                                    onPaint: {
                                        const ctx = getContext("2d");
                                        ctx.clearRect(0, 0, width, height);
                                        const arr = sysWin.cpuHistory || [];
                                        if (arr.length < 2 || width <= 4 || height <= 4) return;
                                        const step = width / (arr.length - 1);
                                        ctx.beginPath();
                                        ctx.moveTo(0, height);
                                        for (let i = 0; i < arr.length; i++) {
                                            const x = i * step;
                                            const y = height - (Math.max(2, Math.min(100, arr[i])) / 100.0) * (height - 4) - 2;
                                            ctx.lineTo(x, y);
                                        }
                                        ctx.lineTo(width, height);
                                        ctx.closePath();
                                        const grad = ctx.createLinearGradient(0, 0, 0, height);
                                        grad.addColorStop(0.0, Qt.rgba(Theme.primary.r, Theme.primary.g, Theme.primary.b, 0.42));
                                        grad.addColorStop(1.0, Qt.rgba(Theme.primary.r, Theme.primary.g, Theme.primary.b, 0.02));
                                        ctx.fillStyle = grad;
                                        ctx.fill();

                                        ctx.beginPath();
                                        for (let j = 0; j < arr.length; j++) {
                                            const lx = j * step;
                                            const ly = height - (Math.max(2, Math.min(100, arr[j])) / 100.0) * (height - 4) - 2;
                                            if (j === 0) ctx.moveTo(lx, ly);
                                            else ctx.lineTo(lx, ly);
                                        }
                                        ctx.lineWidth = 2;
                                        ctx.strokeStyle = Theme.primary;
                                        ctx.stroke();
                                    }
                                }
                            }
                        }

                        // 2. GPU & VRAM
                        GlassPill {
                            Layout.fillWidth: true
                            implicitHeight: 96
                            cornerRadius: 18

                            ColumnLayout {
                                anchors.fill: parent
                                anchors.margins: 11
                                spacing: 6

                                RowLayout {
                                    Layout.fillWidth: true
                                    Text { text: "󰢮  GPU"; font.family: Theme.fontUi; font.pixelSize: 11; font.weight: Font.DemiBold; color: Theme.tertiary }
                                    Item { Layout.fillWidth: true }
                                    Text {
                                        text: sysWin.snap.gpuAvail
                                            ? (sysWin.snap.gpuPct + "%" + (sysWin.snap.gpuTemp > 0 ? (" · " + sysWin.snap.gpuTemp + "°C") : ""))
                                            : "N/A"
                                        font.family: Theme.fontMono
                                        font.pixelSize: 11
                                        font.bold: true
                                        color: sysWin.snap.gpuTemp >= 82 ? Theme.errorColor : Theme.fgSurface
                                    }
                                }

                                // GPU core load bar
                                Rectangle {
                                    Layout.fillWidth: true
                                    height: 6; radius: 3
                                    color: Qt.rgba(Theme.fgSurfaceVariant.r, Theme.fgSurfaceVariant.g, Theme.fgSurfaceVariant.b, 0.22)
                                    Rectangle {
                                        anchors.left: parent.left; anchors.top: parent.top; anchors.bottom: parent.bottom
                                        width: Math.max(4, parent.width * Math.min(1.0, (sysWin.snap.gpuPct || 0) / 100.0))
                                        radius: 3
                                        color: Theme.tertiary
                                        Behavior on width { NumberAnimation { duration: 280; easing.type: Easing.OutCubic } }
                                    }
                                }

                                RowLayout {
                                    Layout.fillWidth: true
                                    Text { text: "VRAM"; font.family: Theme.fontMono; font.pixelSize: 9; color: Theme.fgSurfaceVariant }
                                    Item { Layout.fillWidth: true }
                                    Text {
                                        text: sysWin.snap.vramTotalMb > 0
                                            ? ((sysWin.snap.vramUsedMb / 1024.0).toFixed(1) + " / " + (sysWin.snap.vramTotalMb / 1024.0).toFixed(0) + " GB")
                                            : "—"
                                        font.family: Theme.fontMono
                                        font.pixelSize: 9
                                        color: Theme.fgSurface
                                    }
                                }

                                Rectangle {
                                    Layout.fillWidth: true
                                    height: 5; radius: 2.5
                                    color: Qt.rgba(Theme.fgSurfaceVariant.r, Theme.fgSurfaceVariant.g, Theme.fgSurfaceVariant.b, 0.20)
                                    Rectangle {
                                        anchors.left: parent.left; anchors.top: parent.top; anchors.bottom: parent.bottom
                                        width: Math.max(3, parent.width * Math.min(1.0, (sysWin.snap.vramPct || 0) / 100.0))
                                        radius: 2.5
                                        color: Theme.primary
                                        Behavior on width { NumberAnimation { duration: 280; easing.type: Easing.OutCubic } }
                                    }
                                }
                            }
                        }

                        // 3. RAM & Swap
                        GlassPill {
                            Layout.fillWidth: true
                            implicitHeight: 68
                            cornerRadius: 16

                            ColumnLayout {
                                anchors.fill: parent
                                anchors.margins: 10
                                spacing: 5

                                RowLayout {
                                    Layout.fillWidth: true
                                    Text { text: "󰍛  RAM"; font.family: Theme.fontUi; font.pixelSize: 11; font.weight: Font.DemiBold; color: Theme.primary }
                                    Item { Layout.fillWidth: true }
                                    Text { text: sysWin.snap.ramUsedGb + " / " + sysWin.snap.ramTotalGb + " GB"; font.family: Theme.fontMono; font.pixelSize: 10; font.bold: true; color: Theme.fgSurface }
                                }

                                Rectangle {
                                    Layout.fillWidth: true
                                    height: 6; radius: 3
                                    color: Qt.rgba(Theme.fgSurfaceVariant.r, Theme.fgSurfaceVariant.g, Theme.fgSurfaceVariant.b, 0.22)
                                    Rectangle {
                                        anchors.left: parent.left; anchors.top: parent.top; anchors.bottom: parent.bottom
                                        width: Math.max(4, parent.width * Math.min(1.0, (sysWin.snap.ramPct || 0) / 100.0))
                                        radius: 3
                                        gradient: Gradient {
                                            orientation: Gradient.Horizontal
                                            GradientStop { position: 0.0; color: Theme.primary }
                                            GradientStop { position: 1.0; color: Theme.tertiary }
                                        }
                                        Behavior on width { NumberAnimation { duration: 280; easing.type: Easing.OutCubic } }
                                    }
                                }
                            }
                        }

                        // 4. Storage (/)
                        GlassPill {
                            Layout.fillWidth: true
                            implicitHeight: 68
                            cornerRadius: 16

                            ColumnLayout {
                                anchors.fill: parent
                                anchors.margins: 10
                                spacing: 5

                                RowLayout {
                                    Layout.fillWidth: true
                                    Text { text: "󰋊  Disk /"; font.family: Theme.fontUi; font.pixelSize: 11; font.weight: Font.DemiBold; color: Theme.secondary }
                                    Item { Layout.fillWidth: true }
                                    Text { text: sysWin.snap.diskUsedGb + " / " + sysWin.snap.diskTotalGb + " GB"; font.family: Theme.fontMono; font.pixelSize: 10; font.bold: true; color: Theme.fgSurface }
                                }

                                Rectangle {
                                    Layout.fillWidth: true
                                    height: 6; radius: 3
                                    color: Qt.rgba(Theme.fgSurfaceVariant.r, Theme.fgSurfaceVariant.g, Theme.fgSurfaceVariant.b, 0.22)
                                    Rectangle {
                                        anchors.left: parent.left; anchors.top: parent.top; anchors.bottom: parent.bottom
                                        width: Math.max(4, parent.width * Math.min(1.0, (sysWin.snap.diskPct || 0) / 100.0))
                                        radius: 3
                                        color: sysWin.snap.diskPct >= 88 ? Theme.errorColor : Theme.secondary
                                        Behavior on width { NumberAnimation { duration: 280; easing.type: Easing.OutCubic } }
                                    }
                                }
                            }
                        }
                    }

                    // TOP PROCESSES HEADER + SORT SWITCHER
                    RowLayout {
                        Layout.fillWidth: true
                        spacing: 6

                        Text { text: I18n.t("sysTopProcs"); font.family: Theme.fontUi; font.pixelSize: 12; font.weight: Font.DemiBold; color: Theme.fgSurface; Layout.fillWidth: true }

                        GlassPill {
                            implicitWidth: 52; implicitHeight: 24; cornerRadius: 12
                            interactive: true
                            active: sysWin.sortBy === "cpu"
                            Text { anchors.centerIn: parent; text: "CPU"; font.family: Theme.fontMono; font.pixelSize: 10; font.bold: true; color: parent.active ? Theme.fgPrimaryContainer : Theme.fgSurfaceVariant }
                            MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: { sysWin.sortBy = "cpu"; sysWin.refreshNow(); } }
                        }

                        GlassPill {
                            implicitWidth: 52; implicitHeight: 24; cornerRadius: 12
                            interactive: true
                            active: sysWin.sortBy === "ram"
                            Text { anchors.centerIn: parent; text: "RAM"; font.family: Theme.fontMono; font.pixelSize: 10; font.bold: true; color: parent.active ? Theme.fgPrimaryContainer : Theme.fgSurfaceVariant }
                            MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: { sysWin.sortBy = "ram"; sysWin.refreshNow(); } }
                        }
                    }

                    // TOP PROCESSES LIST WITH KILL BUTTON
                    ColumnLayout {
                        Layout.fillWidth: true
                        spacing: 4

                        Repeater {
                            model: sysWin.snap.procs || []

                            delegate: Rectangle {
                                id: procRow
                                required property var modelData
                                Layout.fillWidth: true
                                implicitHeight: 30
                                radius: 10
                                color: pHover.containsMouse
                                    ? Qt.rgba(Theme.surfaceContainerHigh.r, Theme.surfaceContainerHigh.g, Theme.surfaceContainerHigh.b, 0.45)
                                    : Qt.rgba(Theme.surfaceContainerHigh.r, Theme.surfaceContainerHigh.g, Theme.surfaceContainerHigh.b, 0.16)

                                MouseArea {
                                    id: pHover
                                    anchors.fill: parent
                                    hoverEnabled: true
                                    acceptedButtons: Qt.NoButton
                                }

                                RowLayout {
                                    anchors.fill: parent
                                    anchors.leftMargin: 10
                                    anchors.rightMargin: 6
                                    spacing: 8

                                    Text {
                                        text: procRow.modelData.name
                                        font.family: Theme.fontUi
                                        font.pixelSize: 11
                                        font.weight: Font.Medium
                                        color: Theme.fgSurface
                                        Layout.fillWidth: true
                                        elide: Text.ElideRight
                                    }

                                    Text {
                                        text: "#" + procRow.modelData.pid
                                        font.family: Theme.fontMono
                                        font.pixelSize: 9
                                        color: Theme.fgSurfaceVariant
                                        opacity: 0.72
                                    }

                                    Text {
                                        text: procRow.modelData.cpu.toFixed(1) + "%"
                                        font.family: Theme.fontMono
                                        font.pixelSize: 10
                                        font.bold: sysWin.sortBy === "cpu"
                                        color: procRow.modelData.cpu >= 40 ? Theme.errorColor : (sysWin.sortBy === "cpu" ? Theme.primary : Theme.fgSurface)
                                        Layout.preferredWidth: 44
                                        horizontalAlignment: Text.AlignRight
                                    }

                                    Text {
                                        text: procRow.modelData.memMb >= 1024
                                            ? ((procRow.modelData.memMb / 1024.0).toFixed(1) + "G")
                                            : (procRow.modelData.memMb + "M")
                                        font.family: Theme.fontMono
                                        font.pixelSize: 10
                                        font.bold: sysWin.sortBy === "ram"
                                        color: sysWin.sortBy === "ram" ? Theme.tertiary : Theme.fgSurfaceVariant
                                        Layout.preferredWidth: 44
                                        horizontalAlignment: Text.AlignRight
                                    }

                                    // Safe Kill button (LMB = SIGTERM, RMB = SIGKILL)
                                    Rectangle {
                                        implicitWidth: 22; implicitHeight: 22; radius: 11
                                        color: killMouse.containsMouse
                                            ? Qt.rgba(Theme.errorColor.r, Theme.errorColor.g, Theme.errorColor.b, 0.85)
                                            : Qt.rgba(Theme.errorColor.r, Theme.errorColor.g, Theme.errorColor.b, pHover.containsMouse ? 0.22 : 0.08)
                                        Behavior on color { ColorAnimation { duration: 110 } }

                                        Text {
                                            anchors.centerIn: parent
                                            text: "󰅖"
                                            font.family: Theme.fontIcon
                                            font.pixelSize: 11
                                            color: killMouse.containsMouse ? "#ffffff" : Theme.errorColor
                                        }

                                        MouseArea {
                                            id: killMouse
                                            anchors.fill: parent
                                            hoverEnabled: true
                                            acceptedButtons: Qt.LeftButton | Qt.RightButton
                                            cursorShape: Qt.PointingHandCursor
                                            onClicked: mouse => sysWin.killPid(procRow.modelData.pid, mouse.button === Qt.RightButton)
                                        }
                                    }
                                }
                            }
                        }
                    }

                    Text {
                        text: I18n.t("sysKillHint")
                        font.family: Theme.fontMono
                        font.pixelSize: 9
                        color: Theme.fgSurfaceVariant
                        opacity: 0.72
                    }
                }
            }
        }
    }
}
