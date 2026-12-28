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
        if (authenticating || passText.length === 0) return;
        errorText = "";
        pendingPassword = passText;
        passText = "";
        authenticating = true;
        if (!pam.start()) {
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
                lockRoot.errorText = I18n.t("lockWrongPass");
                lockRoot.shakeTick += 1;
            }
        }

        onError: err => {
            lockRoot.authenticating = false;
            lockRoot.pendingPassword = "";
            lockRoot.errorText = "PAM: " + PamError.toString(err);
            lockRoot.shakeTick += 1;
        }
    }

    SystemClock {
        id: lockClock
        precision: ShellState.lockScreenOpen ? SystemClock.Seconds : SystemClock.Minutes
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

            Component.onCompleted: Qt.callLater(() => {
                lockSurface.entered = true;
                passField.forceActiveFocus();
            })

            // Full-screen wallpaper background (per-monitor aware, bounded sourceSize for low RAM)
            Item {
                id: bgStage
                anchors.fill: parent
                opacity: (bgWall.status === Image.Ready && lockSurface.shown) ? 1.0 : 0.0
                scale: lockSurface.shown ? 1.0 : (lockRoot.unlocking ? 1.03 : 1.055)
                Behavior on opacity { NumberAnimation { duration: ShellState.animMs(lockRoot.unlocking ? 180 : 380); easing.type: Easing.OutCubic } }
                Behavior on scale { NumberAnimation { duration: ShellState.animMs(lockRoot.unlocking ? 180 : 480); easing.type: Easing.OutExpo } }

                Image {
                    id: bgWall
                    anchors.fill: parent
                    source: lockSurface.screenWallUrl
                    fillMode: Image.PreserveAspectCrop
                    asynchronous: true
                    cache: false
                    sourceSize.width: 1280
                    sourceSize.height: 720
                    visible: !lockSurface.useBlur
                    layer.enabled: lockSurface.useBlur
                    layer.smooth: true
                }

                MultiEffect {
                    anchors.fill: parent
                    source: bgWall
                    visible: lockSurface.useBlur && bgWall.status === Image.Ready
                    autoPaddingEnabled: false
                    blurEnabled: true
                    blur: lockSurface.shown ? Math.max(0.0, Math.min(1.0, ShellState.lockBlurStrength)) : 0.0
                    blurMax: 48
                    Behavior on blur { NumberAnimation { duration: ShellState.animMs(440); easing.type: Easing.OutCubic } }
                }
            }

            // Soft tinted scrim for guaranteed legibility (fixed explicit id so alpha is never NaN!)
            Rectangle {
                id: dimScrim
                anchors.fill: parent
                readonly property real baseDim: Math.max(0.10, Math.min(0.78, ShellState.lockDimAmount))
                opacity: lockSurface.shown ? 1.0 : 0.0
                Behavior on opacity { NumberAnimation { duration: ShellState.animMs(lockRoot.unlocking ? 180 : 320); easing.type: Easing.OutCubic } }
                gradient: Gradient {
                    GradientStop { position: 0.0; color: Qt.rgba(Theme.surface.r, Theme.surface.g, Theme.surface.b, Math.max(0.08, dimScrim.baseDim - 0.10)) }
                    GradientStop { position: 1.0; color: Qt.rgba(Theme.surface.r, Theme.surface.g, Theme.surface.b, Math.min(0.84, dimScrim.baseDim + 0.14)) }
                }
            }

            // Clicking anywhere refocuses the password field
            MouseArea {
                anchors.fill: parent
                onClicked: passField.forceActiveFocus()
            }

            // Main Kova M3 lock column (positionable: top | center | bottom, smooth M3 entrance)
            ColumnLayout {
                id: mainLockCol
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
                                            if (!lockRoot.authenticating) passField.forceActiveFocus();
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

            // Bottom-right quick power buttons (with smooth entrance & tactile hover/press physics)
            RowLayout {
                anchors.right: parent.right
                anchors.bottom: parent.bottom
                anchors.margins: 24
                spacing: 8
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
