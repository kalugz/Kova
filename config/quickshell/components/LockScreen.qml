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
    property string _retryPassword: ""
    property bool authenticating: false
    property bool unlocking: false
    property bool authStageOpen: !ShellState.lockAmbientStage
    property string errorText: ""
    property int shakeTick: 0

    readonly property string userName: Quickshell.env("USER") || "user"
    readonly property string avatarPath: {
        const home = Quickshell.env("HOME") || "";
        return home ? ("file://" + home + "/.face") : "";
    }

    function timeGreeting(d) {
        const h = d ? d.getHours() : 12;
        if (h >= 5 && h < 12) return I18n.t("desktopGreetingMorning");
        if (h >= 12 && h < 18) return I18n.t("desktopGreetingAfternoon");
        if (h >= 18 && h < 22) return I18n.t("desktopGreetingEvening");
        return I18n.t("desktopGreetingNight");
    }

    function openAuthStage(initialChar) {
        authStageOpen = true;
        if (initialChar && initialChar.length > 0 && !authenticating) {
            passText = passText + initialChar;
            if (errorText.length > 0) errorText = "";
        }
        ambientReturnTimer.restart();
    }

    function closeAuthStage() {
        if (!ShellState.lockAmbientStage || authenticating) return;
        passText = "";
        errorText = "";
        authStageOpen = false;
        ambientReturnTimer.stop();
    }

    onPassTextChanged: {
        if (passText.length > 0) {
            authStageOpen = true;
            ambientReturnTimer.stop();
        } else if (authStageOpen && ShellState.lockAmbientStage && !authenticating && errorText.length === 0) {
            ambientReturnTimer.restart();
        }
    }

    onErrorTextChanged: {
        if (errorText.length > 0) {
            authStageOpen = true;
            ambientReturnTimer.stop();
        }
    }

    onAuthenticatingChanged: {
        if (authenticating) {
            authStageOpen = true;
            ambientReturnTimer.stop();
        } else if (authStageOpen && ShellState.lockAmbientStage && passText.length === 0 && errorText.length === 0) {
            ambientReturnTimer.restart();
        }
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
        if (authenticating || unlocking) return;
        errorText = "";
        pendingPassword = passText;
        _retryPassword = passText;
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
            _retryPassword = "";
            errorText = "PAM authentication unavailable";
        }
    }

    Connections {
        target: ShellState
        function onLockScreenOpenChanged() {
            if (ShellState.lockScreenOpen) {
                lockRoot.authStageOpen = !ShellState.lockAmbientStage;
                ambientReturnTimer.stop();
            } else {
                if (pam.active) pam.abort();
                unlockFinishTimer.stop();
                ambientReturnTimer.stop();
                lockRoot.passText = "";
                lockRoot.pendingPassword = "";
                lockRoot._retryPassword = "";
                lockRoot.authenticating = false;
                lockRoot.unlocking = false;
                lockRoot.errorText = "";
                lockRoot.authStageOpen = !ShellState.lockAmbientStage;
            }
        }
    }

    Timer {
        id: ambientReturnTimer
        interval: 20000
        repeat: false
        running: ShellState.lockScreenOpen && ShellState.lockAmbientStage
            && lockRoot.authStageOpen && !lockRoot.authenticating
            && lockRoot.passText.length === 0 && lockRoot.errorText.length === 0
        onTriggered: lockRoot.closeAuthStage()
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
            lockRoot._retryPassword = "";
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
            if (pam.config !== "login") {
                const savedPw = lockRoot._retryPassword;
                pam.config = "login";
                lockRoot.pendingPassword = savedPw;
                lockRoot._retryPassword = "";
                if (pam.start()) {
                    lockRoot.authenticating = true;
                    lockRoot.errorText = "";
                    return;
                }
            }
            lockRoot.authenticating = false;
            lockRoot.pendingPassword = "";
            lockRoot._retryPassword = "";
            lockRoot.errorText = "PAM: " + PamError.toString(err);
            lockRoot.shakeTick += 1;
        }
    }

    SystemClock {
        id: lockClock
        enabled: ShellState.lockScreenOpen
        precision: SystemClock.Minutes
    }

    WlSessionLock {
        id: sessionLock
        locked: ShellState.lockScreenOpen

        WlSessionLockSurface {
            id: lockSurface
            color: Theme.surface

            property bool entered: false
            property bool wakeArmed: false
            property real clockDrawProgress: ShellState.animMs(1) > 0 ? 0.0 : 1.0
            readonly property bool shown: entered && !lockRoot.unlocking
            readonly property bool chromeRevealed: shown && (!depthReady || clockDrawProgress >= 0.56)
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
            readonly property bool seamlessFromDesktop: depthReady && ShellState.desktopDepthClock && !ShellState.liveWallEnabled
            readonly property bool depthAuthMode: depthReady && lockRoot.authStageOpen

            // Brief 180ms guard after locking so releasing SUPER+L never accidentally skips Ambient Stage 1!
            Timer {
                id: wakeArmTimer
                interval: 180
                repeat: false
                onTriggered: lockSurface.wakeArmed = true
            }

            function focusActivePass() {
                if (!lockRoot.authStageOpen) {
                    ambientKeyCatcher.forceActiveFocus();
                } else if (lockSurface.depthReady) {
                    heroPassField.forceActiveFocus();
                    heroPassField.cursorPosition = heroPassField.text.length;
                } else {
                    passField.forceActiveFocus();
                    passField.cursorPosition = passField.text.length;
                }
            }

            Connections {
                target: lockRoot
                function onAuthStageOpenChanged() {
                    Qt.callLater(() => lockSurface.focusActivePass());
                }
            }

            // Stage 1 (Ambient Idle) keyboard catcher:
            // - Space/Enter wakes to Stage 2 cleanly (prevents accidental empty-Enter PAM failures on wake)
            // - Any printable character wakes to Stage 2 AND forwards that first character with zero drop!
            // - Stage 2 keeps full empty-Enter PAM/FIDO2/fprintd support intact.
            Item {
                id: ambientKeyCatcher
                focus: !lockRoot.authStageOpen
                Keys.onPressed: event => {
                    if (lockRoot.authStageOpen || !lockSurface.wakeArmed) return;
                    if (event.key === Qt.Key_Escape) {
                        event.accepted = true;
                        return;
                    }
                    if (event.key === Qt.Key_Shift || event.key === Qt.Key_Control || event.key === Qt.Key_Meta
                        || event.key === Qt.Key_Alt || event.key === Qt.Key_AltGr || event.key === Qt.Key_CapsLock
                        || event.key === Qt.Key_Super_L || event.key === Qt.Key_Super_R) {
                        return;
                    }
                    const ctrl = (event.modifiers & Qt.ControlModifier) !== 0;
                    const alt = (event.modifiers & Qt.AltModifier) !== 0;
                    const meta = (event.modifiers & Qt.MetaModifier) !== 0;
                    const txt = event.text || "";
                    const isPrintable = !ctrl && !alt && !meta && txt.length > 0
                        && event.key !== Qt.Key_Return && event.key !== Qt.Key_Enter
                        && event.key !== Qt.Key_Space && event.key !== Qt.Key_Tab
                        && event.key !== Qt.Key_Backspace && event.key !== Qt.Key_Delete
                        && txt.charCodeAt(0) >= 32;
                    lockRoot.openAuthStage(isPrintable ? txt : "");
                    event.accepted = true;
                }
            }

            onDepthReadyChanged: Qt.callLater(() => lockSurface.focusActivePass())

            // Choreographed stroke-by-stroke LockScreen clock draw-in (OutCubic -> instant Frame 1 motion, zero dead pause!)
            NumberAnimation {
                id: clockDrawAnim
                target: lockSurface
                property: "clockDrawProgress"
                from: 0.04
                to: 1.0
                duration: ShellState.animMs(760)
                easing.type: Easing.OutCubic
            }

            Component.onCompleted: {
                lockSurface.entered = true;
                wakeArmTimer.restart();
                if (ShellState.animMs(760) > 0) clockDrawAnim.restart();
                else lockSurface.clockDrawProgress = 1.0;
                Qt.callLater(() => lockSurface.focusActivePass());
            }

            // Full-screen wallpaper background + 3-layer Depth sandwich
            // Synchronous decode on bgWall + depthFgImg ensures Frame 0 committed to Wayland already has
            // the crisp wallpaper & cutout rendered -> ZERO blackscreen flash on SUPER + L!
            Item {
                id: bgStage
                anchors.fill: parent
                opacity: lockSurface.depthActive
                    ? (bgWall.status === Image.Ready ? 1.0 : 0.0)
                    : ((bgWall.status === Image.Ready && lockSurface.shown) ? 1.0 : 0.0)
                scale: lockSurface.depthActive
                    ? 1.0
                    : (lockSurface.shown ? 1.0 : (lockRoot.unlocking ? 1.025 : 1.045))
                Behavior on opacity { enabled: !lockSurface.depthActive; NumberAnimation { duration: ShellState.animMs(lockRoot.unlocking ? 180 : 340); easing.type: Easing.OutCubic } }
                Behavior on scale { enabled: !lockSurface.depthActive; NumberAnimation { duration: ShellState.animMs(lockRoot.unlocking ? 180 : 420); easing.type: Easing.OutExpo } }

                // Layer 0: Base Wallpaper (asynchronous: false guarantees first committed Wayland frame has wallpaper!)
                Image {
                    id: bgWall
                    z: 0
                    anchors.fill: parent
                    source: lockSurface.screenWallUrl
                    fillMode: Image.PreserveAspectCrop
                    asynchronous: false
                    cache: false
                    sourceSize.width: lockSurface.depthActive ? 1920 : 1280
                    sourceSize.height: lockSurface.depthActive ? 1080 : 720
                    visible: lockSurface.depthReady || !lockSurface.useBlur
                    layer.enabled: !lockSurface.depthReady && lockSurface.useBlur
                    layer.smooth: true
                }

                // Classic Mode blur (smoothly ramps from light Ambient blur to full Auth blur)
                MultiEffect {
                    z: 0
                    anchors.fill: parent
                    source: bgWall
                    visible: !lockSurface.depthReady && lockSurface.useBlur && bgWall.status === Image.Ready
                    autoPaddingEnabled: false
                    blurEnabled: true
                    blur: {
                        if (!lockSurface.shown) return 0.0;
                        const base = Math.max(0.0, Math.min(1.0, ShellState.lockBlurStrength));
                        return lockRoot.authStageOpen ? base : (base * 0.28);
                    }
                    blurMax: 48
                    Behavior on blur { NumberAnimation { duration: ShellState.animMs(300); easing.type: Easing.OutCubic } }
                }

                // Layer 0.5: Subtle sky contrast veil in Depth Mode (softly deepens lower backdrop on Stage 2 Auth)
                Rectangle {
                    z: 0.5
                    visible: lockSurface.depthReady
                    anchors.fill: parent
                    opacity: lockSurface.shown ? 1.0 : 0.0
                    Behavior on opacity { NumberAnimation { duration: ShellState.animMs(280); easing.type: Easing.OutCubic } }
                    gradient: Gradient {
                        GradientStop { position: 0.00; color: Qt.rgba(Theme.surface.r, Theme.surface.g, Theme.surface.b, 0.34) }
                        GradientStop { position: 0.42; color: Qt.rgba(Theme.surface.r, Theme.surface.g, Theme.surface.b, lockRoot.authStageOpen ? 0.18 : 0.06) }
                        GradientStop { position: 0.70; color: Qt.rgba(Theme.surface.r, Theme.surface.g, Theme.surface.b, lockRoot.authStageOpen ? 0.44 : 0.04) }
                        GradientStop { position: 1.00; color: Qt.rgba(Theme.surface.r, Theme.surface.g, Theme.surface.b, lockRoot.authStageOpen ? 0.72 : 0.32) }
                    }
                }

                // Layer 1: Giant Sculptural Depth Clock (draws itself stroke-by-stroke behind cutout & stays visible on Stage 2!)
                DepthClockView {
                    id: depthClockLayer
                    z: 1
                    visible: lockSurface.depthReady
                    dateObj: lockClock.date
                    scaleFactor: 1.0
                    containerWidth: parent.width
                    showMetaLine: true
                    showGreeting: !lockRoot.authStageOpen
                    showBattery: true
                    drawProgress: lockSurface.clockDrawProgress
                    stretchOverride: ShellState.lockClockStyle === "ios26"
                        ? (lockRoot.authStageOpen ? Math.max(1.35, (ShellState.lockDepthStretch || 2.05) * 0.80) : (ShellState.lockDepthStretch || 2.05))
                        : -1.0
                    Behavior on stretchOverride {
                        enabled: ShellState.lockClockStyle === "ios26"
                        NumberAnimation { duration: ShellState.animMs(320); easing.type: Easing.OutExpo }
                    }
                    anchors.horizontalCenter: parent.horizontalCenter
                    y: Math.max(16, Math.round(parent.height * Math.max(0.04, Math.min(0.42, ShellState.lockDepthClockY || 0.14))))

                    opacity: (lockSurface.shown || lockSurface.seamlessFromDesktop) ? 1.0 : 0.0
                    transform: Translate {
                        y: (lockSurface.shown || lockSurface.seamlessFromDesktop) ? (lockRoot.authStageOpen && !lockRoot.unlocking ? -10 : 0) : 28
                        Behavior on y { NumberAnimation { duration: ShellState.animMs(320); easing.type: Easing.OutExpo } }
                    }
                    Behavior on opacity { NumberAnimation { duration: ShellState.animMs(240); easing.type: Easing.OutCubic } }
                }

                // Layer 2: Pre-computed Foreground Wallpaper Cutout (asynchronous: false -> ready on Frame 0, zero flash!)
                Image {
                    id: depthFgImg
                    z: 2
                    visible: lockSurface.depthActive
                    anchors.fill: parent
                    source: lockSurface.depthMaskUrl
                    fillMode: Image.PreserveAspectCrop
                    asynchronous: false
                    cache: false
                    smooth: true
                    sourceSize.width: 1920
                    sourceSize.height: 1080
                }
            }

            // Soft tinted scrim for guaranteed legibility in Classic Mode (lighter on Ambient Stage 1)
            Rectangle {
                id: dimScrim
                visible: !lockSurface.depthReady
                anchors.fill: parent
                readonly property real baseDim: Math.max(0.10, Math.min(0.78, ShellState.lockDimAmount))
                readonly property real effDim: lockRoot.authStageOpen ? baseDim : (baseDim * 0.48)
                opacity: lockSurface.shown ? 1.0 : 0.0
                Behavior on opacity { NumberAnimation { duration: ShellState.animMs(lockRoot.unlocking ? 180 : 320); easing.type: Easing.OutCubic } }
                gradient: Gradient {
                    GradientStop { position: 0.0; color: Qt.rgba(Theme.surface.r, Theme.surface.g, Theme.surface.b, Math.max(0.06, dimScrim.effDim - 0.10)) }
                    GradientStop { position: 1.0; color: Qt.rgba(Theme.surface.r, Theme.surface.g, Theme.surface.b, Math.min(0.84, dimScrim.effDim + 0.14)) }
                }
            }

            // Clicking anywhere wakes Ambient Stage 1 -> Stage 2 or refocuses the active password field
            MouseArea {
                anchors.fill: parent
                onClicked: {
                    if (!lockRoot.authStageOpen) lockRoot.openAuthStage("");
                    else {
                        lockSurface.focusActivePass();
                        if (ShellState.lockAmbientStage && !lockRoot.authenticating && lockRoot.passText.length === 0) {
                            ambientReturnTimer.restart();
                        }
                    }
                }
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

                // Huge Hero Clock (Horizontal / Minimal Mono / Hairline / Poster OR Stacked OR iOS 26 Stretch)
                readonly property string _rawClockFont: String(ShellState.lockClockFont || "").trim()
                readonly property string _vecPreset: {
                    if (_rawClockFont === "" || _rawClockFont === "preset:modern") return "modern";
                    if (_rawClockFont === "preset:rounded") return "rounded";
                    if (_rawClockFont === "preset:stencil") return "stencil";
                    if (_rawClockFont === "preset:slab") return "slab";
                    if (_rawClockFont === "preset:outline") return "outline";
                    return "";
                }
                readonly property string _customClockFont: {
                    if (_rawClockFont === "preset:serif") return ShellState.resolvedSerifFont;
                    if (_rawClockFont === "preset:rounded") return ShellState.resolvedRoundedFont;
                    if (_rawClockFont === "preset:slab") return ShellState.resolvedSerifFont;
                    if (_rawClockFont.startsWith("preset:")) return "";
                    return _rawClockFont;
                }
                readonly property string _clockFam: _customClockFont.length > 0 ? _customClockFont : (ShellState.lockClockStyle === "minimal" ? Theme.fontMono : Theme.fontUi)
                readonly property int _clockQtWeight: ShellState.clockQtWeight(ShellState.lockClockWeight)

                Loader {
                    active: ShellState.lockClockStyle === "ios26" && mainLockCol._vecPreset.length > 0
                    visible: active
                    Layout.alignment: Qt.AlignHCenter
                    sourceComponent: StretchClockCanvas {
                        timeText: Qt.formatDateTime(lockClock.date, ShellState.use12hClock ? "hh:mm" : "HH:mm")
                        baseSize: Math.max(54, Math.round(mainLockCol.clockPx * 0.92))
                        stretch: lockRoot.authStageOpen ? 1.25 : Math.min(2.2, ShellState.lockDepthStretch || 2.05)
                        fontPreset: mainLockCol._vecPreset
                        weight: ShellState.lockClockWeight
                        drawProgress: lockSurface.clockDrawProgress
                        Behavior on stretch { NumberAnimation { duration: ShellState.animMs(300); easing.type: Easing.OutExpo } }
                        hourColor: Qt.tint("#ffffff", Qt.rgba(Theme.primary.r, Theme.primary.g, Theme.primary.b, 0.32))
                        minColor: Theme.fgSurface
                        colonColor: Theme.primary
                    }
                }

                Item {
                    id: classicCustomIosWrap
                    visible: ShellState.lockClockStyle === "ios26" && mainLockCol._vecPreset.length === 0
                    Layout.alignment: Qt.AlignHCenter
                    readonly property real st: lockRoot.authStageOpen ? 1.25 : Math.min(2.2, ShellState.lockDepthStretch || 2.05)
                    readonly property real ys: Math.max(1.05, Math.min(2.2, st / 1.12))
                    implicitWidth: classicCustomIosRow.implicitWidth
                    implicitHeight: Math.round(classicCustomIosRow.implicitHeight * ys)
                    RowLayout {
                        id: classicCustomIosRow
                        spacing: 3
                        transform: Scale { yScale: classicCustomIosWrap.ys; origin.x: classicCustomIosRow.width * 0.5; origin.y: 0 }
                        Text { text: Qt.formatDateTime(lockClock.date, ShellState.use12hClock ? "hh" : "HH"); font.family: mainLockCol._clockFam; font.pixelSize: mainLockCol.clockPx; font.weight: mainLockCol._clockQtWeight; color: Qt.tint("#ffffff", Qt.rgba(Theme.primary.r, Theme.primary.g, Theme.primary.b, 0.32)) }
                        Text { text: ":"; font.family: mainLockCol._clockFam; font.pixelSize: Math.round(mainLockCol.clockPx * 0.86); font.weight: mainLockCol._clockQtWeight; color: Theme.primary; Layout.bottomMargin: 6 }
                        Text { text: Qt.formatDateTime(lockClock.date, "mm"); font.family: mainLockCol._clockFam; font.pixelSize: mainLockCol.clockPx; font.weight: mainLockCol._clockQtWeight; color: Theme.fgSurface }
                    }
                }

                RowLayout {
                    visible: ShellState.lockClockStyle !== "stacked" && ShellState.lockClockStyle !== "ios26"
                    Layout.alignment: Qt.AlignHCenter
                    spacing: ShellState.lockClockStyle === "minimal" ? 2 : (ShellState.lockClockStyle === "hairline" ? 8 : 4)

                    Text {
                        text: Qt.formatDateTime(lockClock.date, ShellState.use12hClock ? "hh" : "HH")
                        font.family: mainLockCol._clockFam
                        font.pixelSize: ShellState.lockClockStyle === "minimal" ? Math.round(mainLockCol.clockPx * 0.78) : mainLockCol.clockPx
                        font.weight: ShellState.lockClockStyle === "hairline"
                            ? Font.Thin
                            : (ShellState.lockClockStyle === "poster" ? Font.Black : (ShellState.lockClockStyle === "minimal" ? Font.Medium : Font.Bold))
                        font.italic: ShellState.lockClockStyle === "poster"
                        color: Theme.fgSurface
                    }

                    Text {
                        text: ":"
                        font.family: mainLockCol._clockFam
                        font.pixelSize: Math.round((ShellState.lockClockStyle === "minimal" ? mainLockCol.clockPx * 0.72 : mainLockCol.clockPx) * 0.88)
                        font.weight: ShellState.lockClockStyle === "hairline" ? Font.Thin : Font.Bold
                        color: Theme.primary
                        Layout.bottomMargin: ShellState.lockClockStyle === "minimal" ? 4 : 8
                    }

                    Text {
                        text: Qt.formatDateTime(lockClock.date, "mm")
                        font.family: mainLockCol._clockFam
                        font.pixelSize: ShellState.lockClockStyle === "minimal" ? Math.round(mainLockCol.clockPx * 0.78) : mainLockCol.clockPx
                        font.weight: ShellState.lockClockStyle === "hairline"
                            ? Font.ExtraLight
                            : (ShellState.lockClockStyle === "poster" ? Font.Black : Font.Light)
                        font.italic: ShellState.lockClockStyle === "poster"
                        color: ShellState.lockClockStyle === "poster" ? Theme.tertiary : Theme.fgSurface
                    }
                }

                ColumnLayout {
                    visible: ShellState.lockClockStyle === "stacked"
                    Layout.alignment: Qt.AlignHCenter
                    spacing: -Math.round(mainLockCol.clockPx * 0.21)

                    Text {
                        Layout.alignment: Qt.AlignHCenter
                        text: Qt.formatDateTime(lockClock.date, ShellState.use12hClock ? "hh" : "HH")
                        font.family: mainLockCol._clockFam
                        font.pixelSize: Math.round(mainLockCol.clockPx * 1.12)
                        font.weight: Font.Black
                        color: Theme.fgSurface
                    }

                    Text {
                        Layout.alignment: Qt.AlignHCenter
                        text: Qt.formatDateTime(lockClock.date, "mm")
                        font.family: mainLockCol._clockFam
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

                // Kova Password Authentication Card (Stage 2 in Classic Mode)
                Rectangle {
                    id: authCard
                    visible: lockRoot.authStageOpen
                    Layout.fillWidth: true
                    implicitHeight: authCol.implicitHeight + 32
                    radius: Theme.rXl
                    color: Theme.panelBg
                    opacity: lockRoot.authStageOpen ? 1.0 : 0.0
                    Behavior on opacity { NumberAnimation { duration: ShellState.animMs(220); easing.type: Easing.OutCubic } }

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

                        // User Avatar & Time Greeting (M3 scalloped medallion + ~/.face support)
                        RowLayout {
                            visible: ShellState.lockShowAvatar
                            Layout.alignment: Qt.AlignHCenter
                            spacing: 12

                            Item {
                                implicitWidth: 46
                                implicitHeight: 46

                                ScallopShape {
                                    anchors.fill: parent
                                    lobes: 10
                                    scallopDepth: 0.13
                                    fillColor: Theme.primaryContainer
                                }

                                RoundedImage {
                                    id: lockAvatarImg
                                    anchors.centerIn: parent
                                    width: 36; height: 36
                                    radius: 18
                                    sourceWidth: 120
                                    sourceHeight: 120
                                    source: lockRoot.avatarPath
                                }

                                Text {
                                    anchors.centerIn: parent
                                    text: ShellState.distroIcon
                                    font.family: Theme.fontIcon
                                    font.pixelSize: 21
                                    color: Theme.fgPrimaryContainer
                                    visible: lockAvatarImg.status !== Image.Ready
                                }
                            }

                            ColumnLayout {
                                spacing: 0
                                Text { text: lockRoot.timeGreeting(lockClock.date) + ", " + lockRoot.userName; font.family: Theme.fontUi; font.pixelSize: 15; font.weight: Font.Bold; color: Theme.fgSurface }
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

                                    Component.onCompleted: if (lockRoot.authStageOpen && !lockSurface.depthReady) forceActiveFocus()
                                    Keys.onReturnPressed: lockRoot.submitPassword()
                                    Keys.onEnterPressed: lockRoot.submitPassword()
                                    Keys.onEscapePressed: lockRoot.closeAuthStage()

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

                        Text {
                            visible: ShellState.lockAmbientStage && lockRoot.errorText.length === 0
                            Layout.alignment: Qt.AlignHCenter
                            text: I18n.t("lockEscBackHint")
                            font.family: Theme.fontMono
                            font.pixelSize: 10
                            color: Theme.fgSurfaceVariant
                            opacity: 0.68
                        }
                    }
                }
            }

            // Stage 1 (Ambient Idle) Bottom-Center Whisper Pill (both Classic & Depth modes!)
            Rectangle {
                id: ambientWakePill
                z: 12
                visible: !lockRoot.authStageOpen
                anchors.horizontalCenter: parent.horizontalCenter
                anchors.bottom: parent.bottom
                anchors.bottomMargin: 32
                implicitWidth: ambWakeRow.implicitWidth + 28
                implicitHeight: 42
                radius: 21
                color: Theme.panelBg
                border.width: 1
                border.color: Qt.rgba(Theme.fgSurface.r, Theme.fgSurface.g, Theme.fgSurface.b, 0.16)

                opacity: (lockSurface.chromeRevealed && !lockRoot.authStageOpen) ? 1.0 : 0.0
                transform: Translate {
                    y: (lockSurface.chromeRevealed && !lockRoot.authStageOpen) ? 0 : 16
                    Behavior on y { NumberAnimation { duration: ShellState.animMs(320); easing.type: Easing.OutExpo } }
                }
                Behavior on opacity { NumberAnimation { duration: ShellState.animMs(260); easing.type: Easing.OutCubic } }

                RowLayout {
                    id: ambWakeRow
                    anchors.centerIn: parent
                    spacing: 10

                    Item {
                        visible: ShellState.lockShowAvatar
                        implicitWidth: 26; implicitHeight: 26
                        ScallopShape { anchors.fill: parent; lobes: 10; scallopDepth: 0.14; fillColor: Theme.primaryContainer }
                        RoundedImage {
                            id: ambAvatarImg
                            anchors.centerIn: parent; width: 20; height: 20; radius: 10
                            sourceWidth: 64; sourceHeight: 64
                            source: lockRoot.avatarPath
                        }
                        Text {
                            anchors.centerIn: parent
                            text: ShellState.distroIcon; font.family: Theme.fontIcon; font.pixelSize: 12; color: Theme.fgPrimaryContainer
                            visible: ambAvatarImg.status !== Image.Ready
                        }
                    }

                    Text {
                        text: lockRoot.userName
                        font.family: Theme.fontUi; font.pixelSize: 12; font.weight: Font.Bold; color: Theme.fgSurface
                    }

                    Rectangle { implicitWidth: 4; implicitHeight: 4; radius: 2; color: Theme.primary }

                    Text {
                        text: I18n.t("lockAmbientWakeHint")
                        font.family: Theme.fontUi; font.pixelSize: 12; color: Theme.fgSurfaceVariant
                    }
                }

                MouseArea {
                    anchors.fill: parent
                    cursorShape: Qt.PointingHandCursor
                    onClicked: lockRoot.openAuthStage("")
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

                opacity: lockSurface.chromeRevealed ? 1.0 : 0.0
                transform: Translate {
                    y: lockSurface.chromeRevealed ? 0 : 16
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

            // Depth Mode — Stage 2 Centered Auth Panel directly BELOW the Giant Depth Clock (clock stays visible!)
            ColumnLayout {
                id: heroAuthStage
                visible: lockSurface.depthReady && (opacity > 0.01)
                anchors.horizontalCenter: parent.horizontalCenter
                y: {
                    const ideal = Math.round(depthClockLayer.y + depthClockLayer.height + 24);
                    const minCenter = Math.round(parent.height * 0.50);
                    const maxBottom = Math.max(120, Math.round(parent.height - height - 92));
                    return Math.min(maxBottom, Math.max(minCenter, ideal));
                }
                width: 392
                spacing: 14
                z: 14

                readonly property bool activeShow: lockSurface.shown && lockRoot.authStageOpen
                opacity: activeShow ? 1.0 : 0.0
                scale: activeShow ? 1.0 : (lockRoot.unlocking ? 0.95 : 0.92)
                transform: Translate {
                    y: heroAuthStage.activeShow ? 0 : (lockRoot.unlocking ? 12 : 24)
                    Behavior on y { NumberAnimation { duration: ShellState.animMs(lockRoot.unlocking ? 180 : 300); easing.type: Easing.OutExpo } }
                }
                Behavior on opacity { NumberAnimation { duration: ShellState.animMs(lockRoot.unlocking ? 170 : 220); easing.type: Easing.OutCubic } }
                Behavior on scale { NumberAnimation { duration: ShellState.animMs(lockRoot.unlocking ? 180 : 300); easing.type: Easing.OutExpo } }

                // Compact User Identity Capsule (frosted backdrop guarantees crisp readability over bright white ships/clouds!)
                Rectangle {
                    visible: ShellState.lockShowAvatar
                    Layout.alignment: Qt.AlignHCenter
                    implicitWidth: depthIdRow.implicitWidth + 24
                    implicitHeight: 54
                    radius: 27
                    color: Qt.rgba(Theme.surfaceContainer.r, Theme.surfaceContainer.g, Theme.surfaceContainer.b, 0.72)
                    border.width: 1
                    border.color: Qt.rgba(Theme.fgSurface.r, Theme.fgSurface.g, Theme.fgSurface.b, 0.16)

                    RowLayout {
                        id: depthIdRow
                        anchors.centerIn: parent
                        spacing: 11

                        Item {
                            implicitWidth: 40
                            implicitHeight: 40

                            ScallopShape {
                                anchors.fill: parent
                                lobes: 10
                                scallopDepth: 0.13
                                fillColor: Theme.primaryContainer
                                strokeColor: Qt.rgba(Theme.primary.r, Theme.primary.g, Theme.primary.b, 0.70)
                                strokeWidth: 1.5
                            }

                            RoundedImage {
                                id: depthAvatarImg
                                anchors.centerIn: parent
                                width: 30; height: 30
                                radius: 15
                                sourceWidth: 120
                                sourceHeight: 120
                                source: lockRoot.avatarPath
                            }

                            Text {
                                anchors.centerIn: parent
                                text: ShellState.distroIcon
                                font.family: Theme.fontIcon
                                font.pixelSize: 18
                                color: Theme.fgPrimaryContainer
                                visible: depthAvatarImg.status !== Image.Ready
                            }
                        }

                        ColumnLayout {
                            spacing: 0
                            Text {
                                text: lockRoot.timeGreeting(lockClock.date) + ", " + lockRoot.userName
                                font.family: Theme.fontUi
                                font.pixelSize: 15
                                font.weight: Font.Bold
                                color: Theme.fgSurface
                            }
                            Text {
                                text: "Kova  ·  " + ShellState.distroName
                                font.family: Theme.fontMono
                                font.pixelSize: 9
                                color: Theme.fgSurfaceVariant
                                opacity: 0.85
                            }
                        }
                    }
                }

                // Centered Frosted Password Capsule (shake animation on wrong password, full FIDO2/PAM support!)
                Rectangle {
                    id: depthAuthPill
                    Layout.fillWidth: true
                    implicitHeight: 52
                    radius: 26
                    color: Theme.panelBg
                    border.width: lockRoot.errorText.length > 0 ? 2 : 1.5
                    border.color: lockRoot.errorText.length > 0
                        ? Theme.errorColor
                        : (heroPassField.activeFocus
                            ? Theme.primary
                            : Qt.rgba(Theme.fgSurface.r, Theme.fgSurface.g, Theme.fgSurface.b, 0.22))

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
                        anchors.leftMargin: 18
                        anchors.rightMargin: 8
                        spacing: 10

                        Text {
                            text: "󰌾"
                            font.family: Theme.fontIcon
                            font.pixelSize: 16
                            color: lockRoot.errorText.length > 0 ? Theme.errorColor : Theme.primary
                        }

                        TextInput {
                            id: heroPassField
                            Layout.fillWidth: true
                            echoMode: TextInput.Password
                            passwordCharacter: "●"
                            font.family: Theme.fontUi
                            font.pixelSize: 14
                            color: Theme.fgSurface
                            selectionColor: Theme.primaryContainer
                            selectedTextColor: Theme.fgPrimaryContainer
                            clip: true
                            enabled: !lockRoot.authenticating

                            Connections {
                                target: lockRoot
                                function onPassTextChanged() {
                                    if (heroPassField.text !== lockRoot.passText) {
                                        heroPassField.text = lockRoot.passText;
                                    }
                                }
                            }

                            onTextEdited: {
                                lockRoot.passText = text;
                                if (lockRoot.errorText.length > 0) lockRoot.errorText = "";
                            }

                            Keys.onReturnPressed: lockRoot.submitPassword()
                            Keys.onEnterPressed: lockRoot.submitPassword()
                            Keys.onEscapePressed: lockRoot.closeAuthStage()

                            Text {
                                anchors.verticalCenter: parent.verticalCenter
                                text: lockRoot.authenticating ? I18n.t("lockAuthenticating") : I18n.t("lockPlaceholder")
                                font.family: Theme.fontUi
                                font.pixelSize: 13
                                color: Theme.fgSurfaceVariant
                                opacity: 0.72
                                visible: heroPassField.text.length === 0
                            }
                        }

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
                                color: Theme.contrastInk(Theme.primary)
                            }

                            MouseArea {
                                anchors.fill: parent
                                cursorShape: Qt.PointingHandCursor
                                onClicked: lockRoot.submitPassword()
                            }
                        }
                    }
                }

                // Error feedback or clickable "Esc to return" pill
                Rectangle {
                    visible: lockRoot.errorText.length > 0 || ShellState.lockAmbientStage
                    Layout.alignment: Qt.AlignHCenter
                    implicitWidth: escBackTxt.implicitWidth + 24
                    implicitHeight: 28
                    radius: 14
                    color: lockRoot.errorText.length > 0
                        ? Qt.rgba(Theme.errorColor.r, Theme.errorColor.g, Theme.errorColor.b, 0.24)
                        : Qt.rgba(Theme.surfaceContainer.r, Theme.surfaceContainer.g, Theme.surfaceContainer.b, 0.64)

                    Text {
                        id: escBackTxt
                        anchors.centerIn: parent
                        text: lockRoot.errorText.length > 0 ? lockRoot.errorText : I18n.t("lockEscBackHint")
                        font.family: lockRoot.errorText.length > 0 ? Theme.fontUi : Theme.fontMono
                        font.pixelSize: lockRoot.errorText.length > 0 ? 12 : 11
                        font.weight: lockRoot.errorText.length > 0 ? Font.Bold : Font.Medium
                        color: lockRoot.errorText.length > 0 ? Theme.errorColor : Qt.rgba(1.0, 1.0, 1.0, 0.85)
                    }

                    MouseArea {
                        anchors.fill: parent
                        enabled: lockRoot.errorText.length === 0 && ShellState.lockAmbientStage
                        cursorShape: enabled ? Qt.PointingHandCursor : Qt.ArrowCursor
                        onClicked: lockRoot.closeAuthStage()
                    }
                }
            }

            // Bottom-right quick power buttons (with smooth entrance & tactile hover/press physics)
            RowLayout {
                anchors.right: parent.right
                anchors.bottom: parent.bottom
                anchors.margins: 24
                spacing: 8
                z: 12
                opacity: lockSurface.chromeRevealed ? 1.0 : 0.0
                transform: Translate {
                    y: lockSurface.chromeRevealed ? 0 : 16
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
