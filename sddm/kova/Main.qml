import QtQuick
import QtQuick.Layouts
import QtQuick.Effects
import SddmComponents 2.0

// Kova SDDM Theme (Qt6/QML) — Material 3 Expressive login screen synced with Kova Lockscreen & Matugen v4
Rectangle {
    id: root
    width: 1920
    height: 1080
    color: cSurface

    // ---- Config helpers (SDDM exposes theme.conf values as strings on `config`) ----
    function cfgStr(key, fallback) {
        if (typeof config === "undefined" || !config) return fallback;
        const v = config[key];
        if (v === undefined || v === null) return fallback;
        const s = String(v).trim();
        return s.length > 0 ? s : fallback;
    }

    function cfgBool(key, fallback) {
        if (typeof config === "undefined" || !config) return fallback;
        const v = config[key];
        if (v === undefined || v === null || String(v).trim() === "") return fallback;
        const s = String(v).trim().toLowerCase();
        return s === "true" || s === "1" || s === "yes" || s === "on";
    }

    function cfgNum(key, fallback, lo, hi) {
        if (typeof config === "undefined" || !config) return fallback;
        const n = Number(config[key]);
        if (isNaN(n)) return fallback;
        return Math.max(lo, Math.min(hi, n));
    }

    // ---- Material You Palette (synced from ~/.config/quickshell/colors.json) ----
    readonly property bool isDark: cfgStr("mode", "dark").toLowerCase() !== "light"
    readonly property color cSurface: cfgStr("surface", "#141318")
    readonly property color cSurfaceContainer: cfgStr("surfaceContainer", "#201f25")
    readonly property color cSurfaceContainerHigh: cfgStr("surfaceContainerHigh", "#2b2930")
    readonly property color cPrimary: cfgStr("primary", "#c4c0ff")
    readonly property color cOnPrimary: cfgStr("onPrimary", "#2c2960")
    readonly property color cPrimaryContainer: cfgStr("primaryContainer", "#434078")
    readonly property color cOnPrimaryContainer: cfgStr("onPrimaryContainer", "#e3dfff")
    readonly property color cSecondary: cfgStr("secondary", "#c7c4dc")
    readonly property color cTertiary: cfgStr("tertiary", "#eab8d1")
    readonly property color cOnSurface: cfgStr("onSurface", "#e6e1e9")
    readonly property color cOnSurfaceVariant: cfgStr("onSurfaceVariant", "#c9c5d0")
    readonly property color cError: cfgStr("error", "#ffb4ab")

    readonly property color cPanelBg: Qt.rgba(cSurfaceContainer.r, cSurfaceContainer.g, cSurfaceContainer.b, isDark ? 0.80 : 0.84)
    readonly property color cTonalMid: Qt.rgba(cSurfaceContainerHigh.r, cSurfaceContainerHigh.g, cSurfaceContainerHigh.b, isDark ? 0.78 : 0.82)
    readonly property color cTonalHigh: Qt.rgba(cOnSurface.r, cOnSurface.g, cOnSurface.b, isDark ? 0.14 : 0.10)
    readonly property color cHairline: Qt.rgba(cOnSurface.r, cOnSurface.g, cOnSurface.b, isDark ? 0.11 : 0.12)

    // ---- Typography & Lockscreen-Synced Appearance ----
    readonly property string fontUi: cfgStr("fontUi", "Inter")
    readonly property string fontMono: cfgStr("fontMono", "JetBrainsMono Nerd Font")
    readonly property string distroName: cfgStr("distroName", "Linux")
    readonly property string distroIcon: cfgStr("distroIcon", "󰌽")
    readonly property string clockStyle: cfgStr("clockStyle", "horizontal")
    readonly property int clockSize: Math.round(cfgNum("clockSize", 96, 64, 144))
    readonly property string clockPosition: cfgStr("clockPosition", "center")
    readonly property string dateFormat: cfgStr("dateFormat", "full")
    readonly property bool use12hClock: cfgBool("use12hClock", false)
    readonly property real blurStrength: cfgNum("blurStrength", 0.72, 0.0, 1.0)
    readonly property real dimAmount: cfgNum("dimAmount", 0.42, 0.10, 0.78)
    readonly property bool showAvatar: cfgBool("showAvatar", true)
    readonly property string greetingText: cfgStr("greeting", "")
    readonly property string wallFile: cfgStr("wallpaper", "")
    readonly property string avatarFile: cfgStr("avatar", "")
    readonly property bool useBlur: blurStrength > 0.02
    readonly property bool depthEnabled: cfgBool("depthEnabled", false)
    readonly property string depthMaskFile: cfgStr("depthMask", "")
    readonly property real depthClockY: cfgNum("depthClockY", 0.14, 0.04, 0.42)
    readonly property int depthClockSize: Math.round(cfgNum("depthClockSize", 196, 110, 260))
    readonly property bool depthActive: depthEnabled && depthMaskFile.length > 0
    readonly property bool depthReady: depthActive && depthFgImg.status === Image.Ready

    // ---- Live Session & Auth State ----
    property bool entered: false
    property bool unlocking: false
    property bool authenticating: false
    property bool showPassword: false
    property bool sessionMenuOpen: false
    property bool userMenuOpen: false
    property bool manualUserMode: false
    property string errorText: ""
    property string infoText: ""
    property int shakeTick: 0
    property date nowDate: new Date()

    property int sessionIndex: (typeof sessionModel !== "undefined" && sessionModel && sessionModel.lastIndex >= 0) ? sessionModel.lastIndex : 0
    property int userIndex: (typeof userModel !== "undefined" && userModel && userModel.lastIndex >= 0) ? userModel.lastIndex : 0
    property string selectedUser: (typeof userModel !== "undefined" && userModel && userModel.lastUser) ? String(userModel.lastUser) : ""
    property string selectedUserRealName: ""
    property string selectedUserIcon: ""
    property string selectedSessionName: "Session"

    readonly property bool shown: entered && !unlocking
    readonly property bool capsLockOn: (typeof keyboard !== "undefined" && keyboard && keyboard.capsLock === true)

    TextConstants { id: textConstants }

    Timer {
        interval: 15000
        running: true
        repeat: true
        onTriggered: root.nowDate = new Date()
    }

    Timer {
        id: authGuardTimer
        interval: 25000
        repeat: false
        onTriggered: {
            if (root.authenticating) {
                root.authenticating = false;
                root.errorText = "Authentication timed out";
                passField.forceActiveFocus();
            }
        }
    }

    function formatDate(d) {
        if (!d) return "";
        if (dateFormat === "iso") return Qt.formatDateTime(d, "yyyy-MM-dd");
        if (dateFormat === "numeric") return Qt.formatDateTime(d, "dd/MM/yyyy");
        if (dateFormat === "short") return Qt.formatDateTime(d, "d MMMM yyyy");
        return Qt.formatDateTime(d, "ddd, d MMMM");
    }

    function submitLogin() {
        if (authenticating) return;
        const uname = (manualUserMode ? userInput.text : selectedUser).trim();
        if (!uname) {
            errorText = "Enter username";
            shakeTick += 1;
            return;
        }
        errorText = "";
        infoText = "";
        authenticating = true;
        authGuardTimer.restart();
        sessionMenuOpen = false;
        userMenuOpen = false;
        sddm.login(uname, passField.text, sessionIndex);
    }

    function cycleKeyboardLayout() {
        if (typeof keyboard === "undefined" || !keyboard || !keyboard.enabled || !keyboard.layouts || keyboard.layouts.length < 2) return;
        keyboard.currentLayout = (keyboard.currentLayout + 1) % keyboard.layouts.length;
    }

    readonly property string activeKbShort: {
        if (typeof keyboard === "undefined" || !keyboard || !keyboard.enabled || !keyboard.layouts || keyboard.layouts.length === 0) return "";
        const item = keyboard.layouts[keyboard.currentLayout];
        if (!item) return "";
        return String(item.shortName || item.longName || "").toUpperCase().slice(0, 4);
    }

    // Hidden model helpers to read active session & user metadata cleanly across SDDM Qt6 versions
    Repeater {
        id: sessionMetaProbe
        model: (typeof sessionModel !== "undefined") ? sessionModel : 0
        delegate: Item {
            required property int index
            required property string name
            visible: false
            function syncIfCurrent() {
                if (index === root.sessionIndex) root.selectedSessionName = name || "Session";
            }
            Component.onCompleted: syncIfCurrent()
            Connections {
                target: root
                function onSessionIndexChanged() { syncIfCurrent(); }
            }
        }
    }

    Repeater {
        id: userMetaProbe
        model: (typeof userModel !== "undefined") ? userModel : 0
        delegate: Item {
            required property int index
            required property string name
            required property string realName
            required property string icon
            visible: false
            function syncIfCurrent() {
                if (index === root.userIndex) {
                    if (!root.manualUserMode && name) root.selectedUser = name;
                    root.selectedUserRealName = realName || "";
                    root.selectedUserIcon = icon || "";
                }
            }
            Component.onCompleted: syncIfCurrent()
            Connections {
                target: root
                function onUserIndexChanged() { syncIfCurrent(); }
            }
        }
    }

    Connections {
        target: sddm
        function onLoginSucceeded() {
            authGuardTimer.stop();
            root.authenticating = false;
            root.errorText = "";
            root.infoText = "";
            root.unlocking = true;
        }
        function onLoginFailed() {
            authGuardTimer.stop();
            root.authenticating = false;
            passField.text = "";
            root.infoText = "";
            root.errorText = textConstants.loginFailed || "Authentication failed";
            root.shakeTick += 1;
            passField.forceActiveFocus();
        }
        function onInformationMessage(message) {
            const msg = String(message || "").trim();
            if (msg.length > 0) root.infoText = msg;
        }
    }

    Component.onCompleted: {
        if (!selectedUser && typeof userModel !== "undefined" && userModel && userModel.count === 0) {
            manualUserMode = true;
        }
        Qt.callLater(function() {
            root.entered = true;
            if (root.manualUserMode && !root.selectedUser) userInput.forceActiveFocus();
            else passField.forceActiveFocus();
        });
    }

    // ---- Fallback Material You Ambient Gradient (visible when no wallpaper is configured) ----
    Rectangle {
        anchors.fill: parent
        gradient: Gradient {
            GradientStop { position: 0.0; color: Qt.tint(root.cSurface, Qt.rgba(root.cPrimaryContainer.r, root.cPrimaryContainer.g, root.cPrimaryContainer.b, 0.35)) }
            GradientStop { position: 0.55; color: root.cSurface }
            GradientStop { position: 1.0; color: Qt.tint(root.cSurface, Qt.rgba(root.cTertiary.r, root.cTertiary.g, root.cTertiary.b, 0.14)) }
        }
    }

    // ---- Full-Screen Wallpaper with 3-Layer Depth Mode OR Classic MultiEffect Blur ----
    Item {
        id: bgStage
        anchors.fill: parent
        opacity: (bgWall.status === Image.Ready && root.shown) ? 1.0 : 0.0
        scale: root.shown ? 1.0 : (root.unlocking ? 1.03 : 1.05)
        Behavior on opacity { NumberAnimation { duration: root.unlocking ? 180 : 420; easing.type: Easing.OutCubic } }
        Behavior on scale { NumberAnimation { duration: root.unlocking ? 180 : 520; easing.type: Easing.OutExpo } }

        // Layer 0: Base Wallpaper (crisp in Depth Mode; blurred in Classic Mode)
        Image {
            id: bgWall
            z: 0
            anchors.fill: parent
            source: root.wallFile ? Qt.resolvedUrl(root.wallFile) : ""
            fillMode: Image.PreserveAspectCrop
            asynchronous: true
            cache: false
            sourceSize.width: Math.max(1280, Math.round(root.width))
            sourceSize.height: Math.max(720, Math.round(root.height))
            visible: root.depthReady || !root.useBlur
            layer.enabled: !root.depthReady && root.useBlur
            layer.smooth: true
        }

        MultiEffect {
            z: 0
            anchors.fill: parent
            source: bgWall
            visible: !root.depthReady && root.useBlur && bgWall.status === Image.Ready
            autoPaddingEnabled: false
            blurEnabled: true
            blur: root.shown ? root.blurStrength : 0.0
            blurMax: 48
            Behavior on blur { NumberAnimation { duration: 480; easing.type: Easing.OutCubic } }
        }

        // Layer 0.5: Subtle sky-only contrast veil in Depth Mode so clock & date pop while foreground stays vibrant
        Rectangle {
            z: 0.5
            visible: root.depthReady
            anchors.fill: parent
            gradient: Gradient {
                GradientStop { position: 0.00; color: Qt.rgba(root.cSurface.r, root.cSurface.g, root.cSurface.b, 0.44) }
                GradientStop { position: 0.48; color: Qt.rgba(root.cSurface.r, root.cSurface.g, root.cSurface.b, 0.12) }
                GradientStop { position: 0.72; color: "transparent" }
                GradientStop { position: 1.00; color: Qt.rgba(root.cSurface.r, root.cSurface.g, root.cSurface.b, 0.36) }
            }
        }

        // Layer 1: Giant Sculptural Depth Clock (sits BEHIND the foreground wallpaper cutout!)
        ColumnLayout {
            id: depthClockLayer
            z: 1
            visible: root.depthReady
            readonly property int depthPx: root.depthClockSize
            readonly property color hourTint: Qt.tint("#ffffff", Qt.rgba(root.cPrimary.r, root.cPrimary.g, root.cPrimary.b, 0.36))
            readonly property color minTint: Qt.rgba(1.0, 1.0, 1.0, 0.95)
            anchors.horizontalCenter: parent.horizontalCenter
            y: Math.max(16, Math.round(parent.height * root.depthClockY))
            spacing: 2

            opacity: root.shown ? 1.0 : 0.0
            transform: Translate {
                y: root.shown ? 0 : (root.unlocking ? -18 : 34)
                Behavior on y { NumberAnimation { duration: root.unlocking ? 180 : 540; easing.type: Easing.OutExpo } }
            }
            Behavior on opacity { NumberAnimation { duration: root.unlocking ? 170 : 380; easing.type: Easing.OutCubic } }

            // Airy Date line above clock
            Text {
                Layout.alignment: Qt.AlignHCenter
                text: root.formatDate(root.nowDate)
                font.family: root.fontUi
                font.pixelSize: 16
                font.weight: Font.Medium
                color: Qt.rgba(1.0, 1.0, 1.0, 0.93)
                style: Text.Raised
                styleColor: Qt.rgba(0, 0, 0, 0.35)
            }

            // Horizontal Editorial Two-Tone Giant Clock
            RowLayout {
                visible: root.clockStyle === "horizontal"
                Layout.alignment: Qt.AlignHCenter
                spacing: Math.round(depthClockLayer.depthPx * 0.14)

                Text {
                    text: Qt.formatDateTime(root.nowDate, root.use12hClock ? "hh" : "HH")
                    font.family: root.fontUi
                    font.pixelSize: depthClockLayer.depthPx
                    font.weight: Font.Medium
                    font.letterSpacing: -Math.round(depthClockLayer.depthPx * 0.03)
                    color: depthClockLayer.hourTint
                }

                Text {
                    text: Qt.formatDateTime(root.nowDate, "mm")
                    font.family: root.fontUi
                    font.pixelSize: depthClockLayer.depthPx
                    font.weight: Font.Medium
                    font.letterSpacing: -Math.round(depthClockLayer.depthPx * 0.03)
                    color: depthClockLayer.minTint
                }
            }

            // Minimal Architectural Mono Depth Clock
            RowLayout {
                visible: root.clockStyle === "minimal"
                Layout.alignment: Qt.AlignHCenter
                spacing: 4

                Text {
                    text: Qt.formatDateTime(root.nowDate, root.use12hClock ? "hh" : "HH")
                    font.family: root.fontMono
                    font.pixelSize: Math.round(depthClockLayer.depthPx * 0.78)
                    font.weight: Font.Medium
                    color: depthClockLayer.hourTint
                }

                Text {
                    text: ":"
                    font.family: root.fontMono
                    font.pixelSize: Math.round(depthClockLayer.depthPx * 0.68)
                    font.weight: Font.Light
                    color: root.cPrimary
                    Layout.bottomMargin: Math.round(depthClockLayer.depthPx * 0.06)
                }

                Text {
                    text: Qt.formatDateTime(root.nowDate, "mm")
                    font.family: root.fontMono
                    font.pixelSize: Math.round(depthClockLayer.depthPx * 0.78)
                    font.weight: Font.Light
                    color: depthClockLayer.minTint
                }
            }

            // Stacked Giant Depth Clock
            ColumnLayout {
                visible: root.clockStyle === "stacked"
                Layout.alignment: Qt.AlignHCenter
                spacing: -Math.round(depthClockLayer.depthPx * 0.24)

                Text {
                    Layout.alignment: Qt.AlignHCenter
                    text: Qt.formatDateTime(root.nowDate, root.use12hClock ? "hh" : "HH")
                    font.family: root.fontUi
                    font.pixelSize: Math.round(depthClockLayer.depthPx * 0.88)
                    font.weight: Font.Black
                    color: depthClockLayer.hourTint
                }

                Text {
                    Layout.alignment: Qt.AlignHCenter
                    text: Qt.formatDateTime(root.nowDate, "mm")
                    font.family: root.fontUi
                    font.pixelSize: Math.round(depthClockLayer.depthPx * 0.88)
                    font.weight: Font.Black
                    color: depthClockLayer.minTint
                }
            }

            // Optional greeting
            Text {
                visible: root.greetingText.length > 0
                Layout.alignment: Qt.AlignHCenter
                text: root.greetingText
                font.family: root.fontUi
                font.pixelSize: 15
                font.weight: Font.Medium
                color: Qt.rgba(1.0, 1.0, 1.0, 0.88)
                style: Text.Raised
                styleColor: Qt.rgba(0, 0, 0, 0.35)
            }
        }

        // Layer 2: Pre-computed Foreground Wallpaper Cutout (exact 0.00px alignment with bgWall!)
        Image {
            id: depthFgImg
            z: 2
            visible: root.depthActive
            anchors.fill: parent
            source: root.depthActive ? Qt.resolvedUrl(root.depthMaskFile) : ""
            fillMode: Image.PreserveAspectCrop
            asynchronous: true
            cache: false
            smooth: true
            sourceSize.width: Math.max(1280, Math.round(root.width))
            sourceSize.height: Math.max(720, Math.round(root.height))
        }
    }

    // ---- Soft Tinted Scrim for Guaranteed Contrast (Classic Mode) ----
    Rectangle {
        id: dimScrim
        visible: !root.depthReady
        anchors.fill: parent
        readonly property real baseDim: root.dimAmount
        opacity: root.shown ? 1.0 : 0.0
        Behavior on opacity { NumberAnimation { duration: root.unlocking ? 180 : 340; easing.type: Easing.OutCubic } }
        gradient: Gradient {
            GradientStop { position: 0.0; color: Qt.rgba(root.cSurface.r, root.cSurface.g, root.cSurface.b, Math.max(0.08, dimScrim.baseDim - 0.10)) }
            GradientStop { position: 1.0; color: Qt.rgba(root.cSurface.r, root.cSurface.g, root.cSurface.b, Math.min(0.84, dimScrim.baseDim + 0.14)) }
        }
    }

    // Clicking background closes popovers & refocuses password input
    MouseArea {
        anchors.fill: parent
        onClicked: {
            root.sessionMenuOpen = false;
            root.userMenuOpen = false;
            if (!root.manualUserMode) passField.forceActiveFocus();
        }
    }

    // ---- Top-Left: Session Selector Pill + Dropdown ----
    Item {
        id: sessionAnchor
        anchors.left: parent.left
        anchors.top: parent.top
        anchors.margins: 24
        width: sessionPill.implicitWidth
        height: sessionPill.implicitHeight
        z: 40
        opacity: root.shown ? 1.0 : 0.0
        transform: Translate {
            y: root.shown ? 0 : -12
            Behavior on y { NumberAnimation { duration: 360; easing.type: Easing.OutExpo } }
        }
        Behavior on opacity { NumberAnimation { duration: 280; easing.type: Easing.OutCubic } }

        Rectangle {
            id: sessionPill
            implicitWidth: sessRow.implicitWidth + 24
            implicitHeight: 36
            radius: 18
            color: sessM.containsMouse || root.sessionMenuOpen ? root.cTonalMid : root.cPanelBg
            border.width: 1
            border.color: root.sessionMenuOpen ? root.cPrimary : root.cHairline
            Behavior on color { ColorAnimation { duration: 120 } }

            RowLayout {
                id: sessRow
                anchors.centerIn: parent
                spacing: 8

                Text {
                    text: "󰍹"
                    font.family: root.fontMono
                    font.pixelSize: 14
                    color: root.cPrimary
                }

                Text {
                    text: root.selectedSessionName
                    font.family: root.fontUi
                    font.pixelSize: 12
                    font.weight: Font.Medium
                    color: root.cOnSurface
                }

                Text {
                    text: root.sessionMenuOpen ? "󰅃" : "󰅀"
                    font.family: root.fontMono
                    font.pixelSize: 13
                    color: root.cOnSurfaceVariant
                }
            }

            MouseArea {
                id: sessM
                anchors.fill: parent
                hoverEnabled: true
                cursorShape: Qt.PointingHandCursor
                onClicked: {
                    root.userMenuOpen = false;
                    root.sessionMenuOpen = !root.sessionMenuOpen;
                }
            }
        }

        // Session Dropdown Sheet
        Rectangle {
            visible: root.sessionMenuOpen && typeof sessionModel !== "undefined" && sessionModel.count > 0
            anchors.left: parent.left
            anchors.top: sessionPill.bottom
            anchors.topMargin: 8
            width: Math.max(210, sessionPill.width + 24)
            height: Math.min(260, sessList.contentHeight + 12)
            radius: 16
            color: root.cSurfaceContainer
            border.width: 1
            border.color: root.cHairline
            clip: true

            ListView {
                id: sessList
                anchors.fill: parent
                anchors.margins: 6
                spacing: 4
                model: (typeof sessionModel !== "undefined") ? sessionModel : 0

                delegate: Rectangle {
                    id: sItem
                    required property int index
                    required property string name
                    readonly property bool isCur: index === root.sessionIndex
                    width: sessList.width
                    height: 34
                    radius: 10
                    color: isCur ? root.cPrimary : (sItemM.containsMouse ? root.cTonalHigh : "transparent")
                    Behavior on color { ColorAnimation { duration: 100 } }

                    RowLayout {
                        anchors.fill: parent
                        anchors.leftMargin: 12
                        anchors.rightMargin: 12
                        spacing: 8

                        Text {
                            Layout.fillWidth: true
                            text: sItem.name || "Session"
                            font.family: root.fontUi
                            font.pixelSize: 12
                            font.weight: sItem.isCur ? Font.Bold : Font.Medium
                            color: sItem.isCur ? root.cOnPrimary : root.cOnSurface
                            elide: Text.ElideRight
                        }

                        Text {
                            visible: sItem.isCur
                            text: "󰄬"
                            font.family: root.fontMono
                            font.pixelSize: 13
                            color: root.cOnPrimary
                        }
                    }

                    MouseArea {
                        id: sItemM
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: {
                            root.sessionIndex = sItem.index;
                            root.selectedSessionName = sItem.name || "Session";
                            root.sessionMenuOpen = false;
                            passField.forceActiveFocus();
                        }
                    }
                }
            }
        }
    }

    // ---- Top-Right: Keyboard Layout & Host Pill ----
    RowLayout {
        anchors.right: parent.right
        anchors.top: parent.top
        anchors.margins: 24
        spacing: 8
        z: 30
        opacity: root.shown ? 1.0 : 0.0
        transform: Translate {
            y: root.shown ? 0 : -12
            Behavior on y { NumberAnimation { duration: 360; easing.type: Easing.OutExpo } }
        }
        Behavior on opacity { NumberAnimation { duration: 280; easing.type: Easing.OutCubic } }

        // Keyboard Layout Chip (clickable to cycle when multiple layouts exist)
        Rectangle {
            visible: root.activeKbShort.length > 0
            implicitWidth: kbRow.implicitWidth + 20
            implicitHeight: 36
            radius: 18
            color: kbM.containsMouse ? root.cTonalMid : root.cPanelBg
            border.width: 1
            border.color: root.cHairline

            RowLayout {
                id: kbRow
                anchors.centerIn: parent
                spacing: 6

                Text { text: "󰌌"; font.family: root.fontMono; font.pixelSize: 14; color: root.cTertiary }
                Text { text: root.activeKbShort; font.family: root.fontMono; font.pixelSize: 11; font.bold: true; color: root.cOnSurface }
            }

            MouseArea {
                id: kbM
                anchors.fill: parent
                hoverEnabled: true
                cursorShape: Qt.PointingHandCursor
                onClicked: root.cycleKeyboardLayout()
            }
        }

        // Distro & Hostname Pill
        Rectangle {
            implicitWidth: hostRow.implicitWidth + 22
            implicitHeight: 36
            radius: 18
            color: root.cPanelBg
            border.width: 1
            border.color: root.cHairline

            RowLayout {
                id: hostRow
                anchors.centerIn: parent
                spacing: 8

                Text { text: root.distroIcon; font.family: root.fontMono; font.pixelSize: 14; color: root.cPrimary }
                Text {
                    text: root.distroName + ((typeof sddm !== "undefined" && sddm.hostName) ? ("  ·  " + sddm.hostName) : "")
                    font.family: root.fontMono
                    font.pixelSize: 11
                    color: root.cOnSurfaceVariant
                }
            }
        }
    }

    // ---- Main Lock/Login Column (Classic centered OR sleek bottom-center Auth Card in Depth Mode) ----
    ColumnLayout {
        id: mainCol
        readonly property int clockPx: root.clockSize
        anchors.horizontalCenter: parent.horizontalCenter
        y: root.depthReady
            ? Math.max(64, Math.round(parent.height - height - 28))
            : (root.clockPosition === "top"
                ? Math.max(76, Math.round(parent.height * 0.11))
                : (root.clockPosition === "bottom"
                    ? Math.max(76, Math.round(parent.height - height - Math.max(82, parent.height * 0.10)))
                    : Math.max(64, Math.round((parent.height - height) / 2))))
        width: root.depthReady ? 396 : 420
        spacing: root.depthReady ? 10 : 18
        z: 20

        opacity: root.shown ? 1.0 : 0.0
        scale: root.shown ? 1.0 : (root.unlocking ? 0.96 : 0.93)
        transform: Translate {
            y: root.shown ? 0 : (root.unlocking ? -14 : 24)
            Behavior on y { NumberAnimation { duration: root.unlocking ? 180 : 420; easing.type: Easing.OutExpo } }
        }
        Behavior on opacity { NumberAnimation { duration: root.unlocking ? 170 : 320; easing.type: Easing.OutCubic } }
        Behavior on scale { NumberAnimation { duration: root.unlocking ? 180 : 420; easing.type: Easing.OutExpo } }

        // Date Pill (Classic Mode)
        Rectangle {
            visible: !root.depthReady
            Layout.alignment: Qt.AlignHCenter
            implicitWidth: dateLbl.implicitWidth + 32
            implicitHeight: 34
            radius: 17
            color: root.cPanelBg
            border.width: 1
            border.color: root.cHairline

            Text {
                id: dateLbl
                anchors.centerIn: parent
                text: root.formatDate(root.nowDate)
                font.family: root.fontUi
                font.pixelSize: 13
                font.weight: Font.Medium
                color: root.cOnSurface
            }
        }

        // Huge Hero Clock — Horizontal or Minimal (Classic Mode)
        RowLayout {
            visible: !root.depthReady && (root.clockStyle === "horizontal" || root.clockStyle === "minimal")
            Layout.alignment: Qt.AlignHCenter
            spacing: root.clockStyle === "minimal" ? 2 : 4

            Text {
                text: Qt.formatDateTime(root.nowDate, root.use12hClock ? "hh" : "HH")
                font.family: root.clockStyle === "minimal" ? root.fontMono : root.fontUi
                font.pixelSize: root.clockStyle === "minimal" ? Math.round(mainCol.clockPx * 0.78) : mainCol.clockPx
                font.weight: root.clockStyle === "minimal" ? Font.Medium : Font.Bold
                color: root.cOnSurface
            }

            Text {
                text: ":"
                font.family: root.clockStyle === "minimal" ? root.fontMono : root.fontUi
                font.pixelSize: Math.round((root.clockStyle === "minimal" ? mainCol.clockPx * 0.72 : mainCol.clockPx) * 0.88)
                font.weight: Font.Bold
                color: root.cPrimary
                Layout.bottomMargin: root.clockStyle === "minimal" ? 4 : 8
            }

            Text {
                text: Qt.formatDateTime(root.nowDate, "mm")
                font.family: root.clockStyle === "minimal" ? root.fontMono : root.fontUi
                font.pixelSize: root.clockStyle === "minimal" ? Math.round(mainCol.clockPx * 0.78) : mainCol.clockPx
                font.weight: Font.Light
                color: root.cOnSurface
            }
        }

        // Huge Hero Clock — Android 15 Stacked Giant (Classic Mode)
        ColumnLayout {
            visible: !root.depthReady && root.clockStyle === "stacked"
            Layout.alignment: Qt.AlignHCenter
            spacing: -Math.round(mainCol.clockPx * 0.21)

            Text {
                Layout.alignment: Qt.AlignHCenter
                text: Qt.formatDateTime(root.nowDate, root.use12hClock ? "hh" : "HH")
                font.family: root.fontUi
                font.pixelSize: Math.round(mainCol.clockPx * 1.12)
                font.weight: Font.Black
                color: root.cOnSurface
            }

            Text {
                Layout.alignment: Qt.AlignHCenter
                text: Qt.formatDateTime(root.nowDate, "mm")
                font.family: root.fontUi
                font.pixelSize: Math.round(mainCol.clockPx * 1.12)
                font.weight: Font.Black
                color: root.cPrimary
            }
        }

        // Optional Greeting (Classic Mode)
        Text {
            visible: !root.depthReady && root.greetingText.length > 0
            Layout.alignment: Qt.AlignHCenter
            text: root.greetingText
            font.family: root.fontUi
            font.pixelSize: 14
            font.weight: Font.Medium
            color: root.cOnSurfaceVariant
            opacity: 0.90
        }

        // Kova Frosted Material 3 Auth Card
        Rectangle {
            id: authCard
            Layout.fillWidth: true
            implicitHeight: authCol.implicitHeight + (root.depthReady ? 26 : 34)
            radius: root.depthReady ? 24 : 26
            color: root.cPanelBg
            border.width: 1
            border.color: root.cHairline

            property real shakeX: 0
            transform: Translate { x: authCard.shakeX }

            Connections {
                target: root
                function onShakeTickChanged() { shakeAnim.restart(); }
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
                anchors.margins: root.depthReady ? 13 : 17
                spacing: root.depthReady ? 10 : 12

                // User Avatar + Name + Switcher Row
                RowLayout {
                    visible: root.showAvatar
                    Layout.fillWidth: true
                    spacing: 12

                    Item { Layout.fillWidth: true }

                    // Circular Avatar (smooth anti-aliased circular mask via MultiEffect; ~/.face -> userModel.icon -> monogram)
                    Rectangle {
                        implicitWidth: 46
                        implicitHeight: 46
                        radius: 23
                        color: root.cPrimaryContainer

                        Image {
                            id: avatarImg
                            anchors.fill: parent
                            source: root.avatarFile
                                ? Qt.resolvedUrl(root.avatarFile)
                                : (root.selectedUserIcon ? Qt.resolvedUrl(root.selectedUserIcon) : "")
                            fillMode: Image.PreserveAspectCrop
                            sourceSize.width: 120
                            sourceSize.height: 120
                            asynchronous: true
                            visible: false
                        }

                        Rectangle {
                            id: avatarMask
                            anchors.fill: parent
                            radius: 23
                            color: "#ffffff"
                            visible: false
                            layer.enabled: true
                            layer.smooth: true
                        }

                        MultiEffect {
                            anchors.fill: parent
                            source: avatarImg
                            maskEnabled: true
                            maskSource: avatarMask
                            maskThresholdMin: 0.5
                            maskSpreadAtMin: 1.0
                            visible: avatarImg.status === Image.Ready
                        }

                        Text {
                            anchors.centerIn: parent
                            visible: avatarImg.status !== Image.Ready
                            text: root.selectedUser ? root.selectedUser.charAt(0).toUpperCase() : root.distroIcon
                            font.family: root.selectedUser ? root.fontUi : root.fontMono
                            font.pixelSize: 20
                            font.weight: Font.Bold
                            color: root.cOnPrimaryContainer
                        }
                    }

                    ColumnLayout {
                        spacing: 1
                        Text {
                            text: root.selectedUserRealName || root.selectedUser || "User"
                            font.family: root.fontUi
                            font.pixelSize: 15
                            font.weight: Font.Bold
                            color: root.cOnSurface
                        }
                        Text {
                            text: "Kova  ·  " + root.distroName
                            font.family: root.fontMono
                            font.pixelSize: 10
                            color: root.cOnSurfaceVariant
                        }
                    }

                    // Subtle user switcher chip when multiple users exist
                    Rectangle {
                        visible: typeof userModel !== "undefined" && userModel && userModel.count > 1
                        implicitWidth: 28
                        implicitHeight: 28
                        radius: 14
                        color: userSwM.containsMouse ? root.cTonalHigh : "transparent"

                        Text {
                            anchors.centerIn: parent
                            text: root.userMenuOpen ? "󰅃" : "󰅀"
                            font.family: root.fontMono
                            font.pixelSize: 14
                            color: root.cOnSurfaceVariant
                        }

                        MouseArea {
                            id: userSwM
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onClicked: {
                                root.sessionMenuOpen = false;
                                root.userMenuOpen = !root.userMenuOpen;
                            }
                        }
                    }

                    Item { Layout.fillWidth: true }
                }

                // Inline multi-user picker drawer (only when clicked & multiple users exist)
                Flow {
                    visible: root.userMenuOpen && typeof userModel !== "undefined" && userModel && userModel.count > 1
                    Layout.fillWidth: true
                    spacing: 6

                    Repeater {
                        model: (typeof userModel !== "undefined") ? userModel : 0
                        delegate: Rectangle {
                            id: uChip
                            required property int index
                            required property string name
                            required property string realName
                            required property string icon
                            readonly property bool isCur: index === root.userIndex && !root.manualUserMode
                            implicitWidth: uChipLbl.implicitWidth + 20
                            implicitHeight: 28
                            radius: 14
                            color: isCur ? root.cPrimary : (uChipM.containsMouse ? root.cTonalHigh : root.cTonalMid)

                            Text {
                                id: uChipLbl
                                anchors.centerIn: parent
                                text: uChip.realName || uChip.name
                                font.family: root.fontUi
                                font.pixelSize: 11
                                font.weight: uChip.isCur ? Font.Bold : Font.Medium
                                color: uChip.isCur ? root.cOnPrimary : root.cOnSurface
                            }

                            MouseArea {
                                id: uChipM
                                anchors.fill: parent
                                hoverEnabled: true
                                cursorShape: Qt.PointingHandCursor
                                onClicked: {
                                    root.manualUserMode = false;
                                    root.userIndex = uChip.index;
                                    root.selectedUser = uChip.name;
                                    root.selectedUserRealName = uChip.realName || "";
                                    root.selectedUserIcon = uChip.icon || "";
                                    root.userMenuOpen = false;
                                    passField.forceActiveFocus();
                                }
                            }
                        }
                    }
                }

                // Fallback manual username input (only if userModel has 0 users)
                Rectangle {
                    visible: root.manualUserMode
                    Layout.fillWidth: true
                    implicitHeight: 42
                    radius: 14
                    color: root.cTonalMid
                    border.width: userInput.activeFocus ? 2 : 0
                    border.color: root.cPrimary

                    RowLayout {
                        anchors.fill: parent
                        anchors.leftMargin: 14
                        anchors.rightMargin: 14
                        spacing: 10

                        Text { text: "󰀄"; font.family: root.fontMono; font.pixelSize: 15; color: root.cPrimary }

                        TextInput {
                            id: userInput
                            Layout.fillWidth: true
                            text: root.selectedUser
                            font.family: root.fontUi
                            font.pixelSize: 13
                            color: root.cOnSurface
                            selectionColor: root.cPrimaryContainer
                            selectedTextColor: root.cOnPrimaryContainer
                            clip: true
                            KeyNavigation.tab: passField
                            Keys.onReturnPressed: passField.forceActiveFocus()
                            Keys.onEnterPressed: passField.forceActiveFocus()

                            Text {
                                anchors.verticalCenter: parent.verticalCenter
                                text: textConstants.userName || "Username"
                                font: parent.font
                                color: root.cOnSurfaceVariant
                                opacity: 0.65
                                visible: parent.text.length === 0
                            }
                        }
                    }
                }

                // Password Input Pill
                Rectangle {
                    Layout.fillWidth: true
                    implicitHeight: 46
                    radius: 16
                    color: root.cTonalMid
                    border.width: root.errorText.length > 0 || passField.activeFocus ? 2 : 0
                    border.color: root.errorText.length > 0 ? root.cError : root.cPrimary

                    RowLayout {
                        anchors.fill: parent
                        anchors.leftMargin: 16
                        anchors.rightMargin: 6
                        spacing: 8

                        Text {
                            text: "󰌾"
                            font.family: root.fontMono
                            font.pixelSize: 16
                            color: root.errorText.length > 0 ? root.cError : root.cPrimary
                        }

                        TextInput {
                            id: passField
                            Layout.fillWidth: true
                            echoMode: root.showPassword ? TextInput.Normal : TextInput.Password
                            passwordCharacter: "●"
                            font.family: root.fontUi
                            font.pixelSize: 14
                            color: root.cOnSurface
                            selectionColor: root.cPrimaryContainer
                            selectedTextColor: root.cOnPrimaryContainer
                            clip: true
                            focus: true
                            enabled: !root.authenticating

                            onTextEdited: {
                                if (root.errorText.length > 0) root.errorText = "";
                            }

                            Keys.onReturnPressed: root.submitLogin()
                            Keys.onEnterPressed: root.submitLogin()
                            Keys.onEscapePressed: {
                                passField.text = "";
                                root.errorText = "";
                                root.sessionMenuOpen = false;
                                root.userMenuOpen = false;
                            }

                            Text {
                                anchors.verticalCenter: parent.verticalCenter
                                text: root.authenticating
                                    ? "Authenticating..."
                                    : (textConstants.password || "Enter password...")
                                font.family: root.fontUi
                                font.pixelSize: 13
                                color: root.cOnSurfaceVariant
                                opacity: 0.72
                                visible: passField.text.length === 0
                            }
                        }

                        // Caps Lock warning pill
                        Rectangle {
                            visible: root.capsLockOn
                            implicitWidth: capsLbl.implicitWidth + 10
                            implicitHeight: 20
                            radius: 6
                            color: Qt.rgba(root.cError.r, root.cError.g, root.cError.b, 0.22)

                            Text {
                                id: capsLbl
                                anchors.centerIn: parent
                                text: "CAPS"
                                font.family: root.fontMono
                                font.pixelSize: 9
                                font.bold: true
                                color: root.cError
                            }
                        }

                        // Show / Hide password toggle
                        Rectangle {
                            visible: passField.text.length > 0
                            implicitWidth: 28
                            implicitHeight: 28
                            radius: 14
                            color: eyeM.containsMouse ? root.cTonalHigh : "transparent"

                            Text {
                                anchors.centerIn: parent
                                text: root.showPassword ? "󰈉" : "󰈈"
                                font.family: root.fontMono
                                font.pixelSize: 15
                                color: root.cOnSurfaceVariant
                            }

                            MouseArea {
                                id: eyeM
                                anchors.fill: parent
                                hoverEnabled: true
                                cursorShape: Qt.PointingHandCursor
                                onClicked: {
                                    root.showPassword = !root.showPassword;
                                    passField.forceActiveFocus();
                                }
                            }
                        }

                        // Submit button
                        Rectangle {
                            implicitWidth: 34
                            implicitHeight: 34
                            radius: 17
                            color: root.cPrimary
                            opacity: root.authenticating ? 0.55 : 1.0
                            scale: subM.pressed ? 0.90 : 1.0
                            Behavior on scale { NumberAnimation { duration: 100 } }

                            Text {
                                anchors.centerIn: parent
                                text: root.authenticating ? "󰑐" : "󰌿"
                                font.family: root.fontMono
                                font.pixelSize: 16
                                color: root.cOnPrimary
                            }

                            MouseArea {
                                id: subM
                                anchors.fill: parent
                                cursorShape: Qt.PointingHandCursor
                                onClicked: root.submitLogin()
                            }
                        }
                    }
                }

                // Error or PAM informational feedback message
                Text {
                    visible: root.errorText.length > 0 || root.infoText.length > 0
                    Layout.alignment: Qt.AlignHCenter
                    text: root.errorText.length > 0 ? root.errorText : root.infoText
                    font.family: root.fontUi
                    font.pixelSize: 12
                    font.weight: Font.Medium
                    color: root.errorText.length > 0 ? root.cError : root.cOnSurface
                }
            }
        }
    }

    // ---- Bottom-Right: Tactile Material 3 Power Dock (OpenRC elogind + systemd) ----
    RowLayout {
        anchors.right: parent.right
        anchors.bottom: parent.bottom
        anchors.margins: 24
        spacing: 8
        z: 30
        opacity: root.shown ? 1.0 : 0.0
        transform: Translate {
            y: root.shown ? 0 : 14
            Behavior on y { NumberAnimation { duration: 360; easing.type: Easing.OutExpo } }
        }
        Behavior on opacity { NumberAnimation { duration: 280; easing.type: Easing.OutCubic } }

        // Suspend
        Rectangle {
            visible: typeof sddm !== "undefined" && sddm.canSuspend
            implicitWidth: 40; implicitHeight: 40; radius: 20
            color: pSuspM.containsMouse ? root.cTonalMid : root.cPanelBg
            border.width: 1; border.color: root.cHairline
            scale: pSuspM.pressed ? 0.90 : (pSuspM.containsMouse ? 1.08 : 1.0)
            Behavior on scale { NumberAnimation { duration: 130; easing.type: Easing.OutCubic } }

            Text { anchors.centerIn: parent; text: "󰒲"; font.family: root.fontMono; font.pixelSize: 17; color: root.cOnSurface }
            MouseArea { id: pSuspM; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: sddm.suspend() }
        }

        // Reboot
        Rectangle {
            visible: typeof sddm !== "undefined" && sddm.canReboot
            implicitWidth: 40; implicitHeight: 40; radius: 20
            color: pRebM.containsMouse ? root.cTonalMid : root.cPanelBg
            border.width: 1; border.color: root.cHairline
            scale: pRebM.pressed ? 0.90 : (pRebM.containsMouse ? 1.08 : 1.0)
            Behavior on scale { NumberAnimation { duration: 130; easing.type: Easing.OutCubic } }

            Text { anchors.centerIn: parent; text: "󰜉"; font.family: root.fontMono; font.pixelSize: 17; color: root.cOnSurface }
            MouseArea { id: pRebM; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: sddm.reboot() }
        }

        // Shutdown
        Rectangle {
            visible: typeof sddm !== "undefined" && sddm.canPowerOff
            implicitWidth: 40; implicitHeight: 40; radius: 20
            color: pOffM.containsMouse ? Qt.rgba(root.cError.r, root.cError.g, root.cError.b, 0.22) : root.cPanelBg
            border.width: 1; border.color: pOffM.containsMouse ? root.cError : root.cHairline
            scale: pOffM.pressed ? 0.90 : (pOffM.containsMouse ? 1.08 : 1.0)
            Behavior on scale { NumberAnimation { duration: 130; easing.type: Easing.OutCubic } }

            Text { anchors.centerIn: parent; text: "󰐥"; font.family: root.fontMono; font.pixelSize: 17; color: root.cError }
            MouseArea { id: pOffM; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: sddm.powerOff() }
        }
    }
}
