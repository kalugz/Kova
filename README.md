<div align="center">

# Vitrum

**Material You & Native Liquid Glass desktop for Hyprland (Lua) + Quickshell + Matugen v4**

![Hyprland](https://img.shields.io/badge/Hyprland-0.57%2B%20Lua-89b4fa?style=for-the-badge)
![Quickshell](https://img.shields.io/badge/Quickshell-QtQuick%20%2F%20QML-a6e3a1?style=for-the-badge)
![Matugen](https://img.shields.io/badge/Matugen-v4%20Material%20You-cba6f7?style=for-the-badge)
![Arch Linux](https://img.shields.io/badge/Arch%20Linux-extra%20only-1793d1?style=for-the-badge)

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

| Auto-Hide Liquid Glass Dock | Clean Desktop & Floating Bar |
| :---: | :---: |
| ![Liquid Glass Dock](screenshots/desktop4.png) | ![Clean Desktop](screenshots/desktop.png) |

---

## Highlights

* **Native Hyprland 0.57+ Lua Config (`hyprland.lua`):** Clean modular architecture (`env`, `monitors` with `nwg-displays` auto-load, `autostart`, `appearance`, `input`, `binds`, `rules`) with one-key **Game Mode** (`SUPER + F1`) and live **Liquid Glass (`acrylic`) ↔ Frosted Blur (`kawase`)** switching (`SUPER + F2`).
* **All-in-One Quickshell Desktop:**
  * **Floating Top Bar:** Arch launcher button, dynamic workspaces, live CPU/RAM/Temp pill (click → `btop`), morphing **Dynamic Island**, `SystemTray` with native D-Bus menus, pulsing **Screen Recorder HUD**, PipeWire volume wheel control, and notification bell.
  * **Dynamic Island (`SUPER + A`):** 240Hz spring-morphing glass card with two tabs — **Media** (MPRIS controls, rounded album art, clickable progress bar, 16-bar live `cava` PipeWire visualizer) and **Calendar + Weather** (monthly calendar + Open-Meteo live weather).
  * **Control Center (`SUPER + Space`):** 240Hz spring-morphing 3-tab panel — **Panel** (Liquid Glass ↔ Frosted Blur, Night Light, DND, Dark/Light, PipeWire Speaker & Mic sliders with expandable device switchers, 5 Matugen schemes), **Alerts** (notification history), and **Clip** (`cliphist` with live search & image previews).
  * **3D Wallpaper Carousel (`SUPER + W`):** Serpantinum-style slanted 3D `PathView` perspective carousel powered by `awww` + live `matugen` recoloring.
  * **App Launcher (`SUPER + R`):** Spotlight-style launcher with built-in calculator (`=`) and shell runner (`>`).
  * **Auto-Hide Liquid Glass Dock:** Bottom-edge hover dock with macOS magnification and live running indicators.
  * **Native Notification Daemon, PipeWire OSD, Power Menu (`SUPER + Esc`), & Searchable Keybinds Cheat Sheet (`SUPER + /`).**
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
| `SUPER + R` / `D` | App Launcher (`=` calculator, `>` shell command) |
| `SUPER + Space` | Control Center (audio devices, themes, clipboard) |
| `SUPER + A` | Dynamic Island (Media + Cava / Calendar + Weather) |
| `SUPER + W` | 3D Wallpaper Carousel (Serpantinum style) |
| `SUPER + Shift + N` | Notification Center (history + DND) |
| `SUPER + Shift + V` | Clipboard Manager (text + image previews) |
| `SUPER + Escape` | Power Menu (`L` / `S` / `E` / `R` / `P`) |
| `SUPER + /` | Searchable Keybinds Cheat Sheet |
| `SUPER + F1` / `F2` | Game Mode / Liquid Glass ↔ Frosted Blur |
| `SUPER + Shift + T` | Toggle Dark ↔ Light mode |
| `Print` / `SUPER + Shift + S` | Region Screenshot + Satty editor |
| `SUPER + Shift + R` / `Alt + R` | Record Screen / Region (`wf-recorder`) |
| `SUPER + Shift + C` | Color Picker (`hyprpicker`) |
| `SUPER + L` | Lock Screen (`hyprlock`) |
| `SUPER + Q` / `B` / `N` | Kitty / Firefox / Neovim |

---

## Syncing Local Changes

Whenever you tweak files in `~/.config`, sync and push with:

```bash
~/Vitrum/sync-from-system.sh
cd ~/Vitrum && git add -A && git commit -m "Update configs" && git push
```
