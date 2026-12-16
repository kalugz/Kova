import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Wayland
import "../services"

PanelWindow {
    id: toastWin

    // Floating notification stack (top-right, never steals focus, ignores exclusion)
    WlrLayershell.namespace: "quickshell-glass-notifications"
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.keyboardFocus: WlrKeyboardFocus.None
    exclusionMode: ExclusionMode.Ignore

    anchors {
        top: true
        right: true
    }

    readonly property int vertW: Math.max(44, Math.min(56, (ShellState.barHeight || 42) + 4))
    readonly property int toastMarginTop: ShellState.barPosition === "top" ? (ShellState.barHeight + (ShellState.barStyle === "attached" ? 12 : 20)) : 14
    readonly property int toastMarginRight: ShellState.barPosition === "right" ? (vertW + (ShellState.barStyle === "attached" ? 10 : 20)) : 14
    margins {
        top: toastMarginTop
        right: toastMarginRight
    }

    implicitWidth: 380
    implicitHeight: Math.min(680, toastCol.implicitHeight + 16)
    color: "transparent"

    readonly property real winScreenX: (screen ? screen.width : 1920) - toastMarginRight - toastWin.width
    readonly property real winScreenY: toastMarginTop

    VitrumBackdrop {
        id: toastBackdrop
        screen: toastWin.screen
        active: NotificationService.popups.length > 0
        captureWindows: true
        refreshMs: 420
        regionX: toastWin.winScreenX - 40
        regionY: toastWin.winScreenY - 40
        regionW: toastWin.width + 80
        regionH: Math.max(220, toastWin.height + 80)
    }

    Item {
        id: toastCoordRoot
        anchors.fill: parent
        visible: false
    }

    ColumnLayout {
        id: toastCol
        anchors.top: parent.top
        anchors.right: parent.right
        width: 368
        spacing: 10

        Repeater {
            model: NotificationService.popups

            delegate: Item {
                id: toastItem
                required property var modelData

                Layout.fillWidth: true
                implicitHeight: cardCol.implicitHeight + 30

                property bool entered: false
                property bool hovered: cardHover.hovered
                property real timeLeft: 1.0

                Component.onCompleted: {
                    Qt.callLater(() => { entered = true; });
                }

                // Countdown progress bar (pauses while hovered)
                NumberAnimation {
                    id: expireAnim
                    target: toastItem
                    property: "timeLeft"
                    from: 1.0
                    to: 0.0
                    duration: toastItem.modelData.timeoutMs
                    running: true
                    paused: toastItem.hovered
                    onFinished: NotificationService.dismissPopup(toastItem.modelData.uid)
                }

                GlassPill {
                    id: card
                    backdrop: toastBackdrop
                    coordRoot: toastCoordRoot
                    rootScreenX: toastWin.winScreenX
                    rootScreenY: toastWin.winScreenY
                    dropShadow: true
                    shadowPad: 8
                    anchors.fill: parent
                    cornerRadius: 22
                    active: toastItem.modelData.isCritical
                    accentColor: toastItem.modelData.isCritical ? Theme.errorColor : Theme.primary
                    customFill: toastItem.modelData.isCritical
                        ? Qt.rgba(Theme.errorColor.r, Theme.errorColor.g, Theme.errorColor.b, ShellState.liquidGlass ? 0.24 : 0.28)
                        : "transparent"

                    x: toastItem.entered ? 0 : 44
                    opacity: toastItem.entered ? 1.0 : 0.0
                    scale: toastItem.entered ? 1.0 : 0.94

                    Behavior on x { NumberAnimation { duration: ShellState.animMs(270); easing.type: Easing.OutBack; easing.overshoot: 0.65 } }
                    Behavior on opacity { NumberAnimation { duration: ShellState.animMs(180); easing.type: Easing.OutCubic } }
                    Behavior on scale { NumberAnimation { duration: ShellState.animMs(250); easing.type: Easing.OutBack; easing.overshoot: 0.6 } }

                    HoverHandler {
                        id: cardHover
                    }

                    // Left or right click dismisses the toast while keeping it in history
                    MouseArea {
                        anchors.fill: parent
                        acceptedButtons: Qt.LeftButton | Qt.RightButton
                        cursorShape: Qt.PointingHandCursor
                        onClicked: NotificationService.dismissPopup(toastItem.modelData.uid)
                    }

                    ColumnLayout {
                        id: cardCol
                        anchors.left: parent.left
                        anchors.right: parent.right
                        anchors.top: parent.top
                        anchors.leftMargin: 15
                        anchors.rightMargin: 15
                        anchors.topMargin: 13
                        spacing: 8

                        RowLayout {
                            Layout.fillWidth: true
                            spacing: 11

                            // Notification icon / image
                            Item {
                                implicitWidth: 38
                                implicitHeight: 38
                                Layout.alignment: Qt.AlignTop

                                readonly property string iconSrc: {
                                    if (toastItem.modelData.image && toastItem.modelData.image.length > 0)
                                        return toastItem.modelData.image;
                                    if (toastItem.modelData.appIcon && toastItem.modelData.appIcon.length > 0)
                                        return Quickshell.iconPath(toastItem.modelData.appIcon, true);
                                    return "";
                                }

                                Rectangle {
                                    anchors.fill: parent
                                    radius: 12
                                    color: toastItem.modelData.isCritical
                                        ? Qt.rgba(Theme.errorColor.r, Theme.errorColor.g, Theme.errorColor.b, 0.22)
                                        : Qt.rgba(Theme.primary.r, Theme.primary.g, Theme.primary.b, 0.18)
                                }

                                RoundedImage {
                                    id: nImg
                                    anchors.fill: parent
                                    anchors.margins: 2
                                    radius: 10
                                    source: parent.iconSrc
                                }

                                Text {
                                    anchors.centerIn: parent
                                    text: toastItem.modelData.isCritical ? "󰀦" : "󰂚"
                                    font.family: Theme.fontIcon
                                    font.pixelSize: 18
                                    color: toastItem.modelData.isCritical ? Theme.errorColor : Theme.primary
                                    visible: nImg.status !== Image.Ready
                                }
                            }

                            ColumnLayout {
                                Layout.fillWidth: true
                                spacing: 2

                                RowLayout {
                                    Layout.fillWidth: true
                                    spacing: 6

                                    Text {
                                        text: toastItem.modelData.appName
                                        font.family: Theme.fontUi
                                        font.pixelSize: 11
                                        font.weight: Font.DemiBold
                                        color: toastItem.modelData.isCritical ? Theme.errorColor : Theme.primary
                                        elide: Text.ElideRight
                                        Layout.fillWidth: true
                                    }

                                    Text {
                                        text: toastItem.modelData.time
                                        font.family: Theme.fontMono
                                        font.pixelSize: 10
                                        color: Theme.fgSurfaceVariant
                                    }

                                    GlassPill {
                                        implicitWidth: 22
                                        implicitHeight: 22
                                        cornerRadius: 11
                                        interactive: true

                                        Text {
                                            anchors.centerIn: parent
                                            text: "󰅖"
                                            font.family: Theme.fontIcon
                                            font.pixelSize: 11
                                            color: Theme.fgSurfaceVariant
                                        }

                                        MouseArea {
                                            anchors.fill: parent
                                            cursorShape: Qt.PointingHandCursor
                                            onClicked: NotificationService.dismissPopup(toastItem.modelData.uid)
                                        }
                                    }
                                }

                                Text {
                                    Layout.fillWidth: true
                                    text: toastItem.modelData.summary
                                    font.family: Theme.fontUi
                                    font.pixelSize: 13
                                    font.weight: Font.Bold
                                    color: Theme.fgSurface
                                    wrapMode: Text.WordWrap
                                    maximumLineCount: 2
                                    elide: Text.ElideRight
                                }

                                Text {
                                    Layout.fillWidth: true
                                    visible: toastItem.modelData.body.length > 0
                                    text: toastItem.modelData.body
                                    font.family: Theme.fontUi
                                    font.pixelSize: 12
                                    color: Theme.fgSurfaceVariant
                                    wrapMode: Text.WordWrap
                                    maximumLineCount: 3
                                    elide: Text.ElideRight
                                }
                            }
                        }

                        // Application action buttons
                        RowLayout {
                            Layout.fillWidth: true
                            spacing: 6
                            visible: toastItem.modelData.actions.length > 0

                            Repeater {
                                model: toastItem.modelData.actions

                                GlassPill {
                                    required property var modelData
                                    Layout.fillWidth: true
                                    implicitHeight: 28
                                    cornerRadius: 14
                                    interactive: true
                                    active: true

                                    Text {
                                        anchors.centerIn: parent
                                        text: parent.modelData.text
                                        font.family: Theme.fontUi
                                        font.pixelSize: 11
                                        font.weight: Font.Medium
                                        color: Theme.fgPrimaryContainer
                                        elide: Text.ElideRight
                                    }

                                    MouseArea {
                                        anchors.fill: parent
                                        cursorShape: Qt.PointingHandCursor
                                        onClicked: NotificationService.invokeAction(toastItem.modelData.uid, parent.modelData)
                                    }
                                }
                            }
                        }
                    }

                    // Thin countdown bar along the bottom edge (pauses on hover)
                    Rectangle {
                        anchors.left: parent.left
                        anchors.right: parent.right
                        anchors.bottom: parent.bottom
                        anchors.leftMargin: 18
                        anchors.rightMargin: 18
                        anchors.bottomMargin: 4
                        height: 2.5
                        radius: 1.5
                        color: Qt.rgba(Theme.fgSurfaceVariant.r, Theme.fgSurfaceVariant.g, Theme.fgSurfaceVariant.b, 0.16)

                        Rectangle {
                            anchors.left: parent.left
                            anchors.top: parent.top
                            anchors.bottom: parent.bottom
                            width: parent.width * toastItem.timeLeft
                            radius: 1.5
                            gradient: Gradient {
                                orientation: Gradient.Horizontal
                                GradientStop { position: 0.0; color: toastItem.modelData.isCritical ? Theme.errorColor : Theme.primary }
                                GradientStop { position: 1.0; color: toastItem.modelData.isCritical ? Theme.errorColor : Theme.tertiary }
                            }
                        }
                    }
                }
            }
        }
    }
}
