# CLI & Troubleshooting

## Command-Line Tools

All Kova helper commands live in `~/.local/bin/` (git symlink installs) or `/usr/bin/` (Arch package installs).

### `kova-ctl`
```bash
kova-ctl surface <frosted|solid|toggle>       # Switch Kawase Frosted <-> Solid Matte
kova-ctl opaque                               # Toggle 100% Opaque + No-Blur on active window
kova-ctl bar <island|crown|attached|floating|pills>
kova-ctl pos <top|bottom|left|right>          # Move bar edge live
kova-ctl theme <preset|list>                  # Switch Matugen or built-in color preset
kova-ctl mode <dark|light|toggle>             # Switch Dark / Light mode
kova-ctl gamemode | zen | dashboard | ambient # Toggle shell modes
kova-ctl widgets                              # Toggle Studio Canvas (SUPER + Alt + W)
kova-ctl export-profile [~/kova-profile.json] # Export full Kova Studio + plugin layout bundle
kova-ctl import-profile [~/kova-profile.json] # Restore bundle safely (with .bak backups)
kova-ctl eq <status|on|off|export|target>     # Manage 10-band PipeWire DSP EQ
kova-ctl shader <list|status|off|vibrance>    # Toggle Hyprland GPU Screen Shaders
kova-ctl scratchpad <terminal|monitor|music>  # Toggle Quake Drop-Down Scratchpads
kova-ctl sddm <status|preview|install|sync>   # Manage Kova Qt6 SDDM theme
kova-ctl restart                              # Cleanly restart Quickshell
kova-ctl --doctor [--copy]                    # Print (or copy) full Markdown diagnostic report
```

### `kova-init` & `kova-shell` (Package / Multi-WM Helpers)
```bash
kova-init                     # Copy default configs from /usr/share/kova to ~/.config (with backup)
kova-init --wm niri           # Copy Niri kova.kdl + Quickshell/Matugen configs (keeps your config.kdl)
kova-init --quickshell-only   # Copy only Quickshell & Matugen configs
kova-init --merge             # Upgrade configs after pacman -Syu while preserving state.json & monitors
kova-shell                    # Start Quickshell with low-RAM defaults (~/.config -> /usr/share/kova fallback)
kova-shell --system           # Run read-only system QML directly (mutable state still saved to ~/.config/quickshell)
```

---

## Troubleshooting

### 1. Generate a Diagnostic Report First
```bash
kova-ctl --doctor --copy
```
Inspect live Quickshell logs at any time:
```bash
qs log -t 80
```

### 2. High Idle GPU Usage on Hyprland
- Ensure your Hyprland config includes `quickshell-desktop-no-blur` and `spotify-opaque` from `config/hypr/modules/rules.lua` (fixed in `v5.0.1`).
- Use **Solid Matte (`SUPER + F2`)** for strictly `0%` Kawase blur overhead on low-power iGPUs.

### 3. Depth Lockscreen Cutout Not Generating
- Depth cutouts require **`python-pillow`** (`python3 -c "import PIL"`). Verify with `kova-ctl --doctor`.
- Live video/scene wallpapers disable Depth cutouts automatically (`qs-depth` applies to static wallpapers).

### 4. Custom Widget Plugin Shows `Plugin Error`
- Open `qs log -t 50` to see the exact QML line number and syntax error.
- Fix your `Widget.qml` and click **Reload (`󰑐`)** inside Studio Canvas (`SUPER + Alt + W`) — no shell restart needed.

### 5. Flatpak Apps Missing from App Launcher
- Ensure `XDG_DATA_DIRS` includes `/var/lib/flatpak/exports/share` and `~/.local/share/flatpak/exports/share`. Both `config/hypr/modules/env.lua` and `kova-shell` configure this automatically.
