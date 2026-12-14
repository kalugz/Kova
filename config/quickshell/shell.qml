import QtQuick
import Quickshell
import Quickshell.Io
import "services"
import "components"

ShellRoot {
    id: root

    // IPC interface invoked from Hyprland keybindings:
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

        function toggleAudioPopup(): void {
            ShellState.toggleAudioPopup();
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

        function toggleOverview(): void {
            ShellState.toggleOverview();
        }

        function toggleEmojiPicker(): void {
            ShellState.toggleEmojiPicker();
        }

        function openFocusPopup(): void {
            ShellState.openFocusPopup();
        }

        function lockScreen(): void {
            ShellState.lockScreen();
        }

        function toggleLang(): void {
            ShellState.toggleLang();
        }
    }

    // Desktop Layer Widgets (WlrLayer.Bottom — sits behind all windows)
    Variants {
        model: Quickshell.screens

        Loader {
            required property var modelData
            active: ShellState.showDesktopWidgets
            sourceComponent: DesktopWidgets {
                screen: modelData
            }
        }
    }

    // Top bar on every monitor
    Variants {
        model: Quickshell.screens

        Bar {
            required property var modelData
            screen: modelData
        }
    }

    // Smart auto-hide Liquid Glass Dock at the bottom of each monitor
    Variants {
        model: Quickshell.screens

        Dock {
            required property var modelData
            screen: modelData
        }
    }

    // Control Center (Loader stays active during the smooth collapse animation)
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

    // Connected Surface Audio & 10-Band Equalizer popup (morphs from Volume pill)
    Variants {
        model: Quickshell.screens

        Loader {
            required property var modelData
            active: ShellState.audioPopupVisible && (ShellState.activeScreen === "" || ShellState.activeScreen === modelData.name)
            sourceComponent: AudioPopup {
                screen: modelData
            }
        }
    }

    // Wallpaper Picker (floating carousel popup on the active monitor)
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

    // App Launcher (centered popup with search, calculator, and shell commands)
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

    // Clipboard Manager (legacy centered popup with image previews)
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

    // Power Menu (centered power overlay with native dim_around)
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

    // Keybindings cheat sheet (SUPER + /)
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

    // "About This System" popup (right-click Arch logo or SUPER + I)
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

    // Vitrum Settings window (SUPER + , or gear icon in Control Center / Dock)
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

    // Workspace Overview & Window Switcher (SUPER + Tab)
    Variants {
        model: Quickshell.screens

        Loader {
            required property var modelData
            active: ShellState.overviewOpen && (ShellState.activeScreen === "" || ShellState.activeScreen === modelData.name)
            sourceComponent: WindowOverview {
                screen: modelData
            }
        }
    }

    // Expanded Dynamic Island (Media + Cava / Calendar + Weather)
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

    // Floating OSD capsule (volume / microphone)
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

    // Native Liquid Glass Session Lockscreen (WlSessionLock + PAM)
    LockScreen {}

    // Floating notification toasts (hidden while Control Center is open)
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
