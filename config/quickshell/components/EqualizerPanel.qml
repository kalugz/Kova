import QtQuick
import QtQuick.Layouts
import "../services"

// Kova 10-Band PipeWire Equalizer Studio (ZERO shaders, ZERO icon boxes, pure M3 Expressive)
// Features Catmull-Rom spline curve, crisp M3 pill faders, per-device auto-profiles & JSON export/import.
ColumnLayout {
    id: eqRoot

    property bool compact: false
    spacing: compact ? Theme.gapSm : Theme.gapSm + 2

    readonly property var freqLabels: ["32", "64", "125", "250", "500", "1k", "2k", "4k", "8k", "16k"]
    readonly property var presets: [
        { name: "Flat",       vals: [0, 0, 0, 0, 0, 0, 0, 0, 0, 0] },
        { name: "Bass",       vals: [6, 5, 3.5, 1.5, 0, 0, 0.5, 1, 1.5, 1] },
        { name: "Treble",     vals: [-1, -0.5, 0, 0, 0.5, 1.5, 3, 4.5, 5.5, 5] },
        { name: "Vocal",      vals: [-2, -1.5, 0, 1.5, 3.5, 4, 3, 1.5, 0, -1] },
        { name: "Pop",        vals: [-1, 1.5, 3.5, 4, 2.5, 0, -1, 1, 2.5, 3] },
        { name: "Rock",       vals: [4, 3, 1, -1, -1.5, 0, 2, 3.5, 4, 3.5] },
        { name: "Electronic", vals: [5, 4, 1.5, 0, -1.5, 1, 0.5, 2.5, 4, 4.5] },
        { name: "Gaming",     vals: [-2, -1, 0, 1, 2.5, 3, 4.5, 5, 3, 1] }
    ]

    // Header: Power Toggle Row + Reset Flat
    RowLayout {
        Layout.fillWidth: true
        spacing: 7

        Rectangle {
            Layout.fillWidth: true
            implicitHeight: eqRoot.compact ? 40 : 44
            radius: Theme.rMd
            clip: true
            color: ShellState.eqEnabled
                ? Theme.primaryContainer
                : (eqPwrM.containsMouse ? Theme.tonalHigh : Theme.tonalMid)
            Behavior on color { ColorAnimation { duration: ShellState.animMs(125) } }

            StateLayer { rippleColor: ShellState.eqEnabled ? Theme.fgPrimaryContainer : Theme.primary }

            RowLayout {
                anchors.fill: parent
                anchors.leftMargin: 12
                anchors.rightMargin: 10
                spacing: 10

                Text {
                    text: "󰺢"
                    font.family: Theme.fontIcon
                    font.pixelSize: 17
                    color: ShellState.eqEnabled ? Theme.fgPrimaryContainer : Theme.fgSurfaceVariant
                }

                ColumnLayout {
                    Layout.fillWidth: true
                    spacing: 0
                    Text {
                        text: eqRoot.compact ? "Equalizer" : I18n.t("eqTitle")
                        font.family: Theme.fontUi
                        font.pixelSize: eqRoot.compact ? 12 : 13
                        font.weight: Font.DemiBold
                        color: ShellState.eqEnabled ? Theme.fgPrimaryContainer : Theme.fgSurface
                        elide: Text.ElideRight
                        Layout.fillWidth: true
                    }
                    Text {
                        text: ShellState.eqEnabled ? ShellState.eqPreset : "Bypass"
                        font.family: Theme.fontMono
                        font.pixelSize: 10
                        color: ShellState.eqEnabled ? Theme.fgPrimaryContainer : Theme.fgSurfaceVariant
                        opacity: 0.80
                        elide: Text.ElideRight
                        Layout.fillWidth: true
                    }
                }

                // M3 Expressive pill switch
                Rectangle {
                    id: eqTrack
                    implicitWidth: 40
                    implicitHeight: 22
                    radius: 11
                    color: ShellState.eqEnabled ? Theme.primary : Theme.tonalHigh
                    border.width: ShellState.eqEnabled ? 0 : 1
                    border.color: Qt.rgba(Theme.outline.r, Theme.outline.g, Theme.outline.b, 0.55)
                    Behavior on color { ColorAnimation { duration: ShellState.animMs(130) } }

                    Rectangle {
                        readonly property int sz: eqPwrM.pressed ? 18 : (ShellState.eqEnabled ? 16 : 12)
                        width: sz
                        height: sz
                        radius: sz / 2
                        anchors.verticalCenter: parent.verticalCenter
                        x: ShellState.eqEnabled ? (eqTrack.width - width - 3) : Math.max(3, (22 - width) / 2)
                        color: ShellState.eqEnabled ? Theme.fgPrimary : Theme.outline
                        Behavior on x { NumberAnimation { duration: ShellState.animMs(140); easing.type: Easing.OutCubic } }
                        Behavior on width { NumberAnimation { duration: ShellState.animMs(105) } }
                        Behavior on height { NumberAnimation { duration: ShellState.animMs(105) } }
                    }
                }
            }

            MouseArea {
                id: eqPwrM
                anchors.fill: parent
                hoverEnabled: true
                cursorShape: Qt.PointingHandCursor
                onClicked: ShellState.toggleEq()
            }
        }

        Rectangle {
            implicitWidth: flatLbl.implicitWidth + 22
            implicitHeight: eqRoot.compact ? 40 : 44
            radius: Theme.rMd
            scale: flatM.pressed ? 0.96 : 1.0
            Behavior on scale { NumberAnimation { duration: ShellState.animMs(100) } }
            color: flatM.containsMouse ? Theme.tonalHigh : Theme.tonalMid
            Behavior on color { ColorAnimation { duration: ShellState.animMs(115) } }

            Text {
                id: flatLbl
                anchors.centerIn: parent
                text: "󰑐 " + (eqRoot.compact ? "Reset" : I18n.t("eqResetFlat"))
                font.family: Theme.fontUi
                font.pixelSize: 11
                font.weight: Font.Medium
                color: Theme.fgSurface
            }

            MouseArea {
                id: flatM
                anchors.fill: parent
                hoverEnabled: true
                cursorShape: Qt.PointingHandCursor
                onClicked: ShellState.applyEqPreset("Flat", [0, 0, 0, 0, 0, 0, 0, 0, 0, 0])
            }
        }
    }

    // Hardware Device Auto-Profile Bar + JSON Export/Import
    RowLayout {
        Layout.fillWidth: true
        spacing: 6

        Rectangle {
            Layout.fillWidth: true
            implicitHeight: eqRoot.compact ? 32 : 34
            radius: Theme.rSm
            color: ShellState.eqAutoProfile ? Theme.primaryContainer : Theme.tonalMid
            Behavior on color { ColorAnimation { duration: ShellState.animMs(120) } }

            RowLayout {
                anchors.fill: parent
                anchors.leftMargin: 10; anchors.rightMargin: 10
                spacing: 6

                Text { text: AudioService.hardwareSinkIcon; font.family: Theme.fontIcon; font.pixelSize: 13; color: ShellState.eqAutoProfile ? Theme.fgPrimaryContainer : Theme.primary }
                Text {
                    Layout.fillWidth: true
                    text: AudioService.nodeLabel(AudioService.activeHardwareSink, I18n.t("outputFallback"))
                    font.family: Theme.fontUi; font.pixelSize: 11; font.weight: Font.Medium
                    color: ShellState.eqAutoProfile ? Theme.fgPrimaryContainer : Theme.fgSurface
                    elide: Text.ElideRight
                }
                Text {
                    text: I18n.t("eqAutoProfile") + (ShellState.eqAutoProfile ? " · ON" : " · OFF")
                    font.family: Theme.fontMono; font.pixelSize: 9; font.bold: true
                    color: ShellState.eqAutoProfile ? Theme.fgPrimaryContainer : Theme.outline
                }
            }

            MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: ShellState.toggleEqAutoProfile() }
        }

        Rectangle {
            implicitWidth: eqRoot.compact ? 32 : (expLbl.implicitWidth + 18)
            implicitHeight: eqRoot.compact ? 32 : 34
            radius: Theme.rSm
            color: expM.containsMouse ? Theme.tonalHigh : Theme.tonalMid

            Text {
                id: expLbl
                anchors.centerIn: parent
                text: eqRoot.compact ? "󰈇" : ("󰈇 " + I18n.t("eqExportJson"))
                font.family: eqRoot.compact ? Theme.fontIcon : Theme.fontUi
                font.pixelSize: eqRoot.compact ? 14 : 10
                color: Theme.fgSurface
            }
            MouseArea { id: expM; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: ShellState.exportEqJson() }
        }

        Rectangle {
            implicitWidth: eqRoot.compact ? 32 : (impLbl.implicitWidth + 18)
            implicitHeight: eqRoot.compact ? 32 : 34
            radius: Theme.rSm
            color: impM.containsMouse ? Theme.primaryContainer : Theme.tonalMid

            Text {
                id: impLbl
                anchors.centerIn: parent
                text: eqRoot.compact ? "󰋺" : ("󰋺 " + I18n.t("eqImportJson"))
                font.family: eqRoot.compact ? Theme.fontIcon : Theme.fontUi
                font.pixelSize: eqRoot.compact ? 14 : 10
                color: impM.containsMouse ? Theme.fgPrimaryContainer : Theme.primary
            }
            MouseArea { id: impM; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: ShellState.importEqFromClipboard() }
        }
    }

    // Inline feedback toast
    Rectangle {
        visible: ShellState.eqStatusMessage.length > 0
        Layout.fillWidth: true
        implicitHeight: 26
        radius: Theme.rSm
        color: ShellState.eqStatusError
            ? Qt.rgba(Theme.errorColor.r, Theme.errorColor.g, Theme.errorColor.b, 0.22)
            : Theme.primaryContainer

        Text {
            anchors.centerIn: parent
            text: ShellState.eqStatusMessage
            font.family: Theme.fontUi; font.pixelSize: 11; font.weight: Font.Medium
            color: ShellState.eqStatusError ? Theme.errorColor : Theme.fgPrimaryContainer
            elide: Text.ElideRight
        }
    }

    // 10-Band Spline Curve + Crisp M3 Expressive Vertical Faders (ZERO shaders!)
    Rectangle {
        Layout.fillWidth: true
        implicitHeight: eqRoot.compact ? 190 : 216
        radius: Theme.rLg
        color: Theme.tonalMid

        Canvas {
            id: eqCanvas
            anchors.left: parent.left; anchors.right: parent.right
            anchors.top: parent.top; anchors.bottom: parent.bottom
            anchors.leftMargin: eqRoot.compact ? 10 : 30
            anchors.rightMargin: 10
            anchors.topMargin: 26
            anchors.bottomMargin: 26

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

                for (let g = 0; g <= 4; g++) {
                    const gy = padY + (usableH * g) / 4.0;
                    ctx.beginPath();
                    ctx.moveTo(0, gy);
                    ctx.lineTo(width, gy);
                    ctx.lineWidth = (g === 2) ? 1.0 : 0.6;
                    ctx.strokeStyle = (g === 2)
                        ? Qt.rgba(colMuted.r, colMuted.g, colMuted.b, 0.30)
                        : Qt.rgba(colMuted.r, colMuted.g, colMuted.b, 0.11);
                    ctx.stroke();
                }

                const pts = [];
                const colW = width / 10.0;
                for (let i = 0; i < 10; i++) {
                    const db = bands[i] || 0.0;
                    const norm = (12.0 - db) / 24.0;
                    pts.push({ x: colW * (i + 0.5), y: padY + norm * usableH });
                }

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

                const alphaMul = eqOn ? 1.0 : 0.35;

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

                ctx.fillStyle = Qt.rgba(colPrim.r, colPrim.g, colPrim.b, 0.20 * alphaMul);
                ctx.fill();

                ctx.beginPath();
                traceCurve();
                ctx.lineWidth = 2.2;
                ctx.strokeStyle = Qt.rgba(colPrim.r, colPrim.g, colPrim.b, 0.92 * alphaMul);
                ctx.stroke();
            }
        }

        ColumnLayout {
            visible: !eqRoot.compact
            anchors.left: parent.left; anchors.top: parent.top; anchors.bottom: parent.bottom
            anchors.leftMargin: 8; anchors.topMargin: 28; anchors.bottomMargin: 28
            width: 22
            Text { text: "+12"; font.family: Theme.fontMono; font.pixelSize: 8; color: Theme.fgSurfaceVariant; opacity: 0.7 }
            Item { Layout.fillHeight: true }
            Text { text: "  0"; font.family: Theme.fontMono; font.pixelSize: 8; color: Theme.fgSurfaceVariant; opacity: 0.85 }
            Item { Layout.fillHeight: true }
            Text { text: "-12"; font.family: Theme.fontMono; font.pixelSize: 8; color: Theme.fgSurfaceVariant; opacity: 0.7 }
        }

        RowLayout {
            anchors.fill: parent
            anchors.leftMargin: eqRoot.compact ? 10 : 30
            anchors.rightMargin: 10
            anchors.topMargin: 8; anchors.bottomMargin: 8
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

                    Text {
                        Layout.alignment: Qt.AlignHCenter
                        text: (bandCol.dbVal > 0 ? "+" : "") + (Math.abs(bandCol.dbVal % 1) > 0.05 ? bandCol.dbVal.toFixed(1) : Math.round(bandCol.dbVal))
                        font.family: Theme.fontMono; font.pixelSize: 9
                        font.bold: Math.abs(bandCol.dbVal) > 0.05
                        color: Math.abs(bandCol.dbVal) > 0.05 ? Theme.primary : Theme.fgSurfaceVariant
                    }

                    Item {
                        id: trackArea
                        Layout.fillWidth: true
                        Layout.fillHeight: true

                        readonly property real padY: 8
                        readonly property real usableH: Math.max(1, height - padY * 2)
                        readonly property real thumbCenterY: padY + bandCol.normY * usableH

                        Rectangle {
                            anchors.horizontalCenter: parent.horizontalCenter
                            y: trackArea.padY
                            width: 5; height: trackArea.usableH; radius: 3
                            color: Theme.tonalHigh
                        }

                        Rectangle {
                            anchors.horizontalCenter: parent.horizontalCenter
                            y: trackArea.thumbCenterY
                            width: 5
                            height: Math.max(4, (trackArea.padY + trackArea.usableH) - trackArea.thumbCenterY)
                            radius: 3
                            color: Theme.primary
                            opacity: ShellState.eqEnabled ? 0.92 : 0.38
                        }

                        // Crisp M3 Expressive horizontal pill fader knob (ZERO shaders!)
                        Rectangle {
                            anchors.horizontalCenter: parent.horizontalCenter
                            y: trackArea.thumbCenterY - height * 0.5
                            width: bandDrag.pressed ? 18 : (bandDrag.containsMouse ? 16 : 14)
                            height: bandDrag.pressed ? 7 : 5
                            radius: height * 0.5
                            color: ShellState.eqEnabled ? Theme.primary : Theme.outline
                            Behavior on width { NumberAnimation { duration: ShellState.animMs(105); easing.type: Easing.OutCubic } }
                            Behavior on height { NumberAnimation { duration: ShellState.animMs(105); easing.type: Easing.OutCubic } }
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

                    Text {
                        Layout.alignment: Qt.AlignHCenter
                        text: eqRoot.freqLabels[bandCol.index]
                        font.family: Theme.fontMono; font.pixelSize: 9
                        color: Theme.fgSurfaceVariant
                    }
                }
            }
        }
    }

    // 2x4 Preset Grid
    GridLayout {
        Layout.fillWidth: true
        columns: 4
        rowSpacing: 6
        columnSpacing: 6

        Repeater {
            model: eqRoot.presets

            Rectangle {
                id: prBtn
                required property var modelData
                readonly property bool isActive: ShellState.eqPreset === modelData.name

                Layout.fillWidth: true
                implicitHeight: eqRoot.compact ? 30 : 34
                radius: Theme.rSm
                scale: prM.pressed ? 0.96 : 1.0
                Behavior on scale { NumberAnimation { duration: ShellState.animMs(100) } }
                color: isActive
                    ? Theme.primaryContainer
                    : (prM.containsMouse ? Theme.tonalHigh : Theme.tonalMid)
                Behavior on color { ColorAnimation { duration: ShellState.animMs(115) } }

                Text {
                    anchors.centerIn: parent
                    text: prBtn.modelData.name
                    font.family: Theme.fontUi; font.pixelSize: 11
                    font.weight: prBtn.isActive ? Font.DemiBold : Font.Medium
                    color: prBtn.isActive ? Theme.fgPrimaryContainer : Theme.fgSurface
                }

                MouseArea {
                    id: prM
                    anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor
                    onClicked: ShellState.applyEqPreset(prBtn.modelData.name, prBtn.modelData.vals)
                }
            }
        }
    }

    // Custom / Imported JSON Presets
    Flow {
        visible: ShellState.eqCustomPresets.length > 0
        Layout.fillWidth: true
        spacing: 6

        Repeater {
            model: ShellState.eqCustomPresets

            Rectangle {
                id: custPill
                required property var modelData
                readonly property bool isActive: ShellState.eqPreset === modelData.name
                implicitWidth: custRow.implicitWidth + 18
                implicitHeight: 28
                radius: Theme.rSm
                color: isActive ? Theme.primaryContainer : Theme.tonalMid

                RowLayout {
                    id: custRow
                    anchors.centerIn: parent
                    spacing: 6

                    Text {
                        text: "󰎈 " + custPill.modelData.name
                        font.family: Theme.fontUi; font.pixelSize: 10
                        font.weight: custPill.isActive ? Font.DemiBold : Font.Medium
                        color: custPill.isActive ? Theme.fgPrimaryContainer : Theme.fgSurface
                    }

                    Text {
                        text: "×"
                        font.family: Theme.fontUi; font.pixelSize: 12; font.bold: true
                        color: Theme.errorColor; opacity: 0.80
                        MouseArea { anchors.fill: parent; anchors.margins: -4; cursorShape: Qt.PointingHandCursor; onClicked: ShellState.removeCustomEqPreset(custPill.modelData.name) }
                    }
                }

                MouseArea { anchors.fill: parent; z: -1; cursorShape: Qt.PointingHandCursor; onClicked: ShellState.applyEqPreset(custPill.modelData.name, custPill.modelData.vals) }
            }
        }
    }

    Text {
        visible: !eqRoot.compact
        text: I18n.t("eqHint")
        font.family: Theme.fontMono; font.pixelSize: 10
        color: Theme.fgSurfaceVariant; opacity: 0.78
    }
}
