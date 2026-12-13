import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Wayland
import "../services"

PanelWindow {
    id: popup

    // Dynamic Island: 2 zakładki (Media + Cava | Kalendarz + Pogoda) w jednej płynnej karcie!
    WlrLayershell.namespace: "quickshell-glass-media"
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.keyboardFocus: WlrKeyboardFocus.OnDemand
    exclusionMode: ExclusionMode.Ignore

    anchors {
        top: true
    }

    margins {
        top: 10
    }

    property int activeTab: MediaService.hasPlayer ? 0 : 1 // 0 = Media, 1 = Kalendarz + Pogoda
    property int calYear: new Date().getFullYear()
    property int calMonth: new Date().getMonth() // 0..11

    readonly property var monthNames: I18n.months

    readonly property var calendarCells: {
        const y = calYear;
        const m = calMonth;
        const today = new Date();
        const isThisMonth = (today.getFullYear() === y && today.getMonth() === m);
        const todayDate = today.getDate();

        const firstDay = new Date(y, m, 1);
        // Poniedziałek = 0 .. Niedziela = 6
        const startOffset = (firstDay.getDay() + 6) % 7;
        const daysInMonth = new Date(y, m + 1, 0).getDate();
        const daysInPrev = new Date(y, m, 0).getDate();

        const cells = [];
        for (let i = startOffset - 1; i >= 0; i--) {
            cells.push({ day: daysInPrev - i, inMonth: false, isToday: false });
        }
        for (let d = 1; d <= daysInMonth; d++) {
            cells.push({ day: d, inMonth: true, isToday: isThisMonth && d === todayDate });
        }
        while (cells.length < 42) {
            cells.push({ day: cells.length - startOffset - daysInMonth + 1, inMonth: false, isToday: false });
        }
        return cells;
    }

    function prevMonth() {
        if (calMonth === 0) { calMonth = 11; calYear -= 1; }
        else calMonth -= 1;
    }

    function nextMonth() {
        if (calMonth === 11) { calMonth = 0; calYear += 1; }
        else calMonth += 1;
    }

    function resetToday() {
        const now = new Date();
        calYear = now.getFullYear();
        calMonth = now.getMonth();
    }

    readonly property real cardWidth: 454
    readonly property real cardHeight: activeTab === 0 ? 264 : 382
    implicitWidth: Math.max(cardWidth, ShellState.centerPillWidth) + 24
    implicitHeight: 410
    color: "transparent"

    property bool isExpanded: false
    Component.onCompleted: Qt.callLater(() => { isExpanded = ShellState.mediaPopupOpen; })

    Connections {
        target: ShellState
        function onMediaPopupOpenChanged() {
            popup.isExpanded = ShellState.mediaPopupOpen;
        }
    }

    SystemClock {
        id: clock
        precision: SystemClock.Minutes
    }

    FocusScope {
        anchors.fill: parent
        focus: true
        Keys.onEscapePressed: ShellState.closeAll()

        LiquidMorphSurface {
            id: island
            anchors.top: parent.top
            anchors.horizontalCenter: parent.horizontalCenter
            expanded: popup.isExpanded
            startWidth: ShellState.centerPillWidth
            startHeight: 42
            targetWidth: popup.cardWidth
            targetHeight: popup.cardHeight
            startRadius: 21
            targetRadius: 26

            // Subtelna poświata okładki (tylko na zakładce Media)
            RoundedImage {
                anchors.fill: parent
                radius: island.radius
                source: MediaService.artUrl
                imageOpacity: (popup.activeTab === 0 && MediaService.artUrl.length > 0)
                    ? (island.contentProgress * (Theme.isDark ? 0.14 : 0.10))
                    : 0.0
            }

            // Żywy 16-słupkowy wizualizer Cava u dołu karty (zakładka Media)
            Row {
                anchors.left: parent.left
                anchors.right: parent.right
                anchors.bottom: parent.bottom
                anchors.leftMargin: 20
                anchors.rightMargin: 20
                anchors.bottomMargin: 8
                height: 36
                spacing: 4
                opacity: (popup.activeTab === 0 && MediaService.isPlaying) ? (island.contentProgress * 0.45) : 0.0

                Repeater {
                    model: 16

                    Item {
                        required property int index
                        width: (parent.width - 15 * 4) / 16
                        height: parent.height

                        Rectangle {
                            anchors.bottom: parent.bottom
                            anchors.left: parent.left
                            anchors.right: parent.right
                            readonly property real val: MediaService.bars[parent.index] ?? 0
                            height: Math.max(3, (val / 100.0) * parent.height)
                            radius: width / 2

                            gradient: Gradient {
                                GradientStop { position: 0.0; color: Theme.tertiary }
                                GradientStop { position: 1.0; color: Theme.primary }
                            }

                            Behavior on height { NumberAnimation { duration: 65; easing.type: Easing.OutQuad } }
                        }
                    }
                }
            }

            // Zawartość Dynamic Island
            Item {
                width: popup.cardWidth
                height: popup.cardHeight
                anchors.horizontalCenter: parent.horizontalCenter
                anchors.top: parent.top
                opacity: island.contentProgress
                scale: 0.94 + 0.06 * island.contentProgress
                transformOrigin: Item.Top

                ColumnLayout {
                    anchors.fill: parent
                    anchors.leftMargin: 18
                    anchors.rightMargin: 18
                    anchors.topMargin: 12
                    anchors.bottomMargin: 16
                    spacing: 12

                    // GÓRNY NAGŁÓWEK: Godzina + Przełącznik zakładek [Media | Kalendarz] + Zamknij
                    RowLayout {
                        Layout.fillWidth: true
                        spacing: 8

                        Text {
                            text: Qt.formatDateTime(clock.date, "HH:mm")
                            font.family: Theme.fontUi
                            font.pixelSize: 15
                            font.weight: Font.Bold
                            color: Theme.primary
                        }

                        Item { Layout.fillWidth: true }

                        // Przełącznik zakładek wyspy
                        GlassPill {
                            implicitWidth: 196
                            implicitHeight: 30
                            cornerRadius: 15

                            RowLayout {
                                anchors.fill: parent
                                anchors.margins: 3
                                spacing: 3

                                Rectangle {
                                    Layout.fillWidth: true
                                    Layout.fillHeight: true
                                    radius: 12
                                    color: popup.activeTab === 0
                                        ? Qt.rgba(Theme.primaryContainer.r, Theme.primaryContainer.g, Theme.primaryContainer.b, 0.85)
                                        : "transparent"
                                    Behavior on color { ColorAnimation { duration: 150 } }

                                    RowLayout {
                                        anchors.centerIn: parent
                                        spacing: 4
                                        Text { text: "󰝚"; font.family: Theme.fontIcon; font.pixelSize: 12; color: popup.activeTab === 0 ? Theme.fgPrimaryContainer : Theme.fgSurfaceVariant }
                                        Text { text: I18n.t("mediaTab"); font.family: Theme.fontUi; font.pixelSize: 11; font.weight: popup.activeTab === 0 ? Font.DemiBold : Font.Normal; color: popup.activeTab === 0 ? Theme.fgPrimaryContainer : Theme.fgSurfaceVariant }
                                    }

                                    MouseArea {
                                        anchors.fill: parent
                                        cursorShape: Qt.PointingHandCursor
                                        onClicked: popup.activeTab = 0
                                    }
                                }

                                Rectangle {
                                    Layout.fillWidth: true
                                    Layout.fillHeight: true
                                    radius: 12
                                    color: popup.activeTab === 1
                                        ? Qt.rgba(Theme.primaryContainer.r, Theme.primaryContainer.g, Theme.primaryContainer.b, 0.85)
                                        : "transparent"
                                    Behavior on color { ColorAnimation { duration: 150 } }

                                    RowLayout {
                                        anchors.centerIn: parent
                                        spacing: 4
                                        Text { text: "󰃭"; font.family: Theme.fontIcon; font.pixelSize: 12; color: popup.activeTab === 1 ? Theme.fgPrimaryContainer : Theme.fgSurfaceVariant }
                                        Text { text: I18n.t("calendarTab"); font.family: Theme.fontUi; font.pixelSize: 11; font.weight: popup.activeTab === 1 ? Font.DemiBold : Font.Normal; color: popup.activeTab === 1 ? Theme.fgPrimaryContainer : Theme.fgSurfaceVariant }
                                    }

                                    MouseArea {
                                        anchors.fill: parent
                                        cursorShape: Qt.PointingHandCursor
                                        onClicked: popup.activeTab = 1
                                    }
                                }
                            }
                        }

                        GlassPill {
                            implicitWidth: 28
                            implicitHeight: 28
                            cornerRadius: 14
                            interactive: true

                            Text {
                                anchors.centerIn: parent
                                text: "󰅖"
                                font.family: Theme.fontIcon
                                font.pixelSize: 12
                                color: Theme.fgSurface
                            }

                            MouseArea {
                                anchors.fill: parent
                                cursorShape: Qt.PointingHandCursor
                                onClicked: ShellState.closeAll()
                            }
                        }
                    }

                    Rectangle {
                        Layout.fillWidth: true
                        height: 1
                        color: Theme.glassBorder
                        opacity: 0.45
                    }

                    // ==========================================
                    // ZAKŁADKA 0: MEDIA + CAVA
                    // ==========================================
                    ColumnLayout {
                        visible: popup.activeTab === 0
                        Layout.fillWidth: true
                        Layout.fillHeight: true
                        spacing: 12

                        RowLayout {
                            Layout.fillWidth: true
                            spacing: 16

                            Item {
                                implicitWidth: 94
                                implicitHeight: 94

                                Rectangle {
                                    anchors.fill: parent
                                    radius: 20
                                    color: Qt.rgba(Theme.primaryContainer.r, Theme.primaryContainer.g, Theme.primaryContainer.b, 0.45)
                                    border.width: 1
                                    border.color: MediaService.isPlaying
                                        ? Qt.rgba(Theme.primary.r, Theme.primary.g, Theme.primary.b, 0.80)
                                        : Theme.glassBorder
                                }

                                RoundedImage {
                                    id: coverImg
                                    anchors.fill: parent
                                    anchors.margins: 1
                                    radius: 19
                                    source: MediaService.artUrl
                                }

                                Text {
                                    anchors.centerIn: parent
                                    text: "󰝚"
                                    font.family: Theme.fontIcon
                                    font.pixelSize: 34
                                    color: Theme.primary
                                    visible: coverImg.status !== Image.Ready
                                }
                            }

                            ColumnLayout {
                                Layout.fillWidth: true
                                spacing: 4

                                GlassPill {
                                    implicitWidth: playerLabel.implicitWidth + 16
                                    implicitHeight: 22
                                    cornerRadius: 11
                                    interactive: MediaService.players.length > 1
                                    active: MediaService.isPlaying

                                    Text {
                                        id: playerLabel
                                        anchors.centerIn: parent
                                        text: MediaService.hasPlayer
                                            ? (MediaService.playerName + (MediaService.players.length > 1 ? " • " + MediaService.players.length : ""))
                                            : I18n.t("noPlayer")
                                        font.family: Theme.fontMono
                                        font.pixelSize: 10
                                        font.bold: true
                                        color: MediaService.isPlaying ? Theme.fgPrimaryContainer : Theme.fgSurfaceVariant
                                    }

                                    MouseArea {
                                        anchors.fill: parent
                                        enabled: MediaService.players.length > 1
                                        cursorShape: Qt.PointingHandCursor
                                        onClicked: MediaService.cyclePlayer()
                                    }
                                }

                                Text {
                                    Layout.fillWidth: true
                                    text: MediaService.hasPlayer ? MediaService.title : I18n.t("nothingPlaying")
                                    font.family: Theme.fontUi
                                    font.pixelSize: 16
                                    font.weight: Font.Bold
                                    color: Theme.fgSurface
                                    elide: Text.ElideRight
                                }

                                Text {
                                    Layout.fillWidth: true
                                    text: MediaService.hasPlayer
                                        ? (MediaService.artist || MediaService.album || I18n.t("mprisPlayer"))
                                        : I18n.t("startMediaHint")
                                    font.family: Theme.fontUi
                                    font.pixelSize: 12
                                    color: Theme.fgSurfaceVariant
                                    elide: Text.ElideRight
                                }

                                RowLayout {
                                    Layout.topMargin: 6
                                    spacing: 10

                                    GlassPill {
                                        implicitWidth: 34
                                        implicitHeight: 34
                                        cornerRadius: 17
                                        interactive: MediaService.canGoPrevious

                                        Text {
                                            anchors.centerIn: parent
                                            text: "󰒮"
                                            font.family: Theme.fontIcon
                                            font.pixelSize: 17
                                            color: MediaService.canGoPrevious ? Theme.fgSurface : Theme.outline
                                        }

                                        MouseArea {
                                            anchors.fill: parent
                                            enabled: MediaService.canGoPrevious
                                            cursorShape: Qt.PointingHandCursor
                                            onClicked: MediaService.previous()
                                        }
                                    }

                                    Rectangle {
                                        implicitWidth: 54
                                        implicitHeight: 34
                                        radius: MediaService.isPlaying ? 13 : 17
                                        color: MediaService.hasPlayer ? Theme.primary : Theme.surfaceContainerHigh
                                        Behavior on radius { NumberAnimation { duration: 200; easing.type: Easing.OutBack } }
                                        Behavior on color { ColorAnimation { duration: 200 } }

                                        Text {
                                            anchors.centerIn: parent
                                            text: MediaService.isPlaying ? "󰏤" : "󰐊"
                                            font.family: Theme.fontIcon
                                            font.pixelSize: 20
                                            color: MediaService.hasPlayer ? Theme.fgPrimary : Theme.fgSurfaceVariant
                                        }

                                        MouseArea {
                                            anchors.fill: parent
                                            enabled: MediaService.hasPlayer
                                            cursorShape: Qt.PointingHandCursor
                                            onClicked: MediaService.playPause()
                                        }
                                    }

                                    GlassPill {
                                        implicitWidth: 34
                                        implicitHeight: 34
                                        cornerRadius: 17
                                        interactive: MediaService.canGoNext

                                        Text {
                                            anchors.centerIn: parent
                                            text: "󰒭"
                                            font.family: Theme.fontIcon
                                            font.pixelSize: 17
                                            color: MediaService.canGoNext ? Theme.fgSurface : Theme.outline
                                        }

                                        MouseArea {
                                            anchors.fill: parent
                                            enabled: MediaService.canGoNext
                                            cursorShape: Qt.PointingHandCursor
                                            onClicked: MediaService.next()
                                        }
                                    }
                                }
                            }
                        }

                        ColumnLayout {
                            Layout.fillWidth: true
                            spacing: 4
                            visible: MediaService.hasPlayer

                            Item {
                                id: progressTrack
                                Layout.fillWidth: true
                                implicitHeight: 14

                                readonly property real ratio: MediaService.length > 0
                                    ? Math.min(1.0, Math.max(0.0, MediaService.currentPosition / MediaService.length))
                                    : 0.0

                                Rectangle {
                                    anchors.verticalCenter: parent.verticalCenter
                                    anchors.left: parent.left
                                    anchors.right: parent.right
                                    height: 5
                                    radius: 3
                                    color: Qt.rgba(Theme.fgSurfaceVariant.r, Theme.fgSurfaceVariant.g, Theme.fgSurfaceVariant.b, 0.25)

                                    Rectangle {
                                        anchors.left: parent.left
                                        anchors.top: parent.top
                                        anchors.bottom: parent.bottom
                                        width: parent.width * progressTrack.ratio
                                        radius: 3
                                        gradient: Gradient {
                                            orientation: Gradient.Horizontal
                                            GradientStop { position: 0.0; color: Theme.primary }
                                            GradientStop { position: 1.0; color: Theme.tertiary }
                                        }
                                        Behavior on width { NumberAnimation { duration: 250 } }
                                    }
                                }

                                MouseArea {
                                    anchors.fill: parent
                                    enabled: MediaService.canSeek && MediaService.length > 0
                                    cursorShape: Qt.PointingHandCursor
                                    onClicked: mouse => {
                                        const frac = Math.min(1.0, Math.max(0.0, mouse.x / width));
                                        MediaService.seekTo(frac * MediaService.length);
                                    }
                                }
                            }

                            RowLayout {
                                Layout.fillWidth: true

                                Text {
                                    text: MediaService.formatTime(MediaService.currentPosition)
                                    font.family: Theme.fontMono
                                    font.pixelSize: 10
                                    color: Theme.fgSurfaceVariant
                                }

                                Item { Layout.fillWidth: true }

                                Text {
                                    text: MediaService.length > 0 ? MediaService.formatTime(MediaService.length) : "LIVE"
                                    font.family: Theme.fontMono
                                    font.pixelSize: 10
                                    color: Theme.fgSurfaceVariant
                                }
                            }
                        }
                    }

                    // ==========================================
                    // ZAKŁADKA 1: KALENDARZ + POGODA
                    // ==========================================
                    ColumnLayout {
                        visible: popup.activeTab === 1
                        Layout.fillWidth: true
                        Layout.fillHeight: true
                        spacing: 10

                        // Nawigacja miesiąca
                        RowLayout {
                            Layout.fillWidth: true

                            GlassPill {
                                implicitWidth: 28
                                implicitHeight: 28
                                cornerRadius: 14
                                interactive: true
                                Text { anchors.centerIn: parent; text: "‹"; font.family: Theme.fontUi; font.pixelSize: 16; font.bold: true; color: Theme.fgSurface }
                                MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: popup.prevMonth() }
                            }

                            Text {
                                Layout.fillWidth: true
                                horizontalAlignment: Text.AlignHCenter
                                text: popup.monthNames[popup.calMonth] + " " + popup.calYear
                                font.family: Theme.fontUi
                                font.pixelSize: 14
                                font.weight: Font.Bold
                                color: Theme.fgSurface

                                MouseArea {
                                    anchors.fill: parent
                                    cursorShape: Qt.PointingHandCursor
                                    onClicked: popup.resetToday()
                                }
                            }

                            GlassPill {
                                implicitWidth: 28
                                implicitHeight: 28
                                cornerRadius: 14
                                interactive: true
                                Text { anchors.centerIn: parent; text: "›"; font.family: Theme.fontUi; font.pixelSize: 16; font.bold: true; color: Theme.fgSurface }
                                MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: popup.nextMonth() }
                            }
                        }

                        // Nagłówki dni tygodnia
                        GridLayout {
                            Layout.fillWidth: true
                            columns: 7
                            columnSpacing: 4

                            Repeater {
                                model: I18n.weekdays
                                Text {
                                    required property string modelData
                                    Layout.fillWidth: true
                                    horizontalAlignment: Text.AlignHCenter
                                    text: modelData
                                    font.family: Theme.fontMono
                                    font.pixelSize: 11
                                    font.bold: true
                                    color: Theme.primary
                                }
                            }
                        }

                        // Siatka 42 dni (6 tygodni)
                        GridLayout {
                            Layout.fillWidth: true
                            columns: 7
                            rowSpacing: 3
                            columnSpacing: 4

                            Repeater {
                                model: popup.calendarCells

                                Rectangle {
                                    required property var modelData
                                    Layout.fillWidth: true
                                    implicitHeight: 26
                                    radius: 13
                                    color: modelData.isToday ? Theme.primary : "transparent"

                                    Text {
                                        anchors.centerIn: parent
                                        text: modelData.day
                                        font.family: Theme.fontMono
                                        font.pixelSize: 11
                                        font.bold: modelData.isToday
                                        color: modelData.isToday
                                            ? Theme.fgPrimary
                                            : (modelData.inMonth ? Theme.fgSurface : Theme.outline)
                                        opacity: modelData.inMonth ? 1.0 : 0.45
                                    }
                                }
                            }
                        }

                        // Pasek pogody (wttr.in, kliknięcie odświeża)
                        Rectangle {
                            Layout.fillWidth: true
                            implicitHeight: 54
                            radius: 16
                            color: Qt.rgba(Theme.surfaceContainerHigh.r, Theme.surfaceContainerHigh.g, Theme.surfaceContainerHigh.b, Theme.isDark ? 0.28 : 0.36)
                            border.width: 1
                            border.color: Qt.rgba(1, 1, 1, Theme.isDark ? 0.12 : 0.35)

                            RowLayout {
                                anchors.fill: parent
                                anchors.leftMargin: 14
                                anchors.rightMargin: 14
                                spacing: 12

                                Text {
                                    text: WeatherService.icon
                                    font.family: Theme.fontIcon
                                    font.pixelSize: 26
                                    color: Theme.tertiary
                                }

                                ColumnLayout {
                                    Layout.fillWidth: true
                                    spacing: 1

                                    RowLayout {
                                        spacing: 6
                                        Text {
                                            text: WeatherService.tempC + "°C"
                                            font.family: Theme.fontUi
                                            font.pixelSize: 15
                                            font.weight: Font.Bold
                                            color: Theme.fgSurface
                                        }
                                        Text {
                                            visible: WeatherService.city.length > 0
                                            text: "• " + WeatherService.city
                                            font.family: Theme.fontUi
                                            font.pixelSize: 12
                                            color: Theme.primary
                                            elide: Text.ElideRight
                                            Layout.fillWidth: true
                                        }
                                    }

                                    Text {
                                        text: WeatherService.loaded
                                            ? (WeatherService.description + "  •  " + I18n.t("feelsLike") + " " + WeatherService.feelsLikeC + "°C  •  " + I18n.t("wind") + " " + WeatherService.windKmh + " km/h")
                                            : WeatherService.description
                                        font.family: Theme.fontUi
                                        font.pixelSize: 11
                                        color: Theme.fgSurfaceVariant
                                        elide: Text.ElideRight
                                        Layout.fillWidth: true
                                    }
                                }

                                Text {
                                    text: "󰑐"
                                    font.family: Theme.fontIcon
                                    font.pixelSize: 14
                                    color: Theme.fgSurfaceVariant
                                }
                            }

                            MouseArea {
                                anchors.fill: parent
                                cursorShape: Qt.PointingHandCursor
                                onClicked: WeatherService.refresh()
                            }
                        }
                    }
                }
            }
        }
    }
}
