<div align="center">

# Vitrum

**Material You & Native Liquid Glass desktop for Hyprland (Lua) + Quickshell + Matugen v4**

![Hyprland](https://img.shields.io/badge/Hyprland-0.57%2B%20Lua-89b4fa?style=for-the-badge)
![Quickshell](https://img.shields.io/badge/Quickshell-QtQuick%20%2F%20QML-a6e3a1?style=for-the-badge)
![Matugen](https://img.shields.io/badge/Matugen-v4%20Material%20You-cba6f7?style=for-the-badge)
![Distro](https://img.shields.io/badge/Arch%20%26%20CachyOS-Ready-1793d1?style=for-the-badge)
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

* **Native Hyprland 0.57+ Lua Config (`hyprland.lua`):** Modular architecture (`env`, `monitors` with `nwg-displays` auto-load, `autostart`, `appearance`, `input`, `binds`, `rules`) with one-key **Game Mode** (`SUPER + F1`) and live **Liquid Glass (`acrylic`) ↔ Frosted Blur (`kawase`)** switching (`SUPER + F2`).
* **Floating Top Bar:** Arch launcher button (RMB → About), dynamic workspaces, live CPU/RAM/Temp pill (click → `btop`), morphing **Dynamic Island**, `SystemTray` with native D-Bus menus, live **Pomodoro Focus HUD**, pulsing **Screen Recorder HUD**, Wi-Fi/Bluetooth status, PipeWire volume wheel control, and notification bell.
* **Dynamic Island (`SUPER + A`):** 240Hz spring-morphing 3-tab glass card — **Media** (MPRIS controls, rounded album art, clickable seek bar, 16-bar live `cava` visualizer), **Calendar + Weather** (monthly grid + Open-Meteo live weather), and **Focus (`SUPER + O`)** (Pomodoro 25/5/15 timer + persistent Quick Todo).
* **Control Center (`SUPER + Space`):** 3-tab morphing panel — **Panel** (Wi-Fi & Bluetooth tiles, Liquid Glass ↔ Frosted Blur, Night Light, DND, Dark/Light, PipeWire Speaker & Mic sliders with device switchers, inline **Per-App Volume Mixer**, **10-Band EQ** toggle, 5 Matugen schemes), **Alerts** (notification history), and **Clip** (`cliphist` text/image history, **Emoji Picker**, and **Nerd Font Icon Picker**).
* **10-Tab Vitrum Settings (`SUPER + ,`):** Full GUI for **Glass & Layout**, **Theme & Walls** (Matugen swatches, **Auto-Slideshow**, **Auto Day/Night**), **Bar & Dock**, **Desktop Widgets**, **Audio & Mixer**, **Equalizer** (10-Band PipeWire DSP EQ with spline curve & 7 presets), **Display & Night** (`nwg-displays` + warmth schedule), **Wi-Fi & Bluetooth** (`nmcli` + `bluetoothctl`), **Weather & Region**, and **System**.
* **5 Draggable Desktop Layer Widgets (`WlrLayer.Bottom`):** Independent **Hero Clock**, **Weather**, **System Monitor**, **Now Playing**, and **Mini Calendar** cards — drag anywhere directly on the desktop with magnetic 8px snapping, click-through empty space (`Region` mask), and persistent layout.
* **Mission Control Overview (`SUPER + Tab`):** Wide Liquid Glass window switcher with **live real-time `ScreencopyView` previews**, workspace filter pills, instant search, keyboard navigation, and one-click window closing.
* **3D Wallpaper Carousel & Wallhaven (`SUPER + W`):** Serpantinum-style slanted 3D `PathView` carousel for local wallpapers + built-in **Wallhaven Online** browser to search, download to `~/Pictures/Wallpapers`, and apply via `awww` + `matugen` in one click.
* **Raycast-Style Super-Launcher (`SUPER + R`):** Fuzzy app search + built-in **Calculator (`=`)**, **Shell Runner (`>`)**, **Web Search (`?`)** (Google/YouTube/Arch Wiki/GitHub), **Instant File Finder (`~`)** via `fd`, and **Quick Actions (`@`)**.
* **Native Liquid Glass Lockscreen (`SUPER + L`):** Built directly in Quickshell via `WlSessionLock` + `PamContext` — blurred wallpaper, Hero Clock, weather, live **Media controls**, shake feedback on wrong password, and power actions (with automatic `hyprlock` fallback).
* **Smart Intellihide Dock & Native Daemons:** Auto-hiding Liquid Glass dock with macOS magnification, plus native Notification Daemon, PipeWire OSD, Power Menu (`SUPER + Esc`), About This System (`SUPER + I`), and searchable Keybinds Cheat Sheet (`SUPER + /`).
* **Full Matugen v4 Color Pipeline:** One wallpaper dynamically recolors **Hyprland, Hyprlock, Quickshell, Kitty, Neovim (`lazy.nvim` + `alpha-nvim` + `lualine`), Cava, btop, GTK3/4, Qt6 (`qt6ct`), and Firefox (`userChrome.css`)** live, paired with Zsh + Starship + Fastfetch.

---

## Quick Install (Arch Linux & CachyOS)

> [!IMPORTANT]
> **Back up your existing dotfiles before running `install.sh`!**
> The installer deploys configs to `~/.config/` and `~/.zshrc`. Run `cp -r ~/.config ~/.config.bak` first if you want to keep your previous setup safe.

Designed for **Arch Linux** and Arch-based distributions (**CachyOS**, **EndeavourOS**). Most packages install straight from official repositories (or Chaotic-AUR on CachyOS):

```bash
git clone [https://github.com/kalugz/Vitrum.git](https://github.com/kalugz/Vitrum.git) ~/Vitrum
cd ~/Vitrum
chmod +x install.sh
./install.sh
chsh -s /usr/bin/zsh
