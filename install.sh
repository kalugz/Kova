#!/usr/bin/env bash
# Vitrum Multi-Distro Installer (Hyprland 0.57+ Lua + Quickshell + Matugen v4)
# Supports: Arch, CachyOS, EndeavourOS, Manjaro, Garuda, Artix, Fedora, Nobara,
#           openSUSE Tumbleweed/Slowroll, Debian, Ubuntu, Pop!_OS, Mint, Void,
#           NixOS, Gentoo, Bazzite/Silverblue (--configs-only).
set -euo pipefail

REPO_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
BACKUP_DIR="$HOME/.config-backup-$(date +%Y%m%d-%H%M%S)"
CONFIGS_ONLY=0
DEVICE_TYPE=""

for arg in "$@"; do
    case "$arg" in
        --configs-only|--skip-deps|-c) CONFIGS_ONLY=1 ;;
        --desktop|--pc)                DEVICE_TYPE="desktop" ;;
        --laptop)                      DEVICE_TYPE="laptop" ;;
        --help|-h)
            cat <<'EOF'
Vitrum Multi-Distro Installer
Usage: ./install.sh [options]
  --desktop, --pc               Configure for Desktop PC (hides battery/brightness/power-profile UI)
  --laptop                      Configure for Laptop (installs brightnessctl & power-profiles-daemon)
  --configs-only, --skip-deps   Skip package installation and only deploy configs/scripts
  --help, -h                    Show this help
EOF
            exit 0
            ;;
    esac
done

# ----------------------------------------------------------------------------
# 0. Choose Device Profile (Desktop PC vs Laptop) with auto-detection default
# ----------------------------------------------------------------------------
if [[ -z "$DEVICE_TYPE" ]]; then
    HAS_BAT=0
    compgen -G "/sys/class/power_supply/BAT*" >/dev/null 2>&1 && HAS_BAT=1
    if [[ -t 0 ]]; then
        echo ""
        echo "==> Select your device type:"
        if [[ "$HAS_BAT" == "1" ]]; then
            echo "    [1] Desktop PC  (hides battery, backlight & power-profile UI)"
            echo "    [2] Laptop      (enables battery HUD, brightness OSD & power profiles) [default]"
            read -rp "Choose [1/2] (Enter for 2): " dev_choice
            if [[ "$dev_choice" == "1" ]]; then DEVICE_TYPE="desktop"; else DEVICE_TYPE="laptop"; fi
        else
            echo "    [1] Desktop PC  (hides battery, backlight & power-profile UI) [default]"
            echo "    [2] Laptop      (enables battery HUD, brightness OSD & power profiles)"
            read -rp "Choose [1/2] (Enter for 1): " dev_choice
            if [[ "$dev_choice" == "2" ]]; then DEVICE_TYPE="laptop"; else DEVICE_TYPE="desktop"; fi
        fi
    else
        if [[ "$HAS_BAT" == "1" ]]; then DEVICE_TYPE="laptop"; else DEVICE_TYPE="desktop"; fi
    fi
fi
echo "==> Device profile selected: $DEVICE_TYPE"

# ----------------------------------------------------------------------------
# 1. Detect Linux distribution from /etc/os-release
# ----------------------------------------------------------------------------
DISTRO_ID="unknown"
DISTRO_LIKE=""
DISTRO_PRETTY="Linux"

if [[ -f /etc/os-release ]]; then
    # shellcheck disable=SC1091
    source /etc/os-release
    DISTRO_ID="${ID:-unknown}"
    DISTRO_LIKE="${ID_LIKE:-}"
    DISTRO_PRETTY="${PRETTY_NAME:-${NAME:-Linux}}"
fi

echo "==> Detected distribution: $DISTRO_PRETTY (ID=$DISTRO_ID)"

install_nerd_font_fallback() {
    if fc-list | grep -qi "JetBrainsMono.*Nerd"; then
        return 0
    fi
    echo "==> Installing JetBrainsMono Nerd Font into ~/.local/share/fonts..."
    mkdir -p "$HOME/.local/share/fonts/JetBrainsMonoNerd"
    if command -v curl >/dev/null 2>&1 && command -v tar >/dev/null 2>&1; then
        curl -fLsS "https://github.com/ryanoasis/nerd-fonts/releases/latest/download/JetBrainsMono.tar.xz" \
            | tar -xJ -C "$HOME/.local/share/fonts/JetBrainsMonoNerd" || \
            echo "Warning: Could not download JetBrainsMono Nerd Font automatically."
    fi
}

