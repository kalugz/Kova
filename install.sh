#!/usr/bin/env bash
set -euo pipefail

REPO_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
BACKUP_DIR="$HOME/.config-backup-$(date +%Y%m%d-%H%M%S)"

echo "==> Installing Arch Linux packages (official extra repo, no AUR required)..."
sudo pacman -Syu --needed \
    hyprland hyprlock hypridle hyprsunset hyprpicker hyprpolkitagent \
    quickshell matugen awww \
    kitty firefox neovim \
    zsh starship zsh-autosuggestions zsh-syntax-highlighting fastfetch eza zoxide fzf \
    grim slurp satty wf-recorder cliphist wl-clipboard \
    playerctl brightnessctl btop cava qt6ct adw-gtk-theme \
    inter-font ttf-jetbrains-mono-nerd vimix-cursors ripgrep fd

echo "==> Backing up existing configs to $BACKUP_DIR..."
mkdir -p "$BACKUP_DIR" "$HOME/.config" "$HOME/.local/bin" "$HOME/Pictures/Wallpapers" "$HOME/Videos/Recordings"

for dir in hypr quickshell matugen kitty nvim fastfetch btop qt6ct gtk-3.0 gtk-4.0; do
    if [[ -e "$HOME/.config/$dir" ]]; then
        cp -a "$HOME/.config/$dir" "$BACKUP_DIR/"
    fi
    rm -rf "$HOME/.config/$dir"
    cp -a "$REPO_DIR/config/$dir" "$HOME/.config/$dir"
done

cp -a "$REPO_DIR/config/starship.toml" "$HOME/.config/starship.toml"
cp -a "$REPO_DIR/zshrc" "$HOME/.zshrc"
cp -a "$REPO_DIR/local/bin/"* "$HOME/.local/bin/"
chmod +x "$HOME/.local/bin/rice-theme" "$HOME/.local/bin/qs-cliphist" "$HOME/.local/bin/qs-record" "$HOME/.local/bin/qs-netbt" "$HOME/.local/bin/qs-eq" "$HOME/.local/bin/qs-wallhaven" "$HOME/.local/bin/qs-lyrics"

echo "==> Adapting absolute paths for user: $USER ($HOME)..."
sed -i "s|/home/kalugz|$HOME|g" \
    "$HOME/.config/matugen/config.toml" \
    "$HOME/.config/btop/btop.conf" \
    "$HOME/.config/qt6ct/qt6ct.conf"

mkdir -p "$HOME/.config/matugen/generated" "$HOME/.config/btop/themes" "$HOME/.config/qt6ct/colors"

# Mask dunst if present so Quickshell owns org.freedesktop.Notifications
systemctl --user stop dunst.service 2>/dev/null || true
systemctl --user mask dunst.service 2>/dev/null || true

fc-cache -fv >/dev/null 2>&1 || true

echo "==> Done! Run 'chsh -s /usr/bin/zsh' and 'rice-theme /usr/share/hypr/wall0.png' to apply your first palette."
