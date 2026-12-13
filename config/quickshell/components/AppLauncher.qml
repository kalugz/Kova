import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Wayland
import "../services"

PanelWindow {
    id: launcher

    // Pływający wyśrodkowany popup z natychmiastowym focusem klawiatury
    WlrLayershell.namespace: "quickshell-glass-launcher"
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.keyboardFocus: WlrKeyboardFocus.Exclusive
    exclusionMode: ExclusionMode.Ignore

    implicitWidth: 580
    implicitHeight: 470
    color: "transparent"

    property string query: ""
    property int selectedIndex: 0

    // Tryb specjalny: "= 2+2" (kalkulator) albo "> komenda" (uruchomienie w powłoce)
    readonly property bool isCalcMode: query.trim().startsWith("=")
    readonly property bool isCmdMode: query.trim().startsWith(">")

    readonly property string calcResult: {
        if (!isCalcMode) return "";
        const expr = query.trim().slice(1).trim();
        if (expr.length === 0) return "";
        // Bezpieczny filtr: tylko znaki matematyczne
        if (!/^[0-9+\-*/().,%\s^]+$/.test(expr)) return "";
        try {
            const safeExpr = expr.replace(/,/g, ".").replace(/\^/g, "**");
            const val = Function('"use strict"; return (' + safeExpr + ')')();
            if (typeof val === "number" && isFinite(val)) {
                return Number.isInteger(val) ? String(val) : String(Math.round(val * 100000) / 100000);
            }
        } catch (e) {}
        return "";
    }

    // Posortowana lista aplikacji dopasowanych do frazy
    readonly property var filteredApps: {
        if (isCalcMode || isCmdMode) return [];
        const q = query.trim().toLowerCase();
        const all = [...DesktopEntries.applications.values].filter(a => a && !a.noDisplay && a.name);

        if (q.length === 0) {
            return all.sort((a, b) => a.name.localeCompare(b.name));
        }

        const scored = [];
        for (let i = 0; i < all.length; i++) {
            const app = all[i];
            const name = (app.name || "").toLowerCase();
            const generic = (app.genericName || "").toLowerCase();
            const comment = (app.comment || "").toLowerCase();
            const id = (app.id || "").toLowerCase();
            const keywords = app.keywords ? app.keywords.join(" ").toLowerCase() : "";

            let score = 0;
            if (name === q) score = 100;
            else if (name.startsWith(q)) score = 80;
            else if (name.includes(q)) score = 60;
            else if (id.includes(q)) score = 45;
            else if (generic.includes(q) || keywords.includes(q)) score = 30;
            else if (comment.includes(q)) score = 15;

            if (score > 0) {
                scored.push({ app: app, score: score });
            }
        }

        scored.sort((a, b) => (b.score !== a.score) ? (b.score - a.score) : a.app.name.localeCompare(b.app.name));
        return scored.map(x => x.app);
    }

    onQueryChanged: {
        selectedIndex = 0;
        if (appList) appList.positionViewAtBeginning();
    }

    function launchSelected() {
        if (isCalcMode) {
            if (calcResult.length > 0) {
                Quickshell.execDetached(["wl-copy", calcResult]);
                ShellState.closeAll();
            }
            return;
        }
        if (isCmdMode) {
            const cmd = query.trim().slice(1).trim();
            if (cmd.length > 0) {
                Quickshell.execDetached(["bash", "-lc", cmd]);
                ShellState.closeAll();
            }
            return;
        }
        if (filteredApps.length > 0 && selectedIndex >= 0 && selectedIndex < filteredApps.length) {
            launchApp(filteredApps[selectedIndex]);
        }
    }

    function launchApp(app) {
        if (!app) return;
        if (app.runInTerminal && app.command && app.command.length > 0) {
            Quickshell.execDetached(["kitty", "-e"].concat(app.command));
        } else {
            app.execute();
        }
        ShellState.closeAll();
    }

    function moveSelection(delta) {
        const count = filteredApps.length;
        if (count === 0) return;
        selectedIndex = (selectedIndex + delta + count) % count;
        appList.positionViewAtIndex(selectedIndex, ListView.Contain);
    }

    GlassPill {
        anchors.fill: parent
        cornerRadius: 26

        ColumnLayout {
            anchors.fill: parent
            anchors.margins: 18
            spacing: 12

            // Pasek wyszukiwania
            GlassPill {
                Layout.fillWidth: true
                implicitHeight: 50
                cornerRadius: 25
                active: searchInput.activeFocus

                RowLayout {
                    anchors.fill: parent
                    anchors.leftMargin: 16
                    anchors.rightMargin: 14
                    spacing: 12

                    Text {
                        text: launcher.isCalcMode ? "󰃬" : (launcher.isCmdMode ? "󰆍" : "󰍉")
                        font.family: Theme.fontIcon
                        font.pixelSize: 19
                        color: Theme.primary
                    }

                    TextInput {
                        id: searchInput
                        Layout.fillWidth: true
                        font.family: Theme.fontUi
                        font.pixelSize: 15
                        color: Theme.fgSurface
                        selectionColor: Theme.primaryContainer
                        selectedTextColor: Theme.fgPrimaryContainer
                        clip: true
                        focus: true

                        onTextChanged: launcher.query = text

                        Component.onCompleted: forceActiveFocus()

                        Keys.onEscapePressed: {
                            if (text.length > 0) {
                                text = "";
                            } else {
                                ShellState.closeAll();
                            }
                        }
                        Keys.onDownPressed: launcher.moveSelection(1)
                        Keys.onUpPressed: launcher.moveSelection(-1)
                        Keys.onTabPressed: launcher.moveSelection(1)
                        Keys.onBacktabPressed: launcher.moveSelection(-1)
                        Keys.onReturnPressed: launcher.launchSelected()
                        Keys.onEnterPressed: launcher.launchSelected()

                        Keys.onPressed: event => {
                            if ((event.modifiers & Qt.ControlModifier) && event.key === Qt.Key_J) {
                                launcher.moveSelection(1);
                                event.accepted = true;
                            } else if ((event.modifiers & Qt.ControlModifier) && event.key === Qt.Key_K) {
                                launcher.moveSelection(-1);
                                event.accepted = true;
                            }
                        }

                        // Placeholder
                        Text {
                            anchors.verticalCenter: parent.verticalCenter
                            text: I18n.t("searchApps")
                            font.family: Theme.fontUi
                            font.pixelSize: 14
                            color: Theme.fgSurfaceVariant
                            opacity: 0.72
                            visible: searchInput.text.length === 0
                        }
                    }

                    // Licznik wyników albo przycisk wyczyszczenia
                    Text {
                        visible: !launcher.isCalcMode && !launcher.isCmdMode && launcher.query.length === 0
                        text: launcher.filteredApps.length + " " + I18n.t("appsCount")
                        font.family: Theme.fontMono
                        font.pixelSize: 11
                        color: Theme.fgSurfaceVariant
                    }

                    GlassPill {
                        visible: searchInput.text.length > 0
                        implicitWidth: 26
                        implicitHeight: 26
                        cornerRadius: 13
                        interactive: true

                        Text {
                            anchors.centerIn: parent
                            text: "󰅖"
                            font.family: Theme.fontIcon
                            font.pixelSize: 13
                            color: Theme.fgSurface
                        }

                        MouseArea {
                            anchors.fill: parent
                            cursorShape: Qt.PointingHandCursor
                            onClicked: {
                                searchInput.text = "";
                                searchInput.forceActiveFocus();
                            }
                        }
                    }
                }
            }

            // Karta kalkulatora (tryb "=")
            GlassPill {
                visible: launcher.isCalcMode
                Layout.fillWidth: true
                implicitHeight: 84
                cornerRadius: 18
                active: launcher.calcResult.length > 0
                interactive: launcher.calcResult.length > 0

                RowLayout {
                    anchors.fill: parent
                    anchors.margins: 18
                    spacing: 14

                    Text {
                        text: "󰃬"
                        font.family: Theme.fontIcon
                        font.pixelSize: 28
                        color: Theme.primary
                    }

                    ColumnLayout {
                        Layout.fillWidth: true
                        spacing: 2

                        Text {
                            text: launcher.calcResult.length > 0 ? launcher.calcResult : I18n.t("calcHint")
                            font.family: Theme.fontMono
                            font.pixelSize: launcher.calcResult.length > 0 ? 22 : 14
                            font.bold: launcher.calcResult.length > 0
                            color: launcher.calcResult.length > 0 ? Theme.fgPrimaryContainer : Theme.fgSurfaceVariant
                        }

                        Text {
                            visible: launcher.calcResult.length > 0
                            text: I18n.t("calcCopy")
                            font.family: Theme.fontUi
                            font.pixelSize: 11
                            color: Theme.fgSurfaceVariant
                        }
                    }
                }

                MouseArea {
                    anchors.fill: parent
                    cursorShape: Qt.PointingHandCursor
                    onClicked: launcher.launchSelected()
                }
            }

            // Karta komendy (tryb ">")
            GlassPill {
                visible: launcher.isCmdMode
                Layout.fillWidth: true
                implicitHeight: 74
                cornerRadius: 18
                active: launcher.query.trim().length > 1
                interactive: launcher.query.trim().length > 1

                RowLayout {
                    anchors.fill: parent
                    anchors.margins: 18
                    spacing: 14

                    Text {
                        text: "󰆍"
                        font.family: Theme.fontIcon
                        font.pixelSize: 24
                        color: Theme.tertiary
                    }

                    ColumnLayout {
                        Layout.fillWidth: true
                        spacing: 2

                        Text {
                            text: launcher.query.trim().length > 1
                                ? launcher.query.trim().slice(1).trim()
                                : I18n.t("cmdHint")
                            font.family: Theme.fontMono
                            font.pixelSize: 14
                            font.bold: launcher.query.trim().length > 1
                            color: Theme.fgSurface
                            elide: Text.ElideRight
                            Layout.fillWidth: true
                        }

                        Text {
                            text: I18n.t("cmdRun")
                            font.family: Theme.fontUi
                            font.pixelSize: 11
                            color: Theme.fgSurfaceVariant
                        }
                    }
                }

                MouseArea {
                    anchors.fill: parent
                    cursorShape: Qt.PointingHandCursor
                    onClicked: launcher.launchSelected()
                }
            }

            // Lista aplikacji
            ListView {
                id: appList
                visible: !launcher.isCalcMode && !launcher.isCmdMode
                Layout.fillWidth: true
                Layout.fillHeight: true
                spacing: 6
                clip: true
                boundsBehavior: Flickable.StopAtBounds
                model: launcher.filteredApps

                delegate: Rectangle {
                    id: appRow
                    required property var modelData
                    required property int index

                    readonly property bool isSelected: index === launcher.selectedIndex
                    readonly property string resolvedIcon: modelData.icon ? Quickshell.iconPath(modelData.icon, true) : ""

                    width: ListView.view.width
                    height: 54
                    radius: 16

                    color: isSelected
                        ? Qt.rgba(Theme.primaryContainer.r, Theme.primaryContainer.g, Theme.primaryContainer.b, ShellState.liquidGlass ? 0.62 : 0.82)
                        : (rowMouse.containsMouse
                            ? Qt.rgba(Theme.surfaceContainerHigh.r, Theme.surfaceContainerHigh.g, Theme.surfaceContainerHigh.b, 0.42)
                            : "transparent")

                    border.width: isSelected ? 1 : 0
                    border.color: Qt.rgba(Theme.primary.r, Theme.primary.g, Theme.primary.b, 0.65)

                    Behavior on color { ColorAnimation { duration: 140 } }

                    RowLayout {
                        anchors.fill: parent
                        anchors.leftMargin: 12
                        anchors.rightMargin: 14
                        spacing: 12

                        // Ikona aplikacji (z fallbackiem Nerd Font)
                        Item {
                            implicitWidth: 34
                            implicitHeight: 34

                            Image {
                                id: appImg
                                anchors.fill: parent
                                source: appRow.resolvedIcon
                                sourceSize.width: 64
                                sourceSize.height: 64
                                fillMode: Image.PreserveAspectFit
                                asynchronous: true
                                visible: status === Image.Ready
                            }

                            Rectangle {
                                anchors.fill: parent
                                radius: 10
                                visible: appImg.status !== Image.Ready
                                color: Qt.rgba(Theme.primary.r, Theme.primary.g, Theme.primary.b, 0.18)

                                Text {
                                    anchors.centerIn: parent
                                    text: appRow.modelData.runInTerminal ? "󰆍" : "󰣆"
                                    font.family: Theme.fontIcon
                                    font.pixelSize: 18
                                    color: Theme.primary
                                }
                            }
                        }

                        // Nazwa + opis
                        ColumnLayout {
                            Layout.fillWidth: true
                            spacing: 1

                            Text {
                                Layout.fillWidth: true
                                text: appRow.modelData.name
                                font.family: Theme.fontUi
                                font.pixelSize: 14
                                font.weight: appRow.isSelected ? Font.DemiBold : Font.Medium
                                color: appRow.isSelected ? Theme.fgPrimaryContainer : Theme.fgSurface
                                elide: Text.ElideRight
                            }

                            Text {
                                Layout.fillWidth: true
                                readonly property string desc: appRow.modelData.comment || appRow.modelData.genericName || ""
                                visible: desc.length > 0
                                text: desc
                                font.family: Theme.fontUi
                                font.pixelSize: 11
                                color: Theme.fgSurfaceVariant
                                elide: Text.ElideRight
                            }
                        }

                        // Wskaźnik Enter na zaznaczonym elemencie
                        Rectangle {
                            visible: appRow.isSelected
                            implicitWidth: 26
                            implicitHeight: 22
                            radius: 7
                            color: Qt.rgba(Theme.primary.r, Theme.primary.g, Theme.primary.b, 0.22)

                            Text {
                                anchors.centerIn: parent
                                text: "󰌑"
                                font.family: Theme.fontIcon
                                font.pixelSize: 13
                                color: Theme.primary
                            }
                        }
                    }

                    MouseArea {
                        id: rowMouse
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onEntered: launcher.selectedIndex = appRow.index
                        onClicked: launcher.launchApp(appRow.modelData)
                    }
                }
            }

            // Pusty wynik wyszukiwania
            Item {
                visible: !launcher.isCalcMode && !launcher.isCmdMode && launcher.filteredApps.length === 0
                Layout.fillWidth: true
                Layout.fillHeight: true

                Text {
                    anchors.centerIn: parent
                    text: I18n.t("noApps")
                    font.family: Theme.fontUi
                    font.pixelSize: 14
                    color: Theme.fgSurfaceVariant
                }
            }

            // Rozpychacz dla trybu kalkulatora / komendy
            Item {
                visible: launcher.isCalcMode || launcher.isCmdMode
                Layout.fillHeight: true
            }

            // Stopka ze skrótami klawiszowymi
            RowLayout {
                Layout.fillWidth: true
                spacing: 14

                Text {
                    text: I18n.t("navHint")
                    font.family: Theme.fontMono
                    font.pixelSize: 11
                    color: Theme.fgSurfaceVariant
                }
                Text {
                    text: I18n.t("launchHint")
                    font.family: Theme.fontMono
                    font.pixelSize: 11
                    color: Theme.fgSurfaceVariant
                }
                Item { Layout.fillWidth: true }
                Text {
                    text: I18n.t("closeHint")
                    font.family: Theme.fontMono
                    font.pixelSize: 11
                    color: Theme.fgSurfaceVariant
                }
            }
        }
    }
}
