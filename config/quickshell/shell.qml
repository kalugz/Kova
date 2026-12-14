import QtQuick
import Quickshell
import Quickshell.Io
import "services"
import "components"

ShellRoot {
    id: root

    // Interfejs IPC wywoływany ze skrótów Hyprland:
    // qs ipc call shell toggleControlCenter
    // qs ipc call shell toggleWallpaperPicker
    // qs ipc call shell toggleMode
    // qs ipc call shell toggleLiquidGlass
    IpcHandler {
        target: "shell"

        function toggleControlCenter(): void {
            ShellState.toggleControlCenter();
        }

        function toggleWallpaperPicker(): void {
            ShellState.toggleWallpaperPicker();
        }

        function toggleMode(): void {
            ShellState.toggleMode();
        }

        function toggleLiquidGlass(): void {
            ShellState.toggleLiquidGlass();
        }

        function toggleLauncher(): void {
            ShellState.toggleLauncher();
        }

        function toggleMediaPopup(): void {
            ShellState.toggleMediaPopup();
        }

        function toggleNotifications(): void {
            ShellState.toggleNotifications();
        }

        function toggleClipboard(): void {
            ShellState.toggleClipboard();
        }

        function togglePowerMenu(): void {
            ShellState.togglePowerMenu();
        }

        function toggleCheatSheet(): void {
            ShellState.toggleCheatSheet();
        }

        function toggleAbout(): void {
            ShellState.toggleAbout();
        }

        function toggleSettings(): void {
            ShellState.toggleSettings(0);
        }

        function toggleLang(): void {
            ShellState.toggleLang();
        }
    }

    // Pasek na każdym monitorze
    Variants {
        model: Quickshell.screens

        Bar {
            required property var modelData
            screen: modelData
        }
    }

    // Auto-hide Liquid Glass Dock u dołu każdego monitora
    Variants {
        model: Quickshell.screens

        Dock {
            required property var modelData
            screen: modelData
        }
    }

    // Control Center (Loader aktywny też na czas płynnego zwijania!)
    Variants {
        model: Quickshell.screens

        Loader {
            required property var modelData
            active: ShellState.controlCenterVisible && (ShellState.activeScreen === "" || ShellState.activeScreen === modelData.name)
            sourceComponent: ControlCenter {
                screen: modelData
            }
        }
    }

    // Wallpaper Picker (pływający popup na aktywnym monitorze)
    Variants {
        model: Quickshell.screens

        Loader {
            required property var modelData
            active: ShellState.wallpaperPickerOpen && (ShellState.activeScreen === "" || ShellState.activeScreen === modelData.name)
            sourceComponent: WallpaperPicker {
                screen: modelData
            }
        }
    }

    // App Launcher (wyśrodkowany popup z wyszukiwarką, kalkulatorem i komendami)
    Variants {
        model: Quickshell.screens

        Loader {
            required property var modelData
            active: ShellState.launcherOpen && (ShellState.activeScreen === "" || ShellState.activeScreen === modelData.name)
            sourceComponent: AppLauncher {
                screen: modelData
            }
        }
    }

    // Clipboard Manager (wyśrodkowany popup historii schowka + podgląd obrazków)
    Variants {
        model: Quickshell.screens

        Loader {
            required property var modelData
            active: ShellState.clipboardOpen && (ShellState.activeScreen === "" || ShellState.activeScreen === modelData.name)
            sourceComponent: ClipboardPopup {
                screen: modelData
            }
        }
    }

    // Power Menu (wyśrodkowane menu zasilania z natywnym dim_around)
    Variants {
        model: Quickshell.screens

        Loader {
            required property var modelData
            active: ShellState.powerMenuOpen && (ShellState.activeScreen === "" || ShellState.activeScreen === modelData.name)
            sourceComponent: PowerMenu {
                screen: modelData
            }
        }
    }

    // Ściągawka skrótów klawiszowych (SUPER + /)
    Variants {
        model: Quickshell.screens

        Loader {
            required property var modelData
            active: ShellState.cheatSheetOpen && (ShellState.activeScreen === "" || ShellState.activeScreen === modelData.name)
            sourceComponent: CheatSheet {
                screen: modelData
            }
        }
    }

    // Popup "About This System" (PPM w logo Arch lub SUPER + I)
    Variants {
        model: Quickshell.screens

        Loader {
            required property var modelData
            active: ShellState.aboutOpen && (ShellState.activeScreen === "" || ShellState.activeScreen === modelData.name)
            sourceComponent: AboutPopup {
                screen: modelData
            }
        }
    }

    // Rozbudowane Ustawienia Vitrum (SUPER + , albo koło zębate w Control Center / Docku)
    Variants {
        model: Quickshell.screens

        Loader {
            required property var modelData
            active: ShellState.settingsOpen && (ShellState.activeScreen === "" || ShellState.activeScreen === modelData.name)
            sourceComponent: SettingsWindow {
                screen: modelData
            }
        }
    }

    // Rozwinięta wyspa Dynamic Island (Media Popup + Cava)
    Variants {
        model: Quickshell.screens

        Loader {
            required property var modelData
            active: ShellState.mediaPopupVisible && (ShellState.activeScreen === "" || ShellState.activeScreen === modelData.name)
            sourceComponent: MediaPopup {
                screen: modelData
            }
        }
    }

    // Pływająca kapsuła OSD (głośność / mikrofon)
    Variants {
        model: Quickshell.screens

        Loader {
            required property var modelData
            active: AudioService.osdVisible && (AudioService.osdScreen === "" || AudioService.osdScreen === modelData.name)
            sourceComponent: OsdPopup {
                screen: modelData
            }
        }
    }

    // Pływające toasty powiadomień (ukryte gdy otwarty Control Center)
    Variants {
        model: Quickshell.screens

        Loader {
            required property var modelData
            active: NotificationService.popups.length > 0
                && !ShellState.controlCenterVisible
                && (NotificationService.activeScreen === "" || NotificationService.activeScreen === modelData.name)
            sourceComponent: NotificationToasts {
                screen: modelData
            }
        }
    }
}
