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

<!-- TODO: add a short demo video/GIF here (Hub, Control Center, Radial Wheel in motion) -->

</div>

---

## Why Kova

Kova is a ground-up v4 redesign built around **Material 3 Expressive** tonal layering, **seamless 4-edge bar docking** and deep live customization. It runs on native Hyprland Kawase blur (**Frosted**) or **Solid Matte** (`0%` idle GPU, `~224 MB PSS` on dual high-refresh monitors).

> [!NOTE]
> **Coming from Vitrum?** Vitrum was renamed to Kova and fully redesigned. After updating, the old `vitrum-ctl` and `vitrum-update` commands no longer work; use `kova-ctl` and `kova-update` instead. If you cloned the old repo, point it at the new URL:
> `git remote set-url origin https://github.com/kalugz/Kova.git`

---

## Features

- **Seamless 4-edge docking** (`Top / Bottom / Left / Right`): in **Sculpted (`crown`)** and **Attached** modes, Control Center, Kova Hub, Audio/EQ and System Monitor live inside the bar's own `PanelWindow`. Hyprland runs a single Kawase blur pass over bar and drawer, with a `0.0px` seam.
- **Frosted Blur or Solid Matte:** switch live with `SUPER + F2`. Six presets (**Airy, Silk, Velvet, Smoked, Vivid, Solid**) plus live Radius, Passes (`1–5`), Opacity, Vibrancy, Contrast, Brightness and Grain.
- **Kova Hub (`SUPER + A`):** a Dynamic Island–style hub with media controls, synced karaoke lyrics, `cava`, calendar, weather and Pomodoro.
- **Kova Studio (`SUPER + ,`):** change almost everything without touching config files: bar layout, density, corner geometry, fonts, motion curves and colors.
- **Color Studio:** Matugen v4 wallpaper palette, 9 built-in themes, custom accent HEX and Accent Vibrancy (`65–135%`).
- **Asymmetric Control Center (`SUPER + Space`):** Wi-Fi/BT, shape-morphing quick toggles, per-app mixer, 10-band EQ and up to 6 customizable quick actions.
- **Radial Wheel (`SUPER + X`) & Loupe (`SUPER + Z`):** an 8-slice radial menu, plus a `2×–12×` magnifier with `HEX / RGB / OKLCH` sampling and a pixel ruler.

<details>
<summary>More about Kova Studio</summary>

- **Bar & workspaces:** `Left / Center / Right` slot ordering, **Morphing Bars / Roman / Numbers** workspace styles, **Sculpted Screen Frame Corners** toggle, **Attached vs Floating** popup style.
- **Appearance & motion:** **Compact / Comfortable** density, **Sharp / Soft / Pill** corners, UI & Mono font pickers, **Instant (0ms) / Snappy / Smooth** curves synced across Quickshell and Hyprland.
- **Control Center:** hero Wi-Fi/BT duo, 5 Circle↔Squircle toggles, adaptive Now-Playing / CPU-RAM strip, 12-action catalog.

</details>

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
      <b>Radial Wheel (SUPER + X)</b><br /><br />
      <img src="screenshots/kova-radial-wheel.png" width="100%" alt="Kova Radial Wheel" />
    </td>
  </tr>
</table>

---

## Modules

- **4-Edge Bar (`Sculpted / Attached / Floating / Pills`):** horizontal and vertical rails with morphing workspace capsules, CPU/RAM micro-meters, two-tone mono clock, system tray and multi-distro update pill.
- **Kova Hub (`SUPER + A`):** MPRIS controls, split-track scrubber, synced lyrics (LRCLIB), 16-bar `cava` visualizer, calendar + Open-Meteo weather, Pomodoro + Quick Todo, Recording/Bluetooth quick strips.
- **Control Center & 10-Band PipeWire EQ (`SUPER + Space`):** Wi-Fi/BT management (with Bluetooth battery %), per-app mixer, 10-band filter-chain EQ with per-device auto-profiles, unplug recovery and JSON import/export, plus Alerts & Clipboard tabs.
- **Kova Studio (`SUPER + ,`):** live search across Appearance/Blur, Panel/Dock/Slots, Widgets (8 draggable desktop widgets), Audio/EQ, native Hyprland Display/Hz/Scale/VRR + `ddcutil` brightness, Wi-Fi/BT, Weather and System tools.
- **Launcher, Overview & Lockscreen:** command palette (`SUPER + R`: `=` calc, `>` shell, `?` web, `~` `fd` files, `@` actions; dockable Left/Right/Bottom/Center), live Workspace Overview (`SUPER + Tab`) + MRU `Alt + Tab`, 3D Wallpaper Carousel + Wallhaven (`SUPER + W`), Capture & Color Studio (`Print`), Scratchpad (`SUPER + G`), and a native `WlSessionLock` + PAM lockscreen (`SUPER + L`).
- **Synced Game Mode (`SUPER + F1`):** detects fullscreen/Gamescope, pauses blur, animations and `cava`, then restores your exact appearance settings on exit.

---

## Installation

> [!IMPORTANT]
> Requires **Hyprland 0.57+** (native Lua config support), **Quickshell** and **Matugen v4**.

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
./install.sh --dry-run   # optional: preview without modifying files
./install.sh
```

Existing configs are backed up to `~/.local/share/kova/backups/` before being linked via symlinks. Other useful commands:

```bash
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
| `SUPER + Space` | Control Center |
| `SUPER + A` | Kova Hub (Media + Lyrics / Calendar + Weather / Focus) |
| `SUPER + X` | Radial Wheel |
| `SUPER + Z` | Loupe (`2×–12×`, HEX/RGB/OKLCH, pixel ruler) |
| `SUPER + Tab` | Workspace Overview & Live Window Switcher |
| `SUPER + W` | Wallpaper Carousel & Wallhaven Browser |
| `SUPER + ,` | Kova Studio Settings |
| `SUPER + F1` / `F2` | Game Mode / Frosted Blur ↔ Solid Matte |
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
| `SUPER + L` | Lockscreen (`WlSessionLock` + `hyprlock` fallback) |
| `SUPER + Q` / `B` / `N` | Kitty / Firefox / Neovim |

</details>

---

## CLI & Updates

- **`kova-ctl`**:
  - `kova-ctl surface <frosted|solid|toggle>`: toggle Frosted Blur ↔ Solid Matte
  - `kova-ctl bar <crown|attached|floating|pills>` and `kova-ctl pos <top|bottom|left|right>`: live bar geometry
  - `kova-ctl theme <preset|list>`, `kova-ctl mode <dark|light|toggle>`, `kova-ctl gamemode`, `kova-ctl restart`
- **Safe updates:** run `kova-update` to pull updates while preserving `state.json`, `todos.json`, `notes.txt`, active colors and `monitors.lua`.

---

## Troubleshooting

Something not working? Run:

```bash
kova-ctl --doctor --copy
```

It copies a full diagnostic report (distro, monitors, PSS RAM, GPU %, PipeWire DSP, binaries) to your clipboard. Paste it into your [issue](https://github.com/kalugz/Kova/issues).

---

## License

Released under the [MIT License](LICENSE).
