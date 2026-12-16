import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Wayland
import "../services"

PanelWindow {
    id: audioWin

    // Connected Surface Liquid Glass Audio & 10-Band Equalizer popup (morphs from top-right bar pill)
    WlrLayershell.namespace: "quickshell-glass-audio-popup"
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.keyboardFocus: WlrKeyboardFocus.OnDemand
    exclusionMode: ExclusionMode.Ignore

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

    readonly property real cardWidth: 448
    readonly property real cardHeight: Math.max(380, contentCol.implicitHeight + 28)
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
                    id: contentCol
                    anchors.left: parent.left
                    anchors.right: parent.right
                    anchors.top: parent.top
                    anchors.leftMargin: 16
                    anchors.rightMargin: 16
                    anchors.topMargin: 12
                    spacing: 10

                    // TOP HEADER: [Equalizer | Mixer & Devices] + Close
                    RowLayout {
                        Layout.fillWidth: true
                        spacing: 6

                        GlassPill {
                            Layout.fillWidth: true
                            implicitHeight: 34
                            cornerRadius: 17

                            RowLayout {
                                anchors.fill: parent
                                anchors.margins: 3
                                spacing: 3

                                Rectangle {
                                    Layout.fillWidth: true
                                    Layout.fillHeight: true
                                    radius: 14
                                    color: audioWin.activeTab === 0
                                        ? Qt.rgba(Theme.primaryContainer.r, Theme.primaryContainer.g, Theme.primaryContainer.b, 0.85)
                                        : "transparent"
                                    Behavior on color { ColorAnimation { duration: 150 } }

                                    RowLayout {
                                        anchors.centerIn: parent
                                        spacing: 6
                                        Text { text: "󰺢"; font.family: Theme.fontIcon; font.pixelSize: 14; color: audioWin.activeTab === 0 ? Theme.fgPrimaryContainer : Theme.fgSurfaceVariant }
                                        Text { text: I18n.t("audioTabEq"); font.family: Theme.fontUi; font.pixelSize: 12; font.weight: audioWin.activeTab === 0 ? Font.DemiBold : Font.Normal; color: audioWin.activeTab === 0 ? Theme.fgPrimaryContainer : Theme.fgSurfaceVariant }
                                    }
                                    MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: audioWin.activeTab = 0 }
                                }

                                Rectangle {
                                    Layout.fillWidth: true
                                    Layout.fillHeight: true
                                    radius: 14
                                    color: audioWin.activeTab === 1
                                        ? Qt.rgba(Theme.primaryContainer.r, Theme.primaryContainer.g, Theme.primaryContainer.b, 0.85)
                                        : "transparent"
                                    Behavior on color { ColorAnimation { duration: 150 } }

                                    RowLayout {
                                        anchors.centerIn: parent
                                        spacing: 6
                                        Text { text: "󰎈"; font.family: Theme.fontIcon; font.pixelSize: 14; color: audioWin.activeTab === 1 ? Theme.fgPrimaryContainer : Theme.fgSurfaceVariant }
                                        Text {
                                            text: AudioService.appStreams.length > 0
                                                ? (I18n.t("audioTabMixer") + " (" + AudioService.appStreams.length + ")")
                                                : I18n.t("audioTabMixer")
                                            font.family: Theme.fontUi
                                            font.pixelSize: 12
                                            font.weight: audioWin.activeTab === 1 ? Font.DemiBold : Font.Normal
                                            color: audioWin.activeTab === 1 ? Theme.fgPrimaryContainer : Theme.fgSurfaceVariant
                                        }
                                    }
                                    MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: audioWin.activeTab = 1 }
                                }
                            }
                        }

                        GlassPill {
                            implicitWidth: 34
                            implicitHeight: 34
                            cornerRadius: 17
                            interactive: true

                            Text { anchors.centerIn: parent; text: "󰅖"; font.family: Theme.fontIcon; font.pixelSize: 14; color: Theme.fgSurface }
                            MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: ShellState.closeAll() }
                        }
                    }

                    // Master Volume Slider (always immediately accessible)
                    GlassSlider {
                        Layout.fillWidth: true
                        icon: AudioService.volumeIcon
                        label: AudioService.sinkName
                        value: AudioService.volume
                        muted: AudioService.muted
                        onMoved: v => AudioService.setVolume(v)
                        onIconClicked: AudioService.toggleMute()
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

                        GlassSlider {
                            Layout.fillWidth: true
                            icon: AudioService.micIcon
                            label: AudioService.sourceName
                            value: AudioService.micVolume
                            muted: AudioService.micMuted
                            onMoved: v => AudioService.setMicVolume(v)
                            onIconClicked: AudioService.toggleMicMute()
                        }

                        Text {
                            text: I18n.t("appMixerTitle")
                            font.family: Theme.fontUi
                            font.pixelSize: 11
                            font.weight: Font.Medium
                            color: Theme.fgSurfaceVariant
                        }

                        AppMixerList {
                            Layout.fillWidth: true
                            showEmptyHint: true
                        }

                        Rectangle { Layout.fillWidth: true; height: 1; color: Theme.glassBorder; opacity: 0.35 }

                        Text {
                            text: I18n.t("audioOutputs")
                            font.family: Theme.fontUi
                            font.pixelSize: 11
                            font.weight: Font.Medium
                            color: Theme.fgSurfaceVariant
                        }

                        ColumnLayout {
                            Layout.fillWidth: true
                            spacing: 5

                            Repeater {
                                model: AudioService.sinks

                                delegate: Rectangle {
                                    id: outRow
                                    required property var modelData
                                    readonly property bool isCurrent: AudioService.sink && modelData && AudioService.sink.id === modelData.id

                                    Layout.fillWidth: true
                                    implicitHeight: 34
                                    radius: 12
                                    color: isCurrent
                                        ? Qt.rgba(Theme.primaryContainer.r, Theme.primaryContainer.g, Theme.primaryContainer.b, 0.55)
                                        : (outM.containsMouse
                                            ? Qt.rgba(Theme.surfaceContainerHigh.r, Theme.surfaceContainerHigh.g, Theme.surfaceContainerHigh.b, 0.40)
                                            : Qt.rgba(Theme.surfaceContainerHigh.r, Theme.surfaceContainerHigh.g, Theme.surfaceContainerHigh.b, 0.18))
                                    border.width: isCurrent ? 1 : 0
                                    border.color: Qt.rgba(Theme.primary.r, Theme.primary.g, Theme.primary.b, 0.65)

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