install_deps_arch() {
    local pkgs=(
        hyprland hyprlock hypridle hyprsunset hyprpicker hyprpolkitagent
        quickshell matugen awww
        kitty firefox neovim
        zsh starship zsh-autosuggestions zsh-syntax-highlighting fastfetch eza zoxide fzf
        grim slurp satty wf-recorder cliphist wl-clipboard
        playerctl btop cava qt6ct adw-gtk-theme
        inter-font ttf-jetbrains-mono-nerd vimix-cursors ripgrep fd pacman-contrib
        networkmanager bluez bluez-utils pipewire wireplumber
    )
    if [[ "$DEVICE_TYPE" == "laptop" ]]; then
        pkgs+=(brightnessctl power-profiles-daemon)
    fi
    echo "==> Installing packages via pacman ($DISTRO_PRETTY)..."
    if ! sudo pacman -Syu --needed "${pkgs[@]}"; then
        echo "==> Some packages were not found in pacman repos; installing available ones individually..."
        local missing=()
        for p in "${pkgs[@]}"; do
            if pacman -Si "$p" >/dev/null 2>&1; then
                sudo pacman -S --needed --noconfirm "$p" || missing+=("$p")
            else
                missing+=("$p")
            fi
        done
        if [[ ${#missing[@]} -gt 0 ]]; then
            local aur=""
            command -v paru >/dev/null 2>&1 && aur="paru"
            command -v yay >/dev/null 2>&1 && [[ -z "$aur" ]] && aur="yay"
            if [[ -n "$aur" ]]; then
                echo "==> Installing remaining packages via $aur: ${missing[*]}"
                "$aur" -S --needed "${missing[@]}" || true
            else
                echo "==> Note: Install these remaining packages manually (or via AUR helper): ${missing[*]}"
            fi
        fi
    fi
}

install_deps_fedora() {
    if command -v rpm-ostree >/dev/null 2>&1 && ! command -v dnf >/dev/null 2>&1; then
        echo "==> Immutable Fedora Atomic / Bazzite / Silverblue detected."
        echo "    Skipping system package install; layer hyprland, quickshell, matugen, awww/swww via rpm-ostree or Distrobox."
        install_nerd_font_fallback
        return 0
    fi

    echo "==> Installing packages via dnf ($DISTRO_PRETTY)..."
    # Enable community COPR repos for Hyprland, Quickshell & Starship on Fedora
    if sudo dnf copr --help >/dev/null 2>&1; then
        sudo dnf copr enable -y solopasha/hyprland 2>/dev/null || true
        sudo dnf copr enable -y errornointernet/quickshell 2>/dev/null || true
        sudo dnf copr enable -y atim/starship 2>/dev/null || true
    fi

    local pkgs=(
        hyprland hyprlock hypridle hyprsunset hyprpicker hyprpolkitagent
        quickshell matugen awww swww
        kitty firefox neovim
        zsh starship zsh-autosuggestions zsh-syntax-highlighting fastfetch eza zoxide fzf
        grim slurp satty wf-recorder cliphist wl-clipboard
        playerctl btop cava qt6ct adw-gtk3-theme
        rsms-inter-fonts ripgrep fd-find NetworkManager bluez pipewire-utils python3
    )
    if [[ "$DEVICE_TYPE" == "laptop" ]]; then
        pkgs+=(brightnessctl power-profiles-daemon)
    fi
    sudo dnf install -y --skip-unavailable "${pkgs[@]}" || true
    install_nerd_font_fallback
}

install_deps_opensuse() {
    echo "==> Installing packages via zypper ($DISTRO_PRETTY)..."
    local pkgs=(
        hyprland hyprlock hypridle hyprsunset hyprpicker hyprpolkitagent
        quickshell matugen swww
        kitty MozillaFirefox neovim
        zsh starship zsh-autosuggestions zsh-syntax-highlighting fastfetch eza zoxide fzf
        grim slurp satty wf-recorder cliphist wl-clipboard
        playerctl btop cava qt6ct adw-gtk3-theme
        inter-fonts ripgrep fd NetworkManager bluez pipewire-tools python3
    )
    if [[ "$DEVICE_TYPE" == "laptop" ]]; then
        pkgs+=(brightnessctl power-profiles-daemon)
    fi
    for p in "${pkgs[@]}"; do
        sudo zypper --non-interactive install --no-recommends "$p" 2>/dev/null || true
    done
    install_nerd_font_fallback
}

install_deps_debian_ubuntu() {
    echo "==> Installing base packages via apt ($DISTRO_PRETTY)..."
    sudo apt-get update
    local pkgs=(
        kitty firefox neovim zsh zsh-autosuggestions zsh-syntax-highlighting fzf
        grim slurp wf-recorder wl-clipboard playerctl btop cava
        qt6ct ripgrep fd-find fonts-inter curl git python3 network-manager bluez
    )
    if [[ "$DEVICE_TYPE" == "laptop" ]]; then
        pkgs+=(brightnessctl power-profiles-daemon)
    fi
    for p in "${pkgs[@]}"; do
        sudo apt-get install -y "$p" 2>/dev/null || true
    done
    install_nerd_font_fallback
    cat <<'EOF'
==> Note for Debian/Ubuntu/Pop!_OS/Mint users:
    Hyprland 0.57+ (Lua), Quickshell, Matugen v4, awww/swww, cliphist, satty,
    starship, eza, zoxide, and fastfetch may require newer PPAs, Cargo, or source builds.
EOF
}

install_deps_void() {
    echo "==> Installing packages via xbps-install ($DISTRO_PRETTY)..."
    local pkgs=(
        kitty firefox neovim zsh starship zsh-autosuggestions zsh-syntax-highlighting
        fastfetch eza zoxide fzf grim slurp wf-recorder wl-clipboard
        playerctl brightnessctl btop cava qt6ct ripgrep fd curl git python3
        NetworkManager bluez pipewire wireplumber
    )
    sudo xbps-install -Sy "${pkgs[@]}" || true
    install_nerd_font_fallback
    echo "==> Note: Install Hyprland 0.57+, Quickshell, Matugen v4, awww/swww, cliphist & satty via xbps-src or Cargo."
}

# ----------------------------------------------------------------------------
# 2. Package installation dispatch
# ----------------------------------------------------------------------------
if [[ "$CONFIGS_ONLY" == "1" ]]; then
    echo "==> --configs-only set: skipping package installation."
else
    case "$DISTRO_ID" in
        arch|archlinux|cachyos|endeavouros|manjaro|garuda|artix|archcraft|arcolinux|xerolinux|rebornos|blackarch|omarchy)
            install_deps_arch
            ;;
        fedora|nobara|ultramarine|bazzite|silverblue|kinoite)
            install_deps_fedora
            ;;
        opensuse*|suse*)
            install_deps_opensuse
            ;;
        debian|ubuntu|kubuntu|pop|linuxmint|mint|zorin|kali|elementary|neon|devuan|mx)
            install_deps_debian_ubuntu
            ;;
        void)
            install_deps_void
            ;;
        nixos)
            echo "==> NixOS detected: skipping imperative package install."
            echo "    Add hyprland (0.57+), quickshell, matugen, awww/swww, kitty, neovim, cava, cliphist, starship & fastfetch to your Nix config."
            ;;
        gentoo)
            echo "==> Gentoo detected: install hyprland (0.57+), quickshell, matugen, awww/swww & tools via emerge (GURU overlay)."
            ;;
        *)
            if [[ "$DISTRO_LIKE" == *arch* ]] && command -v pacman >/dev/null 2>&1; then
                install_deps_arch
            elif [[ "$DISTRO_LIKE" == *fedora* || "$DISTRO_LIKE" == *rhel* ]] && command -v dnf >/dev/null 2>&1; then
                install_deps_fedora
            elif [[ "$DISTRO_LIKE" == *suse* ]] && command -v zypper >/dev/null 2>&1; then
                install_deps_opensuse
            elif [[ "$DISTRO_LIKE" == *debian* || "$DISTRO_LIKE" == *ubuntu* ]] && command -v apt-get >/dev/null 2>&1; then
                install_deps_debian_ubuntu
            elif command -v pacman >/dev/null 2>&1; then
                install_deps_arch
            elif command -v dnf >/dev/null 2>&1; then
                install_deps_fedora
            elif command -v zypper >/dev/null 2>&1; then
                install_deps_opensuse
            elif command -v apt-get >/dev/null 2>&1; then
                install_deps_debian_ubuntu
            elif command -v xbps-install >/dev/null 2>&1; then
                install_deps_void
            else
                echo "==> Unknown package manager for $DISTRO_PRETTY — deploying configs only."
            fi
            ;;
    esac
