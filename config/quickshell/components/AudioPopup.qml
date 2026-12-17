import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Wayland
import "../services"

PanelWindow {
    id: audioWin

    // Connected Surface Liquid Glass Audio & 10-Band Equalizer Studio (morphs from Volume pill)
    WlrLayershell.namespace: "quickshell-glass-audio-popup"
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.keyboardFocus: WlrKeyboardFocus.OnDemand
    exclusionMode: ExclusionMode.Ignore

    readonly property bool isSolid:     ShellState.glassMode === "solid"
    readonly property bool isLiquid:    ShellState.glassMode === "prism" || ShellState.glassMode === "optical"
    readonly property color cardBg: isSolid
        ? Qt.rgba(Theme.surfaceContainerHigh.r, Theme.surfaceContainerHigh.g, Theme.surfaceContainerHigh.b, 0.90)
        : (isLiquid
            ? Qt.rgba(Theme.surfaceContainerHigh.r, Theme.surfaceContainerHigh.g, Theme.surfaceContainerHigh.b, Theme.isDark ? 0.11 : 0.18)
            : Qt.rgba(Theme.surfaceContainerHigh.r, Theme.surfaceContainerHigh.g, Theme.surfaceContainerHigh.b, Theme.isDark ? 0.26 : 0.38))
    readonly property color cardBorder: isSolid
        ? Qt.rgba(Theme.glassBorder.r, Theme.glassBorder.g, Theme.glassBorder.b, 0.50)
        : (isLiquid
            ? Qt.rgba(1, 1, 1, Theme.isDark ? 0.20 : 0.58)
            : Qt.rgba(1, 1, 1, Theme.isDark ? 0.12 : 0.42))
    readonly property color subPillBg: isSolid
        ? Qt.rgba(Theme.surfaceContainerLow.r, Theme.surfaceContainerLow.g, Theme.surfaceContainerLow.b, 0.90)
        : (isLiquid
            ? Qt.rgba(Theme.surfaceContainerLow.r, Theme.surfaceContainerLow.g, Theme.surfaceContainerLow.b, Theme.isDark ? 0.15 : 0.24)
            : Qt.rgba(Theme.surfaceContainerLow.r, Theme.surfaceContainerLow.g, Theme.surfaceContainerLow.b, Theme.isDark ? 0.38 : 0.48))

    readonly property bool barTop:      ShellState.barPosition === "top"
    readonly property bool barBottom:   ShellState.barPosition === "bottom"
    readonly property bool barLeft:     ShellState.barPosition === "left"
    readonly property bool barRight:    ShellState.barPosition === "right"
    readonly property bool barVertical: barLeft || barRight
    readonly property int  vertW:       Math.max(44, Math.min(56, (ShellState.barHeight || 42) + 4))
    readonly property int  horizGap:    ShellState.barStyle === "pills" ? 10 : (ShellState.barHeight + (ShellState.barStyle === "attached" ? 8 : 16))
    readonly property int  vertGap:     vertW + (ShellState.barStyle === "attached" ? 8 : 18)

    anchors {
        top: barTop
        bottom: barBottom || barVertical
        left: barLeft
        right: !barLeft
    }

    margins {
        top: barTop ? horizGap : 0
        bottom: barBottom ? horizGap : (barVertical ? 14 : 0)
        left: barLeft ? vertGap : 0
        right: barRight ? vertGap : (!barLeft ? 14 : 0)
    }

    property bool isExpanded: false
    property int activeTab: 0 // 0 = Equalizer, 1 = Mixer & Devices

    readonly property real cardWidth: 460
    readonly property real maxCardHeight: Math.max(420, (screen ? screen.height : 1080) - 96)
    readonly property real naturalCardHeight: Math.max(380, headerArea.implicitHeight + bodyCol.implicitHeight + 38)
    readonly property real cardHeight: Math.min(maxCardHeight, naturalCardHeight)
    implicitWidth: cardWidth + 20
    implicitHeight: cardHeight + 24
    color: "transparent"

    readonly property real winScreenX: barLeft
        ? vertGap
        : ((screen ? screen.width : 1920) - (barRight ? vertGap : 14) - audioWin.width)
    readonly property real winScreenY: barTop
        ? horizGap
        : ((screen ? screen.height : 1080) - (barBottom ? horizGap : 14) - audioWin.height)

    VitrumBackdrop {
        id: audioBackdrop
        screen: audioWin.screen
        active: audioWin.isExpanded || ShellState.audioPopupVisible
        captureWindows: true
        refreshMs: 360
        regionX: audioWin.winScreenX - 44
        regionY: audioWin.winScreenY - 44
        regionW: audioWin.width + 88
        regionH: audioWin.height + 88
    }

    Component.onCompleted: Qt.callLater(() => { isExpanded = ShellState.audioPopupOpen; })

    onActiveTabChanged: {
        audioScroll.contentY = 0;
        audioTabAnim.restart();
    }

    Connections {
        target: ShellState
        function onAudioPopupOpenChanged() {
            audioWin.isExpanded = ShellState.audioPopupOpen;
        }
    }

    FocusScope {
        anchors.fill: parent
        focus: true
        Keys.onEscapePressed: ShellState.closeAll()

        LiquidMorphSurface {
            id: audioCard
            backdrop: audioBackdrop
            screenX: audioWin.winScreenX + x
            screenY: audioWin.winScreenY + y
            x: audioWin.barLeft ? 0 : (parent.width - width)
            y: audioWin.barTop ? 0 : (parent.height - height)
            expanded: audioWin.isExpanded
            startWidth: audioWin.barVertical ? audioWin.vertW : ShellState.rightPillWidth
            startHeight: audioWin.barVertical ? 52 : ShellState.barHeight
            targetWidth: audioWin.cardWidth
            targetHeight: audioWin.cardHeight
            startRadius: Math.round((audioWin.barVertical ? audioWin.vertW : ShellState.barHeight) / 2)
            targetRadius: 26

            Item {
                width: audioWin.cardWidth
                height: audioWin.cardHeight
                x: audioWin.barLeft ? 0 : (parent.width - width)
                y: audioWin.barTop ? 0 : (parent.height - height)
                opacity: audioCard.contentProgress
                scale: 0.94 + 0.06 * audioCard.contentProgress
                transformOrigin: audioWin.barTop ? Item.TopRight : (audioWin.barLeft ? Item.BottomLeft : Item.BottomRight)

                ColumnLayout {
                    anchors.fill: parent
                    anchors.leftMargin: 15
                    anchors.rightMargin: 15
                    anchors.topMargin: 13
                    anchors.bottomMargin: 13
                    spacing: 10

                    // ======================================================
                    // PINNED HEADER: Gliding Tabs + Settings + Close + Master Slider
                    // ======================================================
                    ColumnLayout {
                        id: headerArea
                        Layout.fillWidth: true
                        spacing: 10

                        RowLayout {
                            Layout.fillWidth: true
                            spacing: 6

                            SegmentedControl {
                                Layout.fillWidth: true
                                compact: true
                                model: [
                                    { id: 0, icon: "󰺢", label: I18n.t("audioTabEq") },
                                    {
                                        id: 1,
                                        icon: "󰎈",
                                        label: AudioService.appStreams.length > 0
                                            ? (I18n.t("audioTabMixer") + " · " + AudioService.appStreams.length)
                                            : I18n.t("audioTabMixer")
                                    }
                                ]
                                currentValue: audioWin.activeTab
                                onSelected: tabId => { audioWin.activeTab = tabId; }
                            }

                            // Jump to Audio/EQ tab in Settings
                            Rectangle {
                                implicitWidth: 32
                                implicitHeight: 32
                                radius: 16
                                scale: auSetM.pressed ? 0.92 : 1.0
                                Behavior on scale { NumberAnimation { duration: 110 } }
                                color: auSetM.containsMouse
                                    ? Qt.rgba(Theme.primaryContainer.r, Theme.primaryContainer.g, Theme.primaryContainer.b, 0.80)
                                    : audioWin.cardBg
                                border.width: 1
                                border.color: auSetM.containsMouse ? Qt.rgba(Theme.primary.r, Theme.primary.g, Theme.primary.b, 0.55) : audioWin.cardBorder

                                Text { anchors.centerIn: parent; text: "󰒓"; font.family: Theme.fontIcon; font.pixelSize: 15; color: auSetM.containsMouse ? Theme.fgPrimaryContainer : Theme.primary }
                                MouseArea {
                                    id: auSetM
                                    anchors.fill: parent
                                    hoverEnabled: true
                                    cursorShape: Qt.PointingHandCursor
                                    onClicked: ShellState.toggleSettings(audioWin.activeTab === 0 ? 5 : 4)
                                }
                            }

                            // Close button
                            Rectangle {
                                implicitWidth: 32
                                implicitHeight: 32
                                radius: 16
                                scale: auClsM.pressed ? 0.92 : 1.0
                                Behavior on scale { NumberAnimation { duration: 110 } }
                                color: auClsM.containsMouse
                                    ? Qt.rgba(Theme.surfaceContainerHighest.r, Theme.surfaceContainerHighest.g, Theme.surfaceContainerHighest.b, audioWin.isLiquid ? 0.28 : 0.56)
                                    : audioWin.cardBg
                                border.width: 1
                                border.color: audioWin.cardBorder

                                Text { anchors.centerIn: parent; text: "󰅖"; font.family: Theme.fontIcon; font.pixelSize: 13; color: Theme.fgSurface }
                                MouseArea { id: auClsM; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: ShellState.closeAll() }
                            }
                        }

                        // Master Volume Capsule Slider
                        GlassSlider {
                            Layout.fillWidth: true
                            icon: AudioService.volumeIcon
                            label: AudioService.sinkName
                            value: AudioService.volume
                            muted: AudioService.muted
                            onMoved: v => AudioService.setVolume(v)
                            onIconClicked: AudioService.toggleMute()
                        }
                    }

                    // ======================================================
                    // SCROLL-SAFE TAB BODY
                    // ======================================================
                    Flickable {
                        id: audioScroll
                        Layout.fillWidth: true
                        Layout.fillHeight: true
                        clip: true
                        contentWidth: width
                        contentHeight: bodyCol.implicitHeight
                        boundsBehavior: Flickable.StopAtBounds
                        interactive: contentHeight > height + 2

                        ColumnLayout {
                            id: bodyCol
                            width: audioScroll.width
                            spacing: 0

                            NumberAnimation {
                                id: audioTabAnim
                                target: bodyCol
                                property: "opacity"
                                from: 0.45
                                to: 1.0
                                duration: ShellState.animMs(170)
                                easing.type: Easing.OutCubic
                            }

                            // TAB 0: 10-BAND PIPEWIRE EQUALIZER
                            EqualizerPanel {
                                visible: audioWin.activeTab === 0
                                Layout.fillWidth: true
                                compact: true
                            }

                            // TAB 1: PER-APP MIXER + MIC + OUTPUT SWITCHER
                            ColumnLayout {
                                visible: audioWin.activeTab === 1
                                Layout.fillWidth: true
                                spacing: 10

                                // Grouped Mic + Per-App Streams Bento Card
                                Rectangle {
                                    Layout.fillWidth: true
                                    implicitHeight: mixCardCol.implicitHeight + 20
                                    radius: 18
                                    color: audioWin.cardBg
                                    border.width: 1
                                    border.color: audioWin.cardBorder

                                    Rectangle {
                                        visible: audioWin.isLiquid
                                        anchors.fill: parent
                                        radius: 18
                                        gradient: Gradient {
                                            GradientStop { position: 0.0; color: Qt.rgba(1, 1, 1, Theme.isDark ? 0.06 : 0.22) }
                                            GradientStop { position: 0.35; color: "transparent" }
                                        }
                                    }

                                    ColumnLayout {
                                        id: mixCardCol
                                        anchors.left: parent.left
                                        anchors.right: parent.right
                                        anchors.top: parent.top
                                        anchors.margins: 10
                                        spacing: 9

                                        GlassSlider {
                                            Layout.fillWidth: true
                                            icon: AudioService.micIcon
                                            label: AudioService.sourceName
                                            value: AudioService.micVolume
                                            muted: AudioService.micMuted
                                            onMoved: v => AudioService.setMicVolume(v)
                                            onIconClicked: AudioService.toggleMicMute()
                                        }

                                        RowLayout {
                                            Layout.fillWidth: true
                                            spacing: 6
                                            Text { text: "󰎈"; font.family: Theme.fontIcon; font.pixelSize: 13; color: Theme.primary }
                                            Text {
                                                text: I18n.t("appMixerTitle")
                                                font.family: Theme.fontUi
                                                font.pixelSize: 11
                                                font.weight: Font.DemiBold
                                                color: Theme.fgSurfaceVariant
                                                Layout.fillWidth: true
                                            }
                                        }

                                        AppMixerList {
                                            Layout.fillWidth: true
                                            showEmptyHint: true
                                        }
                                    }
                                }

                                // Grouped Audio Outputs Bento Card
                                Rectangle {
                                    Layout.fillWidth: true
                                    implicitHeight: outCardCol.implicitHeight + 20
                                    radius: 18
                                    color: audioWin.cardBg
                                    border.width: 1
                                    border.color: audioWin.cardBorder

                                    Rectangle {
                                        visible: audioWin.isLiquid
                                        anchors.fill: parent
                                        radius: 18
                                        gradient: Gradient {
                                            GradientStop { position: 0.0; color: Qt.rgba(1, 1, 1, Theme.isDark ? 0.06 : 0.22) }
                                            GradientStop { position: 0.35; color: "transparent" }
                                        }
                                    }

                                    ColumnLayout {
                                        id: outCardCol
                                        anchors.left: parent.left
                                        anchors.right: parent.right
                                        anchors.top: parent.top
                                        anchors.margins: 10
                                        spacing: 7

                                        RowLayout {
                                            Layout.fillWidth: true
                                            spacing: 6
                                            Text { text: "󰓃"; font.family: Theme.fontIcon; font.pixelSize: 13; color: Theme.tertiary }
                                            Text {
                                                text: I18n.t("audioOutputs")
                                                font.family: Theme.fontUi
                                                font.pixelSize: 11
                                                font.weight: Font.DemiBold
                                                color: Theme.fgSurfaceVariant
                                                Layout.fillWidth: true
                                            }
                                        }

                                        ColumnLayout {
                                            Layout.fillWidth: true
                                            spacing: 5

                                            Repeater {
                                                model: AudioService.sinks

                                                delegate: Rectangle {
                                                    id: outRow
                                                    required property var modelData
                                                    readonly property bool isCurrent: AudioService.activeHardwareSink && modelData && AudioService.activeHardwareSink.id === modelData.id

                                                    Layout.fillWidth: true
                                                    implicitHeight: 36
                                                    radius: 12
                                                    color: isCurrent
                                                        ? Qt.rgba(Theme.primaryContainer.r, Theme.primaryContainer.g, Theme.primaryContainer.b, audioWin.isLiquid ? 0.48 : 0.68)
                                                        : (outM.containsMouse
                                                            ? Qt.rgba(Theme.surfaceContainerHighest.r, Theme.surfaceContainerHighest.g, Theme.surfaceContainerHighest.b, audioWin.isLiquid ? 0.24 : 0.50)
                                                            : audioWin.subPillBg)
                                                    border.width: 1
                                                    border.color: isCurrent
                                                        ? Qt.rgba(Theme.primary.r, Theme.primary.g, Theme.primary.b, 0.65)
                                                        : audioWin.cardBorder
                                                    Behavior on color { ColorAnimation { duration: 140 } }

                                                    RowLayout {
                                                        anchors.fill: parent
                                                        anchors.leftMargin: 10; anchors.rightMargin: 10
                                                        spacing: 8
                                                        Text { text: "󰓃"; font.family: Theme.fontIcon; font.pixelSize: 14; color: outRow.isCurrent ? Theme.primary : Theme.fgSurfaceVariant }
                                                        Text {
                                                            Layout.fillWidth: true
                                                            text: AudioService.nodeLabel(outRow.modelData, I18n.t("outputFallback"))
                                                            font.family: Theme.fontUi; font.pixelSize: 12
                                                            font.weight: outRow.isCurrent ? Font.DemiBold : Font.Normal
                                                            color: outRow.isCurrent ? Theme.fgPrimaryContainer : Theme.fgSurface
                                                            elide: Text.ElideRight
                                                        }
                                                        Text { visible: outRow.isCurrent; text: "󰄬"; font.family: Theme.fontIcon; font.pixelSize: 14; color: Theme.primary }
                                                    }

                                                    MouseArea {
                                                        id: outM
                                                        anchors.fill: parent
                                                        hoverEnabled: true
                                                        cursorShape: Qt.PointingHandCursor
                                                        onClicked: AudioService.setDefaultSink(outRow.modelData)
                                                    }
                                                }
                                            }
                                        }
                                    }
                                }
                            }
                        }
                    }
                }
            }
        }
    }
}
