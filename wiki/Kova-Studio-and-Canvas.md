# Kova Studio & Studio Canvas

Kova separates deep system settings (**Kova Studio**, `SUPER + ,`) from direct visual desktop layout editing (**Studio Canvas**, `SUPER + Alt + W`) — both strictly lazy-loaded (`0 MB` idle RAM when closed).

---

## Unified Studio Canvas (`SUPER + Alt + W`)

Studio Canvas turns your screen into a live 3-tab visual editor with **30-step Undo/Redo (`Ctrl + Z` / `Ctrl + Shift + Z`)** and a single **Done / Cancel** transaction:

1. **Desktop Tab (`1`):**
   - Toggle and arrange all **13 built-in widgets** (Clock, Weather, Stats, Media, Calendar, Focus, Notes, Quick Launch, Synced Karaoke Lyrics, Audio Visualizer, Photo Frame, Countdown, World Clock) plus any **Custom QML Plugins**.
   - Drag with 32 px snap grid and center guides, nudge with arrow keys (`Shift` = 24 px, `Alt` = 1 px), scale `70%–165%` via corner handle or slider, pick card shapes (*Default / Pill / Scallop / Frameless*), adjust background opacity, or lock widgets in place.
2. **Lock Screen Tab (`2`):**
   - Live 1:1 preview of the **Depth Effect Clock** (behind your wallpaper's foreground subject via `qs-depth` v4) and **Two-Stage Ambient LockScreen**.
   - Choose among **6 clock layouts** (*iOS 26 Tall Stretch, Poster, Hairline, Minimal, Split, Classic*) and customize typography with the **iOS 26-Style Visual Font & Weight Picker** (6 live `"12"` numeral presets: *Modern, Rounded, Stencil, Serif, Slab, Outline* + tapered thin-to-bold Weight Slider + optional custom system font family).
3. **Dock Tab (`3`):**
   - Live interactive Dock preview for mode (*Auto Intellihide / Always / Autohide*), style (*Sculpted / Floating*), icon size, live window previews, and pinned apps.

---

## Kova Studio (`SUPER + ,`)

16 lazy-loaded configuration tabs grouped into 4 rail sections:

- **Personal:** *Appearance* (1-Click **Theme Bundles** with Revert, Kawase Frosted vs Solid Matte, Expressive Font Studio, Live Cursor Color Studio, System Icons, Springs & Cubic Bézier) · *Profiles* (local snapshots + full JSON export/import) · *Colors* (Matugen v4, 9 palettes, 18-app theming, 240 Hz `awww` transitions) · *Lockscreen & SDDM* · *Fastfetch Studio*.
- **Desktop:** *Panel & Dock* (5 bar styles across 4 edges, 7 workspace styles, 4 battery styles, Editable Control Center Tile Grid) · *Windows & Rules* · *Notifications* · *Keybinds* · *Desktop Widgets*.
- **Hardware:** *Audio & Mixer* · *10-Band PipeWire DSP Equalizer* · *Display & Night* (Monitor Profiles, Workspace Pinning, 7-param GPU Color Calibration Studio, 8 GPU Screen Shaders, DDC/CI) · *Wi-Fi & Bluetooth* · *Disks & Storage Studio* (`udisks2`).
- **System:** *Weather & Region* (`EN / PL / FR / DE / ES`, live XKB layouts) · *System & Gaming Hub* (granular Game Mode rules, lazy-loaded **In-Game HUD Game Bar** `SUPER + Shift + G`, Smart Routines, Release checker & Doctor).
