#!/usr/bin/env bash
set -euo pipefail

REPO_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

mkdir -p "$REPO_DIR/config" "$REPO_DIR/local/bin"

for dir in hypr quickshell matugen kitty nvim fastfetch btop qt6ct gtk-3.0 gtk-4.0; do
    rm -rf "$REPO_DIR/config/$dir"
    cp -a "$HOME/.config/$dir" "$REPO_DIR/config/$dir"
done

# Clean up machine-specific backups / generated caches
rm -f "$REPO_DIR/config/hypr/hyprland.lua.bak" "$REPO_DIR/config/hypr/monitors.conf"
rm -rf "$REPO_DIR/config/matugen/generated"

cp -a "$HOME/.config/starship.toml" "$REPO_DIR/config/starship.toml"
cp -a "$HOME/.zshrc" "$REPO_DIR/zshrc"
cp -a "$HOME/.local/bin/rice-theme" "$HOME/.local/bin/qs-cliphist" "$HOME/.local/bin/qs-record" "$HOME/.local/bin/qs-netbt" "$HOME/.local/bin/qs-eq" "$HOME/.local/bin/qs-wallhaven" "$HOME/.local/bin/qs-lyrics" "$REPO_DIR/local/bin/"

echo "==> Synced live configs into $REPO_DIR"
[[ -d "$REPO_DIR/.git" ]] && git -C "$REPO_DIR" status -s || true
