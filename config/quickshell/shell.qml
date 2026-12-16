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

        function toggleCaptureHub(): void {
            ShellState.toggleCaptureHub();
        }

        function toggleNotes(): void {
            ShellState.toggleNotes();
        }

        function openWelcome(): void {
            ShellState.openWelcome();
        }

        function stepBrightness(delta: int): void {
            PowerService.stepBrightness(delta);
        }

        function toggleLang(): void {
            ShellState.toggleLang();
        }

        function altTabNext(): void {
            ShellState.altTabNext();
        }

        function altTabPrev(): void {
            ShellState.altTabPrev();
        }

        function altTabConfirm(): void {
            ShellState.altTabConfirm();
        }

        function toggleSysMon(): void {
            ShellState.toggleSysMon();
        }
    }

    // Invisible Desktop Click Catcher (WlrLayer.Bottom, behind Desktop Widgets: RMB = Desktop Context Menu)
    Variants {
        model: Quickshell.screens

        DesktopClickCatcher {
            required property var modelData
            screen: modelData
        }
    }

    // Desktop Layer Widgets (primary monitor only by default to save ~45MB GPU/RAM swapchain)
    Variants {
        model: Quickshell.screens

        Loader {
            required property var modelData
            readonly property bool anyWidgetEnabled: ShellState.wClock || ShellState.wWeather || ShellState.wStats || ShellState.wMedia || ShellState.wCalendar
            readonly property bool onThisScreen: ShellState.desktopWidgetsAllMonitors || (Quickshell.screens.length > 0 && Quickshell.screens[0].name === modelData.name)
            active: ShellState.showDesktopWidgets && anyWidgetEnabled && onThisScreen
            sourceComponent: DesktopWidgets {
                screen: modelData
            }
        }
    }

    // Horizontal panel bar on every monitor (Top / Bottom)
    Variants {
        model: Quickshell.screens

        Loader {
            required property var modelData
            active: ShellState.barPosition !== "left" && ShellState.barPosition !== "right"
            sourceComponent: Bar {
                screen: modelData
            }
        }
    }

    // Vertical side bar on every monitor (Left / Right)
    Variants {
        model: Quickshell.screens

        Loader {
            required property var modelData
            active: ShellState.barPosition === "left" || ShellState.barPosition === "right"
            sourceComponent: VerticalBar {
                screen: modelData
            }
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

    // Floating OSD capsule (volume / microphone / laptop brightness)
    Variants {
        model: Quickshell.screens

        Loader {
            required property var modelData
            readonly property string osdTargetScreen: PowerService.osdVisible ? PowerService.osdScreen : AudioService.osdScreen
            active: (AudioService.osdVisible || PowerService.osdVisible) && (osdTargetScreen === "" || osdTargetScreen === modelData.name)
            sourceComponent: OsdPopup {
                screen: modelData
            }
        }
    }

    // macOS Cmd+Shift+5 style Capture, Recording & Color Picker Studio HUD
    Variants {
        model: Quickshell.screens

        Loader {
            required property var modelData
            active: ShellState.captureHubOpen && (ShellState.activeScreen === "" || ShellState.activeScreen === modelData.name)
            sourceComponent: CaptureHub {
                screen: modelData
            }
        }
    }

    // Quick Glass Scratchpad / Notes (SUPER + G)
    Variants {
        model: Quickshell.screens

        Loader {
            required property var modelData
            active: ShellState.notesOpen && (ShellState.activeScreen === "" || ShellState.activeScreen === modelData.name)
            sourceComponent: QuickNotes {
                screen: modelData
            }
        }
    }

    // Interactive First-Run Welcome & Style Wizard
    Variants {
        model: Quickshell.screens

        Loader {
            required property var modelData
            active: ShellState.welcomeOpen && (ShellState.activeScreen === "" || ShellState.activeScreen === modelData.name)
            sourceComponent: WelcomeWizard {
                screen: modelData
            }
        }
    }

    // Native Liquid Glass Session Lockscreen (MUST stay mounted — never wrap WlSessionLock in a Loader
    // bound to lockScreenOpen, or destroying WlSessionLock during unlock triggers Hyprland's dead-lockscreen!)
    // WlSessionLock only instantiates WlSessionLockSurface while locked=true (0 VRAM idle).
    LockScreen {}

    // Desktop Right-Click Liquid Glass Context Menu (lazy-loaded: 0% idle GPU when closed)
    Variants {
        model: Quickshell.screens

        Loader {
            required property var modelData
            active: ShellState.desktopMenuOpen && (ShellState.desktopMenuScreen === "" || ShellState.desktopMenuScreen === modelData.name)
            sourceComponent: DesktopContextMenu {
                screen: modelData
            }
        }
    }

    // Instant Liquid Glass Alt+Tab MRU Window Switcher
    Variants {
        model: Quickshell.screens

        Loader {
            required property var modelData
            active: ShellState.altTabOpen && (ShellState.activeScreen === "" || ShellState.activeScreen === modelData.name)
            sourceComponent: AltTabSwitcher {
                screen: modelData
            }
        }
    }

    // Connected Surface System & GPU Task Monitor Popup (clicks from Bar CPU/RAM/Temp pill)
    Variants {
        model: Quickshell.screens

        Loader {
            required property var modelData
            active: ShellState.sysMonVisible && (ShellState.activeScreen === "" || ShellState.activeScreen === modelData.name)
            sourceComponent: SystemMonitorPopup {
                screen: modelData
            }
        }
    }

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
