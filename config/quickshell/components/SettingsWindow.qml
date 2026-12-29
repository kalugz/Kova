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
    WlrLayershell.keyboardFocus: WlrKeyboardFocus.OnDemand
    exclusionMode: ExclusionMode.Ignore

    implicitWidth: Math.min(1060, Math.max(740, (screen ? screen.width : 1920) - 48))
    implicitHeight: Math.min(720, Math.max(520, (screen ? screen.height : 1080) - 64))
    color: "transparent"

    property bool entered: false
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
    property var ddcDisplays: []
    property string ddcReason: ""
    property string dispToastMsg: ""
    property int pendingDdcNum: -1
    property int pendingDdcVal: 50

    function refreshDisplays() {
        if (!ShellState.displayPanelEnabled) return;
        if (!dispListProc.running) dispListProc.running = true;
    }

    function probeDdcDisplays() {
        if (!hasDdcutil || ddcProbing || ddcProbeProc.running) return;
        ddcProbing = true;
        ddcProbeProc.running = true;
    }

    function applyMonitorCfg(mon, newMode, newPos, newScale, newVrr) {
        const script = Quickshell.env("HOME") + "/.local/bin/qs-display";
        Quickshell.execDetached([
            script, "apply", mon.name, newMode, newPos, String(newScale), newVrr ? "1" : "0"
        ]);
        dispRefreshAfterTimer.restart();
    }

    function toggleMonitorEnabled(mon) {
        if (!mon || (!mon.disabled && !mon.canDisable)) return;
        const script = Quickshell.env("HOME") + "/.local/bin/qs-display";
        Quickshell.execDetached([script, "toggle", mon.name, mon.disabled ? "enable" : "disable"]);
        dispRefreshAfterTimer.restart();
    }

    function saveMonitorsLua() {
        if (!dispSaveProc.running) dispSaveProc.running = true;
    }

    function applyDisplayPreset(presetId) {
        Quickshell.execDetached([Quickshell.env("HOME") + "/.local/bin/qs-display", "preset", presetId]);
        win.dispToastMsg = I18n.t("dispProfileAppliedToast");
        dispToastTimer.restart();
        dispRefreshAfterTimer.restart();
    }

    function saveDisplayProfile() {
        const nm = String(win.dispProfileDraft || "").trim();
        Quickshell.execDetached([Quickshell.env("HOME") + "/.local/bin/qs-display", "profile-save", nm || "Custom"]);
        win.dispProfileDraft = "";
        win.dispToastMsg = I18n.t("dispProfileSavedToast");
        dispToastTimer.restart();
        dispRefreshAfterTimer.restart();
    }

    function applyDisplayProfile(profId) {
        Quickshell.execDetached([Quickshell.env("HOME") + "/.local/bin/qs-display", "profile-apply", String(profId)]);
        win.dispToastMsg = I18n.t("dispProfileAppliedToast");
        dispToastTimer.restart();
        dispRefreshAfterTimer.restart();
    }

    function deleteDisplayProfile(profId) {
        Quickshell.execDetached([Quickshell.env("HOME") + "/.local/bin/qs-display", "profile-delete", String(profId)]);
        dispRefreshAfterTimer.restart();
    }

    function cycleWorkspaceMonitor(wsNum) {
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
        Quickshell.execDetached([Quickshell.env("HOME") + "/.local/bin/qs-display", "ws-set", String(wsNum), next]);
        dispRefreshAfterTimer.restart();
    }

    function applyWorkspacePreset(presetId) {
        Quickshell.execDetached([Quickshell.env("HOME") + "/.local/bin/qs-display", "ws-preset", presetId]);
        dispRefreshAfterTimer.restart();
    }

    function toggleWorkspacePersistent() {
        const next = !win.displayWsPersistent;
        Quickshell.execDetached([Quickshell.env("HOME") + "/.local/bin/qs-display", "ws-persistent", next ? "1" : "0"]);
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
        { idx: 0, grp: "appear", icon: "󰂵", label: I18n.t("setTabGlass"),   kw: "appearance frosted solid blur opacity density compact comfortable corners sharp soft pill font inter jetbrains cursor pointer size theme hyprcursor xcursor kursor popup attached floating motion animation spring bezier curve stiffness damping bouncy minimal instant snappy smooth popin slide fade gnomed rounding gaps game mode wheel loupe" },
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
        { idx: 15, grp: "appear", icon: "󰆍", label: I18n.t("setTabFastfetch"), kw: "fastfetch neofetch fetch terminal ascii preset minimal compact kova full specs image matugen preview" }
    ]

    readonly property var searchIndex: [
        { tab: 10, sub: -1, icon: "󰆓", label: I18n.t("setTabProfiles") + " (" + I18n.t("profSaveTitle") + ")", subLbl: I18n.t("setTabProfiles"), kw: "profile profiles snapshot save look wallpaper banner export import json" },
        { tab: 11, sub: -1, icon: "󰖲", label: I18n.t("winCardStyle") + " & " + I18n.t("winCardRules"), subLbl: I18n.t("setTabWindows"), kw: "windows borders shadow range dwindle master focus mouse touchpad window rule float opacity workspace" },
        { tab: 12, sub: -1, icon: "󰂚", label: I18n.t("notifCardPos") + " & " + I18n.t("notifCardMuted"), subLbl: I18n.t("setTabNotifications"), kw: "notifications toast position top bottom center timeout compact privacy sound mute app" },
        { tab: 13, sub: -1, icon: "󰌌", label: I18n.t("kbCardAdd"), subLbl: I18n.t("setTabKeybinds"), kw: "keybinds shortcuts hotkeys custom bind editor super shift ctrl alt" },
        { tab: 14, sub: -1, icon: "󰌾", label: I18n.t("lockCardLook"), subLbl: I18n.t("setTabLockscreen"), kw: "lockscreen lock clock stacked horizontal minimal size position date format battery avatar media weather blur dim greeting" },
        { tab: 14, sub: -1, icon: "󰋫", label: I18n.t("lockDepthTitle"), subLbl: I18n.t("setTabLockscreen"), kw: "depth glebia głębia lockscreen clock behind wallpaper mountain peak cutout horizon rembg sddm ios parallax" },
        { tab: 14, sub: -1, icon: "󰍂", label: I18n.t("sddmCardTitle"), subLbl: I18n.t("setTabLockscreen"), kw: "sddm login greeter display manager matugen theme sync preview boot screen depth" },
        { tab: 15, sub: -1, icon: "󰆍", label: I18n.t("setTabFastfetch"), subLbl: I18n.t("setGrpAppear"), kw: "fastfetch neofetch fetch terminal ascii preset minimal compact kova full specs custom image matugen preview" },
        { tab: 0, sub: -1, icon: "󰂵", label: I18n.t("glassSilk") + " / " + I18n.t("glassSolid"), subLbl: I18n.t("setTabGlass"), kw: "frosted solid matte blur opacity surface" },
        { tab: 0, sub: -1, icon: "󰘖", label: I18n.t("setDensity") + " & " + I18n.t("setCorners"), subLbl: I18n.t("setTabGlass"), kw: "density compact comfortable corner sharp soft pill radius" },
        { tab: 0, sub: -1, icon: "󰛖", label: I18n.t("setFontUi") + " & " + I18n.t("setFontMono"), subLbl: I18n.t("setTabGlass"), kw: "font typography inter jetbrains mono sans family" },
        { tab: 0, sub: -1, icon: "󰇀", label: I18n.t("setCardCursor"), subLbl: I18n.t("setTabGlass"), kw: "cursor pointer mouse theme size hyprcursor xcursor vimix adwaita kursor" },
        { tab: 0, sub: -1, icon: "󰀻", label: I18n.t("setCardIcons"), subLbl: I18n.t("setTabGlass"), kw: "icon icons theme pack gtk gtk3 gtk4 qt6 qt6ct adwaita papirus tela colloid ikony" },
        { tab: 0, sub: -1, icon: "󱐋", label: I18n.t("setCardMotion"), subLbl: I18n.t("setTabGlass"), kw: "animation motion speed bezier curve cubic instant snappy smooth bouncy minimal spring stiffness damping window workspace layer style popin slide fade gnomed" },
        { tab: 0, sub: -1, icon: "󰊴", label: I18n.t("setAutoGameMode"), subLbl: I18n.t("setTabGlass"), kw: "game mode auto fullscreen gamescope fps" },
        { tab: 0, sub: -1, icon: "󰍉", label: I18n.t("setOpticalLoupe") + " & " + I18n.t("setPrismWheel"), subLbl: I18n.t("setTabGlass"), kw: "loupe magnifier ruler radial wheel super x z" },
        { tab: 1, sub: -1, icon: "󰈊", label: I18n.t("setCustomAccent") + " & " + I18n.t("setAccentVibrancy"), subLbl: I18n.t("setTabTheme"), kw: "custom accent color hex picker swatch vibrancy saturation" },
        { tab: 1, sub: -1, icon: "󰏘", label: I18n.t("setCardPresets"), subLbl: I18n.t("setTabTheme"), kw: "theme color preset matugen catppuccin tokyo nord gruvbox dracula dark light" },
        { tab: 1, sub: -1, icon: "󰀻", label: I18n.t("setCardAppTheming"), subLbl: I18n.t("setTabTheme"), kw: "app theming matugen firefox zen browser spicetify spotify discord vesktop vencord equibop vscode vscodium zed obsidian ghostty alacritty wezterm foot kitty neovim nvim gtk qt6 hyprland btop cava toggle enable disable detect" },
        { tab: 1, sub: -1, icon: "󰸉", label: I18n.t("setCardWallpaper"), subLbl: I18n.t("setTabTheme"), kw: "wallpaper slideshow carousel wallhaven schedule day night transition awww swww ripple grow wave wipe outer fade fps 240hz cursor angle" },
        { tab: 2, sub: 0,  icon: "󰘔", label: I18n.t("setCardBarSlots"), subLbl: I18n.t("setTabBar"), kw: "bar module order slot left center right reorder sculpted pills floating attached" },
        { tab: 2, sub: 1,  icon: "󱂬", label: I18n.t("subTabDock"), subLbl: I18n.t("setTabBar"), kw: "dock autohide icon size pin apps monitors" },
        { tab: 2, sub: 2,  icon: "󰘮", label: I18n.t("setCardCcActions"), subLbl: I18n.t("setTabBar"), kw: "control center quick actions buttons custom sections alerts clipboard" },
        { tab: 3, sub: -1, icon: "󰖲", label: I18n.t("setTabWidgets"), subLbl: I18n.t("setTabWidgets"), kw: "widget edit mode drag scale resize undo lyrics visualizer cava photo frame countdown world clock weather stats media calendar focus pomodoro notes sticky quick launch arrange" },
        { tab: 4, sub: -1, icon: "󰕾", label: I18n.t("appMixerTitle"), subLbl: I18n.t("setTabAudio"), kw: "audio volume mic mixer app stream pipewire" },
        { tab: 5, sub: -1, icon: "󰺢", label: I18n.t("eqTitle"), subLbl: I18n.t("setTabEq"), kw: "eq equalizer 10-band bass treble json import export auto profile" },
        { tab: 6, sub: -1, icon: "󰍹", label: I18n.t("dispMonitorsTitle"), subLbl: I18n.t("setTabDisplay"), kw: "monitor display hz refresh rate scale vrr position monitors.lua ddcutil brightness" },
        { tab: 6, sub: -1, icon: "󰍺", label: I18n.t("dispProfilesTitle") + " & " + I18n.t("dispWsTitle"), subLbl: I18n.t("setTabDisplay"), kw: "monitor profile dual single gaming workspace pin split persistent user_workspaces.lua" },
        { tab: 6, sub: -1, icon: "󰈈", label: I18n.t("nightLight"), subLbl: I18n.t("setTabDisplay"), kw: "night light warmth temperature blue filter hyprsunset" },
        { tab: 6, sub: -1, icon: "󰏘", label: I18n.t("setCardShaders"), subLbl: I18n.t("setTabDisplay"), kw: "shader gpu screen filter digital vibrance gaming grayscale warm paper crt scanlines high contrast colorblind protanopia deuteranopia tritanopia" },
        { tab: 7, sub: -1, icon: "󰖩", label: I18n.t("netWifi") + " & " + I18n.t("netBt"), subLbl: I18n.t("setTabNetwork"), kw: "wifi wi-fi wireless network bluetooth bt connect scan battery" },
        { tab: 8, sub: -1, icon: "󰖐", label: I18n.t("setTabWeather"), subLbl: I18n.t("setTabWeather"), kw: "weather city location language english polski french german spanish keyboard layout azerty qwertz xkb" },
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
        { id: "hw",      icon: "󰍹", label: I18n.t("setTabDisplay"),    tabs: [6, 7],       def: 6,  badge: false },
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
            { tab: 6, sub: -1, icon: "󰍹", label: I18n.t("setTabDisplay") },
            { tab: 7, sub: -1, icon: "󰖩", label: I18n.t("setTabNetwork") }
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
    property var iconThemes: []
    property bool iconThemesLoaded: false
    property var sddmStatus: ({ installed: false, active: false, hasGreeterQt6: false, installCmd: "doas ~/.local/bin/kova-sddm install", syncCmd: "doas ~/.local/bin/kova-sddm sync", currentTheme: "default" })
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

    function refreshIconThemes() {
        iconListProc.running = false;
        iconListProc.running = true;
    }

    function refreshSddmStatus() {
        sddmStatusProc.running = false;
        sddmStatusProc.running = true;
    }

    function runSddmInTerminal(cmdStr) {
        if (!cmdStr) return;
        Quickshell.execDetached([
            "kitty", "-e", "sh", "-c",
            cmdStr + "; echo ''; read -p 'Press Enter to close...' _"
        ]);
    }

    function copySddmCmd(cmdStr) {
        if (!cmdStr) return;
        Quickshell.execDetached(["sh", "-c", "printf '%s' \"$1\" | wl-copy", "_", cmdStr]);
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
            Quickshell.env("HOME") + "/.local/bin/qs-fastfetch",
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
        command: [Quickshell.env("HOME") + "/.local/bin/qs-fastfetch", "restore-backup"]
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
        command: [Quickshell.env("HOME") + "/.local/bin/qs-hypr-sync", "list-cursors"]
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
        id: iconListProc
        command: [Quickshell.env("HOME") + "/.local/bin/qs-hypr-sync", "list-icons"]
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
        command: [Quickshell.env("HOME") + "/.local/bin/kova-sddm", "status", "--json"]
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
        command: [Quickshell.env("HOME") + "/.local/bin/qs-theme", "detect-apps"]
        stdout: SplitParser {
            splitMarker: ""
            onRead: data => {
                try {
                    const obj = JSON.parse(data.trim());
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
                    Quickshell.env("HOME") + "/.local/bin/qs-display",
                    "ddc-set", String(win.pendingDdcNum), String(win.pendingDdcVal)
                ]);
            }
        }
    }

    Process {
        id: dispListProc
        command: [Quickshell.env("HOME") + "/.local/bin/qs-display", "list"]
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
                    if (win.hasDdcutil && win.ddcDisplays.length === 0) win.probeDdcDisplays();
                } catch (e) {}
            }
        }
    }

    Process {
        id: ddcProbeProc
        command: [Quickshell.env("HOME") + "/.local/bin/qs-display", "ddc-probe"]
        stdout: SplitParser {
            splitMarker: ""
            onRead: data => {
                win.ddcProbing = false;
                try {
                    const parsed = JSON.parse(data.trim());
                    win.ddcDisplays = Array.isArray(parsed.displays) ? parsed.displays : [];
                    win.ddcReason = parsed.reason || "";
                } catch (e) {}
            }
        }
        onRunningChanged: if (!running) win.ddcProbing = false
    }

    Process {
        id: dispSaveProc
        command: [Quickshell.env("HOME") + "/.local/bin/qs-display", "save"]
        stdout: SplitParser {
            splitMarker: ""
            onRead: data => {
                try {
                    const r = JSON.parse(data.trim());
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

            opacity: win.entered ? 1.0 : 0.0
            scale: win.entered ? 1.0 : 0.96

            Behavior on opacity { NumberAnimation { duration: ShellState.animMs(140); easing.type: Easing.OutCubic } }
            Behavior on scale { NumberAnimation { duration: ShellState.animMs(185); easing.type: Easing.OutExpo } }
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
                                text: "v" + String(UpdateService.kovaCurrentVersion || "4.5").slice(0, 5)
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

                            // ==================================================
                            // HOME (-1): MATERIAL YOU EXPRESSIVE STUDIO LANDING HUB
                            // ==================================================
                            ColumnLayout {
                                visible: ShellState.settingsTab === -1
                                Layout.fillWidth: true
                                spacing: Theme.gapMd

                                // Hero Live Desktop Overview Card
                                Rectangle {
                                    Layout.fillWidth: true
                                    implicitHeight: Math.max(182, homeHeroRow.implicitHeight + 32)
                                    radius: 24
                                    color: Theme.tonalLow

                                    RowLayout {
                                        id: homeHeroRow
                                        anchors.fill: parent
                                        anchors.margins: 16
                                        spacing: 20

                                        StudioDesktopThumb {
                                            implicitWidth: 276
                                            implicitHeight: 154
                                            showDock: true
                                            thumbRadius: 16
                                        }

                                        ColumnLayout {
                                            Layout.fillWidth: true
                                            Layout.alignment: Qt.AlignVCenter
                                            spacing: 8

                                            Text {
                                                text: ShellState.distroIcon + "  " + ShellState.distroName + "  ·  v" + UpdateService.kovaCurrentVersion
                                                font.family: Theme.fontMono
                                                font.pixelSize: 10
                                                font.bold: true
                                                color: Theme.primary
                                            }

                                            Text {
                                                text: ShellState.userName + "@" + ShellState.hostName
                                                font.family: Theme.fontUi
                                                font.pixelSize: 22
                                                font.weight: Font.Bold
                                                color: Theme.fgSurface
                                                elide: Text.ElideRight
                                                Layout.fillWidth: true
                                            }

                                            Text {
                                                text: I18n.t("setHomeHeroSub")
                                                font.family: Theme.fontUi
                                                font.pixelSize: 12
                                                color: Theme.fgSurfaceVariant
                                                wrapMode: Text.WordWrap
                                                Layout.fillWidth: true
                                            }

                                            Flow {
                                                Layout.fillWidth: true
                                                Layout.topMargin: 4
                                                spacing: 7

                                                Repeater {
                                                    model: [
                                                        { icon: "󰸉", label: I18n.t("wallpapers"),      act: "wall" },
                                                        { icon: "󰇘", label: I18n.t("deskEditTitle"),   act: "widgets" },
                                                        { icon: "󰌾", label: I18n.t("setTabLockscreen"), act: "lock" },
                                                        { icon: ShellState.mode === "dark" ? "󰖨" : "󰖔", label: ShellState.mode === "dark" ? I18n.t("lightMode") : I18n.t("darkMode"), act: "mode" }
                                                    ]

                                                    Rectangle {
                                                        id: hhChip
                                                        required property var modelData
                                                        implicitWidth: hhChipRow.implicitWidth + 18
                                                        implicitHeight: 30
                                                        radius: 15
                                                        color: hhChipM.containsMouse ? Theme.primaryContainer : Theme.tonalMid
                                                        Behavior on color { ColorAnimation { duration: 110 } }

                                                        RowLayout {
                                                            id: hhChipRow
                                                            anchors.centerIn: parent
                                                            spacing: 6
                                                            Text { text: hhChip.modelData.icon; font.family: Theme.fontIcon; font.pixelSize: 13; color: hhChipM.containsMouse ? Theme.fgPrimaryContainer : Theme.primary }
                                                            Text { text: hhChip.modelData.label; font.family: Theme.fontUi; font.pixelSize: 11; font.weight: Font.Medium; color: hhChipM.containsMouse ? Theme.fgPrimaryContainer : Theme.fgSurface }
                                                        }

                                                        MouseArea {
                                                            id: hhChipM
                                                            anchors.fill: parent
                                                            hoverEnabled: true
                                                            cursorShape: Qt.PointingHandCursor
                                                            onClicked: {
                                                                const a = hhChip.modelData.act;
                                                                if (a === "wall") ShellState.toggleWallpaperPicker();
                                                                else if (a === "widgets") ShellState.enterDesktopEditMode();
                                                                else if (a === "lock") win.navigateTo(14);
                                                                else if (a === "mode") ShellState.toggleMode();
                                                            }
                                                        }
                                                    }
                                                }
                                            }
                                        }
                                    }
                                }

                                // 3x2 Material You Category Bento Grid
                                GridLayout {
                                    Layout.fillWidth: true
                                    columns: 3
                                    rowSpacing: Theme.gapSm + 2
                                    columnSpacing: Theme.gapSm + 2

                                    Repeater {
                                        model: [
                                            { tab: 0,  sub: -1, icon: "󰂵", title: I18n.t("setTabGlass"),      subTxt: win.activeSurfaceLabel + " · " + ShellState.animSpeed, col: Theme.primary },
                                            { tab: 1,  sub: -1, icon: "󰏘", title: I18n.t("setTabTheme"),      subTxt: (Theme.isDark ? "Dark" : "Light") + " · " + ShellState.colorPreset + " · " + ShellState.wallpaperTransition, col: Theme.tertiary },
                                            { tab: 2,  sub: 0,  icon: "󰘮", title: I18n.t("setTabBar"),        subTxt: win.activeBarLabel + " · " + ShellState.barPosition + " · Dock", col: Theme.primary },
                                            { tab: 14, sub: -1, icon: "󰌾", title: I18n.t("setTabLockscreen"), subTxt: (ShellState.lockDepthEnabled ? "Depth Effect" : ShellState.lockClockStyle) + " · SDDM", col: Theme.secondary },
                                            { tab: 3,  sub: -1, icon: "󰖲", title: I18n.t("setTabWidgets"),    subTxt: ShellState.activeDesktopWidgetCount + " / 13 · Super+Alt+W", col: Theme.tertiary },
                                            { tab: 6,  sub: -1, icon: "󰍹", title: I18n.t("setTabDisplay"),    subTxt: I18n.t("setTabAudio") + " · EQ · Wi-Fi", col: Theme.primary },
                                            { tab: 11, sub: -1, icon: "󰌌", title: I18n.t("setTabWindows"),    subTxt: ShellState.windowLayout + " · " + ShellState.userKeybinds.length + " binds", col: Theme.secondary },
                                            { tab: 15, sub: -1, icon: "󰆍", title: I18n.t("setTabFastfetch"),  subTxt: ShellState.fastfetchPreset + (ShellState.fastfetchUseMatugen ? " · Matugen" : ""), col: Theme.primary },
                                            { tab: 9,  sub: -1, icon: ShellState.distroIcon, title: I18n.t("setTabSystem"), subTxt: UpdateService.showKovaUpdateBadge ? ("Update v" + UpdateService.kovaLatestVersion) : (ShellState.distroName + " · v" + UpdateService.kovaCurrentVersion), col: UpdateService.showKovaUpdateBadge ? Theme.tertiary : Theme.primary }
                                        ]

                                        Rectangle {
                                            id: bentoTile
                                            required property var modelData
                                            Layout.fillWidth: true
                                            implicitHeight: 92
                                            radius: 20
                                            color: bentoM.containsMouse ? Theme.tonalMid : Theme.tonalLow
                                            border.width: bentoM.containsMouse ? 1 : 0
                                            border.color: Qt.rgba(Theme.primary.r, Theme.primary.g, Theme.primary.b, 0.35)
                                            Behavior on color { ColorAnimation { duration: ShellState.animMs(120) } }

                                            RowLayout {
                                                anchors.fill: parent
                                                anchors.margins: 14
                                                spacing: 12

                                                Rectangle {
                                                    implicitWidth: 42
                                                    implicitHeight: 42
                                                    radius: 21
                                                    color: bentoM.containsMouse ? Theme.primaryContainer : Theme.tonalMid
                                                    Behavior on color { ColorAnimation { duration: 120 } }
                                                    Text {
                                                        anchors.centerIn: parent
                                                        text: bentoTile.modelData.icon
                                                        font.family: Theme.fontIcon
                                                        font.pixelSize: 19
                                                        color: bentoM.containsMouse ? Theme.fgPrimaryContainer : bentoTile.modelData.col
                                                    }
                                                }

                                                ColumnLayout {
                                                    Layout.fillWidth: true
                                                    spacing: 2
                                                    Text {
                                                        text: bentoTile.modelData.title
                                                        font.family: Theme.fontUi
                                                        font.pixelSize: 13
                                                        font.weight: Font.Bold
                                                        color: Theme.fgSurface
                                                        elide: Text.ElideRight
                                                        Layout.fillWidth: true
                                                    }
                                                    Text {
                                                        text: bentoTile.modelData.subTxt
                                                        font.family: Theme.fontMono
                                                        font.pixelSize: 10
                                                        color: Theme.fgSurfaceVariant
                                                        opacity: 0.80
                                                        elide: Text.ElideRight
                                                        Layout.fillWidth: true
                                                    }
                                                }
                                            }

                                            MouseArea {
                                                id: bentoM
                                                anchors.fill: parent
                                                hoverEnabled: true
                                                cursorShape: Qt.PointingHandCursor
                                                onClicked: win.navigateTo(bentoTile.modelData.tab, bentoTile.modelData.sub)
                                            }
                                        }
                                    }
                                }
                            }

                            // ==================================================
                            // TAB 0: APPEARANCE, SURFACE, DENSITY, FONTS & MOTION
                            // ==================================================
                            ColumnLayout {
                                visible: ShellState.settingsTab === 0
                                Layout.fillWidth: true
                                spacing: Theme.gapMd

                                // Material 3 Hero Surface Showcase Card
                                Rectangle {
                                    Layout.fillWidth: true
                                    implicitHeight: Math.max(176, surfHeroRow.implicitHeight + 30)
                                    radius: 24
                                    color: Theme.tonalLow

                                    RowLayout {
                                        id: surfHeroRow
                                        anchors.fill: parent
                                        anchors.margins: 15
                                        spacing: 18

                                        StudioDesktopThumb {
                                            implicitWidth: 266
                                            implicitHeight: 148
                                            showDock: true
                                            thumbRadius: 15
                                        }

                                        ColumnLayout {
                                            Layout.fillWidth: true
                                            Layout.alignment: Qt.AlignVCenter
                                            spacing: 6

                                            Text {
                                                text: I18n.t("setHeroYourSurface")
                                                font.family: Theme.fontUi
                                                font.pixelSize: 11
                                                font.weight: Font.Medium
                                                color: Theme.fgSurfaceVariant
                                            }

                                            Text {
                                                text: win.activeSurfaceLabel
                                                font.family: Theme.fontUi
                                                font.pixelSize: 22
                                                font.weight: Font.Bold
                                                color: Theme.fgSurface
                                            }

                                            Text {
                                                text: ShellState.glassMode === "solid"
                                                    ? "Pure architectural matte · 0% GPU blur"
                                                    : ("Kawase Frosted · " + Math.round(ShellState.frostedOpacity * 100) + "% opacity · " + ShellState.blurPasses + " passes · " + ShellState.blurSize + "px")
                                                font.family: Theme.fontMono
                                                font.pixelSize: 10
                                                color: Theme.fgSurfaceVariant
                                                opacity: 0.85
                                            }

                                            SegmentedControl {
                                                Layout.topMargin: 4
                                                Layout.maximumWidth: 280
                                                compact: true
                                                model: [
                                                    { id: "frosted", icon: "󰂵", label: I18n.t("glassSilk") },
                                                    { id: "solid",   icon: "󰆢", label: I18n.t("glassSolid") }
                                                ]
                                                currentValue: ShellState.glassMode === "solid" ? "solid" : "frosted"
                                                onSelected: id => ShellState.setGlassMode(id)
                                            }
                                        }
                                    }
                                }

                                // Card 1: Visual Wallpaper Surface Material Presets + Full Kawase Tuning
                                SettingsCard {
                                    title: I18n.t("setCardSurface")
                                    subtitle: I18n.t("setSurfaceVisualSub")
                                    icon: "󰂵"

                                    // 6 Curated Real-Wallpaper Surface Preview Cards (3x2 grid)
                                    GridLayout {
                                        Layout.fillWidth: true
                                        columns: 3
                                        rowSpacing: Theme.gapSm + 2
                                        columnSpacing: Theme.gapSm + 2

                                        Repeater {
                                            model: [
                                                { id: "airy",   label: I18n.t("presetAiry"),   sub: "54% · 2p",  alpha: 0.54, solid: false },
                                                { id: "silk",   label: I18n.t("presetSilk"),   sub: "74% · 3p",  alpha: 0.74, solid: false },
                                                { id: "velvet", label: I18n.t("presetVelvet"), sub: "82% · 4p",  alpha: 0.82, solid: false },
                                                { id: "smoked", label: I18n.t("presetSmoked"), sub: "88% · 3p",  alpha: 0.88, solid: false },
                                                { id: "vivid",  label: I18n.t("presetVivid"),  sub: "64% · 4p",  alpha: 0.64, solid: false },
                                                { id: "solid",  label: I18n.t("presetSolid"),  sub: "0% GPU",    alpha: 1.00, solid: true  }
                                            ]

                                            Rectangle {
                                                id: blurPreCard
                                                required property var modelData
                                                readonly property bool isCur:
                                                    (modelData.id === "solid" && ShellState.glassMode === "solid") ||
                                                    (ShellState.glassMode !== "solid" && ShellState.blurPreset === modelData.id)

                                                Layout.fillWidth: true
                                                implicitHeight: 118
                                                radius: 16
                                                clip: true
                                                color: isCur ? Theme.primaryContainer : (bpMouse.containsMouse ? Theme.tonalHigh : Theme.tonalMid)
                                                border.width: isCur ? 2 : 1
                                                border.color: isCur ? Theme.primary : Qt.rgba(Theme.fgSurface.r, Theme.fgSurface.g, Theme.fgSurface.b, 0.10)
                                                Behavior on color { ColorAnimation { duration: ShellState.animMs(115) } }

                                                ColumnLayout {
                                                    anchors.fill: parent
                                                    anchors.margins: 6
                                                    spacing: 5

                                                    StudioDesktopThumb {
                                                        Layout.fillWidth: true
                                                        Layout.fillHeight: true
                                                        surfaceOpacityOverride: blurPreCard.modelData.alpha
                                                        solidOverride: blurPreCard.modelData.solid
                                                        thumbRadius: 11
                                                    }

                                                    RowLayout {
                                                        Layout.fillWidth: true
                                                        Layout.leftMargin: 4
                                                        Layout.rightMargin: 4
                                                        spacing: 6

                                                        Text {
                                                            text: blurPreCard.modelData.label
                                                            font.family: Theme.fontUi
                                                            font.pixelSize: 11
                                                            font.weight: blurPreCard.isCur ? Font.Bold : Font.Medium
                                                            color: blurPreCard.isCur ? Theme.fgPrimaryContainer : Theme.fgSurface
                                                            elide: Text.ElideRight
                                                            Layout.fillWidth: true
                                                        }

                                                        Text {
                                                            visible: !blurPreCard.isCur
                                                            text: blurPreCard.modelData.sub
                                                            font.family: Theme.fontMono
                                                            font.pixelSize: 9
                                                            color: Theme.fgSurfaceVariant
                                                            opacity: 0.78
                                                        }

                                                        Rectangle {
                                                            visible: blurPreCard.isCur
                                                            implicitWidth: 18
                                                            implicitHeight: 18
                                                            radius: 9
                                                            color: Theme.primary
                                                            Text { anchors.centerIn: parent; text: "󰄬"; font.family: Theme.fontIcon; font.pixelSize: 11; color: Theme.contrastInk(Theme.primary) }
                                                        }
                                                    }
                                                }

                                                MouseArea {
                                                    id: bpMouse
                                                    anchors.fill: parent
                                                    hoverEnabled: true
                                                    cursorShape: Qt.PointingHandCursor
                                                    onClicked: ShellState.applyGlassPreset(blurPreCard.modelData.id)
                                                }
                                            }
                                        }
                                    }

                                    // Full Native Hyprland Kawase Blur & Frosted Surface Controls (hidden in Solid mode)
                                    ColumnLayout {
                                        visible: ShellState.glassMode !== "solid"
                                        Layout.fillWidth: true
                                        spacing: Theme.gapSm + 2

                                        SettingSlider {
                                            Layout.fillWidth: true
                                            icon: "󰌁"
                                            label: I18n.t("setFrostedOpacity")
                                            from: 0.45; to: 0.94; step: 0.02; isPercent: true
                                            value: ShellState.frostedOpacity
                                            onChangedValue: v => {
                                                ShellState.setSetting("blurPreset", "custom");
                                                ShellState.setSetting("frostedOpacity", v);
                                            }
                                        }

                                        SettingSlider {
                                            Layout.fillWidth: true
                                            icon: "󰂵"
                                            label: I18n.t("setBlurSize")
                                            from: 1; to: 16; step: 1; suffix: " px"
                                            value: ShellState.blurSize
                                            onChangedValue: v => ShellState.setAppearanceNumber("blurSize", Math.round(v))
                                        }

                                        RowLayout {
                                            Layout.fillWidth: true
                                            spacing: 7
                                            Text {
                                                text: "󰌵"
                                                font.family: Theme.fontIcon
                                                font.pixelSize: 14
                                                color: Theme.fgSurfaceVariant
                                            }
                                            Text {
                                                text: I18n.t("setBlurPasses")
                                                font.family: Theme.fontUi
                                                font.pixelSize: 12
                                                font.weight: Font.Medium
                                                color: Theme.fgSurface
                                                Layout.fillWidth: true
                                            }
                                            SegmentedControl {
                                                Layout.fillWidth: false
                                                implicitWidth: 215
                                                compact: true
                                                model: [
                                                    { id: 1, label: "1" },
                                                    { id: 2, label: "2" },
                                                    { id: 3, label: "3" },
                                                    { id: 4, label: "4" },
                                                    { id: 5, label: "5" }
                                                ]
                                                currentValue: ShellState.blurPasses
                                                onSelected: id => ShellState.setAppearanceNumber("blurPasses", id)
                                            }
                                        }

                                        GridLayout {
                                            Layout.fillWidth: true
                                            columns: 2
                                            rowSpacing: Theme.gapSm
                                            columnSpacing: Theme.gapMd

                                            SettingSlider {
                                                Layout.fillWidth: true
                                                icon: "󰃠"
                                                label: I18n.t("setBlurVibrancy")
                                                from: 0.00; to: 0.60; step: 0.02; isPercent: true
                                                value: ShellState.blurVibrancy
                                                onChangedValue: v => ShellState.setAppearanceNumber("blurVibrancy", v)
                                            }

                                            SettingSlider {
                                                Layout.fillWidth: true
                                                icon: "󰆗"
                                                label: I18n.t("setBlurContrast")
                                                from: 0.80; to: 1.40; step: 0.02; isPercent: true
                                                value: ShellState.blurContrast
                                                onChangedValue: v => ShellState.setAppearanceNumber("blurContrast", v)
                                            }

                                            SettingSlider {
                                                Layout.fillWidth: true
                                                icon: "󰖙"
                                                label: I18n.t("setBlurBrightness")
                                                from: 0.70; to: 1.25; step: 0.02; isPercent: true
                                                value: ShellState.blurBrightness
                                                onChangedValue: v => ShellState.setAppearanceNumber("blurBrightness", v)
                                            }

                                            SettingSlider {
                                                Layout.fillWidth: true
                                                icon: "󰌁"
                                                label: I18n.t("setBlurNoise")
                                                from: 0.000; to: 0.060; step: 0.002; isPercent: true
                                                value: ShellState.blurNoise
                                                onChangedValue: v => ShellState.setAppearanceNumber("blurNoise", v)
                                            }
                                        }

                                        SettingSlider {
                                            Layout.fillWidth: true
                                            icon: "󰖲"
                                            label: I18n.t("setOpacity")
                                            from: 0.72; to: 1.00; step: 0.02; isPercent: true
                                            value: ShellState.activeOpacity
                                            onChangedValue: v => ShellState.setAppearanceNumber("activeOpacity", v)
                                        }
                                    }
                                }

                                // Card 2: Appearance Profile (Density, Corners & Live Font Pickers)
                                SettingsCard {
                                    title: I18n.t("setCardProfile")
                                    icon: "󰛖"
                                    accentColor: Theme.tertiary

                                    RowLayout {
                                        Layout.fillWidth: true
                                        spacing: Theme.gapMd

                                        ColumnLayout {
                                            Layout.fillWidth: true
                                            spacing: 5
                                            Text { text: I18n.t("setDensity"); font.family: Theme.fontUi; font.pixelSize: 11; font.weight: Font.Medium; color: Theme.fgSurfaceVariant }
                                            SegmentedControl {
                                                compact: true
                                                model: [
                                                    { id: "compact",     label: I18n.t("densityCompact") },
                                                    { id: "comfortable", label: I18n.t("densityComfort") }
                                                ]
                                                currentValue: ShellState.uiDensity
                                                onSelected: id => ShellState.setSetting("uiDensity", id)
                                            }
                                        }

                                        ColumnLayout {
                                            Layout.fillWidth: true
                                            spacing: 5
                                            Text { text: I18n.t("setCorners"); font.family: Theme.fontUi; font.pixelSize: 11; font.weight: Font.Medium; color: Theme.fgSurfaceVariant }
                                            SegmentedControl {
                                                compact: true
                                                model: [
                                                    { id: "sharp", label: I18n.t("cornerSharp") },
                                                    { id: "soft",  label: I18n.t("cornerSoft") },
                                                    { id: "pill",  label: I18n.t("cornerPill") }
                                                ]
                                                currentValue: ShellState.cornerProfile
                                                onSelected: id => ShellState.setSetting("cornerProfile", id)
                                            }
                                        }
                                    }

                                    // UI Font Family Picker
                                    ColumnLayout {
                                        Layout.fillWidth: true
                                        spacing: 6
                                        Text { text: I18n.t("setFontUi"); font.family: Theme.fontUi; font.pixelSize: 11; font.weight: Font.Medium; color: Theme.fgSurfaceVariant }
                                        RowLayout {
                                            Layout.fillWidth: true
                                            spacing: 6
                                            Repeater {
                                                model: ["Inter", "Inter Display", "Adwaita Sans", "FreeSans"]
                                                Rectangle {
                                                    id: uiFontChip
                                                    required property string modelData
                                                    readonly property bool act: ShellState.fontUiFamily === modelData
                                                    Layout.fillWidth: true
                                                    implicitHeight: 32
                                                    radius: Theme.rSm
                                                    color: act ? Theme.primaryContainer : (ufMouse.containsMouse ? Theme.tonalHigh : Theme.tonalMid)
                                                    Behavior on color { ColorAnimation { duration: ShellState.animMs(110) } }
                                                    Text {
                                                        anchors.centerIn: parent
                                                        text: uiFontChip.modelData
                                                        font.family: uiFontChip.modelData
                                                        font.pixelSize: 11
                                                        font.weight: uiFontChip.act ? Font.DemiBold : Font.Medium
                                                        color: uiFontChip.act ? Theme.fgPrimaryContainer : Theme.fgSurface
                                                        elide: Text.ElideRight
                                                        width: parent.width - 12
                                                        horizontalAlignment: Text.AlignHCenter
                                                    }
                                                    MouseArea {
                                                        id: ufMouse
                                                        anchors.fill: parent
                                                        hoverEnabled: true
                                                        cursorShape: Qt.PointingHandCursor
                                                        onClicked: ShellState.setSetting("fontUiFamily", uiFontChip.modelData)
                                                    }
                                                }
                                            }
                                        }
                                    }

                                    // Monospace Font Picker
                                    ColumnLayout {
                                        Layout.fillWidth: true
                                        spacing: 6
                                        Text { text: I18n.t("setFontMono"); font.family: Theme.fontUi; font.pixelSize: 11; font.weight: Font.Medium; color: Theme.fgSurfaceVariant }
                                        RowLayout {
                                            Layout.fillWidth: true
                                            spacing: 6
                                            Repeater {
                                                model: [
                                                    { fam: "JetBrainsMono Nerd Font",   lbl: "JetBrainsMono" },
                                                    { fam: "JetBrainsMonoNL Nerd Font", lbl: "JBMono NL" },
                                                    { fam: "Adwaita Mono",              lbl: "Adwaita Mono" },
                                                    { fam: "FreeMono",                  lbl: "FreeMono" }
                                                ]
                                                Rectangle {
                                                    id: monoChip
                                                    required property var modelData
                                                    readonly property bool act: ShellState.fontMonoFamily === modelData.fam
                                                    Layout.fillWidth: true
                                                    implicitHeight: 32
                                                    radius: Theme.rSm
                                                    color: act ? Theme.primaryContainer : (mfMouse.containsMouse ? Theme.tonalHigh : Theme.tonalMid)
                                                    Behavior on color { ColorAnimation { duration: ShellState.animMs(110) } }
                                                    Text {
                                                        anchors.centerIn: parent
                                                        text: monoChip.modelData.lbl
                                                        font.family: monoChip.modelData.fam
                                                        font.pixelSize: 11
                                                        font.weight: monoChip.act ? Font.DemiBold : Font.Medium
                                                        color: monoChip.act ? Theme.fgPrimaryContainer : Theme.fgSurface
                                                        elide: Text.ElideRight
                                                        width: parent.width - 12
                                                        horizontalAlignment: Text.AlignHCenter
                                                    }
                                                    MouseArea {
                                                        id: mfMouse
                                                        anchors.fill: parent
                                                        hoverEnabled: true
                                                        cursorShape: Qt.PointingHandCursor
                                                        onClicked: ShellState.setSetting("fontMonoFamily", monoChip.modelData.fam)
                                                    }
                                                }
                                            }
                                        }
                                    }
                                }

                                // Card 3: Motion & Animations Studio (Hyprland 0.57 Lua + Quickshell)
                                SettingsCard {
                                    title: I18n.t("setCardMotion")
                                    subtitle: I18n.t("setCardMotionSub")
                                    icon: "󱐋"
                                    accentColor: Theme.primary

                                    headerExtra: Rectangle {
                                        implicitWidth: testMotRow.implicitWidth + 20
                                        implicitHeight: 28
                                        radius: Theme.rPill
                                        color: testMotMouse.containsMouse ? Theme.primary : Theme.primaryContainer
                                        Behavior on color { ColorAnimation { duration: ShellState.animMs(110) } }

                                        RowLayout {
                                            id: testMotRow
                                            anchors.centerIn: parent
                                            spacing: 5
                                            Text {
                                                text: "󰐊"
                                                font.family: Theme.fontIcon
                                                font.pixelSize: 12
                                                color: testMotMouse.containsMouse ? Theme.contrastInk(Theme.primary) : Theme.fgPrimaryContainer
                                            }
                                            Text {
                                                text: I18n.t("setAnimTestPreview")
                                                font.family: Theme.fontUi
                                                font.pixelSize: 11
                                                font.weight: Font.DemiBold
                                                color: testMotMouse.containsMouse ? Theme.contrastInk(Theme.primary) : Theme.fgPrimaryContainer
                                            }
                                        }
                                        MouseArea {
                                            id: testMotMouse
                                            anchors.fill: parent
                                            hoverEnabled: true
                                            cursorShape: Qt.PointingHandCursor
                                            onClicked: win.motionPreviewToggled = !win.motionPreviewToggled
                                        }
                                    }

                                    // 5 Curated Motion Presets
                                    RowLayout {
                                        Layout.fillWidth: true
                                        spacing: 6

                                        Repeater {
                                            model: [
                                                { id: "instant", icon: "󰅙", label: I18n.t("animInstant"), sub: "0ms" },
                                                { id: "snappy",  icon: "󱐋", label: I18n.t("animSnappy"),  sub: "Fast" },
                                                { id: "smooth",  icon: "󰓅", label: I18n.t("animSmooth"),  sub: "Fluid" },
                                                { id: "bouncy",  icon: "󰔡", label: I18n.t("animBouncy"),  sub: "Spring" },
                                                { id: "minimal", icon: "󰘖", label: I18n.t("animMinimal"), sub: "Fade" }
                                            ]

                                            Rectangle {
                                                id: motPreCard
                                                required property var modelData
                                                readonly property bool isCur: ShellState.animSpeed === modelData.id
                                                Layout.fillWidth: true
                                                implicitHeight: Theme.isCompact ? 46 : 52
                                                radius: Theme.rMd
                                                clip: true
                                                color: isCur ? Theme.primary : (mpMouse.containsMouse ? Theme.tonalHigh : Theme.tonalMid)
                                                Behavior on color { ColorAnimation { duration: ShellState.animMs(115) } }

                                                StateLayer {
                                                    rippleColor: motPreCard.isCur ? Theme.contrastInk(Theme.primary) : Theme.fgSurface
                                                    maxOpacity: 0.14
                                                }

                                                ColumnLayout {
                                                    anchors.centerIn: parent
                                                    width: parent.width - 10
                                                    spacing: 1
                                                    RowLayout {
                                                        Layout.alignment: Qt.AlignHCenter
                                                        spacing: 4
                                                        Text {
                                                            text: motPreCard.modelData.icon
                                                            font.family: Theme.fontIcon
                                                            font.pixelSize: 13
                                                            color: motPreCard.isCur ? Theme.contrastInk(Theme.primary) : Theme.primary
                                                        }
                                                        Text {
                                                            text: motPreCard.modelData.label
                                                            font.family: Theme.fontUi
                                                            font.pixelSize: 11
                                                            font.weight: motPreCard.isCur ? Font.Bold : Font.Medium
                                                            color: motPreCard.isCur ? Theme.contrastInk(Theme.primary) : Theme.fgSurface
                                                            elide: Text.ElideRight
                                                        }
                                                    }
                                                    Text {
                                                        Layout.alignment: Qt.AlignHCenter
                                                        text: motPreCard.modelData.sub
                                                        font.family: Theme.fontMono
                                                        font.pixelSize: 9
                                                        color: motPreCard.isCur ? Theme.contrastInk(Theme.primary) : Theme.fgSurfaceVariant
                                                        opacity: motPreCard.isCur ? 0.85 : 0.72
                                                    }
                                                }

                                                MouseArea {
                                                    id: mpMouse
                                                    anchors.fill: parent
                                                    hoverEnabled: true
                                                    cursorShape: Qt.PointingHandCursor
                                                    onClicked: {
                                                        ShellState.setAnimSpeed(motPreCard.modelData.id);
                                                        win.motionPreviewToggled = !win.motionPreviewToggled;
                                                    }
                                                }
                                            }
                                        }
                                    }

                                    // Interactive Live Motion Sandbox Track
                                    Rectangle {
                                        id: motionTrack
                                        Layout.fillWidth: true
                                        implicitHeight: 42
                                        radius: Theme.rMd
                                        color: Theme.tonalMid
                                        clip: true

                                        Text {
                                            anchors.centerIn: parent
                                            text: I18n.t("setAnimTestHint") + "  ·  " + ShellState.animMs(340) + " ms"
                                            font.family: Theme.fontMono
                                            font.pixelSize: 10
                                            color: Theme.fgSurfaceVariant
                                            opacity: 0.65
                                        }

                                        Rectangle {
                                            id: motionPill
                                            width: 68
                                            height: 28
                                            radius: Theme.rPill
                                            anchors.verticalCenter: parent.verticalCenter
                                            x: win.motionPreviewToggled ? Math.max(8, motionTrack.width - width - 8) : 8
                                            scale: win.motionPreviewToggled ? 1.0 : 0.94
                                            color: Theme.primary

                                            Behavior on x {
                                                NumberAnimation {
                                                    duration: ShellState.animMs(340)
                                                    easing.type: ShellState.animUseBezier ? Easing.BezierSpline : ShellState.animEase
                                                    easing.bezierCurve: [ShellState.bezierX1, ShellState.bezierY1, ShellState.bezierX2, ShellState.bezierY2, 1.0, 1.0]
                                                    easing.overshoot: (!ShellState.animUseBezier && ShellState.animSpeed === "bouncy")
                                                        ? Math.max(1.15, Math.min(2.6, (44 - ShellState.springDamping) / 10.0))
                                                        : 1.0
                                                }
                                            }
                                            Behavior on scale {
                                                NumberAnimation {
                                                    duration: ShellState.animMs(260)
                                                    easing.type: ShellState.animEase
                                                }
                                            }

                                            RowLayout {
                                                anchors.centerIn: parent
                                                spacing: 4
                                                Text {
                                                    text: "󱐋"
                                                    font.family: Theme.fontIcon
                                                    font.pixelSize: 12
                                                    color: Theme.contrastInk(Theme.primary)
                                                }
                                                Text {
                                                    text: ShellState.animSpeed.toUpperCase()
                                                    font.family: Theme.fontMono
                                                    font.pixelSize: 9
                                                    font.bold: true
                                                    color: Theme.contrastInk(Theme.primary)
                                                }
                                            }
                                        }

                                        MouseArea {
                                            anchors.fill: parent
                                            cursorShape: Qt.PointingHandCursor
                                            onClicked: win.motionPreviewToggled = !win.motionPreviewToggled
                                        }
                                    }

                                    // Fine-grained Hyprland & Quickshell Controls (hidden in Instant mode)
                                    ColumnLayout {
                                        visible: ShellState.animSpeed !== "instant"
                                        Layout.fillWidth: true
                                        spacing: Theme.gapSm + 2

                                        // Window / Workspace / Layer styles
                                        ColumnLayout {
                                            Layout.fillWidth: true
                                            spacing: 5
                                            Text { text: I18n.t("setAnimWindowStyle"); font.family: Theme.fontUi; font.pixelSize: 11; font.weight: Font.Medium; color: Theme.fgSurfaceVariant }
                                            SegmentedControl {
                                                compact: true
                                                model: [
                                                    { id: "popin",  label: "Pop-in" },
                                                    { id: "slide",  label: "Slide" },
                                                    { id: "gnomed", label: "Gnomed" },
                                                    { id: "fade",   label: "Fade" }
                                                ]
                                                currentValue: ShellState.animWindowStyle
                                                onSelected: id => ShellState.setAnimOption("animWindowStyle", id)
                                            }
                                        }

                                        RowLayout {
                                            Layout.fillWidth: true
                                            spacing: Theme.gapMd

                                            ColumnLayout {
                                                Layout.fillWidth: true
                                                spacing: 5
                                                Text { text: I18n.t("setAnimWorkspaceStyle"); font.family: Theme.fontUi; font.pixelSize: 11; font.weight: Font.Medium; color: Theme.fgSurfaceVariant }
                                                SegmentedControl {
                                                    compact: true
                                                    model: [
                                                        { id: "slide",     label: "Slide" },
                                                        { id: "slidevert", label: "Vertical" },
                                                        { id: "slidefade", label: "Slidefade" },
                                                        { id: "fade",      label: "Fade" }
                                                    ]
                                                    currentValue: ShellState.animWorkspaceStyle
                                                    onSelected: id => ShellState.setAnimOption("animWorkspaceStyle", id)
                                                }
                                            }

                                            ColumnLayout {
                                                Layout.preferredWidth: 210
                                                spacing: 5
                                                Text { text: I18n.t("setAnimLayerStyle"); font.family: Theme.fontUi; font.pixelSize: 11; font.weight: Font.Medium; color: Theme.fgSurfaceVariant }
                                                SegmentedControl {
                                                    compact: true
                                                    model: [
                                                        { id: "popin", label: "Pop-in" },
                                                        { id: "slide", label: "Slide" },
                                                        { id: "fade",  label: "Fade" }
                                                    ]
                                                    currentValue: ShellState.animLayerStyle
                                                    onSelected: id => ShellState.setAnimOption("animLayerStyle", id)
                                                }
                                            }
                                        }

                                        // Duration Scale + Curve Engine Switcher (Physics Springs vs Custom Cubic Bézier)
                                        SettingSlider {
                                            Layout.fillWidth: true
                                            icon: "󰓅"
                                            label: I18n.t("setAnimDurationScale")
                                            from: 0.40; to: 1.80; step: 0.05; suffix: "x"
                                            value: ShellState.animDurationScale
                                            onChangedValue: v => ShellState.setAnimOption("animDurationScale", v)
                                        }

                                        ColumnLayout {
                                            Layout.fillWidth: true
                                            spacing: 5
                                            Text { text: I18n.t("setAnimCurveEngine"); font.family: Theme.fontUi; font.pixelSize: 11; font.weight: Font.Medium; color: Theme.fgSurfaceVariant }
                                            SegmentedControl {
                                                compact: true
                                                model: [
                                                    { id: "spring", icon: "󰔡", label: I18n.t("animEngineSpring") },
                                                    { id: "bezier", icon: "󰘖", label: I18n.t("animEngineBezier") }
                                                ]
                                                currentValue: ShellState.animUseBezier ? "bezier" : "spring"
                                                onSelected: id => ShellState.setAnimOption("animUseBezier", id === "bezier")
                                            }
                                        }

                                        RowLayout {
                                            visible: !ShellState.animUseBezier && ShellState.animSpeed !== "minimal"
                                            Layout.fillWidth: true
                                            spacing: Theme.gapMd

                                            SettingSlider {
                                                Layout.fillWidth: true
                                                icon: "󱐋"
                                                label: I18n.t("setSpringStiffness")
                                                from: 200; to: 550; step: 10
                                                value: ShellState.springStiffness
                                                onChangedValue: v => ShellState.setAnimOption("springStiffness", Math.round(v))
                                            }

                                            SettingSlider {
                                                Layout.fillWidth: true
                                                icon: "󰔡"
                                                label: I18n.t("setSpringDamping")
                                                from: 16; to: 42; step: 1
                                                value: ShellState.springDamping
                                                onChangedValue: v => ShellState.setAnimOption("springDamping", Math.round(v))
                                            }
                                        }

                                        // Custom Cubic Bézier Curve Editor + Live 2D Graph (0% idle GPU)
                                        Rectangle {
                                            visible: ShellState.animUseBezier
                                            Layout.fillWidth: true
                                            implicitHeight: bezCol.implicitHeight + 22
                                            radius: Theme.rMd
                                            color: Theme.tonalLow

                                            ColumnLayout {
                                                id: bezCol
                                                anchors.left: parent.left
                                                anchors.right: parent.right
                                                anchors.top: parent.top
                                                anchors.margins: 11
                                                spacing: 10

                                                RowLayout {
                                                    Layout.fillWidth: true
                                                    spacing: 12

                                                    // Live 2D Cubic Bézier Curve Visualizer
                                                    Rectangle {
                                                        implicitWidth: 116
                                                        implicitHeight: 116
                                                        radius: Theme.rMd
                                                        color: Theme.tonalMid
                                                        clip: true

                                                        Canvas {
                                                            id: bezierCanvas
                                                            anchors.fill: parent
                                                            readonly property real cx1: ShellState.bezierX1
                                                            readonly property real cy1: ShellState.bezierY1
                                                            readonly property real cx2: ShellState.bezierX2
                                                            readonly property real cy2: ShellState.bezierY2
                                                            readonly property color pri: Theme.primary
                                                            readonly property color ter: Theme.tertiary
                                                            readonly property color fgv: Theme.fgSurfaceVariant

                                                            onCx1Changed: requestPaint()
                                                            onCy1Changed: requestPaint()
                                                            onCx2Changed: requestPaint()
                                                            onCy2Changed: requestPaint()
                                                            onPriChanged: requestPaint()
                                                            Component.onCompleted: requestPaint()

                                                            onPaint: {
                                                                const ctx = getContext("2d");
                                                                const w = width, h = height;
                                                                ctx.clearRect(0, 0, w, h);
                                                                const padX = 14, padTop = 24, padBot = 18;
                                                                const gw = w - padX * 2;
                                                                const gh = h - padTop - padBot;
                                                                const mx = v => padX + v * gw;
                                                                const my = v => (h - padBot) - v * gh;

                                                                // Reference box (0..1) and diagonal linear baseline
                                                                ctx.strokeStyle = Qt.rgba(fgv.r, fgv.g, fgv.b, 0.16);
                                                                ctx.lineWidth = 1;
                                                                ctx.strokeRect(mx(0), my(1), gw, gh);
                                                                ctx.beginPath();
                                                                ctx.moveTo(mx(0), my(0));
                                                                ctx.lineTo(mx(1), my(1));
                                                                ctx.stroke();

                                                                // Handle tangent lines
                                                                ctx.strokeStyle = Qt.rgba(ter.r, ter.g, ter.b, 0.55);
                                                                ctx.lineWidth = 1.25;
                                                                ctx.beginPath();
                                                                ctx.moveTo(mx(0), my(0));
                                                                ctx.lineTo(mx(cx1), my(cy1));
                                                                ctx.moveTo(mx(1), my(1));
                                                                ctx.lineTo(mx(cx2), my(cy2));
                                                                ctx.stroke();

                                                                // Cubic Bézier curve
                                                                ctx.strokeStyle = pri;
                                                                ctx.lineWidth = 2.5;
                                                                ctx.beginPath();
                                                                ctx.moveTo(mx(0), my(0));
                                                                ctx.bezierCurveTo(mx(cx1), my(cy1), mx(cx2), my(cy2), mx(1), my(1));
                                                                ctx.stroke();

                                                                // P1 & P2 control handles
                                                                const pts = [[cx1, cy1], [cx2, cy2]];
                                                                for (let i = 0; i < pts.length; i++) {
                                                                    ctx.fillStyle = ter;
                                                                    ctx.beginPath();
                                                                    ctx.arc(mx(pts[i][0]), my(pts[i][1]), 4, 0, Math.PI * 2);
                                                                    ctx.fill();
                                                                }
                                                            }
                                                        }
                                                    }

                                                    // 4 Precision Sliders (X1, Y1, X2, Y2)
                                                    GridLayout {
                                                        Layout.fillWidth: true
                                                        columns: 2
                                                        columnSpacing: 10
                                                        rowSpacing: 4

                                                        SettingSlider {
                                                            Layout.fillWidth: true
                                                            label: "X1"
                                                            from: 0.00; to: 1.00; step: 0.02
                                                            value: ShellState.bezierX1
                                                            onChangedValue: v => ShellState.setAnimOption("bezierX1", Math.round(v * 100) / 100)
                                                        }
                                                        SettingSlider {
                                                            Layout.fillWidth: true
                                                            label: "Y1"
                                                            from: -0.40; to: 1.60; step: 0.04
                                                            value: ShellState.bezierY1
                                                            onChangedValue: v => ShellState.setAnimOption("bezierY1", Math.round(v * 100) / 100)
                                                        }
                                                        SettingSlider {
                                                            Layout.fillWidth: true
                                                            label: "X2"
                                                            from: 0.00; to: 1.00; step: 0.02
                                                            value: ShellState.bezierX2
                                                            onChangedValue: v => ShellState.setAnimOption("bezierX2", Math.round(v * 100) / 100)
                                                        }
                                                        SettingSlider {
                                                            Layout.fillWidth: true
                                                            label: "Y2"
                                                            from: -0.40; to: 1.60; step: 0.04
                                                            value: ShellState.bezierY2
                                                            onChangedValue: v => ShellState.setAnimOption("bezierY2", Math.round(v * 100) / 100)
                                                        }
                                                    }
                                                }

                                                // Quick Bézier Curve Presets + Live Readout
                                                RowLayout {
                                                    Layout.fillWidth: true
                                                    spacing: 6

                                                    Repeater {
                                                        model: [
                                                            { lbl: "Quint Out",    pts: [0.22, 1.00, 0.36, 1.00] },
                                                            { lbl: "M3 Overshoot", pts: [0.34, 1.32, 0.64, 1.00] },
                                                            { lbl: "Expo Snap",    pts: [0.16, 1.00, 0.30, 1.00] },
                                                            { lbl: "Linear",       pts: [0.25, 0.25, 0.75, 0.75] }
                                                        ]

                                                        delegate: Rectangle {
                                                            id: bzPreChip
                                                            required property var modelData
                                                            readonly property bool isCur:
                                                                Math.abs(ShellState.bezierX1 - modelData.pts[0]) < 0.02 &&
                                                                Math.abs(ShellState.bezierY1 - modelData.pts[1]) < 0.03 &&
                                                                Math.abs(ShellState.bezierX2 - modelData.pts[2]) < 0.02 &&
                                                                Math.abs(ShellState.bezierY2 - modelData.pts[3]) < 0.03
                                                            implicitWidth: bzLbl.implicitWidth + 14
                                                            implicitHeight: 24
                                                            radius: Theme.rXs
                                                            color: isCur ? Theme.primaryContainer : (bzM.containsMouse ? Theme.tonalHigh : Theme.tonalMid)
                                                            Text {
                                                                id: bzLbl
                                                                anchors.centerIn: parent
                                                                text: bzPreChip.modelData.lbl
                                                                font.family: Theme.fontUi
                                                                font.pixelSize: 10
                                                                font.weight: bzPreChip.isCur ? Font.DemiBold : Font.Medium
                                                                color: bzPreChip.isCur ? Theme.fgPrimaryContainer : Theme.fgSurfaceVariant
                                                            }
                                                            MouseArea {
                                                                id: bzM
                                                                anchors.fill: parent
                                                                hoverEnabled: true
                                                                cursorShape: Qt.PointingHandCursor
                                                                onClicked: {
                                                                    const p = bzPreChip.modelData.pts;
                                                                    ShellState.setAnimBezierPreset(p[0], p[1], p[2], p[3]);
                                                                    win.motionPreviewToggled = !win.motionPreviewToggled;
                                                                }
                                                            }
                                                        }
                                                    }

                                                    Item { Layout.fillWidth: true }

                                                    Text {
                                                        text: "bezier(" + ShellState.bezierX1.toFixed(2) + ", " + ShellState.bezierY1.toFixed(2) + ", " + ShellState.bezierX2.toFixed(2) + ", " + ShellState.bezierY2.toFixed(2) + ")"
                                                        font.family: Theme.fontMono
                                                        font.pixelSize: 9
                                                        color: Theme.primary
                                                    }
                                                }
                                            }
                                        }

                                        // Per-Category Toggles (Windows / Workspaces / Layers / Borders)
                                        ColumnLayout {
                                            Layout.fillWidth: true
                                            spacing: 5
                                            Text { text: I18n.t("setAnimCategories"); font.family: Theme.fontUi; font.pixelSize: 11; font.weight: Font.Medium; color: Theme.fgSurfaceVariant }
                                            RowLayout {
                                                Layout.fillWidth: true
                                                spacing: 6
                                                Repeater {
                                                    model: [
                                                        { key: "animWindowsEnabled",    icon: "󰖲", label: I18n.t("setAnimCatWindows"),    on: ShellState.animWindowsEnabled },
                                                        { key: "animWorkspacesEnabled", icon: "󰖯", label: I18n.t("setAnimCatWorkspaces"), on: ShellState.animWorkspacesEnabled },
                                                        { key: "animLayersEnabled",     icon: "󰌨", label: I18n.t("setAnimCatLayers"),     on: ShellState.animLayersEnabled },
                                                        { key: "animBorderEnabled",     icon: "󰗘", label: I18n.t("setAnimCatBorder"),     on: ShellState.animBorderEnabled }
                                                    ]
                                                    Rectangle {
                                                        id: animCatChip
                                                        required property var modelData
                                                        Layout.fillWidth: true
                                                        implicitHeight: 32
                                                        radius: Theme.rSm
                                                        color: modelData.on ? Theme.primaryContainer : (acMouse.containsMouse ? Theme.tonalHigh : Theme.tonalMid)
                                                        Behavior on color { ColorAnimation { duration: ShellState.animMs(110) } }
                                                        RowLayout {
                                                            anchors.centerIn: parent
                                                            spacing: 5
                                                            Text {
                                                                text: animCatChip.modelData.icon
                                                                font.family: Theme.fontIcon
                                                                font.pixelSize: 13
                                                                color: animCatChip.modelData.on ? Theme.fgPrimaryContainer : Theme.fgSurfaceVariant
                                                            }
                                                            Text {
                                                                text: animCatChip.modelData.label
                                                                font.family: Theme.fontUi
                                                                font.pixelSize: 11
                                                                font.weight: animCatChip.modelData.on ? Font.DemiBold : Font.Medium
                                                                color: animCatChip.modelData.on ? Theme.fgPrimaryContainer : Theme.fgSurface
                                                            }
                                                        }
                                                        MouseArea {
                                                            id: acMouse
                                                            anchors.fill: parent
                                                            hoverEnabled: true
                                                            cursorShape: Qt.PointingHandCursor
                                                            onClicked: ShellState.setAnimOption(animCatChip.modelData.key, !animCatChip.modelData.on)
                                                        }
                                                    }
                                                }
                                            }
                                        }
                                    }
                                }

                                // Card 4: Cursor Customisation (live hyprctl setcursor + persistent Hyprland Lua)
                                SettingsCard {
                                    title: I18n.t("setCardCursor")
                                    subtitle: I18n.t("setCardCursorSub")
                                    icon: "󰇀"
                                    accentColor: Theme.primary

                                    headerExtra: RowLayout {
                                        spacing: 6

                                        Rectangle {
                                            implicitWidth: rescanCurLbl.implicitWidth + 14
                                            implicitHeight: 26
                                            radius: Theme.rSm
                                            color: rescanCurM.containsMouse ? Theme.tonalHigh : Theme.tonalMid
                                            Text {
                                                id: rescanCurLbl
                                                anchors.centerIn: parent
                                                text: "󰑐 " + I18n.t("cursorRescan")
                                                font.family: Theme.fontUi
                                                font.pixelSize: 11
                                                color: Theme.fgSurface
                                            }
                                            MouseArea {
                                                id: rescanCurM
                                                anchors.fill: parent
                                                hoverEnabled: true
                                                cursorShape: Qt.PointingHandCursor
                                                onClicked: win.refreshCursorThemes()
                                            }
                                        }

                                        Rectangle {
                                            implicitWidth: rstCurLbl.implicitWidth + 14
                                            implicitHeight: 26
                                            radius: Theme.rSm
                                            color: rstCurM.containsMouse ? Theme.tonalHigh : Theme.tonalMid
                                            Text {
                                                id: rstCurLbl
                                                anchors.centerIn: parent
                                                text: I18n.t("setReset")
                                                font.family: Theme.fontUi
                                                font.pixelSize: 11
                                                color: Theme.fgSurfaceVariant
                                            }
                                            MouseArea {
                                                id: rstCurM
                                                anchors.fill: parent
                                                hoverEnabled: true
                                                cursorShape: Qt.PointingHandCursor
                                                onClicked: ShellState.applyCursor("Vimix-cursors", 24)
                                            }
                                        }
                                    }

                                    Text {
                                        text: I18n.t("setCursorTheme") + " (" + win.cursorThemes.length + ")"
                                        font.family: Theme.fontUi
                                        font.pixelSize: 11
                                        font.weight: Font.Medium
                                        color: Theme.fgSurfaceVariant
                                    }

                                    Text {
                                        visible: win.cursorThemesLoaded && win.cursorThemes.length === 0
                                        text: I18n.t("cursorEmptyHint")
                                        font.family: Theme.fontUi
                                        font.pixelSize: 11
                                        color: Theme.fgSurfaceVariant
                                        opacity: 0.78
                                        wrapMode: Text.Wrap
                                        Layout.fillWidth: true
                                    }

                                    Flow {
                                        Layout.fillWidth: true
                                        spacing: 6

                                        Repeater {
                                            model: win.cursorThemes

                                            delegate: Rectangle {
                                                id: curChip
                                                required property var modelData
                                                readonly property bool isCur: ShellState.cursorTheme === modelData.id
                                                implicitWidth: curChipRow.implicitWidth + 18
                                                implicitHeight: 32
                                                radius: Theme.rSm
                                                color: isCur ? Theme.primary : (curChipM.containsMouse ? Theme.tonalHigh : Theme.tonalMid)
                                                Behavior on color { ColorAnimation { duration: ShellState.animMs(110) } }

                                                RowLayout {
                                                    id: curChipRow
                                                    anchors.centerIn: parent
                                                    spacing: 6

                                                    Text {
                                                        text: "󰇀"
                                                        font.family: Theme.fontIcon
                                                        font.pixelSize: 12
                                                        color: curChip.isCur ? Theme.contrastInk(Theme.primary) : Theme.primary
                                                    }

                                                    Text {
                                                        text: curChip.modelData.name || curChip.modelData.id
                                                        font.family: Theme.fontUi
                                                        font.pixelSize: 11
                                                        font.weight: curChip.isCur ? Font.Bold : Font.Medium
                                                        color: curChip.isCur ? Theme.contrastInk(Theme.primary) : Theme.fgSurface
                                                    }

                                                    Rectangle {
                                                        visible: curChip.modelData.hyprcursor === true
                                                        implicitWidth: hcTxt.implicitWidth + 8
                                                        implicitHeight: 16
                                                        radius: 4
                                                        color: curChip.isCur
                                                            ? Qt.rgba(Theme.contrastInk(Theme.primary).r, Theme.contrastInk(Theme.primary).g, Theme.contrastInk(Theme.primary).b, 0.18)
                                                            : Theme.tonalHigh
                                                        Text {
                                                            id: hcTxt
                                                            anchors.centerIn: parent
                                                            text: "Hypr"
                                                            font.family: Theme.fontMono
                                                            font.pixelSize: 8
                                                            font.bold: true
                                                            color: curChip.isCur ? Theme.contrastInk(Theme.primary) : Theme.tertiary
                                                        }
                                                    }
                                                }

                                                MouseArea {
                                                    id: curChipM
                                                    anchors.fill: parent
                                                    hoverEnabled: true
                                                    cursorShape: Qt.PointingHandCursor
                                                    onClicked: ShellState.applyCursor(curChip.modelData.id, ShellState.cursorSize)
                                                }
                                            }
                                        }
                                    }

                                    RowLayout {
                                        Layout.fillWidth: true
                                        spacing: 12

                                        SettingSlider {
                                            Layout.fillWidth: true
                                            label: I18n.t("setCursorSize")
                                            from: 16; to: 48; step: 2; suffix: " px"
                                            value: ShellState.cursorSize
                                            onChangedValue: v => ShellState.applyCursor(ShellState.cursorTheme, Math.round(v))
                                        }

                                        // Scaled live visual size preview badge
                                        Rectangle {
                                            implicitWidth: 56
                                            implicitHeight: 56
                                            radius: Theme.rMd
                                            color: Theme.tonalLow
                                            Text {
                                                anchors.centerIn: parent
                                                text: "󰇀"
                                                font.family: Theme.fontIcon
                                                font.pixelSize: Math.max(16, Math.min(44, ShellState.cursorSize))
                                                color: Theme.primary
                                                Behavior on font.pixelSize { NumberAnimation { duration: ShellState.animMs(110); easing.type: Easing.OutCubic } }
                                            }
                                        }
                                    }

                                    RowLayout {
                                        Layout.fillWidth: true
                                        spacing: 6

                                        Repeater {
                                            model: [16, 24, 32, 40, 48]

                                            delegate: Rectangle {
                                                id: szChip
                                                required property int modelData
                                                readonly property bool isCur: ShellState.cursorSize === modelData
                                                implicitWidth: 46
                                                implicitHeight: 26
                                                radius: Theme.rSm
                                                color: isCur ? Theme.primaryContainer : (szChipM.containsMouse ? Theme.tonalHigh : Theme.tonalMid)
                                                Behavior on color { ColorAnimation { duration: ShellState.animMs(100) } }

                                                Text {
                                                    anchors.centerIn: parent
                                                    text: szChip.modelData + "px"
                                                    font.family: Theme.fontMono
                                                    font.pixelSize: 10
                                                    font.bold: szChip.isCur
                                                    color: szChip.isCur ? Theme.fgPrimaryContainer : Theme.fgSurfaceVariant
                                                }
                                                MouseArea {
                                                    id: szChipM
                                                    anchors.fill: parent
                                                    hoverEnabled: true
                                                    cursorShape: Qt.PointingHandCursor
                                                    onClicked: ShellState.applyCursor(ShellState.cursorTheme, szChip.modelData)
                                                }
                                            }
                                        }

                                        Item { Layout.fillWidth: true }
                                    }

                                    Text {
                                        text: I18n.t("cursorPersistHint")
                                        font.family: Theme.fontMono
                                        font.pixelSize: 9
                                        color: Theme.fgSurfaceVariant
                                        opacity: 0.72
                                        wrapMode: Text.Wrap
                                        Layout.fillWidth: true
                                    }
                                }

                                // Card 4b: System Icon Theme (GTK3 / GTK4 / Qt6 live sync + sample previews)
                                SettingsCard {
                                    title: I18n.t("setCardIcons")
                                    subtitle: I18n.t("setCardIconsSub")
                                    icon: "󰀻"
                                    accentColor: Theme.tertiary

                                    headerExtra: RowLayout {
                                        spacing: 6

                                        Rectangle {
                                            implicitWidth: rescanIconLbl.implicitWidth + 14
                                            implicitHeight: 26
                                            radius: Theme.rSm
                                            color: rescanIconM.containsMouse ? Theme.tonalHigh : Theme.tonalMid
                                            Text {
                                                id: rescanIconLbl
                                                anchors.centerIn: parent
                                                text: "󰑐 " + I18n.t("cursorRescan")
                                                font.family: Theme.fontUi
                                                font.pixelSize: 11
                                                color: Theme.fgSurface
                                            }
                                            MouseArea {
                                                id: rescanIconM
                                                anchors.fill: parent
                                                hoverEnabled: true
                                                cursorShape: Qt.PointingHandCursor
                                                onClicked: win.refreshIconThemes()
                                            }
                                        }

                                        Rectangle {
                                            implicitWidth: reloadIconLbl.implicitWidth + 14
                                            implicitHeight: 26
                                            radius: Theme.rSm
                                            color: reloadIconM.containsMouse ? Theme.tonalHigh : Theme.tonalMid
                                            Text {
                                                id: reloadIconLbl
                                                anchors.centerIn: parent
                                                text: "󰜉 " + I18n.t("iconReloadShell")
                                                font.family: Theme.fontUi
                                                font.pixelSize: 11
                                                color: Theme.fgSurface
                                            }
                                            MouseArea {
                                                id: reloadIconM
                                                anchors.fill: parent
                                                hoverEnabled: true
                                                cursorShape: Qt.PointingHandCursor
                                                onClicked: Quickshell.execDetached([Quickshell.env("HOME") + "/.local/bin/kova-ctl", "restart"])
                                            }
                                        }

                                        Rectangle {
                                            implicitWidth: rstIconLbl.implicitWidth + 14
                                            implicitHeight: 26
                                            radius: Theme.rSm
                                            color: rstIconM.containsMouse ? Theme.tonalHigh : Theme.tonalMid
                                            Text {
                                                id: rstIconLbl
                                                anchors.centerIn: parent
                                                text: I18n.t("setReset")
                                                font.family: Theme.fontUi
                                                font.pixelSize: 11
                                                color: Theme.fgSurfaceVariant
                                            }
                                            MouseArea {
                                                id: rstIconM
                                                anchors.fill: parent
                                                hoverEnabled: true
                                                cursorShape: Qt.PointingHandCursor
                                                onClicked: ShellState.applyIconTheme("Adwaita")
                                            }
                                        }
                                    }

                                    Text {
                                        text: I18n.t("setIconThemeLbl") + " (" + win.iconThemes.length + ")"
                                        font.family: Theme.fontUi
                                        font.pixelSize: 11
                                        font.weight: Font.Medium
                                        color: Theme.fgSurfaceVariant
                                    }

                                    Text {
                                        visible: win.iconThemesLoaded && win.iconThemes.length === 0
                                        text: I18n.t("iconEmptyHint")
                                        font.family: Theme.fontUi
                                        font.pixelSize: 11
                                        color: Theme.fgSurfaceVariant
                                        opacity: 0.78
                                        wrapMode: Text.Wrap
                                        Layout.fillWidth: true
                                    }

                                    Flow {
                                        Layout.fillWidth: true
                                        spacing: 8

                                        Repeater {
                                            model: win.iconThemes

                                            delegate: Rectangle {
                                                id: iconChip
                                                required property var modelData
                                                readonly property bool isCur: ShellState.iconTheme === modelData.id
                                                readonly property var previewList: Array.isArray(modelData.previews) ? modelData.previews : []
                                                implicitWidth: Math.max(176, iconChipCol.implicitWidth + 24)
                                                implicitHeight: iconChipCol.implicitHeight + 18
                                                radius: Theme.rMd
                                                color: isCur ? Theme.primary : (iconChipM.containsMouse ? Theme.tonalHigh : Theme.tonalMid)
                                                Behavior on color { ColorAnimation { duration: ShellState.animMs(110) } }

                                                ColumnLayout {
                                                    id: iconChipCol
                                                    anchors.centerIn: parent
                                                    spacing: 7

                                                    RowLayout {
                                                        spacing: 6

                                                        Text {
                                                            text: iconChip.modelData.name || iconChip.modelData.id
                                                            font.family: Theme.fontUi
                                                            font.pixelSize: 12
                                                            font.weight: iconChip.isCur ? Font.Bold : Font.Medium
                                                            color: iconChip.isCur ? Theme.contrastInk(Theme.primary) : Theme.fgSurface
                                                        }

                                                        Rectangle {
                                                            implicitWidth: srcIconTxt.implicitWidth + 8
                                                            implicitHeight: 16
                                                            radius: 4
                                                            color: iconChip.isCur
                                                                ? Qt.rgba(Theme.contrastInk(Theme.primary).r, Theme.contrastInk(Theme.primary).g, Theme.contrastInk(Theme.primary).b, 0.18)
                                                                : Theme.tonalHigh
                                                            Text {
                                                                id: srcIconTxt
                                                                anchors.centerIn: parent
                                                                text: iconChip.modelData.source === "user" ? I18n.t("iconBadgeUser") : I18n.t("iconBadgeSys")
                                                                font.family: Theme.fontMono
                                                                font.pixelSize: 8
                                                                font.bold: true
                                                                color: iconChip.isCur ? Theme.contrastInk(Theme.primary) : Theme.fgSurfaceVariant
                                                            }
                                                        }
                                                    }

                                                    // Live sample icon previews scanned from the theme directory
                                                    Row {
                                                        spacing: 8
                                                        visible: iconChip.previewList.length > 0

                                                        Repeater {
                                                            model: iconChip.previewList

                                                            delegate: Rectangle {
                                                                required property string modelData
                                                                width: 26
                                                                height: 26
                                                                radius: 6
                                                                color: iconChip.isCur
                                                                    ? Qt.rgba(Theme.contrastInk(Theme.primary).r, Theme.contrastInk(Theme.primary).g, Theme.contrastInk(Theme.primary).b, 0.14)
                                                                    : Theme.tonalLow

                                                                Image {
                                                                    anchors.centerIn: parent
                                                                    width: 18
                                                                    height: 18
                                                                    sourceSize.width: 36
                                                                    sourceSize.height: 36
                                                                    source: "file://" + encodeURI(parent.modelData)
                                                                    fillMode: Image.PreserveAspectFit
                                                                    smooth: true
                                                                    asynchronous: true
                                                                }
                                                            }
                                                        }
                                                    }
                                                }

                                                MouseArea {
                                                    id: iconChipM
                                                    anchors.fill: parent
                                                    hoverEnabled: true
                                                    cursorShape: Qt.PointingHandCursor
                                                    onClicked: ShellState.applyIconTheme(iconChip.modelData.id)
                                                }
                                            }
                                        }
                                    }

                                    Text {
                                        text: I18n.t("iconPersistHint")
                                        font.family: Theme.fontMono
                                        font.pixelSize: 9
                                        color: Theme.fgSurfaceVariant
                                        opacity: 0.72
                                        wrapMode: Text.Wrap
                                        Layout.fillWidth: true
                                    }
                                }

                                // Card 5: Layout, Hyprland Geometry & Power Tools
                                SettingsCard {
                                    title: I18n.t("setCardGeometry")
                                    icon: "󰖲"
                                    accentColor: Theme.secondary

                                    headerExtra: Rectangle {
                                        implicitWidth: resetDefLbl.implicitWidth + 18
                                        implicitHeight: 26
                                        radius: Theme.rSm
                                        color: rstDefMouse.containsMouse ? Theme.tonalHigh : Theme.tonalMid
                                        Text {
                                            id: resetDefLbl
                                            anchors.centerIn: parent
                                            text: "󰑐 " + I18n.t("setReset")
                                            font.family: Theme.fontUi
                                            font.pixelSize: 11
                                            color: Theme.fgSurface
                                        }
                                        MouseArea {
                                            id: rstDefMouse
                                            anchors.fill: parent
                                            hoverEnabled: true
                                            cursorShape: Qt.PointingHandCursor
                                            onClicked: {
                                                ShellState.applyGlassPreset("silk");
                                                ShellState.uiDensity = "comfortable";
                                                ShellState.cornerProfile = "soft";
                                                ShellState.fontUiFamily = "Inter";
                                                ShellState.fontMonoFamily = "JetBrainsMono Nerd Font";
                                                ShellState.popupStyle = "attached";
                                                ShellState.rounding = 16;
                                                ShellState.gapsOut = 12;
                                                ShellState.gapsIn = 6;
                                                ShellState.animSpeed = "snappy";
                                                ShellState.animDurationScale = 1.0;
                                                ShellState.animWindowStyle = "popin";
                                                ShellState.animWorkspaceStyle = "slide";
                                                ShellState.animLayerStyle = "popin";
                                                ShellState.springStiffness = 420;
                                                ShellState.springDamping = 31;
                                                ShellState.animWindowsEnabled = true;
                                                ShellState.animWorkspacesEnabled = true;
                                                ShellState.animLayersEnabled = true;
                                                ShellState.animBorderEnabled = true;
                                                ShellState.animUseBezier = false;
                                                ShellState.bezierX1 = 0.22;
                                                ShellState.bezierY1 = 1.00;
                                                ShellState.bezierX2 = 0.36;
                                                ShellState.bezierY2 = 1.00;
                                                ShellState.applyHyprAppearance();
                                                ShellState.syncUserHypr("animations");
                                            }
                                        }
                                    }

                                    ColumnLayout {
                                        Layout.fillWidth: true
                                        spacing: 5
                                        Text { text: I18n.t("setPopupStyle"); font.family: Theme.fontUi; font.pixelSize: 11; font.weight: Font.Medium; color: Theme.fgSurfaceVariant }
                                        SegmentedControl {
                                            compact: true
                                            model: [
                                                { id: "attached", icon: "󰆤", label: I18n.t("popupAttached") },
                                                { id: "floating", icon: "󱂬", label: I18n.t("popupFloating") }
                                            ]
                                            currentValue: ShellState.popupStyle
                                            onSelected: id => ShellState.setSetting("popupStyle", id)
                                        }
                                    }

                                    SettingSlider {
                                        Layout.fillWidth: true
                                        label: I18n.t("setRounding")
                                        from: 0; to: 28; step: 1; suffix: " px"
                                        value: ShellState.rounding
                                        onChangedValue: v => ShellState.setAppearanceNumber("rounding", v)
                                    }

                                    SettingSlider {
                                        Layout.fillWidth: true
                                        label: I18n.t("setGapsOut")
                                        from: 0; to: 32; step: 2; suffix: " px"
                                        value: ShellState.gapsOut
                                        onChangedValue: v => ShellState.setAppearanceNumber("gapsOut", v)
                                    }

                                    SettingSlider {
                                        Layout.fillWidth: true
                                        label: I18n.t("setGapsIn")
                                        from: 0; to: 20; step: 1; suffix: " px"
                                        value: ShellState.gapsIn
                                        onChangedValue: v => ShellState.setAppearanceNumber("gapsIn", v)
                                    }

                                    VitrumToggle {
                                        icon: "󰊴"
                                        accentColor: Theme.tertiary
                                        title: I18n.t("setAutoGameMode")
                                        subtitle: I18n.t("setAutoGameModeHint")
                                        checked: ShellState.gameModeAutoFullscreen
                                        onToggled: ShellState.setSetting("gameModeAutoFullscreen", !ShellState.gameModeAutoFullscreen)
                                    }

                                    VitrumToggle {
                                        icon: "󰖨"
                                        title: I18n.t("setPrismWheel")
                                        subtitle: I18n.t("setPrismWheelHint")
                                        checked: ShellState.prismWheelEnabled
                                        onToggled: ShellState.setSetting("prismWheelEnabled", !ShellState.prismWheelEnabled)
                                    }

                                    VitrumToggle {
                                        icon: "󰍉"
                                        accentColor: Theme.secondary
                                        title: I18n.t("setOpticalLoupe")
                                        subtitle: I18n.t("setOpticalLoupeHint")
                                        checked: ShellState.opticalLoupeEnabled
                                        onToggled: ShellState.setSetting("opticalLoupeEnabled", !ShellState.opticalLoupeEnabled)
                                    }
                                }
                            }

                            // ==================================================
                            // TAB 1: COLOR STUDIO & WALLPAPERS
                            // ==================================================
                            ColumnLayout {
                                visible: ShellState.settingsTab === 1
                                Layout.fillWidth: true
                                spacing: Theme.gapMd

                                // Card 1: Matugen v4 & Color Themes (Dark/Light + Presets + Scheme + Live Swatches)
                                SettingsCard {
                                    title: I18n.t("setCardPresets")
                                    icon: "󰏘"
                                    accentColor: Theme.tertiary

                                    SegmentedControl {
                                        model: [
                                            { id: "dark",  icon: "󰖔", label: I18n.t("darkMode") },
                                            { id: "light", icon: "󰖙", label: I18n.t("lightMode") }
                                        ]
                                        currentValue: Theme.isDark ? "dark" : "light"
                                        onSelected: id => {
                                            if ((id === "dark" && !Theme.isDark) || (id === "light" && Theme.isDark)) {
                                                ShellState.toggleMode();
                                            }
                                        }
                                    }

                                    GridLayout {
                                        Layout.fillWidth: true
                                        columns: 2
                                        rowSpacing: Theme.gapSm
                                        columnSpacing: Theme.gapSm

                                        Repeater {
                                            model: [
                                                { id: "matugen",          name: I18n.t("themeMatugenAuto"), sub: I18n.t("themeMatugenSub"), dots: [Theme.surface, Theme.primary, Theme.secondary, Theme.tertiary] },
                                                { id: "catppuccin-mocha", name: "Catppuccin Mocha",         sub: "Dark",  dots: ["#1e1e2e", "#cba6f7", "#b4befe", "#f5c2e7"] },
                                                { id: "catppuccin-latte", name: "Catppuccin Latte",         sub: "Light", dots: ["#eff1f5", "#8839ef", "#1e66f5", "#ea76cb"] },
                                                { id: "tokyo-night",      name: "Tokyo Night",              sub: "Dark",  dots: ["#1a1b26", "#7aa2f7", "#bb9af7", "#7dcfff"] },
                                                { id: "gruvbox-dark",     name: "Gruvbox Dark",             sub: "Dark",  dots: ["#282828", "#fabd2f", "#8ec07c", "#fe8019"] },
                                                { id: "nord",             name: "Nord",                     sub: "Dark",  dots: ["#2e3440", "#88c0d0", "#81a1c1", "#b48ead"] },
                                                { id: "rose-pine",        name: "Rosé Pine",                sub: "Dark",  dots: ["#191724", "#c4a7e7", "#ebbcba", "#9ccfd8"] },
                                                { id: "dracula",          name: "Dracula",                  sub: "Dark",  dots: ["#282a36", "#bd93f9", "#ff79c6", "#8be9fd"] },
                                                { id: "everforest",       name: "Everforest Dark",          sub: "Dark",  dots: ["#2d353b", "#a7c080", "#83c092", "#dbbc7f"] },
                                                { id: "kanagawa",         name: "Kanagawa Wave",            sub: "Dark",  dots: ["#1f1f28", "#7e9cd8", "#957fb8", "#e6c384"] }
                                            ]

                                            Rectangle {
                                                id: themeCard
                                                required property var modelData
                                                readonly property bool active: ShellState.colorPreset === modelData.id
                                                Layout.fillWidth: true
                                                implicitHeight: Theme.isCompact ? 42 : 48
                                                radius: Theme.rMd
                                                color: active
                                                    ? Theme.primaryContainer
                                                    : (tcMouse.containsMouse ? Theme.tonalHigh : Theme.tonalMid)
                                                border.width: 0
                                                Behavior on color { ColorAnimation { duration: ShellState.animMs(115) } }

                                                RowLayout {
                                                    anchors.fill: parent
                                                    anchors.leftMargin: 11
                                                    anchors.rightMargin: 11
                                                    spacing: 9

                                                    Row {
                                                        spacing: 3
                                                        Repeater {
                                                            model: themeCard.modelData.dots
                                                            Rectangle {
                                                                required property var modelData
                                                                width: 10
                                                                height: 10
                                                                radius: 5
                                                                color: modelData
                                                            }
                                                        }
                                                    }

                                                    ColumnLayout {
                                                        Layout.fillWidth: true
                                                        spacing: 0
                                                        Text {
                                                            text: themeCard.modelData.name
                                                            font.family: Theme.fontUi
                                                            font.pixelSize: 12
                                                            font.weight: themeCard.active ? Font.DemiBold : Font.Medium
                                                            color: themeCard.active ? Theme.fgPrimaryContainer : Theme.fgSurface
                                                            elide: Text.ElideRight
                                                            Layout.fillWidth: true
                                                        }
                                                        Text {
                                                            text: themeCard.modelData.sub
                                                            font.family: Theme.fontMono
                                                            font.pixelSize: 9
                                                            color: themeCard.active ? Theme.fgPrimaryContainer : Theme.fgSurfaceVariant
                                                            opacity: 0.78
                                                        }
                                                    }

                                                    Text {
                                                        visible: themeCard.active
                                                        text: "󰄬"
                                                        font.family: Theme.fontIcon
                                                        font.pixelSize: 14
                                                        color: Theme.fgPrimaryContainer
                                                    }
                                                }

                                                MouseArea {
                                                    id: tcMouse
                                                    anchors.fill: parent
                                                    hoverEnabled: true
                                                    cursorShape: Qt.PointingHandCursor
                                                    onClicked: ShellState.setColorPreset(themeCard.modelData.id)
                                                }
                                            }
                                        }
                                    }

                                    Text {
                                        visible: ShellState.colorPreset !== "matugen"
                                        text: "󰋼  " + I18n.t("themeStaticHint")
                                        font.family: Theme.fontUi
                                        font.pixelSize: 11
                                        color: Theme.primary
                                        wrapMode: Text.WordWrap
                                        Layout.fillWidth: true
                                    }

                                    Text { text: I18n.t("paletteTitle"); font.family: Theme.fontUi; font.pixelSize: 11; font.weight: Font.Medium; color: Theme.fgSurfaceVariant }

                                    SegmentedControl {
                                        compact: true
                                        model: [
                                            { id: "scheme-tonal-spot", label: "Tonal" },
                                            { id: "scheme-vibrant",    label: "Vibrant" },
                                            { id: "scheme-expressive", label: "Expressive" },
                                            { id: "scheme-fidelity",   label: "Fidelity" },
                                            { id: "scheme-monochrome", label: "Mono" }
                                        ]
                                        currentValue: ShellState.colorPreset === "matugen" ? ShellState.scheme : ""
                                        onSelected: id => ShellState.setScheme(id)
                                    }

                                    RowLayout {
                                        Layout.fillWidth: true
                                        spacing: 8
                                        Repeater {
                                            model: [
                                                { name: "Primary",   col: Theme.primary },
                                                { name: "Secondary", col: Theme.secondary },
                                                { name: "Tertiary",  col: Theme.tertiary },
                                                { name: "Container", col: Theme.primaryContainer },
                                                { name: "Surface",   col: Theme.surfaceContainerHigh },
                                                { name: "Error",     col: Theme.errorColor }
                                            ]
                                            ColumnLayout {
                                                required property var modelData
                                                Layout.fillWidth: true
                                                spacing: 4
                                                Rectangle {
                                                    Layout.fillWidth: true
                                                    implicitHeight: 30
                                                    radius: Theme.rSm
                                                    color: parent.modelData.col
                                                }
                                                Text {
                                                    Layout.alignment: Qt.AlignHCenter
                                                    text: parent.modelData.name
                                                    font.family: Theme.fontMono
                                                    font.pixelSize: 10
                                                    color: Theme.fgSurfaceVariant
                                                }
                                            }
                                        }
                                    }
                                }

                                // Card 2: Per-App Theming Toggles (choose which apps Matugen & themes recolor)
                                SettingsCard {
                                    title: I18n.t("setCardAppTheming")
                                    icon: "󰀻"

                                    Text {
                                        Layout.fillWidth: true
                                        text: I18n.t("setAppThemingSub")
                                        font.family: Theme.fontUi
                                        font.pixelSize: 11
                                        color: Theme.fgSurfaceVariant
                                        wrapMode: Text.WordWrap
                                    }

                                    GridLayout {
                                        Layout.fillWidth: true
                                        columns: 2
                                        rowSpacing: Theme.gapSm
                                        columnSpacing: Theme.gapSm

                                        Repeater {
                                            model: {
                                                const det = win.detectedThemeApps || {};
                                                const all = [
                                                    { id: "spicetify", icon: "󰓇", title: "Spicetify (Spotify)", sub: I18n.t("setAppSpicetifySub") },
                                                    { id: "discord",   icon: "󰙯", title: "Discord / Vesktop",   sub: I18n.t("setAppDiscordSub") },
                                                    { id: "vscode",    icon: "󰨞", title: "VS Code / VSCodium",  sub: I18n.t("setAppVscodeSub") },
                                                    { id: "zed",       icon: "󰨞", title: "Zed Editor",          sub: I18n.t("setAppZedSub") },
                                                    { id: "obsidian",  icon: "󰠮", title: "Obsidian Vaults",     sub: I18n.t("setAppObsidianSub") },
                                                    { id: "firefox",   icon: "󰈹", title: "Firefox",             sub: I18n.t("setAppFirefoxSub") },
                                                    { id: "zen",       icon: "󰈹", title: "Zen Browser",         sub: I18n.t("setAppZenSub") },
                                                    { id: "kitty",     icon: "󰆍", title: "Kitty",               sub: I18n.t("setAppKittySub") },
                                                    { id: "ghostty",   icon: "󰆍", title: "Ghostty",             sub: I18n.t("setAppGhosttySub") },
                                                    { id: "alacritty", icon: "󰆍", title: "Alacritty",           sub: I18n.t("setAppAlacrittySub") },
                                                    { id: "wezterm",   icon: "󰆍", title: "WezTerm",             sub: I18n.t("setAppWeztermSub") },
                                                    { id: "foot",      icon: "󰆍", title: "Foot",                sub: I18n.t("setAppFootSub") },
                                                    { id: "gtk",       icon: "󰉋", title: "GTK 3 & 4",           sub: I18n.t("setAppGtkSub") },
                                                    { id: "qt6",       icon: "󰍹", title: "Qt6 (qt6ct)",         sub: I18n.t("setAppQtSub") },
                                                    { id: "nvim",      icon: "󰕷", title: "Neovim",              sub: I18n.t("setAppNvimSub") },
                                                    { id: "hyprland",  icon: "󰘔", title: "Hyprland & Lock",     sub: I18n.t("setAppHyprSub") },
                                                    { id: "btop",      icon: "󰻠", title: "btop",                sub: I18n.t("setAppBtopSub") },
                                                    { id: "cava",      icon: "󰝚", title: "Cava",                sub: I18n.t("setAppCavaSub") }
                                                ];
                                                // Show detected/installed apps first, uninstalled ones last
                                                all.sort((a, b) => ((det[b.id] ? 1 : 0) - (det[a.id] ? 1 : 0)));
                                                return all;
                                            }

                                            VitrumToggle {
                                                id: appThemeTgl
                                                required property var modelData
                                                readonly property bool installed: !!(win.detectedThemeApps && win.detectedThemeApps[modelData.id])
                                                compact: true
                                                opacity: installed ? 1.0 : 0.55
                                                icon: modelData.icon
                                                title: modelData.title
                                                subtitle: (installed ? ("● " + I18n.t("setAppDetected")) : I18n.t("setAppNotInstalled")) + " · " + modelData.sub
                                                checked: ShellState.isAppThemed(modelData.id) && installed
                                                onToggled: if (installed) ShellState.setAppThemed(modelData.id, !ShellState.isAppThemed(modelData.id))
                                            }
                                        }
                                    }

                                    Rectangle {
                                        Layout.fillWidth: true
                                        implicitHeight: 36
                                        radius: Theme.rMd
                                        color: reapplyM.containsMouse ? Theme.tonalHover : Theme.tonalMid
                                        RowLayout {
                                            anchors.centerIn: parent
                                            spacing: 8
                                            Text { text: "󰑐"; font.family: Theme.fontIcon; font.pixelSize: 15; color: Theme.primary }
                                            Text { text: I18n.t("setReapplyTheme"); font.family: Theme.fontUi; font.pixelSize: 12; font.weight: Font.Medium; color: Theme.fgSurface }
                                        }
                                        MouseArea { id: reapplyM; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: ShellState.reapplyActiveTheme() }
                                    }
                                }

                                // Card 3: Custom Accent Override + Accent Vibrancy
                                SettingsCard {
                                    title: I18n.t("setCardAccent")
                                    icon: "󰈊"

                                    Text { text: I18n.t("setCustomAccent"); font.family: Theme.fontUi; font.pixelSize: 11; font.weight: Font.Medium; color: Theme.fgSurfaceVariant }

                                    // Swatch Row: Auto + 10 curated accent hues
                                    RowLayout {
                                        Layout.fillWidth: true
                                        spacing: 7

                                        Rectangle {
                                            implicitWidth: autoAccTxt.implicitWidth + 18
                                            implicitHeight: 30
                                            radius: Theme.rSm
                                            color: !Theme.hasCustomAccent ? Theme.primary : Theme.tonalMid
                                            Text {
                                                id: autoAccTxt
                                                anchors.centerIn: parent
                                                text: I18n.t("setAccentAuto")
                                                font.family: Theme.fontUi
                                                font.pixelSize: 11
                                                font.weight: Font.DemiBold
                                                color: !Theme.hasCustomAccent ? Theme.fgPrimary : Theme.fgSurface
                                            }
                                            MouseArea {
                                                anchors.fill: parent
                                                cursorShape: Qt.PointingHandCursor
                                                onClicked: {
                                                    ShellState.setSetting("customAccent", "");
                                                    win.hexDraft = "";
                                                }
                                            }
                                        }

                                        Repeater {
                                            model: ["#6ea8fe", "#9b8afb", "#6ee7b7", "#b9e64c", "#fbbf24", "#fb7185", "#f472b6", "#2dd4bf", "#94a3b8", "#e4e4e7"]

                                            Rectangle {
                                                id: swBtn
                                                required property string modelData
                                                readonly property bool isSel: String(ShellState.customAccent || "").toLowerCase() === modelData.toLowerCase()
                                                Layout.fillWidth: true
                                                implicitHeight: 30
                                                radius: isSel ? 15 : Theme.rSm
                                                color: modelData
                                                scale: isSel ? 1.06 : 1.0
                                                Behavior on radius { NumberAnimation { duration: ShellState.animMs(130) } }
                                                Behavior on scale { NumberAnimation { duration: ShellState.animMs(130) } }

                                                Text {
                                                    visible: swBtn.isSel
                                                    anchors.centerIn: parent
                                                    text: "󰄬"
                                                    font.family: Theme.fontIcon
                                                    font.pixelSize: 13
                                                    color: Theme.contrastInk(Qt.color(swBtn.modelData))
                                                }

                                                MouseArea {
                                                    anchors.fill: parent
                                                    cursorShape: Qt.PointingHandCursor
                                                    onClicked: {
                                                        ShellState.setSetting("customAccent", swBtn.modelData);
                                                        win.hexDraft = swBtn.modelData;
                                                    }
                                                }
                                            }
                                        }
                                    }

                                    // Custom HEX Input + Apply
                                    RowLayout {
                                        Layout.fillWidth: true
                                        spacing: 8

                                        Rectangle {
                                            Layout.fillWidth: true
                                            implicitHeight: 34
                                            radius: Theme.rSm
                                            color: Theme.tonalMid
                                            border.width: hexInput.activeFocus ? 1 : 0
                                            border.color: Theme.primary

                                            RowLayout {
                                                anchors.fill: parent
                                                anchors.leftMargin: 10
                                                anchors.rightMargin: 10
                                                spacing: 8

                                                Rectangle {
                                                    width: 14
                                                    height: 14
                                                    radius: 4
                                                    color: /^#[0-9a-fA-F]{6}$/.test(hexInput.text.trim()) ? hexInput.text.trim() : Theme.primary
                                                }

                                                TextInput {
                                                    id: hexInput
                                                    Layout.fillWidth: true
                                                    text: win.hexDraft
                                                    font.family: Theme.fontMono
                                                    font.pixelSize: 12
                                                    color: Theme.fgSurface
                                                    clip: true
                                                    selectByMouse: true
                                                    onTextChanged: win.hexDraft = text
                                                    Keys.onReturnPressed: {
                                                        const clean = text.trim();
                                                        if (/^#[0-9a-fA-F]{6}$/.test(clean)) ShellState.setSetting("customAccent", clean);
                                                        else if (clean.length === 0) ShellState.setSetting("customAccent", "");
                                                    }

                                                    Text {
                                                        anchors.verticalCenter: parent.verticalCenter
                                                        text: "#RRGGBB (empty = Matugen / theme accent)"
                                                        font: parent.font
                                                        color: Theme.fgSurfaceVariant
                                                        opacity: 0.62
                                                        visible: parent.text.length === 0
                                                    }
                                                }
                                            }
                                        }

                                        Rectangle {
                                            implicitWidth: 82
                                            implicitHeight: 34
                                            radius: Theme.rSm
                                            color: /^#[0-9a-fA-F]{6}$/.test(win.hexDraft.trim()) ? Theme.primary : Theme.tonalMid
                                            Text {
                                                anchors.centerIn: parent
                                                text: I18n.t("btnApply")
                                                font.family: Theme.fontUi
                                                font.pixelSize: 11
                                                font.weight: Font.DemiBold
                                                color: /^#[0-9a-fA-F]{6}$/.test(win.hexDraft.trim()) ? Theme.fgPrimary : Theme.fgSurfaceVariant
                                            }
                                            MouseArea {
                                                anchors.fill: parent
                                                cursorShape: Qt.PointingHandCursor
                                                onClicked: {
                                                    const clean = win.hexDraft.trim();
                                                    if (/^#[0-9a-fA-F]{6}$/.test(clean)) ShellState.setSetting("customAccent", clean);
                                                    else if (clean.length === 0) ShellState.setSetting("customAccent", "");
                                                }
                                            }
                                        }
                                    }

                                    SettingSlider {
                                        Layout.fillWidth: true
                                        icon: "󰃠"
                                        label: I18n.t("setAccentVibrancy")
                                        from: 0.65; to: 1.35; step: 0.05; isPercent: true
                                        value: ShellState.accentVibrancy
                                        onChangedValue: v => ShellState.setSetting("accentVibrancy", v)
                                    }
                                }

                                // Card 3: Wallpapers & Automation
                                SettingsCard {
                                    title: I18n.t("setCardWallpaper")
                                    icon: "󰸉"

                                    Rectangle {
                                        Layout.fillWidth: true
                                        implicitHeight: 42
                                        radius: Theme.rMd
                                        color: wpBtnMouse.containsMouse ? Qt.lighter(Theme.primary, Theme.isDark ? 1.07 : 0.94) : Theme.primary
                                        RowLayout {
                                            anchors.centerIn: parent
                                            spacing: 8
                                            Text { text: "󰸉"; font.family: Theme.fontIcon; font.pixelSize: 16; color: Theme.fgPrimary }
                                            Text { text: I18n.t("wallpapers") + " (3D Carousel & Wallhaven)"; font.family: Theme.fontUi; font.pixelSize: 13; font.weight: Font.DemiBold; color: Theme.fgPrimary }
                                        }
                                        MouseArea { id: wpBtnMouse; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: ShellState.toggleWallpaperPicker() }
                                    }

                                    // awww / swww Animated Wallpaper Transition Studio
                                    ColumnLayout {
                                        Layout.fillWidth: true
                                        spacing: 8

                                        Text {
                                            text: I18n.t("setWallTransLbl")
                                            font.family: Theme.fontUi
                                            font.pixelSize: 11
                                            font.weight: Font.Medium
                                            color: Theme.fgSurfaceVariant
                                        }

                                        Flow {
                                            Layout.fillWidth: true
                                            spacing: 6

                                            Repeater {
                                                model: [
                                                    { id: "grow",   icon: "󰐅", label: I18n.t("wallTransGrow") },
                                                    { id: "wave",   icon: "󰀬", label: I18n.t("wallTransWave") },
                                                    { id: "wipe",   icon: "󰁔", label: I18n.t("wallTransWipe") },
                                                    { id: "outer",  icon: "󰝤", label: I18n.t("wallTransOuter") },
                                                    { id: "fade",   icon: "󰂵", label: I18n.t("wallTransFade") },
                                                    { id: "random", icon: "󰒟", label: I18n.t("wallTransRandom") },
                                                    { id: "none",   icon: "󱐋", label: I18n.t("wallTransNone") }
                                                ]

                                                Rectangle {
                                                    id: wtChip
                                                    required property var modelData
                                                    readonly property bool isCur: ShellState.wallpaperTransition === modelData.id
                                                    implicitWidth: wtRow.implicitWidth + 18
                                                    implicitHeight: 30
                                                    radius: Theme.rPill
                                                    color: isCur ? Theme.primary : (wtM.containsMouse ? Theme.tonalHigh : Theme.tonalMid)
                                                    Behavior on color { ColorAnimation { duration: 110 } }

                                                    RowLayout {
                                                        id: wtRow
                                                        anchors.centerIn: parent
                                                        spacing: 5
                                                        Text {
                                                            text: wtChip.modelData.icon
                                                            font.family: Theme.fontIcon
                                                            font.pixelSize: 13
                                                            color: wtChip.isCur ? Theme.contrastInk(Theme.primary) : Theme.primary
                                                        }
                                                        Text {
                                                            text: wtChip.modelData.label
                                                            font.family: Theme.fontUi
                                                            font.pixelSize: 11
                                                            font.weight: wtChip.isCur ? Font.Bold : Font.Medium
                                                            color: wtChip.isCur ? Theme.contrastInk(Theme.primary) : Theme.fgSurface
                                                        }
                                                    }

                                                    MouseArea {
                                                        id: wtM
                                                        anchors.fill: parent
                                                        hoverEnabled: true
                                                        cursorShape: Qt.PointingHandCursor
                                                        onClicked: ShellState.setSetting("wallpaperTransition", wtChip.modelData.id)
                                                    }
                                                }
                                            }
                                        }

                                        Rectangle {
                                            visible: ShellState.wallpaperTransition !== "none"
                                            Layout.fillWidth: true
                                            implicitHeight: wtTuneCol.implicitHeight + 20
                                            radius: Theme.rMd
                                            color: Theme.tonalLow

                                            ColumnLayout {
                                                id: wtTuneCol
                                                anchors.left: parent.left
                                                anchors.right: parent.right
                                                anchors.top: parent.top
                                                anchors.margins: 10
                                                spacing: 8

                                                SettingSlider {
                                                    Layout.fillWidth: true
                                                    icon: "󰥔"
                                                    label: I18n.t("setWallTransDur")
                                                    from: 0.25; to: 2.50; step: 0.05; suffix: " s"
                                                    value: ShellState.wallpaperTransitionDuration
                                                    onChangedValue: v => ShellState.setSetting("wallpaperTransitionDuration", Math.round(v * 100) / 100)
                                                }

                                                ColumnLayout {
                                                    Layout.fillWidth: true
                                                    spacing: 4
                                                    Text { text: I18n.t("setWallTransFps"); font.family: Theme.fontUi; font.pixelSize: 11; font.weight: Font.Medium; color: Theme.fgSurfaceVariant }
                                                    SegmentedControl {
                                                        compact: true
                                                        model: [
                                                            { id: 30,  label: "30" },
                                                            { id: 60,  label: "60" },
                                                            { id: 120, label: "120" },
                                                            { id: 144, label: "144" },
                                                            { id: 240, label: "240 Hz" }
                                                        ]
                                                        currentValue: ShellState.wallpaperTransitionFps
                                                        onSelected: id => ShellState.setSetting("wallpaperTransitionFps", id)
                                                    }
                                                }

                                                ColumnLayout {
                                                    visible: ShellState.wallpaperTransition === "grow" || ShellState.wallpaperTransition === "outer"
                                                    Layout.fillWidth: true
                                                    spacing: 4
                                                    Text { text: I18n.t("setWallTransPos"); font.family: Theme.fontUi; font.pixelSize: 11; font.weight: Font.Medium; color: Theme.fgSurfaceVariant }
                                                    SegmentedControl {
                                                        compact: true
                                                        model: [
                                                            { id: "cursor",       icon: "󰇀", label: I18n.t("setWallTransPosCursor") },
                                                            { id: "center",       icon: "󰘖", label: I18n.t("setWallTransPosCenter") },
                                                            { id: "top-left",     label: "↖" },
                                                            { id: "top-right",    label: "↗" },
                                                            { id: "bottom-left",  label: "↙" },
                                                            { id: "bottom-right", label: "↘" }
                                                        ]
                                                        currentValue: ShellState.wallpaperTransitionPos
                                                        onSelected: id => ShellState.setSetting("wallpaperTransitionPos", id)
                                                    }
                                                }

                                                SettingSlider {
                                                    visible: ShellState.wallpaperTransition === "wipe" || ShellState.wallpaperTransition === "wave"
                                                    Layout.fillWidth: true
                                                    icon: "󰀬"
                                                    label: I18n.t("setWallTransAngle")
                                                    from: 0; to: 330; step: 15; suffix: "°"
                                                    value: ShellState.wallpaperTransitionAngle
                                                    onChangedValue: v => ShellState.setSetting("wallpaperTransitionAngle", Math.round(v))
                                                }
                                            }
                                        }
                                    }

                                    VitrumToggle {
                                        icon: "󰐊"
                                        title: I18n.t("setSlideshow")
                                        checked: ShellState.slideshowEnabled
                                        onToggled: ShellState.setSetting("slideshowEnabled", !ShellState.slideshowEnabled)
                                    }

                                    RowLayout {
                                        visible: ShellState.slideshowEnabled
                                        Layout.fillWidth: true
                                        spacing: 8

                                        SegmentedControl {
                                            compact: true
                                            model: [
                                                { id: 15,  label: "15m" },
                                                { id: 30,  label: "30m" },
                                                { id: 60,  label: "60m" },
                                                { id: 120, label: "2h" }
                                            ]
                                            currentValue: ShellState.slideshowMinutes
                                            onSelected: id => ShellState.setSetting("slideshowMinutes", id)
                                        }

                                        Rectangle {
                                            implicitWidth: nextWBtn.implicitWidth + 20
                                            implicitHeight: 34
                                            radius: Theme.rSm
                                            color: Theme.tonalMid
                                            Text { id: nextWBtn; anchors.centerIn: parent; text: "󰑐 " + I18n.t("setSlideshowNext"); font.family: Theme.fontUi; font.pixelSize: 11; color: Theme.primary }
                                            MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: ShellState.nextRandomWallpaper() }
                                        }
                                    }

                                    VitrumToggle {
                                        icon: "󰖔"
                                        accentColor: Theme.tertiary
                                        title: I18n.t("setAutoDayNight")
                                        checked: ShellState.autoThemeSchedule
                                        onToggled: {
                                            ShellState.setSetting("autoThemeSchedule", !ShellState.autoThemeSchedule);
                                            ShellState.checkDayNightSchedule();
                                        }
                                    }
                                }
                            }

                            // ==================================================
                            // TAB 2: PANEL, SLOTS, DOCK & CONTROL CENTER
                            // ==================================================
                            ColumnLayout {
                                visible: ShellState.settingsTab === 2
                                Layout.fillWidth: true
                                spacing: Theme.gapMd

                                // ---- SUB-TAB 0: PANEL & MODULE SLOT EDITOR ----
                                ColumnLayout {
                                    visible: win.barSubTab === 0
                                    Layout.fillWidth: true
                                    spacing: Theme.gapMd

                                    // Material 3 Hero Bar Showcase Card (live real wallpaper + window + active bar!)
                                    Rectangle {
                                        Layout.fillWidth: true
                                        implicitHeight: Math.max(182, barHeroRow.implicitHeight + 32)
                                        radius: 24
                                        color: Theme.tonalLow

                                        RowLayout {
                                            id: barHeroRow
                                            anchors.fill: parent
                                            anchors.margins: 16
                                            spacing: 18

                                            StudioDesktopThumb {
                                                implicitWidth: 274
                                                implicitHeight: 154
                                                thumbRadius: 15
                                            }

                                            ColumnLayout {
                                                Layout.fillWidth: true
                                                Layout.alignment: Qt.AlignVCenter
                                                spacing: 6

                                                Text {
                                                    text: I18n.t("setHeroYourBar")
                                                    font.family: Theme.fontUi
                                                    font.pixelSize: 11
                                                    font.weight: Font.Medium
                                                    color: Theme.fgSurfaceVariant
                                                }

                                                Text {
                                                    text: win.activeBarLabel
                                                    font.family: Theme.fontUi
                                                    font.pixelSize: 22
                                                    font.weight: Font.Bold
                                                    color: Theme.fgSurface
                                                }

                                                Text {
                                                    text: win.activeBarDesc
                                                    font.family: Theme.fontUi
                                                    font.pixelSize: 12
                                                    color: Theme.fgSurfaceVariant
                                                    wrapMode: Text.WordWrap
                                                    Layout.fillWidth: true
                                                }

                                                Flow {
                                                    Layout.fillWidth: true
                                                    Layout.topMargin: 4
                                                    spacing: 6

                                                    Repeater {
                                                        model: [
                                                            { icon: "󰘔", label: I18n.t("setBarPos") + ": " + ShellState.barPosition.toUpperCase(), act: "edge" },
                                                            { icon: "󱂬", label: I18n.t("subTabDock"), act: "dock" },
                                                            { icon: "󰘮", label: I18n.t("subTabCc"), act: "cc" },
                                                            { icon: "󰅶", label: ShellState.launcherIconStyle === "kova" ? "Kova Cup" : ShellState.distroName, act: "emblem" }
                                                        ]

                                                        Rectangle {
                                                            id: bhChip
                                                            required property var modelData
                                                            implicitWidth: bhRow.implicitWidth + 16
                                                            implicitHeight: 28
                                                            radius: 14
                                                            color: bhM.containsMouse ? Theme.primaryContainer : Theme.tonalMid
                                                            Behavior on color { ColorAnimation { duration: 110 } }

                                                            RowLayout {
                                                                id: bhRow
                                                                anchors.centerIn: parent
                                                                spacing: 5
                                                                Text { text: bhChip.modelData.icon; font.family: Theme.fontIcon; font.pixelSize: 12; color: bhM.containsMouse ? Theme.fgPrimaryContainer : Theme.primary }
                                                                Text { text: bhChip.modelData.label; font.family: Theme.fontUi; font.pixelSize: 10; font.weight: Font.Medium; color: bhM.containsMouse ? Theme.fgPrimaryContainer : Theme.fgSurface }
                                                            }

                                                            MouseArea {
                                                                id: bhM
                                                                anchors.fill: parent
                                                                hoverEnabled: true
                                                                cursorShape: Qt.PointingHandCursor
                                                                onClicked: {
                                                                    const a = bhChip.modelData.act;
                                                                    if (a === "dock") win.barSubTab = 1;
                                                                    else if (a === "cc") win.barSubTab = 2;
                                                                    else if (a === "emblem") ShellState.setSetting("launcherIconStyle", ShellState.launcherIconStyle === "kova" ? "distro" : "kova");
                                                                    else if (a === "edge") {
                                                                        const ord = ["top", "bottom", "left", "right"];
                                                                        const nxt = ord[(ord.indexOf(ShellState.barPosition) + 1) % ord.length];
                                                                        ShellState.setSetting("barPosition", nxt);
                                                                        if (ShellState.barStyle === "island" && (nxt === "left" || nxt === "right")) {
                                                                            ShellState.setSetting("barStyle", "crown");
                                                                        }
                                                                    }
                                                                }
                                                            }
                                                        }
                                                    }
                                                }
                                            }
                                        }
                                    }

                                    SettingsCard {
                                        title: I18n.t("setBarStyle")
                                        subtitle: I18n.t("setBarVisualSub")
                                        icon: "󰘔"

                                        // 3-Column Visual Wallpaper Bar Style Cards (click one to put it on!)
                                        GridLayout {
                                            Layout.fillWidth: true
                                            columns: 3
                                            rowSpacing: Theme.gapSm + 2
                                            columnSpacing: Theme.gapSm + 2

                                            Repeater {
                                                model: [
                                                    { id: "crown",    label: I18n.t("barStyleCrown") },
                                                    { id: "island",   label: I18n.t("barStyleIsland") },
                                                    { id: "floating", label: I18n.t("barStyleFloating") },
                                                    { id: "attached", label: I18n.t("barStyleAttached") },
                                                    { id: "pills",    label: I18n.t("barStylePills") }
                                                ]

                                                Rectangle {
                                                    id: barVisCard
                                                    required property var modelData
                                                    readonly property bool isCur: ShellState.barStyle === modelData.id
                                                    Layout.fillWidth: true
                                                    implicitHeight: 128
                                                    radius: 16
                                                    clip: true
                                                    color: isCur ? Theme.primaryContainer : (bvcM.containsMouse ? Theme.tonalHigh : Theme.tonalMid)
                                                    border.width: isCur ? 2 : 1
                                                    border.color: isCur ? Theme.primary : Qt.rgba(Theme.fgSurface.r, Theme.fgSurface.g, Theme.fgSurface.b, 0.10)
                                                    Behavior on color { ColorAnimation { duration: ShellState.animMs(115) } }

                                                    ColumnLayout {
                                                        anchors.fill: parent
                                                        anchors.margins: 6
                                                        spacing: 5

                                                        StudioDesktopThumb {
                                                            Layout.fillWidth: true
                                                            Layout.fillHeight: true
                                                            barStyleOverride: barVisCard.modelData.id
                                                            barPosOverride: barVisCard.modelData.id === "island" ? "top" : ShellState.barPosition
                                                            thumbRadius: 11
                                                        }

                                                        RowLayout {
                                                            Layout.fillWidth: true
                                                            Layout.leftMargin: 4
                                                            Layout.rightMargin: 4
                                                            spacing: 6

                                                            Text {
                                                                text: barVisCard.modelData.label
                                                                font.family: Theme.fontUi
                                                                font.pixelSize: 11
                                                                font.weight: barVisCard.isCur ? Font.Bold : Font.Medium
                                                                color: barVisCard.isCur ? Theme.fgPrimaryContainer : Theme.fgSurface
                                                                Layout.fillWidth: true
                                                                elide: Text.ElideRight
                                                            }

                                                            Rectangle {
                                                                visible: barVisCard.isCur
                                                                implicitWidth: 18
                                                                implicitHeight: 18
                                                                radius: 9
                                                                color: Theme.primary
                                                                Text { anchors.centerIn: parent; text: "󰄬"; font.family: Theme.fontIcon; font.pixelSize: 11; color: Theme.contrastInk(Theme.primary) }
                                                            }
                                                        }
                                                    }

                                                    MouseArea {
                                                        id: bvcM
                                                        anchors.fill: parent
                                                        hoverEnabled: true
                                                        cursorShape: Qt.PointingHandCursor
                                                        onClicked: {
                                                            const id = barVisCard.modelData.id;
                                                            ShellState.setSetting("barStyle", id);
                                                            if (id === "island" && (ShellState.barPosition === "left" || ShellState.barPosition === "right")) {
                                                                ShellState.setSetting("barPosition", "top");
                                                            }
                                                        }
                                                    }
                                                }
                                            }
                                        }

                                        Text { text: I18n.t("setBarPos"); font.family: Theme.fontUi; font.pixelSize: 11; color: Theme.fgSurfaceVariant }
                                        SegmentedControl {
                                            model: [
                                                { id: "top",    icon: "󰁝", label: I18n.t("barPosTop") },
                                                { id: "bottom", icon: "󰁅", label: I18n.t("barPosBottom") },
                                                { id: "left",   icon: "󰁍", label: I18n.t("barPosLeft") },
                                                { id: "right",  icon: "󰁔", label: I18n.t("barPosRight") }
                                            ]
                                            currentValue: ShellState.barPosition
                                            onSelected: id => ShellState.setSetting("barPosition", id)
                                        }

                                        Text { text: I18n.t("setLauncherPos"); font.family: Theme.fontUi; font.pixelSize: 11; color: Theme.fgSurfaceVariant }
                                        SegmentedControl {
                                            model: [
                                                { id: "center", icon: "󰆟", label: I18n.t("launcherCenter") },
                                                { id: "bottom", icon: "󰞑", label: I18n.t("launcherBottom") },
                                                { id: "left",   icon: "󰞓", label: I18n.t("launcherLeft") },
                                                { id: "right",  icon: "󰞔", label: I18n.t("launcherRight") }
                                            ]
                                            currentValue: ShellState.launcherPosition
                                            onSelected: id => ShellState.setGlassProp("launcherPosition", id)
                                        }

                                        SettingSlider {
                                            Layout.fillWidth: true
                                            label: I18n.t("setBarHeight")
                                            from: 34; to: 48; step: 2; suffix: " px"
                                            value: ShellState.barHeight
                                            onChangedValue: v => ShellState.setSetting("barHeight", Math.round(v))
                                        }

                                        Text { text: "Workspace Indicator Style"; font.family: Theme.fontUi; font.pixelSize: 11; color: Theme.fgSurfaceVariant }
                                        SegmentedControl {
                                            compact: true
                                            model: [
                                                { id: "bars",    label: "Morphing Bars" },
                                                { id: "numbers", label: "Numbers" },
                                                { id: "roman",   label: "Roman (I–VI)" }
                                            ]
                                            currentValue: ShellState.workspaceStyle
                                            onSelected: id => ShellState.setSetting("workspaceStyle", id)
                                        }

                                        VitrumToggle {
                                            visible: ShellState.barStyle === "crown"
                                            compact: true
                                            icon: "󰆤"
                                            title: "Sculpted Screen Frame Corners"
                                            subtitle: "Concave architectural fillets framing the top screen edges"
                                            checked: ShellState.screenFrame
                                            onToggled: ShellState.setSetting("screenFrame", !ShellState.screenFrame)
                                        }

                                        RowLayout {
                                            Layout.fillWidth: true
                                            spacing: 10
                                            Text { text: I18n.t("setBarWsCount"); font.family: Theme.fontUi; font.pixelSize: 12; font.weight: Font.Medium; color: Theme.fgSurface; Layout.fillWidth: true }
                                            SegmentedControl {
                                                Layout.fillWidth: false
                                                implicitWidth: 215
                                                compact: true
                                                model: [
                                                    { id: 4, label: "4" },
                                                    { id: 5, label: "5" },
                                                    { id: 6, label: "6" },
                                                    { id: 8, label: "8" },
                                                    { id: 10, label: "10" }
                                                ]
                                                currentValue: ShellState.barWorkspaceCount
                                                onSelected: id => ShellState.setSetting("barWorkspaceCount", id)
                                            }
                                        }
                                    }

                                    // Interactive Bar Module Slot & Order Editor (Left / Center / Right)
                                    SettingsCard {
                                        title: I18n.t("setCardBarSlots")
                                        icon: "󰇘"
                                        accentColor: Theme.tertiary

                                        headerExtra: Rectangle {
                                            implicitWidth: rstSlotLbl.implicitWidth + 16
                                            implicitHeight: 26
                                            radius: Theme.rSm
                                            color: Theme.tonalMid
                                            Text { id: rstSlotLbl; anchors.centerIn: parent; text: "󰑐 " + I18n.t("setReset"); font.family: Theme.fontUi; font.pixelSize: 11; color: Theme.fgSurface }
                                            MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: ShellState.resetBarModules() }
                                        }

                                        Repeater {
                                            model: [
                                                { slot: "left",   title: "LEFT",   mods: ShellState.barLeftModules },
                                                { slot: "center", title: "CENTER", mods: ShellState.barCenterModules },
                                                { slot: "right",  title: "RIGHT",  mods: ShellState.barRightModules }
                                            ]

                                            ColumnLayout {
                                                id: slotGrp
                                                required property var modelData
                                                Layout.fillWidth: true
                                                spacing: 5

                                                Text {
                                                    text: slotGrp.modelData.title + " (" + slotGrp.modelData.mods.length + ")"
                                                    font.family: Theme.fontMono
                                                    font.pixelSize: 10
                                                    font.bold: true
                                                    font.letterSpacing: 0.9
                                                    color: Theme.primary
                                                }

                                                Repeater {
                                                    model: slotGrp.modelData.mods

                                                    Rectangle {
                                                        id: modRow
                                                        required property string modelData
                                                        required property int index
                                                        readonly property var meta: win.barModuleMeta(modelData)

                                                        Layout.fillWidth: true
                                                        implicitHeight: 36
                                                        radius: Theme.rSm
                                                        color: Theme.tonalMid

                                                        RowLayout {
                                                            anchors.fill: parent
                                                            anchors.leftMargin: 10
                                                            anchors.rightMargin: 6
                                                            spacing: 8

                                                            Text { text: modRow.meta.icon; font.family: Theme.fontIcon; font.pixelSize: 14; color: Theme.primary }
                                                            Text { text: modRow.meta.label; font.family: Theme.fontUi; font.pixelSize: 12; font.weight: Font.Medium; color: Theme.fgSurface; Layout.fillWidth: true; elide: Text.ElideRight }

                                                            // Slot transfer chips (L / C / R)
                                                            Repeater {
                                                                model: [
                                                                    { s: "left",   t: "L" },
                                                                    { s: "center", t: "C" },
                                                                    { s: "right",  t: "R" }
                                                                ]
                                                                Rectangle {
                                                                    id: trChip
                                                                    required property var modelData
                                                                    readonly property bool same: slotGrp.modelData.slot === modelData.s
                                                                    implicitWidth: 24
                                                                    implicitHeight: 24
                                                                    radius: Theme.rXs
                                                                    color: same ? Theme.primaryContainer : Theme.tonalHigh
                                                                    Text {
                                                                        anchors.centerIn: parent
                                                                        text: trChip.modelData.t
                                                                        font.family: Theme.fontMono
                                                                        font.pixelSize: 10
                                                                        font.bold: trChip.same
                                                                        color: trChip.same ? Theme.fgPrimaryContainer : Theme.fgSurfaceVariant
                                                                    }
                                                                    MouseArea {
                                                                        anchors.fill: parent
                                                                        enabled: !trChip.same
                                                                        cursorShape: Qt.PointingHandCursor
                                                                        onClicked: ShellState.transferBarModule(slotGrp.modelData.slot, modRow.index, trChip.modelData.s)
                                                                    }
                                                                }
                                                            }

                                                            // Reorder Up / Down
                                                            Rectangle {
                                                                implicitWidth: 24; implicitHeight: 24; radius: Theme.rXs
                                                                color: Theme.tonalHigh
                                                                opacity: modRow.index > 0 ? 1.0 : 0.32
                                                                Text { anchors.centerIn: parent; text: "󰁝"; font.family: Theme.fontIcon; font.pixelSize: 12; color: Theme.fgSurface }
                                                                MouseArea { anchors.fill: parent; enabled: modRow.index > 0; cursorShape: Qt.PointingHandCursor; onClicked: ShellState.moveBarModule(slotGrp.modelData.slot, modRow.index, -1) }
                                                            }
                                                            Rectangle {
                                                                implicitWidth: 24; implicitHeight: 24; radius: Theme.rXs
                                                                color: Theme.tonalHigh
                                                                opacity: modRow.index < slotGrp.modelData.mods.length - 1 ? 1.0 : 0.32
                                                                Text { anchors.centerIn: parent; text: "󰁅"; font.family: Theme.fontIcon; font.pixelSize: 12; color: Theme.fgSurface }
                                                                MouseArea { anchors.fill: parent; enabled: modRow.index < slotGrp.modelData.mods.length - 1; cursorShape: Qt.PointingHandCursor; onClicked: ShellState.moveBarModule(slotGrp.modelData.slot, modRow.index, 1) }
                                                            }
                                                        }
                                                    }
                                                }
                                            }
                                        }
                                    }

                                    SettingsCard {
                                        title: I18n.t("setCardBarMods")
                                        icon: "󰀻"
                                        accentColor: Theme.secondary

                                        GridLayout {
                                            Layout.fillWidth: true
                                            columns: 2
                                            rowSpacing: 4
                                            columnSpacing: 8

                                            Repeater {
                                                model: [
                                                    { prop: "barShowLauncher",   icon: ShellState.distroIcon, label: I18n.t("modLauncher"),   val: ShellState.barShowLauncher },
                                                    { prop: "barShowWorkspaces", icon: "󰖯", label: I18n.t("modWorkspaces"), val: ShellState.barShowWorkspaces },
                                                    { prop: "showBarStats",      icon: "󰻠", label: I18n.t("modStats"),      val: ShellState.showBarStats },
                                                    { prop: "barShowCenter",     icon: "󰝚", label: I18n.t("modCenter"),     val: ShellState.barShowCenter },
                                                    { prop: "barShowTray",       icon: "󰀻", label: I18n.t("modTray"),       val: ShellState.barShowTray },
                                                    { prop: "barShowNetBt",      icon: "󰤨", label: I18n.t("modNetBt"),      val: ShellState.barShowNetBt },
                                                    { prop: "barShowVolume",     icon: "󰕾", label: I18n.t("modVolume"),     val: ShellState.barShowVolume },
                                                    { prop: "barShowNotif",      icon: "󰂚", label: I18n.t("modNotif"),      val: ShellState.barShowNotif },
                                                    { prop: "barShowUpdates",    icon: "󰏔", label: I18n.t("modUpdates"),    val: ShellState.barShowUpdates },
                                                    { prop: "barShowBattery",    icon: "󰁹", label: I18n.t("modBattery"),    val: ShellState.barShowBattery },
                                                    { prop: "barShowWallBtn",    icon: "󰸉", label: I18n.t("modWallBtn"),    val: ShellState.barShowWallBtn },
                                                    { prop: "barShowThemeBtn",   icon: "󰖔", label: I18n.t("modThemeBtn"),   val: ShellState.barShowThemeBtn }
                                                ]

                                                VitrumToggle {
                                                    required property var modelData
                                                    compact: true
                                                    icon: modelData.icon
                                                    title: modelData.label
                                                    checked: modelData.val
                                                    onToggled: ShellState.setSetting(modelData.prop, !modelData.val)
                                                }
                                            }
                                        }

                                        VitrumToggle { compact: true; icon: "󰲸"; title: I18n.t("setShowBarLyrics"); subtitle: I18n.t("setShowBarLyricsSub"); checked: ShellState.showBarLyrics; onToggled: ShellState.setSetting("showBarLyrics", !ShellState.showBarLyrics) }
                                        VitrumToggle { compact: true; icon: "󰔎"; accentColor: Theme.primary; title: I18n.t("setLyricsGlow"); subtitle: I18n.t("setLyricsGlowSub"); checked: ShellState.lyricsGlow; onToggled: ShellState.setSetting("lyricsGlow", !ShellState.lyricsGlow) }
                                        ColumnLayout {
                                            Layout.fillWidth: true
                                            spacing: 6
                                            Text { text: I18n.t("setLyricsFps"); font.family: Theme.fontUi; font.pixelSize: 11; font.weight: Font.Medium; color: Theme.fgSurfaceVariant }
                                            SegmentedControl {
                                                compact: true
                                                Layout.fillWidth: true
                                                model: [
                                                    { id: "auto", label: I18n.t("lyricsFpsAuto") },
                                                    { id: "15",   label: I18n.t("lyricsFps15") },
                                                    { id: "30",   label: I18n.t("lyricsFps30") },
                                                    { id: "60",   label: I18n.t("lyricsFps60") }
                                                ]
                                                currentValue: ShellState.lyricsRefreshRate
                                                onSelected: val => ShellState.setSetting("lyricsRefreshRate", val)
                                            }
                                        }
                                        ColumnLayout {
                                            Layout.fillWidth: true
                                            spacing: 6
                                            Text { text: I18n.t("setLauncherEmblem"); font.family: Theme.fontUi; font.pixelSize: 11; font.weight: Font.Medium; color: Theme.fgSurfaceVariant }
                                            SegmentedControl {
                                                compact: true
                                                Layout.fillWidth: true
                                                model: [
                                                    { id: "distro", icon: ShellState.distroIcon, label: I18n.t("emblemDistro") },
                                                    { id: "kova",   icon: "󰅶",                  label: I18n.t("emblemKova") }
                                                ]
                                                currentValue: ShellState.launcherIconStyle
                                                onSelected: val => ShellState.setSetting("launcherIconStyle", val)
                                            }
                                        }
                                        VitrumToggle { compact: true; icon: "󰥔"; title: I18n.t("setShowSec"); checked: ShellState.showClockSeconds; onToggled: ShellState.setSetting("showClockSeconds", !ShellState.showClockSeconds) }
                                        VitrumToggle { compact: true; icon: "󰔠"; title: I18n.t("setClock12h"); checked: ShellState.use12hClock; onToggled: ShellState.setSetting("use12hClock", !ShellState.use12hClock) }
                                    }
                                }

                                // ---- SUB-TAB 1: DOCK & APPS ----
                                ColumnLayout {
                                    visible: win.barSubTab === 1
                                    Layout.fillWidth: true
                                    spacing: Theme.gapMd

                                    SettingsCard {
                                        title: I18n.t("setCardDockBeh")
                                        icon: "󱂬"

                                        SegmentedControl {
                                            model: [
                                                { id: "auto",     label: I18n.t("setDockAuto") },
                                                { id: "autohide", label: I18n.t("setDockHide") },
                                                { id: "always",   label: I18n.t("setDockAlways") }
                                            ]
                                            currentValue: ShellState.dockMode
                                            onSelected: id => ShellState.setSetting("dockMode", id)
                                        }

                                        SegmentedControl {
                                            Layout.fillWidth: true
                                            model: [
                                                { id: "auto",     label: I18n.t("setDockStyleAuto") },
                                                { id: "sculpted", label: I18n.t("barStyleCrown") },
                                                { id: "floating", label: I18n.t("barStyleFloating") }
                                            ]
                                            currentValue: ShellState.dockStyle
                                            onSelected: id => ShellState.setSetting("dockStyle", id)
                                        }

                                        SettingSlider {
                                            Layout.fillWidth: true
                                            label: I18n.t("setDockIconSize")
                                            from: 34; to: 54; step: 2; suffix: " px"
                                            value: ShellState.dockIconSize
                                            onChangedValue: v => ShellState.setSetting("dockIconSize", Math.round(v))
                                        }

                                        VitrumToggle { compact: true; icon: "󰀻"; title: I18n.t("setDockUtilities"); checked: ShellState.dockShowUtilities; onToggled: ShellState.setSetting("dockShowUtilities", !ShellState.dockShowUtilities) }
                                        VitrumToggle { compact: true; icon: "󱂬"; title: I18n.t("setDockShowRunning"); checked: ShellState.dockShowRunningUnpinned; onToggled: ShellState.setSetting("dockShowRunningUnpinned", !ShellState.dockShowRunningUnpinned) }
                                        VitrumToggle { compact: true; icon: "󰍉"; title: I18n.t("setDockLivePreviews"); checked: ShellState.dockLivePreviews; onToggled: ShellState.setSetting("dockLivePreviews", !ShellState.dockLivePreviews) }
                                        VitrumToggle { compact: true; icon: "󰍹"; title: I18n.t("setDockAllMonitors"); checked: ShellState.dockAllMonitors; onToggled: ShellState.setSetting("dockAllMonitors", !ShellState.dockAllMonitors) }
                                    }

                                    SettingsCard {
                                        title: I18n.t("setCardDockApps") + " (" + ShellState.dockApps.length + ")"
                                        icon: "󰐃"
                                        accentColor: Theme.tertiary

                                        headerExtra: Rectangle {
                                            implicitWidth: rstDockLbl.implicitWidth + 16
                                            implicitHeight: 26
                                            radius: Theme.rSm
                                            color: Theme.tonalMid
                                            Text { id: rstDockLbl; anchors.centerIn: parent; text: "󰑐 " + I18n.t("setDockReset"); font.family: Theme.fontUi; font.pixelSize: 11; color: Theme.fgSurface }
                                            MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: ShellState.resetDockApps() }
                                        }

                                        ColumnLayout {
                                            Layout.fillWidth: true
                                            spacing: 5

                                            Repeater {
                                                model: ShellState.dockApps

                                                delegate: Rectangle {
                                                    id: pinnedRow
                                                    required property var modelData
                                                    required property int index
                                                    readonly property string iconUrl: modelData.icon ? Quickshell.iconPath(modelData.icon, true) : ""

                                                    Layout.fillWidth: true
                                                    implicitHeight: 40
                                                    radius: Theme.rSm
                                                    color: Theme.tonalMid

                                                    RowLayout {
                                                        anchors.fill: parent
                                                        anchors.leftMargin: 10
                                                        anchors.rightMargin: 8
                                                        spacing: 9

                                                        Item {
                                                            implicitWidth: 22; implicitHeight: 22
                                                            Image {
                                                                id: pinImg
                                                                anchors.fill: parent
                                                                source: pinnedRow.iconUrl
                                                                sourceSize.width: 32; sourceSize.height: 32
                                                                cache: false; asynchronous: true; fillMode: Image.PreserveAspectFit
                                                                visible: status === Image.Ready
                                                            }
                                                            Text { anchors.centerIn: parent; text: pinnedRow.modelData.fallback || "󰀻"; font.family: Theme.fontIcon; font.pixelSize: 15; color: Theme.primary; visible: pinImg.status !== Image.Ready }
                                                        }

                                                        Text { text: pinnedRow.modelData.name; font.family: Theme.fontUi; font.pixelSize: 12; font.weight: Font.Medium; color: Theme.fgSurface; Layout.fillWidth: true; elide: Text.ElideRight }

                                                        Rectangle {
                                                            implicitWidth: 26; implicitHeight: 26; radius: Theme.rXs
                                                            color: Theme.tonalHigh
                                                            opacity: pinnedRow.index > 0 ? 1.0 : 0.32
                                                            Text { anchors.centerIn: parent; text: "󰁝"; font.family: Theme.fontIcon; font.pixelSize: 13; color: Theme.fgSurface }
                                                            MouseArea { anchors.fill: parent; enabled: pinnedRow.index > 0; cursorShape: Qt.PointingHandCursor; onClicked: ShellState.moveDockApp(pinnedRow.index, -1) }
                                                        }
                                                        Rectangle {
                                                            implicitWidth: 26; implicitHeight: 26; radius: Theme.rXs
                                                            color: Theme.tonalHigh
                                                            opacity: pinnedRow.index < ShellState.dockApps.length - 1 ? 1.0 : 0.32
                                                            Text { anchors.centerIn: parent; text: "󰁅"; font.family: Theme.fontIcon; font.pixelSize: 13; color: Theme.fgSurface }
                                                            MouseArea { anchors.fill: parent; enabled: pinnedRow.index < ShellState.dockApps.length - 1; cursorShape: Qt.PointingHandCursor; onClicked: ShellState.moveDockApp(pinnedRow.index, 1) }
                                                        }
                                                        Rectangle {
                                                            implicitWidth: 26; implicitHeight: 26; radius: Theme.rXs
                                                            color: Qt.rgba(Theme.errorColor.r, Theme.errorColor.g, Theme.errorColor.b, 0.18)
                                                            Text { anchors.centerIn: parent; text: "󰅖"; font.family: Theme.fontIcon; font.pixelSize: 13; color: Theme.errorColor }
                                                            MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: ShellState.unpinDockApp(pinnedRow.index) }
                                                        }
                                                    }
                                                }
                                            }
                                        }

                                        // Search installed apps to pin
                                        Rectangle {
                                            Layout.fillWidth: true
                                            implicitHeight: 34
                                            radius: Theme.rSm
                                            color: Theme.tonalMid
                                            border.width: dockSearchInput.activeFocus ? 1 : 0
                                            border.color: Theme.primary

                                            RowLayout {
                                                anchors.fill: parent
                                                anchors.leftMargin: 10
                                                anchors.rightMargin: 10
                                                spacing: 8
                                                Text { text: "󰍉"; font.family: Theme.fontIcon; font.pixelSize: 14; color: Theme.primary }
                                                TextInput {
                                                    id: dockSearchInput
                                                    Layout.fillWidth: true
                                                    text: win.dockAppQuery
                                                    onTextChanged: win.dockAppQuery = text
                                                    color: Theme.fgSurface
                                                    font.family: Theme.fontUi
                                                    font.pixelSize: 12
                                                    clip: true
                                                    selectByMouse: true
                                                    Text {
                                                        anchors.verticalCenter: parent.verticalCenter
                                                        text: I18n.t("setDockSearchHint")
                                                        font: parent.font
                                                        color: Theme.fgSurfaceVariant
                                                        opacity: 0.65
                                                        visible: parent.text.length === 0
                                                    }
                                                }
                                                Text {
                                                    visible: win.dockAppQuery.length > 0
                                                    text: "󰅖"; font.family: Theme.fontIcon; font.pixelSize: 12; color: Theme.fgSurfaceVariant
                                                    MouseArea { anchors.fill: parent; anchors.margins: -4; cursorShape: Qt.PointingHandCursor; onClicked: win.dockAppQuery = "" }
                                                }
                                            }
                                        }

                                        GridLayout {
                                            Layout.fillWidth: true
                                            columns: 2
                                            rowSpacing: 6
                                            columnSpacing: 6

                                            Repeater {
                                                model: win.availableDockApps
                                                delegate: Rectangle {
                                                    id: addAppCard
                                                    required property var modelData
                                                    readonly property bool alreadyPinned: ShellState.isAppPinned(modelData.id || modelData.name)
                                                    readonly property string appIconUrl: modelData.icon ? Quickshell.iconPath(modelData.icon, true) : ""

                                                    Layout.fillWidth: true
                                                    implicitHeight: 38
                                                    radius: Theme.rSm
                                                    color: alreadyPinned
                                                        ? Theme.primaryContainer
                                                        : (addAppMouse.containsMouse ? Theme.tonalHigh : Theme.tonalMid)

                                                    RowLayout {
                                                        anchors.fill: parent
                                                        anchors.leftMargin: 9
                                                        anchors.rightMargin: 9
                                                        spacing: 8
                                                        Item {
                                                            implicitWidth: 20; implicitHeight: 20
                                                            Image { id: candImg; anchors.fill: parent; source: addAppCard.appIconUrl; sourceSize.width: 28; sourceSize.height: 28; cache: false; asynchronous: true; fillMode: Image.PreserveAspectFit; visible: status === Image.Ready }
                                                            Text { anchors.centerIn: parent; text: "󰀻"; font.family: Theme.fontIcon; font.pixelSize: 14; color: Theme.primary; visible: candImg.status !== Image.Ready }
                                                        }
                                                        Text { text: addAppCard.modelData.name; font.family: Theme.fontUi; font.pixelSize: 11; font.weight: Font.Medium; color: addAppCard.alreadyPinned ? Theme.fgPrimaryContainer : Theme.fgSurface; Layout.fillWidth: true; elide: Text.ElideRight }
                                                        Text { text: addAppCard.alreadyPinned ? "󰄬" : "+"; font.family: Theme.fontIcon; font.pixelSize: 12; font.bold: true; color: addAppCard.alreadyPinned ? Theme.fgPrimaryContainer : Theme.primary }
                                                    }

                                                    MouseArea {
                                                        id: addAppMouse
                                                        anchors.fill: parent
                                                        hoverEnabled: true
                                                        cursorShape: Qt.PointingHandCursor
                                                        onClicked: if (!addAppCard.alreadyPinned) ShellState.pinDockApp(addAppCard.modelData)
                                                    }
                                                }
                                            }
                                        }
                                    }
                                }

                                // ---- SUB-TAB 2: CONTROL CENTER & CUSTOM QUICK ACTIONS ----
                                ColumnLayout {
                                    visible: win.barSubTab === 2
                                    Layout.fillWidth: true
                                    spacing: Theme.gapMd

                                    SettingsCard {
                                        title: I18n.t("setCcStyle")
                                        icon: "󰘮"
                                        accentColor: Theme.primary

                                        SegmentedControl {
                                            compact: true
                                            model: [
                                                { id: "auto",     icon: "󰘖", label: I18n.t("ccStyleAuto") },
                                                { id: "standard", icon: "󰘮", label: I18n.t("ccStyleStandard") },
                                                { id: "side",     icon: "󰞔", label: I18n.t("ccStyleSide") }
                                            ]
                                            currentValue: ShellState.ccStyle
                                            onSelected: id => ShellState.setSetting("ccStyle", id)
                                        }
                                    }

                                    SettingsCard {
                                        title: I18n.t("setCardCcActions") + " (" + ShellState.ccCustomActions.length + "/6)"
                                        icon: "󱐋"
                                        accentColor: Theme.tertiary

                                        headerExtra: Rectangle {
                                            implicitWidth: rstCcActLbl.implicitWidth + 16
                                            implicitHeight: 26
                                            radius: Theme.rSm
                                            color: Theme.tonalMid
                                            Text { id: rstCcActLbl; anchors.centerIn: parent; text: "󰑐 " + I18n.t("setReset"); font.family: Theme.fontUi; font.pixelSize: 11; color: Theme.fgSurface }
                                            MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: ShellState.resetCcCustomActions() }
                                        }

                                        // Active ordered quick action pills with left/right reorder
                                        RowLayout {
                                            Layout.fillWidth: true
                                            spacing: 6
                                            Repeater {
                                                model: ShellState.ccCustomActions
                                                Rectangle {
                                                    id: actOrdPill
                                                    required property string modelData
                                                    required property int index
                                                    readonly property var meta: win.ccActionMeta(modelData)
                                                    Layout.fillWidth: true
                                                    implicitHeight: 34
                                                    radius: Theme.rSm
                                                    color: Theme.primaryContainer

                                                    RowLayout {
                                                        anchors.fill: parent
                                                        anchors.leftMargin: 6
                                                        anchors.rightMargin: 6
                                                        spacing: 4
                                                        Text {
                                                            visible: actOrdPill.index > 0
                                                            text: "󰁍"
                                                            font.family: Theme.fontIcon
                                                            font.pixelSize: 11
                                                            color: Theme.fgPrimaryContainer
                                                            MouseArea { anchors.fill: parent; anchors.margins: -3; cursorShape: Qt.PointingHandCursor; onClicked: ShellState.moveCcCustomAction(actOrdPill.index, -1) }
                                                        }
                                                        Text {
                                                            text: actOrdPill.meta.icon + " " + actOrdPill.meta.label
                                                            font.family: Theme.fontUi
                                                            font.pixelSize: 11
                                                            font.weight: Font.DemiBold
                                                            color: Theme.fgPrimaryContainer
                                                            elide: Text.ElideRight
                                                            Layout.fillWidth: true
                                                            horizontalAlignment: Text.AlignHCenter
                                                        }
                                                        Text {
                                                            visible: actOrdPill.index < ShellState.ccCustomActions.length - 1
                                                            text: "󰁔"
                                                            font.family: Theme.fontIcon
                                                            font.pixelSize: 11
                                                            color: Theme.fgPrimaryContainer
                                                            MouseArea { anchors.fill: parent; anchors.margins: -3; cursorShape: Qt.PointingHandCursor; onClicked: ShellState.moveCcCustomAction(actOrdPill.index, 1) }
                                                        }
                                                    }
                                                }
                                            }
                                        }

                                        // Toggleable quick action catalog
                                        GridLayout {
                                            Layout.fillWidth: true
                                            columns: 4
                                            rowSpacing: 6
                                            columnSpacing: 6

                                            Repeater {
                                                model: win.ccActionCatalog
                                                Rectangle {
                                                    id: catPill
                                                    required property var modelData
                                                    readonly property bool enabledAct: ShellState.ccCustomActions.indexOf(modelData.id) >= 0
                                                    Layout.fillWidth: true
                                                    implicitHeight: 34
                                                    radius: Theme.rSm
                                                    color: enabledAct
                                                        ? Theme.primary
                                                        : (catMouse.containsMouse ? Theme.tonalHigh : Theme.tonalMid)
                                                    Behavior on color { ColorAnimation { duration: ShellState.animMs(110) } }

                                                    RowLayout {
                                                        anchors.centerIn: parent
                                                        spacing: 5
                                                        Text { text: catPill.modelData.icon; font.family: Theme.fontIcon; font.pixelSize: 13; color: catPill.enabledAct ? Theme.fgPrimary : Theme.fgSurfaceVariant }
                                                        Text { text: catPill.modelData.label; font.family: Theme.fontUi; font.pixelSize: 11; font.weight: catPill.enabledAct ? Font.DemiBold : Font.Medium; color: catPill.enabledAct ? Theme.fgPrimary : Theme.fgSurface }
                                                    }

                                                    MouseArea {
                                                        id: catMouse
                                                        anchors.fill: parent
                                                        hoverEnabled: true
                                                        cursorShape: Qt.PointingHandCursor
                                                        onClicked: ShellState.toggleCcCustomAction(catPill.modelData.id)
                                                    }
                                                }
                                            }
                                        }
                                    }

                                    SettingsCard {
                                        title: I18n.t("setCardCcCustom")
                                        icon: "󰘮"

                                        GridLayout {
                                            Layout.fillWidth: true
                                            columns: 2
                                            rowSpacing: 4
                                            columnSpacing: 8

                                            Repeater {
                                                model: [
                                                    { prop: "ccShowWifi",          icon: "󰖩", label: I18n.t("ccModWifi"),       val: ShellState.ccShowWifi },
                                                    { prop: "ccShowBt",            icon: "󰂯", label: I18n.t("ccModBt"),         val: ShellState.ccShowBt },
                                                    { prop: "ccShowGlass",         icon: "󰂵", label: I18n.t("ccModGlass"),      val: ShellState.ccShowGlass },
                                                    { prop: "ccShowNight",         icon: "󰈈", label: I18n.t("ccModNight"),      val: ShellState.ccShowNight },
                                                    { prop: "ccShowDnd",           icon: "󰂛", label: I18n.t("ccModDnd"),        val: ShellState.ccShowDnd },
                                                    { prop: "ccShowTheme",         icon: "󰖔", label: I18n.t("ccModTheme"),      val: ShellState.ccShowTheme },
                                                    { prop: "ccShowVolume",        icon: "󰕾", label: I18n.t("ccModVolume"),     val: ShellState.ccShowVolume },
                                                    { prop: "ccShowMic",           icon: "󰍬", label: I18n.t("ccModMic"),        val: ShellState.ccShowMic },
                                                    { prop: "ccShowMixerEq",       icon: "󰺢", label: I18n.t("ccModMixerEq"),    val: ShellState.ccShowMixerEq },
                                                    { prop: "ccShowBrightness",    icon: "󰃠", label: I18n.t("ccModBrightness"), val: ShellState.ccShowBrightness },
                                                    { prop: "ccShowPowerProfiles", icon: "󱐋", label: I18n.t("ccModPowerProf"),  val: ShellState.ccShowPowerProfiles },
                                                    { prop: "ccShowPalette",       icon: "󰏘", label: I18n.t("ccModPalette"),    val: ShellState.ccShowPalette },
                                                    { prop: "ccShowFooter",        icon: "󰒓", label: I18n.t("ccModFooter"),     val: ShellState.ccShowFooter },
                                                    { prop: "ccShowAlertsTab",     icon: "󰂚", label: I18n.t("ccModAlertsTab"),  val: ShellState.ccShowAlertsTab },
                                                    { prop: "ccShowClipTab",       icon: "󰅍", label: I18n.t("ccModClipTab"),    val: ShellState.ccShowClipTab }
                                                ]

                                                VitrumToggle {
                                                    required property var modelData
                                                    compact: true
                                                    icon: modelData.icon
                                                    title: modelData.label
                                                    checked: modelData.val
                                                    onToggled: ShellState.setSetting(modelData.prop, !modelData.val)
                                                }
                                            }
                                        }
                                    }
                                }
                            }

                            // ==================================================
                            // TAB 3: DESKTOP WIDGETS (13 Draggable & Scalable Widgets + Edit Mode)
                            // ==================================================
                            ColumnLayout {
                                visible: ShellState.settingsTab === 3
                                Layout.fillWidth: true
                                spacing: Theme.gapMd

                                SettingsCard {
                                    title: I18n.t("setCardWidgets")
                                    icon: "󰖲"

                                    headerExtra: Rectangle {
                                        implicitWidth: wEditHdrRow.implicitWidth + 22
                                        implicitHeight: 28
                                        radius: Theme.rPill
                                        color: Theme.primary
                                        RowLayout {
                                            id: wEditHdrRow
                                            anchors.centerIn: parent
                                            spacing: 5
                                            Text { text: "󰇘"; font.family: Theme.fontIcon; font.pixelSize: 12; color: Theme.contrastInk(Theme.primary) }
                                            Text { text: I18n.t("deskEditTitle") + "  (Super+Alt+W)"; font.family: Theme.fontUi; font.pixelSize: 10; font.weight: Font.Bold; color: Theme.contrastInk(Theme.primary) }
                                        }
                                        MouseArea {
                                            anchors.fill: parent
                                            cursorShape: Qt.PointingHandCursor
                                            onClicked: ShellState.enterDesktopEditMode()
                                        }
                                    }

                                    VitrumToggle {
                                        icon: "󰖲"
                                        title: I18n.t("setShowDesktopWidgets")
                                        checked: ShellState.showDesktopWidgets
                                        onToggled: ShellState.setSetting("showDesktopWidgets", !ShellState.showDesktopWidgets)
                                    }

                                    GridLayout {
                                        visible: ShellState.showDesktopWidgets
                                        Layout.fillWidth: true
                                        columns: 2
                                        rowSpacing: 4
                                        columnSpacing: 8

                                        Repeater {
                                            model: [
                                                { prop: "wClock",       icon: "󰥔", label: I18n.t("wClockLabel"),       val: ShellState.wClock },
                                                { prop: "wWeather",     icon: "󰖐", label: I18n.t("wWeatherLabel"),     val: ShellState.wWeather },
                                                { prop: "wStats",       icon: "󰻠", label: I18n.t("wStatsLabel"),       val: ShellState.wStats },
                                                { prop: "wMedia",       icon: "󰝚", label: I18n.t("wMediaLabel"),       val: ShellState.wMedia },
                                                { prop: "wCalendar",    icon: "󰃭", label: I18n.t("wCalendarLabel"),    val: ShellState.wCalendar },
                                                { prop: "wFocus",       icon: "󱎫", label: I18n.t("wFocusLabel"),       val: ShellState.wFocus },
                                                { prop: "wNotes",       icon: "󰠮", label: I18n.t("wNotesLabel"),       val: ShellState.wNotes },
                                                { prop: "wQuickLaunch", icon: "󰀻", label: I18n.t("wQuickLaunchLabel"), val: ShellState.wQuickLaunch }
                                            ]

                                            VitrumToggle {
                                                required property var modelData
                                                compact: true
                                                icon: modelData.icon
                                                title: modelData.label
                                                checked: modelData.val
                                                onToggled: ShellState.setSetting(modelData.prop, !modelData.val)
                                            }
                                        }
                                    }

                                    Text {
                                        visible: ShellState.showDesktopWidgets
                                        text: I18n.t("setWidgetsExpressive")
                                        font.family: Theme.fontMono
                                        font.pixelSize: 10
                                        font.bold: true
                                        font.letterSpacing: 1.1
                                        color: Theme.primary
                                        Layout.topMargin: 4
                                        Layout.leftMargin: 4
                                    }

                                    GridLayout {
                                        visible: ShellState.showDesktopWidgets
                                        Layout.fillWidth: true
                                        columns: 2
                                        rowSpacing: 4
                                        columnSpacing: 8

                                        Repeater {
                                            model: [
                                                { prop: "wLyrics",     icon: "󰲸", label: I18n.t("wLyricsLabel"),     val: ShellState.wLyrics },
                                                { prop: "wVisualizer", icon: "󰐰", label: I18n.t("wVisualizerLabel"), val: ShellState.wVisualizer },
                                                { prop: "wPhoto",      icon: "󰋩", label: I18n.t("wPhotoLabel"),      val: ShellState.wPhoto },
                                                { prop: "wCountdown",  icon: "󰔟", label: I18n.t("wCountdownLabel"),  val: ShellState.wCountdown },
                                                { prop: "wWorldClock", icon: "󰅐", label: I18n.t("wWorldClockLabel"), val: ShellState.wWorldClock }
                                            ]

                                            VitrumToggle {
                                                required property var modelData
                                                compact: true
                                                icon: modelData.icon
                                                accentColor: Theme.tertiary
                                                title: modelData.label
                                                checked: modelData.val
                                                onToggled: ShellState.setSetting(modelData.prop, !modelData.val)
                                            }
                                        }
                                    }

                                    VitrumToggle {
                                        visible: ShellState.showDesktopWidgets
                                        compact: true
                                        icon: "󰍹"
                                        title: I18n.t("setWidgetsAllMons")
                                        checked: ShellState.desktopWidgetsAllMonitors
                                        onToggled: ShellState.setSetting("desktopWidgetsAllMonitors", !ShellState.desktopWidgetsAllMonitors)
                                    }

                                    RowLayout {
                                        visible: ShellState.showDesktopWidgets
                                        Layout.fillWidth: true
                                        spacing: 10

                                        Rectangle {
                                            Layout.fillWidth: true
                                            implicitHeight: 40
                                            radius: Theme.rMd
                                            color: ShellState.desktopEditMode ? Theme.primary : Theme.tonalMid
                                            RowLayout {
                                                anchors.centerIn: parent
                                                spacing: 8
                                                Text { text: "󰇘"; font.family: Theme.fontIcon; font.pixelSize: 15; color: ShellState.desktopEditMode ? Theme.contrastInk(Theme.primary) : Theme.primary }
                                                Text { text: I18n.t("setArrangeMode"); font.family: Theme.fontUi; font.pixelSize: 12; font.weight: Font.DemiBold; color: ShellState.desktopEditMode ? Theme.contrastInk(Theme.primary) : Theme.fgSurface }
                                            }
                                            MouseArea {
                                                anchors.fill: parent
                                                cursorShape: Qt.PointingHandCursor
                                                onClicked: ShellState.toggleDesktopEditMode()
                                            }
                                        }

                                        Rectangle {
                                            implicitWidth: resetWPosLbl.implicitWidth + 28
                                            implicitHeight: 40
                                            radius: Theme.rMd
                                            color: Theme.tonalMid
                                            Text { id: resetWPosLbl; anchors.centerIn: parent; text: "󰑐  " + I18n.t("setResetLayout"); font.family: Theme.fontUi; font.pixelSize: 12; color: Theme.fgSurface }
                                            MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: ShellState.resetWidgetPositions() }
                                        }
                                    }
                                }

                                // Expressive Widget Customization Card (Photo Path, Countdown Target, World Clock Cities)
                                SettingsCard {
                                    visible: ShellState.showDesktopWidgets && (ShellState.wPhoto || ShellState.wCountdown || ShellState.wWorldClock)
                                    title: I18n.t("setWidgetExtraCard")
                                    icon: "󰋩"
                                    accentColor: Theme.tertiary

                                    // M3 Photo Frame path
                                    ColumnLayout {
                                        visible: ShellState.wPhoto
                                        Layout.fillWidth: true
                                        spacing: 6
                                        Text { text: I18n.t("wPhotoLabel"); font.family: Theme.fontUi; font.pixelSize: 11; font.weight: Font.Medium; color: Theme.fgSurfaceVariant }
                                        RowLayout {
                                            Layout.fillWidth: true
                                            spacing: 8
                                            Rectangle {
                                                Layout.fillWidth: true; implicitHeight: 34; radius: Theme.rPill
                                                color: Theme.tonalMid
                                                border.width: stPhotoIn.activeFocus ? 1.5 : 0; border.color: Theme.primary
                                                TextInput {
                                                    id: stPhotoIn
                                                    anchors.fill: parent; anchors.leftMargin: 12; anchors.rightMargin: 12
                                                    verticalAlignment: TextInput.AlignVCenter
                                                    font.family: Theme.fontMono; font.pixelSize: 11; color: Theme.fgSurface
                                                    clip: true
                                                    text: ShellState.wPhotoPath
                                                    onTextEdited: ShellState.setSetting("wPhotoPath", text)
                                                    Text {
                                                        anchors.verticalCenter: parent.verticalCenter
                                                        text: I18n.t("wPhotoPathPh")
                                                        font: parent.font; color: Theme.fgSurfaceVariant; opacity: 0.60
                                                        visible: parent.text.length === 0
                                                    }
                                                }
                                            }
                                            Rectangle {
                                                implicitWidth: stPhWallLbl.implicitWidth + 18; implicitHeight: 34; radius: Theme.rPill
                                                color: ShellState.wPhotoPath === "" ? Theme.primary : Theme.tonalMid
                                                Text { id: stPhWallLbl; anchors.centerIn: parent; text: I18n.t("wPhotoUseWall"); font.family: Theme.fontUi; font.pixelSize: 11; font.weight: Font.DemiBold; color: ShellState.wPhotoPath === "" ? Theme.contrastInk(Theme.primary) : Theme.fgSurface }
                                                MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: ShellState.setSetting("wPhotoPath", "") }
                                            }
                                        }
                                    }

                                    // M3 Countdown Event Title & Date
                                    ColumnLayout {
                                        visible: ShellState.wCountdown
                                        Layout.fillWidth: true
                                        spacing: 6
                                        Text { text: I18n.t("wCountdownLabel"); font.family: Theme.fontUi; font.pixelSize: 11; font.weight: Font.Medium; color: Theme.fgSurfaceVariant }
                                        RowLayout {
                                            Layout.fillWidth: true
                                            spacing: 8
                                            Rectangle {
                                                Layout.fillWidth: true; implicitHeight: 34; radius: Theme.rPill
                                                color: Theme.tonalMid
                                                border.width: stCdTitleIn.activeFocus ? 1.5 : 0; border.color: Theme.primary
                                                TextInput {
                                                    id: stCdTitleIn
                                                    anchors.fill: parent; anchors.leftMargin: 12; anchors.rightMargin: 12
                                                    verticalAlignment: TextInput.AlignVCenter
                                                    font.family: Theme.fontUi; font.pixelSize: 12; color: Theme.fgSurface
                                                    clip: true
                                                    text: ShellState.wCountdownTitle
                                                    onTextEdited: ShellState.setSetting("wCountdownTitle", text)
                                                    Text { anchors.verticalCenter: parent.verticalCenter; text: I18n.t("wCountdownTitlePh"); font: parent.font; color: Theme.fgSurfaceVariant; opacity: 0.60; visible: parent.text.length === 0 }
                                                }
                                            }
                                            Rectangle {
                                                implicitWidth: 132; implicitHeight: 34; radius: Theme.rPill
                                                color: Theme.tonalMid
                                                border.width: stCdDateIn.activeFocus ? 1.5 : 0; border.color: Theme.primary
                                                TextInput {
                                                    id: stCdDateIn
                                                    anchors.fill: parent; anchors.leftMargin: 12; anchors.rightMargin: 12
                                                    verticalAlignment: TextInput.AlignVCenter
                                                    font.family: Theme.fontMono; font.pixelSize: 11; color: Theme.fgSurface
                                                    clip: true
                                                    text: ShellState.wCountdownDate
                                                    onTextEdited: ShellState.setSetting("wCountdownDate", text)
                                                    Text { anchors.verticalCenter: parent.verticalCenter; text: "YYYY-MM-DD"; font: parent.font; color: Theme.fgSurfaceVariant; opacity: 0.60; visible: parent.text.length === 0 }
                                                }
                                            }
                                        }
                                    }

                                    // World Clock Cities
                                    ColumnLayout {
                                        visible: ShellState.wWorldClock
                                        Layout.fillWidth: true
                                        spacing: 6
                                        Text { text: I18n.t("wWorldClockLabel"); font.family: Theme.fontUi; font.pixelSize: 11; font.weight: Font.Medium; color: Theme.fgSurfaceVariant }
                                        Flow {
                                            Layout.fillWidth: true
                                            spacing: 6
                                            Repeater {
                                                model: [
                                                    { tz: "Europe/Warsaw",       label: "Warsaw" },
                                                    { tz: "Europe/London",       label: "London" },
                                                    { tz: "Europe/Berlin",       label: "Berlin" },
                                                    { tz: "America/New_York",    label: "New York" },
                                                    { tz: "America/Los_Angeles", label: "Los Angeles" },
                                                    { tz: "Asia/Tokyo",          label: "Tokyo" },
                                                    { tz: "Asia/Seoul",          label: "Seoul" },
                                                    { tz: "Australia/Sydney",    label: "Sydney" }
                                                ]
                                                Rectangle {
                                                    id: stWcChip
                                                    required property var modelData
                                                    readonly property var curList: String(ShellState.wWorldClockZonesCsv || "").split(",").map(s => s.trim()).filter(s => s.length > 0)
                                                    readonly property bool onTz: curList.indexOf(modelData.tz) >= 0
                                                    implicitWidth: stWcTxt.implicitWidth + 18; implicitHeight: 28; radius: Theme.rPill
                                                    color: onTz ? Theme.primary : Theme.tonalMid
                                                    Text { id: stWcTxt; anchors.centerIn: parent; text: stWcChip.modelData.label; font.family: Theme.fontUi; font.pixelSize: 11; font.weight: stWcChip.onTz ? Font.Bold : Font.Normal; color: stWcChip.onTz ? Theme.contrastInk(Theme.primary) : Theme.fgSurface }
                                                    MouseArea {
                                                        anchors.fill: parent; cursorShape: Qt.PointingHandCursor
                                                        onClicked: {
                                                            const list = stWcChip.curList.slice();
                                                            const idx = list.indexOf(stWcChip.modelData.tz);
                                                            if (idx >= 0) {
                                                                if (list.length <= 1) return;
                                                                list.splice(idx, 1);
                                                            } else {
                                                                if (list.length >= 4) list.shift();
                                                                list.push(stWcChip.modelData.tz);
                                                            }
                                                            ShellState.setSetting("wWorldClockZonesCsv", list.join(","));
                                                        }
                                                    }
                                                }
                                            }
                                        }
                                    }
                                }
                            }

                            // ==================================================
                            // TAB 4: AUDIO & PER-APP MIXER
                            // ==================================================
                            ColumnLayout {
                                visible: ShellState.settingsTab === 4
                                Layout.fillWidth: true
                                spacing: Theme.gapMd

                                SettingsCard {
                                    title: I18n.t("setCardAudioIO")
                                    icon: "󰕾"
                                    accentColor: Theme.tertiary

                                    GlassSlider {
                                        Layout.fillWidth: true
                                        icon: AudioService.volumeIcon
                                        label: AudioService.sinkName
                                        value: AudioService.volume
                                        muted: AudioService.muted
                                        onMoved: v => AudioService.setVolume(v)
                                        onIconClicked: AudioService.toggleMute()
                                    }

                                    GlassSlider {
                                        Layout.fillWidth: true
                                        icon: AudioService.micIcon
                                        label: AudioService.sourceName
                                        value: AudioService.micVolume
                                        muted: AudioService.micMuted
                                        onMoved: v => AudioService.setMicVolume(v)
                                        onIconClicked: AudioService.toggleMicMute()
                                    }
                                }

                                SettingsCard {
                                    title: I18n.t("appMixerTitle")
                                    icon: "󰎈"

                                    AppMixerList {
                                        Layout.fillWidth: true
                                        showEmptyHint: true
                                    }
                                }
                            }

                            // ==================================================
                            // TAB 5: 10-BAND PIPEWIRE EQUALIZER
                            // ==================================================
                            SettingsCard {
                                visible: ShellState.settingsTab === 5
                                title: I18n.t("eqTitle")
                                icon: "󰺢"

                                EqualizerPanel {
                                    Layout.fillWidth: true
                                }
                            }

                            // ==================================================
                            // TAB 6: DISPLAY, MONITORS & NIGHT LIGHT
                            // ==================================================
                            ColumnLayout {
                                visible: ShellState.settingsTab === 6
                                Layout.fillWidth: true
                                spacing: Theme.gapMd

                                SettingsCard {
                                    title: I18n.t("setCardNight")
                                    icon: "󰈈"
                                    accentColor: Theme.tertiary

                                    VitrumToggle {
                                        icon: "󰈈"
                                        accentColor: Theme.tertiary
                                        title: I18n.t("nightLight") + (ShellState.nightLight ? ("  ·  " + ShellState.nightLightTemp + "K") : "")
                                        checked: ShellState.nightLight
                                        onToggled: ShellState.toggleNightLight()
                                    }

                                    SettingSlider {
                                        Layout.fillWidth: true
                                        icon: "󰔏"
                                        label: I18n.t("setNightTemp")
                                        from: 2500; to: 6000; step: 100; suffix: " K"
                                        value: ShellState.nightLightTemp
                                        onChangedValue: v => ShellState.setNightLightTemp(v)
                                    }

                                    VitrumToggle {
                                        compact: true
                                        icon: "󰖔"
                                        title: I18n.t("setAutoNightLight")
                                        checked: ShellState.autoNightLight
                                        onToggled: {
                                            ShellState.setSetting("autoNightLight", !ShellState.autoNightLight);
                                            ShellState.checkDayNightSchedule();
                                        }
                                    }
                                }

                                // GPU Screen Shaders & Visual Filters Studio (Hyprland decoration:screen_shader — 0% GPU when Off)
                                SettingsCard {
                                    title: I18n.t("setCardShaders")
                                    subtitle: I18n.t("setCardShadersSub")
                                    icon: "󰏘"
                                    accentColor: Theme.primary

                                    headerExtra: RowLayout {
                                        spacing: 6
                                        Rectangle {
                                            implicitWidth: shStLbl.implicitWidth + 14
                                            implicitHeight: 24
                                            radius: 12
                                            color: ShellState.screenShader !== "off" ? Theme.primaryContainer : Theme.tonalMid
                                            Text {
                                                id: shStLbl
                                                anchors.centerIn: parent
                                                text: ShellState.screenShader !== "off"
                                                    ? ("● " + ShellState.shaderMeta(ShellState.screenShader).name)
                                                    : I18n.t("shaderOffShort")
                                                font.family: Theme.fontMono
                                                font.pixelSize: 10
                                                font.bold: true
                                                color: ShellState.screenShader !== "off" ? Theme.fgPrimaryContainer : Theme.fgSurfaceVariant
                                            }
                                        }
                                        Rectangle {
                                            visible: ShellState.screenShader !== "off"
                                            implicitWidth: shOffLbl.implicitWidth + 14
                                            implicitHeight: 24
                                            radius: 12
                                            color: shOffM.containsMouse ? Theme.errorColor : Qt.rgba(Theme.errorColor.r, Theme.errorColor.g, Theme.errorColor.b, 0.20)
                                            Text {
                                                id: shOffLbl
                                                anchors.centerIn: parent
                                                text: "󰅖 " + I18n.t("shaderResetBtn")
                                                font.family: Theme.fontUi
                                                font.pixelSize: 10
                                                font.bold: true
                                                color: shOffM.containsMouse ? Theme.contrastInk(Theme.errorColor) : Theme.errorColor
                                            }
                                            MouseArea {
                                                id: shOffM
                                                anchors.fill: parent
                                                hoverEnabled: true
                                                cursorShape: Qt.PointingHandCursor
                                                onClicked: ShellState.applyScreenShader("off")
                                            }
                                        }
                                    }

                                    GridLayout {
                                        Layout.fillWidth: true
                                        columns: 3
                                        rowSpacing: Theme.gapSm
                                        columnSpacing: Theme.gapSm

                                        Repeater {
                                            model: [
                                                { id: "off",           icon: "󰈉", title: I18n.t("shaderOptOff"),      sub: "0% GPU" },
                                                { id: "vibrance",      icon: "󰏘", title: "Digital Vibrance",          sub: I18n.t("shaderSubVibrance") },
                                                { id: "grayscale",     icon: "󰆗", title: "Grayscale Focus",           sub: I18n.t("shaderSubGray") },
                                                { id: "warm_paper",    icon: "󰖔", title: "Warm Paper",                sub: I18n.t("shaderSubPaper") },
                                                { id: "crt",           icon: "󰟴", title: "Retro CRT",                 sub: I18n.t("shaderSubCrt") },
                                                { id: "high_contrast", icon: "󰆨", title: "High Contrast",             sub: I18n.t("shaderSubContrast") },
                                                { id: "protanopia",    icon: "󰈈", title: "Protanopia",                sub: I18n.t("shaderSubColorblind") },
                                                { id: "deuteranopia",  icon: "󰈈", title: "Deuteranopia",              sub: I18n.t("shaderSubColorblind") },
                                                { id: "tritanopia",    icon: "󰈈", title: "Tritanopia",                sub: I18n.t("shaderSubColorblind") }
                                            ]

                                            Rectangle {
                                                id: shCard
                                                required property var modelData
                                                readonly property bool isSel: ShellState.screenShader === modelData.id
                                                Layout.fillWidth: true
                                                implicitHeight: 54
                                                radius: Theme.rMd
                                                color: isSel ? Theme.primaryContainer : (shCardM.containsMouse ? Theme.tonalHover : Theme.tonalMid)
                                                border.width: isSel ? 1 : 0
                                                border.color: Qt.rgba(Theme.primary.r, Theme.primary.g, Theme.primary.b, 0.55)
                                                Behavior on color { ColorAnimation { duration: ShellState.animMs(110) } }

                                                RowLayout {
                                                    anchors.fill: parent
                                                    anchors.leftMargin: 10
                                                    anchors.rightMargin: 8
                                                    spacing: 8

                                                    Text {
                                                        text: shCard.modelData.icon
                                                        font.family: Theme.fontIcon
                                                        font.pixelSize: 17
                                                        color: shCard.isSel ? Theme.primary : Theme.fgSurfaceVariant
                                                    }

                                                    ColumnLayout {
                                                        Layout.fillWidth: true
                                                        spacing: 1
                                                        Text {
                                                            text: shCard.modelData.title
                                                            font.family: Theme.fontUi
                                                            font.pixelSize: 11
                                                            font.weight: shCard.isSel ? Font.Bold : Font.DemiBold
                                                            color: shCard.isSel ? Theme.fgPrimaryContainer : Theme.fgSurface
                                                            elide: Text.ElideRight
                                                            Layout.fillWidth: true
                                                        }
                                                        Text {
                                                            text: shCard.modelData.sub
                                                            font.family: Theme.fontUi
                                                            font.pixelSize: 9
                                                            color: shCard.isSel ? Theme.fgPrimaryContainer : Theme.fgSurfaceVariant
                                                            opacity: 0.78
                                                            elide: Text.ElideRight
                                                            Layout.fillWidth: true
                                                        }
                                                    }
                                                }

                                                MouseArea {
                                                    id: shCardM
                                                    anchors.fill: parent
                                                    hoverEnabled: true
                                                    cursorShape: Qt.PointingHandCursor
                                                    onClicked: ShellState.applyScreenShader(shCard.modelData.id)
                                                }
                                            }
                                        }
                                    }

                                    SettingSlider {
                                        visible: ShellState.screenShader !== "off"
                                        readonly property var shMeta: ShellState.shaderMeta(ShellState.screenShader)
                                        Layout.fillWidth: true
                                        icon: "󰓅"
                                        label: I18n.t("shaderStrengthLbl") + " (" + shMeta.name + ")"
                                        from: shMeta.min
                                        to: shMeta.max
                                        step: shMeta.step
                                        suffix: shMeta.suffix
                                        value: ShellState.screenShaderStrength
                                        onChangedValue: v => ShellState.setScreenShaderStrength(v)
                                    }
                                }

                                SettingsCard {
                                    visible: ShellState.displayPanelEnabled
                                    title: I18n.t("dispMonitorsTitle")
                                    icon: "󰍹"
                                    accentColor: Theme.secondary

                                    headerExtra: RowLayout {
                                        spacing: 6
                                        Rectangle {
                                            implicitWidth: refDispLbl.implicitWidth + 16
                                            implicitHeight: 26; radius: Theme.rSm; color: Theme.tonalMid
                                            Text { id: refDispLbl; anchors.centerIn: parent; text: "󰑐 " + I18n.t("dispRefresh"); font.family: Theme.fontUi; font.pixelSize: 11; color: Theme.fgSurface }
                                            MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: win.refreshDisplays() }
                                        }
                                        Rectangle {
                                            implicitWidth: saveDispLbl.implicitWidth + 18
                                            implicitHeight: 26; radius: Theme.rSm; color: Theme.primary
                                            Text { id: saveDispLbl; anchors.centerIn: parent; text: "󰆓 " + I18n.t("dispSaveLua"); font.family: Theme.fontUi; font.pixelSize: 11; font.weight: Font.DemiBold; color: Theme.fgPrimary }
                                            MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: win.saveMonitorsLua() }
                                        }
                                    }

                                    Rectangle {
                                        visible: win.dispToastMsg.length > 0
                                        Layout.fillWidth: true
                                        implicitHeight: 28
                                        radius: Theme.rSm
                                        color: Theme.primaryContainer
                                        Text { anchors.centerIn: parent; text: "󰄬  " + win.dispToastMsg; font.family: Theme.fontUi; font.pixelSize: 11; font.weight: Font.Medium; color: Theme.fgPrimaryContainer }
                                    }

                                    Repeater {
                                        model: win.displayMonitors

                                        delegate: Rectangle {
                                            id: monCard
                                            required property var modelData
                                            Layout.fillWidth: true
                                            implicitHeight: monCol.implicitHeight + 22
                                            radius: Theme.rMd
                                            color: Theme.tonalMid

                                            ColumnLayout {
                                                id: monCol
                                                anchors.fill: parent
                                                anchors.margins: 11
                                                spacing: 8

                                                RowLayout {
                                                    Layout.fillWidth: true
                                                    spacing: 8
                                                    Text { text: "󰍹"; font.family: Theme.fontIcon; font.pixelSize: 16; color: monCard.modelData.disabled ? Theme.outline : Theme.primary }
                                                    ColumnLayout {
                                                        Layout.fillWidth: true
                                                        spacing: 1
                                                        Text {
                                                            text: monCard.modelData.name + (monCard.modelData.label ? ("  ·  " + monCard.modelData.label) : "")
                                                            font.family: Theme.fontUi; font.pixelSize: 12; font.weight: Font.DemiBold
                                                            color: monCard.modelData.disabled ? Theme.fgSurfaceVariant : Theme.fgSurface
                                                            elide: Text.ElideRight; Layout.fillWidth: true
                                                        }
                                                        Text {
                                                            text: monCard.modelData.disabled
                                                                ? I18n.t("dispDisabled")
                                                                : (monCard.modelData.width + "×" + monCard.modelData.height + " @ " + monCard.modelData.refreshLabel + "  ·  " + monCard.modelData.scale + "×  ·  " + monCard.modelData.x + "×" + monCard.modelData.y)
                                                            font.family: Theme.fontMono; font.pixelSize: 10; color: Theme.fgSurfaceVariant
                                                        }
                                                    }

                                                    Rectangle {
                                                        visible: !monCard.modelData.disabled
                                                        implicitWidth: vrrLbl.implicitWidth + 14; implicitHeight: 24; radius: Theme.rSm
                                                        color: monCard.modelData.vrr ? Theme.primaryContainer : Theme.tonalHigh
                                                        Text { id: vrrLbl; anchors.centerIn: parent; text: I18n.t("dispVrr") + (monCard.modelData.vrr ? " ON" : ""); font.family: Theme.fontMono; font.pixelSize: 10; font.bold: monCard.modelData.vrr; color: monCard.modelData.vrr ? Theme.fgPrimaryContainer : Theme.fgSurfaceVariant }
                                                        MouseArea {
                                                            anchors.fill: parent; cursorShape: Qt.PointingHandCursor
                                                            onClicked: {
                                                                const m = monCard.modelData;
                                                                win.applyMonitorCfg(m, m.width + "x" + m.height + "@" + m.refresh, m.x + "x" + m.y, m.scale, !m.vrr);
                                                            }
                                                        }
                                                    }

                                                    Rectangle {
                                                        visible: monCard.modelData.canDisable
                                                        implicitWidth: enLbl.implicitWidth + 16; implicitHeight: 24; radius: Theme.rSm
                                                        color: monCard.modelData.disabled ? Theme.tonalHigh : Theme.primaryContainer
                                                        Text { id: enLbl; anchors.centerIn: parent; text: monCard.modelData.disabled ? I18n.t("dispDisabled") : I18n.t("dispEnabled"); font.family: Theme.fontUi; font.pixelSize: 10; font.weight: Font.DemiBold; color: monCard.modelData.disabled ? Theme.errorColor : Theme.fgPrimaryContainer }
                                                        MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: win.toggleMonitorEnabled(monCard.modelData) }
                                                    }
                                                }

                                                RowLayout {
                                                    visible: !monCard.modelData.disabled && (monCard.modelData.rates || []).length > 0
                                                    Layout.fillWidth: true
                                                    spacing: 8
                                                    Text { text: I18n.t("dispHz"); font.family: Theme.fontUi; font.pixelSize: 11; color: Theme.fgSurfaceVariant; Layout.preferredWidth: 76 }
                                                    SegmentedControl {
                                                        compact: true
                                                        model: (monCard.modelData.rates || []).map(r => ({ id: r.exact, label: r.label }))
                                                        currentValue: {
                                                            const rs = monCard.modelData.rates || [];
                                                            for (let i = 0; i < rs.length; i++) {
                                                                if (Math.abs(monCard.modelData.refresh - rs[i].hz) < 1.2) return rs[i].exact;
                                                            }
                                                            return "";
                                                        }
                                                        onSelected: exactHz => {
                                                            const m = monCard.modelData;
                                                            win.applyMonitorCfg(m, m.width + "x" + m.height + "@" + exactHz, m.x + "x" + m.y, m.scale, m.vrr);
                                                        }
                                                    }
                                                }

                                                RowLayout {
                                                    visible: !monCard.modelData.disabled
                                                    Layout.fillWidth: true
                                                    spacing: 8
                                                    Text { text: I18n.t("dispScale"); font.family: Theme.fontUi; font.pixelSize: 11; color: Theme.fgSurfaceVariant; Layout.preferredWidth: 76 }
                                                    SegmentedControl {
                                                        compact: true
                                                        model: [
                                                            { id: 1.0,  label: "1.0×" },
                                                            { id: 1.25, label: "1.25×" },
                                                            { id: 1.5,  label: "1.5×" },
                                                            { id: 1.75, label: "1.75×" },
                                                            { id: 2.0,  label: "2.0×" }
                                                        ]
                                                        currentValue: Math.round(monCard.modelData.scale * 4) / 4
                                                        onSelected: sc => {
                                                            const m = monCard.modelData;
                                                            win.applyMonitorCfg(m, m.width + "x" + m.height + "@" + m.refresh, m.x + "x" + m.y, sc, m.vrr);
                                                        }
                                                    }
                                                }

                                                RowLayout {
                                                    visible: !monCard.modelData.disabled && win.displayMonitors.length > 1
                                                    Layout.fillWidth: true
                                                    spacing: 8
                                                    Text { text: I18n.t("dispPosition"); font.family: Theme.fontUi; font.pixelSize: 11; color: Theme.fgSurfaceVariant; Layout.preferredWidth: 76 }
                                                    RowLayout {
                                                        spacing: 6
                                                        Repeater {
                                                            model: [
                                                                { pos: "auto-left",  label: I18n.t("dispPosLeft") },
                                                                { pos: "auto-right", label: I18n.t("dispPosRight") },
                                                                { pos: "auto",       label: I18n.t("dispPosAuto") }
                                                            ]
                                                            Rectangle {
                                                                id: posPill
                                                                required property var modelData
                                                                implicitWidth: posTxt.implicitWidth + 18; implicitHeight: 26; radius: Theme.rSm; color: Theme.tonalHigh
                                                                Text { id: posTxt; anchors.centerIn: parent; text: posPill.modelData.label; font.family: Theme.fontUi; font.pixelSize: 11; color: Theme.fgSurface }
                                                                MouseArea {
                                                                    anchors.fill: parent; cursorShape: Qt.PointingHandCursor
                                                                    onClicked: {
                                                                        const m = monCard.modelData;
                                                                        win.applyMonitorCfg(m, m.width + "x" + m.height + "@" + m.refresh, posPill.modelData.pos, m.scale, m.vrr);
                                                                    }
                                                                }
                                                            }
                                                        }
                                                    }
                                                }
                                            }
                                        }
                                    }

                                    Rectangle {
                                        Layout.fillWidth: true
                                        implicitHeight: 38
                                        radius: Theme.rMd
                                        color: nwgMouse.containsMouse ? Theme.tonalHigh : Theme.tonalMid
                                        RowLayout {
                                            anchors.centerIn: parent
                                            spacing: 7
                                            Text { text: "󰍹"; font.family: Theme.fontIcon; font.pixelSize: 15; color: Theme.primary }
                                            Text { text: I18n.t("setOpenDisplays"); font.family: Theme.fontUi; font.pixelSize: 12; font.weight: Font.Medium; color: Theme.fgSurface }
                                        }
                                        MouseArea { id: nwgMouse; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: { ShellState.closeAll(); ShellState.runCommand(["nwg-displays"]); } }
                                    }
                                }

                                // Card: Monitor Profiles & Quick 1-Click Layouts
                                SettingsCard {
                                    visible: ShellState.displayPanelEnabled
                                    title: I18n.t("dispProfilesTitle")
                                    subtitle: I18n.t("dispProfilesSub")
                                    icon: "󰍺"
                                    accentColor: Theme.primary

                                    // 1-Click Built-in Multi-Monitor Presets
                                    Flow {
                                        visible: win.displayMonitors.length >= 2
                                        Layout.fillWidth: true
                                        spacing: 8

                                        Repeater {
                                            model: [
                                                { id: "all-dual",         icon: "󰍺", label: I18n.t("dispPresetDual") },
                                                { id: "single-primary",   icon: "󰊴", label: I18n.t("dispPresetPrimary") },
                                                { id: "single-secondary", icon: "󰍹", label: I18n.t("dispPresetSecondary") }
                                            ]

                                            delegate: Rectangle {
                                                id: dpPresetChip
                                                required property var modelData
                                                implicitWidth: dpPreRow.implicitWidth + 22
                                                implicitHeight: 34
                                                radius: Theme.rPill
                                                color: dpPreM.containsMouse ? Theme.primary : Theme.tonalMid
                                                Behavior on color { ColorAnimation { duration: 110 } }

                                                RowLayout {
                                                    id: dpPreRow
                                                    anchors.centerIn: parent
                                                    spacing: 6
                                                    Text { text: dpPresetChip.modelData.icon; font.family: Theme.fontIcon; font.pixelSize: 13; color: dpPreM.containsMouse ? Theme.contrastInk(Theme.primary) : Theme.primary }
                                                    Text { text: dpPresetChip.modelData.label; font.family: Theme.fontUi; font.pixelSize: 11; font.weight: Font.DemiBold; color: dpPreM.containsMouse ? Theme.contrastInk(Theme.primary) : Theme.fgSurface }
                                                }

                                                MouseArea {
                                                    id: dpPreM
                                                    anchors.fill: parent
                                                    hoverEnabled: true
                                                    cursorShape: Qt.PointingHandCursor
                                                    onClicked: win.applyDisplayPreset(dpPresetChip.modelData.id)
                                                }
                                            }
                                        }
                                    }

                                    // Save Current Layout as Custom Profile
                                    RowLayout {
                                        Layout.fillWidth: true
                                        spacing: 8

                                        Rectangle {
                                            Layout.fillWidth: true
                                            implicitHeight: 34
                                            radius: Theme.rPill
                                            color: Theme.tonalMid
                                            border.width: dpNameIn.activeFocus ? 1.5 : 0
                                            border.color: Theme.primary

                                            TextInput {
                                                id: dpNameIn
                                                anchors.fill: parent
                                                anchors.leftMargin: 14; anchors.rightMargin: 14
                                                verticalAlignment: TextInput.AlignVCenter
                                                font.family: Theme.fontUi; font.pixelSize: 12; color: Theme.fgSurface
                                                clip: true
                                                text: win.dispProfileDraft
                                                onTextChanged: win.dispProfileDraft = text
                                                Keys.onReturnPressed: win.saveDisplayProfile()
                                                Text {
                                                    anchors.verticalCenter: parent.verticalCenter
                                                    text: I18n.t("dispProfileNamePh")
                                                    font: parent.font; color: Theme.fgSurfaceVariant; opacity: 0.60
                                                    visible: parent.text.length === 0
                                                }
                                            }
                                        }

                                        Rectangle {
                                            implicitWidth: dpSaveTxt.implicitWidth + 22
                                            implicitHeight: 34
                                            radius: Theme.rPill
                                            color: Theme.primary
                                            Text { id: dpSaveTxt; anchors.centerIn: parent; text: "󰆓 " + I18n.t("dispProfileSaveBtn"); font.family: Theme.fontUi; font.pixelSize: 11; font.weight: Font.Bold; color: Theme.contrastInk(Theme.primary) }
                                            MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: win.saveDisplayProfile() }
                                        }
                                    }

                                    // Saved Custom Display Profiles
                                    Flow {
                                        visible: win.displayProfiles.length > 0
                                        Layout.fillWidth: true
                                        spacing: 8

                                        Repeater {
                                            model: win.displayProfiles

                                            delegate: Rectangle {
                                                id: savedDpCard
                                                required property var modelData
                                                implicitWidth: savedDpRow.implicitWidth + 18
                                                implicitHeight: 40
                                                radius: Theme.rMd
                                                color: savedDpM.containsMouse ? Theme.tonalHigh : Theme.tonalLow

                                                RowLayout {
                                                    id: savedDpRow
                                                    anchors.centerIn: parent
                                                    spacing: 10

                                                    ColumnLayout {
                                                        spacing: 0
                                                        Text { text: savedDpCard.modelData.name || "Profile"; font.family: Theme.fontUi; font.pixelSize: 11; font.weight: Font.DemiBold; color: Theme.fgSurface }
                                                        Text { text: savedDpCard.modelData.summary || ""; font.family: Theme.fontMono; font.pixelSize: 9; color: Theme.fgSurfaceVariant }
                                                    }

                                                    Rectangle {
                                                        implicitWidth: 22; implicitHeight: 22; radius: 11
                                                        color: dpDelM.containsMouse ? Qt.rgba(Theme.errorColor.r, Theme.errorColor.g, Theme.errorColor.b, 0.25) : "transparent"
                                                        Text { anchors.centerIn: parent; text: "󰅖"; font.family: Theme.fontIcon; font.pixelSize: 11; color: dpDelM.containsMouse ? Theme.errorColor : Theme.fgSurfaceVariant }
                                                        MouseArea { id: dpDelM; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: win.deleteDisplayProfile(savedDpCard.modelData.id) }
                                                    }
                                                }

                                                MouseArea {
                                                    id: savedDpM
                                                    anchors.fill: parent
                                                    anchors.rightMargin: 28
                                                    hoverEnabled: true
                                                    cursorShape: Qt.PointingHandCursor
                                                    onClicked: win.applyDisplayProfile(savedDpCard.modelData.id)
                                                }
                                            }
                                        }
                                    }
                                }

                                // Card: Graphical Workspace-to-Monitor Pinning (1..10 -> user_workspaces.lua)
                                SettingsCard {
                                    visible: ShellState.displayPanelEnabled
                                    title: I18n.t("dispWsTitle")
                                    subtitle: I18n.t("dispWsSub")
                                    icon: "󰖯"
                                    accentColor: Theme.tertiary

                                    headerExtra: RowLayout {
                                        spacing: 6

                                        Rectangle {
                                            visible: win.displayMonitors.length >= 2
                                            implicitWidth: wsSplitLbl.implicitWidth + 14; implicitHeight: 26; radius: Theme.rSm
                                            color: wsSplitM.containsMouse ? Theme.primary : Theme.tonalMid
                                            Text { id: wsSplitLbl; anchors.centerIn: parent; text: I18n.t("dispWsSplit"); font.family: Theme.fontUi; font.pixelSize: 10; font.weight: Font.DemiBold; color: wsSplitM.containsMouse ? Theme.contrastInk(Theme.primary) : Theme.fgSurface }
                                            MouseArea { id: wsSplitM; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: win.applyWorkspacePreset("split") }
                                        }

                                        Rectangle {
                                            implicitWidth: wsPersLbl.implicitWidth + 14; implicitHeight: 26; radius: Theme.rSm
                                            color: win.displayWsPersistent ? Theme.primaryContainer : Theme.tonalMid
                                            Text { id: wsPersLbl; anchors.centerIn: parent; text: I18n.t("dispWsPersistent"); font.family: Theme.fontUi; font.pixelSize: 10; font.weight: Font.DemiBold; color: win.displayWsPersistent ? Theme.fgPrimaryContainer : Theme.fgSurfaceVariant }
                                            MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: win.toggleWorkspacePersistent() }
                                        }

                                        Rectangle {
                                            implicitWidth: wsClrLbl.implicitWidth + 14; implicitHeight: 26; radius: Theme.rSm
                                            color: Theme.tonalMid
                                            Text { id: wsClrLbl; anchors.centerIn: parent; text: I18n.t("dispWsClear"); font.family: Theme.fontUi; font.pixelSize: 10; color: Theme.fgSurfaceVariant }
                                            MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: win.applyWorkspacePreset("clear") }
                                        }
                                    }

                                    GridLayout {
                                        Layout.fillWidth: true
                                        columns: 5
                                        columnSpacing: 8
                                        rowSpacing: 8

                                        Repeater {
                                            model: [1, 2, 3, 4, 5, 6, 7, 8, 9, 10]

                                            delegate: Rectangle {
                                                id: wsTile
                                                required property int modelData
                                                readonly property string pinnedMon: String((win.displayWorkspaces && win.displayWorkspaces[String(modelData)]) || "")
                                                readonly property int monIdx: {
                                                    if (!pinnedMon) return -1;
                                                    for (let i = 0; i < win.displayMonitors.length; i++) {
                                                        if (win.displayMonitors[i].name === pinnedMon) return i;
                                                    }
                                                    return 0;
                                                }
                                                Layout.fillWidth: true
                                                implicitHeight: 50
                                                radius: Theme.rMd
                                                color: monIdx === 0
                                                    ? Theme.primaryContainer
                                                    : (monIdx >= 1 ? Theme.secondaryContainer : (wsTileM.containsMouse ? Theme.tonalHigh : Theme.tonalMid))
                                                Behavior on color { ColorAnimation { duration: 110 } }

                                                ColumnLayout {
                                                    anchors.centerIn: parent
                                                    spacing: 2

                                                    Text {
                                                        Layout.alignment: Qt.AlignHCenter
                                                        text: "WS " + wsTile.modelData
                                                        font.family: Theme.fontMono
                                                        font.pixelSize: 11
                                                        font.bold: true
                                                        color: wsTile.monIdx === 0
                                                            ? Theme.fgPrimaryContainer
                                                            : (wsTile.monIdx >= 1 ? Theme.fgSecondaryContainer : Theme.fgSurface)
                                                    }

                                                    Text {
                                                        Layout.alignment: Qt.AlignHCenter
                                                        text: wsTile.pinnedMon || I18n.t("dispWsAuto")
                                                        font.family: Theme.fontMono
                                                        font.pixelSize: 9
                                                        color: wsTile.monIdx === 0
                                                            ? Theme.fgPrimaryContainer
                                                            : (wsTile.monIdx >= 1 ? Theme.fgSecondaryContainer : Theme.fgSurfaceVariant)
                                                        opacity: wsTile.pinnedMon ? 0.92 : 0.65
                                                    }
                                                }

                                                MouseArea {
                                                    id: wsTileM
                                                    anchors.fill: parent
                                                    hoverEnabled: true
                                                    cursorShape: Qt.PointingHandCursor
                                                    onClicked: win.cycleWorkspaceMonitor(wsTile.modelData)
                                                }
                                            }
                                        }
                                    }

                                    Text {
                                        text: I18n.t("dispWsHint")
                                        font.family: Theme.fontMono
                                        font.pixelSize: 9
                                        color: Theme.fgSurfaceVariant
                                        opacity: 0.72
                                        wrapMode: Text.Wrap
                                        Layout.fillWidth: true
                                    }
                                }

                                SettingsCard {
                                    visible: ShellState.displayPanelEnabled
                                    title: I18n.t("dispDdcTitle")
                                    icon: "󰃠"

                                    Repeater {
                                        model: win.ddcDisplays
                                        SettingSlider {
                                            required property var modelData
                                            Layout.fillWidth: true
                                            icon: "󰃠"
                                            label: modelData.model
                                            from: 5; to: 100; step: 5; suffix: "%"
                                            value: modelData.brightness
                                            onChangedValue: v => win.scheduleDdcBrightness(modelData.num, v)
                                        }
                                    }

                                    Text {
                                        visible: !win.hasDdcutil || win.ddcProbing || win.ddcDisplays.length === 0
                                        Layout.fillWidth: true
                                        wrapMode: Text.WordWrap
                                        text: !win.hasDdcutil
                                            ? I18n.t("dispDdcMissing")
                                            : (win.ddcProbing ? I18n.t("dispDdcLoading") : (win.ddcReason || I18n.t("dispDdcNone")))
                                        font.family: Theme.fontUi
                                        font.pixelSize: 11
                                        color: Theme.fgSurfaceVariant
                                        opacity: 0.85
                                    }
                                }
                            }

                            // ==================================================
                            // TAB 7: WI-FI & BLUETOOTH
                            // ==================================================
                            ColumnLayout {
                                visible: ShellState.settingsTab === 7
                                Layout.fillWidth: true
                                spacing: Theme.gapMd

                                SettingsCard {
                                    title: I18n.t("setCardWifi")
                                    subtitle: NetworkService.wifiEnabled
                                        ? (NetworkService.wifiSsid.length > 0 ? (NetworkService.wifiSsid + " (" + NetworkService.wifiSignal + "%)") : I18n.t("netOn"))
                                        : I18n.t("netOff")
                                    icon: NetworkService.wifiIcon

                                    headerExtra: Rectangle {
                                        implicitWidth: scanWBtn.implicitWidth + 18
                                        implicitHeight: 28; radius: Theme.rSm; color: Theme.tonalMid
                                        Text { id: scanWBtn; anchors.centerIn: parent; text: NetworkService.scanningWifi ? I18n.t("netScanning") : ("󰑐 " + I18n.t("netScanWifi")); font.family: Theme.fontUi; font.pixelSize: 11; color: Theme.fgSurface }
                                        MouseArea { anchors.fill: parent; enabled: NetworkService.wifiEnabled && !NetworkService.scanningWifi; cursorShape: Qt.PointingHandCursor; onClicked: NetworkService.refreshWifi(true) }
                                    }

                                    VitrumToggle {
                                        compact: true
                                        icon: NetworkService.wifiIcon
                                        title: I18n.t("netWifi")
                                        checked: NetworkService.wifiEnabled
                                        onToggled: NetworkService.toggleWifi()
                                    }

                                    // Inline Wi-Fi password input
                                    Rectangle {
                                        visible: win.wifiPasswordSsid.length > 0
                                        Layout.fillWidth: true
                                        implicitHeight: 74
                                        radius: Theme.rMd
                                        color: Theme.tonalMid

                                        ColumnLayout {
                                            anchors.fill: parent
                                            anchors.margins: 10
                                            spacing: 6
                                            Text { text: I18n.t("netPasswordFor") + ": " + win.wifiPasswordSsid; font.family: Theme.fontUi; font.pixelSize: 12; font.weight: Font.DemiBold; color: Theme.fgSurface }
                                            RowLayout {
                                                Layout.fillWidth: true
                                                spacing: 6
                                                Rectangle {
                                                    Layout.fillWidth: true; implicitHeight: 32; radius: Theme.rSm; color: Theme.tonalLow
                                                    TextInput {
                                                        id: wifiPassInput
                                                        anchors.fill: parent; anchors.margins: 7
                                                        echoMode: TextInput.Password
                                                        font.family: Theme.fontUi; font.pixelSize: 12; color: Theme.fgSurface; clip: true
                                                        Keys.onReturnPressed: {
                                                            NetworkService.connectWifi(win.wifiPasswordSsid, text);
                                                            text = ""; win.wifiPasswordSsid = "";
                                                        }
                                                    }
                                                }
                                                Rectangle {
                                                    implicitWidth: 78; implicitHeight: 32; radius: Theme.rSm; color: Theme.primary
                                                    Text { anchors.centerIn: parent; text: I18n.t("netConnect"); font.family: Theme.fontUi; font.pixelSize: 11; font.bold: true; color: Theme.fgPrimary }
                                                    MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: { NetworkService.connectWifi(win.wifiPasswordSsid, wifiPassInput.text); wifiPassInput.text = ""; win.wifiPasswordSsid = ""; } }
                                                }
                                                Rectangle {
                                                    implicitWidth: 32; implicitHeight: 32; radius: Theme.rSm; color: Theme.tonalHigh
                                                    Text { anchors.centerIn: parent; text: "󰅖"; font.family: Theme.fontIcon; font.pixelSize: 12; color: Theme.fgSurface }
                                                    MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: { wifiPassInput.text = ""; win.wifiPasswordSsid = ""; } }
                                                }
                                            }
                                        }
                                    }

                                    ColumnLayout {
                                        visible: NetworkService.wifiEnabled
                                        Layout.fillWidth: true
                                        spacing: 5

                                        Repeater {
                                            model: NetworkService.wifiNetworks.slice(0, 8)
                                            delegate: Rectangle {
                                                id: wifiRow
                                                required property var modelData
                                                Layout.fillWidth: true
                                                implicitHeight: 40
                                                radius: Theme.rSm
                                                color: modelData.active ? Theme.primaryContainer : Theme.tonalMid

                                                RowLayout {
                                                    anchors.fill: parent
                                                    anchors.leftMargin: 11; anchors.rightMargin: 9
                                                    spacing: 9
                                                    Text { text: "󰤨"; font.family: Theme.fontIcon; font.pixelSize: 15; color: wifiRow.modelData.active ? Theme.fgPrimaryContainer : Theme.fgSurfaceVariant }
                                                    Text { text: wifiRow.modelData.ssid; font.family: Theme.fontUi; font.pixelSize: 12; font.weight: wifiRow.modelData.active ? Font.DemiBold : Font.Normal; color: wifiRow.modelData.active ? Theme.fgPrimaryContainer : Theme.fgSurface; Layout.fillWidth: true; elide: Text.ElideRight }
                                                    Text { visible: wifiRow.modelData.secured; text: "󰌾"; font.family: Theme.fontIcon; font.pixelSize: 11; color: wifiRow.modelData.active ? Theme.fgPrimaryContainer : Theme.fgSurfaceVariant }
                                                    Text { text: wifiRow.modelData.signal + "%"; font.family: Theme.fontMono; font.pixelSize: 10; color: wifiRow.modelData.active ? Theme.fgPrimaryContainer : Theme.fgSurfaceVariant }
                                                    Rectangle {
                                                        readonly property bool isConnecting: NetworkService.busy && NetworkService.connectingSsid === wifiRow.modelData.ssid
                                                        implicitWidth: wifiActLbl.implicitWidth + 16; implicitHeight: 24; radius: Theme.rXs
                                                        color: wifiRow.modelData.active ? Theme.tonalHigh : Theme.primary
                                                        opacity: (NetworkService.busy && !isConnecting) ? 0.55 : 1.0
                                                        Text { id: wifiActLbl; anchors.centerIn: parent; text: parent.isConnecting ? "..." : (wifiRow.modelData.active ? I18n.t("netDisconnect") : I18n.t("netConnect")); font.family: Theme.fontUi; font.pixelSize: 11; font.weight: Font.Medium; color: wifiRow.modelData.active ? Theme.fgSurface : Theme.fgPrimary }
                                                        MouseArea {
                                                            anchors.fill: parent; enabled: !NetworkService.busy; cursorShape: Qt.PointingHandCursor
                                                            onClicked: {
                                                                const net = wifiRow.modelData;
                                                                if (net.active) NetworkService.disconnectWifi(net.ssid);
                                                                else if (net.saved || !net.secured) NetworkService.connectWifi(net.ssid, "");
                                                                else { win.wifiPasswordSsid = net.ssid; wifiPassInput.forceActiveFocus(); }
                                                            }
                                                        }
                                                    }
                                                    Rectangle {
                                                        visible: wifiRow.modelData.saved
                                                        implicitWidth: 24; implicitHeight: 24; radius: Theme.rXs; color: Theme.tonalHigh
                                                        Text { anchors.centerIn: parent; text: "󰆴"; font.family: Theme.fontIcon; font.pixelSize: 11; color: Theme.errorColor }
                                                        MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: NetworkService.forgetWifi(wifiRow.modelData.ssid) }
                                                    }
                                                }
                                            }
                                        }

                                        Text { visible: NetworkService.wifiNetworks.length === 0; text: I18n.t("netNoWifi"); font.family: Theme.fontUi; font.pixelSize: 12; color: Theme.fgSurfaceVariant }
                                    }
                                }

                                SettingsCard {
                                    title: I18n.t("setCardBt")
                                    subtitle: NetworkService.btPowered
                                        ? (NetworkService.btConnectedName.length > 0 ? NetworkService.btConnectedName : I18n.t("netOn"))
                                        : I18n.t("netOff")
                                    icon: NetworkService.btIcon
                                    accentColor: Theme.tertiary

                                    headerExtra: Rectangle {
                                        implicitWidth: scanBtBtn.implicitWidth + 18
                                        implicitHeight: 28; radius: Theme.rSm; color: Theme.tonalMid
                                        Text { id: scanBtBtn; anchors.centerIn: parent; text: NetworkService.scanningBt ? I18n.t("netScanning") : ("󰑐 " + I18n.t("netScanBt")); font.family: Theme.fontUi; font.pixelSize: 11; color: Theme.fgSurface }
                                        MouseArea { anchors.fill: parent; enabled: NetworkService.btPowered && !NetworkService.scanningBt; cursorShape: Qt.PointingHandCursor; onClicked: NetworkService.scanBt() }
                                    }

                                    VitrumToggle {
                                        compact: true
                                        icon: NetworkService.btIcon
                                        accentColor: Theme.tertiary
                                        title: I18n.t("netBt")
                                        checked: NetworkService.btPowered
                                        onToggled: NetworkService.toggleBluetooth()
                                    }

                                    ColumnLayout {
                                        visible: NetworkService.btPowered
                                        Layout.fillWidth: true
                                        spacing: 5

                                        Repeater {
                                            model: NetworkService.btDevices
                                            delegate: Rectangle {
                                                id: btRow
                                                required property var modelData
                                                Layout.fillWidth: true
                                                implicitHeight: 40
                                                radius: Theme.rSm
                                                color: modelData.connected ? Theme.primaryContainer : Theme.tonalMid

                                                RowLayout {
                                                    anchors.fill: parent
                                                    anchors.leftMargin: 11; anchors.rightMargin: 9
                                                    spacing: 9
                                                    Text { text: btRow.modelData.connected ? "󰂱" : "󰂯"; font.family: Theme.fontIcon; font.pixelSize: 15; color: btRow.modelData.connected ? Theme.fgPrimaryContainer : Theme.fgSurfaceVariant }
                                                    Text { text: btRow.modelData.name; font.family: Theme.fontUi; font.pixelSize: 12; font.weight: btRow.modelData.connected ? Font.DemiBold : Font.Normal; color: btRow.modelData.connected ? Theme.fgPrimaryContainer : Theme.fgSurface; Layout.fillWidth: true; elide: Text.ElideRight }
                                                    Text {
                                                        visible: btRow.modelData.connected && btRow.modelData.battery !== undefined && btRow.modelData.battery >= 0
                                                        text: "󰁹 " + btRow.modelData.battery + "%"
                                                        font.family: Theme.fontMono; font.pixelSize: 10; font.bold: true; color: Theme.tertiary
                                                    }
                                                    Text {
                                                        text: btRow.modelData.connected ? I18n.t("netConnected") : (btRow.modelData.paired ? I18n.t("netPaired") : "")
                                                        font.family: Theme.fontMono; font.pixelSize: 10; color: btRow.modelData.connected ? Theme.fgPrimaryContainer : Theme.primary
                                                    }
                                                    Rectangle {
                                                        implicitWidth: btActLbl.implicitWidth + 16; implicitHeight: 24; radius: Theme.rXs
                                                        color: btRow.modelData.connected ? Theme.tonalHigh : Theme.primary
                                                        Text { id: btActLbl; anchors.centerIn: parent; text: btRow.modelData.connected ? I18n.t("netDisconnect") : I18n.t("netConnect"); font.family: Theme.fontUi; font.pixelSize: 11; font.weight: Font.Medium; color: btRow.modelData.connected ? Theme.fgSurface : Theme.fgPrimary }
                                                        MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: NetworkService.toggleBtDevice(btRow.modelData) }
                                                    }
                                                    Rectangle {
                                                        visible: btRow.modelData.paired
                                                        implicitWidth: 24; implicitHeight: 24; radius: Theme.rXs; color: Theme.tonalHigh
                                                        Text { anchors.centerIn: parent; text: "󰆴"; font.family: Theme.fontIcon; font.pixelSize: 11; color: Theme.errorColor }
                                                        MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: NetworkService.removeBtDevice(btRow.modelData) }
                                                    }
                                                }
                                            }
                                        }

                                        Text { visible: NetworkService.btDevices.length === 0; text: I18n.t("netNoBt"); font.family: Theme.fontUi; font.pixelSize: 12; color: Theme.fgSurfaceVariant }
                                    }
                                }
                            }

                            // ==================================================
                            // TAB 8: WEATHER & REGION
                            // ==================================================
                            ColumnLayout {
                                visible: ShellState.settingsTab === 8
                                Layout.fillWidth: true
                                spacing: Theme.gapMd

                                SettingsCard {
                                    title: I18n.t("setCardWeather")
                                    icon: "󰖐"
                                    accentColor: Theme.tertiary

                                    Rectangle {
                                        Layout.fillWidth: true
                                        implicitHeight: 60
                                        radius: Theme.rMd
                                        color: Theme.tonalMid

                                        RowLayout {
                                            anchors.fill: parent
                                            anchors.margins: 12
                                            spacing: 12
                                            Text { text: WeatherService.icon; font.family: Theme.fontIcon; font.pixelSize: 28; color: Theme.tertiary }
                                            ColumnLayout {
                                                Layout.fillWidth: true
                                                spacing: 1
                                                Text { text: WeatherService.city + "  ·  " + WeatherService.tempC + "°C"; font.family: Theme.fontUi; font.pixelSize: 15; font.weight: Font.Bold; color: Theme.fgSurface }
                                                Text { text: WeatherService.description + "  ·  " + I18n.t("wind") + " " + WeatherService.windKmh + " km/h"; font.family: Theme.fontUi; font.pixelSize: 11; color: Theme.fgSurfaceVariant }
                                            }
                                        }
                                    }

                                    Text { text: I18n.t("setPresets"); font.family: Theme.fontUi; font.pixelSize: 11; color: Theme.fgSurfaceVariant }

                                    GridLayout {
                                        Layout.fillWidth: true
                                        columns: 3
                                        rowSpacing: 6
                                        columnSpacing: 6
                                        Repeater {
                                            model: [
                                                { city: "London",   lat: 51.5074, lon: -0.1278 },
                                                { city: "Paris",    lat: 48.8566, lon:  2.3522 },
                                                { city: "Berlin",   lat: 52.5200, lon: 13.4050 },
                                                { city: "Warsaw",   lat: 52.2297, lon: 21.0122 },
                                                { city: "New York", lat: 40.7128, lon: -74.0060 },
                                                { city: "Tokyo",    lat: 35.6762, lon: 139.6503 }
                                            ]
                                            Rectangle {
                                                id: cityPill
                                                required property var modelData
                                                readonly property bool act: ShellState.weatherCity === modelData.city
                                                Layout.fillWidth: true; implicitHeight: 34; radius: Theme.rSm
                                                color: act ? Theme.primaryContainer : Theme.tonalMid
                                                Text { anchors.centerIn: parent; text: cityPill.modelData.city; font.family: Theme.fontUi; font.pixelSize: 12; font.weight: cityPill.act ? Font.DemiBold : Font.Medium; color: cityPill.act ? Theme.fgPrimaryContainer : Theme.fgSurface }
                                                MouseArea {
                                                    anchors.fill: parent; cursorShape: Qt.PointingHandCursor
                                                    onClicked: {
                                                        ShellState.setWeatherLocation(cityPill.modelData.city, cityPill.modelData.lat, cityPill.modelData.lon);
                                                        cityField.text = cityPill.modelData.city;
                                                        latField.text = String(cityPill.modelData.lat);
                                                        lonField.text = String(cityPill.modelData.lon);
                                                    }
                                                }
                                            }
                                        }
                                    }

                                    Text { text: I18n.t("setCustomCity"); font.family: Theme.fontUi; font.pixelSize: 11; color: Theme.fgSurfaceVariant }

                                    RowLayout {
                                        Layout.fillWidth: true
                                        spacing: 7
                                        Rectangle {
                                            Layout.fillWidth: true; implicitHeight: 34; radius: Theme.rSm; color: Theme.tonalMid
                                            TextInput { id: cityField; anchors.fill: parent; anchors.margins: 8; text: ShellState.weatherCity; font.family: Theme.fontUi; font.pixelSize: 12; color: Theme.fgSurface; clip: true }
                                        }
                                        Rectangle {
                                            Layout.preferredWidth: 88; implicitHeight: 34; radius: Theme.rSm; color: Theme.tonalMid
                                            TextInput { id: latField; anchors.fill: parent; anchors.margins: 8; text: String(ShellState.weatherLat); font.family: Theme.fontMono; font.pixelSize: 12; color: Theme.fgSurface; clip: true }
                                        }
                                        Rectangle {
                                            Layout.preferredWidth: 88; implicitHeight: 34; radius: Theme.rSm; color: Theme.tonalMid
                                            TextInput { id: lonField; anchors.fill: parent; anchors.margins: 8; text: String(ShellState.weatherLon); font.family: Theme.fontMono; font.pixelSize: 12; color: Theme.fgSurface; clip: true }
                                        }
                                        Rectangle {
                                            implicitWidth: 104; implicitHeight: 34; radius: Theme.rSm; color: Theme.primary
                                            Text { anchors.centerIn: parent; text: I18n.t("setApplyLoc"); font.family: Theme.fontUi; font.pixelSize: 11; font.bold: true; color: Theme.fgPrimary }
                                            MouseArea {
                                                anchors.fill: parent; cursorShape: Qt.PointingHandCursor
                                                onClicked: {
                                                    const la = parseFloat(latField.text);
                                                    const lo = parseFloat(lonField.text);
                                                    if (!isNaN(la) && !isNaN(lo) && cityField.text.trim().length > 0) {
                                                        ShellState.setWeatherLocation(cityField.text.trim(), la, lo);
                                                    }
                                                }
                                            }
                                        }
                                    }
                                }

                                SettingsCard {
                                    title: I18n.t("setCardRegion")
                                    icon: "󰗊"

                                    SegmentedControl {
                                        model: [
                                            { id: "en", label: "English" },
                                            { id: "pl", label: "Polski" },
                                            { id: "fr", label: "Français" },
                                            { id: "de", label: "Deutsch" },
                                            { id: "es", label: "Español" }
                                        ]
                                        currentValue: ShellState.lang
                                        onSelected: id => ShellState.setLang(id)
                                    }
                                }

                                SettingsCard {
                                    title: I18n.t("setCardKeyboard")
                                    icon: "󰌌"

                                    Text {
                                        Layout.fillWidth: true
                                        text: I18n.t("welcomeKbSub")
                                        font.family: Theme.fontUi; font.pixelSize: 11; color: Theme.fgSurfaceVariant
                                        wrapMode: Text.WordWrap
                                    }

                                    GridLayout {
                                        Layout.fillWidth: true
                                        columns: 6
                                        rowSpacing: 6
                                        columnSpacing: 6
                                        Repeater {
                                            model: [
                                                { id: "us", lbl: "US" },
                                                { id: "gb", lbl: "UK (GB)" },
                                                { id: "fr", lbl: "FR (AZERTY)" },
                                                { id: "de", lbl: "DE (QWERTZ)" },
                                                { id: "es", lbl: "ES" },
                                                { id: "pl", lbl: "PL" },
                                                { id: "it", lbl: "IT" },
                                                { id: "pt", lbl: "PT" },
                                                { id: "br", lbl: "BR" },
                                                { id: "se", lbl: "SE" },
                                                { id: "ru", lbl: "RU" },
                                                { id: "ua", lbl: "UA" }
                                            ]
                                            Rectangle {
                                                id: setKbChip
                                                required property var modelData
                                                readonly property bool act: (ShellState.kbLayout || "us").toLowerCase() === modelData.id
                                                Layout.fillWidth: true; implicitHeight: 34; radius: Theme.rSm
                                                color: act ? Theme.primaryContainer : Theme.tonalMid
                                                Text {
                                                    anchors.centerIn: parent
                                                    text: setKbChip.modelData.lbl
                                                    font.family: Theme.fontUi; font.pixelSize: 11
                                                    font.weight: setKbChip.act ? Font.Bold : Font.Medium
                                                    color: setKbChip.act ? Theme.fgPrimaryContainer : Theme.fgSurface
                                                }
                                                MouseArea {
                                                    anchors.fill: parent; cursorShape: Qt.PointingHandCursor
                                                    onClicked: {
                                                        ShellState.setKeyboardLayout(setKbChip.modelData.id, "", ShellState.kbOptions);
                                                        setKbField.text = setKbChip.modelData.id;
                                                    }
                                                }
                                            }
                                        }
                                    }

                                    RowLayout {
                                        Layout.fillWidth: true
                                        spacing: 8
                                        Rectangle {
                                            Layout.fillWidth: true; implicitHeight: 34; radius: Theme.rSm; color: Theme.tonalMid
                                            TextInput {
                                                id: setKbField
                                                anchors.fill: parent; anchors.leftMargin: 10; anchors.rightMargin: 10
                                                verticalAlignment: TextInput.AlignVCenter
                                                text: ShellState.kbLayout || "us"
                                                font.family: Theme.fontMono; font.pixelSize: 12; color: Theme.fgSurface; clip: true
                                                onAccepted: ShellState.setKeyboardLayout(text, "", ShellState.kbOptions)
                                            }
                                        }
                                        Rectangle {
                                            implicitWidth: 96; implicitHeight: 34; radius: Theme.rSm; color: Theme.primary
                                            Text { anchors.centerIn: parent; text: I18n.t("btnApply"); font.family: Theme.fontUi; font.pixelSize: 11; font.bold: true; color: Theme.contrastInk(Theme.primary) }
                                            MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: ShellState.setKeyboardLayout(setKbField.text, "", ShellState.kbOptions) }
                                        }
                                    }

                                    Text { text: I18n.t("welcomeKbSwitch"); font.family: Theme.fontUi; font.pixelSize: 11; color: Theme.fgSurfaceVariant }

                                    SegmentedControl {
                                        model: [
                                            { id: "",                      label: I18n.t("kbSwitchNone") },
                                            { id: "grp:alt_shift_toggle",  label: I18n.t("kbSwitchAltShift") },
                                            { id: "grp:ctrl_shift_toggle", label: I18n.t("kbSwitchWinSpace") }
                                        ]
                                        currentValue: ShellState.kbOptions
                                        onSelected: opt => ShellState.setKeyboardLayout(ShellState.kbLayout || "us", ShellState.kbVariant, opt)
                                    }
                                }
                            }

                            // ==================================================
                            // TAB 9: SYSTEM & MAINTENANCE
                            // ==================================================
                            ColumnLayout {
                                visible: ShellState.settingsTab === 9
                                Layout.fillWidth: true
                                spacing: Theme.gapMd

                                SettingsCard {
                                    title: I18n.t("setCardPerf")
                                    icon: "󰊴"
                                    accentColor: Theme.tertiary

                                    VitrumToggle {
                                        icon: "󰊴"
                                        accentColor: Theme.tertiary
                                        title: I18n.t("setGameMode")
                                        subtitle: ShellState.gameModeAutoTriggered ? "AUTO · ON" : ""
                                        checked: ShellState.gameMode
                                        onToggled: ShellState.toggleGameMode()
                                    }

                                    Text { text: I18n.t("setDeviceType"); font.family: Theme.fontUi; font.pixelSize: 11; color: Theme.fgSurfaceVariant }

                                    SegmentedControl {
                                        model: [
                                            { id: "auto",    icon: "󰁹", label: I18n.t("devAuto") },
                                            { id: "desktop", icon: "󰍹", label: I18n.t("devDesktop") },
                                            { id: "laptop",  icon: "󰌢", label: I18n.t("devLaptop") }
                                        ]
                                        currentValue: ShellState.deviceType
                                        onSelected: id => ShellState.setSetting("deviceType", id)
                                    }
                                }

                                SettingsCard {
                                    id: sysToolsCard
                                    title: I18n.t("setCardTools")
                                    icon: ShellState.distroIcon
                                    property bool changelogExpanded: false

                                    GridLayout {
                                        Layout.fillWidth: true
                                        columns: 2
                                        rowSpacing: Theme.gapSm
                                        columnSpacing: Theme.gapSm

                                        Rectangle {
                                            Layout.fillWidth: true; implicitHeight: 42; radius: Theme.rMd; color: Theme.primary
                                            RowLayout {
                                                anchors.centerIn: parent
                                                spacing: 8
                                                Text { text: "󰚰"; font.family: Theme.fontIcon; font.pixelSize: 16; color: Theme.contrastInk(Theme.primary) }
                                                Text { text: I18n.t("setUpdateVitrum"); font.family: Theme.fontUi; font.pixelSize: 12; font.weight: Font.DemiBold; color: Theme.contrastInk(Theme.primary) }
                                                Rectangle {
                                                    visible: UpdateService.showKovaUpdateBadge
                                                    implicitWidth: updBtnBadge.implicitWidth + 10
                                                    implicitHeight: 18
                                                    radius: 9
                                                    color: Theme.contrastInk(Theme.primary)
                                                    Text {
                                                        id: updBtnBadge
                                                        anchors.centerIn: parent
                                                        text: "v" + UpdateService.kovaLatestVersion
                                                        font.family: Theme.fontMono
                                                        font.pixelSize: 9
                                                        font.bold: true
                                                        color: Theme.primary
                                                    }
                                                }
                                            }
                                            MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: ShellState.runCommand([Quickshell.env("HOME") + "/.local/bin/kova-update"]) }
                                        }
                                        Rectangle {
                                            Layout.fillWidth: true; implicitHeight: 42; radius: Theme.rMd; color: Theme.tonalMid
                                            RowLayout { anchors.centerIn: parent; spacing: 8; Text { text: "󰜉"; font.family: Theme.fontIcon; font.pixelSize: 16; color: Theme.tertiary } Text { text: I18n.t("setRestartShell"); font.family: Theme.fontUi; font.pixelSize: 12; font.weight: Font.Medium; color: Theme.fgSurface } }
                                            MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: ShellState.restartShellClean() }
                                        }
                                        Rectangle {
                                            Layout.fillWidth: true; implicitHeight: 40; radius: Theme.rMd; color: Theme.tonalMid
                                            RowLayout { anchors.centerIn: parent; spacing: 8; Text { text: ShellState.distroIcon; font.family: Theme.fontIcon; font.pixelSize: 15; color: Theme.primary } Text { text: I18n.t("aboutTitle"); font.family: Theme.fontUi; font.pixelSize: 12; color: Theme.fgSurface } }
                                            MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: ShellState.toggleAbout() }
                                        }
                                        Rectangle {
                                            Layout.fillWidth: true; implicitHeight: 40; radius: Theme.rMd; color: Theme.tonalMid
                                            RowLayout { anchors.centerIn: parent; spacing: 8; Text { text: "󰌌"; font.family: Theme.fontIcon; font.pixelSize: 15; color: Theme.tertiary } Text { text: I18n.t("cheatTitle"); font.family: Theme.fontUi; font.pixelSize: 12; color: Theme.fgSurface } }
                                            MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: ShellState.toggleCheatSheet() }
                                        }
                                        Rectangle {
                                            Layout.fillWidth: true; implicitHeight: 40; radius: Theme.rMd; color: Theme.tonalMid
                                            RowLayout { anchors.centerIn: parent; spacing: 8; Text { text: "󰑐"; font.family: Theme.fontIcon; font.pixelSize: 15; color: Theme.primary } Text { text: I18n.t("setReloadHypr"); font.family: Theme.fontUi; font.pixelSize: 12; color: Theme.fgSurface } }
                                            MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: ShellState.runCommand(["hyprctl", "reload"]) }
                                        }
                                        Rectangle {
                                            Layout.fillWidth: true; implicitHeight: 40; radius: Theme.rMd; color: Theme.tonalMid
                                            RowLayout { anchors.centerIn: parent; spacing: 8; Text { text: "󰓦"; font.family: Theme.fontIcon; font.pixelSize: 15; color: Theme.secondary } Text { text: I18n.t("setSyncDots"); font.family: Theme.fontUi; font.pixelSize: 12; color: Theme.fgSurface } }
                                            MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: ShellState.runCommand(["bash", "-lc", "R=\"$HOME/Kova\"; [ -x \"$R/sync-from-system.sh\" ] || R=\"$HOME/Vitrum\"; \"$R/sync-from-system.sh\" && notify-send -a 'Kova' 'Synced to Repo' 'Ready to commit & push!'"]) }
                                        }
                                        Rectangle {
                                            Layout.fillWidth: true; implicitHeight: 40; radius: Theme.rMd; color: Theme.tonalMid
                                            opacity: UpdateService.kovaChecking ? 0.65 : 1.0
                                            RowLayout {
                                                anchors.centerIn: parent; spacing: 8
                                                Text { text: "󰓂"; font.family: Theme.fontIcon; font.pixelSize: 15; color: Theme.primary }
                                                Text {
                                                    text: UpdateService.kovaChecking ? I18n.t("updChecking") : I18n.t("setCheckUpdate")
                                                    font.family: Theme.fontUi; font.pixelSize: 12; color: Theme.fgSurface
                                                }
                                            }
                                            MouseArea {
                                                anchors.fill: parent
                                                cursorShape: Qt.PointingHandCursor
                                                enabled: !UpdateService.kovaChecking
                                                onClicked: UpdateService.checkKovaRelease(true)
                                            }
                                        }
                                        Rectangle {
                                            Layout.fillWidth: true; implicitHeight: 40; radius: Theme.rMd; color: Theme.tonalMid
                                            RowLayout { anchors.centerIn: parent; spacing: 8; Text { text: "󱁿"; font.family: Theme.fontIcon; font.pixelSize: 15; color: Theme.tertiary } Text { text: I18n.t("setLaunchWelcome"); font.family: Theme.fontUi; font.pixelSize: 12; color: Theme.fgSurface } }
                                            MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: ShellState.openWelcome() }
                                        }
                                    }

                                    // Integrated GitHub Release Notifications strip + inline Changelog preview
                                    RowLayout {
                                        Layout.fillWidth: true
                                        spacing: 8

                                        VitrumToggle {
                                            Layout.fillWidth: true
                                            compact: true
                                            icon: "󰓂"
                                            accentColor: UpdateService.showKovaUpdateBadge ? Theme.tertiary : Theme.primary
                                            title: I18n.t("setCheckKovaUpdates")
                                            subtitle: {
                                                const cur = "v" + UpdateService.kovaCurrentVersion;
                                                if (UpdateService.kovaChecking) return cur + "  ·  " + I18n.t("updChecking");
                                                if (UpdateService.showKovaUpdateBadge) return cur + "  →  " + I18n.t("updAvailable").replace("{ver}", "v" + UpdateService.kovaLatestVersion);
                                                if (UpdateService.kovaCheckStatus === "up-to-date") return cur + "  ·  " + I18n.t("updUpToDate");
                                                if (UpdateService.kovaCheckStatus === "no-curl") return cur + "  ·  " + I18n.t("updNoCurl");
                                                if (UpdateService.kovaCheckStatus === "offline") return cur + "  ·  " + I18n.t("updOffline");
                                                if (!ShellState.checkKovaUpdates) return cur + "  ·  " + I18n.t("updDisabled");
                                                return cur + "  ·  " + I18n.t("setCheckKovaUpdatesSub");
                                            }
                                            checked: ShellState.checkKovaUpdates
                                            onToggled: ShellState.setSetting("checkKovaUpdates", !ShellState.checkKovaUpdates)
                                        }

                                        Rectangle {
                                            visible: UpdateService.kovaReleaseNotes.length > 0
                                            implicitWidth: clBtnRow.implicitWidth + 16
                                            implicitHeight: 30
                                            radius: Theme.rSm
                                            color: (sysToolsCard.changelogExpanded || UpdateService.showKovaUpdateBadge) ? Theme.primaryContainer : Theme.tonalMid
                                            RowLayout {
                                                id: clBtnRow
                                                anchors.centerIn: parent
                                                spacing: 5
                                                Text { text: "󰈙"; font.family: Theme.fontIcon; font.pixelSize: 13; color: (sysToolsCard.changelogExpanded || UpdateService.showKovaUpdateBadge) ? Theme.fgPrimaryContainer : Theme.primary }
                                                Text { text: I18n.t("updChangelog"); font.family: Theme.fontUi; font.pixelSize: 11; font.weight: Font.Medium; color: (sysToolsCard.changelogExpanded || UpdateService.showKovaUpdateBadge) ? Theme.fgPrimaryContainer : Theme.fgSurface }
                                            }
                                            MouseArea {
                                                anchors.fill: parent
                                                cursorShape: Qt.PointingHandCursor
                                                onClicked: sysToolsCard.changelogExpanded = !sysToolsCard.changelogExpanded
                                            }
                                        }
                                    }

                                    Rectangle {
                                        visible: (UpdateService.showKovaUpdateBadge || sysToolsCard.changelogExpanded) && UpdateService.kovaReleaseNotes.length > 0
                                        Layout.fillWidth: true
                                        implicitHeight: clCol.implicitHeight + 22
                                        radius: Theme.rMd
                                        color: Theme.tonalLow

                                        ColumnLayout {
                                            id: clCol
                                            anchors.left: parent.left
                                            anchors.right: parent.right
                                            anchors.top: parent.top
                                            anchors.margins: 11
                                            spacing: 8

                                            RowLayout {
                                                Layout.fillWidth: true
                                                spacing: 8
                                                Text {
                                                    text: UpdateService.kovaReleaseName || ("Kova v" + UpdateService.kovaLatestVersion)
                                                    font.family: Theme.fontUi
                                                    font.pixelSize: 12
                                                    font.weight: Font.Bold
                                                    color: Theme.fgSurface
                                                    Layout.fillWidth: true
                                                    elide: Text.ElideRight
                                                }
                                                Text {
                                                    visible: UpdateService.kovaPublishedAt.length > 0
                                                    text: UpdateService.kovaPublishedAt
                                                    font.family: Theme.fontMono
                                                    font.pixelSize: 10
                                                    color: Theme.fgSurfaceVariant
                                                    opacity: 0.75
                                                }
                                                Rectangle {
                                                    implicitWidth: ghRelRow.implicitWidth + 14
                                                    implicitHeight: 24
                                                    radius: Theme.rXs
                                                    color: Theme.tonalMid
                                                    RowLayout {
                                                        id: ghRelRow
                                                        anchors.centerIn: parent
                                                        spacing: 5
                                                        Text { text: "󰊤"; font.family: Theme.fontIcon; font.pixelSize: 12; color: Theme.primary }
                                                        Text { text: I18n.t("updOpenGithub"); font.family: Theme.fontUi; font.pixelSize: 10; font.weight: Font.Medium; color: Theme.fgSurface }
                                                    }
                                                    MouseArea {
                                                        anchors.fill: parent
                                                        cursorShape: Qt.PointingHandCursor
                                                        onClicked: UpdateService.openReleasePage()
                                                    }
                                                }
                                            }

                                            Flickable {
                                                Layout.fillWidth: true
                                                implicitHeight: Math.min(185, Math.max(48, clNotesText.implicitHeight + 4))
                                                contentWidth: width
                                                contentHeight: clNotesText.implicitHeight
                                                clip: true
                                                boundsBehavior: Flickable.StopAtBounds

                                                Text {
                                                    id: clNotesText
                                                    width: parent.width
                                                    text: UpdateService.kovaReleaseNotes
                                                    textFormat: Text.MarkdownText
                                                    wrapMode: Text.Wrap
                                                    font.family: Theme.fontUi
                                                    font.pixelSize: 11
                                                    lineHeight: 1.32
                                                    color: Theme.fgSurfaceVariant
                                                    linkColor: Theme.primary
                                                    onLinkActivated: link => Quickshell.execDetached(["xdg-open", link])
                                                }
                                            }
                                        }
                                    }

                                    Rectangle {
                                        Layout.fillWidth: true
                                        implicitHeight: 38
                                        radius: Theme.rMd
                                        color: Theme.tonalMid
                                        RowLayout {
                                            anchors.centerIn: parent
                                            spacing: 8
                                            Text { text: "󰒓"; font.family: Theme.fontIcon; font.pixelSize: 15; color: Theme.primary }
                                            Text { text: I18n.t("setCopyDoctor"); font.family: Theme.fontUi; font.pixelSize: 12; font.weight: Font.Medium; color: Theme.fgSurface }
                                        }
                                        MouseArea {
                                            anchors.fill: parent
                                            cursorShape: Qt.PointingHandCursor
                                            onClicked: ShellState.runCommand(["bash", "-lc", "$HOME/.local/bin/kova-ctl --doctor --copy && notify-send -a 'Kova' 'Doctor Report Copied' 'Ready to paste into a GitHub Issue.'"])
                                        }
                                    }
                                }
                            }

                            // ==================================================
                            // TAB 10: VISUAL PROFILES (Material You Look Snapshots)
                            // ==================================================
                            ColumnLayout {
                                visible: ShellState.settingsTab === 10
                                Layout.fillWidth: true
                                spacing: Theme.gapMd

                                // Status Toast Banner (Save / Apply / Import / Export)
                                Rectangle {
                                    visible: ShellState.profileStatusMsg.length > 0
                                    Layout.fillWidth: true
                                    implicitHeight: 34
                                    radius: Theme.rMd
                                    color: Theme.primaryContainer

                                    RowLayout {
                                        anchors.fill: parent
                                        anchors.leftMargin: 14
                                        anchors.rightMargin: 14
                                        spacing: 8
                                        Text { text: "󰄬"; font.family: Theme.fontIcon; font.pixelSize: 14; color: Theme.fgPrimaryContainer }
                                        Text {
                                            text: ShellState.profileStatusMsg
                                            font.family: Theme.fontUi
                                            font.pixelSize: 12
                                            font.weight: Font.Medium
                                            color: Theme.fgPrimaryContainer
                                            Layout.fillWidth: true
                                            elide: Text.ElideRight
                                        }
                                    }
                                }

                                // SAVE Micro-Header
                                RowLayout {
                                    Layout.fillWidth: true
                                    Layout.leftMargin: 4
                                    Layout.rightMargin: 4
                                    spacing: 8
                                    Text {
                                        text: I18n.t("profSaveHeader")
                                        font.family: Theme.fontMono
                                        font.pixelSize: 10
                                        font.bold: true
                                        font.letterSpacing: 1.3
                                        color: Theme.fgSurfaceVariant
                                        opacity: 0.72
                                        Layout.fillWidth: true
                                    }
                                    Rectangle {
                                        implicitWidth: expProfRow.implicitWidth + 18
                                        implicitHeight: 26
                                        radius: Theme.rPill
                                        color: expProfM.containsMouse ? Theme.tonalHigh : Theme.tonalMid
                                        RowLayout {
                                            id: expProfRow
                                            anchors.centerIn: parent
                                            spacing: 5
                                            Text { text: "󰈇"; font.family: Theme.fontIcon; font.pixelSize: 12; color: Theme.primary }
                                            Text { text: I18n.t("profExport"); font.family: Theme.fontUi; font.pixelSize: 11; color: Theme.fgSurface }
                                        }
                                        MouseArea {
                                            id: expProfM
                                            anchors.fill: parent
                                            hoverEnabled: true
                                            cursorShape: Qt.PointingHandCursor
                                            onClicked: ShellState.exportProfilesToClipboard()
                                        }
                                    }
                                    Rectangle {
                                        implicitWidth: impProfRow.implicitWidth + 18
                                        implicitHeight: 26
                                        radius: Theme.rPill
                                        color: impProfM.containsMouse ? Theme.tonalHigh : Theme.tonalMid
                                        RowLayout {
                                            id: impProfRow
                                            anchors.centerIn: parent
                                            spacing: 5
                                            Text { text: "󰋺"; font.family: Theme.fontIcon; font.pixelSize: 12; color: Theme.tertiary }
                                            Text { text: I18n.t("profImport"); font.family: Theme.fontUi; font.pixelSize: 11; color: Theme.fgSurface }
                                        }
                                        MouseArea {
                                            id: impProfM
                                            anchors.fill: parent
                                            hoverEnabled: true
                                            cursorShape: Qt.PointingHandCursor
                                            onClicked: ShellState.importProfilesFromClipboard()
                                        }
                                    }
                                }

                                // Save Current Look Card
                                SettingsCard {
                                    RowLayout {
                                        Layout.fillWidth: true
                                        spacing: 14

                                        ColumnLayout {
                                            Layout.fillWidth: true
                                            spacing: 3
                                            Text {
                                                text: I18n.t("profSaveTitle")
                                                font.family: Theme.fontUi
                                                font.pixelSize: 14
                                                font.weight: Font.DemiBold
                                                color: Theme.fgSurface
                                            }
                                            Text {
                                                text: I18n.t("profSaveSub")
                                                font.family: Theme.fontUi
                                                font.pixelSize: 11
                                                color: Theme.fgSurfaceVariant
                                                opacity: 0.78
                                                wrapMode: Text.WordWrap
                                                Layout.fillWidth: true
                                            }
                                        }

                                        Rectangle {
                                            implicitWidth: 170
                                            implicitHeight: 36
                                            radius: Theme.rPill
                                            color: Theme.tonalMid
                                            border.width: profNameIn.activeFocus ? 1.5 : 0
                                            border.color: Theme.primary

                                            TextInput {
                                                id: profNameIn
                                                anchors.fill: parent
                                                anchors.leftMargin: 14
                                                anchors.rightMargin: 14
                                                verticalAlignment: TextInput.AlignVCenter
                                                font.family: Theme.fontUi
                                                font.pixelSize: 12
                                                color: Theme.fgSurface
                                                selectionColor: Theme.primaryContainer
                                                selectedTextColor: Theme.fgPrimaryContainer
                                                clip: true
                                                text: win.profileNameDraft
                                                onTextChanged: win.profileNameDraft = text
                                                Keys.onReturnPressed: {
                                                    ShellState.saveProfile(win.profileNameDraft);
                                                    win.profileNameDraft = "";
                                                    text = "";
                                                }
                                                Text {
                                                    anchors.verticalCenter: parent.verticalCenter
                                                    text: I18n.t("profNamePlaceholder")
                                                    font: parent.font
                                                    color: Theme.fgSurfaceVariant
                                                    opacity: 0.60
                                                    visible: parent.text.length === 0
                                                }
                                            }
                                        }

                                        Rectangle {
                                            implicitWidth: saveProfTxt.implicitWidth + 28
                                            implicitHeight: 36
                                            radius: Theme.rPill
                                            color: saveProfM.containsMouse ? Theme.primary : Theme.tonalHigh
                                            Behavior on color { ColorAnimation { duration: ShellState.animMs(115) } }
                                            Text {
                                                id: saveProfTxt
                                                anchors.centerIn: parent
                                                text: I18n.t("profSaveBtn")
                                                font.family: Theme.fontUi
                                                font.pixelSize: 12
                                                font.weight: Font.DemiBold
                                                color: saveProfM.containsMouse ? Theme.contrastInk(Theme.primary) : Theme.fgSurface
                                            }
                                            MouseArea {
                                                id: saveProfM
                                                anchors.fill: parent
                                                hoverEnabled: true
                                                cursorShape: Qt.PointingHandCursor
                                                onClicked: {
                                                    ShellState.saveProfile(win.profileNameDraft);
                                                    win.profileNameDraft = "";
                                                    profNameIn.text = "";
                                                }
                                            }
                                        }
                                    }
                                }

                                // Full Kova Studio Backup (.json file export/import with safe missing-file fallback)
                                SettingsCard {
                                    title: I18n.t("profBackupCardTitle")
                                    subtitle: I18n.t("profBackupCardSub")
                                    icon: "󰈇"
                                    accentColor: Theme.secondary

                                    RowLayout {
                                        Layout.fillWidth: true
                                        spacing: 8

                                        Rectangle {
                                            Layout.fillWidth: true
                                            implicitHeight: 36
                                            radius: Theme.rPill
                                            color: Theme.tonalMid
                                            border.width: profPathIn.activeFocus ? 1.5 : 0
                                            border.color: Theme.primary

                                            TextInput {
                                                id: profPathIn
                                                anchors.fill: parent
                                                anchors.leftMargin: 14
                                                anchors.rightMargin: 14
                                                verticalAlignment: TextInput.AlignVCenter
                                                font.family: Theme.fontMono
                                                font.pixelSize: 11
                                                color: Theme.fgSurface
                                                clip: true
                                                text: win.studioBackupPathDraft
                                                onTextChanged: win.studioBackupPathDraft = text
                                            }
                                        }

                                        Rectangle {
                                            implicitWidth: expJsonRow.implicitWidth + 20
                                            implicitHeight: 36
                                            radius: Theme.rPill
                                            color: Theme.primary
                                            RowLayout {
                                                id: expJsonRow
                                                anchors.centerIn: parent
                                                spacing: 5
                                                Text { text: "󰈇"; font.family: Theme.fontIcon; font.pixelSize: 13; color: Theme.contrastInk(Theme.primary) }
                                                Text { text: I18n.t("profExportFile"); font.family: Theme.fontUi; font.pixelSize: 11; font.bold: true; color: Theme.contrastInk(Theme.primary) }
                                            }
                                            MouseArea {
                                                anchors.fill: parent
                                                cursorShape: Qt.PointingHandCursor
                                                onClicked: ShellState.exportStudioProfileFile(win.studioBackupPathDraft)
                                            }
                                        }

                                        Rectangle {
                                            implicitWidth: impJsonRow.implicitWidth + 20
                                            implicitHeight: 36
                                            radius: Theme.rPill
                                            color: impJsonM.containsMouse ? Theme.tonalHigh : Theme.tonalMid
                                            RowLayout {
                                                id: impJsonRow
                                                anchors.centerIn: parent
                                                spacing: 5
                                                Text { text: "󰋺"; font.family: Theme.fontIcon; font.pixelSize: 13; color: Theme.tertiary }
                                                Text { text: I18n.t("profImportFile"); font.family: Theme.fontUi; font.pixelSize: 11; font.weight: Font.Medium; color: Theme.fgSurface }
                                            }
                                            MouseArea {
                                                id: impJsonM
                                                anchors.fill: parent
                                                hoverEnabled: true
                                                cursorShape: Qt.PointingHandCursor
                                                onClicked: ShellState.importStudioProfileFile(win.studioBackupPathDraft)
                                            }
                                        }
                                    }
                                }

                                // YOUR PROFILES Micro-Header
                                Text {
                                    text: I18n.t("profYourHeader")
                                    font.family: Theme.fontMono
                                    font.pixelSize: 10
                                    font.bold: true
                                    font.letterSpacing: 1.3
                                    color: Theme.fgSurfaceVariant
                                    opacity: 0.72
                                    Layout.leftMargin: 4
                                    Layout.topMargin: 4
                                }

                                // Empty State Card
                                SettingsCard {
                                    visible: ShellState.profilesList.length === 0

                                    ColumnLayout {
                                        Layout.fillWidth: true
                                        Layout.topMargin: 12
                                        Layout.bottomMargin: 12
                                        spacing: 10

                                        Text {
                                            Layout.alignment: Qt.AlignHCenter
                                            text: "󰆓"
                                            font.family: Theme.fontIcon
                                            font.pixelSize: 30
                                            color: Theme.primary
                                            opacity: 0.85
                                        }
                                        Text {
                                            Layout.alignment: Qt.AlignHCenter
                                            text: I18n.t("profEmptyTitle")
                                            font.family: Theme.fontUi
                                            font.pixelSize: 14
                                            font.weight: Font.DemiBold
                                            color: Theme.fgSurface
                                        }
                                        Text {
                                            Layout.alignment: Qt.AlignHCenter
                                            Layout.maximumWidth: 420
                                            horizontalAlignment: Text.AlignHCenter
                                            wrapMode: Text.WordWrap
                                            text: I18n.t("profEmptySub")
                                            font.family: Theme.fontUi
                                            font.pixelSize: 12
                                            color: Theme.fgSurfaceVariant
                                            opacity: 0.78
                                        }
                                        Rectangle {
                                            Layout.alignment: Qt.AlignHCenter
                                            Layout.topMargin: 4
                                            implicitWidth: emptySaveTxt.implicitWidth + 32
                                            implicitHeight: 36
                                            radius: Theme.rPill
                                            color: Theme.primary
                                            Text {
                                                id: emptySaveTxt
                                                anchors.centerIn: parent
                                                text: I18n.t("profSaveDefault")
                                                font.family: Theme.fontUi
                                                font.pixelSize: 12
                                                font.weight: Font.Bold
                                                color: Theme.contrastInk(Theme.primary)
                                            }
                                            MouseArea {
                                                anchors.fill: parent
                                                cursorShape: Qt.PointingHandCursor
                                                onClicked: ShellState.saveProfile("Default")
                                            }
                                        }
                                    }
                                }

                                // Wide Visual Profile Banner Cards (Umbra / Material You inspired)
                                Repeater {
                                    model: ShellState.profilesList

                                    Rectangle {
                                        id: profCard
                                        required property var modelData
                                        readonly property bool isCurrent: ShellState.activeProfileId === modelData.id

                                        Layout.fillWidth: true
                                        implicitHeight: profCardCol.implicitHeight + 24
                                        radius: Theme.rLg
                                        color: Theme.tonalLow
                                        border.width: isCurrent ? 1.5 : 0
                                        border.color: isCurrent ? Theme.primary : "transparent"

                                        ColumnLayout {
                                            id: profCardCol
                                            anchors.left: parent.left
                                            anchors.right: parent.right
                                            anchors.top: parent.top
                                            anchors.margins: 12
                                            spacing: 11

                                            // Wide Wallpaper Preview Banner
                                            Rectangle {
                                                Layout.fillWidth: true
                                                implicitHeight: 126
                                                radius: Theme.rMd
                                                color: Theme.tonalMid
                                                clip: true

                                                RoundedImage {
                                                    anchors.fill: parent
                                                    source: profCard.modelData.wallpaper ? ("file://" + profCard.modelData.wallpaper) : ""
                                                    radius: Theme.rMd
                                                    sourceWidth: 680
                                                    sourceHeight: 220
                                                    fillMode: Image.PreserveAspectCrop
                                                }

                                                // Subtle bottom legibility gradient + style tags
                                                Rectangle {
                                                    anchors.left: parent.left
                                                    anchors.right: parent.right
                                                    anchors.bottom: parent.bottom
                                                    height: 44
                                                    radius: Theme.rMd
                                                    gradient: Gradient {
                                                        GradientStop { position: 0.0; color: "transparent" }
                                                        GradientStop { position: 1.0; color: Qt.rgba(0, 0, 0, 0.42) }
                                                    }
                                                }

                                                RowLayout {
                                                    anchors.top: parent.top
                                                    anchors.right: parent.right
                                                    anchors.margins: 10
                                                    spacing: 6

                                                    Repeater {
                                                        model: [
                                                            String(profCard.modelData.glassMode || "frosted").toUpperCase(),
                                                            String(profCard.modelData.barStyle || "pills").toUpperCase(),
                                                            String(profCard.modelData.animSpeed || "snappy").toUpperCase()
                                                        ]
                                                        Rectangle {
                                                            required property string modelData
                                                            implicitWidth: bTagTxt.implicitWidth + 14
                                                            implicitHeight: 22
                                                            radius: Theme.rPill
                                                            color: Qt.rgba(0.06, 0.07, 0.09, 0.72)
                                                            Text {
                                                                id: bTagTxt
                                                                anchors.centerIn: parent
                                                                text: parent.modelData
                                                                font.family: Theme.fontMono
                                                                font.pixelSize: 9
                                                                font.bold: true
                                                                color: "#f2f4f8"
                                                            }
                                                        }
                                                    }
                                                }
                                            }

                                            // Profile Meta + Apply / Delete Pills
                                            RowLayout {
                                                Layout.fillWidth: true
                                                Layout.leftMargin: 4
                                                Layout.rightMargin: 2
                                                spacing: 10

                                                ColumnLayout {
                                                    Layout.fillWidth: true
                                                    spacing: 2

                                                    Text {
                                                        text: profCard.modelData.name || "Profile"
                                                        font.family: Theme.fontUi
                                                        font.pixelSize: 14
                                                        font.weight: Font.Bold
                                                        color: Theme.fgSurface
                                                        elide: Text.ElideRight
                                                        Layout.fillWidth: true
                                                    }

                                                    RowLayout {
                                                        spacing: 6
                                                        Text {
                                                            text: (profCard.modelData.mode || "dark") + "  ·  " + (profCard.modelData.colorPreset || "matugen")
                                                            font.family: Theme.fontMono
                                                            font.pixelSize: 10
                                                            color: Theme.fgSurfaceVariant
                                                            opacity: 0.80
                                                        }
                                                        Text {
                                                            visible: profCard.isCurrent
                                                            text: "·  " + I18n.t("profCurrentBadge")
                                                            font.family: Theme.fontMono
                                                            font.pixelSize: 10
                                                            font.bold: true
                                                            color: Theme.primary
                                                        }
                                                    }
                                                }

                                                Rectangle {
                                                    implicitWidth: applyProfTxt.implicitWidth + 28
                                                    implicitHeight: 34
                                                    radius: Theme.rPill
                                                    color: Theme.primary
                                                    scale: applyProfM.pressed ? 0.96 : 1.0
                                                    Behavior on scale { NumberAnimation { duration: ShellState.animMs(90) } }

                                                    Text {
                                                        id: applyProfTxt
                                                        anchors.centerIn: parent
                                                        text: I18n.t("profApply")
                                                        font.family: Theme.fontUi
                                                        font.pixelSize: 12
                                                        font.weight: Font.Bold
                                                        color: Theme.contrastInk(Theme.primary)
                                                    }
                                                    MouseArea {
                                                        id: applyProfM
                                                        anchors.fill: parent
                                                        hoverEnabled: true
                                                        cursorShape: Qt.PointingHandCursor
                                                        onClicked: ShellState.applyProfile(profCard.modelData.id)
                                                    }
                                                }

                                                Rectangle {
                                                    implicitWidth: delProfTxt.implicitWidth + 24
                                                    implicitHeight: 34
                                                    radius: Theme.rPill
                                                    color: delProfM.containsMouse ? Qt.rgba(Theme.errorColor.r, Theme.errorColor.g, Theme.errorColor.b, 0.22) : Theme.tonalMid
                                                    Behavior on color { ColorAnimation { duration: ShellState.animMs(110) } }

                                                    Text {
                                                        id: delProfTxt
                                                        anchors.centerIn: parent
                                                        text: I18n.t("profDelete")
                                                        font.family: Theme.fontUi
                                                        font.pixelSize: 12
                                                        font.weight: Font.Medium
                                                        color: delProfM.containsMouse ? Theme.errorColor : Theme.fgSurfaceVariant
                                                    }
                                                    MouseArea {
                                                        id: delProfM
                                                        anchors.fill: parent
                                                        hoverEnabled: true
                                                        cursorShape: Qt.PointingHandCursor
                                                        onClicked: ShellState.deleteProfile(profCard.modelData.id)
                                                    }
                                                }
                                            }
                                        }
                                    }
                                }
                            }

                            // ==================================================
                            // TAB 11: WINDOWS & WINDOW RULES STUDIO (Hyprland Lua)
                            // ==================================================
                            ColumnLayout {
                                visible: ShellState.settingsTab === 11
                                Layout.fillWidth: true
                                spacing: Theme.gapMd

                                SettingsCard {
                                    title: I18n.t("winCardStyle")
                                    icon: "󰖲"
                                    accentColor: Theme.primary

                                    RowLayout {
                                        Layout.fillWidth: true
                                        spacing: Theme.gapMd

                                        SettingSlider {
                                            Layout.fillWidth: true
                                            icon: "󰗘"
                                            label: I18n.t("winBorderSize")
                                            from: 0; to: 6; step: 1; suffix: " px"
                                            value: ShellState.borderSize
                                            onChangedValue: v => ShellState.setHyprWindowOption("borderSize", Math.round(v))
                                        }

                                        SettingSlider {
                                            Layout.fillWidth: true
                                            icon: "󰆟"
                                            label: I18n.t("winBorderAngle")
                                            from: 0; to: 360; step: 15; suffix: "°"
                                            value: ShellState.borderAngle
                                            onChangedValue: v => ShellState.setHyprWindowOption("borderAngle", Math.round(v))
                                        }
                                    }

                                    ColumnLayout {
                                        Layout.fillWidth: true
                                        spacing: 5
                                        Text { text: I18n.t("winLayout"); font.family: Theme.fontUi; font.pixelSize: 11; font.weight: Font.Medium; color: Theme.fgSurfaceVariant }
                                        SegmentedControl {
                                            compact: true
                                            model: [
                                                { id: "dwindle", icon: "󰕮", label: "Dwindle (Binary Tree)" },
                                                { id: "master",  icon: "󰘔", label: "Master / Stack" }
                                            ]
                                            currentValue: ShellState.windowLayout
                                            onSelected: id => ShellState.setHyprWindowOption("windowLayout", id)
                                        }
                                    }

                                    VitrumToggle {
                                        icon: "󰌁"
                                        title: I18n.t("winShadows")
                                        checked: ShellState.shadowEnabled
                                        onToggled: ShellState.setHyprWindowOption("shadowEnabled", !ShellState.shadowEnabled)
                                    }

                                    SettingSlider {
                                        visible: ShellState.shadowEnabled
                                        Layout.fillWidth: true
                                        icon: "󰂵"
                                        label: I18n.t("winShadowRange")
                                        from: 4; to: 40; step: 2; suffix: " px"
                                        value: ShellState.shadowRange
                                        onChangedValue: v => ShellState.setHyprWindowOption("shadowRange", Math.round(v))
                                    }

                                    VitrumToggle {
                                        icon: "󰍽"
                                        accentColor: Theme.secondary
                                        title: I18n.t("winFocusMouse")
                                        subtitle: I18n.t("winFocusMouseSub")
                                        checked: ShellState.focusFollowsMouse
                                        onToggled: ShellState.setHyprWindowOption("focusFollowsMouse", !ShellState.focusFollowsMouse)
                                    }

                                    VitrumToggle {
                                        icon: "󰟸"
                                        accentColor: Theme.tertiary
                                        title: I18n.t("winNaturalScroll")
                                        checked: ShellState.touchpadNaturalScroll
                                        onToggled: ShellState.setHyprWindowOption("touchpadNaturalScroll", !ShellState.touchpadNaturalScroll)
                                    }

                                    SettingSlider {
                                        Layout.fillWidth: true
                                        icon: "󰍽"
                                        label: I18n.t("winMouseSens")
                                        from: -0.8; to: 0.8; step: 0.1
                                        value: ShellState.mouseSensitivity
                                        onChangedValue: v => ShellState.setHyprWindowOption("mouseSensitivity", v)
                                    }
                                }

                                // Per-App Window Rules Editor
                                SettingsCard {
                                    title: I18n.t("winCardRules")
                                    subtitle: I18n.t("winRulesSub")
                                    icon: "󰣆"
                                    accentColor: Theme.tertiary

                                    RowLayout {
                                        Layout.fillWidth: true
                                        spacing: 8

                                        Rectangle {
                                            Layout.fillWidth: true
                                            implicitHeight: 36
                                            radius: Theme.rPill
                                            color: Theme.tonalMid
                                            border.width: ruleClsIn.activeFocus ? 1.5 : 0
                                            border.color: Theme.primary

                                            TextInput {
                                                id: ruleClsIn
                                                anchors.fill: parent
                                                anchors.leftMargin: 14; anchors.rightMargin: 14
                                                verticalAlignment: TextInput.AlignVCenter
                                                font.family: Theme.fontUi; font.pixelSize: 12; color: Theme.fgSurface
                                                clip: true
                                                text: win.ruleClassDraft
                                                onTextChanged: win.ruleClassDraft = text
                                                Text {
                                                    anchors.verticalCenter: parent.verticalCenter
                                                    text: I18n.t("winRuleClassPh")
                                                    font: parent.font; color: Theme.fgSurfaceVariant; opacity: 0.60
                                                    visible: parent.text.length === 0
                                                }
                                            }
                                        }

                                        Rectangle {
                                            implicitWidth: rFlTxt.implicitWidth + 20; implicitHeight: 36; radius: Theme.rPill
                                            color: win.ruleFloatDraft ? Theme.primary : Theme.tonalMid
                                            Text { id: rFlTxt; anchors.centerIn: parent; text: I18n.t("winRuleFloat"); font.family: Theme.fontUi; font.pixelSize: 11; font.weight: win.ruleFloatDraft ? Font.Bold : Font.Medium; color: win.ruleFloatDraft ? Theme.contrastInk(Theme.primary) : Theme.fgSurface }
                                            MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: win.ruleFloatDraft = !win.ruleFloatDraft }
                                        }

                                        Rectangle {
                                            implicitWidth: rCtTxt.implicitWidth + 20; implicitHeight: 36; radius: Theme.rPill
                                            color: win.ruleCenterDraft ? Theme.primary : Theme.tonalMid
                                            Text { id: rCtTxt; anchors.centerIn: parent; text: I18n.t("winRuleCenter"); font.family: Theme.fontUi; font.pixelSize: 11; font.weight: win.ruleCenterDraft ? Font.Bold : Font.Medium; color: win.ruleCenterDraft ? Theme.contrastInk(Theme.primary) : Theme.fgSurface }
                                            MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: win.ruleCenterDraft = !win.ruleCenterDraft }
                                        }

                                        Rectangle {
                                            implicitWidth: rNbTxt.implicitWidth + 20; implicitHeight: 36; radius: Theme.rPill
                                            color: win.ruleNoBlurDraft ? Theme.tertiary : Theme.tonalMid
                                            Text { id: rNbTxt; anchors.centerIn: parent; text: I18n.t("winRuleNoBlur"); font.family: Theme.fontUi; font.pixelSize: 11; font.weight: win.ruleNoBlurDraft ? Font.Bold : Font.Medium; color: win.ruleNoBlurDraft ? Theme.contrastInk(Theme.tertiary) : Theme.fgSurface }
                                            MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: win.ruleNoBlurDraft = !win.ruleNoBlurDraft }
                                        }

                                        Rectangle {
                                            implicitWidth: addWrTxt.implicitWidth + 26; implicitHeight: 36; radius: Theme.rPill
                                            color: Theme.primary
                                            Text { id: addWrTxt; anchors.centerIn: parent; text: "+ " + I18n.t("winRuleAdd"); font.family: Theme.fontUi; font.pixelSize: 12; font.weight: Font.Bold; color: Theme.contrastInk(Theme.primary) }
                                            MouseArea {
                                                anchors.fill: parent; cursorShape: Qt.PointingHandCursor
                                                onClicked: {
                                                    if (ShellState.addWindowRule(win.ruleClassDraft, win.ruleFloatDraft, win.ruleCenterDraft, win.ruleOpacityDraft, win.ruleWsDraft, win.ruleNoBlurDraft)) {
                                                        win.ruleClassDraft = ""; ruleClsIn.text = ""; win.ruleOpacityDraft = 0.0; win.ruleWsDraft = 0; win.ruleNoBlurDraft = false;
                                                    }
                                                }
                                            }
                                        }
                                    }

                                    // Quick per-app active window toggle hint (SUPER + F3)
                                    Rectangle {
                                        Layout.fillWidth: true
                                        implicitHeight: 34
                                        radius: Theme.rSm
                                        color: Theme.tonalLow
                                        RowLayout {
                                            anchors.fill: parent
                                            anchors.leftMargin: 12
                                            anchors.rightMargin: 12
                                            spacing: 8
                                            Text { text: "󰆢"; font.family: Theme.fontIcon; font.pixelSize: 14; color: Theme.tertiary }
                                            Text {
                                                text: I18n.t("winQuickOpaqueHint")
                                                font.family: Theme.fontUi; font.pixelSize: 11; color: Theme.fgSurfaceVariant
                                                Layout.fillWidth: true; elide: Text.ElideRight
                                            }
                                            Rectangle {
                                                implicitWidth: f3KeyTxt.implicitWidth + 12; implicitHeight: 20; radius: Theme.rXs
                                                color: Theme.primaryContainer
                                                Text { id: f3KeyTxt; anchors.centerIn: parent; text: "SUPER + F3"; font.family: Theme.fontMono; font.pixelSize: 9; font.bold: true; color: Theme.fgPrimaryContainer }
                                            }
                                        }
                                    }

                                    // Optional Opacity & Target Workspace pickers for the new rule
                                    RowLayout {
                                        Layout.fillWidth: true
                                        spacing: Theme.gapMd

                                        RowLayout {
                                            Layout.fillWidth: true
                                            spacing: 6
                                            Text { text: I18n.t("winRuleOpLabel"); font.family: Theme.fontUi; font.pixelSize: 11; color: Theme.fgSurfaceVariant }
                                            SegmentedControl {
                                                compact: true
                                                model: [
                                                    { id: 0.0,  label: "Auto" },
                                                    { id: 1.0,  label: "100%" },
                                                    { id: 0.92, label: "92%" },
                                                    { id: 0.85, label: "85%" }
                                                ]
                                                currentValue: win.ruleOpacityDraft
                                                onSelected: v => win.ruleOpacityDraft = v
                                            }
                                        }

                                        RowLayout {
                                            Layout.fillWidth: true
                                            spacing: 6
                                            Text { text: I18n.t("winRuleWsLabel"); font.family: Theme.fontUi; font.pixelSize: 11; color: Theme.fgSurfaceVariant }
                                            SegmentedControl {
                                                compact: true
                                                model: [
                                                    { id: 0, label: "Any" },
                                                    { id: 1, label: "1" },
                                                    { id: 2, label: "2" },
                                                    { id: 3, label: "3" },
                                                    { id: 4, label: "4" },
                                                    { id: 5, label: "5" }
                                                ]
                                                currentValue: win.ruleWsDraft
                                                onSelected: v => win.ruleWsDraft = v
                                            }
                                        }
                                    }

                                    Text {
                                        visible: ShellState.userWindowRules.length === 0
                                        text: I18n.t("winRulesEmpty")
                                        font.family: Theme.fontUi; font.pixelSize: 12; color: Theme.fgSurfaceVariant; opacity: 0.72
                                        Layout.topMargin: 4
                                    }

                                    Repeater {
                                        model: ShellState.userWindowRules
                                        Rectangle {
                                            id: wrItem
                                            required property var modelData
                                            Layout.fillWidth: true
                                            implicitHeight: 44
                                            radius: Theme.rMd
                                            color: Theme.tonalMid
                                            opacity: modelData.enabled ? 1.0 : 0.55

                                            RowLayout {
                                                anchors.fill: parent
                                                anchors.leftMargin: 14; anchors.rightMargin: 10
                                                spacing: 10

                                                Text {
                                                    text: wrItem.modelData.matchClass
                                                    font.family: Theme.fontMono; font.pixelSize: 12; font.bold: true; color: Theme.fgSurface
                                                    Layout.fillWidth: true; elide: Text.ElideRight
                                                }

                                                Text {
                                                    text: {
                                                        const tags = [];
                                                        if (wrItem.modelData.floating) tags.push("FLOAT");
                                                        if (wrItem.modelData.center) tags.push("CENTER");
                                                        if (wrItem.modelData.noBlur) tags.push("NO BLUR");
                                                        if (wrItem.modelData.opacity > 0) tags.push(Math.round(wrItem.modelData.opacity * 100) + "%");
                                                        if (wrItem.modelData.workspace > 0) tags.push("WS " + wrItem.modelData.workspace);
                                                        return tags.join(" · ");
                                                    }
                                                    font.family: Theme.fontMono; font.pixelSize: 10; font.bold: true; color: Theme.primary
                                                }

                                                Rectangle {
                                                    implicitWidth: 44; implicitHeight: 26; radius: Theme.rPill
                                                    color: wrItem.modelData.enabled ? Theme.primary : Theme.tonalHigh
                                                    Text { anchors.centerIn: parent; text: wrItem.modelData.enabled ? "ON" : "OFF"; font.family: Theme.fontMono; font.pixelSize: 9; font.bold: true; color: wrItem.modelData.enabled ? Theme.contrastInk(Theme.primary) : Theme.fgSurfaceVariant }
                                                    MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: ShellState.toggleWindowRule(wrItem.modelData.id) }
                                                }

                                                Rectangle {
                                                    implicitWidth: 28; implicitHeight: 28; radius: 14
                                                    color: wrDelM.containsMouse ? Qt.rgba(Theme.errorColor.r, Theme.errorColor.g, Theme.errorColor.b, 0.22) : "transparent"
                                                    Text { anchors.centerIn: parent; text: "󰆴"; font.family: Theme.fontIcon; font.pixelSize: 13; color: wrDelM.containsMouse ? Theme.errorColor : Theme.fgSurfaceVariant }
                                                    MouseArea { id: wrDelM; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: ShellState.deleteWindowRule(wrItem.modelData.id) }
                                                }
                                            }
                                        }
                                    }
                                }
                            }

                            // ==================================================
                            // TAB 12: NOTIFICATIONS STUDIO
                            // ==================================================
                            ColumnLayout {
                                visible: ShellState.settingsTab === 12
                                Layout.fillWidth: true
                                spacing: Theme.gapMd

                                SettingsCard {
                                    title: I18n.t("notifCardPos")
                                    icon: "󰂚"
                                    accentColor: Theme.primary

                                    headerExtra: Rectangle {
                                        implicitWidth: testNotifRow.implicitWidth + 22
                                        implicitHeight: 28
                                        radius: Theme.rPill
                                        color: Theme.primary
                                        RowLayout {
                                            id: testNotifRow
                                            anchors.centerIn: parent
                                            spacing: 5
                                            Text { text: "󰂞"; font.family: Theme.fontIcon; font.pixelSize: 12; color: Theme.contrastInk(Theme.primary) }
                                            Text { text: I18n.t("notifTestBtn"); font.family: Theme.fontUi; font.pixelSize: 11; font.weight: Font.Bold; color: Theme.contrastInk(Theme.primary) }
                                        }
                                        MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: ShellState.sendTestNotification() }
                                    }

                                    ColumnLayout {
                                        Layout.fillWidth: true
                                        spacing: 5
                                        Text { text: I18n.t("notifPosLabel"); font.family: Theme.fontUi; font.pixelSize: 11; font.weight: Font.Medium; color: Theme.fgSurfaceVariant }
                                        SegmentedControl {
                                            compact: true
                                            model: [
                                                { id: "top-right",    label: I18n.t("notifPosTR") },
                                                { id: "top-center",   label: I18n.t("notifPosTC") },
                                                { id: "bottom-right", label: I18n.t("notifPosBR") },
                                                { id: "bottom-left",  label: I18n.t("notifPosBL") }
                                            ]
                                            currentValue: ShellState.notifPosition
                                            onSelected: id => ShellState.setSetting("notifPosition", id)
                                        }
                                    }

                                    SettingSlider {
                                        Layout.fillWidth: true
                                        icon: "󰥔"
                                        label: I18n.t("notifTimeout")
                                        from: 2; to: 15; step: 1; suffix: " s"
                                        value: ShellState.notifTimeoutSec
                                        onChangedValue: v => ShellState.setSetting("notifTimeoutSec", Math.round(v))
                                    }

                                    VitrumToggle {
                                        icon: "󰂛"
                                        accentColor: Theme.tertiary
                                        title: I18n.t("dndOff")
                                        checked: NotificationService.dnd
                                        onToggled: NotificationService.toggleDnd()
                                    }

                                    VitrumToggle {
                                        icon: "󰘖"
                                        title: I18n.t("notifCompactLabel")
                                        subtitle: I18n.t("notifCompactSub")
                                        checked: ShellState.notifCompact
                                        onToggled: ShellState.setSetting("notifCompact", !ShellState.notifCompact)
                                    }

                                    VitrumToggle {
                                        icon: "󰈉"
                                        accentColor: Theme.secondary
                                        title: I18n.t("notifPrivacyLabel")
                                        subtitle: I18n.t("notifPrivacySub")
                                        checked: ShellState.notifPrivacy
                                        onToggled: ShellState.setSetting("notifPrivacy", !ShellState.notifPrivacy)
                                    }

                                    VitrumToggle {
                                        icon: "󰕾"
                                        title: I18n.t("notifSoundLabel")
                                        subtitle: I18n.t("notifSoundSub")
                                        checked: ShellState.notifSound
                                        onToggled: ShellState.setSetting("notifSound", !ShellState.notifSound)
                                    }
                                }

                                // Muted Applications Filter
                                SettingsCard {
                                    title: I18n.t("notifCardMuted")
                                    icon: "󰂛"
                                    accentColor: Theme.secondary

                                    RowLayout {
                                        Layout.fillWidth: true
                                        spacing: 8

                                        Rectangle {
                                            Layout.fillWidth: true
                                            implicitHeight: 36
                                            radius: Theme.rPill
                                            color: Theme.tonalMid
                                            border.width: muteAppIn.activeFocus ? 1.5 : 0
                                            border.color: Theme.primary

                                            TextInput {
                                                id: muteAppIn
                                                anchors.fill: parent
                                                anchors.leftMargin: 14; anchors.rightMargin: 14
                                                verticalAlignment: TextInput.AlignVCenter
                                                font.family: Theme.fontUi; font.pixelSize: 12; color: Theme.fgSurface
                                                clip: true
                                                text: win.notifMuteAppDraft
                                                onTextChanged: win.notifMuteAppDraft = text
                                                Keys.onReturnPressed: {
                                                    ShellState.toggleNotifMutedApp(win.notifMuteAppDraft);
                                                    win.notifMuteAppDraft = ""; text = "";
                                                }
                                                Text {
                                                    anchors.verticalCenter: parent.verticalCenter
                                                    text: I18n.t("notifMutedPh")
                                                    font: parent.font; color: Theme.fgSurfaceVariant; opacity: 0.60
                                                    visible: parent.text.length === 0
                                                }
                                            }
                                        }

                                        Rectangle {
                                            implicitWidth: addMuteTxt.implicitWidth + 24; implicitHeight: 36; radius: Theme.rPill
                                            color: Theme.primary
                                            Text { id: addMuteTxt; anchors.centerIn: parent; text: I18n.t("notifMuteAdd"); font.family: Theme.fontUi; font.pixelSize: 12; font.weight: Font.Bold; color: Theme.contrastInk(Theme.primary) }
                                            MouseArea {
                                                anchors.fill: parent; cursorShape: Qt.PointingHandCursor
                                                onClicked: {
                                                    ShellState.toggleNotifMutedApp(win.notifMuteAppDraft);
                                                    win.notifMuteAppDraft = ""; muteAppIn.text = "";
                                                }
                                            }
                                        }
                                    }

                                    Text {
                                        visible: ShellState.notifMutedApps.length === 0
                                        text: I18n.t("notifMutedEmpty")
                                        font.family: Theme.fontUi; font.pixelSize: 12; color: Theme.fgSurfaceVariant; opacity: 0.72
                                    }

                                    Flow {
                                        visible: ShellState.notifMutedApps.length > 0
                                        Layout.fillWidth: true
                                        spacing: 8
                                        Repeater {
                                            model: ShellState.notifMutedApps
                                            Rectangle {
                                                id: mChip
                                                required property string modelData
                                                implicitWidth: mChipRow.implicitWidth + 20
                                                implicitHeight: 30
                                                radius: Theme.rPill
                                                color: Theme.primaryContainer
                                                RowLayout {
                                                    id: mChipRow
                                                    anchors.centerIn: parent
                                                    spacing: 6
                                                    Text { text: mChip.modelData; font.family: Theme.fontUi; font.pixelSize: 11; font.weight: Font.DemiBold; color: Theme.fgPrimaryContainer }
                                                    Text { text: "󰅖"; font.family: Theme.fontIcon; font.pixelSize: 11; color: Theme.fgPrimaryContainer }
                                                }
                                                MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: ShellState.toggleNotifMutedApp(mChip.modelData) }
                                            }
                                        }
                                    }
                                }
                            }

                            // ==================================================
                            // TAB 13: GRAPHICAL KEYBIND EDITOR (Hyprland Lua)
                            // ==================================================
                            ColumnLayout {
                                visible: ShellState.settingsTab === 13
                                Layout.fillWidth: true
                                spacing: Theme.gapMd

                                SettingsCard {
                                    title: I18n.t("kbCardAdd")
                                    subtitle: I18n.t("kbCardAddSub")
                                    icon: "󰌌"
                                    accentColor: Theme.primary

                                    // Modifier chips + Key input
                                    RowLayout {
                                        Layout.fillWidth: true
                                        spacing: 6

                                        Repeater {
                                            model: [
                                                { id: "SUPER", on: win.kbModSuper },
                                                { id: "SHIFT", on: win.kbModShift },
                                                { id: "CTRL",  on: win.kbModCtrl  },
                                                { id: "ALT",   on: win.kbModAlt   }
                                            ]
                                            Rectangle {
                                                id: modChip
                                                required property var modelData
                                                implicitWidth: modLbl.implicitWidth + 20
                                                implicitHeight: 34
                                                radius: Theme.rPill
                                                color: modelData.on ? Theme.primary : Theme.tonalMid
                                                Text {
                                                    id: modLbl
                                                    anchors.centerIn: parent
                                                    text: modChip.modelData.id
                                                    font.family: Theme.fontMono; font.pixelSize: 10; font.bold: true
                                                    color: modChip.modelData.on ? Theme.contrastInk(Theme.primary) : Theme.fgSurface
                                                }
                                                MouseArea {
                                                    anchors.fill: parent; cursorShape: Qt.PointingHandCursor
                                                    onClicked: {
                                                        if (modChip.modelData.id === "SUPER") win.kbModSuper = !win.kbModSuper;
                                                        else if (modChip.modelData.id === "SHIFT") win.kbModShift = !win.kbModShift;
                                                        else if (modChip.modelData.id === "CTRL") win.kbModCtrl = !win.kbModCtrl;
                                                        else if (modChip.modelData.id === "ALT") win.kbModAlt = !win.kbModAlt;
                                                    }
                                                }
                                            }
                                        }

                                        Rectangle {
                                            Layout.fillWidth: true
                                            implicitHeight: 34
                                            radius: Theme.rPill
                                            color: Theme.tonalMid
                                            border.width: kbKeyIn.activeFocus ? 1.5 : 0
                                            border.color: Theme.primary
                                            TextInput {
                                                id: kbKeyIn
                                                anchors.fill: parent
                                                anchors.leftMargin: 12; anchors.rightMargin: 12
                                                verticalAlignment: TextInput.AlignVCenter
                                                font.family: Theme.fontMono; font.pixelSize: 12; color: Theme.fgSurface
                                                clip: true
                                                text: win.kbKeyDraft
                                                onTextChanged: win.kbKeyDraft = text
                                                Text {
                                                    anchors.verticalCenter: parent.verticalCenter
                                                    text: I18n.t("kbKeyPh")
                                                    font: parent.font; color: Theme.fgSurfaceVariant; opacity: 0.60
                                                    visible: parent.text.length === 0
                                                }
                                            }
                                        }
                                    }

                                    // Action Type + Command + Description + Add Button
                                    RowLayout {
                                        Layout.fillWidth: true
                                        spacing: 8

                                        SegmentedControl {
                                            Layout.fillWidth: false
                                            implicitWidth: 168
                                            compact: true
                                            model: [
                                                { id: "exec",     label: "Exec" },
                                                { id: "dispatch", label: "Dispatch" }
                                            ]
                                            currentValue: win.kbActionTypeDraft
                                            onSelected: id => win.kbActionTypeDraft = id
                                        }

                                        Rectangle {
                                            Layout.fillWidth: true
                                            implicitHeight: 36
                                            radius: Theme.rPill
                                            color: Theme.tonalMid
                                            border.width: kbCmdIn.activeFocus ? 1.5 : 0
                                            border.color: Theme.primary
                                            TextInput {
                                                id: kbCmdIn
                                                anchors.fill: parent
                                                anchors.leftMargin: 14; anchors.rightMargin: 14
                                                verticalAlignment: TextInput.AlignVCenter
                                                font.family: Theme.fontMono; font.pixelSize: 12; color: Theme.fgSurface
                                                clip: true
                                                text: win.kbCmdDraft
                                                onTextChanged: win.kbCmdDraft = text
                                                Text {
                                                    anchors.verticalCenter: parent.verticalCenter
                                                    text: I18n.t("kbCmdPh")
                                                    font: parent.font; color: Theme.fgSurfaceVariant; opacity: 0.60
                                                    visible: parent.text.length === 0
                                                }
                                            }
                                        }
                                    }

                                    RowLayout {
                                        Layout.fillWidth: true
                                        spacing: 8

                                        Rectangle {
                                            Layout.fillWidth: true
                                            implicitHeight: 36
                                            radius: Theme.rPill
                                            color: Theme.tonalMid
                                            TextInput {
                                                id: kbDescIn
                                                anchors.fill: parent
                                                anchors.leftMargin: 14; anchors.rightMargin: 14
                                                verticalAlignment: TextInput.AlignVCenter
                                                font.family: Theme.fontUi; font.pixelSize: 12; color: Theme.fgSurface
                                                clip: true
                                                text: win.kbDescDraft
                                                onTextChanged: win.kbDescDraft = text
                                                Text {
                                                    anchors.verticalCenter: parent.verticalCenter
                                                    text: I18n.t("kbDescPh")
                                                    font: parent.font; color: Theme.fgSurfaceVariant; opacity: 0.60
                                                    visible: parent.text.length === 0
                                                }
                                            }
                                        }

                                        Rectangle {
                                            implicitWidth: addKbTxt.implicitWidth + 28; implicitHeight: 36; radius: Theme.rPill
                                            color: Theme.primary
                                            Text { id: addKbTxt; anchors.centerIn: parent; text: "+ " + I18n.t("kbAddBtn"); font.family: Theme.fontUi; font.pixelSize: 12; font.weight: Font.Bold; color: Theme.contrastInk(Theme.primary) }
                                            MouseArea {
                                                anchors.fill: parent; cursorShape: Qt.PointingHandCursor
                                                onClicked: {
                                                    const ms = [];
                                                    if (win.kbModSuper) ms.push("SUPER");
                                                    if (win.kbModShift) ms.push("SHIFT");
                                                    if (win.kbModCtrl) ms.push("CTRL");
                                                    if (win.kbModAlt) ms.push("ALT");
                                                    if (ShellState.addUserKeybind(ms.join("+"), win.kbKeyDraft, win.kbActionTypeDraft, win.kbCmdDraft, win.kbDescDraft)) {
                                                        win.kbKeyDraft = ""; kbKeyIn.text = "";
                                                        win.kbCmdDraft = ""; kbCmdIn.text = "";
                                                        win.kbDescDraft = ""; kbDescIn.text = "";
                                                    }
                                                }
                                            }
                                        }
                                    }
                                }

                                // Custom Keybinds List
                                Text {
                                    text: I18n.t("kbCustomHeader")
                                    font.family: Theme.fontMono; font.pixelSize: 10; font.bold: true; font.letterSpacing: 1.3
                                    color: Theme.fgSurfaceVariant; opacity: 0.72; Layout.leftMargin: 4
                                }

                                SettingsCard {
                                    Text {
                                        visible: ShellState.userKeybinds.length === 0
                                        text: I18n.t("kbCustomEmpty")
                                        font.family: Theme.fontUi; font.pixelSize: 12; color: Theme.fgSurfaceVariant; opacity: 0.72
                                    }

                                    Repeater {
                                        model: ShellState.userKeybinds
                                        Rectangle {
                                            id: kbItem
                                            required property var modelData
                                            Layout.fillWidth: true
                                            implicitHeight: 46
                                            radius: Theme.rMd
                                            color: Theme.tonalMid
                                            opacity: modelData.enabled ? 1.0 : 0.55

                                            RowLayout {
                                                anchors.fill: parent
                                                anchors.leftMargin: 12; anchors.rightMargin: 10
                                                spacing: 10

                                                Rectangle {
                                                    implicitWidth: kbComboTxt.implicitWidth + 16; implicitHeight: 26; radius: Theme.rSm
                                                    color: Theme.primaryContainer
                                                    Text {
                                                        id: kbComboTxt
                                                        anchors.centerIn: parent
                                                        text: (kbItem.modelData.mods ? (kbItem.modelData.mods + " + ") : "") + kbItem.modelData.key
                                                        font.family: Theme.fontMono; font.pixelSize: 10; font.bold: true; color: Theme.fgPrimaryContainer
                                                    }
                                                }

                                                ColumnLayout {
                                                    Layout.fillWidth: true
                                                    spacing: 1
                                                    Text { text: kbItem.modelData.desc || kbItem.modelData.command; font.family: Theme.fontUi; font.pixelSize: 12; font.weight: Font.DemiBold; color: Theme.fgSurface; elide: Text.ElideRight; Layout.fillWidth: true }
                                                    Text { text: kbItem.modelData.actionType + ": " + kbItem.modelData.command; font.family: Theme.fontMono; font.pixelSize: 9; color: Theme.fgSurfaceVariant; opacity: 0.76; elide: Text.ElideRight; Layout.fillWidth: true }
                                                }

                                                Rectangle {
                                                    implicitWidth: 44; implicitHeight: 26; radius: Theme.rPill
                                                    color: kbItem.modelData.enabled ? Theme.primary : Theme.tonalHigh
                                                    Text { anchors.centerIn: parent; text: kbItem.modelData.enabled ? "ON" : "OFF"; font.family: Theme.fontMono; font.pixelSize: 9; font.bold: true; color: kbItem.modelData.enabled ? Theme.contrastInk(Theme.primary) : Theme.fgSurfaceVariant }
                                                    MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: ShellState.toggleUserKeybind(kbItem.modelData.id) }
                                                }

                                                Rectangle {
                                                    implicitWidth: 28; implicitHeight: 28; radius: 14
                                                    color: kbDelM.containsMouse ? Qt.rgba(Theme.errorColor.r, Theme.errorColor.g, Theme.errorColor.b, 0.22) : "transparent"
                                                    Text { anchors.centerIn: parent; text: "󰆴"; font.family: Theme.fontIcon; font.pixelSize: 13; color: kbDelM.containsMouse ? Theme.errorColor : Theme.fgSurfaceVariant }
                                                    MouseArea { id: kbDelM; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: ShellState.deleteUserKeybind(kbItem.modelData.id) }
                                                }
                                            }
                                        }
                                    }
                                }

                                // Built-in Kova Shortcuts Quick Reference
                                Text {
                                    text: I18n.t("kbBuiltinHeader")
                                    font.family: Theme.fontMono; font.pixelSize: 10; font.bold: true; font.letterSpacing: 1.3
                                    color: Theme.fgSurfaceVariant; opacity: 0.72; Layout.leftMargin: 4
                                }

                                SettingsCard {
                                    Repeater {
                                        model: [
                                            { k: "SUPER + R",       d: I18n.t("kbLauncher") },
                                            { k: "SUPER + Space",   d: I18n.t("kbControl") },
                                            { k: "SUPER + A",       d: I18n.t("kbIsland") },
                                            { k: "SUPER + W",       d: I18n.t("kbWall") },
                                            { k: "SUPER + ALT + W", d: I18n.t("kbDesktopEdit") },
                                            { k: "SUPER + ,",       d: I18n.t("kbSettings") },
                                            { k: "SUPER + X",       d: I18n.t("kbPrismWheel") },
                                            { k: "SUPER + Z",       d: I18n.t("kbOpticalLoupe") },
                                            { k: "SUPER + Tab",     d: I18n.t("kbOverview") },
                                            { k: "SUPER + F1",      d: I18n.t("kbGame") },
                                            { k: "SUPER + F2",      d: I18n.t("kbGlass") },
                                            { k: "SUPER + F3",      d: I18n.t("kbAppOpaque") },
                                            { k: "SUPER + /",       d: I18n.t("kbSheet") }
                                        ]
                                        RowLayout {
                                            required property var modelData
                                            Layout.fillWidth: true
                                            spacing: 10
                                            Rectangle {
                                                implicitWidth: 122; implicitHeight: 24; radius: Theme.rSm; color: Theme.tonalMid
                                                Text { anchors.centerIn: parent; text: parent.parent.modelData.k; font.family: Theme.fontMono; font.pixelSize: 10; font.bold: true; color: Theme.primary }
                                            }
                                            Text { text: modelData.d; font.family: Theme.fontUi; font.pixelSize: 12; color: Theme.fgSurface; Layout.fillWidth: true; elide: Text.ElideRight }
                                        }
                                    }
                                }
                            }

                            // ==================================================
                            // TAB 14: LOCKSCREEN STUDIO
                            // ==================================================
                            ColumnLayout {
                                visible: ShellState.settingsTab === 14
                                Layout.fillWidth: true
                                spacing: Theme.gapMd

                                SettingsCard {
                                    title: I18n.t("lockCardLook")
                                    icon: "󰌾"
                                    accentColor: Theme.primary

                                    headerExtra: Rectangle {
                                        implicitWidth: lockPrevRow.implicitWidth + 22; implicitHeight: 28; radius: Theme.rPill
                                        color: Theme.primary
                                        RowLayout {
                                            id: lockPrevRow
                                            anchors.centerIn: parent
                                            spacing: 5
                                            Text { text: "󰌾"; font.family: Theme.fontIcon; font.pixelSize: 12; color: Theme.contrastInk(Theme.primary) }
                                            Text { text: I18n.t("lockPreviewBtn"); font.family: Theme.fontUi; font.pixelSize: 11; font.weight: Font.Bold; color: Theme.contrastInk(Theme.primary) }
                                        }
                                        MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: ShellState.lockScreen() }
                                    }

                                    // True 16:9 Live Lockscreen composition preview (mirrors both Depth Mode & Classic Mode 1:1)
                                    Rectangle {
                                        Layout.fillWidth: true
                                        implicitHeight: ShellState.lockDepthEnabled ? 236 : 196
                                        radius: Theme.rMd
                                        color: Qt.rgba(Theme.surface.r, Theme.surface.g, Theme.surface.b, 0.72)
                                        clip: true
                                        Behavior on implicitHeight { NumberAnimation { duration: ShellState.animMs(180); easing.type: Easing.OutCubic } }

                                        // True 16:9 miniature monitor stage so Depth clock Y/size match 1920x1080 1:1
                                        Rectangle {
                                            id: lockPrevStage
                                            anchors.centerIn: parent
                                            height: Math.max(120, parent.height - 16)
                                            width: Math.min(parent.width - 16, Math.round(height * 16.0 / 9.0))
                                            radius: 10
                                            color: Theme.tonalMid
                                            border.width: 1
                                            border.color: Qt.rgba(Theme.fgSurface.r, Theme.fgSurface.g, Theme.fgSurface.b, 0.14)
                                            clip: true

                                            readonly property bool depthMaskMatches: ShellState.lockDepthEnabled
                                                && ShellState.lockDepthMaskPath.length > 0
                                                && ShellState.lockDepthMaskWallpaper === ShellState.currentWallpaper
                                            readonly property bool depthReady: depthMaskMatches && lockPrevFgImg.status === Image.Ready
                                            readonly property real scale1080: height / 1080.0

                                            // Layer 0: Base Wallpaper
                                            Image {
                                                id: lockPrevBgImg
                                                z: 0
                                                anchors.fill: parent
                                                source: ShellState.currentWallpaper ? ("file://" + encodeURI(ShellState.currentWallpaper)) : ""
                                                fillMode: Image.PreserveAspectCrop
                                                asynchronous: true
                                                cache: false
                                                sourceSize.width: 640
                                                sourceSize.height: 360
                                                visible: lockPrevStage.depthReady || ShellState.lockBlurStrength <= 0.02
                                                layer.enabled: !lockPrevStage.depthReady && ShellState.lockBlurStrength > 0.02
                                                layer.smooth: true
                                            }

                                            MultiEffect {
                                                z: 0
                                                anchors.fill: parent
                                                source: lockPrevBgImg
                                                visible: !lockPrevStage.depthReady && ShellState.lockBlurStrength > 0.02 && lockPrevBgImg.status === Image.Ready
                                                autoPaddingEnabled: false
                                                blurEnabled: true
                                                blur: Math.max(0.0, Math.min(1.0, ShellState.lockBlurStrength))
                                                blurMax: 24
                                            }

                                            // Layer 0.5 (Depth): Sky-only top contrast veil
                                            Rectangle {
                                                z: 0.5
                                                visible: lockPrevStage.depthReady
                                                anchors.fill: parent
                                                gradient: Gradient {
                                                    GradientStop { position: 0.00; color: Qt.rgba(Theme.surface.r, Theme.surface.g, Theme.surface.b, 0.44) }
                                                    GradientStop { position: 0.48; color: Qt.rgba(Theme.surface.r, Theme.surface.g, Theme.surface.b, 0.12) }
                                                    GradientStop { position: 0.72; color: "transparent" }
                                                    GradientStop { position: 1.00; color: Qt.rgba(Theme.surface.r, Theme.surface.g, Theme.surface.b, 0.36) }
                                                }
                                            }

                                            // Layer 1 (Depth): Scaled Giant Depth Clock (sits BEHIND lockPrevFgImg!)
                                            ColumnLayout {
                                                id: lpDepthClock
                                                z: 1
                                                visible: lockPrevStage.depthReady
                                                readonly property int dPx: Math.max(18, Math.round((ShellState.lockDepthClockSize || 196) * lockPrevStage.scale1080))
                                                readonly property color hrCol: Qt.tint("#ffffff", Qt.rgba(Theme.primary.r, Theme.primary.g, Theme.primary.b, 0.36))
                                                anchors.horizontalCenter: parent.horizontalCenter
                                                y: Math.max(4, Math.round(parent.height * Math.max(0.04, Math.min(0.42, ShellState.lockDepthClockY || 0.14))))
                                                spacing: 1

                                                Text {
                                                    Layout.alignment: Qt.AlignHCenter
                                                    text: {
                                                        const f = ShellState.lockDateFormat || "full";
                                                        let ds = "Mon, 28 Dec";
                                                        if (f === "iso") ds = "2026-12-28";
                                                        else if (f === "numeric") ds = "28/12/2026";
                                                        else if (f === "short") ds = "28 Dec 2026";
                                                        return ShellState.lockShowWeather ? (ds + "  ·  " + WeatherService.tempC + "°C") : ds;
                                                    }
                                                    font.family: Theme.fontUi
                                                    font.pixelSize: 8
                                                    font.weight: Font.Medium
                                                    color: Qt.rgba(1.0, 1.0, 1.0, 0.92)
                                                }

                                                RowLayout {
                                                    visible: ShellState.lockClockStyle === "horizontal"
                                                    Layout.alignment: Qt.AlignHCenter
                                                    spacing: Math.max(4, Math.round(lpDepthClock.dPx * 0.14))
                                                    Text { text: "22"; font.family: Theme.fontUi; font.pixelSize: lpDepthClock.dPx; font.weight: Font.Medium; color: lpDepthClock.hrCol }
                                                    Text { text: "20"; font.family: Theme.fontUi; font.pixelSize: lpDepthClock.dPx; font.weight: Font.Medium; color: Qt.rgba(1, 1, 1, 0.95) }
                                                }

                                                RowLayout {
                                                    visible: ShellState.lockClockStyle === "minimal"
                                                    Layout.alignment: Qt.AlignHCenter
                                                    spacing: 1
                                                    Text { text: "22"; font.family: Theme.fontMono; font.pixelSize: Math.round(lpDepthClock.dPx * 0.78); font.weight: Font.Medium; color: lpDepthClock.hrCol }
                                                    Text { text: ":"; font.family: Theme.fontMono; font.pixelSize: Math.round(lpDepthClock.dPx * 0.68); color: Theme.primary }
                                                    Text { text: "20"; font.family: Theme.fontMono; font.pixelSize: Math.round(lpDepthClock.dPx * 0.78); font.weight: Font.Light; color: Qt.rgba(1, 1, 1, 0.95) }
                                                }

                                                ColumnLayout {
                                                    visible: ShellState.lockClockStyle === "stacked"
                                                    Layout.alignment: Qt.AlignHCenter
                                                    spacing: -Math.round(lpDepthClock.dPx * 0.24)
                                                    Text { Layout.alignment: Qt.AlignHCenter; text: "22"; font.family: Theme.fontUi; font.pixelSize: Math.round(lpDepthClock.dPx * 0.88); font.weight: Font.Black; color: lpDepthClock.hrCol }
                                                    Text { Layout.alignment: Qt.AlignHCenter; text: "20"; font.family: Theme.fontUi; font.pixelSize: Math.round(lpDepthClock.dPx * 0.88); font.weight: Font.Black; color: Qt.rgba(1, 1, 1, 0.95) }
                                                }
                                            }

                                            // Layer 2 (Depth): Live Pre-computed Foreground Cutout PNG!
                                            Image {
                                                id: lockPrevFgImg
                                                z: 2
                                                visible: lockPrevStage.depthMaskMatches
                                                anchors.fill: parent
                                                source: lockPrevStage.depthMaskMatches
                                                    ? ("file://" + encodeURI(ShellState.lockDepthMaskPath) + "?rev=" + ShellState.lockDepthRevision)
                                                    : ""
                                                fillMode: Image.PreserveAspectCrop
                                                asynchronous: true
                                                cache: false
                                                smooth: true
                                                sourceSize.width: 640
                                                sourceSize.height: 360
                                            }

                                            // Depth Mode mini bottom overlays (Media left, Auth capsule center, Power right)
                                            Rectangle {
                                                z: 3
                                                visible: lockPrevStage.depthReady && ShellState.lockShowMedia
                                                anchors.left: parent.left; anchors.bottom: parent.bottom; anchors.margins: 8
                                                width: 66; height: 18; radius: 6
                                                color: Theme.panelBg
                                                RowLayout {
                                                    anchors.centerIn: parent; spacing: 4
                                                    Text { text: "󰝚"; font.family: Theme.fontIcon; font.pixelSize: 9; color: Theme.primary }
                                                    Rectangle { implicitWidth: 26; implicitHeight: 3; radius: 2; color: Theme.fgSurface; opacity: 0.7 }
                                                }
                                            }

                                            Rectangle {
                                                z: 3
                                                visible: lockPrevStage.depthReady
                                                anchors.horizontalCenter: parent.horizontalCenter; anchors.bottom: parent.bottom; anchors.bottomMargin: 8
                                                implicitWidth: lpDepthPillRow.implicitWidth + 12; implicitHeight: 18; radius: 9
                                                color: Theme.panelBg
                                                border.width: 1; border.color: Qt.rgba(Theme.fgSurface.r, Theme.fgSurface.g, Theme.fgSurface.b, 0.16)
                                                RowLayout {
                                                    id: lpDepthPillRow
                                                    anchors.centerIn: parent; spacing: 5
                                                    Rectangle { visible: ShellState.lockShowAvatar; implicitWidth: 10; implicitHeight: 10; radius: 5; color: Theme.primaryContainer }
                                                    Text { text: "●●●●●●"; font.family: Theme.fontUi; font.pixelSize: 6; color: Theme.fgSurfaceVariant }
                                                    Rectangle { implicitWidth: 10; implicitHeight: 10; radius: 5; color: Theme.primary }
                                                }
                                            }

                                            RowLayout {
                                                z: 3
                                                visible: lockPrevStage.depthReady
                                                anchors.right: parent.right; anchors.bottom: parent.bottom; anchors.margins: 8
                                                spacing: 3
                                                Rectangle { implicitWidth: 10; implicitHeight: 10; radius: 5; color: Theme.panelBg }
                                                Rectangle { implicitWidth: 10; implicitHeight: 10; radius: 5; color: Theme.panelBg }
                                                Rectangle { implicitWidth: 10; implicitHeight: 10; radius: 5; color: Theme.panelBg }
                                            }

                                            // Classic Mode dim scrim & centered preview column
                                            Rectangle {
                                                z: 3
                                                visible: !lockPrevStage.depthReady
                                                anchors.fill: parent
                                                color: Qt.rgba(Theme.surface.r, Theme.surface.g, Theme.surface.b, Math.max(0.18, Math.min(0.84, ShellState.lockDimAmount + 0.08)))
                                            }

                                            ColumnLayout {
                                                z: 4
                                                visible: !lockPrevStage.depthReady
                                                readonly property real sc: Math.max(0.65, Math.min(1.45, (ShellState.lockClockSize || 96) / 96.0))
                                                anchors.horizontalCenter: parent.horizontalCenter
                                                y: ShellState.lockClockPosition === "top"
                                                    ? 10
                                                    : (ShellState.lockClockPosition === "bottom"
                                                        ? Math.max(10, parent.height - height - 10)
                                                        : Math.max(10, Math.round((parent.height - height) / 2)))
                                                spacing: 5

                                                // Date + Weather + Battery mini pill
                                                Rectangle {
                                                    Layout.alignment: Qt.AlignHCenter
                                                    implicitWidth: lpMeta.implicitWidth + 16
                                                    implicitHeight: 20
                                                    radius: 10
                                                    color: Theme.panelBg
                                                    RowLayout {
                                                        id: lpMeta
                                                        anchors.centerIn: parent
                                                        spacing: 6
                                                        Text {
                                                            text: {
                                                                const f = ShellState.lockDateFormat || "full";
                                                                if (f === "iso") return "2026-12-28";
                                                                if (f === "numeric") return "28/12/2026";
                                                                if (f === "short") return "28 Dec 2026";
                                                                return "Mon, 28 Dec";
                                                            }
                                                            font.family: Theme.fontUi; font.pixelSize: 9; color: Theme.fgSurface
                                                        }
                                                        Text { visible: ShellState.lockShowWeather; text: "· " + WeatherService.tempC + "°C"; font.family: Theme.fontMono; font.pixelSize: 9; color: Theme.tertiary }
                                                        Text { visible: ShellState.lockShowBattery; text: "· 󰁹 " + PowerService.batteryPercent + "%"; font.family: Theme.fontMono; font.pixelSize: 9; color: Theme.primary; opacity: PowerService.hasBattery ? 1.0 : 0.55 }
                                                    }
                                                }

                                                // Mini Clock Preview
                                                Text {
                                                    visible: ShellState.lockClockStyle !== "stacked"
                                                    Layout.alignment: Qt.AlignHCenter
                                                    text: "12:48"
                                                    font.family: ShellState.lockClockStyle === "minimal" ? Theme.fontMono : Theme.fontUi
                                                    font.pixelSize: Math.round((ShellState.lockClockStyle === "minimal" ? 26 : 34) * parent.sc)
                                                    font.weight: ShellState.lockClockStyle === "minimal" ? Font.Medium : Font.Bold
                                                    color: Theme.fgSurface
                                                }
                                                ColumnLayout {
                                                    visible: ShellState.lockClockStyle === "stacked"
                                                    Layout.alignment: Qt.AlignHCenter
                                                    spacing: -8
                                                    Text { Layout.alignment: Qt.AlignHCenter; text: "12"; font.family: Theme.fontUi; font.pixelSize: Math.round(30 * parent.parent.sc); font.weight: Font.Black; color: Theme.fgSurface }
                                                    Text { Layout.alignment: Qt.AlignHCenter; text: "48"; font.family: Theme.fontUi; font.pixelSize: Math.round(30 * parent.parent.sc); font.weight: Font.Black; color: Theme.primary }
                                                }

                                                // Mini Media + Avatar + Password indicator
                                                RowLayout {
                                                    Layout.alignment: Qt.AlignHCenter
                                                    spacing: 6
                                                    Rectangle {
                                                        visible: ShellState.lockShowAvatar
                                                        implicitWidth: 20; implicitHeight: 20; radius: 10; color: Theme.primaryContainer
                                                        Text { anchors.centerIn: parent; text: ShellState.distroIcon; font.family: Theme.fontIcon; font.pixelSize: 11; color: Theme.fgPrimaryContainer }
                                                    }
                                                    Rectangle {
                                                        implicitWidth: 96; implicitHeight: 20; radius: 10; color: Theme.panelBg
                                                        Text { anchors.centerIn: parent; text: "●●●●●●●●"; font.family: Theme.fontUi; font.pixelSize: 8; color: Theme.fgSurfaceVariant }
                                                    }
                                                    Rectangle {
                                                        visible: ShellState.lockShowMedia
                                                        implicitWidth: 20; implicitHeight: 20; radius: 10; color: Theme.panelBg
                                                        Text { anchors.centerIn: parent; text: "󰝚"; font.family: Theme.fontIcon; font.pixelSize: 11; color: Theme.primary }
                                                    }
                                                }
                                            }

                                            // Generating foreground cutout overlay pill
                                            Rectangle {
                                                z: 6
                                                visible: ShellState.lockDepthGenerating
                                                anchors.centerIn: parent
                                                implicitWidth: lpGenRow.implicitWidth + 20
                                                implicitHeight: 28
                                                radius: 14
                                                color: Theme.panelBg
                                                border.width: 1
                                                border.color: Theme.primary
                                                RowLayout {
                                                    id: lpGenRow
                                                    anchors.centerIn: parent
                                                    spacing: 6
                                                    Text { text: "󰑐"; font.family: Theme.fontIcon; font.pixelSize: 12; color: Theme.primary }
                                                    Text { text: I18n.t("lockDepthGenerating"); font.family: Theme.fontUi; font.pixelSize: 11; font.weight: Font.DemiBold; color: Theme.fgSurface }
                                                }
                                            }
                                        }
                                    }

                                    // Depth Effect (iOS / DarkShadowShell Clock-Behind-Wallpaper) Toggle + Controls
                                    VitrumToggle {
                                        icon: "󰋫"
                                        accentColor: Theme.primary
                                        title: I18n.t("lockDepthTitle")
                                        subtitle: I18n.t("lockDepthSub")
                                        checked: ShellState.lockDepthEnabled
                                        onToggled: ShellState.setSetting("lockDepthEnabled", !ShellState.lockDepthEnabled)
                                    }

                                    Rectangle {
                                        visible: ShellState.lockDepthEnabled
                                        Layout.fillWidth: true
                                        implicitHeight: depthCtrlCol.implicitHeight + 24
                                        radius: Theme.rMd
                                        color: Theme.tonalLow
                                        border.width: 1
                                        border.color: Qt.rgba(Theme.primary.r, Theme.primary.g, Theme.primary.b, 0.24)

                                        ColumnLayout {
                                            id: depthCtrlCol
                                            anchors.left: parent.left
                                            anchors.right: parent.right
                                            anchors.top: parent.top
                                            anchors.margins: 12
                                            spacing: 10

                                            // Engine Status + Regenerate Row
                                            RowLayout {
                                                Layout.fillWidth: true
                                                spacing: 8

                                                Rectangle {
                                                    implicitWidth: depthStRow.implicitWidth + 16
                                                    implicitHeight: 26
                                                    radius: Theme.rPill
                                                    color: ShellState.lockDepthGenerating ? Theme.secondaryContainer : Theme.primaryContainer
                                                    RowLayout {
                                                        id: depthStRow
                                                        anchors.centerIn: parent
                                                        spacing: 6
                                                        Text {
                                                            text: ShellState.lockDepthGenerating ? "󰑐" : "●"
                                                            font.family: Theme.fontIcon
                                                            font.pixelSize: 10
                                                            color: ShellState.lockDepthGenerating ? Theme.fgSecondaryContainer : Theme.fgPrimaryContainer
                                                        }
                                                        Text {
                                                            text: ShellState.lockDepthGenerating
                                                                ? I18n.t("lockDepthGenerating")
                                                                : ((ShellState.lockDepthEngineUsed || "horizon").toUpperCase() + "  ·  " + I18n.t("lockDepthReady"))
                                                            font.family: Theme.fontMono
                                                            font.pixelSize: 10
                                                            font.bold: true
                                                            color: ShellState.lockDepthGenerating ? Theme.fgSecondaryContainer : Theme.fgPrimaryContainer
                                                        }
                                                    }
                                                }

                                                Item { Layout.fillWidth: true }

                                                Rectangle {
                                                    implicitWidth: regenRow.implicitWidth + 18
                                                    implicitHeight: 28
                                                    radius: Theme.rPill
                                                    color: regenM.containsMouse ? Theme.tonalHigh : Theme.tonalMid
                                                    opacity: ShellState.lockDepthGenerating ? 0.55 : 1.0
                                                    RowLayout {
                                                        id: regenRow
                                                        anchors.centerIn: parent
                                                        spacing: 5
                                                        Text { text: "󰑐"; font.family: Theme.fontIcon; font.pixelSize: 12; color: Theme.primary }
                                                        Text { text: I18n.t("lockDepthRegen"); font.family: Theme.fontUi; font.pixelSize: 11; font.weight: Font.Medium; color: Theme.fgSurface }
                                                    }
                                                    MouseArea {
                                                        id: regenM
                                                        anchors.fill: parent
                                                        hoverEnabled: true
                                                        enabled: !ShellState.lockDepthGenerating
                                                        cursorShape: Qt.PointingHandCursor
                                                        onClicked: ShellState.requestDepthMask(true)
                                                    }
                                                }
                                            }

                                            // Optional Engine Selector (only shown when rembg AI is installed)
                                            ColumnLayout {
                                                visible: ShellState.lockDepthHasRembg
                                                Layout.fillWidth: true
                                                spacing: 5
                                                Text { text: I18n.t("lockDepthEngineLbl"); font.family: Theme.fontUi; font.pixelSize: 11; font.weight: Font.Medium; color: Theme.fgSurfaceVariant }
                                                SegmentedControl {
                                                    compact: true
                                                    model: [
                                                        { id: "auto",    label: "Auto" },
                                                        { id: "horizon", label: "Horizon (Fast)" },
                                                        { id: "rembg",   label: "rembg (AI)" }
                                                    ]
                                                    currentValue: ShellState.lockDepthEngine
                                                    onSelected: id => ShellState.setSetting("lockDepthEngine", id)
                                                }
                                            }

                                            SettingSlider {
                                                Layout.fillWidth: true
                                                icon: "󰁝"
                                                label: I18n.t("lockDepthClockYLbl")
                                                from: 0.04; to: 0.42; step: 0.01; isPercent: true
                                                value: ShellState.lockDepthClockY
                                                onChangedValue: v => ShellState.setSetting("lockDepthClockY", v)
                                            }

                                            SettingSlider {
                                                Layout.fillWidth: true
                                                icon: "󰥔"
                                                label: I18n.t("lockDepthClockSizeLbl")
                                                from: 110; to: 260; step: 4; suffix: " px"
                                                value: ShellState.lockDepthClockSize
                                                onChangedValue: v => ShellState.setSetting("lockDepthClockSize", Math.round(v))
                                            }

                                            SettingSlider {
                                                Layout.fillWidth: true
                                                icon: "󰗜"
                                                label: I18n.t("lockDepthSensLbl")
                                                from: 0.20; to: 0.85; step: 0.05; isPercent: true
                                                value: ShellState.lockDepthSensitivity
                                                onChangedValue: v => ShellState.setSetting("lockDepthSensitivity", v)
                                            }

                                            Text {
                                                Layout.fillWidth: true
                                                text: I18n.t("lockDepthHint")
                                                font.family: Theme.fontMono
                                                font.pixelSize: 9
                                                color: Theme.fgSurfaceVariant
                                                opacity: 0.74
                                                wrapMode: Text.Wrap
                                            }
                                        }
                                    }

                                    ColumnLayout {
                                        Layout.fillWidth: true
                                        spacing: 5
                                        Text { text: I18n.t("lockClockStyleLbl"); font.family: Theme.fontUi; font.pixelSize: 11; font.weight: Font.Medium; color: Theme.fgSurfaceVariant }
                                        SegmentedControl {
                                            compact: true
                                            model: [
                                                { id: "horizontal", icon: "󰥔", label: I18n.t("lockClockHoriz") },
                                                { id: "stacked",    icon: "󰘖", label: I18n.t("lockClockStack") },
                                                { id: "minimal",    icon: "󰆍", label: I18n.t("lockClockMin") }
                                            ]
                                            currentValue: ShellState.lockClockStyle
                                            onSelected: id => ShellState.setSetting("lockClockStyle", id)
                                        }
                                    }

                                    ColumnLayout {
                                        visible: !ShellState.lockDepthEnabled
                                        Layout.fillWidth: true
                                        spacing: 5
                                        Text { text: I18n.t("lockClockPosLbl"); font.family: Theme.fontUi; font.pixelSize: 11; font.weight: Font.Medium; color: Theme.fgSurfaceVariant }
                                        SegmentedControl {
                                            compact: true
                                            model: [
                                                { id: "top",    icon: "󰁝", label: I18n.t("lockPosTop") },
                                                { id: "center", icon: "󰘖", label: I18n.t("lockPosCenter") },
                                                { id: "bottom", icon: "󰁅", label: I18n.t("lockPosBottom") }
                                            ]
                                            currentValue: ShellState.lockClockPosition
                                            onSelected: id => ShellState.setSetting("lockClockPosition", id)
                                        }
                                    }

                                    SettingSlider {
                                        visible: !ShellState.lockDepthEnabled
                                        Layout.fillWidth: true
                                        icon: "󰥔"
                                        label: I18n.t("lockClockSizeLbl")
                                        from: 64; to: 144; step: 4; suffix: " px"
                                        value: ShellState.lockClockSize
                                        onChangedValue: v => ShellState.setSetting("lockClockSize", Math.round(v))
                                    }

                                    ColumnLayout {
                                        Layout.fillWidth: true
                                        spacing: 5
                                        Text { text: I18n.t("lockDateFmtLbl"); font.family: Theme.fontUi; font.pixelSize: 11; font.weight: Font.Medium; color: Theme.fgSurfaceVariant }
                                        SegmentedControl {
                                            compact: true
                                            model: [
                                                { id: "full",    label: I18n.t("lockDateFull") },
                                                { id: "short",   label: I18n.t("lockDateShort") },
                                                { id: "iso",     label: "YYYY-MM-DD" },
                                                { id: "numeric", label: "DD/MM/YYYY" }
                                            ]
                                            currentValue: ShellState.lockDateFormat
                                            onSelected: id => ShellState.setSetting("lockDateFormat", id)
                                        }
                                    }

                                    SettingSlider {
                                        visible: !ShellState.lockDepthEnabled
                                        Layout.fillWidth: true
                                        icon: "󰂵"
                                        label: I18n.t("lockBlurLbl")
                                        from: 0.0; to: 1.0; step: 0.05; isPercent: true
                                        value: ShellState.lockBlurStrength
                                        onChangedValue: v => ShellState.setSetting("lockBlurStrength", v)
                                    }

                                    SettingSlider {
                                        visible: !ShellState.lockDepthEnabled
                                        Layout.fillWidth: true
                                        icon: "󰖔"
                                        label: I18n.t("lockDimLbl")
                                        from: 0.10; to: 0.75; step: 0.05; isPercent: true
                                        value: ShellState.lockDimAmount
                                        onChangedValue: v => ShellState.setSetting("lockDimAmount", v)
                                    }

                                    GridLayout {
                                        Layout.fillWidth: true
                                        columns: 2
                                        rowSpacing: 4
                                        columnSpacing: 8

                                        VitrumToggle {
                                            compact: true
                                            icon: "󰝚"
                                            title: I18n.t("lockShowMediaLbl")
                                            checked: ShellState.lockShowMedia
                                            onToggled: ShellState.setSetting("lockShowMedia", !ShellState.lockShowMedia)
                                        }

                                        VitrumToggle {
                                            compact: true
                                            icon: "󰖐"
                                            accentColor: Theme.tertiary
                                            title: I18n.t("lockShowWeatherLbl")
                                            checked: ShellState.lockShowWeather
                                            onToggled: ShellState.setSetting("lockShowWeather", !ShellState.lockShowWeather)
                                        }

                                        VitrumToggle {
                                            compact: true
                                            icon: "󰁹"
                                            accentColor: Theme.primary
                                            title: I18n.t("lockShowBatteryLbl")
                                            checked: ShellState.lockShowBattery
                                            onToggled: ShellState.setSetting("lockShowBattery", !ShellState.lockShowBattery)
                                        }

                                        VitrumToggle {
                                            compact: true
                                            icon: "󰀄"
                                            accentColor: Theme.secondary
                                            title: I18n.t("lockShowAvatarLbl")
                                            checked: ShellState.lockShowAvatar
                                            onToggled: ShellState.setSetting("lockShowAvatar", !ShellState.lockShowAvatar)
                                        }
                                    }

                                    ColumnLayout {
                                        Layout.fillWidth: true
                                        spacing: 6
                                        Text { text: I18n.t("lockGreetingLbl"); font.family: Theme.fontUi; font.pixelSize: 11; font.weight: Font.Medium; color: Theme.fgSurfaceVariant }
                                        RowLayout {
                                            Layout.fillWidth: true
                                            spacing: 8
                                            Rectangle {
                                                Layout.fillWidth: true; implicitHeight: 36; radius: Theme.rPill
                                                color: Theme.tonalMid
                                                border.width: lockGreetIn.activeFocus ? 1.5 : 0
                                                border.color: Theme.primary
                                                TextInput {
                                                    id: lockGreetIn
                                                    anchors.fill: parent
                                                    anchors.leftMargin: 14; anchors.rightMargin: 14
                                                    verticalAlignment: TextInput.AlignVCenter
                                                    font.family: Theme.fontUi; font.pixelSize: 12; color: Theme.fgSurface
                                                    clip: true
                                                    text: win.lockGreetingDraft
                                                    onTextChanged: win.lockGreetingDraft = text
                                                    Keys.onReturnPressed: ShellState.setSetting("lockGreeting", win.lockGreetingDraft)
                                                    Text {
                                                        anchors.verticalCenter: parent.verticalCenter
                                                        text: I18n.t("lockGreetingPh")
                                                        font: parent.font; color: Theme.fgSurfaceVariant; opacity: 0.60
                                                        visible: parent.text.length === 0
                                                    }
                                                }
                                            }
                                            Rectangle {
                                                implicitWidth: saveGrTxt.implicitWidth + 24; implicitHeight: 36; radius: Theme.rPill
                                                color: Theme.primary
                                                Text { id: saveGrTxt; anchors.centerIn: parent; text: I18n.t("btnApply"); font.family: Theme.fontUi; font.pixelSize: 12; font.weight: Font.Bold; color: Theme.contrastInk(Theme.primary) }
                                                MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: ShellState.setSetting("lockGreeting", win.lockGreetingDraft) }
                                            }
                                        }
                                    }
                                }

                                // Card 2: Kova SDDM Login Screen (Matugen + Lockscreen 1:1 Sync)
                                SettingsCard {
                                    title: I18n.t("sddmCardTitle")
                                    subtitle: I18n.t("sddmCardSub")
                                    icon: "󰍂"
                                    accentColor: Theme.primary

                                    headerExtra: RowLayout {
                                        spacing: 6

                                        Rectangle {
                                            implicitWidth: sddmStLbl.implicitWidth + 16
                                            implicitHeight: 26
                                            radius: Theme.rPill
                                            color: win.sddmStatus.active
                                                ? Theme.primaryContainer
                                                : (win.sddmStatus.installed ? Theme.secondaryContainer : Theme.tonalMid)

                                            Text {
                                                id: sddmStLbl
                                                anchors.centerIn: parent
                                                text: win.sddmStatus.active
                                                    ? ("● " + I18n.t("sddmStatusActive"))
                                                    : (win.sddmStatus.installed ? I18n.t("sddmStatusInstalled") : I18n.t("sddmStatusNotInstalled"))
                                                font.family: Theme.fontMono
                                                font.pixelSize: 10
                                                font.bold: true
                                                color: win.sddmStatus.active
                                                    ? Theme.fgPrimaryContainer
                                                    : (win.sddmStatus.installed ? Theme.fgSecondaryContainer : Theme.fgSurfaceVariant)
                                            }
                                        }

                                        Rectangle {
                                            implicitWidth: 28
                                            implicitHeight: 26
                                            radius: Theme.rSm
                                            color: sddmRefM.containsMouse ? Theme.tonalHigh : Theme.tonalMid
                                            Text { anchors.centerIn: parent; text: "󰑐"; font.family: Theme.fontIcon; font.pixelSize: 13; color: Theme.fgSurface }
                                            MouseArea { id: sddmRefM; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: win.refreshSddmStatus() }
                                        }
                                    }

                                    // Action buttons row
                                    Flow {
                                        Layout.fillWidth: true
                                        spacing: 8

                                        // Live Qt6 SDDM Preview (zero root!)
                                        Rectangle {
                                            implicitWidth: sddmPrevRow.implicitWidth + 24
                                            implicitHeight: 36
                                            radius: Theme.rPill
                                            color: win.sddmStatus.hasGreeterQt6 ? Theme.primary : Theme.tonalMid
                                            opacity: win.sddmStatus.hasGreeterQt6 ? (sddmPrevM.containsMouse ? 0.92 : 1.0) : 0.45

                                            RowLayout {
                                                id: sddmPrevRow
                                                anchors.centerIn: parent
                                                spacing: 7
                                                Text { text: "󰈈"; font.family: Theme.fontIcon; font.pixelSize: 14; color: win.sddmStatus.hasGreeterQt6 ? Theme.contrastInk(Theme.primary) : Theme.fgSurfaceVariant }
                                                Text { text: I18n.t("sddmPreviewBtn"); font.family: Theme.fontUi; font.pixelSize: 12; font.weight: Font.Bold; color: win.sddmStatus.hasGreeterQt6 ? Theme.contrastInk(Theme.primary) : Theme.fgSurfaceVariant }
                                            }

                                            MouseArea {
                                                id: sddmPrevM
                                                anchors.fill: parent
                                                hoverEnabled: true
                                                enabled: !!win.sddmStatus.hasGreeterQt6
                                                cursorShape: Qt.PointingHandCursor
                                                onClicked: Quickshell.execDetached([Quickshell.env("HOME") + "/.local/bin/kova-sddm", "preview"])
                                            }
                                        }

                                        // Install or Sync in interactive Kitty terminal
                                        Rectangle {
                                            readonly property string targetCmd: win.sddmStatus.active ? (win.sddmStatus.syncCmd || "") : (win.sddmStatus.installCmd || "")
                                            implicitWidth: sddmTermRow.implicitWidth + 24
                                            implicitHeight: 36
                                            radius: Theme.rPill
                                            color: sddmTermM.containsMouse ? Theme.tonalHigh : Theme.tonalMid

                                            RowLayout {
                                                id: sddmTermRow
                                                anchors.centerIn: parent
                                                spacing: 7
                                                Text { text: win.sddmStatus.active ? "󰓦" : "󰇚"; font.family: Theme.fontIcon; font.pixelSize: 14; color: Theme.primary }
                                                Text {
                                                    text: win.sddmStatus.active ? I18n.t("sddmSyncBtn") : I18n.t("sddmInstallBtn")
                                                    font.family: Theme.fontUi; font.pixelSize: 12; font.weight: Font.Medium; color: Theme.fgSurface
                                                }
                                            }

                                            MouseArea {
                                                id: sddmTermM
                                                anchors.fill: parent
                                                hoverEnabled: true
                                                cursorShape: Qt.PointingHandCursor
                                                onClicked: win.runSddmInTerminal(parent.targetCmd)
                                            }
                                        }

                                        // Copy exact doas/sudo command
                                        Rectangle {
                                            readonly property string targetCmd: win.sddmStatus.active ? (win.sddmStatus.syncCmd || "") : (win.sddmStatus.installCmd || "")
                                            implicitWidth: sddmCopyRow.implicitWidth + 20
                                            implicitHeight: 36
                                            radius: Theme.rPill
                                            color: sddmCopyM.containsMouse ? Theme.tonalHigh : Theme.tonalMid

                                            RowLayout {
                                                id: sddmCopyRow
                                                anchors.centerIn: parent
                                                spacing: 6
                                                Text { text: "󰆏"; font.family: Theme.fontIcon; font.pixelSize: 13; color: Theme.fgSurfaceVariant }
                                                Text { text: I18n.t("sddmCopyCmdBtn"); font.family: Theme.fontUi; font.pixelSize: 12; font.weight: Font.Medium; color: Theme.fgSurface }
                                            }

                                            MouseArea {
                                                id: sddmCopyM
                                                anchors.fill: parent
                                                hoverEnabled: true
                                                cursorShape: Qt.PointingHandCursor
                                                onClicked: win.copySddmCmd(parent.targetCmd)
                                            }
                                        }
                                    }

                                    // Exact auditable command preview box
                                    Rectangle {
                                        Layout.fillWidth: true
                                        implicitHeight: sddmCmdTxt.implicitHeight + 14
                                        radius: Theme.rSm
                                        color: Theme.tonalLow

                                        Text {
                                            id: sddmCmdTxt
                                            anchors.left: parent.left; anchors.right: parent.right; anchors.verticalCenter: parent.verticalCenter
                                            anchors.leftMargin: 12; anchors.rightMargin: 12
                                            text: "$ " + (win.sddmStatus.active ? (win.sddmStatus.syncCmd || "") : (win.sddmStatus.installCmd || ""))
                                            font.family: Theme.fontMono
                                            font.pixelSize: 10
                                            color: Theme.primary
                                            elide: Text.ElideMiddle
                                        }
                                    }

                                    Text {
                                        visible: win.sddmToastMsg.length > 0
                                        text: "✓ " + win.sddmToastMsg
                                        font.family: Theme.fontUi
                                        font.pixelSize: 11
                                        font.weight: Font.Medium
                                        color: Theme.primary
                                    }

                                    Text {
                                        visible: !win.sddmStatus.hasGreeterQt6
                                        text: I18n.t("sddmNoGreeter")
                                        font.family: Theme.fontUi
                                        font.pixelSize: 11
                                        color: Theme.errorColor
                                        wrapMode: Text.Wrap
                                        Layout.fillWidth: true
                                    }

                                    Text {
                                        text: I18n.t("sddmHint")
                                        font.family: Theme.fontMono
                                        font.pixelSize: 9
                                        color: Theme.fgSurfaceVariant
                                        opacity: 0.72
                                        wrapMode: Text.Wrap
                                        Layout.fillWidth: true
                                    }
                                }
                            }

                            // ==================================================
                            // TAB 15: FASTFETCH STUDIO (5 Presets + Matugen + Preview)
                            // ==================================================
                            ColumnLayout {
                                visible: ShellState.settingsTab === 15
                                Layout.fillWidth: true
                                spacing: Theme.gapMd

                                // Missing fastfetch graceful fallback banner
                                Rectangle {
                                    visible: !win.fastfetchInstalled
                                    Layout.fillWidth: true
                                    implicitHeight: ffMissRow.implicitHeight + 20
                                    radius: Theme.rMd
                                    color: Qt.rgba(Theme.errorColor.r, Theme.errorColor.g, Theme.errorColor.b, 0.16)

                                    RowLayout {
                                        id: ffMissRow
                                        anchors.left: parent.left
                                        anchors.right: parent.right
                                        anchors.verticalCenter: parent.verticalCenter
                                        anchors.margins: 12
                                        spacing: 10
                                        Text { text: "󰀪"; font.family: Theme.fontIcon; font.pixelSize: 18; color: Theme.errorColor }
                                        ColumnLayout {
                                            Layout.fillWidth: true
                                            spacing: 2
                                            Text { text: I18n.t("ffMissingTitle"); font.family: Theme.fontUi; font.pixelSize: 12; font.weight: Font.Bold; color: Theme.fgSurface }
                                            Text { text: I18n.t("ffMissingSub"); font.family: Theme.fontMono; font.pixelSize: 10; color: Theme.fgSurfaceVariant; wrapMode: Text.Wrap; Layout.fillWidth: true }
                                        }
                                    }
                                }

                                // Status Toast Banner (Saved / Restored)
                                Rectangle {
                                    visible: win.fastfetchStatusMsg.length > 0
                                    Layout.fillWidth: true
                                    implicitHeight: 34
                                    radius: Theme.rMd
                                    color: Theme.primaryContainer

                                    RowLayout {
                                        anchors.fill: parent
                                        anchors.leftMargin: 14
                                        anchors.rightMargin: 14
                                        spacing: 8
                                        Text { text: "󰄬"; font.family: Theme.fontIcon; font.pixelSize: 14; color: Theme.fgPrimaryContainer }
                                        Text { text: win.fastfetchStatusMsg; font.family: Theme.fontUi; font.pixelSize: 12; font.weight: Font.Medium; color: Theme.fgPrimaryContainer; Layout.fillWidth: true; elide: Text.ElideRight }
                                    }
                                }

                                // Card 1: Presets & Matugen Color Integration
                                SettingsCard {
                                    title: I18n.t("ffCardPresets")
                                    subtitle: I18n.t("ffCardPresetsSub")
                                    icon: "󰆍"
                                    accentColor: Theme.primary

                                    GridLayout {
                                        Layout.fillWidth: true
                                        columns: 2
                                        rowSpacing: 8
                                        columnSpacing: 8

                                        Repeater {
                                            model: [
                                                { id: "minimal", icon: "󰘔", title: I18n.t("ffPreMinimal"), desc: I18n.t("ffPreMinimalDesc") },
                                                { id: "compact", icon: "󰆍", title: I18n.t("ffPreCompact"), desc: I18n.t("ffPreCompactDesc") },
                                                { id: "kova",    icon: "󰂵", title: I18n.t("ffPreKova"),    desc: I18n.t("ffPreKovaDesc") },
                                                { id: "full",    icon: "󰍛", title: I18n.t("ffPreFull"),    desc: I18n.t("ffPreFullDesc") },
                                                { id: "image",   icon: "󰋩", title: I18n.t("ffPreImage"),   desc: I18n.t("ffPreImageDesc") }
                                            ]

                                            delegate: Rectangle {
                                                id: ffPreCard
                                                required property var modelData
                                                required property int index
                                                readonly property bool isCur: ShellState.fastfetchPreset === modelData.id
                                                Layout.fillWidth: true
                                                Layout.columnSpan: index === 4 ? 2 : 1
                                                implicitHeight: 54
                                                radius: Theme.rMd
                                                color: isCur ? Theme.primary : (ffPreM.containsMouse ? Theme.tonalHigh : Theme.tonalMid)
                                                Behavior on color { ColorAnimation { duration: ShellState.animMs(115) } }

                                                RowLayout {
                                                    anchors.fill: parent
                                                    anchors.leftMargin: 13
                                                    anchors.rightMargin: 13
                                                    spacing: 10

                                                    Text {
                                                        text: ffPreCard.modelData.icon
                                                        font.family: Theme.fontIcon
                                                        font.pixelSize: 18
                                                        color: ffPreCard.isCur ? Theme.contrastInk(Theme.primary) : Theme.primary
                                                    }

                                                    ColumnLayout {
                                                        Layout.fillWidth: true
                                                        spacing: 1
                                                        Text {
                                                            text: ffPreCard.modelData.title
                                                            font.family: Theme.fontUi
                                                            font.pixelSize: 12
                                                            font.weight: ffPreCard.isCur ? Font.Bold : Font.DemiBold
                                                            color: ffPreCard.isCur ? Theme.contrastInk(Theme.primary) : Theme.fgSurface
                                                        }
                                                        Text {
                                                            text: ffPreCard.modelData.desc
                                                            font.family: Theme.fontUi
                                                            font.pixelSize: 10
                                                            color: ffPreCard.isCur ? Theme.contrastInk(Theme.primary) : Theme.fgSurfaceVariant
                                                            opacity: ffPreCard.isCur ? 0.85 : 0.78
                                                            elide: Text.ElideRight
                                                            Layout.fillWidth: true
                                                        }
                                                    }
                                                }

                                                MouseArea {
                                                    id: ffPreM
                                                    anchors.fill: parent
                                                    hoverEnabled: true
                                                    cursorShape: Qt.PointingHandCursor
                                                    onClicked: win.applyFastfetchChoice(ffPreCard.modelData.id, ShellState.fastfetchUseMatugen, win.fastfetchImageDraft)
                                                }
                                            }
                                        }
                                    }

                                    // Optional Custom Image selector (visible in Custom Image preset)
                                    Rectangle {
                                        visible: ShellState.fastfetchPreset === "image"
                                        Layout.fillWidth: true
                                        implicitHeight: ffImgCol.implicitHeight + 22
                                        radius: Theme.rMd
                                        color: Theme.tonalLow

                                        ColumnLayout {
                                            id: ffImgCol
                                            anchors.left: parent.left
                                            anchors.right: parent.right
                                            anchors.top: parent.top
                                            anchors.margins: 11
                                            spacing: 8

                                            RowLayout {
                                                Layout.fillWidth: true
                                                spacing: 10

                                                Rectangle {
                                                    implicitWidth: 46
                                                    implicitHeight: 46
                                                    radius: Theme.rSm
                                                    color: Theme.tonalMid
                                                    clip: true

                                                    RoundedImage {
                                                        id: ffThumbImg
                                                        anchors.fill: parent
                                                        radius: Theme.rSm
                                                        sourceWidth: 120
                                                        sourceHeight: 120
                                                        source: {
                                                            const p = win.fastfetchImageResolved || ShellState.fastfetchCustomImage || ShellState.currentWallpaper;
                                                            return p ? ("file://" + encodeURI(p)) : "";
                                                        }
                                                    }

                                                    Text {
                                                        anchors.centerIn: parent
                                                        text: "󰋩"
                                                        font.family: Theme.fontIcon
                                                        font.pixelSize: 18
                                                        color: Theme.primary
                                                        visible: ffThumbImg.status !== Image.Ready
                                                    }
                                                }

                                                ColumnLayout {
                                                    Layout.fillWidth: true
                                                    spacing: 4

                                                    Text {
                                                        text: I18n.t("ffCustomImageLbl")
                                                        font.family: Theme.fontUi
                                                        font.pixelSize: 11
                                                        font.weight: Font.Medium
                                                        color: Theme.fgSurfaceVariant
                                                    }

                                                    RowLayout {
                                                        Layout.fillWidth: true
                                                        spacing: 6

                                                        Rectangle {
                                                            Layout.fillWidth: true
                                                            implicitHeight: 32
                                                            radius: Theme.rSm
                                                            color: Theme.tonalMid
                                                            border.width: ffImgIn.activeFocus ? 1.5 : 0
                                                            border.color: Theme.primary

                                                            TextInput {
                                                                id: ffImgIn
                                                                anchors.fill: parent
                                                                anchors.leftMargin: 10
                                                                anchors.rightMargin: 10
                                                                verticalAlignment: TextInput.AlignVCenter
                                                                font.family: Theme.fontMono
                                                                font.pixelSize: 11
                                                                color: Theme.fgSurface
                                                                clip: true
                                                                text: win.fastfetchImageDraft
                                                                onTextChanged: win.fastfetchImageDraft = text
                                                                Keys.onReturnPressed: win.applyFastfetchChoice("image", ShellState.fastfetchUseMatugen, win.fastfetchImageDraft)
                                                                Text {
                                                                    anchors.verticalCenter: parent.verticalCenter
                                                                    text: I18n.t("ffCustomImagePh")
                                                                    font: parent.font
                                                                    color: Theme.fgSurfaceVariant
                                                                    opacity: 0.58
                                                                    visible: parent.text.length === 0
                                                                }
                                                            }
                                                        }

                                                        Rectangle {
                                                            implicitWidth: ffUseWallTxt.implicitWidth + 14
                                                            implicitHeight: 32
                                                            radius: Theme.rSm
                                                            color: Theme.tonalMid
                                                            Text { id: ffUseWallTxt; anchors.centerIn: parent; text: I18n.t("ffUseWallpaper"); font.family: Theme.fontUi; font.pixelSize: 11; color: Theme.fgSurface }
                                                            MouseArea {
                                                                anchors.fill: parent
                                                                cursorShape: Qt.PointingHandCursor
                                                                onClicked: win.applyFastfetchChoice("image", ShellState.fastfetchUseMatugen, ShellState.currentWallpaper || "")
                                                            }
                                                        }

                                                        Rectangle {
                                                            implicitWidth: ffImgApplyTxt.implicitWidth + 16
                                                            implicitHeight: 32
                                                            radius: Theme.rSm
                                                            color: Theme.primary
                                                            Text { id: ffImgApplyTxt; anchors.centerIn: parent; text: I18n.t("btnApply"); font.family: Theme.fontUi; font.pixelSize: 11; font.bold: true; color: Theme.contrastInk(Theme.primary) }
                                                            MouseArea {
                                                                anchors.fill: parent
                                                                cursorShape: Qt.PointingHandCursor
                                                                onClicked: win.applyFastfetchChoice("image", ShellState.fastfetchUseMatugen, win.fastfetchImageDraft)
                                                            }
                                                        }
                                                    }
                                                }
                                            }
                                        }
                                    }

                                    // Optional Matugen truecolor sync toggle + live palette dots
                                    RowLayout {
                                        Layout.fillWidth: true
                                        spacing: 10

                                        VitrumToggle {
                                            Layout.fillWidth: true
                                            compact: true
                                            icon: "󰏘"
                                            accentColor: Theme.tertiary
                                            title: I18n.t("ffMatugenToggle")
                                            subtitle: I18n.t("ffMatugenToggleSub")
                                            checked: ShellState.fastfetchUseMatugen
                                            onToggled: win.applyFastfetchChoice(ShellState.fastfetchPreset, !ShellState.fastfetchUseMatugen, win.fastfetchImageDraft)
                                        }

                                        Row {
                                            spacing: 5
                                            opacity: ShellState.fastfetchUseMatugen ? 1.0 : 0.35
                                            Rectangle { width: 12; height: 12; radius: 6; color: Theme.primary }
                                            Rectangle { width: 12; height: 12; radius: 6; color: Theme.tertiary }
                                            Rectangle { width: 12; height: 12; radius: 6; color: Theme.secondary }
                                        }
                                    }
                                }

                                // Card 2: Lightweight Live Terminal Preview
                                SettingsCard {
                                    title: I18n.t("ffCardPreview")
                                    subtitle: win.fastfetchVersion ? (win.fastfetchVersion + "  ·  ~/.config/fastfetch/config.jsonc") : "~/.config/fastfetch/config.jsonc"
                                    icon: "󰄛"
                                    accentColor: Theme.secondary

                                    headerExtra: RowLayout {
                                        spacing: 6

                                        Rectangle {
                                            visible: win.fastfetchHasBackup
                                            implicitWidth: ffRestTxt.implicitWidth + 14
                                            implicitHeight: 26
                                            radius: Theme.rSm
                                            color: ffRestM.containsMouse ? Theme.tonalHigh : Theme.tonalMid
                                            Text { id: ffRestTxt; anchors.centerIn: parent; text: "󰁯 " + I18n.t("ffRestoreBak"); font.family: Theme.fontUi; font.pixelSize: 10; color: Theme.fgSurfaceVariant }
                                            MouseArea {
                                                id: ffRestM
                                                anchors.fill: parent
                                                hoverEnabled: true
                                                cursorShape: Qt.PointingHandCursor
                                                onClicked: {
                                                    fastfetchRestoreProc.running = false;
                                                    fastfetchRestoreProc.running = true;
                                                }
                                            }
                                        }

                                        Rectangle {
                                            visible: win.fastfetchInstalled
                                            implicitWidth: ffKittyTxt.implicitWidth + 14
                                            implicitHeight: 26
                                            radius: Theme.rSm
                                            color: ffKittyM.containsMouse ? Theme.primaryContainer : Theme.tonalMid
                                            Text { id: ffKittyTxt; anchors.centerIn: parent; text: "󰆍 " + I18n.t("ffOpenKitty"); font.family: Theme.fontUi; font.pixelSize: 10; font.weight: Font.Medium; color: ffKittyM.containsMouse ? Theme.fgPrimaryContainer : Theme.fgSurface }
                                            MouseArea {
                                                id: ffKittyM
                                                anchors.fill: parent
                                                hoverEnabled: true
                                                cursorShape: Qt.PointingHandCursor
                                                onClicked: Quickshell.execDetached(["kitty", "--hold", "fastfetch"])
                                            }
                                        }

                                        Rectangle {
                                            visible: win.fastfetchInstalled
                                            implicitWidth: 26
                                            implicitHeight: 26
                                            radius: Theme.rSm
                                            color: ffRefM.containsMouse ? Theme.tonalHigh : Theme.tonalMid
                                            Text { anchors.centerIn: parent; text: "󰑐"; font.family: Theme.fontIcon; font.pixelSize: 13; color: Theme.primary }
                                            MouseArea {
                                                id: ffRefM
                                                anchors.fill: parent
                                                hoverEnabled: true
                                                cursorShape: Qt.PointingHandCursor
                                                onClicked: win.refreshFastfetchPreview()
                                            }
                                        }
                                    }

                                    Rectangle {
                                        Layout.fillWidth: true
                                        implicitHeight: Math.min(300, Math.max(136, ffPrevTxt.implicitHeight + 52))
                                        radius: Theme.rMd
                                        color: "#0b0c10"
                                        border.width: 1
                                        border.color: Qt.rgba(1, 1, 1, 0.08)
                                        clip: true

                                        ColumnLayout {
                                            anchors.fill: parent
                                            spacing: 0

                                            // Dark obsidian terminal titlebar
                                            Rectangle {
                                                Layout.fillWidth: true
                                                implicitHeight: 28
                                                color: "#15171e"

                                                RowLayout {
                                                    anchors.fill: parent
                                                    anchors.leftMargin: 10
                                                    anchors.rightMargin: 10
                                                    spacing: 6

                                                    Rectangle { width: 8; height: 8; radius: 4; color: "#f38ba8" }
                                                    Rectangle { width: 8; height: 8; radius: 4; color: "#f9e2af" }
                                                    Rectangle { width: 8; height: 8; radius: 4; color: "#a6e3a1" }

                                                    Text {
                                                        text: "kitty — fastfetch (" + ShellState.fastfetchPreset + (ShellState.fastfetchUseMatugen ? " · matugen" : "") + ")"
                                                        font.family: Theme.fontMono
                                                        font.pixelSize: 9
                                                        color: "#a6adc8"
                                                        Layout.leftMargin: 6
                                                        Layout.fillWidth: true
                                                        elide: Text.ElideRight
                                                    }
                                                }
                                            }

                                            Flickable {
                                                Layout.fillWidth: true
                                                Layout.fillHeight: true
                                                Layout.margins: 12
                                                contentWidth: Math.max(width, ffPrevTxt.implicitWidth)
                                                contentHeight: ffPrevTxt.implicitHeight
                                                clip: true
                                                boundsBehavior: Flickable.StopAtBounds

                                                Text {
                                                    id: ffPrevTxt
                                                    textFormat: (!win.fastfetchPreviewLoading && win.fastfetchPreviewHtml.length > 0) ? Text.RichText : Text.PlainText
                                                    text: win.fastfetchPreviewLoading
                                                        ? I18n.t("ffPreviewLoading")
                                                        : (win.fastfetchPreviewHtml.length > 0
                                                            ? win.fastfetchPreviewHtml
                                                            : (win.fastfetchPreviewText.length > 0 ? win.fastfetchPreviewText : I18n.t("ffPreviewEmpty")))
                                                    font.family: Theme.fontMono
                                                    font.pixelSize: 10
                                                    lineHeight: 1.24
                                                    color: "#e6e8ef"
                                                }
                                            }
                                        }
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

            // Floating Search Results Overlay (anchored below top-right Search Pill)
            Rectangle {
                z: 95
                visible: win.searchQuery.trim().length > 0
                anchors.right: parent.right
                anchors.top: parent.top
                anchors.rightMargin: 56
                anchors.topMargin: 56
                width: 344
                height: Math.min(360, srCol.implicitHeight + 20)
                radius: 20
                color: Theme.surfaceContainer
                border.width: 1
                border.color: Qt.rgba(Theme.primary.r, Theme.primary.g, Theme.primary.b, 0.32)
                clip: true

                Flickable {
                    anchors.fill: parent
                    anchors.margins: 10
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
                                implicitHeight: 42
                                radius: 13
                                color: srMouse.containsMouse ? Theme.primaryContainer : Theme.tonalMid

                                RowLayout {
                                    anchors.fill: parent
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
                                        spacing: 0
                                        Text {
                                            text: srItem.modelData.label
                                            font.family: Theme.fontUi
                                            font.pixelSize: 12
                                            font.weight: Font.Medium
                                            color: srMouse.containsMouse ? Theme.fgPrimaryContainer : Theme.fgSurface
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

                        Text {
                            visible: win.searchResults.length === 0
                            Layout.fillWidth: true
                            Layout.topMargin: 12
                            Layout.bottomMargin: 12
                            horizontalAlignment: Text.AlignHCenter
                            text: I18n.t("setNoSearchMatch")
                            font.family: Theme.fontUi
                            font.pixelSize: 12
                            color: Theme.fgSurfaceVariant
                            opacity: 0.75
                        }
                    }
                }
            }
        }
    }
}
