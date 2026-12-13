import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Wayland
import "../services"

PanelWindow {
    id: picker

    // Karuzela tapet 3D w stylu Serpantinum Shell (PathView + perspektywa 3D + skośne karty + Liquid Glass!)
    WlrLayershell.namespace: "quickshell-glass-wallpapers"
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.keyboardFocus: WlrKeyboardFocus.Exclusive
    exclusionMode: ExclusionMode.Ignore

    implicitWidth: 1180
    implicitHeight: 400
    color: "transparent"

    property bool entered: false

    Component.onCompleted: {
        syncToCurrent();
        Qt.callLater(() => { entered = true; });
    }

    Connections {
        target: ShellState
        function onWallpapersChanged() {
            picker.syncToCurrent();
        }
    }

    function syncToCurrent() {
        const list = ShellState.wallpapers || [];
        const idx = list.indexOf(ShellState.currentWallpaper);
        if (idx >= 0 && carousel.count > idx) {
            carousel.currentIndex = idx;
        }
    }

    function applyCurrent() {
        const list = ShellState.wallpapers || [];
        if (list.length === 0) return;
        const path = list[carousel.currentIndex];
        if (path) {
            ShellState.applyWallpaper(path);
            ShellState.closeAll();
        }
    }

    function applyRandom() {
        const list = ShellState.wallpapers || [];
        if (list.length === 0) return;
        let idx = Math.floor(Math.random() * list.length);
        if (list.length > 1 && list[idx] === ShellState.currentWallpaper) {
            idx = (idx + 1) % list.length;
        }
        carousel.currentIndex = idx;
        ShellState.applyWallpaper(list[idx]);
    }

    FocusScope {
        anchors.fill: parent
        focus: true

        Keys.onEscapePressed: ShellState.closeAll()
        Keys.onLeftPressed: carousel.decrementCurrentIndex()
        Keys.onRightPressed: carousel.incrementCurrentIndex()
        Keys.onReturnPressed: picker.applyCurrent()
        Keys.onEnterPressed: picker.applyCurrent()
        Keys.onSpacePressed: picker.applyCurrent()
        Keys.onPressed: event => {
            const k = event.text.toLowerCase();
            if (k === "h") { carousel.decrementCurrentIndex(); event.accepted = true; }
            else if (k === "l") { carousel.incrementCurrentIndex(); event.accepted = true; }
            else if (k === "r") { picker.applyRandom(); event.accepted = true; }
        }

        // Przewijanie całej karuzeli kółkiem myszy
        WheelHandler {
            onWheel: event => {
                if (event.angleDelta.y > 0 || event.angleDelta.x > 0) {
                    carousel.decrementCurrentIndex();
                } else if (event.angleDelta.y < 0 || event.angleDelta.x < 0) {
                    carousel.incrementCurrentIndex();
                }
            }
        }

        GlassPill {
            anchors.centerIn: parent
            width: 1152
            height: 376
            cornerRadius: 30

            opacity: picker.entered ? 1.0 : 0.0
            scale: picker.entered ? 1.0 : 0.92

            Behavior on opacity { NumberAnimation { duration: 190 } }
            Behavior on scale { NumberAnimation { duration: 300; easing.type: Easing.OutBack; easing.overshoot: 0.7 } }

            ColumnLayout {
                anchors.fill: parent
                anchors.leftMargin: 22
                anchors.rightMargin: 22
                anchors.topMargin: 16
                anchors.bottomMargin: 14
                spacing: 8

                // GÓRNY PASEK: Tytuł + nazwa aktywnej tapety + Losowa + Zamknij
                RowLayout {
                    Layout.fillWidth: true
                    spacing: 10

                    Text {
                        text: "󰸉"
                        font.family: Theme.fontIcon
                        font.pixelSize: 19
                        color: Theme.primary
                    }

                    Text {
                        text: I18n.t("wallpapers")
                        font.family: Theme.fontUi
                        font.pixelSize: 15
                        font.weight: Font.Bold
                        color: Theme.fgSurface
                    }

                    // Pigułka z licznikiem i nazwą wybranej tapety
                    GlassPill {
                        visible: (ShellState.wallpapers || []).length > 0
                        implicitWidth: infoRow.implicitWidth + 22
                        implicitHeight: 28
                        cornerRadius: 14

                        RowLayout {
                            id: infoRow
                            anchors.centerIn: parent
                            spacing: 8

                            Text {
                                text: ((carousel.currentIndex + 1) + " / " + (ShellState.wallpapers || []).length)
                                font.family: Theme.fontMono
                                font.pixelSize: 11
                                font.bold: true
                                color: Theme.primary
                            }

                            Rectangle { width: 3; height: 3; radius: 1.5; color: Theme.outline }

                            Text {
                                readonly property string curPath: (ShellState.wallpapers && ShellState.wallpapers[carousel.currentIndex]) ? ShellState.wallpapers[carousel.currentIndex] : ""
                                text: curPath.split("/").pop()
                                font.family: Theme.fontUi
                                font.pixelSize: 12
                                color: Theme.fgSurface
                                Layout.maximumWidth: 320
                                elide: Text.ElideMiddle
                            }
                        }
                    }

                    Item { Layout.fillWidth: true }

                    // Przycisk losowej tapety [R]
                    GlassPill {
                        implicitWidth: randRow.implicitWidth + 22
                        implicitHeight: 30
                        cornerRadius: 15
                        interactive: true

                        RowLayout {
                            id: randRow
                            anchors.centerIn: parent
                            spacing: 6
                            Text { text: "󰑐"; font.family: Theme.fontIcon; font.pixelSize: 14; color: Theme.tertiary }
                            Text { text: I18n.t("randomBtn"); font.family: Theme.fontUi; font.pixelSize: 12; color: Theme.fgSurface }
                        }

                        MouseArea {
                            anchors.fill: parent
                            cursorShape: Qt.PointingHandCursor
                            onClicked: picker.applyRandom()
                        }
                    }

                    // Zamknij
                    GlassPill {
                        implicitWidth: 30
                        implicitHeight: 30
                        cornerRadius: 15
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

                // GŁÓWNA KARUZELA 3D W STYLU SERPANTINUM (PathView!)
                PathView {
                    id: carousel
                    Layout.fillWidth: true
                    Layout.fillHeight: true
                    clip: true

                    model: ShellState.wallpapers
                    pathItemCount: Math.min(7, Math.max(1, (ShellState.wallpapers || []).length))
                    preferredHighlightBegin: 0.5
                    preferredHighlightEnd: 0.5
                    highlightRangeMode: PathView.StrictlyEnforceRange
                    highlightMoveDuration: 280
                    dragMargin: 120

                    path: Path {
                        startX: 40
                        startY: carousel.height * 0.54
                        PathAttribute { name: "cardScale"; value: 0.64 }
                        PathAttribute { name: "cardZ"; value: 1 }
                        PathAttribute { name: "cardOpacity"; value: 0.42 }
                        PathAttribute { name: "cardTilt"; value: 30 }

                        PathQuad {
                            x: carousel.width * 0.5
                            y: carousel.height * 0.47
                            controlX: carousel.width * 0.25
                            controlY: carousel.height * 0.44
                        }
                        PathAttribute { name: "cardScale"; value: 1.08 }
                        PathAttribute { name: "cardZ"; value: 30 }
                        PathAttribute { name: "cardOpacity"; value: 1.0 }
                        PathAttribute { name: "cardTilt"; value: 0 }

                        PathQuad {
                            x: carousel.width - 40
                            y: carousel.height * 0.54
                            controlX: carousel.width * 0.75
                            controlY: carousel.height * 0.44
                        }
                        PathAttribute { name: "cardScale"; value: 0.64 }
                        PathAttribute { name: "cardZ"; value: 1 }
                        PathAttribute { name: "cardOpacity"; value: 0.42 }
                        PathAttribute { name: "cardTilt"; value: -30 }
                    }

                    delegate: Item {
                        id: cardWrap
                        required property string modelData
                        required property int index

                        readonly property bool isCurrent: PathView.isCurrentItem
                        readonly property bool isApplied: ShellState.currentWallpaper === modelData
                        readonly property real cScale: PathView.cardScale !== undefined ? PathView.cardScale : 1.0
                        readonly property real cOpacity: PathView.cardOpacity !== undefined ? PathView.cardOpacity : 1.0
                        readonly property real cTilt: PathView.cardTilt !== undefined ? PathView.cardTilt : 0.0

                        width: 340
                        height: 204
                        z: PathView.cardZ !== undefined ? PathView.cardZ : 1
                        scale: cScale
                        opacity: cOpacity

                        // Efekt 3D perspektywy + charakterystyczne lekkie pochylenie Serpantinum!
                        transform: [
                            Matrix4x4 {
                                matrix: Qt.matrix4x4(
                                    1, -0.06, 0, 0,
                                    0,  1,    0, 0,
                                    0,  0,    1, 0,
                                    0,  0,    0, 1
                                )
                            },
                            Rotation {
                                origin.x: cardWrap.width / 2
                                origin.y: cardWrap.height / 2
                                axis { x: 0; y: 1; z: 0 }
                                angle: cardWrap.cTilt
                            }
                        ]

                        Rectangle {
                            anchors.fill: parent
                            radius: 22
                            color: Qt.rgba(Theme.surfaceContainer.r, Theme.surfaceContainer.g, Theme.surfaceContainer.b, 0.45)
                            border.width: cardWrap.isCurrent ? 2.5 : 1
                            border.color: cardWrap.isCurrent
                                ? Theme.primary
                                : Qt.rgba(1, 1, 1, Theme.isDark ? 0.20 : 0.50)

                            Behavior on border.color { ColorAnimation { duration: 180 } }

                            RoundedImage {
                                anchors.fill: parent
                                anchors.margins: cardWrap.isCurrent ? 3 : 2
                                radius: 19
                                source: "file://" + cardWrap.modelData
                                sourceWidth: 680
                                sourceHeight: 408
                            }

                            // Odznaka "Aktywna" na aktualnie używanej tapecie
                            Rectangle {
                                visible: cardWrap.isApplied
                                anchors.top: parent.top
                                anchors.right: parent.right
                                anchors.margins: 12
                                implicitWidth: activeLbl.implicitWidth + 16
                                implicitHeight: 22
                                radius: 11
                                color: Qt.rgba(Theme.primary.r, Theme.primary.g, Theme.primary.b, 0.92)

                                Text {
                                    id: activeLbl
                                    anchors.centerIn: parent
                                    text: I18n.t("activeBadge")
                                    font.family: Theme.fontUi
                                    font.pixelSize: 10
                                    font.bold: true
                                    color: Theme.fgPrimary
                                }
                            }

                            // Połysk szkła na aktywnej karcie
                            Rectangle {
                                visible: cardWrap.isCurrent && ShellState.liquidGlass
                                anchors.fill: parent
                                radius: 22
                                gradient: Gradient {
                                    GradientStop { position: 0.0;  color: Qt.rgba(1, 1, 1, 0.22) }
                                    GradientStop { position: 0.25; color: "transparent" }
                                    GradientStop { position: 1.0;  color: "transparent" }
                                }
                            }
                        }

                        MouseArea {
                            anchors.fill: parent
                            cursorShape: Qt.PointingHandCursor
                            onClicked: {
                                if (cardWrap.isCurrent) {
                                    picker.applyCurrent();
                                } else {
                                    carousel.currentIndex = cardWrap.index;
                                }
                            }
                        }
                    }
                }

                // STOPKA
                RowLayout {
                    Layout.fillWidth: true

                    Text {
                        text: I18n.t("wallFooter")
                        font.family: Theme.fontMono
                        font.pixelSize: 10
                        color: Theme.fgSurfaceVariant
                        Layout.fillWidth: true
                    }

                    Text {
                        text: I18n.t("closeHint")
                        font.family: Theme.fontMono
                        font.pixelSize: 10
                        color: Theme.fgSurfaceVariant
                    }
                }
            }
        }
    }
}
