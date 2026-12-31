import QtQuick
import Quickshell.Hyprland
import "../services"

// Kova Expressive Workspaces — 7 Live Visual Styles:
//   bars (Liquid Pills) | dots | lines | numbers | roman | letters | pacman
// 100% pure Qt Quick scene graph — 0 shaders, 0% idle GPU!
Item {
    id: root

    property var targetMonitor: null
    property int count: Math.max(4, Math.min(10, ShellState.barWorkspaceCount || 6))
    signal workspaceHovered(int wsId, real localCenterX)
    signal workspaceExited()
    readonly property string style: ShellState.workspaceStyle || "bars"
    readonly property bool isShapeMode: style === "bars" || style === "dots" || style === "lines" || style === "pacman"
    readonly property bool isRoman: style === "roman"
    readonly property bool isLetters: style === "letters"

    readonly property var romanNumerals: ["I", "II", "III", "IV", "V", "VI", "VII", "VIII", "IX", "X"]
    readonly property var letterLabels:  ["A", "B", "C", "D", "E", "F", "G", "H", "I", "J"]

    readonly property int slotW: 24
    readonly property int slotH: 22
    readonly property int slotGap: 5
    readonly property int stride: slotW + slotGap
    readonly property int pillPadX: 3
    readonly property int pillRadius: Theme.cornerProfile === "sharp" ? Theme.rSm : Math.round(slotH / 2)

    implicitWidth: isShapeMode
        ? (shapeRow.implicitWidth + 8)
        : Math.max(slotW, count * stride - slotGap + pillPadX * 2)
    implicitHeight: slotH

    readonly property int activeWsId: targetMonitor?.activeWorkspace?.id ?? (Hyprland.focusedMonitor?.activeWorkspace?.id ?? 1)
    readonly property int activeIdx: Math.max(0, Math.min(count - 1, activeWsId - 1))
    readonly property bool activeInRange: activeWsId >= 1 && activeWsId <= count
    property int prevWsId: 1
    property bool movingLeft: false

    onActiveWsIdChanged: {
        if (activeWsId !== prevWsId) {
            movingLeft = activeWsId < prevWsId;
            prevWsId = activeWsId;
        }
    }

    function isWsOccupied(wsId) {
        const list = Hyprland.workspaces ? Hyprland.workspaces.values : [];
        for (let i = 0; i < list.length; i++) {
            if (list[i].id === wsId) return true;
        }
        return false;
    }

    // =========================================================================
    // MODE A: SHAPE & SYMBOL WORKSPACES (Liquid Pills | Dots | Lines | Pac-Man)
    // =========================================================================
    Row {
        id: shapeRow
        visible: root.isShapeMode
        anchors.centerIn: parent
        spacing: root.style === "lines" ? 5 : 6

        Repeater {
            model: root.count

            Item {
                id: barSlot
                required property int index
                readonly property int wsId: index + 1
                readonly property bool isActive: root.activeWsId === wsId
                readonly property bool isOccupied: root.isWsOccupied(wsId)

                readonly property int pillW: {
                    if (root.style === "dots") return isActive ? 12 : (isOccupied ? 8 : (barMouse.containsMouse ? 9 : 6));
                    if (root.style === "lines") return isActive ? 26 : (isOccupied ? 14 : (barMouse.containsMouse ? 12 : 8));
                    if (root.style === "pacman") return isActive ? 18 : 10;
                    return isActive ? 30 : (isOccupied ? 14 : (barMouse.containsMouse ? 12 : 7));
                }
                readonly property int pillH: {
                    if (root.style === "dots") return pillW;
                    if (root.style === "lines") return isActive ? 4 : 3;
                    if (root.style === "pacman") return isActive ? 18 : (isOccupied ? 7 : 5);
                    return isActive ? 10 : (isOccupied ? 8 : 7);
                }

                width: Math.max(root.style === "dots" ? 13 : 14, pillW)
                height: root.slotH
                Behavior on width { NumberAnimation { duration: ShellState.animMs(175); easing.type: Easing.OutExpo } }

                // Standard geometric pill / dot / line
                Rectangle {
                    visible: !(root.style === "pacman" && barSlot.isActive)
                    anchors.centerIn: parent
                    width: root.style === "pacman" ? (barSlot.isOccupied ? 7 : 5) : barSlot.pillW
                    height: root.style === "pacman" ? width : barSlot.pillH
                    radius: (root.style === "dots" || root.style === "pacman")
                        ? Math.round(width / 2)
                        : (Theme.cornerProfile === "sharp" ? 1 : Math.round(height / 2))
                    color: barSlot.isActive
                        ? Theme.primary
                        : (barSlot.isOccupied
                            ? (barMouse.containsMouse ? Theme.primary : (root.style === "pacman" ? Theme.tertiary : Theme.fgSurfaceVariant))
                            : (barMouse.containsMouse ? Theme.fgSurfaceVariant : Theme.outlineVariant))
                    opacity: barSlot.isActive ? 1.0 : (barSlot.isOccupied ? 0.78 : 0.45)

                    Behavior on width { NumberAnimation { duration: ShellState.animMs(175); easing.type: Easing.OutExpo } }
                    Behavior on height { NumberAnimation { duration: ShellState.animMs(140); easing.type: Easing.OutCubic } }
                    Behavior on color { ColorAnimation { duration: ShellState.animMs(130) } }
                    Behavior on opacity { NumberAnimation { duration: ShellState.animMs(130) } }
                }

                // Active Pac-Man Nerd Font glyph (faces travel direction!)
                Text {
                    visible: root.style === "pacman" && barSlot.isActive
                    anchors.centerIn: parent
                    text: "󰮯"
                    font.family: Theme.fontIcon
                    font.pixelSize: 15
                    color: Theme.primary
                    transform: Scale {
                        origin.x: 7.5
                        xScale: root.movingLeft ? -1 : 1
                    }
                }

                MouseArea {
                    id: barMouse
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onEntered: if (barSlot.isOccupied) root.workspaceHovered(barSlot.wsId, barSlot.x + barSlot.width * 0.5)
                    onExited: root.workspaceExited()
                    onClicked: {
                        root.workspaceExited();
                        Hyprland.dispatch("hl.dsp.focus({ workspace = " + barSlot.wsId + " })");
                    }
                }
            }
        }
    }

    // =========================================================================
    // MODE B: ELASTIC SLIDING NUMBERS / ROMAN / LETTERS
    // =========================================================================
    Item {
        visible: !root.isShapeMode
        anchors.fill: parent

        property real pillLeft: root.pillPadX + root.activeIdx * root.stride - 2
        property real pillRight: root.pillPadX + root.activeIdx * root.stride + root.slotW + 2
        property int lastIdx: root.activeIdx
        property bool initialized: false

        id: numHost

        Component.onCompleted: {
            pillLeft = root.pillPadX + root.activeIdx * root.stride - 2;
            pillRight = root.pillPadX + root.activeIdx * root.stride + root.slotW + 2;
            lastIdx = root.activeIdx;
            initialized = true;
        }

        Connections {
            target: root
            function onActiveIdxChanged() {
                if (root.isShapeMode) return;
                const targetL = root.pillPadX + root.activeIdx * root.stride - 2;
                const targetR = root.pillPadX + root.activeIdx * root.stride + root.slotW + 2;
                if (!numHost.initialized || ShellState.animScale <= 0.001) {
                    leftAnim.stop();
                    rightAnim.stop();
                    numHost.pillLeft = targetL;
                    numHost.pillRight = targetR;
                    numHost.lastIdx = root.activeIdx;
                    return;
                }
                const goingRight = root.activeIdx >= numHost.lastIdx;
                numHost.lastIdx = root.activeIdx;

                leftAnim.stop();
                rightAnim.stop();
                if (goingRight) {
                    rightAnim.duration = ShellState.animMs(125);
                    rightAnim.easing.type = Easing.OutExpo;
                    rightAnim.easing.overshoot = 0.0;
                    leftAnim.duration = ShellState.animMs(215);
                    leftAnim.easing.type = Easing.OutBack;
                    leftAnim.easing.overshoot = 0.30;
                } else {
                    leftAnim.duration = ShellState.animMs(125);
                    leftAnim.easing.type = Easing.OutExpo;
                    leftAnim.easing.overshoot = 0.0;
                    rightAnim.duration = ShellState.animMs(215);
                    rightAnim.easing.type = Easing.OutBack;
                    rightAnim.easing.overshoot = 0.30;
                }
                leftAnim.to = targetL;
                rightAnim.to = targetR;
                leftAnim.start();
                rightAnim.start();
            }
        }

        NumberAnimation { id: leftAnim;  target: numHost; property: "pillLeft" }
        NumberAnimation { id: rightAnim; target: numHost; property: "pillRight" }

        Repeater {
            model: root.count
            Rectangle {
                required property int index
                readonly property int wsId: index + 1
                readonly property bool isActive: root.activeWsId === wsId
                readonly property bool isOccupied: root.isWsOccupied(wsId)

                x: root.pillPadX + index * root.stride
                y: 0
                width: root.slotW
                height: root.slotH
                radius: root.pillRadius
                color: isOccupied && !isActive ? Theme.tonalMid : "transparent"
                Behavior on color { ColorAnimation { duration: ShellState.animMs(120) } }
            }
        }

        Rectangle {
            visible: root.activeInRange
            x: Math.min(numHost.pillLeft, numHost.pillRight)
            y: 0
            width: Math.max(root.slotW + 4, Math.abs(numHost.pillRight - numHost.pillLeft))
            height: root.slotH
            radius: root.pillRadius
            color: Theme.primary
        }

        Repeater {
            model: root.count
            Item {
                id: wsSlot
                required property int index
                readonly property int wsId: index + 1
                readonly property bool isActive: root.activeWsId === wsId
                readonly property bool isOccupied: root.isWsOccupied(wsId)

                x: root.pillPadX + index * root.stride
                y: 0
                width: root.slotW
                height: root.slotH

                Rectangle {
                    anchors.fill: parent
                    radius: root.pillRadius
                    color: (!wsSlot.isActive && wsMouse.containsMouse) ? Theme.tonalHover : "transparent"
                    Behavior on color { ColorAnimation { duration: ShellState.animMs(100) } }
                }

                Text {
                    anchors.centerIn: parent
                    text: root.isRoman
                        ? (root.romanNumerals[wsSlot.index] || String(wsSlot.wsId))
                        : (root.isLetters ? (root.letterLabels[wsSlot.index] || String(wsSlot.wsId)) : String(wsSlot.wsId))
                    font.family: Theme.fontMono
                    font.pixelSize: root.isRoman ? 10 : 11
                    font.bold: wsSlot.isActive
                    color: wsSlot.isActive
                        ? Theme.fgPrimary
                        : (wsSlot.isOccupied ? Theme.fgSurface : Theme.fgSurfaceVariant)
                    scale: wsMouse.pressed ? 0.86 : (wsSlot.isActive ? 1.04 : (wsMouse.containsMouse ? 1.08 : 1.0))
                    Behavior on scale { NumberAnimation { duration: ShellState.animMs(120); easing.type: Easing.OutCubic } }
                    Behavior on color { ColorAnimation { duration: ShellState.animMs(115) } }
                }

                MouseArea {
                    id: wsMouse
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onEntered: if (wsSlot.isOccupied) root.workspaceHovered(wsSlot.wsId, wsSlot.x + wsSlot.width * 0.5)
                    onExited: root.workspaceExited()
                    onClicked: {
                        root.workspaceExited();
                        Hyprland.dispatch("hl.dsp.focus({ workspace = " + wsSlot.wsId + " })");
                    }
                }
            }
        }
    }
}
