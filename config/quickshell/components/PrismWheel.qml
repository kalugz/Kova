import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Wayland
import Quickshell.Hyprland
import "../services"

PanelWindow {
    id: wheel

    // Kova Radial Wheel — Zero-Shader Material 3 Expressive Segmented Pie Menu (SUPER + X)
    // Pure 2D Canvas over native Hyprland Kawase blur (Frosted) or Solid Matte • 0 MB idle RAM.
    WlrLayershell.namespace: "quickshell-glass-prism-wheel"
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

    readonly property real screenW:  (screen && screen.width > 0) ? screen.width : 1920
    readonly property real screenH:  (screen && screen.height > 0) ? screen.height : 1080

    readonly property real outerR:   172
    readonly property real innerR:   68
    readonly property real hubR:     54
    readonly property real padPx:    16
    readonly property real itemSize: (outerR + padPx) * 2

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

    readonly property real safeMargin: outerR + padPx + 14
    readonly property real rawCx: ShellState.prismWheelHasCursor ? (ShellState.prismWheelX - monX) : (screenW * 0.5)
    readonly property real rawCy: ShellState.prismWheelHasCursor ? (ShellState.prismWheelY - monY) : (screenH * 0.5)
    readonly property real cx: Math.max(safeMargin, Math.min(screenW - safeMargin, rawCx))
    readonly property real cy: Math.max(safeMargin, Math.min(screenH - safeMargin, rawCy))

    property bool entered: false
    property int activeSlice: -1
    property real cursorAngle: 0.0
    property real hoverStrength: activeSlice >= 0 ? 1.0 : 0.0
    Behavior on hoverStrength { NumberAnimation { duration: ShellState.animMs(115); easing.type: Easing.OutCubic } }

    readonly property var actions: [
        { id: "capture",  key: "1", icon: "󰹑", label: I18n.t("capShort"),   sub: "Shot · Rec · HEX", danger: false },
        { id: "cc",       key: "2", icon: "󰘮", label: I18n.t("tabPanel"),   sub: "Control Center",   danger: false },
        { id: "audio",    key: "3", icon: "󰺢", label: "Audio",              sub: ShellState.eqEnabled ? ("ON · " + ShellState.eqPreset) : "10-Band EQ", danger: false },
        { id: "glass",    key: "4", icon: Theme.isSolid ? "󰆢" : "󰂵", label: "Surface", sub: Theme.isSolid ? "Solid Matte" : "Frosted Blur", danger: false },
        { id: "power",    key: "5", icon: "󰐥", label: I18n.t("power"),      sub: "Lock · Sleep · Off", danger: true },
        { id: "notes",    key: "6", icon: "󰠮", label: "Notes",              sub: I18n.t("notesTitle"), danger: false },
        { id: "wall",     key: "7", icon: "󰸉", label: I18n.t("wallpapers"), sub: "3D & Wallhaven",   danger: false },
        { id: "overview", key: "8", icon: "󰖲", label: "Overview",           sub: "Mission Control",  danger: false }
    ]

    function triggerSlice(idx, keepOpenForSurface) {
        if (idx < 0 || idx >= actions.length) return;
        const id = actions[idx].id;
        if (id === "glass") {
            ShellState.toggleSurfaceMode();
            if (!keepOpenForSurface) ShellState.closeAll();
            return;
        }
        ShellState.closeAll();
        switch (id) {
            case "capture":  ShellState.toggleCaptureHub(); break;
            case "cc":       ShellState.toggleControlCenter(); break;
            case "audio":    ShellState.toggleAudioPopup(); break;
            case "power":    ShellState.togglePowerMenu(); break;
            case "notes":    ShellState.toggleNotes(); break;
            case "wall":     ShellState.toggleWallpaperPicker(); break;
            case "overview": ShellState.toggleOverview(); break;
        }
    }

    function stepSlice(delta) {
        const next = activeSlice < 0
            ? (delta > 0 ? 0 : actions.length - 1)
            : (activeSlice + delta + actions.length) % actions.length;
        activeSlice = next;
        const rawAng = next * (2.0 * Math.PI / actions.length);
        cursorAngle = rawAng > Math.PI ? (rawAng - 2.0 * Math.PI) : rawAng;
    }

    Component.onCompleted: Qt.callLater(() => { entered = true; })

    Rectangle {
        anchors.fill: parent
        color: Theme.isDark ? Qt.rgba(0, 0, 0, 0.24) : Qt.rgba(0, 0, 0, 0.14)
        opacity: wheel.entered ? 1.0 : 0.0
        Behavior on opacity { NumberAnimation { duration: ShellState.animMs(125); easing.type: Easing.OutCubic } }
    }

    FocusScope {
        anchors.fill: parent
        focus: true

        Keys.onEscapePressed: ShellState.closeAll()
        Keys.onRightPressed: wheel.stepSlice(1)
        Keys.onDownPressed: wheel.stepSlice(1)
        Keys.onTabPressed: wheel.stepSlice(1)
        Keys.onLeftPressed: wheel.stepSlice(-1)
        Keys.onUpPressed: wheel.stepSlice(-1)
        Keys.onBacktabPressed: wheel.stepSlice(-1)
        Keys.onReturnPressed: { if (wheel.activeSlice >= 0) wheel.triggerSlice(wheel.activeSlice, false); else ShellState.closeAll(); }
        Keys.onEnterPressed:  { if (wheel.activeSlice >= 0) wheel.triggerSlice(wheel.activeSlice, false); else ShellState.closeAll(); }
        Keys.onSpacePressed:  { if (wheel.activeSlice >= 0) wheel.triggerSlice(wheel.activeSlice, false); else ShellState.closeAll(); }
        Keys.onPressed: event => {
            const k = event.text;
            if (k >= "1" && k <= "8") {
                wheel.triggerSlice(Number(k) - 1, false);
                event.accepted = true;
            }
        }

        MouseArea {
            anchors.fill: parent
            hoverEnabled: true
            acceptedButtons: Qt.LeftButton | Qt.RightButton
            cursorShape: wheel.activeSlice >= 0 ? Qt.PointingHandCursor : Qt.ArrowCursor

            function updateFromPointer(mx, my) {
                const dx = mx - wheel.cx;
                const dy = my - wheel.cy;
                const dist = Math.hypot(dx, dy);
                if (dist < wheel.hubR + 4) {
                    wheel.activeSlice = -1;
                    return;
                }
                const ang = Math.atan2(dx, -dy);
                const twoPi = 2.0 * Math.PI;
                const angPos = (ang + twoPi) % twoPi;
                const step = twoPi / wheel.actions.length;
                const idx = Math.floor(((angPos + step * 0.5) % twoPi) / step) % wheel.actions.length;
                wheel.cursorAngle = ang;
                wheel.activeSlice = idx;
            }

            onPositionChanged: mouse => updateFromPointer(mouse.x, mouse.y)
            onClicked: mouse => {
                updateFromPointer(mouse.x, mouse.y);
                const dist = Math.hypot(mouse.x - wheel.cx, mouse.y - wheel.cy);
                if (mouse.button === Qt.RightButton) {
                    if (wheel.activeSlice === 3) wheel.triggerSlice(3, true);
                    else ShellState.closeAll();
                    return;
                }
                if (wheel.activeSlice >= 0 && dist <= wheel.outerR + 180) {
                    wheel.triggerSlice(wheel.activeSlice, false);
                } else {
                    ShellState.closeAll();
                }
            }
        }

        Item {
            id: wheelBox
            x: Math.round(wheel.cx - wheel.itemSize * 0.5)
            y: Math.round(wheel.cy - wheel.itemSize * 0.5)
            width: wheel.itemSize
            height: wheel.itemSize

            opacity: wheel.entered ? 1.0 : 0.0
            scale: wheel.entered ? 1.0 : 0.84
            Behavior on opacity { NumberAnimation { duration: ShellState.animMs(125); easing.type: Easing.OutCubic } }
            Behavior on scale   { NumberAnimation { duration: ShellState.animMs(185); easing.type: Easing.OutExpo } }

            // Pure Zero-Shader 2D Canvas M3 Expressive Segmented Radial Ring
            Canvas {
                id: ringCanvas
                anchors.fill: parent

                property int sel: wheel.activeSlice
                property color cBg: Theme.panelBg
                property color cLow: Theme.tonalLow
                property color cPrim: Theme.primary
                property color cErr: Theme.errorColor
                property color cRim: Theme.hairline

                onSelChanged: requestPaint()
                onCBgChanged: requestPaint()
                onCLowChanged: requestPaint()
                onCPrimChanged: requestPaint()
                Component.onCompleted: requestPaint()

                onPaint: {
                    const ctx = getContext("2d");
                    ctx.clearRect(0, 0, width, height);
                    const cx = width * 0.5;
                    const cy = height * 0.5;
                    const n = wheel.actions.length;
                    const step = (2 * Math.PI) / n;
                    const gapRad = 0.032; // crisp architectural gap between floating tonal wedges

                    for (let i = 0; i < n; i++) {
                        const isSel = (i === sel);
                        const isDanger = wheel.actions[i].danger;
                        const startA = -Math.PI * 0.5 + i * step - step * 0.5 + gapRad;
                        const endA = -Math.PI * 0.5 + (i + 1) * step - step * 0.5 - gapRad;
                        const rOut = isSel ? (wheel.outerR + 6) : wheel.outerR;
                        const rIn = wheel.innerR;

                        ctx.beginPath();
                        ctx.arc(cx, cy, rOut, startA, endA, false);
                        ctx.arc(cx, cy, rIn, endA, startA, true);
                        ctx.closePath();

                        ctx.fillStyle = isSel
                            ? (isDanger ? cErr : cPrim)
                            : cBg;
                        ctx.fill();

                        if (!isSel) {
                            ctx.strokeStyle = cRim;
                            ctx.lineWidth = 1.0;
                            ctx.stroke();
                        }
                    }

                    // Center floating tonal medallion hub
                    ctx.beginPath();
                    ctx.arc(cx, cy, wheel.hubR, 0, 2 * Math.PI);
                    ctx.fillStyle = cBg;
                    ctx.fill();
                    ctx.strokeStyle = sel >= 0 ? (wheel.actions[sel].danger ? cErr : cPrim) : cRim;
                    ctx.lineWidth = sel >= 0 ? 2.0 : 1.0;
                    ctx.stroke();
                }
            }

            // 8 Radial Wedge Icons + Labels + Keycaps
            Repeater {
                model: wheel.actions

                Item {
                    id: sliceNode
                    required property var modelData
                    required property int index

                    readonly property bool isActive: index === wheel.activeSlice
                    readonly property color actInk: Theme.contrastInk(modelData.danger ? Theme.errorColor : Theme.primary)
                    readonly property real theta: index * (2.0 * Math.PI / wheel.actions.length)
                    readonly property real midR: ((isActive ? (wheel.outerR + 6) : wheel.outerR) + wheel.innerR) * 0.5

                    width: 76
                    height: 54
                    x: Math.round(wheel.itemSize * 0.5 + Math.sin(theta) * midR - width * 0.5)
                    y: Math.round(wheel.itemSize * 0.5 - Math.cos(theta) * midR - height * 0.5)

                    scale: isActive ? 1.08 : 1.0
                    Behavior on scale { NumberAnimation { duration: ShellState.animMs(125); easing.type: Easing.OutCubic } }

                    ColumnLayout {
                        anchors.centerIn: parent
                        spacing: 3

                        Text {
                            Layout.alignment: Qt.AlignHCenter
                            text: sliceNode.modelData.icon
                            font.family: Theme.fontIcon
                            font.pixelSize: 21
                            color: sliceNode.isActive
                                ? sliceNode.actInk
                                : (sliceNode.modelData.danger ? Theme.errorColor : Theme.fgSurface)
                            Behavior on color { ColorAnimation { duration: ShellState.animMs(110) } }
                        }

                        Text {
                            Layout.alignment: Qt.AlignHCenter
                            text: sliceNode.modelData.label
                            font.family: Theme.fontUi
                            font.pixelSize: 10
                            font.weight: sliceNode.isActive ? Font.Bold : Font.Medium
                            color: sliceNode.isActive ? sliceNode.actInk : Theme.fgSurfaceVariant
                        }
                    }

                    // Keycap badge
                    Text {
                        readonly property real keyR: wheel.outerR - 16
                        x: Math.round((wheel.itemSize * 0.5 + Math.sin(sliceNode.theta) * keyR) - sliceNode.x - width * 0.5)
                        y: Math.round((wheel.itemSize * 0.5 - Math.cos(sliceNode.theta) * keyR) - sliceNode.y - height * 0.5)
                        text: sliceNode.modelData.key
                        font.family: Theme.fontMono
                        font.pixelSize: 9
                        font.bold: true
                        color: sliceNode.isActive ? sliceNode.actInk : Theme.fgSurfaceVariant
                        opacity: sliceNode.isActive ? 0.85 : 0.55
                    }
                }
            }

            // Orbiting directional cursor dot on hub rim
            Rectangle {
                visible: wheel.activeSlice >= 0
                width: 7; height: 7; radius: 4
                x: Math.round(wheel.itemSize * 0.5 + Math.sin(wheel.cursorAngle) * (wheel.hubR + 6) - width * 0.5)
                y: Math.round(wheel.itemSize * 0.5 - Math.cos(wheel.cursorAngle) * (wheel.hubR + 6) - height * 0.5)
                color: (wheel.activeSlice >= 0 && wheel.actions[wheel.activeSlice].danger) ? Theme.errorColor : Theme.primary
                opacity: wheel.hoverStrength
            }

            // Center Hub Content (KOVA idle emblem / Active slice preview)
            Item {
                anchors.centerIn: parent
                width: wheel.hubR * 2 - 12
                height: wheel.hubR * 2 - 12

                ColumnLayout {
                    anchors.centerIn: parent
                    width: parent.width
                    visible: wheel.activeSlice < 0
                    spacing: 3

                    Text { visible: ShellState.launcherIconStyle !== "kova"; Layout.alignment: Qt.AlignHCenter; text: ShellState.distroIcon; font.family: Theme.fontIcon; font.pixelSize: 22; color: Theme.primary }
                    KovaIcon { visible: ShellState.launcherIconStyle === "kova"; Layout.alignment: Qt.AlignHCenter; size: 24; color: Theme.primary }
                    Text { Layout.alignment: Qt.AlignHCenter; text: "KOVA"; font.family: Theme.fontMono; font.pixelSize: 11; font.bold: true; font.letterSpacing: 2.0; color: Theme.fgSurface }
                    Text { Layout.alignment: Qt.AlignHCenter; text: "1–8 · Esc"; font.family: Theme.fontMono; font.pixelSize: 9; color: Theme.fgSurfaceVariant; opacity: 0.72 }
                }

                ColumnLayout {
                    anchors.centerIn: parent
                    width: parent.width
                    visible: wheel.activeSlice >= 0
                    spacing: 2
                    readonly property var act: wheel.activeSlice >= 0 ? wheel.actions[wheel.activeSlice] : null

                    Text { Layout.alignment: Qt.AlignHCenter; text: parent.act ? parent.act.icon : ""; font.family: Theme.fontIcon; font.pixelSize: 22; color: (parent.act && parent.act.danger) ? Theme.errorColor : Theme.primary }
                    Text { Layout.alignment: Qt.AlignHCenter; Layout.fillWidth: true; horizontalAlignment: Text.AlignHCenter; text: parent.act ? parent.act.label : ""; font.family: Theme.fontUi; font.pixelSize: 11; font.weight: Font.Bold; color: Theme.fgSurface; elide: Text.ElideRight }
                    Text { Layout.alignment: Qt.AlignHCenter; Layout.fillWidth: true; horizontalAlignment: Text.AlignHCenter; text: parent.act ? parent.act.sub : ""; font.family: Theme.fontMono; font.pixelSize: 9; color: (parent.act && parent.act.danger) ? Theme.errorColor : Theme.primary; elide: Text.ElideRight }
                }
            }
        }
    }
}
