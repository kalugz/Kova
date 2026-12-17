#!/usr/bin/env bash
set -euo pipefail

# Vitrum Dependency Installer & Runtime Verifier
# Supports: Arch-based (Arch, CachyOS, EndeavourOS, Manjaro, Garuda, Artix, ...),
#           Debian/Ubuntu/Devuan-based, Fedora/Nobara/Atomic, openSUSE, Gentoo, Void, NixOS.

DRY_RUN=false
CHECK_ONLY=false
DEVICE_TYPE="auto"

C_BLUE='\033[1;34m'
C_GREEN='\033[1;32m'
C_YELLOW='\033[1;33m'
C_RED='\033[1;31m'
C_RESET='\033[0m'

info() { printf "${C_BLUE}[INFO]${C_RESET} %s\n" "$1"; }
ok()   { printf "${C_GREEN}[OK]${C_RESET}   %s\n" "$1"; }
warn() { printf "${C_YELLOW}[WARN]${C_RESET} %s\n" "$1"; }
err()  { printf "${C_RED}[ERR]${C_RESET}  %s\n" "$1" >&2; }

usage() {
    cat <<EOF
Usage: $(basename "$0") [OPTIONS]

Install and verify system dependencies for Vitrum (Hyprland Lua + Quickshell + Matugen v4).

Options:
  --check-only   Only verify installed binaries, DSP modules, and fonts (no installs)
  --dry-run      Print commands without executing them
  --desktop      Desktop PC profile (skip laptop brightness/power-profile packages)
  --laptop       Laptop profile (include brightnessctl and power-profiles-daemon)
  -h, --help     Show this help message
EOF
}

while [[ $# -gt 0 ]]; do
    case "$1" in
        --dry-run)     DRY_RUN=true; shift ;;
        --check-only)  CHECK_ONLY=true; shift ;;
        --desktop|--pc) DEVICE_TYPE="desktop"; shift ;;
        --laptop)      DEVICE_TYPE="laptop"; shift ;;
        -h|--help)     usage; exit 0 ;;
        *)             err "Unknown option: $1"; usage; exit 1 ;;
    esac
done

if [[ "$DEVICE_TYPE" == "auto" ]]; then
    if compgen -G "/sys/class/power_supply/BAT*" >/dev/null 2>&1; then
        DEVICE_TYPE="laptop"
    else
        DEVICE_TYPE="desktop"
    fi
fi

run() {
    if $DRY_RUN; then
        printf "  ${C_YELLOW}[dry-run]${C_RESET} %s\n" "$*"
    else
        "$@"
    fi
}

detect_priv_esc() {
    if [[ "$EUID" -eq 0 ]]; then
        echo ""
    elif command -v doas >/dev/null 2>&1; then
        echo "doas"
    elif command -v sudo >/dev/null 2>&1; then
        echo "sudo"
    elif $DRY_RUN; then
        warn "Neither 'doas' nor 'sudo' found; showing dry-run commands with 'sudo'." >&2
        echo "sudo"
    else
        err "Neither 'doas' nor 'sudo' found. Install packages manually or run with privileges."
        exit 1
    fi
}

detect_distro_family() {
    if [[ ! -r /etc/os-release ]]; then
        echo "unknown"
        return
    fi

    # shellcheck disable=SC1091
    source /etc/os-release
    local ids=" ${ID:-} ${ID_LIKE:-} "
    ids="${ids,,}"

    case "$ids" in
        *" arch "*|*" archlinux "*|*" artix "*|*" manjaro "*|*" cachyos "*|*" endeavouros "*|*" garuda "*|*" archcraft "*|*" arcolinux "*|*" xerolinux "*|*" omarchy "*|*" blackarch "*|*" rebornos "*)
            echo "arch" ;;
        *" debian "*|*" ubuntu "*|*" devuan "*|*" linuxmint "*|*" mint "*|*" pop "*|*" kubuntu "*|*" kali "*|*" elementary "*|*" zorin "*|*" neon "*|*" mx "*)
            echo "debian" ;;
        *" fedora "*|*" rhel "*|*" nobara "*|*" bazzite "*|*" ultramarine "*|*" silverblue "*|*" kinoite "*|*" rocky "*|*" almalinux "*|*" centos "*)
            echo "fedora" ;;
        *" opensuse"*|*" suse"*)
            echo "opensuse" ;;
        *" gentoo "*)
            echo "gentoo" ;;
        *" void "*)
            echo "void" ;;
        *" nixos "*)
            echo "nixos" ;;
        *)
            echo "unknown" ;;
    esac
}

