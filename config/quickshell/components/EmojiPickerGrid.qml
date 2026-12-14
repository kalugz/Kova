import QtQuick
import QtQuick.Layouts
import "../services"

// Compact searchable Emoji & Nerd Font Icon Picker embedded in Control Center -> Clip tab
ColumnLayout {
    id: pickerRoot

    property string mode: "emoji" // "emoji" | "icons"
    property string query: ""
    property string category: "all"
    property string hoveredName: ""
    property string copiedText: ""

    spacing: 8

    onModeChanged: {
        category = "all";
        query = "";
        symSearch.text = "";
        hoveredName = "";
    }

    readonly property var emojiCatalog: [
        // Smileys
        { s: "😀", c: "face", k: "grin smile happy" },
        { s: "😂", c: "face", k: "joy laugh lol xd" },
        { s: "🥹", c: "face", k: "tears touched cute" },
        { s: "😍", c: "face", k: "love heart eyes" },
        { s: "🥰", c: "face", k: "love hearts adore" },
        { s: "😎", c: "face", k: "cool sunglasses" },
        { s: "🤩", c: "face", k: "star struck wow" },
        { s: "🥳", c: "face", k: "party celebrate" },
        { s: "🤔", c: "face", k: "think hmm" },
        { s: "😏", c: "face", k: "smirk sly" },
        { s: "😴", c: "face", k: "sleep tired zzz" },
        { s: "🤯", c: "face", k: "mind blown explode" },
        { s: "😱", c: "face", k: "scream shock" },
        { s: "😭", c: "face", k: "cry sob sad" },
        { s: "😡", c: "face", k: "angry mad rage" },
        { s: "🤡", c: "face", k: "clown" },
        { s: "💀", c: "face", k: "skull dead rip" },
        { s: "👻", c: "face", k: "ghost boo" },
        { s: "🤖", c: "face", k: "robot bot ai" },
        { s: "👽", c: "face", k: "alien ufo" },
        { s: "😈", c: "face", k: "devil evil" },
        // Hands & Gestures
        { s: "👍", c: "hand", k: "thumbs up ok yes" },
        { s: "👎", c: "hand", k: "thumbs down no" },
        { s: "👋", c: "hand", k: "wave hi hello bye" },
        { s: "👏", c: "hand", k: "clap applause" },
        { s: "🙌", c: "hand", k: "hooray hands up" },
        { s: "🙏", c: "hand", k: "please thanks pray" },
        { s: "🤝", c: "hand", k: "handshake deal" },
        { s: "✌️", c: "hand", k: "peace victory" },
        { s: "👌", c: "hand", k: "ok perfect" },
        { s: "🤙", c: "hand", k: "call shaka" },
        { s: "💪", c: "hand", k: "muscle strong flex" },
        { s: "🫡", c: "hand", k: "salute respect" },
        { s: "👀", c: "hand", k: "eyes look watch" },
        { s: "🧠", c: "hand", k: "brain smart" },
        // Fire, Nature & Vibes
        { s: "🔥", c: "vibe", k: "fire lit hot" },
        { s: "✨", c: "vibe", k: "sparkles magic shiny" },
        { s: "⚡", c: "vibe", k: "lightning bolt fast zap" },
        { s: "🌟", c: "vibe", k: "star glow" },
        { s: "🌈", c: "vibe", k: "rainbow" },
        { s: "❄️", c: "vibe", k: "snow cold ice" },
        { s: "🌙", c: "vibe", k: "moon night dark" },
        { s: "☀️", c: "vibe", k: "sun light day" },
        { s: "🌊", c: "vibe", k: "wave ocean water" },
        { s: "🌸", c: "vibe", k: "sakura blossom flower" },
        { s: "🍀", c: "vibe", k: "clover luck" },
        { s: "🐧", c: "vibe", k: "penguin linux tux" },
        { s: "🐱", c: "vibe", k: "cat kitty" },
        { s: "🦊", c: "vibe", k: "fox firefox" },
        // Tech & Objects
        { s: "💻", c: "tech", k: "laptop computer code" },
        { s: "🖥️", c: "tech", k: "desktop monitor screen" },
        { s: "⌨️", c: "tech", k: "keyboard type" },
        { s: "🖱️", c: "tech", k: "mouse" },
        { s: "🎮", c: "tech", k: "gaming controller game" },
        { s: "🎧", c: "tech", k: "headphones music audio" },
        { s: "🚀", c: "tech", k: "rocket launch ship" },
        { s: "⚙️", c: "tech", k: "gear settings config" },
        { s: "🔧", c: "tech", k: "wrench tool fix" },
        { s: "🐛", c: "tech", k: "bug debug" },
        { s: "📦", c: "tech", k: "package box release" },
        { s: "🔒", c: "tech", k: "lock security" },
        { s: "🔑", c: "tech", k: "key password" },
        { s: "☕", c: "tech", k: "coffee tea break" },
        { s: "🍕", c: "tech", k: "pizza food" },
        { s: "🎵", c: "tech", k: "music note song" },
        { s: "📸", c: "tech", k: "camera screenshot photo" },
        { s: "🎨", c: "tech", k: "art palette theme color" },
        { s: "🏆", c: "tech", k: "trophy win" },
        { s: "💎", c: "tech", k: "gem diamond glass" },
        // Symbols & Hearts
        { s: "❤️", c: "sym", k: "red heart love" },
        { s: "💜", c: "sym", k: "purple heart" },
        { s: "💙", c: "sym", k: "blue heart" },
        { s: "🖤", c: "sym", k: "black heart" },
        { s: "🤍", c: "sym", k: "white heart" },
        { s: "✅", c: "sym", k: "check done ok yes" },
        { s: "❌", c: "sym", k: "cross no error cancel" },
        { s: "⚠️", c: "sym", k: "warning alert" },
        { s: "💡", c: "sym", k: "idea bulb tip" },
        { s: "📌", c: "sym", k: "pin note" },
        { s: "🎯", c: "sym", k: "target focus goal" },
        { s: "💯", c: "sym", k: "100 percent perfect" },
        { s: "🇵🇱", c: "sym", k: "poland pl flag" },
        { s: "🇬🇧", c: "sym", k: "uk gb english flag" }
    ]

    readonly property var iconCatalog: [
        // Linux & WM
        { s: "󰣇", c: "linux", k: "arch linux distro" },
        { s: "", c: "linux", k: "hyprland wm wayland" },
        { s: "󰌽", c: "linux", k: "linux tux kernel" },
        { s: "󰆍", c: "linux", k: "terminal kitty console" },
        { s: "󰕷", c: "linux", k: "neovim vim editor" },
        { s: "󰈹", c: "linux", k: "firefox browser" },
        { s: "󰓇", c: "linux", k: "spotify music" },
        { s: "󰙯", c: "linux", k: "discord chat" },
        { s: "󰓓", c: "linux", k: "steam game" },
        { s: "󰻠", c: "linux", k: "cpu chip processor" },
        { s: "󰍛", c: "linux", k: "ram memory" },
        { s: "󰢮", c: "linux", k: "gpu graphics card" },
        { s: "󰍹", c: "linux", k: "monitor display screen" },
        { s: "󰔏", c: "linux", k: "temperature thermal" },
        // Dev & Git
        { s: "󰘬", c: "dev", k: "git branch" },
        { s: "󰊢", c: "dev", k: "github repo" },
        { s: "󰉋", c: "dev", k: "folder directory" },
        { s: "󰈙", c: "dev", k: "file document" },
        { s: "󰅩", c: "dev", k: "code brackets" },
        { s: "󰒓", c: "dev", k: "settings gear config" },
        { s: "󰓦", c: "dev", k: "sync refresh git" },
        { s: "󰌌", c: "dev", k: "keyboard shortcuts" },
        { s: "󰆏", c: "dev", k: "copy clipboard" },
        { s: "󰅍", c: "dev", k: "paste clipboard" },
        { s: "󰆴", c: "dev", k: "trash delete" },
        { s: "󰍉", c: "dev", k: "search find lens" },
        { s: "󰃬", c: "dev", k: "calculator math" },
        // Media & Audio
        { s: "󰝚", c: "media", k: "music note song" },
        { s: "󰐊", c: "media", k: "play start" },
        { s: "󰏤", c: "media", k: "pause stop" },
        { s: "󰒮", c: "media", k: "previous track" },
        { s: "󰒭", c: "media", k: "next track" },
        { s: "󰕾", c: "media", k: "volume speaker high" },
        { s: "󰖁", c: "media", k: "volume mute" },
        { s: "󰍬", c: "media", k: "microphone mic" },
        { s: "󰍭", c: "media", k: "microphone mute" },
        { s: "󰺢", c: "media", k: "equalizer audio eq" },
        { s: "󰑊", c: "media", k: "record dot rec" },
        // UI & Connectivity
        { s: "󰖩", c: "ui", k: "wifi wireless network" },
        { s: "󰖪", c: "ui", k: "wifi off" },
        { s: "󰈀", c: "ui", k: "ethernet lan" },
        { s: "󰂯", c: "ui", k: "bluetooth bt" },
        { s: "󰂱", c: "ui", k: "bluetooth connected" },
        { s: "󰂚", c: "ui", k: "bell notification" },
        { s: "󰂛", c: "ui", k: "bell dnd mute" },
        { s: "󰂵", c: "ui", k: "glass blur sparkle" },
        { s: "󰸉", c: "ui", k: "wallpaper image" },
        { s: "󰖲", c: "ui", k: "windows overview grid" },
        { s: "󰌾", c: "ui", k: "lock screen" },
        { s: "󰐥", c: "ui", k: "power shutdown" },
        { s: "󰜉", c: "ui", k: "reboot restart" },
        { s: "󰄬", c: "ui", k: "check done ok" },
        { s: "󰅖", c: "ui", k: "close cross x" },
        { s: "󱎫", c: "ui", k: "timer pomodoro focus" },
        { s: "󰃭", c: "ui", k: "calendar date" },
        // Weather & Sky
        { s: "󰖙", c: "weather", k: "sun sunny clear light" },
        { s: "󰖔", c: "weather", k: "moon night dark" },
        { s: "󰖕", c: "weather", k: "partly cloudy" },
        { s: "󰖐", c: "weather", k: "cloud overcast" },
        { s: "󰖗", c: "weather", k: "rain shower" },
        { s: "󰖘", c: "weather", k: "snow winter" },
        { s: "󰖓", c: "weather", k: "storm thunder" },
        { s: "󰖝", c: "weather", k: "wind breeze" },
        { s: "󰖎", c: "weather", k: "humidity water drop" }
    ]

    readonly property var categoryList: mode === "emoji"
        ? [
            { id: "all",  lbl: "All" },
            { id: "face", lbl: "😀" },
            { id: "hand", lbl: "👋" },
            { id: "vibe", lbl: "🔥" },
            { id: "tech", lbl: "💻" },
            { id: "sym",  lbl: "❤️" }
        ]
        : [
            { id: "all",     lbl: "All" },
            { id: "linux",   lbl: "󰣇" },
            { id: "dev",     lbl: "󰅩" },
            { id: "media",   lbl: "󰝚" },
            { id: "ui",      lbl: "󰖩" },
            { id: "weather", lbl: "󰖙" }
        ]

    readonly property var filteredList: {
        const src = mode === "emoji" ? emojiCatalog : iconCatalog;
        const q = query.trim().toLowerCase();
        return src.filter(item => {
            if (category !== "all" && item.c !== category) return false;
            if (q.length === 0) return true;
            return item.k.includes(q) || item.s.includes(q);
        });
    }

    function pickSymbol(sym) {
        ShellState.copySymbol(sym);
        copiedText = I18n.t("copiedSymbol") + "  " + sym;
        copiedReset.restart();
    }

    Timer {
        id: copiedReset
        interval: 1400
        repeat: false
        onTriggered: pickerRoot.copiedText = ""
    }

    // Search bar
    GlassPill {
        Layout.fillWidth: true
        implicitHeight: 34
        cornerRadius: 17
        active: symSearch.activeFocus

        RowLayout {
            anchors.fill: parent
            anchors.leftMargin: 12
            anchors.rightMargin: 12
            spacing: 8

            Text { text: "󰍉"; font.family: Theme.fontIcon; font.pixelSize: 14; color: Theme.primary }

            TextInput {
                id: symSearch
                Layout.fillWidth: true
                font.family: Theme.fontUi
                font.pixelSize: 12
                color: Theme.fgSurface
                selectionColor: Theme.primaryContainer
                selectedTextColor: Theme.fgPrimaryContainer
                clip: true

                onTextChanged: pickerRoot.query = text
                Keys.onEscapePressed: {
                    if (text.length > 0) text = "";
                    else ShellState.closeAll();
                }

                Text {
                    anchors.verticalCenter: parent.verticalCenter
                    text: pickerRoot.mode === "emoji" ? I18n.t("searchEmoji") : I18n.t("searchIcons")
                    font.family: Theme.fontUi
                    font.pixelSize: 12
                    color: Theme.fgSurfaceVariant
                    opacity: 0.7
                    visible: symSearch.text.length === 0
                }
            }
        }
    }

    // Category tabs
    RowLayout {
        Layout.fillWidth: true
        spacing: 4

        Repeater {
            model: pickerRoot.categoryList

            Rectangle {
                required property var modelData
                readonly property bool isSel: pickerRoot.category === modelData.id
                Layout.fillWidth: true
                implicitHeight: 26
                radius: 13
                color: isSel
                    ? Qt.rgba(Theme.primaryContainer.r, Theme.primaryContainer.g, Theme.primaryContainer.b, 0.78)
                    : Qt.rgba(Theme.surfaceContainerHigh.r, Theme.surfaceContainerHigh.g, Theme.surfaceContainerHigh.b, 0.24)
                border.width: isSel ? 1 : 0
                border.color: Qt.rgba(Theme.primary.r, Theme.primary.g, Theme.primary.b, 0.6)

                Text {
                    anchors.centerIn: parent
                    text: parent.modelData.lbl
                    font.family: pickerRoot.mode === "icons" ? Theme.fontIcon : Theme.fontUi
                    font.pixelSize: parent.modelData.id === "all" ? 11 : 13
                    color: parent.isSel ? Theme.fgPrimaryContainer : Theme.fgSurface
                }

                MouseArea {
                    anchors.fill: parent
                    cursorShape: Qt.PointingHandCursor
                    onClicked: pickerRoot.category = parent.modelData.id
                }
            }
        }
    }

    // Recent symbols strip (visible when search is empty and recents exist)
    RowLayout {
        visible: pickerRoot.query.length === 0 && ShellState.recentSymbols.length > 0
        Layout.fillWidth: true
        spacing: 4

        Text {
            text: I18n.t("recentLabel") + ":"
            font.family: Theme.fontMono
            font.pixelSize: 10
            color: Theme.fgSurfaceVariant
        }

        Repeater {
            model: ShellState.recentSymbols.slice(0, 8)

            Rectangle {
                required property string modelData
                implicitWidth: 28
                implicitHeight: 26
                radius: 9
                color: recM.containsMouse
                    ? Qt.rgba(Theme.primaryContainer.r, Theme.primaryContainer.g, Theme.primaryContainer.b, 0.65)
                    : Qt.rgba(Theme.surfaceContainerHigh.r, Theme.surfaceContainerHigh.g, Theme.surfaceContainerHigh.b, 0.25)

                Text {
                    anchors.centerIn: parent
                    text: parent.modelData
                    font.family: Theme.fontIcon
                    font.pixelSize: 15
                    color: Theme.fgSurface
                }

                MouseArea {
                    id: recM
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: pickerRoot.pickSymbol(parent.modelData)
                }
            }
        }
        Item { Layout.fillWidth: true }
    }

    // Scrollable 7-column symbol grid
    GridView {
        id: symGrid
        Layout.fillWidth: true
        implicitHeight: (pickerRoot.query.length === 0 && ShellState.recentSymbols.length > 0) ? 214 : 246
        cellWidth: Math.floor(width / 7)
        cellHeight: 42
        clip: true
        boundsBehavior: Flickable.StopAtBounds
        model: pickerRoot.filteredList

        delegate: Item {
            id: tileWrap
            required property var modelData
            width: symGrid.cellWidth
            height: symGrid.cellHeight

            Rectangle {
                anchors.fill: parent
                anchors.margins: 2
                radius: 12
                color: tileM.containsMouse
                    ? Qt.rgba(Theme.primaryContainer.r, Theme.primaryContainer.g, Theme.primaryContainer.b, 0.72)
                    : Qt.rgba(Theme.surfaceContainerHigh.r, Theme.surfaceContainerHigh.g, Theme.surfaceContainerHigh.b, Theme.isDark ? 0.18 : 0.28)
                scale: tileM.containsMouse ? 1.12 : 1.0
                Behavior on scale { NumberAnimation { duration: 120; easing.type: Easing.OutBack } }

                Text {
                    anchors.centerIn: parent
                    text: tileWrap.modelData.s
                    font.family: pickerRoot.mode === "icons" ? Theme.fontIcon : Theme.fontUi
                    font.pixelSize: pickerRoot.mode === "icons" ? 18 : 20
                    color: pickerRoot.mode === "icons"
                        ? (tileM.containsMouse ? Theme.primary : Theme.fgSurface)
                        : Theme.fgSurface
                }

                MouseArea {
                    id: tileM
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onEntered: pickerRoot.hoveredName = tileWrap.modelData.k
                    onExited: if (pickerRoot.hoveredName === tileWrap.modelData.k) pickerRoot.hoveredName = ""
                    onClicked: pickerRoot.pickSymbol(tileWrap.modelData.s)
                }
            }
        }
    }

    // Bottom status bar (hovered keyword or "Copied!" feedback)
    RowLayout {
        Layout.fillWidth: true

        Text {
            Layout.fillWidth: true
            text: pickerRoot.copiedText.length > 0
                ? pickerRoot.copiedText
                : (pickerRoot.hoveredName.length > 0 ? pickerRoot.hoveredName : (pickerRoot.filteredList.length + " " + (pickerRoot.mode === "emoji" ? "emojis" : "icons")))
            font.family: Theme.fontMono
            font.pixelSize: 10
            font.bold: pickerRoot.copiedText.length > 0
            color: pickerRoot.copiedText.length > 0 ? Theme.primary : Theme.fgSurfaceVariant
            elide: Text.ElideRight
        }
    }
}
