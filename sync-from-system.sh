#!/usr/bin/env bash
set -euo pipefail

REPO_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

mkdir -p "$REPO_DIR/config" "$REPO_DIR/local/bin"

for dir in hypr quickshell matugen kitty nvim fastfetch btop qt6ct gtk-3.0 gtk-4.0; do
    if [ ! -d "$HOME/.config/$dir" ]; then
        echo "ERR: Missing $HOME/.config/$dir — aborting sync to prevent data loss." >&2
        exit 1
    fi
done

for dir in hypr quickshell matugen kitty nvim fastfetch btop qt6ct gtk-3.0 gtk-4.0; do
    src_real="$(readlink -f "$HOME/.config/$dir" 2>/dev/null || true)"
    dst_real="$(readlink -f "$REPO_DIR/config/$dir" 2>/dev/null || true)"
    if [[ -n "$src_real" && "$src_real" == "$dst_real" ]]; then
        echo "  [skip] $dir is already symlinked into repo — no copy needed."
        continue
    fi
    rm -rf "$REPO_DIR/config/$dir"
    cp -aL "$HOME/.config/$dir" "$REPO_DIR/config/$dir"
done

# Clean up machine-specific backups, personal monitors/notes/todos/profiles/user rules, and generated caches
rm -f \
    "$REPO_DIR/config/hypr/hyprland.lua.bak" \
    "$REPO_DIR/config/hypr/monitors.conf" \
    "$REPO_DIR/config/hypr/monitors.lua" \
    "$REPO_DIR/config/hypr/modules/user_binds.lua" \
    "$REPO_DIR/config/hypr/modules/user_rules.lua" \
    "$REPO_DIR/config/hypr/modules/user_cursor.lua" \
    "$REPO_DIR/config/hypr/modules/user_animations.lua" \
    "$REPO_DIR/config/hypr/modules/user_workspaces.lua" \
    "$REPO_DIR/config/quickshell/state.json.lock" \
    "$REPO_DIR/config/quickshell/notes.txt" \
    "$REPO_DIR/config/quickshell/notes.json" \
    "$REPO_DIR/config/quickshell/todos.json" \
    "$REPO_DIR/config/quickshell/profiles.json" \
    "$REPO_DIR/config/quickshell/display_profiles.json" \
    "$REPO_DIR/config/quickshell/app_freq.json" \
    "$REPO_DIR/config/quickshell/pinned_clips.json" \
    "$REPO_DIR/config/quickshell/notif_history.json" \
    "$REPO_DIR/config/quickshell/user_keybinds.json" \
    "$REPO_DIR/config/quickshell/user_rules.json"
find "$REPO_DIR/config" -maxdepth 3 -name "*.bak" -delete 2>/dev/null || true
rm -rf "$REPO_DIR/config/matugen/generated"

# Sanitize machine-specific fields in repo state.json so fresh installs stay portable
if [ -f "$REPO_DIR/config/quickshell/state.json" ] && command -v python3 >/dev/null 2>&1; then
    python3 - "$REPO_DIR/config/quickshell/state.json" <<'PY'
import json, sys
p = sys.argv[1]
with open(p, "r", encoding="utf-8") as f:
    data = json.load(f)
data["wallpaper"] = ""
data["firstRunDone"] = False
data["lang"] = "en"
data["kbLayout"] = "us"
data["kbVariant"] = ""
data["kbOptions"] = ""
data["dockAppsJson"] = ""
data["eqDeviceProfilesJson"] = "{}"
data["monitorWallpapersJson"] = "{}"
data["favoriteWallpapersJson"] = "[]"
data["liveWallEnabled"] = False
data["liveWallSource"] = ""
data["liveWallTitle"] = ""
data["liveWallSat"] = 0
data["liveWallHue"] = 0
data["liveWallBright"] = 0
data["cursorTheme"] = "Vimix-cursors"
data["screenShader"] = "off"
data["notifMutedAppsCsv"] = ""
data["wPhotoPath"] = ""
data["widgetLocksJson"] = "{}"
data["widgetShapesJson"] = "{}"
data["preBundleSnapshotJson"] = ""
data["weatherCity"] = "London"
data["weatherLat"] = 51.5074
data["weatherLon"] = -0.1278
with open(p, "w", encoding="utf-8") as f:
    json.dump(data, f, indent=4, sort_keys=True)
    f.write("\n")
PY
fi

safe_sync_file() {
    local src="$1" dst="$2"
    [[ -e "$src" ]] || return 0
    local sr dr
    sr="$(readlink -f "$src" 2>/dev/null || true)"
    dr="$(readlink -f "$dst" 2>/dev/null || true)"
    [[ -n "$sr" && "$sr" == "$dr" ]] && return 0
    cp -aL "$src" "$dst"
}

safe_sync_file "$HOME/.config/starship.toml" "$REPO_DIR/config/starship.toml"
safe_sync_file "$HOME/.zshrc" "$REPO_DIR/zshrc"
for _bin in \
    kova_common.py rice-theme qs-cliphist qs-record qs-netbt qs-eq qs-fastfetch \
    qs-hypr-sync qs-wallhaven qs-lyrics qs-theme qs-capture qs-depth qs-livewall \
    qs-shader qs-scratchpad qs-cursor-tint qs-disks qs-updates qs-sysmon qs-display \
    kova-ctl kova-init kova-shell kova-sddm kova-update; do
    safe_sync_file "$HOME/.local/bin/$_bin" "$REPO_DIR/local/bin/$_bin"
done
mkdir -p "$REPO_DIR/local/share/applications"
safe_sync_file "$HOME/.local/share/applications/kova-disks.desktop" "$REPO_DIR/local/share/applications/kova-disks.desktop"

echo "==> Synced live Kova configs into $REPO_DIR"
[[ -d "$REPO_DIR/.git" ]] && git -C "$REPO_DIR" status -s || true
