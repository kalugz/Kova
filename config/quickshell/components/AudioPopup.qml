import QtQuick
import QtQuick.Layouts
import Quickshell
import "../services"

Item {
    id: audioWin

    // Kova Audio & 10-Band Equalizer Studio — Unified Single-Surface Drawer
    required property var screen

    readonly property bool   barTop:        ShellState.barPosition === "top"
    readonly property bool   barBottom:     ShellState.barPosition === "bottom"
    readonly property bool   barLeft:       ShellState.barPosition === "left"
    readonly property bool   barRight:      ShellState.barPosition === "right"
    readonly property bool   barVertical:   barLeft || barRight
    readonly property int    barH:          Math.max(34, Math.min(48, ShellState.barHeight || 42))
    readonly property int    edgeBarH:      ShellState.barStyle === "crown" ? Math.max(32, barH - 4) : barH
    readonly property int    edgeBarW:      Math.max(44, Math.min(54, barH + 4))
    readonly property bool   isEdgeBar:     ShellState.barStyle === "crown" || ShellState.barStyle === "attached"
    readonly property bool   isAttachedPop: isEdgeBar && ShellState.popupStyle !== "floating"
    readonly property bool   isHorizAttach: isAttachedPop && !barVertical
    readonly property bool   isVertAttach:  isAttachedPop && barVertical
    readonly property string attachEdgeStr: barTop ? "top" : (barBottom ? "bottom" : (barLeft ? "left" : "right"))
    readonly property int    horizGap:      isHorizAttach ? edgeBarH : (ShellState.barStyle === "pills" ? 10 : (barH + (ShellState.barStyle === "attached" ? 8 : 16)))
    readonly property int    vertGap:       isVertAttach ? edgeBarW : (edgeBarW + (isEdgeBar ? 8 : 18))

    property bool isExpanded: false
    property int activeTab: 0 // 0 = Equalizer, 1 = Mixer & Devices

    readonly property real cardWidth: 456
    readonly property real maxCardHeight: Math.max(420, (screen ? screen.height : 1080) - (isVertAttach ? 120 : 96))
    readonly property real naturalCardHeight: Math.max(380, headerArea.implicitHeight + bodyCol.implicitHeight + Theme.padMd * 2 + 12)
    readonly property real cardHeight: Math.min(maxCardHeight, naturalCardHeight)
    readonly property Item hitTarget: audioCard
    readonly property int  requiredWidth:  Math.ceil(vertGap + cardWidth + 16)
    readonly property int  requiredHeight: Math.ceil(horizGap + maxCardHeight + 16)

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
            x: audioWin.barLeft ? audioWin.vertGap : (audioWin.barRight ? (parent.width - audioWin.vertGap - width) : (parent.width - (audioWin.isHorizAttach ? 0 : 14) - width))
            y: audioWin.barTop ? audioWin.horizGap : (audioWin.barBottom ? (parent.height - audioWin.horizGap - height) : (parent.height - (audioWin.isVertAttach ? 16 : 14) - height))
            expanded: audioWin.isExpanded
            crownMode: audioWin.isAttachedPop
            crownEdge: audioWin.attachEdgeStr
            crownWingR: 18
            crownAttachStart: false
            crownAttachEnd: audioWin.isHorizAttach
            startWidth: audioWin.isVertAttach ? 14 : (audioWin.isHorizAttach ? (ShellState.rightPillWidth + 18) : (audioWin.barVertical ? audioWin.edgeBarW : ShellState.rightPillWidth))
            startHeight: audioWin.isVertAttach ? Math.min(audioWin.cardHeight + 36, 180) : (audioWin.isHorizAttach ? 14 : (audioWin.barVertical ? 52 : audioWin.barH))
            targetWidth: audioWin.cardWidth + (audioWin.isHorizAttach ? 18 : 0)
            targetHeight: audioWin.cardHeight + (audioWin.isVertAttach ? 36 : 0)
            startRadius: audioWin.isAttachedPop ? Theme.rLg : Math.round((audioWin.barVertical ? audioWin.edgeBarW : audioWin.barH) / 2)
            targetRadius: Theme.rXl

            Item {
                anchors.fill: parent
                anchors.leftMargin: audioWin.isHorizAttach ? 18 : 0
                anchors.rightMargin: 0
                anchors.topMargin: audioWin.isVertAttach ? 18 : 0
                anchors.bottomMargin: audioWin.isVertAttach ? 18 : 0
                clip: true

                Item {
                    width: audioWin.cardWidth
                    height: audioWin.cardHeight
                    x: audioWin.barLeft ? 0 : (parent.width - width)
                    y: audioWin.barTop ? 0 : (parent.height - height)
                    opacity: audioCard.contentProgress
                    scale: 0.96 + 0.04 * audioCard.contentProgress
                    transformOrigin: audioWin.barTop ? Item.TopRight : (audioWin.barLeft ? Item.Left : (audioWin.barRight ? Item.Right : Item.BottomRight))

                    ColumnLayout {
                        anchors.fill: parent
                        anchors.margins: Theme.padMd
                        spacing: Theme.gapSm + 2

                        ColumnLayout {
                            id: headerArea
                            Layout.fillWidth: true
                            spacing: Theme.gapSm + 1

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

                                Rectangle {
                                    implicitWidth: 32; implicitHeight: 32; radius: Theme.rMd; clip: true
                                    scale: auSetM.pressed ? 0.90 : 1.0
                                    Behavior on scale { NumberAnimation { duration: ShellState.animMs(105) } }
                                    color: auSetM.containsMouse ? Theme.primaryContainer : Theme.tonalMid
                                    Behavior on color { ColorAnimation { duration: ShellState.animMs(115) } }
                                    StateLayer { rippleColor: Theme.primary }

                                    Text {
                                        anchors.centerIn: parent; text: "󰒓"; font.family: Theme.fontIcon; font.pixelSize: 15
                                        color: auSetM.containsMouse ? Theme.fgPrimaryContainer : Theme.primary
                                        rotation: auSetM.containsMouse ? 90 : 0
                                        Behavior on rotation { NumberAnimation { duration: ShellState.animMs(240); easing.type: Easing.OutExpo } }
                                    }
                                    MouseArea { id: auSetM; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: ShellState.toggleSettings(audioWin.activeTab === 0 ? 5 : 4) }
                                }

                                Rectangle {
                                    implicitWidth: 32; implicitHeight: 32; radius: Theme.rMd
                                    color: auClsM.containsMouse ? Theme.tonalHigh : Theme.tonalMid
                                    Behavior on color { ColorAnimation { duration: ShellState.animMs(110) } }
                                    Text { anchors.centerIn: parent; text: "󰅖"; font.family: Theme.fontIcon; font.pixelSize: 13; color: Theme.fgSurface }
                                    MouseArea { id: auClsM; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: ShellState.closeAll() }
                                }
                            }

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
                                    duration: ShellState.animMs(140)
                                    easing.type: Easing.OutCubic
                                }

                                EqualizerPanel {
                                    visible: audioWin.activeTab === 0
                                    Layout.fillWidth: true
                                    compact: true
                                }

                                ColumnLayout {
                                    visible: audioWin.activeTab === 1
                                    Layout.fillWidth: true
                                    spacing: Theme.gapSm + 2

                                    Rectangle {
                                        Layout.fillWidth: true
                                        implicitHeight: mixCardCol.implicitHeight + Theme.padSm * 2
                                        radius: Theme.rLg
                                        color: Theme.tonalLow

                                        ColumnLayout {
                                            id: mixCardCol
                                            anchors.left: parent.left; anchors.right: parent.right; anchors.top: parent.top
                                            anchors.margins: Theme.padSm
                                            spacing: Theme.gapSm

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
                                                    font.family: Theme.fontUi; font.pixelSize: 11; font.weight: Font.DemiBold
                                                    color: Theme.fgSurfaceVariant; Layout.fillWidth: true
                                                }
                                            }

                                            AppMixerList {
                                                Layout.fillWidth: true
                                                showEmptyHint: true
                                            }
                                        }
                                    }

                                    Rectangle {
                                        Layout.fillWidth: true
                                        implicitHeight: outCardCol.implicitHeight + Theme.padSm * 2
                                        radius: Theme.rLg
                                        color: Theme.tonalLow

                                        ColumnLayout {
                                            id: outCardCol
                                            anchors.left: parent.left; anchors.right: parent.right; anchors.top: parent.top
                                            anchors.margins: Theme.padSm
                                            spacing: Theme.gapSm

                                            RowLayout {
                                                Layout.fillWidth: true
                                                spacing: 6
                                                Text { text: "󰓃"; font.family: Theme.fontIcon; font.pixelSize: 13; color: Theme.tertiary }
                                                Text {
                                                    text: I18n.t("audioOutputs")
                                                    font.family: Theme.fontUi; font.pixelSize: 11; font.weight: Font.DemiBold
                                                    color: Theme.fgSurfaceVariant; Layout.fillWidth: true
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
                                                        radius: Theme.rSm
                                                        color: isCurrent
                                                            ? Theme.primaryContainer
                                                            : (outM.containsMouse ? Theme.tonalHigh : Theme.tonalMid)
                                                        Behavior on color { ColorAnimation { duration: ShellState.animMs(115) } }

                                                        RowLayout {
                                                            anchors.fill: parent
                                                            anchors.leftMargin: 10; anchors.rightMargin: 10
                                                            spacing: 8
                                                            Text { text: "󰓃"; font.family: Theme.fontIcon; font.pixelSize: 14; color: outRow.isCurrent ? Theme.fgPrimaryContainer : Theme.fgSurfaceVariant }
                                                            Text {
                                                                Layout.fillWidth: true
                                                                text: AudioService.nodeLabel(outRow.modelData, I18n.t("outputFallback"))
                                                                font.family: Theme.fontUi; font.pixelSize: 12
                                                                font.weight: outRow.isCurrent ? Font.DemiBold : Font.Normal
                                                                color: outRow.isCurrent ? Theme.fgPrimaryContainer : Theme.fgSurface
                                                                elide: Text.ElideRight
                                                            }
                                                            Text { visible: outRow.isCurrent; text: "󰄬"; font.family: Theme.fontIcon; font.pixelSize: 14; color: Theme.fgPrimaryContainer }
                                                        }

                                                        MouseArea { id: outM; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: AudioService.setDefaultSink(outRow.modelData) }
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
