import QtQuick
import "../services"

// Base glass capsule:
// - Liquid Glass ON: crystal-clear glass (shows Hyprland acrylic refraction) + crisp specular rim
// - Liquid Glass OFF: classic Material You Frosted Blur + clean transparency
Rectangle {
    id: root

    property bool interactive: false
    property bool active: false
    property bool flat: false
    property real cornerRadius: 20

    readonly property bool isLiquid: ShellState.liquidGlass
    readonly property real fillAlpha: isLiquid
        ? (Theme.isDark ? 0.22 : 0.30)
        : (Theme.isDark ? 0.28 : 0.38)

    radius: cornerRadius
    clip: true

    color: flat
        ? (active
            ? Qt.rgba(Theme.primaryContainer.r, Theme.primaryContainer.g, Theme.primaryContainer.b, 0.50)
            : (interactive && hoverArea.hovered
                ? Qt.rgba(Theme.surfaceContainerHigh.r, Theme.surfaceContainerHigh.g, Theme.surfaceContainerHigh.b, 0.32)
                : "transparent"))
        : (active
            ? Qt.rgba(Theme.primaryContainer.r, Theme.primaryContainer.g, Theme.primaryContainer.b, isLiquid ? 0.50 : 0.52)
            : (interactive && hoverArea.hovered
                ? Qt.rgba(Theme.surfaceContainerHigh.r, Theme.surfaceContainerHigh.g, Theme.surfaceContainerHigh.b, fillAlpha + 0.12)
                : Qt.rgba(Theme.surfaceContainer.r, Theme.surfaceContainer.g, Theme.surfaceContainer.b, fillAlpha)))

    border.width: flat ? 0 : 1
    border.color: active
        ? Qt.rgba(Theme.primary.r, Theme.primary.g, Theme.primary.b, isLiquid ? 0.75 : 0.60)
        : (isLiquid
            ? Qt.rgba(1, 1, 1, Theme.isDark ? 0.28 : 0.65)
            : Qt.rgba(1, 1, 1, Theme.isDark ? 0.12 : 0.38))

    Behavior on color { ColorAnimation { duration: ShellState.animMs(190); easing.type: Easing.OutExpo } }
    Behavior on border.color { ColorAnimation { duration: ShellState.animMs(190); easing.type: Easing.OutExpo } }

    // Specular sheen: prominent in Liquid Glass, subtle matte in Frosted Blur
    Rectangle {
        anchors.fill: parent
        radius: root.radius
        visible: !root.flat
        opacity: root.isLiquid ? 1.0 : 0.35
        Behavior on opacity { NumberAnimation { duration: ShellState.animMs(200) } }

        gradient: Gradient {
            GradientStop { position: 0.0;  color: Qt.rgba(1, 1, 1, Theme.isDark ? 0.22 : 0.50) }
            GradientStop { position: 0.22; color: Qt.rgba(1, 1, 1, 0.02) }
            GradientStop { position: 0.82; color: "transparent" }
            GradientStop { position: 1.0;  color: Qt.rgba(Theme.primary.r, Theme.primary.g, Theme.primary.b, 0.08) }
        }
    }

    HoverHandler {
        id: hoverArea
        enabled: root.interactive
    }
}
