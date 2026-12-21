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

- **5 Bar Styles including Sculpted `Island (Notch)`:** switch live between **Island**, **Sculpted (`crown`)**, **Attached**, **Floating**, and **Pills** across all 4 edges (`Top / Bottom / Left / Right`). The centered **Island** notch fuses into the bezel with C1 concave shoulders, live mini album art + 4-bar `cava` + synced karaoke lyrics, strict click-through on left/right edges, and `0.0px`-seam Dynamic Island expansion.
- **All-in-One Side Control Center & Asymmetric Control Center (`SUPER + Space`):** tall floating right-side sheet auto-enabled in `Island` mode (or selectable for any bar) with Hero Clock, Quick Toggles (**Wi-Fi, Silent, Night, Awake/Caffeine**), inline Mini Media Player with Android 13 wavy scrubber, Notifications, Levels + Audio/Bluetooth switcher, Calendar, and System meters — alongside the classic 3-tab Control Center with 10-band PipeWire EQ.
- **Kova Bento Dashboard (`SUPER + H`):** lazy-loaded (`0 MB` idle) home hub combining greeting & mode toggles, giant clock + live weather, Media Player with live lyrics & wavy progress bar, interactive calendar, Focus Todo list, and live CPU/RAM/DISK telemetry.
- **Material You Kova Studio (`SUPER + ,`):** redesigned sidebar with user avatar, `Ctrl+F` search, vivid active pills, **Visual Profiles** (wallpaper-banner look snapshots with JSON import/export), **Motion & Animations Studio** (5 profiles: Instant/Snappy/Smooth/Bouncy M3/Minimal, window/workspace/layer styles & spring physics), **Windows & Per-App Rules** (`user_rules.lua`), **Graphical Keybind Editor** (`user_binds.lua`), **Notifications Studio**, and **Lockscreen Studio** (horizontal & Android 15 stacked giant clock).
- **Color Studio & Per-App Theming:** Matugen v4 wallpaper palette, 9 built-in themes, custom accent HEX & vibrancy (`65–135%`), plus auto-detected per-app toggles for **Firefox, Spicetify (Spotify), Kitty, Neovim, GTK, Qt6, Hyprland, btop, and Cava**.
- **Frosted Blur or Solid Matte (`SUPER + F2`):** 6 presets (**Airy, Silk, Velvet, Smoked, Vivid, Solid**) plus live Kawase Radius, Passes (`1–5`), Opacity, Vibrancy, Contrast, Brightness, and Grain.
- **Zen Mode (`SUPER + SHIFT + Z`), Workspace/Dock Hover Peek & Universal OSD:** hide all shell chrome in one keypress, peek & focus open windows by hovering workspaces or Dock icons, and get clean OSD feedback for Volume, Brightness, Zen, Game Mode, Awake, DND, Keyboard Layout, and Profiles.
- **5-Language UI & Live XKB Keyboard Switcher:** built-in `EN / PL / FR / DE / ES` localization and instant persistent XKB keyboard layouts (with first-run Welcome Tutorial).
- **Radial Wheel (`SUPER + X`) & Loupe (`SUPER + Z`):** an 8-slice radial menu, plus a `2×–12×` magnifier with `HEX / RGB / OKLCH` sampling and a pixel ruler.

<details>
<summary>More about Kova Studio</summary>

- **Visual Profiles (`~/.config/quickshell/profiles.json`):** save and restore full desktop snapshots (wallpaper, colors, blur, bar style, motion, geometry) with wide wallpaper preview cards and clipboard JSON export/import.
- **Motion & Animations Studio:** **Instant (0ms) / Snappy / Smooth / Bouncy M3 / Minimal** curves, independent Window (`Pop-in / Slide / Gnomed / Fade`), Workspace (`Slide / Vertical / Slidefade / Fade`) & Layer styles, Duration Scale (`0.4×–1.8×`), Spring Stiffness/Damping, category toggles, and an interactive **Test Motion** preview.
- **Windows, Keybinds, Notifications & Lockscreen Studios:** graphical editors generating clean Hyprland 0.57 Lua (`user_binds.lua`, `user_rules.lua`), toast placement (`4 corners/top-center`), compact & privacy modes, muted app filter, and lockscreen clock/blur/greeting customization.
- **Bar & workspaces:** `Left / Center / Right` slot ordering, **Morphing Bars / Roman / Numbers** workspace styles, **Sculpted Screen Frame Corners**, **Attached vs Floating** popup style, and **Control Center Layout** (`Auto / Standard / Side Sheet`).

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

