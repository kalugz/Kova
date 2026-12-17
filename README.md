<div align="center">

# Vitrum

**Material You & Native Liquid Glass desktop shell for Hyprland 0.57+ (Lua), Quickshell, and Matugen v4**

![Stars](https://img.shields.io/github/stars/kalugz/Vitrum?style=for-the-badge&color=f9e2af)
![Release](https://img.shields.io/github/v/release/kalugz/Vitrum?style=for-the-badge&color=f38ba8)
![Hyprland](https://img.shields.io/badge/Hyprland-0.57%2B%20Lua-89b4fa?style=for-the-badge)
![Quickshell](https://img.shields.io/badge/Quickshell-QtQuick%20%2F%20QML-a6e3a1?style=for-the-badge)
![Matugen](https://img.shields.io/badge/Matugen-v4%20Material%20You-cba6f7?style=for-the-badge)
![Distros](https://img.shields.io/badge/Distros-Arch%20%7C%20CachyOS%20%7C%20openSUSE%20%7C%20Debian%20%7C%20NixOS%2B-1793d1?style=for-the-badge)
![License](https://img.shields.io/badge/License-MIT-94e2d5?style=for-the-badge)

<br />

https://github.com/user-attachments/assets/f155d662-f362-411c-b06c-55cc94222a2f

<sub>If Vitrum looks good on your setup, consider leaving a ⭐ so others can find it.</sub>

</div>

---

## Gallery

| Control Center (Liquid Glass) | Control Center (Frosted Blur) |
| :---: | :---: |
| ![Control Center Liquid Glass](screenshots/desktop7.png) | ![Control Center Frosted Blur](screenshots/desktop2.png) |

| Mission Control Workspace Overview | 3D Wallpaper Carousel & Wallhaven |
| :---: | :---: |
| ![Workspace Overview](screenshots/desktop11.png) | ![3D Wallpaper Carousel](screenshots/desktop8.png) |

<details>
<summary><b>More Screenshots (Welcome Wizard, Settings, Dynamic Island, Launcher, Dock)</b></summary>

<br />

| Interactive Welcome Wizard | 10-Tab Vitrum Settings |
| :---: | :---: |
| ![Welcome Wizard](screenshots/desktop10.png) | ![Vitrum Settings](screenshots/desktop9.png) |

| Dynamic Island — Calendar & Weather | Raycast-Style Super-Launcher |
| :---: | :---: |
| ![Calendar & Weather](screenshots/desktop5.png) | ![Super-Launcher](screenshots/desktop3.png) |

| Live Karaoke Bar & Glass Dock | Clean Desktop & Smart Dock |
| :---: | :---: |
| ![Live Karaoke Bar & Dock](screenshots/desktop4.png) | ![Clean Desktop](screenshots/desktop.png) |

</details>

---

## Highlights

* **Custom Qt6 GLSL Liquid Glass Engine + Solid Mode:** Pre-compiled Snell's Law optical refraction shaders (`vitrum_refract.frag.qsb`, `vitrum_glass.frag.qsb`, IOR 1.50) with **real-time live window refraction underneath the Bar, Dock & Popups**, 4 surface modes (**Solid No-Blur** for 0% shader/blur GPU, **Silk Frosted**, **Vitrum Liquid Glass**, **Optical Lens**), 4 presets, tunable RGB dispersion, live cycling (`SUPER + F2`), and **synced Game Mode (`SUPER + F1`)** with automatic fullscreen/Gamescope detection that pauses blur, shaders & `cava`.
* **Native Hyprland 0.57+ Lua + Lean Footprint (~235 MB PSS on Dual Monitors):** Lazy-loaded popups, primary-monitor default Dock (`dockAllMonitors` toggle), `vfr` + `direct_scanout`, and clean Lua config structure.
* **Mission Control & Live `Alt + Tab`:** Workspace overview (`SUPER + Tab`) and a fast MRU window switcher with live `ScreencopyView` thumbnails.
* **Dynamic Island (`SUPER + A`):** Click-activated (and fully removable) top island with synced karaoke lyrics (LRCLIB), `cava` visualizer, Calendar + Weather, and Pomodoro/Todo tabs.
* **3D Wallpaper Carousel & Wallhaven (`SUPER + W`):** Instant local search, favorites, 3D Carousel ↔ Grid toggle, per-monitor wallpaper targeting (synced with each monitor's refraction backdrop), and built-in Wallhaven browsing.
* **10-Tab GUI Settings & Control Center (`SUPER + ,` / `SUPER + Space`):** Configure panel/dock layout, glass/solid mode, native **Monitor/Hz/Scale/VRR & `ddcutil` brightness**, Wi-Fi/Bluetooth, PipeWire per-app mixer, and a **10-band PipeWire Equalizer** with per-device auto-profiles, hotplug recovery, and JSON import/export.
* **Matugen v4 + 9 Built-in Themes:** Dynamic recoloring for Hyprland, Quickshell, Kitty, Neovim, Cava, btop, GTK3/4, Qt6, and Firefox, plus static presets (Tokyo Night, Catppuccin, Gruvbox, Nord, etc.).
* **Connected App Launcher & Native Lockscreen:** Raycast-style fuzzy launcher (`SUPER + R` with calc/web/file/shell modes) attachable to Left/Right/Bottom/Center edges, plus a native `WlSessionLock` glass lockscreen (`SUPER + L`).

<details>
<summary><b>More Shell Modules (Panel, Dock, Widgets, Welcome Wizard, Utilities)</b></summary>

* **4-Edge Panel:** Top, Bottom, Left, or Right (`Pills` / `Floating Bar` / `Attached Edge`), 34–48px height, toggleable modules, and a multi-distro System Updates pill.
* **Smart Intellihide Dock:** Visible on empty workspaces, auto-hides behind windows, magnifies on hover, with GUI pin/reorder.
* **8 Draggable Desktop Widgets:** Hero Clock, Weather, System Monitor, Now Playing, Mini Calendar, Focus/Pomodoro, Sticky Note, and Quick Launch Pad with 8px magnetic snapping.
* **Interactive Welcome Wizard (`SUPER + Shift + W`):** 3-step onboarding for language, Desktop PC vs Laptop profile, blur style, panel layout, theme, and weather city.
* **Built-in System Tools & `vitrum-ctl` CLI:** Right-click Glass Desktop Context Menu, live CPU/GPU/VRAM Task Monitor, Native Notification Daemon (`SUPER + Shift + N`), Smart Clipboard with HEX color swatches (`SUPER + Shift + V`), Capture & Color Studio HUD with post-shot preview card & `wl-screenrec`/`wf-recorder` (`Print`), dynamic `binds.lua` Keybinds Cheat Sheet (`SUPER + /`), and `vitrum-ctl --doctor` diagnostic helper.
* **Desktop PC & Laptop Profiles:** Laptops automatically get Battery HUD, brightness OSD (`brightnessctl`), and Power Profiles; desktops stay clean.
* **Terminal Setup:** Zsh (multi-distro plugin paths) + Starship + Fastfetch synced to your active color scheme.

</details>

---

## Supported Distributions & Installation

> [!IMPORTANT]
> Vitrum requires **Hyprland 0.57+** (native Lua config support), **Quickshell**, and **Matugen v4**.

Vitrum auto-detects your distro from `/etc/os-release` and adapts the installer, shell plugin paths, Fastfetch logo, panel icons, and About popup automatically.

| Distro / Family | Status | Install Method |
| :--- | :---: | :--- |
| **Arch Linux** | ✅ Tested | Automatic (`pacman`, official `extra` repo) |
| **CachyOS** | ✅ Tested | Automatic (`pacman`, CachyOS repos + native logo) |
| **EndeavourOS / Garuda / Manjaro / Artix** | Supported | Automatic (`pacman` + `paru`/`yay` fallback) |
| **openSUSE Tumbleweed / Slowroll** | Supported | Automatic (`zypper`) |
| **Debian / Ubuntu / Pop!_OS / Mint** | Supported | Base packages via `apt` + readiness check for Hyprland 0.57+ / Quickshell / Matugen |
| **Void Linux** | Supported | Base packages via `xbps-install` + readiness check |
| **NixOS / Gentoo / Fedora Atomic** | Supported | Declarative packages + `./install.sh --configs-only` |
| **Fedora / Nobara / Ultramarine** | ❌ Not supported yet | Planned |

### Quick Install

```bash
git clone [https://github.com/kalugz/Vitrum.git](https://github.com/kalugz/Vitrum.git) ~/Vitrum
cd ~/Vitrum
chmod +x install.sh
./install.sh
```

Already installed Hyprland 0.57+, Quickshell, and Matugen manually (or on NixOS / Gentoo)? Pass `--configs-only` (and optionally `--desktop` or `--laptop`):

```bash
./install.sh --configs-only --laptop
```

To safely revert and restore your previous configs (once `uninstall.sh` is in your repo):

```bash
./uninstall.sh
```

<details>
<summary><b>NixOS Quick Setup Snippet (<code>configuration.nix</code>)</b></summary>

Add the core packages to your `configuration.nix` (or Home Manager), rebuild, and deploy configs with `./install.sh --configs-only`:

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

</details>

<details>
<summary><b>Core Dependencies Overview (Manual / NixOS / Gentoo)</b></summary>

* **Compositor & Shell:** `hyprland` (0.57+ with Lua support), `quickshell`, `matugen` (v4)
* **Wallpapers & Visuals:** `awww` (or `swww`), `cava`, `qt6ct`, `adw-gtk-theme`, `nwg-displays`
* **Utilities & Media:** `pipewire`, `wireplumber`, `cliphist`, `wl-clipboard`, `fd`, `wf-recorder`, `grim`, `slurp`, `satty`, `hyprpicker`, `hyprlock`, `hypridle`, `hyprsunset`, `playerctl`
* **Laptop Extras (optional):** `brightnessctl`, `power-profiles-daemon`
* **Terminal & Apps:** `kitty`, `zsh`, `starship`, `fastfetch`, `btop`, `neovim`, `firefox`

</details>

---

## Keybinds

| Shortcut | Action |
| :--- | :--- |
| `SUPER + R` / `D` | Super-Launcher (`=` calc, `>` cmd, `?` web, `~` files, `@` actions) |
| `SUPER + Tab` | Mission Control Workspace Overview & Live Window Switcher |
| `SUPER + Space` | Control Center (Wi-Fi/BT, PipeWire mixer, 10-band EQ, themes) |
| `SUPER + A` | Dynamic Island (Media + Cava / Calendar + Weather / Focus) |
| `SUPER + W` | 3D Wallpaper Carousel & Wallhaven Browser |
| `SUPER + ,` | Vitrum Settings (10-tab GUI) |
| `SUPER + F1` / `F2` | Game Mode / Toggle Liquid Glass ↔ Frosted Blur |
| `SUPER + /` | Searchable Keybinds Cheat Sheet |

<details>
<summary><b>All Shortcuts (15 more)</b></summary>

| Shortcut | Action |
| :--- | :--- |
| `SUPER + O` | Focus / Pomodoro Timer & Quick Todo |
| `SUPER + Shift + N` | Notification Center (history + DND) |
| `SUPER + Shift + V` | Clipboard Manager (text + image previews) |
| `SUPER + .` | Emoji & Nerd Font Icon Picker |
| `SUPER + Escape` | Power Menu (`L` / `S` / `E` / `R` / `P`) |
| `SUPER + I` | About This System (or right-click Distro logo) |
| `SUPER + Shift + T` | Toggle Dark ↔ Light mode |
| `Print` / `SUPER + Shift + P` | Capture & Color Studio HUD (Screenshot, Record, HEX History) |
| `SUPER + Shift + S` | Instant Region Screenshot + Satty editor |
| `SUPER + G` | Quick Glass Scratchpad / Notes (auto-saved) |
| `SUPER + Shift + W` | Interactive Welcome & Style Wizard |
| `SUPER + Shift + R` / `Alt + R` | Record Screen / Region (`wf-recorder`) |
| `SUPER + Shift + C` | Color Picker (`hyprpicker`) |
| `SUPER + L` | Native Liquid Glass Lockscreen (`WlSessionLock` + `hyprlock` fallback) |
| `SUPER + Q` / `B` / `N` | Kitty / Firefox / Neovim |

</details>

---

## Customization & Updates

* **Live GUI Settings:** Press `SUPER + ,` to adjust bar/dock layout, glass refraction, blur, rounding, themes, desktop widgets, 10-band PipeWire EQ, Wi-Fi/BT, and day/night schedules.
* **GPU Performance Tip:** Frosted Blur (`kawase`) is enabled by default for lower GPU usage; press `SUPER + F2` anytime to switch live to `acrylic` Liquid Glass refraction.
* **Wallpapers:** Drop images into `~/Pictures/Wallpapers` or download directly from the built-in Wallhaven tab (`SUPER + W`).
* **Safe Updates:** Run `vitrum-update` (or `vitrum-update --check`, or click **Update Vitrum Shell** in **Settings → System**) to pull updates while keeping your `state.json`, `todos.json`, active colors, and `monitors.lua`.
* **Monitors:** Configure refresh rates and layout with `nwg-displays` — `~/.config/hypr/monitors.lua` loads automatically on start and reload.

---

## License

Released under the [MIT License](LICENSE).
