import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Wayland
import "../services"

// Lazy-loaded Snell-Refracted Liquid Glass Desktop Right-Click Context Menu (0% idle GPU when closed!)
PanelWindow {
    id: ctxWin

    WlrLayershell.namespace: "quickshell-glass-desktop-menu"
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.keyboardFocus: WlrKeyboardFocus.OnDemand
    exclusionMode: ExclusionMode.Ignore

    anchors {
        top: true
        bottom: true
        left: true
        right: true
    }

    color: "transparent"

    property bool entered: false
    Component.onCompleted: Qt.callLater(() => { entered = true; })

    readonly property real screenW: screen ? screen.width : 1920
    readonly property real screenH: screen ? screen.height : 1080
    readonly property real menuW: 256
    readonly property real menuH: menuCol.implicitHeight + 20

    // Clamp menu safely inside monitor bounds (clearing top/bottom bar & dock)
    readonly property real clampedX: Math.max(14, Math.min(screenW - menuW - 14, ShellState.desktopMenuX))
    readonly property real clampedY: Math.max(
        ShellState.barPosition === "top" ? (ShellState.barHeight + 18) : 14,
        Math.min(screenH - menuH - 18, ShellState.desktopMenuY)
    )

    // Cropped backdrop centered tightly around the popup menu
    VitrumBackdrop {
        id: ctxBackdrop
        screen: ctxWin.screen
        active: true
        captureWindows: true
        refreshMs: 500
        regionX: Math.max(0, ctxWin.clampedX - 44)
        regionY: Math.max(0, ctxWin.clampedY - 44)
        regionW: ctxWin.menuW + 88
        regionH: ctxWin.menuH + 88
    }

    readonly property var menuItems: [
        { id: "wallpaper", icon: "󰸉", label: I18n.t("ctxWallpaper"), hint: "Super+W", danger: false },
        { id: "widgets",   icon: "󰇘", label: ShellState.desktopEditMode ? I18n.t("ctxDoneWidgets") : I18n.t("ctxEditWidgets"), hint: "", danger: false },
        { id: "terminal",  icon: "󰆍", label: I18n.t("ctxTerminal"),  hint: "Super+Q", danger: false },
        { id: "capture",   icon: "󰄀", label: I18n.t("ctxCapture"),   hint: "Print",   danger: false },
        { id: "notes",     icon: "󰠮", label: I18n.t("ctxNotes"),     hint: "Super+G", danger: false },
        { id: "sep1" },
        { id: "glass",     icon: ShellState.glassMode === "solid" ? "󰆢" : (ShellState.glassMode === "frosted" ? "󰂵" : "󰖨"), label: ShellState.glassMode === "solid" ? I18n.t("glassPrism") : (ShellState.glassMode === "frosted" ? I18n.t("glassSolid") : I18n.t("glassSilk")), hint: "Super+F2", danger: false },
        { id: "theme",     icon: ShellState.mode === "dark" ? "󰖨" : "󰖔", label: ShellState.mode === "dark" ? I18n.t("lightMode") : I18n.t("darkMode"), hint: "Super+Shift+T", danger: false },
        { id: "settings",  icon: "󰒓", label: I18n.t("settingsTitle"), hint: "Super+,", danger: false },
        { id: "about",     icon: "󰋼", label: I18n.t("aboutTitle"),    hint: "Super+I", danger: false },
        { id: "sep2" },
        { id: "lock",      icon: "󰌾", label: I18n.t("lock"),          hint: "Super+L", danger: true }
    ]

    function trigger(actionId) {
        ShellState.closeDesktopMenu();
        switch (actionId) {
            case "wallpaper": ShellState.toggleWallpaperPicker(); break;
            case "widgets":
                if (!ShellState.wClock && !ShellState.wWeather && !ShellState.wStats && !ShellState.wMedia && !ShellState.wCalendar && !ShellState.wFocus && !ShellState.wNotes && !ShellState.wQuickLaunch) {
                    ShellState.setSetting("showDesktopWidgets", true);
                    ShellState.setSetting("wClock", true);
                    ShellState.setSetting("wWeather", true);
                    ShellState.desktopEditMode = true;
                } else {
                    ShellState.desktopEditMode = !ShellState.desktopEditMode;
                }
                break;
            case "terminal":  Quickshell.execDetached(["kitty"]); break;
            case "capture":   ShellState.toggleCaptureHub(); break;
            case "notes":     ShellState.toggleNotes(); break;
            case "glass":     ShellState.toggleLiquidGlass(); break;
            case "theme":     ShellState.toggleMode(); break;
            case "settings":  ShellState.toggleSettings(0); break;
            case "about":     ShellState.toggleAbout(); break;
            case "lock":      ShellState.lockScreen(); break;
        }
    }

    FocusScope {
        anchors.fill: parent
        focus: true
        Keys.onEscapePressed: ShellState.closeDesktopMenu()

        // Click anywhere outside the menu to dismiss (or right-click elsewhere to reposition!)
        MouseArea {
            anchors.fill: parent
            acceptedButtons: Qt.LeftButton | Qt.RightButton
            onClicked: mouse => {
                if (mouse.button === Qt.RightButton) {
                    ShellState.desktopMenuX = mouse.x;
                    ShellState.desktopMenuY = mouse.y;
                } else {
                    ShellState.closeDesktopMenu();
                }
            }
        }

        GlassPill {
            id: menuCard
            backdrop: ctxBackdrop
            screenX: ctxWin.clampedX
            screenY: ctxWin.clampedY
            dropShadow: true
            shadowPad: 12
            refractTintAlpha: Theme.isDark ? 0.26 : 0.34

            x: ctxWin.clampedX
            y: ctxWin.clampedY
            width: ctxWin.menuW
            height: ctxWin.menuH
            cornerRadius: 22

            transformOrigin: Item.TopLeft
            opacity: ctxWin.entered ? 1.0 : 0.0
            scale: ctxWin.entered ? 1.0 : 0.90

            Behavior on opacity { NumberAnimation { duration: ShellState.animMs(140); easing.type: Easing.OutCubic } }
            Behavior on scale { NumberAnimation { duration: ShellState.animMs(210); easing.type: Easing.OutBack; easing.overshoot: 0.7 } }
            Behavior on x { NumberAnimation { duration: ShellState.animMs(130); easing.type: Easing.OutCubic } }
            Behavior on y { NumberAnimation { duration: ShellState.animMs(130); easing.type: Easing.OutCubic } }

            ColumnLayout {
                id: menuCol
                anchors.left: parent.left
                anchors.right: parent.right
                anchors.top: parent.top
                anchors.margins: 10
                spacing: 2

                Repeater {
                    model: ctxWin.menuItems

                    delegate: Item {
                        id: rowWrap
                        required property var modelData
                        readonly property bool isSep: String(modelData.id || "").startsWith("sep")

                        Layout.fillWidth: true
                        implicitHeight: isSep ? 9 : 34

                        Rectangle {
                            visible: rowWrap.isSep
                            anchors.verticalCenter: parent.verticalCenter
                            anchors.left: parent.left
                            anchors.right: parent.right
                            anchors.leftMargin: 8
                            anchors.rightMargin: 8
                            height: 1
                            color: Theme.glassBorder
                            opacity: 0.45
                        }

                        Rectangle {
                            visible: !rowWrap.isSep
                            anchors.fill: parent
                            radius: 12
                            color: itemMouse.containsMouse
                                ? (rowWrap.modelData.danger
                                    ? Qt.rgba(Theme.errorColor.r, Theme.errorColor.g, Theme.errorColor.b, 0.22)
                                    : Qt.rgba(Theme.primaryContainer.r, Theme.primaryContainer.g, Theme.primaryContainer.b, 0.65))
                                : "transparent"
                            Behavior on color { ColorAnimation { duration: 110 } }

                            RowLayout {
                                anchors.fill: parent
                                anchors.leftMargin: 10
                                anchors.rightMargin: 10
                                spacing: 10

                                Text {
                                    text: rowWrap.modelData.icon || ""
                                    font.family: Theme.fontIcon
                                    font.pixelSize: 15
                                    color: rowWrap.modelData.danger
                                        ? Theme.errorColor
                                        : (itemMouse.containsMouse ? Theme.fgPrimaryContainer : Theme.primary)
                                }

                                Text {
                                    text: rowWrap.modelData.label || ""
                                    font.family: Theme.fontUi
                                    font.pixelSize: 12
                                    font.weight: itemMouse.containsMouse ? Font.DemiBold : Font.Normal
                                    color: rowWrap.modelData.danger
                                        ? Theme.errorColor
                                        : (itemMouse.containsMouse ? Theme.fgPrimaryContainer : Theme.fgSurface)
                                    Layout.fillWidth: true
                                    elide: Text.ElideRight
                                }

                                Text {
                                    visible: (rowWrap.modelData.hint || "").length > 0
                                    text: rowWrap.modelData.hint || ""
                                    font.family: Theme.fontMono
                                    font.pixelSize: 9
                                    color: itemMouse.containsMouse ? Theme.fgPrimaryContainer : Theme.fgSurfaceVariant
                                    opacity: 0.72
                                }
                            }

                            MouseArea {
                                id: itemMouse
                                anchors.fill: parent
                                hoverEnabled: true
                                cursorShape: Qt.PointingHandCursor
                                onClicked: ctxWin.trigger(rowWrap.modelData.id)
                            }
                        }
                    }
                }
            }
        }
    }
}
