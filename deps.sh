#!/usr/bin/env bash
set -euo pipefail

# Kova Dependency Installer & Runtime Verifier
# Supports: Arch-based (Arch, CachyOS, EndeavourOS, Manjaro, Garuda, Artix, ...),
#           Debian/Ubuntu/Devuan-based, Fedora/Nobara/Atomic, openSUSE, Gentoo, Void, NixOS.

DRY_RUN=false
CHECK_ONLY=false
AUTO_YES=false
DEVICE_TYPE="auto"
GPU_MODE="auto"

C_CYAN='\033[1;36m'
C_BOLD='\033[1m'
C_DIM='\033[2m'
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

Install and verify system dependencies for Kova (Hyprland Lua + Quickshell + Matugen v4).

Options:
  --check-only   Only verify installed binaries, GPU drivers, DSP modules, and fonts
  --dry-run      Print commands without executing them
  -y, --yes      Non-interactive mode (accept prompts automatically)
  --desktop      Desktop PC profile (skip laptop brightness/power-profile packages)
  --laptop       Laptop profile (include brightnessctl and power-profiles-daemon)
  --gpu <mode>   GPU driver setup: auto (default), nvidia, amd, intel, none
  --skip-gpu     Skip automatic GPU driver detection and installation
  -h, --help     Show this help message
EOF
}

while [[ $# -gt 0 ]]; do
    case "$1" in
        --dry-run)      DRY_RUN=true; shift ;;
        --check-only)   CHECK_ONLY=true; shift ;;
        -y|--yes)       AUTO_YES=true; shift ;;
        --desktop|--pc) DEVICE_TYPE="desktop"; shift ;;
        --laptop)       DEVICE_TYPE="laptop"; shift ;;
        --skip-gpu)     GPU_MODE="none"; shift ;;
        --gpu)
            if [[ $# -lt 2 ]]; then
                err "--gpu requires an argument: auto, nvidia, amd, intel, or none"
                exit 1
            fi
            GPU_MODE="${2,,}"
            case "$GPU_MODE" in
                auto|nvidia|amd|intel|none) ;;
                *) err "Invalid --gpu mode: $2 (expected auto|nvidia|amd|intel|none)"; exit 1 ;;
            esac
            shift 2
            ;;
        -h|--help)      usage; exit 0 ;;
        *)              err "Unknown option: $1"; usage; exit 1 ;;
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

detect_gpus() {
    if [[ "$GPU_MODE" != "auto" ]]; then
        [[ "$GPU_MODE" == "none" ]] && echo "" || echo "$GPU_MODE"
        return
    fi

    local vendors=""
    local found=()

    if compgen -G "/sys/class/drm/card*/device/vendor" >/dev/null 2>&1; then
        vendors="$(cat /sys/class/drm/card*/device/vendor 2>/dev/null | tr '[:upper:]' '[:lower:]' || true)"
    fi

    if [[ -n "$vendors" ]]; then
        grep -q "0x10de" <<< "$vendors" && found+=("nvidia")
        grep -q "0x1002" <<< "$vendors" && found+=("amd")
        grep -q "0x8086" <<< "$vendors" && found+=("intel")
    elif command -v lspci >/dev/null 2>&1; then
        local pci_vga
        pci_vga="$(lspci -nn 2>/dev/null | grep -iE 'vga|3d|display' || true)"
        grep -qi "nvidia" <<< "$pci_vga" && found+=("nvidia")
        grep -qiE "amd|ati|radeon" <<< "$pci_vga" && found+=("amd")
        grep -qi "intel" <<< "$pci_vga" && found+=("intel")
    fi

    echo "${found[*]}"
}

detect_arch_kernel_headers() {
    local kver
    kver="$(uname -r 2>/dev/null || true)"
    case "$kver" in
        *cachyos-lts*) echo "linux-cachyos-lts-headers" ;;
        *cachyos*)     echo "linux-cachyos-headers" ;;
        *zen*)         echo "linux-zen-headers" ;;
        *lts*)         echo "linux-lts-headers" ;;
        *hardened*)    echo "linux-hardened-headers" ;;
        *)             echo "linux-headers" ;;
    esac
}

