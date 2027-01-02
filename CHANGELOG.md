# Changelog

All notable changes to **Kova** are documented in this file.

The format is based on [Keep a Changelog](https://keepachangelog.com/en/1.1.0/), and this project adheres to [Semantic Versioning](https://semver.org/spec/v2.0.0.html) (see [CONTRIBUTING.md](CONTRIBUTING.md#versioning-policy-semantic-versioning-5xx)).

---

## [Unreleased]

---

## [5.1.0] - 2027-01-02

*Multi-WM Compositor Abstraction (Hyprland + Niri) & Lazy-Loaded Custom QML Widget Plugin System*

### Added
- **Multi-WM Compositor Abstraction (`services/Compositor.qml`, `services/compositors/hyprland.qml`, `services/compositors/niri.qml`):**
  - Added the `Compositor` singleton detecting the active Wayland compositor via `HYPRLAND_INSTANCE_SIGNATURE` (`hyprland`) or `NIRI_SOCKET` (`niri`) and lazily loading ONLY the matching backend through `Loader` (`0` overhead for unused WMs).
  - Exposed unified reactive state and actions: `name`, `workspaces`, `activeWorkspaceId`, `activeWindowTitle`, `activeWindowClass`, `focusedMonitorName`, `monitors`, `windows`, `focusWorkspace(id)`, `focusRelativeWorkspace(delta)`, `dispatch(actionOrCmd)`, `focusWindow(...)`, `closeWindow(...)`, `exitSession()`, and `reloadConfig()`.
  - Built a push-driven Niri backend powered by `niri msg --json event-stream` (0% polling) and `niri msg action focus-workspace` / `focus-window` / `close-window` / `quit`.
- **Custom QML Desktop Widget Plugin System (`services/PluginManager.qml`, `DesktopWidgets.qml`, `DesktopEditHud.qml`, `ShellState.qml`):**
  - Added `PluginManager` scanning `~/.config/kova/widgets/` (with `/usr/share/kova/widgets/` fallback) on startup and via manual `reload()`, validating `manifest.json` (`id`, `name`, `version`, `author`, `entry`, `defaultWidth`, `defaultHeight`, `description`) with strict `realpath` path-traversal protection.
  - Mounted ONLY active plugins on the desktop inside `DraggableCard` + error-isolated `Loader` (`Loader.Error` renders an inline error card so a broken plugin never crashes Kova Shell or the Bar; unused plugins consume `0 MB` RAM) with live reactive `kova` context (`kova.theme`, `kova.compositor`, `kova.manifest`, `kova.editMode`) and hot-reload (`?rev=`).
  - Integrated detected plugins into **Studio Canvas (`SUPER + Alt + W`)** under **Custom Plugins** with `Plugin` badges, reload button, metadata summary, full drag/scale/shape/opacity/lock/Undo/Redo support, and persistence in `customWidgetsJson` (included in Kova Profiles and `kova-ctl export-profile` / `import-profile`).
- **Example Plugin Template (`examples/widgets/hello-kova/`):**
  - Added a ready-to-copy `manifest.json` + `Widget.qml` styled with `kova.theme` (live Matugen colors) and `kova.compositor` (active WM, workspace, and window title), also packaged to `/usr/share/kova/widgets/` by the AUR `PKGBUILD`s.

### Changed
- **Zero Direct `Quickshell.Hyprland` Imports in UI & Services:**
  - Migrated all 16 bar, dock, overlay, and service QML files (`LiquidWorkspaces.qml`, `Bar.qml`, `VerticalBar.qml`, `Dock.qml`, `WindowOverview.qml`, `AltTabSwitcher.qml`, `AppLauncher.qml`, `DesktopWidgets.qml`, `PrismWheel.qml`, `OpticalLoupe.qml`, `PowerMenu.qml`, `AboutPopup.qml`, `Tab09System.qml`, `SettingsWindow.qml`, `AudioService.qml`, `NotificationService.qml`, `PowerService.qml`, `ShellState.qml`) to `Compositor.*`.
  - Isolated all Hyprland-only actions (`hyprctl eval`, `setcursor`, `hyprsunset`, `qs-shader`, `qs-hypr-sync`, `qs-display`) behind `Compositor.isHyprland` guards so Kova runs cleanly on Niri with zero errors and unchanged behavior on Hyprland.
- **Automated Regression Tests (`tests/test_kova.py`):**
  - Added `test_v51_multi_wm_compositor_and_plugin_system` enforcing strict `Quickshell.Hyprland` isolation, Niri backend contract, `PluginManager` path safety, Studio Canvas wiring, and `examples/widgets/hello-kova` manifest validity (24/24 tests passing).

---

## [5.0.2] - 2027-01-02

*Arch Linux AUR packaging, system-path fallback compatibility & SemVer 5.x.x governance.*

### Added
- **Arch Linux AUR Packaging (`packaging/aur/`):**
  - Added `packaging/aur/kova-shell/PKGBUILD` (tracks tagged GitHub release tarballs `v$pkgver.tar.gz`) and `packaging/aur/kova-shell-git/PKGBUILD` (tracks `main` via `pkgver()`), installing shared assets/configs to `/usr/share/kova/`, `kova_common.py` to `/usr/share/kova/lib/`, executables to `/usr/bin/`, and `kova-disks.desktop` to `/usr/share/applications/`.
  - Added `kova-shell.install` (`post_install` / `post_upgrade`) with clean user setup and upgrade instructions — strictly never modifying `~/.config/` during `pacman` transactions.
- **User Config Initializer & Shell Launcher (`local/bin/kova-init`, `local/bin/kova-shell`):**
  - Added `kova-init` to copy default configs from `/usr/share/kova/config/` (or a local checkout) into `~/.config/` with automatic timestamped backups, `--merge` upgrade mode (deep-merges `state.json` and preserves monitors, colors, notes, todos, profiles, and `user_*.lua`), `--quickshell-only`, `--with-zshrc`, and `--dry-run`.
  - Added `kova-shell` low-RAM launcher wrapper checking `~/.config/quickshell/shell.qml` first and falling back cleanly to `quickshell -p /usr/share/kova/config/quickshell`.
- **SemVer `5.x.x` Governance (`CONTRIBUTING.md`, `README.md`):**
  - Documented the `5.0.x` (Patch), `5.1.0` / `5.x.0` (Minor — including planned multi-WM Niri support and QML plugin system), and `6.0.0` (Major) versioning policy and release checklist.

### Changed
- **System-Path Fallback Compatibility (User First → `/usr/share/kova` & `/usr/bin`):**
  - Added `resolve_bin()`, `resolve_data_file()`, and `resolve_state_read_file()` to `local/bin/kova_common.py` and added `/usr/share/kova/lib` `sys.path` fallback across all Python helpers (`kova-ctl`, `kova-sddm`, `qs-theme`, `qs-shader`, `qs-livewall`, `qs-display`, `qs-cursor-tint`, `qs-eq`, `qs-cliphist`, `qs-hypr-sync`, `qs-fastfetch`, `qs-capture`, `rice-theme`).
  - Replaced all hardcoded `~/.local/bin/...` invocations across 20 Quickshell QML files with `ShellState.bin("<tool>")` (auto-probing `~/.local/bin` → `/usr/bin` once at startup), added `ShellState.userDataPath()` so running directly from read-only `/usr/share/kova/config/quickshell` still persists mutable state to `~/.config/quickshell/`, and added `/usr/share/kova` fallbacks for `VERSION`, `binds.lua`, and `cava.conf`.
  - Updated Hyprland Lua modules (`env.lua`, `autostart.lua`, `binds.lua`, `appearance.lua`, `input.lua`) to prepend `~/.local/bin` to `PATH`, resolve helpers via `~/.local/bin` → `PATH` (`/usr/bin`), and fall back to `/usr/share/kova/config/quickshell/state.json`.
  - Updated `kova-update` to detect system/AUR package installs (`/usr/share/kova/VERSION` without a local git checkout) and guide users to `paru -Syu` / `yay -Syu` + `kova-init --merge`.
  - Synced stale hardcoded version fallbacks across QML, installer scripts, User-Agents, and docs to `5.0.1` / `KovaShell/5.0`.

---

## [5.0.1] - 2026-12-31

*Hotfix — Depth Lockscreen Font & Weight Picker, Up to 7.5× Lower Idle GPU Usage & Synced Karaoke Desktop Lyrics Fix*

### Added
- **iOS 26-Style Visual Big Clock Font & Weight Picker for Depth Lockscreen & Desktop Clock (`ClockFontPicker.qml`, `StretchClockCanvas.qml`, `ShellState.qml`, `DepthClockView.qml`, `LockScreen.qml`, `StudioLockPreview.qml`, `DesktopEditHud.qml`, `Tab14Lockscreen.qml`):**
  - Added 6 live visual `"12"` numeral style cards (**Modern, Rounded, Stencil, Serif, Slab, Outline**) + the tapered thin-to-bold Weight Slider (`lockClockWeight`, hairline → chunky bold) + optional custom system font family input in both **Studio Canvas (`SUPER + Alt + W` → Lock Screen)** and **Kova Studio (`SUPER + ,` → Lockscreen)** — with full Undo/Redo and live support across all 6 clock layouts.
- **Automated Regression Gates (`tests/test_kova.py`):**
  - Added static checks enforcing slim `Bar.qml` / `VerticalBar.qml` dimensions, lazy `quickshell-glass-drawer`, `quickshell-desktop-no-blur`, `spotify-opaque`, `deskLyricBox` animation target, and `lockClockFont` wiring.

### Changed
- **Slim Idle Bar Layer Surfaces (`Bar.qml`, `VerticalBar.qml`, `rules.lua`):**
  - Dynamically shrinks the idle `quickshell-glass-bar` Wayland layer from `1920 × 916 px` down to **`1920 × 56 px`** on horizontal bars (and `638 × 1080 px` → **`58 × 1080 px`** on vertical rails) whenever drawers/peek are closed, expanding on-demand ONLY while a drawer is open so Bar + Drawer continue sharing **one single Wayland surface & one Kawase blur pass** (`0.00 px` seam, identical shade, **~16× less idle blur area**).
- **Zero-Blur Bottom Desktop Layer & Spotify Opaque Rule (`rules.lua`):**
  - Added `quickshell-desktop-no-blur` for `quickshell-glass-desktop` (`WlrLayer.Bottom`) so Desktop Depth Clock never triggers full-screen Kawase blur passes behind open windows.
  - Added `spotify-opaque` (`opacity = 1.0`, `no_blur = true`, matching `firefox-opaque`) so 60 fps Spotify animations on secondary monitors stop waking up full-window Kawase blur.

### Fixed
- **Desktop Lyrics Widget (`wLyrics`) Sync & Visual Overhaul (`DesktopWidgets.qml`, `MediaService.qml`, `KaraokeLine.qml`):**
  - Fixed a QML animation bug (`target: parent` inside `ParallelAnimation`) that left the bold active lyric line stuck at `opacity: 0.0`, leaving only the small gray upcoming `nextLine` visible (appearing 1 line out of sync).
  - Upgraded `wLyrics` with a live word-by-word synced `KaraokeLine` sweep (`textShadow: true`, `0%` extra GPU FBO), previous/next lyric context lines, tighter `350 ms / 0.20 s` MPRIS drift resync, and immediate anchor reset on track/player changes.

---

## [5.0.0] - 2026-12-31

*Major Feature Release — Studio Canvas, Desktop Depth Clock & iOS 26 Tall Stretch Clock, Animated Ambient LockScreen, Editable Control Center Tile Grid, 1-Click Theme Bundles, Lazy-Loaded Gaming Hub & In-Game HUD (`SUPER + Shift + G`), Peripheral Batteries, Rich Weather, Offline Holidays & Wallpaper-Only Color Grading*

### Added
- **Unified Studio Canvas (`SUPER + Alt + W` — `DesktopWidgets.qml`, `DesktopEditHud.qml`, `StudioLockPreview.qml`, `StudioDockPreview.qml`):**
  - 3-tab full-screen live visual editor (**Desktop / Lockscreen / Dock**) with unified 30-step `Ctrl+Z` / `Ctrl+Shift+Z` Undo/Redo, per-widget shapes (*Rounded / Pill / Soft / Scallop*), per-widget opacity & lock toggles, live 1:1 Lockscreen Depth & Auth preview, live interactive Dock icon-size/lift/style preview, and strict `Loader` lazy-loading (`0 MB` idle RAM).
- **Desktop Depth Clock & iOS 26 Tall Stretch Clock (`DepthClockView.qml`, `StretchClockCanvas.qml`, `qs-depth` v4):**
  - Shared foreground-cutout depth clock layered behind your wallpaper's foreground subject right on the live desktop and seamlessly matched on LockScreen — featuring **iOS 26 Tall Stretch** (adjustable stretch factor with smooth vector stroke-draw animation), **Poster**, **Hairline**, **Minimal**, **Split**, and **Classic** styles.
- **Animated Two-Stage Ambient LockScreen (`LockScreen.qml`):**
  - Seamless transition from the desktop Depth Clock into a clean Ambient stage (giant depth clock + date/weather + subtle unlock hint), opening a centered Material 3 Hero Auth bar right under the clock on any key/click — with full PAM `"login"` fallback and FIDO2/fingerprint compatibility.
- **Editable Control Center Tile Grid (`ControlCenterTileGrid.qml`, `ControlCenter.qml`, `IslandControlCenter.qml`):**
  - Live **Edit Grid** mode in both Control Centers: reorder tiles, toggle `1×1` / `2×1` spans, switch 2–4 column grids, add/remove tiles from a lazy-loaded palette, or reset to defaults (`ccTilesJson`, `ccGridCols`).
- **App Launcher `Most Used` & Smart Categories (`AppLauncher.qml`):**
  - Top **Most Used** MRU strip plus instant category filter pills (*All, Internet, Dev, Media, Games, Graphics, Office, System*) with `Tab` cycling.
- **1-Click Theme Bundles with Instant Revert (`Tab00Appearance.qml`, `ShellState.qml`):**
  - Curated full-desktop look bundles with optional wallpaper-color preservation (`bundleKeepWallColors`) and 1-click **Revert** snapshot.
- **7 Workspace Styles & 4 Battery Indicator Styles (`LiquidWorkspaces.qml`, `VerticalBar.qml`, `BatteryIndicator.qml`, `Tab02PanelDock.qml`):**
  - Expanded horizontal & vertical bars to 7 workspace styles (*Pills, Bars, Numbers, Dots, Lines, Letters, Pac-Man*) and modular lazy-loaded battery indicators (*Pill, Ring Canvas, Bar, Icon*).
- **Gaming Hub & Lazy-Loaded In-Game HUD Game Bar (`SUPER + Shift + G` — `GameBar.qml`, `Tab09System.qml`):**
  - Granular Game Mode rules (*Keep Blur*, *Keep Animations*, *Keep Shadows*, *Pause Live Wallpaper*) plus a strictly lazy-loaded (`0 MB` idle RAM) top HUD bar with live CPU/GPU/VRAM/Temp/RAM/Ping telemetry, Game Mode toggle, Digital Vibrance slider, Gaming EQ toggle, Screenshot, Screen Recorder with live timer, Mic mute, and Master Volume slider.
- **Peripheral Batteries (`PowerService.qml`, `ControlCenter.qml`, `IslandControlCenter.qml`):**
  - Wireless mouse, keyboard, headset, stylus, and gamepad battery telemetry via `upower` / `/sys/class/power_supply` (polled strictly on-demand while Control Center is open — `0%` idle CPU).
- **Moon Phase, UV Index & Atmospheric Pressure (`WeatherService.qml`, `SolarArcWeather.qml`):**
  - Real astronomical moon phase + illumination, live & daily max UV Index, and surface atmospheric pressure (`hPa`).
- **Offline PL & EN Calendar Holidays (`CalendarService.qml`, `MediaPopup.qml`, `DesktopWidgets.qml`):**
  - Built-in offline holiday engine (fixed dates + Computus Easter/Corpus Christi + US floating holidays) with holiday dots, tooltips, and next-holiday summary.
- **Wallpaper-Only Saturation / Hue / Brightness (`WallpaperPicker.qml`, `qs-livewall`, `ShellState.qml`):**
  - Adjust Saturation, Hue, and Brightness strictly for the wallpaper (`mpvpaper` IPC at `0 ms`, `linux-wallpaperengine` scene props, or atomic `ffmpeg`-graded static `awww` cache) without affecting windows or screen shaders.

### Changed
- **Faster `qs-depth` v4 Engine:** Full-resolution trimap edge refinement (`ImageChops.subtract` + C `bytes.find(255)`) for **5–10× faster** cutout generation (~1.0 s at 1080p) with sky-color halo decontamination.
- **Idle RAM & GPU Optimizations:** Wrapped all 8 Desktop Widgets (`wClock`..`wQuickLaunch`), `Bar.qml` `CrownBarSurface` / `islandNotch` / `barKaraoke`, `VerticalBar.qml` `VerticalWorkspaces`, and `ControlCenter.qml` `EmojiPickerGrid` under lazy `Loader`s; gated `RoundedImage` decoding, `WallpaperPicker` models, `DesktopEditHud` photo thumbs, and `MediaPopup` Cava/lyrics when hidden (~139 MB dual-monitor PSS, 0% idle GPU).

### Fixed
- Eliminated missing-texture glitches on notification attachments (`NotificationService.safeImageUrl` + `Image.Ready`), Depth Clock side glyph clipping, Karaoke line overlaps, and launcher search result wrapping.
- Hardened multi-monitor & edge cases: `ShellState.resolveScreenName()` fallback on monitor disconnect, `lockTransitioning` IPC guard, `qs-display` disconnected-profile blackout guard, exponential `-e4` brightness readback in `PowerService`, declarative `_backoffPause` in `SystemStatsService`, `MediaService` player-exit reset & smooth seek fallback, network-reconnect auto-refresh in `WeatherService`/`UpdateService`, safe `shlex` quoting + atomic writes in `qs-hypr-sync`, LUKS/raw-partition `canMount` guard + Polkit `eject` retry in `qs-disks`, batched `nmcli` in `qs-netbt`, and `spicetify` config batching in `qs-theme`.

---

# Kova v4.9.0

**Security Hardening, Hyprland 0.57.2 Lua Dispatch Fixes, Atomic State Engine (`kova_common.py`), GPU/VRAM Performance Wins, Multi-Distro Installer Fixes & Automated CI Test Suite**

### Critical Fixes & Security Hardening
- **Hyprland 0.57.2 Lua Dispatch Migration (18 Broken Calls Fixed):**
  - Updated all remaining legacy non-Lua dispatches (`workspace`, `focuswindow`, `closewindow`, `movetoworkspacesilent`) in `Bar.qml`, `Dock.qml`, `AppLauncher.qml`, and `qs-scratchpad` to native `hl.dsp.focus(...)`, `hl.dsp.window.close(...)`, and `hl.dsp.window.move(...)` — restoring Dock window focus/close buttons, Island Bar workspace clicks/scroll, AppLauncher window switching, and Quake Scratchpad moves on Hyprland 0.57+.
- **Privilege & Input Security Hardening:**
  - **`kova-sddm`:** Drops root privileges (`user`/`group`) before executing `qs-depth`, opens wallpaper/avatar/mask images with `O_NOFOLLOW` + ownership & image magic-byte validation, expands `~` against the invoking user's home, refuses `stage` as root, and prevents self-referential `.bak` overwrites from breaking `uninstall`.
  - **LockScreen & SDDM (`LockScreen.qml`, `shell.qml`, `sddm/kova/Main.qml`):** Guards `IpcHandler` actions while locked, adds automatic PAM `login` fallback if `/etc/pam.d/hyprlock` is absent, surfaces PAM info/error prompts, allows empty-password submit for biometric/FIDO2 (`pam_fprintd` / `pam_u2f`), and fixes the Control Center Lock quick action (`openLockScreen()` → `lockScreen()`).
  - **Private Runtime Storage (`$XDG_RUNTIME_DIR/kova`, `0700`):** Moved clipboard image thumbnails (`qs-cliphist`), Optical Loupe screenshots (`ShellState.qml`), pinned captures (`qs-capture`), album art cache (`MediaService.qml` + `curl` protocol/size limits), recorder logs (`qs-record`), livewall sockets/logs (`qs-livewall`), and temporary Matugen configs (`rice-theme`) out of world-writable `/tmp`.
  - **CLI & Path Hardening:** Disabled unnecessary `allow_remote_control` in `kitty.conf`, added `--` terminators to `AppLauncher` `fd` search and all 10 `wl-copy` / `notify-send` call sites, passed Wi-Fi passwords via stdin (`qs-netbt` `wifi-connect-stdin`) instead of `/proc/<pid>/cmdline`, added `realpath` containment checks to `qs-capture delete-file` and `qs-livewall`, restricted `qs-wallhaven` to HTTPS Wallhaven hosts with bounded streaming, guarded `qs-sysmon` `os.kill` against `pid <= 1`, validated `xdg-open` links (`^https?://`), and whitelisted imported profile fields.
  - **`sync-from-system.sh`:** Added symlink self-wipe protection (`readlink -f`) and synced all v4.6–4.9 backend scripts.
- **Atomic Shared Backend Library (`local/bin/kova_common.py`):**
  - Replaced non-atomic direct `state.json` writes across `qs-theme`, `qs-livewall`, `qs-shader`, `qs-capture`, and `rice-theme` with `flock`-protected atomic `patch_state()` (aborts safely on transient parse errors instead of wiping `state.json`), plus PID `/proc/<pid>/cmdline` verification before signaling in `qs-livewall` and `qs-eq`.

### Functional & Multi-Distro Fixes
- **UI & Services:** Added missing `Theme.tertiaryContainer`, `Theme.fgTertiaryContainer`, and `Theme.surfaceContainerLowest` tokens (fixes USB badges in `DisksPanel` and fallback thumbs in `StudioDesktopThumb`), fixed Island Bar Cava scaling (`/ 100.0`), synced Desktop Sticky Note widget to `notes.json`, fixed `MediaService.cyclePlayer()` and empty-title LRCLIB lookups, fixed `WeatherService` `0.0°` coordinates + boot retry backoff, fixed `NotificationService` C++ memory leak & prototype-key crash, migrated 15 `SplitParser { splitMarker: "" }` handlers to `StdioCollector { waitForEnd: true }` (fixes >4 KB JSON/wallpaper truncation), fixed `OpticalLoupe` double texel offset at 2× zoom, fixed `AppLauncher` `kib` unit conversion & `PowerMenu` `Ctrl+L`, and auto-normalized `barStyle: "island"` when moving to vertical rails.
- **Backend Scripts:** Fixed `qs-disks` LUKS/LVM (`/dev/mapper/*`) support, recursive partition flattening & interactive Polkit fallback; fixed `qs-livewall` Workshop preset (`dependency`) and `web`/`application` classification + `ffmpeg` timeouts; fixed `qs-sysmon` dropping multi-word processes like Firefox `Web Content`; fixed `qs-theme` Ghostty/Foot comment blocks, Alacritty `import` merging, and string-safe `_strip_jsonc`; fixed `qs-record` missing `toggle` case; fixed `qs-updates` `LC_ALL=C`; fixed `qs-display` 0-monitor blackout prevention & monitor `transform` persistence; fixed `rice-theme`/`qs-theme` light-mode `adw-gtk3` theme name; fixed `kova-update` safe `install.state` parsing & skipping `__pycache__`.
- **Installer & Configs:** Fixed `kova-tui-installer.py` writing `deviceProfile` instead of `deviceType` (restores Laptop profile on first boot), unified `doas`/`sudo` detection (`KOVA_PRIV_CMD`), added missing Debian/Ubuntu Qt6 SDDM modules + `intel-media-va-driver` + `firefox-esr`, DNF4 fallback, Arch `pacman -Sy` before `-Si`, and `xdg-desktop-portal-hyprland` across distros; exported Wayland env to D-Bus/systemd in `autostart.lua`; removed hardcoded `/home/kalugz` paths from `matugen/config.toml`, `btop.conf`, `zshrc`, and `I18n.qml`; fixed `zsh-syntax-highlighting` load order and `calibrate.glsl` gamma zero-clamp.

### Performance & Quality
- **GPU / VRAM / Battery:** Gated `KaraokeLine` `MultiEffect` glow on visibility and lazy-loaded it inside `MediaPopup` (eliminates 15–20 simultaneous 60 fps FBOs), defaulted `RoundedImage.cacheImage` to `false` with visibility-gated mask FBOs, added `sourceSize` bounds to clipboard/toast/Alt+Tab images and `constraintSize` to Dock/Alt+Tab `ScreencopyView`, lazy-loaded `VerticalBar` Crown `Canvas`, paused `SystemStatsService`, `NetworkService`, `PowerService`, and `MediaService` Cava/lyrics during lock/Game Mode/Zen Mode, replaced `RecorderService` 1 s `bash -lc` polls with direct `pgrep`, and debounced `Hyprland.refreshToplevels()` & `stateFile` reloads.
- **Automated Tests & CI:** Added `tests/test_kova.py` (unit tests + static regression gates) and `.github/workflows/ci.yml`.

---

# Kova v4.8.0

**Steam Wallpaper Engine Workshop Discover & 1-Click Subscribe + Scene Engine Fix, Standalone Kova Disks & Storage Studio App, Smooth Kova Studio Close Fade & Automatic Login Manager Setup (`SDDM + Kova Qt6` / `Ly`)**

### What's New in v4.8.0
- **Steam Wallpaper Engine Scene Fix (`qs-livewall` + `rice-theme`):**
  - Fixed `linux-wallpaperengine` multi-monitor launch arguments by properly pairing `--scaling fill --screen-root <monitor> --bg <item_dir>` per monitor (with automatic fallback if an older fork lacks `--scaling`).
  - Added automatic `--assets-dir` discovery across native Steam, Flatpak Steam, and custom `libraryfolders.vdf` drives (`steamapps/common/wallpaper_engine/assets`).
  - Added launch liveness verification (`0.75 s`) and real error logging (`/tmp/kova-lwe.log` + desktop `notify-send` alert on failure) plus `rice-theme --colors-only` so low-res square Workshop `preview.jpg` thumbnails **only** extract Matugen v4 colors and never overwrite your `awww` wallpaper with a blurry static preview.
  - Replaced `pkill -x linux-wallpaperengine` (broken by Linux's 15-char `/proc/comm` limit) with surgical `/proc/<pid>/cmdline` matching and added case-insensitive Workshop video file lookup.
- **Steam Workshop Discover & 1-Click Subscribe (`SUPER + W` → `Live` → `Discover Workshop`):**
  - Browse and search public Steam Wallpaper Engine Workshop (`AppID 431960`, SFW `Everyone` filter, zero API keys!) directly inside the Wallpaper Picker with quick tags, **Video (`mpvpaper`-ready) / All / Scene** filters, **Popular / Trending / Top Rated / Newest** sorting, resolution (`4K`/`1440p`/`1080p`), file size, subscriber counts, and `✓ Installed` detection.
  - Click any card to jump directly into Steam (`steam://url/CommunityFilePage/<id>`) for 1-click Subscribe, then tap **Rescan** right inside the confirmation bar.
- **Standalone Kova Disks & Storage Studio App (`qs-disks` + `DisksStudio.qml` + `kova-disks.desktop` + `Kova Studio → Hardware → Disks`):**
  - Native Material 3 Expressive storage manager (`0 MB` idle RAM, `0%` background polling, zero `sudo`) launchable as a standalone app via **`SUPER + R` → `Kova Disks`** (or `@disks` / `kova-ctl disks`) **and** embedded inside `Kova Studio → Hardware → Disks & Storage` with an **Open App** pop-out button.
  - Displays physical **NVMe / SSD / HDD / USB** drives, live `/sys/class/hwmon` temperatures, `/proc/mounts`-accurate mountpoints & filesystems, usage progress bars, file manager launch, and 1-click **Mount / Unmount / Safe USB Eject** via `udisksctl` (with system partition protection and distro install hints when `udisks2` is absent).
- **Smooth Open/Close Fade & Scale Transitions (`SettingsWindow.qml` + `DisksStudio.qml` + `ShellState.qml`):**
  - Added `settingsVisible` + `settingsCloseTimer` (`animMs(185)`) so closing **Kova Studio** (`SUPER + ,` / `Esc` / `×`) smoothly fades (`1 → 0`), scales (`1.0 → 0.962`), and drifts down `10 px` before cleanly unloading the `Loader` (`0 MB` idle RAM) while immediately releasing keyboard focus.
- **Automatic Login Manager Picker (`install.sh --dm sddm|ly|none` + `scripts/kova-tui-installer.py`):**
  - Upgraded the TUI & CLI installers with a cyclable **Login Manager** step supporting **SDDM + Kova Material 3 Qt6 Theme**, **Ly (Minimalist TUI)** (with Arch `ly@tty2.service`, systemd `ly.service`, and Gentoo OpenRC auto-detection), or **Keep Current**.

---

# Kova v4.7.0

**Display Color Calibration Studio ("NVIDIA Control Panel for Hyprland"), Live Cursor Color Studio (Native Xcursor Binary Compiler + Matugen Sync), Expressive Font Studio & Steam Wallpaper Engine 3-Step Quick Guide**

### What's New in v4.7.0
- **Display Color Calibration Studio (`config/hypr/shaders/calibrate.glsl` + `qs-shader` + `Kova Studio → Display & Night`):**
  - Added a unified 7-parameter **GLES 3.00 GPU Color Calibration Studio** right inside `Kova Studio → Display & Night` — bringing live desktop monitor controls to **AMD, Intel & NVIDIA** alike: **Brightness** (`-30%..+30%`), **Contrast** (`60–150%`), **Gamma** (`0.60–1.80`), **Digital Vibrance** (`0–180%`), and collapsible per-channel **Red / Green / Blue Gain** (`50–150%`) white-balance sliders.
  - Ships with **6 one-click presets** (*Neutral 0% GPU*, *Gaming Vivid*, *Cinema*, *Night Soft*, *Cool 7500K*, *Warm 5500K*), live `110 ms` debounced Hyprland Lua IPC compilation (`hyprctl eval`), startup persistence, and automatic **0% GPU shader shutoff** whenever all values return to Neutral.
- **Live Cursor Color Studio (`qs-cursor-tint` + `qs-theme` + `qs-hypr-sync` + `Kova Studio → Appearance`):**
  - Built a pure Python 3 + Pillow **native Xcursor v1.0 binary compiler** (`qs-cursor-tint`, zero `xcursorgen` dependency!) generating 4×-supersampled anti-aliased cursors across 11 shapes (`16 / 24 / 32 / 40 / 48 px` + 90 X11/Wayland aliases) in **~155 ms** to `~/.local/share/icons/Kova-Tinted/` (auto-mirrored to `~/.icons/Kova-Tinted` for universal Hyprland/libXcursor/XWayland discovery).
  - Supports **Match Wallpaper (Matugen v4 auto-sync)** — automatically recoloring your cursor on every wallpaper/palette change via `qs-theme` — plus **9 curated color swatches**, custom **`#HEX`** entry, and **Dark / White / Accent** outline styles with instant live Hyprland cache flush.
  - Hardened `qs-hypr-sync cursor` so any user-installed cursor theme in `~/.local/share/icons/` is automatically mirrored to `~/.icons/` for reliable Hyprland loading.
- **Expressive Font Studio (`qs-hypr-sync list-fonts` + `Kova Studio → Appearance`):**
  - Upgraded the typography picker with a live **`Aa` Specimen Banner**, real `fontconfig` detection (`fc-list`, lazy-loaded on Appearance open), curated expressive Material 3 presets (**Inter**, **Inter Display**, **Google Sans / Product Sans**, **Plus Jakarta Sans**, **Outfit**, **DM Sans**, **Adwaita Sans**, **Noto Sans** + auto-detected bonus modern fonts), installed `✓` / missing `○` badges with 1-click Gentoo/Arch install command copy, and custom family override.
- **Steam Wallpaper Engine 3-Step Quick Guide (`WallpaperPicker.qml → Live`):**
  - Added a toggleable **`󰋗 Workshop Guide`** pill (and automatic 3-step onboarding card when opening an empty **Steam Workshop** filter) clearly explaining Steam Proton download-only setup (`AppID 431960` — no need to launch WE), native `mpvpaper` playback for Video packs, optional `linux-wallpaperengine` for Scene packs, and live detected Workshop paths & engine badges.

---

# Kova v4.6.0

**Notification Center v2 (App Grouping + Persistence + Rich Banners), Kova Smart Routines (Solar Schedule, Auto-Game EQ & Vibrance, Battery Eco), Named Drop-Down Quake Scratchpads (`SUPER + ~`), Multi-Tab Markdown & Checklist Notes (`SUPER + G`) & Modular Lazy-Loaded Kova Studio**

### What's New in v4.6.0
- **Notification Center v2 (`NotificationService.qml` + `NotificationToasts.qml` + `ControlCenter.qml` + `IslandControlCenter.qml`):**
  - **Per-App Collapsible Grouping:** Multiple alerts from the same app automatically collapse into expandable stacks with count badges (`2 ▸`), 1-click group clear, and inline app mute across both Control Centers.
  - **Persistent History (`~/.config/quickshell/notif_history.json`):** Stores up to 50 recent notifications safely across Quickshell restarts (`notifGroupByApp` & `notifPersistHistory` toggles in `Kova Studio → Notifications`).
  - **Rich Inline Image Banners & Toast Polish:** Floating toasts render attached photos/screenshots as rounded full-width banners (`132 px`, respecting Compact & Privacy modes), add a 1-click **Mute App (`󰂛`)** header button, and upgrade the expiration bar into a cleanly inset rounded Material 3 pill.
- **Kova Smart Routines (`ShellState.qml` + `Kova Studio → System`):**
  - **Astronomical Sunrise & Sunset Schedule:** Auto Dark ↔ Light Mode and Auto Night Light now read exact local sunrise/sunset times from `WeatherService` (zero extra API requests) while respecting manual overrides within the current half-cycle.
  - **Smart Auto-Game Routine:** Supports custom extra game window classes (`routineGameClassesCsv`) and optional automatic **Gaming EQ preset** (`routineGameAutoEq`) + **GPU Digital Vibrance (`1.25×`)** (`routineGameAutoVibrance`) on game launch, cleanly restoring your exact pre-game EQ and shader on exit.
  - **Laptop Battery Eco Routine (`routineBatteryEco`):** Event-driven (`0%` polling) switch to Solid Matte + `15 Hz` Eco lyrics + Live Wallpaper pause on battery, restoring your exact appearance on AC.
- **Named Drop-Down Quake Scratchpads (`qs-scratchpad` + `binds.lua` + `rules.lua`):**
  - Dedicated floating, centered (`76% × 70%`) drop-down workspaces on `special:kova_*`: **`SUPER + ~`** (Drop-Down Kitty Terminal), **`SUPER + Shift + B`** (Drop-Down `btop`), and **`SUPER + Shift + M`** (Drop-Down Spotify / Music with `cava` fallback) — plus `kova-ctl scratchpad` and `@scratch` launcher actions.
- **Multi-Tab Markdown & Checklist Notes v2 (`SUPER + G` — `QuickNotes.qml`):**
  - Rebuilt QuickNotes into a **Multi-Tab Markdown Scratchpad** (`notes.json`, auto-migrating legacy `notes.txt` safely and preserved by `kova-update`) with tab creation (`Ctrl+T`), inline rename, **Edit / Preview (`Ctrl+E`)**, **interactive clickable `- [ ]` checkboxes** that update Markdown live, `+ [ ]` quick task insert, task progress badge, and `.md` export to `~/Documents/KovaNotes/`.
- **Modular Lazy-Loaded Kova Studio (`SettingsWindow.qml` → `components/settings/*.qml`):**
  - Refactored the monolithic 8,826-line `SettingsWindow.qml` into a crisp 1,355-line host shell + **17 focused on-demand `Loader` tab modules** (`TabHome.qml` + `Tab00Appearance.qml`..`Tab15Fastfetch.qml`), cutting idle PSS to **~124 MB** and Studio peak RAM by **~40 MB** with zero visual regressions.

---

# Kova v4.5.4

**Hyprland GPU Screen Shaders Studio (8 GLES 3.00 Filters) & 2-Pane Clipboard Studio v2 with Persistent Pinned Snippets**

### What's New in v4.5.4
- **Hyprland GPU Screen Shaders & Visual Filters Studio (`qs-shader` + `config/hypr/shaders/*.glsl` + `appearance.lua` + `Kova Studio → Display & Night`):**
  - Added **8 native Hyprland GLES 3.00 post-processing shaders** (`0%` extra GPU when off, zero background daemons): **Digital Vibrance** (`1.00–1.60×` perceptual gaming saturation boost without clipping), **Grayscale Focus**, **Warm Paper** (shader-level reading filter that works even in fullscreen games), **Retro CRT** (scanlines & phosphor vignette), **High Contrast**, and **Colorblind LMS Daltonization** (*Protanopia*, *Deuteranopia*, *Tritanopia*).
  - Uses native **Hyprland 0.57+ Lua IPC** (`hyprctl eval 'hl.config({ decoration = { screen_shader = ... } })'`) with unique per-strength cache paths for instant live slider recompilation, automatic `hyprctl configerrors` rollback protection, `appearance.lua` startup persistence, `kova-ctl shader <id|off>`, and `@shader` Command Palette actions.
- **Clipboard Studio v2 (`SUPER + Shift + V` — `ClipboardPopup.qml` + `qs-cliphist`):**
  - Rebuilt `SUPER + Shift + V` into a dedicated lazy-loaded (`0 MB` idle) **2-Pane Material 3 Clipboard Studio (`804×522`)** with category filter pills (*All / Pinned / Images / Links / Colors / Multi-line*).
  - **Persistent Pinned Snippets (`~/.config/quickshell/pinned_clips.json`):** Star any text snippet (`Ctrl+P` or inline ★ button) — preserved permanently across `cliphist wipe`, reboots, and `kova-update`.
  - **Live Right-Side Preview Studio:** On-demand full multi-line text viewer (`qs-cliphist preview`, preserving every real newline with live line/char counts), large crisp image previews, interactive HEX color cards (`HEX / RGB / HSL`), 1-click URL opener, detached Wayland `wl-copy` persistence (eliminating truncated/flattened multi-line pastes), and `StdioCollector` upgrade in `ShellState.qml`.
- **Sculpted Edge-Fused Dock (`Dock.qml` + `CrownSurface.qml`):**
  - Added **Sculpted Dock** geometry (`dockStyle`: *Auto / Sculpted / Floating* in `Kova Studio → Panel & Dock`) — in Sculpted / Attached / Island modes the Dock now fuses flush (`0 px` gap) into the bottom screen edge with C1-continuous concave shoulder wings matching the Sculpted Bar.

---

# Kova v4.5.3

**Kova Solar Arc Weather, Dock v2 (Unpinned Running Apps + Live `ScreencopyView` Previews + Right-Click Menu), Command Palette v3, 7 New App Theming Targets & Live Wallpapers v2 QoL**

### What's New in v4.5.3
- **Kova Solar Arc Weather (`SolarArcWeather.qml` + `WeatherService.qml` + `MediaPopup.qml`):**
  - Added a dedicated lazy-loaded **Weather** tab (`Loader` = **0 MB idle RAM / 0% idle GPU**) inside Kova Hub (`SUPER + A`), also reachable in 1 click from the Calendar tab's weather strip or `qs ipc call shell openWeatherPopup`.
  - Features an original Material 3 Expressive 2D Canvas **Celestial Horizon Dome** with an animated **Sun (rotating solar rays) / Moon (night crescent)** gliding along the parabolic horizon arc (`360 ms`, `OutCubic`), real **Sunrise & Sunset** horizon ticks, a smooth **cubic Bézier 24h temperature wave** with an animated gliding active bead, **8 interactive 3-hour scrub pills (`00:00`–`21:00`)**, 4 telemetry chips (*Feels Like, Rain %, Wind, Humidity*), and an interactive **5-day forecast selector** — all powered by a single `StdioCollector` Open-Meteo request (zero extra API calls).
  - Updated `Bar.qml` dynamic Sculpted Crown cutout and `VerticalBar.qml` fixed drawer width (`barW + 592`) for **0.0 px** zero-seam docking across all horizontal and vertical bars.
- **Dock v2 (`Dock.qml` + `ShellState.qml` + `SettingsWindow.qml`):**
  - **Running Unpinned Apps:** Dynamically displays open apps not pinned to the Dock behind a subtle hairline separator with distinct tertiary running indicators and Material You monogram fallbacks.
  - **Live `ScreencopyView` Hover Thumbnails:** Hovering any running Dock icon shows crisp horizontal live window preview cards (`174×122`) wrapped in a hover-only `Loader` (**0% idle GPU** when unhovered), with workspace chips, click-to-focus, and close buttons.
  - **Inline Right-Click Context Menu:** Right-clicking any pinned or running Dock icon opens a floating M3 menu (*New Window*, *Focus Window*, *Pin / Unpin to Dock*, *Close All Windows*, *Dock Settings…*), with toggles in `Kova Studio → Panel & Dock`.
- **Command Palette v3 (`AppLauncher.qml` + `kova-update`):**
  - **MRU Frequency Ranking (`~/.config/quickshell/app_freq.json`):** Frequently and recently launched apps naturally float to the top (git-ignored and preserved by `kova-update`).
  - **4 New Instant Prefixes:** `/` (*Open Windows* with `Ctrl+Delete` close), `;` (*Clipboard History* search & copy), `:` (*Instant Emoji Search*), and `!` (*One-shot Process Killer* sorted by CPU/RAM with `Enter` `SIGTERM` / `Shift+Enter` `SIGKILL`).
  - Added **Gentoo Wiki** (auto-prioritized on Gentoo) in `?` web search plus `@weather` and `@widgets` actions.
- **Expanded App Auto-Theming (`qs-theme` — 18 Total Targets):**
  - Added auto-detection, harmonious 16-color Material You ANSI derivation, `.bak` config backups, and clean toggle-off rollback for **Zen Browser**, **Ghostty**, **Alacritty**, **WezTerm**, **Foot**, **Zed Editor**, and **Obsidian Vaults** (native + Flatpak where applicable).
- **Live Wallpapers v2 QoL & `deps.sh` Optional Verifier (`qs-livewall` + `WallpaperPicker.qml` + `deps.sh`):**
  - Added automatic **Laptop Battery Eco Auto-Pause** (`PowerService` hook), collapsible **Custom Extra Video Folders** bar (`liveWallExtraDirs` + `--extra-dirs`), file/item size labels on Live cards, and optional checks for `mpvpaper`, `ffmpeg`, `tesseract`, and `zbarimg` in `deps.sh --check-only`.

---

# Kova v4.5.2

**Live Wallpapers (`mpvpaper` / `awww` GIF) & Steam Wallpaper Engine Workshop (`AppID 431960`) with Smart 0% GPU Auto-Pause**

### What's New in v4.5.2
- **Live Wallpapers & Steam Wallpaper Engine Workshop (`qs-livewall` + `WallpaperPicker.qml` + `autostart.lua`):**
  - Added a dedicated **Live** tab in the Wallpaper Picker (`SUPER + W`) scanning local animated **`.gif` / `.webp`** (`awww`, zero extra deps), hardware-accelerated **`.mp4` / `.webm` / `.mkv`** videos (`mpvpaper`), and **Steam Wallpaper Engine Workshop (`AppID 431960`)** libraries (including Flatpak Steam & custom `libraryfolders.vdf` drives).
  - Workshop **Video** items run natively via `mpvpaper` (no `linux-wallpaperengine` needed!), while interactive **Scene** items launch via optional `linux-wallpaperengine` (showing clean distro-aware install hints when absent).
  - Automatically extracts a video frame via `ffmpeg` (or Workshop `preview.jpg`) to keep **Matugen v4**, **Lockscreen**, and **SDDM** synced with your live wallpaper's palette.
  - **Smart Auto-Pause Power Guard (0% GPU under windows/games):** pauses `mpvpaper` via Unix IPC socket (`/tmp/kova-mpvpaper.sock`) or `linux-wallpaperengine` via `SIGSTOP`/`SIGCONT` whenever windows cover the desktop, Game Mode (`SUPER + F1`) is active, or the screen is locked — plus Mute/Audio toggle, 30/60 FPS cap, and automatic restore on login (`autostart.lua`).

---

# Kova v4.5.1

**Material 3 Expressive Kova Studio Redesign — Slim Icon Navigation Rail, Breadcrumb Header, Visual Real-Wallpaper Hero & Style Cards & Sculpted Bar Fix**

### What's New in v4.5.1
- **Slim Material 3 Navigation Rail (`58 px`) & Kova Cup Home Emblem (`SettingsWindow.qml`):**
  - Replaced the 244 px text sidebar with a calm, Android/Material You slim icon rail featuring your vector `KovaIcon` cup at the top, 10 focused destination hubs, floating hover tooltips, and +185 px of extra horizontal breathing room for settings content.
  - Added a subtle warm Material You frame border (`Theme.primary` tint) and contextual top pill sub-tab bars (*Appearance · Profiles · Fastfetch*, *Bar · Dock · Control Center*, *Windows · Keybinds · Notifications*, *Audio · Equalizer*, *Display · Network*, *System · Weather & Region*) while preserving 100% of existing tab indices (`0..15`) and deep-link shortcuts.
- **Breadcrumb Top Bar & Floating Pill Search (`Ctrl+F`):**
  - Added circular `←` Back button, uppercase micro-breadcrumb (`HOME · PANEL & DOCK`), 22 px bold page title, and an always-accessible top-right Search pill with a floating instant-jump results popover.
- **Live Real-Wallpaper Hero & 3-Column Visual Style Cards (`StudioDesktopThumb.qml` + `SettingsCard.qml`):**
  - Built a lightweight shared-texture (`420×240` cached pixmap, `< 0.5 MB` RAM, `0%` idle GPU) miniature desktop renderer showing your actual wallpaper, a translucent window, and exact bar/surface silhouettes.
  - Added a new **Material You Home Bento Hub** (`SUPER + ,`), **Hero Showcase Cards** (*Your Bar*, *Your Surface*), and **3-column clickable real-wallpaper style grids** with circular `✓` active badges for all 5 Bar Styles (*Sculpted, Island, Floating, Attached, Pills*) and all 6 Surface Materials (*Airy, Silk, Velvet, Smoked, Vivid, Pure Solid*).
  - Upgraded `SettingsCard.qml` headers with soft circular Material 3 tonal icon medallions across all 16 Studio tabs.
- **Sculpted Bar (`crown`) Exclusive Zone Fix (`Bar.qml`):**
  - Updated `exclusiveZone` in Sculpted mode from `wingH` to `crownH` (refined to `barH + 4`), preventing the center crown arch from protruding over top tiled window borders without causing window jump when opening drawers.

---

# Kova v4.5.0

**Depth Effect Lockscreen & SDDM, Visual Desktop Widgets Edit Mode (`SUPER + ALT + W`) + 5 Expressive Widgets, `awww` 240 Hz Transition Studio, Interactive TUI Installer + `get.sh`, Discord & VS Code Matugen Theming, Capture OCR/QR/Pin-to-Screen & Flat Coffee Emblem**

### What's New in v4.5.0
- **Depth Effect Lockscreen & Depth SDDM (`qs-depth` + `LockScreen.qml` + `sddm/kova` + `Kova Studio → Lockscreen`):**
  - Places a giant sculptural two-tone clock *behind* your wallpaper's foreground mountains, trees, or subject with **0% extra runtime GPU** using a cached RGBA foreground cutout PNG (`~/.cache/kova/depth/`).
  - Powered by `local/bin/qs-depth` — pure Python 3 + Pillow `horizon` sky/foreground segmentation (~0.57 s cold, ~2 ms cache hit, zero heavy ML downloads) with optional automatic `rembg` support when installed.
  - True 16:9 live composition preview in `Kova Studio → Lockscreen` with vertical position (`4–42%`), depth clock size (`110–260 px`), edge sensitivity (`20–85%`), and Regenerate controls — automatically synced to the **Kova SDDM Qt6 Login Screen** (`kova-sddm preview` / `sync`) with bottom-center auth capsule and OpenRC `elogind` / `systemd` power dock.
- **Desktop Widgets Visual Edit Mode (`SUPER + ALT + W` / `kova-ctl widgets`) + 5 New Lazy-Loaded Expressive Widgets:**
  - Full-screen visual Edit Mode (`DesktopEditHud.qml` + `DraggableCard.qml`) that elevates desktop widgets cleanly to `Overlay` above open windows, featuring a 32 px dot grid, magnetic 8 px & center-screen alignment guides (`Alt` = 1 px free move), corner stretch scaling (`70–165%`), arrow-key nudging, 30-step **Undo / Redo (`Ctrl+Z` / `Ctrl+Shift+Z`)**, **Cancel** session rollback, and a right-side 13-widget catalog & inline inspector drawer.
  - Enabled native **Frosted Kawase blur** (`quickshell-glass-desktop`) on all framed widgets and Edit Mode panels while keeping the wallpaper veil and frameless widgets crisp (`alpha < 0.30`).
  - Added 5 new lazy-loaded widgets (`Loader` = **0 MB RAM / 0% GPU** when disabled): **Big Desktop Lyrics**, **Transparent Cava Visualizer**, **M3 Expressive Scalloped Photo Frame** (`ScallopShape.qml`), **M3 Scalloped Countdown Medallion**, and **World Clock** (pure JS `Intl`, zero subprocesses).
- **Animated Wallpaper Transition Studio (`rice-theme` + `WallpaperPicker.qml` + `Kova Studio → Colors`):**
  - Added 7 `awww` / `swww` transition styles (**Ripple/Grow**, **Wave**, **Wipe**, **Outer Ring**, **Fade**, **Random**, **Instant 0 ms**) with duration (`0.25–2.50 s`), sweep angle (`0–330°`), high-refresh **30 / 60 / 120 / 144 / 240 Hz** support, and **Cursor-Origin Ripple** (`hyprctl cursorpos -j` normalized across multi-monitor setups).
  - Added a 1-click transition cycle pill right inside the 3D Wallpaper Carousel (`SUPER + W`).
- **Interactive Kova TUI Installer + `get.sh` One-Liner + Flat Coffee Branding:**
  - Built `scripts/kova-tui-installer.py` (pure Python 3 stdlib bilingual `EN/PL` 6-step full-screen wizard with animated steaming coffee cup, block-art previews, and live progress logs) launched automatically by `install.sh` and `get.sh` (`curl -fsSL https://raw.githubusercontent.com/kalugz/Kova/main/get.sh | bash` with `/dev/tty` reattachment and uncommitted-edit protection).
  - Redesigned a crisp flat geometric Kova coffee-cup logo (`assets/kova-logo.svg`), pure-Canvas vector bar/dock/wheel emblem (`KovaIcon.qml`, selectable in `Kova Studio → Panel & Dock`), and matching Fastfetch ASCII art (`config/fastfetch/kova-cup.txt`).
- **Discord & VS Code / VSCodium Matugen Auto-Theming (`qs-theme` + `Kova Studio → Colors`):**
  - Added auto-detected live theming for **Discord clients** (*Vesktop, Vencord, Equibop, BetterDiscord, Legcord, Dorion*, native + Flatpak) via `kova-matugen.theme.css` with automatic `enabledThemes` management & `.bak` backups.
  - Added auto-detected live theming for **VS Code / VSCodium / Code - OSS / Insiders** (native + Flatpak) with a JSONC-safe parser, `.bak` backups, 49 Material 3 `workbench.colorCustomizations` tokens, and clean uninstall on toggle-off.
- **Capture Hub Smart Tools — OCR, QR Scanner & Always-On-Top Pin-to-Screen (`qs-capture` + `PinnedCaptureOverlay.qml` + `CaptureHub.qml`):**
  - Added lazy-loaded **Pin-to-Screen** (`PinnedCaptureOverlay.qml`, **0 MB idle RAM**, `Region` click-through outside the pinned card, drag anywhere, scroll zoom `40–240%`, `62%` ghost mode, copy, OCR, middle-click/button unpin) accessible from both `CaptureHub` (`Print`) and the Post-Capture Preview Toast.
  - Added **OCR Text** (`tesseract` with automatic `pol+eng` detection) and **QR / Barcode Scanner** (`zbarimg`) with clean distro-aware Gentoo/Arch install hints when optional binaries are absent.

---

# Kova v4.4.1

**Apple Music Sing-Style Active Lyrics Glow & Adaptive 60 Hz Lyrics Refresh Rate (Community Feedback Polish)**

### What's New in v4.4.1
- **Active Lyrics Bloom Glow (`KaraokeLine.qml` + `AmbientStandby.qml` + `MediaPopup.qml`):**
  - Split dim and revealed active karaoke words into dedicated sibling layers with a **lazy-loaded single-pass `MultiEffect` bloom** rendered strictly behind illuminated active words (zero per-word shaders, **0% extra GPU** when disabled, paused, in Solid Mode, or in Game Mode).
  - Toggleable live inside Ambient StandBy via the sparkle pill or **`G`** key, and persisted via `Kova Studio → Panel & Dock`.
- **Configurable & Adaptive Lyrics Refresh Rate (`Auto / 15 Hz Eco / 30 Hz / 60 Hz Ultra`):**
  - Replaced the fixed `100 ms` (10 Hz) karaoke ticker in `MediaService.qml` with a configurable refresh rate (`lyricsRefreshRate`).
  - Default **`Auto`** runs an ultra-light `20 Hz` on the compact bar and automatically bumps to silky-smooth **`60 Hz` (`16 ms`)** whenever Ambient StandBy or Media Hub is open (dropping to `0 Hz` when paused or in Game Mode).
  - Switchable live right inside Ambient StandBy via the HUD pill or **`F`** key, and configurable in `Kova Studio → Panel & Dock`.

---

# Kova v4.4.0

**Kova SDDM Qt6 Theme (Matugen Sync), Multi-Monitor Ambient / Music StandBy Mode, Display Studio v2 (Monitor Profiles & Workspace Pinning), System Icon Theme Picker, Flatpak System Tray Fix & Recorder Hardening**

### What's New in v4.4.0
- **Kova SDDM Qt6 Theme (`sddm/kova` + `kova-sddm` + `Kova Studio → Lockscreen`):**
  - Built a standalone Material 3 Expressive Qt6/QML SDDM login theme (`Main.qml`, `metadata.desktop`, `theme.conf`) matching Kova Lockscreen 1:1 — blurred wallpaper (`MultiEffect`), all 3 clock styles (*Horizontal*, *Stacked Android 15*, *Minimal*), date formats, custom greeting, smooth anti-aliased circular `~/.face` avatar mask, session & keyboard layout selectors, Caps Lock pill, password eye toggle, error shake, and OpenRC `elogind` / `systemd` power dock.
  - Added `kova-sddm` (`kova-ctl sddm`) supporting zero-root live preview (`sddm-greeter-qt6 --test-mode`), automatic `DOAS_USER`/`SUDO_USER` home resolution for `doas kova-sddm install` / `sync` (`/usr/share/sddm/themes/kova` + `/etc/sddm.conf.d/20-kova.conf` with `.bak` backup & cursor sync), and a dedicated Studio card with 1-click preview, terminal install/sync, and copyable commands.
- **Multi-Monitor Kova Ambient / Music StandBy Mode (`SUPER + SHIFT + A` / `kova-ctl ambient` / `@ambient`):**
  - Lazy-loaded (`Loader { active: false }` = **0 MB idle RAM / 0% idle GPU**) full-screen desk display with deeply blurred album art / wallpaper backdrop and 3 instant layouts switchable via HUD pills or keys `1 / 2 / 3`:
    - **1 — Lyrics:** Fixed-split 2-column cinema view with album art, bass halo, interactive seek bar, fixed-height 16-bar Cava, and **Apple Music Sing-style word-by-word `KaraokeLine`** (prev/next clickable lines for seeking).
    - **2 — StandBy:** Giant two-tone desk clock, date, live weather, battery badge, and compact Now-Playing strip.
    - **3 — Vinyl:** Spinning vinyl platter with centered album art, single-line karaoke subtitle, and symmetric Cava wave.
  - Multi-monitor aware (`M` toggle): displays the interactive stage on the active monitor and a synchronized ambient companion clock on secondary monitors, plus auto-fading HUD, **OLED Night Dim (`D`)**, **Awake (`A`)**, and full keyboard playback/volume controls.
- **Display Studio v2 (`Kova Studio → Display & Night` + `qs-display`):**
  - Added **1-click Monitor Profiles** (*All Monitors Dual*, *Single Primary Gaming*, *Secondary Only* with safe never-disable-last-monitor guard and automatic wallpaper restore) plus user-saved custom monitor layouts (`display_profiles.json`).
  - Added graphical **Workspace-to-Monitor Pinning** (`WS 1–10` grid, *Split 1–5 / 6–10*, *Clear All*, and *Persistent* toggle) generating standalone `~/.config/hypr/modules/user_workspaces.lua` (`hl.workspace_rule` + live `hl.dsp.workspace.move`), auto-loaded by `monitors.lua` and preserved by `kova-update`.
  - Upgraded `dispListProc` to `StdioCollector` to prevent >4 KB JSON truncation.
- **Bulletproof System Tray Icons (Flatpak `XDG_DATA_DIRS`) & System Icon Theme Picker (`Kova Studio → Appearance`):**
  - Exported Flatpak `exports/share` directories into `XDG_DATA_DIRS` in `env.lua` and `kova-ctl restart` so Flatpak app icons (like Spotify) resolve cleanly on OpenRC / SDDM sessions.
  - Added `TrayIcon.qml` (used in `Bar.qml` and `VerticalBar.qml`) resolving icons safely through `Quickshell.iconPath(..., true)` + `DesktopEntries` with crisp Nerd Font / Material You monogram fallbacks — eliminating missing-icon magenta checkerboards permanently.
  - Added **System Icon Theme** scanner (`qs-hypr-sync list-icons` / `icons`) with fast O(1) 4-icon live previews synced across GTK3, GTK4, `qt6ct.conf` (with `.bak`), and `gsettings`.
- **Screen Recorder Resilience (`qs-record` + `deps.sh`):**
  - Added automatic video-only fallback and real error notifications in `qs-record` when `wf-recorder` is built without audio support (e.g. fresh Gentoo USE defaults), and added `gui-apps/wf-recorder pipewire pulseaudio` to Gentoo `deps.sh`.

---

# Kova v4.3.0

**Gentoo OpenRC & systemd First-Class Support, Fastfetch & Cursor Studios, Custom Cubic Bézier Editor, Expanded Lockscreen Studio, Vertical Sidebar Lyrics, Release Notifications, Intel Telemetry Hardening & Studio Backup QoL**

### What's New in v4.3.0
- **Full Gentoo Linux Support (OpenRC + elogind & systemd):**
  - Automated Portage setup in `deps.sh`: enables & syncs `guru` and `hyproverlay`, applies `*/*::hyproverlay ~amd64`, writes `/etc/portage/package.use/kova` (including `media-video/pipewire` with `sound-server bluetooth dbus pipewire-alsa echo-cancel extra`), bootstraps `dev-lang/rust-bin` before Pass 2 (`matugen`, `awww`, `satty`), adds `--binpkg` (`--getbinpkg`) flag, and supports graceful Polkit agent fallbacks (`lxqt-base/lxqt-policykit` / `polkit-kde-agent` / `polkit-gnome`).
  - OpenRC post-install integration: checks/enables `dbus`, `bluetooth`, `elogind`, and `display-manager`, configures user (`wheel,video,render,audio,input,plugdev`) and `sddm` (`video,render`) groups, and offers optional `/etc/polkit-1/rules.d/50-elogind-power.rules` so shutdown/reboot actions work without `"challenge"` prompts.
  - Non-systemd runtime portability: universal `systemctl || loginctl` power actions in `PowerMenu.qml` and `LockScreen.qml`, automatic `exec gentoo-pipewire-launcher` session startup in `autostart.lua` with PipeWire EQ restore wait, fixed Hyprland 0.57+ Lua DPMS commands in `hypridle.conf`, Gentoo single-quoted `/etc/os-release` parsing (`AboutPopup`, `ShellState`, `kova-ctl`), and Portage + `doas` support in `qs-updates`.
- **Intel & AMD CPU/GPU Telemetry Hardening:**
  - Rebuilt thermal probing in `SystemStatsService.qml` with a 3-tier sensor priority (`coretemp` / `k10temp` / `zenpower` by `_label` → `x86_pkg_temp` thermal zone → `acpitz`), strict numeric/range (`1–130 °C`) validation, and automatic re-probe recovery so Intel laptops/desktops no longer hit bogus readings or stutter.
  - Added native Intel `i915` / `xe` sysfs GPU telemetry and Optimus runtime-suspended NVIDIA guards in `qs-sysmon`, non-overlapping async refreshes in `SystemMonitorPopup.qml`, and sysfs-first backlight reads in `PowerService.qml`.
- **Lightweight GitHub Release Notifications:**
  - Added repository `VERSION` tracking (`config/quickshell/VERSION -> ../../VERSION`) and a one-shot `StdioCollector` GitHub Releases check (~30s after startup) in `UpdateService.qml` with zero background polling and graceful offline/`curl`-missing fallbacks.
  - Integrated a live update badge directly inside the `Update Kova Shell` action button in `Kova Studio → System`, alongside an enable/disable toggle and an expandable Markdown changelog preview.
- **Vertical Sidebar Live Lyrics:**
  - Added a lazy-loaded (`Loader`), 90°-rotated in-rail karaoke lyrics capsule inside `VerticalBar.qml` that flows cleanly top-to-bottom within `barW` (**0 px screen intrusion**) across all vertical bar styles, controlled via an independent `Show live lyrics on bar` toggle in `Kova Studio → Panel & Dock`.
- **Cursor Customisation Studio (`Kova Studio → Appearance`):**
  - Added icon pack scanning across `/usr/share/icons`, `~/.local/share/icons`, and `~/.icons` (`qs-hypr-sync list-cursors`), live theme & size (`16–48 px`) switching via `hyprctl setcursor` + `gsettings`, and persistent Hyprland Lua output in `~/.config/hypr/modules/user_cursor.lua` (with automatic `.bak` backup).
- **Fastfetch Studio (`Kova Studio → Fastfetch` — Tab 15):**
  - Added `qs-fastfetch` and a dedicated Studio tab featuring 5 presets (**Minimal**, **Compact**, **Kova Branded**, **Full Specs**, **Custom Image**), automatic `.bak` backup & 1-click restore, optional **Matugen truecolor ANSI sync** hooked into `qs-theme`, and a full-color dark terminal preview rendered directly in QML.
- **Custom Cubic Bézier Animation Editor (`Kova Studio → Appearance`):**
  - Added a **Curve Engine** switcher (**Physics Springs** vs **Custom Bézier**) with an interactive 2D `Canvas` curve visualizer, `X1 / Y1 / X2 / Y2` sliders, 4 one-click curve presets, and an `Easing.BezierSpline` preview sandbox.
  - Generates a clean standalone `~/.config/hypr/modules/user_animations.lua` module (with `.bak` backup & live `hyprctl reload`) sourced via `pcall` from `appearance.lua`.
- **Expanded Lockscreen Studio & Smooth M3 Animations (`Kova Studio → Lockscreen`):**
  - Added **Minimal** clock style (alongside Horizontal & Stacked), configurable clock size (`64–144 px`), vertical position (`Top / Center / Bottom`), 4 date formats (`Full`, `Short`, `YYYY-MM-DD`, `DD/MM/YYYY`), battery pill & `~/.face` avatar toggles, and a live blurred mini-preview.
  - Fixed an opaque `dimScrim` `NaN` alpha bug and wallpaper binding in `LockScreen.qml` that hid the blurred wallpaper, and added smooth M3 lock/unlock transitions while preserving OpenRC `loginctl` power controls.
- **Studio Backup & Active-Window Surface QoL:**
  - **Full Kova Studio `.json` Export / Import:** Save or restore `state.json`, `profiles.json`, `user_keybinds.json`, and `user_rules.json` in one bundle via `Kova Studio → Profiles` or `kova-ctl export-profile` / `import-profile` (with automatic `.bak` backups and safe missing/invalid-file fallbacks).
  - **Per-App Opaque / No-Blur Toggle (`SUPER + F3` / `kova-ctl opaque`):** Instantly toggles `opacity 1.0` + `no_blur = true` for the active window's app class, persists cleanly to `user_rules.lua`, and exposes a `No Blur` rule chip in `Kova Studio → Windows`.

---

# Kova v4.2.0

**The Mega Studio Release — Sculpted Island (Notch) Bar, All-in-One Side Control Center, Visual Profiles, Motion Engine, Keybind Editor, Window Rules, Notifications & Lockscreen Studios + Launcher v2**

### What's New in v4.2.0
- **5th Bar Style: Sculpted `Island (Notch)` (`barStyle = "island"`) + Live Music Cava/Lyrics & Dynamic Island Morph:**
  - Compact centered notch using C1 concave `CrownSurface` bezel-hugging shoulders (matching `MediaPopup` identically) with strict `mask: Region` click-through across left and right screen edges.
  - While playing media, smoothly expands a live capsule with mini rounded album art, 4-bar Cava micro-equalizer (0% idle GPU), and synced karaoke lyrics; scrolling skips tracks and clicking expands `MediaPopup` seamlessly with **0.0px gap**. Also controllable via `kova-ctl bar island`.
- **Kova Bento Dashboard (`SUPER + H` / `kova-ctl dashboard`):**
  - Lazy-loaded Caelestia-inspired Material 3 Expressive Bento Grid hub (**0 MB idle RAM**) combining user greeting & quick toggles (`Zen`, `Game`, `Awake`, `Dark/Light`), giant clock & live weather, active Media Player with synced lyrics & Android 13 wavy scrubber, interactive calendar, live Focus Todo list, and CPU/RAM/DISK meters.
- **Workspace & Dock Hover Window Peek:**
  - Hovering any occupied workspace on the bar reveals a crisp window-peek popover (`click` jumps directly to that window); hovering a running app in `Dock` shows its open windows across workspaces with 1-click focus or close (`×`) and click-through `mask: Region`.
- **Zen Mode (`SUPER + SHIFT + Z` / `kova-ctl zen`) & Universal Status OSD:**
  - Instant distraction-free mode hiding panel, dock, and desktop widgets with one shortcut.
  - Upgraded `OsdPopup` with smooth status pill feedback for Zen Mode, Game Mode, Awake, Frosted/Solid toggle, DND, live XKB Keyboard Layout changes, and Profile switches.
- **Dedicated All-in-One Right-Side `IslandControlCenter`:**
  - Lazy-loaded floating right-edge control sheet (`348px`, **0 MB idle RAM**) auto-enabled in `Island` mode and selectable for any bar layout in `Kova Studio → Panel & Dock → Control Center` (`Auto / Standard / All-in-One Side Sheet`).
  - Integrates Hero Clock & localized date, 4-tile **Quick** strip (`Wi-Fi`, `Silent/DND`, `Night Light`, **`Awake / Caffeine`** pausing `hypridle`), inline **Mini Media Player** with Android 13 `WavyProgressBar`, inline **Notifications**, **Levels** with expandable **Audio Output & Bluetooth Switcher**, interactive **Calendar**, compact **System** meters (`CPU / RAM / DISK`), and a `Settings` footer pill.
- **Material You Kova Studio Redesign + Visual Profiles (`Kova Studio → Profiles`):**
  - Refreshed left navigation rail with circular Material You user avatar (`user@host`), expandable `Ctrl+F` search pill, vivid solid `Theme.primary` active pills with WCAG-safe contrast ink, `22px` page headers, and distro footer.
  - Full **Visual Profiles** engine persisted in `~/.config/quickshell/profiles.json` — wide **wallpaper preview banner cards** with one-click `Apply`, `Delete`, and clipboard JSON **Export / Import**.
- **Motion & Animations Studio (`Kova Studio → Appearance`):**
  - 5 synced Hyprland 0.57 (Lua) + Quickshell profiles (`Instant`, `Snappy`, `Smooth`, `Bouncy M3`, `Minimal`), independent Window/Workspace/Layer styles, Duration Scale (`0.4x–1.8x`), Spring Stiffness & Damping sliders, category ON/OFF chips, and live **Test Motion** sandbox.
- **Windows & Per-App Window Rules Studio (`Kova Studio → Windows`):**
  - Live controls for border thickness, gradient angle, drop shadows & range, tiling layout (`Dwindle / Master`), focus-follows-mouse, touchpad natural scroll, and mouse sensitivity, plus a graphical **Per-App Window Rules** builder (Float, Center, Opacity, Workspace) synced cleanly to `~/.config/hypr/modules/user_rules.lua`.
- **Graphical Keybind Editor (`Kova Studio → Keybinds`):**
  - Build custom Hyprland shortcuts in GUI with clickable modifier chips (`SUPER / SHIFT / CTRL / ALT`), `Exec / Dispatch` modes, toggle ON/OFF, delete, and live sync to `~/.config/hypr/modules/user_binds.lua` (`qs-hypr-sync`) alongside a built-in Kova shortcut reference.
- **Notifications Studio (`Kova Studio → Notifications`):**
  - Customize toast screen position (`Top Right / Top Center / Bottom Right / Bottom Left`), display duration (`2–15s`), **Compact Mode**, **Privacy Mode** (masks message body on toasts), optional notification chime, 1-click **Test Alert**, and per-app muted filter.
- **Lockscreen Studio (`Kova Studio → Lockscreen`):**
  - Choose between **Horizontal** and **Android 15 Stacked Giant** clocks, tune wallpaper blur and dimming intensity, toggle lockscreen media & weather cards, set a custom greeting, and preview live with one click.
- **App Launcher v2 (`SUPER + R`):**
  - `@` Command Palette now lists all saved **Profiles** (`@profile ...`), bar styles (`@island`, `@crown`, `@pills`, `@floating`, `@attached`), motion presets (`@bouncy`, `@snappy`, `@smooth`, `@minimal`, `@instant`), and `@awake`.
  - `=` Calculator now includes a built-in **Unit Converter** (`= 100 km to mi`, `= 72 f to c`, `= 25 cm to in`, `= 2 gb to mb`) and **HEX Color Inspector** (`= #aac7ff` → `rgb` + `hsl`).

---

# Kova v4.0.1

**Installer & Updater Hardening — Automatic GPU Detection (NVIDIA / AMD / Intel), Symlink-Safe `kova-update` & Interactive Zsh Setup**

### What's New in v4.0.1
- **Automatic GPU Detection & Driver Setup (`deps.sh` + `env.lua`):**
  - Detects NVIDIA, AMD, and Intel GPUs automatically via `/sys/class/drm` and `lspci` (`--gpu auto|nvidia|amd|intel|none`, `--skip-gpu`).
  - On Arch-based distros, detects the running kernel headers (`linux`, `linux-zen`, `linux-lts`, `linux-cachyos`, `linux-hardened`) and GPU generation (Turing+ `nvidia-open-dkms` vs Maxwell/Pascal `nvidia-dkms`) and prompts cleanly before installing NVIDIA kernel drivers, while ensuring `mesa` / `vulkan-*` / VA-API packages for AMD and Intel.
  - Dynamically applies modern Hyprland 0.57+ NVIDIA Wayland env vars (`NVD_BACKEND=direct`, plus `LIBVA_DRIVER_NAME=nvidia` and `__GLX_VENDOR_LIBRARY_NAME=nvidia` on dedicated NVIDIA desktops without waking Optimus laptop dGPUs).
- **Symlink-Safe `kova-update`:** Fixed `kova-update` for symlinked `./install.sh` setups — now preserves and deep-merges `state.json`, `todos.json`, `notes.txt`, `colors.json`, `monitors.lua`, and `colors.lua` **before** `git stash` / `git pull --ff-only`, keeps all symlinks intact, avoids same-file `cp` collisions, auto-resolves repo location from `~/.local/share/kova/install.state`, and adds `--dry-run`.
- **Interactive Default Zsh Prompt (`install.sh`):** Offers to switch the login shell to Zsh (`chsh -s /usr/bin/zsh`) at the end of installation when not already using Zsh (skippable via `--no-chsh`).
- **Portable Defaults:** Removed personal `monitors.lua` and sanitized default `state.json` (plus automatic sanitization in `sync-from-system.sh`).

---

# Kova v4.0.0

**Complete Material 3 Expressive Architectural Redesign — Seamless 4-Edge Docking, Pure Frosted/Solid Engine, Deep Studio Customization & `kova-ctl`**

## Highlights in v4.0.0

### Zero Liquid Glass — Pure Frosted (Kawase) & Solid Matte Engine
- **Removed all Liquid Glass refraction shaders & `VitrumBackdrop` FBO capture** (`vitrum_refract`, `vitrum_glass`, `vitrum_crown`, `vitrum_crown_bar`, `vitrum_prism_ring`, plus the 32ms `liveGeoTracker` polling loop). Retained only `vitrum_loupe.frag.qsb` for **Kova Loupe (`SUPER + Z`)**.
- **6 Curated Surface & Blur Presets + Full Kawase Controls:** Switch live between **Airy**, **Silk**, **Velvet**, **Smoked**, **Vivid**, and **Solid Matte** (`0%` blur GPU), or fine-tune Frosted Opacity, Radius, Passes (`1–5`), Vibrancy, Contrast, Brightness, Grain, and Window Opacity live via native Hyprland `variant = 0`.
- **Measured Cold-Start Footprint:** **`223.6 MB PSS`** and **`0%` idle GPU** on dual high-refresh monitors (240Hz + 144Hz) with **0 QML/Lua warnings**.

### Seamless 4-Edge Sculpted Bar & Zero-Seam Docking
- **4-Edge Concave Drawer Fusion (`Top / Bottom / Left / Right`):** Upgraded `CrownSurface` and `LiquidMorphSurface` to canonical 4-edge C1 concave attachment so Control Center, Kova Hub, Audio/EQ, and System Monitor extrude seamlessly from both horizontal (`Bar.qml`) and vertical (`VerticalBar.qml`) bars.
- **0.0px Blur Seam + True Live Window Blur (Unified Single-Surface Bar & Drawers):** Hosted `ControlCenter`, `MediaPopup`, `AudioPopup`, and `SystemMonitorPopup` directly inside `Bar.qml` and `VerticalBar.qml` via lazy `Loader`s + multi-region `mask: Region` click-through so Hyprland executes one single live Kawase blur pass across the merged bar+drawer silhouette (0px seam, zero wallpaper bleed-through, 0 MB extra idle RAM).
- **Architectural Screen-Frame Corners & Morphing Workspaces:** Added click-through (`mask: Region`) concave screen-frame outer corners on both horizontal and vertical bars, **Morphing Bars / Roman / Numbers** workspace capsules, CPU/RAM micro-meters, and a two-tone mono clock.

### Material 3 Expressive Redesign & Deep Customization
- **Kova Studio (`SUPER + ,`):** Completely rebuilt without icon boxes or wireframe borders — adds live **UI Density** (`Compact / Comfortable`), **Corner Geometry** (`Sharp / Soft / Pill`), live **UI & Mono Font** pickers, **Custom Accent HEX + Vibrancy (`65–135%`)**, **Bar Left/Center/Right Module Slot Editor**, **Custom Control Center Quick Actions Editor** (up to 6 from 12 actions), independent **Popup Style** (`Attached` vs `Floating`), and synced **Instant (0ms) / Snappy / Smooth** motion curves.
- **Asymmetric Control Center (`SUPER + Space`):** Hero Wi-Fi/BT duo, 5 shape-morphing Circle↔Squircle toggles, adaptive Now-Playing / live CPU-RAM strip, Audio/EQ studio, and customizable quick actions footer.
- **Unified Kova Overlays:** Rebuilt `MediaPopup`, `AudioPopup`, `EqualizerPanel`, `SystemMonitorPopup`, `PrismWheel` (zero-shader 2D Canvas), `AppLauncher`, `Dock`, `PowerMenu`, `CheatSheet`, `WelcomeWizard`, `LockScreen` (auto-detected distro badge), `AboutPopup` (auto-detected distro quote), `WallpaperPicker`, `WindowOverview`, `AltTabSwitcher`, `CaptureHub`, `CapturePreviewToast`, `ClipboardPopup`, `QuickNotes`, `DesktopWidgets`, `DesktopContextMenu`, `NotificationToasts`, `OsdPopup`, and `OpticalLoupe` (**Kova Loupe**).
- **`kova-ctl` & `kova-update`:** New CLI control & diagnostic doctor (`kova-ctl --doctor`, `surface`, `bar`, `pos`, `theme`, `mode`, `gamemode`, `restart`) with `vitrum-ctl` / `vitrum-update` compatibility symlinks.

---

# Vitrum v3.4.0

**Signature Optical Identity — Vitrum Crown, Prism Wheel, Optical Loupe, Audio-Reactive Prism Glass & Quiet Glass UI**

## Highlights in v3.4.0

### Vitrum Crown (`barStyle = "crown"`) & Zero-Seam Extruded Panels
- **Monolithic Full-Width Optical Glass Bar (`vitrum_crown_bar.frag.qsb`):** Fuses the left cluster, deeper center Crown, and right cluster (including System Tray and controls) into one edge-to-edge optical glass surface (`x = 0, y = 0`) with C1-continuous concave S-curve shoulders and a matching zero-shader Canvas fallback for Frosted and Solid modes.
- **Corner-Fused Zero-Seam Popups (`vitrum_crown.frag.qsb`):** Control Center and 10-Band Equalizer attach flush to the right monitor edge with a single inward concave Crown wing on the left; System & GPU Monitor mirrors this flush on the left edge; Dynamic Island extrudes centered with dual concave wings. Live bar rim cutouts (`uCutoutStart..uCutoutEnd`) erase the junction line cleanly so bar and panel read as one continuous piece of glass.
- **Wayland Layer-Margin Fix:** Enabled synchronous `blockLoading: true` on `state.json` and moved floating bar spacing inside `Bar.qml` (keeping Wayland layer margins at `0`) so live switching between `Pills / Crown / Floating / Attached` never hits stale compositor margin commits.

### Vitrum Prism Wheel (`SUPER + X`)
- **Custom Optical Torus Shader (`vitrum_prism_ring.frag.qsb`):** Cursor-centered Snell-refracting 3D glass ring with an air moat, floating crystal center hub, etched radial dividers, live cursor-angle light beam, and zero-shader Solid mode Canvas fallback.
- **8 Radial Actions:** Capture Studio, Control Center, Audio/EQ, Surface Mode (RMB cycles Glass/Frosted/Solid live without closing), Power, Notes, Wallpapers, and Overview — navigable by mouse flick, `1–8` keys, or arrows + `Enter`. Lazy-loaded (`0 MB` idle RAM).

### Vitrum Optical Loupe (`SUPER + Z`)
- **Physical Magnifying Lens (`vitrum_loupe.frag.qsb`):** Pre-captures the active monitor (`grim`) and magnifies `2× / 4× / 8× / 12×` through a convex refracting glass lens with subtle RGB rim dispersion, toggleable etched pixel grid (`G`), and adaptive 1-pixel target crosshair.
- **Live Pixel Inspector & 2-Point Ruler:** Instant `HEX / RGB / OKLCH` readout (`Tab` cycles format, LMB copies, `Shift + LMB` copies without closing), plus RMB / `Space` 2-point pixel distance, bounding-box (`W×H px`), and angle (`°`) ruler. Temp snapshots are removed immediately on close (`0 MB` idle RAM).

### Audio-Reactive Prism Glass & Quiet Glass UI Polish
- **Sub-Bass Optical Pulse:** Smoothly extracts low-frequency energy from `cava` (only while playing) to subtly modulate glass Fresnel rim glow and chromatic RGB dispersion across `CrownBarSurface`, `CrownSurface`, `GlassPill`, and `LiquidMorphSurface` — strict `0%` GPU when paused, silent, in Solid mode, or in Game Mode.
- **Quiet Glass UI Declutter:** Removed nested inner wireframe borders from `BentoTile`, `SettingsCard`, `SegmentedControl`, `VitrumToggle`, `GlassSlider`, `SettingSlider`, `ControlCenter`, `AudioPopup`, `MediaPopup`, `SettingsWindow`, `AppLauncher`, and `CheatSheet`, leaving calm tonal fills inside the outer optical glass rim.
- **Kinetic Micro-Interactions & Expressive Physics:** Added elastic two-speed stretching `LiquidWorkspaces` indicator, per-digit vertical `RollingClock` (Bar & Hero Desktop Clock), gliding luminous hover bead + animated bar icons (180° sun/moon spin, ringing notification bell, pulsing volume icon), cursor-origin `StateLayer` click ripples & radius morph on tiles/toggles, directional tab slides, cosine wave-magnification Dock with launch bounce & gliding tooltip, and M3 Emphasized Bezier spring curves (`0%` idle GPU).
- **Measured Footprint:** `~252 MB PSS` cold start and `0%` idle GPU on dual high-refresh monitors (240Hz + 144Hz), with zero QML/GLSL warnings.

---

# Vitrum v3.3.0

**Performance Hardening, Live Window Refraction, PipeWire EQ v2, Game Mode v2, Display/ddcutil Manager, 8 Desktop Widgets, Solid Mode & `vitrum-ctl`**

## Highlights in v3.3.0

### Complete Vitrum Design System & Full UI Overhaul
- **Unified Design System Primitives:** Added reusable `SettingsCard`, `BentoTile`, `VitrumToggle`, and gliding-pill `SegmentedControl` components with tonal surface tokens (`surfaceContainerLow` → `surfaceContainerHighest`) and 3-mode adaptation (**Vitrum Liquid Glass** / **Silk Frosted** / **Solid No-Blur**).
- **Redesigned Vitrum Settings (`SUPER + ,`):** Categorized 4-group sidebar with tinted squircle icon badges, live instant Settings search jumping directly to tabs and sub-tabs, sticky context header with live status pills, and card-based layouts across all 10 tabs.
- **Bento Control Center (`SUPER + Space`):** Distro/user identity header with quick Settings/Lock/Power trio, 2-line live status Bento tiles (including Bluetooth battery % and RMB quick-jump to Settings), gliding segmented tab/palette/profile controls, and grouped Audio & Palette cards.
- **Polished Dynamic Island, Audio Studio & Overlays:** Unified gliding tabs, draggable Media seek bar, spring-switch 10-band EQ with lazy drag-droplet shaders, clickable prefix mode bar (`= > ? ~ @`) in App Launcher, Solid-mode onboarding card in Welcome Wizard, Power Menu with keycaps, and crystal Liquid Glass clarity across Wallpaper Picker, About, and Keybinds Cheat Sheet.

### Live Window Refraction & Solid (No Blur) Mode
- **Real-Time Live Window Refraction:** Windows sliding underneath the Bar and Dock refract live through Vitrum's Snell's Law GLSL shader with persistent `Hyprland.toplevels` delegates (zero flicker, 0% idle GPU) + an ON/OFF toggle in Settings.
- **New Solid (No Blur / No Glass) Mode:** Zero blur, zero GLSL shader passes, and zero backdrop RAM — clean opaque surfaces across all 10 color themes (`SUPER + F2` cycles `Vitrum Glass → Silk Frosted → Solid`, or via Settings / `vitrum-ctl glass solid`).
- **~60% Faster GLSL Shader (`vitrum_refract.frag.qsb`):** Adaptive interior sampling (16 taps instead of 48 where dispersion is sub-pixel) while keeping full 3-channel RGB prismatic dispersion along curved bezels.

### RAM, CPU & Multi-Monitor Hardening (~235 MB PSS on Dual Monitors)
- **Half-Resolution Uncached Backdrops & Lazy Shader Loaders:** Eliminated wallpaper pixmap retention, duplicate full-screen `DesktopClickCatcher` swapchains, and dual-instantiated `ShaderEffect`s in `GlassPill`.
- **Zero Idle Subprocess Polling:** Removed 1-second `pgrep` polling in `RecorderService` (IPC-driven via `qs-record`), slowed idle `NetworkService` polling by 73%, replaced the persistent Python stats daemon with a tiny POSIX `/proc` loop, and added a 60-thumbnail LRU cap to Wallhaven cache.
- **Multi-Monitor & Hotplug Safety:** Hotplug-safe `resolvedActiveScreen`, per-monitor active window titles on the Bar, HiDPI viewport clamping on popups, and primary-monitor default Dock (`dockAllMonitors` toggle).

### PipeWire EQ v2 (Per-Device Auto-Profiles, Hotplug Recovery & JSON Presets)
- **Zero-Silence Unplug Recovery:** Automatically switches `vitrum_eq_sink` to the best remaining hardware output when Bluetooth/USB headphones disconnect.
- **Per-Device Auto-Profiles:** Saves and automatically restores separate 10-band EQ curves per physical audio output device, while accurately highlighting the real active hardware sink in `AudioPopup` and `ControlCenter`.
- **JSON Import & Export:** One-click clipboard JSON export/import and custom preset pills right inside `EqualizerPanel`.

### Game Mode v2, Native Display Panel & HUD Upgrades
- **Synced Game Mode (`SUPER + F1`) + Auto Fullscreen/Gamescope:** Atomically disables Hyprland blur/animations/shadows/gaps and sleeps `cava` + Liquid Glass shaders (ignoring browsers/video players), restoring exact user appearance settings on exit.
- **Native Hyprland Monitor/Hz/Scale/VRR Manager & `ddcutil` Brightness (`qs-display`):** Live refresh rate, scale, position, VRR, safe secondary monitor toggle, direct `monitors.lua` saving, and debounced external monitor brightness via `ddcutil` with safe fallback.
- **3 New Draggable Desktop Widgets (8 Total):** Added **Focus / Pomodoro**, live-synced **Sticky Note**, and **Quick Launch Pad**.
- **HUD Upgrades:** Bluetooth battery % & Recording quick-strip in Dynamic Island/Bar, live `#RRGGBB` HEX color swatches in Clipboard, dynamic live parsing of `binds.lua` in Cheat Sheet (`SUPER + /`), lazy Post-Capture Preview Card (`Copy` / `Edit` / `Delete`), and `wl-screenrec` VA-API support.
- **`vitrum-ctl` CLI & `--doctor`:** One-command theme/glass/gamemode/monitor/EQ control plus GitHub Issue-ready diagnostic report (`vitrum-ctl --doctor --copy`).

---

# Vitrum v3.0.0

**Optical Liquid Glass desktop shell for Hyprland 0.57+ (Lua) + Quickshell + Matugen v4**

## Highlights in v3.0.0

### Customizable 4-Edge Panel (`Top / Bottom / Left / Right`)
- Switch live between **Pills**, **Floating Bar**, and **Attached Edge** styles.
- Place the panel on **Top**, **Bottom**, **Left**, or **Right** (dedicated `VerticalBar.qml` side layout with automatic popup & toast repositioning).
- Adjust panel size (34–48 px), swap the center slot (`Dynamic Island` vs `Workspaces`), choose workspace count (4–10), and toggle any individual module on/off.

### Dynamic Island, Lyrics & Focus
- Live synced word-by-word **Karaoke Lyrics** (LRCLIB + local cache) in both the bar and expanded Media popup.
- Live 16-bar PipeWire `cava` visualizer, MPRIS controls, local `curl` album art caching, **Calendar + Open-Meteo Weather**, and **Pomodoro Focus + Quick Todo** (`SUPER + O`).

### Customizable Dock & Control Center
- **GUI Dock App Manager** (`Settings → Bar & Dock → Dock & Apps`): search installed `.desktop` apps, one-click pin/unpin, reorder, adjust icon size, and toggle utility icons.
- **Control Center Customization**: toggle every quick tile (Wi-Fi, Bluetooth, Glass, Night Light, DND, Dark/Light), Audio/Mic/Mixer/EQ/Palette/Footer section, and Alerts/Clip tabs.
- Connected Surface **10-Band PipeWire DSP Equalizer** (left-click the bar volume pill) + inline **Per-App Volume Mixer**.

### 9 Built-in Color Themes + Matugen v4 Auto
- Switch between dynamic **Matugen Auto (Wallpaper)** and 9 curated static themes: **Catppuccin Mocha**, **Catppuccin Latte**, **Tokyo Night**, **Gruvbox Dark**, **Nord**, **Rosé Pine**, **Dracula**, **Everforest Dark**, and **Kanagawa Wave**.
- Applies live across Quickshell, Hyprland, Hyprlock, Kitty, Neovim, Cava, btop, GTK3/4, Qt6, and Firefox.

### New Interactive Overlays & Utilities
- **Interactive Welcome Wizard (`SUPER + Shift + W`):** 3-step onboarding tour on fresh installs with live wireframe bar preview, glass mode, device profile, and color themes.
- **Capture & Color Studio HUD (`Print` / `SUPER + Shift + P`):** Toolbar for Region / Window / Full / 3s Delay screenshots (Satty or Copy), screen/region recording, and `hyprpicker` with recent 6 HEX history.
- **Quick Glass Scratchpad (`SUPER + G`):** Auto-saving translucent quick notes drawer.
- **Mission Control Workspace Overview (`SUPER + Tab`):** Real-time `ScreencopyView` live window thumbnails.
- **3D Wallpaper Carousel & Wallhaven Online Browser (`SUPER + W`)** + **Native Lockscreen (`SUPER + L`)**.

### Multi-Distro Support, PC/Laptop Profiles & Updater
- **Multi-distro `install.sh`:** Auto-detects **Arch, CachyOS, EndeavourOS, Manjaro, Garuda, Artix, Fedora, Nobara, openSUSE Tumbleweed, Debian, Ubuntu, Pop!_OS, Mint, Void, NixOS, Gentoo** (`--configs-only` / `--skip-deps` supported).
- **Desktop PC vs Laptop Profile:** Interactive choice in `install.sh` (or `--desktop` / `--laptop`); laptops get Battery HUD + low-battery alerts, Display Brightness slider + OSD, and Power Profiles.
- **Auto-Detected Distro Logos (50+ distros):** Automatic logo in About (`SUPER + I`), Panel, Dock, Settings, and Fastfetch.
- **Multi-Distro System Updates Pill** (`pacman`/`dnf`/`zypper`/`apt`/`xbps`) & safe **`vitrum-update`** updater preserving `state.json`, `todos.json`, `notes.txt`, and `monitors.lua`.
- **Performance & Stability:** Tuned for low RAM (~200–250 MB PSS) and minimal idle GPU usage (`vfr`, `direct_scanout`), plus global **Fast / Normal / Relaxed** spring animation speed.

[Unreleased]: https://github.com/kalugz/Kova/compare/v5.1.0...HEAD
[5.1.0]: https://github.com/kalugz/Kova/compare/v5.0.2...v5.1.0
[5.0.2]: https://github.com/kalugz/Kova/compare/v5.0.1...v5.0.2
[5.0.1]: https://github.com/kalugz/Kova/compare/v5.0.0...v5.0.1
[5.0.0]: https://github.com/kalugz/Kova/compare/v4.9.0...v5.0.0
