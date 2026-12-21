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
    rm -rf "$REPO_DIR/config/$dir"
    cp -a "$HOME/.config/$dir" "$REPO_DIR/config/$dir"
done

# Clean up machine-specific backups, personal monitors/notes/todos/profiles/user rules, and generated caches
rm -f "$REPO_DIR/config/hypr/hyprland.lua.bak" "$REPO_DIR/config/hypr/monitors.conf" "$REPO_DIR/config/hypr/monitors.lua" "$REPO_DIR/config/hypr/modules/user_binds.lua" "$REPO_DIR/config/hypr/modules/user_rules.lua" "$REPO_DIR/config/quickshell/notes.txt" "$REPO_DIR/config/quickshell/todos.json" "$REPO_DIR/config/quickshell/profiles.json" "$REPO_DIR/config/quickshell/user_keybinds.json" "$REPO_DIR/config/quickshell/user_rules.json"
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
data["weatherCity"] = "London"
data["weatherLat"] = 51.5074
data["weatherLon"] = -0.1278
with open(p, "w", encoding="utf-8") as f:
    json.dump(data, f, indent=4, sort_keys=True)
    f.write("\n")
PY
fi

cp -a "$HOME/.config/starship.toml" "$REPO_DIR/config/starship.toml"
cp -a "$HOME/.zshrc" "$REPO_DIR/zshrc"
cp -a \
    "$HOME/.local/bin/rice-theme" \
    "$HOME/.local/bin/qs-cliphist" \
    "$HOME/.local/bin/qs-record" \
    "$HOME/.local/bin/qs-netbt" \
    "$HOME/.local/bin/qs-eq" \
    "$HOME/.local/bin/qs-hypr-sync" \
    "$HOME/.local/bin/qs-wallhaven" \
    "$HOME/.local/bin/qs-lyrics" \
    "$HOME/.local/bin/qs-theme" \
    "$HOME/.local/bin/qs-capture" \
    "$HOME/.local/bin/qs-updates" \
    "$HOME/.local/bin/qs-sysmon" \
    "$HOME/.local/bin/qs-display" \
    "$HOME/.local/bin/kova-ctl" \
    "$HOME/.local/bin/kova-update" \
    "$HOME/.local/bin/vitrum-ctl" \
    "$HOME/.local/bin/vitrum-update" \
    "$REPO_DIR/local/bin/"

echo "==> Synced live Kova configs into $REPO_DIR"
[[ -d "$REPO_DIR/.git" ]] && git -C "$REPO_DIR" status -s || true
