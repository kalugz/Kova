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
        title: I18n.t("setCardNight")
        icon: "󰈈"
        accentColor: Theme.tertiary

        VitrumToggle {
            icon: "󰈈"
            accentColor: Theme.tertiary
            title: I18n.t("nightLight") + (ShellState.nightLight ? ("  ·  " + ShellState.nightLightTemp + "K") : "")
            checked: ShellState.nightLight
            onToggled: ShellState.toggleNightLight()
        }

        SettingSlider {
            Layout.fillWidth: true
            icon: "󰔏"
            label: I18n.t("setNightTemp")
            from: 2500; to: 6000; step: 100; suffix: " K"
            value: ShellState.nightLightTemp
            onChangedValue: v => ShellState.setNightLightTemp(v)
        }

        VitrumToggle {
            compact: true
            icon: "󰖔"
            title: I18n.t("setAutoNightLight")
            checked: ShellState.autoNightLight
            onToggled: {
                ShellState.setSetting("autoNightLight", !ShellState.autoNightLight);
                ShellState.checkDayNightSchedule();
            }
        }
    }

    // Display Color Calibration Studio ("NVIDIA Control Panel" for Desktop & Laptop — AMD / Intel / NVIDIA)
    SettingsCard {
        id: calibCard
        title: I18n.t("setCardCalib")
        subtitle: I18n.t("setCardCalibSub")
        icon: "󰍹"
        accentColor: Theme.tertiary
        property bool showRgbChannels: false

        headerExtra: RowLayout {
            spacing: 6
            Rectangle {
                implicitWidth: calStLbl.implicitWidth + 14
                implicitHeight: 24
                radius: 12
                color: (ShellState.screenShader === "calibrate" && ShellState.isDisplayCalibrated)
                    ? Theme.primaryContainer
                    : Theme.tonalMid
                Text {
                    id: calStLbl
                    anchors.centerIn: parent
                    text: (ShellState.screenShader === "calibrate" && ShellState.isDisplayCalibrated)
                        ? ("● " + Math.round(ShellState.calBrightness * 100) + "% · Γ " + ShellState.calGamma.toFixed(2))
                        : I18n.t("shaderOffShort")
                    font.family: Theme.fontMono
                    font.pixelSize: 10
                    font.bold: true
                    color: (ShellState.screenShader === "calibrate" && ShellState.isDisplayCalibrated)
                        ? Theme.fgPrimaryContainer
                        : Theme.fgSurfaceVariant
                }
            }
            Rectangle {
                visible: ShellState.isDisplayCalibrated || ShellState.screenShader === "calibrate"
                implicitWidth: calRstLbl.implicitWidth + 14
                implicitHeight: 24
                radius: 12
                color: calRstM.containsMouse ? Theme.errorColor : Qt.rgba(Theme.errorColor.r, Theme.errorColor.g, Theme.errorColor.b, 0.20)
                Text {
                    id: calRstLbl
                    anchors.centerIn: parent
                    text: "󰑐 " + I18n.t("calResetBtn")
                    font.family: Theme.fontUi
                    font.pixelSize: 10
                    font.bold: true
                    color: calRstM.containsMouse ? Theme.contrastInk(Theme.errorColor) : Theme.errorColor
                }
                MouseArea {
                    id: calRstM
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: ShellState.resetDisplayCalibration()
                }
            }
        }

        // 1-Click Calibration Presets
        GridLayout {
            Layout.fillWidth: true
            columns: 3
            rowSpacing: Theme.gapXs
            columnSpacing: Theme.gapXs

            Repeater {
                model: [
                    { name: I18n.t("calPresetNeutral"), icon: "󰈉", b: 1.00, c: 1.00, g: 1.00, v: 1.00, r: 1.00, gr: 1.00, bl: 1.00 },
                    { name: I18n.t("calPresetGaming"),  icon: "󰊴", b: 1.03, c: 1.08, g: 1.10, v: 1.32, r: 1.00, gr: 1.00, bl: 1.00 },
                    { name: I18n.t("calPresetFps"),     icon: "󰓾", b: 1.06, c: 1.12, g: 1.25, v: 1.28, r: 1.00, gr: 1.00, bl: 1.00 },
                    { name: I18n.t("calPresetCinema"),  icon: "󰿎", b: 0.98, c: 1.14, g: 0.94, v: 1.12, r: 1.01, gr: 1.00, bl: 0.98 },
                    { name: I18n.t("calPresetWarm"),    icon: "󰖔", b: 0.94, c: 0.96, g: 1.00, v: 0.88, r: 1.03, gr: 0.96, bl: 0.80 },
                    { name: I18n.t("calPresetDim"),     icon: "󰃞", b: 0.72, c: 1.02, g: 0.95, v: 0.95, r: 1.00, gr: 0.98, bl: 0.94 }
                ]

                Rectangle {
                    id: calPreBtn
                    required property var modelData
                    Layout.fillWidth: true
                    implicitHeight: 34
                    radius: Theme.rSm
                    color: calPreM.containsMouse ? Theme.primaryContainer : Theme.tonalMid
                    Behavior on color { ColorAnimation { duration: ShellState.animMs(100) } }

                    RowLayout {
                        anchors.centerIn: parent
                        spacing: 6
                        Text { text: calPreBtn.modelData.icon; font.family: Theme.fontIcon; font.pixelSize: 13; color: calPreM.containsMouse ? Theme.primary : Theme.fgSurfaceVariant }
                        Text { text: calPreBtn.modelData.name; font.family: Theme.fontUi; font.pixelSize: 11; font.weight: Font.DemiBold; color: calPreM.containsMouse ? Theme.fgPrimaryContainer : Theme.fgSurface }
                    }
                    MouseArea {
                        id: calPreM
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: {
                            const p = calPreBtn.modelData;
                            ShellState.applyDisplayCalPreset(p.name, p.b, p.c, p.g, p.v, p.r, p.gr, p.bl);
                        }
                    }
                }
            }
        }

        // Core 4 NVIDIA-Control-Panel Sliders (Brightness, Contrast, Gamma, Digital Vibrance)
        SettingSlider {
            Layout.fillWidth: true
            icon: "󰃠"
            label: I18n.t("calBrightnessLbl")
            from: 50; to: 130; step: 2; suffix: "%"
            value: Math.round(ShellState.calBrightness * 100)
            onChangedValue: v => ShellState.setDisplayCalProp("calBrightness", v / 100.0)
        }

        SettingSlider {
            Layout.fillWidth: true
            icon: "󰆨"
            label: I18n.t("calContrastLbl")
            from: 70; to: 150; step: 2; suffix: "%"
            value: Math.round(ShellState.calContrast * 100)
            onChangedValue: v => ShellState.setDisplayCalProp("calContrast", v / 100.0)
        }

        SettingSlider {
            Layout.fillWidth: true
            icon: "󰔏"
            label: I18n.t("calGammaLbl")
            from: 0.60; to: 1.80; step: 0.05; suffix: ""
            value: ShellState.calGamma
            onChangedValue: v => ShellState.setDisplayCalProp("calGamma", v)
        }

        SettingSlider {
            Layout.fillWidth: true
            icon: "󰏘"
            label: I18n.t("calVibranceLbl")
            from: 0; to: 160; step: 5; suffix: "%"
            value: Math.round(ShellState.calVibrance * 100)
            onChangedValue: v => ShellState.setDisplayCalProp("calVibrance", v / 100.0)
        }

        // Expandable Per-Channel RGB White Balance
        Rectangle {
            Layout.fillWidth: true
            implicitHeight: 30
            radius: Theme.rSm
            color: rgbTogM.containsMouse ? Theme.tonalHover : Theme.tonalMid
            RowLayout {
                anchors.fill: parent
                anchors.leftMargin: 10
                anchors.rightMargin: 10
                Text { text: "󰏘  " + I18n.t("calRgbToggle"); font.family: Theme.fontUi; font.pixelSize: 11; font.weight: Font.DemiBold; color: Theme.fgSurface; Layout.fillWidth: true }
                Text {
                    text: "R " + Math.round(ShellState.calRed * 100) + "% · G " + Math.round(ShellState.calGreen * 100) + "% · B " + Math.round(ShellState.calBlue * 100) + "%  " + (calibCard.showRgbChannels ? "▾" : "▸")
                    font.family: Theme.fontMono; font.pixelSize: 10; color: Theme.fgSurfaceVariant
                }
            }
            MouseArea { id: rgbTogM; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: calibCard.showRgbChannels = !calibCard.showRgbChannels }
        }

        ColumnLayout {
            visible: calibCard.showRgbChannels
            Layout.fillWidth: true
            spacing: Theme.gapXs

            SettingSlider {
                Layout.fillWidth: true
                label: "Red Channel"
                from: 70; to: 120; step: 2; suffix: "%"
                value: Math.round(ShellState.calRed * 100)
                onChangedValue: v => ShellState.setDisplayCalProp("calRed", v / 100.0)
            }
            SettingSlider {
                Layout.fillWidth: true
                label: "Green Channel"
                from: 70; to: 120; step: 2; suffix: "%"
                value: Math.round(ShellState.calGreen * 100)
                onChangedValue: v => ShellState.setDisplayCalProp("calGreen", v / 100.0)
            }
            SettingSlider {
                Layout.fillWidth: true
                label: "Blue Channel"
                from: 70; to: 120; step: 2; suffix: "%"
                value: Math.round(ShellState.calBlue * 100)
                onChangedValue: v => ShellState.setDisplayCalProp("calBlue", v / 100.0)
            }
        }
    }

    // GPU Screen Shaders & Visual Filters Studio (Hyprland decoration:screen_shader — 0% GPU when Off)
    SettingsCard {
        title: I18n.t("setCardShaders")
        subtitle: I18n.t("setCardShadersSub")
        icon: "󰏘"
        accentColor: Theme.primary

        headerExtra: RowLayout {
            spacing: 6
            Rectangle {
                implicitWidth: shStLbl.implicitWidth + 14
                implicitHeight: 24
                radius: 12
                color: ShellState.screenShader !== "off" ? Theme.primaryContainer : Theme.tonalMid
                Text {
                    id: shStLbl
                    anchors.centerIn: parent
                    text: ShellState.screenShader !== "off"
                        ? ("● " + ShellState.shaderMeta(ShellState.screenShader).name)
                        : I18n.t("shaderOffShort")
                    font.family: Theme.fontMono
                    font.pixelSize: 10
                    font.bold: true
                    color: ShellState.screenShader !== "off" ? Theme.fgPrimaryContainer : Theme.fgSurfaceVariant
                }
            }
            Rectangle {
                visible: ShellState.screenShader !== "off"
                implicitWidth: shOffLbl.implicitWidth + 14
                implicitHeight: 24
                radius: 12
                color: shOffM.containsMouse ? Theme.errorColor : Qt.rgba(Theme.errorColor.r, Theme.errorColor.g, Theme.errorColor.b, 0.20)
                Text {
                    id: shOffLbl
                    anchors.centerIn: parent
                    text: "󰅖 " + I18n.t("shaderResetBtn")
                    font.family: Theme.fontUi
                    font.pixelSize: 10
                    font.bold: true
                    color: shOffM.containsMouse ? Theme.contrastInk(Theme.errorColor) : Theme.errorColor
                }
                MouseArea {
                    id: shOffM
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: ShellState.applyScreenShader("off")
                }
            }
        }

        GridLayout {
            Layout.fillWidth: true
            columns: 3
            rowSpacing: Theme.gapSm
            columnSpacing: Theme.gapSm

            Repeater {
                model: [
                    { id: "off",           icon: "󰈉", title: I18n.t("shaderOptOff"),      sub: "0% GPU" },
                    { id: "vibrance",      icon: "󰏘", title: "Digital Vibrance",          sub: I18n.t("shaderSubVibrance") },
                    { id: "grayscale",     icon: "󰆗", title: "Grayscale Focus",           sub: I18n.t("shaderSubGray") },
                    { id: "warm_paper",    icon: "󰖔", title: "Warm Paper",                sub: I18n.t("shaderSubPaper") },
                    { id: "crt",           icon: "󰟴", title: "Retro CRT",                 sub: I18n.t("shaderSubCrt") },
                    { id: "high_contrast", icon: "󰆨", title: "High Contrast",             sub: I18n.t("shaderSubContrast") },
                    { id: "protanopia",    icon: "󰈈", title: "Protanopia",                sub: I18n.t("shaderSubColorblind") },
                    { id: "deuteranopia",  icon: "󰈈", title: "Deuteranopia",              sub: I18n.t("shaderSubColorblind") },
                    { id: "tritanopia",    icon: "󰈈", title: "Tritanopia",                sub: I18n.t("shaderSubColorblind") }
                ]

                Rectangle {
                    id: shCard
                    required property var modelData
                    readonly property bool isSel: ShellState.screenShader === modelData.id
                    Layout.fillWidth: true
                    implicitHeight: 54
                    radius: Theme.rMd
                    color: isSel ? Theme.primaryContainer : (shCardM.containsMouse ? Theme.tonalHover : Theme.tonalMid)
                    border.width: isSel ? 1 : 0
                    border.color: Qt.rgba(Theme.primary.r, Theme.primary.g, Theme.primary.b, 0.55)
                    Behavior on color { ColorAnimation { duration: ShellState.animMs(110) } }

                    RowLayout {
                        anchors.fill: parent
                        anchors.leftMargin: 10
                        anchors.rightMargin: 8
                        spacing: 8

                        Text {
                            text: shCard.modelData.icon
                            font.family: Theme.fontIcon
                            font.pixelSize: 17
                            color: shCard.isSel ? Theme.primary : Theme.fgSurfaceVariant
                        }

                        ColumnLayout {
                            Layout.fillWidth: true
                            spacing: 1
                            Text {
                                text: shCard.modelData.title
                                font.family: Theme.fontUi
                                font.pixelSize: 11
                                font.weight: shCard.isSel ? Font.Bold : Font.DemiBold
                                color: shCard.isSel ? Theme.fgPrimaryContainer : Theme.fgSurface
                                elide: Text.ElideRight
                                Layout.fillWidth: true
                            }
                            Text {
                                text: shCard.modelData.sub
                                font.family: Theme.fontUi
                                font.pixelSize: 9
                                color: shCard.isSel ? Theme.fgPrimaryContainer : Theme.fgSurfaceVariant
                                opacity: 0.78
                                elide: Text.ElideRight
                                Layout.fillWidth: true
                            }
                        }
                    }

                    MouseArea {
                        id: shCardM
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: ShellState.applyScreenShader(shCard.modelData.id)
                    }
                }
            }
        }

        SettingSlider {
            visible: ShellState.screenShader !== "off" && ShellState.screenShader !== "calibrate"
            readonly property var shMeta: ShellState.shaderMeta(ShellState.screenShader)
            Layout.fillWidth: true
            icon: "󰓅"
            label: I18n.t("shaderStrengthLbl") + " (" + shMeta.name + ")"
            from: shMeta.min
            to: shMeta.max
            step: shMeta.step
            suffix: shMeta.suffix
            value: ShellState.screenShaderStrength
            onChangedValue: v => ShellState.setScreenShaderStrength(v)
        }
    }

    SettingsCard {
        visible: ShellState.displayPanelEnabled
        title: I18n.t("dispMonitorsTitle")
        icon: "󰍹"
        accentColor: Theme.secondary

        headerExtra: RowLayout {
            spacing: 6
            Rectangle {
                implicitWidth: refDispLbl.implicitWidth + 16
                implicitHeight: 26; radius: Theme.rSm; color: Theme.tonalMid
                Text { id: refDispLbl; anchors.centerIn: parent; text: "󰑐 " + I18n.t("dispRefresh"); font.family: Theme.fontUi; font.pixelSize: 11; color: Theme.fgSurface }
                MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: win.refreshDisplays() }
            }
            Rectangle {
                implicitWidth: saveDispLbl.implicitWidth + 18
                implicitHeight: 26; radius: Theme.rSm; color: Theme.primary
                Text { id: saveDispLbl; anchors.centerIn: parent; text: "󰆓 " + I18n.t("dispSaveLua"); font.family: Theme.fontUi; font.pixelSize: 11; font.weight: Font.DemiBold; color: Theme.fgPrimary }
                MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: win.saveMonitorsLua() }
            }
        }

        Rectangle {
            visible: win.dispToastMsg.length > 0
            Layout.fillWidth: true
            implicitHeight: 28
            radius: Theme.rSm
            color: Theme.primaryContainer
            Text { anchors.centerIn: parent; text: "󰄬  " + win.dispToastMsg; font.family: Theme.fontUi; font.pixelSize: 11; font.weight: Font.Medium; color: Theme.fgPrimaryContainer }
        }

        Repeater {
            model: win.displayMonitors

            delegate: Rectangle {
                id: monCard
                required property var modelData
                Layout.fillWidth: true
                implicitHeight: monCol.implicitHeight + 22
                radius: Theme.rMd
                color: Theme.tonalMid

                ColumnLayout {
                    id: monCol
                    anchors.fill: parent
                    anchors.margins: 11
                    spacing: 8

                    RowLayout {
                        Layout.fillWidth: true
                        spacing: 8
                        Text { text: "󰍹"; font.family: Theme.fontIcon; font.pixelSize: 16; color: monCard.modelData.disabled ? Theme.outline : Theme.primary }
                        ColumnLayout {
                            Layout.fillWidth: true
                            spacing: 1
                            Text {
                                text: monCard.modelData.name + (monCard.modelData.label ? ("  ·  " + monCard.modelData.label) : "")
                                font.family: Theme.fontUi; font.pixelSize: 12; font.weight: Font.DemiBold
                                color: monCard.modelData.disabled ? Theme.fgSurfaceVariant : Theme.fgSurface
                                elide: Text.ElideRight; Layout.fillWidth: true
                            }
                            Text {
                                text: monCard.modelData.disabled
                                    ? I18n.t("dispDisabled")
                                    : (monCard.modelData.width + "×" + monCard.modelData.height + " @ " + monCard.modelData.refreshLabel + "  ·  " + monCard.modelData.scale + "×  ·  " + monCard.modelData.x + "×" + monCard.modelData.y)
                                font.family: Theme.fontMono; font.pixelSize: 10; color: Theme.fgSurfaceVariant
                            }
                        }

                        Rectangle {
                            visible: !monCard.modelData.disabled
                            implicitWidth: vrrLbl.implicitWidth + 14; implicitHeight: 24; radius: Theme.rSm
                            color: monCard.modelData.vrr ? Theme.primaryContainer : Theme.tonalHigh
                            Text { id: vrrLbl; anchors.centerIn: parent; text: I18n.t("dispVrr") + (monCard.modelData.vrr ? " ON" : ""); font.family: Theme.fontMono; font.pixelSize: 10; font.bold: monCard.modelData.vrr; color: monCard.modelData.vrr ? Theme.fgPrimaryContainer : Theme.fgSurfaceVariant }
                            MouseArea {
                                anchors.fill: parent; cursorShape: Qt.PointingHandCursor
                                onClicked: {
                                    const m = monCard.modelData;
                                    win.applyMonitorCfg(m, m.width + "x" + m.height + "@" + m.refresh, m.x + "x" + m.y, m.scale, !m.vrr);
                                }
                            }
                        }

                        Rectangle {
                            visible: monCard.modelData.canDisable
                            implicitWidth: enLbl.implicitWidth + 16; implicitHeight: 24; radius: Theme.rSm
                            color: monCard.modelData.disabled ? Theme.tonalHigh : Theme.primaryContainer
                            Text { id: enLbl; anchors.centerIn: parent; text: monCard.modelData.disabled ? I18n.t("dispDisabled") : I18n.t("dispEnabled"); font.family: Theme.fontUi; font.pixelSize: 10; font.weight: Font.DemiBold; color: monCard.modelData.disabled ? Theme.errorColor : Theme.fgPrimaryContainer }
                            MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: win.toggleMonitorEnabled(monCard.modelData) }
                        }
                    }

                    RowLayout {
                        visible: !monCard.modelData.disabled && (monCard.modelData.rates || []).length > 0
                        Layout.fillWidth: true
                        spacing: 8
                        Text { text: I18n.t("dispHz"); font.family: Theme.fontUi; font.pixelSize: 11; color: Theme.fgSurfaceVariant; Layout.preferredWidth: 76 }
                        SegmentedControl {
                            compact: true
                            model: (monCard.modelData.rates || []).map(r => ({ id: r.exact, label: r.label }))
                            currentValue: {
                                const rs = monCard.modelData.rates || [];
                                for (let i = 0; i < rs.length; i++) {
                                    if (Math.abs(monCard.modelData.refresh - rs[i].hz) < 1.2) return rs[i].exact;
                                }
                                return "";
                            }
                            onSelected: exactHz => {
                                const m = monCard.modelData;
                                win.applyMonitorCfg(m, m.width + "x" + m.height + "@" + exactHz, m.x + "x" + m.y, m.scale, m.vrr);
                            }
                        }
                    }

                    RowLayout {
                        visible: !monCard.modelData.disabled
                        Layout.fillWidth: true
                        spacing: 8
                        Text { text: I18n.t("dispScale"); font.family: Theme.fontUi; font.pixelSize: 11; color: Theme.fgSurfaceVariant; Layout.preferredWidth: 76 }
                        SegmentedControl {
                            compact: true
                            model: [
                                { id: 1.0,  label: "1.0×" },
                                { id: 1.25, label: "1.25×" },
                                { id: 1.5,  label: "1.5×" },
                                { id: 1.75, label: "1.75×" },
                                { id: 2.0,  label: "2.0×" }
                            ]
                            currentValue: Math.round(monCard.modelData.scale * 4) / 4
                            onSelected: sc => {
                                const m = monCard.modelData;
                                win.applyMonitorCfg(m, m.width + "x" + m.height + "@" + m.refresh, m.x + "x" + m.y, sc, m.vrr);
                            }
                        }
                    }

                    RowLayout {
                        visible: !monCard.modelData.disabled && win.displayMonitors.length > 1
                        Layout.fillWidth: true
                        spacing: 8
                        Text { text: I18n.t("dispPosition"); font.family: Theme.fontUi; font.pixelSize: 11; color: Theme.fgSurfaceVariant; Layout.preferredWidth: 76 }
                        RowLayout {
                            spacing: 6
                            Repeater {
                                model: [
                                    { pos: "auto-left",  label: I18n.t("dispPosLeft") },
                                    { pos: "auto-right", label: I18n.t("dispPosRight") },
                                    { pos: "auto",       label: I18n.t("dispPosAuto") }
                                ]
                                Rectangle {
                                    id: posPill
                                    required property var modelData
                                    implicitWidth: posTxt.implicitWidth + 18; implicitHeight: 26; radius: Theme.rSm; color: Theme.tonalHigh
                                    Text { id: posTxt; anchors.centerIn: parent; text: posPill.modelData.label; font.family: Theme.fontUi; font.pixelSize: 11; color: Theme.fgSurface }
                                    MouseArea {
                                        anchors.fill: parent; cursorShape: Qt.PointingHandCursor
                                        onClicked: {
                                            const m = monCard.modelData;
                                            win.applyMonitorCfg(m, m.width + "x" + m.height + "@" + m.refresh, posPill.modelData.pos, m.scale, m.vrr);
                                        }
                                    }
                                }
                            }
                        }
                    }
                }
            }
        }

        Rectangle {
            Layout.fillWidth: true
            implicitHeight: 38
            radius: Theme.rMd
            color: nwgMouse.containsMouse ? Theme.tonalHigh : Theme.tonalMid
            RowLayout {
                anchors.centerIn: parent
                spacing: 7
                Text { text: "󰍹"; font.family: Theme.fontIcon; font.pixelSize: 15; color: Theme.primary }
                Text { text: I18n.t("setOpenDisplays"); font.family: Theme.fontUi; font.pixelSize: 12; font.weight: Font.Medium; color: Theme.fgSurface }
            }
            MouseArea { id: nwgMouse; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: { ShellState.closeAll(); ShellState.runCommand(["nwg-displays"]); } }
        }
    }

    // Card: Monitor Profiles & Quick 1-Click Layouts
    SettingsCard {
        visible: ShellState.displayPanelEnabled
        title: I18n.t("dispProfilesTitle")
        subtitle: I18n.t("dispProfilesSub")
        icon: "󰍺"
        accentColor: Theme.primary

        // 1-Click Built-in Multi-Monitor Presets
        Flow {
            visible: win.displayMonitors.length >= 2
            Layout.fillWidth: true
            spacing: 8

            Repeater {
                model: [
                    { id: "all-dual",         icon: "󰍺", label: I18n.t("dispPresetDual") },
                    { id: "single-primary",   icon: "󰊴", label: I18n.t("dispPresetPrimary") },
                    { id: "single-secondary", icon: "󰍹", label: I18n.t("dispPresetSecondary") }
                ]

                delegate: Rectangle {
                    id: dpPresetChip
                    required property var modelData
                    implicitWidth: dpPreRow.implicitWidth + 22
                    implicitHeight: 34
                    radius: Theme.rPill
                    color: dpPreM.containsMouse ? Theme.primary : Theme.tonalMid
                    Behavior on color { ColorAnimation { duration: 110 } }

                    RowLayout {
                        id: dpPreRow
                        anchors.centerIn: parent
                        spacing: 6
                        Text { text: dpPresetChip.modelData.icon; font.family: Theme.fontIcon; font.pixelSize: 13; color: dpPreM.containsMouse ? Theme.contrastInk(Theme.primary) : Theme.primary }
                        Text { text: dpPresetChip.modelData.label; font.family: Theme.fontUi; font.pixelSize: 11; font.weight: Font.DemiBold; color: dpPreM.containsMouse ? Theme.contrastInk(Theme.primary) : Theme.fgSurface }
                    }

                    MouseArea {
                        id: dpPreM
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: win.applyDisplayPreset(dpPresetChip.modelData.id)
                    }
                }
            }
        }

        // Save Current Layout as Custom Profile
        RowLayout {
            Layout.fillWidth: true
            spacing: 8

            Rectangle {
                Layout.fillWidth: true
                implicitHeight: 34
                radius: Theme.rPill
                color: Theme.tonalMid
                border.width: dpNameIn.activeFocus ? 1.5 : 0
                border.color: Theme.primary

                TextInput {
                    id: dpNameIn
                    anchors.fill: parent
                    anchors.leftMargin: 14; anchors.rightMargin: 14
                    verticalAlignment: TextInput.AlignVCenter
                    font.family: Theme.fontUi; font.pixelSize: 12; color: Theme.fgSurface
                    clip: true
                    text: win.dispProfileDraft
                    onTextChanged: win.dispProfileDraft = text
                    Keys.onReturnPressed: win.saveDisplayProfile()
                    Text {
                        anchors.verticalCenter: parent.verticalCenter
                        text: I18n.t("dispProfileNamePh")
                        font: parent.font; color: Theme.fgSurfaceVariant; opacity: 0.60
                        visible: parent.text.length === 0
                    }
                }
            }

            Rectangle {
                implicitWidth: dpSaveTxt.implicitWidth + 22
                implicitHeight: 34
                radius: Theme.rPill
                color: Theme.primary
                Text { id: dpSaveTxt; anchors.centerIn: parent; text: "󰆓 " + I18n.t("dispProfileSaveBtn"); font.family: Theme.fontUi; font.pixelSize: 11; font.weight: Font.Bold; color: Theme.contrastInk(Theme.primary) }
                MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: win.saveDisplayProfile() }
            }
        }

        // Saved Custom Display Profiles
        Flow {
            visible: win.displayProfiles.length > 0
            Layout.fillWidth: true
            spacing: 8

            Repeater {
                model: win.displayProfiles

                delegate: Rectangle {
                    id: savedDpCard
                    required property var modelData
                    implicitWidth: savedDpRow.implicitWidth + 18
                    implicitHeight: 40
                    radius: Theme.rMd
                    color: savedDpM.containsMouse ? Theme.tonalHigh : Theme.tonalLow

                    RowLayout {
                        id: savedDpRow
                        anchors.centerIn: parent
                        spacing: 10

                        ColumnLayout {
                            spacing: 0
                            Text { text: savedDpCard.modelData.name || "Profile"; font.family: Theme.fontUi; font.pixelSize: 11; font.weight: Font.DemiBold; color: Theme.fgSurface }
                            Text { text: savedDpCard.modelData.summary || ""; font.family: Theme.fontMono; font.pixelSize: 9; color: Theme.fgSurfaceVariant }
                        }

                        Rectangle {
                            implicitWidth: 22; implicitHeight: 22; radius: 11
                            color: dpDelM.containsMouse ? Qt.rgba(Theme.errorColor.r, Theme.errorColor.g, Theme.errorColor.b, 0.25) : "transparent"
                            Text { anchors.centerIn: parent; text: "󰅖"; font.family: Theme.fontIcon; font.pixelSize: 11; color: dpDelM.containsMouse ? Theme.errorColor : Theme.fgSurfaceVariant }
                            MouseArea { id: dpDelM; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: win.deleteDisplayProfile(savedDpCard.modelData.id) }
                        }
                    }

                    MouseArea {
                        id: savedDpM
                        anchors.fill: parent
                        anchors.rightMargin: 28
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: win.applyDisplayProfile(savedDpCard.modelData.id)
                    }
                }
            }
        }
    }

    // Card: Graphical Workspace-to-Monitor Pinning (1..10 -> user_workspaces.lua)
    SettingsCard {
        visible: ShellState.displayPanelEnabled
        title: I18n.t("dispWsTitle")
        subtitle: I18n.t("dispWsSub")
        icon: "󰖯"
        accentColor: Theme.tertiary

        headerExtra: RowLayout {
            spacing: 6

            Rectangle {
                visible: win.displayMonitors.length >= 2
                implicitWidth: wsSplitLbl.implicitWidth + 14; implicitHeight: 26; radius: Theme.rSm
                color: wsSplitM.containsMouse ? Theme.primary : Theme.tonalMid
                Text { id: wsSplitLbl; anchors.centerIn: parent; text: I18n.t("dispWsSplit"); font.family: Theme.fontUi; font.pixelSize: 10; font.weight: Font.DemiBold; color: wsSplitM.containsMouse ? Theme.contrastInk(Theme.primary) : Theme.fgSurface }
                MouseArea { id: wsSplitM; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: win.applyWorkspacePreset("split") }
            }

            Rectangle {
                implicitWidth: wsPersLbl.implicitWidth + 14; implicitHeight: 26; radius: Theme.rSm
                color: win.displayWsPersistent ? Theme.primaryContainer : Theme.tonalMid
                Text { id: wsPersLbl; anchors.centerIn: parent; text: I18n.t("dispWsPersistent"); font.family: Theme.fontUi; font.pixelSize: 10; font.weight: Font.DemiBold; color: win.displayWsPersistent ? Theme.fgPrimaryContainer : Theme.fgSurfaceVariant }
                MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: win.toggleWorkspacePersistent() }
            }

            Rectangle {
                implicitWidth: wsClrLbl.implicitWidth + 14; implicitHeight: 26; radius: Theme.rSm
                color: Theme.tonalMid
                Text { id: wsClrLbl; anchors.centerIn: parent; text: I18n.t("dispWsClear"); font.family: Theme.fontUi; font.pixelSize: 10; color: Theme.fgSurfaceVariant }
                MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: win.applyWorkspacePreset("clear") }
            }
        }

        GridLayout {
            Layout.fillWidth: true
            columns: 5
            columnSpacing: 8
            rowSpacing: 8

            Repeater {
                model: [1, 2, 3, 4, 5, 6, 7, 8, 9, 10]

                delegate: Rectangle {
                    id: wsTile
                    required property int modelData
                    readonly property string pinnedMon: String((win.displayWorkspaces && win.displayWorkspaces[String(modelData)]) || "")
                    readonly property int monIdx: {
                        if (!pinnedMon) return -1;
                        for (let i = 0; i < win.displayMonitors.length; i++) {
                            if (win.displayMonitors[i].name === pinnedMon) return i;
                        }
                        return 0;
                    }
                    Layout.fillWidth: true
                    implicitHeight: 50
                    radius: Theme.rMd
                    color: monIdx === 0
                        ? Theme.primaryContainer
                        : (monIdx >= 1 ? Theme.secondaryContainer : (wsTileM.containsMouse ? Theme.tonalHigh : Theme.tonalMid))
                    Behavior on color { ColorAnimation { duration: 110 } }

                    ColumnLayout {
                        anchors.centerIn: parent
                        spacing: 2

                        Text {
                            Layout.alignment: Qt.AlignHCenter
                            text: "WS " + wsTile.modelData
                            font.family: Theme.fontMono
                            font.pixelSize: 11
                            font.bold: true
                            color: wsTile.monIdx === 0
                                ? Theme.fgPrimaryContainer
                                : (wsTile.monIdx >= 1 ? Theme.fgSecondaryContainer : Theme.fgSurface)
                        }

                        Text {
                            Layout.alignment: Qt.AlignHCenter
                            text: wsTile.pinnedMon || I18n.t("dispWsAuto")
                            font.family: Theme.fontMono
                            font.pixelSize: 9
                            color: wsTile.monIdx === 0
                                ? Theme.fgPrimaryContainer
                                : (wsTile.monIdx >= 1 ? Theme.fgSecondaryContainer : Theme.fgSurfaceVariant)
                            opacity: wsTile.pinnedMon ? 0.92 : 0.65
                        }
                    }

                    MouseArea {
                        id: wsTileM
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: win.cycleWorkspaceMonitor(wsTile.modelData)
                    }
                }
            }
        }

        Text {
            text: I18n.t("dispWsHint")
            font.family: Theme.fontMono
            font.pixelSize: 9
            color: Theme.fgSurfaceVariant
            opacity: 0.72
            wrapMode: Text.Wrap
            Layout.fillWidth: true
        }
    }

    SettingsCard {
        visible: ShellState.displayPanelEnabled
        title: I18n.t("dispDdcTitle")
        icon: "󰃠"

        Repeater {
            model: win.ddcDisplays
            SettingSlider {
                required property var modelData
                Layout.fillWidth: true
                icon: "󰃠"
                label: modelData.model
                from: 5; to: 100; step: 5; suffix: "%"
                value: modelData.brightness
                onChangedValue: v => win.scheduleDdcBrightness(modelData.num, v)
            }
        }

        Text {
            visible: !win.hasDdcutil || win.ddcProbing || win.ddcDisplays.length === 0
            Layout.fillWidth: true
            wrapMode: Text.WordWrap
            text: !win.hasDdcutil
                ? I18n.t("dispDdcMissing")
                : (win.ddcProbing ? I18n.t("dispDdcLoading") : (win.ddcReason || I18n.t("dispDdcNone")))
            font.family: Theme.fontUi
            font.pixelSize: 11
            color: Theme.fgSurfaceVariant
            opacity: 0.85
        }
    }
}
