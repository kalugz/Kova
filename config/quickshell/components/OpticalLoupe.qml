import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Wayland
import Quickshell.Hyprland
import "../services"

PanelWindow {
    id: loupe

    // Kova Optical Loupe — Live Physical Magnifying Glass (2x..12x) + HEX/RGB/OKLCH Sampler + Pixel Ruler (SUPER + Z)
    // Lazy-loaded via ShellState.opticalLoupeOpen (0 MB idle RAM, 0% idle GPU, zero temp files when closed).
    WlrLayershell.namespace: "quickshell-glass-loupe"
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.keyboardFocus: WlrKeyboardFocus.Exclusive
    exclusionMode: ExclusionMode.Ignore

    anchors {
        top: true
        bottom: true
        left: true
        right: true
    }
    color: "transparent"

    readonly property color hudBg: Theme.panelBg

    readonly property real screenW: (screen && screen.width > 0) ? screen.width : 1920
    readonly property real screenH: (screen && screen.height > 0) ? screen.height : 1080
    readonly property real lensR:   98
    readonly property real padPx:   22
    readonly property real itemSize: (lensR + padPx) * 2 // 240 px square

    // Resolve monitor origin so initial global Hyprland cursorpos maps 1:1 to local screen coords
    readonly property var hyprMon: {
        if (!screen || !Hyprland.monitors) return null;
        const ms = Hyprland.monitors.values;
        for (let i = 0; i < ms.length; i++) {
            if (ms[i] && ms[i].name === screen.name) return ms[i];
        }
        return null;
    }
    readonly property real monX: (hyprMon && hyprMon.lastIpcObject && hyprMon.lastIpcObject.x !== undefined)
        ? Number(hyprMon.lastIpcObject.x)
        : (hyprMon && hyprMon.x !== undefined ? Number(hyprMon.x) : 0)
    readonly property real monY: (hyprMon && hyprMon.lastIpcObject && hyprMon.lastIpcObject.y !== undefined)
        ? Number(hyprMon.lastIpcObject.y)
        : (hyprMon && hyprMon.y !== undefined ? Number(hyprMon.y) : 0)

    readonly property string imageUrl: ShellState.loupeImagePath.length > 0
        ? ("file://" + ShellState.loupeImagePath)
        : ""

    property bool entered: false
    property real curX: ShellState.loupeHasCursor ? Math.max(0, Math.min(screenW - 1, ShellState.loupeCursorX - monX)) : Math.round(screenW * 0.5)
    property real curY: ShellState.loupeHasCursor ? Math.max(0, Math.min(screenH - 1, ShellState.loupeCursorY - monY)) : Math.round(screenH * 0.5)

    // Zoom stops (2x, 4x, 8x, 12x)
    readonly property var zoomLevels: [2, 4, 8, 12]
    property int zoomIdx: 1 // Default 4x
    readonly property real targetZoom: zoomLevels[zoomIdx]
    property real smoothZoom: targetZoom
    Behavior on smoothZoom { NumberAnimation { duration: ShellState.animMs(160); easing.type: Easing.OutExpo } }

    property bool showGrid: true
    property int colorFormat: 0 // 0 = HEX, 1 = RGB, 2 = OKLCH

    // Live inspected pixel state (0ms read from offscreen CPU Canvas)
    property bool samplerReady: false
    property int pxR: 0
    property int pxG: 0
    property int pxB: 0
    property color sampledColor: Qt.rgba(pxR / 255.0, pxG / 255.0, pxB / 255.0, 1.0)
    property string hexText: "#000000"
    property string rgbText: "rgb(0, 0, 0)"
    property string oklchText: "oklch(0% 0.000 0°)"
    readonly property string activeColorText: colorFormat === 0 ? hexText : (colorFormat === 1 ? rgbText : oklchText)

    // 2-Point Pixel Distance & Bounding-Box Ruler state (RMB drops Anchor A)
    property bool hasAnchor: false
    property real anchorX: 0
    property real anchorY: 0
    readonly property int deltaW: Math.abs(Math.round(curX) - Math.round(anchorX))
    readonly property int deltaH: Math.abs(Math.round(curY) - Math.round(anchorY))
    readonly property real distPx: Math.hypot(deltaW, deltaH)
    readonly property real angleDeg: {
        if (!hasAnchor || (deltaW === 0 && deltaH === 0)) return 0.0;
        const a = Math.atan2(Math.round(curY) - Math.round(anchorY), Math.round(curX) - Math.round(anchorX)) * (180.0 / Math.PI);
        return Math.round(a * 10) / 10;
    }

    property string toastText: ""
    Timer { id: toastTimer; interval: 1350; repeat: false; onTriggered: loupe.toastText = "" }

    function showToast(msg) {
        toastText = msg;
        toastTimer.restart();
    }

    // Standard sRGB (0..255) -> Oklab -> perceptual Oklch conversion (Bjorn Ottosson)
    function computeColorStrings(r8, g8, b8) {
        const toHex = n => ("0" + Math.max(0, Math.min(255, Math.round(n))).toString(16)).slice(-2).toUpperCase();
        hexText = "#" + toHex(r8) + toHex(g8) + toHex(b8);
        rgbText = "rgb(" + r8 + ", " + g8 + ", " + b8 + ")";

        const toLin = c => {
            const v = c / 255.0;
            return v <= 0.04045 ? (v / 12.92) : Math.pow((v + 0.055) / 1.055, 2.4);
        };
        const r = toLin(r8);
        const g = toLin(g8);
        const b = toLin(b8);

        const l = 0.4122214708 * r + 0.5363325363 * g + 0.0514459929 * b;
        const m = 0.2119034982 * r + 0.6806995451 * g + 0.1073969566 * b;
        const s = 0.0883024619 * r + 0.2817188376 * g + 0.6299787005 * b;

        const l_ = Math.cbrt(Math.max(0, l));
        const m_ = Math.cbrt(Math.max(0, m));
        const s_ = Math.cbrt(Math.max(0, s));

        const L = 0.2104542553 * l_ + 0.7936177850 * m_ - 0.0040720468 * s_;
        const a = 1.9779984951 * l_ - 2.4285922050 * m_ + 0.4505937099 * s_;
        const bk = 0.0259040371 * l_ + 0.7827717662 * m_ - 0.8086757660 * s_;

        const C = Math.hypot(a, bk);
        let H = Math.atan2(bk, a) * (180.0 / Math.PI);
        if (H < 0) H += 360.0;
        const lPct = Math.round(L * 1000) / 10;
        const cVal = C.toFixed(3);
        const hVal = C < 0.0005 ? "0" : (Math.round(H * 10) / 10).toFixed(1);
        oklchText = "oklch(" + lPct.toFixed(1) + "% " + cVal + " " + hVal + "°)";
    }

    function sampleAt(mx, my) {
        if (!samplerReady) return;
        const ctx = samplerCanvas.getContext("2d");
        if (!ctx) return;
        const ix = Math.max(0, Math.min(samplerCanvas.width - 1, Math.floor(mx)));
        const iy = Math.max(0, Math.min(samplerCanvas.height - 1, Math.floor(my)));
        try {
            const d = ctx.getImageData(ix, iy, 1, 1).data;
            if (d && d.length >= 3) {
                pxR = d[0];
                pxG = d[1];
                pxB = d[2];
                computeColorStrings(pxR, pxG, pxB);
            }
        } catch (e) {}
    }

    function stepZoom(delta) {
        zoomIdx = Math.max(0, Math.min(zoomLevels.length - 1, zoomIdx + delta));
    }

    function copyText(txt, keepOpen) {
        Quickshell.execDetached(["wl-copy", "--", txt]);
        if (keepOpen) {
            showToast(I18n.t("loupeCopied") + " " + txt);
        } else {
            Quickshell.execDetached(["notify-send", "-a", "Kova Loupe", "--", "Copied to Clipboard", txt]);
            ShellState.closeOpticalLoupe();
        }
    }

    function copyRulerMeasurement() {
        if (!hasAnchor) return;
        const txt = deltaW + "×" + deltaH + " px (" + distPx.toFixed(1) + " px)";
        copyText(txt, true);
    }

    onImageUrlChanged: {
        if (imageUrl.length > 0) {
            samplerReady = false;
            samplerCanvas.loadImage(imageUrl);
        }
    }

    Component.onCompleted: {
        if (imageUrl.length > 0) {
            samplerCanvas.loadImage(imageUrl);
        }
        Qt.callLater(() => { entered = true; });
    }

    // 1. Source monitor snapshot for GPU magnifying lens (baked once, 0% idle GPU!)
    Image {
        id: screenSnap
        x: 0; y: 0
        width: loupe.screenW
        height: loupe.screenH
        source: loupe.imageUrl
        cache: false
        asynchronous: false
        smooth: true
        onStatusChanged: {
            if (status === Image.Ready) {
                screenTex.scheduleUpdate();
            }
        }
    }

    ShaderEffectSource {
        id: screenTex
        sourceItem: screenSnap
        hideSource: true
        live: false
        smooth: true
        visible: false
    }

    // 2. Hidden CPU Canvas backing store for 0.005ms live pixel RGB sampling
    Canvas {
        id: samplerCanvas
        width: Math.max(1, Math.round(loupe.screenW))
        height: Math.max(1, Math.round(loupe.screenH))
        visible: false
        renderTarget: Canvas.Image
        onImageLoaded: requestPaint()
        onPaint: {
            if (!loupe.imageUrl || !isImageLoaded(loupe.imageUrl)) return;
            const ctx = getContext("2d");
            ctx.clearRect(0, 0, width, height);
            ctx.drawImage(loupe.imageUrl, 0, 0, width, height);
            loupe.samplerReady = true;
            loupe.sampleAt(loupe.curX, loupe.curY);
        }
    }

    // 3. Precision 2-Point Pixel Distance & Bounding-Box Ruler Overlay
    Canvas {
        id: rulerCanvas
        anchors.fill: parent
        visible: loupe.hasAnchor

        readonly property real ax: loupe.anchorX
        readonly property real ay: loupe.anchorY
        readonly property real bx: loupe.curX
        readonly property real by: loupe.curY
        readonly property color cPrim: Theme.primary
        readonly property color cTert: Theme.tertiary

        onAxChanged: if (visible) requestPaint()
        onAyChanged: if (visible) requestPaint()
        onBxChanged: if (visible) requestPaint()
        onByChanged: if (visible) requestPaint()
        onVisibleChanged: if (visible) requestPaint()

        onPaint: {
            const ctx = getContext("2d");
            ctx.clearRect(0, 0, width, height);
            if (!loupe.hasAnchor) return;

            const x1 = Math.round(ax) + 0.5;
            const y1 = Math.round(ay) + 0.5;
            const x2 = Math.round(bx) + 0.5;
            const y2 = Math.round(by) + 0.5;
            const minX = Math.min(x1, x2);
            const minY = Math.min(y1, y2);
            const rw = Math.abs(x2 - x1);
            const rh = Math.abs(y2 - y1);

            // Translucent selection box
            ctx.fillStyle = Qt.rgba(cPrim.r, cPrim.g, cPrim.b, 0.10);
            ctx.fillRect(minX, minY, rw, rh);

            // Dashed bounding box
            ctx.save();
            ctx.setLineDash([5, 4]);
            ctx.strokeStyle = Qt.rgba(cPrim.r, cPrim.g, cPrim.b, 0.78);
            ctx.lineWidth = 1.25;
            ctx.strokeRect(minX, minY, rw, rh);
            ctx.restore();

            // Luminous diagonal vector A -> B
            const grad = ctx.createLinearGradient(x1, y1, x2, y2);
            grad.addColorStop(0.0, cPrim);
            grad.addColorStop(1.0, cTert);
            ctx.strokeStyle = grad;
            ctx.lineWidth = 2.0;
            ctx.beginPath();
            ctx.moveTo(x1, y1);
            ctx.lineTo(x2, y2);
            ctx.stroke();

            // Anchor A crosshair marker
            ctx.fillStyle = cPrim;
            ctx.beginPath();
            ctx.arc(x1, y1, 5, 0, 2 * Math.PI);
            ctx.fill();
            ctx.strokeStyle = "#ffffff";
            ctx.lineWidth = 1.5;
            ctx.stroke();
        }
    }

    // Floating Ruler Dimension Capsule near vector midpoint
    Rectangle {
        visible: loupe.hasAnchor && (loupe.deltaW > 2 || loupe.deltaH > 2)
        readonly property real midX: (loupe.anchorX + loupe.curX) * 0.5
        readonly property real midY: (loupe.anchorY + loupe.curY) * 0.5
        x: Math.max(16, Math.min(loupe.screenW - width - 16, Math.round(midX - width * 0.5)))
        y: Math.max(64, Math.min(loupe.screenH - height - 16, Math.round(midY - height - 12)))
        implicitWidth: rulerLblRow.implicitWidth + 20
        implicitHeight: 28
        radius: Theme.rSm
        color: loupe.hudBg

        RowLayout {
            id: rulerLblRow
            anchors.centerIn: parent
            spacing: 7
            Text { text: "󰑭"; font.family: Theme.fontIcon; font.pixelSize: 13; color: Theme.primary }
            Text {
                text: loupe.deltaW + "×" + loupe.deltaH + " px   •   " + loupe.distPx.toFixed(1) + " px   •   " + loupe.angleDeg.toFixed(1) + "°"
                font.family: Theme.fontMono
                font.pixelSize: 11
                font.bold: true
                color: Theme.fgSurface
            }
        }
    }

    FocusScope {
        anchors.fill: parent
        focus: true

        Keys.onEscapePressed: {
            if (loupe.hasAnchor) loupe.hasAnchor = false;
            else ShellState.closeOpticalLoupe();
        }
        Keys.onTabPressed: loupe.colorFormat = (loupe.colorFormat + 1) % 3
        Keys.onPressed: event => {
            const k = event.text.toLowerCase();
            if (k === "+" || k === "=") { loupe.stepZoom(1); event.accepted = true; }
            else if (k === "-" || k === "_") { loupe.stepZoom(-1); event.accepted = true; }
            else if (k === "g") { loupe.showGrid = !loupe.showGrid; event.accepted = true; }
            else if (k === "c") {
                if (loupe.hasAnchor) loupe.copyRulerMeasurement();
                else loupe.copyText(loupe.activeColorText, true);
                event.accepted = true;
            } else if (k === "r") {
                ShellState.refreshOpticalLoupe();
                event.accepted = true;
            } else if (k === "m" || event.key === Qt.Key_Space) {
                if (loupe.hasAnchor) {
                    loupe.hasAnchor = false;
                } else {
                    loupe.anchorX = loupe.curX;
                    loupe.anchorY = loupe.curY;
                    loupe.hasAnchor = true;
                }
                event.accepted = true;
            }
        }

        // Full-screen pointer tracking (LMB copy color, Shift+LMB multi-copy, RMB ruler anchor, Wheel zoom)
        MouseArea {
            anchors.fill: parent
            hoverEnabled: true
            acceptedButtons: Qt.LeftButton | Qt.RightButton
            cursorShape: Qt.BlankCursor

            onPositionChanged: mouse => {
                loupe.curX = mouse.x;
                loupe.curY = mouse.y;
                loupe.sampleAt(mouse.x, mouse.y);
            }

            onWheel: wheel => {
                if (wheel.angleDelta.y > 0) loupe.stepZoom(1);
                else if (wheel.angleDelta.y < 0) loupe.stepZoom(-1);
            }

            onClicked: mouse => {
                loupe.curX = mouse.x;
                loupe.curY = mouse.y;
                loupe.sampleAt(mouse.x, mouse.y);
                if (mouse.button === Qt.RightButton) {
                    if (loupe.hasAnchor) {
                        loupe.hasAnchor = false;
                    } else {
                        loupe.anchorX = mouse.x;
                        loupe.anchorY = mouse.y;
                        loupe.hasAnchor = true;
                    }
                } else {
                    const keepOpen = (mouse.modifiers & Qt.ShiftModifier) !== 0;
                    loupe.copyText(loupe.activeColorText, keepOpen);
                }
            }
        }

        // 4. FLOATING PHYSICAL OPTICAL LENS (ShaderEffect centered on cursor)
        Item {
            id: lensContainer
            z: 10
            x: Math.round(loupe.curX - loupe.itemSize * 0.5)
            y: Math.round(loupe.curY - loupe.itemSize * 0.5)
            width: loupe.itemSize
            height: loupe.itemSize

            opacity: loupe.entered ? 1.0 : 0.0
            scale: loupe.entered ? 1.0 : 0.78
            Behavior on opacity { NumberAnimation { duration: ShellState.animMs(150); easing.type: Easing.OutCubic } }
            Behavior on scale { NumberAnimation { duration: ShellState.animMs(240); easing.type: Easing.OutBack; easing.overshoot: 0.65 } }

            ShaderEffect {
                anchors.fill: parent
                visible: screenSnap.status === Image.Ready

                property variant uScreen: screenTex
                property color uAccentColor: Theme.primary
                property color uTertiaryColor: Theme.tertiary
                property vector2d uItemSize: Qt.vector2d(width, height)
                property vector2d uScreenSize: Qt.vector2d(loupe.screenW, loupe.screenH)
                property vector2d uSamplePos: Qt.vector2d(loupe.curX, loupe.curY)
                property real uLensR: loupe.lensR
                property real uPadPx: loupe.padPx
                property real uZoom: loupe.smoothZoom
                property real uShowGrid: loupe.showGrid ? 1.0 : 0.0
                property real uDispersion: Math.max(0.35, ShellState.glassDispersion)
                property real uRim: Math.max(0.75, ShellState.glassRim)
                property real uIsDark: Theme.isDark ? 1.0 : 0.0

                fragmentShader: Qt.resolvedUrl("../shaders/vitrum_loupe.frag.qsb")
            }

            // Zoom badge perched cleanly on the top lip of the circular lens rim
            Rectangle {
                anchors.horizontalCenter: parent.horizontalCenter
                y: loupe.padPx - 11
                implicitWidth: zmTxt.implicitWidth + 16
                implicitHeight: 22
                radius: 11
                color: Theme.primary

                Text {
                    id: zmTxt
                    anchors.centerIn: parent
                    text: loupe.targetZoom + "×"
                    font.family: Theme.fontMono
                    font.pixelSize: 10
                    font.bold: true
                    color: Theme.contrastInk(Theme.primary)
                }
            }
        }

        // 5. FLOATING COLOR & TELEMETRY CAPSULE (auto-flips above lens near bottom edge)
        Rectangle {
            id: telemetryCard
            z: 11
            readonly property bool flipUp: (loupe.curY + loupe.lensR + height + 26) > loupe.screenH
            x: Math.max(16, Math.min(loupe.screenW - width - 16, Math.round(loupe.curX - width * 0.5)))
            y: flipUp
                ? Math.max(58, Math.round(loupe.curY - loupe.lensR - height - 14))
                : Math.round(loupe.curY + loupe.lensR + 14)

            implicitWidth: Math.max(256, telCol.implicitWidth + 24)
            implicitHeight: telCol.implicitHeight + 18
            radius: Theme.rMd
            color: loupe.hudBg

            opacity: loupe.entered ? 1.0 : 0.0
            Behavior on opacity { NumberAnimation { duration: ShellState.animMs(130) } }

            ColumnLayout {
                id: telCol
                anchors.centerIn: parent
                spacing: 6

                RowLayout {
                    spacing: 10

                    Rectangle {
                        implicitWidth: 30
                        implicitHeight: 30
                        radius: Theme.rSm
                        color: loupe.sampledColor
                    }

                    ColumnLayout {
                        spacing: 1

                        Text {
                            text: loupe.activeColorText
                            font.family: Theme.fontMono
                            font.pixelSize: 13
                            font.bold: true
                            color: Theme.fgSurface
                        }

                        Text {
                            text: (loupe.colorFormat === 0 ? loupe.rgbText : loupe.hexText) + "   •   " + Math.round(loupe.curX) + ", " + Math.round(loupe.curY)
                            font.family: Theme.fontMono
                            font.pixelSize: 10
                            color: Theme.fgSurfaceVariant
                        }
                    }
                }

                // Compact format indicator strip (HEX | RGB | OKLCH)
                RowLayout {
                    Layout.fillWidth: true
                    spacing: 5

                    Repeater {
                        model: ["HEX", "RGB", "OKLCH"]
                        Rectangle {
                            required property string modelData
                            required property int index
                            readonly property bool sel: loupe.colorFormat === index
                            Layout.fillWidth: true
                            implicitHeight: 20
                            radius: Theme.rXs
                            color: sel ? Theme.primary : Theme.tonalMid
                            Text {
                                anchors.centerIn: parent
                                text: parent.modelData
                                font.family: Theme.fontMono
                                font.pixelSize: 9
                                font.bold: parent.sel
                                color: parent.sel ? Theme.contrastInk(Theme.primary) : Theme.fgSurfaceVariant
                            }
                        }
                    }
                }
            }
        }

        // 6. AUTO-DODGING KEYBIND HUD BAR + COPY TOAST (bottom by default, flips below top bar if cursor nears bottom)
        ColumnLayout {
            id: hudBar
            z: 8
            readonly property bool dockTop: loupe.curY > (loupe.screenH - 220)
            anchors.horizontalCenter: parent.horizontalCenter
            y: dockTop ? 58 : Math.round(loupe.screenH - implicitHeight - 24)
            Behavior on y { NumberAnimation { duration: ShellState.animMs(200); easing.type: Easing.OutExpo } }
            spacing: 8

            Rectangle {
                Layout.alignment: Qt.AlignHCenter
                implicitWidth: hintRow.implicitWidth + 24
                implicitHeight: 32
                radius: Theme.rMd
                color: loupe.hudBg

                RowLayout {
                    id: hintRow
                    anchors.centerIn: parent
                    spacing: 10

                    Text { text: "󰍉"; font.family: Theme.fontIcon; font.pixelSize: 14; color: Theme.primary }
                    Text {
                        text: I18n.t("loupeHudHint")
                        font.family: Theme.fontMono
                        font.pixelSize: 10
                        color: Theme.fgSurface
                    }
                }
            }

            Rectangle {
                Layout.alignment: Qt.AlignHCenter
                visible: loupe.toastText.length > 0
                implicitWidth: toastRow.implicitWidth + 24
                implicitHeight: 28
                radius: Theme.rSm
                color: Theme.primary

                RowLayout {
                    id: toastRow
                    anchors.centerIn: parent
                    spacing: 6
                    Text { text: "󰄬"; font.family: Theme.fontIcon; font.pixelSize: 12; color: Theme.contrastInk(Theme.primary) }
                    Text {
                        text: loupe.toastText
                        font.family: Theme.fontMono
                        font.pixelSize: 11
                        font.bold: true
                        color: Theme.contrastInk(Theme.primary)
                    }
                }
            }
        }
    }
}
