import QtQuick
import QtQuick.Layouts
import "../services"

// Kova Multi-Style Battery Indicator ("pill" | "ring" | "bar" | "icon")
// Used live in Bar.qml (Island & Right Pill), VerticalBar.qml, and as live previews in Studio.
// Ring Canvas is strictly lazy-loaded (0 KB allocation when another style is active or on desktop).
Item {
    id: batRoot

    property string style: ShellState.barBatteryStyle || "pill"
    property int percent: PowerService.batteryPercent
    property bool charging: PowerService.charging
    property string iconGlyph: PowerService.batteryIcon
    property bool compact: false
    property bool vertical: false

    readonly property int clampedPct: Math.max(0, Math.min(100, percent))
    readonly property bool isLow: !charging && clampedPct <= 18
    readonly property color accentCol: isLow
        ? Theme.errorColor
        : (charging ? Theme.primary : Theme.tertiary)

    implicitWidth: {
        if (style === "ring") return vertical ? 24 : (ringRow.implicitWidth);
        if (style === "bar")  return vertical ? 28 : barRow.implicitWidth;
        if (style === "icon") return iconLbl.implicitWidth + 4;
        return pillBox.implicitWidth;
    }
    implicitHeight: {
        if (style === "ring") return vertical ? 34 : 22;
        if (style === "bar")  return vertical ? 32 : 22;
        if (style === "icon") return 22;
        return pillBox.implicitHeight;
    }

    // ---- STYLE 1: Tonal Pill ----
    Rectangle {
        id: pillBox
        visible: batRoot.style === "pill" || (batRoot.style !== "ring" && batRoot.style !== "bar" && batRoot.style !== "icon")
        anchors.centerIn: parent
        implicitWidth: batRoot.vertical ? 30 : (pillRow.implicitWidth + (batRoot.compact ? 10 : 14))
        implicitHeight: batRoot.vertical ? 34 : (batRoot.compact ? 22 : 24)
        radius: height / 2
        color: batRoot.isLow
            ? Qt.rgba(Theme.errorColor.r, Theme.errorColor.g, Theme.errorColor.b, 0.22)
            : (batRoot.charging
                ? Qt.rgba(Theme.primary.r, Theme.primary.g, Theme.primary.b, 0.18)
                : Theme.tonalMid)

        RowLayout {
            id: pillRow
            visible: !batRoot.vertical
            anchors.centerIn: parent
            spacing: batRoot.compact ? 3 : 4
            Text {
                text: batRoot.iconGlyph
                font.family: Theme.fontIcon
                font.pixelSize: batRoot.compact ? 12 : 14
                color: batRoot.accentCol
            }
            Text {
                text: batRoot.clampedPct + "%"
                font.family: Theme.fontMono
                font.pixelSize: batRoot.compact ? 10 : 11
                font.bold: true
                color: batRoot.isLow ? Theme.errorColor : Theme.fgSurface
            }
        }

        ColumnLayout {
            visible: batRoot.vertical
            anchors.centerIn: parent
            spacing: 0
            Text {
                Layout.alignment: Qt.AlignHCenter
                text: batRoot.iconGlyph
                font.family: Theme.fontIcon
                font.pixelSize: 13
                color: batRoot.accentCol
            }
            Text {
                Layout.alignment: Qt.AlignHCenter
                text: batRoot.clampedPct + "%"
                font.family: Theme.fontMono
                font.pixelSize: 9
                font.bold: true
                color: batRoot.isLow ? Theme.errorColor : Theme.fgSurface
            }
        }
    }

    // ---- STYLE 2: Circular Ring Gauge (Lazy-loaded Canvas!) ----
    RowLayout {
        id: ringRow
        visible: batRoot.style === "ring" && !batRoot.vertical
        anchors.centerIn: parent
        spacing: 5

        Loader {
            active: batRoot.visible && batRoot.style === "ring" && !batRoot.vertical
            width: 20
            height: 20
            Layout.preferredWidth: 20
            Layout.preferredHeight: 20
            sourceComponent: ringCanvasComp
        }

        Text {
            visible: !batRoot.compact
            text: batRoot.clampedPct + "%"
            font.family: Theme.fontMono
            font.pixelSize: 10
            font.bold: true
            color: batRoot.isLow ? Theme.errorColor : Theme.fgSurface
        }
    }

    ColumnLayout {
        visible: batRoot.style === "ring" && batRoot.vertical
        anchors.centerIn: parent
        spacing: 1
        Loader {
            Layout.alignment: Qt.AlignHCenter
            active: batRoot.visible && batRoot.style === "ring" && batRoot.vertical
            width: 20
            height: 20
            Layout.preferredWidth: 20
            Layout.preferredHeight: 20
            sourceComponent: ringCanvasComp
        }
        Text {
            Layout.alignment: Qt.AlignHCenter
            text: batRoot.clampedPct + "%"
            font.family: Theme.fontMono
            font.pixelSize: 8
            font.bold: true
            color: batRoot.isLow ? Theme.errorColor : Theme.fgSurface
        }
    }

    Component {
        id: ringCanvasComp
        Item {
            implicitWidth: 20
            implicitHeight: 20
            Canvas {
                id: rc
                anchors.fill: parent
                readonly property real frac: batRoot.clampedPct / 100.0
                readonly property color fgCol: batRoot.accentCol
                readonly property color trkCol: Qt.rgba(Theme.fgSurface.r, Theme.fgSurface.g, Theme.fgSurface.b, 0.18)
                onFracChanged: requestPaint()
                onFgColChanged: requestPaint()
                onTrkColChanged: requestPaint()
                Component.onCompleted: requestPaint()
                onPaint: {
                    const ctx = getContext("2d");
                    ctx.clearRect(0, 0, width, height);
                    const cx = width * 0.5;
                    const cy = height * 0.5;
                    const r = Math.min(cx, cy) - 2.4;
                    ctx.lineWidth = 2.4;
                    ctx.lineCap = "round";

                    ctx.beginPath();
                    ctx.arc(cx, cy, r, 0, Math.PI * 2);
                    ctx.strokeStyle = trkCol;
                    ctx.stroke();

                    if (frac > 0.01) {
                        const start = -Math.PI * 0.5;
                        ctx.beginPath();
                        ctx.arc(cx, cy, r, start, start + Math.PI * 2 * frac);
                        ctx.strokeStyle = fgCol;
                        ctx.stroke();
                    }
                }
            }
            Text {
                anchors.centerIn: parent
                text: batRoot.charging ? "󱐋" : String(batRoot.clampedPct)
                font.family: batRoot.charging ? Theme.fontIcon : Theme.fontMono
                font.pixelSize: batRoot.charging ? 9 : 7
                font.bold: true
                color: batRoot.charging ? Theme.primary : Theme.fgSurface
                visible: batRoot.charging || (batRoot.compact && !batRoot.vertical)
            }
        }
    }

    // ---- STYLE 3: Mini Battery Bar Gauge ----
    RowLayout {
        id: barRow
        visible: batRoot.style === "bar" && !batRoot.vertical
        anchors.centerIn: parent
        spacing: 5

        Row {
            spacing: 1
            Rectangle {
                width: batRoot.compact ? 22 : 26
                height: 12
                radius: 4
                color: "transparent"
                border.width: 1.5
                border.color: batRoot.isLow ? Theme.errorColor : Qt.rgba(Theme.fgSurface.r, Theme.fgSurface.g, Theme.fgSurface.b, 0.55)

                Rectangle {
                    anchors.left: parent.left
                    anchors.top: parent.top
                    anchors.bottom: parent.bottom
                    anchors.margins: 2.2
                    width: Math.max(2, (parent.width - 4.4) * (batRoot.clampedPct / 100.0))
                    radius: 2
                    color: batRoot.accentCol
                    Behavior on width { NumberAnimation { duration: ShellState.animMs(180); easing.type: Easing.OutCubic } }
                }

                Text {
                    visible: batRoot.charging
                    anchors.centerIn: parent
                    text: "󱐋"
                    font.family: Theme.fontIcon
                    font.pixelSize: 9
                    color: batRoot.clampedPct >= 45 ? Theme.contrastInk(batRoot.accentCol) : Theme.fgSurface
                }
            }
            Rectangle {
                anchors.verticalCenter: parent.verticalCenter
                width: 2
                height: 5
                radius: 1
                color: batRoot.isLow ? Theme.errorColor : Qt.rgba(Theme.fgSurface.r, Theme.fgSurface.g, Theme.fgSurface.b, 0.55)
            }
        }

        Text {
            text: batRoot.clampedPct + "%"
            font.family: Theme.fontMono
            font.pixelSize: batRoot.compact ? 9 : 10
            font.bold: true
            color: batRoot.isLow ? Theme.errorColor : Theme.fgSurface
        }
    }

    ColumnLayout {
        visible: batRoot.style === "bar" && batRoot.vertical
        anchors.centerIn: parent
        spacing: 2
        Rectangle {
            Layout.alignment: Qt.AlignHCenter
            width: 22
            height: 10
            radius: 3
            color: "transparent"
            border.width: 1.4
            border.color: batRoot.isLow ? Theme.errorColor : Qt.rgba(Theme.fgSurface.r, Theme.fgSurface.g, Theme.fgSurface.b, 0.55)
            Rectangle {
                anchors.left: parent.left; anchors.top: parent.top; anchors.bottom: parent.bottom; anchors.margins: 2
                width: Math.max(2, (parent.width - 4) * (batRoot.clampedPct / 100.0))
                radius: 1.5
                color: batRoot.accentCol
            }
        }
        Text {
            Layout.alignment: Qt.AlignHCenter
            text: batRoot.clampedPct + "%"
            font.family: Theme.fontMono
            font.pixelSize: 8
            font.bold: true
            color: batRoot.isLow ? Theme.errorColor : Theme.fgSurface
        }
    }

    // ---- STYLE 4: Minimal Icon ----
    Text {
        id: iconLbl
        visible: batRoot.style === "icon"
        anchors.centerIn: parent
        text: batRoot.iconGlyph
        font.family: Theme.fontIcon
        font.pixelSize: batRoot.compact ? 15 : 16
        color: batRoot.accentCol
    }
}