detect_aur_helper() {
    for helper in paru yay pikaur trizen; do
        if command -v "$helper" >/dev/null 2>&1; then
            echo "$helper"
            return
        fi
    done
    echo ""
}

install_nerd_font_fallback() {
    if command -v fc-list >/dev/null 2>&1; then
        local font_families
        font_families="$(fc-list : family 2>/dev/null || true)"
        if grep -qi "JetBrainsMono.*Nerd" <<< "$font_families"; then
            return 0
        fi
    fi

    local font_dir="${XDG_DATA_HOME:-$HOME/.local/share}/fonts/JetBrainsMonoNerd"
    info "Installing JetBrainsMono Nerd Font into $font_dir..."
    if $DRY_RUN; then
        printf "  ${C_YELLOW}[dry-run]${C_RESET} mkdir -p %s && curl -fLsS https://github.com/ryanoasis/nerd-fonts/releases/latest/download/JetBrainsMono.tar.xz | tar -xJ -C %s && fc-cache -fv\n" "$font_dir" "$font_dir"
        return 0
    fi

    mkdir -p "$font_dir"
    if command -v curl >/dev/null 2>&1 && command -v tar >/dev/null 2>&1; then
        if curl -fLsS "https://github.com/ryanoasis/nerd-fonts/releases/latest/download/JetBrainsMono.tar.xz" \
            | tar -xJ -C "$font_dir"; then
            command -v fc-cache >/dev/null 2>&1 && fc-cache -fv >/dev/null 2>&1 || true
            ok "JetBrainsMono Nerd Font installed."
        else
            warn "Could not download JetBrainsMono Nerd Font automatically."
        fi
    else
        warn "curl or tar missing; install JetBrainsMono Nerd Font manually."
    fi
}

