pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

QtObject {
    id: root

    // Material You colors (auto-reloaded from colors.json after each Matugen run)
    readonly property string mode: adapter.mode
    readonly property bool isDark: adapter.mode !== "light"

    readonly property color primary: adapter.primary
    readonly property color fgPrimary: adapter.fgPrimary
    readonly property color primaryContainer: adapter.primaryContainer
    readonly property color fgPrimaryContainer: adapter.fgPrimaryContainer
    readonly property color secondary: adapter.secondary
    readonly property color fgSecondary: adapter.fgSecondary
    readonly property color secondaryContainer: adapter.secondaryContainer
    readonly property color fgSecondaryContainer: adapter.fgSecondaryContainer
    readonly property color tertiary: adapter.tertiary
    readonly property color fgTertiary: adapter.fgTertiary
    readonly property color surface: adapter.surface
    readonly property color surfaceContainer: adapter.surfaceContainer
    readonly property color surfaceContainerHigh: adapter.surfaceContainerHigh
    readonly property color surfaceContainerLow: Qt.rgba(
        (surface.r + surfaceContainer.r) * 0.5,
        (surface.g + surfaceContainer.g) * 0.5,
        (surface.b + surfaceContainer.b) * 0.5,
        1.0
    )
    readonly property color surfaceContainerHighest: isDark
        ? Qt.lighter(surfaceContainerHigh, 1.18)
        : Qt.darker(surfaceContainerHigh, 1.06)
    readonly property color fgSurface: adapter.fgSurface
    readonly property color fgSurfaceVariant: adapter.fgSurfaceVariant
    readonly property color outline: adapter.outline
    readonly property color outlineVariant: adapter.outlineVariant
    readonly property color errorColor: adapter.errorColor

    // Liquid Glass tokens (tuned for dark and light modes)
    readonly property real glassAlpha: isDark ? 0.52 : 0.62
    readonly property color glassFill: Qt.rgba(surfaceContainer.r, surfaceContainer.g, surfaceContainer.b, glassAlpha)
    readonly property color glassFillHover: Qt.rgba(surfaceContainerHigh.r, surfaceContainerHigh.g, surfaceContainerHigh.b, glassAlpha + 0.14)
    readonly property color glassBorder: isDark ? Qt.rgba(1, 1, 1, 0.16) : Qt.rgba(1, 1, 1, 0.55)
    readonly property color glassHighlight: isDark ? Qt.rgba(1, 1, 1, 0.22) : Qt.rgba(1, 1, 1, 0.75)

    // Typography
    readonly property string fontUi: "Inter"
    readonly property string fontMono: "JetBrainsMono Nerd Font"
    readonly property string fontIcon: "JetBrainsMono Nerd Font"

    property FileView colorsFile: FileView {
        id: fileView
        path: Qt.resolvedUrl("../colors.json")
        watchChanges: true
        onFileChanged: reload()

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
