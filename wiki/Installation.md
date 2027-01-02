# Installation

Kova runs across **Arch-based distributions (Arch, CachyOS, EndeavourOS, Garuda, Manjaro, Artix)**, **Gentoo Linux (OpenRC + elogind & systemd)**, **Fedora**, **openSUSE Tumbleweed/Slowroll**, **NixOS**, and **Debian/Ubuntu**, supporting both **Hyprland 0.57+ (Lua)** and **Niri**.

---

## 1. Arch Linux & CachyOS — Official `[kova]` Pacman Repository (Fastest)

Install and receive automatic updates directly via `pacman` — no AUR helper or manual compilation needed.

1. Add the `[kova]` repository to `/etc/pacman.conf`:
   ```ini
   [kova]
   SigLevel = Optional TrustAll
   Server = https://github.com/kalugz/Kova/releases/download/arch-repo
   ```
2. Install `quickshell` (available natively in CachyOS repos or via `paru`/`yay`) and `kova-shell`:
   ```bash
   paru -S --needed quickshell matugen awww python-pillow
   sudo pacman -Syu kova-shell
   ```
3. Initialize your user configs (as your normal user, never as root — existing configs are backed up to `~/.local/share/kova/backups/`):
   ```bash
   # Hyprland full setup:
   kova-init

   # Niri setup (installs ~/.config/niri/kova.kdl without touching your config.kdl):
   kova-init --wm niri

   # Quickshell + Matugen only (keep your own WM / terminal / editor configs):
   kova-init --quickshell-only
   ```
4. Launch the shell & verify:
   ```bash
   kova-shell &
   kova-ctl --doctor
   ```
5. After future `sudo pacman -Syu` upgrades, safely merge new defaults while keeping `state.json`, monitors, notes, todos, and profiles intact:
   ```bash
   kova-init --merge && kova-ctl restart
   ```

### Alternative: Local `makepkg -si` (Arch / CachyOS)

```bash
git clone https://github.com/kalugz/Kova.git ~/Kova
cd ~/Kova/packaging/aur/kova-shell   # or kova-shell-git for tracking main
makepkg -si
kova-init
```

---

## 2. Universal One-Liner & Interactive TUI Wizard (All Distros)

The TUI installer lets you pick **Language (PL/EN)**, **Desktop vs Laptop**, **Compositor (Hyprland Lua vs Niri)**, **GPU drivers**, **Bar style & Frosted/Solid surface**, and **Login Manager (SDDM + Kova Qt6 / Ly)**.

```bash
curl -fsSL https://raw.githubusercontent.com/kalugz/Kova/main/get.sh | bash
```

Pass CLI flags after `--`:

```bash
# Safe preview (no files modified)
curl -fsSL https://raw.githubusercontent.com/kalugz/Kova/main/get.sh | bash -s -- --dry-run

# Niri compositor mode
curl -fsSL https://raw.githubusercontent.com/kalugz/Kova/main/get.sh | bash -s -- --wm niri

# Gentoo with Portage binary packages (--getbinpkg)
curl -fsSL https://raw.githubusercontent.com/kalugz/Kova/main/get.sh | bash -s -- --binpkg
```

Or clone manually:

```bash
git clone https://github.com/kalugz/Kova.git ~/Kova
cd ~/Kova
./install.sh                    # interactive TUI wizard
./install.sh --wm niri --no-tui # classic CLI installer for Niri
./install.sh --skip-deps        # symlink configs only (NixOS / manual deps)
```

---

## 3. Gentoo Linux (OpenRC + elogind & systemd)

- `./install.sh --binpkg` automatically enables `guru` / `hyproverlay`, configures `/etc/portage/package.use/kova` (including PipeWire DSP `filter-chain` support), and handles OpenRC services (`dbus`, `bluetooth`, `elogind`, `display-manager`) + Polkit rules for passwordless Power Menu actions.
- Launch Hyprland from TTY on OpenRC via:
  ```bash
  dbus-run-session Hyprland
  ```
- Optional live video wallpapers: `emerge gui-apps/mpvpaper::guru media-video/ffmpeg`.

---

## 4. NixOS

Add the packages from the [README NixOS snippet](https://github.com/kalugz/Kova#installation) to your `configuration.nix`, rebuild, and deploy symlinks with:

```bash
./install.sh --skip-deps
```