install_deps() {
    local family="$1"
    local priv
    priv="$(detect_priv_esc)"

    info "Detected distro family: $family (device profile: $DEVICE_TYPE)"

    case "$family" in
        arch)
            # Core compositor, Quickshell, Matugen v4, wallpaper daemon, PipeWire DSP EQ,
            # media/cava, capture/recording, clipboard, Wi-Fi/BT, terminal/shell & fonts.
            local official_pkgs=(
                hyprland hyprlock hypridle hyprsunset hyprpicker hyprpolkitagent
                quickshell matugen awww
                lua python git curl jq xdg-utils libnotify
                pipewire pipewire-pulse wireplumber playerctl cava
                grim slurp satty wf-recorder cliphist wl-clipboard
                networkmanager bluez bluez-utils
                kitty firefox neovim btop
                zsh starship zsh-autosuggestions zsh-syntax-highlighting
                fastfetch eza zoxide fzf fd ripgrep pacman-contrib
                qt6ct adw-gtk-theme inter-font ttf-jetbrains-mono-nerd
            )
            local optional_pkgs=(vimix-cursors nwg-displays)

            if [[ "$DEVICE_TYPE" == "laptop" ]]; then
                official_pkgs+=(brightnessctl power-profiles-daemon)
            fi

            local aur_helper
            aur_helper="$(detect_aur_helper)"

            local repo_pkgs=()
            local aur_fallback=()

            if $DRY_RUN; then
                info "Installing official repository packages via pacman..."
                run ${priv:+$priv} pacman -Syu --needed --noconfirm "${official_pkgs[@]}"
                if [[ -n "$aur_helper" ]]; then
                    info "Installing optional/AUR packages via $aur_helper..."
                    run "$aur_helper" -S --needed --noconfirm "${optional_pkgs[@]}"
                else
                    info "Optional packages (cursor theme & display manager): ${optional_pkgs[*]}"
                fi
                return 0
            fi

            # Split packages cleanly into official pacman repos vs AUR fallback
            for pkg in "${official_pkgs[@]}" "${optional_pkgs[@]}"; do
                if pacman -Si "$pkg" >/dev/null 2>&1; then
                    repo_pkgs+=("$pkg")
                else
                    aur_fallback+=("$pkg")
                fi
            done

            if [[ ${#repo_pkgs[@]} -gt 0 ]]; then
                info "Installing ${#repo_pkgs[@]} repository packages via pacman..."
                run ${priv:+$priv} pacman -Syu --needed --noconfirm "${repo_pkgs[@]}"
            fi

            if [[ ${#aur_fallback[@]} -gt 0 ]]; then
                if [[ -n "$aur_helper" ]]; then
                    info "Installing remaining packages via $aur_helper: ${aur_fallback[*]}"
                    run "$aur_helper" -S --needed --noconfirm "${aur_fallback[@]}" || \
                        warn "Some AUR packages failed to install: ${aur_fallback[*]}"
                else
                    warn "No AUR helper (paru/yay/pikaur/trizen) found."
                    warn "Install remaining packages manually if needed: ${aur_fallback[*]}"
                fi
            fi
            ;;

        debian)
            local deb_pkgs=(
                git curl jq lua5.4 python3 xdg-utils libnotify-bin
                pipewire pipewire-pulse wireplumber playerctl cava
                grim slurp wf-recorder wl-clipboard
                network-manager bluez
                kitty firefox neovim btop
                zsh zsh-autosuggestions zsh-syntax-highlighting
                fzf fd-find ripgrep qt6ct fonts-inter fontconfig
            )
            if [[ "$DEVICE_TYPE" == "laptop" ]]; then
                deb_pkgs+=(brightnessctl power-profiles-daemon)
            fi

            info "Installing available packages via apt..."
            run ${priv:+$priv} apt-get update
            run ${priv:+$priv} apt-get install -y "${deb_pkgs[@]}"
            install_nerd_font_fallback

            warn "Debian/Ubuntu/Devuan repos rarely ship Hyprland 0.57+ (Lua), Quickshell, Matugen v4, awww/swww, satty, cliphist, or starship."
            warn "Install or build the remaining tools manually:"
            warn "  - Hyprland 0.57+: https://wiki.hypr.land/Getting-Started/Installation/"
            warn "  - Quickshell:     https://quickshell.org/docs/installation/"
            warn "  - Matugen v4+:    cargo install matugen"
            warn "  - Wallpaper/Shot: awww (or swww), satty, cliphist, starship, fastfetch, eza, zoxide"
            ;;

        fedora)
            if command -v rpm-ostree >/dev/null 2>&1 && ! command -v dnf >/dev/null 2>&1; then
                warn "Immutable Fedora Atomic (Silverblue/Kinoite/Bazzite) detected."
                warn "Layer hyprland, quickshell, matugen, awww (or swww), pipewire-utils, playerctl, cava, grim, slurp, satty, wf-recorder, cliphist, wl-clipboard via rpm-ostree or Distrobox."
                install_nerd_font_fallback
                return 0
            fi

            info "Enabling community COPR repos for Hyprland, Quickshell, and Starship (if available)..."
            if $DRY_RUN || dnf copr --help >/dev/null 2>&1; then
                run ${priv:+$priv} dnf copr enable -y solopasha/hyprland || true
                run ${priv:+$priv} dnf copr enable -y errornointernet/quickshell || true
                run ${priv:+$priv} dnf copr enable -y atim/starship || true
            fi

            local fed_pkgs=(
                hyprland hyprlock hypridle hyprsunset hyprpicker hyprpolkitagent
                quickshell matugen awww swww
                lua python3 git curl jq xdg-utils libnotify
                pipewire pipewire-utils pipewire-pulseaudio wireplumber playerctl cava
                grim slurp satty wf-recorder cliphist wl-clipboard
                NetworkManager bluez
                kitty firefox neovim btop
                zsh starship zsh-autosuggestions zsh-syntax-highlighting
                fastfetch eza zoxide fzf fd-find ripgrep
                qt6ct adw-gtk3-theme rsms-inter-fonts fontconfig
            )
            if [[ "$DEVICE_TYPE" == "laptop" ]]; then
                fed_pkgs+=(brightnessctl power-profiles-daemon)
            fi

            info "Installing available packages via dnf..."
            run ${priv:+$priv} dnf install -y --skip-unavailable "${fed_pkgs[@]}" || \
                warn "Some optional Fedora packages were unavailable; check verify output below."
            install_nerd_font_fallback
            ;;

        opensuse)
            local suse_pkgs=(
                hyprland hyprlock hypridle hyprsunset hyprpicker hyprpolkitagent
                quickshell matugen swww
                lua54 python3 git curl jq xdg-utils libnotify-tools
                pipewire pipewire-tools pipewire-pulseaudio wireplumber playerctl cava
                grim slurp satty wf-recorder cliphist wl-clipboard
                NetworkManager bluez
                kitty MozillaFirefox neovim btop
                zsh starship zsh-autosuggestions zsh-syntax-highlighting
                fastfetch eza zoxide fzf fd ripgrep
                qt6ct adw-gtk3-theme inter-fonts fontconfig
            )
            if [[ "$DEVICE_TYPE" == "laptop" ]]; then
                suse_pkgs+=(brightnessctl power-profiles-daemon)
            fi

            info "Installing available packages via zypper..."
            run ${priv:+$priv} zypper --non-interactive install --no-recommends "${suse_pkgs[@]}" || \
                warn "Some openSUSE packages may require OBS repos or manual builds (e.g., quickshell, matugen v4, awww/swww)."
            install_nerd_font_fallback
            ;;

        gentoo)
            warn "Gentoo detected. Enable the GURU overlay first:"
            warn "  ${priv:-sudo} eselect repository enable guru && ${priv:-sudo} emaint sync -r guru"
            warn "Then emerge core packages:"
            warn "  gui-wm/hyprland gui-apps/quickshell media-gfx/matugen gui-apps/swww dev-lang/lua dev-lang/python"
            warn "  media-video/pipewire media-video/wireplumber media-sound/playerctl media-sound/cava"
            warn "  gui-apps/grim gui-apps/slurp gui-apps/wf-recorder app-misc/cliphist gui-apps/wl-clipboard"
            warn "  x11-terms/kitty app-editors/neovim app-shells/zsh app-shells/starship media-fonts/inter media-fonts/jetbrains-mono"
            ;;

        void)
            local void_pkgs=(
                git curl jq lua54 python3 xdg-utils libnotify
                pipewire wireplumber playerctl cava
                grim slurp wf-recorder wl-clipboard
                NetworkManager bluez
                kitty firefox neovim btop
                zsh starship zsh-autosuggestions zsh-syntax-highlighting
                fastfetch eza zoxide fzf fd ripgrep qt6ct fontconfig
            )
            if [[ "$DEVICE_TYPE" == "laptop" ]]; then
                void_pkgs+=(brightnessctl power-profiles-daemon)
            fi

            info "Installing base packages via xbps-install..."
            run ${priv:+$priv} xbps-install -Sy "${void_pkgs[@]}"
            install_nerd_font_fallback

            warn "Hyprland 0.57+, Quickshell, Matugen v4, awww/swww, satty, and cliphist require Void community templates or manual builds."
            ;;

        nixos)
            warn "NixOS detected. Skipping imperative package installation."
            warn "Add these packages to your NixOS / Home Manager configuration:"
            warn "  hyprland hyprlock hypridle hyprsunset hyprpicker hyprpolkitagent quickshell matugen awww"
            warn "  pipewire wireplumber playerctl cava grim slurp satty wf-recorder cliphist wl-clipboard"
            warn "  kitty firefox neovim btop zsh starship fastfetch eza zoxide fzf fd ripgrep python3 jq curl"
            warn "  inter nerd-fonts.jetbrains-mono adw-gtk3 libsForQt5.qtstyleplugin-kvantum qt6ct"
            ;;

        *)
            warn "Unsupported or unknown distribution."
            warn "Required: Hyprland 0.57+ (Lua), Quickshell, Matugen v4+, awww/swww, PipeWire + WirePlumber,"
            warn "          python3, playerctl, cava, grim, slurp, satty, wf-recorder, cliphist, wl-clipboard,"
            warn "          NetworkManager, bluez, Inter font, and JetBrainsMono Nerd Font."
            ;;
    esac
}

