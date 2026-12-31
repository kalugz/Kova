import QtQuick
import QtQuick.Layouts
import "../services"

// Kova Shared Sculptural Depth Clock (used identically on Desktop Depth Layer, LockScreen, Studio Canvas & Settings Preview!)
// Guarantees 0.00px alignment during seamless Desktop -> LockScreen transitions and zero right-edge glyph clipping.
ColumnLayout {
    id: dClock

    property var dateObj: new Date()
    property real scaleFactor: 1.0
    property real containerWidth: 1920
    property bool showMetaLine: true
    property bool showGreeting: false
    property bool showBattery: true
    property real stretchOverride: -1.0
    property real drawProgress: 1.0

    clip: false
    spacing: Math.max(1, Math.round(2 * scaleFactor))

    readonly property string effStyle: ShellState.lockClockStyle || "horizontal"
    readonly property string rawClockFont: String(ShellState.lockClockFont || "").trim()
    readonly property bool isPresetFont: rawClockFont === "" || rawClockFont.startsWith("preset:")
    readonly property string vectorPreset: {
        if (rawClockFont === "" || rawClockFont === "preset:modern") return "modern";
        if (rawClockFont === "preset:rounded") return "rounded";
        if (rawClockFont === "preset:stencil") return "stencil";
        if (rawClockFont === "preset:slab") return "slab";
        if (rawClockFont === "preset:outline") return "outline";
        return "";
    }
    readonly property bool useVectorIos: effStyle === "ios26" && vectorPreset.length > 0
    readonly property string customFont: {
        if (rawClockFont === "preset:serif") return ShellState.resolvedSerifFont;
        if (rawClockFont === "preset:rounded") return ShellState.resolvedRoundedFont;
        if (rawClockFont === "preset:slab") return ShellState.resolvedSerifFont;
        if (rawClockFont.startsWith("preset:")) return "";
        return rawClockFont;
    }
    readonly property string clockFont: customFont.length > 0 ? customFont : Theme.fontUi
    readonly property string monoClockFont: customFont.length > 0 ? customFont : Theme.fontMono
    readonly property real effWeight: Math.max(0.0, Math.min(1.0, ShellState.lockClockWeight !== undefined ? ShellState.lockClockWeight : 0.45))
    readonly property int qtWeight: ShellState.clockQtWeight(effWeight)
    readonly property real effStretch: stretchOverride > 0 ? stretchOverride : (ShellState.lockDepthStretch || 2.05)
    readonly property real _dp: Math.max(0.0, Math.min(1.0, drawProgress))
    readonly property real hourReveal: _dp >= 0.999 ? 1.0 : (function(t){ return t * t * (3 - 2 * t); })(Math.max(0.0, Math.min(1.0, _dp / 0.62)))
    readonly property real minReveal: _dp >= 0.999 ? 1.0 : (function(t){ return t * t * (3 - 2 * t); })(Math.max(0.0, Math.min(1.0, (_dp - 0.28) / 0.72)))
    readonly property real metaReveal: _dp >= 0.999 ? 1.0 : (function(t){ return t * t * (3 - 2 * t); })(Math.max(0.0, Math.min(1.0, (_dp - 0.42) / 0.40)))
    readonly property int basePx: Math.max(96, Math.min(260, ShellState.lockDepthClockSize || 196))
    readonly property int depthPx: Math.max(
        18,
        Math.min(
            Math.floor(Math.max(160, containerWidth) * 0.22),
            Math.round(basePx * scaleFactor)
        )
    )
    readonly property int safePadX: Math.max(4, Math.round(depthPx * 0.065))
    readonly property color hourTint: Qt.tint("#ffffff", Qt.rgba(Theme.primary.r, Theme.primary.g, Theme.primary.b, 0.36))
    readonly property color minTint: Qt.rgba(1.0, 1.0, 1.0, 0.96)
    readonly property color posterMinTint: Qt.tint("#ffffff", Qt.rgba(Theme.tertiary.r, Theme.tertiary.g, Theme.tertiary.b, 0.32))

    readonly property string hoursStr: Qt.formatDateTime(dateObj || new Date(), ShellState.use12hClock ? "hh" : "HH")
    readonly property string minsStr: Qt.formatDateTime(dateObj || new Date(), "mm")
    readonly property string formattedDate: {
        const d = dateObj || new Date();
        const fmt = ShellState.lockDateFormat || "full";
        if (fmt === "iso") return Qt.formatDateTime(d, "yyyy-MM-dd");
        if (fmt === "numeric") return Qt.formatDateTime(d, "dd/MM/yyyy");
        const wd = I18n.weekdays[(d.getDay() + 6) % 7] || "";
        const mn = I18n.months[d.getMonth()] || "";
        if (fmt === "short") return d.getDate() + " " + mn + " " + d.getFullYear();
        return wd + ", " + d.getDate() + " " + mn;
    }

    // Airy Date + Weather + Battery line above the giant clock (fades in smoothly after clock strokes appear!)
    RowLayout {
        visible: dClock.showMetaLine
        Layout.alignment: Qt.AlignHCenter
        spacing: Math.max(4, Math.round(8 * dClock.scaleFactor))
        opacity: dClock.metaReveal
        transform: Translate { y: (1.0 - dClock.metaReveal) * -8 }

        Text {
            text: dClock.formattedDate
            font.family: Theme.fontUi
            font.pixelSize: Math.max(8, Math.round(16 * dClock.scaleFactor))
            font.weight: Font.Medium
            color: Qt.rgba(1.0, 1.0, 1.0, 0.93)
            style: Text.Raised
            styleColor: Qt.rgba(0, 0, 0, 0.38)
        }

        Text {
            visible: ShellState.lockShowWeather
            text: "·"
            font.family: Theme.fontUi
            font.pixelSize: Math.max(8, Math.round(16 * dClock.scaleFactor))
            font.weight: Font.Bold
            color: Qt.rgba(1.0, 1.0, 1.0, 0.72)
        }

        RowLayout {
            visible: ShellState.lockShowWeather
            spacing: Math.max(2, Math.round(4 * dClock.scaleFactor))
            Text {
                text: WeatherService.icon
                font.family: Theme.fontIcon
                font.pixelSize: Math.max(8, Math.round(15 * dClock.scaleFactor))
                color: dClock.hourTint
                style: Text.Raised
                styleColor: Qt.rgba(0, 0, 0, 0.38)
            }
            Text {
                text: WeatherService.tempC + "°C"
                font.family: Theme.fontUi
                font.pixelSize: Math.max(8, Math.round(16 * dClock.scaleFactor))
                font.weight: Font.DemiBold
                color: Qt.rgba(1.0, 1.0, 1.0, 0.93)
                style: Text.Raised
                styleColor: Qt.rgba(0, 0, 0, 0.38)
            }
        }

        Text {
            visible: dClock.showBattery && ShellState.lockShowBattery && PowerService.hasBattery
            text: "·"
            font.family: Theme.fontUi
            font.pixelSize: Math.max(8, Math.round(16 * dClock.scaleFactor))
            font.weight: Font.Bold
            color: Qt.rgba(1.0, 1.0, 1.0, 0.72)
        }

        RowLayout {
            visible: dClock.showBattery && ShellState.lockShowBattery && PowerService.hasBattery
            spacing: Math.max(2, Math.round(4 * dClock.scaleFactor))
            Text {
                text: PowerService.batteryIcon
                font.family: Theme.fontIcon
                font.pixelSize: Math.max(8, Math.round(15 * dClock.scaleFactor))
                color: (!PowerService.charging && PowerService.batteryPercent <= 15) ? Theme.errorColor : dClock.hourTint
                style: Text.Raised
                styleColor: Qt.rgba(0, 0, 0, 0.38)
            }
            Text {
                text: PowerService.batteryPercent + "%"
                font.family: Theme.fontMono
                font.pixelSize: Math.max(7, Math.round(14 * dClock.scaleFactor))
                font.weight: Font.DemiBold
                color: (!PowerService.charging && PowerService.batteryPercent <= 15) ? Theme.errorColor : Qt.rgba(1.0, 1.0, 1.0, 0.93)
                style: Text.Raised
                styleColor: Qt.rgba(0, 0, 0, 0.38)
            }
        }
    }

    // Style 1: Horizontal Editorial Split (wide peak/subject framing)
    RowLayout {
        visible: dClock.effStyle === "horizontal"
        Layout.alignment: Qt.AlignHCenter
        clip: false
        spacing: Math.max(4, Math.round(dClock.depthPx * 0.12))

        Text {
            text: dClock.hoursStr
            font.family: dClock.clockFont
            font.pixelSize: dClock.depthPx
            font.weight: dClock.qtWeight
            font.letterSpacing: -Math.round(dClock.depthPx * 0.025)
            leftPadding: dClock.safePadX
            rightPadding: dClock.safePadX
            color: dClock.hourTint
            style: Text.Raised
            styleColor: Qt.rgba(0, 0, 0, 0.24)
            opacity: dClock.hourReveal
            transform: Translate { y: (1.0 - dClock.hourReveal) * 18 }
        }

        Text {
            text: dClock.minsStr
            font.family: dClock.clockFont
            font.pixelSize: dClock.depthPx
            font.weight: dClock.qtWeight
            font.letterSpacing: -Math.round(dClock.depthPx * 0.025)
            leftPadding: dClock.safePadX
            rightPadding: dClock.safePadX
            color: dClock.minTint
            style: Text.Raised
            styleColor: Qt.rgba(0, 0, 0, 0.24)
            opacity: dClock.minReveal
            transform: Translate { y: (1.0 - dClock.minReveal) * 18 }
        }
    }

    // Style 2: Giant Stacked Bold (Android 15 / Material Expressive)
    ColumnLayout {
        visible: dClock.effStyle === "stacked"
        Layout.alignment: Qt.AlignHCenter
        clip: false
        spacing: -Math.round(dClock.depthPx * 0.24)

        Text {
            Layout.alignment: Qt.AlignHCenter
            text: dClock.hoursStr
            font.family: dClock.clockFont
            font.pixelSize: Math.round(dClock.depthPx * 0.88)
            font.weight: Font.Black
            leftPadding: dClock.safePadX
            rightPadding: dClock.safePadX
            color: dClock.hourTint
            style: Text.Raised
            styleColor: Qt.rgba(0, 0, 0, 0.24)
            opacity: dClock.hourReveal
            transform: Translate { y: (1.0 - dClock.hourReveal) * 18 }
        }

        Text {
            Layout.alignment: Qt.AlignHCenter
            text: dClock.minsStr
            font.family: dClock.clockFont
            font.pixelSize: Math.round(dClock.depthPx * 0.88)
            font.weight: Font.Black
            leftPadding: dClock.safePadX
            rightPadding: dClock.safePadX
            color: dClock.minTint
            style: Text.Raised
            styleColor: Qt.rgba(0, 0, 0, 0.24)
            opacity: dClock.minReveal
            transform: Translate { y: (1.0 - dClock.minReveal) * 18 }
        }
    }

    // Style 3: Minimal Architectural Mono
    RowLayout {
        visible: dClock.effStyle === "minimal"
        Layout.alignment: Qt.AlignHCenter
        clip: false
        spacing: Math.max(1, Math.round(4 * dClock.scaleFactor))

        Text {
            text: dClock.hoursStr
            font.family: dClock.monoClockFont
            font.pixelSize: Math.round(dClock.depthPx * 0.78)
            font.weight: Font.Medium
            leftPadding: dClock.safePadX
            rightPadding: 2
            color: dClock.hourTint
            style: Text.Raised
            styleColor: Qt.rgba(0, 0, 0, 0.24)
            opacity: dClock.hourReveal
            transform: Translate { y: (1.0 - dClock.hourReveal) * 14 }
        }

        Text {
            text: ":"
            font.family: dClock.monoClockFont
            font.pixelSize: Math.round(dClock.depthPx * 0.68)
            font.weight: Font.Light
            color: Theme.primary
            Layout.bottomMargin: Math.round(dClock.depthPx * 0.06)
            opacity: dClock.hourReveal
        }

        Text {
            text: dClock.minsStr
            font.family: dClock.monoClockFont
            font.pixelSize: Math.round(dClock.depthPx * 0.78)
            font.weight: Font.Light
            leftPadding: 2
            rightPadding: dClock.safePadX
            color: dClock.minTint
            style: Text.Raised
            styleColor: Qt.rgba(0, 0, 0, 0.24)
            opacity: dClock.minReveal
            transform: Translate { y: (1.0 - dClock.minReveal) * 14 }
        }
    }

    // Style 4: Hairline Ultra-Light Airy Editorial
    RowLayout {
        visible: dClock.effStyle === "hairline"
        Layout.alignment: Qt.AlignHCenter
        clip: false
        spacing: Math.max(6, Math.round(dClock.depthPx * 0.16))

        Text {
            text: dClock.hoursStr
            font.family: dClock.clockFont
            font.pixelSize: Math.round(dClock.depthPx * 1.04)
            font.weight: Font.Thin
            font.letterSpacing: Math.round(dClock.depthPx * 0.02)
            leftPadding: dClock.safePadX
            rightPadding: dClock.safePadX
            color: dClock.minTint
            style: Text.Raised
            styleColor: Qt.rgba(0, 0, 0, 0.28)
            opacity: dClock.hourReveal
            transform: Translate { y: (1.0 - dClock.hourReveal) * 18 }
        }

        Text {
            text: dClock.minsStr
            font.family: dClock.clockFont
            font.pixelSize: Math.round(dClock.depthPx * 1.04)
            font.weight: Font.ExtraLight
            font.letterSpacing: Math.round(dClock.depthPx * 0.02)
            leftPadding: dClock.safePadX
            rightPadding: dClock.safePadX
            color: dClock.hourTint
            style: Text.Raised
            styleColor: Qt.rgba(0, 0, 0, 0.28)
            opacity: dClock.minReveal
            transform: Translate { y: (1.0 - dClock.minReveal) * 18 }
        }
    }

    // Style 5: Expressive Poster (Bold Slanted Two-Tone Display)
    RowLayout {
        visible: dClock.effStyle === "poster"
        Layout.alignment: Qt.AlignHCenter
        clip: false
        spacing: Math.max(4, Math.round(dClock.depthPx * 0.09))

        Text {
            text: dClock.hoursStr
            font.family: dClock.clockFont
            font.pixelSize: Math.round(dClock.depthPx * 0.96)
            font.weight: Font.Black
            font.italic: true
            leftPadding: dClock.safePadX
            rightPadding: Math.round(dClock.safePadX * 1.4)
            color: dClock.hourTint
            style: Text.Raised
            styleColor: Qt.rgba(0, 0, 0, 0.30)
            opacity: dClock.hourReveal
            transform: Translate { y: (1.0 - dClock.hourReveal) * 18 }
        }

        Text {
            text: dClock.minsStr
            font.family: dClock.clockFont
            font.pixelSize: Math.round(dClock.depthPx * 0.96)
            font.weight: Font.Black
            font.italic: true
            leftPadding: dClock.safePadX
            rightPadding: Math.round(dClock.safePadX * 1.4)
            color: dClock.posterMinTint
            style: Text.Raised
            styleColor: Qt.rgba(0, 0, 0, 0.30)
            opacity: dClock.minReveal
            transform: Translate { y: (1.0 - dClock.minReveal) * 18 }
        }
    }

    // Style 6: iOS 26 Adaptive Tall Stretch Clock
    // - Vector presets (Modern / Rounded / Stencil / Slab / Outline): uniform-stroke StretchClockCanvas with variable weight & stroke-by-stroke draw-in!
    // - Serif or custom system font: tall-stretched typography in the chosen typeface & weight!
    Loader {
        active: dClock.useVectorIos
        visible: active
        Layout.alignment: Qt.AlignHCenter
        sourceComponent: StretchClockCanvas {
            timeText: dClock.hoursStr + ":" + dClock.minsStr
            baseSize: Math.max(24, Math.round(dClock.depthPx * 0.86))
            stretch: dClock.effStretch
            fontPreset: dClock.vectorPreset
            weight: dClock.effWeight
            drawProgress: dClock.drawProgress
            hourColor: dClock.hourTint
            minColor: dClock.minTint
            colonColor: Qt.tint("#ffffff", Qt.rgba(Theme.primary.r, Theme.primary.g, Theme.primary.b, 0.22))
        }
    }

    Item {
        id: customIosWrap
        visible: dClock.effStyle === "ios26" && !dClock.useVectorIos
        Layout.alignment: Qt.AlignHCenter
        readonly property real ys: Math.max(1.05, Math.min(2.40, dClock.effStretch / 1.12))
        readonly property int px: Math.max(24, Math.round(dClock.depthPx * 0.88))
        implicitWidth: customIosRow.implicitWidth
        implicitHeight: Math.round(customIosRow.implicitHeight * ys)

        RowLayout {
            id: customIosRow
            spacing: Math.max(1, Math.round(customIosWrap.px * 0.02))
            transform: Scale {
                yScale: customIosWrap.ys
                origin.x: customIosRow.width * 0.5
                origin.y: 0
            }

            Text {
                text: dClock.hoursStr
                font.family: dClock.clockFont
                font.pixelSize: customIosWrap.px
                font.weight: dClock.qtWeight
                leftPadding: dClock.safePadX
                rightPadding: 2
                color: dClock.hourTint
                style: Text.Raised
                styleColor: Qt.rgba(0, 0, 0, 0.24)
                opacity: dClock.hourReveal
                transform: Translate { y: (1.0 - dClock.hourReveal) * 14 }
            }

            Text {
                text: ":"
                font.family: dClock.clockFont
                font.pixelSize: Math.round(customIosWrap.px * 0.86)
                font.weight: dClock.qtWeight
                color: Qt.tint("#ffffff", Qt.rgba(Theme.primary.r, Theme.primary.g, Theme.primary.b, 0.22))
                Layout.bottomMargin: Math.round(customIosWrap.px * 0.06)
                opacity: dClock.hourReveal
            }

            Text {
                text: dClock.minsStr
                font.family: dClock.clockFont
                font.pixelSize: customIosWrap.px
                font.weight: dClock.qtWeight
                leftPadding: 2
                rightPadding: dClock.safePadX
                color: dClock.minTint
                style: Text.Raised
                styleColor: Qt.rgba(0, 0, 0, 0.24)
                opacity: dClock.minReveal
                transform: Translate { y: (1.0 - dClock.minReveal) * 14 }
            }
        }
    }

    // Optional custom greeting below clock
    Text {
        visible: dClock.showGreeting && String(ShellState.lockGreeting || "").trim().length > 0
        Layout.alignment: Qt.AlignHCenter
        text: ShellState.lockGreeting
        font.family: Theme.fontUi
        font.pixelSize: Math.max(9, Math.round(15 * dClock.scaleFactor))
        font.weight: Font.Medium
        color: Qt.rgba(1.0, 1.0, 1.0, 0.88)
        style: Text.Raised
        styleColor: Qt.rgba(0, 0, 0, 0.38)
    }
}
