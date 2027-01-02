import QtQuick
import QtQuick.Layouts
import QtQuick.Effects
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import "../services"

PanelWindow {
    id: win

    // Kova Studio — Material 3 Expressive Tonal Settings Hub
    // Pure Frosted (Kawase) & Solid Matte • Zero Liquid Glass • Zero border/box soup
    // Lazy-loaded via ShellState.settingsOpen (0 MB idle RAM when closed)
    WlrLayershell.namespace: "quickshell-glass-settings"
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.keyboardFocus: ShellState.settingsOpen ? WlrKeyboardFocus.OnDemand : WlrKeyboardFocus.None
    exclusionMode: ExclusionMode.Ignore

    implicitWidth: Math.min(1060, Math.max(740, (screen ? screen.width : 1920) - 48))
    implicitHeight: Math.min(720, Math.max(520, (screen ? screen.height : 1080) - 64))
    color: "transparent"

    function restoreFastfetchBackup() {
        fastfetchRestoreProc.running = false;
        fastfetchRestoreProc.running = true;
    }

    function tabSourceFor(tabIdx) {
        switch (Number(tabIdx)) {
            case -1: return "settings/TabHome.qml";
            case 0:  return "settings/Tab00Appearance.qml";
            case 1:  return "settings/Tab01Colors.qml";
            case 2:  return "settings/Tab02PanelDock.qml";
            case 3:  return "settings/Tab03Widgets.qml";
            case 4:  return "settings/Tab04Audio.qml";
            case 5:  return "settings/Tab05Equalizer.qml";
            case 6:  return "settings/Tab06Display.qml";
            case 7:  return "settings/Tab07Network.qml";
            case 8:  return "settings/Tab08Weather.qml";
            case 9:  return "settings/Tab09System.qml";
            case 10: return "settings/Tab10Profiles.qml";
            case 11: return "settings/Tab11Windows.qml";
            case 12: return "settings/Tab12Notifications.qml";
            case 13: return "settings/Tab13Keybinds.qml";
            case 14: return "settings/Tab14Lockscreen.qml";
            case 15: return "settings/Tab15Fastfetch.qml";
            case 16: return "settings/Tab16Disks.qml";
            default: return "settings/TabHome.qml";
        }
    }

    property bool entered: false
    readonly property bool isShown: win.entered && ShellState.settingsOpen
    property int prevTab: -1
    property string hoveredRailLabel: ""
    property real hoveredRailY: 0
    property string searchQuery: ""
    property bool searchExpanded: false
    property string profileNameDraft: ""
    property string studioBackupPathDraft: "~/kova-profile.json"
    property string ruleClassDraft: ""
    property bool ruleFloatDraft: true
    property bool ruleCenterDraft: true
    property bool ruleNoBlurDraft: false
    property real ruleOpacityDraft: 0.0
    property int ruleWsDraft: 0
    property bool kbModSuper: true
    property bool kbModShift: false
    property bool kbModCtrl: false
    property bool kbModAlt: false
    property string kbKeyDraft: ""
    property string kbActionTypeDraft: "exec"
    property string kbCmdDraft: ""
    property string kbDescDraft: ""
    property string kbFilterDraft: ""
    property string notifMuteAppDraft: ""
    property string lockGreetingDraft: ShellState.lockGreeting || ""
    property string wifiPasswordSsid: ""
    property int barSubTab: 0 // 0 = Panel & Slots, 1 = Dock & Apps, 2 = Control Center
    property string dockAppQuery: ""
    property string hexDraft: ShellState.customAccent || ""
    property bool motionPreviewToggled: false

    // On-demand Display & Monitor Manager + optional ddcutil state
    property var displayMonitors: []
    property var displayProfiles: []
    property var displayWorkspaces: ({})
    property bool displayWsPersistent: false
    property string dispProfileDraft: ""
    property bool hasDdcutil: false
    property bool ddcProbing: false
    property bool ddcProbedOnce: false
    property var ddcDisplays: []
    property string ddcReason: ""
    property string dispToastMsg: ""
    property int pendingDdcNum: -1
    property int pendingDdcVal: 50

    function refreshDisplays() {
        if (!Compositor.isHyprland || !ShellState.displayPanelEnabled) return;
        if (!dispListProc.running) dispListProc.running = true;
    }

    function probeDdcDisplays() {
        if (!hasDdcutil || ddcProbing || ddcProbeProc.running) return;
        ddcProbing = true;
        ddcProbeProc.running = true;
    }

    function applyMonitorCfg(mon, newMode, newPos, newScale, newVrr) {
        if (!Compositor.isHyprland) return;
        const script = ShellState.bin("qs-display");
        Quickshell.execDetached([
            script, "apply", mon.name, newMode, newPos, String(newScale), newVrr ? "1" : "0"
        ]);
        dispRefreshAfterTimer.restart();
    }

    function toggleMonitorEnabled(mon) {
        if (!Compositor.isHyprland) return;
        if (!mon || (!mon.disabled && !mon.canDisable)) return;
        const script = ShellState.bin("qs-display");
        Quickshell.execDetached([script, "toggle", mon.name, mon.disabled ? "enable" : "disable"]);
        dispRefreshAfterTimer.restart();
    }

    function saveMonitorsLua() {
        if (!Compositor.isHyprland) return;
        if (!dispSaveProc.running) dispSaveProc.running = true;
    }

    function applyDisplayPreset(presetId) {
        if (!Compositor.isHyprland) return;
        Quickshell.execDetached([ShellState.bin("qs-display"), "preset", presetId]);
        win.dispToastMsg = I18n.t("dispProfileAppliedToast");
        dispToastTimer.restart();
        dispRefreshAfterTimer.restart();
    }

    function saveDisplayProfile() {
        if (!Compositor.isHyprland) return;
        const nm = String(win.dispProfileDraft || "").trim();
        Quickshell.execDetached([ShellState.bin("qs-display"), "profile-save", nm || "Custom"]);
        win.dispProfileDraft = "";
        win.dispToastMsg = I18n.t("dispProfileSavedToast");
        dispToastTimer.restart();
        dispRefreshAfterTimer.restart();
    }

    function applyDisplayProfile(profId) {
        if (!Compositor.isHyprland) return;
        Quickshell.execDetached([ShellState.bin("qs-display"), "profile-apply", String(profId)]);
        win.dispToastMsg = I18n.t("dispProfileAppliedToast");
        dispToastTimer.restart();
        dispRefreshAfterTimer.restart();
    }

    function deleteDisplayProfile(profId) {
        if (!Compositor.isHyprland) return;
        Quickshell.execDetached([ShellState.bin("qs-display"), "profile-delete", String(profId)]);
        dispRefreshAfterTimer.restart();
    }

    function cycleWorkspaceMonitor(wsNum) {
        if (!Compositor.isHyprland) return;
        const mons = (win.displayMonitors || []).map(m => String(m.name || "")).filter(n => n.length > 0);
        const cur = String((win.displayWorkspaces && win.displayWorkspaces[String(wsNum)]) || "");
        let next = "auto";
        if (!cur) {
            next = mons.length > 0 ? mons[0] : "auto";
        } else {
            const idx = mons.indexOf(cur);
            if (idx >= 0 && idx + 1 < mons.length) next = mons[idx + 1];
            else next = "auto";
        }
        Quickshell.execDetached([ShellState.bin("qs-display"), "ws-set", String(wsNum), next]);
        dispRefreshAfterTimer.restart();
    }

    function applyWorkspacePreset(presetId) {
        if (!Compositor.isHyprland) return;
        Quickshell.execDetached([ShellState.bin("qs-display"), "ws-preset", presetId]);
        dispRefreshAfterTimer.restart();
    }

    function toggleWorkspacePersistent() {
        if (!Compositor.isHyprland) return;
        const next = !win.displayWsPersistent;
        Quickshell.execDetached([ShellState.bin("qs-display"), "ws-persistent", next ? "1" : "0"]);
        dispRefreshAfterTimer.restart();
    }

    function scheduleDdcBrightness(dispNum, pct) {
        pendingDdcNum = dispNum;
        pendingDdcVal = Math.max(0, Math.min(100, Math.round(pct)));
        PowerService.showExternalBrightnessOsd(pendingDdcVal);
        ddcApplyTimer.restart();
    }

    function barModuleMeta(modId) {
        const map = {
            launcher:   { icon: ShellState.distroIcon, label: I18n.t("modLauncher") },
            workspaces: { icon: "󰖯", label: I18n.t("modWorkspaces") },
            stats:      { icon: "󰻠", label: I18n.t("modStats") },
            island:     { icon: "󰝚", label: I18n.t("modCenter") },
            focus:      { icon: "󱎫", label: I18n.t("wFocusLabel") },
            rec:        { icon: "󰑊", label: "REC" },
            game:       { icon: "󰊴", label: I18n.t("gameMode") },
            updates:    { icon: "󰏔", label: I18n.t("modUpdates") },
            tray:       { icon: "󰀻", label: I18n.t("modTray") },
            controls:   { icon: "󰘮", label: "System & Controls" }
        };
        return map[modId] || { icon: "󰀻", label: String(modId) };
    }

    readonly property var ccActionCatalog: [
        { id: "record",     icon: "󰑊", label: "Record" },
        { id: "capture",    icon: "󰄀", label: I18n.t("capShort") },
        { id: "wallpapers", icon: "󰸉", label: I18n.t("wallpapers") },
        { id: "loupe",      icon: "󰍉", label: "Loupe" },
        { id: "picker",     icon: "󰈊", label: "Color HEX" },
        { id: "notes",      icon: "󰠮", label: I18n.t("wNotesLabel") },
        { id: "overview",   icon: "󰕮", label: "Overview" },
        { id: "wheel",      icon: "󰖨", label: "Wheel" },
        { id: "terminal",   icon: "󰆍", label: "Terminal" },
        { id: "cheatsheet", icon: "󰌌", label: "Keybinds" },
        { id: "settings",   icon: "󰒓", label: "Studio" },
        { id: "lock",       icon: "󰌾", label: "Lock" }
    ]

    function ccActionMeta(id) {
        for (let i = 0; i < ccActionCatalog.length; i++) {
            if (ccActionCatalog[i].id === id) return ccActionCatalog[i];
        }
        return { id: id, icon: "󰀻", label: String(id) };
    }

    readonly property var availableDockApps: {
        const q = dockAppQuery.trim().toLowerCase();
        const all = [...DesktopEntries.applications.values].filter(a => a && !a.noDisplay && a.name);
        const filtered = q.length === 0
            ? all
            : all.filter(a =>
                (a.name || "").toLowerCase().includes(q) ||
                (a.id || "").toLowerCase().includes(q) ||
                (a.genericName || "").toLowerCase().includes(q)
            );
        filtered.sort((a, b) => a.name.localeCompare(b.name));
        return filtered.slice(0, 32);
    }

    readonly property var navItems: [
        { idx: 0, grp: "appear", icon: "󰂵", label: I18n.t("setTabGlass"),   kw: "appearance frosted solid blur opacity density compact comfortable corners sharp soft pill font typography google sans plus jakarta outfit dm sans inter jetbrains czcionka cursor pointer size color tint theme hyprcursor xcursor kursor popup attached floating motion animation spring bezier curve stiffness damping bouncy minimal instant snappy smooth popin slide fade gnomed rounding gaps game mode wheel loupe" },
        { idx: 1, grp: "appear", icon: "󰏘", label: I18n.t("setTabTheme"),   kw: "colors color studio accent hex vibrancy dark light matugen catppuccin tokyo night gruvbox nord dracula rose pine everforest kanagawa wallpaper slideshow firefox spicetify spotify kitty nvim gtk qt6 btop cava app theming" },
        { idx: 2, grp: "work",   icon: "󰘮", label: I18n.t("setTabBar"),     kw: "bar panel slot order left center right top bottom pills sculpted floating attached island notch height workspace launcher dock apps pin control center side sheet actions lyrics clock" },
        { idx: 3, grp: "work",   icon: "󰖲", label: I18n.t("setTabWidgets"), kw: "desktop widgets edit mode drag resize scale undo lyrics visualizer cava photo frame scallop countdown world clock weather stats media calendar focus pomodoro notes sticky quick launch arrange layout" },
        { idx: 4, grp: "hw",     icon: "󰕾", label: I18n.t("setTabAudio"),   kw: "audio volume speaker microphone mixer app streams pipewire" },
        { idx: 5, grp: "hw",     icon: "󰺢", label: I18n.t("setTabEq"),      kw: "equalizer eq 10-band bass treble vocal rock gaming json import export auto profile device" },
        { idx: 6, grp: "hw",     icon: "󰍹", label: I18n.t("setTabDisplay"), kw: "display monitor screen hz refresh rate scale vrr night light warmth temperature ddcutil brightness nwg-displays" },
        { idx: 7, grp: "hw",     icon: "󰖩", label: I18n.t("setTabNetwork"), kw: "wifi wi-fi wireless network ssid bluetooth bt pair connect battery" },
        { idx: 8, grp: "sys",    icon: "󰖐", label: I18n.t("setTabWeather"), kw: "weather city location latitude longitude language english polski french german spanish keyboard layout azerty qwertz xkb region" },
        { idx: 9, grp: "sys",    icon: ShellState.distroIcon, label: I18n.t("setTabSystem"), kw: "system about keybinds cheat sheet reload hyprland sync update release version changelog github kova restart shell doctor device desktop laptop welcome" },
        { idx: 10, grp: "appear", icon: "󰆓", label: I18n.t("setTabProfiles"), kw: "profiles preset snapshot save look wallpaper export import json backup switch theme" },
        { idx: 11, grp: "work",   icon: "󰖲", label: I18n.t("setTabWindows"), kw: "windows borders thickness angle shadows tiling dwindle master focus follows mouse touchpad sensitivity window rules opacity float workspace" },
        { idx: 12, grp: "work",   icon: "󰂚", label: I18n.t("setTabNotifications"), kw: "notifications toast alerts position timeout compact privacy sound mute app dnd" },
        { idx: 13, grp: "work",   icon: "󰌌", label: I18n.t("setTabKeybinds"), kw: "keybinds shortcuts hotkeys super bind exec dispatch hyprland custom editor" },
        { idx: 14, grp: "appear", icon: "󰌾", label: I18n.t("setTabLockscreen"), kw: "lockscreen lock depth glebia głębia mountain cutout ios parallax rembg clock stacked horizontal minimal size position top center bottom date format battery avatar media weather blur dim greeting" },
        { idx: 15, grp: "appear", icon: "󰆍", label: I18n.t("setTabFastfetch"), kw: "fastfetch neofetch fetch terminal ascii preset minimal compact kova full specs image matugen preview" },
        { idx: 16, grp: "hw",     icon: "󰋊", label: I18n.t("setTabDisks"),     kw: "disks dyski storage drives nvme ssd hdd usb mount unmount eject partitions temperature smart udisks" }
    ]

    readonly property var searchIndex: [
        { tab: 10, sub: -1, icon: "󰆓", label: I18n.t("setTabProfiles") + " (" + I18n.t("profSaveTitle") + ")", subLbl: I18n.t("setTabProfiles"), kw: "profile profiles snapshot save look wallpaper banner export import json" },
        { tab: 11, sub: -1, icon: "󰖲", label: I18n.t("winCardStyle") + " & " + I18n.t("winCardRules"), subLbl: I18n.t("setTabWindows"), kw: "windows borders shadow range dwindle master focus mouse touchpad window rule float opacity workspace" },
        { tab: 12, sub: -1, icon: "󰂚", label: I18n.t("notifCardPos") + " & " + I18n.t("notifCardMuted"), subLbl: I18n.t("setTabNotifications"), kw: "notifications toast position top bottom center timeout compact privacy sound mute app" },
        { tab: 13, sub: -1, icon: "󰌌", label: I18n.t("kbCardAdd"), subLbl: I18n.t("setTabKeybinds"), kw: "keybinds shortcuts hotkeys custom bind editor super shift ctrl alt" },
        { tab: 14, sub: -1, icon: "󰌾", label: I18n.t("lockCardLook"), subLbl: I18n.t("setTabLockscreen"), kw: "lockscreen lock clock stacked horizontal minimal size position date format battery avatar media weather blur dim greeting" },
        { tab: 14, sub: -1, icon: "󰋫", label: I18n.t("lockDepthTitle"), subLbl: I18n.t("setTabLockscreen"), kw: "depth glebia głębia lockscreen clock behind wallpaper mountain peak cutout horizon rembg sddm ios parallax" },
        { tab: 14, sub: -1, icon: "󰖔", label: I18n.t("lockAmbientTitle"), subLbl: I18n.t("setTabLockscreen"), kw: "ambient lock two stage two-stage idle clean esc lockscreen fido2 pam" },
        { tab: 3,  sub: -1, icon: "󰇘", label: I18n.t("deskEditTitle"), subLbl: I18n.t("studioOpenBtn"), kw: "studio canvas desktop lockscreen dock visual editor shapes flower scallop opacity lock undo redo" },
        { tab: 14, sub: -1, icon: "󰍂", label: I18n.t("sddmCardTitle"), subLbl: I18n.t("setTabLockscreen"), kw: "sddm login greeter display manager matugen theme sync preview boot screen depth" },
        { tab: 15, sub: -1, icon: "󰆍", label: I18n.t("setTabFastfetch"), subLbl: I18n.t("setGrpAppear"), kw: "fastfetch neofetch fetch terminal ascii preset minimal compact kova full specs custom image matugen preview" },
        { tab: 0, sub: -1, icon: "󰏘", label: I18n.t("bundleCardTitle"), subLbl: I18n.t("setTabGlass"), kw: "bundle bundles one click 1-click theme expressive terminal frost neon minimal espresso revert pakiet motyw" },
        { tab: 0, sub: -1, icon: "󰂵", label: I18n.t("glassSilk") + " / " + I18n.t("glassSolid"), subLbl: I18n.t("setTabGlass"), kw: "frosted solid matte blur opacity surface" },
        { tab: 0, sub: -1, icon: "󰘖", label: I18n.t("setDensity") + " & " + I18n.t("setCorners"), subLbl: I18n.t("setTabGlass"), kw: "density compact comfortable corner sharp soft pill radius" },
        { tab: 0, sub: -1, icon: "󰛖", label: I18n.t("setFontUi") + " & " + I18n.t("setFontMono"), subLbl: I18n.t("setTabGlass"), kw: "font typography inter jetbrains mono sans family" },
        { tab: 0, sub: -1, icon: "󰇀", label: I18n.t("setCardCursor"), subLbl: I18n.t("setTabGlass"), kw: "cursor pointer mouse theme size color tint hex matugen outline hyprcursor xcursor vimix adwaita kursor kolor" },
        { tab: 0, sub: -1, icon: "󰀻", label: I18n.t("setCardIcons"), subLbl: I18n.t("setTabGlass"), kw: "icon icons theme pack gtk gtk3 gtk4 qt6 qt6ct adwaita papirus tela colloid ikony" },
        { tab: 0, sub: -1, icon: "󱐋", label: I18n.t("setCardMotion"), subLbl: I18n.t("setTabGlass"), kw: "animation motion speed bezier curve cubic instant snappy smooth bouncy minimal spring stiffness damping window workspace layer style popin slide fade gnomed" },
        { tab: 0, sub: -1, icon: "󰊴", label: I18n.t("setAutoGameMode"), subLbl: I18n.t("setTabGlass"), kw: "game mode auto fullscreen gamescope fps" },
        { tab: 0, sub: -1, icon: "󰍉", label: I18n.t("setOpticalLoupe") + " & " + I18n.t("setPrismWheel"), subLbl: I18n.t("setTabGlass"), kw: "loupe magnifier ruler radial wheel super x z" },
        { tab: 1, sub: -1, icon: "󰈊", label: I18n.t("setCustomAccent") + " & " + I18n.t("setAccentVibrancy"), subLbl: I18n.t("setTabTheme"), kw: "custom accent color hex picker swatch vibrancy saturation" },
        { tab: 1, sub: -1, icon: "󰏘", label: I18n.t("setCardPresets"), subLbl: I18n.t("setTabTheme"), kw: "theme color preset matugen catppuccin tokyo nord gruvbox dracula dark light" },
        { tab: 1, sub: -1, icon: "󰀻", label: I18n.t("setCardAppTheming"), subLbl: I18n.t("setTabTheme"), kw: "app theming matugen firefox zen browser spicetify spotify discord vesktop vencord equibop vscode vscodium zed obsidian ghostty alacritty wezterm foot kitty neovim nvim gtk qt6 hyprland btop cava toggle enable disable detect" },
        { tab: 1, sub: -1, icon: "󰸉", label: I18n.t("setCardWallpaper"), subLbl: I18n.t("setTabTheme"), kw: "wallpaper slideshow carousel wallhaven schedule day night transition awww swww ripple grow wave wipe outer fade fps 240hz cursor angle" },
        { tab: 2, sub: 0,  icon: "󰘔", label: I18n.t("setCardBarSlots"), subLbl: I18n.t("setTabBar"), kw: "bar module order slot left center right reorder sculpted pills floating attached" },
        { tab: 2, sub: 0,  icon: "󰮯", label: I18n.t("wsStyleTitle") + " & " + I18n.t("batStyleTitle"), subLbl: I18n.t("setTabBar"), kw: "workspace indicator style pills dots lines numbers roman letters pacman battery ring gauge bar icon bateria pulpity" },
        { tab: 2, sub: 1,  icon: "󱂬", label: I18n.t("subTabDock"), subLbl: I18n.t("setTabBar"), kw: "dock autohide icon size pin apps monitors" },
        { tab: 2, sub: 2,  icon: "󰘮", label: I18n.t("setCardCcActions"), subLbl: I18n.t("setTabBar"), kw: "control center quick actions buttons custom sections alerts clipboard" },
        { tab: 3, sub: -1, icon: "󰖲", label: I18n.t("setTabWidgets"), subLbl: I18n.t("setTabWidgets"), kw: "widget edit mode drag scale resize undo lyrics visualizer cava photo frame countdown world clock weather stats media calendar focus pomodoro notes sticky quick launch arrange" },
        { tab: 4, sub: -1, icon: "󰕾", label: I18n.t("appMixerTitle"), subLbl: I18n.t("setTabAudio"), kw: "audio volume mic mixer app stream pipewire" },
        { tab: 5, sub: -1, icon: "󰺢", label: I18n.t("eqTitle"), subLbl: I18n.t("setTabEq"), kw: "eq equalizer 10-band bass treble json import export auto profile" },
        { tab: 6, sub: -1, icon: "󰍹", label: I18n.t("dispMonitorsTitle"), subLbl: I18n.t("setTabDisplay"), kw: "monitor display hz refresh rate scale vrr position monitors.lua ddcutil brightness" },
        { tab: 6, sub: -1, icon: "󰍺", label: I18n.t("dispProfilesTitle") + " & " + I18n.t("dispWsTitle"), subLbl: I18n.t("setTabDisplay"), kw: "monitor profile dual single gaming workspace pin split persistent user_workspaces.lua" },
        { tab: 6, sub: -1, icon: "󰈈", label: I18n.t("nightLight"), subLbl: I18n.t("setTabDisplay"), kw: "night light warmth temperature blue filter hyprsunset" },
        { tab: 6, sub: -1, icon: "󰍹", label: I18n.t("setCardCalib"), subLbl: I18n.t("setTabDisplay"), kw: "nvidia control panel display calibration brightness contrast gamma digital vibrance rgb color balance desktop monitor dim fps gaming" },
        { tab: 6, sub: -1, icon: "󰏘", label: I18n.t("setCardShaders"), subLbl: I18n.t("setTabDisplay"), kw: "shader gpu screen filter digital vibrance gaming grayscale warm paper crt scanlines high contrast colorblind protanopia deuteranopia tritanopia" },
        { tab: 7, sub: -1, icon: "󰖩", label: I18n.t("netWifi") + " & " + I18n.t("netBt"), subLbl: I18n.t("setTabNetwork"), kw: "wifi wi-fi wireless network bluetooth bt connect scan battery" },
        { tab: 16, sub: -1, icon: "󰋊", label: I18n.t("disksAppTitle"), subLbl: I18n.t("setTabDisks"), kw: "disks dyski storage drives nvme ssd hdd usb mount unmount eject partitions temperature smart udisks" },
        { tab: 8, sub: -1, icon: "󰖐", label: I18n.t("setTabWeather"), subLbl: I18n.t("setTabWeather"), kw: "weather city location language english polski french german spanish keyboard layout azerty qwertz xkb" },
        { tab: 9, sub: -1, icon: "󰊴", label: I18n.t("gamingHubTitle"), subLbl: I18n.t("setTabSystem"), kw: "gaming hub game bar hud overlay super shift g fps blur anims shadows live wallpaper vibrance ping" },
        { tab: 9, sub: -1, icon: "󱐋", label: I18n.t("setCardRoutines"), subLbl: I18n.t("setTabSystem"), kw: "smart routines automation sunrise sunset solar dark light auto game eq vibrance battery eco laptop" },
        { tab: 9, sub: -1, icon: "󰚰", label: I18n.t("setUpdateVitrum") + " / Doctor", subLbl: I18n.t("setTabSystem"), kw: "system update restart reload sync doctor about keybinds device laptop desktop welcome" }
    ]

    readonly property var searchResults: {
        const q = searchQuery.trim().toLowerCase();
        if (q.length === 0) return [];
        const tokens = q.split(/\s+/).filter(t => t.length > 0);
        return searchIndex.filter(it => {
            const hay = (it.label + " " + it.subLbl + " " + it.kw).toLowerCase();
            for (let i = 0; i < tokens.length; i++) {
                if (!hay.includes(tokens[i])) return false;
            }
            return true;
        });
    }

    readonly property var currentNavItem: navItems[Math.max(0, Math.min(navItems.length - 1, ShellState.settingsTab))]

    // Material 3 Slim Navigation Rail (10 calm icon hubs organizing all 16 Studio tabs with top pill sub-tabs)
    readonly property var railItems: [
        { id: "home",    icon: "󰋜", label: I18n.t("setHomeTitle"),     tabs: [-1],         def: -1, badge: false },
        { id: "appear",  icon: "󰂵", label: I18n.t("setTabGlass"),      tabs: [0, 10, 15],  def: 0,  badge: false },
        { id: "colors",  icon: "󰏘", label: I18n.t("setTabTheme"),      tabs: [1],          def: 1,  badge: false },
        { id: "bar",     icon: "󰘮", label: I18n.t("setTabBar"),        tabs: [2],          def: 2,  badge: false },
        { id: "lock",    icon: "󰌾", label: I18n.t("setTabLockscreen"), tabs: [14],         def: 14, badge: false },
        { id: "widgets", icon: "󰖲", label: I18n.t("setTabWidgets"),    tabs: [3],          def: 3,  badge: false },
        { id: "wm",      icon: "󰌌", label: I18n.t("setGrpWork"),       tabs: [11, 13, 12], def: 11, badge: false },
        { id: "audio",   icon: "󰕾", label: I18n.t("setTabAudio"),      tabs: [4, 5],       def: 4,  badge: false },
        { id: "hw",      icon: "󰍹", label: I18n.t("setTabDisplay"),    tabs: [6, 7, 16],   def: 6,  badge: false },
        { id: "sys",     icon: "󰒓", label: I18n.t("setTabSystem"),     tabs: [9, 8],       def: 9,  badge: UpdateService.showKovaUpdateBadge }
    ]

    readonly property var currentRailItem: {
        const t = ShellState.settingsTab;
        for (let i = 0; i < railItems.length; i++) {
            if (railItems[i].tabs.indexOf(t) >= 0) return railItems[i];
        }
        return railItems[0];
    }

    readonly property var activeSubTabs: {
        const rid = currentRailItem.id;
        if (rid === "appear") return [
            { tab: 0,  sub: -1, icon: "󰂵", label: I18n.t("setTabGlass") },
            { tab: 10, sub: -1, icon: "󰆓", label: I18n.t("setTabProfiles") },
            { tab: 15, sub: -1, icon: "󰆍", label: I18n.t("setTabFastfetch") }
        ];
        if (rid === "bar") return [
            { tab: 2, sub: 0, icon: "󰘔", label: I18n.t("subTabBar") },
            { tab: 2, sub: 1, icon: "󱂬", label: I18n.t("subTabDock") },
            { tab: 2, sub: 2, icon: "󰘮", label: I18n.t("subTabCc") }
        ];
        if (rid === "wm") return [
            { tab: 11, sub: -1, icon: "󰖲", label: I18n.t("setTabWindows") },
            { tab: 13, sub: -1, icon: "󰌌", label: I18n.t("setTabKeybinds") },
            { tab: 12, sub: -1, icon: "󰂚", label: I18n.t("setTabNotifications") }
        ];
        if (rid === "audio") return [
            { tab: 4, sub: -1, icon: "󰕾", label: I18n.t("setTabAudio") },
            { tab: 5, sub: -1, icon: "󰺢", label: I18n.t("setTabEq") }
        ];
        if (rid === "hw") return [
            { tab: 6,  sub: -1, icon: "󰍹", label: I18n.t("setTabDisplay") },
            { tab: 7,  sub: -1, icon: "󰖩", label: I18n.t("setTabNetwork") },
            { tab: 16, sub: -1, icon: "󰋊", label: I18n.t("setTabDisks") }
        ];
        if (rid === "sys") return [
            { tab: 9, sub: -1, icon: ShellState.distroIcon, label: I18n.t("setTabSystem") },
            { tab: 8, sub: -1, icon: "󰖐", label: I18n.t("setTabWeather") }
        ];
        return [];
    }

    readonly property string pageTitle: ShellState.settingsTab === -1
        ? I18n.t("setHomeTitle")
        : (ShellState.settingsTab === 2
            ? (barSubTab === 0 ? I18n.t("subTabBar") : (barSubTab === 1 ? I18n.t("subTabDock") : I18n.t("subTabCc")))
            : currentNavItem.label)

    readonly property string pageBreadcrumb: ShellState.settingsTab === -1
        ? ("KOVA STUDIO  ·  v" + UpdateService.kovaCurrentVersion)
        : (I18n.t("setHomeTitle").toUpperCase() + "  ·  " + currentRailItem.label.toUpperCase())

    readonly property string activeBarLabel: {
        const s = ShellState.barStyle || "crown";
        if (s === "crown") return I18n.t("barStyleCrown");
        if (s === "island") return I18n.t("barStyleIsland");
        if (s === "floating") return I18n.t("barStyleFloating");
        if (s === "attached") return I18n.t("barStyleAttached");
        return I18n.t("barStylePills");
    }

    readonly property string activeBarDesc: {
        const s = ShellState.barStyle || "crown";
        if (s === "crown") return I18n.t("setBarDescCrown");
        if (s === "island") return I18n.t("setBarDescIsland");
        if (s === "floating") return I18n.t("setBarDescFloating");
        if (s === "attached") return I18n.t("setBarDescAttached");
        return I18n.t("setBarDescPills");
    }

    readonly property string activeSurfaceLabel: {
        if (ShellState.glassMode === "solid") return I18n.t("presetSolid");
        const p = ShellState.blurPreset || "silk";
        if (p === "airy") return I18n.t("presetAiry");
        if (p === "silk") return I18n.t("presetSilk");
        if (p === "velvet") return I18n.t("presetVelvet");
        if (p === "smoked") return I18n.t("presetSmoked");
        if (p === "vivid") return I18n.t("presetVivid");
        return I18n.t("glassSilk");
    }

    function navigateTo(tabIdx, subIdx) {
        if (ShellState.settingsTab !== tabIdx) {
            win.prevTab = ShellState.settingsTab;
            ShellState.settingsTab = tabIdx;
        }
        if (subIdx !== undefined && subIdx >= 0) {
            win.barSubTab = subIdx;
        }
        win.searchQuery = "";
        if (searchBox) searchBox.text = "";
    }

    readonly property string headerStatusPill: {
        if (ShellState.settingsTab === -1) return "";
        switch (ShellState.settingsTab) {
            case 0: return ShellState.glassMode.toUpperCase() + "  ·  " + ShellState.animSpeed.toUpperCase();
            case 1: return (Theme.isDark ? "Dark" : "Light") + "  ·  " + (Theme.hasCustomAccent ? ShellState.customAccent : ShellState.colorPreset);
            case 2: return ShellState.barPosition.toUpperCase() + "  ·  " + (ShellState.barStyle === "crown" ? "sculpted" : ShellState.barStyle);
            case 3: return ShellState.showDesktopWidgets ? (ShellState.activeDesktopWidgetCount + " / 13") : "OFF";
            case 4: return Math.round(AudioService.volume * 100) + "%";
            case 5: return ShellState.eqEnabled ? ("ON  ·  " + ShellState.eqPreset) : "OFF";
            case 6: return displayMonitors.length > 0 ? (displayMonitors.length + " display" + (displayMonitors.length > 1 ? "s" : "")) : (ShellState.nightLight ? (ShellState.nightLightTemp + "K") : "Display");
            case 7: return NetworkService.wifiSsid || (NetworkService.ethernet ? "Ethernet" : (NetworkService.btConnectedName || "Offline"));
            case 8: return WeatherService.city + "  ·  " + WeatherService.tempC + "°C";
            case 9: return ShellState.distroName;
            case 10: return ShellState.profilesList.length + " " + I18n.t("setTabProfiles").toLowerCase();
            case 11: return ShellState.windowLayout.toUpperCase() + "  ·  " + ShellState.userWindowRules.length + " rules";
            case 12: return ShellState.notifPosition.toUpperCase() + "  ·  " + ShellState.notifTimeoutSec + "s";
            case 13: return ShellState.userKeybinds.length + " custom";
            case 14: return (ShellState.lockDepthEnabled ? "DEPTH" : ShellState.lockClockStyle.toUpperCase()) + "  ·  " + (ShellState.lockDepthEnabled ? ShellState.lockDepthClockSize : ShellState.lockClockSize) + "px";
            case 15: return ShellState.fastfetchPreset.toUpperCase() + (ShellState.fastfetchUseMatugen ? "  ·  MATUGEN" : "");
            default: return "";
        }
    }

    property var detectedThemeApps: ({ firefox: true, zen: false, spicetify: false, discord: false, vscode: false, zed: false, obsidian: false, kitty: true, ghostty: false, alacritty: false, wezterm: false, foot: false, gtk: true, qt6: true, nvim: true, hyprland: true, btop: true, cava: true })
    property var cursorThemes: []
    property bool cursorThemesLoaded: false
    property var fontCatalog: ({ ui: [], mono: [], totalInstalled: 0 })
    property bool fontsLoaded: false
    property var iconThemes: []
    property bool iconThemesLoaded: false
    property var sddmStatus: ({ installed: false, active: false, hasGreeterQt6: false, installCmd: "sudo " + ShellState.bin("kova-sddm") + " install", syncCmd: "sudo " + ShellState.bin("kova-sddm") + " sync", currentTheme: "default" })
    property string sddmToastMsg: ""
    property bool fastfetchInstalled: true
    property bool fastfetchHasBackup: false
    property bool fastfetchPreviewLoading: false
    property string fastfetchPreviewHtml: ""
    property string fastfetchPreviewText: ""
    property string fastfetchVersion: ""
    property string fastfetchImageResolved: ""
    property string fastfetchImageDraft: ShellState.fastfetchCustomImage
    property string fastfetchStatusMsg: ""

    function refreshDetectedApps() {
        detectAppsProc.running = false;
        detectAppsProc.running = true;
    }

    function refreshCursorThemes() {
        cursorListProc.running = false;
        cursorListProc.running = true;
    }

    function refreshFonts() {
        fontListProc.running = false;
        fontListProc.running = true;
    }

    function refreshIconThemes() {
        iconListProc.running = false;
        iconListProc.running = true;
    }

    function refreshSddmStatus() {
        sddmStatusProc.running = false;
        sddmStatusProc.running = true;
    }

    function runSddmInTerminal(cmdStr) {
        const action = (win.sddmStatus && win.sddmStatus.active) ? "sync" : "install";
        const priv = (win.sddmStatus && (win.sddmStatus.privCmd === "doas" || win.sddmStatus.privCmd === "sudo"))
            ? win.sddmStatus.privCmd
            : "sudo";
        const binPath = ShellState.bin("kova-sddm");
        Quickshell.execDetached([
            "kitty", "-e", "sh", "-c",
            "\"$1\" \"$2\" \"$3\"; printf '\\nPress Enter to close... '; IFS= read -r _",
            "_", priv, binPath, action
        ]);
    }

    function copySddmCmd(cmdStr) {
        if (!cmdStr) return;
        Quickshell.execDetached(["wl-copy", "--", String(cmdStr)]);
        win.sddmToastMsg = I18n.t("sddmCopiedToast");
        sddmToastTimer.restart();
    }

    function refreshFastfetchPreview(presetArg, matugenArg, imgArg) {
        const p = presetArg !== undefined ? String(presetArg) : ShellState.fastfetchPreset;
        const m = matugenArg !== undefined ? !!matugenArg : ShellState.fastfetchUseMatugen;
        const img = imgArg !== undefined ? String(imgArg) : ShellState.fastfetchCustomImage;
        win.fastfetchPreviewLoading = true;
        fastfetchPreviewProc.running = false;
        fastfetchPreviewProc.command = [
            ShellState.bin("qs-fastfetch"),
            "preview", p, "--matugen", m ? "1" : "0", "--image", img
        ];
        fastfetchPreviewProc.running = true;
    }

    function applyFastfetchChoice(presetId, matugenVal, imgVal) {
        const p = presetId !== undefined ? String(presetId) : ShellState.fastfetchPreset;
        const m = matugenVal !== undefined ? !!matugenVal : ShellState.fastfetchUseMatugen;
        const img = imgVal !== undefined ? String(imgVal) : ShellState.fastfetchCustomImage;
        win.fastfetchImageDraft = img;
        ShellState.applyFastfetch(p, m, img);
        win.fastfetchHasBackup = true;
        win.fastfetchStatusMsg = I18n.t("ffSavedToast");
        ffToastTimer.restart();
        refreshFastfetchPreview(p, m, img);
    }

    Timer {
        id: ffToastTimer
        interval: 2600
        repeat: false
        onTriggered: win.fastfetchStatusMsg = ""
    }

    Process {
        id: fastfetchPreviewProc
        stdout: StdioCollector {
            id: ffPrevCollector
            waitForEnd: true
            onStreamFinished: {
                win.fastfetchPreviewLoading = false;
                try {
                    const d = JSON.parse(String(ffPrevCollector.text || "{}").trim());
                    win.fastfetchInstalled = d.installed !== false;
                    win.fastfetchHasBackup = !!d.hasBackup;
                    win.fastfetchVersion = String(d.version || "");
                    win.fastfetchImageResolved = String(d.imageResolved || "");
                    win.fastfetchPreviewHtml = String(d.html || "");
                    win.fastfetchPreviewText = String(d.text || "");
                } catch (e) {}
            }
        }
        onRunningChanged: {
            if (!running) win.fastfetchPreviewLoading = false;
        }
    }

    Process {
        id: fastfetchRestoreProc
        command: [ShellState.bin("qs-fastfetch"), "restore-backup"]
        stdout: StdioCollector {
            id: ffRestCollector
            waitForEnd: true
            onStreamFinished: {
                try {
                    const d = JSON.parse(String(ffRestCollector.text || "{}").trim());
                    if (d.ok) {
                        win.fastfetchStatusMsg = I18n.t("ffRestoredToast");
                        ffToastTimer.restart();
                    }
                } catch (e) {}
            }
        }
    }

    Process {
        id: cursorListProc
        command: [ShellState.bin("qs-hypr-sync"), "list-cursors"]
        stdout: StdioCollector {
            id: cursorListCollector
            waitForEnd: true
            onStreamFinished: {
                win.cursorThemesLoaded = true;
                try {
                    const arr = JSON.parse(String(cursorListCollector.text || "[]").trim());
                    win.cursorThemes = Array.isArray(arr) ? arr : [];
                } catch (e) {
                    win.cursorThemes = [];
                }
            }
        }
    }

    Process {
        id: fontListProc
        command: [ShellState.bin("qs-hypr-sync"), "list-fonts"]
        stdout: StdioCollector {
            id: fontListCollector
            waitForEnd: true
            onStreamFinished: {
                win.fontsLoaded = true;
                try {
                    const obj = JSON.parse(String(fontListCollector.text || "{}").trim());
                    if (obj && typeof obj === "object") win.fontCatalog = obj;
                } catch (e) {}
            }
        }
    }

    Process {
        id: iconListProc
        command: [ShellState.bin("qs-hypr-sync"), "list-icons"]
        stdout: StdioCollector {
            id: iconListCollector
            waitForEnd: true
            onStreamFinished: {
                win.iconThemesLoaded = true;
                try {
                    const arr = JSON.parse(String(iconListCollector.text || "[]").trim());
                    win.iconThemes = Array.isArray(arr) ? arr : [];
                } catch (e) {
                    win.iconThemes = [];
                }
            }
        }
    }

    Timer {
        id: sddmToastTimer
        interval: 2400
        repeat: false
        onTriggered: win.sddmToastMsg = ""
    }

    Process {
        id: sddmStatusProc
        command: [ShellState.bin("kova-sddm"), "status", "--json"]
        stdout: StdioCollector {
            id: sddmStatusCollector
            waitForEnd: true
            onStreamFinished: {
                try {
                    const d = JSON.parse(String(sddmStatusCollector.text || "{}").trim());
                    if (d && typeof d === "object") win.sddmStatus = d;
                } catch (e) {}
            }
        }
    }

    Process {
        id: detectAppsProc
        command: [ShellState.bin("qs-theme"), "detect-apps"]
        stdout: StdioCollector {
            id: detectAppsCollector
            waitForEnd: true
            onStreamFinished: {
                try {
                    const obj = JSON.parse(String(detectAppsCollector.text || "").trim());
                    if (obj && typeof obj === "object") win.detectedThemeApps = obj;
                } catch (e) {}
            }
        }
    }

    Component.onCompleted: {
        Qt.callLater(() => { entered = true; });
        if (ShellState.settingsTab === 0) {
            refreshCursorThemes();
            refreshIconThemes();
            refreshFonts();
        } else if (ShellState.settingsTab === 1) refreshDetectedApps();
        else if (ShellState.settingsTab === 6) refreshDisplays();
        else if (ShellState.settingsTab === 7) {
            NetworkService.refreshWifi(false);
            NetworkService.refreshBt();
        } else if (ShellState.settingsTab === 14) {
            refreshSddmStatus();
        } else if (ShellState.settingsTab === 15) {
            refreshFastfetchPreview();
        }
    }

    Connections {
        target: ShellState
        function onSettingsTabChanged() {
            tabRevealAnim.restart();
            settingsFlick.contentY = 0;
            if (ShellState.settingsTab === 0) {
                if (!win.cursorThemesLoaded) win.refreshCursorThemes();
                if (!win.iconThemesLoaded) win.refreshIconThemes();
                if (!win.fontsLoaded) win.refreshFonts();
            } else if (ShellState.settingsTab === 1) win.refreshDetectedApps();
            else if (ShellState.settingsTab === 6) win.refreshDisplays();
            else if (ShellState.settingsTab === 7) {
                NetworkService.refreshWifi(false);
                NetworkService.refreshBt();
            } else if (ShellState.settingsTab === 14) {
                win.refreshSddmStatus();
            } else if (ShellState.settingsTab === 15) {
                win.fastfetchImageDraft = ShellState.fastfetchCustomImage;
                win.refreshFastfetchPreview();
            }
        }
        function onCustomAccentChanged() {
            win.hexDraft = ShellState.customAccent || "";
        }
    }

    onBarSubTabChanged: {
        tabRevealAnim.restart();
        settingsFlick.contentY = 0;
    }

    Timer { id: dispRefreshAfterTimer; interval: 420; repeat: false; onTriggered: win.refreshDisplays() }
    Timer { id: dispToastTimer; interval: 2400; repeat: false; onTriggered: win.dispToastMsg = "" }

    Timer {
        id: ddcApplyTimer
        interval: 280
        repeat: false
        onTriggered: {
            if (win.pendingDdcNum > 0) {
                Quickshell.execDetached([
                    ShellState.bin("qs-display"),
                    "ddc-set", String(win.pendingDdcNum), String(win.pendingDdcVal)
                ]);
            }
        }
    }

    Process {
        id: dispListProc
        command: [ShellState.bin("qs-display"), "list"]
        stdout: StdioCollector {
            id: dispListCollector
            waitForEnd: true
            onStreamFinished: {
                try {
                    const parsed = JSON.parse(String(dispListCollector.text || "{}").trim());
                    win.displayMonitors = Array.isArray(parsed.monitors) ? parsed.monitors : [];
                    win.displayProfiles = Array.isArray(parsed.profiles) ? parsed.profiles : [];
                    win.displayWorkspaces = (parsed.workspaces && typeof parsed.workspaces === "object") ? parsed.workspaces : ({});
                    win.displayWsPersistent = !!parsed.wsPersistent;
                    win.hasDdcutil = !!parsed.hasDdcutil;
                    if (win.hasDdcutil && !win.ddcProbedOnce && win.ddcDisplays.length === 0) win.probeDdcDisplays();
                } catch (e) {}
            }
        }
    }

    Process {
        id: ddcProbeProc
        command: [ShellState.bin("qs-display"), "ddc-probe"]
        stdout: StdioCollector {
            id: ddcProbeCollector
            waitForEnd: true
            onStreamFinished: {
                win.ddcProbing = false;
                win.ddcProbedOnce = true;
                try {
                    const parsed = JSON.parse(String(ddcProbeCollector.text || "").trim());
                    win.ddcDisplays = Array.isArray(parsed.displays) ? parsed.displays : [];
                    win.ddcReason = parsed.reason || "";
                } catch (e) {}
            }
        }
        onRunningChanged: if (!running) win.ddcProbing = false
    }

    Process {
        id: dispSaveProc
        command: [ShellState.bin("qs-display"), "save"]
        stdout: StdioCollector {
            id: dispSaveCollector
            waitForEnd: true
            onStreamFinished: {
                try {
                    const r = JSON.parse(String(dispSaveCollector.text || "").trim());
                    if (r && r.ok) {
                        win.dispToastMsg = I18n.t("dispSavedToast");
                        dispToastTimer.restart();
                    }
                } catch (e) {}
            }
        }
    }

    FocusScope {
        anchors.fill: parent
        focus: true
        Keys.onPressed: event => {
            if ((event.modifiers & Qt.ControlModifier) && event.key === Qt.Key_F) {
                win.searchExpanded = true;
                searchBox.forceActiveFocus();
                event.accepted = true;
            }
        }
        Keys.onEscapePressed: {
            if (win.searchQuery.length > 0) {
                win.searchQuery = "";
                searchBox.text = "";
            } else if (win.searchExpanded) {
                win.searchExpanded = false;
            } else {
                ShellState.closeAll();
            }
        }

        // Pure Kova M3 Expressive surface (warm tonal frame rim + slim Icon Navigation Rail)
        Rectangle {
            id: studioShell
            anchors.centerIn: parent
            width: win.width - 16
            height: win.height - 16
            radius: 26
            color: Theme.panelBg
            border.width: 1
            border.color: Qt.rgba(Theme.primary.r, Theme.primary.g, Theme.primary.b, Theme.isDark ? 0.24 : 0.18)
            clip: true
            enabled: win.isShown

            opacity: win.isShown ? 1.0 : 0.0
            scale: win.isShown ? 1.0 : 0.945

            transform: Translate {
                y: win.isShown ? 0 : 12
                Behavior on y { NumberAnimation { duration: ShellState.animMs(185); easing.type: Easing.OutCubic } }
            }

            Behavior on opacity { NumberAnimation { duration: ShellState.animMs(160); easing.type: Easing.InOutCubic } }
            Behavior on scale { NumberAnimation { duration: ShellState.animMs(195); easing.type: Easing.OutCubic } }
            Behavior on radius { NumberAnimation { duration: ShellState.animMs(150); easing.type: Easing.OutCubic } }

            RowLayout {
                anchors.fill: parent
                anchors.margins: 12
                spacing: 14

                // ======================================================
                // LEFT SLIM MATERIAL 3 NAVIGATION RAIL (58 px)
                // ======================================================
                Rectangle {
                    id: navRail
                    Layout.preferredWidth: 58
                    Layout.fillHeight: true
                    radius: 20
                    color: Theme.tonalLow

                    ColumnLayout {
                        anchors.fill: parent
                        anchors.topMargin: 10
                        anchors.bottomMargin: 10
                        spacing: 6

                        // Top Kova Coffee Emblem (clicks back to Material You Home Hub)
                        Rectangle {
                            Layout.alignment: Qt.AlignHCenter
                            implicitWidth: 38
                            implicitHeight: 38
                            radius: 19
                            color: ShellState.settingsTab === -1 ? Theme.primary : Theme.primaryContainer
                            scale: homeEmblemM.pressed ? 0.90 : (homeEmblemM.containsMouse ? 1.06 : 1.0)
                            Behavior on color { ColorAnimation { duration: ShellState.animMs(130) } }
                            Behavior on scale { NumberAnimation { duration: ShellState.animMs(120); easing.type: Easing.OutCubic } }

                            KovaIcon {
                                anchors.centerIn: parent
                                size: 22
                                color: ShellState.settingsTab === -1 ? Theme.contrastInk(Theme.primary) : Theme.fgPrimaryContainer
                            }

                            MouseArea {
                                id: homeEmblemM
                                anchors.fill: parent
                                hoverEnabled: true
                                cursorShape: Qt.PointingHandCursor
                                onClicked: win.navigateTo(-1)
                            }
                        }

                        Rectangle {
                            Layout.alignment: Qt.AlignHCenter
                            implicitWidth: 24
                            implicitHeight: 1
                            color: Theme.tonalHigh
                            Layout.topMargin: 2
                            Layout.bottomMargin: 2
                        }

                        // Vertical Icon Rail Destinations
                        ColumnLayout {
                            Layout.fillWidth: true
                            spacing: 4

                            Repeater {
                                model: win.railItems

                                Item {
                                    id: railSlot
                                    required property var modelData
                                    readonly property bool isCur: win.currentRailItem.id === modelData.id
                                    Layout.fillWidth: true
                                    implicitHeight: 40

                                    // Left Material 3 active indicator pill
                                    Rectangle {
                                        visible: railSlot.isCur
                                        anchors.left: parent.left
                                        anchors.verticalCenter: parent.verticalCenter
                                        anchors.leftMargin: 3
                                        width: 3
                                        height: 18
                                        radius: 1.5
                                        color: Theme.primary
                                    }

                                    Rectangle {
                                        anchors.centerIn: parent
                                        width: 40
                                        height: 36
                                        radius: 13
                                        color: railSlot.isCur
                                            ? Theme.primaryContainer
                                            : (railM.containsMouse ? Theme.tonalHover : "transparent")
                                        Behavior on color { ColorAnimation { duration: ShellState.animMs(120) } }

                                        Text {
                                            anchors.centerIn: parent
                                            text: railSlot.modelData.icon
                                            font.family: Theme.fontIcon
                                            font.pixelSize: 17
                                            color: railSlot.isCur ? Theme.fgPrimaryContainer : (railM.containsMouse ? Theme.fgSurface : Theme.fgSurfaceVariant)
                                            Behavior on color { ColorAnimation { duration: ShellState.animMs(110) } }
                                        }

                                        // Live update notification dot on System icon
                                        Rectangle {
                                            visible: !!railSlot.modelData.badge
                                            anchors.top: parent.top
                                            anchors.right: parent.right
                                            anchors.margins: 6
                                            width: 7
                                            height: 7
                                            radius: 3.5
                                            color: Theme.tertiary
                                        }

                                        MouseArea {
                                            id: railM
                                            anchors.fill: parent
                                            hoverEnabled: true
                                            cursorShape: Qt.PointingHandCursor
                                            onEntered: {
                                                const pt = mapToItem(studioShell, 0, height * 0.5);
                                                win.hoveredRailLabel = railSlot.modelData.label;
                                                win.hoveredRailY = pt.y;
                                            }
                                            onExited: {
                                                if (win.hoveredRailLabel === railSlot.modelData.label) {
                                                    win.hoveredRailLabel = "";
                                                }
                                            }
                                            onClicked: win.navigateTo(railSlot.modelData.def)
                                        }
                                    }
                                }
                            }
                        }

                        Item { Layout.fillHeight: true }

                        // Quiet Version Badge at Rail Foot
                        Rectangle {
                            Layout.alignment: Qt.AlignHCenter
                            implicitWidth: 44
                            implicitHeight: 22
                            radius: 11
                            color: UpdateService.showKovaUpdateBadge ? Theme.tertiary : Theme.tonalMid

                            Text {
                                anchors.centerIn: parent
                                text: "v" + String(UpdateService.kovaCurrentVersion || "5.1.0").slice(0, 5)
                                font.family: Theme.fontMono
                                font.pixelSize: 8
                                font.bold: true
                                color: UpdateService.showKovaUpdateBadge ? Theme.contrastInk(Theme.tertiary) : Theme.fgSurfaceVariant
                            }

                            MouseArea {
                                anchors.fill: parent
                                cursorShape: Qt.PointingHandCursor
                                onClicked: win.navigateTo(9)
                            }
                        }
                    }
                }

                // ======================================================
                // RIGHT CONTENT PANE (Breadcrumb Header + Pill Sub-Tabs + Spacious Cards)
                // ======================================================
                ColumnLayout {
                    Layout.fillWidth: true
                    Layout.fillHeight: true
                    spacing: 12

                    // Material You Top Bar: Back + Breadcrumb/Title + Status Pill + Search Pill + Close
                    RowLayout {
                        Layout.fillWidth: true
                        Layout.leftMargin: 4
                        Layout.rightMargin: 4
                        Layout.topMargin: 2
                        spacing: 10

                        // Circular Back Button (returns to Home or previous tab)
                        Rectangle {
                            visible: ShellState.settingsTab !== -1
                            implicitWidth: 34
                            implicitHeight: 34
                            radius: 17
                            color: backM.containsMouse ? Theme.tonalHigh : Theme.tonalMid
                            Behavior on color { ColorAnimation { duration: ShellState.animMs(110) } }
                            Text { anchors.centerIn: parent; text: "󰁍"; font.family: Theme.fontIcon; font.pixelSize: 16; color: Theme.fgSurface }
                            MouseArea {
                                id: backM
                                anchors.fill: parent
                                hoverEnabled: true
                                cursorShape: Qt.PointingHandCursor
                                onClicked: win.navigateTo(-1)
                            }
                        }

                        ColumnLayout {
                            Layout.fillWidth: true
                            spacing: 0

                            Text {
                                text: win.pageBreadcrumb
                                font.family: Theme.fontMono
                                font.pixelSize: 9
                                font.bold: true
                                font.letterSpacing: 1.2
                                color: Theme.fgSurfaceVariant
                                opacity: 0.72
                            }

                            Text {
                                text: win.pageTitle
                                font.family: Theme.fontUi
                                font.pixelSize: 22
                                font.weight: Font.Bold
                                color: Theme.fgSurface
                                elide: Text.ElideRight
                                Layout.fillWidth: true
                            }
                        }

                        // Quiet tonal status pill
                        Rectangle {
                            visible: win.headerStatusPill.length > 0
                            implicitWidth: hdrStatTxt.implicitWidth + 18
                            implicitHeight: 28
                            radius: Theme.rPill
                            color: Theme.tonalMid
                            Text {
                                id: hdrStatTxt
                                anchors.centerIn: parent
                                text: win.headerStatusPill
                                font.family: Theme.fontMono
                                font.pixelSize: 10
                                font.bold: true
                                color: Theme.primary
                            }
                        }

                        // Always-accessible Material You Pill Search Box (Ctrl+F)
                        Rectangle {
                            id: searchPillBox
                            implicitWidth: searchBox.activeFocus || win.searchQuery.length > 0 ? 236 : 196
                            implicitHeight: 34
                            radius: 17
                            color: Theme.tonalMid
                            border.width: searchBox.activeFocus ? 1.5 : 0
                            border.color: Theme.primary
                            Behavior on implicitWidth { NumberAnimation { duration: ShellState.animMs(150); easing.type: Easing.OutCubic } }

                            RowLayout {
                                anchors.fill: parent
                                anchors.leftMargin: 12
                                anchors.rightMargin: 10
                                spacing: 7

                                Text {
                                    text: "󰍉"
                                    font.family: Theme.fontIcon
                                    font.pixelSize: 14
                                    color: searchBox.activeFocus ? Theme.primary : Theme.fgSurfaceVariant
                                }

                                TextInput {
                                    id: searchBox
                                    Layout.fillWidth: true
                                    font.family: Theme.fontUi
                                    font.pixelSize: 12
                                    color: Theme.fgSurface
                                    selectionColor: Theme.primaryContainer
                                    selectedTextColor: Theme.fgPrimaryContainer
                                    clip: true
                                    onTextChanged: win.searchQuery = text

                                    Text {
                                        anchors.verticalCenter: parent.verticalCenter
                                        text: I18n.t("setSearchHint")
                                        font: parent.font
                                        color: Theme.fgSurfaceVariant
                                        opacity: 0.65
                                        visible: parent.text.length === 0
                                    }
                                }

                                Text {
                                    visible: win.searchQuery.length > 0
                                    text: "󰅖"
                                    font.family: Theme.fontIcon
                                    font.pixelSize: 12
                                    color: Theme.fgSurfaceVariant
                                    MouseArea {
                                        anchors.fill: parent
                                        anchors.margins: -4
                                        cursorShape: Qt.PointingHandCursor
                                        onClicked: { searchBox.text = ""; win.searchQuery = ""; }
                                    }
                                }
                            }
                        }

                        Rectangle {
                            implicitWidth: 34
                            implicitHeight: 34
                            radius: Theme.rPill
                            color: closeBtnMouse.containsMouse ? Theme.tonalHigh : Theme.tonalMid
                            Behavior on color { ColorAnimation { duration: ShellState.animMs(110) } }
                            Text {
                                anchors.centerIn: parent
                                text: "󰅖"
                                font.family: Theme.fontIcon
                                font.pixelSize: 14
                                color: Theme.fgSurface
                            }
                            MouseArea {
                                id: closeBtnMouse
                                anchors.fill: parent
                                hoverEnabled: true
                                cursorShape: Qt.PointingHandCursor
                                onClicked: ShellState.closeAll()
                            }
                        }
                    }

                    // Contextual Material 3 Pill Sub-Tab Strip (e.g. Bar · Dock · Control Center)
                    RowLayout {
                        visible: win.activeSubTabs.length > 0
                        Layout.fillWidth: true
                        Layout.leftMargin: 4
                        spacing: 6

                        Repeater {
                            model: win.activeSubTabs

                            Rectangle {
                                id: subPill
                                required property var modelData
                                readonly property bool isCur: modelData.sub >= 0
                                    ? (ShellState.settingsTab === modelData.tab && win.barSubTab === modelData.sub)
                                    : (ShellState.settingsTab === modelData.tab)
                                implicitWidth: subPillRow.implicitWidth + 24
                                implicitHeight: 32
                                radius: 16
                                color: isCur
                                    ? Theme.primaryContainer
                                    : (subPillM.containsMouse ? Theme.tonalMid : "transparent")
                                Behavior on color { ColorAnimation { duration: ShellState.animMs(115) } }

                                RowLayout {
                                    id: subPillRow
                                    anchors.centerIn: parent
                                    spacing: 6
                                    Text {
                                        text: subPill.modelData.icon
                                        font.family: Theme.fontIcon
                                        font.pixelSize: 13
                                        color: subPill.isCur ? Theme.fgPrimaryContainer : Theme.fgSurfaceVariant
                                    }
                                    Text {
                                        text: subPill.modelData.label
                                        font.family: Theme.fontUi
                                        font.pixelSize: 12
                                        font.weight: subPill.isCur ? Font.Bold : Font.Medium
                                        color: subPill.isCur ? Theme.fgPrimaryContainer : Theme.fgSurfaceVariant
                                    }
                                }

                                MouseArea {
                                    id: subPillM
                                    anchors.fill: parent
                                    hoverEnabled: true
                                    cursorShape: Qt.PointingHandCursor
                                    onClicked: win.navigateTo(subPill.modelData.tab, subPill.modelData.sub)
                                }
                            }
                        }

                        Item { Layout.fillWidth: true }
                    }

                    // Scrollable Tab Content
                    Flickable {
                        id: settingsFlick
                        Layout.fillWidth: true
                        Layout.fillHeight: true
                        contentHeight: tabBody.implicitHeight + 20
                        clip: true
                        boundsBehavior: Flickable.StopAtBounds

                        ParallelAnimation {
                            id: tabRevealAnim
                            NumberAnimation { target: tabBody; property: "opacity"; from: 0.0; to: 1.0; duration: ShellState.animMs(150); easing.type: Easing.OutCubic }
                            NumberAnimation { target: setSlideTy; property: "y"; from: 10; to: 0; duration: ShellState.animMs(190); easing.type: Easing.OutExpo }
                        }

                        ColumnLayout {
                            id: tabBody
                            width: settingsFlick.width
                            spacing: Theme.gapMd
                            transform: Translate { id: setSlideTy; y: 0 }

                            // Lazy-loaded active Kova Studio tab (only 1 tab instantiated at a time!)
                            Loader {
                                id: activeTabLoader
                                Layout.fillWidth: true
                                Layout.preferredHeight: item ? item.implicitHeight : 0
                                asynchronous: false

                                function loadTab(tabIdx) {
                                    setSource(win.tabSourceFor(tabIdx), { "win": win });
                                }

                                Component.onCompleted: loadTab(ShellState.settingsTab)

                                Connections {
                                    target: ShellState
                                    function onSettingsTabChanged() {
                                        activeTabLoader.loadTab(ShellState.settingsTab);
                                    }
                                }
                            }
                        }
                    }
                }
            }

            // Floating Material 3 Navigation Rail Hover Tooltip Pill
            Rectangle {
                z: 90
                visible: win.hoveredRailLabel.length > 0
                x: navRail.x + navRail.width + 10
                y: Math.max(16, Math.min(studioShell.height - height - 16, Math.round(win.hoveredRailY - height * 0.5)))
                implicitWidth: railTipLbl.implicitWidth + 20
                implicitHeight: 28
                radius: 14
                color: Theme.surfaceContainerHigh
                border.width: 1
                border.color: Qt.rgba(Theme.primary.r, Theme.primary.g, Theme.primary.b, 0.35)

                Text {
                    id: railTipLbl
                    anchors.centerIn: parent
                    text: win.hoveredRailLabel
                    font.family: Theme.fontUi
                    font.pixelSize: 11
                    font.weight: Font.DemiBold
                    color: Theme.fgSurface
                }
            }

            // Floating Search Results Overlay (anchored below top-right Search Pill; zero invisible-child gaps!)
            Rectangle {
                z: 95
                visible: win.searchQuery.trim().length > 0
                anchors.right: parent.right
                anchors.top: parent.top
                anchors.rightMargin: 56
                anchors.topMargin: 56
                width: 344
                height: win.searchResults.length === 0 ? 54 : Math.min(360, srCol.implicitHeight + 20)
                radius: 20
                color: Theme.surfaceContainer
                border.width: 1
                border.color: Qt.rgba(Theme.primary.r, Theme.primary.g, Theme.primary.b, 0.32)
                clip: true

                Text {
                    visible: win.searchResults.length === 0
                    anchors.centerIn: parent
                    width: parent.width - 24
                    horizontalAlignment: Text.AlignHCenter
                    wrapMode: Text.WordWrap
                    text: I18n.t("setNoSearchMatch")
                    font.family: Theme.fontUi
                    font.pixelSize: 12
                    color: Theme.fgSurfaceVariant
                    opacity: 0.78
                }

                Flickable {
                    visible: win.searchResults.length > 0
                    anchors.fill: parent
                    anchors.margins: 10
                    contentWidth: width
                    contentHeight: srCol.implicitHeight
                    clip: true
                    boundsBehavior: Flickable.StopAtBounds

                    ColumnLayout {
                        id: srCol
                        width: parent.width
                        spacing: 4

                        Repeater {
                            model: win.searchResults

                            Rectangle {
                                id: srItem
                                required property var modelData
                                Layout.fillWidth: true
                                implicitHeight: Math.max(42, srRow.implicitHeight + 12)
                                radius: 13
                                color: srMouse.containsMouse ? Theme.primaryContainer : Theme.tonalMid

                                RowLayout {
                                    id: srRow
                                    anchors.left: parent.left
                                    anchors.right: parent.right
                                    anchors.verticalCenter: parent.verticalCenter
                                    anchors.leftMargin: 11
                                    anchors.rightMargin: 11
                                    spacing: 10

                                    Text {
                                        text: srItem.modelData.icon
                                        font.family: Theme.fontIcon
                                        font.pixelSize: 15
                                        color: srMouse.containsMouse ? Theme.fgPrimaryContainer : Theme.primary
                                    }

                                    ColumnLayout {
                                        Layout.fillWidth: true
                                        spacing: 1
                                        Text {
                                            text: srItem.modelData.label
                                            font.family: Theme.fontUi
                                            font.pixelSize: 12
                                            font.weight: Font.Medium
                                            color: srMouse.containsMouse ? Theme.fgPrimaryContainer : Theme.fgSurface
                                            wrapMode: Text.WordWrap
                                            maximumLineCount: 2
                                            elide: Text.ElideRight
                                            Layout.fillWidth: true
                                        }
                                        Text {
                                            text: srItem.modelData.subLbl
                                            font.family: Theme.fontMono
                                            font.pixelSize: 9
                                            color: srMouse.containsMouse ? Theme.fgPrimaryContainer : Theme.fgSurfaceVariant
                                            opacity: 0.78
                                            elide: Text.ElideRight
                                            Layout.fillWidth: true
                                        }
                                    }

                                    Text {
                                        text: "󰁔"
                                        font.family: Theme.fontIcon
                                        font.pixelSize: 12
                                        color: srMouse.containsMouse ? Theme.fgPrimaryContainer : Theme.primary
                                    }
                                }

                                MouseArea {
                                    id: srMouse
                                    anchors.fill: parent
                                    hoverEnabled: true
                                    cursorShape: Qt.PointingHandCursor
                                    onClicked: win.navigateTo(srItem.modelData.tab, srItem.modelData.sub)
                                }
                            }
                        }
                    }
                }
            }
        }
    }
}
