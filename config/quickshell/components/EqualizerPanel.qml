import QtQuick
import QtQuick.Layouts
import "../services"

// Vitrum 10-Band PipeWire Equalizer Studio
// Features smooth Catmull-Rom spline curve, vertical capsule faders with lazy GLSL lens droplets,
// per-device auto-profiles, JSON import/export, and 3-mode Liquid Glass / Frosted / Solid framing.
ColumnLayout {
    id: eqRoot

    property bool compact: false
    spacing: compact ? 8 : 10

    readonly property bool isSolid:  ShellState.glassMode === "solid"
    readonly property bool isLiquid: ShellState.glassMode === "prism" || ShellState.glassMode === "optical"
    readonly property color cardBg: isSolid
        ? Qt.rgba(Theme.surfaceContainerHigh.r, Theme.surfaceContainerHigh.g, Theme.surfaceContainerHigh.b, 0.90)
        : (isLiquid
            ? Qt.rgba(Theme.surfaceContainerHigh.r, Theme.surfaceContainerHigh.g, Theme.surfaceContainerHigh.b, Theme.isDark ? 0.11 : 0.18)
            : Qt.rgba(Theme.surfaceContainerHigh.r, Theme.surfaceContainerHigh.g, Theme.surfaceContainerHigh.b, Theme.isDark ? 0.26 : 0.38))
    readonly property color cardBorder: isSolid
        ? Qt.rgba(Theme.glassBorder.r, Theme.glassBorder.g, Theme.glassBorder.b, 0.50)
        : (isLiquid
            ? Qt.rgba(1, 1, 1, Theme.isDark ? 0.20 : 0.58)
            : Qt.rgba(1, 1, 1, Theme.isDark ? 0.12 : 0.42))
    readonly property color subPillBg: isSolid
        ? Qt.rgba(Theme.surfaceContainerLow.r, Theme.surfaceContainerLow.g, Theme.surfaceContainerLow.b, 0.90)
        : (isLiquid
            ? Qt.rgba(Theme.surfaceContainerLow.r, Theme.surfaceContainerLow.g, Theme.surfaceContainerLow.b, Theme.isDark ? 0.15 : 0.24)
            : Qt.rgba(Theme.surfaceContainerLow.r, Theme.surfaceContainerLow.g, Theme.surfaceContainerLow.b, Theme.isDark ? 0.36 : 0.46))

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

    // Header: Tactile Power Toggle + Active Preset Chip + Reset Flat
    RowLayout {
        Layout.fillWidth: true
        spacing: 7

        Rectangle {
            Layout.fillWidth: true
            implicitHeight: eqRoot.compact ? 42 : 46
            radius: 15
            color: ShellState.eqEnabled
                ? Qt.rgba(Theme.primaryContainer.r, Theme.primaryContainer.g, Theme.primaryContainer.b, eqRoot.isSolid ? 0.90 : (eqRoot.isLiquid ? 0.44 : 0.66))
                : (eqPwrM.containsMouse
                    ? Qt.rgba(Theme.surfaceContainerHighest.r, Theme.surfaceContainerHighest.g, Theme.surfaceContainerHighest.b, eqRoot.isLiquid ? 0.24 : 0.50)
                    : eqRoot.cardBg)
            border.width: 1
            border.color: ShellState.eqEnabled
                ? Qt.rgba(Theme.primary.r, Theme.primary.g, Theme.primary.b, 0.62)
                : eqRoot.cardBorder
            Behavior on color { ColorAnimation { duration: ShellState.animMs(160) } }

            RowLayout {
                anchors.fill: parent
                anchors.leftMargin: 10
                anchors.rightMargin: 10
                spacing: 9

                Rectangle {
                    implicitWidth: 28
                    implicitHeight: 28
                    radius: 9
                    color: ShellState.eqEnabled
                        ? Theme.primary
                        : Qt.rgba(Theme.fgSurfaceVariant.r, Theme.fgSurfaceVariant.g, Theme.fgSurfaceVariant.b, 0.16)
                    Text {
                        anchors.centerIn: parent
                        text: "󰺢"
                        font.family: Theme.fontIcon
                        font.pixelSize: 15
                        color: ShellState.eqEnabled ? Theme.fgPrimary : Theme.fgSurfaceVariant
                    }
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

                // Spring pill switch matching VitrumToggle
                Rectangle {
                    id: eqTrack
                    implicitWidth: 40
                    implicitHeight: 22
                    radius: 11
                    color: ShellState.eqEnabled
                        ? Theme.primary
                        : Qt.rgba(Theme.fgSurfaceVariant.r, Theme.fgSurfaceVariant.g, Theme.fgSurfaceVariant.b, 0.30)
                    Behavior on color { ColorAnimation { duration: ShellState.animMs(170) } }

                    Rectangle {
                        width: eqPwrM.pressed ? 20 : 16
                        height: 16
                        radius: 8
                        anchors.verticalCenter: parent.verticalCenter
                        x: ShellState.eqEnabled ? (eqTrack.width - width - 3) : 3
                        color: ShellState.eqEnabled ? Theme.fgPrimary : "#ffffff"
                        Behavior on x { NumberAnimation { duration: ShellState.animMs(180); easing.type: Easing.OutBack; easing.overshoot: 0.6 } }
                        Behavior on width { NumberAnimation { duration: ShellState.animMs(110) } }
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
            implicitHeight: eqRoot.compact ? 42 : 46
            radius: 15
            scale: flatM.pressed ? 0.95 : 1.0
            Behavior on scale { NumberAnimation { duration: 110 } }
            color: flatM.containsMouse
                ? Qt.rgba(Theme.surfaceContainerHighest.r, Theme.surfaceContainerHighest.g, Theme.surfaceContainerHighest.b, eqRoot.isLiquid ? 0.24 : 0.50)
                : eqRoot.cardBg
            border.width: 1
            border.color: eqRoot.cardBorder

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
            radius: 13
            color: ShellState.eqAutoProfile
                ? Qt.rgba(Theme.primaryContainer.r, Theme.primaryContainer.g, Theme.primaryContainer.b, eqRoot.isSolid ? 0.84 : (eqRoot.isLiquid ? 0.36 : 0.54))
                : eqRoot.subPillBg
            border.width: 1
            border.color: ShellState.eqAutoProfile
                ? Qt.rgba(Theme.primary.r, Theme.primary.g, Theme.primary.b, 0.52)
                : eqRoot.cardBorder
            Behavior on color { ColorAnimation { duration: 150 } }

            RowLayout {
                anchors.fill: parent
                anchors.leftMargin: 10
                anchors.rightMargin: 10
                spacing: 6

                Text {
                    text: AudioService.hardwareSinkIcon
                    font.family: Theme.fontIcon
                    font.pixelSize: 13
                    color: ShellState.eqAutoProfile ? Theme.fgPrimaryContainer : Theme.primary
                }
                Text {
                    Layout.fillWidth: true
                    text: AudioService.nodeLabel(AudioService.activeHardwareSink, I18n.t("outputFallback"))
                    font.family: Theme.fontUi
                    font.pixelSize: 11
                    font.weight: Font.Medium
                    color: ShellState.eqAutoProfile ? Theme.fgPrimaryContainer : Theme.fgSurface
                    elide: Text.ElideRight
                }
                Text {
                    text: I18n.t("eqAutoProfile") + (ShellState.eqAutoProfile ? " • ON" : " • OFF")
                    font.family: Theme.fontMono
                    font.pixelSize: 9
                    font.bold: true
                    color: ShellState.eqAutoProfile ? Theme.primary : Theme.outline
                }
            }

            MouseArea {
                anchors.fill: parent
                cursorShape: Qt.PointingHandCursor
                onClicked: ShellState.toggleEqAutoProfile()
            }
        }

        // Export JSON
        Rectangle {
            implicitWidth: eqRoot.compact ? 32 : (expLbl.implicitWidth + 18)
            implicitHeight: eqRoot.compact ? 32 : 34
            radius: 13
            color: expM.containsMouse
                ? Qt.rgba(Theme.surfaceContainerHighest.r, Theme.surfaceContainerHighest.g, Theme.surfaceContainerHighest.b, eqRoot.isLiquid ? 0.26 : 0.52)
                : eqRoot.subPillBg
            border.width: 1
            border.color: eqRoot.cardBorder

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

        // Import JSON
        Rectangle {
            implicitWidth: eqRoot.compact ? 32 : (impLbl.implicitWidth + 18)
            implicitHeight: eqRoot.compact ? 32 : 34
            radius: 13
            color: impM.containsMouse
                ? Qt.rgba(Theme.primaryContainer.r, Theme.primaryContainer.g, Theme.primaryContainer.b, 0.55)
                : eqRoot.subPillBg
            border.width: 1
            border.color: impM.containsMouse ? Qt.rgba(Theme.primary.r, Theme.primary.g, Theme.primary.b, 0.50) : eqRoot.cardBorder

            Text {
                id: impLbl
                anchors.centerIn: parent
                text: eqRoot.compact ? "󰋺" : ("󰋺 " + I18n.t("eqImportJson"))
                font.family: eqRoot.compact ? Theme.fontIcon : Theme.fontUi
                font.pixelSize: eqRoot.compact ? 14 : 10
                color: Theme.primary
            }

            MouseArea { id: impM; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: ShellState.importEqFromClipboard() }
        }
    }

    // Inline feedback toast for JSON Export/Import or Auto-Profile switch
    Rectangle {
        visible: ShellState.eqStatusMessage.length > 0
        Layout.fillWidth: true
        implicitHeight: 26
        radius: 12
        color: ShellState.eqStatusError
            ? Qt.rgba(Theme.errorColor.r, Theme.errorColor.g, Theme.errorColor.b, 0.22)
            : Qt.rgba(Theme.primaryContainer.r, Theme.primaryContainer.g, Theme.primaryContainer.b, 0.45)
        border.width: 1
        border.color: ShellState.eqStatusError ? Theme.errorColor : Theme.primary

        Text {
            anchors.centerIn: parent
            text: ShellState.eqStatusMessage
            font.family: Theme.fontUi
            font.pixelSize: 11
            font.weight: Font.Medium
            color: ShellState.eqStatusError ? Theme.errorColor : Theme.fgPrimaryContainer
            elide: Text.ElideRight
        }
    }

    // 10-Band Spline Curve + Vertical Capsule Faders Bento Card
    Rectangle {
        Layout.fillWidth: true
        implicitHeight: eqRoot.compact ? 194 : 220
        radius: 20
        color: eqRoot.cardBg
        border.width: 1
        border.color: ShellState.eqEnabled
            ? Qt.rgba(Theme.primary.r, Theme.primary.g, Theme.primary.b, 0.52)
            : eqRoot.cardBorder

        Rectangle {
            visible: eqRoot.isLiquid
            anchors.fill: parent
            radius: 20
            gradient: Gradient {
                GradientStop { position: 0.0; color: Qt.rgba(1, 1, 1, Theme.isDark ? 0.07 : 0.24) }
                GradientStop { position: 0.32; color: "transparent" }
            }
        }

        // Smooth spline curve canvas behind sliders
        Canvas {
            id: eqCanvas
            anchors.left: parent.left
            anchors.right: parent.right
            anchors.top: parent.top
            anchors.bottom: parent.bottom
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

                // Subtle horizontal reference grid
                for (let g = 0; g <= 4; g++) {
                    const gy = padY + (usableH * g) / 4.0;
                    ctx.beginPath();
                    ctx.moveTo(0, gy);
                    ctx.lineTo(width, gy);
                    ctx.lineWidth = (g === 2) ? 1.1 : 0.6;
                    ctx.strokeStyle = (g === 2)
                        ? Qt.rgba(colMuted.r, colMuted.g, colMuted.b, 0.34)
                        : Qt.rgba(colMuted.r, colMuted.g, colMuted.b, 0.13);
                    ctx.stroke();
                }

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

                const alphaMul = eqOn ? 1.0 : 0.38;

                // Soft gradient area fill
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
                fillGrad.addColorStop(0.0, Qt.rgba(colPrim.r, colPrim.g, colPrim.b, 0.22 * alphaMul));
                fillGrad.addColorStop(1.0, Qt.rgba(colTert.r, colTert.g, colTert.b, 0.22 * alphaMul));
                ctx.fillStyle = fillGrad;
                ctx.fill();

                // Crisp spline stroke
                ctx.beginPath();
                traceCurve();
                const strokeGrad = ctx.createLinearGradient(0, 0, width, 0);
                strokeGrad.addColorStop(0.0, Qt.rgba(colPrim.r, colPrim.g, colPrim.b, 0.94 * alphaMul));
                strokeGrad.addColorStop(1.0, Qt.rgba(colTert.r, colTert.g, colTert.b, 0.94 * alphaMul));
                ctx.lineWidth = 2.4;
                ctx.strokeStyle = strokeGrad;
                ctx.stroke();
            }
        }

        // Left dB axis labels (shown in full Settings mode)
        ColumnLayout {
            visible: !eqRoot.compact
            anchors.left: parent.left
            anchors.top: parent.top
            anchors.bottom: parent.bottom
            anchors.leftMargin: 8
            anchors.topMargin: 28
            anchors.bottomMargin: 28
            width: 22

            Text { text: "+12"; font.family: Theme.fontMono; font.pixelSize: 8; color: Theme.fgSurfaceVariant; opacity: 0.7 }
            Item { Layout.fillHeight: true }
            Text { text: "  0"; font.family: Theme.fontMono; font.pixelSize: 8; color: Theme.fgSurfaceVariant; opacity: 0.85 }
            Item { Layout.fillHeight: true }
            Text { text: "-12"; font.family: Theme.fontMono; font.pixelSize: 8; color: Theme.fgSurfaceVariant; opacity: 0.7 }
        }

        // 10 Interactive Vertical Capsule Sliders
        RowLayout {
            anchors.fill: parent
            anchors.leftMargin: eqRoot.compact ? 10 : 30
            anchors.rightMargin: 10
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

                    Text {
                        Layout.alignment: Qt.AlignHCenter
                        text: (bandCol.dbVal > 0 ? "+" : "") + (Math.abs(bandCol.dbVal % 1) > 0.05 ? bandCol.dbVal.toFixed(1) : Math.round(bandCol.dbVal))
                        font.family: Theme.fontMono
                        font.pixelSize: 9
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

                        // Capsule groove track
                        Rectangle {
                            anchors.horizontalCenter: parent.horizontalCenter
                            y: trackArea.padY
                            width: 6
                            height: trackArea.usableH
                            radius: 3
                            color: Qt.rgba(Theme.surface.r, Theme.surface.g, Theme.surface.b, Theme.isDark ? 0.50 : 0.30)
                        }

                        // Filled bottom-to-thumb accent capsule
                        Rectangle {
                            anchors.horizontalCenter: parent.horizontalCenter
                            y: trackArea.thumbCenterY
                            width: 6
                            height: Math.max(4, (trackArea.padY + trackArea.usableH) - trackArea.thumbCenterY)
                            radius: 3
                            gradient: Gradient {
                                GradientStop { position: 0.0; color: bandCol.index < 5 ? Theme.primary : Theme.tertiary }
                                GradientStop { position: 1.0; color: Qt.rgba(Theme.primaryContainer.r, Theme.primaryContainer.g, Theme.primaryContainer.b, 0.85) }
                            }
                            opacity: ShellState.eqEnabled ? 0.94 : 0.42
                        }

                        // Precision crystal fader thumb (lazy GLSL droplet only while dragging in Glass modes!)
                        Item {
                            anchors.horizontalCenter: parent.horizontalCenter
                            y: trackArea.thumbCenterY - height / 2
                            width: bandDrag.pressed ? 18 : (bandDrag.containsMouse ? 14 : 12)
                            height: width
                            Behavior on width { NumberAnimation { duration: ShellState.animMs(150); easing.type: Easing.OutBack; easing.overshoot: 0.6 } }

                            Rectangle {
                                anchors.fill: parent
                                radius: width / 2
                                opacity: (!eqRoot.isSolid && bandDrag.pressed) ? 0.0 : 1.0
                                color: ShellState.eqEnabled ? "#ffffff" : Theme.fgSurfaceVariant
                                border.width: 2
                                border.color: bandCol.index < 5 ? Theme.primary : Theme.tertiary
                                Behavior on opacity { NumberAnimation { duration: 110 } }
                            }

                            Loader {
                                anchors.fill: parent
                                active: !eqRoot.isSolid && bandDrag.pressed && width > 2 && height > 2
                                sourceComponent: ShaderEffect {
                                    anchors.fill: parent
                                    property color uFillColor: Qt.rgba(1, 1, 1, Theme.isDark ? 0.16 : 0.30)
                                    property color uAccentColor: Qt.rgba(bandCol.index < 5 ? Theme.primary.r : Theme.tertiary.r, bandCol.index < 5 ? Theme.primary.g : Theme.tertiary.g, bandCol.index < 5 ? Theme.primary.b : Theme.tertiary.b, 0.55)
                                    property color uTertiaryColor: Theme.tertiary
                                    property vector4d uRadii: Qt.vector4d(width / 2, width / 2, width / 2, width / 2)
                                    property vector2d uSize: Qt.vector2d(width, height)
                                    property vector2d uMouse: Qt.vector2d(width * 0.3, height * 0.3)
                                    property vector2d uRipplePos: Qt.vector2d(width * 0.5, height * 0.5)
                                    property real uLiquid: 1.0
                                    property real uRim: 1.45
                                    property real uHover: 0.5
                                    property real uRippleProgress: 0.0
                                    property real uIsDark: Theme.isDark ? 1.0 : 0.0
                                    property real uFlat: 0.0
                                    fragmentShader: Qt.resolvedUrl("../shaders/vitrum_glass.frag.qsb")
                                }
                            }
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
                        font.family: Theme.fontMono
                        font.pixelSize: 9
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
                radius: 13
                scale: prM.pressed ? 0.95 : 1.0
                Behavior on scale { NumberAnimation { duration: 110 } }
                color: isActive
                    ? Qt.rgba(Theme.primaryContainer.r, Theme.primaryContainer.g, Theme.primaryContainer.b, eqRoot.isSolid ? 0.92 : (eqRoot.isLiquid ? 0.52 : 0.76))
                    : (prM.containsMouse
                        ? Qt.rgba(Theme.surfaceContainerHighest.r, Theme.surfaceContainerHighest.g, Theme.surfaceContainerHighest.b, eqRoot.isLiquid ? 0.24 : 0.50)
                        : eqRoot.cardBg)
                border.width: 1
                border.color: isActive
                    ? Qt.rgba(Theme.primary.r, Theme.primary.g, Theme.primary.b, 0.65)
                    : eqRoot.cardBorder
                Behavior on color { ColorAnimation { duration: 140 } }

                Text {
                    anchors.centerIn: parent
                    text: prBtn.modelData.name
                    font.family: Theme.fontUi
                    font.pixelSize: 11
                    font.weight: prBtn.isActive ? Font.DemiBold : Font.Medium
                    color: prBtn.isActive ? Theme.fgPrimaryContainer : Theme.fgSurface
                }

                MouseArea {
                    id: prM
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: ShellState.applyEqPreset(prBtn.modelData.name, prBtn.modelData.vals)
                }
            }
        }
    }

    // Custom / Imported JSON Presets row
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
                radius: 13
                color: isActive
                    ? Qt.rgba(Theme.primaryContainer.r, Theme.primaryContainer.g, Theme.primaryContainer.b, eqRoot.isLiquid ? 0.52 : 0.76)
                    : eqRoot.cardBg
                border.width: 1
                border.color: isActive ? Qt.rgba(Theme.primary.r, Theme.primary.g, Theme.primary.b, 0.65) : eqRoot.cardBorder

                RowLayout {
                    id: custRow
                    anchors.centerIn: parent
                    spacing: 6

                    Text {
                        text: "󰎈 " + custPill.modelData.name
                        font.family: Theme.fontUi
                        font.pixelSize: 10
                        font.weight: custPill.isActive ? Font.DemiBold : Font.Medium
                        color: custPill.isActive ? Theme.fgPrimaryContainer : Theme.fgSurface
                    }

                    Text {
                        text: "×"
                        font.family: Theme.fontUi
                        font.pixelSize: 12
                        font.bold: true
                        color: Theme.errorColor
                        opacity: 0.78

                        MouseArea {
                            anchors.fill: parent
                            anchors.margins: -4
                            cursorShape: Qt.PointingHandCursor
                            onClicked: ShellState.removeCustomEqPreset(custPill.modelData.name)
                        }
                    }
                }

                MouseArea {
                    anchors.fill: parent
                    z: -1
                    cursorShape: Qt.PointingHandCursor
                    onClicked: ShellState.applyEqPreset(custPill.modelData.name, custPill.modelData.vals)
                }
            }
        }
    }

    Text {
        visible: !eqRoot.compact
        text: I18n.t("eqHint")
        font.family: Theme.fontMono
        font.pixelSize: 10
        color: Theme.fgSurfaceVariant
        opacity: 0.80
    }
}
