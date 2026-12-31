import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Wayland
import "../services"

PanelWindow {
    id: toastWin

    // Kova Floating Notification Stack — Pure M3 Expressive Tonal (top-right, never steals focus)
    WlrLayershell.namespace: "quickshell-glass-notifications"
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.keyboardFocus: WlrKeyboardFocus.None
    exclusionMode: ExclusionMode.Ignore

    readonly property string posMode: ShellState.notifPosition || "top-right"
    readonly property bool isBottomPos: posMode === "bottom-right" || posMode === "bottom-left"
    readonly property bool isLeftPos:   posMode === "bottom-left"
    readonly property bool isCenterPos: posMode === "top-center"

    anchors {
        top: !isBottomPos
        bottom: isBottomPos
        left: isLeftPos
        right: !isLeftPos && !isCenterPos
    }

    readonly property int vertW: Math.max(44, Math.min(54, (ShellState.barHeight || 42) + 4))
    readonly property int toastMarginTop: ShellState.barPosition === "top" ? (ShellState.barHeight + (ShellState.barStyle === "attached" || ShellState.barStyle === "crown" || ShellState.barStyle === "island" ? 12 : 20)) : 14
    readonly property int toastMarginBottom: ShellState.barPosition === "bottom" ? (ShellState.barHeight + 16) : 14
    readonly property int toastMarginRight: ShellState.barPosition === "right" ? (vertW + (ShellState.barStyle === "attached" || ShellState.barStyle === "crown" ? 10 : 20)) : 14
    readonly property int toastMarginLeft: ShellState.barPosition === "left" ? (vertW + (ShellState.barStyle === "attached" || ShellState.barStyle === "crown" ? 10 : 20)) : 14
    margins {
        top: isBottomPos ? 0 : toastMarginTop
        bottom: isBottomPos ? toastMarginBottom : 0
        right: (!isLeftPos && !isCenterPos) ? toastMarginRight : 0
        left: isLeftPos ? toastMarginLeft : 0
    }

    implicitWidth: 376
    implicitHeight: Math.min(680, toastCol.implicitHeight + 12)
    color: "transparent"

    ColumnLayout {
        id: toastCol
        anchors.top: toastWin.isBottomPos ? undefined : parent.top
        anchors.bottom: toastWin.isBottomPos ? parent.bottom : undefined
        anchors.horizontalCenter: parent.horizontalCenter
        width: 364
        spacing: ShellState.notifCompact ? 6 : 8

        Repeater {
            model: NotificationService.popups

            delegate: Item {
                id: toastItem
                required property var modelData

                Layout.fillWidth: true
                implicitHeight: cardCol.implicitHeight + (ShellState.notifCompact ? 26 : 34)

                property bool entered: false
                property bool hovered: cardHover.hovered
                property real timeLeft: 1.0

                Component.onCompleted: Qt.callLater(() => { entered = true; })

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

                Rectangle {
                    id: card
                    anchors.fill: parent
                    radius: Theme.rLg
                    color: toastItem.modelData.isCritical
                        ? Qt.rgba(Theme.errorColor.r, Theme.errorColor.g, Theme.errorColor.b, Theme.isSolid ? 0.94 : 0.80)
                        : Theme.panelBg
                    clip: true

                    transform: Translate {
                        x: toastItem.entered ? 0 : (toastWin.isLeftPos ? -28 : (toastWin.isCenterPos ? 0 : 28))
                        y: toastItem.entered ? 0 : (toastWin.isCenterPos ? -18 : 0)
                        Behavior on x { NumberAnimation { duration: ShellState.animMs(190); easing.type: Easing.OutExpo } }
                        Behavior on y { NumberAnimation { duration: ShellState.animMs(190); easing.type: Easing.OutExpo } }
                    }
                    opacity: toastItem.entered ? 1.0 : 0.0
                    Behavior on opacity { NumberAnimation { duration: ShellState.animMs(130); easing.type: Easing.OutCubic } }

                    HoverHandler { id: cardHover }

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
                        anchors.leftMargin: 14
                        anchors.rightMargin: 14
                        anchors.topMargin: 12
                        spacing: 8

                        RowLayout {
                            Layout.fillWidth: true
                            spacing: 11

                            // App icon (keeps avatar clean when a rich inline banner image is also attached)
                            Item {
                                implicitWidth: 36
                                implicitHeight: 36
                                Layout.alignment: Qt.AlignTop

                                readonly property string safeBannerUrl: NotificationService.safeImageUrl(toastItem.modelData.image, !!toastItem.modelData.notif)
                                readonly property bool hasRichBanner: !ShellState.notifCompact && !ShellState.notifPrivacy && safeBannerUrl.length > 0
                                readonly property string iconSrc: {
                                    if (toastItem.modelData.appIcon && toastItem.modelData.appIcon.length > 0)
                                        return Quickshell.iconPath(toastItem.modelData.appIcon, true);
                                    if (!hasRichBanner && safeBannerUrl.length > 0)
                                        return safeBannerUrl;
                                    return "";
                                }

                                Rectangle {
                                    visible: nImg.status !== Image.Ready
                                    anchors.fill: parent
                                    radius: Theme.rSm
                                    color: toastItem.modelData.isCritical
                                        ? Qt.rgba(0, 0, 0, 0.22)
                                        : Theme.tonalMid
                                }

                                RoundedImage {
                                    id: nImg
                                    anchors.fill: parent
                                    radius: Theme.rSm
                                    source: parent.iconSrc
                                }

                                Text {
                                    anchors.centerIn: parent
                                    text: toastItem.modelData.isCritical ? "󰀦" : "󰂚"
                                    font.family: Theme.fontIcon
                                    font.pixelSize: 18
                                    color: toastItem.modelData.isCritical ? Theme.contrastInk(Theme.errorColor) : Theme.primary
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
                                        color: toastItem.modelData.isCritical ? Theme.contrastInk(Theme.errorColor) : Theme.primary
                                        elide: Text.ElideRight
                                        Layout.fillWidth: true
                                    }

                                    Text {
                                        text: toastItem.modelData.time
                                        font.family: Theme.fontMono
                                        font.pixelSize: 10
                                        color: toastItem.modelData.isCritical ? Theme.contrastInk(Theme.errorColor) : Theme.fgSurfaceVariant
                                        opacity: toastItem.modelData.isCritical ? 0.8 : 1.0
                                    }

                                    // 1-Click Mute App button
                                    Rectangle {
                                        visible: !toastItem.modelData.isCritical && toastItem.modelData.appName.length > 0
                                        implicitWidth: 22
                                        implicitHeight: 22
                                        radius: 11
                                        color: nMuteM.containsMouse ? Qt.rgba(Theme.tertiary.r, Theme.tertiary.g, Theme.tertiary.b, 0.24) : "transparent"
                                        opacity: (toastItem.hovered || nMuteM.containsMouse) ? 1.0 : 0.48

                                        Text {
                                            anchors.centerIn: parent
                                            text: "󰂛"
                                            font.family: Theme.fontIcon
                                            font.pixelSize: 11
                                            color: nMuteM.containsMouse ? Theme.tertiary : Theme.fgSurfaceVariant
                                        }

                                        MouseArea {
                                            id: nMuteM
                                            anchors.fill: parent
                                            hoverEnabled: true
                                            cursorShape: Qt.PointingHandCursor
                                            onClicked: NotificationService.muteApp(toastItem.modelData.appName)
                                        }
                                    }

                                    Rectangle {
                                        implicitWidth: 22
                                        implicitHeight: 22
                                        radius: 11
                                        color: nClsM.containsMouse ? Theme.tonalHover : Theme.tonalMid

                                        Text {
                                            anchors.centerIn: parent
                                            text: "󰅖"
                                            font.family: Theme.fontIcon
                                            font.pixelSize: 11
                                            color: Theme.fgSurfaceVariant
                                        }

                                        MouseArea {
                                            id: nClsM
                                            anchors.fill: parent
                                            hoverEnabled: true
                                            cursorShape: Qt.PointingHandCursor
                                            onClicked: NotificationService.dismissPopup(toastItem.modelData.uid)
                                        }
                                    }
                                }

                                Text {
                                    Layout.fillWidth: true
                                    text: toastItem.modelData.summary
                                    font.family: Theme.fontUi
                                    font.pixelSize: ShellState.notifCompact ? 12 : 13
                                    font.weight: Font.Bold
                                    color: toastItem.modelData.isCritical ? Theme.contrastInk(Theme.errorColor) : Theme.fgSurface
                                    wrapMode: Text.WordWrap
                                    maximumLineCount: ShellState.notifCompact ? 1 : 2
                                    elide: Text.ElideRight
                                }

                                Text {
                                    Layout.fillWidth: true
                                    visible: !ShellState.notifCompact && toastItem.modelData.body.length > 0
                                    text: ShellState.notifPrivacy ? I18n.t("notifHiddenBody") : toastItem.modelData.body
                                    font.family: Theme.fontUi
                                    font.pixelSize: 12
                                    font.italic: ShellState.notifPrivacy
                                    color: toastItem.modelData.isCritical ? Theme.contrastInk(Theme.errorColor) : Theme.fgSurfaceVariant
                                    opacity: ShellState.notifPrivacy ? 0.65 : (toastItem.modelData.isCritical ? 0.88 : 1.0)
                                    wrapMode: Text.WordWrap
                                    maximumLineCount: 3
                                    elide: Text.ElideRight
                                }
                            }
                        }

                        // Rich inline attached image preview banner (strict status === Image.Ready guard -> zero missing-texture!)
                        Rectangle {
                            readonly property string bannerUrl: (!ShellState.notifCompact && !ShellState.notifPrivacy)
                                ? NotificationService.safeImageUrl(toastItem.modelData.image, !!toastItem.modelData.notif)
                                : ""
                            visible: bannerUrl.length > 0 && bannerImg.status === Image.Ready
                            Layout.fillWidth: true
                            implicitHeight: 132
                            radius: Theme.rMd
                            color: Theme.tonalMid
                            clip: true

                            Image {
                                id: bannerImg
                                anchors.fill: parent
                                source: parent.bannerUrl
                                visible: status === Image.Ready
                                sourceSize.width: 480
                                sourceSize.height: 264
                                fillMode: Image.PreserveAspectCrop
                                asynchronous: true
                                cache: false
                            }
                        }

                        // Application action buttons
                        RowLayout {
                            Layout.fillWidth: true
                            spacing: 6
                            visible: toastItem.modelData.actions.length > 0

                            Repeater {
                                model: toastItem.modelData.actions

                                Rectangle {
                                    id: actBtn
                                    required property var modelData
                                    Layout.fillWidth: true
                                    implicitHeight: 28
                                    radius: Theme.rSm
                                    color: actM.containsMouse ? Theme.primary : Theme.primaryContainer
                                    Behavior on color { ColorAnimation { duration: ShellState.animMs(100) } }

                                    Text {
                                        anchors.centerIn: parent
                                        text: actBtn.modelData.text
                                        font.family: Theme.fontUi
                                        font.pixelSize: 11
                                        font.weight: Font.DemiBold
                                        color: actM.containsMouse ? Theme.contrastInk(Theme.primary) : Theme.fgPrimaryContainer
                                        elide: Text.ElideRight
                                    }

                                    MouseArea {
                                        id: actM
                                        anchors.fill: parent
                                        hoverEnabled: true
                                        cursorShape: Qt.PointingHandCursor
                                        onClicked: NotificationService.invokeAction(toastItem.modelData.uid, actBtn.modelData)
                                    }
                                }
                            }
                        }
                    }

                    // Rounded pill countdown bar inset cleanly inside the toast (pauses on hover)
                    Rectangle {
                        anchors.left: parent.left
                        anchors.right: parent.right
                        anchors.bottom: parent.bottom
                        anchors.leftMargin: 14
                        anchors.rightMargin: 14
                        anchors.bottomMargin: 8
                        height: 4
                        radius: 2
                        color: Theme.tonalHigh

                        Rectangle {
                            anchors.left: parent.left
                            anchors.top: parent.top
                            anchors.bottom: parent.bottom
                            width: Math.max(0, parent.width * toastItem.timeLeft)
                            radius: 2
                            color: toastItem.modelData.isCritical ? Theme.contrastInk(Theme.errorColor) : Theme.primary
                        }
                    }
                }
            }
        }
    }
}
