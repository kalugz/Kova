import QtQuick
import "../services"

// Kova Pure Tonal Capsule Surface (ZERO shaders, ZERO Liquid Glass, ZERO border soup)
// Renders crisp Material 3 Expressive tonal elevation over native Hyprland Kawase blur (Frosted)
// or opaque architectural matte (Solid).
Rectangle {
    id: root

    property bool interactive: false
    property bool active: false
    property bool flat: false
    property bool borderless: false
    property real cornerRadius: Theme.rLg
    property vector4d cornerRadii: Qt.vector4d(cornerRadius, cornerRadius, cornerRadius, cornerRadius)
    property vector4d edgeAttach: Qt.vector4d(0, 0, 0, 0)
    property color customFill: "transparent"
    property color accentColor: Theme.primary

    // Retained compatibility properties (unused in zero-shader Frosted/Solid engine)
    property var backdrop: null
    property Item coordRoot: null
    property real rootScreenX: 0
    property real rootScreenY: 0
    property real screenX: 0
    property real screenY: 0
    property bool dropShadow: false
    property real shadowPad: 12
    property real refractTintAlpha: -1

    readonly property bool isSolid: Theme.isSolid
    readonly property point resolvedScreenPos: Qt.point(screenX, screenY)

    radius: cornerRadius
    clip: true
    color: resolvedFill
    border.width: (!flat && !borderless && (active || isSolid)) ? 1 : 0
    border.color: active
        ? Qt.rgba(accentColor.r, accentColor.g, accentColor.b, 0.45)
        : Theme.hairline

    property color resolvedFill: {
        if (customFill.a > 0.001) return customFill;
        if (flat) {
            if (active) {
                return Qt.rgba(Theme.primaryContainer.r, Theme.primaryContainer.g, Theme.primaryContainer.b, isSolid ? 0.96 : 0.72);
            }
            if (interactive && hoverArea.hovered) {
                return Theme.tonalHover;
            }
            return "transparent";
        }
        if (active) {
            return Qt.rgba(Theme.primaryContainer.r, Theme.primaryContainer.g, Theme.primaryContainer.b, isSolid ? 0.98 : Math.min(0.92, Theme.surfaceAlpha + 0.10));
        }
        if (interactive && hoverArea.hovered) {
            return Theme.tonalMid;
        }
        return Theme.panelBg;
    }

    Behavior on resolvedFill { ColorAnimation { duration: ShellState.animMs(135); easing.type: Easing.OutCubic } }
    Behavior on radius { NumberAnimation { duration: ShellState.animMs(150); easing.type: Easing.OutCubic } }

    function triggerRipple(rx, ry) {
        if (rippleLayer) rippleLayer.burst(rx, ry);
    }

    StateLayer {
        id: rippleLayer
        visible: root.interactive
        rippleColor: root.active ? Theme.fgPrimaryContainer : Theme.fgSurface
        maxOpacity: Theme.isDark ? 0.18 : 0.14
    }

    HoverHandler {
        id: hoverArea
        enabled: root.interactive
    }
}
