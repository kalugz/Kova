import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Wayland
import Quickshell.Hyprland
import "../services"

// Instant Liquid Glass Alt+Tab MRU Window Switcher (hold Alt + tap Tab, release Alt to switch!)
PanelWindow {
    id: altWin

    WlrLayershell.namespace: "quickshell-glass-alttab"
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.keyboardFocus: WlrKeyboardFocus.Exclusive
    exclusionMode: ExclusionMode.Ignore

    readonly property var mruWindows: {
        const raw = Hyprland.toplevels ? Hyprland.toplevels.values : [];
        const out = [];
        for (let i = 0; i < raw.length; i++) {
            const t = raw[i];
            if (!t) continue;
            const ipc = t.lastIpcObject || {};
            if (ipc.hidden) continue;
            const wsId = t.workspace ? t.workspace.id : (ipc.workspace ? ipc.workspace.id : 0);
            const appClass = ipc.class || (t.wayland ? t.wayland.appId : "") || "";
            const title = t.title || (t.wayland ? t.wayland.title : "") || appClass || "Window";
            const hist = (ipc.focusHistoryID !== undefined && ipc.focusHistoryID !== null) ? Number(ipc.focusHistoryID) : 999;
            out.push({
                toplevel: t,
                wayland: t.wayland,
                wsId: wsId,
                appClass: appClass,
                title: title,
                focusHistoryID: hist,
                address: t.address || ""
            });
        }
        out.sort((a, b) => a.focusHistoryID - b.focusHistoryID);
        return out;
    }

    readonly property int winCount: mruWindows.length
    readonly property int currentIdx: winCount > 0
        ? (((ShellState.altTabSelected % winCount) + winCount) % winCount)
        : 0

    readonly property real cardWidth: Math.min(1080, Math.max(320, winCount * 194 + 36))
    readonly property real cardHeight: 222

    implicitWidth: cardWidth + 24
    implicitHeight: cardHeight + 24
    color: "transparent"

    readonly property real winScreenX: Math.round(((screen ? screen.width : 1920) - altWin.width) / 2)
    readonly property real winScreenY: Math.round(((screen ? screen.height : 1080) - altWin.height) / 2)

    property bool entered: false
    Component.onCompleted: {
        if (winCount === 0) {
            ShellState.altTabOpen = false;
            return;
        }
        Qt.callLater(() => {
            entered = true;
            if (stripList) stripList.positionViewAtIndex(currentIdx, ListView.Contain);
        });
    }

    onCurrentIdxChanged: {
        if (stripList && winCount > 0) {
            stripList.positionViewAtIndex(currentIdx, ListView.Contain);
        }
    }

    function resolveIcon(appClass) {
        if (!appClass) return "";
        const entry = DesktopEntries.heuristicLookup(appClass);
        if (entry && entry.icon) {
            const p = Quickshell.iconPath(entry.icon, true);
            if (p && p.length > 0) return p;
        }
        return Quickshell.iconPath(appClass.toLowerCase(), true) || "";
    }

    function activateItem(item) {
        ShellState.altTabOpen = false;
        if (!item) return;
        if (item.wsId > 0) {
            Hyprland.dispatch("hl.dsp.focus({ workspace = " + item.wsId + " })");
        }
        if (item.wayland) {
            item.wayland.activate();
        }
    }

    function commitSelected() {
        if (winCount > 0 && currentIdx >= 0 && currentIdx < winCount) {
            activateItem(mruWindows[currentIdx]);
        } else {
            ShellState.altTabOpen = false;
        }
    }

    Connections {
        target: ShellState
        function onAltTabCommitRequested() {
            altWin.commitSelected();
        }
    }

    // Wallpaper-only cropped backdrop (keeps live ScreencopyView thumbnails crisp & zero double-capture!)
    VitrumBackdrop {
        id: altBackdrop
        screen: altWin.screen
        active: true
        captureWindows: false
        regionX: Math.max(0, altWin.winScreenX - 44)
        regionY: Math.max(0, altWin.winScreenY - 44)
        regionW: altWin.width + 88
        regionH: altWin.height + 88
    }

    FocusScope {
        anchors.fill: parent
        focus: true

        Keys.onEscapePressed: ShellState.altTabOpen = false
        Keys.onReturnPressed: altWin.commitSelected()
        Keys.onEnterPressed: altWin.commitSelected()
        Keys.onLeftPressed: ShellState.altTabPrev()
        Keys.onRightPressed: ShellState.altTabNext()
        Keys.onTabPressed: event => {
            if (event.modifiers & Qt.ShiftModifier) ShellState.altTabPrev();
            else ShellState.altTabNext();
            event.accepted = true;
        }
        Keys.onBacktabPressed: event => {
            ShellState.altTabPrev();
            event.accepted = true;
        }
        Keys.onReleased: event => {
            if (event.key === Qt.Key_Alt || event.key === Qt.Key_AltGr) {
                altWin.commitSelected();
                event.accepted = true;
            }
        }

        GlassPill {
            backdrop: altBackdrop
            screenX: altWin.winScreenX + x
            screenY: altWin.winScreenY + y
            dropShadow: true
            shadowPad: 12
            refractTintAlpha: Theme.isDark ? 0.28 : 0.36
            anchors.centerIn: parent
            width: altWin.cardWidth
            height: altWin.cardHeight
            cornerRadius: 28

            opacity: altWin.entered ? 1.0 : 0.0
            scale: altWin.entered ? 1.0 : 0.92
            Behavior on opacity { NumberAnimation { duration: ShellState.animMs(130); easing.type: Easing.OutCubic } }
            Behavior on scale { NumberAnimation { duration: ShellState.animMs(200); easing.type: Easing.OutBack; easing.overshoot: 0.6 } }

            ColumnLayout {
                anchors.fill: parent
                anchors.leftMargin: 16
                anchors.rightMargin: 16
                anchors.topMargin: 14
                anchors.bottomMargin: 12
                spacing: 8

                ListView {
                    id: stripList
                    Layout.fillWidth: true
                    Layout.fillHeight: true
                    orientation: ListView.Horizontal
                    spacing: 10
                    clip: true
                    boundsBehavior: Flickable.StopAtBounds
                    model: altWin.mruWindows

                    delegate: Item {
                        id: tile
                        required property var modelData
                        required property int index
                        readonly property bool isSel: index === altWin.currentIdx
                        readonly property string iconSrc: altWin.resolveIcon(modelData.appClass)

                        width: 184
                        height: stripList.height

                        Rectangle {
                            anchors.fill: parent
                            radius: 18
                            color: tile.isSel
                                ? Qt.rgba(Theme.primaryContainer.r, Theme.primaryContainer.g, Theme.primaryContainer.b, Theme.isDark ? 0.42 : 0.65)
                                : Qt.rgba(Theme.surfaceContainerHigh.r, Theme.surfaceContainerHigh.g, Theme.surfaceContainerHigh.b, Theme.isDark ? 0.24 : 0.36)
                            border.width: tile.isSel ? 2 : 1
                            border.color: tile.isSel ? Theme.primary : Qt.rgba(1, 1, 1, Theme.isDark ? 0.14 : 0.35)
                            scale: tile.isSel ? 1.0 : 0.96
                            Behavior on scale { NumberAnimation { duration: ShellState.animMs(140); easing.type: Easing.OutCubic } }
                            Behavior on border.color { ColorAnimation { duration: 120 } }

                            ColumnLayout {
                                anchors.fill: parent
                                anchors.margins: 8
                                spacing: 7

                                // Live ScreencopyView thumbnail preview
                                Rectangle {
                                    Layout.fillWidth: true
                                    Layout.fillHeight: true
                                    radius: 12
                                    clip: true
                                    color: Qt.rgba(Theme.surface.r, Theme.surface.g, Theme.surface.b, 0.55)

                                    ScreencopyView {
                                        id: scThumb
                                        anchors.fill: parent
                                        captureSource: tile.modelData.wayland
                                        live: true
                                        visible: hasContent
                                    }

                                    // Crisp icon fallback while frame loads
                                    Image {
                                        visible: !scThumb.hasContent && tile.iconSrc.length > 0
                                        anchors.centerIn: parent
                                        width: 44; height: 44
                                        source: tile.iconSrc
                                        fillMode: Image.PreserveAspectFit
                                        asynchronous: true
                                    }

                                    // Workspace badge
                                    Rectangle {
                                        anchors.top: parent.top
                                        anchors.right: parent.right
                                        anchors.margins: 6
                                        implicitWidth: wsBadgeTxt.implicitWidth + 10
                                        implicitHeight: 18
                                        radius: 9
                                        color: Qt.rgba(Theme.surface.r, Theme.surface.g, Theme.surface.b, 0.78)
                                        Text {
                                            id: wsBadgeTxt
                                            anchors.centerIn: parent
                                            text: tile.modelData.wsId < 0 ? "S" : ("WS " + tile.modelData.wsId)
                                            font.family: Theme.fontMono
                                            font.pixelSize: 9
                                            font.bold: true
                                            color: Theme.primary
                                        }
                                    }
                                }

                                // App icon + window title
                                RowLayout {
                                    Layout.fillWidth: true
                                    spacing: 6

                                    Image {
                                        visible: tile.iconSrc.length > 0
                                        Layout.preferredWidth: 16
                                        Layout.preferredHeight: 16
                                        source: tile.iconSrc
                                        fillMode: Image.PreserveAspectFit
                                        asynchronous: true
                                    }

                                    Text {
                                        text: tile.modelData.title
                                        font.family: Theme.fontUi
                                        font.pixelSize: 11
                                        font.weight: tile.isSel ? Font.DemiBold : Font.Normal
                                        color: tile.isSel ? Theme.fgPrimaryContainer : Theme.fgSurface
                                        Layout.fillWidth: true
                                        elide: Text.ElideRight
                                    }
                                }
                            }

                            MouseArea {
                                anchors.fill: parent
                                hoverEnabled: true
                                cursorShape: Qt.PointingHandCursor
                                onEntered: ShellState.altTabSelected = tile.index
                                onClicked: altWin.activateItem(tile.modelData)
                            }
                        }
                    }
                }

                // Active selection title bar + hint
                RowLayout {
                    Layout.fillWidth: true
                    spacing: 10

                    Text {
                        readonly property var cur: (altWin.winCount > 0 && altWin.mruWindows[altWin.currentIdx]) ? altWin.mruWindows[altWin.currentIdx] : null
                        text: cur ? (cur.appClass + " — " + cur.title) : ""
                        font.family: Theme.fontUi
                        font.pixelSize: 11
                        font.weight: Font.Medium
                        color: Theme.fgSurface
                        Layout.fillWidth: true
                        elide: Text.ElideRight
                    }

                    Text {
                        text: I18n.t("altTabHint")
                        font.family: Theme.fontMono
                        font.pixelSize: 10
                        color: Theme.fgSurfaceVariant
                    }
                }
            }
        }
    }
}