fi

# ----------------------------------------------------------------------------
# 3. Backup & deploy Vitrum configs and scripts
# ----------------------------------------------------------------------------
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
chmod +x "$HOME/.local/bin/"{rice-theme,qs-cliphist,qs-record,qs-netbt,qs-eq,qs-wallhaven,qs-lyrics,qs-theme,qs-capture,qs-updates,qs-sysmon,vitrum-update}

# Save chosen deviceType (desktop/laptop) & arm First-Run Welcome Wizard
if [[ -f "$HOME/.config/quickshell/state.json" ]] && command -v python3 >/dev/null 2>&1; then
    python3 - "$HOME/.config/quickshell/state.json" "$DEVICE_TYPE" <<'PY'
import json, sys
path, dev = sys.argv[1:3]
with open(path, "r", encoding="utf-8") as f:
    data = json.load(f)
data["deviceType"] = dev
data["firstRunDone"] = False
with open(path, "w", encoding="utf-8") as f:
    json.dump(data, f, indent=2)
PY
fi

if [[ "$DEVICE_TYPE" == "laptop" ]] && command -v systemctl >/dev/null 2>&1; then
    sudo systemctl enable --now power-profiles-daemon.service 2>/dev/null || true
fi

# Provide 'fd' symlink on Debian/Ubuntu/Fedora where the package installs 'fdfind'
if ! command -v fd >/dev/null 2>&1 && command -v fdfind >/dev/null 2>&1; then
    ln -sf "$(command -v fdfind)" "$HOME/.local/bin/fd"
