import QtQuick
import QtQuick.Layouts
import "../services"

// Kova iOS 26-Inspired Visual Clock Font & Tapered Weight Picker (Zero-Bloat, 0% idle GPU)
// Shows 6 live visual "12" style cards (Modern / Rounded / Stencil / Serif / Slab / Outline)
// + the iconic tapered thin-to-thick weight slider + optional custom system font input.
ColumnLayout {
    id: picker

    property bool compact: false
    property bool recordUndo: false

    spacing: compact ? 8 : 10

    readonly property string curFont: String(ShellState.lockClockFont || "").trim()
    readonly property bool isCustomFont: curFont.length > 0 && !curFont.startsWith("preset:")
    readonly property real curWeight: Math.max(0.0, Math.min(1.0, ShellState.lockClockWeight !== undefined ? ShellState.lockClockWeight : 0.45))

    readonly property var styleCards: [
        { id: "preset:modern",  vec: "modern",  label: "Modern"  },
        { id: "preset:rounded", vec: "rounded", label: "Rounded" },
        { id: "preset:stencil", vec: "stencil", label: "Stencil" },
        { id: "preset:serif",   vec: "",        label: "Serif"   },
        { id: "preset:slab",    vec: "slab",    label: "Slab"    },
        { id: "preset:outline", vec: "outline", label: "Outline" }
    ]

    function selectFont(val) {
        if (recordUndo) ShellState.setStudioSetting("lockClockFont", val, true);
        else ShellState.setSetting("lockClockFont", val);
    }

    function setWeight(val, pushUndo) {
        const clamped = Math.round(Math.max(0.0, Math.min(1.0, val)) * 20) / 20;
        if (recordUndo) ShellState.setStudioSetting("lockClockWeight", clamped, !!pushUndo);
        else ShellState.setSetting("lockClockWeight", clamped);
    }

    // Header row
    RowLayout {
        Layout.fillWidth: true
        Text {
            text: I18n.t("lockClockFontLbl")
            font.family: Theme.fontUi
            font.pixelSize: picker.compact ? 10 : 11
            font.weight: Font.Medium
            color: Theme.fgSurfaceVariant
            Layout.fillWidth: true
        }
        Text {
            text: I18n.t("lockClockWeightLbl") + " · " + Math.round(picker.curWeight * 100) + "%"
            font.family: Theme.fontMono
            font.pixelSize: picker.compact ? 9 : 10
            color: Theme.primary
        }
    }

    // 6 Visual "12" Style Cards (3x2 in sidebar, 6x1 in wide Settings)
    GridLayout {
        Layout.fillWidth: true
        columns: picker.compact ? 3 : 6
        rowSpacing: picker.compact ? 6 : 8
        columnSpacing: picker.compact ? 6 : 8

        Repeater {
            model: picker.styleCards

            Rectangle {
                id: fCard
                required property var modelData
                readonly property bool isSel: (modelData.id === "preset:modern" && (picker.curFont === "" || picker.curFont === "preset:modern"))
                    || (picker.curFont === modelData.id)
                readonly property color inkCol: isSel ? Theme.primary : Theme.fgSurface

                Layout.fillWidth: true
                implicitHeight: picker.compact ? 58 : 66
                radius: 15
                color: isSel
                    ? Qt.rgba(Theme.primary.r, Theme.primary.g, Theme.primary.b, 0.14)
                    : (fcMouse.containsMouse ? Theme.tonalHigh : Theme.tonalMid)
                border.width: isSel ? 2.2 : 1
                border.color: isSel
                    ? Theme.primary
                    : Qt.rgba(Theme.outlineVariant.r, Theme.outlineVariant.g, Theme.outlineVariant.b, 0.35)

                Behavior on color { ColorAnimation { duration: ShellState.animMs(130) } }
                Behavior on border.color { ColorAnimation { duration: ShellState.animMs(130) } }

                ColumnLayout {
                    anchors.centerIn: parent
                    spacing: 2

                    Item {
                        Layout.alignment: Qt.AlignHCenter
                        implicitWidth: picker.compact ? 46 : 52
                        implicitHeight: picker.compact ? 32 : 36

                        Loader {
                            anchors.centerIn: parent
                            active: fCard.modelData.vec.length > 0
                            sourceComponent: StretchClockCanvas {
                                timeText: "12"
                                baseSize: picker.compact ? 25 : 29
                                stretch: 1.04
                                fontPreset: fCard.modelData.vec
                                weight: picker.curWeight
                                hourColor: fCard.inkCol
                                minColor: fCard.inkCol
                                colonColor: fCard.inkCol
                                shadowColor: "transparent"
                            }
                        }

                        Text {
                            anchors.centerIn: parent
                            visible: fCard.modelData.vec.length === 0
                            text: "12"
                            font.family: ShellState.resolvedSerifFont
                            font.pixelSize: picker.compact ? 27 : 31
                            font.weight: ShellState.clockQtWeight(picker.curWeight)
                            color: fCard.inkCol
                        }
                    }

                    Text {
                        Layout.alignment: Qt.AlignHCenter
                        text: fCard.modelData.label
                        font.family: Theme.fontUi
                        font.pixelSize: 9
                        font.weight: fCard.isSel ? Font.Bold : Font.Medium
                        color: fCard.isSel ? Theme.primary : Theme.fgSurfaceVariant
                    }
                }

                MouseArea {
                    id: fcMouse
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: picker.selectFont(fCard.modelData.id)
                }
            }
        }
    }

    // Iconic iOS 26 Tapered Weight Slider (thin needle on left -> chunky bold wedge on right!)
    Item {
        id: weightSlider
        Layout.fillWidth: true
        implicitHeight: 28

        readonly property real padX: 10
        readonly property real trackW: Math.max(20, width - padX * 2)
        readonly property real thumbX: padX + trackW * picker.curWeight

        Canvas {
            id: wedgeCanvas
            anchors.fill: parent
            antialiasing: true

            readonly property real prog: picker.curWeight
            readonly property color activeCol: Theme.primary
            readonly property color trackCol: Qt.rgba(Theme.fgSurfaceVariant.r, Theme.fgSurfaceVariant.g, Theme.fgSurfaceVariant.b, 0.28)

            onProgChanged: requestPaint()
            onActiveColChanged: requestPaint()
            onTrackColChanged: requestPaint()
            onWidthChanged: requestPaint()
            onHeightChanged: requestPaint()
            Component.onCompleted: requestPaint()

            onPaint: {
                const ctx = getContext("2d");
                ctx.reset();
                const x0 = weightSlider.padX;
                const x1 = width - weightSlider.padX;
                const cy = height * 0.5;
                if (x1 <= x0 + 8) return;

                const rL = 1.6;
                const rR = 5.6;

                function traceWedge(xa, xb) {
                    const tA = (xa - x0) / (x1 - x0);
                    const tB = (xb - x0) / (x1 - x0);
                    const ra = rL + (rR - rL) * tA;
                    const rb = rL + (rR - rL) * tB;
                    ctx.beginPath();
                    ctx.arc(xa, cy, ra, Math.PI * 0.5, Math.PI * 1.5, false);
                    ctx.arc(xb, cy, rb, -Math.PI * 0.5, Math.PI * 0.5, false);
                    ctx.closePath();
                }

                // Full background tapered wedge
                traceWedge(x0, x1);
                ctx.fillStyle = trackCol;
                ctx.fill();

                // Active filled portion up to thumb
                const xFill = Math.max(x0 + 1, Math.min(x1, x0 + (x1 - x0) * prog));
                if (prog > 0.01) {
                    traceWedge(x0, xFill);
                    ctx.fillStyle = activeCol;
                    ctx.fill();
                }
            }
        }

        // Smooth circular handle
        Rectangle {
            id: weightThumb
            x: Math.max(2, Math.min(parent.width - width - 2, weightSlider.thumbX - width * 0.5))
            anchors.verticalCenter: parent.verticalCenter
            width: weightDrag.pressed ? 20 : 18
            height: width
            radius: width * 0.5
            color: Theme.fgSurface
            border.width: 2.5
            border.color: Theme.primary
            Behavior on width { NumberAnimation { duration: ShellState.animMs(110); easing.type: Easing.OutCubic } }
        }

        MouseArea {
            id: weightDrag
            anchors.fill: parent
            cursorShape: Qt.PointingHandCursor
            function updateFromX(mx) {
                const frac = Math.max(0.0, Math.min(1.0, (mx - weightSlider.padX) / weightSlider.trackW));
                picker.setWeight(frac, false);
            }
            onPressed: mouse => {
                if (picker.recordUndo) ShellState.pushDesktopUndo();
                updateFromX(mouse.x);
            }
            onPositionChanged: mouse => {
                if (pressed) updateFromX(mouse.x);
            }
        }
    }

    // Optional custom system font input (for arbitrary installed fonts like Outfit / JetBrains Mono)
    Rectangle {
        Layout.fillWidth: true
        implicitHeight: picker.compact ? 28 : 32
        radius: 10
        color: Theme.tonalMid
        border.width: customFontIn.activeFocus ? 1.5 : 0
        border.color: Theme.primary

        RowLayout {
            anchors.fill: parent
            anchors.leftMargin: 10
            anchors.rightMargin: 8
            spacing: 6

            Text {
                text: "󰛖"
                font.family: Theme.fontIcon
                font.pixelSize: 12
                color: picker.isCustomFont ? Theme.primary : Theme.fgSurfaceVariant
                opacity: picker.isCustomFont ? 1.0 : 0.65
            }

            TextInput {
                id: customFontIn
                Layout.fillWidth: true
                Layout.fillHeight: true
                verticalAlignment: TextInput.AlignVCenter
                font.family: Theme.fontUi
                font.pixelSize: picker.compact ? 10 : 11
                color: Theme.fgSurface
                clip: true
                Binding on text {
                    value: picker.isCustomFont ? picker.curFont : ""
                    when: !customFontIn.activeFocus
                }
                onEditingFinished: {
                    const cleaned = text.trim();
                    if (cleaned.length > 0 && cleaned !== picker.curFont) {
                        picker.selectFont(cleaned);
                    } else if (cleaned.length === 0 && picker.isCustomFont) {
                        picker.selectFont("preset:modern");
                    }
                }
                Keys.onReturnPressed: picker.forceActiveFocus()
                Text {
                    anchors.verticalCenter: parent.verticalCenter
                    text: I18n.t("lockClockFontCustomPh")
                    font: parent.font
                    color: Theme.fgSurfaceVariant
                    opacity: 0.56
                    visible: parent.text.length === 0
                }
            }

            Rectangle {
                visible: picker.isCustomFont
                implicitWidth: 18; implicitHeight: 18; radius: 9
                color: Theme.tonalHigh
                Text { anchors.centerIn: parent; text: "×"; font.family: Theme.fontUi; font.pixelSize: 11; font.bold: true; color: Theme.fgSurface }
                MouseArea {
                    anchors.fill: parent
                    cursorShape: Qt.PointingHandCursor
                    onClicked: picker.selectFont("preset:modern")
                }
            }
        }
    }
}
