# Custom Widgets & QML Plugin System

Kova's lightweight plugin system lets you build custom desktop widgets in plain **Qt6 / QML** that automatically match your live **Matugen v4** palette, work across **Hyprland & Niri**, support drag/resize/shapes/opacity/Undo in **Studio Canvas**, and consume **0 MB idle RAM** when disabled.

---

## 1. Where Plugins Live

`PluginManager` scans these directories once on startup and whenever you click **Reload (`󰑐`)** in Studio Canvas:

1. **`~/.config/kova/widgets/<plugin-id>/`** — User plugins (highest priority; overrides system plugins with the same `id`).
2. **`/usr/share/kova/widgets/<plugin-id>/`** — System fallback (ships built-in examples such as `hello-kova` when installed via the Arch package).

---

## 2. Plugin Folder Structure

Each plugin is a single subdirectory containing `manifest.json` and a QML entry file:

```text
~/.config/kova/widgets/my-widget/
├── manifest.json
└── Widget.qml
```

### `manifest.json` Schema

```json
{
  "id": "my-widget",
  "name": "My Widget",
  "version": "1.0.0",
  "author": "Your Name",
  "icon": "󰏖",
  "entry": "Widget.qml",
  "defaultWidth": 288,
  "defaultHeight": 124,
  "description": "Short description shown in Studio Canvas."
}
```

| Field | Required | Rules & Defaults |
| :--- | :---: | :--- |
| `id` | Yes | `[a-zA-Z0-9._-]`, max 64 chars (defaults to folder name) |
| `name` | Yes | Display title in Studio Canvas (max 48 chars) |
| `entry` | No | Relative `.qml` file inside the plugin folder (default: `"Widget.qml"`; path traversal `..` is rejected) |
| `version` | No | SemVer string (default: `"1.0.0"`) |
| `author` | No | Author name |
| `icon` | No | Nerd Font glyph for Studio Canvas tile (default: `"󰏖"`) |
| `defaultWidth` | No | Initial card width in px, clamped `120..900` (default: `280`) |
| `defaultHeight` | No | Initial card height in px, clamped `64..700` (default: `140`) |
| `description` | No | Short summary shown in the Studio Canvas inspector |

---

## 3. Writing `Widget.qml` & Using the `kova` API

Declare `property var kova: null` on your root `Item`. Kova automatically injects and reactively updates `kova` whenever the Matugen palette, active workspace, or focused window changes:

```qml
import QtQuick
import QtQuick.Layouts

Item {
    id: root
    property var kova: null

    readonly property var th: (kova && kova.theme) ? kova.theme : null
    readonly property var wm: (kova && kova.compositor) ? kova.compositor : null

    ColumnLayout {
        anchors.fill: parent
        anchors.margins: 14
        spacing: 6

        Text {
            text: "Active Workspace: " + (wm ? wm.activeWorkspaceId : 1)
            font.family: th ? th.fontMono : "JetBrainsMono Nerd Font"
            font.pixelSize: 12
            font.bold: true
            color: th ? th.primary : "#aac7ff"
        }

        Text {
            Layout.fillWidth: true
            text: (wm && wm.activeWindowTitle) ? wm.activeWindowTitle : "Desktop"
            font.family: th ? th.fontUi : "Inter"
            font.pixelSize: 13
            color: th ? th.fgSurface : "#e2e2e9"
            elide: Text.ElideRight
        }
    }
}
```

### Injected `kova` Context Object

- **`kova.theme`**:
  - Colors: `primary`, `fgPrimary`, `primaryContainer`, `fgPrimaryContainer`, `secondary`, `secondaryContainer`, `tertiary`, `surface`, `surfaceContainer`, `surfaceContainerHigh`, `fgSurface`, `fgSurfaceVariant`, `outline`, `outlineVariant`, `errorColor`, `tonalLow`, `tonalMid`, `tonalHigh`, `hairline`
  - State & Typography: `isDark`, `fontUi`, `fontMono`, `fontIcon`, `rSm`, `rMd`, `rLg`
- **`kova.compositor`**:
  - `name` (`"hyprland"` / `"niri"`), `isHyprland`, `isNiri`, `activeWorkspaceId`, `activeWindowTitle`, `activeWindowClass`, `focusedMonitorName`
  - Actions: `focusWorkspace(id)`, `dispatch(cmd)`
- **`kova.manifest`**, **`kova.width`**, **`kova.height`**, **`kova.editMode`**

---

## 4. Safety, Performance & Hot-Reload

- **Zero idle RAM:** Only plugins toggled **ON** in Studio Canvas are mounted by `DesktopWidgets.qml`. Disabled plugins allocate zero `Loader` instances and zero RAM.
- **Crash isolation:** Every plugin loads inside an asynchronous `Loader` wrapped by `DraggableCard`. If your QML has a syntax or runtime load error (`Loader.Error`), Kova renders a clean inline error card (`<Name> · Plugin Error`) and keeps the rest of the desktop and bar running normally.
- **Live hot-reload:** While developing your widget, save `Widget.qml` and click **Reload (`󰑐`)** in Studio Canvas (`SUPER + Alt + W`) — Kova busts the URL revision (`?rev=`) and reloads your widget instantly without restarting Quickshell.
- **Persistence:** Enabled state, position (`x`/`y`), scale, card shape, background opacity, and lock toggle are saved in `state.json` (`customWidgetsJson`), supported by Studio Canvas Undo/Redo (`Ctrl+Z`), Kova Profiles, and `kova-ctl export-profile` / `import-profile`.

### Try the Ready-Made Example

```bash
mkdir -p ~/.config/kova/widgets
cp -r ~/Kova/examples/widgets/hello-kova ~/.config/kova/widgets/
```

Open **Studio Canvas (`SUPER + Alt + W`) → Custom Plugins → Reload (`󰑐`) → Hello Kova**.