detect_nvidia_arch_module() {
    if command -v lspci >/dev/null 2>&1; then
        local nv_line
        nv_line="$(lspci 2>/dev/null | grep -iE 'vga|3d' | grep -i 'nvidia' | head -n1 || true)"
        # Pre-Turing (Maxwell/Pascal: GTX 7xx/9xx/10xx, MX1xx-4xx, Quadro M/P) requires proprietary dkms
        if grep -qiE 'GTX (7|9|10)[0-9]{2}|GT (7|10)[0-9]{2}|MX[1-4][0-9]{2}|Quadro [MP]' <<< "$nv_line"; then
            echo "nvidia-dkms"
            return
        fi
    fi
    # Turing+ (GTX 16xx / RTX 20xx/30xx/40xx/50xx) uses Arch's default open kernel module
    echo "nvidia-open-dkms"
}

install_gpu_drivers() {
    local family="$1"
    local priv
    priv="$(detect_priv_esc)"
    local gpus
    gpus="$(detect_gpus)"

    if [[ -z "$gpus" ]]; then
        [[ "$GPU_MODE" == "none" ]] && info "Skipping GPU driver setup (--skip-gpu)." || warn "Could not detect GPU vendor; skipping automatic GPU driver setup."
        return 0
    fi

    info "Detected GPU vendor(s): $gpus"

    local gpu
    for gpu in $gpus; do
        case "$gpu" in
            nvidia)
                local nv_loaded=false
                if [[ -d /sys/module/nvidia ]] || command -v nvidia-smi >/dev/null 2>&1; then
                    nv_loaded=true
                fi

                case "$family" in
                    arch)
                        local hdr_pkg nv_mod
                        hdr_pkg="$(detect_arch_kernel_headers)"
                        nv_mod="$(detect_nvidia_arch_module)"
                        local nv_wayland_pkgs=(nvidia-utils egl-wayland libva-nvidia-driver vulkan-icd-loader)
                        local nv_full_pkgs=("$hdr_pkg" "$nv_mod" "${nv_wayland_pkgs[@]}")

                        if $nv_loaded; then
                            ok "NVIDIA kernel driver already active; ensuring Wayland/VA-API packages..."
                            run ${priv:+$priv} pacman -S --needed --noconfirm "${nv_wayland_pkgs[@]}" || \
                                warn "Could not install some NVIDIA Wayland helper packages."
                        else
                            warn "NVIDIA GPU detected without an active proprietary/open driver."
                            local do_nv=false
                            if $DRY_RUN || $AUTO_YES; then
                                do_nv=true
                            elif [[ -t 0 ]]; then
                                read -r -p "Install NVIDIA Wayland driver stack (${nv_full_pkgs[*]})? [y/N]: " ans
                                [[ "${ans,,}" == "y" || "${ans,,}" == "yes" ]] && do_nv=true
                            else
                                warn "Non-interactive shell: skipping automatic NVIDIA kernel driver install."
                                warn "Install manually: ${priv:-sudo} pacman -S --needed ${nv_full_pkgs[*]}"
                            fi

                            if $do_nv; then
                                info "Installing NVIDIA Wayland driver stack via pacman..."
                                run ${priv:+$priv} pacman -S --needed --noconfirm "${nv_full_pkgs[@]}" || \
                                    warn "NVIDIA driver installation reported errors; verify with 'nvidia-smi' after reboot."
                                info "NVIDIA tip: ensure 'nvidia_drm.modeset=1' is enabled in your bootloader and reboot before starting Hyprland."
                            fi
                        fi
                        ;;
                    fedora)
                        if $nv_loaded; then
                            ok "NVIDIA driver already active."
                        else
                            warn "NVIDIA GPU detected on Fedora. Enable RPM Fusion Nonfree and install: akmod-nvidia xorg-x11-drv-nvidia-cuda libva-nvidia-driver"
                        fi
                        ;;
                    debian)
                        if $nv_loaded; then
                            ok "NVIDIA driver already active."
                        else
                            warn "NVIDIA GPU detected on Debian/Ubuntu. Install your distro's NVIDIA driver (e.g., 'sudo ubuntu-drivers install' or 'nvidia-driver' + 'nvidia-vaapi-driver')."
                        fi
                        ;;
                    opensuse)
                        if $nv_loaded; then
                            ok "NVIDIA driver already active."
                        else
                            warn "NVIDIA GPU detected on openSUSE. Add the NVIDIA repository and install 'nvidia-open-driver-G06-signed-kmp-default' + 'nvidia-gl-G06'."
                        fi
                        ;;
                    nixos)
                        warn "NVIDIA GPU detected on NixOS: enable 'hardware.nvidia.modesetting.enable = true;' and 'services.xserver.videoDrivers = [ \"nvidia\" ];'."
                        ;;
                    *)
                        warn "NVIDIA GPU detected: install your distribution's NVIDIA driver + egl-wayland + libva-nvidia-driver and enable nvidia_drm.modeset=1."
                        ;;
                esac
                ;;

            amd)
                case "$family" in
                    arch)
                        info "Ensuring AMD Mesa/Vulkan/VA-API packages..."
                        run ${priv:+$priv} pacman -S --needed --noconfirm mesa vulkan-radeon libva-mesa-driver || true
                        ;;
                    fedora)
                        run ${priv:+$priv} dnf install -y --skip-unavailable mesa-dri-drivers mesa-vulkan-drivers mesa-va-drivers || true
                        ;;
                    debian)
                        run ${priv:+$priv} apt-get install -y mesa-vulkan-drivers mesa-va-drivers || true
                        ;;
                    opensuse)
                        run ${priv:+$priv} zypper --non-interactive --ignore-unknown install --no-recommends Mesa-dri libvulkan_radeon Mesa-libva || true
                        ;;
                    void)
                        run ${priv:+$priv} xbps-install -Sy mesa-dri vulkan-loader mesa-vulkan-radeon mesa-vaapi || true
                        ;;
                    *)
                        info "AMD GPU detected (uses built-in kernel amdgpu + Mesa/Vulkan)."
                        ;;
                esac
                ;;

            intel)
                case "$family" in
                    arch)
                        info "Ensuring Intel Mesa/Vulkan/VA-API packages..."
                        run ${priv:+$priv} pacman -S --needed --noconfirm mesa vulkan-intel intel-media-driver || true
                        ;;
                    fedora)
                        run ${priv:+$priv} dnf install -y --skip-unavailable mesa-dri-drivers mesa-vulkan-drivers intel-media-driver || true
                        ;;
                    debian)
                        run ${priv:+$priv} apt-get install -y mesa-vulkan-drivers intel-media-driver || true
                        ;;
                    opensuse)
                        run ${priv:+$priv} zypper --non-interactive --ignore-unknown install --no-recommends Mesa-dri libvulkan_intel intel-media-driver || true
                        ;;
                    void)
                        run ${priv:+$priv} xbps-install -Sy mesa-dri vulkan-loader mesa-vulkan-intel intel-media-driver || true
                        ;;
                    *)
                        info "Intel GPU detected (uses built-in kernel i915/xe + Mesa/Vulkan)."
                        ;;
                esac
                ;;
        esac
    done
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