- **5-Style 4-Edge Bar (`Island / Sculpted / Attached / Floating / Pills`):** horizontal and vertical rails with morphing workspace capsules, Workspace Hover Window Peek, live Island music art + 4-bar `cava` + synced lyrics, CPU/RAM micro-meters, system tray, and multi-distro update pill.
- **Kova Hub (`SUPER + A`) & Bento Dashboard (`SUPER + H`):** MPRIS controls, Android 13 animated wavy scrubber (`WavyProgressBar`), synced lyrics (LRCLIB), 16-bar `cava` visualizer, calendar + Open-Meteo weather, Pomodoro + Quick Todo, and full Bento overview hub.
- **Control Center (`SUPER + Space`) & 10-Band PipeWire EQ:** choose between the tall All-in-One Side Sheet (`IslandControlCenter` with Wi-Fi/Silent/Night/Awake, Mini Media Player, Audio/BT switcher, Calendar & CPU/RAM/DISK) or the 3-tab Asymmetric Control Center with per-app mixer, 10-band filter-chain EQ (auto per-device profiles, unplug recovery, JSON import/export), Alerts & Clipboard.
- **Kova Studio (`SUPER + ,`):** 15 live tabs across Appearance & Motion, Visual Profiles, Colors & Per-App Theming, Lockscreen, Panel/Dock/Slots, Windows & Rules, Notifications, Graphical Keybind Editor, Desktop Widgets (8 draggable widgets), Audio, EQ, native Hyprland Display/Hz/Scale/VRR + `ddcutil`, Wi-Fi/BT, Weather/Language/XKB, and System tools.
- **Launcher v2, Dock Peek, Overview & Lockscreen:** command palette (`SUPER + R`: `=` math + unit converter + HEX inspector, `>` shell, `?` web, `~` `fd` files, `@` actions + `@profile` / `@island` / `@bouncy` / `@zen` / `@dashboard`), Smart Dock with running window hover peek, live Workspace Overview (`SUPER + Tab`) + MRU `Alt + Tab`, 3D Wallpaper Carousel + Wallhaven (`SUPER + W`), Capture & Color Studio (`Print`), Scratchpad (`SUPER + G`), and native `WlSessionLock` + PAM lockscreen (`SUPER + L`).
- **Synced Game Mode (`SUPER + F1`) & Zen Mode (`SUPER + SHIFT + Z`):** auto-detects fullscreen/Gamescope to pause blur, animations and `cava`, or hides all shell chrome on demand with Universal OSD feedback.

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
| `SUPER + R` / `D` | Command Palette (`=` calc/units/HEX, `>` shell, `?` web, `~` files, `@` actions/profiles) |
| `SUPER + Space` | Control Center (Side Sheet in Island mode or Asymmetric Panel) |
| `SUPER + A` | Kova Hub (Media + Lyrics / Calendar + Weather / Focus) |
| `SUPER + H` | Kova Bento Dashboard (Home Hub) |
| `SUPER + Shift + Z` | Zen Mode (Hide Bar, Dock & Desktop Widgets) |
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
| `SUPER + Q` / `B` / `E` / `N` | Kitty / Firefox / Nemo Files / Neovim |

</details>

---

## CLI & Updates

- **`kova-ctl`**:
  - `kova-ctl surface <frosted|solid|toggle>`: toggle Frosted Blur ↔ Solid Matte
  - `kova-ctl bar <crown|attached|floating|pills|island>` and `kova-ctl pos <top|bottom|left|right>`: live bar geometry
  - `kova-ctl theme <preset|list>`, `kova-ctl mode <dark|light|toggle>`, `kova-ctl gamemode`, `kova-ctl zen`, `kova-ctl dashboard`, `kova-ctl restart`
- **Safe updates:** run `kova-update` to pull updates while preserving `state.json` (deep-merged), `profiles.json`, `user_keybinds.json`, `user_rules.json`, `todos.json`, `notes.txt`, active colors, and `monitors.lua`.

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
