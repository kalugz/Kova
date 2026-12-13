# Hyprland (Lua) + Quickshell — Material You & Liquid Glass Dotfiles

A modern, cohesive Arch Linux Wayland desktop built around **Hyprland 0.57+ native Lua configuration**, **Quickshell (QtQuick/QML)**, and **Matugen v4** dynamic Material You theming — combining **Hyprland's native Acrylic Liquid Glass optical refraction** with a one-click toggle to classic **Frosted Kawase Blur**.

---

## Highlights

* **Native Hyprland Lua Config (`hyprland.lua`):** Modularized into `env`, `monitors` (auto-loads `nwg-displays`), `autostart`, `appearance`, `input`, `binds`, and `rules`, with Lua-driven **Game Mode** (`SUPER + F1`) and **Liquid Glass ↔ Frosted Blur** (`SUPER + F2`).
* **All-in-One Quickshell Desktop:**
  * **Top Floating Bar:** Arch launcher button, dynamic workspaces, live CPU/RAM/Temp stats (click → `btop`), morphing **Dynamic Island**, `SystemTray` with native context menus, pulsing **Screen Recorder HUD**, PipeWire volume control (scroll + click mute), and notification bell.
  * **Dynamic Island (`SUPER + A`):** 240Hz spring-morphing glass card with two tabs — **Media** (MPRIS controls, rounded album art, clickable progress bar, 16-bar live `cava` PipeWire visualizer) and **Calendar + Weather** (monthly calendar + Open-Meteo live weather).
  * **Control Center (`SUPER + Space`):** 240Hz spring-morphing 3-tab panel — **Panel** (Liquid Glass toggle, Night Light, DND, Dark/Light, PipeWire Speaker & Mic sliders with expandable device switchers, 5 Matugen schemes), **Alerts** (notification history), and **Clipboard** (`cliphist` with live search & image previews).
  * **Serpantinum-Style 3D Wallpaper Carousel (`SUPER + W`):** Slanted 3D `PathView` perspective carousel powered by `awww` + `matugen` live recoloring.
  * **App Launcher (`SUPER + R`):** Spotlight-style launcher with built-in calculator (`=`) and command runner (`>`).
  * **Auto-Hide Liquid Glass Dock:** Smooth bottom-edge hover dock with macOS magnification and live running indicators.
  * **Native Notification Daemon, PipeWire OSD, Power Menu (`SUPER + Esc`), & Searchable Keybinds Cheat Sheet (`SUPER + /`).**
* **Full Matugen v4 Color Pipeline:** One wallpaper updates **Hyprland, Hyprlock, Quickshell, Kitty, Neovim (`lazy.nvim` + `lualine`), Cava, btop, GTK3/4, Qt6 (`qt6ct`), and Firefox (`userChrome.css`)** live.
* **Shell & Terminal:** Zsh + Starship pill prompt + Fastfetch (`arch_small`) synced to Matugen ANSI colors.

---

## Quick Install (Arch Linux)

Everything uses the official Arch `extra` repository — no AUR helper required.

```bash
git clone <your-repo-url> ~/dotfiles
cd ~/dotfiles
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

## Syncing Future Tweaks

Whenever you tweak files in `~/.config`, run:

```bash
~/dotfiles/sync-from-system.sh
cd ~/dotfiles && git add -A && git commit -m "Update dotfiles"
```
