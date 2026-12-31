import QtQuick
import QtQuick.Layouts
import Quickshell
import "../services"

// Kova Studio Canvas — Lazy-Loaded Interactive Live Dock Stage (0 MB idle RAM)
// Renders the real wallpaper + live scaled Dock with cosine-wave hover zoom & direct reorder arrows.
Item {
    id: dpStage
    anchors.fill: parent
    clip: true

    readonly property real scale1080: Math.max(0.42, height / 1080.0)
    readonly property int iconBox: Math.max(28, Math.round(Math.max(34, Math.min(54, ShellState.dockIconSize)) * Math.min(1.0, scale1080 * 1.15)))
    readonly property int tileRad: Theme.cornerProfile === "sharp" ? Theme.rSm : Math.round(iconBox * 0.30)
    readonly property bool isSculpted: {
        const st = ShellState.dockStyle || "auto";
        if (st === "sculpted") return true;
        if (st === "floating") return false;
        return ShellState.barStyle === "crown" || ShellState.barStyle === "attached" || ShellState.barStyle === "island";
    }

    property real hoverRowX: -9999

    function resolveIcon(iconKey, matchStr) {
        if (iconKey) {
            const p = Quickshell.iconPath(iconKey, true);
            if (p && p.length > 0) return p;
        }
        if (matchStr) {
            const de = DesktopEntries.heuristicLookup(matchStr);
            if (de && de.icon) {
                const p2 = Quickshell.iconPath(de.icon, true);
                if (p2 && p2.length > 0) return p2;
            }
        }
        return "";
    }

    function waveFor(item) {
        if (!item || hoverRowX < -1000) return 0.0;
        const cx = item.x + item.width * 0.5;
        const d = Math.abs(hoverRowX - cx);
        const rad = iconBox * 2.3;
        return d < rad ? (0.5 * (1.0 + Math.cos(Math.PI * d / rad))) : 0.0;
    }

    // Real user wallpaper backdrop (bounded 1280x720, cache: false — freed on close)
    Rectangle { anchors.fill: parent; color: Theme.surfaceContainerLowest }

    Image {
        anchors.fill: parent
        source: ShellState.currentWallpaper ? ("file://" + encodeURI(ShellState.currentWallpaper)) : ""
        fillMode: Image.PreserveAspectCrop
        asynchronous: true
        cache: false
        sourceSize.width: 1280
        sourceSize.height: 720
    }

    // Soft bottom contrast vignette so Dock silhouette pops cleanly
    Rectangle {
        anchors.fill: parent
        gradient: Gradient {
            GradientStop { position: 0.0; color: Qt.rgba(0, 0, 0, 0.14) }
            GradientStop { position: 0.65; color: "transparent" }
            GradientStop { position: 1.0; color: Qt.rgba(0, 0, 0, 0.36) }
        }
    }

    // Subtle miniature Bar context pill at top
    Rectangle {
        visible: ShellState.barPosition === "top"
        anchors.top: parent.top
        anchors.horizontalCenter: parent.horizontalCenter
        anchors.topMargin: ShellState.barStyle === "attached" || ShellState.barStyle === "crown" ? 0 : 8
        width: ShellState.barStyle === "island" ? Math.round(parent.width * 0.30) : (ShellState.barStyle === "attached" || ShellState.barStyle === "crown" ? parent.width : parent.width - 20)
        height: 22
        radius: ShellState.barStyle === "attached" || ShellState.barStyle === "crown" ? 0 : 11
        color: Theme.panelBg
        opacity: 0.78
    }

    // Live Mode Status Pill above the Dock
    Rectangle {
        anchors.horizontalCenter: parent.horizontalCenter
        anchors.bottom: dockShell.top
        anchors.bottomMargin: 24
        implicitWidth: dockMetaRow.implicitWidth + 22
        implicitHeight: 28
        radius: 14
        color: Theme.panelBg
        border.width: 1
        border.color: Qt.rgba(Theme.primary.r, Theme.primary.g, Theme.primary.b, 0.34)

        RowLayout {
            id: dockMetaRow
            anchors.centerIn: parent
            spacing: 8
            Text { text: "󱂬"; font.family: Theme.fontIcon; font.pixelSize: 13; color: Theme.primary }
            Text {
                text: (ShellState.dockMode || "auto").toUpperCase()
                    + "  ·  " + (dpStage.isSculpted ? I18n.t("barStyleCrown") : I18n.t("barStyleFloating"))
                    + "  ·  " + ShellState.dockIconSize + " px"
                font.family: Theme.fontMono
                font.pixelSize: 10
                font.bold: true
                color: Theme.fgSurface
            }
        }
    }

    // Interactive Live Dock Preview Capsule
    Rectangle {
        id: dockShell
        anchors.horizontalCenter: parent.horizontalCenter
        anchors.bottom: parent.bottom
        anchors.bottomMargin: dpStage.isSculpted ? 0 : 14
        implicitWidth: Math.min(parent.width - 28, dockItemsRow.implicitWidth + 24)
        implicitHeight: dpStage.iconBox + (dpStage.isSculpted ? 18 : 20)
        radius: dpStage.isSculpted ? 22 : Math.round(implicitHeight * 0.44)
        color: Theme.panelBg
        border.width: 1
        border.color: Qt.rgba(Theme.fgSurface.r, Theme.fgSurface.g, Theme.fgSurface.b, 0.16)

        // Flat bottom edge when sculpted
        Rectangle {
            visible: dpStage.isSculpted
            anchors.left: parent.left; anchors.right: parent.right; anchors.bottom: parent.bottom
            height: 16
            color: parent.color
        }

        MouseArea {
            anchors.fill: parent
            hoverEnabled: true
            acceptedButtons: Qt.NoButton
            onPositionChanged: mouse => {
                const pt = mapToItem(dockItemsRow, mouse.x, mouse.y);
                dpStage.hoverRowX = pt.x;
            }
            onExited: dpStage.hoverRowX = -9999
        }

        Row {
            id: dockItemsRow
            anchors.centerIn: parent
            spacing: 8

            // Pinned App Tiles
            Repeater {
                model: ShellState.dockApps

                Item {
                    id: appSlot
                    required property var modelData
                    required property int index
                    readonly property real w: dpStage.waveFor(appSlot)
                    readonly property real sc: 1.0 + w * 0.24
                    width: dpStage.iconBox
                    height: dpStage.iconBox

                    Rectangle {
                        anchors.centerIn: parent
                        anchors.verticalCenterOffset: -appSlot.w * 8
                        width: dpStage.iconBox
                        height: dpStage.iconBox
                        radius: dpStage.tileRad
                        color: appM.containsMouse ? Theme.primaryContainer : Theme.tonalMid
                        scale: appSlot.sc
                        Behavior on scale { NumberAnimation { duration: 110; easing.type: Easing.OutCubic } }
                        Behavior on anchors.verticalCenterOffset { NumberAnimation { duration: 110; easing.type: Easing.OutCubic } }

                        Image {
                            id: dIconImg
                            anchors.centerIn: parent
                            width: Math.round(dpStage.iconBox * 0.68)
                            height: Math.round(dpStage.iconBox * 0.68)
                            source: dpStage.resolveIcon(appSlot.modelData.icon, appSlot.modelData.match)
                            sourceSize.width: 96
                            sourceSize.height: 96
                            asynchronous: true
                            visible: status === Image.Ready
                        }

                        Text {
                            anchors.centerIn: parent
                            visible: dIconImg.status !== Image.Ready
                            text: appSlot.modelData.fallback || (appSlot.modelData.name ? appSlot.modelData.name.slice(0, 1).toUpperCase() : "?")
                            font.family: Theme.fontUi
                            font.pixelSize: Math.round(dpStage.iconBox * 0.42)
                            font.bold: true
                            color: Theme.primary
                        }

                        MouseArea {
                            id: appM
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onPositionChanged: mouse => {
                                const pt = mapToItem(dockItemsRow, mouse.x, mouse.y);
                                dpStage.hoverRowX = pt.x;
                            }
                            onClicked: {
                                // Click cycles app one spot right (or use inspector arrows for exact left/right)
                                if (ShellState.dockApps.length > 1) {
                                    ShellState.pushDesktopUndo();
                                    const dir = (appSlot.index === ShellState.dockApps.length - 1) ? -1 : 1;
                                    ShellState.moveDockApp(appSlot.index, dir);
                                }
                            }
                        }
                    }

                    // Active dot indicator preview
                    Rectangle {
                        visible: appSlot.index < 2
                        anchors.horizontalCenter: parent.horizontalCenter
                        anchors.bottom: parent.bottom
                        anchors.bottomMargin: -5
                        width: appSlot.index === 0 ? 12 : 4
                        height: 3
                        radius: 1.5
                        color: appSlot.index === 0 ? Theme.primary : Theme.fgSurfaceVariant
                    }
                }
            }

            // Divider + Utilities Cluster (when dockShowUtilities === true)
            Rectangle {
                visible: ShellState.dockShowUtilities
                anchors.verticalCenter: parent.verticalCenter
                width: 1
                height: Math.round(dpStage.iconBox * 0.56)
                color: Qt.rgba(Theme.fgSurface.r, Theme.fgSurface.g, Theme.fgSurface.b, 0.22)
            }

            Repeater {
                model: ShellState.dockShowUtilities ? ["󰀻", "󰸉", "󰒓"] : []
                Rectangle {
                    required property string modelData
                    anchors.verticalCenter: parent.verticalCenter
                    width: Math.round(dpStage.iconBox * 0.88)
                    height: Math.round(dpStage.iconBox * 0.88)
                    radius: dpStage.tileRad
                    color: Theme.tonalMid
                    Text {
                        anchors.centerIn: parent
                        text: parent.modelData
                        font.family: Theme.fontIcon
                        font.pixelSize: Math.round(dpStage.iconBox * 0.44)
                        color: Theme.primary
                    }
                }
            }
        }
    }
}
