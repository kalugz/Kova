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
