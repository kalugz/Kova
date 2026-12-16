import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Wayland
import "../services"

PanelWindow {
    id: wizWin

    // Premium VisionOS / macOS-inspired Interactive Onboarding & Style Setup Wizard
    WlrLayershell.namespace: "quickshell-glass-welcome"
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.keyboardFocus: WlrKeyboardFocus.OnDemand
    exclusionMode: ExclusionMode.Ignore

    implicitWidth: 804
    implicitHeight: 628
    color: "transparent"

    readonly property real winScreenX: Math.round(((screen ? screen.width : 1920) - wizWin.width) / 2)
    readonly property real winScreenY: Math.round(((screen ? screen.height : 1080) - wizWin.height) / 2)

    VitrumBackdrop {
        id: wizBackdrop
        screen: wizWin.screen
        active: true
        captureWindows: true
        refreshMs: 500
        regionX: wizWin.winScreenX - 44
        regionY: wizWin.winScreenY - 44
        regionW: wizWin.width + 88
        regionH: wizWin.height + 88
    }

    property bool entered: false
    property int step: 0 // 0 = System & Glass, 1 = Panel & Theme, 2 = Weather & Shortcuts

    Component.onCompleted: Qt.callLater(() => { entered = true; })
    onStepChanged: stepAnim.restart()

    FocusScope {
        anchors.fill: parent
        focus: true
        Keys.onEscapePressed: ShellState.finishWelcome()

        GlassPill {
            backdrop: wizBackdrop
            screenX: wizWin.winScreenX + x
            screenY: wizWin.winScreenY + y
            dropShadow: true
            shadowPad: 10
            refractTintAlpha: Theme.isDark ? 0.30 : 0.38
            anchors.centerIn: parent
            width: 780
            height: 604
            cornerRadius: 30

            opacity: wizWin.entered ? 1.0 : 0.0
            scale: wizWin.entered ? 1.0 : 0.92

            Behavior on opacity { NumberAnimation { duration: ShellState.animMs(210); easing.type: Easing.OutCubic } }
            Behavior on scale { NumberAnimation { duration: ShellState.animMs(320); easing.type: Easing.OutBack; easing.overshoot: 0.6 } }

            // Soft ambient top prism glow (Material You primary + tertiary)
            Rectangle {
                anchors.left: parent.left
                anchors.right: parent.right
                anchors.top: parent.top
                height: 150
                radius: 30
                gradient: Gradient {
                    GradientStop { position: 0.0; color: Qt.rgba(Theme.primary.r, Theme.primary.g, Theme.primary.b, Theme.isDark ? 0.16 : 0.12) }
                    GradientStop { position: 0.55; color: Qt.rgba(Theme.tertiary.r, Theme.tertiary.g, Theme.tertiary.b, 0.05) }
                    GradientStop { position: 1.0; color: "transparent" }
                }
            }

            ColumnLayout {
                anchors.fill: parent
                anchors.margins: 24
                spacing: 16

                // ======================================================
                // HERO HEADER: Distro Squircle + Title + EN/PL + Close
                // ======================================================
                RowLayout {
                    Layout.fillWidth: true
                    spacing: 14

                    Rectangle {
                        implicitWidth: 56; implicitHeight: 56; radius: 19
                        gradient: Gradient {
                            GradientStop { position: 0.0; color: Qt.rgba(Theme.primaryContainer.r, Theme.primaryContainer.g, Theme.primaryContainer.b, 0.85) }
                            GradientStop { position: 1.0; color: Qt.rgba(Theme.tertiary.r, Theme.tertiary.g, Theme.tertiary.b, 0.40) }
                        }
                        border.width: 1.5
                        border.color: Qt.rgba(Theme.primary.r, Theme.primary.g, Theme.primary.b, 0.75)

                        Text {
                            anchors.centerIn: parent
                            text: ShellState.distroIcon
                            font.family: Theme.fontIcon
                            font.pixelSize: 28
                            color: Theme.primary
                        }
                    }

                    ColumnLayout {
                        Layout.fillWidth: true
                        spacing: 4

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
                                color: Qt.rgba(Theme.primary.r, Theme.primary.g, Theme.primary.b, 0.20)
                                border.width: 1
                                border.color: Qt.rgba(Theme.primary.r, Theme.primary.g, Theme.primary.b, 0.45)
                                Text {
                                    id: distBadge
                                    anchors.centerIn: parent
                                    text: ShellState.distroName
                                    font.family: Theme.fontMono
                                    font.pixelSize: 10
                                    font.bold: true
                                    color: Theme.primary
                                }
                            }
                        }

                        Text {
                            text: I18n.t("welcomeSub")
                            font.family: Theme.fontUi
                            font.pixelSize: 12
                            color: Theme.fgSurfaceVariant
                        }
                    }

                    // Compact EN / PL language toggle
                    GlassPill {
                        implicitWidth: 84; implicitHeight: 32; cornerRadius: 16
                        RowLayout {
                            anchors.fill: parent; anchors.margins: 3; spacing: 2
                            Rectangle {
                                Layout.fillWidth: true; Layout.fillHeight: true; radius: 13
                                color: ShellState.lang === "en" ? Qt.rgba(Theme.primaryContainer.r, Theme.primaryContainer.g, Theme.primaryContainer.b, 0.90) : "transparent"
                                Text { anchors.centerIn: parent; text: "EN"; font.family: Theme.fontMono; font.pixelSize: 11; font.bold: true; color: ShellState.lang === "en" ? Theme.fgPrimaryContainer : Theme.fgSurfaceVariant }
                                MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: { if (ShellState.lang !== "en") ShellState.toggleLang(); } }
                            }
                            Rectangle {
                                Layout.fillWidth: true; Layout.fillHeight: true; radius: 13
                                color: ShellState.lang === "pl" ? Qt.rgba(Theme.primaryContainer.r, Theme.primaryContainer.g, Theme.primaryContainer.b, 0.90) : "transparent"
                                Text { anchors.centerIn: parent; text: "PL"; font.family: Theme.fontMono; font.pixelSize: 11; font.bold: true; color: ShellState.lang === "pl" ? Theme.fgPrimaryContainer : Theme.fgSurfaceVariant }
                                MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: { if (ShellState.lang !== "pl") ShellState.toggleLang(); } }
                            }
                        }
                    }

                    // Close / Skip button
                    GlassPill {
                        implicitWidth: 32; implicitHeight: 32; cornerRadius: 16; interactive: true
                        Text { anchors.centerIn: parent; text: "󰅖"; font.family: Theme.fontIcon; font.pixelSize: 14; color: Theme.fgSurface }
                        MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: ShellState.finishWelcome() }
                    }
                }

                // ======================================================
                // 3-STEP LABELED PROGRESS BAR
                // ======================================================
                RowLayout {
                    Layout.fillWidth: true
                    spacing: 8

                    Repeater {
                        model: [
                            { idx: 0, num: "1", icon: "󰂵", label: I18n.t("welcomeStep1") },
                            { idx: 1, num: "2", icon: "󰘔", label: I18n.t("welcomeStep2") },
                            { idx: 2, num: "3", icon: "󰖐", label: I18n.t("welcomeStep3") }
                        ]

                        Rectangle {
                            id: stepPill
                            required property var modelData
                            readonly property bool isCurrent: wizWin.step === modelData.idx
                            readonly property bool isDone: wizWin.step > modelData.idx

                            Layout.fillWidth: true
                            implicitHeight: 36
                            radius: 14
                            color: isCurrent
                                ? Qt.rgba(Theme.primaryContainer.r, Theme.primaryContainer.g, Theme.primaryContainer.b, 0.65)
                                : (isDone
                                    ? Qt.rgba(Theme.primary.r, Theme.primary.g, Theme.primary.b, 0.16)
                                    : Qt.rgba(Theme.surfaceContainerHigh.r, Theme.surfaceContainerHigh.g, Theme.surfaceContainerHigh.b, 0.24))
                            border.width: isCurrent ? 1.5 : 1
                            border.color: isCurrent
                                ? Theme.primary
                                : (isDone ? Qt.rgba(Theme.primary.r, Theme.primary.g, Theme.primary.b, 0.45) : Qt.rgba(1, 1, 1, 0.10))
                            Behavior on color { ColorAnimation { duration: ShellState.animMs(180) } }

                            RowLayout {
                                anchors.centerIn: parent
                                spacing: 8

                                Rectangle {
                                    implicitWidth: 20; implicitHeight: 20; radius: 10
                                    color: stepPill.isCurrent || stepPill.isDone
                                        ? Theme.primary
                                        : Qt.rgba(Theme.fgSurfaceVariant.r, Theme.fgSurfaceVariant.g, Theme.fgSurfaceVariant.b, 0.24)
                                    Text {
                                        anchors.centerIn: parent
                                        text: stepPill.isDone ? "󰄬" : stepPill.modelData.num
                                        font.family: stepPill.isDone ? Theme.fontIcon : Theme.fontMono
                                        font.pixelSize: 11
                                        font.bold: true
                                        color: stepPill.isCurrent || stepPill.isDone ? Theme.fgPrimary : Theme.fgSurfaceVariant
                                    }
                                }

                                Text {
                                    text: stepPill.modelData.label
                                    font.family: Theme.fontUi
                                    font.pixelSize: 12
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

                    ParallelAnimation {
                        id: stepAnim
                        NumberAnimation { target: stepContentWrap; property: "opacity"; from: 0.0; to: 1.0; duration: ShellState.animMs(210); easing.type: Easing.OutCubic }
                        NumberAnimation { target: stepContentWrap; property: "x";       from: 18;  to: 0;   duration: ShellState.animMs(250); easing.type: Easing.OutExpo }
                    }

                    Item {
                        id: stepContentWrap
                        width: parent.width
                        height: parent.height

                        // ------------------------------------------------------
                        // STEP 0: GLASS MATERIAL + DEVICE PROFILE + ANIM SPEED
                        // ------------------------------------------------------
                        ColumnLayout {
                            anchors.fill: parent
                            visible: wizWin.step === 0
                            spacing: 14

                            Text { text: I18n.t("setTabGlass"); font.family: Theme.fontUi; font.pixelSize: 12; font.weight: Font.DemiBold; color: Theme.fgSurfaceVariant }

                            RowLayout {
                                Layout.fillWidth: true
                                spacing: 12

                                // Silk Frosted Visual Card
                                GlassPill {
                                    Layout.fillWidth: true
                                    implicitHeight: 122
                                    cornerRadius: 20
                                    interactive: true
                                    active: ShellState.glassMode === "frosted"

                                    RowLayout {
                                        anchors.fill: parent
                                        anchors.margins: 14
                                        spacing: 14

                                        Rectangle {
                                            implicitWidth: 64; implicitHeight: 64; radius: 18
                                            gradient: Gradient {
                                                GradientStop { position: 0.0; color: Qt.rgba(Theme.primary.r, Theme.primary.g, Theme.primary.b, 0.35) }
                                                GradientStop { position: 1.0; color: Qt.rgba(Theme.surfaceContainerHigh.r, Theme.surfaceContainerHigh.g, Theme.surfaceContainerHigh.b, 0.70) }
                                            }
                                            border.width: 1
                                            border.color: Qt.rgba(1, 1, 1, 0.28)
                                            Text { anchors.centerIn: parent; text: "󰂵"; font.family: Theme.fontIcon; font.pixelSize: 28; color: Theme.primary }
                                        }

                                        ColumnLayout {
                                            Layout.fillWidth: true
                                            spacing: 4

                                            Text { text: I18n.t("glassSilk"); font.family: Theme.fontUi; font.pixelSize: 15; font.weight: Font.Bold; color: ShellState.glassMode === "frosted" ? Theme.fgPrimaryContainer : Theme.fgSurface }
                                            Text {
                                                Layout.fillWidth: true
                                                text: "Creamy 3-pass Kawase blur with subtle matte GLSL bevel — eye-friendly for long sessions."
                                                font.family: Theme.fontUi
                                                font.pixelSize: 11
                                                color: Theme.fgSurfaceVariant
                                                wrapMode: Text.WordWrap
                                            }
                                        }
                                    }

                                    MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: ShellState.setGlassMode("frosted") }
                                }

                                // Vitrum Glass (Custom GLSL Shader) Visual Card
                                GlassPill {
                                    Layout.fillWidth: true
                                    implicitHeight: 122
                                    cornerRadius: 20
                                    interactive: true
                                    active: ShellState.glassMode !== "frosted"

                                    RowLayout {
                                        anchors.fill: parent
                                        anchors.margins: 14
                                        spacing: 14

                                        Rectangle {
                                            implicitWidth: 64; implicitHeight: 64; radius: 18
                                            gradient: Gradient {
                                                GradientStop { position: 0.0; color: Qt.rgba(1, 1, 1, 0.42) }
                                                GradientStop { position: 0.35; color: Qt.rgba(Theme.primary.r, Theme.primary.g, Theme.primary.b, 0.28) }
                                                GradientStop { position: 1.0; color: Qt.rgba(Theme.tertiary.r, Theme.tertiary.g, Theme.tertiary.b, 0.42) }
                                            }
                                            border.width: 1.5
                                            border.color: Qt.rgba(1, 1, 1, 0.65)
                                            Text { anchors.centerIn: parent; text: "󰖨"; font.family: Theme.fontIcon; font.pixelSize: 28; color: Theme.fgSurface }
                                        }

                                        ColumnLayout {
                                            Layout.fillWidth: true
                                            spacing: 4
                                            RowLayout {
                                                spacing: 6
                                                Text { text: I18n.t("glassPrism"); font.family: Theme.fontUi; font.pixelSize: 15; font.weight: Font.Bold; color: ShellState.glassMode !== "frosted" ? Theme.fgPrimaryContainer : Theme.fgSurface }
                                                Rectangle {
                                                    implicitWidth: recTag.implicitWidth + 10; implicitHeight: 18; radius: 9
                                                    color: Qt.rgba(Theme.primary.r, Theme.primary.g, Theme.primary.b, 0.25)
                                                    Text { id: recTag; anchors.centerIn: parent; text: "GLSL"; font.family: Theme.fontMono; font.pixelSize: 9; font.bold: true; color: Theme.primary }
                                                }
                                            }
                                            Text {
                                                Layout.fillWidth: true
                                                text: "Custom GLSL Fresnel bevel, prismatic RGB rim & cursor-reactive specular glint over 3-pass blur."
                                                font.family: Theme.fontUi
                                                font.pixelSize: 11
                                                color: Theme.fgSurfaceVariant
                                                wrapMode: Text.WordWrap
                                            }
                                        }
                                    }

                                    MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: ShellState.setGlassMode("prism") }
                                }
                            }

                            // Device Profile (Desktop PC vs Laptop)
                            Text { text: I18n.t("setDeviceType"); font.family: Theme.fontUi; font.pixelSize: 12; font.weight: Font.DemiBold; color: Theme.fgSurfaceVariant }

                            RowLayout {
                                Layout.fillWidth: true
                                spacing: 10

                                Repeater {
                                    model: [
                                        { id: "auto",    icon: "󰁹", label: I18n.t("devAuto"),    sub: "Smart battery detection" },
                                        { id: "desktop", icon: "󰍹", label: I18n.t("devDesktop"), sub: "Clean PC mode (no battery)" },
                                        { id: "laptop",  icon: "󰌢", label: I18n.t("devLaptop"),  sub: "Battery, brightness & profiles" }
                                    ]

                                    GlassPill {
                                        required property var modelData
                                        Layout.fillWidth: true
                                        implicitHeight: 68
                                        cornerRadius: 18
                                        interactive: true
                                        active: ShellState.deviceType === modelData.id

                                        RowLayout {
                                            anchors.fill: parent
                                            anchors.leftMargin: 14; anchors.rightMargin: 12
                                            spacing: 10
                                            Text { text: parent.parent.modelData.icon; font.family: Theme.fontIcon; font.pixelSize: 22; color: parent.parent.active ? Theme.fgPrimaryContainer : Theme.primary }
                                            ColumnLayout {
                                                Layout.fillWidth: true; spacing: 1
                                                Text { text: parent.parent.parent.modelData.label; font.family: Theme.fontUi; font.pixelSize: 13; font.weight: Font.DemiBold; color: parent.parent.parent.active ? Theme.fgPrimaryContainer : Theme.fgSurface }
                                                Text { text: parent.parent.parent.modelData.sub; font.family: Theme.fontUi; font.pixelSize: 10; color: Theme.fgSurfaceVariant; elide: Text.ElideRight; Layout.fillWidth: true }
                                            }
                                        }
                                        MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: ShellState.setSetting("deviceType", parent.modelData.id) }
                                    }
                                }
                            }

                            // Animation Speed
                            Text { text: I18n.t("setAnimSpeed"); font.family: Theme.fontUi; font.pixelSize: 12; font.weight: Font.DemiBold; color: Theme.fgSurfaceVariant }

                            RowLayout {
                                Layout.fillWidth: true
                                spacing: 10
                                Repeater {
                                    model: [
                                        { id: "fast",    icon: "󱐋", label: I18n.t("animFast") },
                                        { id: "normal",  icon: "󰓅", label: I18n.t("animNormal") },
                                        { id: "relaxed", icon: "󰔟", label: I18n.t("animRelaxed") }
                                    ]
                                    GlassPill {
                                        required property var modelData
                                        Layout.fillWidth: true; implicitHeight: 42; cornerRadius: 15; interactive: true
                                        active: ShellState.animSpeed === modelData.id
                                        RowLayout {
                                            anchors.centerIn: parent; spacing: 6
                                            Text { text: parent.parent.modelData.icon; font.family: Theme.fontIcon; font.pixelSize: 15; color: parent.parent.active ? Theme.fgPrimaryContainer : Theme.primary }
                                            Text { text: parent.parent.modelData.label; font.family: Theme.fontUi; font.pixelSize: 12; font.weight: parent.parent.active ? Font.DemiBold : Font.Normal; color: parent.parent.active ? Theme.fgPrimaryContainer : Theme.fgSurface }
                                        }
                                        MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: ShellState.setAnimSpeed(parent.modelData.id) }
                                    }
                                }
                            }

                            Item { Layout.fillHeight: true }
                        }

                        // ------------------------------------------------------
                        // STEP 1: LIVE WIREFRAME PREVIEW + PANEL + COLOR THEMES
                        // ------------------------------------------------------
                        ColumnLayout {
                            anchors.fill: parent
                            visible: wizWin.step === 1
                            spacing: 14

                            RowLayout {
                                Layout.fillWidth: true
                                spacing: 14

                                // Live Mini Monitor Wireframe showing chosen Bar style & edge
                                Rectangle {
                                    implicitWidth: 214
                                    implicitHeight: 132
                                    radius: 18
                                    gradient: Gradient {
                                        GradientStop { position: 0.0; color: Qt.rgba(Theme.primaryContainer.r, Theme.primaryContainer.g, Theme.primaryContainer.b, 0.55) }
                                        GradientStop { position: 1.0; color: Qt.rgba(Theme.surface.r, Theme.surface.g, Theme.surface.b, 0.85) }
                                    }
                                    border.width: 1.5
                                    border.color: Qt.rgba(Theme.primary.r, Theme.primary.g, Theme.primary.b, 0.50)
                                    clip: true

                                    readonly property bool pVert: ShellState.barPosition === "left" || ShellState.barPosition === "right"
                                    readonly property bool pAtt:  ShellState.barStyle === "attached"
                                    readonly property bool pPill: ShellState.barStyle === "pills"

                                    // Simulated Bar inside mini monitor
                                    Rectangle {
                                        x: ShellState.barPosition === "right" ? (parent.width - width - (parent.pAtt ? 0 : 6)) : (parent.pAtt ? 0 : 6)
                                        y: ShellState.barPosition === "bottom" ? (parent.height - height - (parent.pAtt ? 0 : 6)) : (parent.pAtt ? 0 : 6)
                                        width: parent.pVert ? 15 : (parent.width - (parent.pAtt ? 0 : 12))
                                        height: parent.pVert ? (parent.height - (parent.pAtt ? 0 : 12)) : 14
                                        radius: parent.pAtt ? 0 : 7
                                        color: parent.pPill ? "transparent" : Qt.rgba(Theme.primary.r, Theme.primary.g, Theme.primary.b, 0.45)
                                        border.width: parent.pPill ? 0 : 1
                                        border.color: Qt.rgba(1, 1, 1, 0.50)

                                        // 3 mini pills when style === "pills"
                                        Rectangle {
                                            visible: parent.parent.pPill
                                            x: 0; y: 0
                                            width: parent.parent.pVert ? parent.width : 42
                                            height: parent.parent.pVert ? 26 : parent.height
                                            radius: 7; color: Qt.rgba(Theme.primary.r, Theme.primary.g, Theme.primary.b, 0.65)
                                        }
                                        Rectangle {
                                            visible: parent.parent.pPill
                                            anchors.centerIn: parent
                                            width: parent.parent.pVert ? parent.width : 54
                                            height: parent.parent.pVert ? 34 : parent.height
                                            radius: 7; color: Theme.primary
                                        }
                                        Rectangle {
                                            visible: parent.parent.pPill
                                            anchors.right: parent.parent.pVert ? undefined : parent.right
                                            anchors.bottom: parent.parent.pVert ? parent.bottom : undefined
                                            width: parent.parent.pVert ? parent.width : 46
                                            height: parent.parent.pVert ? 30 : parent.height
                                            radius: 7; color: Qt.rgba(Theme.tertiary.r, Theme.tertiary.g, Theme.tertiary.b, 0.70)
                                        }
                                    }

                                    // Mini Dock preview at bottom
                                    Rectangle {
                                        anchors.horizontalCenter: parent.horizontalCenter
                                        anchors.bottom: parent.bottom
                                        anchors.bottomMargin: ShellState.barPosition === "bottom" ? 24 : 7
                                        width: 66; height: 11; radius: 5.5
                                        color: Qt.rgba(1, 1, 1, 0.28)
                                        border.width: 1; border.color: Qt.rgba(1, 1, 1, 0.40)
                                    }

                                    // Mini centered clock preview
                                    Text {
                                        anchors.centerIn: parent
                                        text: "12:00"
                                        font.family: Theme.fontMono
                                        font.pixelSize: 16
                                        font.bold: true
                                        color: Theme.fgSurface
                                        opacity: 0.78
                                    }
                                }

                                // Controls next to wireframe
                                ColumnLayout {
                                    Layout.fillWidth: true
                                    spacing: 10

                                    Text { text: I18n.t("setBarStyle"); font.family: Theme.fontUi; font.pixelSize: 12; font.weight: Font.DemiBold; color: Theme.fgSurfaceVariant }
                                    RowLayout {
                                        Layout.fillWidth: true; spacing: 8
                                        Repeater {
                                            model: [
                                                { id: "pills",    icon: "󱂬", label: I18n.t("barStylePills") },
                                                { id: "floating", icon: "󰘔", label: I18n.t("barStyleFloating") },
                                                { id: "attached", icon: "󰜷", label: I18n.t("barStyleAttached") }
                                            ]
                                            GlassPill {
                                                required property var modelData
                                                Layout.fillWidth: true; implicitHeight: 42; cornerRadius: 14; interactive: true
                                                active: ShellState.barStyle === modelData.id
                                                RowLayout {
                                                    anchors.centerIn: parent; spacing: 6
                                                    Text { text: parent.parent.modelData.icon; font.family: Theme.fontIcon; font.pixelSize: 14; color: parent.parent.active ? Theme.fgPrimaryContainer : Theme.fgSurfaceVariant }
                                                    Text { text: parent.parent.modelData.label; font.family: Theme.fontUi; font.pixelSize: 11; font.weight: parent.parent.active ? Font.DemiBold : Font.Normal; color: parent.parent.active ? Theme.fgPrimaryContainer : Theme.fgSurface }
                                                }
                                                MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: ShellState.setSetting("barStyle", parent.modelData.id) }
                                            }
                                        }
                                    }

                                    Text { text: I18n.t("setBarPos"); font.family: Theme.fontUi; font.pixelSize: 12; font.weight: Font.DemiBold; color: Theme.fgSurfaceVariant }
                                    RowLayout {
                                        Layout.fillWidth: true; spacing: 8
                                        Repeater {
                                            model: [
                                                { id: "top",    icon: "󰁝", label: I18n.t("barPosTop") },
                                                { id: "bottom", icon: "󰁅", label: I18n.t("barPosBottom") },
                                                { id: "left",   icon: "󰁍", label: I18n.t("barPosLeft") },
                                                { id: "right",  icon: "󰁔", label: I18n.t("barPosRight") }
                                            ]
                                            GlassPill {
                                                required property var modelData
                                                Layout.fillWidth: true; implicitHeight: 40; cornerRadius: 14; interactive: true
                                                active: ShellState.barPosition === modelData.id
                                                RowLayout {
                                                    anchors.centerIn: parent; spacing: 5
                                                    Text { text: parent.parent.modelData.icon; font.family: Theme.fontIcon; font.pixelSize: 14; color: parent.parent.active ? Theme.fgPrimaryContainer : Theme.fgSurfaceVariant }
                                                    Text { text: parent.parent.modelData.label; font.family: Theme.fontUi; font.pixelSize: 11; font.weight: parent.parent.active ? Font.DemiBold : Font.Normal; color: parent.parent.active ? Theme.fgPrimaryContainer : Theme.fgSurface }
                                                }
                                                MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: ShellState.setSetting("barPosition", parent.modelData.id) }
                                            }
                                        }
                                    }
                                }
                            }

                            Text { text: I18n.t("setColorThemes"); font.family: Theme.fontUi; font.pixelSize: 12; font.weight: Font.DemiBold; color: Theme.fgSurfaceVariant }

                            GridLayout {
                                Layout.fillWidth: true
                                columns: 3
                                rowSpacing: 9
                                columnSpacing: 9

                                Repeater {
                                    model: [
                                        { id: "matugen",          name: I18n.t("themeMatugenAuto"), sub: "Wallpaper", dots: [Theme.surface, Theme.primary, Theme.secondary, Theme.tertiary] },
                                        { id: "catppuccin-mocha", name: "Catppuccin Mocha",         sub: "Dark",      dots: ["#1e1e2e", "#cba6f7", "#b4befe", "#f5c2e7"] },
                                        { id: "tokyo-night",      name: "Tokyo Night",              sub: "Dark",      dots: ["#1a1b26", "#7aa2f7", "#bb9af7", "#7dcfff"] },
                                        { id: "gruvbox-dark",     name: "Gruvbox Dark",             sub: "Dark",      dots: ["#282828", "#fabd2f", "#8ec07c", "#fe8019"] },
                                        { id: "nord",             name: "Nord",                     sub: "Dark",      dots: ["#2e3440", "#88c0d0", "#81a1c1", "#b48ead"] },
                                        { id: "rose-pine",        name: "Rosé Pine",                sub: "Dark",      dots: ["#191724", "#c4a7e7", "#ebbcba", "#9ccfd8"] }
                                    ]

                                    GlassPill {
                                        id: wtCard
                                        required property var modelData
                                        Layout.fillWidth: true
                                        implicitHeight: 68
                                        cornerRadius: 16
                                        interactive: true
                                        active: ShellState.colorPreset === modelData.id

                                        ColumnLayout {
                                            anchors.fill: parent
                                            anchors.margins: 10
                                            spacing: 7

                                            // Color bar swatch strip
                                            RowLayout {
                                                Layout.fillWidth: true
                                                spacing: 4
                                                Repeater {
                                                    model: wtCard.modelData.dots
                                                    Rectangle {
                                                        required property var modelData
                                                        Layout.fillWidth: true
                                                        implicitHeight: 10
                                                        radius: 5
                                                        color: modelData
                                                        border.width: 1
                                                        border.color: Qt.rgba(1, 1, 1, 0.25)
                                                    }
                                                }
                                            }

                                            RowLayout {
                                                Layout.fillWidth: true
                                                spacing: 4
                                                Text {
                                                    text: wtCard.modelData.name
                                                    font.family: Theme.fontUi
                                                    font.pixelSize: 12
                                                    font.weight: wtCard.active ? Font.Bold : Font.Medium
                                                    color: wtCard.active ? Theme.fgPrimaryContainer : Theme.fgSurface
                                                    Layout.fillWidth: true
                                                    elide: Text.ElideRight
                                                }
                                                Text {
                                                    visible: wtCard.active
                                                    text: "󰄬"
                                                    font.family: Theme.fontIcon
                                                    font.pixelSize: 13
                                                    color: Theme.primary
                                                }
                                            }
                                        }

                                        MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: ShellState.setColorPreset(wtCard.modelData.id) }
                                    }
                                }
                            }

                            Item { Layout.fillHeight: true }
                        }

                        // ------------------------------------------------------
                        // STEP 2: LIVE WEATHER + ESSENTIAL SHORTCUTS CHEAT TOUR
                        // ------------------------------------------------------
                        ColumnLayout {
                            anchors.fill: parent
                            visible: wizWin.step === 2
                            spacing: 12

                            // Live Weather Preview Strip
                            Rectangle {
                                Layout.fillWidth: true
                                implicitHeight: 62
                                radius: 18
                                color: Qt.rgba(Theme.primaryContainer.r, Theme.primaryContainer.g, Theme.primaryContainer.b, 0.30)
                                border.width: 1
                                border.color: Qt.rgba(Theme.primary.r, Theme.primary.g, Theme.primary.b, 0.45)

                                RowLayout {
                                    anchors.fill: parent
                                    anchors.leftMargin: 16; anchors.rightMargin: 16
                                    spacing: 12
                                    Text { text: WeatherService.icon; font.family: Theme.fontIcon; font.pixelSize: 28; color: Theme.tertiary }
                                    ColumnLayout {
                                        Layout.fillWidth: true; spacing: 1
                                        Text { text: WeatherService.city + "  •  " + WeatherService.tempC + "°C"; font.family: Theme.fontUi; font.pixelSize: 15; font.weight: Font.Bold; color: Theme.fgSurface }
                                        Text { text: WeatherService.description + "  •  " + I18n.t("wind") + " " + WeatherService.windKmh + " km/h"; font.family: Theme.fontUi; font.pixelSize: 11; color: Theme.fgSurfaceVariant }
                                    }
                                }
                            }

                            GridLayout {
                                Layout.fillWidth: true; columns: 6; rowSpacing: 6; columnSpacing: 6
                                Repeater {
                                    model: [
                                        { city: "Gorzów Wlkp.", lat: 52.7325, lon: 15.2369 },
                                        { city: "Warsaw",       lat: 52.2297, lon: 21.0122 },
                                        { city: "Berlin",       lat: 52.5200, lon: 13.4050 },
                                        { city: "London",       lat: 51.5074, lon: -0.1278 },
                                        { city: "New York",     lat: 40.7128, lon: -74.0060 },
                                        { city: "Tokyo",        lat: 35.6762, lon: 139.6503 }
                                    ]
                                    GlassPill {
                                        required property var modelData
                                        Layout.fillWidth: true; implicitHeight: 34; cornerRadius: 12; interactive: true
                                        active: ShellState.weatherCity === modelData.city
                                        Text { anchors.centerIn: parent; text: parent.modelData.city; font.family: Theme.fontUi; font.pixelSize: 11; font.weight: parent.active ? Font.DemiBold : Font.Normal; color: parent.active ? Theme.fgPrimaryContainer : Theme.fgSurface; elide: Text.ElideRight }
                                        MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: ShellState.setWeatherLocation(parent.modelData.city, parent.modelData.lat, parent.modelData.lon) }
                                    }
                                }
                            }

                            Text { text: I18n.t("cheatTitle"); font.family: Theme.fontUi; font.pixelSize: 12; font.weight: Font.DemiBold; color: Theme.fgSurfaceVariant }

                            GridLayout {
                                Layout.fillWidth: true; columns: 2; rowSpacing: 8; columnSpacing: 10
                                Repeater {
                                    model: [
                                        { k: "SUPER + R",     d: I18n.t("kbLauncher") },
                                        { k: "SUPER + Space", d: I18n.t("kbControl") },
                                        { k: "SUPER + A",     d: I18n.t("kbIsland") },
                                        { k: "SUPER + Tab",   d: I18n.t("kbOverview") },
                                        { k: "Print",         d: I18n.t("kbCapture") },
                                        { k: "SUPER + G",     d: I18n.t("kbNotes") },
                                        { k: "SUPER + W",     d: I18n.t("kbWall") },
                                        { k: "SUPER + ,",     d: I18n.t("kbSettings") }
                                    ]
                                    Rectangle {
                                        required property var modelData
                                        Layout.fillWidth: true; implicitHeight: 40; radius: 13
                                        color: Qt.rgba(Theme.surfaceContainerHigh.r, Theme.surfaceContainerHigh.g, Theme.surfaceContainerHigh.b, Theme.isDark ? 0.28 : 0.38)
                                        border.width: 1
                                        border.color: Qt.rgba(1, 1, 1, Theme.isDark ? 0.08 : 0.25)

                                        RowLayout {
                                            anchors.fill: parent; anchors.leftMargin: 10; anchors.rightMargin: 10; spacing: 9
                                            Rectangle {
                                                implicitWidth: kLbl.implicitWidth + 14; implicitHeight: 24; radius: 8
                                                color: Qt.rgba(Theme.primary.r, Theme.primary.g, Theme.primary.b, 0.22)
                                                border.width: 1
                                                border.color: Qt.rgba(Theme.primary.r, Theme.primary.g, Theme.primary.b, 0.45)
                                                Text { id: kLbl; anchors.centerIn: parent; text: parent.parent.parent.modelData.k; font.family: Theme.fontMono; font.pixelSize: 10; font.bold: true; color: Theme.primary }
                                            }
                                            Text { text: parent.parent.modelData.d; font.family: Theme.fontUi; font.pixelSize: 11; color: Theme.fgSurface; Layout.fillWidth: true; elide: Text.ElideRight }
                                        }
                                    }
                                }
                            }

                            Item { Layout.fillHeight: true }
                        }
                    }
                }

                // ======================================================
                // FOOTER NAVIGATION BAR
                // ======================================================
                RowLayout {
                    Layout.fillWidth: true
                    spacing: 10

                    GlassPill {
                        visible: wizWin.step > 0
                        implicitWidth: backLbl.implicitWidth + 30
                        implicitHeight: 44
                        cornerRadius: 16
                        interactive: true
                        Text { id: backLbl; anchors.centerIn: parent; text: "󰁍  " + I18n.t("welcomeBack"); font.family: Theme.fontUi; font.pixelSize: 13; font.weight: Font.Medium; color: Theme.fgSurface }
                        MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: wizWin.step -= 1 }
                    }

                    GlassPill {
                        visible: wizWin.step === 2
                        implicitWidth: setBtnLbl.implicitWidth + 28
                        implicitHeight: 44
                        cornerRadius: 16
                        interactive: true
                        Text { id: setBtnLbl; anchors.centerIn: parent; text: "󰒓  " + I18n.t("settingsTitle"); font.family: Theme.fontUi; font.pixelSize: 12; font.weight: Font.Medium; color: Theme.fgSurface }
                        MouseArea {
                            anchors.fill: parent
                            cursorShape: Qt.PointingHandCursor
                            onClicked: {
                                ShellState.finishWelcome();
                                ShellState.toggleSettings(0);
                            }
                        }
                    }

                    Item { Layout.fillWidth: true }

                    GlassPill {
                        implicitWidth: nextLbl.implicitWidth + 40
                        implicitHeight: 44
                        cornerRadius: 16
                        interactive: true
                        active: true
                        Text {
                            id: nextLbl
                            anchors.centerIn: parent
                            text: wizWin.step < 2 ? (I18n.t("welcomeNext") + "  󰁔") : ("󰄬  " + I18n.t("welcomeFinish"))
                            font.family: Theme.fontUi
                            font.pixelSize: 13
                            font.weight: Font.Bold
                            color: Theme.fgPrimaryContainer
                        }
                        MouseArea {
                            anchors.fill: parent
                            cursorShape: Qt.PointingHandCursor
                            onClicked: {
                                if (wizWin.step < 2) wizWin.step += 1;
                                else ShellState.finishWelcome();
                            }
                        }
                    }
                }
            }
        }
    }
}