install_cursor_fallback() {
    local icon_dir="${XDG_DATA_HOME:-$HOME/.local/share}/icons/Vimix-cursors"
    if [[ -d "/usr/share/icons/Vimix-cursors/cursors" || -d "$icon_dir/cursors" || -d "$HOME/.icons/Vimix-cursors/cursors" ]]; then
        return 0
    fi

    info "Installing Vimix-cursors theme into $icon_dir..."
    if $DRY_RUN; then
        printf "  ${C_YELLOW}[dry-run]${C_RESET} Download vinceliuice/Vimix-cursors tarball -> %s\n" "$icon_dir"
        return 0
    fi

    if ! command -v curl >/dev/null 2>&1 || ! command -v tar >/dev/null 2>&1; then
        warn "curl or tar missing; install Vimix-cursors manually from https://github.com/vinceliuice/Vimix-cursors"
        return 0
    fi

    local tmp_dir
    tmp_dir="$(mktemp -d)"
    if curl -fLsS "https://github.com/vinceliuice/Vimix-cursors/archive/refs/heads/master.tar.gz" \
        | tar -xz -C "$tmp_dir"; then
        local src_dist=""
        if [[ -d "$tmp_dir/Vimix-cursors-master/dist/cursors" ]]; then
            src_dist="$tmp_dir/Vimix-cursors-master/dist"
        elif [[ -d "$tmp_dir/Vimix-cursors-master/dist/Vimix-cursors/cursors" ]]; then
            src_dist="$tmp_dir/Vimix-cursors-master/dist/Vimix-cursors"
        fi

        if [[ -n "$src_dist" ]]; then
            mkdir -p "$(dirname "$icon_dir")" "$HOME/.icons"
            rm -rf "$icon_dir"
            cp -a "$src_dist" "$icon_dir"
            ln -sfn "$icon_dir" "$HOME/.icons/Vimix-cursors"
            ok "Vimix-cursors theme installed."
        else
            warn "Unexpected Vimix-cursors archive layout; install manually if needed."
        fi
    else
        warn "Could not download Vimix-cursors automatically."
    fi
    rm -rf "$tmp_dir"
}