fi

echo "==> Adapting absolute paths for user: $USER ($HOME)..."
sed -i "s|/home/kalugz|$HOME|g" \
    "$HOME/.config/matugen/config.toml" \
    "$HOME/.config/btop/btop.conf" \
    "$HOME/.config/qt6ct/qt6ct.conf"

mkdir -p "$HOME/.config/matugen/generated" "$HOME/.config/btop/themes" "$HOME/.config/qt6ct/colors"

# Mask dunst if present so Quickshell owns org.freedesktop.Notifications
if command -v systemctl >/dev/null 2>&1; then
    systemctl --user stop dunst.service 2>/dev/null || true
    systemctl --user mask dunst.service 2>/dev/null || true
fi

command -v fc-cache >/dev/null 2>&1 && fc-cache -fv >/dev/null 2>&1 || true

# ----------------------------------------------------------------------------
# 4. Dependency readiness report
# ----------------------------------------------------------------------------
echo ""
echo "==> Vitrum readiness check:"
for bin in hyprland quickshell matugen kitty nvim zsh starship fastfetch cava cliphist wf-recorder playerctl; do
    if command -v "$bin" >/dev/null 2>&1; then
        printf "  [OK]      %s\n" "$bin"
    else
        printf "  [MISSING] %s\n" "$bin"
    fi
done
if command -v awww >/dev/null 2>&1 || command -v swww >/dev/null 2>&1; then
    printf "  [OK]      wallpaper daemon (%s)\n" "$(command -v awww >/dev/null 2>&1 && echo awww || echo swww)"
else
    printf "  [MISSING] awww (or swww)\n"
fi

ZSH_BIN="$(command -v zsh 2>/dev/null || echo /usr/bin/zsh)"
echo ""
echo "==> Done! Next steps:"
echo "    1) chsh -s $ZSH_BIN"
echo "    2) Drop wallpapers in ~/Pictures/Wallpapers and run: rice-theme <path/to/wallpaper>"
echo "    3) Log into Hyprland and press SUPER + , to customize Vitrum!"
