import QtQuick
import QtQuick.Layouts
import QtQuick.Effects
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import "../../services"
import ".."

ColumnLayout {
    required property var win
    width: parent ? parent.width : 0
    spacing: Theme.gapMd

    SettingsCard {
        title: I18n.t("lockCardLook")
        icon: "󰌾"
        accentColor: Theme.primary

        headerExtra: RowLayout {
            spacing: 6

            Rectangle {
                implicitWidth: studioLkRow.implicitWidth + 18; implicitHeight: 28; radius: Theme.rPill
                color: studioLkM.containsMouse ? Theme.tonalHigh : Theme.tonalMid
                RowLayout {
                    id: studioLkRow
                    anchors.centerIn: parent
                    spacing: 5
                    Text { text: "󰇘"; font.family: Theme.fontIcon; font.pixelSize: 12; color: Theme.primary }
                    Text { text: I18n.t("studioOpenBtn"); font.family: Theme.fontUi; font.pixelSize: 11; font.weight: Font.DemiBold; color: Theme.fgSurface }
                }
                MouseArea {
                    id: studioLkM; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor
                    onClicked: ShellState.enterDesktopEditMode("lockscreen")
                }
            }

            Rectangle {
                implicitWidth: lockPrevRow.implicitWidth + 22; implicitHeight: 28; radius: Theme.rPill
                color: Theme.primary
                RowLayout {
                    id: lockPrevRow
                    anchors.centerIn: parent
                    spacing: 5
                    Text { text: "󰌾"; font.family: Theme.fontIcon; font.pixelSize: 12; color: Theme.contrastInk(Theme.primary) }
                    Text { text: I18n.t("lockPreviewBtn"); font.family: Theme.fontUi; font.pixelSize: 11; font.weight: Font.Bold; color: Theme.contrastInk(Theme.primary) }
                }
                MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: ShellState.lockScreen() }
            }
        }

        // True 16:9 Live Lockscreen composition preview (mirrors both Depth Mode & Classic Mode 1:1)
        Rectangle {
            Layout.fillWidth: true
            implicitHeight: ShellState.lockDepthEnabled ? 236 : 196
            radius: Theme.rMd
            color: Qt.rgba(Theme.surface.r, Theme.surface.g, Theme.surface.b, 0.72)
            clip: true
            Behavior on implicitHeight { NumberAnimation { duration: ShellState.animMs(180); easing.type: Easing.OutCubic } }

            // True 16:9 miniature monitor stage so Depth clock Y/size match 1920x1080 1:1
            Rectangle {
                id: lockPrevStage
                anchors.centerIn: parent
                height: Math.max(120, parent.height - 16)
                width: Math.min(parent.width - 16, Math.round(height * 16.0 / 9.0))
                radius: 10
                color: Theme.tonalMid
                border.width: 1
                border.color: Qt.rgba(Theme.fgSurface.r, Theme.fgSurface.g, Theme.fgSurface.b, 0.14)
                clip: true

                readonly property bool depthMaskMatches: ShellState.lockDepthEnabled
                    && ShellState.lockDepthMaskPath.length > 0
                    && ShellState.lockDepthMaskWallpaper === ShellState.currentWallpaper
                readonly property bool depthReady: depthMaskMatches && lockPrevFgImg.status === Image.Ready
                readonly property real scale1080: height / 1080.0

                // Layer 0: Base Wallpaper
                Image {
                    id: lockPrevBgImg
                    z: 0
                    anchors.fill: parent
                    source: ShellState.currentWallpaper ? ("file://" + encodeURI(ShellState.currentWallpaper)) : ""
                    fillMode: Image.PreserveAspectCrop
                    asynchronous: true
                    cache: false
                    sourceSize.width: 640
                    sourceSize.height: 360
                    visible: lockPrevStage.depthReady || ShellState.lockBlurStrength <= 0.02
                    layer.enabled: !lockPrevStage.depthReady && ShellState.lockBlurStrength > 0.02
                    layer.smooth: true
                }

                MultiEffect {
                    z: 0
                    anchors.fill: parent
                    source: lockPrevBgImg
                    visible: !lockPrevStage.depthReady && ShellState.lockBlurStrength > 0.02 && lockPrevBgImg.status === Image.Ready
                    autoPaddingEnabled: false
                    blurEnabled: true
                    blur: Math.max(0.0, Math.min(1.0, ShellState.lockBlurStrength))
                    blurMax: 24
                }

                // Layer 0.5 (Depth): Sky-only top contrast veil
                Rectangle {
                    z: 0.5
                    visible: lockPrevStage.depthReady
                    anchors.fill: parent
                    gradient: Gradient {
                        GradientStop { position: 0.00; color: Qt.rgba(Theme.surface.r, Theme.surface.g, Theme.surface.b, 0.44) }
                        GradientStop { position: 0.48; color: Qt.rgba(Theme.surface.r, Theme.surface.g, Theme.surface.b, 0.12) }
                        GradientStop { position: 0.72; color: "transparent" }
                        GradientStop { position: 1.00; color: Qt.rgba(Theme.surface.r, Theme.surface.g, Theme.surface.b, 0.36) }
                    }
                }

                // Layer 1 (Depth): Shared Sculptural DepthClockView (exact 1:1 parity with Desktop & LockScreen!)
                DepthClockView {
                    id: lpDepthClock
                    z: 1
                    visible: lockPrevStage.depthReady
                    dateObj: new Date(2026, 11, 30, 22, 20)
                    scaleFactor: lockPrevStage.scale1080
                    containerWidth: lockPrevStage.width
                    showMetaLine: true
                    showGreeting: false
                    showBattery: false
                    anchors.horizontalCenter: parent.horizontalCenter
                    y: Math.max(4, Math.round(parent.height * Math.max(0.04, Math.min(0.42, ShellState.lockDepthClockY || 0.14))))
                }

                // Layer 2 (Depth): Live Pre-computed Foreground Cutout PNG!
                Image {
                    id: lockPrevFgImg
                    z: 2
                    visible: lockPrevStage.depthMaskMatches
                    anchors.fill: parent
                    source: lockPrevStage.depthMaskMatches
                        ? ("file://" + encodeURI(ShellState.lockDepthMaskPath) + "?rev=" + ShellState.lockDepthRevision)
                        : ""
                    fillMode: Image.PreserveAspectCrop
                    asynchronous: true
                    cache: false
                    smooth: true
                    sourceSize.width: 640
                    sourceSize.height: 360
                }

                // Depth Mode mini bottom overlays (Media left, Auth capsule center, Power right)
                Rectangle {
                    z: 3
                    visible: lockPrevStage.depthReady && ShellState.lockShowMedia
                    anchors.left: parent.left; anchors.bottom: parent.bottom; anchors.margins: 8
                    width: 66; height: 18; radius: 6
                    color: Theme.panelBg
                    RowLayout {
                        anchors.centerIn: parent; spacing: 4
                        Text { text: "󰝚"; font.family: Theme.fontIcon; font.pixelSize: 9; color: Theme.primary }
                        Rectangle { implicitWidth: 26; implicitHeight: 3; radius: 2; color: Theme.fgSurface; opacity: 0.7 }
                    }
                }

                Rectangle {
                    z: 3
                    visible: lockPrevStage.depthReady
                    anchors.horizontalCenter: parent.horizontalCenter; anchors.bottom: parent.bottom; anchors.bottomMargin: 8
                    implicitWidth: lpDepthPillRow.implicitWidth + 12; implicitHeight: 18; radius: 9
                    color: Theme.panelBg
                    border.width: 1; border.color: Qt.rgba(Theme.fgSurface.r, Theme.fgSurface.g, Theme.fgSurface.b, 0.16)
                    RowLayout {
                        id: lpDepthPillRow
                        anchors.centerIn: parent; spacing: 5
                        Rectangle { visible: ShellState.lockShowAvatar; implicitWidth: 10; implicitHeight: 10; radius: 5; color: Theme.primaryContainer }
                        Text { text: "●●●●●●"; font.family: Theme.fontUi; font.pixelSize: 6; color: Theme.fgSurfaceVariant }
                        Rectangle { implicitWidth: 10; implicitHeight: 10; radius: 5; color: Theme.primary }
                    }
                }

                RowLayout {
                    z: 3
                    visible: lockPrevStage.depthReady
                    anchors.right: parent.right; anchors.bottom: parent.bottom; anchors.margins: 8
                    spacing: 3
                    Rectangle { implicitWidth: 10; implicitHeight: 10; radius: 5; color: Theme.panelBg }
                    Rectangle { implicitWidth: 10; implicitHeight: 10; radius: 5; color: Theme.panelBg }
                    Rectangle { implicitWidth: 10; implicitHeight: 10; radius: 5; color: Theme.panelBg }
                }

                // Classic Mode dim scrim & centered preview column
                Rectangle {
                    z: 3
                    visible: !lockPrevStage.depthReady
                    anchors.fill: parent
                    color: Qt.rgba(Theme.surface.r, Theme.surface.g, Theme.surface.b, Math.max(0.18, Math.min(0.84, ShellState.lockDimAmount + 0.08)))
                }

                ColumnLayout {
                    z: 4
                    visible: !lockPrevStage.depthReady
                    readonly property real sc: Math.max(0.65, Math.min(1.45, (ShellState.lockClockSize || 96) / 96.0))
                    anchors.horizontalCenter: parent.horizontalCenter
                    y: ShellState.lockClockPosition === "top"
                        ? 10
                        : (ShellState.lockClockPosition === "bottom"
                            ? Math.max(10, parent.height - height - 10)
                            : Math.max(10, Math.round((parent.height - height) / 2)))
                    spacing: 5

                    // Date + Weather + Battery mini pill
                    Rectangle {
                        Layout.alignment: Qt.AlignHCenter
                        implicitWidth: lpMeta.implicitWidth + 16
                        implicitHeight: 20
                        radius: 10
                        color: Theme.panelBg
                        RowLayout {
                            id: lpMeta
                            anchors.centerIn: parent
                            spacing: 6
                            Text {
                                text: {
                                    const f = ShellState.lockDateFormat || "full";
                                    if (f === "iso") return "2026-12-28";
                                    if (f === "numeric") return "28/12/2026";
                                    if (f === "short") return "28 Dec 2026";
                                    return "Mon, 28 Dec";
                                }
                                font.family: Theme.fontUi; font.pixelSize: 9; color: Theme.fgSurface
                            }
                            Text { visible: ShellState.lockShowWeather; text: "· " + WeatherService.tempC + "°C"; font.family: Theme.fontMono; font.pixelSize: 9; color: Theme.tertiary }
                            Text { visible: ShellState.lockShowBattery; text: "· 󰁹 " + PowerService.batteryPercent + "%"; font.family: Theme.fontMono; font.pixelSize: 9; color: Theme.primary; opacity: PowerService.hasBattery ? 1.0 : 0.55 }
                        }
                    }

                    // Mini Clock Preview
                    readonly property string _prevClockFont: String(ShellState.lockClockFont || "").trim()
                    readonly property string _prevClockFam: _prevClockFont.length > 0 ? _prevClockFont : (ShellState.lockClockStyle === "minimal" ? Theme.fontMono : Theme.fontUi)
                    Text {
                        visible: ShellState.lockClockStyle !== "stacked"
                        Layout.alignment: Qt.AlignHCenter
                        text: "12:48"
                        font.family: parent._prevClockFam
                        font.pixelSize: Math.round((ShellState.lockClockStyle === "minimal" ? 26 : 34) * parent.sc)
                        font.weight: ShellState.lockClockStyle === "minimal" ? Font.Medium : Font.Bold
                        color: Theme.fgSurface
                    }
                    ColumnLayout {
                        visible: ShellState.lockClockStyle === "stacked"
                        Layout.alignment: Qt.AlignHCenter
                        spacing: -8
                        Text { Layout.alignment: Qt.AlignHCenter; text: "12"; font.family: parent.parent._prevClockFam; font.pixelSize: Math.round(30 * parent.parent.sc); font.weight: Font.Black; color: Theme.fgSurface }
                        Text { Layout.alignment: Qt.AlignHCenter; text: "48"; font.family: parent.parent._prevClockFam; font.pixelSize: Math.round(30 * parent.parent.sc); font.weight: Font.Black; color: Theme.primary }
                    }

                    // Mini Media + Avatar + Password indicator
                    RowLayout {
                        Layout.alignment: Qt.AlignHCenter
                        spacing: 6
                        Rectangle {
                            visible: ShellState.lockShowAvatar
                            implicitWidth: 20; implicitHeight: 20; radius: 10; color: Theme.primaryContainer
                            Text { anchors.centerIn: parent; text: ShellState.distroIcon; font.family: Theme.fontIcon; font.pixelSize: 11; color: Theme.fgPrimaryContainer }
                        }
                        Rectangle {
                            implicitWidth: 96; implicitHeight: 20; radius: 10; color: Theme.panelBg
                            Text { anchors.centerIn: parent; text: "●●●●●●●●"; font.family: Theme.fontUi; font.pixelSize: 8; color: Theme.fgSurfaceVariant }
                        }
                        Rectangle {
                            visible: ShellState.lockShowMedia
                            implicitWidth: 20; implicitHeight: 20; radius: 10; color: Theme.panelBg
                            Text { anchors.centerIn: parent; text: "󰝚"; font.family: Theme.fontIcon; font.pixelSize: 11; color: Theme.primary }
                        }
                    }
                }

                // Generating foreground cutout overlay pill
                Rectangle {
                    z: 6
                    visible: ShellState.lockDepthGenerating
                    anchors.centerIn: parent
                    implicitWidth: lpGenRow.implicitWidth + 20
                    implicitHeight: 28
                    radius: 14
                    color: Theme.panelBg
                    border.width: 1
                    border.color: Theme.primary
                    RowLayout {
                        id: lpGenRow
                        anchors.centerIn: parent
                        spacing: 6
                        Text { text: "󰑐"; font.family: Theme.fontIcon; font.pixelSize: 12; color: Theme.primary }
                        Text { text: I18n.t("lockDepthGenerating"); font.family: Theme.fontUi; font.pixelSize: 11; font.weight: Font.DemiBold; color: Theme.fgSurface }
                    }
                }
            }
        }

        // Depth Effect (iOS / DarkShadowShell Clock-Behind-Wallpaper) Toggle + Controls
        VitrumToggle {
            icon: "󰋫"
            accentColor: Theme.primary
            title: I18n.t("lockDepthTitle")
            subtitle: I18n.t("lockDepthSub")
            checked: ShellState.lockDepthEnabled
            onToggled: ShellState.setSetting("lockDepthEnabled", !ShellState.lockDepthEnabled)
        }

        // Desktop Wallpaper Depth Clock Toggle (seamless Desktop -> LockScreen continuity)
        VitrumToggle {
            visible: ShellState.lockDepthEnabled
            icon: "󰥔"
            accentColor: Theme.secondary
            title: I18n.t("deskDepthClockTitle")
            subtitle: I18n.t("deskDepthClockSub")
            checked: ShellState.desktopDepthClock
            onToggled: ShellState.setSetting("desktopDepthClock", !ShellState.desktopDepthClock)
        }

        // Two-Stage Ambient Lock Toggle (clean clock until key/click; Esc returns; FIDO2/PAM safe)
        VitrumToggle {
            icon: "󰖔"
            accentColor: Theme.tertiary
            title: I18n.t("lockAmbientTitle")
            subtitle: I18n.t("lockAmbientSub")
            checked: ShellState.lockAmbientStage
            onToggled: ShellState.setSetting("lockAmbientStage", !ShellState.lockAmbientStage)
        }

        Rectangle {
            visible: ShellState.lockDepthEnabled
            Layout.fillWidth: true
            implicitHeight: depthCtrlCol.implicitHeight + 24
            radius: Theme.rMd
            color: Theme.tonalLow
            border.width: 1
            border.color: Qt.rgba(Theme.primary.r, Theme.primary.g, Theme.primary.b, 0.24)

            ColumnLayout {
                id: depthCtrlCol
                anchors.left: parent.left
                anchors.right: parent.right
                anchors.top: parent.top
                anchors.margins: 12
                spacing: 10

                // Engine Status + Regenerate Row
                RowLayout {
                    Layout.fillWidth: true
                    spacing: 8

                    Rectangle {
                        implicitWidth: depthStRow.implicitWidth + 16
                        implicitHeight: 26
                        radius: Theme.rPill
                        color: ShellState.lockDepthGenerating ? Theme.secondaryContainer : Theme.primaryContainer
                        RowLayout {
                            id: depthStRow
                            anchors.centerIn: parent
                            spacing: 6
                            Text {
                                text: ShellState.lockDepthGenerating ? "󰑐" : "●"
                                font.family: Theme.fontIcon
                                font.pixelSize: 10
                                color: ShellState.lockDepthGenerating ? Theme.fgSecondaryContainer : Theme.fgPrimaryContainer
                            }
                            Text {
                                text: ShellState.lockDepthGenerating
                                    ? I18n.t("lockDepthGenerating")
                                    : ((ShellState.lockDepthEngineUsed || "horizon").toUpperCase() + "  ·  " + I18n.t("lockDepthReady"))
                                font.family: Theme.fontMono
                                font.pixelSize: 10
                                font.bold: true
                                color: ShellState.lockDepthGenerating ? Theme.fgSecondaryContainer : Theme.fgPrimaryContainer
                            }
                        }
                    }

                    Item { Layout.fillWidth: true }

                    Rectangle {
                        implicitWidth: regenRow.implicitWidth + 18
                        implicitHeight: 28
                        radius: Theme.rPill
                        color: regenM.containsMouse ? Theme.tonalHigh : Theme.tonalMid
                        opacity: ShellState.lockDepthGenerating ? 0.55 : 1.0
                        RowLayout {
                            id: regenRow
                            anchors.centerIn: parent
                            spacing: 5
                            Text { text: "󰑐"; font.family: Theme.fontIcon; font.pixelSize: 12; color: Theme.primary }
                            Text { text: I18n.t("lockDepthRegen"); font.family: Theme.fontUi; font.pixelSize: 11; font.weight: Font.Medium; color: Theme.fgSurface }
                        }
                        MouseArea {
                            id: regenM
                            anchors.fill: parent
                            hoverEnabled: true
                            enabled: !ShellState.lockDepthGenerating
                            cursorShape: Qt.PointingHandCursor
                            onClicked: ShellState.requestDepthMask(true)
                        }
                    }
                }

                // Optional Engine Selector (only shown when rembg AI is installed)
                ColumnLayout {
                    visible: ShellState.lockDepthHasRembg
                    Layout.fillWidth: true
                    spacing: 5
                    Text { text: I18n.t("lockDepthEngineLbl"); font.family: Theme.fontUi; font.pixelSize: 11; font.weight: Font.Medium; color: Theme.fgSurfaceVariant }
                    SegmentedControl {
                        compact: true
                        model: [
                            { id: "auto",    label: "Auto" },
                            { id: "horizon", label: "Horizon (Fast)" },
                            { id: "rembg",   label: "rembg (AI)" }
                        ]
                        currentValue: ShellState.lockDepthEngine
                        onSelected: id => ShellState.setSetting("lockDepthEngine", id)
                    }
                }

                SettingSlider {
                    Layout.fillWidth: true
                    icon: "󰁝"
                    label: I18n.t("lockDepthClockYLbl")
                    from: 0.04; to: 0.42; step: 0.01; isPercent: true
                    value: ShellState.lockDepthClockY
                    onChangedValue: v => ShellState.setSetting("lockDepthClockY", v)
                }

                SettingSlider {
                    Layout.fillWidth: true
                    icon: "󰥔"
                    label: I18n.t("lockDepthClockSizeLbl")
                    from: 110; to: 260; step: 4; suffix: " px"
                    value: ShellState.lockDepthClockSize
                    onChangedValue: v => ShellState.setSetting("lockDepthClockSize", Math.round(v))
                }

                SettingSlider {
                    Layout.fillWidth: true
                    icon: "󰗜"
                    label: I18n.t("lockDepthSensLbl")
                    from: 0.20; to: 0.85; step: 0.05; isPercent: true
                    value: ShellState.lockDepthSensitivity
                    onChangedValue: v => ShellState.setSetting("lockDepthSensitivity", v)
                }

                Text {
                    Layout.fillWidth: true
                    text: I18n.t("lockDepthHint")
                    font.family: Theme.fontMono
                    font.pixelSize: 9
                    color: Theme.fgSurfaceVariant
                    opacity: 0.74
                    wrapMode: Text.Wrap
                }
            }

            // Visible whenever iOS 26 Tall Stretch clock is selected (both Depth & Classic Lockscreen!)
            SettingSlider {
                visible: ShellState.lockClockStyle === "ios26"
                Layout.fillWidth: true
                icon: "󰡎"
                label: I18n.t("lockDepthStretchLbl")
                from: 1.20; to: 2.60; step: 0.05; suffix: "×"
                value: ShellState.lockDepthStretch
                onChangedValue: v => ShellState.setSetting("lockDepthStretch", v)
            }
        }

        ColumnLayout {
            Layout.fillWidth: true
            spacing: 5
            Text { text: I18n.t("lockClockStyleLbl"); font.family: Theme.fontUi; font.pixelSize: 11; font.weight: Font.Medium; color: Theme.fgSurfaceVariant }
            SegmentedControl {
                compact: true
                model: [
                    { id: "ios26",      icon: "󰡎", label: I18n.t("lockClockIos26") },
                    { id: "horizontal", icon: "󰥔", label: I18n.t("lockClockHoriz") },
                    { id: "stacked",    icon: "󰘖", label: I18n.t("lockClockStack") },
                    { id: "minimal",    icon: "󰆍", label: I18n.t("lockClockMin") },
                    { id: "hairline",   icon: "󰛖", label: I18n.t("lockClockHairline") },
                    { id: "poster",     icon: "󰗈", label: I18n.t("lockClockPoster") }
                ]
                currentValue: ShellState.lockClockStyle
                onSelected: id => ShellState.setSetting("lockClockStyle", id)
            }
        }

        // Big Clock Font Picker (live typeface preview pills + custom family input)
        ColumnLayout {
            Layout.fillWidth: true
            spacing: 6
            RowLayout {
                Layout.fillWidth: true
                Text {
                    text: I18n.t("lockClockFontLbl")
                    font.family: Theme.fontUi; font.pixelSize: 11; font.weight: Font.Medium; color: Theme.fgSurfaceVariant
                    Layout.fillWidth: true
                }
                Text {
                    visible: String(ShellState.lockClockFont || "").length > 0
                    text: ShellState.lockClockFont
                    font.family: Theme.fontMono; font.pixelSize: 10; color: Theme.primary
                }
            }
            Flow {
                Layout.fillWidth: true
                spacing: 6
                Repeater {
                    model: ShellState.clockFontPresets
                    Rectangle {
                        id: t14CfChip
                        required property var modelData
                        readonly property bool act: String(ShellState.lockClockFont || "") === modelData.id
                        implicitWidth: t14CfLbl.implicitWidth + 18
                        implicitHeight: 28
                        radius: 14
                        color: act ? Theme.primary : (t14CfM.containsMouse ? Theme.tonalHigh : Theme.tonalMid)
                        Text {
                            id: t14CfLbl
                            anchors.centerIn: parent
                            text: t14CfChip.modelData.id === "" ? I18n.t("lockClockFontAuto") : t14CfChip.modelData.label
                            font.family: t14CfChip.modelData.id.length > 0 ? t14CfChip.modelData.id : Theme.fontUi
                            font.pixelSize: 11
                            font.weight: t14CfChip.act ? Font.Bold : Font.Medium
                            color: t14CfChip.act ? Theme.contrastInk(Theme.primary) : Theme.fgSurface
                        }
                        MouseArea {
                            id: t14CfM
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onClicked: ShellState.setSetting("lockClockFont", t14CfChip.modelData.id)
                        }
                    }
                }
            }
            Rectangle {
                Layout.fillWidth: true
                implicitHeight: 34
                radius: Theme.rSm
                color: Theme.tonalMid
                border.width: t14FontIn.activeFocus ? 1.5 : 0
                border.color: Theme.primary
                TextInput {
                    id: t14FontIn
                    anchors.fill: parent
                    anchors.leftMargin: 12; anchors.rightMargin: 12
                    verticalAlignment: TextInput.AlignVCenter
                    font.family: Theme.fontUi; font.pixelSize: 12; color: Theme.fgSurface; clip: true
                    Binding on text { value: ShellState.lockClockFont; when: !t14FontIn.activeFocus }
                    onEditingFinished: if (text.trim() !== ShellState.lockClockFont) ShellState.setSetting("lockClockFont", text.trim())
                    Text {
                        anchors.verticalCenter: parent.verticalCenter
                        text: I18n.t("lockClockFontCustomPh"); font: parent.font; color: Theme.fgSurfaceVariant; opacity: 0.56
                        visible: parent.text.length === 0
                    }
                }
            }
        }

        ColumnLayout {
            visible: !ShellState.lockDepthEnabled
            Layout.fillWidth: true
            spacing: 5
            Text { text: I18n.t("lockClockPosLbl"); font.family: Theme.fontUi; font.pixelSize: 11; font.weight: Font.Medium; color: Theme.fgSurfaceVariant }
            SegmentedControl {
                compact: true
                model: [
                    { id: "top",    icon: "󰁝", label: I18n.t("lockPosTop") },
                    { id: "center", icon: "󰘖", label: I18n.t("lockPosCenter") },
                    { id: "bottom", icon: "󰁅", label: I18n.t("lockPosBottom") }
                ]
                currentValue: ShellState.lockClockPosition
                onSelected: id => ShellState.setSetting("lockClockPosition", id)
            }
        }

        SettingSlider {
            visible: !ShellState.lockDepthEnabled
            Layout.fillWidth: true
            icon: "󰥔"
            label: I18n.t("lockClockSizeLbl")
            from: 64; to: 144; step: 4; suffix: " px"
            value: ShellState.lockClockSize
            onChangedValue: v => ShellState.setSetting("lockClockSize", Math.round(v))
        }

        ColumnLayout {
            Layout.fillWidth: true
            spacing: 5
            Text { text: I18n.t("lockDateFmtLbl"); font.family: Theme.fontUi; font.pixelSize: 11; font.weight: Font.Medium; color: Theme.fgSurfaceVariant }
            SegmentedControl {
                compact: true
                model: [
                    { id: "full",    label: I18n.t("lockDateFull") },
                    { id: "short",   label: I18n.t("lockDateShort") },
                    { id: "iso",     label: "YYYY-MM-DD" },
                    { id: "numeric", label: "DD/MM/YYYY" }
                ]
                currentValue: ShellState.lockDateFormat
                onSelected: id => ShellState.setSetting("lockDateFormat", id)
            }
        }

        SettingSlider {
            visible: !ShellState.lockDepthEnabled
            Layout.fillWidth: true
            icon: "󰂵"
            label: I18n.t("lockBlurLbl")
            from: 0.0; to: 1.0; step: 0.05; isPercent: true
            value: ShellState.lockBlurStrength
            onChangedValue: v => ShellState.setSetting("lockBlurStrength", v)
        }

        SettingSlider {
            visible: !ShellState.lockDepthEnabled
            Layout.fillWidth: true
            icon: "󰖔"
            label: I18n.t("lockDimLbl")
            from: 0.10; to: 0.75; step: 0.05; isPercent: true
            value: ShellState.lockDimAmount
            onChangedValue: v => ShellState.setSetting("lockDimAmount", v)
        }

        GridLayout {
            Layout.fillWidth: true
            columns: 2
            rowSpacing: 4
            columnSpacing: 8

            VitrumToggle {
                compact: true
                icon: "󰝚"
                title: I18n.t("lockShowMediaLbl")
                checked: ShellState.lockShowMedia
                onToggled: ShellState.setSetting("lockShowMedia", !ShellState.lockShowMedia)
            }

            VitrumToggle {
                compact: true
                icon: "󰖐"
                accentColor: Theme.tertiary
                title: I18n.t("lockShowWeatherLbl")
                checked: ShellState.lockShowWeather
                onToggled: ShellState.setSetting("lockShowWeather", !ShellState.lockShowWeather)
            }

            VitrumToggle {
                compact: true
                icon: "󰁹"
                accentColor: Theme.primary
                title: I18n.t("lockShowBatteryLbl")
                checked: ShellState.lockShowBattery
                onToggled: ShellState.setSetting("lockShowBattery", !ShellState.lockShowBattery)
            }

            VitrumToggle {
                compact: true
                icon: "󰀄"
                accentColor: Theme.secondary
                title: I18n.t("lockShowAvatarLbl")
                checked: ShellState.lockShowAvatar
                onToggled: ShellState.setSetting("lockShowAvatar", !ShellState.lockShowAvatar)
            }
        }

        ColumnLayout {
            Layout.fillWidth: true
            spacing: 6
            Text { text: I18n.t("lockGreetingLbl"); font.family: Theme.fontUi; font.pixelSize: 11; font.weight: Font.Medium; color: Theme.fgSurfaceVariant }
            RowLayout {
                Layout.fillWidth: true
                spacing: 8
                Rectangle {
                    Layout.fillWidth: true; implicitHeight: 36; radius: Theme.rPill
                    color: Theme.tonalMid
                    border.width: lockGreetIn.activeFocus ? 1.5 : 0
                    border.color: Theme.primary
                    TextInput {
                        id: lockGreetIn
                        anchors.fill: parent
                        anchors.leftMargin: 14; anchors.rightMargin: 14
                        verticalAlignment: TextInput.AlignVCenter
                        font.family: Theme.fontUi; font.pixelSize: 12; color: Theme.fgSurface
                        clip: true
                        text: win.lockGreetingDraft
                        onTextChanged: win.lockGreetingDraft = text
                        Keys.onReturnPressed: ShellState.setSetting("lockGreeting", win.lockGreetingDraft)
                        Text {
                            anchors.verticalCenter: parent.verticalCenter
                            text: I18n.t("lockGreetingPh")
                            font: parent.font; color: Theme.fgSurfaceVariant; opacity: 0.60
                            visible: parent.text.length === 0
                        }
                    }
                }
                Rectangle {
                    implicitWidth: saveGrTxt.implicitWidth + 24; implicitHeight: 36; radius: Theme.rPill
                    color: Theme.primary
                    Text { id: saveGrTxt; anchors.centerIn: parent; text: I18n.t("btnApply"); font.family: Theme.fontUi; font.pixelSize: 12; font.weight: Font.Bold; color: Theme.contrastInk(Theme.primary) }
                    MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: ShellState.setSetting("lockGreeting", win.lockGreetingDraft) }
                }
            }
        }
    }

    // Card 2: Kova SDDM Login Screen (Matugen + Lockscreen 1:1 Sync)
    SettingsCard {
        title: I18n.t("sddmCardTitle")
        subtitle: I18n.t("sddmCardSub")
        icon: "󰍂"
        accentColor: Theme.primary

        headerExtra: RowLayout {
            spacing: 6

            Rectangle {
                implicitWidth: sddmStLbl.implicitWidth + 16
                implicitHeight: 26
                radius: Theme.rPill
                color: win.sddmStatus.active
                    ? Theme.primaryContainer
                    : (win.sddmStatus.installed ? Theme.secondaryContainer : Theme.tonalMid)

                Text {
                    id: sddmStLbl
                    anchors.centerIn: parent
                    text: win.sddmStatus.active
                        ? ("● " + I18n.t("sddmStatusActive"))
                        : (win.sddmStatus.installed ? I18n.t("sddmStatusInstalled") : I18n.t("sddmStatusNotInstalled"))
                    font.family: Theme.fontMono
                    font.pixelSize: 10
                    font.bold: true
                    color: win.sddmStatus.active
                        ? Theme.fgPrimaryContainer
                        : (win.sddmStatus.installed ? Theme.fgSecondaryContainer : Theme.fgSurfaceVariant)
                }
            }

            Rectangle {
                implicitWidth: 28
                implicitHeight: 26
                radius: Theme.rSm
                color: sddmRefM.containsMouse ? Theme.tonalHigh : Theme.tonalMid
                Text { anchors.centerIn: parent; text: "󰑐"; font.family: Theme.fontIcon; font.pixelSize: 13; color: Theme.fgSurface }
                MouseArea { id: sddmRefM; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: win.refreshSddmStatus() }
            }
        }

        // Action buttons row
        Flow {
            Layout.fillWidth: true
            spacing: 8

            // Live Qt6 SDDM Preview (zero root!)
            Rectangle {
                implicitWidth: sddmPrevRow.implicitWidth + 24
                implicitHeight: 36
                radius: Theme.rPill
                color: win.sddmStatus.hasGreeterQt6 ? Theme.primary : Theme.tonalMid
                opacity: win.sddmStatus.hasGreeterQt6 ? (sddmPrevM.containsMouse ? 0.92 : 1.0) : 0.45

                RowLayout {
                    id: sddmPrevRow
                    anchors.centerIn: parent
                    spacing: 7
                    Text { text: "󰈈"; font.family: Theme.fontIcon; font.pixelSize: 14; color: win.sddmStatus.hasGreeterQt6 ? Theme.contrastInk(Theme.primary) : Theme.fgSurfaceVariant }
                    Text { text: I18n.t("sddmPreviewBtn"); font.family: Theme.fontUi; font.pixelSize: 12; font.weight: Font.Bold; color: win.sddmStatus.hasGreeterQt6 ? Theme.contrastInk(Theme.primary) : Theme.fgSurfaceVariant }
                }

                MouseArea {
                    id: sddmPrevM
                    anchors.fill: parent
                    hoverEnabled: true
                    enabled: !!win.sddmStatus.hasGreeterQt6
                    cursorShape: Qt.PointingHandCursor
                    onClicked: Quickshell.execDetached([Quickshell.env("HOME") + "/.local/bin/kova-sddm", "preview"])
                }
            }

            // Install or Sync in interactive Kitty terminal
            Rectangle {
                readonly property string targetCmd: win.sddmStatus.active ? (win.sddmStatus.syncCmd || "") : (win.sddmStatus.installCmd || "")
                implicitWidth: sddmTermRow.implicitWidth + 24
                implicitHeight: 36
                radius: Theme.rPill
                color: sddmTermM.containsMouse ? Theme.tonalHigh : Theme.tonalMid

                RowLayout {
                    id: sddmTermRow
                    anchors.centerIn: parent
                    spacing: 7
                    Text { text: win.sddmStatus.active ? "󰓦" : "󰇚"; font.family: Theme.fontIcon; font.pixelSize: 14; color: Theme.primary }
                    Text {
                        text: win.sddmStatus.active ? I18n.t("sddmSyncBtn") : I18n.t("sddmInstallBtn")
                        font.family: Theme.fontUi; font.pixelSize: 12; font.weight: Font.Medium; color: Theme.fgSurface
                    }
                }

                MouseArea {
                    id: sddmTermM
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: win.runSddmInTerminal(parent.targetCmd)
                }
            }

            // Copy exact doas/sudo command
            Rectangle {
                readonly property string targetCmd: win.sddmStatus.active ? (win.sddmStatus.syncCmd || "") : (win.sddmStatus.installCmd || "")
                implicitWidth: sddmCopyRow.implicitWidth + 20
                implicitHeight: 36
                radius: Theme.rPill
                color: sddmCopyM.containsMouse ? Theme.tonalHigh : Theme.tonalMid

                RowLayout {
                    id: sddmCopyRow
                    anchors.centerIn: parent
                    spacing: 6
                    Text { text: "󰆏"; font.family: Theme.fontIcon; font.pixelSize: 13; color: Theme.fgSurfaceVariant }
                    Text { text: I18n.t("sddmCopyCmdBtn"); font.family: Theme.fontUi; font.pixelSize: 12; font.weight: Font.Medium; color: Theme.fgSurface }
                }

                MouseArea {
                    id: sddmCopyM
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: win.copySddmCmd(parent.targetCmd)
                }
            }
        }

        // Exact auditable command preview box
        Rectangle {
            Layout.fillWidth: true
            implicitHeight: sddmCmdTxt.implicitHeight + 14
            radius: Theme.rSm
            color: Theme.tonalLow

            Text {
                id: sddmCmdTxt
                anchors.left: parent.left; anchors.right: parent.right; anchors.verticalCenter: parent.verticalCenter
                anchors.leftMargin: 12; anchors.rightMargin: 12
                text: "$ " + (win.sddmStatus.active ? (win.sddmStatus.syncCmd || "") : (win.sddmStatus.installCmd || ""))
                font.family: Theme.fontMono
                font.pixelSize: 10
                color: Theme.primary
                elide: Text.ElideMiddle
            }
        }

        Text {
            visible: win.sddmToastMsg.length > 0
            text: "✓ " + win.sddmToastMsg
            font.family: Theme.fontUi
            font.pixelSize: 11
            font.weight: Font.Medium
            color: Theme.primary
        }

        Text {
            visible: !win.sddmStatus.hasGreeterQt6
            text: I18n.t("sddmNoGreeter")
            font.family: Theme.fontUi
            font.pixelSize: 11
            color: Theme.errorColor
            wrapMode: Text.Wrap
            Layout.fillWidth: true
        }

        Text {
            text: I18n.t("sddmHint")
            font.family: Theme.fontMono
            font.pixelSize: 9
            color: Theme.fgSurfaceVariant
            opacity: 0.72
            wrapMode: Text.Wrap
            Layout.fillWidth: true
        }
    }
}
