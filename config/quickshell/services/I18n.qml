pragma Singleton
import QtQuick
import Quickshell

Singleton {
    id: root

    readonly property string lang: ShellState.lang || "en"
    readonly property bool isPl: lang === "pl"

    readonly property var dict: ({
        en: {
            // Control Center tabs & tiles
            tabPanel: "Panel",
            tabAlerts: "Alerts",
            tabClipboard: "Clip",
            liquidGlass: "Liquid Glass",
            frostedBlur: "Frosted Blur",
            nightLight: "Night Light",
            dndOn: "DND Active",
            dndOff: "Do Not Disturb",
            darkMode: "Dark Mode",
            lightMode: "Light Mode",
            paletteTitle: "Material You Palette (Matugen)",
            record: "Record",
            wallpapers: "Wallpapers",
            power: "Power",
            clear: "Clear",
            dndEnabled: "DND: Enabled",
            noNotifications: "No notifications",
            dndModeLabel: "Do Not Disturb is on",
            searchClipboard: "Search clipboard...",
            clipboardEmpty: "Clipboard is empty",
            noMatchingItems: "No matching items",
            imageLabel: "Image",
            outputFallback: "Audio Output",
            micFallback: "Microphone",

            // Dynamic Island / Media / Calendar / Weather
            mediaTab: "Media",
            calendarTab: "Calendar",
            noPlayer: "No player",
            nothingPlaying: "Nothing playing",
            startMediaHint: "Start Spotify, Firefox, or mpv",
            mprisPlayer: "MPRIS Player",
            unknownTrack: "Unknown Track",
            loadingWeather: "Loading weather...",
            feelsLike: "Feels",
            wind: "Wind",

            // App Launcher
            searchApps: "Search apps...  (= calc, > command)",
            appsCount: "apps",
            calcHint: "Type expression, e.g. = 240 * 1.23",
            calcCopy: "Press Enter to copy result",
            cmdHint: "Type command, e.g. > hyprctl reload",
            cmdRun: "Press Enter to run in background",
            noApps: "No matching applications",
            navHint: "↑↓ Navigate",
            launchHint: "↵ Launch",
            closeHint: "Esc Close",

            // Wallpaper Picker
            randomBtn: "Random [R]",
            activeBadge: "Active",
            wallFooter: "← → / Scroll Browse   •   ↵ / Click Apply + Matugen   •   Drop files in ~/Pictures/Wallpapers",

            // Power Menu
            lock: "Lock",
            suspend: "Suspend",
            logout: "Logout",
            reboot: "Reboot",
            shutdown: "Power Off",
            powerFooter: "← → Select   •   ↵ Confirm   •   L/S/E/R/P Quick Key",
            cancelHint: "Esc Cancel",

            // Cheat Sheet
            cheatTitle: "Keybinds Cheat Sheet",
            searchShortcut: "Search shortcut...",
            cheatFooter: "Type anything to filter keybinds",
            cheatClose: "SUPER + /  or  Esc  Close",
            secShell: "Shell & Panels",
            secLook: "Appearance & Tools",
            secApps: "Applications",
            secWindows: "Windows & Workspaces",
            kbLauncher: "App Launcher (= calc, > cmd)",
            kbControl: "Control Center (audio, themes, clip)",
            kbIsland: "Dynamic Island (media, calendar, weather)",
            kbWall: "Wallpaper Picker 3D (Serpantinum)",
            kbNotif: "Notification Center (history + DND)",
            kbClip: "Clipboard History (text + images)",
            kbPower: "Power Menu (session / shutdown)",
            kbSheet: "This keybinds cheat sheet",
            kbGame: "Game Mode (zero blur / anims / gaps)",
            kbGlass: "Toggle Liquid Glass ↔ Frosted Blur",
            kbThemeMode: "Toggle Dark ↔ Light mode",
            kbShot: "Region screenshot + Satty editor",
            kbRec: "Record screen (+ Alt = region)",
            kbPicker: "Color Picker (copies HEX)",
            kbLock: "Instant lockscreen (Hyprlock)",
            kbTerm: "Kitty terminal (or SUPER + Enter)",
            kbBrowser: "Firefox browser",
            kbEditor: "Neovim editor (in Kitty)",
            kbVolScroll: "Scroll volume on bar (click = mute)",
            kbDndClick: "Right-click bell for Do Not Disturb",
            kbCloseWin: "Close active window",
            kbFloat: "Toggle floating window",
            kbFull: "Toggle fullscreen",
            kbSplit: "Toggle dwindle split",
            kbFocus: "Move focus between windows",
            kbWs: "Switch workspace (+ Shift moves window)",
            kbScratch: "Scratchpad (+ Alt moves window)",
            kbMouseWin: "Drag / resize window with mouse",

            // Misc
            dockEmpty: "Dock",
            aboutTitle: "About This System",
            aboutQuote: "Linux is the open-source operating system kernel first created by Linus Torvalds in 1991. Paired with Arch Linux, Hyprland (Lua), and Quickshell, it powers Vitrum.",
            aboutCopy: "Copy specs",
            aboutCopied: "Copied!",
            kbAbout: "About This System (or RMB on Arch logo)"
        },
        pl: {
            tabPanel: "Panel",
            tabAlerts: "Alerty",
            tabClipboard: "Schowek",
            liquidGlass: "Liquid Glass",
            frostedBlur: "Frosted Blur",
            nightLight: "Night Light",
            dndOn: "DND aktywne",
            dndOff: "Nie przeszk.",
            darkMode: "Tryb ciemny",
            lightMode: "Tryb jasny",
            paletteTitle: "Paleta Material You (Matugen)",
            record: "Nagraj",
            wallpapers: "Tapety",
            power: "Zasilanie",
            clear: "Wyczyść",
            dndEnabled: "DND: Włączone",
            noNotifications: "Brak powiadomień",
            dndModeLabel: "Tryb Nie przeszkadzać",
            searchClipboard: "Szukaj w schowku...",
            clipboardEmpty: "Schowek jest pusty",
            noMatchingItems: "Brak pasujących wpisów",
            imageLabel: "Obraz",
            outputFallback: "Wyjście audio",
            micFallback: "Mikrofon",

            mediaTab: "Media",
            calendarTab: "Kalendarz",
            noPlayer: "Brak odtwarzacza",
            nothingPlaying: "Nic teraz nie gra",
            startMediaHint: "Włącz Spotify, Firefox lub mpv",
            mprisPlayer: "Odtwarzacz MPRIS",
            unknownTrack: "Nieznany utwór",
            loadingWeather: "Ładowanie pogody...",
            feelsLike: "Odczuw.",
            wind: "Wiatr",

            searchApps: "Szukaj aplikacji...  (= kalkulator, > komenda)",
            appsCount: "apek",
            calcHint: "Wpisz działanie, np. = 240 * 1.23",
            calcCopy: "Enter kopiuje wynik do schowka",
            cmdHint: "Wpisz polecenie, np. > hyprctl reload",
            cmdRun: "Enter uruchamia w tle (bash)",
            noApps: "Brak pasujących aplikacji",
            navHint: "↑↓ Nawigacja",
            launchHint: "↵ Uruchom",
            closeHint: "Esc Zamknij",

            randomBtn: "Losowa [R]",
            activeBadge: "Aktywna",
            wallFooter: "← → / Scroll Przeglądaj   •   ↵ / Klik Zastosuj + Matugen   •   Wrzuć własne do ~/Pictures/Wallpapers",

            lock: "Zablokuj",
            suspend: "Uśpij",
            logout: "Wyloguj",
            reboot: "Restart",
            shutdown: "Wyłącz",
            powerFooter: "← → Wybierz   •   ↵ Zatwierdź   •   L/S/E/R/P Szybki klawisz",
            cancelHint: "Esc Anuluj",

            cheatTitle: "Ściągawka skrótów",
            searchShortcut: "Szukaj skrótu...",
            cheatFooter: "Wpisz dowolną frazę, żeby przefiltrować skróty",
            cheatClose: "SUPER + /  lub  Esc  Zamknij",
            secShell: "Shell i Panele",
            secLook: "Wygląd i Narzędzia",
            secApps: "Aplikacje",
            secWindows: "Okna i Obszary Robocze",
            kbLauncher: "App Launcher (= kalkulator, > komendy)",
            kbControl: "Control Center (audio, motywy, schowek)",
            kbIsland: "Dynamic Island (media, kalendarz, pogoda)",
            kbWall: "Karuzela tapet 3D (Serpantinum)",
            kbNotif: "Centrum Powiadomień (historia + DND)",
            kbClip: "Historia schowka (tekst + obrazki)",
            kbPower: "Power Menu (zasilanie / sesja)",
            kbSheet: "Ta ściągawka skrótów",
            kbGame: "Game Mode (wyłącza blur, animacje, gapy)",
            kbGlass: "Przełącznik Liquid Glass ↔ Frosted Blur",
            kbThemeMode: "Przełącznik trybu Dark ↔ Light",
            kbShot: "Screenshot wycinka + edytor Satty",
            kbRec: "Nagrywaj ekran (+ Alt = wycinek)",
            kbPicker: "Color Picker (kopiuje HEX do schowka)",
            kbLock: "Natychmiastowa blokada (Hyprlock)",
            kbTerm: "Terminal Kitty (też SUPER + Enter)",
            kbBrowser: "Przeglądarka Firefox",
            kbEditor: "Edytor Neovim (w Kitty)",
            kbVolScroll: "Scroll głośności na pasku (klik = mute)",
            kbDndClick: "PPM na dzwonek = Nie przeszkadzać (DND)",
            kbCloseWin: "Zamknij aktywne okno",
            kbFloat: "Okno pływające (toggle float)",
            kbFull: "Pełny ekran (fullscreen)",
            kbSplit: "Zmień podział okien (dwindle split)",
            kbFocus: "Przenieś focus między oknami",
            kbWs: "Przełącz obszar roboczy (+ Shift przenosi)",
            kbScratch: "Scratchpad (+ Alt przenosi okno)",
            kbMouseWin: "Przesuwanie / zmiana rozmiaru okna",

            dockEmpty: "Dock",
            aboutTitle: "O tym systemie",
            aboutQuote: "Linux to otwartoźródłowe jądro systemu operacyjnego stworzone przez Linusa Torvaldsa w 1991 roku. W połączeniu z Arch Linux, Hyprland (Lua) i Quickshell napędza Vitrum.",
            aboutCopy: "Kopiuj info",
            aboutCopied: "Skopiowano!",
            kbAbout: "O tym systemie (lub PPM w logo Arch)"
        }
    })

    readonly property var months: isPl
        ? ["Styczeń", "Luty", "Marzec", "Kwiecień", "Maj", "Czerwiec", "Lipiec", "Sierpień", "Wrzesień", "Październik", "Listopad", "Grudzień"]
        : ["January", "February", "March", "April", "May", "June", "July", "August", "September", "October", "November", "December"]

    readonly property var weekdays: isPl
        ? ["Pn", "Wt", "Śr", "Cz", "Pt", "So", "Nd"]
        : ["Mo", "Tu", "We", "Th", "Fr", "Sa", "Su"]

    function t(key) {
        const table = dict[lang] || dict.en;
        return table[key] !== undefined ? table[key] : (dict.en[key] || key);
    }

    function weatherDesc(code) {
        const plMap = {
            0: "Bezchmurnie", 1: "Głównie pogodnie", 2: "Częściowe zachmurzenie", 3: "Pochmurno",
            45: "Mgła", 48: "Mgła", 51: "Mżawka", 53: "Mżawka", 55: "Mżawka",
            56: "Marznąca mżawka", 57: "Marznąca mżawka", 61: "Słaby deszcz", 63: "Deszcz", 65: "Silny deszcz",
            66: "Marznący deszcz", 67: "Marznący deszcz", 71: "Słaby śnieg", 73: "Śnieg", 75: "Silny śnieg",
            77: "Śnieg ziarnisty", 80: "Przelotny deszcz", 81: "Przelotny deszcz", 82: "Przelotny deszcz",
            85: "Przelotny śnieg", 86: "Przelotny śnieg", 95: "Burza", 96: "Burza", 99: "Burza"
        };
        const enMap = {
            0: "Clear sky", 1: "Mainly clear", 2: "Partly cloudy", 3: "Overcast",
            45: "Fog", 48: "Fog", 51: "Light drizzle", 53: "Drizzle", 55: "Dense drizzle",
            56: "Freezing drizzle", 57: "Freezing drizzle", 61: "Light rain", 63: "Rain", 65: "Heavy rain",
            66: "Freezing rain", 67: "Freezing rain", 71: "Light snow", 73: "Snow", 75: "Heavy snow",
            77: "Snow grains", 80: "Rain showers", 81: "Rain showers", 82: "Heavy showers",
            85: "Snow showers", 86: "Snow showers", 95: "Thunderstorm", 96: "Thunderstorm", 99: "Thunderstorm"
        };
        const map = isPl ? plMap : enMap;
        return map[code] || (isPl ? "Pogoda" : "Weather");
    }
}
