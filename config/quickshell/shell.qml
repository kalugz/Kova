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
            if (ShellState.lockScreenOpen || ShellState.lockTransitioning) return;
            ShellState.toggleControlCenter();
        }

        function toggleWallpaperPicker(): void {
            if (ShellState.lockScreenOpen || ShellState.lockTransitioning) return;
            ShellState.toggleWallpaperPicker();
        }

        function toggleMode(): void {
            if (ShellState.lockScreenOpen || ShellState.lockTransitioning) return;
            ShellState.toggleMode();
        }

        function toggleLiquidGlass(): void {
            if (ShellState.lockScreenOpen || ShellState.lockTransitioning) return;
            ShellState.toggleLiquidGlass();
        }
        function toggleActiveWindowSurface(): void {
            if (ShellState.lockScreenOpen || ShellState.lockTransitioning) return;
            ShellState.toggleActiveWindowSurface();
        }

        function toggleLauncher(): void {
            if (ShellState.lockScreenOpen || ShellState.lockTransitioning) return;
            ShellState.toggleLauncher();
        }

        function toggleMediaPopup(): void {
            if (ShellState.lockScreenOpen || ShellState.lockTransitioning) return;
            ShellState.toggleMediaPopup();
        }

        function toggleAudioPopup(): void {
            if (ShellState.lockScreenOpen || ShellState.lockTransitioning) return;
            ShellState.toggleAudioPopup();
        }

        function toggleNotifications(): void {
            if (ShellState.lockScreenOpen || ShellState.lockTransitioning) return;
            ShellState.toggleNotifications();
        }

        function toggleClipboard(): void {
            if (ShellState.lockScreenOpen || ShellState.lockTransitioning) return;
            ShellState.toggleClipboard();
        }

        function togglePowerMenu(): void {
            if (ShellState.lockScreenOpen || ShellState.lockTransitioning) return;
            ShellState.togglePowerMenu();
        }

        function toggleCheatSheet(): void {
            if (ShellState.lockScreenOpen || ShellState.lockTransitioning) return;
            ShellState.toggleCheatSheet();
        }

        function toggleAbout(): void {
            if (ShellState.lockScreenOpen || ShellState.lockTransitioning) return;
            ShellState.toggleAbout();
        }

        function toggleSettings(): void {
            if (ShellState.lockScreenOpen || ShellState.lockTransitioning) return;
            ShellState.toggleSettings(-1);
        }

        function toggleDisks(): void {
            if (ShellState.lockScreenOpen || ShellState.lockTransitioning) return;
            ShellState.toggleDisks();
        }

        function toggleOverview(): void {
            if (ShellState.lockScreenOpen || ShellState.lockTransitioning) return;
            ShellState.toggleOverview();
        }

        function toggleEmojiPicker(): void {
            if (ShellState.lockScreenOpen || ShellState.lockTransitioning) return;
            ShellState.toggleEmojiPicker();
        }

        function openFocusPopup(): void {
            if (ShellState.lockScreenOpen || ShellState.lockTransitioning) return;
            ShellState.openFocusPopup();
        }

        function openWeatherPopup(): void {
            if (ShellState.lockScreenOpen || ShellState.lockTransitioning) return;
            ShellState.openWeatherPopup();
        }

        function lockScreen(): void {
            ShellState.lockScreen();
        }

        function toggleCaptureHub(): void {
            if (ShellState.lockScreenOpen || ShellState.lockTransitioning) return;
            ShellState.toggleCaptureHub();
        }

        function toggleNotes(): void {
            if (ShellState.lockScreenOpen || ShellState.lockTransitioning) return;
            ShellState.toggleNotes();
        }

        function toggleDashboard(): void {
            if (ShellState.lockScreenOpen || ShellState.lockTransitioning) return;
            ShellState.toggleDashboard();
        }

        function toggleAmbient(): void {
            if (ShellState.lockScreenOpen || ShellState.lockTransitioning) return;
            ShellState.toggleAmbient();
        }

        function toggleDesktopEdit(): void {
            if (ShellState.lockScreenOpen || ShellState.lockTransitioning) return;
            ShellState.toggleDesktopEditMode("desktop");
        }

        function openStudioCanvas(tab: string): void {
            if (ShellState.lockScreenOpen || ShellState.lockTransitioning) return;
            ShellState.enterDesktopEditMode(tab || "desktop");
        }

        function toggleZenMode(): void {
            if (ShellState.lockScreenOpen || ShellState.lockTransitioning) return;
            ShellState.toggleZenMode();
        }

        function togglePrismWheel(): void {
            if (ShellState.lockScreenOpen || ShellState.lockTransitioning) return;
            ShellState.togglePrismWheel();
        }

        function toggleOpticalLoupe(): void {
            if (ShellState.lockScreenOpen || ShellState.lockTransitioning) return;
            ShellState.toggleOpticalLoupe();
        }

        function openWelcome(): void {
            if (ShellState.lockScreenOpen || ShellState.lockTransitioning) return;
            ShellState.openWelcome();
        }

        function stepBrightness(delta: int): void {
            PowerService.stepBrightness(delta);
        }

        function toggleLang(): void {
            if (ShellState.lockScreenOpen || ShellState.lockTransitioning) return;
            ShellState.toggleLang();
        }

        function altTabNext(): void {
            if (ShellState.lockScreenOpen || ShellState.lockTransitioning) return;
            ShellState.altTabNext();
        }

        function altTabPrev(): void {
            if (ShellState.lockScreenOpen || ShellState.lockTransitioning) return;
            ShellState.altTabPrev();
        }

        function altTabConfirm(): void {
            if (ShellState.lockScreenOpen || ShellState.lockTransitioning) return;
            ShellState.altTabConfirm();
        }

        function toggleSysMon(): void {
            if (ShellState.lockScreenOpen || ShellState.lockTransitioning) return;
            ShellState.toggleSysMon();
        }

        function syncRecorder(): void {
            RecorderService.notifyExternalEvent();
        }

        function toggleGameMode(): void {
            if (ShellState.lockScreenOpen || ShellState.lockTransitioning) return;
            ShellState.toggleGameMode();
        }

        function toggleGameBar(): void {
            if (ShellState.lockScreenOpen || ShellState.lockTransitioning) return;
            ShellState.toggleGameBar();
        }

        function showCapturePreview(filePath: string): void {
            if (ShellState.lockScreenOpen || ShellState.lockTransitioning) return;
            ShellState.showCapturePreview(filePath);
        }

        function pinCapture(filePath: string, w: int, h: int): void {
            if (ShellState.lockScreenOpen || ShellState.lockTransitioning) return;
            ShellState.pinCapture(filePath, w, h);
        }

        function unpinCapture(): void {
            ShellState.unpinCapture();
        }

        function setGlassMode(mode: string): void {
            if (ShellState.lockScreenOpen || ShellState.lockTransitioning) return;
            ShellState.setGlassMode(mode);
        }

        function setColorPreset(preset: string): void {
            if (ShellState.lockScreenOpen || ShellState.lockTransitioning) return;
            ShellState.setColorPreset(preset);
        }

        function setBarStyle(style: string): void {
            if (ShellState.lockScreenOpen || ShellState.lockTransitioning) return;
            if (style === "pills" || style === "crown" || style === "floating" || style === "attached" || style === "island") {
                ShellState.setSetting("barStyle", style);
                if (style === "island" && (ShellState.barPosition === "left" || ShellState.barPosition === "right")) {
                    ShellState.setSetting("barPosition", "top");
                }
            }
        }

        function setBarPosition(pos: string): void {
            if (ShellState.lockScreenOpen || ShellState.lockTransitioning) return;
            if (pos === "top" || pos === "bottom" || pos === "left" || pos === "right") {
                ShellState.setSetting("barPosition", pos);
            }
        }
    }

    // Invisible Desktop Click Catcher (ONLY mounted on monitors where DesktopWidgets is NOT active
    // AND the desktop is actually visible — i.e., no tiled window covers the screen — saving ~35-70MB of empty 1080p EGL swapchains!)
    Variants {
        model: Quickshell.screens

        Loader {
            required property var modelData
            readonly property bool widgetsOnThisScreen: !ShellState.zenMode
                && ((ShellState.showDesktopWidgets && ShellState.anyDesktopWidgetEnabled) || ShellState.desktopEditMode)
                && (ShellState.desktopWidgetsAllMonitors || (Quickshell.screens.length > 0 && Quickshell.screens[0].name === modelData.name))
            readonly property bool desktopCovered: ShellState.hasTiledWindowOnScreen(modelData.name)
            readonly property bool popupNeedsDismiss: ShellState.desktopMenuOpen || ShellState.controlCenterOpen
                || ShellState.mediaPopupOpen || ShellState.audioPopupOpen || ShellState.sysMonOpen
            active: !ShellState.lockScreenOpen && !ShellState.ambientOpen && !widgetsOnThisScreen && (!desktopCovered || popupNeedsDismiss)
            sourceComponent: DesktopClickCatcher {
                screen: modelData
            }
        }
    }

    // Desktop Layer Widgets (primary monitor only by default to save ~45MB GPU/RAM swapchain;
    // also mounts on-demand when Desktop Edit Mode is triggered via SUPER + ALT + W)
    Variants {
        model: Quickshell.screens

        Loader {
            required property var modelData
            readonly property bool onThisScreen: ShellState.desktopWidgetsAllMonitors || (Quickshell.screens.length > 0 && Quickshell.screens[0].name === modelData.name)
            active: !ShellState.zenMode && ((ShellState.showDesktopWidgets && ShellState.anyDesktopWidgetEnabled) || ShellState.desktopEditMode) && onThisScreen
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
            active: !ShellState.zenMode && ShellState.barPosition !== "left" && ShellState.barPosition !== "right"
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
            active: !ShellState.zenMode && (ShellState.barPosition === "left" || ShellState.barPosition === "right")
            sourceComponent: VerticalBar {
                screen: modelData
            }
        }
    }

    // Smart auto-hide Liquid Glass Dock (primary monitor by default to save ~40MB Mesa GL context on multi-monitor;
    // also unmounts cleanly while Studio Canvas is active so the bottom mode switcher is never overlapped)
    Variants {
        model: Quickshell.screens

        Loader {
            required property var modelData
            active: !ShellState.zenMode && !ShellState.desktopEditMode && (ShellState.dockAllMonitors || (Quickshell.screens.length > 0 && Quickshell.screens[0].name === modelData.name))
            sourceComponent: Dock {
                screen: modelData
            }
        }
    }

    // Control Center, Audio/EQ, Kova Hub (MediaPopup), and System Monitor are hosted directly inside
    // Bar.qml & VerticalBar.qml as unified single-surface drawers (0.0px seam + true live window blur).

    // Wallpaper Picker (floating carousel popup on the active monitor)
    Variants {
        model: Quickshell.screens

        Loader {
            required property var modelData
            active: ShellState.wallpaperPickerOpen && (ShellState.resolvedActiveScreen === "" || ShellState.resolvedActiveScreen === modelData.name)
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
            active: ShellState.launcherOpen && (ShellState.resolvedActiveScreen === "" || ShellState.resolvedActiveScreen === modelData.name)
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
            active: ShellState.clipboardOpen && (ShellState.resolvedActiveScreen === "" || ShellState.resolvedActiveScreen === modelData.name)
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
            active: ShellState.powerMenuOpen && (ShellState.resolvedActiveScreen === "" || ShellState.resolvedActiveScreen === modelData.name)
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
            active: ShellState.cheatSheetOpen && (ShellState.resolvedActiveScreen === "" || ShellState.resolvedActiveScreen === modelData.name)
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
            active: ShellState.aboutOpen && (ShellState.resolvedActiveScreen === "" || ShellState.resolvedActiveScreen === modelData.name)
            sourceComponent: AboutPopup {
                screen: modelData
            }
        }
    }

    // Kova Studio Settings window (SUPER + , or gear icon in Control Center / Dock; smooth open & close fade)
    Variants {
        model: Quickshell.screens

        Loader {
            required property var modelData
            active: ShellState.settingsVisible && (ShellState.resolvedActiveScreen === "" || ShellState.resolvedActiveScreen === modelData.name)
            sourceComponent: SettingsWindow {
                screen: modelData
            }
        }
    }

    // Standalone Kova Disks & Storage Studio App (SUPER + R -> Kova Disks / @disks / kova-ctl disks)
    Variants {
        model: Quickshell.screens

        Loader {
            required property var modelData
            active: ShellState.disksVisible && (ShellState.resolvedActiveScreen === "" || ShellState.resolvedActiveScreen === modelData.name)
            sourceComponent: DisksStudio {
                screen: modelData
            }
        }
    }

    // Workspace Overview & Window Switcher (SUPER + Tab)
    Variants {
        model: Quickshell.screens

        Loader {
            required property var modelData
            active: ShellState.overviewOpen && (ShellState.resolvedActiveScreen === "" || ShellState.resolvedActiveScreen === modelData.name)
            sourceComponent: WindowOverview {
                screen: modelData
            }
        }
    }

    // Floating Universal OSD capsule (volume / mic / brightness / zen / game / awake / layout / profile)
    Variants {
        model: Quickshell.screens

        Loader {
            required property var modelData
            readonly property string osdTargetScreen: ShellState.resolveScreenName(
                ShellState.statusOsdVisible
                    ? ShellState.statusOsdScreen
                    : (PowerService.osdVisible ? PowerService.osdScreen : AudioService.osdScreen)
            )
            active: !ShellState.lockScreenOpen && (AudioService.osdVisible || PowerService.osdVisible || ShellState.statusOsdVisible) && (osdTargetScreen === "" || osdTargetScreen === modelData.name)
            sourceComponent: OsdPopup {
                screen: modelData
            }
        }
    }

    // Kova Bento Dashboard (SUPER + H — lazy-loaded = 0 MB idle)
    Variants {
        model: Quickshell.screens

        Loader {
            required property var modelData
            active: ShellState.dashboardOpen && (ShellState.resolvedActiveScreen === "" || ShellState.resolvedActiveScreen === modelData.name)
            sourceComponent: BentoDashboard {
                screen: modelData
            }
        }
    }

    // Kova Ambient / Music StandBy Mode (SUPER + SHIFT + A, lazy-loaded = 0 MB idle RAM)
    // Multi-monitor aware: shows full interactive stage on active monitor and companion ambient clock on secondary monitors
    Variants {
        model: Quickshell.screens

        Loader {
            required property var modelData
            readonly property bool isPrimaryAmb: ShellState.resolvedActiveScreen === "" || ShellState.resolvedActiveScreen === modelData.name
            active: ShellState.ambientOpen && (ShellState.ambientAllScreens || isPrimaryAmb)
            sourceComponent: AmbientStandby {
                screen: modelData
                isPrimary: isPrimaryAmb
            }
        }
    }

    // macOS Cmd+Shift+5 style Capture, Recording & Color Picker Studio HUD
    Variants {
        model: Quickshell.screens

        Loader {
            required property var modelData
            active: ShellState.captureHubOpen && (ShellState.resolvedActiveScreen === "" || ShellState.resolvedActiveScreen === modelData.name)
            sourceComponent: CaptureHub {
                screen: modelData
            }
        }
    }

    // Post-Capture Liquid Glass Preview Toast (lazy-loaded: 0 MB idle; Copy / Edit / Pin / Delete)
    Variants {
        model: Quickshell.screens

        Loader {
            required property var modelData
            readonly property string capPrevScreen: ShellState.resolveScreenName(ShellState.lastCaptureScreen)
            active: ShellState.lastCapturePath.length > 0 && (capPrevScreen === "" || capPrevScreen === modelData.name)
            sourceComponent: CapturePreviewToast {
                screen: modelData
            }
        }
    }

    // Always-On-Top Pinned Screenshot Reference (lazy-loaded: 0 MB idle; Region click-through outside card!)
    Variants {
        model: Quickshell.screens

        Loader {
            required property var modelData
            readonly property string pinScreen: ShellState.resolveScreenName(ShellState.pinnedCaptureScreen)
            active: ShellState.pinnedCapturePath.length > 0 && (pinScreen === "" || pinScreen === modelData.name)
            sourceComponent: PinnedCaptureOverlay {
                screen: modelData
            }
        }
    }

    // Quick Glass Scratchpad / Notes (SUPER + G)
    Variants {
        model: Quickshell.screens

        Loader {
            required property var modelData
            active: ShellState.notesOpen && (ShellState.resolvedActiveScreen === "" || ShellState.resolvedActiveScreen === modelData.name)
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
            active: ShellState.welcomeOpen && (ShellState.resolvedActiveScreen === "" || ShellState.resolvedActiveScreen === modelData.name)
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
            readonly property string menuScreen: ShellState.resolveScreenName(ShellState.desktopMenuScreen)
            active: ShellState.desktopMenuOpen && (menuScreen === "" || menuScreen === modelData.name)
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
            active: ShellState.altTabOpen && (ShellState.resolvedActiveScreen === "" || ShellState.resolvedActiveScreen === modelData.name)
            sourceComponent: AltTabSwitcher {
                screen: modelData
            }
        }
    }

    // Kova Radial Wheel — Zero-Shader 2D Canvas Radial Pie Menu (SUPER + X, lazy-loaded = 0 MB idle)
    Variants {
        model: Quickshell.screens

        Loader {
            required property var modelData
            active: ShellState.prismWheelOpen && (ShellState.resolvedActiveScreen === "" || ShellState.resolvedActiveScreen === modelData.name)
            sourceComponent: PrismWheel {
                screen: modelData
            }
        }
    }

    // Vitrum Optical Loupe — Magnifying Lens (2x..12x) + HEX/RGB/OKLCH + Pixel Ruler (SUPER + Z, 0 MB idle)
    Variants {
        model: Quickshell.screens

        Loader {
            required property var modelData
            active: ShellState.opticalLoupeOpen && ShellState.loupeImagePath.length > 0 && (ShellState.resolvedActiveScreen === "" || ShellState.resolvedActiveScreen === modelData.name)
            sourceComponent: OpticalLoupe {
                screen: modelData
            }
        }
    }

    // Lazy-Loaded In-Game HUD Game Bar (SUPER + SHIFT + G, 0 MB idle RAM & 0 idle processes)
    Variants {
        model: Quickshell.screens

        Loader {
            required property var modelData
            active: ShellState.gameBarOpen && (ShellState.resolvedActiveScreen === "" || ShellState.resolvedActiveScreen === modelData.name)
            sourceComponent: GameBar {
                screen: modelData
            }
        }
    }

    // Floating notification toasts (hidden while Control Center is open)
    Variants {
        model: Quickshell.screens

        Loader {
            required property var modelData
            readonly property string toastScreen: ShellState.resolveScreenName(NotificationService.activeScreen)
            active: NotificationService.popups.length > 0
                && !ShellState.controlCenterVisible
                && !ShellState.lockScreenOpen
                && (toastScreen === "" || toastScreen === modelData.name)
            sourceComponent: NotificationToasts {
                screen: modelData
            }
        }
    }
}
