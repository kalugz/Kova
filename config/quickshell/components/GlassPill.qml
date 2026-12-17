import QtQuick
import "../services"

// Vitrum Glass Capsule with dual Qt6 GLSL Fragment Shaders:
// - With a VitrumBackdrop in Vitrum Glass ("prism") mode:
//   runs `vitrum_refract.frag.qsb` — real-time Snell's Law (IOR 1.50) refraction through a 3D convex
//   squircle bezel, per-corner radii + seamless monitor edge attachment, RGB dispersion, vibrancy,
//   adaptive corner-light rim, liquid meniscus, interactive caustic click ripple, cursor rim glint,
//   and soft optical drop shadow.
// - Otherwise (nested controls inside popups, Silk Frosted, or Optical Lens mode):
//   runs `vitrum_glass.frag.qsb` — analytical SDF Fresnel bevel + caustic click ripple + cursor glint.
Rectangle {
    id: root

    property bool interactive: false
    property bool active: false
    property bool flat: false
    property bool borderless: false
    property real cornerRadius: 20
    property vector4d cornerRadii: Qt.vector4d(cornerRadius, cornerRadius, cornerRadius, cornerRadius) // TL, TR, BR, BL
    property vector4d edgeAttach: Qt.vector4d(0, 0, 0, 0) // left, right, top, bottom (1 = flush to screen edge)
    property color customFill: "transparent"
    property color accentColor: Theme.primary

    // Optional true-optical refraction backdrop binding
    property var backdrop: null
    property Item coordRoot: null
    property real rootScreenX: 0
    property real rootScreenY: 0
    property real screenX: 0
    property real screenY: 0
    property bool dropShadow: false
    property real shadowPad: 12
    property real refractTintAlpha: -1 // < 0 tracks ShellState.glassTint directly

    readonly property bool isSolid: ShellState.glassMode === "solid"
    readonly property bool isLiquid: ShellState.glassMode === "prism" || ShellState.glassMode === "optical"
    readonly property bool useRefract: ShellState.glassMode === "prism"
        && backdrop !== null
        && backdrop.ready
        && !flat
        && !borderless

    // Keep fillAlpha > 0.30 in Frosted/Optical so Hyprland ignore_alpha=0.30 blurs cleanly; 1.0 in Solid mode
    readonly property real fillAlpha: isSolid
        ? 0.98
        : (isLiquid
            ? (Theme.isDark ? Math.max(0.31, ShellState.glassTint + 0.10) : Math.max(0.36, ShellState.glassTint + 0.14))
            : (Theme.isDark ? Math.max(0.32, ShellState.glassTint + 0.12) : Math.max(0.42, ShellState.glassTint + 0.18)))

    // Reactive monitor-local position (re-evaluates on layout/ancestor move, 0% idle polling!)
    readonly property point resolvedScreenPos: {
        if (!coordRoot) return Qt.point(screenX, screenY);
        const _dep = root.x + root.y + root.width + root.height
            + (root.parent ? (root.parent.x + root.parent.y + root.parent.width + root.parent.height) : 0)
            + (root.parent && root.parent.parent ? (root.parent.parent.x + root.parent.parent.y) : 0);
        void _dep;
        const pt = root.mapToItem(coordRoot, 0, 0);
        return Qt.point(rootScreenX + pt.x, rootScreenY + pt.y);
    }

    radius: cornerRadius
    clip: !useRefract
    color: isSolid ? resolvedFill : "transparent"
    border.width: (isSolid && !flat && !borderless) ? 1 : 0
    border.color: active
        ? Qt.rgba(root.accentColor.r, root.accentColor.g, root.accentColor.b, 0.72)
        : Qt.rgba(Theme.glassBorder.r, Theme.glassBorder.g, Theme.glassBorder.b, Theme.isDark ? 0.55 : 0.75)

    property color resolvedFill: {
        if (customFill.a > 0.001) return customFill;
        if (flat) {
            if (active) return Qt.rgba(Theme.primaryContainer.r, Theme.primaryContainer.g, Theme.primaryContainer.b, isSolid ? 0.92 : 0.50);
            if (interactive && hoverArea.hovered) return Qt.rgba(Theme.surfaceContainerHigh.r, Theme.surfaceContainerHigh.g, Theme.surfaceContainerHigh.b, isSolid ? 0.75 : 0.30);
            return "transparent";
        }
        if (active) {
            return Qt.rgba(Theme.primaryContainer.r, Theme.primaryContainer.g, Theme.primaryContainer.b, isSolid ? 0.96 : (isLiquid ? 0.50 : 0.56));
        }
        if (interactive && hoverArea.hovered) {
            return Qt.rgba(Theme.surfaceContainerHigh.r, Theme.surfaceContainerHigh.g, Theme.surfaceContainerHigh.b, isSolid ? 0.98 : (fillAlpha + 0.10));
        }
        return Qt.rgba(Theme.surfaceContainer.r, Theme.surfaceContainer.g, Theme.surfaceContainer.b, fillAlpha);
    }

    Behavior on resolvedFill { ColorAnimation { duration: ShellState.animMs(170); easing.type: Easing.OutExpo } }

    // Crystal tint for optical refraction mode (live-driven by ShellState.glassTint!)
    readonly property color refractTint: {
        if (customFill.a > 0.001) {
            return Qt.rgba(customFill.r, customFill.g, customFill.b, Math.min(customFill.a * 0.52, 0.46));
        }
        if (active) {
            return Qt.rgba(Theme.primaryContainer.r, Theme.primaryContainer.g, Theme.primaryContainer.b, Theme.isDark ? 0.36 : 0.42);
        }
        const userTint = ShellState.glassTint;
        const baseTint = (refractTintAlpha >= 0)
            ? Math.max(0.06, Math.min(0.68, userTint + (refractTintAlpha - 0.22)))
            : (Theme.isDark ? userTint : Math.min(0.68, userTint + 0.08));
        const hoverBoost = (interactive && hoverArea.hovered) ? 0.06 : 0.0;
        const c = Theme.isDark ? Theme.surfaceContainer : Qt.rgba(1, 1, 1, 1);
        return Qt.rgba(c.r, c.g, c.b, baseTint + hoverBoost);
    }

    property real hoverProgress: (interactive && hoverArea.hovered) ? 1.0 : 0.0
    Behavior on hoverProgress { NumberAnimation { duration: ShellState.animMs(180); easing.type: Easing.OutCubic } }

    property real liquidAmount: isLiquid ? 1.0 : 0.0
    Behavior on liquidAmount { NumberAnimation { duration: ShellState.animMs(240); easing.type: Easing.OutCubic } }

    property point sharedMousePos: Qt.point(width * 0.5, height * 0.5)
    property point ripplePos: Qt.point(width * 0.5, height * 0.5)
    property real rippleProgress: 0.0

    function triggerRipple(rx, ry) {
        ripplePos = Qt.point(rx, ry);
        rippleAnim.restart();
    }

    NumberAnimation {
        id: rippleAnim
        target: root
        property: "rippleProgress"
        from: 0.0
        to: 1.0
        duration: ShellState.animMs(340)
        easing.type: Easing.OutCubic
        onStopped: root.rippleProgress = 0.0
    }

    // 1. TRUE OPTICAL SNELL REFRACTION SHADER (loaded ONLY when backdrop refraction is active — halves ShaderEffect count!)
    Loader {
        id: refractLoader
        active: root.useRefract && root.width > 1 && root.height > 1
        readonly property real padPx: root.dropShadow ? root.shadowPad : 0
        x: -padPx
        y: -padPx
        width: root.width + 2 * padPx
        height: root.height + 2 * padPx
        z: -1

        sourceComponent: ShaderEffect {
            anchors.fill: parent

            property variant uBackdrop: root.backdrop ? root.backdrop.texture : null
            property color uTintColor: root.refractTint
            property color uAccentColor: Qt.rgba(root.accentColor.r, root.accentColor.g, root.accentColor.b, root.active ? 0.90 : 0.0)
            property vector4d uRadii: root.cornerRadii
            property vector4d uAttached: root.edgeAttach
            property vector2d uItemSize: Qt.vector2d(width, height)
            property vector2d uGlassSize: Qt.vector2d(root.width, root.height)
            property vector2d uSrcSize: root.backdrop
                ? Qt.vector2d(root.backdrop.srcSize.width, root.backdrop.srcSize.height)
                : Qt.vector2d(1920, 1080)
            property vector2d uSrcOrigin: root.backdrop
                ? Qt.vector2d(root.resolvedScreenPos.x - root.backdrop.clampedX,
                              root.resolvedScreenPos.y - root.backdrop.clampedY)
                : Qt.vector2d(0, 0)
            property vector2d uMouse: Qt.vector2d(root.sharedMousePos.x, root.sharedMousePos.y)
            property vector2d uRipplePos: Qt.vector2d(root.ripplePos.x, root.ripplePos.y)
            property real uPad: refractLoader.padPx
            property real uBezel: Math.min(Math.min(root.width, root.height) * 0.44, Math.max(10, ShellState.bulb * 1.18))
            property real uThickness: Math.max(0, ShellState.refraction) * 1.62
            property real uDispersion: ShellState.glassDispersion * 0.25
            property real uBlurPx: Math.max(0.60, ShellState.blurSize * 0.76)
            property real uMagnify: Math.min(0.08, Math.max(0.0, ShellState.refraction * 0.0032))
            property real uRim: ShellState.glassRim * (Theme.isDark ? 1.08 : 1.12)
            property real uVibrancy: ShellState.glassVibrancy
            property real uCornerRim: ShellState.glassCornerRim ? 1.0 : 0.0
            property real uHover: root.hoverProgress
            property real uRippleProgress: root.rippleProgress
            property real uIsDark: Theme.isDark ? 1.0 : 0.0
            property real uShadow: root.dropShadow ? 1.0 : 0.0
            property real uGrain: 0.016

            fragmentShader: Qt.resolvedUrl("../shaders/vitrum_refract.frag.qsb")
        }
    }

    // 2. FALLBACK / NESTED FRESNEL GLASS SHADER (0 shaders loaded in Solid / No Blur mode!)
    Loader {
        id: glassLoader
        active: !root.isSolid && !root.useRefract && root.width > 1 && root.height > 1
        anchors.fill: parent
        z: -1

        sourceComponent: ShaderEffect {
            anchors.fill: parent

            property color uFillColor: root.resolvedFill
            property color uAccentColor: Qt.rgba(root.accentColor.r, root.accentColor.g, root.accentColor.b, root.active ? 0.85 : 0.0)
            property color uTertiaryColor: Theme.tertiary
            property vector4d uRadii: root.borderless ? Qt.vector4d(0, 0, 0, 0) : root.cornerRadii
            property vector2d uSize: Qt.vector2d(width, height)
            property vector2d uMouse: Qt.vector2d(root.sharedMousePos.x, root.sharedMousePos.y)
            property vector2d uRipplePos: Qt.vector2d(root.ripplePos.x, root.ripplePos.y)
            property real uLiquid: root.liquidAmount
            property real uRim: ShellState.glassRim
            property real uHover: root.hoverProgress
            property real uRippleProgress: root.rippleProgress
            property real uIsDark: Theme.isDark ? 1.0 : 0.0
            property real uFlat: (root.flat || root.borderless) ? 1.0 : 0.0

            fragmentShader: Qt.resolvedUrl("../shaders/vitrum_glass.frag.qsb")
        }
    }

    HoverHandler {
        id: hoverArea
        enabled: root.interactive
        onPointChanged: {
            if (hovered) {
                root.sharedMousePos = point.position;
            }
        }
    }

    // Non-blocking passive press observer for interactive Caustic Click Ripple (never steals clicks!)
    PointHandler {
        id: rippleTap
        enabled: root.interactive
        acceptedButtons: Qt.LeftButton
        grabPermissions: PointerHandler.ApprovesTakeOverByAnything
        onActiveChanged: {
            if (active) {
                root.triggerRipple(point.position.x, point.position.y);
            }
        }
    }
}
