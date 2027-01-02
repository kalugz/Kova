# Multi-WM: Hyprland & Niri

Starting with **v5.1.0**, Kova decouples all window-manager interactions behind the **`Compositor`** singleton (`config/quickshell/services/Compositor.qml`).

---

## How Detection & Lazy Loading Works

At startup, `Compositor.qml` checks environment variables in order:

1. `KOVA_COMPOSITOR` *(optional explicit override: `hyprland` or `niri`)*
2. `HYPRLAND_INSTANCE_SIGNATURE` → loads **`services/compositors/hyprland.qml`**
3. `NIRI_SOCKET` → loads **`services/compositors/niri.qml`**

Only the active compositor's backend is loaded via `Loader`. On **Niri**, `Quickshell.Hyprland` is never imported or instantiated, and all Hyprland-only calls (`hyprctl`, `qs-shader`, `qs-hypr-sync`, `qs-display`) are cleanly bypassed via `Compositor.isHyprland`.

---

## Feature Matrix

| Feature | Hyprland 0.57+ (Lua) | Niri |
| :--- | :---: | :---: |
| Top / Bottom / Side Bar & Island Notch | Native | Native |
| Workspaces (click, scroll, occupied indicators, 7 styles) | Native | Native (`event-stream`, 0% polling) |
| Active Window Title & Class | Native | Native |
| Dock (running indicators, focus/close, Intellihide) | Full (+ `ScreencopyView`) | Full focus/close & Intellihide |
| App Launcher (`/` windows), Alt+Tab MRU, Overview | Full (+ `ScreencopyView`) | Full window focus/close & MRU |
| Kova Hub, Notifications, Weather, Calendar, Media/Lyrics | Full | Full |
| Wallpaper Picker, Matugen v4, Live Wallpapers | Full | Full |
| Studio Canvas (`SUPER + Alt + W`) & Custom QML Plugins | Full | Full |
| Live Kawase Blur Sync, GPU Shaders, Display/Keybinds Lua | Full | Skipped cleanly (0 errors) |

---

## Setting Up Kova on Niri

1. Install Kova with Niri mode:
   ```bash
   # Via universal installer:
   ./install.sh --wm niri

   # Or after installing the Arch [kova] / AUR package:
   kova-init --wm niri
   ```
   This places Kova's Niri snippet at `~/.config/niri/kova.kdl` without overwriting your existing `config.kdl`.
2. Add one line to your `~/.config/niri/config.kdl`:
   ```kdl
   include "kova.kdl"
   ```
3. `kova.kdl` automatically starts `kova-shell`, `awww-daemon`, `cliphist`, and `qs-eq restore`, and binds all core `qs ipc call shell ...` shortcuts (`Mod+R` Launcher, `Mod+Space` Control Center, `Mod+A` Kova Hub, `Mod+W` Wallpapers, `Mod+Alt+W` Studio Canvas, `Mod+Comma` Kova Studio, `Mod+Escape` Power Menu, `Mod+L` Lockscreen).

---

## Unified `Compositor` API Reference (for QML & Plugins)

| Member | Type | Description |
| :--- | :--- | :--- |
| `Compositor.name` | `string` | `"hyprland"`, `"niri"`, or `"unknown"` |
| `Compositor.isHyprland` / `isNiri` | `bool` | Convenience guards for WM-specific behavior |
| `Compositor.workspaces` | `array` | Normalized workspaces `{ id, idx, name, output, isActive, isFocused, isOccupied }` |
| `Compositor.activeWorkspaceId` | `int` | 1-based active workspace index on the focused monitor |
| `Compositor.activeWindowTitle` | `string` | Title of the focused window |
| `Compositor.activeWindowClass` | `string` | App ID / window class of the focused window |
| `Compositor.focusedMonitorName` | `string` | Output name of the focused monitor (e.g. `DP-2`) |
| `Compositor.focusWorkspace(id)` | `function` | Switches to workspace `id` |
| `Compositor.dispatch(cmd)` | `function` | Dispatches a native Hyprland Lua command or Niri `msg action` |
