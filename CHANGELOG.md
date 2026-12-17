# Vitrum v3.3.0

**Performance Hardening, Live Window Refraction, PipeWire EQ v2, Game Mode v2, Display/ddcutil Manager, 8 Desktop Widgets, Solid Mode & `vitrum-ctl`**

## Highlights in v3.3.0

### Complete Vitrum Design System & Full UI Overhaul (macOS Tahoe / Material 3 Expressive)
- **Unified Design System Primitives:** Added reusable `SettingsCard`, `BentoTile`, `VitrumToggle`, and gliding-pill `SegmentedControl` components with full Material 3 tonal surface tokens (`surfaceContainerLow` → `surfaceContainerHighest`) and crystal 3-mode adaptation (**Vitrum Liquid Glass** / **Silk Frosted** / **Solid No-Blur**).
- **Redesigned Vitrum Settings (`SUPER + ,`):** Categorized 4-group sidebar with tinted squircle icon badges, live instant Settings search jumping directly to tabs and sub-tabs, sticky context header with live status pills, and card-based layouts across all 10 tabs.
- **Bento Control Center (`SUPER + Space`):** Distro/user identity header with quick Settings/Lock/Power trio, 2-line live status Bento tiles (including Bluetooth battery % and RMB quick-jump to Settings), gliding segmented tab/palette/profile controls, and grouped Audio & Palette cards.
- **Polished Dynamic Island, Audio Studio & Overlays:** Unified gliding tabs, draggable Media seek bar, spring-switch 10-band EQ with lazy drag-droplet shaders, clickable prefix mode bar (`= > ? ~ @`) in App Launcher, Solid-mode onboarding card in Welcome Wizard, Bento Power Menu with keycaps, and crystal Liquid Glass clarity across Wallpaper Picker, About, and Keybinds Cheat Sheet.

### Live Window Refraction & Solid (No Blur) Mode
- **Real-Time Live Window Refraction:** Windows sliding underneath the Bar and Dock refract live through Vitrum's Snell's Law GLSL shader with persistent `Hyprland.toplevels` delegates (zero flicker, 0% idle GPU) + an ON/OFF toggle in Settings.
- **New Solid (No Blur / No Glass) Mode:** Zero blur, zero GLSL shader passes, and zero backdrop RAM — clean opaque Material You surfaces across all 10 color themes (`SUPER + F2` cycles `Vitrum Glass → Silk Frosted → Solid`, or via Settings / `vitrum-ctl glass solid`).
- **~60% Faster GLSL Shader (`vitrum_refract.frag.qsb`):** Adaptive interior sampling (16 taps instead of 48 where dispersion is sub-pixel) while keeping full 3-channel RGB prismatic dispersion along curved bezels.

### RAM, CPU & Multi-Monitor Hardening (~235 MB PSS on Dual Monitors)
- **Half-Resolution Uncached Backdrops & Lazy Shader Loaders:** Eliminated wallpaper pixmap retention, duplicate full-screen `DesktopClickCatcher` swapchains, and dual-instantiated `ShaderEffect`s in `GlassPill`.
- **Zero Idle Subprocess Polling:** Removed 1-second `pgrep` polling in `RecorderService` (IPC-driven via `qs-record`), slowed idle `NetworkService` polling by 73%, replaced the persistent Python stats daemon with a tiny POSIX `/proc` loop, and added a 60-thumbnail LRU cap to Wallhaven cache.
- **Multi-Monitor & Hotplug Safety:** Hotplug-safe `resolvedActiveScreen`, per-monitor active window titles on the Bar, HiDPI viewport clamping on popups, and primary-monitor default Dock (`dockAllMonitors` toggle).

### PipeWire EQ v2 (Per-Device Auto-Profiles, Hotplug Recovery & JSON Presets)
- **Zero-Silence Unplug Recovery:** Automatically switches `vitrum_eq_sink` to the best remaining hardware output when Bluetooth/USB headphones disconnect.
- **Per-Device Auto-Profiles:** Saves and automatically restores separate 10-band EQ curves per physical audio output device, while accurately highlighting the real active hardware sink in `AudioPopup` and `ControlCenter`.
- **JSON Import & Export:** One-click clipboard JSON export/import and custom preset pills right inside `EqualizerPanel`.

### Game Mode v2, Native Display Panel & HUD Upgrades
- **Synced Game Mode (`SUPER + F1`) + Auto Fullscreen/Gamescope:** Atomically disables Hyprland blur/animations/shadows/gaps and sleeps `cava` + Liquid Glass shaders (ignoring browsers/video players), restoring exact user appearance settings on exit.
- **Native Hyprland Monitor/Hz/Scale/VRR Manager & `ddcutil` Brightness (`qs-display`):** Live refresh rate, scale, position, VRR, safe secondary monitor toggle, direct `monitors.lua` saving, and debounced external monitor brightness via `ddcutil` with safe fallback.
- **3 New Draggable Desktop Widgets (8 Total):** Added **Focus / Pomodoro**, live-synced **Sticky Note**, and **Quick Launch Pad**.
- **HUD Upgrades:** Bluetooth battery % & Recording quick-strip in Dynamic Island/Bar, live `#RRGGBB` HEX color swatches in Clipboard, dynamic live parsing of `binds.lua` in Cheat Sheet (`SUPER + /`), lazy Post-Capture Preview Card (`Copy` / `Edit` / `Delete`), and `wl-screenrec` VA-API support.
- **`vitrum-ctl` CLI & `--doctor`:** One-command theme/glass/gamemode/monitor/EQ control plus GitHub Issue-ready diagnostic report (`vitrum-ctl --doctor --copy`).

