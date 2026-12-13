import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Wayland
import "../services"

PanelWindow {
    id: toastWin

    // Pływający stos powiadomień (prawy górny róg, nie kradnie focusu, nie spycha okien!)
    WlrLayershell.namespace: "quickshell-glass-notifications"
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.keyboardFocus: WlrKeyboardFocus.None
    exclusionMode: ExclusionMode.Ignore

    anchors {
        top: true
        right: true
    }

    margins {
        top: 62
        right: 14
    }

    implicitWidth: 380
    implicitHeight: Math.min(680, toastCol.implicitHeight + 16)
    color: "transparent"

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

                // Pasek odliczania (pauzuje gdy najedziesz myszką!)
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
                    anchors.fill: parent
                    cornerRadius: 22
                    active: false

                    color: toastItem.modelData.isCritical
                        ? Qt.rgba(Theme.errorColor.r, Theme.errorColor.g, Theme.errorColor.b, ShellState.liquidGlass ? 0.24 : 0.28)
                        : Qt.rgba(Theme.surfaceContainer.r, Theme.surfaceContainer.g, Theme.surfaceContainer.b,
                            ShellState.liquidGlass
                                ? (Theme.isDark ? 0.22 : 0.30)
                                : (Theme.isDark ? 0.26 : 0.36))

                    x: toastItem.entered ? 0 : 44
                    opacity: toastItem.entered ? 1.0 : 0.0
                    scale: toastItem.entered ? 1.0 : 0.94

                    Behavior on x { NumberAnimation { duration: 280; easing.type: Easing.OutBack; easing.overshoot: 0.7 } }
                    Behavior on opacity { NumberAnimation { duration: 200 } }
                    Behavior on scale { NumberAnimation { duration: 260; easing.type: Easing.OutBack } }

                    border.color: toastItem.modelData.isCritical
                        ? Qt.rgba(Theme.errorColor.r, Theme.errorColor.g, Theme.errorColor.b, 0.85)
                        : (ShellState.liquidGlass
                            ? Qt.rgba(1, 1, 1, Theme.isDark ? 0.30 : 0.75)
                            : Theme.glassBorder)

                    HoverHandler {
                        id: cardHover
                    }

                    // Prawy klik lub klik w kartę zamyka toast (zachowując go w historii)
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

                            // Ikona / obraz powiadomienia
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

                        // Przyciski akcji wysłane przez aplikację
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

                    // Cienki pasek czasu u dołu karty (zatrzymuje się po najechaniu myszką)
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
