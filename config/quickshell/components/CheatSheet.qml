import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Wayland
import "../services"

PanelWindow {
    id: sheetWin

    // Centered keybindings cheat sheet in Liquid Glass style (with search and dim_around)
    WlrLayershell.namespace: "quickshell-glass-cheatsheet"
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.keyboardFocus: WlrKeyboardFocus.Exclusive
    exclusionMode: ExclusionMode.Ignore

    implicitWidth: 820
    implicitHeight: 560
    color: "transparent"

    readonly property real winScreenX: Math.round(((screen ? screen.width : 1920) - sheetWin.width) / 2)
    readonly property real winScreenY: Math.round(((screen ? screen.height : 1080) - sheetWin.height) / 2)

    VitrumBackdrop {
        id: sheetBackdrop
        screen: sheetWin.screen
        active: true
        captureWindows: true
        refreshMs: 500
        regionX: sheetWin.winScreenX - 44
        regionY: sheetWin.winScreenY - 44
        regionW: sheetWin.width + 88
        regionH: sheetWin.height + 88
    }

    property string query: ""
    property bool entered: false

    Component.onCompleted: {
        Qt.callLater(() => { entered = true; });
    }

    readonly property var sections: [
        {
            title: I18n.t("secShell"),
            icon: ShellState.distroIcon,
            items: [
                { keys: ["SUPER", "R"],            desc: I18n.t("kbLauncher") },
                { keys: ["SUPER", "Space"],        desc: I18n.t("kbControl") },
                { keys: ["SUPER", "A"],            desc: I18n.t("kbIsland") },
                { keys: ["SUPER", "W"],            desc: I18n.t("kbWall") },
                { keys: ["SUPER", "G"],            desc: I18n.t("kbNotes") },
                { keys: ["Print"],                 desc: I18n.t("kbCapture") },
                { keys: ["SUPER", "Shift", "N"],   desc: I18n.t("kbNotif") },
                { keys: ["SUPER", "Shift", "V"],   desc: I18n.t("kbClip") },
                { keys: ["SUPER", "."],            desc: I18n.t("kbEmoji") },
                { keys: ["SUPER", "O"],            desc: I18n.t("kbPomodoro") },
                { keys: ["SUPER", "Esc"],          desc: I18n.t("kbPower") },
                { keys: ["SUPER", "Tab"],          desc: I18n.t("kbOverview") },
                { keys: ["ALT", "Tab"],            desc: I18n.t("kbAltTab") },
                { keys: ["SUPER", ","],            desc: I18n.t("kbSettings") },
                { keys: ["SUPER", "Shift", "W"],   desc: I18n.t("kbWelcome") },
                { keys: ["SUPER", "I"],            desc: I18n.t("kbAbout") },
                { keys: ["SUPER", "/"],            desc: I18n.t("kbSheet") }
            ]
        },
        {
            title: I18n.t("secLook"),
            icon: "󰂵",
            items: [
                { keys: ["SUPER", "F1"],           desc: I18n.t("kbGame") },
                { keys: ["SUPER", "F2"],           desc: I18n.t("kbGlass") },
                { keys: ["SUPER", "Shift", "T"],   desc: I18n.t("kbThemeMode") },
                { keys: ["SUPER", "Shift", "S"],   desc: I18n.t("kbShot") },
                { keys: ["SUPER", "Shift", "R"],   desc: I18n.t("kbRec") },
                { keys: ["SUPER", "Shift", "C"],   desc: I18n.t("kbPicker") },
                { keys: ["SUPER", "L"],            desc: I18n.t("kbLock") }
            ]
        },
        {
            title: I18n.t("secApps"),
            icon: "󰆍",
            items: [
                { keys: ["SUPER", "Q"],            desc: I18n.t("kbTerm") },
                { keys: ["SUPER", "B"],            desc: I18n.t("kbBrowser") },
                { keys: ["SUPER", "N"],            desc: I18n.t("kbEditor") },
                { keys: ["Scroll", "󰕾"],           desc: I18n.t("kbVolScroll") },
                { keys: ["RMB", "󰂚"],              desc: I18n.t("kbDndClick") }
            ]
        },
        {
            title: I18n.t("secWindows"),
            icon: "󰖲",
            items: [
                { keys: ["SUPER", "C"],            desc: I18n.t("kbCloseWin") },
                { keys: ["SUPER", "V"],            desc: I18n.t("kbFloat") },
                { keys: ["SUPER", "F"],            desc: I18n.t("kbFull") },
                { keys: ["SUPER", "J"],            desc: I18n.t("kbSplit") },
                { keys: ["SUPER", "←↑↓→"],         desc: I18n.t("kbFocus") },
                { keys: ["SUPER", "1..0"],         desc: I18n.t("kbWs") },
                { keys: ["SUPER", "S"],            desc: I18n.t("kbScratch") },
                { keys: ["SUPER", "LMB / RMB"],    desc: I18n.t("kbMouseWin") }
            ]
        }
    ]

    readonly property var filteredSections: {
        const q = query.trim().toLowerCase();
        if (q.length === 0) return sections;
        const out = [];
        for (let i = 0; i < sections.length; i++) {
            const sec = sections[i];
            const matched = sec.items.filter(it =>
                it.desc.toLowerCase().includes(q) ||
                it.keys.join(" ").toLowerCase().includes(q) ||
                sec.title.toLowerCase().includes(q)
            );
            if (matched.length > 0) {
                out.push({ title: sec.title, icon: sec.icon, items: matched });
            }
        }
        return out;
    }

    GlassPill {
        backdrop: sheetBackdrop
        screenX: sheetWin.winScreenX + x
        screenY: sheetWin.winScreenY + y
        dropShadow: true
        shadowPad: 10
        refractTintAlpha: Theme.isDark ? 0.32 : 0.38
        anchors.centerIn: parent
        width: 796
        height: 540
        cornerRadius: 28

        opacity: sheetWin.entered ? 1.0 : 0.0
        scale: sheetWin.entered ? 1.0 : 0.93

        Behavior on opacity { NumberAnimation { duration: 180 } }
        Behavior on scale { NumberAnimation { duration: 280; easing.type: Easing.OutBack; easing.overshoot: 0.7 } }

        ColumnLayout {
            anchors.fill: parent
            anchors.margins: 20
            spacing: 14

            // Header + search bar
            RowLayout {
                Layout.fillWidth: true
                spacing: 12

                Text {
                    text: "󰌌"
                    font.family: Theme.fontIcon
                    font.pixelSize: 22
                    color: Theme.primary
                }

                Text {
                    text: I18n.t("cheatTitle")
                    font.family: Theme.fontUi
                    font.pixelSize: 17
                    font.weight: Font.Bold
                    color: Theme.fgSurface
                }

                Item { Layout.fillWidth: true }

                // Filter bar
                GlassPill {
                    implicitWidth: 270
                    implicitHeight: 36
                    cornerRadius: 18
                    active: searchBox.activeFocus

                    RowLayout {
                        anchors.fill: parent
                        anchors.leftMargin: 12
                        anchors.rightMargin: 12
                        spacing: 8

                        Text {
                            text: "󰍉"
                            font.family: Theme.fontIcon
                            font.pixelSize: 15
                            color: Theme.primary
                        }

                        TextInput {
                            id: searchBox
                            Layout.fillWidth: true
                            font.family: Theme.fontUi
                            font.pixelSize: 13
                            color: Theme.fgSurface
                            selectionColor: Theme.primaryContainer
                            selectedTextColor: Theme.fgPrimaryContainer
                            clip: true
                            focus: true

                            onTextChanged: sheetWin.query = text
                            Component.onCompleted: forceActiveFocus()

                            Keys.onEscapePressed: {
                                if (text.length > 0) text = "";
                                else ShellState.closeAll();
                            }

                            Text {
                                anchors.verticalCenter: parent.verticalCenter
                                text: I18n.t("searchShortcut")
                                font.family: Theme.fontUi
                                font.pixelSize: 13
                                color: Theme.fgSurfaceVariant
                                opacity: 0.7
                                visible: searchBox.text.length === 0
                            }
                        }
                    }
                }

                GlassPill {
                    implicitWidth: 36
                    implicitHeight: 36
                    cornerRadius: 18
                    interactive: true

                    Text {
                        anchors.centerIn: parent
                        text: "󰅖"
                        font.family: Theme.fontIcon
                        font.pixelSize: 14
                        color: Theme.fgSurface
                    }

                    MouseArea {
                        anchors.fill: parent
                        cursorShape: Qt.PointingHandCursor
                        onClicked: ShellState.closeAll()
                    }
                }
            }

            // 2-column category grid
            Flickable {
                Layout.fillWidth: true
                Layout.fillHeight: true
                contentWidth: width
                contentHeight: gridCol.implicitHeight
                clip: true
                boundsBehavior: Flickable.StopAtBounds

                GridLayout {
                    id: gridCol
                    width: parent.width
                    columns: 2
                    rowSpacing: 12
                    columnSpacing: 12

                    Repeater {
                        model: sheetWin.filteredSections

                        delegate: Rectangle {
                            required property var modelData
                            Layout.fillWidth: true
                            Layout.alignment: Qt.AlignTop
                            implicitHeight: secCol.implicitHeight + 24
                            radius: 20
                            color: Qt.rgba(Theme.surfaceContainerHigh.r, Theme.surfaceContainerHigh.g, Theme.surfaceContainerHigh.b, Theme.isDark ? 0.24 : 0.34)
                            border.width: 1
                            border.color: Qt.rgba(1, 1, 1, Theme.isDark ? 0.12 : 0.35)

                            ColumnLayout {
                                id: secCol
                                anchors.left: parent.left
                                anchors.right: parent.right
                                anchors.top: parent.top
                                anchors.margins: 12
                                spacing: 8

                                // Category title
                                RowLayout {
                                    Layout.fillWidth: true
                                    spacing: 8

                                    Text {
                                        text: modelData.icon
                                        font.family: Theme.fontIcon
                                        font.pixelSize: 15
                                        color: Theme.primary
                                    }

                                    Text {
                                        text: modelData.title
                                        font.family: Theme.fontUi
                                        font.pixelSize: 13
                                        font.weight: Font.Bold
                                        color: Theme.primary
                                    }
                                }

                                // Keybinding rows
                                Repeater {
                                    model: modelData.items

                                    delegate: RowLayout {
                                        required property var modelData
                                        Layout.fillWidth: true
                                        spacing: 8

                                        // Keycap pills
                                        Row {
                                            spacing: 4

                                            Repeater {
                                                model: modelData.keys

                                                delegate: Rectangle {
                                                    required property string modelData
                                                    implicitWidth: keyLbl.implicitWidth + 12
                                                    implicitHeight: 22
                                                    radius: 7
                                                    color: Qt.rgba(Theme.primaryContainer.r, Theme.primaryContainer.g, Theme.primaryContainer.b, 0.55)
                                                    border.width: 1
                                                    border.color: Qt.rgba(Theme.primary.r, Theme.primary.g, Theme.primary.b, 0.45)

                                                    Text {
                                                        id: keyLbl
                                                        anchors.centerIn: parent
                                                        text: modelData
                                                        font.family: Theme.fontMono
                                                        font.pixelSize: 10
                                                        font.bold: true
                                                        color: Theme.fgPrimaryContainer
                                                    }
                                                }
                                            }
                                        }

                                        Text {
                                            Layout.fillWidth: true
                                            text: modelData.desc
                                            font.family: Theme.fontUi
                                            font.pixelSize: 12
                                            color: Theme.fgSurface
                                            elide: Text.ElideRight
                                            horizontalAlignment: Text.AlignRight
                                        }
                                    }
                                }
                            }
                        }
                    }
                }
            }

            // Footer
            RowLayout {
                Layout.fillWidth: true

                Text {
                    text: I18n.t("cheatFooter")
                    font.family: Theme.fontMono
                    font.pixelSize: 11
                    color: Theme.fgSurfaceVariant
                    Layout.fillWidth: true
                }

                Text {
                    text: I18n.t("cheatClose")
                    font.family: Theme.fontMono
                    font.pixelSize: 11
                    color: Theme.fgSurfaceVariant
                }
            }
        }
    }
}
