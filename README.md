<div align="center">

# Kova

**Material 3 Expressive desktop shell for Hyprland 0.57+ (Lua) and Quickshell**

![Stars](https://img.shields.io/github/stars/kalugz/Kova?style=flat-square&color=f9e2af)
![Release](https://img.shields.io/github/v/release/kalugz/Kova?style=flat-square&color=f38ba8)
![Hyprland](https://img.shields.io/badge/Hyprland-0.57%2B%20Lua-74c7ec?style=flat-square)
![Quickshell](https://img.shields.io/badge/Quickshell-Qt6%20%2F%20QML-a6e3a1?style=flat-square)
![Matugen](https://img.shields.io/badge/Matugen-v4%20Material%20You-cba6f7?style=flat-square)
![License](https://img.shields.io/badge/License-MIT-94e2d5?style=flat-square)

<br />

<img src="screenshots/kova-desktop.png" width="100%" alt="Kova Desktop Showcase" />

</div>

---

## Architecture

Kova is a ground-up v4 redesign focused on pure **Material 3 Expressive** tonal layering, **zero-seam 4-edge bar docking**, and deep live customization — running on native Hyprland Kawase blur (**Frosted**) or **Solid Matte** (`0%` idle GPU, `~224 MB PSS` on dual high-refresh monitors).

* **Seamless 4-Edge Sculpted Docking (`Top / Bottom / Left / Right`):** In **Sculpted (`crown`)** and **Attached** bar modes, Control Center, Kova Hub, Audio/EQ, and System Monitor render directly inside the same Wayland `PanelWindow` as the bar (`mask: Region` multi-region click-through) — so Hyprland runs **one single live Kawase blur pass** across the bar and docked drawer with `0.0px` seam while still live-blurring real windows underneath.
* **Pure Frosted Blur & Solid Matte (6 Presets + Full Tuning):** Switch live (`SUPER + F2`) between **Frosted** (native Kawase `variant = 0`) and **Solid** (opaque matte, `0%` blur GPU), or pick from 6 presets (**Airy**, **Silk**, **Velvet**, **Smoked**, **Vivid**, **Solid**) with live Radius, Passes (`1–5`), Opacity, Vibrancy, Contrast, Brightness, and Grain controls.
* **Deep Customization in Kova Studio (`SUPER + ,`):**
  * **Bar & Workspace Layout:** Drag-free `Left / Center / Right` module slot transfer and ordering, **Morphing Bars / Roman / Numbers** workspace styles, **Sculpted Screen Frame Corners** toggle, and independent **Attached vs Floating** popup style.
  * **Appearance & Motion Profiles:** Live **Compact / Comfortable** density, **Sharp / Soft / Pill** corner geometry, live **UI & Mono Font** pickers, and synced **Instant (0ms) / Snappy / Smooth** motion curves across Quickshell and Hyprland.
  * **Color Studio:** Matugen v4 adaptive wallpaper palette + 9 built-in themes + **Custom Accent HEX** override with 10 swatches and **Accent Vibrancy (`65–135%`)**.
  * **Asymmetric Control Center (`SUPER + Space`):** Hero Wi-Fi/BT duo, 5 shape-morphing Circle↔Squircle quick toggles, adaptive Now-Playing / live CPU-RAM strip, audio mixer/EQ, and up to 6 customizable quick actions from a 12-action catalog.
* **Zero-Shader Radial Wheel (`SUPER + X`) & Kova Loupe (`SUPER + Z`):** Cursor-centered 8-slice 2D Canvas radial wheel (`1–8` / mouse flick) and a physical magnifying loupe (`2×–12×`) with live `HEX / RGB / OKLCH` sampling and a 2-point pixel distance + angle ruler.

---

## Gallery

<table>
  <tr>
    <td width="50%" align="center">
      <b>Sculpted Bar &amp; Docked Control Center</b><br /><br />
      <img src="screenshots/kova-control-center.png" width="100%" alt="Kova Sculpted Bar and Control Center" />
    </td>
    <td width="50%" align="center">
      <b>Kova Studio Settings</b><br /><br />
      <img src="screenshots/kova-studio.png" width="100%" alt="Kova Studio Settings" />
    </td>
  </tr>
  <tr>
    <td width="50%" align="center">
      <b>Kova Hub (Media / Calendar / Focus)</b><br /><br />
      <img src="screenshots/kova-hub.png" width="100%" alt="Kova Hub" />
    </td>
    <td width="50%" align="center">
      <b>Kova Radial Wheel (SUPER + X)</b><br /><br />
      <img src="screenshots/kova-radial-wheel.png" width="100%" alt="Kova Radial Wheel" />
    </td>
  </tr>
</table>

---

## Modules

* **4-Edge Bar (`Sculpted / Attached / Floating / Pills`):** Horizontal and vertical rails with morphing workspace capsules, CPU/RAM micro-meters, two-tone mono clock, system tray, and multi-distro update pill.
* **Kova Hub (`SUPER + A`):** MPRIS controls, split-track scrubber, synced karaoke lyrics (LRCLIB), 16-bar `cava` visualizer, Calendar + Open-Meteo Weather, Pomodoro Focus + Quick Todo, and Recording/Bluetooth quick strips.
* **Control Center & 10-Band PipeWire EQ (`SUPER + Space`):** Wi-Fi/BT management (with Bluetooth battery %), per-app PipeWire mixer, 10-band filter-chain EQ with per-device auto-profiles, unplug recovery, and JSON import/export, plus Alerts & Clipboard tabs.
* **Kova Studio (`SUPER + ,`):** Live instant search across Appearance/Blur, Panel/Dock/Slots, Widgets (8 draggable desktop widgets), Audio/EQ, native Hyprland Display/Hz/Scale/VRR + `ddcutil` brightness, Wi-Fi/BT, Weather, and System tools.
* **Launcher, Overview & Lockscreen:** Fuzzy command palette (`SUPER + R` with `=` calc, `>` shell, `?` web, `~` `fd` files, `@` actions, dockable to Left/Right/Bottom/Center), live `ScreencopyView` Workspace Overview (`SUPER + Tab`) + MRU `Alt + Tab`, 3D Wallpaper Carousel + Wallhaven (`SUPER + W`), Capture & Color Studio (`Print`), Scratchpad (`SUPER + G`), and native `WlSessionLock` + PAM lockscreen (`SUPER + L`).
* **Synced Game Mode (`SUPER + F1`):** Automatic fullscreen/Gamescope detection that pauses blur, animations, and `cava`, restoring exact user appearance settings on exit.

---

## Installation

> [!IMPORTANT]
> Requires **Hyprland 0.57+** (native Lua config support), **Quickshell**, and **Matugen v4**.

| Distro / Family | Status | Install |
| :--- | :---: | :--- |
| **Arch / CachyOS / EndeavourOS / Garuda / Manjaro / Artix** | Tested | Automatic (`pacman` + `paru`/`yay`) |
| **Fedora** | Tested | Automatic (`dnf` + COPR) |
| **NixOS** | Tested | Declarative packages + `./install.sh --skip-deps` |
| **openSUSE Tumbleweed / Slowroll** | Tested | Automatic (`zypper` + OBS) |
| **Debian / Ubuntu / Pop!_OS / Mint** | Supported | Base packages (`apt`) + dependency check |
| **Gentoo / Fedora Atomic** | Supported | Declarative / manual packages + `./install.sh --skip-deps` |
| **Void Linux** | Experimental | Base packages + dependency check |

```bash
git clone https://github.com/kalugz/Kova.git ~/Kova
cd ~/Kova
./install.sh
```

Existing configs are backed up to `~/.local/share/kova/backups/` before linking via symlinks. Useful flags:

```bash
./install.sh --dry-run                 # preview without modifying files
./install.sh --skip-deps --laptop      # symlink configs only (NixOS / Gentoo / manual deps)
./deps.sh --check-only                 # check binaries, PipeWire DSP & fonts
./uninstall.sh                         # remove symlinks and optionally restore last backup
```

<details>
<summary>NixOS package list (<code>configuration.nix</code>)</summary>

```nix
programs.hyprland.enable = true; # Hyprland 0.57+ (Lua)
programs.zsh.enable = true;

environment.systemPackages = with pkgs; [
  quickshell matugen awww
  hyprlock hypridle hyprsunset hyprpicker hyprpolkitagent
  kitty firefox nemo neovim starship fastfetch btop cava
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
| `SUPER + R` / `D` | Command Palette (`=` calc, `>` shell, `?` web, `~` files, `@` actions) |
| `SUPER + Space` | Control Center (connectivity, morph toggles, mixer, EQ, custom actions) |
| `SUPER + A` | Kova Hub (Media + Cava + Lyrics / Calendar + Weather / Focus) |
| `SUPER + X` | Kova Radial Wheel (8-slice 2D Canvas radial menu) |
| `SUPER + Z` | Kova Loupe (`2×–12×` lens, HEX/RGB/OKLCH, 2-point px ruler) |
| `SUPER + Tab` | Workspace Overview & Live Window Switcher |
| `SUPER + W` | 3D Wallpaper Carousel & Wallhaven Browser |
| `SUPER + ,` | Kova Studio Settings |
| `SUPER + F1` / `F2` | Game Mode / Toggle Frosted Blur ↔ Solid Matte |
| `SUPER + /` | Live Keybinds Cheat Sheet (parsed from `binds.lua`) |

<details>
<summary>All other shortcuts</summary>

| Shortcut | Action |
| :--- | :--- |
| `SUPER + O` | Focus Pomodoro Timer & Todo |
| `SUPER + G` | Quick Scratchpad / Notes |
| `SUPER + Shift + N` | Notification Center & DND |
| `SUPER + Shift + V` | Clipboard History |
| `SUPER + .` | Emoji & Nerd Font Picker |
| `SUPER + Escape` | Power Menu (`L` / `S` / `E` / `R` / `P`) |
| `SUPER + I` | About This System (auto-detects distro) |
| `SUPER + Shift + T` | Toggle Dark / Light Mode |
| `SUPER + Shift + W` | Welcome Wizard |
| `Print` / `SUPER + Shift + P` | Capture & Color Studio HUD |
| `SUPER + Shift + S` | Region Screenshot + Satty |
| `SUPER + Shift + R` / `Alt + R` | Record Screen / Region |
| `SUPER + Shift + C` | Color Picker (`hyprpicker`) |
| `SUPER + L` | Native Lockscreen (`WlSessionLock` + `hyprlock` fallback) |
| `SUPER + Q` / `B` / `N` | Kitty / Firefox / Neovim |

</details>

---

## CLI & Updates

* **`kova-ctl`** (`vitrum-ctl` symlinked for compatibility):
  * `kova-ctl surface <frosted|solid|toggle>` — toggle Frosted Blur ↔ Solid Matte
  * `kova-ctl bar <crown|attached|floating|pills>` & `kova-ctl pos <top|bottom|left|right>` — live bar geometry
  * `kova-ctl theme <preset|list>`, `kova-ctl mode <dark|light|toggle>`, `kova-ctl gamemode`, `kova-ctl restart`
  * `kova-ctl --doctor --copy` — generate and copy a full diagnostic report (distros, monitors, PSS RAM, GPU %, PipeWire DSP, binaries)
* **Safe updates:** Run `kova-update` (or `vitrum-update`) to pull updates while preserving `state.json`, `todos.json`, `notes.txt`, active colors, and `monitors.lua`.

---

## License

Released under the [MIT License](LICENSE).
