<div align="center">

# Vitrum

**Material You & Native Liquid Glass desktop for Hyprland (Lua) + Quickshell + Matugen v4**

![Stars](https://img.shields.io/github/stars/kalugz/Vitrum?style=for-the-badge&color=f9e2af)
![Release](https://img.shields.io/github/v/release/kalugz/Vitrum?style=for-the-badge&color=f38ba8)
![Hyprland](https://img.shields.io/badge/Hyprland-0.57%2B%20Lua-89b4fa?style=for-the-badge)
![Quickshell](https://img.shields.io/badge/Quickshell-QtQuick%20%2F%20QML-a6e3a1?style=for-the-badge)
![Matugen](https://img.shields.io/badge/Matugen-v4%20Material%20You-cba6f7?style=for-the-badge)
![Distros](https://img.shields.io/badge/Distros-Arch%20%7C%20CachyOS%20%7C%20Fedora%20%7C%20openSUSE%20%7C%20NixOS%2B-1793d1?style=for-the-badge)
![License](https://img.shields.io/badge/License-MIT-94e2d5?style=for-the-badge)

<br />

![Vitrum — Dynamic Island, Synced Lyrics & Glass Desktop](screenshots/desktop6.png)

<sub>If Vitrum looks good on your desktop, consider leaving a ⭐ so others can find it!</sub>

</div>

---

## Gallery

| Control Center (Liquid Glass) | Control Center (Frosted Blur) |
| :---: | :---: |
| ![Control Center Liquid Glass](screenshots/desktop7.png) | ![Control Center Frosted Blur](screenshots/desktop2.png) |

| Interactive Welcome Wizard | 10-Tab Vitrum Settings |
| :---: | :---: |
| ![Welcome Wizard](screenshots/desktop10.png) | ![Vitrum Settings](screenshots/desktop9.png) |

| Dynamic Island — Calendar & Weather | Mission Control Workspace Overview |
| :---: | :---: |
| ![Calendar & Weather](screenshots/desktop5.png) | ![Workspace Overview](screenshots/desktop11.png) |

| 3D Wallpaper Carousel & Wallhaven | Raycast-Style Super-Launcher |
| :---: | :---: |
| ![3D Wallpaper Carousel](screenshots/desktop8.png) | ![Super-Launcher](screenshots/desktop3.png) |

| Live Karaoke Bar & Glass Dock | Clean Desktop & Smart Dock |
| :---: | :---: |
| ![Live Karaoke Bar & Dock](screenshots/desktop4.png) | ![Clean Desktop](screenshots/desktop.png) |

---

## Highlights

* **Native Hyprland 0.57+ Lua Config (`hyprland.lua`):** Clean modular architecture (`env`, `monitors` with `nwg-displays` auto-load, `autostart`, `appearance`, `input`, `binds`, `rules`) with one-key **Game Mode** (`SUPER + F1`) and live **Liquid Glass (`acrylic`) ↔ Frosted Blur (`kawase`)** switching (`SUPER + F2`).
* **All-in-One Quickshell Desktop:**
  * **Customizable 4-Edge Panel (`Pills` / `Floating Bar` / `Attached Edge`):** Place the panel on **Top, Bottom, Left, or Right** (automatic horizontal/vertical side bar layout!), adjust size (34–48px), swap the center slot (`Dynamic Island` vs `Workspaces`), set workspace count (4–10), and toggle any individual module on/off live in Settings.
  * **Dynamic Island (`SUPER + A`):** Spring-morphing 3-tab glass card — **Media** (MPRIS controls, synced word-by-word karaoke lyrics via LRCLIB, rounded album art, clickable seek bar, 16-bar live `cava` visualizer), **Calendar + Weather**, and **Focus (`SUPER + O`)** (Pomodoro 25/5/15 timer + persistent Quick Todo checklist).
  * **Customizable Control Center (`SUPER + Space`):** Spring-morphing 3-tab panel where you can toggle every tile, audio/mic/mixer/palette/footer section, and Alerts/Clipboard tab in Settings — includes Wi-Fi & Bluetooth quick tiles, Liquid Glass ↔ Frosted Blur, Night Light, DND, Dark/Light, PipeWire Speaker/Mic/Per-App Mixer, Connected Surface **10-Band Equalizer** (left-click Volume pill), Alerts history, and Clip/Emoji/Nerd Font Icons.
  * **10-Tab Vitrum Settings (`SUPER + ,`):** Dedicated tabs for **Glass & Layout** (plus Global Animation Speed: Fast / Normal / Relaxed), **Theme & Walls** (**Matugen Auto + 9 Built-in Color Themes**: Catppuccin Mocha/Latte, Tokyo Night, Gruvbox, Nord, Rosé Pine, Dracula, Everforest, Kanagawa + Wallpaper Slideshow & Day/Night schedule), **Bar, Dock & Control Center** (with GUI **Dock App Pin/Reorder Manager**), **Desktop Widgets**, **Audio & Mixer**, **Equalizer**, **Display & Night**, **Wi-Fi & Bluetooth**, **Weather & Region**, and **System** (including one-click **Update Vitrum** & **Restart Shell**).
  * **5 Draggable Desktop Layer Widgets (`WlrLayer.Bottom`):** Independent **Hero Clock**, **Weather**, **System Monitor**, **Now Playing**, and **Mini Calendar** cards — drag anywhere directly on the desktop with magnetic 8px snapping, click-through empty space (`Region` mask), and persistent layout.
  * **Mission Control Workspace Overview (`SUPER + Tab`):** Wide Liquid Glass window switcher with **live real-time `ScreencopyView` window previews**, workspace filter pills, instant search, keyboard navigation, and one-click window closing.
  * **3D Wallpaper Carousel & Wallhaven Browser (`SUPER + W`):** Serpantinum-style slanted 3D `PathView` carousel for local wallpapers + built-in **Wallhaven Online** tab to search, download to `~/Pictures/Wallpapers`, and apply via `awww` + `matugen` in one click.
  * **Raycast-Style Super-Launcher (`SUPER + R`):** Fuzzy app search + built-in **Calculator (`=`)**, **Shell Runner (`>`)**, **Web Search (`?`)** (Google/YouTube/Arch Wiki/GitHub), **Instant File Finder (`~`)** via `fd`, and **Quick Actions Palette (`@`)**.
  * **Native Liquid Glass Lockscreen (`SUPER + L`):** Built directly in Quickshell via `WlSessionLock` + `PamContext` — blurred wallpaper, Hero Clock, weather, live **Media controls on the lockscreen**, shake feedback on wrong password, and quick power controls (with automatic `hyprlock` fallback).
  * **Smart Intellihide Liquid Glass Dock:** Automatically stays visible on empty workspaces, hides when windows open, and slides up on bottom-edge hover with macOS magnification and running indicators.
  * **Interactive First-Run Welcome Wizard (`SUPER + Shift + W`):** VisionOS/macOS-style 3-step glass onboarding tour on fresh installs — shows your detected distro logo, lets you pick Language, Desktop PC vs Laptop profile, Frosted Blur vs Liquid Glass, Panel position/style, Color Theme, and Weather city live.
  * **Capture & Color Studio HUD (`Print` / `SUPER + Shift + P`):** macOS `Cmd+Shift+5` style floating toolbar for Region / Active Window / Full Screen / 3s Delay screenshots (Annotate in Satty or Copy Only), Screen/Region recording, and `hyprpicker` with a **Recent 6 HEX Swatches** strip.
  * **Quick Glass Scratchpad (`SUPER + G`):** Auto-saving translucent quick notes drawer (`~/.config/quickshell/notes.txt`) with one-click Copy and Clear.
  * **PC & Laptop Profiles + Multi-Distro System Updates Pill:** Choose **Desktop PC** or **Laptop** in `./install.sh` (or Settings → System) — laptops get an auto Battery HUD with low-battery alerts, Display Brightness slider + OSD (`brightnessctl`), and Power Profiles (`Power Saver / Balanced / Performance`); desktop PCs stay 100% clean. The bar also shows a discreet **System Updates pill** (`pacman`/`dnf`/`zypper`/`apt`) only when updates are available.
  * **Native Notification Daemon, PipeWire & Brightness OSD, Power Menu (`SUPER + Esc`), Auto-Distro About Popup (`SUPER + I`, auto-detects 50+ distros including Arch, CachyOS, EndeavourOS, Manjaro, Garuda, Fedora, NixOS, Ubuntu, etc.), & Searchable Keybinds Cheat Sheet (`SUPER + /`).**
* **Built-in Color Themes + Matugen v4 Pipeline:** Choose dynamic wallpaper coloring (**Matugen Auto**) or 9 curated static themes (Catppuccin Mocha/Latte, Tokyo Night, Gruvbox Dark, Nord, Rosé Pine, Dracula, Everforest, Kanagawa) — recoloring **Hyprland, Hyprlock, Quickshell, Kitty, Neovim, Cava, btop, GTK3/4, Qt6, and Firefox** live.
* **RAM & GPU Tuned:** Lazy-loaded lockscreen and popups, single-monitor default desktop widgets, `mesa_glthread=false`, bounded `MALLOC_ARENA_MAX=2` & atlas size, local `curl` album-art cache, and Hyprland `vfr` + `direct_scanout` keep idle memory low (~200 MB PSS) and GPU usage minimal.
* **Shell & Terminal:** Zsh (multi-distro plugin paths) + Starship pill prompt + Fastfetch (auto-detected compact distro logo) synced to Matugen ANSI colors.

---

## Supported Distributions & Quick Install

Vitrum auto-detects your distribution from `/etc/os-release` — adapting the installer, shell plugin paths, Fastfetch logo, panel/dock icons, and **About This System** distro logo automatically.

| Distro / Family | Status | Install Method |
| :--- | :---: | :--- |
| **Arch Linux** | ✅ Tested | Automatic (`pacman`, official `extra` repo) |
| **CachyOS** | ✅ Tested | Automatic (`pacman`, CachyOS repos + native CachyOS logo) |
| **EndeavourOS / Garuda / Manjaro / Artix** | Supported | Automatic (`pacman` + `paru`/`yay` fallback) |
| **Fedora / Nobara / Ultramarine** | Supported | Automatic (`dnf` + COPR `solopasha/hyprland` & `errornointernet/quickshell`) |
| **openSUSE Tumbleweed / Slowroll** | Supported | Automatic (`zypper`) |
| **Debian / Ubuntu / Pop!_OS / Mint** | Supported | Base packages via `apt` + readiness check for Hyprland 0.57+ / Quickshell / Matugen |
| **Void Linux** | Supported | Base packages via `xbps-install` + readiness check |
| **NixOS / Gentoo / Fedora Atomic** | Supported | Declarative packages + `./install.sh --configs-only` |

```bash
git clone https://github.com/kalugz/Vitrum.git ~/Vitrum
cd ~/Vitrum
chmod +x install.sh
./install.sh
```

<details>
<summary><b>NixOS Quick Setup Snippet (<code>configuration.nix</code>)</b></summary>

Add the core packages to your `configuration.nix` (or Home Manager), rebuild, and deploy Vitrum configs with `./install.sh --configs-only`:

```nix
programs.hyprland.enable = true; # Ensure Hyprland 0.57+ (Lua) from unstable or Hyprland flake
programs.zsh.enable = true;

environment.systemPackages = with pkgs; [
  quickshell matugen swww
  hyprlock hypridle hyprsunset hyprpicker hyprpolkitagent
  kitty firefox neovim starship fastfetch btop cava
  eza zoxide fzf ripgrep fd
  grim slurp satty wf-recorder cliphist wl-clipboard
  playerctl qt6ct adw-gtk3 nwg-displays
  # Laptop optional:
  brightnessctl power-profiles-daemon
];

fonts.packages = with pkgs; [
  inter
  nerd-fonts.jetbrains-mono
];
```

Then deploy configs without touching system packages:
```bash
git clone https://github.com/kalugz/Vitrum.git ~/Vitrum
cd ~/Vitrum && chmod +x install.sh && ./install.sh --configs-only
```

</details>

<details>
<summary><b>Core Dependencies Overview (for manual installs / NixOS / Gentoo)</b></summary>

* **Compositor & Shell:** `hyprland` (0.57+ with Lua support), `quickshell`, `matugen` (v4)
* **Wallpapers & Visuals:** `awww` (or `swww`), `cava`, `qt6ct`, `adw-gtk-theme`, `nwg-displays`
* **Utilities & Media:** `pipewire`, `wireplumber`, `cliphist`, `wl-clipboard`, `fd`, `wf-recorder`, `grim`, `slurp`, `satty`, `hyprpicker`, `hyprlock`, `hypridle`, `hyprsunset`, `playerctl`
* **Laptop Extras (optional):** `brightnessctl`, `power-profiles-daemon`
* **Terminal & Apps:** `kitty`, `zsh`, `starship`, `fastfetch`, `btop`, `neovim`, `firefox`

</details>

> Already installed Hyprland 0.57+, Quickshell & Matugen manually (or on NixOS / Fedora Atomic / Gentoo)? Pass `--configs-only`, and optionally `--desktop` or `--laptop`:
> ```bash
> ./install.sh --configs-only --laptop
> ```

---

## Keybinds

| Shortcut | Action |
| :--- | :--- |
| `SUPER + R` / `D` | Super-Launcher (`=` calc, `>` cmd, `?` web, `~` files, `@` actions) |
| `SUPER + Tab` | Workspace Overview & Live Window Switcher (Mission Control) |
| `SUPER + Space` | Control Center (Wi-Fi/BT, audio mixer, EQ, themes, alerts, clip) |
| `SUPER + A` | Dynamic Island (Media + Cava / Calendar + Weather / Focus) |
| `SUPER + O` | Focus / Pomodoro Timer & Quick Todo |
| `SUPER + W` | 3D Wallpaper Carousel & Wallhaven Online Browser |
| `SUPER + ,` | Vitrum Settings (10-tab Glass, Theme, Widgets, Mixer, EQ, Wi-Fi/BT) |
| `SUPER + Shift + N` | Notification Center (history + DND) |
| `SUPER + Shift + V` | Clipboard Manager (text + image previews) |
| `SUPER + .` | Emoji & Nerd Font Icon Picker (Clip tab) |
| `SUPER + Escape` | Power Menu (`L` / `S` / `E` / `R` / `P`) |
| `SUPER + I` | About This System (or right-click Distro logo) |
| `SUPER + /` | Searchable Keybinds Cheat Sheet |
| `SUPER + F1` / `F2` | Game Mode / Liquid Glass ↔ Frosted Blur |
| `SUPER + Shift + T` | Toggle Dark ↔ Light mode |
| `Print` / `SUPER + Shift + P` | Capture & Color Studio HUD (Region/Window/Full/3s, Record, HEX History) |
| `SUPER + Shift + S` | Instant Region Screenshot + Satty editor |
| `SUPER + G` | Quick Glass Scratchpad / Notes (auto-saved) |
| `SUPER + Shift + W` | Interactive Vitrum Welcome & Style Wizard |
| `SUPER + Shift + R` / `Alt + R` | Record Screen / Region (`wf-recorder`) |
| `SUPER + Shift + C` | Color Picker (`hyprpicker`) |
| `SUPER + L` | Native Liquid Glass Lockscreen (`WlSessionLock` + `hyprlock` fallback) |
| `SUPER + Q` / `B` / `N` | Kitty / Firefox / Neovim |

---

## Customization & Tips

* **Live GUI Settings:** Press `SUPER + ,` (or click the gear icon in Control Center / Dock) to customize Top Bar style/position/modules, Dock pinned apps & icon size, Control Center tiles/sections, built-in color themes, animation speed, Liquid Glass refraction, blur, rounding, gaps, desktop widgets, weather city, 10-band PipeWire EQ, Wi-Fi/Bluetooth, slideshow interval, and day/night schedules without touching config files.
* **GPU Performance Tip:** Frosted Blur (`kawase`) is enabled by default for smooth performance and low GPU usage; press `SUPER + F2` anytime to switch live to native `acrylic` Liquid Glass refraction.
* **Desktop Widgets:** Drag any desktop widget card directly with your mouse to reposition it (snaps to an 8px grid and persists to `state.json`), or toggle individual widgets in **Vitrum Settings → Desktop Widgets**.
* **Wallpapers:** Drop local images (`.png`, `.jpg`, `.webp`) into `~/Pictures/Wallpapers`, or download straight from the built-in **Wallhaven** tab (`SUPER + W`).
* **Pinned Dock apps:** Add, remove, or reorder any installed app directly in **Vitrum Settings → Bar & Dock → Dock & Apps** (or right-click any Dock icon).
* **Safe Updates:** Run `vitrum-update` (or `vitrum-update --check`, or click **Update Vitrum Shell** in **Settings → System**) to pull updates from GitHub while automatically preserving your `state.json`, `todos.json`, active colors, and `monitors.lua`.
* **Monitors:** Configure refresh rates and layout with `nwg-displays` — `~/.config/hypr/monitors.lua` is loaded automatically on start and reload.

---

## License

Released under the [MIT License](LICENSE).