---

# Vitrum v3.0.0

**Material You & Native Liquid Glass desktop shell for Hyprland 0.57+ (Lua) + Quickshell + Matugen v4**

## Highlights in v3.0.0

### Customizable 4-Edge Panel (`Top / Bottom / Left / Right`)
- Switch live between **Pills**, **Floating Bar**, and **Attached Edge** styles.
- Place the panel on **Top**, **Bottom**, **Left**, or **Right** (dedicated `VerticalBar.qml` side layout with automatic popup & toast repositioning).
- Adjust panel size (34–48 px), swap the center slot (`Dynamic Island` vs `Workspaces`), choose workspace count (4–10), and toggle any individual module on/off.

### Dynamic Island, Lyrics & Focus
- Live synced word-by-word **Karaoke Lyrics** (LRCLIB + local cache) in both the bar and expanded Media popup.
- Live 16-bar PipeWire `cava` visualizer, MPRIS controls, local `curl` album art caching, **Calendar + Open-Meteo Weather**, and **Pomodoro Focus + Quick Todo** (`SUPER + O`).

### Customizable Dock & Control Center
- **GUI Dock App Manager** (`Settings → Bar & Dock → Dock & Apps`): search installed `.desktop` apps, one-click pin/unpin, reorder, adjust icon size, and toggle utility icons.
- **Control Center Customization**: toggle every quick tile (Wi-Fi, Bluetooth, Glass, Night Light, DND, Dark/Light), Audio/Mic/Mixer/EQ/Palette/Footer section, and Alerts/Clip tabs.
- Connected Surface **10-Band PipeWire DSP Equalizer** (left-click the bar volume pill) + inline **Per-App Volume Mixer**.

### 9 Built-in Color Themes + Matugen v4 Auto
- Switch between dynamic **Matugen Auto (Wallpaper)** and 9 curated static themes: **Catppuccin Mocha**, **Catppuccin Latte**, **Tokyo Night**, **Gruvbox Dark**, **Nord**, **Rosé Pine**, **Dracula**, **Everforest Dark**, and **Kanagawa Wave**.
- Applies live across Quickshell, Hyprland, Hyprlock, Kitty, Neovim, Cava, btop, GTK3/4, Qt6, and Firefox.

### New Interactive Overlays & Utilities
- **Interactive Welcome Wizard (`SUPER + Shift + W`):** VisionOS-style 3-step onboarding tour on fresh installs with live wireframe bar preview, glass mode, device profile, and color themes.
- **Capture & Color Studio HUD (`Print` / `SUPER + Shift + P`):** macOS `Cmd+Shift+5`-style toolbar for Region / Window / Full / 3s Delay screenshots (Satty or Copy), screen/region recording, and `hyprpicker` with recent 6 HEX history.
- **Quick Glass Scratchpad (`SUPER + G`):** Auto-saving translucent quick notes drawer.
- **Mission Control Workspace Overview (`SUPER + Tab`):** Real-time `ScreencopyView` live window thumbnails.
- **3D Wallpaper Carousel & Wallhaven Online Browser (`SUPER + W`)** + **Native Lockscreen (`SUPER + L`)**.

### Multi-Distro Support, PC/Laptop Profiles & Updater
- **Multi-distro `install.sh`:** Auto-detects **Arch, CachyOS, EndeavourOS, Manjaro, Garuda, Artix, Fedora, Nobara, openSUSE Tumbleweed, Debian, Ubuntu, Pop!_OS, Mint, Void, NixOS, Gentoo** (`--configs-only` supported).
- **Desktop PC vs Laptop Profile:** Interactive choice in `install.sh` (or `--desktop` / `--laptop`); laptops get Battery HUD + low-battery alerts, Display Brightness slider + OSD, and Power Profiles.
- **Auto-Detected Distro Logos (50+ distros):** Automatic logo in About (`SUPER + I`), Panel, Dock, Settings, and Fastfetch.
- **Multi-Distro System Updates Pill** (`pacman`/`dnf`/`zypper`/`apt`/`xbps`) & safe **`vitrum-update`** updater preserving `state.json`, `todos.json`, `notes.txt`, and `monitors.lua`.
- **Performance & Stability:** Tuned for low RAM (~200 MB PSS) and minimal idle GPU usage (`vfr`, `direct_scanout`, `passes = 2`), plus global **Fast / Normal / Relaxed** spring animation speed.
