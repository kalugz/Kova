import QtQuick
import QtQuick.Layouts
import QtQuick.Effects
import Quickshell
import "../services"

// Kova Studio Canvas — Lazy-Loaded Interactive Lock Screen Live Stage (0 MB idle RAM)
// Mirrors LockScreen.qml 1:1 using shared DepthClockView + live clock drag/resize + Stage 1/2 preview toggle.
Item {
    id: lpStage
    anchors.fill: parent
    clip: true

    readonly property real scale1080: Math.max(0.25, height / 1080.0)
    readonly property string wallPath: ShellState.currentWallpaper || ""
    readonly property url wallUrl: wallPath ? ("file://" + encodeURI(wallPath)) : ""
    readonly property bool depthMaskMatches: ShellState.lockDepthEnabled
        && ShellState.lockDepthMaskPath.length > 0
        && ShellState.lockDepthMaskWallpaper === wallPath
    readonly property bool depthReady: depthMaskMatches && lpFgImg.status === Image.Ready
    readonly property bool useBlur: ShellState.lockBlurStrength > 0.02
    readonly property bool authPreview: !ShellState.lockAmbientStage || ShellState.studioLockPreviewAuth
    readonly property bool depthAuthPreview: depthReady && authPreview
    readonly property string userName: Quickshell.env("USER") || "user"

    property bool draggingClock: false
    property bool resizingClock: false
    property bool stretchingClock: false
    property real previewDrawProgress: 1.0

    NumberAnimation {
        id: prevDrawAnim
        target: lpStage
        property: "previewDrawProgress"
        from: 0.04
        to: 1.0
        duration: ShellState.animMs(760)
        easing.type: Easing.OutCubic
    }

    SystemClock {
        id: prevClock
        precision: SystemClock.Minutes
    }

    function formatPreviewDate(d) {
        if (!d) return "";
        const fmt = ShellState.lockDateFormat || "full";
        if (fmt === "iso") return Qt.formatDateTime(d, "yyyy-MM-dd");
        if (fmt === "numeric") return Qt.formatDateTime(d, "dd/MM/yyyy");
        const wd = I18n.weekdays[(d.getDay() + 6) % 7] || "";
        const mn = I18n.months[d.getMonth()] || "";
        if (fmt === "short") return d.getDate() + " " + mn + " " + d.getFullYear();
        return wd + ", " + d.getDate() + " " + mn;
    }

    function timeGreeting(d) {
        const h = d ? d.getHours() : 12;
        if (h >= 5 && h < 12) return I18n.t("desktopGreetingMorning");
        if (h >= 12 && h < 18) return I18n.t("desktopGreetingAfternoon");
        if (h >= 18 && h < 22) return I18n.t("desktopGreetingEvening");
        return I18n.t("desktopGreetingNight");
    }

    Rectangle { anchors.fill: parent; color: Theme.surfaceContainerLowest }

    // Layer 0: Base Wallpaper (crisp in Depth Mode so Depth Clock stays visible on Stage 2!)
    Image {
        id: lpBgWall
        z: 0
        anchors.fill: parent
        source: lpStage.wallUrl
        fillMode: Image.PreserveAspectCrop
        asynchronous: true
        cache: false
        sourceSize.width: 1280
        sourceSize.height: 720
        visible: lpStage.depthReady || !lpStage.useBlur
        layer.enabled: !lpStage.depthReady && lpStage.useBlur
        layer.smooth: true
    }

    MultiEffect {
        z: 0
        anchors.fill: parent
        source: lpBgWall
        visible: !lpStage.depthReady && lpStage.useBlur && lpBgWall.status === Image.Ready
        autoPaddingEnabled: false
        blurEnabled: true
        blur: {
            const base = Math.max(0.0, Math.min(1.0, ShellState.lockBlurStrength));
            return lpStage.authPreview ? base : (base * 0.28);
        }
        blurMax: 36
        Behavior on blur { NumberAnimation { duration: ShellState.animMs(260); easing.type: Easing.OutCubic } }
    }

    // Layer 0.5: Top/bottom soft contrast veil in Depth Mode
    Rectangle {
        z: 0.5
        visible: lpStage.depthReady
        anchors.fill: parent
        gradient: Gradient {
            GradientStop { position: 0.00; color: Qt.rgba(Theme.surface.r, Theme.surface.g, Theme.surface.b, 0.34) }
            GradientStop { position: 0.42; color: Qt.rgba(Theme.surface.r, Theme.surface.g, Theme.surface.b, lpStage.authPreview ? 0.18 : 0.06) }
            GradientStop { position: 0.70; color: Qt.rgba(Theme.surface.r, Theme.surface.g, Theme.surface.b, lpStage.authPreview ? 0.44 : 0.04) }
            GradientStop { position: 1.00; color: Qt.rgba(Theme.surface.r, Theme.surface.g, Theme.surface.b, lpStage.authPreview ? 0.72 : 0.30) }
        }
    }

    // Layer 1 (Depth Mode): Shared Sculptural DepthClockView BEHIND Foreground Cutout (stays visible on Stage 2!)
    DepthClockView {
        id: lpDepthClock
        z: 1
        visible: lpStage.depthReady
        dateObj: prevClock.date
        scaleFactor: lpStage.scale1080
        containerWidth: lpStage.width
        showMetaLine: true
        showGreeting: !lpStage.authPreview
        showBattery: true
        drawProgress: lpStage.previewDrawProgress
        stretchOverride: ShellState.lockClockStyle === "ios26"
            ? (lpStage.authPreview ? Math.max(1.35, (ShellState.lockDepthStretch || 2.05) * 0.80) : (ShellState.lockDepthStretch || 2.05))
            : -1.0
        Behavior on stretchOverride { enabled: ShellState.lockClockStyle === "ios26"; NumberAnimation { duration: ShellState.animMs(260); easing.type: Easing.OutExpo } }
        anchors.horizontalCenter: parent.horizontalCenter
        y: Math.max(10, Math.round(parent.height * Math.max(0.04, Math.min(0.42, ShellState.lockDepthClockY || 0.14))))
    }

    // Layer 2 (Depth Mode): Foreground Cutout PNG (stays visible on both stages!)
    Image {
        id: lpFgImg
        z: 2
        visible: lpStage.depthMaskMatches
        anchors.fill: parent
        source: lpStage.depthMaskMatches
            ? ("file://" + encodeURI(ShellState.lockDepthMaskPath) + "?rev=" + ShellState.lockDepthRevision)
            : ""
        fillMode: Image.PreserveAspectCrop
        asynchronous: true
        cache: false
        smooth: true
        sourceSize.width: 1280
        sourceSize.height: 720
    }

    // Classic Mode Dim Scrim
    Rectangle {
        z: 3
        visible: !lpStage.depthReady
        anchors.fill: parent
        readonly property real baseDim: Math.max(0.10, Math.min(0.78, ShellState.lockDimAmount))
        readonly property real effDim: lpStage.authPreview ? baseDim : (baseDim * 0.48)
        gradient: Gradient {
            GradientStop { position: 0.0; color: Qt.rgba(Theme.surface.r, Theme.surface.g, Theme.surface.b, Math.max(0.06, parent.effDim - 0.08)) }
            GradientStop { position: 1.0; color: Qt.rgba(Theme.surface.r, Theme.surface.g, Theme.surface.b, Math.min(0.84, parent.effDim + 0.14)) }
        }
    }

    // Classic Mode Clock & Optional Auth Card
    ColumnLayout {
        id: lpClassicCol
        z: 4
        visible: !lpStage.depthReady
        readonly property int cPx: Math.max(26, Math.round((ShellState.lockClockSize || 96) * lpStage.scale1080))
        readonly property string posMode: ShellState.lockClockPosition || "center"
        anchors.horizontalCenter: parent.horizontalCenter
        y: posMode === "top"
            ? Math.max(24, Math.round(parent.height * 0.11))
            : (posMode === "bottom"
                ? Math.max(24, Math.round(parent.height - height - Math.max(46, parent.height * 0.11)))
                : Math.max(20, Math.round((parent.height - height) * 0.5)))
        width: Math.min(parent.width - 40, Math.round(420 * lpStage.scale1080 + 80))
        spacing: Math.max(8, Math.round(14 * lpStage.scale1080))

        Rectangle {
            Layout.alignment: Qt.AlignHCenter
            implicitWidth: clMetaRow.implicitWidth + 20
            implicitHeight: 26; radius: 13; color: Theme.panelBg
            RowLayout {
                id: clMetaRow; anchors.centerIn: parent; spacing: 8
                Text { text: lpStage.formatPreviewDate(prevClock.date); font.family: Theme.fontUi; font.pixelSize: 11; font.weight: Font.Medium; color: Theme.fgSurface }
                Text { visible: ShellState.lockShowWeather; text: "·  " + WeatherService.icon + " " + WeatherService.tempC + "°C"; font.family: Theme.fontMono; font.pixelSize: 11; color: Theme.tertiary }
            }
        }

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
            active: ShellState.lockClockStyle === "ios26" && lpClassicCol._vecPreset.length > 0
            visible: active
            Layout.alignment: Qt.AlignHCenter
            sourceComponent: StretchClockCanvas {
                timeText: Qt.formatDateTime(prevClock.date, ShellState.use12hClock ? "hh:mm" : "HH:mm")
                baseSize: Math.max(24, Math.round(lpClassicCol.cPx * 0.92))
                stretch: lpStage.authPreview ? 1.25 : Math.min(2.2, ShellState.lockDepthStretch || 2.05)
                fontPreset: lpClassicCol._vecPreset
                weight: ShellState.lockClockWeight
                hourColor: Qt.tint("#ffffff", Qt.rgba(Theme.primary.r, Theme.primary.g, Theme.primary.b, 0.32))
                minColor: Theme.fgSurface
                colonColor: Theme.primary
            }
        }

        Item {
            id: lpCustomIosWrap
            visible: ShellState.lockClockStyle === "ios26" && lpClassicCol._vecPreset.length === 0
            Layout.alignment: Qt.AlignHCenter
            readonly property real st: lpStage.authPreview ? 1.25 : Math.min(2.2, ShellState.lockDepthStretch || 2.05)
            readonly property real ys: Math.max(1.05, Math.min(2.2, st / 1.12))
            implicitWidth: lpCustomIosRow.implicitWidth
            implicitHeight: Math.round(lpCustomIosRow.implicitHeight * ys)
            RowLayout {
                id: lpCustomIosRow
                spacing: 2
                transform: Scale { yScale: lpCustomIosWrap.ys; origin.x: lpCustomIosRow.width * 0.5; origin.y: 0 }
                Text { text: Qt.formatDateTime(prevClock.date, ShellState.use12hClock ? "hh" : "HH"); font.family: lpClassicCol._clockFam; font.pixelSize: lpClassicCol.cPx; font.weight: lpClassicCol._clockQtWeight; color: Qt.tint("#ffffff", Qt.rgba(Theme.primary.r, Theme.primary.g, Theme.primary.b, 0.32)) }
                Text { text: ":"; font.family: lpClassicCol._clockFam; font.pixelSize: Math.round(lpClassicCol.cPx * 0.84); font.weight: lpClassicCol._clockQtWeight; color: Theme.primary }
                Text { text: Qt.formatDateTime(prevClock.date, "mm"); font.family: lpClassicCol._clockFam; font.pixelSize: lpClassicCol.cPx; font.weight: lpClassicCol._clockQtWeight; color: Theme.fgSurface }
            }
        }

        RowLayout {
            visible: ShellState.lockClockStyle !== "stacked" && ShellState.lockClockStyle !== "ios26"
            Layout.alignment: Qt.AlignHCenter
            spacing: 2
            Text {
                text: Qt.formatDateTime(prevClock.date, ShellState.use12hClock ? "hh" : "HH")
                font.family: lpClassicCol._clockFam
                font.pixelSize: ShellState.lockClockStyle === "minimal" ? Math.round(lpClassicCol.cPx * 0.80) : lpClassicCol.cPx
                font.weight: ShellState.lockClockStyle === "hairline" ? Font.Thin : (ShellState.lockClockStyle === "poster" ? Font.Black : Font.Bold)
                font.italic: ShellState.lockClockStyle === "poster"
                color: Theme.fgSurface
            }
            Text {
                text: ":"
                font.family: lpClassicCol._clockFam
                font.pixelSize: Math.round(lpClassicCol.cPx * 0.84)
                font.weight: ShellState.lockClockStyle === "hairline" ? Font.Thin : Font.Bold
                color: Theme.primary
            }
            Text {
                text: Qt.formatDateTime(prevClock.date, "mm")
                font.family: lpClassicCol._clockFam
                font.pixelSize: ShellState.lockClockStyle === "minimal" ? Math.round(lpClassicCol.cPx * 0.80) : lpClassicCol.cPx
                font.weight: ShellState.lockClockStyle === "hairline" ? Font.ExtraLight : (ShellState.lockClockStyle === "poster" ? Font.Black : Font.Light)
                font.italic: ShellState.lockClockStyle === "poster"
                color: ShellState.lockClockStyle === "poster" ? Theme.tertiary : Theme.fgSurface
            }
        }

        ColumnLayout {
            visible: ShellState.lockClockStyle === "stacked"
            Layout.alignment: Qt.AlignHCenter
            spacing: -Math.round(lpClassicCol.cPx * 0.22)
            Text { Layout.alignment: Qt.AlignHCenter; text: Qt.formatDateTime(prevClock.date, ShellState.use12hClock ? "hh" : "HH"); font.family: lpClassicCol._clockFam; font.pixelSize: Math.round(lpClassicCol.cPx * 1.08); font.weight: Font.Black; color: Theme.fgSurface }
            Text { Layout.alignment: Qt.AlignHCenter; text: Qt.formatDateTime(prevClock.date, "mm"); font.family: lpClassicCol._clockFam; font.pixelSize: Math.round(lpClassicCol.cPx * 1.08); font.weight: Font.Black; color: Theme.primary }
        }

        Rectangle {
            visible: lpStage.authPreview
            Layout.alignment: Qt.AlignHCenter
            implicitWidth: Math.min(parent.width, 286)
            implicitHeight: clAuthCol.implicitHeight + 22
            radius: Theme.rLg; color: Theme.panelBg
            border.width: 1; border.color: Qt.rgba(Theme.primary.r, Theme.primary.g, Theme.primary.b, 0.28)
            ColumnLayout {
                id: clAuthCol; anchors.left: parent.left; anchors.right: parent.right; anchors.top: parent.top; anchors.margins: 11; spacing: 8
                RowLayout {
                    visible: ShellState.lockShowAvatar; Layout.alignment: Qt.AlignHCenter; spacing: 8
                    Item {
                        implicitWidth: 32; implicitHeight: 32
                        ScallopShape { anchors.fill: parent; lobes: 10; scallopDepth: 0.14; fillColor: Theme.primaryContainer }
                        Text { anchors.centerIn: parent; text: ShellState.distroIcon; font.family: Theme.fontIcon; font.pixelSize: 15; color: Theme.fgPrimaryContainer }
                    }
                    Text { text: lpStage.timeGreeting(prevClock.date) + ", " + lpStage.userName; font.family: Theme.fontUi; font.pixelSize: 12; font.weight: Font.Bold; color: Theme.fgSurface }
                }
                Rectangle {
                    Layout.fillWidth: true; implicitHeight: 34; radius: 17; color: Theme.tonalMid
                    border.width: 1.5; border.color: Theme.primary
                    RowLayout {
                        anchors.fill: parent; anchors.leftMargin: 12; anchors.rightMargin: 5; spacing: 8
                        Text { text: "󰌾"; font.family: Theme.fontIcon; font.pixelSize: 13; color: Theme.primary }
                        Text { text: "●●●●●●●●"; font.family: Theme.fontUi; font.pixelSize: 10; color: Theme.fgSurfaceVariant; Layout.fillWidth: true }
                        Rectangle { implicitWidth: 24; implicitHeight: 24; radius: 12; color: Theme.primary; Text { anchors.centerIn: parent; text: "󰌿"; font.family: Theme.fontIcon; font.pixelSize: 12; color: Theme.contrastInk(Theme.primary) } }
                    }
                }
            }
        }
    }

    // Depth Mode Stage 2 Centered Auth Panel directly BELOW the visible Depth Clock!
    ColumnLayout {
        z: 9
        visible: lpStage.depthReady && (opacity > 0.01)
        anchors.horizontalCenter: parent.horizontalCenter
        y: {
            const ideal = Math.round(lpDepthClock.y + lpDepthClock.height + 14);
            const minC = Math.round(parent.height * 0.50);
            const maxB = Math.max(80, Math.round(parent.height - height - 24));
            return Math.min(maxB, Math.max(minC, ideal));
        }
        width: Math.min(parent.width - 48, 296)
        spacing: 9
        opacity: lpStage.depthAuthPreview ? 1.0 : 0.0
        scale: lpStage.depthAuthPreview ? 1.0 : 0.92
        Behavior on opacity { NumberAnimation { duration: ShellState.animMs(220); easing.type: Easing.OutCubic } }
        Behavior on scale { NumberAnimation { duration: ShellState.animMs(260); easing.type: Easing.OutExpo } }

        RowLayout {
            visible: ShellState.lockShowAvatar
            Layout.alignment: Qt.AlignHCenter
            spacing: 8
            Item {
                implicitWidth: 34; implicitHeight: 34
                ScallopShape { anchors.fill: parent; lobes: 10; scallopDepth: 0.13; fillColor: Theme.primaryContainer; strokeColor: Theme.primary; strokeWidth: 1.5 }
                Text { anchors.centerIn: parent; text: ShellState.distroIcon; font.family: Theme.fontIcon; font.pixelSize: 16; color: Theme.fgPrimaryContainer }
            }
            Text {
                text: lpStage.timeGreeting(prevClock.date) + ", " + lpStage.userName
                font.family: Theme.fontUi; font.pixelSize: 12; font.weight: Font.Bold; color: "#ffffff"
                style: Text.Raised; styleColor: Qt.rgba(0, 0, 0, 0.40)
            }
        }

        Rectangle {
            Layout.fillWidth: true; implicitHeight: 36; radius: 18; color: Theme.panelBg
            border.width: 1.5; border.color: Theme.primary
            RowLayout {
                anchors.fill: parent; anchors.leftMargin: 12; anchors.rightMargin: 6; spacing: 8
                Text { text: "󰌾"; font.family: Theme.fontIcon; font.pixelSize: 12; color: Theme.primary }
                Text { text: "●●●●●●●●"; font.family: Theme.fontUi; font.pixelSize: 10; color: Theme.fgSurfaceVariant; Layout.fillWidth: true }
                Rectangle { implicitWidth: 24; implicitHeight: 24; radius: 12; color: Theme.primary; Text { anchors.centerIn: parent; text: "󰌿"; font.family: Theme.fontIcon; font.pixelSize: 11; color: Theme.contrastInk(Theme.primary) } }
            }
        }

        Rectangle {
            visible: ShellState.lockAmbientStage
            Layout.alignment: Qt.AlignHCenter
            implicitWidth: escPrevL.implicitWidth + 18; implicitHeight: 20; radius: 10
            color: Qt.rgba(Theme.surfaceContainer.r, Theme.surfaceContainer.g, Theme.surfaceContainer.b, 0.65)
            Text { id: escPrevL; anchors.centerIn: parent; text: I18n.t("lockEscBackHint"); font.family: Theme.fontMono; font.pixelSize: 9; color: Qt.rgba(1, 1, 1, 0.86) }
        }
    }

    // Bottom Ambient Idle Whisper Preview (Stage 1)
    Rectangle {
        z: 8
        visible: !lpStage.authPreview
        anchors.horizontalCenter: parent.horizontalCenter
        anchors.bottom: parent.bottom
        anchors.bottomMargin: 20
        implicitWidth: ambHintRow.implicitWidth + 24
        implicitHeight: 34; radius: 17; color: Theme.panelBg
        border.width: 1; border.color: Qt.rgba(Theme.fgSurface.r, Theme.fgSurface.g, Theme.fgSurface.b, 0.14)

        RowLayout {
            id: ambHintRow; anchors.centerIn: parent; spacing: 8
            Item {
                visible: ShellState.lockShowAvatar; implicitWidth: 20; implicitHeight: 20
                ScallopShape { anchors.fill: parent; lobes: 10; scallopDepth: 0.14; fillColor: Theme.primaryContainer }
                Text { anchors.centerIn: parent; text: ShellState.distroIcon; font.family: Theme.fontIcon; font.pixelSize: 10; color: Theme.fgPrimaryContainer }
            }
            Text { text: lpStage.userName; font.family: Theme.fontUi; font.pixelSize: 11; font.weight: Font.Bold; color: Theme.fgSurface }
            Text { text: "·"; font.family: Theme.fontUi; font.pixelSize: 11; color: Theme.fgSurfaceVariant }
            Text { text: I18n.t("lockAmbientWakeHint"); font.family: Theme.fontUi; font.pixelSize: 11; color: Theme.fgSurfaceVariant }
        }
    }

    // Direct Manipulation Overlay over the Clock (stays available on Stage 1!)
    Item {
        id: clockEditFrame
        z: 10
        visible: !lpStage.authPreview
        readonly property Item targetItem: lpStage.depthReady ? lpDepthClock : lpClassicCol
        x: targetItem ? (targetItem.x - 10) : 0
        y: targetItem ? (targetItem.y - 8) : 0
        width: targetItem ? (targetItem.width + 20) : 200
        height: targetItem ? (targetItem.height + 16) : 100

        Rectangle {
            anchors.fill: parent; radius: 18
            color: (lpStage.draggingClock || lpStage.resizingClock || clkDragM.containsMouse)
                ? Qt.rgba(Theme.primary.r, Theme.primary.g, Theme.primary.b, 0.08) : "transparent"
            border.width: (lpStage.draggingClock || lpStage.resizingClock || clkDragM.containsMouse) ? 2 : 1
            border.color: (lpStage.draggingClock || lpStage.resizingClock)
                ? Theme.primary
                : Qt.rgba(Theme.primary.r, Theme.primary.g, Theme.primary.b, clkDragM.containsMouse ? 0.78 : 0.34)
        }

        Rectangle {
            anchors.left: parent.left; anchors.top: parent.top; anchors.margins: 6
            implicitWidth: clkBadgeLbl.implicitWidth + 14; implicitHeight: 20; radius: 10
            color: (lpStage.draggingClock || lpStage.resizingClock || lpStage.stretchingClock) ? Theme.primary : Theme.panelBg
            border.width: 1; border.color: Qt.rgba(Theme.primary.r, Theme.primary.g, Theme.primary.b, 0.40)
            Text {
                id: clkBadgeLbl; anchors.centerIn: parent
                text: {
                    const st = ShellState.lockClockStyle === "ios26" ? (" · " + Number(ShellState.lockDepthStretch || 2.05).toFixed(2) + "×") : "";
                    return lpStage.depthReady
                        ? ("Y " + Math.round((ShellState.lockDepthClockY || 0.14) * 100) + "% · " + ShellState.lockDepthClockSize + " px" + st)
                        : ((ShellState.lockClockPosition || "center").toUpperCase() + " · " + ShellState.lockClockSize + " px" + st);
                }
                font.family: Theme.fontMono; font.pixelSize: 9; font.bold: true
                color: (lpStage.draggingClock || lpStage.resizingClock || lpStage.stretchingClock) ? Theme.contrastInk(Theme.primary) : Theme.fgSurface
            }
        }

        MouseArea {
            id: clkDragM; anchors.fill: parent; hoverEnabled: true
            cursorShape: lpStage.draggingClock ? Qt.ClosedHandCursor : Qt.SizeVerCursor
            property real startMouseY: 0
            property real startNormY: 0.14

            onPressed: mouse => {
                const pt = mapToItem(lpStage, mouse.x, mouse.y);
                startMouseY = pt.y;
                startNormY = ShellState.lockDepthClockY || 0.14;
                ShellState.pushDesktopUndo();
                lpStage.draggingClock = true;
            }
            onPositionChanged: mouse => {
                if (!lpStage.draggingClock) return;
                const pt = mapToItem(lpStage, mouse.x, mouse.y);
                if (lpStage.depthReady) {
                    const dyFrac = (pt.y - startMouseY) / Math.max(1, lpStage.height);
                    const nextY = Math.max(0.04, Math.min(0.42, Math.round((startNormY + dyFrac) * 100) / 100));
                    ShellState.setStudioSetting("lockDepthClockY", nextY, false);
                } else {
                    const rel = pt.y / Math.max(1, lpStage.height);
                    const nextPos = rel < 0.34 ? "top" : (rel > 0.66 ? "bottom" : "center");
                    if (ShellState.lockClockPosition !== nextPos) ShellState.setStudioSetting("lockClockPosition", nextPos, false);
                }
            }
            onReleased: lpStage.draggingClock = false
            onCanceled: lpStage.draggingClock = false
        }

        // Iconic iOS 26 bottom-center vertical stretch pill handle (drag down to stretch numerals!)
        Rectangle {
            z: 2
            visible: ShellState.lockClockStyle === "ios26"
            anchors.horizontalCenter: parent.horizontalCenter
            anchors.bottom: parent.bottom
            anchors.bottomMargin: -5
            width: 48; height: 12; radius: 6
            color: (lpStage.stretchingClock || clkStrM.containsMouse) ? Theme.primary : Theme.panelBg
            border.width: 1.5; border.color: Theme.primary

            Rectangle {
                anchors.centerIn: parent
                width: 22; height: 2.5; radius: 1.25
                color: (lpStage.stretchingClock || clkStrM.containsMouse) ? Theme.contrastInk(Theme.primary) : Theme.primary
            }

            MouseArea {
                id: clkStrM; anchors.fill: parent; anchors.margins: -6; hoverEnabled: true; cursorShape: Qt.SizeVerCursor
                property real startY: 0
                property real startStretch: 2.05
                onPressed: mouse => {
                    const pt = mapToItem(lpStage, mouse.x, mouse.y);
                    startY = pt.y;
                    startStretch = ShellState.lockDepthStretch || 2.05;
                    ShellState.pushDesktopUndo();
                    lpStage.stretchingClock = true;
                }
                onPositionChanged: mouse => {
                    if (!lpStage.stretchingClock) return;
                    const pt = mapToItem(lpStage, mouse.x, mouse.y);
                    const delta = (pt.y - startY) / Math.max(80, lpStage.height * 0.24);
                    const nextSt = Math.max(1.20, Math.min(2.60, Math.round((startStretch + delta) * 20) / 20));
                    ShellState.setStudioSetting("lockDepthStretch", nextSt, false);
                }
                onReleased: lpStage.stretchingClock = false
                onCanceled: lpStage.stretchingClock = false
            }
        }

        Rectangle {
            z: 2; anchors.right: parent.right; anchors.bottom: parent.bottom; anchors.margins: 6
            width: 24; height: 24; radius: 12
            color: (lpStage.resizingClock || clkResM.containsMouse) ? Theme.primary : Theme.panelBg
            border.width: 1; border.color: Qt.rgba(Theme.primary.r, Theme.primary.g, Theme.primary.b, 0.55)
            Text { anchors.centerIn: parent; text: "󰩨"; font.family: Theme.fontIcon; font.pixelSize: 12; color: (lpStage.resizingClock || clkResM.containsMouse) ? Theme.contrastInk(Theme.primary) : Theme.fgSurface }
            MouseArea {
                id: clkResM; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.SizeFDiagCursor
                property real startY: 0
                property int startSize: 196
                onPressed: mouse => {
                    const pt = mapToItem(lpStage, mouse.x, mouse.y);
                    startY = pt.y;
                    startSize = lpStage.depthReady ? (ShellState.lockDepthClockSize || 196) : (ShellState.lockClockSize || 96);
                    ShellState.pushDesktopUndo();
                    lpStage.resizingClock = true;
                }
                onPositionChanged: mouse => {
                    if (!lpStage.resizingClock) return;
                    const pt = mapToItem(lpStage, mouse.x, mouse.y);
                    const deltaPx = Math.round((pt.y - startY) / Math.max(0.35, lpStage.scale1080));
                    if (lpStage.depthReady) {
                        const nextSz = Math.max(110, Math.min(260, Math.round((startSize + deltaPx) / 4) * 4));
                        ShellState.setStudioSetting("lockDepthClockSize", nextSz, false);
                    } else {
                        const nextSz = Math.max(64, Math.min(144, Math.round((startSize + deltaPx) / 4) * 4));
                        ShellState.setStudioSetting("lockClockSize", nextSz, false);
                    }
                }
                onReleased: lpStage.resizingClock = false
                onCanceled: lpStage.resizingClock = false
            }
        }
    }

    // Top-Center Interactive Stage Mode Pill (Ambient Idle vs Auth Prompt)
    Rectangle {
        z: 14
        visible: ShellState.lockAmbientStage
        anchors.horizontalCenter: parent.horizontalCenter
        anchors.top: parent.top
        anchors.topMargin: 12
        implicitWidth: stageSwRow.implicitWidth + 10
        implicitHeight: 32; radius: 16; color: Theme.panelBg
        border.width: 1; border.color: Qt.rgba(Theme.fgSurface.r, Theme.fgSurface.g, Theme.fgSurface.b, 0.16)

        RowLayout {
            id: stageSwRow; anchors.centerIn: parent; spacing: 4
            Rectangle {
                implicitWidth: ambBtnL.implicitWidth + 16; implicitHeight: 24; radius: 12
                color: !ShellState.studioLockPreviewAuth ? Theme.primary : "transparent"
                Text { id: ambBtnL; anchors.centerIn: parent; text: I18n.t("studioLockPreviewAmbient"); font.family: Theme.fontUi; font.pixelSize: 10; font.weight: Font.Bold; color: !ShellState.studioLockPreviewAuth ? Theme.contrastInk(Theme.primary) : Theme.fgSurfaceVariant }
                MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: ShellState.studioLockPreviewAuth = false }
            }
            Rectangle {
                implicitWidth: authBtnL.implicitWidth + 16; implicitHeight: 24; radius: 12
                color: ShellState.studioLockPreviewAuth ? Theme.primary : "transparent"
                Text { id: authBtnL; anchors.centerIn: parent; text: I18n.t("studioLockPreviewAuth"); font.family: Theme.fontUi; font.pixelSize: 10; font.weight: Font.Bold; color: ShellState.studioLockPreviewAuth ? Theme.contrastInk(Theme.primary) : Theme.fgSurfaceVariant }
                MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: ShellState.studioLockPreviewAuth = true }
            }
            Rectangle {
                visible: lpStage.depthReady
                implicitWidth: 24; implicitHeight: 24; radius: 12
                color: repM.containsMouse ? Theme.tonalHigh : Theme.tonalMid
                Text { anchors.centerIn: parent; text: "󰐊"; font.family: Theme.fontIcon; font.pixelSize: 12; color: Theme.primary }
                MouseArea {
                    id: repM; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor
                    onClicked: {
                        ShellState.studioLockPreviewAuth = false;
                        prevDrawAnim.restart();
                    }
                }
            }
        }
    }
}
