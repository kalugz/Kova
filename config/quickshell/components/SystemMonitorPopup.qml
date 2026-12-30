import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import "../services"

Item {
    id: sysWin

    // Kova System & GPU Task Monitor — Unified Single-Surface Drawer
    required property var screen

    readonly property bool   barTop:        ShellState.barPosition === "top"
    readonly property bool   barBottom:     ShellState.barPosition === "bottom"
    readonly property bool   barLeft:       ShellState.barPosition === "left"
    readonly property bool   barRight:      ShellState.barPosition === "right"
    readonly property bool   barVertical:   barLeft || barRight
    readonly property int    barH:          Math.max(34, Math.min(48, ShellState.barHeight || 42))
    readonly property int    edgeBarH:      ShellState.barStyle === "crown" ? Math.max(32, barH - 4) : barH
    readonly property int    edgeBarW:      Math.max(44, Math.min(54, barH + 4))
    readonly property bool   isEdgeBar:     ShellState.barStyle === "crown" || ShellState.barStyle === "attached"
    readonly property bool   isAttachedPop: isEdgeBar && ShellState.popupStyle !== "floating"
    readonly property bool   isHorizAttach: isAttachedPop && !barVertical
    readonly property bool   isVertAttach:  isAttachedPop && barVertical
    readonly property string attachEdgeStr: barTop ? "top" : (barBottom ? "bottom" : (barLeft ? "left" : "right"))
    readonly property int    horizGap:      isHorizAttach ? edgeBarH : (barH + (ShellState.barStyle === "attached" ? 8 : 18))
    readonly property int    vertGap:       isVertAttach ? edgeBarW : (edgeBarW + (isEdgeBar ? 8 : 18))

    readonly property real cardWidth: 444
    readonly property real cardHeight: Math.max(412, mainCol.implicitHeight + Theme.padMd * 2)
    readonly property Item hitTarget: sysCard
    readonly property int  requiredWidth:  Math.ceil(vertGap + cardWidth + 16)
    readonly property int  requiredHeight: Math.ceil(horizGap + Math.max(cardHeight, 560) + 16)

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

    function refreshNow(force) {
        if (monProc.running && !force) return;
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
            refreshNow(true);
        });
    }

    Connections {
        target: ShellState
        function onSysMonOpenChanged() {
            sysWin.isExpanded = ShellState.sysMonOpen;
            if (ShellState.sysMonOpen) sysWin.refreshNow(true);
        }
    }

    Timer {
        interval: 1500
        repeat: true
        running: sysWin.isExpanded
        onTriggered: sysWin.refreshNow(false)
    }

    Timer {
        id: killRefreshTimer
        interval: 260
        repeat: false
        onTriggered: sysWin.refreshNow(true)
    }

    Process {
        id: monProc
        stdout: StdioCollector {
            id: monCollector
            waitForEnd: true
            onStreamFinished: {
                try {
                    const obj = JSON.parse(String(monCollector.text || "").trim());
                    sysWin.snap = obj;
                    const hist = sysWin.cpuHistory.slice(1);
                    hist.push(SystemStatsService.cpuPercent);
                    sysWin.cpuHistory = hist;
                    sparkCanvas.requestPaint();
                } catch (e) {}
            }
        }
    }

    FocusScope {
        anchors.fill: parent
        focus: true
        Keys.onEscapePressed: ShellState.closeAll()

        LiquidMorphSurface {
            id: sysCard
            x: sysWin.barLeft ? sysWin.vertGap : (sysWin.barRight ? (parent.width - sysWin.vertGap - width) : (sysWin.isHorizAttach ? 0 : 14))
            y: sysWin.barTop ? sysWin.horizGap : (sysWin.barBottom ? (parent.height - sysWin.horizGap - height) : (sysWin.isVertAttach ? 16 : 14))
            expanded: sysWin.isExpanded
            crownMode: sysWin.isAttachedPop
            crownEdge: sysWin.attachEdgeStr
            crownWingR: 18
            crownAttachStart: sysWin.isHorizAttach
            crownAttachEnd: false
            startWidth: sysWin.isVertAttach ? 14 : (sysWin.isHorizAttach ? 210 : 180)
            startHeight: sysWin.isVertAttach ? Math.min(sysWin.cardHeight + 36, 180) : (sysWin.isHorizAttach ? 14 : sysWin.barH)
            targetWidth: sysWin.cardWidth + (sysWin.isHorizAttach ? 18 : 0)
            targetHeight: sysWin.cardHeight + (sysWin.isVertAttach ? 36 : 0)
            startRadius: sysWin.isAttachedPop ? Theme.rLg : Math.round((sysWin.barVertical ? sysWin.edgeBarW : sysWin.barH) / 2)
            targetRadius: Theme.rXl

            Item {
                anchors.fill: parent
                anchors.leftMargin: 0
                anchors.rightMargin: sysWin.isHorizAttach ? 18 : 0
                anchors.topMargin: sysWin.isVertAttach ? 18 : 0
                anchors.bottomMargin: sysWin.isVertAttach ? 18 : 0
                clip: true

                Item {
                    width: sysWin.cardWidth
                    height: sysWin.cardHeight
                    x: sysWin.barRight ? (parent.width - width) : 0
                    y: sysWin.barBottom ? (parent.height - height) : 0
                    opacity: sysCard.contentProgress
                    scale: 0.96 + 0.04 * sysCard.contentProgress
                    transformOrigin: sysWin.barBottom ? Item.BottomLeft : (sysWin.barRight ? Item.Right : (sysWin.barLeft ? Item.Left : Item.TopLeft))

                    ColumnLayout {
                        id: mainCol
                        anchors.left: parent.left; anchors.right: parent.right; anchors.top: parent.top
                        anchors.margins: Theme.padMd
                        spacing: Theme.gapSm + 2

                        // HEADER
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
                                    text: I18n.t("sysUptime") + " " + sysWin.snap.uptime + "  ·  Load " + sysWin.snap.load1
                                    font.family: Theme.fontMono; font.pixelSize: 10; color: Theme.fgSurfaceVariant
                                }
                            }

                            Rectangle {
                                implicitWidth: btopRow.implicitWidth + 18; implicitHeight: 28; radius: Theme.rSm
                                color: btopM.containsMouse ? Theme.primaryContainer : Theme.tonalMid
                                RowLayout {
                                    id: btopRow; anchors.centerIn: parent; spacing: 5
                                    Text { text: "󰆍"; font.family: Theme.fontIcon; font.pixelSize: 13; color: btopM.containsMouse ? Theme.fgPrimaryContainer : Theme.primary }
                                    Text { text: "btop"; font.family: Theme.fontMono; font.pixelSize: 11; font.bold: true; color: btopM.containsMouse ? Theme.fgPrimaryContainer : Theme.fgSurface }
                                }
                                MouseArea { id: btopM; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: { ShellState.closeAll(); SystemStatsService.openBtop(); } }
                            }

                            Rectangle {
                                implicitWidth: 28; implicitHeight: 28; radius: Theme.rSm
                                color: sysClsM.containsMouse ? Theme.tonalHigh : Theme.tonalMid
                                Text { anchors.centerIn: parent; text: "󰅖"; font.family: Theme.fontIcon; font.pixelSize: 13; color: Theme.fgSurface }
                                MouseArea { id: sysClsM; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: ShellState.closeAll() }
                            }
                        }

                        // 2x2 TELEMETRY GRID (pure borderless M3 tonal cards!)
                        GridLayout {
                            Layout.fillWidth: true
                            columns: 2
                            columnSpacing: Theme.gapSm
                            rowSpacing: Theme.gapSm

                            // 1. CPU + Live Sparkline
                            Rectangle {
                                Layout.fillWidth: true
                                implicitHeight: 92
                                radius: Theme.rLg
                                color: Theme.tonalLow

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
                                            font.family: Theme.fontMono; font.pixelSize: 11; font.bold: true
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
                                            grad.addColorStop(0.0, Qt.rgba(Theme.primary.r, Theme.primary.g, Theme.primary.b, 0.38));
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
                            Rectangle {
                                Layout.fillWidth: true
                                implicitHeight: 92
                                radius: Theme.rLg
                                color: Theme.tonalLow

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
                                            font.family: Theme.fontMono; font.pixelSize: 11; font.bold: true
                                            color: sysWin.snap.gpuTemp >= 82 ? Theme.errorColor : Theme.fgSurface
                                        }
                                    }

                                    Rectangle {
                                        Layout.fillWidth: true; height: 6; radius: 3; color: Theme.tonalHigh
                                        Rectangle {
                                            anchors.left: parent.left; anchors.top: parent.top; anchors.bottom: parent.bottom
                                            width: Math.max(4, parent.width * Math.min(1.0, (sysWin.snap.gpuPct || 0) / 100.0))
                                            radius: 3; color: Theme.tertiary
                                            Behavior on width { NumberAnimation { duration: ShellState.animMs(180); easing.type: Easing.OutCubic } }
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
                                            font.family: Theme.fontMono; font.pixelSize: 9; color: Theme.fgSurface
                                        }
                                    }

                                    Rectangle {
                                        Layout.fillWidth: true; height: 5; radius: 3; color: Theme.tonalHigh
                                        Rectangle {
                                            anchors.left: parent.left; anchors.top: parent.top; anchors.bottom: parent.bottom
                                            width: Math.max(3, parent.width * Math.min(1.0, (sysWin.snap.vramPct || 0) / 100.0))
                                            radius: 3; color: Theme.primary
                                            Behavior on width { NumberAnimation { duration: ShellState.animMs(180); easing.type: Easing.OutCubic } }
                                        }
                                    }
                                }
                            }

                            // 3. RAM
                            Rectangle {
                                Layout.fillWidth: true
                                implicitHeight: 64
                                radius: Theme.rMd
                                color: Theme.tonalLow

                                ColumnLayout {
                                    anchors.fill: parent
                                    anchors.margins: 10
                                    spacing: 6

                                    RowLayout {
                                        Layout.fillWidth: true
                                        Text { text: "󰍛  RAM"; font.family: Theme.fontUi; font.pixelSize: 11; font.weight: Font.DemiBold; color: Theme.primary }
                                        Item { Layout.fillWidth: true }
                                        Text { text: sysWin.snap.ramUsedGb + " / " + sysWin.snap.ramTotalGb + " GB"; font.family: Theme.fontMono; font.pixelSize: 10; font.bold: true; color: Theme.fgSurface }
                                    }

                                    Rectangle {
                                        Layout.fillWidth: true; height: 6; radius: 3; color: Theme.tonalHigh
                                        Rectangle {
                                            anchors.left: parent.left; anchors.top: parent.top; anchors.bottom: parent.bottom
                                            width: Math.max(4, parent.width * Math.min(1.0, (sysWin.snap.ramPct || 0) / 100.0))
                                            radius: 3; color: Theme.primary
                                            Behavior on width { NumberAnimation { duration: ShellState.animMs(180); easing.type: Easing.OutCubic } }
                                        }
                                    }
                                }
                            }

                            // 4. Storage (/)
                            Rectangle {
                                Layout.fillWidth: true
                                implicitHeight: 64
                                radius: Theme.rMd
                                color: Theme.tonalLow

                                ColumnLayout {
                                    anchors.fill: parent
                                    anchors.margins: 10
                                    spacing: 6

                                    RowLayout {
                                        Layout.fillWidth: true
                                        Text { text: "󰋊  Disk /"; font.family: Theme.fontUi; font.pixelSize: 11; font.weight: Font.DemiBold; color: Theme.secondary }
                                        Item { Layout.fillWidth: true }
                                        Text { text: sysWin.snap.diskUsedGb + " / " + sysWin.snap.diskTotalGb + " GB"; font.family: Theme.fontMono; font.pixelSize: 10; font.bold: true; color: Theme.fgSurface }
                                    }

                                    Rectangle {
                                        Layout.fillWidth: true; height: 6; radius: 3; color: Theme.tonalHigh
                                        Rectangle {
                                            anchors.left: parent.left; anchors.top: parent.top; anchors.bottom: parent.bottom
                                            width: Math.max(4, parent.width * Math.min(1.0, (sysWin.snap.diskPct || 0) / 100.0))
                                            radius: 3; color: sysWin.snap.diskPct >= 88 ? Theme.errorColor : Theme.secondary
                                            Behavior on width { NumberAnimation { duration: ShellState.animMs(180); easing.type: Easing.OutCubic } }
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

                            Rectangle {
                                implicitWidth: 50; implicitHeight: 24; radius: Theme.rSm
                                color: sysWin.sortBy === "cpu" ? Theme.primaryContainer : Theme.tonalMid
                                Text { anchors.centerIn: parent; text: "CPU"; font.family: Theme.fontMono; font.pixelSize: 10; font.bold: true; color: sysWin.sortBy === "cpu" ? Theme.fgPrimaryContainer : Theme.fgSurfaceVariant }
                                MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: { sysWin.sortBy = "cpu"; sysWin.refreshNow(true); } }
                            }

                            Rectangle {
                                implicitWidth: 50; implicitHeight: 24; radius: Theme.rSm
                                color: sysWin.sortBy === "ram" ? Theme.primaryContainer : Theme.tonalMid
                                Text { anchors.centerIn: parent; text: "RAM"; font.family: Theme.fontMono; font.pixelSize: 10; font.bold: true; color: sysWin.sortBy === "ram" ? Theme.fgPrimaryContainer : Theme.fgSurfaceVariant }
                                MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: { sysWin.sortBy = "ram"; sysWin.refreshNow(true); } }
                            }
                        }

                        // TOP PROCESSES LIST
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
                                    radius: Theme.rSm
                                    color: pHover.containsMouse ? Theme.tonalMid : Theme.tonalLow

                                    MouseArea {
                                        id: pHover
                                        anchors.fill: parent
                                        hoverEnabled: true
                                        acceptedButtons: Qt.NoButton
                                    }

                                    RowLayout {
                                        anchors.fill: parent
                                        anchors.leftMargin: 10; anchors.rightMargin: 6
                                        spacing: 8

                                        Text {
                                            text: procRow.modelData.name
                                            font.family: Theme.fontUi; font.pixelSize: 11; font.weight: Font.Medium
                                            color: Theme.fgSurface; Layout.fillWidth: true; elide: Text.ElideRight
                                        }

                                        Text { text: "#" + procRow.modelData.pid; font.family: Theme.fontMono; font.pixelSize: 9; color: Theme.fgSurfaceVariant; opacity: 0.72 }

                                        Text {
                                            text: Number(procRow.modelData.cpu || 0).toFixed(1) + "%"
                                            font.family: Theme.fontMono; font.pixelSize: 10; font.bold: sysWin.sortBy === "cpu"
                                            color: Number(procRow.modelData.cpu || 0) >= 40 ? Theme.errorColor : (sysWin.sortBy === "cpu" ? Theme.primary : Theme.fgSurface)
                                            Layout.preferredWidth: 44; horizontalAlignment: Text.AlignRight
                                        }

                                        Text {
                                            text: procRow.modelData.memMb >= 1024
                                                ? ((procRow.modelData.memMb / 1024.0).toFixed(1) + "G")
                                                : (procRow.modelData.memMb + "M")
                                            font.family: Theme.fontMono; font.pixelSize: 10; font.bold: sysWin.sortBy === "ram"
                                            color: sysWin.sortBy === "ram" ? Theme.tertiary : Theme.fgSurfaceVariant
                                            Layout.preferredWidth: 44; horizontalAlignment: Text.AlignRight
                                        }

                                        Rectangle {
                                            implicitWidth: 22; implicitHeight: 22; radius: Theme.rXs
                                            color: killMouse.containsMouse
                                                ? Theme.errorColor
                                                : Qt.rgba(Theme.errorColor.r, Theme.errorColor.g, Theme.errorColor.b, pHover.containsMouse ? 0.24 : 0.10)
                                            Behavior on color { ColorAnimation { duration: ShellState.animMs(100) } }

                                            Text { anchors.centerIn: parent; text: "󰅖"; font.family: Theme.fontIcon; font.pixelSize: 11; color: killMouse.containsMouse ? Theme.contrastInk(Theme.errorColor) : Theme.errorColor }
                                            MouseArea {
                                                id: killMouse
                                                anchors.fill: parent; hoverEnabled: true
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
                            font.family: Theme.fontMono; font.pixelSize: 9
                            color: Theme.fgSurfaceVariant; opacity: 0.72
                        }
                    }
                }
            }
        }
    }
}
