<div align="center">

<img src="assets/kova-logo.svg" width="96" alt="Kova Logo" />

# Kova

**Material 3 Expressive desktop shell for Hyprland 0.57+ (Lua) and Quickshell**

[![Stars](https://img.shields.io/github/stars/kalugz/Kova?style=flat-square&color=f9e2af&label=stars)](https://github.com/kalugz/Kova/stargazers)
[![Release](https://img.shields.io/github/v/release/kalugz/Kova?style=flat-square&color=f38ba8)](https://github.com/kalugz/Kova/releases/latest)
[![Installs](https://homeserver.tail91190b.ts.net/api/badge/downloads.svg)](https://kalugz.github.io/Kova)
[![Website](https://img.shields.io/badge/Website-kalugz.github.io%2FKova-f9e2af?style=flat-square&logo=googlechrome&logoColor=18130e)](https://kalugz.github.io/Kova/)
[![Ko-fi](https://img.shields.io/badge/Ko--fi-Buy%20me%20a%20Kova-f9e2af?style=flat-square&logo=ko-fi&logoColor=18130e)](https://ko-fi.com/kalugz)
[![Hyprland](https://img.shields.io/badge/Hyprland-0.57%2B%20Lua-74c7ec?style=flat-square)](https://hypr.land)
[![Quickshell](https://img.shields.io/badge/Quickshell-Qt6%20%2F%20QML-a6e3a1?style=flat-square)](https://quickshell.org)
[![Matugen](https://img.shields.io/badge/Matugen-v4%20Material%20You-cba6f7?style=flat-square)](https://github.com/InioX/matugen)
[![Init](https://img.shields.io/badge/Init-OpenRC%20%7C%20systemd-fab387?style=flat-square)](#installation)
[![License](https://img.shields.io/badge/License-MIT-94e2d5?style=flat-square)](LICENSE)

<br />


<img src="screenshots/kova-desktop.png" width="100%" alt="Kova Desktop Showcase" />

<p>
  <a href="https://kalugz.github.io/Kova">Website</a> &middot;
  <a href="https://github.com/kalugz/Kova/wiki">Wiki</a> &middot;
  <a href="#installation">Installation</a> &middot;
  <a href="#features">Features</a> &middot;
  <a href="#gallery">Gallery</a> &middot;
  <a href="#kova-studio">Kova Studio</a> &middot;
  <a href="#keybinds">Keybinds</a> &middot;
  <a href="https://ko-fi.com/kalugz">Support on Ko-fi</a>
</p>

</div>

---

## Overview

**Kova** is a lightweight, deeply customizable Wayland desktop shell built around **Material 3 Expressive** tonal surfaces, **seamless 4-edge docking**, and native **Hyprland 0.57+ Lua** integration.

- **Low footprint by design:** lazy-loaded overlays (`Loader { active: false }` when closed) & modular lazy-loaded Kova Studio tabs (`components/settings/*.qml`), non-blocking telemetry, **~123–145 MB PSS** typical memory usage, and **0% idle GPU** in both **Frosted (Kawase)** and **Solid Matte** modes.
- **Portable across Linux ecosystems:** first-class support for **Arch-based distros**, **Gentoo Linux (OpenRC + elogind & systemd)**, **Fedora**, **openSUSE**, and **NixOS**, with automatic GPU detection (AMD / Intel / NVIDIA) and graceful fallbacks when optional binaries are absent.
- **Zero-seam visual cohesion:** every bar, drawer, lockscreen, notification, and integrated app theme derives dynamically from **Matugen v4** wallpaper palettes or 9 built-in color schemes.

> [!NOTE]
> **Migrating from Vitrum?** Vitrum was renamed and rebuilt as Kova. Use `kova-ctl` and `kova-update` instead of `vitrum-*`, and update your git remote if you cloned the old repository:
> ```bash
> git remote set-url origin https://github.com/kalugz/Kova.git
> ```

---

## Installation

> [!IMPORTANT]
> Requires **Hyprland 0.57+** (native Lua config support), **Quickshell**, and **Matugen v4**.

| Distro / Family | Status | Installation Method |
| :--- | :---: | :--- |
| **Arch / CachyOS / EndeavourOS / Garuda / Manjaro / Artix** | Tested | Official `[kova]` pacman repo, local `makepkg -si`, or automatic (`get.sh`) |
| **Gentoo Linux (OpenRC + elogind & systemd)** | Tested | Automatic (`emerge` + `guru` / `hyproverlay`, optional `--binpkg`) |
| **Fedora** | Tested | Automatic (`dnf` + COPR) |
| **openSUSE Tumbleweed / Slowroll** | Tested | Automatic (`zypper` + OBS) |
| **NixOS** | Tested | Declarative packages + `./install.sh --skip-deps` |
| **Debian / Ubuntu / Pop!_OS / Mint** | Supported | Base packages (`apt`) + dependency verifier |
| **Void Linux / Fedora Atomic** | Experimental | Base / manual packages + `./install.sh --skip-deps` |

### Quick Start

**One-liner (clones `~/Kova` safely and launches the interactive TUI wizard):**

```bash
curl -fsSL https://raw.githubusercontent.com/kalugz/Kova/main/get.sh | bash
```

Pass flags after `--` (for example, safe preview or Gentoo binary packages):

```bash
curl -fsSL https://raw.githubusercontent.com/kalugz/Kova/main/get.sh | bash -s -- --dry-run
curl -fsSL https://raw.githubusercontent.com/kalugz/Kova/main/get.sh | bash -s -- --wm niri
curl -fsSL https://raw.githubusercontent.com/kalugz/Kova/main/get.sh | bash -s -- --binpkg
```

Or clone manually:

```bash
git clone https://github.com/kalugz/Kova.git ~/Kova
cd ~/Kova
./install.sh --dry-run   # launch interactive TUI installer in safe preview mode
./install.sh             # interactive full-screen TUI wizard (or --no-tui for classic CLI)
```

Existing configs are automatically backed up to `~/.local/share/kova/backups/` before symlinks are created.

```bash
./install.sh --binpkg                  # Gentoo: prefer Portage binary packages (--getbinpkg)
./install.sh --dm sddm                 # Install & enable SDDM with Kova Qt6 theme (or --dm ly)
./install.sh --skip-deps --laptop      # symlink configs only (NixOS or manually installed deps)
./deps.sh --check-only                 # verify runtime binaries, PipeWire DSP, GPU, Polkit & fonts
./uninstall.sh                         # remove symlinks and optionally restore the latest backup
```

### Arch Linux & CachyOS (Official `[kova]` Pacman Repo / `makepkg`)

Add the automated `[kova]` pacman repository to `/etc/pacman.conf` (built directly from `packaging/aur/kova-shell` via GitHub Actions):

```ini
[kova]
SigLevel = Optional TrustAll
Server = https://github.com/kalugz/Kova/releases/download/arch-repo
```

Then install via `pacman` (install `quickshell` first via CachyOS repos or `paru`/`yay`):

```bash
paru -S --needed quickshell matugen awww python-pillow
sudo pacman -Syu kova-shell

# Initialize your ~/.config files (with automatic timestamped backup) & launch
kova-init                # Hyprland full setup (or: kova-init --wm niri / --quickshell-only)
kova-shell               # uses ~/.config/quickshell first, falls back to /usr/share/kova
```

*(Prefer building locally? Run `cd ~/Kova/packaging/aur/kova-shell && makepkg -si`. After future `pacman -Syu` upgrades, run `kova-init --merge && kova-ctl restart` to sync defaults while preserving `state.json`, monitors, notes, todos, and profiles.)*

<details>
<summary>Gentoo Linux notes (OpenRC + elogind &amp; systemd)</summary>

- **Automatic Portage setup:** `./install.sh` (or `./install.sh --binpkg` to use Portage binhosts) configures `guru` and `hyproverlay`, writes clean USE flags to `/etc/portage/package.use/kova` (including `media-video/pipewire` with `sound-server bluetooth dbus pipewire-alsa echo-cancel extra`), installs `dev-lang/rust-bin` if needed for Rust packages (`matugen`, `awww`, `satty`), and falls back cleanly for Polkit GUI agents (`lxqt-base/lxqt-policykit` / `polkit-kde-agent` / `polkit-gnome`).
- **OpenRC + elogind:** enables `dbus`, `bluetooth`, `elogind`, and `display-manager`, adds your user to `wheel,video,render,audio,input,plugdev` (and `sddm` to `video,render`), and optionally installs `/etc/polkit-1/rules.d/50-elogind-power.rules` so Power Menu / Lockscreen power actions work without authentication prompts.
- **Session audio:** on non-systemd systems, `autostart.lua` automatically starts `gentoo-pipewire-launcher` once per Hyprland session and restores the PipeWire EQ chain.
- **Optional Live Video Wallpapers:** install `gui-apps/mpvpaper::guru` (alongside `media-video/ffmpeg`) to enable hardware-accelerated `.mp4`/`.webm` and Steam Wallpaper Engine video wallpapers.
- **Already installed dependencies?** Run `./deps.sh --check-only` to verify your setup, then deploy configs with `./install.sh --skip-deps`.

</details>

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
  playerctl kdePackages.qt6ct adw-gtk3 nwg-displays ddcutil
  # Optional (Live Wallpapers, OCR & QR Capture):
  mpvpaper ffmpeg tesseract zbar
  # Optional for laptops:
  brightnessctl power-profiles-daemon
];

fonts.packages = with pkgs; [ inter nerd-fonts.jetbrains-mono ];
```

Then deploy configs with `./install.sh --skip-deps`.

</details>

---

## Features

- **5 Bar Styles across all 4 Edges (`Top / Bottom / Left / Right`) + 7 Workspace & 4 Battery Styles:** switch live between **Island (Notch)**, **Sculpted (`crown`)**, **Attached**, **Floating**, and **Pills**, paired with **7 workspace styles** (*Pills, Bars, Numbers, Dots, Lines, Letters, Pac-Man*) and **4 lazy-loaded battery styles** (*Pill, Ring, Bar, Icon*). Includes C1-continuous concave shoulders, **0.0 px** drawer docking, workspace/dock hover window peek, and **in-rail vertical Live Lyrics** on sidebars with zero screen intrusion.
- **Live Wallpapers, Steam Workshop & Wallpaper-Only Color Grading (`SUPER + W`):** animated `.gif`/`.webp` via `awww`, hardware-accelerated `.mp4`/`.webm`/`.mkv` video wallpapers via `mpvpaper`, automatic **Steam Wallpaper Engine Workshop (`AppID 431960`)** discovery (native, Flatpak & `libraryfolders.vdf`), **built-in Workshop Search & 1-Click Subscribe (`Discover Workshop`)**, a **3-Step Workshop Quick Guide**, and **Wallpaper-Only Saturation / Hue / Brightness sliders** (instant `mpvpaper` IPC, scene props, or static `awww` grading without tinting windows) — plus Matugen v4 color sync and a **0% GPU Auto-Pause Power Guard**.
- **Editable Control Center Tile Grid (`SUPER + Space`), Peripheral Batteries & 10-Band PipeWire DSP EQ:** choose between the tall **All-in-One Side Sheet** or the classic **Asymmetric 3-Tab Control Center**, both featuring a live **Editable Tile Grid** (reorder, `1×1`/`2×1` spans, 2–4 columns, add/remove tiles), **on-demand Wireless Peripheral Batteries** (mouse/keyboard/headset/gamepad via `upower`/`HID++` on desktop & laptop), per-app mixer, and a 10-band PipeWire `filter-chain` equalizer (per-device auto-profiles, unplug recovery, JSON presets).
- **Kova Hub (`SUPER + A`), Solar Arc Weather (Moon / UV / Pressure), Offline Calendar Holidays & Ambient StandBy (`SUPER + Shift + A`):** MPRIS media deck with Android 13 wavy progress bar, LRCLIB synced karaoke lyrics, 16-bar `cava` visualizer, offline **PL/EN holiday calendar**, **Kova Solar Arc Weather** (5-day forecast, Sun/Moon horizon arc, Moon phase, UV index, atmospheric pressure & 3-hour scrubbable slots), Pomodoro + Quick Todo, full lazy-loaded Bento Dashboard (`SUPER + H`), and a **multi-monitor full-screen Ambient / Music StandBy Mode** (*Lyrics*, *StandBy Clock*, *Spinning Vinyl*, OLED Night Dim).
- **1-Click Theme Bundles, Frosted Kawase Blur / Solid Matte (`SUPER + F2`) & Per-App Opaque (`SUPER + F3`):** apply curated full-desktop **Theme Bundles** with 1-click **Revert** and optional wallpaper-color lock, or customize 6 surface presets (**Airy, Silk, Velvet, Smoked, Vivid, Solid**) with live Kawase controls — plus instant one-key **100% Opaque / No-Blur** rules for the active app window.
- **Color Studio & 18-App Live Auto-Theming:** Matugen v4 wallpaper extraction, 9 built-in palettes, custom accent HEX & vibrancy (`65–135%`), **7-mode `awww`/`swww` Wallpaper Transition Studio** (*Cursor-Origin Ripple, Wave, Wipe, Outer, Fade, Random, 0 ms* up to **240 Hz**), and auto-detected `.bak`-protected live theming for **Discord (Vesktop / Vencord / Equibop / BetterDiscord), VS Code / VSCodium, Zed Editor, Obsidian, Firefox, Zen Browser, Spicetify (Spotify), Kitty, Ghostty, Alacritty, WezTerm, Foot, Neovim, Fastfetch, GTK, Qt6, Hyprland, btop, and Cava**.
- **Desktop Depth Clock, Animated Ambient LockScreen & Depth SDDM:** iOS 26-inspired **Tall Stretch & Depth Effect Clock** layered behind your wallpaper's foreground subject right on the live desktop and seamlessly matched on the **Two-Stage Ambient LockScreen** & **SDDM** (**0% extra GPU** via fast `qs-depth` v4 trimap cutouts), complete with **6 visual numeral presets** (*Modern, Rounded, Stencil, Serif, Slab, Outline*) and a tapered **Weight Slider**, plus Physics Springs / **Cubic Bézier** curves (`user_animations.lua`), **Live Cursor Color Studio**, **Expressive Font Studio**, **System Icon** picker, and **Fastfetch Studio**.
- **Unified Studio Canvas (`SUPER + ALT + W`):** full-screen visual editor covering **Desktop Widgets**, **Lockscreen**, and **Dock** with 32 px dot grid, center alignment guides, corner scaling (`70–165%`), per-widget shapes/opacity/locks, 30-step `Ctrl+Z` Undo/Redo, and **13 lazy-loaded draggable widgets**.
- **Gaming Hub & Lazy-Loaded In-Game HUD Game Bar (`SUPER + Shift + G`):** granular Game Mode toggles (*Keep Blur/Anims/Shadows*, *Pause Live Wallpaper*) plus an on-demand (`0 MB` idle RAM) top HUD bar with live CPU/GPU/VRAM/Temp/RAM/Ping telemetry, Digital Vibrance slider, Gaming EQ, instant Screenshot, Screen Recorder with live timer, Mic mute, and Master Volume.
- **Display Studio v2, Color Calibration & GPU Screen Shaders:** native Hyprland monitor Hz / scale / VRR / `ddcutil` controls, **1-click Monitor Profiles** (disconnect-safe), graphical **Workspace-to-Monitor Pinning** (`WS 1–10` → `user_workspaces.lua`), **Display Color Calibration Studio** (unified 7-param GLES 3.00 shader for live Brightness, Contrast, Gamma, Digital Vibrance & RGB Gain + 6 presets with automatic **0% GPU** shutoff at Neutral), and **8 native Hyprland GPU Screen Shaders** (*Digital Vibrance*, *Grayscale Focus*, *Warm Paper*, *Retro CRT*, *High Contrast*, *Protanopia / Deuteranopia / Tritanopia*).
- **Smart Dock v2, Clipboard Studio v2 & Power User Overlays:** Intellihide **Dock v2** (pinned + running unpinned apps, lazy live `ScreencopyView` hover window thumbnails & right-click Pin/Close context menu), **2-Pane Clipboard Studio v2** (`SUPER + Shift + V`), **Command Palette v3** (`SUPER + R`: **Most Used** strip, smart **Category filter pills**, `=` calc/units/HEX, `>` shell, `/` windows, `;` clipboard, `:` emoji, `!` process killer, `?` Gentoo/Arch Wiki & web, `~` `fd` files, `@` actions & profiles), 8-slice **Radial Wheel** (`SUPER + X`), **Optical Loupe** (`SUPER + Z`), **3D Wallpaper Carousel & Wallhaven Browser** (`SUPER + W`), **Workspace Overview** (`SUPER + Tab`), **Capture Studio** (`Print` — Screenshots, Screen Recording, Color Picker, **OCR Text**, **QR Scanner** & **Always-On-Top Pin-to-Screen**), **Game Mode** (`SUPER + F1`), and **Zen Mode** (`SUPER + Shift + Z`).
- **Notification Center v2 & Kova Smart Routines:** per-app collapsible notification stacks, persistent history (`notif_history.json`), rich inline image toast banners with 1-click Mute App, plus **0%-polling Smart Routines** (astronomical Sunrise/Sunset Dark↔Light mode, Smart Auto-Game with optional **Auto Gaming EQ** & **Auto Digital Vibrance**, and Laptop Battery Eco).
- **Named Drop-Down Quake Scratchpads (`SUPER + ~`) & Multi-Tab Markdown Notes (`SUPER + G`):** floating centered drop-down `special:kova_*` scratchpads (`SUPER + ~` Kitty, `SUPER + Shift + B` `btop`, `SUPER + Shift + M` Music) plus a multi-tab Markdown notes studio with clickable `- [ ]` checklists, `Ctrl+E` live preview, and `.md` export.
- **5-Language UI & Release Notifications:** built-in `EN / PL / FR / DE / ES` localization, live XKB keyboard layout switcher, and an optional lightweight one-shot GitHub release checker with in-app changelog preview.

---

## Gallery

<div align="center">
  <b>In Motion — Depth Clock, Kova Hub, Studio Canvas, Control Center &amp; Game Bar</b><br /><br />
  <img src="screenshots/kova-demo.gif" width="100%" alt="Kova v5.0 Live Demo" />
</div>

<br />

<table>
  <tr>
    <td width="50%" align="center">
      <b>Workflow &amp; Editable Control Center</b><br /><br />
      <img src="screenshots/kova-control-center.png" width="100%" alt="Kova Workflow and Control Center" />
    </td>
    <td width="50%" align="center">
      <b>Kova Studio v5.0</b><br /><br />
      <img src="screenshots/kova-studio.png" width="100%" alt="Kova Studio v5.0 Settings" />
    </td>
  </tr>
  <tr>
    <td width="50%" align="center">
      <b>Kova Hub — Solar Arc Weather (Moon / UV / Pressure)</b><br /><br />
      <img src="screenshots/kova-hub.png" width="100%" alt="Kova Hub Solar Arc Weather" />
    </td>
    <td width="50%" align="center">
      <b>Unified Studio Canvas (SUPER + Alt + W)</b><br /><br />
      <img src="screenshots/kova-studio-canvas.png" width="100%" alt="Kova Studio Canvas" />
    </td>
  </tr>
  <tr>
    <td width="50%" align="center">
      <b>Lazy-Loaded In-Game HUD Game Bar (SUPER + Shift + G)</b><br /><br />
      <img src="screenshots/kova-gamebar.png" width="100%" alt="Kova Game Bar HUD" />
    </td>
    <td width="50%" align="center">
      <b>3D Wallpaper Carousel &amp; Color Grading (SUPER + W)</b><br /><br />
      <img src="screenshots/kova-wallpapers.png" width="100%" alt="Kova 3D Wallpaper Picker" />
    </td>
  </tr>
</table>

---

## Kova Studio

Press **`SUPER + ,`** to open the **Material 3 Expressive Kova Studio** — featuring a slim `58 px` Icon Navigation Rail, a **Home Bento Hub**, an always-visible Search pill (`Ctrl + F`), contextual top pill sub-tabs, **real-wallpaper visual pickers** for Bar & Surface styles, and automatic `.bak` protection across all 16 configuration tabs:

| Section | Included Tabs & Capabilities |
| :--- | :--- |
| **Personal** | **Appearance** (Visual Frosted/Solid surface cards, Kawase controls, density, corners, **Expressive Font Studio**, **Live Cursor Color Studio**, **System Icon Theme Picker**, **Physics Springs & Custom Cubic Bézier Editor**) · **Profiles** (Visual look snapshots + full `.json` Studio backup/import) · **Colors** (Matugen v4, 9 palettes, custom HEX, **18-app live theming**, **`awww` 240 Hz Transition Studio**, wallpaper scheduler) · **Lockscreen & SDDM** (**Depth Effect** clock-behind-wallpaper + live 16:9 preview, 6 clock layouts, **iOS 26 Big Clock Font & Weight Picker**, blur/dim, battery, `~/.face` avatar + **Depth SDDM Qt6 Theme** preview/sync) · **Fastfetch** (5 presets, Kova coffee art, Matugen ANSI sync, live preview, `.bak` restore) |
| **Desktop** | **Panel & Dock** (Visual 5-style Bar picker, 4 edges, Kova Cup / Distro emblem, slot order, workspace style, live sidebar lyrics, Control Center layout, Dock app manager) · **Windows** (borders, shadows, Dwindle/Master, input, graphical Per-App Window Rules + `No Blur` chip) · **Notifications** (position, timeout, compact/privacy modes, muted apps) · **Keybinds** (graphical `user_binds.lua` editor) · **Desktop Widgets** (13 draggable & scalable Frosted widgets + **`SUPER + ALT + W` Visual Edit Mode**) |
| **Hardware** | **Audio & Mixer** (PipeWire streams & outputs) · **Equalizer** (10-band DSP EQ + per-device auto-profiles) · **Display & Night** (Hyprland monitors, Hz, scale, VRR, `monitors.lua`, **1-Click Monitor Profiles**, **Workspace-to-Monitor Pinning**, **Display Color Calibration Studio** + **8 GPU Screen Shaders**, `ddcutil`, `hyprsunset`) · **Wi-Fi & Bluetooth** (scan, connect, battery telemetry) · **Disks & Storage** (**Kova Disks** standalone app & Studio tab: NVMe/SSD/HDD/USB drives, live temps, 1-click `udisksctl` mount/unmount/eject) |
| **System** | **Weather & Region** (Open-Meteo location, `EN/PL/FR/DE/ES`, live XKB layouts) · **System** (Game Mode, **Kova Smart Routines**, Desktop/Laptop profile, GitHub Release notifications & changelog preview, one-click update, restart, doctor) |

---

## Keybinds

| Shortcut | Action |
| :--- | :--- |
| `SUPER + R` / `D` | Command Palette v3 (MRU, `=` calc, `/` win, `;` clip, `:` emoji, `!` kill, `?` web, `~` files, `@` act) |
| `SUPER + Space` | Control Center (All-in-One Side Sheet or Asymmetric Panel) |
| `SUPER + A` | Kova Hub (Media + Lyrics / Calendar + Weather / Focus) |
| `SUPER + Shift + A` | Kova Ambient / Music StandBy Mode (Lyrics / Clock / Vinyl, multi-monitor) |
| `SUPER + H` | Kova Bento Dashboard |
| `SUPER + ,` | Kova Studio Settings |
| `SUPER + X` | 8-Slice Radial Wheel |
| `SUPER + Z` | Optical Loupe (`2×–12×`, `HEX / RGB / OKLCH`, pixel ruler) |
| `SUPER + Tab` | Workspace Overview & Live Window Switcher |
| `SUPER + W` | 3D Wallpaper Carousel, Wallhaven & Live Wallpapers (`431960`) |
| `SUPER + Alt + W` | Studio Canvas Visual Editor (Desktop Widgets, Lockscreen & Dock + `Ctrl+Z` Undo) |
| `SUPER + Shift + G` | Lazy-Loaded In-Game HUD Game Bar (Telemetry, Vibrance, Gaming EQ, Shot & Record) |
| `SUPER + Shift + Z` | Zen Mode (hide Bar, Dock & Desktop Widgets) |
| `SUPER + F1` / `F2` / `F3` | Game Mode / Frosted ↔ Solid Matte / Active App Opaque & No-Blur |
| `SUPER + /` | Live Keybinds Cheat Sheet (parsed from `binds.lua`) |

<details>
<summary>All secondary shortcuts</summary>

| Shortcut | Action |
| :--- | :--- |
| `SUPER + L` | Lockscreen (`WlSessionLock` + `hyprlock` fallback) |
| `SUPER + Escape` | Power Menu (`L` / `S` / `E` / `R` / `P` — works on OpenRC `elogind` & `systemd`) |
| `SUPER + O` | Focus Pomodoro Timer & Todo |
| `SUPER + G` | Multi-Tab Markdown & Clickable Checklist Notes (`Ctrl+E` Preview, `Ctrl+T` Tab) |
| `SUPER + ~` / `Shift + B` / `Shift + M` | Named Drop-Down Quake Scratchpads (Terminal / `btop` / Music) |
| `SUPER + Shift + N` | Notification Center & DND |
| `SUPER + Shift + V` | Clipboard Studio v2 (2-Pane Preview, Filters & Persistent Pinned Snippets) |
| `SUPER + .` | Emoji & Nerd Font Picker |
| `SUPER + I` | About This System |
| `SUPER + Shift + T` | Toggle Dark / Light Mode |
| `SUPER + Shift + W` | Welcome Wizard |
| `Print` / `SUPER + Shift + P` | Capture & Color Studio HUD |
| `SUPER + Shift + S` | Region Screenshot + Satty |
| `SUPER + Shift + R` / `Alt + R` | Record Screen / Region |
| `SUPER + Shift + C` | Color Picker (`hyprpicker`) |
| `SUPER + Q` / `B` / `E` / `N` | Kitty / Firefox / Nemo Files / Neovim |

</details>

---

## CLI & Updates

### `kova-ctl`

```bash
kova-ctl surface <frosted|solid|toggle>          # switch Frosted Kawase Blur <-> Solid Matte
kova-ctl opaque                                  # toggle 100% opaque + no-blur for active app
kova-ctl bar <island|crown|attached|floating|pills>
kova-ctl pos <top|bottom|left|right>             # move bar edge live
kova-ctl theme <preset|list>                     # switch Matugen or built-in color theme
kova-ctl mode <dark|light|toggle>                # switch Dark / Light mode
kova-ctl gamemode | zen | dashboard | ambient    # toggle Game, Zen, Dashboard, or Ambient StandBy
kova-ctl widgets                                 # toggle Desktop Widgets Visual Edit Mode (SUPER + ALT + W)
kova-ctl export-profile [~/kova-profile.json]    # export full Kova Studio config bundle
kova-ctl import-profile [~/kova-profile.json]    # restore bundle safely (with .bak backups)
kova-ctl eq <status|on|off|export|target>        # manage 10-band PipeWire DSP EQ
kova-ctl shader <list|status|off|vibrance|...>   # toggle Hyprland GPU Screen Shaders (0% GPU off)
kova-ctl scratchpad <terminal|monitor|music|list># toggle Named Drop-Down Quake Scratchpads
kova-ctl monitor <list|preset|profile-save|ws-preset|save>  # monitors, profiles & workspace pinning
kova-ctl sddm <status|preview|install|sync|uninstall>       # Kova Qt6 SDDM theme (Matugen sync)
kova-ctl restart                                 # cleanly restart Quickshell
kova-ctl --doctor [--copy]                       # generate GitHub Issue diagnostic report
```

### Safe Updates

Run **`kova-update`** (or click **Update Kova Shell** in `Kova Studio → System`) to pull the latest release cleanly. `kova-update` preserves and deep-merges `state.json`, `profiles.json`, `display_profiles.json`, `user_keybinds.json`, `user_rules.json`, `todos.json`, `notes.txt`, active Matugen colors, `monitors.lua`, and `user_workspaces.lua` without breaking symlinks.

---

## Troubleshooting

Run the built-in diagnostic doctor and dependency verifier:

```bash
kova-ctl --doctor --copy
~/Kova/deps.sh --check-only
```

`kova-ctl --doctor --copy` copies a clean Markdown report (distro, kernel, CPU sensors, GPU telemetry, Hyprland/Quickshell versions, PSS RAM, PipeWire DSP status, monitors, and binaries) straight to your clipboard — paste it when opening an [issue](https://github.com/kalugz/Kova/issues).

---

## Multi-WM Support (Hyprland & Niri)

Kova routes workspace, window, and monitor state through a lazy-loaded `Compositor` abstraction (`services/Compositor.qml`), loading **only** the backend matching your active Wayland session (`HYPRLAND_INSTANCE_SIGNATURE` → `hyprland`, `NIRI_SOCKET` → `niri`):

| Capability | Hyprland 0.57+ (Lua) | Niri (`event-stream`) |
| :--- | :---: | :---: |
| Top / Bottom / Side Bars, Workspaces & Active Window | Native (`Quickshell.Hyprland`) | Native (`niri msg --json event-stream`, 0% polling) |
| Dock, App Launcher (`/` windows), Alt+Tab, Overview, OSD | Full (incl. `ScreencopyView`) | Full window focus/close & MRU |
| Kova Hub, Notifications, Wallpapers, Studio Canvas & Plugins | Full | Full |
| Live Kawase Blur Sync, GPU Shaders, Display/Keybinds Lua | Full | Isolated & skipped cleanly (no errors) |

<details>
<summary>Quick Niri setup (<code>~/.config/niri/config.kdl</code>)</summary>

```kdl
// Start Kova Shell (uses ~/.config/quickshell first, falls back to /usr/share/kova)
spawn-at-startup "kova-shell"

binds {
    Mod+R      { spawn "qs" "ipc" "call" "shell" "toggleLauncher"; }
    Mod+Space  { spawn "qs" "ipc" "call" "shell" "toggleControlCenter"; }
    Mod+A      { spawn "qs" "ipc" "call" "shell" "toggleMediaPopup"; }
    Mod+W      { spawn "qs" "ipc" "call" "shell" "toggleWallpaperPicker"; }
    Mod+Alt+W  { spawn "qs" "ipc" "call" "shell" "toggleDesktopEdit"; }
    Mod+Comma  { spawn "qs" "ipc" "call" "shell" "toggleSettings"; }
    Mod+Escape { spawn "qs" "ipc" "call" "shell" "togglePowerMenu"; }
}
```

</details>

---

## Custom Widgets (QML Plugin System)

Build your own Matugen-themed desktop widgets with zero idle overhead — `PluginManager` scans **`~/.config/kova/widgets/`** (with `/usr/share/kova/widgets/` fallback) and mounts **only** widgets enabled in **Studio Canvas (`SUPER + Alt + W`)** inside error-isolated `Loader` cards (a broken widget shows an inline error card and never crashes the shell or bar).

### Try the included example

```bash
mkdir -p ~/.config/kova/widgets
cp -r ~/Kova/examples/widgets/hello-kova ~/.config/kova/widgets/
```

Then press **`SUPER + Alt + W`**, click **Reload (`󰑐`)** under **Custom Plugins**, and toggle **Hello Kova**. Positions, scales, shapes, opacity, and locks persist across Undo/Redo, Kova Profiles, and `kova-ctl export-profile` / `import-profile`.

<details>
<summary>Plugin structure (<code>manifest.json</code> + <code>Widget.qml</code> API)</summary>

Each plugin lives in its own folder (`~/.config/kova/widgets/<id>/`):

```json
{
  "id": "hello-kova",
  "name": "Hello Kova",
  "version": "1.0.0",
  "author": "Your Name",
  "icon": "󰅶",
  "entry": "Widget.qml",
  "defaultWidth": 288,
  "defaultHeight": 124,
  "description": "Custom Matugen-themed desktop widget."
}
```

Declare `property var kova: null` in your `Widget.qml` (see [examples/widgets/hello-kova/Widget.qml](examples/widgets/hello-kova/Widget.qml)) to receive live reactive bindings:

- **`kova.theme`** — live Matugen colors (`primary`, `fgPrimary`, `primaryContainer`, `surface`, `fgSurface`, `fgSurfaceVariant`, `tonalMid`, `tonalHigh`, `hairline`, `errorColor`, `isDark`), fonts (`fontUi`, `fontMono`, `fontIcon`), and radii (`rSm`, `rMd`, `rLg`).
- **`kova.compositor`** — `name` (`"hyprland"` / `"niri"`), `activeWorkspaceId`, `activeWindowTitle`, `activeWindowClass`, `focusedMonitorName`, `focusWorkspace(id)`, `dispatch(cmd)`.
- **`kova.manifest` / `kova.width` / `kova.height` / `kova.editMode`** — parsed manifest metadata, current card size, and Studio Canvas edit state.
- **Hot-reload while developing:** save `Widget.qml` and tap **Reload (`󰑐`)** in Studio Canvas — no Quickshell restart needed.

</details>

---

## Versioning

Kova follows [Semantic Versioning](https://semver.org/) for the `5.x.x` line (full policy in [CONTRIBUTING.md](CONTRIBUTING.md) and release history in [CHANGELOG.md](CHANGELOG.md)):

- **`5.0.x` (Patch):** bugfixes, multi-monitor edge cases, memory/GPU optimizations, packaging fixes, and small UI polish.
- **`5.1.0` / `5.x.0` (Minor):** backwards-compatible new features, including **multi-WM support (Hyprland + Niri)** and the **QML widget plugin system**.
- **`6.0.0` (Major):** breaking config or API changes.

---

## License

Released under the [MIT License](LICENSE).
