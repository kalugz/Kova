import QtQuick
import QtQuick.Layouts

// Example Kova Custom Desktop Widget Plugin
// Copy this folder to ~/.config/kova/widgets/hello-kova/ and enable it in Studio Canvas (SUPER + Alt + W).
// Kova injects a reactive `kova` context object containing:
//   - kova.theme       (live Matugen / Material 3 colors, fonts, radii)
//   - kova.compositor  (name, activeWorkspaceId, activeWindowTitle, activeWindowClass, focusWorkspace(), dispatch())
//   - kova.manifest    (parsed manifest.json metadata)
//   - kova.editMode    (true while Studio Canvas is open)
Item {
    id: widgetRoot

    property var kova: null

    readonly property var th: (kova && kova.theme) ? kova.theme : null
    readonly property var wm: (kova && kova.compositor) ? kova.compositor : null

    implicitWidth: 288
    implicitHeight: 124

    ColumnLayout {
        anchors.fill: parent
        anchors.margins: 14
        spacing: 8

        RowLayout {
            Layout.fillWidth: true
            spacing: 10

            Rectangle {
                implicitWidth: 32
                implicitHeight: 32
                radius: 10
                color: th ? th.primaryContainer : "#284777"

                Text {
                    anchors.centerIn: parent
                    text: "󰅶"
                    font.family: th ? th.fontIcon : "JetBrainsMono Nerd Font"
                    font.pixelSize: 16
                    color: th ? th.fgPrimaryContainer : "#d6e3ff"
                }
            }

            ColumnLayout {
                Layout.fillWidth: true
                spacing: 1

                Text {
                    text: "Hello, Kova!"
                    font.family: th ? th.fontUi : "Inter"
                    font.pixelSize: 14
                    font.bold: true
                    color: th ? th.fgSurface : "#e2e2e9"
                }

                Text {
                    text: wm ? ((wm.name || "wayland").toUpperCase() + "  ·  WS " + wm.activeWorkspaceId) : "Custom QML Widget"
                    font.family: th ? th.fontMono : "JetBrainsMono Nerd Font"
                    font.pixelSize: 10
                    font.bold: true
                    color: th ? th.primary : "#aac7ff"
                }
            }

            Rectangle {
                implicitWidth: wsBtnLbl.implicitWidth + 12
                implicitHeight: 22
                radius: 8
                color: th ? th.tonalHigh : "#282a2f"

                Text {
                    id: wsBtnLbl
                    anchors.centerIn: parent
                    text: "v" + ((kova && kova.manifest && kova.manifest.version) ? kova.manifest.version : "1.0.0")
                    font.family: th ? th.fontMono : "JetBrainsMono Nerd Font"
                    font.pixelSize: 9
                    color: th ? th.fgSurfaceVariant : "#c4c6d0"
                }
            }
        }

        Rectangle {
            Layout.fillWidth: true
            implicitHeight: 1
            color: th ? th.hairline : "#33ffffff"
        }

        Text {
            Layout.fillWidth: true
            text: (wm && wm.activeWindowTitle && wm.activeWindowTitle.length > 0)
                ? wm.activeWindowTitle
                : "Edit ~/.config/kova/widgets/hello-kova/Widget.qml"
            font.family: th ? th.fontUi : "Inter"
            font.pixelSize: 11
            color: th ? th.fgSurfaceVariant : "#c4c6d0"
            elide: Text.ElideRight
        }
    }
}