install_spotify_fallback() {
    if command -v spotify >/dev/null 2>&1 || command -v spotify-launcher >/dev/null 2>&1; then
        return 0
    fi
    if command -v flatpak >/dev/null 2>&1; then
        if flatpak info com.spotify.Client >/dev/null 2>&1; then
            return 0
        fi
        info "Installing Spotify via Flatpak (Flathub)..."
        run flatpak remote-add --if-not-exists --user flathub https://dl.flathub.org/repo/flathub.flatpakrepo || true
        run flatpak install -y --user flathub com.spotify.Client || \
            warn "Could not install Spotify via Flatpak; install it manually if desired."
    else
        info "Spotify is optional (not in standard repos on this distro — install via Flatpak 'com.spotify.Client' if desired)."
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
                kitty firefox nemo spotify-launcher neovim btop
                zsh starship zsh-autosuggestions zsh-syntax-highlighting
                fastfetch eza zoxide fzf fd ripgrep pacman-contrib
                qt6ct qt6-imageformats adw-gtk-theme inter-font ttf-jetbrains-mono-nerd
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
            install_cursor_fallback
            ;;

        debian)
            local deb_pkgs=(
                git curl jq lua5.4 python3 xdg-utils libnotify-bin
                pipewire pipewire-pulse wireplumber playerctl cava
                grim slurp wf-recorder wl-clipboard
                network-manager bluez
                kitty firefox nemo neovim btop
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
            install_cursor_fallback
            install_spotify_fallback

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

            # Ensure DNF COPR plugin is installed (required on fresh Fedora DNF5 installs)
            if ! $DRY_RUN && ! dnf copr --help >/dev/null 2>&1; then
                info "Installing DNF COPR plugin..."
                run ${priv:+$priv} dnf install -y dnf5-plugins || \
                    run ${priv:+$priv} dnf install -y dnf-plugins-core || true
            fi

            info "Enabling active Fedora COPR repos (Hyprland, Quickshell, Matugen, swww, cliphist, Starship)..."
            if $DRY_RUN || dnf copr --help >/dev/null 2>&1; then
                # lionheartp/Hyprland replaced the unmaintained solopasha/hyprland COPR on Fedora 43+
                run ${priv:+$priv} dnf copr enable -y lionheartp/Hyprland || \
                    run ${priv:+$priv} dnf copr enable -y sdegler/hyprland || true
                run ${priv:+$priv} dnf copr enable -y errornointernet/quickshell || true
                run ${priv:+$priv} dnf copr enable -y duxlabs/dux-repo || \
                    run ${priv:+$priv} dnf copr enable -y avengemedia/danklinux || true
                run ${priv:+$priv} dnf copr enable -y materka/swww || true
                run ${priv:+$priv} dnf copr enable -y alternateved/cliphist || true
                run ${priv:+$priv} dnf copr enable -y atim/starship || true
            else
                warn "DNF 'copr' plugin is unavailable; Hyprland/Quickshell/Matugen require COPR repos on Fedora."
            fi

            local fed_pkgs=(
                hyprland hyprlock hypridle hyprsunset hyprpicker hyprpolkitagent
                quickshell matugen awww swww
                lua python3 git curl jq xdg-utils libnotify
                pipewire pipewire-utils pipewire-pulseaudio wireplumber playerctl cava
                grim slurp satty wf-recorder cliphist wl-clipboard
                NetworkManager bluez
                kitty firefox nemo neovim btop
                zsh starship zsh-autosuggestions zsh-syntax-highlighting
                fastfetch eza zoxide fzf fd-find ripgrep
                qt6ct qt6-qtimageformats adw-gtk3-theme rsms-inter-fonts fontconfig
            )
            if [[ "$DEVICE_TYPE" == "laptop" ]]; then
                fed_pkgs+=(brightnessctl power-profiles-daemon)
            fi

            info "Installing available packages via dnf..."
            run ${priv:+$priv} dnf install -y --skip-unavailable "${fed_pkgs[@]}" || \
                warn "Some optional Fedora packages were unavailable; check verify output below."
            install_nerd_font_fallback
            install_cursor_fallback
            install_spotify_fallback
            ;;

        opensuse)
            # Add community OBS repos for Quickshell & Matugen on Tumbleweed/Slowroll (idempotent, lower priority 100)
            local suse_obs_added=false
            if $DRY_RUN || ! zypper --non-interactive se -x quickshell >/dev/null 2>&1; then
                if $DRY_RUN || ! zypper lr 2>/dev/null | grep -qi "home:Fisiu:apps"; then
                    info "Adding OBS repo home:Fisiu:apps for Quickshell..."
                    run ${priv:+$priv} zypper --non-interactive --gpg-auto-import-keys addrepo --check --refresh --priority 100 \
                        "https://download.opensuse.org/repositories/home:Fisiu:apps/openSUSE_Tumbleweed/home:Fisiu:apps.repo" || true
                    suse_obs_added=true
                fi
            fi
            if $DRY_RUN || ! zypper --non-interactive se -x matugen >/dev/null 2>&1; then
                if $DRY_RUN || ! zypper lr 2>/dev/null | grep -qi "home:carluad"; then
                    info "Adding OBS repo home:carluad for Matugen..."
                    run ${priv:+$priv} zypper --non-interactive --gpg-auto-import-keys addrepo --check --refresh --priority 100 \
                        "https://download.opensuse.org/repositories/home:carluad/openSUSE_Tumbleweed/home:carluad.repo" || true
                    suse_obs_added=true
                fi
            fi
            if $suse_obs_added; then
                run ${priv:+$priv} zypper --non-interactive --gpg-auto-import-keys refresh || true
            fi

            local suse_core_pkgs=(
                hyprland hyprlock hypridle hyprsunset hyprpicker hyprpolkitagent
                awww lua54 python3 git curl jq xdg-utils libnotify-tools opi
                pipewire pipewire-tools pipewire-pulseaudio wireplumber playerctl cava
                grim slurp wf-recorder cliphist wl-clipboard
                NetworkManager bluez
                kitty MozillaFirefox nemo neovim btop
                zsh starship zsh-autosuggestions zsh-syntax-highlighting
                fastfetch eza zoxide fzf fd ripgrep
                qt6ct qt6-imageformats adw-gtk3 inter-fonts fontconfig
            )
            local suse_obs_pkgs=(quickshell matugen satty swww)
            if [[ "$DEVICE_TYPE" == "laptop" ]]; then
                suse_core_pkgs+=(brightnessctl power-profiles-daemon)
            fi

            # Pass 1: Official Tumbleweed/Slowroll packages (--ignore-unknown avoids aborting on one missing pkg)
            info "Installing base openSUSE packages via zypper..."
            run ${priv:+$priv} zypper --non-interactive --gpg-auto-import-keys --ignore-unknown install --no-recommends "${suse_core_pkgs[@]}" || \
                warn "Some base openSUSE packages reported warnings; continuing..."

            # Pass 2: Community OBS packages (isolated so an OBS dep issue never blocks Pass 1)
            info "Installing Quickshell, Matugen, and optional tools via zypper/OBS..."
            run ${priv:+$priv} zypper --non-interactive --gpg-auto-import-keys --ignore-unknown install --no-recommends "${suse_obs_pkgs[@]}" || \
                warn "Some OBS packages (quickshell/matugen/satty) could not be resolved automatically; try 'opi quickshell' and 'opi matugen'."
            install_nerd_font_fallback
            install_cursor_fallback
            install_spotify_fallback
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
                kitty firefox nemo neovim btop
                zsh starship zsh-autosuggestions zsh-syntax-highlighting
                fastfetch eza zoxide fzf fd ripgrep qt6ct fontconfig
            )
            if [[ "$DEVICE_TYPE" == "laptop" ]]; then
                void_pkgs+=(brightnessctl power-profiles-daemon)
            fi

            info "Installing base packages via xbps-install..."
            run ${priv:+$priv} xbps-install -Sy "${void_pkgs[@]}"
            install_nerd_font_fallback
            install_cursor_fallback
            install_spotify_fallback

            warn "Hyprland 0.57+, Quickshell, Matugen v4, awww/swww, satty, and cliphist require Void community templates or manual builds."
            ;;

        nixos)
            warn "NixOS detected. Skipping imperative package installation."
            warn "Add these packages to your NixOS / Home Manager configuration:"
            warn "  hyprland hyprlock hypridle hyprsunset hyprpicker hyprpolkitagent quickshell matugen awww"
            warn "  pipewire wireplumber playerctl cava grim slurp satty wf-recorder cliphist wl-clipboard"
            warn "  kitty firefox nemo spotify neovim btop zsh starship fastfetch eza zoxide fzf fd ripgrep python3 jq curl"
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

    # 1. Core compositor: Hyprland (>= 0.57 required for native Lua config)
    if command -v Hyprland >/dev/null 2>&1 || command -v hyprland >/dev/null 2>&1; then
        local hypr_raw hypr_ver
        hypr_raw="$(Hyprland --version 2>/dev/null || hyprland --version 2>/dev/null || hyprctl version 2>/dev/null || true)"
        hypr_ver="$(grep -oE '[0-9]+\.[0-9]+\.[0-9]+' <<< "$hypr_raw" | head -n1 || true)"
        if [[ -n "$hypr_ver" ]]; then
            local h_major h_minor
            IFS='.' read -r h_major h_minor _ <<< "$hypr_ver"
            if [[ "$h_major" =~ ^[0-9]+$ && "$h_minor" =~ ^[0-9]+$ ]] && (( h_major > 0 || h_minor >= 57 )); then
                ok "Hyprland v$hypr_ver found (>= 0.57 Lua ready)"
            else
                err "Hyprland v$hypr_ver found, but Kova requires Hyprland 0.57+ for native Lua config (hyprland.lua)."
                err "Upgrade Hyprland before logging in (e.g., Arch extra, Fedora lionheartp/Hyprland COPR, or NixOS unstable)."
                missing=1
            fi
        else
            ok "Hyprland found (version could not be parsed; ensure >= 0.57 for Lua support)"
        fi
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
        err "python3 is NOT installed (required by Kova helper scripts)"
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
            warn "Matugen v$mat_ver found, but Kova requires Matugen v4+ for dynamic themes (built-in presets still work)"
        fi
    else
        warn "Matugen not found (dynamic wallpaper colors disabled; 9 built-in themes still work)"
    fi

    # 6. Wallpaper daemon, Lua, media, capture, clipboard, network, shell tools
    check_optional_bin "Wallpaper daemon"  "install awww or swww for animated & per-monitor wallpapers" awww swww
    check_optional_bin "Lua"               "embedded in Hyprland 0.57+, optional in PATH" lua lua5.4 luajit
    check_optional_bin "Media controls"    "Kova Hub MPRIS playback & lyrics" playerctl
    check_optional_bin "Audio visualizer"  "16-bar live spectrum in Kova Hub" cava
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
    check_optional_bin "File finder"       "Command Palette '~' instant file search" fd fdfind
    check_optional_bin "Terminal"          "default Kova terminal" kitty
    check_optional_bin "File manager"      "default GUI file manager (SUPER + E)" nemo nautilus dolphin thunar
    check_optional_bin "Music player"      "Spotify client (optional)" spotify spotify-launcher
    check_optional_bin "Spicetify"         "dynamic Spotify Material You theming (optional)" spicetify
    check_optional_bin "Shell prompt"      "Zsh + Starship pill prompt" starship

    if [[ "$DEVICE_TYPE" == "laptop" ]]; then
        check_optional_bin "Backlight control" "laptop brightness slider & OSD" brightnessctl
        check_optional_bin "Power profiles"    "laptop Power Saver / Balanced / Performance" powerprofilesctl
    fi

    # 7. GPU & driver status
    local detected_gpus
    detected_gpus="$(detect_gpus)"
    if [[ -n "$detected_gpus" ]]; then
        local g
        for g in $detected_gpus; do
            case "$g" in
                nvidia)
                    if [[ -d /sys/module/nvidia ]] || command -v nvidia-smi >/dev/null 2>&1; then
                        ok "GPU detected: NVIDIA (driver active)"
                    else
                        warn "GPU detected: NVIDIA (nvidia driver not active - run ./deps.sh --gpu nvidia)"
                    fi
                    ;;
                amd)
                    ok "GPU detected: AMD (amdgpu / Mesa)"
                    ;;
                intel)
                    ok "GPU detected: Intel (i915/xe / Mesa)"
                    ;;
            esac
        done
    fi

    # 8. Fonts & cursor theme check (Inter + JetBrainsMono Nerd Font + Vimix-cursors)
    if [[ -d "/usr/share/icons/Vimix-cursors/cursors" || -d "${XDG_DATA_HOME:-$HOME/.local/share}/icons/Vimix-cursors/cursors" || -d "$HOME/.icons/Vimix-cursors/cursors" ]]; then
        ok "Cursor theme found: Vimix-cursors"
    else
        warn "Cursor theme Vimix-cursors not found (falling back to default cursor)"
    fi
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
        err "Core dependencies are missing. Resolve the errors above before launching Kova."
        return 1
    fi

    ok "All core runtime dependencies look good."
}

print_header() {
    [[ "${KOVA_FROM_INSTALLER:-0}" == "1" ]] && return 0
    printf "\n"
    printf "${C_CYAN}  ╔══════════════════════════════════════════════════════════╗${C_RESET}\n"
    printf "${C_CYAN}  ║${C_RESET}  ${C_BOLD}KOVA${C_RESET} ${C_DIM}— Dependency Installer & Runtime Verifier${C_RESET}          ${C_CYAN}║${C_RESET}\n"
    printf "${C_CYAN}  ╚══════════════════════════════════════════════════════════╝${C_RESET}\n\n"
}

main() {
    print_header
    $DRY_RUN && warn "DRY-RUN mode active - no changes will be made."

    if ! $CHECK_ONLY; then
        local family
        family="$(detect_distro_family)"
        install_deps "$family"
        install_gpu_drivers "$family"
    fi

    verify_runtime
}

main
