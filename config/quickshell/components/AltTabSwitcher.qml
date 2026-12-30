import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Wayland
import Quickshell.Hyprland
import "../services"

// Kova Instant Alt+Tab MRU Window Switcher (hold Alt + tap Tab, release Alt to switch)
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

    implicitWidth: cardWidth + 16
    implicitHeight: cardHeight + 16
    color: "transparent"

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

        Rectangle {
            anchors.centerIn: parent
            width: altWin.cardWidth
            height: altWin.cardHeight
            radius: Theme.rXl
            color: Theme.panelBg

            opacity: altWin.entered ? 1.0 : 0.0
            scale: altWin.entered ? 1.0 : 0.95
            Behavior on opacity { NumberAnimation { duration: ShellState.animMs(115); easing.type: Easing.OutCubic } }
            Behavior on scale { NumberAnimation { duration: ShellState.animMs(160); easing.type: Easing.OutExpo } }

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
                            radius: Theme.rMd
                            color: tile.isSel ? Theme.primaryContainer : Theme.tonalLow
                            border.width: tile.isSel ? 2 : 0
                            border.color: Theme.primary
                            scale: tile.isSel ? 1.0 : 0.97
                            Behavior on scale { NumberAnimation { duration: ShellState.animMs(120); easing.type: Easing.OutCubic } }
                            Behavior on color { ColorAnimation { duration: ShellState.animMs(100) } }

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
                                        constraintSize: Qt.size(220, 150)
                                        live: true
                                        visible: hasContent
                                    }

                                    // Crisp icon fallback while frame loads
                                    Image {
                                        visible: !scThumb.hasContent && tile.iconSrc.length > 0
                                        anchors.centerIn: parent
                                        width: 44; height: 44
                                        source: tile.iconSrc
                                        sourceSize.width: 64
                                        sourceSize.height: 64
                                        fillMode: Image.PreserveAspectFit
                                        asynchronous: true
                                        cache: false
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
                                        sourceSize.width: 24
                                        sourceSize.height: 24
                                        fillMode: Image.PreserveAspectFit
                                        asynchronous: true
                                        cache: false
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
