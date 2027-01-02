pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

QtObject {
    id: root

    // Material You base colors (auto-reloaded from colors.json after each Matugen run or preset switch)
    readonly property string mode: adapter.mode
    readonly property bool isDark: adapter.mode !== "light"

    // --- Pure JS color math for Custom Accent Override + Accent Vibrancy ---
    function clamp01(v) {
        return Math.max(0.0, Math.min(1.0, v));
    }

    function rgbToHsl(r, g, b) {
        const max = Math.max(r, g, b);
        const min = Math.min(r, g, b);
        let h = 0.0;
        let s = 0.0;
        const l = (max + min) * 0.5;
        if (max !== min) {
            const d = max - min;
            s = l > 0.5 ? d / (2.0 - max - min) : d / (max + min);
            if (max === r) h = (g - b) / d + (g < b ? 6.0 : 0.0);
            else if (max === g) h = (b - r) / d + 2.0;
            else h = (r - g) / d + 4.0;
            h /= 6.0;
        }
        return [h, s, l];
    }

    function hslToRgba(h, s, l, a) {
        h = ((h % 1.0) + 1.0) % 1.0;
        s = clamp01(s);
        l = clamp01(l);
        if (s <= 0.0001) return Qt.rgba(l, l, l, a);
        const q = l < 0.5 ? l * (1.0 + s) : (l + s - l * s);
        const p = 2.0 * l - q;
        function hue2rgb(t) {
            if (t < 0.0) t += 1.0;
            if (t > 1.0) t -= 1.0;
            if (t < 1.0 / 6.0) return p + (q - p) * 6.0 * t;
            if (t < 0.5) return q;
            if (t < 2.0 / 3.0) return p + (q - p) * (2.0 / 3.0 - t) * 6.0;
            return p;
        }
        return Qt.rgba(hue2rgb(h + 1.0 / 3.0), hue2rgb(h), hue2rgb(h - 1.0 / 3.0), a);
    }

    function applyVibrancy(c, vib) {
        if (Math.abs(vib - 1.0) < 0.01) return c;
        const hsl = rgbToHsl(c.r, c.g, c.b);
        return hslToRgba(hsl[0], clamp01(hsl[1] * vib), hsl[2], c.a);
    }

    function luminance(c) {
        function lin(ch) {
            return ch <= 0.03928 ? (ch / 12.92) : Math.pow((ch + 0.055) / 1.055, 2.4);
        }
        return 0.2126 * lin(c.r) + 0.7152 * lin(c.g) + 0.0722 * lin(c.b);
    }

    // Automatic WCAG-safe readable ink for any tonal/accent fill
    function contrastInk(bgColor) {
        const lum = luminance(bgColor);
        const hsl = rgbToHsl(bgColor.r, bgColor.g, bgColor.b);
        if (lum > 0.36) {
            return hslToRgba(hsl[0], Math.min(0.45, hsl[1] * 0.65), 0.11, 1.0);
        }
        return hslToRgba(hsl[0], Math.min(0.32, hsl[1] * 0.45), 0.96, 1.0);
    }

    readonly property bool hasCustomAccent: /^#[0-9a-fA-F]{6}$/.test(String(ShellState.customAccent || "").trim())
    readonly property real vibrancy: Math.max(0.65, Math.min(1.35, Number(ShellState.accentVibrancy || 1.0)))
    readonly property color rawBasePrimary: hasCustomAccent ? Qt.color(String(ShellState.customAccent).trim()) : Qt.color(adapter.primary)

    // M3 Accent Palette (auto-derives harmonious tonal container & high-contrast ink for Custom Accent + Vibrancy)
    readonly property color primary: {
        const base = applyVibrancy(rawBasePrimary, vibrancy);
        if (!hasCustomAccent) return base;
        const hsl = rgbToHsl(base.r, base.g, base.b);
        // Keep custom accent legible in both dark & light themes
        const targetL = isDark ? Math.max(0.60, Math.min(0.82, hsl[2])) : Math.max(0.34, Math.min(0.52, hsl[2]));
        return hslToRgba(hsl[0], hsl[1], targetL, 1.0);
    }
    readonly property color fgPrimary: hasCustomAccent ? contrastInk(primary) : Qt.color(adapter.fgPrimary)
    readonly property color primaryContainer: {
        if (!hasCustomAccent) return applyVibrancy(Qt.color(adapter.primaryContainer), vibrancy);
        const hsl = rgbToHsl(primary.r, primary.g, primary.b);
        return isDark
            ? hslToRgba(hsl[0], Math.min(0.72, hsl[1] * 0.78), 0.25, 1.0)
            : hslToRgba(hsl[0], Math.min(0.78, hsl[1] * 0.82), 0.87, 1.0);
    }
    readonly property color fgPrimaryContainer: hasCustomAccent ? contrastInk(primaryContainer) : Qt.color(adapter.fgPrimaryContainer)

    readonly property color secondary: {
        if (!hasCustomAccent) return applyVibrancy(Qt.color(adapter.secondary), vibrancy);
        const hsl = rgbToHsl(primary.r, primary.g, primary.b);
        return hslToRgba(hsl[0] + 0.06, Math.min(0.42, hsl[1] * 0.45), isDark ? 0.74 : 0.42, 1.0);
    }
    readonly property color fgSecondary: hasCustomAccent ? contrastInk(secondary) : Qt.color(adapter.fgSecondary)
    readonly property color secondaryContainer: {
        if (!hasCustomAccent) return applyVibrancy(Qt.color(adapter.secondaryContainer), vibrancy);
        const hsl = rgbToHsl(secondary.r, secondary.g, secondary.b);
        return hslToRgba(hsl[0], Math.min(0.36, hsl[1] * 0.65), isDark ? 0.26 : 0.88, 1.0);
    }
    readonly property color fgSecondaryContainer: hasCustomAccent ? contrastInk(secondaryContainer) : Qt.color(adapter.fgSecondaryContainer)

    readonly property color tertiary: {
        if (!hasCustomAccent) return applyVibrancy(Qt.color(adapter.tertiary), vibrancy);
        const hsl = rgbToHsl(primary.r, primary.g, primary.b);
        return hslToRgba(hsl[0] + 0.16, Math.min(0.75, hsl[1] * 0.82), isDark ? 0.76 : 0.44, 1.0);
    }
    readonly property color fgTertiary: hasCustomAccent ? contrastInk(tertiary) : Qt.color(adapter.fgTertiary)
    readonly property color tertiaryContainer: {
        const hsl = rgbToHsl(tertiary.r, tertiary.g, tertiary.b);
        return hslToRgba(hsl[0], Math.min(0.45, hsl[1] * 0.72), isDark ? 0.28 : 0.88, 1.0);
    }
    readonly property color fgTertiaryContainer: contrastInk(tertiaryContainer)

    // M3 Surface Hierarchy (lowest -> highest tonal elevation — zero border soup!)
    readonly property color surface: adapter.surface
    readonly property color surfaceContainerLowest: isDark
        ? Qt.darker(surface, 1.18)
        : Qt.lighter(surface, 1.04)
    readonly property color surfaceContainer: adapter.surfaceContainer
    readonly property color surfaceContainerHigh: adapter.surfaceContainerHigh
    readonly property color surfaceContainerLow: Qt.rgba(
        (surface.r + surfaceContainer.r) * 0.5,
        (surface.g + surfaceContainer.g) * 0.5,
        (surface.b + surfaceContainer.b) * 0.5,
        1.0
    )
    readonly property color surfaceContainerHighest: isDark
        ? Qt.lighter(surfaceContainerHigh, 1.20)
        : Qt.darker(surfaceContainerHigh, 1.07)
    readonly property color fgSurface: adapter.fgSurface
    readonly property color fgSurfaceVariant: adapter.fgSurfaceVariant
    readonly property color outline: adapter.outline
    readonly property color outlineVariant: adapter.outlineVariant
    readonly property color errorColor: adapter.errorColor

    // --- Kova Pure Frosted & Solid Surface Tokens (ZERO Liquid Glass!) ---
    readonly property bool isSolid: ShellState.glassMode === "solid"
    // Clamped >= 0.45 in Frosted so Hyprland Kawase blur (ignore_alpha=0.30) blurs cleanly
    readonly property real surfaceAlpha: isSolid
        ? 0.99
        : Math.max(0.45, Math.min(0.94, Number(ShellState.frostedOpacity || 0.76)))

    readonly property color panelBg: Qt.rgba(surface.r, surface.g, surface.b, surfaceAlpha)
    readonly property color panelSurface: Qt.rgba(surfaceContainerLow.r, surfaceContainerLow.g, surfaceContainerLow.b, surfaceAlpha)
    readonly property color tonalLowest: Qt.rgba(surface.r, surface.g, surface.b, isSolid ? 1.0 : Math.min(0.94, surfaceAlpha + 0.08))
    readonly property color tonalLow: Qt.rgba(surfaceContainer.r, surfaceContainer.g, surfaceContainer.b, isSolid ? 0.98 : Math.max(0.42, surfaceAlpha - 0.14))
    readonly property color tonalMid: Qt.rgba(surfaceContainerHigh.r, surfaceContainerHigh.g, surfaceContainerHigh.b, isSolid ? 0.98 : Math.max(0.48, surfaceAlpha - 0.06))
    readonly property color tonalHigh: Qt.rgba(surfaceContainerHighest.r, surfaceContainerHighest.g, surfaceContainerHighest.b, isSolid ? 1.0 : Math.min(0.92, surfaceAlpha + 0.06))
    readonly property color tonalHover: Qt.rgba(fgSurface.r, fgSurface.g, fgSurface.b, isDark ? 0.08 : 0.06)
    readonly property color tonalPressed: Qt.rgba(fgSurface.r, fgSurface.g, fgSurface.b, isDark ? 0.14 : 0.11)
    readonly property color hairline: Qt.rgba(outlineVariant.r, outlineVariant.g, outlineVariant.b, isDark ? 0.34 : 0.42)

    // Back-compat aliases mapped cleanly to Kova tonal tokens (no bright white glass wireframes)
    readonly property real glassAlpha: surfaceAlpha
    readonly property color glassFill: tonalLow
    readonly property color glassFillHover: tonalMid
    readonly property color glassBorder: hairline
    readonly property color glassHighlight: tonalHover

    // --- Live Corner Profile Tokens (sharp | soft | pill) ---
    readonly property string cornerProfile: ShellState.cornerProfile || "soft"
    readonly property int rXs: cornerProfile === "sharp" ? 3  : (cornerProfile === "pill" ? 10 : 6)
    readonly property int rSm: cornerProfile === "sharp" ? 5  : (cornerProfile === "pill" ? 14 : 10)
    readonly property int rMd: cornerProfile === "sharp" ? 8  : (cornerProfile === "pill" ? 20 : 15)
    readonly property int rLg: cornerProfile === "sharp" ? 11 : (cornerProfile === "pill" ? 26 : 20)
    readonly property int rXl: cornerProfile === "sharp" ? 14 : (cornerProfile === "pill" ? 32 : 26)
    readonly property int rPill: 999

    // --- Live UI Density Tokens (compact | comfortable) ---
    readonly property bool isCompact: ShellState.uiDensity === "compact"
    readonly property int padXs: isCompact ? 4  : 6
    readonly property int padSm: isCompact ? 8  : 11
    readonly property int padMd: isCompact ? 11 : 15
    readonly property int padLg: isCompact ? 14 : 18
    readonly property int gapXs: isCompact ? 4  : 6
    readonly property int gapSm: isCompact ? 6  : 9
    readonly property int gapMd: isCompact ? 10 : 13
    readonly property int tileH: isCompact ? 48 : 56
    readonly property int rowH: isCompact ? 38  : 46
    readonly property int controlH: isCompact ? 32 : 38

    // --- Live Typography (customizable in Kova Studio Settings) ---
    readonly property string fontUi: (ShellState.fontUiFamily && ShellState.fontUiFamily.length > 0) ? ShellState.fontUiFamily : "Inter"
    readonly property string fontMono: (ShellState.fontMonoFamily && ShellState.fontMonoFamily.length > 0) ? ShellState.fontMonoFamily : "JetBrainsMono Nerd Font"
    readonly property string fontIcon: "JetBrainsMono Nerd Font"

    property Timer colorsReloadDebounce: Timer {
        interval: 60
        repeat: false
        onTriggered: fileView.reload()
    }

    property FileView colorsFile: FileView {
        id: fileView
        path: ShellState.userDataPath("colors.json")
        blockLoading: true
        watchChanges: true
        onFileChanged: colorsReloadDebounce.restart()

        adapter: JsonAdapter {
            id: adapter
            property string mode: "dark"
            property string primary: "#aac7ff"
            property string fgPrimary: "#0a305f"
            property string primaryContainer: "#284777"
            property string fgPrimaryContainer: "#d6e3ff"
            property string secondary: "#bec6dc"
            property string fgSecondary: "#283141"
            property string secondaryContainer: "#3e4759"
            property string fgSecondaryContainer: "#dae2f9"
            property string tertiary: "#ddbce0"
            property string fgTertiary: "#3f2844"
            property string surface: "#111318"
            property string surfaceContainer: "#1d2024"
            property string surfaceContainerHigh: "#282a2f"
            property string fgSurface: "#e2e2e9"
            property string fgSurfaceVariant: "#c4c6d0"
            property string outline: "#8e9099"
            property string outlineVariant: "#44474e"
            property string errorColor: "#ffb4ab"
        }
    }
}
