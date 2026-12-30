import QtQuick
import QtQuick.Layouts
import QtQuick.Effects
import Quickshell
import Quickshell.Wayland
import Quickshell.Services.Pam
import "../services"

// Kova Native Wayland Session Lockscreen (WlSessionLock + PAM + Media Controls)
Scope {
    id: lockRoot

    property string passText: ""
    property string pendingPassword: ""
    property bool authenticating: false
    property bool unlocking: false
    property string errorText: ""
    property int shakeTick: 0

    readonly property string userName: Quickshell.env("USER") || "user"
    readonly property string avatarPath: {
        const home = Quickshell.env("HOME") || "";
        return home ? ("file://" + home + "/.face") : "";
    }

    function formatLockDate(d) {
        if (!d) return "";
        const fmt = ShellState.lockDateFormat || "full";
        if (fmt === "iso") return Qt.formatDateTime(d, "yyyy-MM-dd");
        if (fmt === "numeric") return Qt.formatDateTime(d, "dd/MM/yyyy");
        const wd = I18n.weekdays[(d.getDay() + 6) % 7] || "";
        const mn = I18n.months[d.getMonth()] || "";
        if (fmt === "short") return d.getDate() + " " + mn + " " + d.getFullYear();
        return wd + ", " + d.getDate() + " " + mn;
    }

    function submitPassword() {
        if (authenticating) return;
        errorText = "";
        pendingPassword = passText;
        passText = "";
        authenticating = true;
        if (!pam.start()) {
            // Fallback to standard PAM login stack if /etc/pam.d/hyprlock is missing
            if (pam.config !== "login") {
                pam.config = "login";
                if (pam.start()) return;
            }
            authenticating = false;
            pendingPassword = "";
            errorText = "PAM authentication unavailable";
        }
    }

    Connections {
        target: ShellState
        function onLockScreenOpenChanged() {
            if (!ShellState.lockScreenOpen) {
                if (pam.active) pam.abort();
                unlockFinishTimer.stop();
                lockRoot.passText = "";
                lockRoot.pendingPassword = "";
                lockRoot.authenticating = false;
                lockRoot.unlocking = false;
                lockRoot.errorText = "";
            }
        }
    }

    Timer {
        id: unlockFinishTimer
        interval: Math.max(10, ShellState.animMs(190))
        repeat: false
        onTriggered: ShellState.unlockScreen()
    }

    PamContext {
        id: pam
        config: "hyprlock"
        user: lockRoot.userName

        onPamMessage: {
            if (pam.message && String(pam.message).trim().length > 0 && (pam.messageIsError || !pam.responseRequired)) {
                lockRoot.errorText = String(pam.message).trim();
            }
            if (pam.responseRequired) {
                pam.respond(lockRoot.pendingPassword);
                lockRoot.pendingPassword = "";
            }
        }

        onCompleted: result => {
            lockRoot.authenticating = false;
            lockRoot.pendingPassword = "";
            if (result === PamResult.Success) {
                lockRoot.passText = "";
                lockRoot.errorText = "";
                lockRoot.unlocking = true;
                unlockFinishTimer.restart();
            } else {
                lockRoot.passText = "";
                if (lockRoot.errorText.length === 0) {
                    lockRoot.errorText = I18n.t("lockWrongPass");
                }
                lockRoot.shakeTick += 1;
            }
        }

        onError: err => {
            lockRoot.authenticating = false;
            lockRoot.pendingPassword = "";
            if (pam.config !== "login") {
                pam.config = "login";
                lockRoot.errorText = "Retrying with system PAM...";
            } else {
                lockRoot.errorText = "PAM: " + PamError.toString(err);
            }
            lockRoot.shakeTick += 1;
        }
    }

    SystemClock {
        id: lockClock
        precision: SystemClock.Minutes
    }

    WlSessionLock {
        id: sessionLock
        locked: ShellState.lockScreenOpen

        WlSessionLockSurface {
            id: lockSurface
            color: Theme.surface

            property bool entered: false
            readonly property bool shown: entered && !lockRoot.unlocking
            readonly property string screenWallPath: {
                const sName = (lockSurface.screen && lockSurface.screen.name) ? String(lockSurface.screen.name) : "";
                return ShellState.wallpaperForScreen(sName) || ShellState.currentWallpaper || "";
            }
            readonly property url screenWallUrl: screenWallPath ? ("file://" + encodeURI(screenWallPath)) : ""
            readonly property bool useBlur: ShellState.lockBlurStrength > 0.02
            readonly property bool depthActive: ShellState.lockDepthEnabled
                && ShellState.lockDepthMaskPath.length > 0
                && ShellState.lockDepthMaskWallpaper === screenWallPath
            readonly property url depthMaskUrl: depthActive
                ? ("file://" + encodeURI(ShellState.lockDepthMaskPath) + "?rev=" + ShellState.lockDepthRevision)
                : ""
            readonly property bool depthReady: depthActive && depthFgImg.status === Image.Ready

            function focusActivePass() {
                if (lockSurface.depthReady) depthPassField.forceActiveFocus();
                else passField.forceActiveFocus();
            }

            onDepthReadyChanged: Qt.callLater(() => lockSurface.focusActivePass())

            Component.onCompleted: Qt.callLater(() => {
                lockSurface.entered = true;
                lockSurface.focusActivePass();
            })

            // Full-screen wallpaper background + 3-layer Depth sandwich (0.00px drift during entrance/unlock scale!)
            Item {
                id: bgStage
                anchors.fill: parent
                opacity: (bgWall.status === Image.Ready && lockSurface.shown) ? 1.0 : 0.0
                scale: lockSurface.shown ? 1.0 : (lockRoot.unlocking ? 1.03 : 1.055)
                Behavior on opacity { NumberAnimation { duration: ShellState.animMs(lockRoot.unlocking ? 180 : 380); easing.type: Easing.OutCubic } }
                Behavior on scale { NumberAnimation { duration: ShellState.animMs(lockRoot.unlocking ? 180 : 480); easing.type: Easing.OutExpo } }

                // Layer 0: Base Wallpaper (crisp in Depth Mode; blurred via MultiEffect in Classic Mode)
                Image {
                    id: bgWall
                    z: 0
                    anchors.fill: parent
                    source: lockSurface.screenWallUrl
                    fillMode: Image.PreserveAspectCrop
                    asynchronous: true
                    cache: false
                    sourceSize.width: lockSurface.depthActive ? 1920 : 1280
                    sourceSize.height: lockSurface.depthActive ? 1080 : 720
                    visible: lockSurface.depthReady || !lockSurface.useBlur
                    layer.enabled: !lockSurface.depthReady && lockSurface.useBlur
                    layer.smooth: true
                }

                MultiEffect {
                    z: 0
                    anchors.fill: parent
                    source: bgWall
                    visible: !lockSurface.depthReady && lockSurface.useBlur && bgWall.status === Image.Ready
                    autoPaddingEnabled: false
                    blurEnabled: true
                    blur: lockSurface.shown ? Math.max(0.0, Math.min(1.0, ShellState.lockBlurStrength)) : 0.0
                    blurMax: 48
                    Behavior on blur { NumberAnimation { duration: ShellState.animMs(440); easing.type: Easing.OutCubic } }
                }

                // Layer 0.5: Subtle sky-only top contrast veil in Depth Mode so clock & date pop without muting foreground
                Rectangle {
                    z: 0.5
                    visible: lockSurface.depthReady
                    anchors.fill: parent
                    gradient: Gradient {
                        GradientStop { position: 0.00; color: Qt.rgba(Theme.surface.r, Theme.surface.g, Theme.surface.b, 0.44) }
                        GradientStop { position: 0.48; color: Qt.rgba(Theme.surface.r, Theme.surface.g, Theme.surface.b, 0.12) }
                        GradientStop { position: 0.72; color: "transparent" }
                        GradientStop { position: 1.00; color: Qt.rgba(Theme.surface.r, Theme.surface.g, Theme.surface.b, 0.36) }
                    }
                }

                // Layer 1: Giant Sculptural Depth Clock (sits BEHIND the foreground wallpaper cutout!)
                ColumnLayout {
                    id: depthClockLayer
                    z: 1
                    visible: lockSurface.depthReady
                    readonly property int depthPx: Math.max(110, Math.min(260, ShellState.lockDepthClockSize || 196))
                    readonly property color hourTint: Qt.tint("#ffffff", Qt.rgba(Theme.primary.r, Theme.primary.g, Theme.primary.b, 0.36))
                    readonly property color minTint: Qt.rgba(1.0, 1.0, 1.0, 0.95)
                    anchors.horizontalCenter: parent.horizontalCenter
                    y: Math.max(16, Math.round(parent.height * Math.max(0.04, Math.min(0.42, ShellState.lockDepthClockY || 0.14))))
                    spacing: 2

                    opacity: lockSurface.shown ? 1.0 : 0.0
                    transform: Translate {
                        y: lockSurface.shown ? 0 : (lockRoot.unlocking ? -18 : 34)
                        Behavior on y { NumberAnimation { duration: ShellState.animMs(lockRoot.unlocking ? 180 : 540); easing.type: Easing.OutExpo } }
                    }
                    Behavior on opacity { NumberAnimation { duration: ShellState.animMs(lockRoot.unlocking ? 170 : 380); easing.type: Easing.OutCubic } }

                    // Airy Date + Weather + Battery line above the giant clock
                    RowLayout {
                        Layout.alignment: Qt.AlignHCenter
                        spacing: 8

                        Text {
                            text: lockRoot.formatLockDate(lockClock.date)
                            font.family: Theme.fontUi
                            font.pixelSize: 16
                            font.weight: Font.Medium
                            color: Qt.rgba(1.0, 1.0, 1.0, 0.93)
                            style: Text.Raised
                            styleColor: Qt.rgba(0, 0, 0, 0.35)
                        }

                        Text {
                            visible: ShellState.lockShowWeather
                            text: "·"
                            font.family: Theme.fontUi
                            font.pixelSize: 16
                            font.weight: Font.Bold
                            color: Qt.rgba(1.0, 1.0, 1.0, 0.72)
                        }

                        RowLayout {
                            visible: ShellState.lockShowWeather
                            spacing: 4
                            Text {
                                text: WeatherService.icon
                                font.family: Theme.fontIcon
                                font.pixelSize: 15
                                color: depthClockLayer.hourTint
                                style: Text.Raised
                                styleColor: Qt.rgba(0, 0, 0, 0.35)
                            }
                            Text {
                                text: WeatherService.tempC + "°C"
                                font.family: Theme.fontUi
                                font.pixelSize: 16
                                font.weight: Font.DemiBold
                                color: Qt.rgba(1.0, 1.0, 1.0, 0.93)
                                style: Text.Raised
                                styleColor: Qt.rgba(0, 0, 0, 0.35)
                            }
                        }

                        Text {
                            visible: ShellState.lockShowBattery && PowerService.hasBattery
                            text: "·"
                            font.family: Theme.fontUi
                            font.pixelSize: 16
                            font.weight: Font.Bold
                            color: Qt.rgba(1.0, 1.0, 1.0, 0.72)
                        }

                        RowLayout {
                            visible: ShellState.lockShowBattery && PowerService.hasBattery
                            spacing: 4
                            Text {
                                text: PowerService.batteryIcon
                                font.family: Theme.fontIcon
                                font.pixelSize: 15
                                color: (!PowerService.charging && PowerService.batteryPercent <= 15) ? Theme.errorColor : depthClockLayer.hourTint
                                style: Text.Raised
                                styleColor: Qt.rgba(0, 0, 0, 0.35)
                            }
                            Text {
                                text: PowerService.batteryPercent + "%"
                                font.family: Theme.fontMono
                                font.pixelSize: 14
                                font.weight: Font.DemiBold
                                color: (!PowerService.charging && PowerService.batteryPercent <= 15) ? Theme.errorColor : Qt.rgba(1.0, 1.0, 1.0, 0.93)
                                style: Text.Raised
                                styleColor: Qt.rgba(0, 0, 0, 0.35)
                            }
                        }
                    }

                    // Horizontal Editorial Two-Tone Giant Clock (wide peak-framing split)
                    RowLayout {
                        visible: ShellState.lockClockStyle === "horizontal"
                        Layout.alignment: Qt.AlignHCenter
                        spacing: Math.round(depthClockLayer.depthPx * 0.14)

                        Text {
                            text: Qt.formatDateTime(lockClock.date, ShellState.use12hClock ? "hh" : "HH")
                            font.family: Theme.fontUi
                            font.pixelSize: depthClockLayer.depthPx
                            font.weight: Font.Medium
                            font.letterSpacing: -Math.round(depthClockLayer.depthPx * 0.03)
                            color: depthClockLayer.hourTint
                        }

                        Text {
                            text: Qt.formatDateTime(lockClock.date, "mm")
                            font.family: Theme.fontUi
                            font.pixelSize: depthClockLayer.depthPx
                            font.weight: Font.Medium
                            font.letterSpacing: -Math.round(depthClockLayer.depthPx * 0.03)
                            color: depthClockLayer.minTint
                        }
                    }

                    // Minimal Architectural Mono Depth Clock
                    RowLayout {
                        visible: ShellState.lockClockStyle === "minimal"
                        Layout.alignment: Qt.AlignHCenter
                        spacing: 4

                        Text {
                            text: Qt.formatDateTime(lockClock.date, ShellState.use12hClock ? "hh" : "HH")
                            font.family: Theme.fontMono
                            font.pixelSize: Math.round(depthClockLayer.depthPx * 0.78)
                            font.weight: Font.Medium
                            color: depthClockLayer.hourTint
                        }

                        Text {
                            text: ":"
                            font.family: Theme.fontMono
                            font.pixelSize: Math.round(depthClockLayer.depthPx * 0.68)
                            font.weight: Font.Light
                            color: Theme.primary
                            Layout.bottomMargin: Math.round(depthClockLayer.depthPx * 0.06)
                        }

                        Text {
                            text: Qt.formatDateTime(lockClock.date, "mm")
                            font.family: Theme.fontMono
                            font.pixelSize: Math.round(depthClockLayer.depthPx * 0.78)
                            font.weight: Font.Light
                            color: depthClockLayer.minTint
                        }
                    }

                    // Stacked Giant Depth Clock
                    ColumnLayout {
                        visible: ShellState.lockClockStyle === "stacked"
                        Layout.alignment: Qt.AlignHCenter
                        spacing: -Math.round(depthClockLayer.depthPx * 0.24)

                        Text {
                            Layout.alignment: Qt.AlignHCenter
                            text: Qt.formatDateTime(lockClock.date, ShellState.use12hClock ? "hh" : "HH")
                            font.family: Theme.fontUi
                            font.pixelSize: Math.round(depthClockLayer.depthPx * 0.88)
                            font.weight: Font.Black
                            color: depthClockLayer.hourTint
                        }

                        Text {
                            Layout.alignment: Qt.AlignHCenter
                            text: Qt.formatDateTime(lockClock.date, "mm")
                            font.family: Theme.fontUi
                            font.pixelSize: Math.round(depthClockLayer.depthPx * 0.88)
                            font.weight: Font.Black
                            color: depthClockLayer.minTint
                        }
                    }

                    // Optional custom greeting below clock (also gently layered behind peaks if low)
                    Text {
                        visible: String(ShellState.lockGreeting || "").trim().length > 0
                        Layout.alignment: Qt.AlignHCenter
                        text: ShellState.lockGreeting
                        font.family: Theme.fontUi
                        font.pixelSize: 15
                        font.weight: Font.Medium
                        color: Qt.rgba(1.0, 1.0, 1.0, 0.88)
                        style: Text.Raised
                        styleColor: Qt.rgba(0, 0, 0, 0.35)
                    }
                }

                // Layer 2: Pre-computed Foreground Wallpaper Cutout (0% extra GPU shader, exact 0.00px alignment!)
                Image {
                    id: depthFgImg
                    z: 2
                    visible: lockSurface.depthActive
                    anchors.fill: parent
                    source: lockSurface.depthMaskUrl
                    fillMode: Image.PreserveAspectCrop
                    asynchronous: true
                    cache: false
                    smooth: true
                    sourceSize.width: 1920
                    sourceSize.height: 1080
                }
            }

            // Soft tinted scrim for guaranteed legibility in Classic Mode
            Rectangle {
                id: dimScrim
                visible: !lockSurface.depthReady
                anchors.fill: parent
                readonly property real baseDim: Math.max(0.10, Math.min(0.78, ShellState.lockDimAmount))
                opacity: lockSurface.shown ? 1.0 : 0.0
                Behavior on opacity { NumberAnimation { duration: ShellState.animMs(lockRoot.unlocking ? 180 : 320); easing.type: Easing.OutCubic } }
                gradient: Gradient {
                    GradientStop { position: 0.0; color: Qt.rgba(Theme.surface.r, Theme.surface.g, Theme.surface.b, Math.max(0.08, dimScrim.baseDim - 0.10)) }
                    GradientStop { position: 1.0; color: Qt.rgba(Theme.surface.r, Theme.surface.g, Theme.surface.b, Math.min(0.84, dimScrim.baseDim + 0.14)) }
                }
            }

            // Clicking anywhere refocuses the active password field
            MouseArea {
                anchors.fill: parent
                onClicked: lockSurface.focusActivePass()
            }

            // Main Kova M3 lock column — Classic Mode (positionable: top | center | bottom, smooth M3 entrance)
            ColumnLayout {
                id: mainLockCol
                visible: !lockSurface.depthReady
                readonly property int clockPx: Math.max(64, Math.min(144, ShellState.lockClockSize || 96))
                readonly property string posMode: ShellState.lockClockPosition || "center"
                anchors.horizontalCenter: parent.horizontalCenter
                y: posMode === "top"
                    ? Math.max(48, Math.round(parent.height * 0.11))
                    : (posMode === "bottom"
                        ? Math.max(48, Math.round(parent.height - height - Math.max(76, parent.height * 0.11)))
                        : Math.max(32, Math.round((parent.height - height) / 2)))
                width: 420
                spacing: 18

                opacity: lockSurface.shown ? 1.0 : 0.0
                scale: lockSurface.shown ? 1.0 : (lockRoot.unlocking ? 0.96 : 0.93)
                transform: Translate {
                    y: lockSurface.shown ? 0 : (lockRoot.unlocking ? -14 : 24)
                    Behavior on y { NumberAnimation { duration: ShellState.animMs(lockRoot.unlocking ? 180 : 420); easing.type: Easing.OutExpo } }
                }
                Behavior on opacity { NumberAnimation { duration: ShellState.animMs(lockRoot.unlocking ? 170 : 320); easing.type: Easing.OutCubic } }
                Behavior on scale { NumberAnimation { duration: ShellState.animMs(lockRoot.unlocking ? 180 : 420); easing.type: Easing.OutExpo } }

                // Date + Weather + Battery pill
                Rectangle {
                    Layout.alignment: Qt.AlignHCenter
                    implicitWidth: topMetaRow.implicitWidth + 28
                    implicitHeight: 34
                    radius: 17
                    color: Theme.panelBg

                    RowLayout {
                        id: topMetaRow
                        anchors.centerIn: parent
                        spacing: 10

                        Text {
                            text: lockRoot.formatLockDate(lockClock.date)
                            font.family: Theme.fontUi
                            font.pixelSize: 13
                            font.weight: Font.Medium
                            color: Theme.fgSurface
                        }

                        Rectangle { visible: ShellState.lockShowWeather; implicitWidth: 4; implicitHeight: 4; radius: 2; color: Theme.primary }

                        RowLayout {
                            visible: ShellState.lockShowWeather
                            spacing: 4
                            Text {
                                text: WeatherService.icon
                                font.family: Theme.fontIcon
                                font.pixelSize: 14
                                color: Theme.tertiary
                            }
                            Text {
                                text: WeatherService.tempC + "°C"
                                font.family: Theme.fontMono
                                font.pixelSize: 13
                                font.weight: Font.DemiBold
                                color: Theme.tertiary
                            }
                        }

                        Rectangle {
                            visible: ShellState.lockShowBattery && PowerService.hasBattery
                            implicitWidth: 4; implicitHeight: 4; radius: 2; color: Theme.primary
                        }

                        RowLayout {
                            visible: ShellState.lockShowBattery && PowerService.hasBattery
                            spacing: 4
                            Text {
                                text: PowerService.batteryIcon
                                font.family: Theme.fontIcon
                                font.pixelSize: 14
                                color: (!PowerService.charging && PowerService.batteryPercent <= 15) ? Theme.errorColor : Theme.primary
                            }
                            Text {
                                text: PowerService.batteryPercent + "%"
                                font.family: Theme.fontMono
                                font.pixelSize: 13
                                font.weight: Font.DemiBold
                                color: (!PowerService.charging && PowerService.batteryPercent <= 15) ? Theme.errorColor : Theme.fgSurface
                            }
                        }
                    }
                }

                // Huge Hero Clock (Horizontal OR Minimal Mono OR Android 15 Stacked Giant)
                RowLayout {
                    visible: ShellState.lockClockStyle === "horizontal" || ShellState.lockClockStyle === "minimal"
                    Layout.alignment: Qt.AlignHCenter
                    spacing: ShellState.lockClockStyle === "minimal" ? 2 : 4

                    Text {
                        text: Qt.formatDateTime(lockClock.date, ShellState.use12hClock ? "hh" : "HH")
                        font.family: ShellState.lockClockStyle === "minimal" ? Theme.fontMono : Theme.fontUi
                        font.pixelSize: ShellState.lockClockStyle === "minimal" ? Math.round(mainLockCol.clockPx * 0.78) : mainLockCol.clockPx
                        font.weight: ShellState.lockClockStyle === "minimal" ? Font.Medium : Font.Bold
                        color: Theme.fgSurface
                    }

                    Text {
                        text: ":"
                        font.family: ShellState.lockClockStyle === "minimal" ? Theme.fontMono : Theme.fontUi
                        font.pixelSize: Math.round((ShellState.lockClockStyle === "minimal" ? mainLockCol.clockPx * 0.72 : mainLockCol.clockPx) * 0.88)
                        font.weight: Font.Bold
                        color: Theme.primary
                        Layout.bottomMargin: ShellState.lockClockStyle === "minimal" ? 4 : 8
                    }

                    Text {
                        text: Qt.formatDateTime(lockClock.date, "mm")
                        font.family: ShellState.lockClockStyle === "minimal" ? Theme.fontMono : Theme.fontUi
                        font.pixelSize: ShellState.lockClockStyle === "minimal" ? Math.round(mainLockCol.clockPx * 0.78) : mainLockCol.clockPx
                        font.weight: ShellState.lockClockStyle === "minimal" ? Font.Light : Font.Light
                        color: Theme.fgSurface
                    }
                }

                ColumnLayout {
                    visible: ShellState.lockClockStyle === "stacked"
                    Layout.alignment: Qt.AlignHCenter
                    spacing: -Math.round(mainLockCol.clockPx * 0.21)

                    Text {
                        Layout.alignment: Qt.AlignHCenter
                        text: Qt.formatDateTime(lockClock.date, ShellState.use12hClock ? "hh" : "HH")
                        font.family: Theme.fontUi
                        font.pixelSize: Math.round(mainLockCol.clockPx * 1.12)
                        font.weight: Font.Black
                        color: Theme.fgSurface
                    }

                    Text {
                        Layout.alignment: Qt.AlignHCenter
                        text: Qt.formatDateTime(lockClock.date, "mm")
                        font.family: Theme.fontUi
                        font.pixelSize: Math.round(mainLockCol.clockPx * 1.12)
                        font.weight: Font.Black
                        color: Theme.primary
                    }
                }

                // Optional custom greeting message
                Text {
                    visible: String(ShellState.lockGreeting || "").trim().length > 0
                    Layout.alignment: Qt.AlignHCenter
                    text: ShellState.lockGreeting
                    font.family: Theme.fontUi
                    font.pixelSize: 14
                    font.weight: Font.Medium
                    color: Theme.fgSurfaceVariant
                    opacity: 0.90
                }

                // Now Playing Media Card (controls music directly on the lockscreen!)
                GlassPill {
                    visible: ShellState.lockShowMedia && MediaService.hasPlayer
                    Layout.fillWidth: true
                    implicitHeight: 84
                    cornerRadius: 24

                    RoundedImage {
                        anchors.fill: parent
                        radius: 24
                        source: MediaService.artUrl
                        imageOpacity: MediaService.artUrl.length > 0 ? 0.16 : 0.0
                    }

                    RowLayout {
                        anchors.fill: parent
                        anchors.leftMargin: 12
                        anchors.rightMargin: 14
                        spacing: 12

                        Item {
                            implicitWidth: 58
                            implicitHeight: 58
                            Rectangle {
                                anchors.fill: parent
                                radius: 15
                                color: Qt.rgba(Theme.primaryContainer.r, Theme.primaryContainer.g, Theme.primaryContainer.b, 0.5)
                            }
                            RoundedImage {
                                id: lockArt
                                anchors.fill: parent
                                anchors.margins: 1
                                radius: 14
                                source: MediaService.artUrl
                            }
                            Text {
                                anchors.centerIn: parent
                                text: "󰝚"
                                font.family: Theme.fontIcon
                                font.pixelSize: 22
                                color: Theme.primary
                                visible: lockArt.status !== Image.Ready
                            }
                        }

                        ColumnLayout {
                            Layout.fillWidth: true
                            spacing: 2
                            Text {
                                Layout.fillWidth: true
                                text: MediaService.title
                                font.family: Theme.fontUi
                                font.pixelSize: 13
                                font.weight: Font.Bold
                                color: Theme.fgSurface
                                elide: Text.ElideRight
                            }
                            Text {
                                Layout.fillWidth: true
                                text: MediaService.artist || MediaService.playerName
                                font.family: Theme.fontUi
                                font.pixelSize: 11
                                color: Theme.fgSurfaceVariant
                                elide: Text.ElideRight
                            }
                        }

                        RowLayout {
                            spacing: 4
                            Rectangle {
                                implicitWidth: 28; implicitHeight: 28; radius: 14; color: "transparent"
                                Text { anchors.centerIn: parent; text: "󰒮"; font.family: Theme.fontIcon; font.pixelSize: 15; color: Theme.fgSurface }
                                MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: MediaService.previous() }
                            }
                            Rectangle {
                                implicitWidth: 36; implicitHeight: 36; radius: 18; color: Theme.primary
                                Text { anchors.centerIn: parent; text: MediaService.isPlaying ? "󰏤" : "󰐊"; font.family: Theme.fontIcon; font.pixelSize: 17; color: Theme.fgPrimary }
                                MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: MediaService.playPause() }
                            }
                            Rectangle {
                                implicitWidth: 28; implicitHeight: 28; radius: 14; color: "transparent"
                                Text { anchors.centerIn: parent; text: "󰒭"; font.family: Theme.fontIcon; font.pixelSize: 15; color: Theme.fgSurface }
                                MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: MediaService.next() }
                            }
                        }
                    }
                }

                // Kova Password Authentication Card
                Rectangle {
                    id: authCard
                    Layout.fillWidth: true
                    implicitHeight: authCol.implicitHeight + 32
                    radius: Theme.rXl
                    color: Theme.panelBg

                    property real shakeX: 0
                    transform: Translate { x: authCard.shakeX }

                    Connections {
                        target: lockRoot
                        function onShakeTickChanged() {
                            shakeAnim.restart();
                        }
                    }

                    SequentialAnimation {
                        id: shakeAnim
                        NumberAnimation { target: authCard; property: "shakeX"; to: -12; duration: 45 }
                        NumberAnimation { target: authCard; property: "shakeX"; to: 12; duration: 55 }
                        NumberAnimation { target: authCard; property: "shakeX"; to: -8; duration: 50 }
                        NumberAnimation { target: authCard; property: "shakeX"; to: 8; duration: 50 }
                        NumberAnimation { target: authCard; property: "shakeX"; to: 0; duration: 45 }
                    }

                    ColumnLayout {
                        id: authCol
                        anchors.left: parent.left
                        anchors.right: parent.right
                        anchors.top: parent.top
                        anchors.margins: 16
                        spacing: 12

                        // User Avatar & Distro badge (toggleable; loads ~/.face if present, else Material You badge)
                        RowLayout {
                            visible: ShellState.lockShowAvatar
                            Layout.alignment: Qt.AlignHCenter
                            spacing: 12

                            Rectangle {
                                implicitWidth: 44
                                implicitHeight: 44
                                radius: 22
                                color: Theme.primaryContainer
                                clip: true

                                RoundedImage {
                                    id: lockAvatarImg
                                    anchors.fill: parent
                                    radius: 22
                                    sourceWidth: 120
                                    sourceHeight: 120
                                    source: lockRoot.avatarPath
                                }

                                Text {
                                    anchors.centerIn: parent
                                    text: ShellState.distroIcon
                                    font.family: Theme.fontIcon
                                    font.pixelSize: 22
                                    color: Theme.fgPrimaryContainer
                                    visible: lockAvatarImg.status !== Image.Ready
                                }
                            }

                            ColumnLayout {
                                spacing: 0
                                Text { text: lockRoot.userName; font.family: Theme.fontUi; font.pixelSize: 15; font.weight: Font.Bold; color: Theme.fgSurface }
                                Text { text: "Kova  •  " + ShellState.distroName; font.family: Theme.fontMono; font.pixelSize: 10; color: Theme.fgSurfaceVariant }
                            }
                        }

                        // Password input pill
                        Rectangle {
                            Layout.fillWidth: true
                            implicitHeight: 46
                            radius: Theme.rLg
                            color: Theme.tonalMid
                            border.width: lockRoot.errorText.length > 0 || passField.activeFocus ? 2 : 0
                            border.color: lockRoot.errorText.length > 0 ? Theme.errorColor : Theme.primary

                            RowLayout {
                                anchors.fill: parent
                                anchors.leftMargin: 16
                                anchors.rightMargin: 6
                                spacing: 10

                                Text { text: "󰌾"; font.family: Theme.fontIcon; font.pixelSize: 16; color: lockRoot.errorText.length > 0 ? Theme.errorColor : Theme.primary }

                                TextInput {
                                    id: passField
                                    Layout.fillWidth: true
                                    echoMode: TextInput.Password
                                    passwordCharacter: "●"
                                    font.family: Theme.fontUi
                                    font.pixelSize: 14
                                    color: Theme.fgSurface
                                    selectionColor: Theme.primaryContainer
                                    selectedTextColor: Theme.fgPrimaryContainer
                                    clip: true
                                    focus: true
                                    enabled: !lockRoot.authenticating

                                    Connections {
                                        target: lockRoot
                                        function onPassTextChanged() {
                                            if (passField.text !== lockRoot.passText) {
                                                passField.text = lockRoot.passText;
                                            }
                                        }
                                        function onAuthenticatingChanged() {
                                            if (!lockRoot.authenticating) lockSurface.focusActivePass();
                                        }
                                    }

                                    onTextEdited: {
                                        lockRoot.passText = text;
                                        if (lockRoot.errorText.length > 0) lockRoot.errorText = "";
                                    }

                                    Component.onCompleted: forceActiveFocus()
                                    Keys.onReturnPressed: lockRoot.submitPassword()
                                    Keys.onEnterPressed: lockRoot.submitPassword()

                                    Text {
                                        anchors.verticalCenter: parent.verticalCenter
                                        text: lockRoot.authenticating ? I18n.t("lockAuthenticating") : I18n.t("lockPlaceholder")
                                        font.family: Theme.fontUi
                                        font.pixelSize: 13
                                        color: Theme.fgSurfaceVariant
                                        opacity: 0.72
                                        visible: passField.text.length === 0
                                    }
                                }

                                Rectangle {
                                    implicitWidth: 34
                                    implicitHeight: 34
                                    radius: 17
                                    color: Theme.primary
                                    opacity: lockRoot.authenticating ? 0.55 : 1.0

                                    Text {
                                        anchors.centerIn: parent
                                        text: lockRoot.authenticating ? "󰑐" : "󰌿"
                                        font.family: Theme.fontIcon
                                        font.pixelSize: 16
                                        color: Theme.fgPrimary
                                    }

                                    MouseArea {
                                        anchors.fill: parent
                                        cursorShape: Qt.PointingHandCursor
                                        onClicked: lockRoot.submitPassword()
                                    }
                                }
                            }
                        }

                        Text {
                            visible: lockRoot.errorText.length > 0
                            Layout.alignment: Qt.AlignHCenter
                            text: lockRoot.errorText
                            font.family: Theme.fontUi
                            font.pixelSize: 12
                            font.weight: Font.Medium
                            color: Theme.errorColor
                        }
                    }
                }
            }

            // Depth Mode — Bottom-Left Floating Media Card
            GlassPill {
                id: depthMediaCard
                visible: lockSurface.depthReady && ShellState.lockShowMedia && MediaService.hasPlayer
                anchors.left: parent.left
                anchors.bottom: parent.bottom
                anchors.margins: 24
                width: 316
                implicitHeight: 74
                cornerRadius: 22
                z: 12

                opacity: lockSurface.shown ? 1.0 : 0.0
                transform: Translate {
                    y: lockSurface.shown ? 0 : 14
                    Behavior on y { NumberAnimation { duration: ShellState.animMs(360); easing.type: Easing.OutExpo } }
                }
                Behavior on opacity { NumberAnimation { duration: ShellState.animMs(280); easing.type: Easing.OutCubic } }

                RoundedImage {
                    anchors.fill: parent
                    radius: 22
                    source: MediaService.artUrl
                    imageOpacity: MediaService.artUrl.length > 0 ? 0.18 : 0.0
                }

                RowLayout {
                    anchors.fill: parent
                    anchors.leftMargin: 10
                    anchors.rightMargin: 12
                    spacing: 10

                    Item {
                        implicitWidth: 52
                        implicitHeight: 52
                        Rectangle {
                            anchors.fill: parent
                            radius: 13
                            color: Qt.rgba(Theme.primaryContainer.r, Theme.primaryContainer.g, Theme.primaryContainer.b, 0.5)
                        }
                        RoundedImage {
                            id: depthLockArt
                            anchors.fill: parent
                            anchors.margins: 1
                            radius: 12
                            source: MediaService.artUrl
                        }
                        Text {
                            anchors.centerIn: parent
                            text: "󰝚"
                            font.family: Theme.fontIcon
                            font.pixelSize: 20
                            color: Theme.primary
                            visible: depthLockArt.status !== Image.Ready
                        }
                    }

                    ColumnLayout {
                        Layout.fillWidth: true
                        spacing: 1
                        Text {
                            Layout.fillWidth: true
                            text: MediaService.title
                            font.family: Theme.fontUi
                            font.pixelSize: 12
                            font.weight: Font.Bold
                            color: Theme.fgSurface
                            elide: Text.ElideRight
                        }
                        Text {
                            Layout.fillWidth: true
                            text: MediaService.artist || MediaService.playerName
                            font.family: Theme.fontUi
                            font.pixelSize: 10
                            color: Theme.fgSurfaceVariant
                            elide: Text.ElideRight
                        }
                    }

                    RowLayout {
                        spacing: 2
                        Rectangle {
                            implicitWidth: 26; implicitHeight: 26; radius: 13; color: "transparent"
                            Text { anchors.centerIn: parent; text: "󰒮"; font.family: Theme.fontIcon; font.pixelSize: 14; color: Theme.fgSurface }
                            MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: MediaService.previous() }
                        }
                        Rectangle {
                            implicitWidth: 32; implicitHeight: 32; radius: 16; color: Theme.primary
                            Text { anchors.centerIn: parent; text: MediaService.isPlaying ? "󰏤" : "󰐊"; font.family: Theme.fontIcon; font.pixelSize: 15; color: Theme.fgPrimary }
                            MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: MediaService.playPause() }
                        }
                        Rectangle {
                            implicitWidth: 26; implicitHeight: 26; radius: 13; color: "transparent"
                            Text { anchors.centerIn: parent; text: "󰒭"; font.family: Theme.fontIcon; font.pixelSize: 14; color: Theme.fgSurface }
                            MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: MediaService.next() }
                        }
                    }
                }
            }

            // Depth Mode — Sleek Bottom-Center Frosted Auth Capsule (leaves mountain & clock unobstructed!)
            ColumnLayout {
                id: depthAuthDock
                visible: lockSurface.depthReady
                anchors.horizontalCenter: parent.horizontalCenter
                anchors.bottom: parent.bottom
                anchors.bottomMargin: 28
                spacing: 8
                z: 12

                opacity: lockSurface.shown ? 1.0 : 0.0
                transform: Translate {
                    y: lockSurface.shown ? 0 : (lockRoot.unlocking ? 12 : 20)
                    Behavior on y { NumberAnimation { duration: ShellState.animMs(lockRoot.unlocking ? 180 : 400); easing.type: Easing.OutExpo } }
                }
                Behavior on opacity { NumberAnimation { duration: ShellState.animMs(lockRoot.unlocking ? 170 : 300); easing.type: Easing.OutCubic } }

                Rectangle {
                    id: depthAuthPill
                    Layout.alignment: Qt.AlignHCenter
                    implicitWidth: 386
                    implicitHeight: 54
                    radius: 27
                    color: Theme.panelBg
                    border.width: lockRoot.errorText.length > 0 ? 2 : 1
                    border.color: lockRoot.errorText.length > 0
                        ? Theme.errorColor
                        : (depthPassField.activeFocus
                            ? Qt.rgba(Theme.primary.r, Theme.primary.g, Theme.primary.b, 0.58)
                            : Qt.rgba(Theme.fgSurface.r, Theme.fgSurface.g, Theme.fgSurface.b, 0.14))

                    property real shakeX: 0
                    transform: Translate { x: depthAuthPill.shakeX }

                    Connections {
                        target: lockRoot
                        function onShakeTickChanged() {
                            if (lockSurface.depthReady) depthShakeAnim.restart();
                        }
                    }

                    SequentialAnimation {
                        id: depthShakeAnim
                        NumberAnimation { target: depthAuthPill; property: "shakeX"; to: -12; duration: 45 }
                        NumberAnimation { target: depthAuthPill; property: "shakeX"; to: 12; duration: 55 }
                        NumberAnimation { target: depthAuthPill; property: "shakeX"; to: -8; duration: 50 }
                        NumberAnimation { target: depthAuthPill; property: "shakeX"; to: 8; duration: 50 }
                        NumberAnimation { target: depthAuthPill; property: "shakeX"; to: 0; duration: 45 }
                    }

                    RowLayout {
                        anchors.fill: parent
                        anchors.leftMargin: 9
                        anchors.rightMargin: 9
                        spacing: 10

                        // Circular User Avatar (or distro emblem)
                        Rectangle {
                            visible: ShellState.lockShowAvatar
                            implicitWidth: 36
                            implicitHeight: 36
                            radius: 18
                            color: Theme.primaryContainer
                            clip: true

                            RoundedImage {
                                id: depthAvatarImg
                                anchors.fill: parent
                                radius: 18
                                sourceWidth: 96
                                sourceHeight: 96
                                source: lockRoot.avatarPath
                            }

                            Text {
                                anchors.centerIn: parent
                                text: ShellState.distroIcon
                                font.family: Theme.fontIcon
                                font.pixelSize: 17
                                color: Theme.fgPrimaryContainer
                                visible: depthAvatarImg.status !== Image.Ready
                            }
                        }

                        // Compact User Name badge
                        Text {
                            visible: ShellState.lockShowAvatar
                            text: lockRoot.userName
                            font.family: Theme.fontUi
                            font.pixelSize: 12
                            font.weight: Font.Bold
                            color: Theme.fgSurface
                        }

                        Rectangle {
                            visible: ShellState.lockShowAvatar
                            implicitWidth: 1
                            implicitHeight: 18
                            color: Qt.rgba(Theme.fgSurface.r, Theme.fgSurface.g, Theme.fgSurface.b, 0.16)
                        }

                        // Inline Password Input
                        TextInput {
                            id: depthPassField
                            Layout.fillWidth: true
                            echoMode: TextInput.Password
                            passwordCharacter: "●"
                            font.family: Theme.fontUi
                            font.pixelSize: 13
                            color: Theme.fgSurface
                            selectionColor: Theme.primaryContainer
                            selectedTextColor: Theme.fgPrimaryContainer
                            clip: true
                            enabled: !lockRoot.authenticating

                            Connections {
                                target: lockRoot
                                function onPassTextChanged() {
                                    if (depthPassField.text !== lockRoot.passText) {
                                        depthPassField.text = lockRoot.passText;
                                    }
                                }
                            }

                            onTextEdited: {
                                lockRoot.passText = text;
                                if (lockRoot.errorText.length > 0) lockRoot.errorText = "";
                            }

                            Keys.onReturnPressed: lockRoot.submitPassword()
                            Keys.onEnterPressed: lockRoot.submitPassword()

                            Text {
                                anchors.verticalCenter: parent.verticalCenter
                                text: lockRoot.authenticating ? I18n.t("lockAuthenticating") : I18n.t("lockPlaceholder")
                                font.family: Theme.fontUi
                                font.pixelSize: 12
                                color: Theme.fgSurfaceVariant
                                opacity: 0.72
                                visible: depthPassField.text.length === 0
                            }
                        }

                        // Unlock Submit Pill Button
                        Rectangle {
                            implicitWidth: 36
                            implicitHeight: 36
                            radius: 18
                            color: Theme.primary
                            opacity: lockRoot.authenticating ? 0.55 : 1.0

                            Text {
                                anchors.centerIn: parent
                                text: lockRoot.authenticating ? "󰑐" : "󰌿"
                                font.family: Theme.fontIcon
                                font.pixelSize: 16
                                color: Theme.fgPrimary
                            }

                            MouseArea {
                                anchors.fill: parent
                                cursorShape: Qt.PointingHandCursor
                                onClicked: lockRoot.submitPassword()
                            }
                        }
                    }
                }

                // Error feedback or subtle whisper caption
                Text {
                    Layout.alignment: Qt.AlignHCenter
                    text: lockRoot.errorText.length > 0 ? lockRoot.errorText : ("Kova  ·  " + ShellState.distroName)
                    font.family: lockRoot.errorText.length > 0 ? Theme.fontUi : Theme.fontMono
                    font.pixelSize: lockRoot.errorText.length > 0 ? 12 : 10
                    font.weight: lockRoot.errorText.length > 0 ? Font.Medium : Font.Normal
                    color: lockRoot.errorText.length > 0 ? Theme.errorColor : Qt.rgba(1.0, 1.0, 1.0, 0.72)
                    style: Text.Raised
                    styleColor: Qt.rgba(0, 0, 0, 0.42)
                }
            }

            // Bottom-right quick power buttons (with smooth entrance & tactile hover/press physics)
            RowLayout {
                anchors.right: parent.right
                anchors.bottom: parent.bottom
                anchors.margins: 24
                spacing: 8
                z: 12
                opacity: lockSurface.shown ? 1.0 : 0.0
                transform: Translate {
                    y: lockSurface.shown ? 0 : 14
                    Behavior on y { NumberAnimation { duration: ShellState.animMs(360); easing.type: Easing.OutExpo } }
                }
                Behavior on opacity { NumberAnimation { duration: ShellState.animMs(280); easing.type: Easing.OutCubic } }

                GlassPill {
                    implicitWidth: 38; implicitHeight: 38; cornerRadius: 19; interactive: true
                    scale: pSuspM.pressed ? 0.90 : (pSuspM.containsMouse ? 1.08 : 1.0)
                    Behavior on scale { NumberAnimation { duration: ShellState.animMs(130); easing.type: Easing.OutCubic } }
                    Text { anchors.centerIn: parent; text: "󰒲"; font.family: Theme.fontIcon; font.pixelSize: 17; color: Theme.fgSurface }
                    MouseArea { id: pSuspM; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: Quickshell.execDetached(["sh", "-c", "[ -d /run/systemd/system ] && command -v systemctl >/dev/null 2>&1 && systemctl suspend || loginctl suspend"]) }
                }

                GlassPill {
                    implicitWidth: 38; implicitHeight: 38; cornerRadius: 19; interactive: true
                    scale: pRebM.pressed ? 0.90 : (pRebM.containsMouse ? 1.08 : 1.0)
                    Behavior on scale { NumberAnimation { duration: ShellState.animMs(130); easing.type: Easing.OutCubic } }
                    Text { anchors.centerIn: parent; text: "󰜉"; font.family: Theme.fontIcon; font.pixelSize: 17; color: Theme.fgSurface }
                    MouseArea { id: pRebM; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: Quickshell.execDetached(["sh", "-c", "[ -d /run/systemd/system ] && command -v systemctl >/dev/null 2>&1 && systemctl reboot || loginctl reboot"]) }
                }

                GlassPill {
                    implicitWidth: 38; implicitHeight: 38; cornerRadius: 19; interactive: true
                    scale: pOffM.pressed ? 0.90 : (pOffM.containsMouse ? 1.08 : 1.0)
                    Behavior on scale { NumberAnimation { duration: ShellState.animMs(130); easing.type: Easing.OutCubic } }
                    Text { anchors.centerIn: parent; text: "󰐥"; font.family: Theme.fontIcon; font.pixelSize: 17; color: Theme.errorColor }
                    MouseArea { id: pOffM; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: Quickshell.execDetached(["sh", "-c", "[ -d /run/systemd/system ] && command -v systemctl >/dev/null 2>&1 && systemctl poweroff || loginctl poweroff"]) }
                }
            }
        }
    }
}
