import QtQuick
import "../services"

// Bazowa kapsuła:
// - Liquid Glass ON: krystalicznie przezroczyste szkło (widać refrakcję Hyprlanda!) + mocny refleks krawędzi
// - Liquid Glass OFF: klasyczny Material You Frosted Blur + zwykłe transparency
Rectangle {
    id: root

    property bool interactive: false
    property bool active: false
    property real cornerRadius: 20

    readonly property bool isLiquid: ShellState.liquidGlass
    readonly property real fillAlpha: isLiquid
        ? (Theme.isDark ? 0.22 : 0.30)
        : (Theme.isDark ? 0.28 : 0.38)

    radius: cornerRadius
    clip: true

    color: active
        ? Qt.rgba(Theme.primaryContainer.r, Theme.primaryContainer.g, Theme.primaryContainer.b, isLiquid ? 0.50 : 0.52)
        : (interactive && hoverArea.containsMouse
            ? Qt.rgba(Theme.surfaceContainerHigh.r, Theme.surfaceContainerHigh.g, Theme.surfaceContainerHigh.b, fillAlpha + 0.12)
            : Qt.rgba(Theme.surfaceContainer.r, Theme.surfaceContainer.g, Theme.surfaceContainer.b, fillAlpha))

    border.width: 1
    border.color: active
        ? Qt.rgba(Theme.primary.r, Theme.primary.g, Theme.primary.b, isLiquid ? 0.75 : 0.60)
        : (isLiquid
            ? Qt.rgba(1, 1, 1, Theme.isDark ? 0.28 : 0.65)
            : Qt.rgba(1, 1, 1, Theme.isDark ? 0.12 : 0.38))

    Behavior on color { ColorAnimation { duration: 240; easing.type: Easing.OutCubic } }
    Behavior on border.color { ColorAnimation { duration: 240; easing.type: Easing.OutCubic } }

    // Połysk szkła: mocny w Liquid Glass, delikatny matowy w Frosted Blur
    Rectangle {
        anchors.fill: parent
        radius: root.radius
        opacity: root.isLiquid ? 1.0 : 0.35
        Behavior on opacity { NumberAnimation { duration: 220 } }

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
