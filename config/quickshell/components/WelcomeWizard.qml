import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Wayland
import "../services"

PanelWindow {
    id: wizWin

    // Kova Use-First Interactive Onboarding & Quick-Start Tutorial — Material 3 Expressive
    WlrLayershell.namespace: "quickshell-glass-welcome"
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.keyboardFocus: WlrKeyboardFocus.OnDemand
    exclusionMode: ExclusionMode.Ignore

    implicitWidth: 820
    implicitHeight: 650
    color: "transparent"

    property bool entered: false
    // Use-first flow: 0 = Language & Keyboard, 1 = How to Use Kova (Tutorial), 2 = Look & Bar, 3 = Theme & Weather
    property int step: 0

    Component.onCompleted: Qt.callLater(() => { entered = true; })
    onStepChanged: stepAnim.restart()

    FocusScope {
        anchors.fill: parent
        focus: true
        Keys.onEscapePressed: ShellState.finishWelcome()

        Rectangle {
            anchors.centerIn: parent
            width: 804
            height: 634
            radius: Theme.rXl
            color: Theme.panelBg
            clip: true

            opacity: wizWin.entered ? 1.0 : 0.0
            scale: wizWin.entered ? 1.0 : 0.95
            Behavior on opacity { NumberAnimation { duration: ShellState.animMs(140); easing.type: Easing.OutCubic } }
            Behavior on scale { NumberAnimation { duration: ShellState.animMs(190); easing.type: Easing.OutExpo } }

            ColumnLayout {
                anchors.fill: parent
                anchors.margins: 24
                spacing: 14

                // ======================================================
                // HERO HEADER: Distro Glyph + Title + 5-Lang Switch + Close
                // ======================================================
                RowLayout {
                    Layout.fillWidth: true
                    spacing: 12

                    Rectangle {
                        implicitWidth: 46
                        implicitHeight: 46
                        radius: 14
                        color: Theme.primaryContainer
                        Text {
                            anchors.centerIn: parent
                            text: "󰅶"
                            font.family: Theme.fontIcon
                            font.pixelSize: 24
                            color: Theme.fgPrimaryContainer
                        }
                    }

                    ColumnLayout {
                        Layout.fillWidth: true
                        spacing: 3

                        RowLayout {
                            spacing: 8
                            Text {
                                text: I18n.t("welcomeTitle")
                                font.family: Theme.fontUi
                                font.pixelSize: 21
                                font.weight: Font.Bold
                                color: Theme.fgSurface
                            }
                            Rectangle {
                                implicitWidth: distBadge.implicitWidth + 14
                                implicitHeight: 22
                                radius: 11
                                color: Theme.primaryContainer
                                Text {
                                    id: distBadge
                                    anchors.centerIn: parent
                                    text: ShellState.distroIcon + " " + ShellState.distroName
                                    font.family: Theme.fontMono
                                    font.pixelSize: 10
                                    font.bold: true
                                    color: Theme.fgPrimaryContainer
                                }
                            }
                        }

                        Text {
                            text: I18n.t("welcomeSub")
                            font.family: Theme.fontUi
                            font.pixelSize: 12
                            color: Theme.fgSurfaceVariant
                            elide: Text.ElideRight
                            Layout.fillWidth: true
                        }
                    }

                    SegmentedControl {
                        Layout.fillWidth: false
                        implicitWidth: 210
                        compact: true
                        model: [
                            { id: "en", label: "EN" },
                            { id: "pl", label: "PL" },
                            { id: "fr", label: "FR" },
                            { id: "de", label: "DE" },
                            { id: "es", label: "ES" }
                        ]
                        currentValue: ShellState.lang
                        onSelected: langId => ShellState.setLang(langId)
                    }

                    Rectangle {
                        implicitWidth: 32; implicitHeight: 32; radius: 16
                        color: wClsM.containsMouse ? Theme.tonalHover : Theme.tonalMid
                        Text { anchors.centerIn: parent; text: "󰅖"; font.family: Theme.fontIcon; font.pixelSize: 14; color: Theme.fgSurface }
                        MouseArea { id: wClsM; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: ShellState.finishWelcome() }
                    }
                }

                // ======================================================
                // 4-STEP PROGRESS BAR
                // ======================================================
                RowLayout {
                    Layout.fillWidth: true
                    spacing: 7

                    Repeater {
                        model: [
                            { idx: 0, num: "1", label: I18n.t("welcomeStep1") },
                            { idx: 1, num: "2", label: I18n.t("welcomeStep2") },
                            { idx: 2, num: "3", label: I18n.t("welcomeStep3") },
                            { idx: 3, num: "4", label: I18n.t("welcomeStep4") }
                        ]

                        Rectangle {
                            id: stepPill
                            required property var modelData
                            readonly property bool isCurrent: wizWin.step === modelData.idx
                            readonly property bool isDone: wizWin.step > modelData.idx

                            Layout.fillWidth: true
                            implicitHeight: 36
                            radius: Theme.rMd
                            color: isCurrent
                                ? Theme.primaryContainer
                                : (isDone ? Qt.rgba(Theme.primary.r, Theme.primary.g, Theme.primary.b, 0.14) : Theme.tonalLow)
                            Behavior on color { ColorAnimation { duration: ShellState.animMs(130) } }

                            RowLayout {
                                anchors.centerIn: parent
                                spacing: 7

                                Rectangle {
                                    implicitWidth: 19; implicitHeight: 19; radius: 10
                                    color: stepPill.isCurrent || stepPill.isDone ? Theme.primary : Theme.tonalHigh
                                    Text {
                                        anchors.centerIn: parent
                                        text: stepPill.isDone ? "󰄬" : stepPill.modelData.num
                                        font.family: stepPill.isDone ? Theme.fontIcon : Theme.fontMono
                                        font.pixelSize: 10
                                        font.bold: true
                                        color: stepPill.isCurrent || stepPill.isDone ? Theme.contrastInk(Theme.primary) : Theme.fgSurfaceVariant
                                    }
                                }

                                Text {
                                    text: stepPill.modelData.label
                                    font.family: Theme.fontUi
                                    font.pixelSize: 11
                                    font.weight: stepPill.isCurrent ? Font.Bold : Font.Medium
                                    color: stepPill.isCurrent ? Theme.fgPrimaryContainer : Theme.fgSurface
                                }
                            }

                            MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: wizWin.step = stepPill.modelData.idx }
                        }
                    }
                }

                // ======================================================
                // ANIMATED STEP CONTENT CONTAINER
                // ======================================================
                Item {
                    id: stepBody
                    Layout.fillWidth: true
                    Layout.fillHeight: true
                    clip: true

                    transform: Translate { id: stepSlideTx; x: 0 }

                    ParallelAnimation {
                        id: stepAnim
                        NumberAnimation { target: stepBody; property: "opacity"; from: 0.0; to: 1.0; duration: ShellState.animMs(140); easing.type: Easing.OutCubic }
                        NumberAnimation { target: stepSlideTx; property: "x"; from: 16; to: 0; duration: ShellState.animMs(185); easing.type: Easing.OutExpo }
                    }

                    // ------------------------------------------------------
                    // STEP 0: LANGUAGE, LIVE KEYBOARD LAYOUT & DEVICE
                    // ------------------------------------------------------
                    ColumnLayout {
                        anchors.fill: parent
                        visible: wizWin.step === 0
                        spacing: 11

                        Text { text: I18n.t("welcomeLangTitle"); font.family: Theme.fontUi; font.pixelSize: 12; font.weight: Font.DemiBold; color: Theme.fgSurfaceVariant }

                        RowLayout {
                            Layout.fillWidth: true
                            spacing: 8

                            Repeater {
                                model: [
                                    { id: "en", label: "English" },
                                    { id: "pl", label: "Polski" },
                                    { id: "fr", label: "Français" },
                                    { id: "de", label: "Deutsch" },
                                    { id: "es", label: "Español" }
                                ]

                                Rectangle {
                                    id: langCard
                                    required property var modelData
                                    readonly property bool sel: ShellState.lang === modelData.id
                                    Layout.fillWidth: true
                                    implicitHeight: 38
                                    radius: Theme.rMd
                                    color: sel ? Theme.primaryContainer : (langM.containsMouse ? Theme.tonalHover : Theme.tonalLow)
                                    Behavior on color { ColorAnimation { duration: ShellState.animMs(100) } }

                                    Text {
                                        anchors.centerIn: parent
                                        text: langCard.modelData.label
                                        font.family: Theme.fontUi
                                        font.pixelSize: 12
                                        font.weight: langCard.sel ? Font.Bold : Font.Medium
                                        color: langCard.sel ? Theme.fgPrimaryContainer : Theme.fgSurface
                                    }

                                    MouseArea { id: langM; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: ShellState.setLang(langCard.modelData.id) }
                                }
                            }
                        }

                        RowLayout {
                            Layout.fillWidth: true
                            spacing: 8
                            Text { text: I18n.t("welcomeKbTitle"); font.family: Theme.fontUi; font.pixelSize: 12; font.weight: Font.DemiBold; color: Theme.fgSurfaceVariant }
                            Rectangle {
                                implicitWidth: activeKbLbl.implicitWidth + 14; implicitHeight: 20; radius: 10
                                color: Theme.primaryContainer
                                Text {
                                    id: activeKbLbl
                                    anchors.centerIn: parent
                                    text: "XKB: " + (ShellState.kbLayout || "us").toUpperCase()
                                    font.family: Theme.fontMono; font.pixelSize: 10; font.bold: true
                                    color: Theme.fgPrimaryContainer
                                }
                            }
                            Item { Layout.fillWidth: true }
                        }

                        Text {
                            Layout.fillWidth: true
                            text: I18n.t("welcomeKbSub")
                            font.family: Theme.fontUi; font.pixelSize: 11; color: Theme.fgSurfaceVariant
                        }

                        GridLayout {
                            Layout.fillWidth: true
                            columns: 6
                            rowSpacing: 6
                            columnSpacing: 6

                            Repeater {
                                model: [
                                    { id: "us", lbl: "US (QWERTY)" },
                                    { id: "gb", lbl: "UK (GB)" },
                                    { id: "fr", lbl: "FR (AZERTY)" },
                                    { id: "de", lbl: "DE (QWERTZ)" },
                                    { id: "es", lbl: "ES (Español)" },
                                    { id: "pl", lbl: "PL (Polski)" },
                                    { id: "it", lbl: "IT (Italiano)" },
                                    { id: "pt", lbl: "PT (Portug.)" },
                                    { id: "br", lbl: "BR (ABNT2)" },
                                    { id: "se", lbl: "SE (Svenska)" },
                                    { id: "ru", lbl: "RU (Русский)" },
                                    { id: "ua", lbl: "UA (Укр.)" }
                                ]

                                Rectangle {
                                    id: kbChip
                                    required property var modelData
                                    readonly property bool sel: (ShellState.kbLayout || "us").toLowerCase() === modelData.id
                                    Layout.fillWidth: true
                                    implicitHeight: 34
                                    radius: Theme.rSm
                                    color: sel ? Theme.primary : (kbM.containsMouse ? Theme.tonalHover : Theme.tonalLow)
                                    Behavior on color { ColorAnimation { duration: ShellState.animMs(100) } }

                                    Text {
                                        anchors.centerIn: parent
                                        text: kbChip.modelData.lbl
                                        font.family: Theme.fontUi
                                        font.pixelSize: 11
                                        font.weight: kbChip.sel ? Font.Bold : Font.Medium
                                        color: kbChip.sel ? Theme.contrastInk(Theme.primary) : Theme.fgSurface
                                        elide: Text.ElideRight
                                    }

                                    MouseArea {
                                        id: kbM
                                        anchors.fill: parent
                                        hoverEnabled: true
                                        cursorShape: Qt.PointingHandCursor
                                        onClicked: {
                                            ShellState.setKeyboardLayout(kbChip.modelData.id, "", ShellState.kbOptions);
                                            wizKbInput.text = kbChip.modelData.id;
                                        }
                                    }
                                }
                            }
                        }

                        RowLayout {
                            Layout.fillWidth: true
                            spacing: 8

                            Rectangle {
                                Layout.fillWidth: true
                                implicitHeight: 34
                                radius: Theme.rSm
                                color: Theme.tonalLow
                                TextInput {
                                    id: wizKbInput
                                    anchors.fill: parent
                                    anchors.leftMargin: 10; anchors.rightMargin: 10
                                    verticalAlignment: TextInput.AlignVCenter
                                    text: ShellState.kbLayout || "us"
                                    font.family: Theme.fontMono; font.pixelSize: 12; color: Theme.fgSurface
                                    clip: true
                                    onAccepted: ShellState.setKeyboardLayout(text, "", ShellState.kbOptions)
                                    Text {
                                        anchors.fill: parent; verticalAlignment: Text.AlignVCenter
                                        visible: !wizKbInput.text
                                        text: I18n.t("welcomeKbCustom")
                                        font.family: Theme.fontUi; font.pixelSize: 11; color: Theme.fgSurfaceVariant; opacity: 0.7
                                    }
                                }
                            }

                            Rectangle {
                                implicitWidth: 84; implicitHeight: 34; radius: Theme.rSm
                                color: Theme.primary
                                Text { anchors.centerIn: parent; text: I18n.t("btnApply"); font.family: Theme.fontUi; font.pixelSize: 11; font.bold: true; color: Theme.contrastInk(Theme.primary) }
                                MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: ShellState.setKeyboardLayout(wizKbInput.text, "", ShellState.kbOptions) }
                            }

                            SegmentedControl {
                                Layout.fillWidth: false
                                implicitWidth: 264
                                compact: true
                                model: [
                                    { id: "",                     label: I18n.t("kbSwitchNone") },
                                    { id: "grp:alt_shift_toggle", label: I18n.t("kbSwitchAltShift") },
                                    { id: "grp:ctrl_shift_toggle",label: I18n.t("kbSwitchWinSpace") }
                                ]
                                currentValue: ShellState.kbOptions
                                onSelected: opt => ShellState.setKeyboardLayout(ShellState.kbLayout || "us", ShellState.kbVariant, opt)
                            }
                        }

                        // Device Profile (Desktop PC vs Laptop)
                        Text { text: I18n.t("setDeviceType"); font.family: Theme.fontUi; font.pixelSize: 12; font.weight: Font.DemiBold; color: Theme.fgSurfaceVariant }

                        RowLayout {
                            Layout.fillWidth: true
                            spacing: 10

                            Repeater {
                                model: [
                                    { id: "auto",    icon: "󰁹", label: I18n.t("devAuto") },
                                    { id: "desktop", icon: "󰍹", label: I18n.t("devDesktop") },
                                    { id: "laptop",  icon: "󰌢", label: I18n.t("devLaptop") }
                                ]

                                Rectangle {
                                    id: devTile
                                    required property var modelData
                                    readonly property bool active: ShellState.deviceType === modelData.id
                                    Layout.fillWidth: true
                                    implicitHeight: 46
                                    radius: Theme.rMd
                                    color: active ? Theme.primaryContainer : (devM.containsMouse ? Theme.tonalHover : Theme.tonalLow)
                                    Behavior on color { ColorAnimation { duration: ShellState.animMs(100) } }

                                    RowLayout {
                                        anchors.centerIn: parent
                                        spacing: 9
                                        Text { text: devTile.modelData.icon; font.family: Theme.fontIcon; font.pixelSize: 18; color: devTile.active ? Theme.fgPrimaryContainer : Theme.primary }
                                        Text { text: devTile.modelData.label; font.family: Theme.fontUi; font.pixelSize: 13; font.weight: Font.DemiBold; color: devTile.active ? Theme.fgPrimaryContainer : Theme.fgSurface }
                                    }
                                    MouseArea { id: devM; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: ShellState.setSetting("deviceType", devTile.modelData.id) }
                                }
                            }
                        }

                        Item { Layout.fillHeight: true }
                    }

                    // ------------------------------------------------------
                    // STEP 1: INTERACTIVE QUICK-START TUTORIAL (USE-FIRST!)
                    // ------------------------------------------------------
                    ColumnLayout {
                        anchors.fill: parent
                        visible: wizWin.step === 1
                        spacing: 12

                        Text {
                            Layout.fillWidth: true
                            text: I18n.t("tutHeadline")
                            font.family: Theme.fontUi; font.pixelSize: 13; font.weight: Font.Medium
                            color: Theme.fgSurface
                        }

                        GridLayout {
                            Layout.fillWidth: true
                            Layout.fillHeight: true
                            columns: 2
                            rowSpacing: 10
                            columnSpacing: 10

                            Repeater {
                                model: [
                                    {
                                        icon: "󰀻",
                                        accent: Theme.primary,
                                        title: I18n.t("tutAppsTitle"),
                                        keys: ["SUPER + R", "SUPER + Q", "SUPER + C", "SUPER + F"],
                                        desc: I18n.t("tutAppsDesc")
                                    },
                                    {
                                        icon: "󱂬",
                                        accent: Theme.secondary,
                                        title: I18n.t("tutWsTitle"),
                                        keys: ["SUPER + 1..6", "SUPER + Tab", "Alt + Tab"],
                                        desc: I18n.t("tutWsDesc")
                                    },
                                    {
                                        icon: "󰕮",
                                        accent: Theme.tertiary,
                                        title: I18n.t("tutPanelsTitle"),
                                        keys: ["SUPER + Space", "SUPER + A", "SUPER + W"],
                                        desc: I18n.t("tutPanelsDesc")
                                    },
                                    {
                                        icon: "󰌌",
                                        accent: Theme.primary,
                                        title: I18n.t("tutTipsTitle"),
                                        keys: ["SUPER + X", "SUPER + ,", "SUPER + /"],
                                        desc: I18n.t("tutTipsDesc")
                                    }
                                ]

                                Rectangle {
                                    id: tutCard
                                    required property var modelData
                                    Layout.fillWidth: true
                                    Layout.fillHeight: true
                                    radius: Theme.rLg
                                    color: Theme.tonalLow

                                    ColumnLayout {
                                        anchors.fill: parent
                                        anchors.margins: 14
                                        spacing: 8

                                        RowLayout {
                                            Layout.fillWidth: true
                                            spacing: 8
                                            Text { text: tutCard.modelData.icon; font.family: Theme.fontIcon; font.pixelSize: 19; color: tutCard.modelData.accent }
                                            Text {
                                                text: tutCard.modelData.title
                                                font.family: Theme.fontUi; font.pixelSize: 14; font.weight: Font.Bold
                                                color: Theme.fgSurface
                                                Layout.fillWidth: true
                                                elide: Text.ElideRight
                                            }
                                        }

                                        Flow {
                                            Layout.fillWidth: true
                                            spacing: 5
                                            Repeater {
                                                model: tutCard.modelData.keys
                                                Rectangle {
                                                    required property string modelData
                                                    implicitWidth: keyChipTxt.implicitWidth + 12
                                                    implicitHeight: 22
                                                    radius: Theme.rXs
                                                    color: Theme.primaryContainer
                                                    Text {
                                                        id: keyChipTxt
                                                        anchors.centerIn: parent
                                                        text: modelData
                                                        font.family: Theme.fontMono; font.pixelSize: 10; font.bold: true
                                                        color: Theme.fgPrimaryContainer
                                                    }
                                                }
                                            }
                                        }

                                        Text {
                                            Layout.fillWidth: true
                                            Layout.fillHeight: true
                                            text: tutCard.modelData.desc
                                            font.family: Theme.fontUi; font.pixelSize: 11
                                            lineHeight: 1.32
                                            color: Theme.fgSurfaceVariant
                                            wrapMode: Text.WordWrap
                                        }
                                    }
                                }
                            }
                        }

                        // Direct button to inspect full searchable Cheat Sheet
                        Rectangle {
                            Layout.fillWidth: true
                            implicitHeight: 38
                            radius: Theme.rMd
                            color: cheatTryM.containsMouse ? Theme.tonalHover : Theme.tonalMid
                            RowLayout {
                                anchors.centerIn: parent; spacing: 8
                                Text { text: "󰌌"; font.family: Theme.fontIcon; font.pixelSize: 15; color: Theme.primary }
                                Text { text: I18n.t("tutTryCheat"); font.family: Theme.fontUi; font.pixelSize: 12; font.weight: Font.DemiBold; color: Theme.fgSurface }
                            }
                            MouseArea {
                                id: cheatTryM
                                anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor
                                onClicked: {
                                    ShellState.finishWelcome();
                                    ShellState.toggleCheatSheet();
                                }
                            }
                        }
                    }

                    // ------------------------------------------------------
                    // STEP 2: SURFACE MODE, BLUR PRESETS, BAR & MOTION
                    // ------------------------------------------------------
                    ColumnLayout {
                        anchors.fill: parent
                        visible: wizWin.step === 2
                        spacing: 12

                        RowLayout {
                            Layout.fillWidth: true
                            spacing: 10

                            // Frosted Blur Card
                            Rectangle {
                                id: frostedCard
                                Layout.fillWidth: true
                                implicitHeight: 82
                                radius: Theme.rLg
                                readonly property bool sel: ShellState.glassMode !== "solid"
                                color: sel ? Theme.primaryContainer : Theme.tonalLow
                                Behavior on color { ColorAnimation { duration: ShellState.animMs(120) } }

                                ColumnLayout {
                                    anchors.fill: parent; anchors.margins: 12; spacing: 4
                                    RowLayout {
                                        spacing: 8
                                        Text { text: "󰂵"; font.family: Theme.fontIcon; font.pixelSize: 18; color: frostedCard.sel ? Theme.fgPrimaryContainer : Theme.primary }
                                        Text { text: I18n.t("glassSilk"); font.family: Theme.fontUi; font.pixelSize: 13; font.weight: Font.Bold; color: frostedCard.sel ? Theme.fgPrimaryContainer : Theme.fgSurface; Layout.fillWidth: true }
                                        Text { visible: frostedCard.sel; text: "󰄬"; font.family: Theme.fontIcon; font.pixelSize: 14; color: Theme.fgPrimaryContainer }
                                    }
                                    Text {
                                        Layout.fillWidth: true
                                        text: "Native Hyprland Kawase frosted blur with seamless docking."
                                        font.family: Theme.fontUi; font.pixelSize: 11
                                        color: frostedCard.sel ? Theme.fgPrimaryContainer : Theme.fgSurfaceVariant
                                        opacity: frostedCard.sel ? 0.85 : 1.0
                                        wrapMode: Text.WordWrap
                                    }
                                }
                                MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: ShellState.setGlassMode("frosted") }
                            }

                            // Solid Matte Card
                            Rectangle {
                                id: solidCard
                                Layout.fillWidth: true
                                implicitHeight: 82
                                radius: Theme.rLg
                                readonly property bool sel: ShellState.glassMode === "solid"
                                color: sel ? Theme.primaryContainer : Theme.tonalLow
                                Behavior on color { ColorAnimation { duration: ShellState.animMs(120) } }

                                ColumnLayout {
                                    anchors.fill: parent; anchors.margins: 12; spacing: 4
                                    RowLayout {
                                        spacing: 8
                                        Text { text: "󰆢"; font.family: Theme.fontIcon; font.pixelSize: 18; color: solidCard.sel ? Theme.fgPrimaryContainer : Theme.fgSurfaceVariant }
                                        Text { text: I18n.t("glassSolid"); font.family: Theme.fontUi; font.pixelSize: 13; font.weight: Font.Bold; color: solidCard.sel ? Theme.fgPrimaryContainer : Theme.fgSurface; Layout.fillWidth: true }
                                        Text { visible: solidCard.sel; text: "󰄬"; font.family: Theme.fontIcon; font.pixelSize: 14; color: Theme.fgPrimaryContainer }
                                    }
                                    Text {
                                        Layout.fillWidth: true
                                        text: "Clean opaque Material 3 matte surfaces with 0% blur GPU usage."
                                        font.family: Theme.fontUi; font.pixelSize: 11
                                        color: solidCard.sel ? Theme.fgPrimaryContainer : Theme.fgSurfaceVariant
                                        opacity: solidCard.sel ? 0.85 : 1.0
                                        wrapMode: Text.WordWrap
                                    }
                                }
                                MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: ShellState.setGlassMode("solid") }
                            }
                        }

                        // Quick Blur Preset Strip
                        RowLayout {
                            Layout.fillWidth: true
                            spacing: 6
                            Repeater {
                                model: [
                                    { id: "airy",   lbl: "Airy" },
                                    { id: "silk",   lbl: "Silk" },
                                    { id: "velvet", lbl: "Velvet" },
                                    { id: "smoked", lbl: "Smoked" },
                                    { id: "vivid",  lbl: "Vivid" },
                                    { id: "solid",  lbl: "Solid" }
                                ]
                                Rectangle {
                                    id: bpChip
                                    required property var modelData
                                    readonly property bool sel: ShellState.blurPreset === modelData.id
                                    Layout.fillWidth: true; implicitHeight: 30; radius: Theme.rSm
                                    color: sel ? Theme.primary : (bpM.containsMouse ? Theme.tonalHover : Theme.tonalLow)
                                    Text { anchors.centerIn: parent; text: bpChip.modelData.lbl; font.family: Theme.fontUi; font.pixelSize: 11; font.weight: bpChip.sel ? Font.Bold : Font.Medium; color: bpChip.sel ? Theme.contrastInk(Theme.primary) : Theme.fgSurface }
                                    MouseArea { id: bpM; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: ShellState.applyBlurPreset(bpChip.modelData.id) }
                                }
                            }
                        }

                        // Bar Style & Edge with Live Mini Preview
                        RowLayout {
                            Layout.fillWidth: true
                            spacing: 14

                            Rectangle {
                                implicitWidth: 196
                                implicitHeight: 120
                                radius: Theme.rMd
                                color: Theme.tonalLow
                                clip: true

                                readonly property bool pVert:   ShellState.barPosition === "left" || ShellState.barPosition === "right"
                                readonly property bool pCrown:  ShellState.barStyle === "crown"
                                readonly property bool pIsland: ShellState.barStyle === "island"
                                readonly property bool pAtt:    ShellState.barStyle === "attached" || pCrown || pIsland
                                readonly property bool pPill:   ShellState.barStyle === "pills"

                                Rectangle {
                                    x: parent.pIsland ? Math.round((parent.width - width) * 0.5) : (ShellState.barPosition === "right" ? (parent.width - width - (parent.pAtt ? 0 : 6)) : (parent.pAtt ? 0 : 6))
                                    y: ShellState.barPosition === "bottom" ? (parent.height - height - (parent.pAtt ? 0 : 6)) : (parent.pAtt ? 0 : 6)
                                    width: parent.pIsland ? 114 : (parent.pVert ? 14 : (parent.width - (parent.pAtt ? 0 : 12)))
                                    height: parent.pVert ? (parent.height - (parent.pAtt ? 0 : 12)) : 13
                                    radius: parent.pIsland ? 6 : (parent.pAtt ? 0 : 7)
                                    color: parent.pPill ? "transparent" : (parent.pIsland ? Theme.primary : Theme.primaryContainer)

                                    Rectangle {
                                        visible: parent.parent.pCrown && !parent.parent.pVert
                                        anchors.horizontalCenter: parent.horizontalCenter
                                        y: ShellState.barPosition === "bottom" ? -5 : 0
                                        width: 60; height: 18; radius: 7; color: Theme.primary
                                    }
                                    Rectangle {
                                        visible: parent.parent.pPill
                                        x: 0; y: 0
                                        width: parent.parent.pVert ? parent.width : 38
                                        height: parent.parent.pVert ? 24 : 13
                                        radius: 6; color: Theme.primaryContainer
                                    }
                                    Rectangle {
                                        visible: parent.parent.pPill
                                        anchors.horizontalCenter: parent.horizontalCenter
                                        width: parent.parent.pVert ? parent.width : 50
                                        height: parent.parent.pVert ? 32 : parent.height
                                        y: parent.parent.pVert ? Math.round((parent.height - height) * 0.5) : 0
                                        radius: 6; color: Theme.primary
                                    }
                                    Rectangle {
                                        visible: parent.parent.pPill
                                        anchors.right: parent.parent.pVert ? undefined : parent.right
                                        anchors.bottom: parent.parent.pVert ? parent.bottom : undefined
                                        y: 0
                                        width: parent.parent.pVert ? parent.width : 42
                                        height: parent.parent.pVert ? 26 : 13
                                        radius: 6; color: Theme.tertiary
                                    }
                                }

                                Rectangle {
                                    anchors.horizontalCenter: parent.horizontalCenter
                                    anchors.bottom: parent.bottom
                                    anchors.bottomMargin: ShellState.barPosition === "bottom" ? 22 : 7
                                    width: 62; height: 9; radius: 5; color: Theme.tonalHigh
                                }

                                Text {
                                    anchors.centerIn: parent; text: "12:00"
                                    font.family: Theme.fontMono; font.pixelSize: 15; font.bold: true
                                    color: Theme.fgSurface; opacity: 0.78
                                }
                            }

                            ColumnLayout {
                                Layout.fillWidth: true
                                spacing: 8

                                Text { text: I18n.t("setBarStyle"); font.family: Theme.fontUi; font.pixelSize: 11; font.weight: Font.DemiBold; color: Theme.fgSurfaceVariant }
                                SegmentedControl {
                                    compact: true
                                    model: [
                                        { id: "crown",    icon: "󰆤", label: I18n.t("barStyleCrown") },
                                        { id: "attached", icon: "󰜷", label: I18n.t("barStyleAttached") },
                                        { id: "floating", icon: "󰘔", label: I18n.t("barStyleFloating") },
                                        { id: "pills",    icon: "󱂬", label: I18n.t("barStylePills") },
                                        { id: "island",   icon: "󰘖", label: I18n.t("barStyleIsland") }
                                    ]
                                    currentValue: ShellState.barStyle
                                    onSelected: st => {
                                        ShellState.setSetting("barStyle", st);
                                        if (st === "island" && (ShellState.barPosition === "left" || ShellState.barPosition === "right")) {
                                            ShellState.setSetting("barPosition", "top");
                                        }
                                    }
                                }

                                Text { text: I18n.t("setBarPos"); font.family: Theme.fontUi; font.pixelSize: 11; font.weight: Font.DemiBold; color: Theme.fgSurfaceVariant }
                                SegmentedControl {
                                    compact: true
                                    model: [
                                        { id: "top",    icon: "󰁝", label: I18n.t("barPosTop") },
                                        { id: "bottom", icon: "󰁅", label: I18n.t("barPosBottom") },
                                        { id: "left",   icon: "󰁍", label: I18n.t("barPosLeft") },
                                        { id: "right",  icon: "󰁔", label: I18n.t("barPosRight") }
                                    ]
                                    currentValue: ShellState.barPosition
                                    onSelected: bp => ShellState.setSetting("barPosition", bp)
                                }
                            }
                        }

                        // Motion Profile
                        Text { text: I18n.t("setAnimSpeed"); font.family: Theme.fontUi; font.pixelSize: 11; font.weight: Font.DemiBold; color: Theme.fgSurfaceVariant }
                        SegmentedControl {
                            model: [
                                { id: "instant", icon: "󱐋", label: "Instant (0ms)" },
                                { id: "snappy",  icon: "󰓅", label: "Snappy" },
                                { id: "smooth",  icon: "󰔟", label: "Smooth" }
                            ]
                            currentValue: ShellState.animSpeed
                            onSelected: spd => ShellState.setAnimSpeed(spd)
                        }

                        Item { Layout.fillHeight: true }
                    }

                    // ------------------------------------------------------
                    // STEP 3: COLOR THEMES & WEATHER CITY
                    // ------------------------------------------------------
                    ColumnLayout {
                        anchors.fill: parent
                        visible: wizWin.step === 3
                        spacing: 12

                        Text { text: I18n.t("setColorThemes"); font.family: Theme.fontUi; font.pixelSize: 12; font.weight: Font.DemiBold; color: Theme.fgSurfaceVariant }

                        GridLayout {
                            Layout.fillWidth: true
                            columns: 3
                            rowSpacing: 8
                            columnSpacing: 8

                            Repeater {
                                model: [
                                    { id: "matugen",          name: I18n.t("themeMatugenAuto"), dots: [Theme.surface, Theme.primary, Theme.secondary, Theme.tertiary] },
                                    { id: "catppuccin-mocha", name: "Catppuccin Mocha",         dots: ["#1e1e2e", "#cba6f7", "#b4befe", "#f5c2e7"] },
                                    { id: "tokyo-night",      name: "Tokyo Night",              dots: ["#1a1b26", "#7aa2f7", "#bb9af7", "#7dcfff"] },
                                    { id: "gruvbox-dark",     name: "Gruvbox Dark",             dots: ["#282828", "#fabd2f", "#8ec07c", "#fe8019"] },
                                    { id: "nord",             name: "Nord",                     dots: ["#2e3440", "#88c0d0", "#81a1c1", "#b48ead"] },
                                    { id: "rose-pine",        name: "Rosé Pine",                dots: ["#191724", "#c4a7e7", "#ebbcba", "#9ccfd8"] }
                                ]

                                Rectangle {
                                    id: wtCard
                                    required property var modelData
                                    readonly property bool active: ShellState.colorPreset === modelData.id
                                    Layout.fillWidth: true
                                    implicitHeight: 62
                                    radius: Theme.rMd
                                    color: active ? Theme.primaryContainer : (wtM.containsMouse ? Theme.tonalHover : Theme.tonalLow)
                                    Behavior on color { ColorAnimation { duration: ShellState.animMs(110) } }

                                    ColumnLayout {
                                        anchors.fill: parent; anchors.margins: 10; spacing: 6
                                        RowLayout {
                                            Layout.fillWidth: true; spacing: 4
                                            Repeater {
                                                model: wtCard.modelData.dots
                                                Rectangle { required property var modelData; Layout.fillWidth: true; implicitHeight: 9; radius: 5; color: modelData }
                                            }
                                        }
                                        RowLayout {
                                            Layout.fillWidth: true; spacing: 4
                                            Text {
                                                text: wtCard.modelData.name
                                                font.family: Theme.fontUi; font.pixelSize: 12
                                                font.weight: wtCard.active ? Font.Bold : Font.Medium
                                                color: wtCard.active ? Theme.fgPrimaryContainer : Theme.fgSurface
                                                Layout.fillWidth: true; elide: Text.ElideRight
                                            }
                                            Text { visible: wtCard.active; text: "󰄬"; font.family: Theme.fontIcon; font.pixelSize: 13; color: Theme.fgPrimaryContainer }
                                        }
                                    }

                                    MouseArea { id: wtM; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: ShellState.setColorPreset(wtCard.modelData.id) }
                                }
                            }
                        }

                        Text { text: I18n.t("setCardWeather"); font.family: Theme.fontUi; font.pixelSize: 12; font.weight: Font.DemiBold; color: Theme.fgSurfaceVariant }

                        Rectangle {
                            Layout.fillWidth: true
                            implicitHeight: 58
                            radius: Theme.rMd
                            color: Theme.tonalLow

                            RowLayout {
                                anchors.fill: parent; anchors.leftMargin: 16; anchors.rightMargin: 16; spacing: 12
                                Text { text: WeatherService.icon; font.family: Theme.fontIcon; font.pixelSize: 26; color: Theme.tertiary }
                                ColumnLayout {
                                    Layout.fillWidth: true; spacing: 1
                                    Text { text: WeatherService.city + "  •  " + WeatherService.tempC + "°C"; font.family: Theme.fontUi; font.pixelSize: 14; font.weight: Font.Bold; color: Theme.fgSurface }
                                    Text { text: WeatherService.description + "  •  " + I18n.t("wind") + " " + WeatherService.windKmh + " km/h"; font.family: Theme.fontUi; font.pixelSize: 11; color: Theme.fgSurfaceVariant }
                                }
                            }
                        }

                        GridLayout {
                            Layout.fillWidth: true; columns: 6; rowSpacing: 6; columnSpacing: 6
                            Repeater {
                                model: [
                                    { city: "London",   lat: 51.5074, lon: -0.1278 },
                                    { city: "Paris",    lat: 48.8566, lon:  2.3522 },
                                    { city: "Berlin",   lat: 52.5200, lon: 13.4050 },
                                    { city: "Warsaw",   lat: 52.2297, lon: 21.0122 },
                                    { city: "New York", lat: 40.7128, lon: -74.0060 },
                                    { city: "Tokyo",    lat: 35.6762, lon: 139.6503 }
                                ]
                                Rectangle {
                                    id: cityChip
                                    required property var modelData
                                    readonly property bool active: ShellState.weatherCity === modelData.city
                                    Layout.fillWidth: true; implicitHeight: 34; radius: Theme.rSm
                                    color: active ? Theme.primary : (cityM.containsMouse ? Theme.tonalHover : Theme.tonalLow)
                                    Text { anchors.centerIn: parent; text: cityChip.modelData.city; font.family: Theme.fontUi; font.pixelSize: 11; font.weight: cityChip.active ? Font.Bold : Font.Normal; color: cityChip.active ? Theme.contrastInk(Theme.primary) : Theme.fgSurface; elide: Text.ElideRight }
                                    MouseArea { id: cityM; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: ShellState.setWeatherLocation(cityChip.modelData.city, cityChip.modelData.lat, cityChip.modelData.lon) }
                                }
                            }
                        }

                        Item { Layout.fillHeight: true }
                    }
                }

                // ======================================================
                // FOOTER NAVIGATION BAR
                // ======================================================
                RowLayout {
                    Layout.fillWidth: true
                    spacing: 10

                    Rectangle {
                        visible: wizWin.step > 0
                        implicitWidth: backRow.implicitWidth + 28
                        implicitHeight: 42
                        radius: Theme.rMd
                        color: backM.containsMouse ? Theme.tonalHover : Theme.tonalMid
                        RowLayout {
                            id: backRow; anchors.centerIn: parent; spacing: 7
                            Text { text: "󰁍"; font.family: Theme.fontIcon; font.pixelSize: 14; color: Theme.fgSurface }
                            Text { text: I18n.t("welcomeBack"); font.family: Theme.fontUi; font.pixelSize: 13; font.weight: Font.Medium; color: Theme.fgSurface }
                        }
                        MouseArea { id: backM; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: wizWin.step -= 1 }
                    }

                    Rectangle {
                        visible: wizWin.step === 3
                        implicitWidth: setRow.implicitWidth + 26
                        implicitHeight: 42
                        radius: Theme.rMd
                        color: setM.containsMouse ? Theme.tonalHover : Theme.tonalMid
                        RowLayout {
                            id: setRow; anchors.centerIn: parent; spacing: 7
                            Text { text: "󰒓"; font.family: Theme.fontIcon; font.pixelSize: 14; color: Theme.primary }
                            Text { text: I18n.t("settingsTitle"); font.family: Theme.fontUi; font.pixelSize: 12; font.weight: Font.Medium; color: Theme.fgSurface }
                        }
                        MouseArea {
                            id: setM; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor
                            onClicked: {
                                ShellState.finishWelcome();
                                ShellState.toggleSettings(0);
                            }
                        }
                    }

                    Item { Layout.fillWidth: true }

                    Rectangle {
                        implicitWidth: nextRow.implicitWidth + 34
                        implicitHeight: 42
                        radius: Theme.rMd
                        color: Theme.primary
                        scale: nextM.pressed ? 0.96 : 1.0
                        Behavior on scale { NumberAnimation { duration: ShellState.animMs(90) } }
                        RowLayout {
                            id: nextRow; anchors.centerIn: parent; spacing: 7
                            Text { visible: wizWin.step >= 3; text: "󰄬"; font.family: Theme.fontIcon; font.pixelSize: 14; color: Theme.contrastInk(Theme.primary) }
                            Text { text: wizWin.step < 3 ? I18n.t("welcomeNext") : I18n.t("welcomeFinish"); font.family: Theme.fontUi; font.pixelSize: 13; font.weight: Font.Bold; color: Theme.contrastInk(Theme.primary) }
                            Text { visible: wizWin.step < 3; text: "󰁔"; font.family: Theme.fontIcon; font.pixelSize: 14; color: Theme.contrastInk(Theme.primary) }
                        }
                        MouseArea {
                            id: nextM; anchors.fill: parent; cursorShape: Qt.PointingHandCursor
                            onClicked: {
                                if (wizWin.step < 3) wizWin.step += 1;
                                else ShellState.finishWelcome();
                            }
                        }
                    }
                }
            }
        }
    }
}
