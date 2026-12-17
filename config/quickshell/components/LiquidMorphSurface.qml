import QtQuick
import "../services"

// Morphing Liquid Glass capsule with 2-axis spring physics + dual Qt6 GLSL Optical Shaders:
// - With a VitrumBackdrop in Vitrum Glass ("prism") mode: true Snell's Law refraction of the live
//   wallpaper + windows behind the morphing card, recalculating the curved bezel cleanly at 240Hz!
// - Otherwise: analytical SDF Fresnel bevel over Hyprland's blur.
Rectangle {
    id: root

    property bool expanded: false
    property real startWidth: 224
    property real startHeight: 42
    property real targetWidth: 452
    property real targetHeight: 256
    property real startRadius: 21
    property real targetRadius: 26

    // Optional true-optical refraction backdrop binding
    property var backdrop: null
    property Item coordRoot: null
    property real rootScreenX: 0
    property real rootScreenY: 0
    property real screenX: 0
    property real screenY: 0

    readonly property bool isSolid: ShellState.glassMode === "solid"
    readonly property bool isLiquid: ShellState.glassMode === "prism" || ShellState.glassMode === "optical"
    readonly property bool useRefract: ShellState.glassMode === "prism"
        && backdrop !== null
        && backdrop.ready

    readonly property real fillAlpha: isSolid
        ? 0.98
        : (isLiquid
            ? (Theme.isDark ? Math.max(0.32, ShellState.glassTint + 0.12) : Math.max(0.38, ShellState.glassTint + 0.16))
            : (Theme.isDark ? Math.max(0.35, ShellState.glassTint + 0.14) : Math.max(0.45, ShellState.glassTint + 0.20)))

    // Reactive monitor-local position (tracks spring-morphing center/right anchors smoothly!)
    readonly property point resolvedScreenPos: {
        if (!coordRoot) return Qt.point(screenX, screenY);
        const _dep = root.x + root.y + root.width + root.height
            + (root.parent ? (root.parent.x + root.parent.y + root.parent.width + root.parent.height) : 0);
        void _dep;
        const pt = root.mapToItem(coordRoot, 0, 0);
        return Qt.point(rootScreenX + pt.x, rootScreenY + pt.y);
    }

    // 0..1 progress value for smooth content reveal
    property real contentProgress: expanded ? 1.0 : 0.0
    Behavior on contentProgress {
        NumberAnimation {
            duration: ShellState.animMs(root.expanded ? 260 : 130)
            easing.type: root.expanded ? Easing.OutExpo : Easing.InQuad
        }
    }

    width: expanded ? targetWidth : startWidth
    height: expanded ? targetHeight : startHeight
    radius: expanded ? targetRadius : startRadius
    clip: true
    color: isSolid ? resolvedFill : "transparent"
    border.width: isSolid ? 1 : 0
    border.color: Qt.rgba(Theme.glassBorder.r, Theme.glassBorder.g, Theme.glassBorder.b, Theme.isDark ? 0.55 : 0.78)

    Behavior on width {
        NumberAnimation {
            duration: ShellState.animMs(root.expanded ? 320 : 195)
            easing.type: root.expanded ? Easing.OutBack : Easing.OutExpo
            easing.overshoot: 0.45
        }
    }

    Behavior on height {
        NumberAnimation {
            duration: ShellState.animMs(root.expanded ? 370 : 210)
            easing.type: root.expanded ? Easing.OutBack : Easing.OutExpo
            easing.overshoot: 0.62
        }
    }

    Behavior on radius {
        NumberAnimation {
            duration: ShellState.animMs(root.expanded ? 320 : 195)
            easing.type: Easing.OutExpo
        }
    }

    property color resolvedFill: Qt.rgba(Theme.surfaceContainer.r, Theme.surfaceContainer.g, Theme.surfaceContainer.b, fillAlpha)
    Behavior on resolvedFill { ColorAnimation { duration: ShellState.animMs(200) } }

    readonly property color refractTint: {
        const c = Theme.isDark ? Theme.surfaceContainer : Qt.rgba(1, 1, 1, 1);
        const alpha = Math.max(0.06, Math.min(0.62, ShellState.glassTint + (Theme.isDark ? -0.02 : 0.04)));
        return Qt.rgba(c.r, c.g, c.b, alpha);
    }

    property real liquidAmount: isLiquid ? 1.0 : 0.0
    Behavior on liquidAmount { NumberAnimation { duration: ShellState.animMs(240); easing.type: Easing.OutCubic } }

    property real hoverProgress: morphHover.hovered ? 1.0 : 0.0
    Behavior on hoverProgress { NumberAnimation { duration: ShellState.animMs(220); easing.type: Easing.OutCubic } }

    property point sharedMousePos: Qt.point(width * 0.5, height * 0.5)

    // 1. TRUE OPTICAL SNELL REFRACTION SHADER (when VitrumBackdrop is supplied in prism mode)
    ShaderEffect {
        id: morphRefractShader
        anchors.fill: parent
        z: -1
        visible: root.useRefract && root.width > 1 && root.height > 1

        property variant uBackdrop: root.backdrop ? root.backdrop.texture : null
        property color uTintColor: root.refractTint
        property color uAccentColor: Qt.rgba(Theme.primary.r, Theme.primary.g, Theme.primary.b, 0.0)
        property vector4d uRadii: Qt.vector4d(root.radius, root.radius, root.radius, root.radius)
        property vector4d uAttached: Qt.vector4d(0, 0, 0, 0)
        property vector2d uItemSize: Qt.vector2d(width, height)
        property vector2d uGlassSize: Qt.vector2d(width, height)
        property vector2d uSrcSize: root.backdrop
            ? Qt.vector2d(root.backdrop.srcSize.width, root.backdrop.srcSize.height)
            : Qt.vector2d(1920, 1080)
        property vector2d uSrcOrigin: root.backdrop
            ? Qt.vector2d(root.resolvedScreenPos.x - root.backdrop.clampedX,
                          root.resolvedScreenPos.y - root.backdrop.clampedY)
            : Qt.vector2d(0, 0)
        property vector2d uMouse: Qt.vector2d(root.sharedMousePos.x, root.sharedMousePos.y)
        property vector2d uRipplePos: Qt.vector2d(width * 0.5, height * 0.5)
        property real uPad: 0.0
        property real uBezel: Math.min(Math.min(width, height) * 0.40, Math.max(14, ShellState.bulb * 1.32))
        property real uThickness: Math.max(0, ShellState.refraction) * 1.68
        property real uDispersion: ShellState.glassDispersion * 0.26
        property real uBlurPx: Math.max(0.65, ShellState.blurSize * 0.78)
        property real uMagnify: Math.min(0.07, Math.max(0.0, ShellState.refraction * 0.0030))
        property real uRim: ShellState.glassRim * (Theme.isDark ? 1.12 : 1.16)
        property real uVibrancy: ShellState.glassVibrancy
        property real uCornerRim: ShellState.glassCornerRim ? 1.0 : 0.0
        property real uHover: root.hoverProgress * 0.65
        property real uRippleProgress: 0.0
        property real uIsDark: Theme.isDark ? 1.0 : 0.0
        property real uShadow: 0.0
        property real uGrain: 0.016

        fragmentShader: Qt.resolvedUrl("../shaders/vitrum_refract.frag.qsb")
    }

    // 2. FALLBACK FRESNEL SHADER (disabled in Solid / No Blur mode — 0 GPU shader cost!)
    ShaderEffect {
        id: morphShader
        anchors.fill: parent
        z: -1
        visible: !root.isSolid && !root.useRefract && root.width > 1 && root.height > 1

        property color uFillColor: root.resolvedFill
        property color uAccentColor: Qt.rgba(Theme.primary.r, Theme.primary.g, Theme.primary.b, 0.0)
        property color uTertiaryColor: Theme.tertiary
        property vector4d uRadii: Qt.vector4d(root.radius, root.radius, root.radius, root.radius)
        property vector2d uSize: Qt.vector2d(width, height)
        property vector2d uMouse: Qt.vector2d(root.sharedMousePos.x, root.sharedMousePos.y)
        property vector2d uRipplePos: Qt.vector2d(width * 0.5, height * 0.5)
        property real uLiquid: root.liquidAmount
        property real uRim: ShellState.glassRim
        property real uHover: root.hoverProgress * 0.72
        property real uRippleProgress: 0.0
        property real uIsDark: Theme.isDark ? 1.0 : 0.0
        property real uFlat: 0.0

        fragmentShader: Qt.resolvedUrl("../shaders/vitrum_glass.frag.qsb")
    }

    HoverHandler {
        id: morphHover
        enabled: root.expanded
        onPointChanged: {
            if (hovered) {
                root.sharedMousePos = point.position;
            }
        }
    }

    // Passing light sweep during expansion (Liquid Glass specular refraction glint)
    Rectangle {
        id: lightSweep
        visible: root.isLiquid
        width: parent.width * 0.62
        height: parent.height * 1.4
        anchors.verticalCenter: parent.verticalCenter
        rotation: 18
        x: root.expanded ? parent.width * 1.15 : -width * 1.2
        opacity: 0.0

        gradient: Gradient {
            orientation: Gradient.Horizontal
            GradientStop { position: 0.0; color: "transparent" }
            GradientStop { position: 0.5; color: Qt.rgba(1, 1, 1, Theme.isDark ? 0.16 : 0.36) }
            GradientStop { position: 1.0; color: "transparent" }
        }

        Connections {
            target: root
            function onExpandedChanged() {
                if (root.expanded && root.isLiquid) {
                    sweepAnim.restart();
                }
            }
        }

        ParallelAnimation {
            id: sweepAnim
            NumberAnimation {
                target: lightSweep
                property: "x"
                from: -lightSweep.width
                to: root.targetWidth + 40
                duration: ShellState.animMs(440)
                easing.type: Easing.OutExpo
            }
            SequentialAnimation {
                NumberAnimation { target: lightSweep; property: "opacity"; from: 0.0; to: 1.0; duration: ShellState.animMs(130) }
                NumberAnimation { target: lightSweep; property: "opacity"; from: 1.0; to: 0.0; duration: ShellState.animMs(300) }
            }
        }
    }
}
