<div align="center">

# Vitrum

**Material You & Optical Liquid Glass desktop shell for Hyprland 0.57+ (Lua), Quickshell, and Matugen v4**

![Stars](https://img.shields.io/github/stars/kalugz/Vitrum?style=for-the-badge&color=f9e2af)
![Release](https://img.shields.io/github/v/release/kalugz/Vitrum?style=for-the-badge&color=f38ba8)
![Hyprland](https://img.shields.io/badge/Hyprland-0.57%2B%20Lua-89b4fa?style=for-the-badge)
![Quickshell](https://img.shields.io/badge/Quickshell-QtQuick%20%2F%20QML-a6e3a1?style=for-the-badge)
![Matugen](https://img.shields.io/badge/Matugen-v4%20Material%20You-cba6f7?style=for-the-badge)
![Distros](https://img.shields.io/badge/Distros-Arch%20%7C%20CachyOS%20%7C%20openSUSE%20%7C%20Debian%20%7C%20NixOS%2B-1793d1?style=for-the-badge)
![License](https://img.shields.io/badge/License-MIT-94e2d5?style=for-the-badge)

<br />

https://github.com/user-attachments/assets/f155d662-f362-411c-b06c-55cc94222a2f

<sub>If Vitrum fits your setup, consider leaving a ⭐ so others can discover it.</sub>

</div>

---

## Gallery

<table>
  <tr>
    <td width="50%" align="center">
      <b>Control Center (Liquid Glass)</b><br /><br />
      <img src="https://raw.githubusercontent.com/kalugz/Vitrum/main/screenshots/desktop7.png?v=330" width="100%" alt="Control Center Liquid Glass" />
    </td>
    <td width="50%" align="center">
      <b>Control Center (Frosted Blur)</b><br /><br />
      <img src="https://raw.githubusercontent.com/kalugz/Vitrum/main/screenshots/desktop2.png?v=330" width="100%" alt="Control Center Frosted Blur" />
    </td>
  </tr>
  <tr>
    <td width="50%" align="center">
      <b>Mission Control Overview</b><br /><br />
      <img src="https://raw.githubusercontent.com/kalugz/Vitrum/main/screenshots/desktop11.png?v=330" width="100%" alt="Workspace Overview" />
    </td>
    <td width="50%" align="center">
      <b>3D Wallpaper Carousel &amp; Wallhaven</b><br /><br />
      <img src="https://raw.githubusercontent.com/kalugz/Vitrum/main/screenshots/desktop8.png?v=330" width="100%" alt="3D Wallpaper Carousel" />
    </td>
  </tr>
</table>

<details>
<summary><b>More Screenshots (Welcome Wizard, Settings, Dynamic Island, Launcher, Dock)</b></summary>
<br />
<table>
  <tr>
    <td width="50%" align="center">
      <b>Welcome Wizard</b><br /><br />
      <img src="https://raw.githubusercontent.com/kalugz/Vitrum/main/screenshots/desktop10.png?v=330" width="100%" alt="Welcome Wizard" />
    </td>
    <td width="50%" align="center">
      <b>10-Tab Vitrum Settings</b><br /><br />
      <img src="https://raw.githubusercontent.com/kalugz/Vitrum/main/screenshots/desktop9.png?v=330" width="100%" alt="Vitrum Settings" />
    </td>
  </tr>
  <tr>
    <td width="50%" align="center">
      <b>Dynamic Island — Media &amp; Cava</b><br /><br />
      <img src="https://raw.githubusercontent.com/kalugz/Vitrum/main/screenshots/desktop4.png?v=330" width="100%" alt="Dynamic Island Media" />
    </td>
    <td width="50%" align="center">
      <b>Dynamic Island — Calendar &amp; Weather</b><br /><br />
      <img src="https://raw.githubusercontent.com/kalugz/Vitrum/main/screenshots/desktop5.png?v=330" width="100%" alt="Calendar and Weather" />
    </td>
  </tr>
  <tr>
    <td width="50%" align="center">
      <b>Connected App Launcher</b><br /><br />
      <img src="https://raw.githubusercontent.com/kalugz/Vitrum/main/screenshots/desktop3.png?v=330" width="100%" alt="App Launcher" />
    </td>
    <td width="50%" align="center">
      <b>Live Karaoke Bar &amp; Glass Dock</b><br /><br />
      <img src="https://raw.githubusercontent.com/kalugz/Vitrum/main/screenshots/desktop.png?v=330" width="100%" alt="Clean Desktop and Karaoke Bar" />
    </td>
  </tr>
</table>
</details>

---

## Overview

* **Optical GLSL Liquid Glass + Solid Mode:** Pre-compiled Qt6 Snell's Law refraction shaders (`vitrum_refract.frag.qsb`, IOR 1.50) with live window refraction under the Bar, Dock, and popups. Cycle live (`SUPER + F2`) between **Vitrum Liquid Glass**, **Silk Frosted**, **Optical Lens**, and **Solid (No Blur)** for 0% shader/blur GPU overhead.
* **Lean Footprint (~240 MB PSS, 0% Idle GPU):** Native Hyprland 0.57+ Lua configuration, lazy-loaded overlays, half-res shared wallpaper backdrops, and synced **Game Mode** (`SUPER + F1`) with automatic fullscreen/Gamescope detection that pauses blur, shaders, and `cava`.
* **Bento Control Center & Searchable Settings (`SUPER + Space` / `SUPER + ,`):** Unified card-based UI with live settings search, 2-line quick tiles (including Bluetooth battery % and RMB jumps to settings), native **Monitor/Hz/Scale/VRR & `ddcutil` brightness**, Wi-Fi/BT management, and a **10-band PipeWire EQ** with per-device auto-profiles, unplug recovery, and JSON import/export.
* **Dynamic Island (`SUPER + A`):** Expandable top hub with synced word-by-word karaoke lyrics (LRCLIB), 16-bar `cava` visualizer, Calendar + Weather, Pomodoro + Todo, and active Recording/Bluetooth quick strips.
* **Connected App Launcher (`SUPER + R`):** Fuzzy app search + clickable mode prefixes (`=` calc, `>` shell, `?` web, `~` `fd` files, `@` system actions), attachable to Left, Right, Bottom, or Center edges.
* **3D Wallpaper Carousel & Wallhaven (`SUPER + W`):** Local instant search, favorites, 3D Carousel ↔ Grid view, per-monitor targeting, and built-in Wallhaven browsing.
* **Matugen v4 + 9 Static Themes:** Live recoloring across Hyprland, Quickshell, Kitty, Neovim, Cava, btop, GTK3/4, Qt6, and Firefox, plus static presets (Catppuccin, Tokyo Night, Gruvbox, Nord, Rosé Pine, Dracula, Everforest, Kanagawa).
* **Mission Control & Native Lockscreen:** Live `ScreencopyView` Workspace Overview (`SUPER + Tab`), MRU `Alt + Tab` switcher, and `WlSessionLock` + PAM lockscreen (`SUPER + L`) with media controls.

<details>
<summary><b>Additional Modules & Tooling</b></summary>

* **4-Edge Panel:** Top, Bottom, Left, or Right (`Pills` / `Floating` / `Attached`), 34–48px height, toggleable modules, and multi-distro update counter.
* **Intellihide Dock:** Stays visible on empty workspaces, auto-hides behind windows, with GUI app pin/reorder.
* **8 Draggable Desktop Widgets:** Clock, Weather, System Monitor, Now Playing, Calendar, Focus/Pomodoro, Sticky Note, and Quick Launch Pad with 8px snapping.
* **Utilities:** Right-click desktop menu, live CPU/GPU/VRAM monitor, notification center + DND, clipboard history with HEX color swatches & image previews, Capture & Color Studio (`Print`, `wl-screenrec`/`wf-recorder` + post-shot preview card), live-parsed `binds.lua` Cheat Sheet (`SUPER + /`), and interactive Welcome Wizard (`SUPER + Shift + W`).
* **`vitrum-ctl` CLI:** Control themes, glass mode, Game Mode, EQ, monitors, clean shell restarts, and generate diagnostic reports (`vitrum-ctl --doctor --copy`).
* **PC & Laptop Profiles:** Auto-detects battery, `brightnessctl` OSD, and `power-profiles-daemon` on laptops while keeping desktops uncluttered.

</details>

---

## Supported Distributions & Installation

> [!IMPORTANT]
> Requires **Hyprland 0.57+** (Lua support), **Quickshell**, and **Matugen v4**.

| Distro / Family | Status | Method |
| :--- | :---: | :--- |
| **Arch Linux** | ✅ Tested | Automatic (`pacman`, official `extra`) |
| **CachyOS** | ✅ Tested | Automatic (`pacman`, native distro logo) |
| **EndeavourOS / Garuda / Manjaro / Artix** | ✅ Tested | Automatic (`pacman` + `paru`/`yay`) |
| **openSUSE Tumbleweed / Slowroll** | Supported | Automatic (`zypper`) |
| **Debian / Ubuntu / Pop!_OS / Mint** | Supported | Base packages via `apt` + dependency audit |
| **NixOS / Gentoo / Fedora Atomic** | Supported | Declarative packages + `./install.sh --skip-deps` |
| **Fedora** | ⁉️ Experimental | Base packages via `dnf` + audit |
| **Void Linux** | ⁉️ Experimental | Base packages via `xbps-install` + audit |

### Install

```bash
git clone https://github.com/kalugz/Vitrum.git ~/Vitrum
cd ~/Vitrum
./install.sh
```

The installer backs up existing configs to `~/.local/share/vitrum/backups/` and links Vitrum cleanly via symlinks. Useful flags:

```bash
./install.sh --dry-run                 # preview without modifying files
./install.sh --skip-deps --laptop      # symlink configs only (NixOS / Gentoo / manual deps)
./deps.sh --check-only                 # verify binaries, PipeWire DSP & fonts
./uninstall.sh                         # remove symlinks and optionally restore last backup
```

<details>
<summary><b>NixOS Package Reference (<code>configuration.nix</code>)</b></summary>

```nix
programs.hyprland.enable = true; # Hyprland 0.57+ (Lua)
programs.zsh.enable = true;

environment.systemPackages = with pkgs; [
  quickshell matugen awww
  hyprlock hypridle hyprsunset hyprpicker hyprpolkitagent
  kitty firefox neovim starship fastfetch btop cava
  eza zoxide fzf ripgrep fd
  grim slurp satty wf-recorder cliphist wl-clipboard
  playerctl qt6ct adw-gtk3 nwg-displays ddcutil
  # Laptop optional:
  brightnessctl power-profiles-daemon
];

fonts.packages = with pkgs; [ inter nerd-fonts.jetbrains-mono ];
```

Then deploy configs with `./install.sh --skip-deps`.

</details>

---

## Keybinds

| Shortcut | Action |
| :--- | :--- |
| `SUPER + R` / `D` | App Launcher (`=` calc, `>` shell, `?` web, `~` files, `@` actions) |
| `SUPER + Tab` | Mission Control Overview & Live Window Switcher |
| `SUPER + Space` | Control Center (Wi-Fi/BT, PipeWire mixer, EQ, themes, alerts, clip) |
| `SUPER + A` | Dynamic Island (Media + Cava + Lyrics / Calendar + Weather / Focus) |
| `SUPER + W` | 3D Wallpaper Carousel & Wallhaven Browser |
| `SUPER + ,` | Vitrum Settings (searchable 10-tab GUI) |
| `SUPER + F1` / `F2` | Game Mode / Cycle Glass Mode (`Liquid → Frosted → Solid`) |
| `SUPER + /` | Searchable Keybinds Cheat Sheet |

<details>
<summary><b>All Shortcuts (15 more)</b></summary>

| Shortcut | Action |
| :--- | :--- |
| `SUPER + O` | Focus Pomodoro Timer & Quick Todo |
| `SUPER + Shift + N` | Notification Center & DND |
| `SUPER + Shift + V` | Clipboard Manager (text, HEX swatches, images) |
| `SUPER + .` | Emoji & Nerd Font Icon Picker |
| `SUPER + Escape` | Power Menu (`L` / `S` / `E` / `R` / `P`) |
| `SUPER + I` | About This System & Doctor Report |
| `SUPER + Shift + T` | Toggle Dark ↔ Light Mode |
| `Print` / `SUPER + Shift + P` | Capture & Color Studio HUD |
| `SUPER + Shift + S` | Region Screenshot + Satty Editor |
| `SUPER + G` | Quick Scratchpad / Notes |
| `SUPER + Shift + W` | Welcome & Style Wizard |
| `SUPER + Shift + R` / `Alt + R` | Record Screen / Region |
| `SUPER + Shift + C` | Color Picker (`hyprpicker`) |
| `SUPER + L` | Native Lockscreen (`WlSessionLock` + `hyprlock` fallback) |
| `SUPER + Q` / `B` / `N` | Kitty / Firefox / Neovim |

</details>

---

## CLI, Customization & Updates

* **GUI Settings (`SUPER + ,`):** All layout, glass/solid shaders, themes, widgets, monitors (`nwg-displays` / `monitors.lua`), PipeWire EQ, and Wi-Fi/BT options apply live without editing files.
* **CLI Control:** Run `vitrum-ctl --help` to script themes, glass mode (`vitrum-ctl glass solid|frosted|prism`), Game Mode, or copy a diagnostic report for issues (`vitrum-ctl --doctor --copy`).
* **Safe Updates:** Run `vitrum-update` (or click **Update Vitrum Shell** in **Settings → System**) to pull upstream changes while preserving `state.json`, `todos.json`, active colors, and `monitors.lua`.

---

## License

Released under the [MIT License](LICENSE).
