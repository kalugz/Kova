<div align="center">

# Vitrum

**Material You & Native Liquid Glass desktop for Hyprland (Lua) + Quickshell + Matugen v4**

![Hyprland](https://img.shields.io/badge/Hyprland-0.57%2B%20Lua-89b4fa?style=for-the-badge)
![Quickshell](https://img.shields.io/badge/Quickshell-QtQuick%20%2F%20QML-a6e3a1?style=for-the-badge)
![Matugen](https://img.shields.io/badge/Matugen-v4%20Material%20You-cba6f7?style=for-the-badge)
![Arch Linux](https://img.shields.io/badge/Arch%20Linux-extra%20only-1793d1?style=for-the-badge)
![License](https://img.shields.io/badge/License-MIT-f9e2af?style=for-the-badge)

<br />

![Vitrum — Dynamic Island & Liquid Glass](screenshots/desktop6.png)

</div>

---

## Gallery

| Control Center (Liquid Glass) | Control Center (Frosted Blur) |
| :---: | :---: |
| ![Control Center Liquid Glass](screenshots/desktop2.png) | ![Control Center Frosted Blur](screenshots/desktop7.png) |

| Dynamic Island — Calendar & Weather | App Launcher |
| :---: | :---: |
| ![Calendar & Weather](screenshots/desktop5.png) | ![App Launcher](screenshots/desktop3.png) |

| 3D Wallpaper Carousel (Serpantinum Style) | Auto-Hide Liquid Glass Dock |
| :---: | :---: |
| ![3D Wallpaper Carousel](screenshots/desktop8.png) | ![Liquid Glass Dock](screenshots/desktop4.png) |

| Clean Desktop & Floating Bar |
| :---: |
| ![Clean Desktop](screenshots/desktop.png) |

---

## Highlights

* **Native Hyprland 0.57+ Lua Config (`hyprland.lua`):** Clean modular architecture (`env`, `monitors` with `nwg-displays` auto-load, `autostart`, `appearance`, `input`, `binds`, `rules`) with one-key **Game Mode** (`SUPER + F1`) and live **Liquid Glass (`acrylic`) ↔ Frosted Blur (`kawase`)** switching (`SUPER + F2`).
* **All-in-One Quickshell Desktop:**
  * **Floating Top Bar:** Arch launcher button (RMB → About), dynamic workspaces, live CPU/RAM/Temp pill (click → `btop`), morphing **Dynamic Island**, `SystemTray` with native D-Bus menus, live **Pomodoro Focus HUD**, pulsing **Screen Recorder HUD**, Wi-Fi/Bluetooth indicator, PipeWire volume wheel control, and notification bell.
  * **Dynamic Island (`SUPER + A`):** 240Hz spring-morphing 3-tab glass card — **Media** (MPRIS controls, rounded album art, clickable seek bar, 16-bar live `cava` PipeWire visualizer), **Calendar + Weather** (monthly grid + Open-Meteo live weather), and **Focus (`SUPER + O`)** (Pomodoro 25/5/15 timer + persistent Quick Todo checklist).
  * **Control Center (`SUPER + Space`):** 240Hz spring-morphing 3-tab panel — **Panel** (Wi-Fi & Bluetooth quick tiles, Liquid Glass ↔ Frosted Blur, Night Light, DND, Dark/Light, PipeWire Speaker & Mic sliders with expandable device switchers, inline **Per-App Volume Mixer**, **10-Band EQ** toggle, 5 Matugen schemes), **Alerts** (notification history), and **Clip** (3 sub-tabs: `cliphist` text & image history, **Emoji Picker**, and **Nerd Font Icon Picker** with recents).
  * **7-Tab Vitrum Settings (`SUPER + ,`):** Live Hyprland **Glass & Layout** sliders (refraction, bevel, blur, rounding, gaps, opacity), **Theme & Matugen** (color swatches, **Wallpaper Auto-Slideshow**, **Auto Day/Night & Night Light schedules**), **Bar & Dock** (Smart Intellihide Dock modes + Desktop Widgets manager), **Weather & Region** (city presets + custom coordinates + EN/PL switch), **Audio & Display** (Per-App PipeWire Mixer + **Serpantinum-style 10-Band PipeWire DSP Equalizer** with smooth spline curve & 7 presets), **Wi-Fi & Bluetooth** (`nmcli` + `bluetoothctl` live scanning, inline password entry, pairing), and **System**.
  * **5 Draggable Desktop Layer Widgets (`WlrLayer.Bottom`):** Independent **Hero Clock**, **Weather**, **System Monitor**, **Now Playing**, and **Mini Calendar** cards — drag anywhere directly on the desktop with magnetic 8px snapping, click-through empty space (`Region` mask), and persistent layout.
  * **Mission Control Workspace Overview (`SUPER + Tab`):** Wide Liquid Glass window switcher with **live real-time `ScreencopyView` window previews**, workspace filter pills, instant search, keyboard navigation, and one-click window closing.
  * **3D Wallpaper Carousel & Wallhaven Browser (`SUPER + W`):** Serpantinum-style slanted 3D `PathView` carousel for local wallpapers + built-in **Wallhaven Online** tab to search, download to `~/Pictures/Wallpapers`, and apply via `awww` + `matugen` in one click.
  * **Raycast-Style Super-Launcher (`SUPER + R`):** Fuzzy app search + built-in **Calculator (`=`)**, **Shell Runner (`>`)**, **Web Search (`?`)** (Google/YouTube/Arch Wiki/GitHub), **Instant File Finder (`~`)** via `fd`, and **Quick Actions Palette (`@`)**.
  * **Native Liquid Glass Lockscreen (`SUPER + L`):** Built directly in Quickshell via `WlSessionLock` + `PamContext` — blurred wallpaper, Hero Clock, weather, live **Media controls on the lockscreen**, shake feedback on wrong password, and quick power controls (with automatic `hyprlock` fallback).
  * **Smart Intellihide Liquid Glass Dock:** Automatically stays visible on empty workspaces, hides when windows open, and slides up on bottom-edge hover with macOS magnification and running indicators.
  * **Native Notification Daemon, PipeWire OSD, Power Menu (`SUPER + Esc`), About This System (`SUPER + I`), & Searchable Keybinds Cheat Sheet (`SUPER + /`).**
* **Full Matugen v4 Color Pipeline:** One wallpaper dynamically recolors **Hyprland, Hyprlock, Quickshell, Kitty, Neovim (`lazy.nvim` + `alpha-nvim` + `lualine`), Cava, btop, GTK3/4, Qt6 (`qt6ct`), and Firefox (`userChrome.css`)** live.
* **Shell & Terminal:** Zsh + Starship pill prompt + Fastfetch (`arch_small`) synced to Matugen ANSI colors.

---

## Quick Install (Arch Linux)

All dependencies live in the official Arch `extra` repository — no AUR helper required.

```bash
git clone https://github.com/kalugz/Vitrum.git ~/Vitrum
cd ~/Vitrum
chmod +x install.sh
./install.sh
chsh -s /usr/bin/zsh
```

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
| `SUPER + ,` | Vitrum Settings (7-tab Glass, Theme, Dock, Weather, Audio EQ, Wi-Fi/BT) |
| `SUPER + Shift + N` | Notification Center (history + DND) |
| `SUPER + Shift + V` | Clipboard Manager (text + image previews) |
| `SUPER + .` | Emoji & Nerd Font Icon Picker (Clip tab) |
| `SUPER + Escape` | Power Menu (`L` / `S` / `E` / `R` / `P`) |
| `SUPER + I` | About This System (or right-click Arch logo) |
| `SUPER + /` | Searchable Keybinds Cheat Sheet |
| `SUPER + F1` / `F2` | Game Mode / Liquid Glass ↔ Frosted Blur |
| `SUPER + Shift + T` | Toggle Dark ↔ Light mode |
| `Print` / `SUPER + Shift + S` | Region Screenshot + Satty editor |
| `SUPER + Shift + R` / `Alt + R` | Record Screen / Region (`wf-recorder`) |
| `SUPER + Shift + C` | Color Picker (`hyprpicker`) |
| `SUPER + L` | Native Liquid Glass Lockscreen (`WlSessionLock` + `hyprlock` fallback) |
| `SUPER + Q` / `B` / `N` | Kitty / Firefox / Neovim |

---

## Customization

* **Live GUI Settings:** Press `SUPER + ,` (or click the gear icon in Control Center / Dock) to adjust Liquid Glass refraction, blur, rounding, gaps, dock behavior, desktop widgets, weather city, 10-band PipeWire EQ, Wi-Fi/Bluetooth, slideshow interval, and day/night schedules without touching config files.
* **Desktop Widgets:** Drag any desktop widget card directly with your mouse to reposition it (snaps to an 8px grid and persists to `state.json`), or toggle individual widgets in **Vitrum Settings → Bar & Dock**.
* **Wallpapers:** Drop local images (`.png`, `.jpg`, `.webp`) into `~/Pictures/Wallpapers`, or download straight from the built-in **Wallhaven** tab (`SUPER + W`).
* **Pinned Dock apps:** Edit the `pinnedApps` array in `config/quickshell/components/Dock.qml`.
* **Monitors:** Configure refresh rates and layout with `nwg-displays` — `~/.config/hypr/monitors.lua` is loaded automatically on start and reload.

---

## Syncing Local Changes

Whenever you tweak files in `~/.config`, sync and push with:

```bash
~/Vitrum/sync-from-system.sh
cd ~/Vitrum && git add -A && git commit -m "Update configs" && git push
```

---

## License

Released under the [MIT License](LICENSE).
