import QtQuick
import "../services"

// Płynna kapsuła Liquid Glass z fizyką 2-osiowej sprężyny (styl Apple Dynamic Island 240Hz):
// Startuje co do piksela z wymiarów pigułki na pasku i organicznie rozlewa się w kartę
// (szerokość wyprzedza lekko wysokość z delikatnym sprężystym odbiciem + świetlny refleks po szkle).
Rectangle {
    id: root

    property bool expanded: false
    property real startWidth: 224
    property real startHeight: 42
    property real targetWidth: 452
    property real targetHeight: 256
    property real startRadius: 21
    property real targetRadius: 26

    readonly property bool isLiquid: ShellState.liquidGlass
    readonly property real fillAlpha: isLiquid
        ? (Theme.isDark ? 0.26 : 0.34)
        : (Theme.isDark ? 0.30 : 0.40)

    // Wartość 0..1 dla płynnego wjazdu zawartości
    property real contentProgress: expanded ? 1.0 : 0.0
    Behavior on contentProgress {
        NumberAnimation {
            duration: root.expanded ? 280 : 140
            easing.type: root.expanded ? Easing.OutCubic : Easing.InQuad
        }
    }

    // Dwie sprzężone osie z nieco innymi czasami — daje prawdziwy efekt żywej kropli szkła!
    width: expanded ? targetWidth : startWidth
    height: expanded ? targetHeight : startHeight
    radius: expanded ? targetRadius : startRadius
    clip: true

    Behavior on width {
        NumberAnimation {
            duration: root.expanded ? 340 : 210
            easing.type: root.expanded ? Easing.OutBack : Easing.OutQuint
            easing.overshoot: 0.55
        }
    }

    Behavior on height {
        NumberAnimation {
            duration: root.expanded ? 400 : 220
            easing.type: root.expanded ? Easing.OutBack : Easing.OutQuint
            easing.overshoot: 0.72
        }
    }

    Behavior on radius {
        NumberAnimation {
            duration: root.expanded ? 340 : 210
            easing.type: Easing.OutCubic
        }
    }

    color: Qt.rgba(Theme.surfaceContainer.r, Theme.surfaceContainer.g, Theme.surfaceContainer.b, fillAlpha)
    border.width: isLiquid ? 1.5 : 1.0
    border.color: isLiquid
        ? Qt.rgba(1, 1, 1, Theme.isDark ? 0.34 : 0.80)
        : Qt.rgba(Theme.outlineVariant.r, Theme.outlineVariant.g, Theme.outlineVariant.b, 0.50)

    Behavior on color { ColorAnimation { duration: 220 } }
    Behavior on border.color { ColorAnimation { duration: 220 } }

    // Stały optyczny połysk krawędzi szkła (specular rim)
    Rectangle {
        anchors.fill: parent
        radius: root.radius
        visible: root.isLiquid

        gradient: Gradient {
            GradientStop { position: 0.0;  color: Qt.rgba(1, 1, 1, Theme.isDark ? 0.22 : 0.52) }
            GradientStop { position: 0.22; color: Qt.rgba(1, 1, 1, 0.03) }
            GradientStop { position: 0.84; color: "transparent" }
            GradientStop { position: 1.0;  color: Qt.rgba(Theme.primary.r, Theme.primary.g, Theme.primary.b, 0.14) }
        }
    }

    // Przelatujący refleks światła podczas otwierania (efekt załamania Liquid Glass!)
    Rectangle {
        id: lightSweep
        visible: root.isLiquid
        width: parent.width * 0.65
        height: parent.height * 1.4
        anchors.verticalCenter: parent.verticalCenter
        rotation: 18
        x: root.expanded ? parent.width * 1.15 : -width * 1.2
        opacity: root.expanded ? 0.0 : 0.0

        gradient: Gradient {
            orientation: Gradient.Horizontal
            GradientStop { position: 0.0; color: "transparent" }
            GradientStop { position: 0.5; color: Qt.rgba(1, 1, 1, Theme.isDark ? 0.18 : 0.40) }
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
                duration: 460
                easing.type: Easing.OutCubic
            }
            SequentialAnimation {
                NumberAnimation { target: lightSweep; property: "opacity"; from: 0.0; to: 1.0; duration: 140 }
                NumberAnimation { target: lightSweep; property: "opacity"; from: 1.0; to: 0.0; duration: 320 }
            }
        }
    }
}
