import QtQuick
import Quickshell
import Quickshell.Wayland
import "../services"

// Lightweight invisible desktop surface (WlrLayer.Bottom, sits behind all windows & desktop widgets).
// Right-click opens Vitrum's Liquid Glass Desktop Context Menu at exact cursor coordinates;
// Left-click dismisses open shell popups. 0% idle GPU & negligible memory.
PanelWindow {
    id: catcher

    WlrLayershell.namespace: "quickshell-desktop-catcher"
    WlrLayershell.layer: WlrLayer.Bottom
    WlrLayershell.keyboardFocus: WlrKeyboardFocus.None
    exclusionMode: ExclusionMode.Ignore

    anchors {
        top: true
        bottom: true
        left: true
        right: true
    }

    color: "transparent"

    MouseArea {
        anchors.fill: parent
        acceptedButtons: Qt.LeftButton | Qt.RightButton
        onClicked: mouse => {
            if (mouse.button === Qt.RightButton) {
                ShellState.openDesktopMenu(catcher.screen ? catcher.screen.name : "", mouse.x, mouse.y);
            } else {
                if (ShellState.desktopMenuOpen || ShellState.controlCenterOpen || ShellState.mediaPopupOpen || ShellState.audioPopupOpen || ShellState.sysMonOpen) {
                    ShellState.closeAll();
                }
            }
        }
    }
}
