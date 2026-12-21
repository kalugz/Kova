import QtQuick
import "../services"

// Kova Snappy Morphing Drawer / Card Surface (ZERO shaders, ZERO Liquid Glass)
// Supports seamless 4-edge concave bar docking ("top" | "bottom" | "left" | "right")
// and floating M3 cards with crisp OutExpo 240Hz motion.
Rectangle {
    id: root

    property bool expanded: false
    property real startWidth: 224
    property real startHeight: 42
    property real targetWidth: 452
    property real targetHeight: 256
    property real startRadius: Theme.rLg
    property real targetRadius: Theme.rXl
    property bool crownMode: false
    property bool forceCrown: false
    property string crownEdge: "top"  // "top" | "bottom" | "left" | "right"
    property bool crownFlipY: false
    property real crownWingR: 18
    property bool crownAttachStart: false
    property bool crownAttachEnd: false
    property bool crownAttachLeft: false
    property bool crownAttachRight: false

    // Retained compatibility properties
    property var backdrop: null
    property Item coordRoot: null
    property real rootScreenX: 0
    property real rootScreenY: 0
    property real screenX: 0
    property real screenY: 0

    readonly property bool isSolid: Theme.isSolid
    readonly property bool effectiveCrown: crownMode && (forceCrown || ShellState.popupStyle !== "floating")
    readonly property point resolvedScreenPos: Qt.point(screenX, screenY)

    // 0..1 progress value for crisp content reveal
    property real contentProgress: expanded ? 1.0 : 0.0
    Behavior on contentProgress {
        NumberAnimation {
            duration: ShellState.animMs(root.expanded ? 175 : 95)
            easing.type: root.expanded ? Easing.OutCubic : Easing.InQuad
        }
    }

    width: expanded ? targetWidth : startWidth
    height: expanded ? targetHeight : startHeight
    radius: expanded ? targetRadius : startRadius
    clip: !effectiveCrown
    color: effectiveCrown ? "transparent" : resolvedFill
    border.width: 0

    Behavior on width {
        NumberAnimation {
            duration: ShellState.animMs(root.expanded ? 215 : 135)
            easing.type: Easing.OutExpo
        }
    }

    Behavior on height {
        NumberAnimation {
            duration: ShellState.animMs(root.expanded ? 230 : 145)
            easing.type: Easing.OutExpo
        }
    }

    Behavior on radius {
        NumberAnimation {
            duration: ShellState.animMs(root.expanded ? 190 : 130)
            easing.type: Easing.OutCubic
        }
    }

    property color resolvedFill: Theme.panelBg
    Behavior on resolvedFill { ColorAnimation { duration: ShellState.animMs(130) } }

    // Concave inverted-fillet sculpted drawer (4-edge pure 2D Canvas, zero hairline seam)
    CrownSurface {
        visible: root.effectiveCrown
        anchors.fill: parent
        z: -1
        attachEdge: root.crownEdge
        flipY: root.crownFlipY
        wingRadius: root.crownWingR
        outerRadius: root.radius
        attachStart: root.crownAttachStart
        attachEnd: root.crownAttachEnd
        attachLeft: root.crownAttachLeft
        attachRight: root.crownAttachRight
        interactive: false
    }
}