check_optional_bin() {
    local label="$1"
    local hint="$2"
    shift 2
    for bin in "$@"; do
        if command -v "$bin" >/dev/null 2>&1; then
            ok "$label ($bin)"
            return 0
        fi
    done
    warn "$label not found ($hint)"
    return 0
}

verify_runtime() {
    info "Verifying runtime binaries, DSP modules, and fonts..."
    local missing=0

    # 1. Core compositor: Hyprland (0.57+ Lua)
    if command -v Hyprland >/dev/null 2>&1 || command -v hyprland >/dev/null 2>&1; then
        local hypr_ver
        hypr_ver="$(hyprctl version 2>/dev/null | grep -oE '[0-9]+\.[0-9]+\.[0-9]+' | head -n1 || true)"
        ok "Hyprland found${hypr_ver:+ (v$hypr_ver)}"
    else
        err "Hyprland is NOT installed (required: 0.57+ with Lua support)"
        missing=1
    fi

    # 2. Core desktop shell: Quickshell ('quickshell' or 'qs')
    if command -v quickshell >/dev/null 2>&1 || command -v qs >/dev/null 2>&1; then
        ok "Quickshell found"
    else
        err "Quickshell is NOT installed"
        missing=1
    fi

    # 3. Core scripting runtime: Python 3 (powers EQ, Wi-Fi/BT, clipboard, Wallhaven, lyrics, GPU monitor, themes)
    if command -v python3 >/dev/null 2>&1; then
        ok "Python 3 found"
    else
        err "python3 is NOT installed (required by Vitrum helper scripts)"
        missing=1
    fi

    # 4. Core audio + 10-band PipeWire filter-chain DSP equalizer
    if command -v pipewire >/dev/null 2>&1 && command -v wpctl >/dev/null 2>&1 && command -v pw-cli >/dev/null 2>&1 && command -v pw-dump >/dev/null 2>&1; then
        local dsp_mod
        dsp_mod="$(find /usr/lib /usr/lib64 -maxdepth 3 -name "libpipewire-module-filter-chain.so" 2>/dev/null || true)"
        if [[ -n "$dsp_mod" ]]; then
            ok "PipeWire + WirePlumber + filter-chain DSP module found (10-band EQ ready)"
        else
            warn "PipeWire tools found, but libpipewire-module-filter-chain.so was not located in /usr/lib* (10-band EQ may require it)"
        fi
    else
        warn "PipeWire / WirePlumber CLI tools (pipewire, wpctl, pw-cli, pw-dump) incomplete (audio mixer & 10-band EQ need them)"
    fi

    # 5. Dynamic Material You engine: Matugen v4+
    if command -v matugen >/dev/null 2>&1; then
        local mat_ver
        mat_ver="$(matugen --version 2>/dev/null | grep -oE '[0-9]+(\.[0-9]+)+' | head -n1 || true)"
        [[ -z "$mat_ver" ]] && mat_ver="0.0.0"
        local mat_major="${mat_ver%%.*}"
        if [[ "$mat_major" =~ ^[0-9]+$ ]] && [[ "$mat_major" -ge 4 ]]; then
            ok "Matugen v$mat_ver found (>= v4)"
        else
            warn "Matugen v$mat_ver found, but Vitrum requires Matugen v4+ for dynamic themes (built-in presets still work)"
        fi
    else
        warn "Matugen not found (dynamic wallpaper colors disabled; 9 built-in themes still work)"
    fi

    # 6. Wallpaper daemon, Lua, media, capture, clipboard, network, shell tools
    check_optional_bin "Wallpaper daemon"  "install awww or swww for animated & per-monitor wallpapers" awww swww
    check_optional_bin "Lua"               "embedded in Hyprland 0.57+, optional in PATH" lua lua5.4 luajit
    check_optional_bin "Media controls"    "Dynamic Island MPRIS playback & lyrics" playerctl
    check_optional_bin "Audio visualizer"  "16-bar live spectrum in Dynamic Island" cava
    check_optional_bin "Screenshots"       "Capture Studio region/window/full shots" grim
    check_optional_bin "Region selector"   "Capture Studio region & recording selection" slurp
    check_optional_bin "Shot annotator"    "Capture Studio image annotation editor" satty
    check_optional_bin "Screen recorder"   "Capture Studio screen/region video recording" wf-recorder wl-screenrec
    check_optional_bin "Color picker"      "Capture Studio HEX color picker" hyprpicker
    check_optional_bin "Desktop brightness" "Display panel DDC/CI monitor brightness (optional)" ddcutil
    check_optional_bin "Clipboard daemon"  "Control Center clipboard history" cliphist
    check_optional_bin "Wayland clipboard" "wl-copy / wl-paste for copy actions" wl-copy
    check_optional_bin "Notifications CLI" "notify-send for system helper alerts" notify-send
    check_optional_bin "Wi-Fi manager"     "Control Center & Settings Wi-Fi panel" nmcli
    check_optional_bin "Bluetooth manager" "Control Center & Settings Bluetooth panel" bluetoothctl
    check_optional_bin "Night light"       "warm color temperature filter" hyprsunset
    check_optional_bin "Idle daemon"       "automatic lock & DPMS sleep" hypridle
    check_optional_bin "File finder"       "Super-Launcher '~' instant file search" fd fdfind
    check_optional_bin "Terminal"          "default Vitrum terminal" kitty
    check_optional_bin "Shell prompt"      "Zsh + Starship pill prompt" starship

    if [[ "$DEVICE_TYPE" == "laptop" ]]; then
        check_optional_bin "Backlight control" "laptop brightness slider & OSD" brightnessctl
        check_optional_bin "Power profiles"    "laptop Power Saver / Balanced / Performance" powerprofilesctl
    fi

    # 7. Fonts check (Inter + JetBrainsMono Nerd Font; avoid SIGPIPE under pipefail!)
    if command -v fc-list >/dev/null 2>&1; then
        local font_families
        font_families="$(fc-list : family 2>/dev/null || true)"
        if grep -qi "JetBrainsMono.*Nerd" <<< "$font_families"; then
            ok "Font found: JetBrainsMono Nerd Font (icons & monospace)"
        else
            warn "JetBrainsMono Nerd Font not found (Nerd Font icons will not render properly)"
        fi
        if grep -qiE "(^|,)Inter($|,| Variable| Display)" <<< "$font_families"; then
            ok "Font found: Inter (UI font)"
        else
            warn "Inter font not found (falling back to system sans-serif)"
        fi
    fi

    if [[ "$missing" -ne 0 ]]; then
        err "Core dependencies are missing. Resolve the errors above before launching Vitrum."
        return 1
    fi

    ok "All core runtime dependencies look good."
}

main() {
    $DRY_RUN && warn "DRY-RUN mode active - no changes will be made."

    if ! $CHECK_ONLY; then
        local family
        family="$(detect_distro_family)"
        install_deps "$family"
    fi

    verify_runtime
}

main
