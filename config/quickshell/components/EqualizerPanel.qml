import QtQuick
import QtQuick.Layouts
import "../services"

// Serpantinum-inspired 10-Band PipeWire Equalizer with smooth spline curve & vertical faders
ColumnLayout {
    id: eqRoot

    spacing: 10

    readonly property var freqLabels: ["32", "64", "125", "250", "500", "1k", "2k", "4k", "8k", "16k"]
    readonly property var presets: [
        { name: "Flat",       vals: [0, 0, 0, 0, 0, 0, 0, 0, 0, 0] },
        { name: "Bass",       vals: [6, 5, 3.5, 1.5, 0, 0, 0.5, 1, 1.5, 1] },
        { name: "Vocal",      vals: [-2, -1.5, 0, 1.5, 3.5, 4, 3, 1.5, 0, -1] },
        { name: "Rock",       vals: [4, 3, 1, -1, -1.5, 0, 2, 3.5, 4, 3.5] },
        { name: "Electronic", vals: [5, 4, 1.5, 0, -1.5, 1, 0.5, 2.5, 4, 4.5] },
        { name: "Gaming",     vals: [-2, -1, 0, 1, 2.5, 3, 4.5, 5, 3, 1] },
        { name: "Cinema",     vals: [4.5, 3.5, 2, 0.5, 0, 1, 2, 2.5, 3, 2] }
    ]

    // Header: Title + Power Switch + Reset Flat
    RowLayout {
        Layout.fillWidth: true
        spacing: 8

        GlassPill {
            Layout.fillWidth: true
            implicitHeight: 44
            cornerRadius: 15
            interactive: true
            active: ShellState.eqEnabled

            RowLayout {
                anchors.fill: parent
                anchors.leftMargin: 14
                anchors.rightMargin: 14
                spacing: 10

                Text {
                    text: "󰺢"
                    font.family: Theme.fontIcon
                    font.pixelSize: 18
                    color: ShellState.eqEnabled ? Theme.fgPrimaryContainer : Theme.fgSurfaceVariant
                }
                Text {
                    text: I18n.t("eqTitle")
                    font.family: Theme.fontUi
                    font.pixelSize: 13
                    font.weight: Font.DemiBold
                    color: ShellState.eqEnabled ? Theme.fgPrimaryContainer : Theme.fgSurface
                    Layout.fillWidth: true
                    elide: Text.ElideRight
                }
                Text {
                    text: ShellState.eqEnabled ? ("ON • " + ShellState.eqPreset) : "OFF"
                    font.family: Theme.fontMono
                    font.pixelSize: 11
                    font.bold: true
                    color: ShellState.eqEnabled ? Theme.primary : Theme.outline
                }
            }

            MouseArea {
                anchors.fill: parent
                cursorShape: Qt.PointingHandCursor
                onClicked: ShellState.toggleEq()
            }
        }

        GlassPill {
            implicitWidth: flatLbl.implicitWidth + 24
            implicitHeight: 44
            cornerRadius: 15
            interactive: true

            Text {
                id: flatLbl
                anchors.centerIn: parent
                text: "󰑐  " + I18n.t("eqResetFlat")
                font.family: Theme.fontUi
                font.pixelSize: 12
                color: Theme.fgSurface
            }

            MouseArea {
                anchors.fill: parent
                cursorShape: Qt.PointingHandCursor
                onClicked: ShellState.applyEqPreset("Flat", [0, 0, 0, 0, 0, 0, 0, 0, 0, 0])
            }
        }
    }

    // Preset selector row
    RowLayout {
        Layout.fillWidth: true
        spacing: 6

        Repeater {
            model: eqRoot.presets

            GlassPill {
                required property var modelData
                Layout.fillWidth: true
                implicitHeight: 30
                cornerRadius: 14
                interactive: true
                active: ShellState.eqPreset === modelData.name

                Text {
                    anchors.centerIn: parent
                    text: parent.modelData.name
                    font.family: Theme.fontUi
                    font.pixelSize: 11
                    font.weight: parent.active ? Font.DemiBold : Font.Normal
                    color: parent.active ? Theme.fgPrimaryContainer : Theme.fgSurface
                }

                MouseArea {
                    anchors.fill: parent
                    cursorShape: Qt.PointingHandCursor
                    onClicked: ShellState.applyEqPreset(parent.modelData.name, parent.modelData.vals)
                }
            }
        }
    }

    // 10-Band Curve Graph + Vertical Faders Card
    Rectangle {
        Layout.fillWidth: true
        implicitHeight: 214
        radius: 22
        color: Qt.rgba(Theme.surfaceContainerHigh.r, Theme.surfaceContainerHigh.g, Theme.surfaceContainerHigh.b, Theme.isDark ? 0.28 : 0.38)
        border.width: 1
        border.color: ShellState.eqEnabled
            ? Qt.rgba(Theme.primary.r, Theme.primary.g, Theme.primary.b, 0.45)
            : Qt.rgba(1, 1, 1, Theme.isDark ? 0.12 : 0.35)

        // Smooth spline curve canvas behind sliders
        Canvas {
            id: eqCanvas
            anchors.left: parent.left
            anchors.right: parent.right
            anchors.top: parent.top
            anchors.bottom: parent.bottom
            anchors.leftMargin: 30
            anchors.rightMargin: 12
            anchors.topMargin: 28
            anchors.bottomMargin: 28

            property var bandsRef: ShellState.eqBands
            property bool eqOn: ShellState.eqEnabled
            property color colPrim: Theme.primary
            property color colTert: Theme.tertiary
            property color colMuted: Theme.fgSurfaceVariant

            onBandsRefChanged: requestPaint()
            onEqOnChanged: requestPaint()
            onColPrimChanged: requestPaint()
            onColTertChanged: requestPaint()
            onWidthChanged: requestPaint()
            onHeightChanged: requestPaint()

            onPaint: {
                const ctx = getContext("2d");
                ctx.clearRect(0, 0, width, height);
                if (width <= 10 || height <= 10) return;

                const bands = bandsRef || [0, 0, 0, 0, 0, 0, 0, 0, 0, 0];
                const padY = 8;
                const usableH = height - padY * 2;
                const midY = padY + usableH * 0.5;

                // Subtle horizontal reference grid (+12, +6, 0, -6, -12 dB)
                for (let g = 0; g <= 4; g++) {
                    const gy = padY + (usableH * g) / 4.0;
                    ctx.beginPath();
                    ctx.moveTo(0, gy);
                    ctx.lineTo(width, gy);
                    ctx.lineWidth = (g === 2) ? 1.2 : 0.7;
                    ctx.strokeStyle = (g === 2)
                        ? Qt.rgba(colMuted.r, colMuted.g, colMuted.b, 0.35)
                        : Qt.rgba(colMuted.r, colMuted.g, colMuted.b, 0.14);
                    ctx.stroke();
                }

                // Compute band point coordinates aligned with the 10 column centers
                const pts = [];
                const colW = width / 10.0;
                for (let i = 0; i < 10; i++) {
                    const db = bands[i] || 0.0;
                    const norm = (12.0 - db) / 24.0;
                    pts.push({
                        x: colW * (i + 0.5),
                        y: padY + norm * usableH
                    });
                }

                // Helper to trace smooth Catmull-Rom spline through band points
                function traceCurve() {
                    ctx.moveTo(pts[0].x, pts[0].y);
                    for (let i = 0; i < pts.length - 1; i++) {
                        const p0 = pts[Math.max(0, i - 1)];
                        const p1 = pts[i];
                        const p2 = pts[i + 1];
                        const p3 = pts[Math.min(pts.length - 1, i + 2)];
                        const cp1x = p1.x + (p2.x - p0.x) / 6.0;
                        const cp1y = Math.max(padY, Math.min(height - padY, p1.y + (p2.y - p0.y) / 6.0));
                        const cp2x = p2.x - (p3.x - p1.x) / 6.0;
                        const cp2y = Math.max(padY, Math.min(height - padY, p2.y - (p3.y - p1.y) / 6.0));
                        ctx.bezierCurveTo(cp1x, cp1y, cp2x, cp2y, p2.x, p2.y);
                    }
                }

                const alphaMul = eqOn ? 1.0 : 0.42;

                // Soft glowing area fill to 0 dB center line
                ctx.beginPath();
                ctx.moveTo(pts[0].x, midY);
                ctx.lineTo(pts[0].x, pts[0].y);
                for (let i = 0; i < pts.length - 1; i++) {
                    const p0 = pts[Math.max(0, i - 1)];
                    const p1 = pts[i];
                    const p2 = pts[i + 1];
                    const p3 = pts[Math.min(pts.length - 1, i + 2)];
                    const cp1x = p1.x + (p2.x - p0.x) / 6.0;
                    const cp1y = Math.max(padY, Math.min(height - padY, p1.y + (p2.y - p0.y) / 6.0));
                    const cp2x = p2.x - (p3.x - p1.x) / 6.0;
                    const cp2y = Math.max(padY, Math.min(height - padY, p2.y - (p3.y - p1.y) / 6.0));
                    ctx.bezierCurveTo(cp1x, cp1y, cp2x, cp2y, p2.x, p2.y);
                }
                ctx.lineTo(pts[pts.length - 1].x, midY);
                ctx.closePath();

                const fillGrad = ctx.createLinearGradient(0, 0, width, 0);
                fillGrad.addColorStop(0.0, Qt.rgba(colPrim.r, colPrim.g, colPrim.b, 0.24 * alphaMul));
                fillGrad.addColorStop(1.0, Qt.rgba(colTert.r, colTert.g, colTert.b, 0.24 * alphaMul));
                ctx.fillStyle = fillGrad;
                ctx.fill();

                // Crisp glowing spline stroke
                ctx.beginPath();
                traceCurve();
                const strokeGrad = ctx.createLinearGradient(0, 0, width, 0);
                strokeGrad.addColorStop(0.0, Qt.rgba(colPrim.r, colPrim.g, colPrim.b, 0.95 * alphaMul));
                strokeGrad.addColorStop(1.0, Qt.rgba(colTert.r, colTert.g, colTert.b, 0.95 * alphaMul));
                ctx.lineWidth = 2.6;
                ctx.strokeStyle = strokeGrad;
                ctx.stroke();
            }
        }

        // Left dB axis labels (+12 / 0 / -12)
        ColumnLayout {
            anchors.left: parent.left
            anchors.top: parent.top
            anchors.bottom: parent.bottom
            anchors.leftMargin: 8
            anchors.topMargin: 30
            anchors.bottomMargin: 30
            width: 22

            Text { text: "+12"; font.family: Theme.fontMono; font.pixelSize: 8; color: Theme.fgSurfaceVariant; opacity: 0.7 }
            Item { Layout.fillHeight: true }
            Text { text: "  0"; font.family: Theme.fontMono; font.pixelSize: 8; color: Theme.fgSurfaceVariant; opacity: 0.85 }
            Item { Layout.fillHeight: true }
            Text { text: "-12"; font.family: Theme.fontMono; font.pixelSize: 8; color: Theme.fgSurfaceVariant; opacity: 0.7 }
        }

        // 10 Interactive Vertical Sliders
        RowLayout {
            anchors.fill: parent
            anchors.leftMargin: 30
            anchors.rightMargin: 12
            anchors.topMargin: 8
            anchors.bottomMargin: 8
            spacing: 0

            Repeater {
                model: 10

                delegate: ColumnLayout {
                    id: bandCol
                    required property int index
                    readonly property real dbVal: ShellState.eqBands[index] || 0.0
                    readonly property real normY: (12.0 - dbVal) / 24.0

                    Layout.fillWidth: true
                    Layout.fillHeight: true
                    spacing: 2

                    // Top live dB readout
                    Text {
                        Layout.alignment: Qt.AlignHCenter
                        text: (bandCol.dbVal > 0 ? "+" : "") + (Math.abs(bandCol.dbVal % 1) > 0.05 ? bandCol.dbVal.toFixed(1) : Math.round(bandCol.dbVal))
                        font.family: Theme.fontMono
                        font.pixelSize: 9
                        font.bold: Math.abs(bandCol.dbVal) > 0.05
                        color: Math.abs(bandCol.dbVal) > 0.05 ? Theme.primary : Theme.fgSurfaceVariant
                    }

                    // Interactive vertical fader track
                    Item {
                        id: trackArea
                        Layout.fillWidth: true
                        Layout.fillHeight: true

                        readonly property real padY: 8
                        readonly property real usableH: Math.max(1, height - padY * 2)
                        readonly property real thumbCenterY: padY + bandCol.normY * usableH
                        readonly property real zeroY: padY + usableH * 0.5

                        // Thin vertical guide rail
                        Rectangle {
                            anchors.horizontalCenter: parent.horizontalCenter
                            y: trackArea.padY
                            width: 3
                            height: trackArea.usableH
                            radius: 1.5
                            color: Qt.rgba(Theme.fgSurfaceVariant.r, Theme.fgSurfaceVariant.g, Theme.fgSurfaceVariant.b, 0.22)
                        }

                        // Active boost/cut segment from 0 dB center line
                        Rectangle {
                            anchors.horizontalCenter: parent.horizontalCenter
                            y: Math.min(trackArea.zeroY, trackArea.thumbCenterY)
                            width: 3.5
                            height: Math.abs(trackArea.thumbCenterY - trackArea.zeroY)
                            radius: 1.75
                            color: bandCol.index < 5 ? Theme.primary : Theme.tertiary
                            opacity: ShellState.eqEnabled ? 0.92 : 0.45
                        }

                        // Material 3 circular thumb
                        Rectangle {
                            anchors.horizontalCenter: parent.horizontalCenter
                            y: trackArea.thumbCenterY - height / 2
                            width: bandDrag.pressed ? 16 : (bandDrag.containsMouse ? 14 : 11)
                            height: width
                            radius: width / 2
                            color: ShellState.eqEnabled
                                ? (bandCol.index < 5 ? Theme.primary : Theme.tertiary)
                                : Theme.fgSurfaceVariant
                            border.width: 2
                            border.color: Theme.surfaceContainer
                            Behavior on width { NumberAnimation { duration: 110 } }
                        }

                        MouseArea {
                            id: bandDrag
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor

                            function setFromY(my) {
                                const frac = Math.max(0.0, Math.min(1.0, (my - trackArea.padY) / trackArea.usableH));
                                const db = 12.0 - frac * 24.0;
                                ShellState.setEqBand(bandCol.index, db);
                            }

                            onPressed: mouse => setFromY(mouse.y)
                            onPositionChanged: mouse => { if (pressed) setFromY(mouse.y); }
                            onDoubleClicked: ShellState.setEqBand(bandCol.index, 0.0)
                            onWheel: wheel => {
                                const delta = wheel.angleDelta.y > 0 ? 0.5 : -0.5;
                                ShellState.setEqBand(bandCol.index, bandCol.dbVal + delta);
                            }
                        }
                    }

                    // Bottom frequency label
                    Text {
                        Layout.alignment: Qt.AlignHCenter
                        text: eqRoot.freqLabels[bandCol.index]
                        font.family: Theme.fontMono
                        font.pixelSize: 9
                        color: Theme.fgSurfaceVariant
                    }
                }
            }
        }
    }

    Text {
        text: I18n.t("eqHint")
        font.family: Theme.fontMono
        font.pixelSize: 10
        color: Theme.fgSurfaceVariant
        opacity: 0.8
    }
}
