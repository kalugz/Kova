#!/usr/bin/env bash
set -euo pipefail

# Kova Dependency Installer & Runtime Verifier
# Supports: Arch-based (Arch, CachyOS, EndeavourOS, Manjaro, Garuda, Artix, ...),
#           Debian/Ubuntu/Devuan-based, Fedora/Nobara/Atomic, openSUSE,
#           Gentoo (OpenRC & systemd), Void, NixOS.

DRY_RUN=false
CHECK_ONLY=false
AUTO_YES=false
GENTOO_BINPKG=false
DEVICE_TYPE="auto"
GPU_MODE="auto"
WM_CHOICE="auto"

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
  --wm <choice>  Window manager: hyprland (default) or niri
  --gpu <mode>   GPU driver setup: auto (default), nvidia, amd, intel, none
  --skip-gpu     Skip automatic GPU driver detection and installation
  --binpkg       Gentoo only: pass --getbinpkg to emerge (use configured binhost)
  -h, --help     Show this help message
EOF
}

while [[ $# -gt 0 ]]; do
    case "$1" in
        --dry-run)                DRY_RUN=true; shift ;;
        --check-only)             CHECK_ONLY=true; shift ;;
        -y|--yes)                 AUTO_YES=true; shift ;;
        --desktop|--pc)           DEVICE_TYPE="desktop"; shift ;;
        --laptop)                 DEVICE_TYPE="laptop"; shift ;;
        --skip-gpu)               GPU_MODE="none"; shift ;;
        --binpkg|--gentoo-binpkg) GENTOO_BINPKG=true; shift ;;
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
        --wm|--compositor)
            if [[ $# -lt 2 ]]; then
                err "--wm requires an argument: hyprland or niri"
                exit 1
            fi
            WM_CHOICE="${2,,}"
            case "$WM_CHOICE" in
                auto|hyprland|niri) ;;
                *) err "Invalid --wm value: $2 (expected hyprland|niri)"; exit 1 ;;
            esac
            shift 2
            ;;
        -h|--help)      usage; exit 0 ;;
        *)              err "Unknown option: $1"; usage; exit 1 ;;
    esac
done

if [[ "$WM_CHOICE" == "auto" ]]; then
    if [[ -n "${NIRI_SOCKET:-}" && -z "${HYPRLAND_INSTANCE_SIGNATURE:-}" ]]; then
        WM_CHOICE="niri"
    else
        WM_CHOICE="hyprland"
    fi
fi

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
    elif [[ -n "${KOVA_PRIV_CMD:-}" ]] && command -v "$KOVA_PRIV_CMD" >/dev/null 2>&1; then
        echo "$KOVA_PRIV_CMD"
    elif command -v doas >/dev/null 2>&1 && [[ -r /etc/doas.conf ]]; then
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

dnf_install_safe() {
    local priv="$1"; shift
    if dnf --version 2>/dev/null | head -n 1 | grep -qi "dnf5"; then
        run ${priv:+$priv} dnf install -y --skip-unavailable "$@"
    else
        run ${priv:+$priv} dnf install -y --skip-broken "$@"
    fi
}

detect_init_system() {
    if [[ -d /run/systemd/system ]]; then
        echo "systemd"
    elif [[ -d /run/openrc ]] || command -v rc-service >/dev/null 2>&1; then
        echo "openrc"
    elif command -v sv >/dev/null 2>&1 && [[ -d /run/runit ]]; then
        echo "runit"
    elif command -v 66 >/dev/null 2>&1; then
        echo "66"
    else
        echo "unknown"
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
        *" gentoo "*|*" calculate "*|*" funtoo "*)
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

# --- Gentoo Portage Helpers ---

gentoo_arch() {
    local arch=""
    if command -v portageq >/dev/null 2>&1; then
        arch="$(portageq envvar ARCH 2>/dev/null || true)"
    fi
    if [[ -z "$arch" ]]; then
        case "$(uname -m)" in
            x86_64)  arch="amd64" ;;
            aarch64) arch="arm64" ;;
            riscv64) arch="riscv" ;;
            *)       arch="amd64" ;;
        esac
    fi
    echo "$arch"
}

gentoo_emerge_flags() {
    local flags=(--noreplace --changed-use --backtrack=30 --keep-going=y --verbose)
    if $GENTOO_BINPKG; then
        flags+=(--getbinpkg)
    fi
    if ! $AUTO_YES && [[ -t 0 ]]; then
        flags+=(--ask)
    fi
    printf '%s\n' "${flags[@]}"
}

# Safely write a Portage config snippet into /etc/portage/<subdir>/kova
# Handles both directory-style (/etc/portage/package.use/) and legacy file-style (/etc/portage/package.use).
gentoo_write_portage_config() {
    local subdir="$1"
    local filename="$2"
    local content="$3"
    local priv="$4"
    local base_path="/etc/portage/$subdir"

    if [[ -f "$base_path" && ! -d "$base_path" ]]; then
        local start_marker="# >>> kova-managed ($filename)"
        local end_marker="# <<< kova-managed ($filename)"
        if $DRY_RUN; then
            printf "  ${C_YELLOW}[dry-run]${C_RESET} Update marked block '%s' in %s\n" "$filename" "$base_path"
            return 0
        fi
        local tmp_file
        tmp_file="$(mktemp)"
        awk -v s="$start_marker" -v e="$end_marker" '
            $0 == s { skip=1; next }
            $0 == e { skip=0; next }
            !skip { print }
        ' "$base_path" > "$tmp_file"
        {
            printf '\n%s\n' "$start_marker"
            printf '%s\n' "$content"
            printf '%s\n' "$end_marker"
        } >> "$tmp_file"
        ${priv:+$priv} cp "$tmp_file" "$base_path"
        ${priv:+$priv} chmod 0644 "$base_path"
        rm -f "$tmp_file"
        ok "Updated Portage file: $base_path ($filename)"
    else
        local target_file="$base_path/$filename"
        if $DRY_RUN; then
            printf "  ${C_YELLOW}[dry-run]${C_RESET} Write Portage config -> %s\n" "$target_file"
            return 0
        fi
        printf '%s\n' "$content" | ${priv:+$priv} sh -c 'mkdir -p -- "$1" && cat > "$2" && chmod 0644 -- "$2"' _ "$base_path" "$target_file"
        ok "Wrote Portage config: $target_file"
    fi
}

gentoo_repo_has_pkg() {
    local atom="$1"
    local repo_dirs=()
    local repos r path

    if command -v portageq >/dev/null 2>&1; then
        repos="$(portageq get_repos / 2>/dev/null || true)"
        for r in $repos; do
            path="$(portageq get_repo_path / "$r" 2>/dev/null || true)"
            [[ -n "$path" && -d "$path" ]] && repo_dirs+=("$path")
        done
    fi

    if [[ ${#repo_dirs[@]} -eq 0 ]]; then
        for path in /var/db/repos/* /usr/portage; do
            [[ -d "$path" ]] && repo_dirs+=("$path")
        done
    fi

    local d
    for d in "${repo_dirs[@]}"; do
        if [[ -d "$d/$atom" ]]; then
            return 0
        fi
    done
    return 1
}

gentoo_ensure_guru_overlay() {
    local priv="$1"

    local missing_overlays=()
    local ov
    for ov in guru hyproverlay; do
        if [[ -d "/var/db/repos/$ov" ]] || (command -v eselect >/dev/null 2>&1 && eselect repository list -i 2>/dev/null | grep -qw "$ov"); then
            ok "Gentoo overlay '$ov' is already enabled."
        else
            missing_overlays+=("$ov")
        fi
    done

    if [[ ${#missing_overlays[@]} -eq 0 ]]; then
        return 0
    fi

    info "Enabling Gentoo overlays: ${missing_overlays[*]} (Hyprland stack, Quickshell, Matugen, tools)..."
    if ! command -v eselect >/dev/null 2>&1 || ! eselect repository list >/dev/null 2>&1; then
        info "Installing app-eselect/eselect-repository and dev-vcs/git..."
        local eflags=()
        mapfile -t eflags < <(gentoo_emerge_flags)
        run ${priv:+$priv} emerge "${eflags[@]}" app-eselect/eselect-repository dev-vcs/git || \
            warn "Could not install eselect-repository; enable overlays (${missing_overlays[*]}) manually."
    fi

    for ov in "${missing_overlays[@]}"; do
        run ${priv:+$priv} sh -c 'eselect repository enable "$1" && emaint sync -r "$1"' _ "$ov" || \
            warn "Could not enable/sync overlay '$ov' automatically; run '${priv:-sudo} eselect repository enable $ov && ${priv:-sudo} emaint sync -r $ov' manually."
    done
}

gentoo_configure_portage() {
    local priv="$1"
    local kw
    kw="~$(gentoo_arch)"

    info "Configuring Portage USE flags and $kw keywords for Kova..."

    local use_content
    use_content="$(cat <<'EOF'
# Managed by Kova deps.sh
# Core PipeWire + WirePlumber + Bluetooth audio + 10-band filter-chain DSP EQ
media-video/pipewire sound-server bluetooth dbus pipewire-alsa echo-cancel extra
media-sound/cava pipewire

# Quickshell (Hyprland IPC, Wayland layer-shell, screencopy, PipeWire, PAM lockscreen)
gui-apps/quickshell hyprland wayland screencopy pipewire pam
dev-qt/* opengl vulkan
dev-qt/qtbase wayland opengl vulkan
dev-cpp/cpptrace unwind
dev-qt/qtdeclarative opengl
dev-qt/qttools opengl
dev-qt/qtwayland compositor

# Wayland terminal & network
x11-terms/kitty wayland
net-misc/networkmanager wifi

# Transitive USE flags required on fresh Gentoo profiles (nemo, wf-recorder)
dev-libs/libxmlb introspection
x11-libs/xapp introspection
dev-libs/libdbusmenu gtk3
gui-apps/wf-recorder pipewire pulseaudio
media-video/ffmpeg x264
media-video/ffmpeg-compat x264
EOF
)"

    local kw_content
    kw_content="$(cat <<EOF
# Managed by Kova deps.sh
# Hyprland 0.57+ stack & companion utilities (hyproverlay)
*/*::hyproverlay ${kw}
gui-wm/hyprland ${kw}
gui-libs/aquamarine ${kw}
gui-libs/hyprutils ${kw}
gui-libs/hyprlang ${kw}
gui-libs/hyprgraphics ${kw}
gui-libs/hyprcursor ${kw}
gui-libs/hyprwayland-scanner ${kw}
gui-libs/hyprwire ${kw}
dev-util/hyprland-protocols ${kw}
gui-libs/xdg-desktop-portal-hyprland ${kw}
gui-apps/hyprlock ${kw}
gui-apps/hypridle ${kw}
gui-apps/hyprsunset ${kw}
gui-apps/hyprpicker ${kw}
gui-apps/hyprpolkitagent ${kw}
kde-plasma/polkit-kde-agent ${kw}

# Kova Shell & GURU overlay tools
gui-apps/quickshell ${kw}
x11-misc/matugen ${kw}
media-gfx/matugen ${kw}
gui-apps/awww ${kw}
gui-apps/swww ${kw}
gui-apps/satty ${kw}
app-misc/cliphist ${kw}
gui-apps/wf-recorder ${kw}
gui-apps/nwg-displays ${kw}
media-sound/cava ${kw}
app-shells/starship ${kw}
app-misc/fastfetch ${kw}
sys-apps/eza ${kw}
app-shells/zoxide ${kw}
x11-themes/adw-gtk3 ${kw}
EOF
)"

    gentoo_write_portage_config "package.use" "kova" "$use_content" "$priv"
    gentoo_write_portage_config "package.accept_keywords" "kova" "$kw_content" "$priv"
}

gentoo_check_services_and_groups() {
    local priv="$1"
    local init_sys
    init_sys="$(detect_init_system)"

    info "Checking Gentoo runtime services & groups (init: $init_sys)..."

    if [[ "$init_sys" == "openrc" ]]; then
        local missing_svcs=()
        local rc_default="" rc_all=""
        rc_default="$(rc-update show default 2>/dev/null || true)"
        rc_all="$(rc-update show 2>/dev/null || true)"

        for svc in dbus NetworkManager bluetooth; do
            if [[ -x "/etc/init.d/$svc" ]] && ! grep -qw "$svc" <<< "$rc_default"; then
                missing_svcs+=("$svc")
            fi
        done

        # Check display-manager if an OpenRC DM wrapper + DM (e.g. sddm) is installed
        if [[ -x /etc/init.d/display-manager ]] && ! grep -qw "display-manager" <<< "$rc_all"; then
            if command -v sddm >/dev/null 2>&1 || command -v gdm >/dev/null 2>&1 || command -v lightdm >/dev/null 2>&1 || command -v greetd >/dev/null 2>&1; then
                missing_svcs+=(display-manager)
            fi
        fi

        # Check seat manager (elogind or seatd — valid in either 'boot' or 'default')
        if ! grep -qEw "elogind|seatd" <<< "$rc_all"; then
            if [[ -x /etc/init.d/elogind ]]; then
                missing_svcs+=(elogind)
            elif [[ -x /etc/init.d/seatd ]]; then
                missing_svcs+=(seatd)
            else
                warn "Neither 'elogind' nor 'seatd' found in /etc/init.d — Hyprland on OpenRC requires one of them."
            fi
        fi

        if [[ ${#missing_svcs[@]} -gt 0 ]]; then
            warn "OpenRC services not yet enabled in 'default' runlevel: ${missing_svcs[*]}"
            local do_enable=false
            if $DRY_RUN || $AUTO_YES; then
                do_enable=true
            elif [[ -t 0 ]]; then
                local ans
                read -r -p "Enable these OpenRC services now (${missing_svcs[*]})? [Y/n]: " ans
                [[ -z "$ans" || "${ans,,}" == "y" || "${ans,,}" == "yes" ]] && do_enable=true
            fi

            if $do_enable; then
                local s
                for s in "${missing_svcs[@]}"; do
                    run ${priv:+$priv} rc-update add "$s" default || true
                    # Avoid starting display-manager live inside an active session
                    if [[ "$s" != "display-manager" ]]; then
                        run ${priv:+$priv} rc-service "$s" start || true
                    fi
                done
            else
                info "Enable manually later: ${priv:-doas} rc-update add <service> default"
            fi
        else
            ok "Core OpenRC services (dbus/seat/network/bt/dm) are configured."
        fi

        # Check user groups required on OpenRC/Wayland
        local user_groups
        user_groups="$(id -Gn "$USER" 2>/dev/null || true)"
        local req_groups=(wheel video render audio input plugdev)
        [[ -x /etc/init.d/seatd ]] && req_groups+=(seat)
        local missing_groups=()
        local grp
        for grp in "${req_groups[@]}"; do
            if getent group "$grp" >/dev/null 2>&1 && ! grep -qw "$grp" <<< "$user_groups"; then
                missing_groups+=("$grp")
            fi
        done
        if [[ ${#missing_groups[@]} -gt 0 ]]; then
            warn "User '$USER' is missing Wayland/OpenRC group(s): ${missing_groups[*]}"
            info "Add yourself with: ${priv:-doas} usermod -aG $(IFS=,; echo "${missing_groups[*]}") $USER (then re-login)"
        else
            ok "User '$USER' belongs to all required OpenRC/Wayland groups."
        fi

        # Check SDDM GPU groups (video, render) when sddm user exists
        if id sddm >/dev/null 2>&1; then
            local sddm_groups missing_sddm=()
            sddm_groups="$(id -Gn sddm 2>/dev/null || true)"
            for grp in video render; do
                if getent group "$grp" >/dev/null 2>&1 && ! grep -qw "$grp" <<< "$sddm_groups"; then
                    missing_sddm+=("$grp")
                fi
            done
            if [[ ${#missing_sddm[@]} -gt 0 ]]; then
                warn "User 'sddm' is missing GPU group(s): ${missing_sddm[*]}"
                info "Fix with: ${priv:-doas} usermod -aG $(IFS=,; echo "${missing_sddm[*]}") sddm"
            else
                ok "SDDM user groups (video/render) look good."
            fi
        fi

        # Optional Polkit rule for wheel group so elogind poweroff/reboot/suspend never returns "challenge"
        if [[ -x /etc/init.d/elogind && -d /etc/polkit-1 ]]; then
            local can_poweroff=""
            if command -v dbus-send >/dev/null 2>&1; then
                can_poweroff="$(dbus-send --system --print-reply --dest=org.freedesktop.login1 /org/freedesktop/login1 org.freedesktop.login1.Manager.CanPowerOff 2>/dev/null | awk -F'"' '/string/ {print $2; exit}' || true)"
            fi
            if [[ "$can_poweroff" == "yes" ]]; then
                ok "elogind power actions (CanPowerOff) are permitted."
            else
                warn "elogind CanPowerOff returned '${can_poweroff:-unknown}' — Polkit may block PowerMenu actions without a wheel rule."
                local rule_path="/etc/polkit-1/rules.d/50-elogind-power.rules"
                local do_polkit=false
                if $DRY_RUN || $AUTO_YES; then
                    do_polkit=true
                elif [[ -t 0 ]]; then
                    local ans
                    read -r -p "Install $rule_path allowing active 'wheel' users to suspend/reboot/poweroff? [Y/n]: " ans
                    [[ -z "$ans" || "${ans,,}" == "y" || "${ans,,}" == "yes" ]] && do_polkit=true
                fi
                if $do_polkit; then
                    local polkit_rule
                    polkit_rule="$(cat <<'EOF'
// Managed by Kova deps.sh — allow active local wheel users to suspend/reboot/poweroff via elogind
polkit.addRule(function(action, subject) {
    if (subject.isInGroup("wheel") && subject.local && subject.active) {
        if (action.id.indexOf("org.freedesktop.login1.power-off") === 0 ||
            action.id.indexOf("org.freedesktop.login1.reboot") === 0 ||
            action.id.indexOf("org.freedesktop.login1.suspend") === 0 ||
            action.id.indexOf("org.freedesktop.login1.hibernate") === 0) {
            return polkit.Result.YES;
        }
    }
});
EOF
)"
                    if $DRY_RUN; then
                        printf "  ${C_YELLOW}[dry-run]${C_RESET} Write Polkit rule -> %s\n" "$rule_path"
                    else
                        printf '%s\n' "$polkit_rule" | ${priv:+$priv} sh -c 'mkdir -p /etc/polkit-1/rules.d && cat > "$1" && chmod 0644 -- "$1"' _ "$rule_path"
                        ok "Installed Polkit power rule: $rule_path"
                    fi
                fi
            fi
        fi
    elif [[ "$init_sys" == "systemd" ]]; then
        info "Gentoo systemd detected — ensure NetworkManager, bluetooth, and user PipeWire units are enabled:"
        info "  ${priv:-sudo} systemctl enable --now NetworkManager bluetooth"
        info "  systemctl --user enable --now pipewire pipewire-pulse wireplumber"
    fi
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

    local gentoo_gpu_use_lines=()
    if [[ "$family" == "gentoo" ]]; then
        grep -qw "nvidia" <<< "$gpus" && gentoo_gpu_use_lines+=("x11-drivers/nvidia-drivers wayland")
        if grep -qEw "amd|intel" <<< "$gpus"; then
            gentoo_gpu_use_lines+=("media-libs/mesa vulkan vaapi wayland")
        fi
        if [[ ${#gentoo_gpu_use_lines[@]} -gt 0 ]]; then
            local gpu_use_content
            gpu_use_content="$(printf '%s\n' "${gentoo_gpu_use_lines[@]}")"
            gentoo_write_portage_config "package.use" "kova-gpu" "$gpu_use_content" "$priv"
        fi
    fi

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
                    gentoo)
                        local nv_lic="x11-drivers/nvidia-drivers NVIDIA-r2"
                        local eflags=()
                        mapfile -t eflags < <(gentoo_emerge_flags)
                        local nv_pkgs=(gui-libs/egl-wayland media-libs/vulkan-loader)
                        gentoo_repo_has_pkg "media-libs/nvidia-vaapi-driver" && nv_pkgs+=(media-libs/nvidia-vaapi-driver)

                        if $nv_loaded; then
                            ok "NVIDIA kernel driver already active; ensuring Wayland/Vulkan helpers..."
                            gentoo_write_portage_config "package.license" "kova-gpu" "$nv_lic" "$priv"
                            run ${priv:+$priv} emerge "${eflags[@]}" "${nv_pkgs[@]}" || \
                                warn "Could not emerge some NVIDIA Wayland helper packages."
                        else
                            warn "NVIDIA GPU detected on Gentoo without an active driver."
                            local do_nv=false
                            if $DRY_RUN || $AUTO_YES; then
                                do_nv=true
                            elif [[ -t 0 ]]; then
                                read -r -p "Emerge NVIDIA Wayland stack (x11-drivers/nvidia-drivers ${nv_pkgs[*]})? [y/N]: " ans
                                [[ "${ans,,}" == "y" || "${ans,,}" == "yes" ]] && do_nv=true
                            fi
                            if $do_nv; then
                                gentoo_write_portage_config "package.license" "kova-gpu" "$nv_lic" "$priv"
                                run ${priv:+$priv} emerge "${eflags[@]}" x11-drivers/nvidia-drivers "${nv_pkgs[@]}" || \
                                    warn "NVIDIA emerge reported errors; ensure kernel sources & VIDEO_CARDS=\"nvidia\" are configured."
                                info "NVIDIA tip: set VIDEO_CARDS=\"nvidia\" in /etc/portage/make.conf and add 'nvidia_drm.modeset=1' to your kernel cmdline."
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
                        run ${priv:+$priv} pacman -S --needed --noconfirm mesa vulkan-radeon || true
                        ;;
                    gentoo)
                        info "Ensuring AMD Mesa/Vulkan/VA-API packages via Portage..."
                        local vcards=""
                        vcards="$(portageq envvar VIDEO_CARDS 2>/dev/null || true)"
                        if [[ -n "$vcards" ]] && ! grep -qEw "amdgpu|radeonsi" <<< "$vcards"; then
                            warn "VIDEO_CARDS in /etc/portage/make.conf ('$vcards') does not include 'amdgpu radeonsi'."
                            warn "Add: VIDEO_CARDS=\"amdgpu radeonsi\" to /etc/portage/make.conf for hardware acceleration."
                        fi
                        local eflags=()
                        mapfile -t eflags < <(gentoo_emerge_flags)
                        run ${priv:+$priv} emerge "${eflags[@]}" media-libs/mesa media-libs/vulkan-loader || true
                        ;;
                    fedora)
                        dnf_install_safe "$priv" mesa-dri-drivers mesa-vulkan-drivers mesa-va-drivers || true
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
                    gentoo)
                        info "Ensuring Intel Mesa/Vulkan/VA-API packages via Portage..."
                        local vcards=""
                        vcards="$(portageq envvar VIDEO_CARDS 2>/dev/null || true)"
                        if [[ -n "$vcards" ]] && ! grep -qEw "intel" <<< "$vcards"; then
                            warn "VIDEO_CARDS in /etc/portage/make.conf ('$vcards') does not include 'intel'."
                            warn "Add: VIDEO_CARDS=\"intel\" to /etc/portage/make.conf for hardware acceleration."
                        fi
                        local eflags=()
                        mapfile -t eflags < <(gentoo_emerge_flags)
                        local intel_pkgs=(media-libs/mesa media-libs/vulkan-loader)
                        gentoo_repo_has_pkg "media-libs/intel-media-driver" && intel_pkgs+=(media-libs/intel-media-driver)
                        run ${priv:+$priv} emerge "${eflags[@]}" "${intel_pkgs[@]}" || true
                        ;;
                    fedora)
                        dnf_install_safe "$priv" mesa-dri-drivers mesa-vulkan-drivers intel-media-driver || true
                        ;;
                    debian)
                        run ${priv:+$priv} apt-get install -y mesa-vulkan-drivers intel-media-va-driver || true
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

    info "Detected distro family: $family (init: $(detect_init_system), WM: $WM_CHOICE, device profile: $DEVICE_TYPE)"

    case "$family" in
        arch)
            # Core compositor, Quickshell, Matugen v4, wallpaper daemon, PipeWire DSP EQ,
            # media/cava, capture/recording, clipboard, Wi-Fi/BT, terminal/shell & fonts.
            local wm_pkgs=(
                hyprland hyprlock hypridle hyprsunset hyprpicker hyprpolkitagent
                xdg-desktop-portal-hyprland xdg-desktop-portal-gtk
            )
            if [[ "$WM_CHOICE" == "niri" ]]; then
                wm_pkgs=(niri xdg-desktop-portal-gnome xdg-desktop-portal-gtk)
            fi
            local official_pkgs=(
                "${wm_pkgs[@]}"
                quickshell matugen awww
                lua python python-pillow git curl jq xdg-utils libnotify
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

            # Sync package databases before querying pacman -Si so fresh installs don't misclassify official packages as AUR
            run ${priv:+$priv} pacman -Sy --noconfirm || true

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
                    local aur_flags=(-S --needed --noconfirm)
                    [[ "$aur_helper" == "paru" ]] && aur_flags+=(--skipreview)
                    [[ "$aur_helper" == "yay" ]] && aur_flags+=(--answerdiff None --answerclean None)
                    run "$aur_helper" "${aur_flags[@]}" "${aur_fallback[@]}" || \
                        warn "Some AUR packages failed to install: ${aur_fallback[*]}"
                else
                    warn "No AUR helper (paru/yay/pikaur/trizen) found."
                    warn "Install remaining packages manually if needed: ${aur_fallback[*]}"
                fi
            fi
            install_cursor_fallback
            ;;

        debian)
            local deb_browser="firefox"
            if ! apt-cache show firefox >/dev/null 2>&1 && apt-cache show firefox-esr >/dev/null 2>&1; then
                deb_browser="firefox-esr"
            fi
            local deb_pkgs=(
                git curl jq lua5.4 python3 python3-pil xdg-utils libnotify-bin
                pipewire pipewire-pulse wireplumber playerctl cava
                grim slurp wf-recorder wl-clipboard
                network-manager bluez
                kitty "$deb_browser" nemo neovim btop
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

            local fed_wm_pkgs=(
                hyprland hyprlock hypridle hyprsunset hyprpicker hyprpolkitagent
                xdg-desktop-portal-hyprland xdg-desktop-portal-gtk
            )
            if [[ "$WM_CHOICE" == "niri" ]]; then
                fed_wm_pkgs=(niri xdg-desktop-portal-gnome xdg-desktop-portal-gtk)
            fi
            local fed_pkgs=(
                "${fed_wm_pkgs[@]}"
                quickshell matugen awww
                lua python3 python3-pillow git curl jq xdg-utils libnotify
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
            dnf_install_safe "$priv" "${fed_pkgs[@]}" || \
                warn "Some optional Fedora packages were unavailable; check verify output below."
            if ! command -v awww >/dev/null 2>&1 && ! command -v swww >/dev/null 2>&1; then
                dnf_install_safe "$priv" swww || true
            fi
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

            local suse_wm_pkgs=(hyprland hyprlock hypridle hyprsunset hyprpicker hyprpolkitagent)
            if [[ "$WM_CHOICE" == "niri" ]]; then
                suse_wm_pkgs=(niri xdg-desktop-portal-gnome)
            fi
            local suse_core_pkgs=(
                "${suse_wm_pkgs[@]}"
                awww lua54 python3 python3-Pillow git curl jq xdg-utils libnotify-tools opi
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
            if ! command -v emerge >/dev/null 2>&1; then
                err "Gentoo detected, but 'emerge' is not in PATH."
                return 1
            fi

            # Step 1: Enable GURU overlay & write Portage USE/keyword rules
            gentoo_ensure_guru_overlay "$priv"
            gentoo_configure_portage "$priv"

            local eflags=()
            mapfile -t eflags < <(gentoo_emerge_flags)

            # Step 2: Core Gentoo tree packages (avoid compiling Firefox from source; use firefox-bin if absent)
            local gentoo_wm_pkgs=(
                gui-wm/hyprland gui-apps/hyprlock gui-apps/hypridle
                gui-apps/hyprsunset gui-apps/hyprpicker gui-libs/xdg-desktop-portal-hyprland
            )
            if [[ "$WM_CHOICE" == "niri" ]]; then
                gentoo_wm_pkgs=(gui-wm/niri)
            fi
            local gentoo_base_candidates=(
                "${gentoo_wm_pkgs[@]}"
                dev-lang/lua dev-lang/python dev-python/pillow dev-vcs/git net-misc/curl app-misc/jq
                x11-misc/xdg-utils x11-libs/libnotify
                media-video/pipewire media-video/wireplumber media-sound/playerctl media-sound/cava
                gui-apps/grim gui-apps/slurp gui-apps/wf-recorder gui-apps/wl-clipboard
                net-misc/networkmanager net-wireless/bluez
                x11-terms/kitty gnome-extra/nemo app-editors/neovim sys-process/btop
                app-shells/zsh app-shells/starship app-shells/zsh-autosuggestions app-shells/zsh-syntax-highlighting
                app-misc/fastfetch sys-apps/eza app-shells/zoxide app-shells/fzf sys-apps/fd sys-apps/ripgrep
                dev-qt/qtbase dev-qt/qtdeclarative dev-qt/qtwayland dev-qt/qtimageformats x11-themes/adw-gtk3
                media-fonts/inter media-fonts/jetbrains-mono media-libs/fontconfig
            )
            # Polkit GUI agent: prefer hyprpolkitagent if an overlay provides it, else lightweight Qt6 lxqt-policykit
            if gentoo_repo_has_pkg "gui-apps/hyprpolkitagent"; then
                gentoo_base_candidates+=(gui-apps/hyprpolkitagent)
            elif $DRY_RUN || gentoo_repo_has_pkg "lxqt-base/lxqt-policykit"; then
                gentoo_base_candidates+=(lxqt-base/lxqt-policykit)
            elif gentoo_repo_has_pkg "kde-plasma/polkit-kde-agent"; then
                gentoo_base_candidates+=(kde-plasma/polkit-kde-agent)
            elif gentoo_repo_has_pkg "gnome-extra/polkit-gnome"; then
                gentoo_base_candidates+=(gnome-extra/polkit-gnome)
            fi
            if $DRY_RUN || gentoo_repo_has_pkg "gui-apps/qt6ct"; then
                gentoo_base_candidates+=(gui-apps/qt6ct)
            elif gentoo_repo_has_pkg "x11-misc/qt6ct"; then
                gentoo_base_candidates+=(x11-misc/qt6ct)
            fi
            if ! command -v firefox >/dev/null 2>&1 && ! command -v firefox-bin >/dev/null 2>&1 && ! command -v librewolf >/dev/null 2>&1 && ! command -v brave-bin >/dev/null 2>&1; then
                gentoo_base_candidates+=(www-client/firefox-bin)
            fi
            if [[ "$DEVICE_TYPE" == "laptop" ]]; then
                gentoo_base_candidates+=(app-misc/brightnessctl sys-power/power-profiles-daemon)
            fi

            # Step 3: GURU / overlay packages (isolated pass so one overlay issue never blocks base system)
            local gentoo_guru_candidates=(
                gui-apps/quickshell
                gui-apps/satty
                app-misc/cliphist
            )
            # Matugen lives in x11-misc/matugen in GURU (legacy: media-gfx/matugen)
            if $DRY_RUN || gentoo_repo_has_pkg "x11-misc/matugen"; then
                gentoo_guru_candidates+=(x11-misc/matugen)
            elif gentoo_repo_has_pkg "media-gfx/matugen"; then
                gentoo_guru_candidates+=(media-gfx/matugen)
            fi
            # Prefer awww over legacy swww if available in enabled repos
            if $DRY_RUN || gentoo_repo_has_pkg "gui-apps/awww"; then
                gentoo_guru_candidates+=(gui-apps/awww)
            elif gentoo_repo_has_pkg "gui-apps/swww"; then
                gentoo_guru_candidates+=(gui-apps/swww)
            fi

            local base_avail=()
            local base_missing=()
            local guru_avail=()
            local guru_missing=()
            local atom

            if $DRY_RUN; then
                base_avail=("${gentoo_base_candidates[@]}")
                guru_avail=("${gentoo_guru_candidates[@]}")
            else
                for atom in "${gentoo_base_candidates[@]}"; do
                    if gentoo_repo_has_pkg "$atom"; then
                        base_avail+=("$atom")
                    else
                        base_missing+=("$atom")
                    fi
                done
                for atom in "${gentoo_guru_candidates[@]}"; do
                    if gentoo_repo_has_pkg "$atom"; then
                        guru_avail+=("$atom")
                    else
                        guru_missing+=("$atom")
                    fi
                done
            fi

            # Break dev-lang/go self-dependency loop on fresh Gentoo (pulled by fzf/kitty)
            if ! command -v go >/dev/null 2>&1; then
                local go_ask=()
                [[ " ${eflags[*]} " == *" --ask"* ]] && go_ask=(--ask)
                if [[ " ${eflags[*]} " == *" --getbinpkg"* ]] || (command -v portageq >/dev/null 2>&1 && portageq envvar FEATURES 2>/dev/null | grep -qw getbinpkg); then
                    info "Bootstrapping dev-lang/go from binpkg to avoid circular dependency..."
                    run ${priv:+$priv} emerge --oneshot --noreplace --getbinpkgonly --binpkg-respect-use=n --verbose ${go_ask[@]+"${go_ask[@]}"} dev-lang/go || \
                        warn "Could not bootstrap dev-lang/go binpkg; continuing..."
                elif gentoo_repo_has_pkg "dev-lang/go-bootstrap"; then
                    info "Bootstrapping dev-lang/go via dev-lang/go-bootstrap..."
                    run ${priv:+$priv} emerge --oneshot --noreplace --verbose ${go_ask[@]+"${go_ask[@]}"} dev-lang/go-bootstrap || \
                        warn "Could not emerge dev-lang/go-bootstrap; continuing..."
                fi
            fi

            if [[ ${#base_avail[@]} -gt 0 ]]; then
                info "Pass 1/2: Emerging ${#base_avail[@]} base & Hyprland packages via Portage..."
                run ${priv:+$priv} emerge "${eflags[@]}" "${base_avail[@]}" || \
                    warn "Some base Portage packages reported errors (check USE/mask conflicts above); continuing..."
            fi

            # Prefer prebuilt dev-lang/rust-bin before Pass 2 (matugen, awww, satty) to avoid compiling Rust from source
            if [[ ${#guru_avail[@]} -gt 0 ]] && ! command -v rustc >/dev/null 2>&1; then
                if $DRY_RUN || gentoo_repo_has_pkg "dev-lang/rust-bin"; then
                    local rust_ask=()
                    [[ " ${eflags[*]} " == *" --ask"* ]] && rust_ask=(--ask)
                    info "Installing dev-lang/rust-bin before Pass 2 (matugen/awww/satty) to avoid building Rust from source..."
                    run ${priv:+$priv} emerge --oneshot --noreplace --verbose ${rust_ask[@]+"${rust_ask[@]}"} dev-lang/rust-bin || \
                        warn "Could not emerge dev-lang/rust-bin; Portage may build dev-lang/rust instead."
                fi
            fi

            if [[ ${#guru_avail[@]} -gt 0 ]]; then
                info "Pass 2/2: Emerging ${#guru_avail[@]} GURU/overlay packages (Quickshell, Matugen, wallpaper & tools)..."
                run ${priv:+$priv} emerge "${eflags[@]}" "${guru_avail[@]}" || \
                    warn "Some GURU packages failed to emerge: ${guru_avail[*]}"
            fi

            # Optional GUI monitor configurator (isolated because GURU PYTHON_TARGETS often lag behind Gentoo's Python)
            if $DRY_RUN || gentoo_repo_has_pkg "gui-apps/nwg-displays"; then
                info "Optional: Trying gui-apps/nwg-displays (skipped gracefully if PYTHON_TARGETS mismatch)..."
                run ${priv:+$priv} emerge "${eflags[@]}" gui-apps/nwg-displays || \
                    warn "Skipping optional gui-apps/nwg-displays (likely PYTHON_TARGETS mismatch in GURU); Hyprland monitors still work fine."
            fi

            if [[ ${#base_missing[@]} -gt 0 || ${#guru_missing[@]} -gt 0 ]]; then
                warn "Unavailable ebuilds in your synced repos (install manually or via cargo): ${base_missing[*]} ${guru_missing[*]}"
            fi

            # Optional Cargo fallback hint for Matugen v4 if not emerged
            if ! $DRY_RUN && ! command -v matugen >/dev/null 2>&1; then
                if command -v cargo >/dev/null 2>&1; then
                    warn "matugen not found after emerge — you can install v4+ directly with: cargo install matugen"
                fi
            fi

            # media-fonts/jetbrains-mono does not include Nerd Font glyphs; install patched font + Vimix cursors
            install_nerd_font_fallback
            install_cursor_fallback
            install_spotify_fallback
            gentoo_check_services_and_groups "$priv"
            ;;

        void)
            local void_pkgs=(
                git curl jq lua54 python3 python3-Pillow xdg-utils libnotify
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

    # 1. Core compositor: Hyprland (>= 0.57 Lua) or Niri
    if [[ "$WM_CHOICE" == "niri" ]]; then
        if command -v niri >/dev/null 2>&1; then
            local niri_ver
            niri_ver="$(niri --version 2>/dev/null | head -n1 || echo "niri")"
            ok "Niri found ($niri_ver)"
        else
            err "Niri is NOT installed (selected --wm niri)"
            missing=1
        fi
    elif command -v Hyprland >/dev/null 2>&1 || command -v hyprland >/dev/null 2>&1; then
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
                err "Upgrade Hyprland before logging in (e.g., Arch extra, Gentoo ~arch, Fedora lionheartp/Hyprland COPR, or NixOS unstable)."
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
        warn "PipeWire / WirePlumber CLI tools (pipewire, wpctl, pw-cli, pw-dump) incomplete (on Gentoo, ensure USE='sound-server extra' on media-video/pipewire)"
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
    check_optional_bin "Wallpaper daemon"   "install awww or swww for animated & per-monitor wallpapers" awww swww
    check_optional_bin "Live video engine"  "mpvpaper for hardware-accelerated video & Workshop live wallpapers (optional)" mpvpaper
    check_optional_bin "Video frame sync"   "ffmpeg for live wallpaper Matugen/SDDM frame extraction (optional)" ffmpeg
    check_optional_bin "Lua"                "embedded in Hyprland 0.57+, optional in PATH" lua lua5.4 luajit
    check_optional_bin "Media controls"     "Kova Hub MPRIS playback & lyrics" playerctl
    check_optional_bin "Audio visualizer"   "16-bar live spectrum in Kova Hub" cava
    check_optional_bin "Screenshots"        "Capture Studio region/window/full shots" grim
    check_optional_bin "Region selector"    "Capture Studio region & recording selection" slurp
    check_optional_bin "Shot annotator"     "Capture Studio image annotation editor" satty
    check_optional_bin "Screen recorder"    "Capture Studio screen/region video recording" wf-recorder wl-screenrec
    check_optional_bin "Color picker"       "Capture Studio HEX color picker" hyprpicker
    check_optional_bin "OCR text capture"   "tesseract for Capture Studio region OCR (optional)" tesseract
    check_optional_bin "QR / Barcode scan"  "zbarimg for Capture Studio QR decoding (optional)" zbarimg
    check_optional_bin "Desktop brightness" "Display panel DDC/CI monitor brightness (optional)" ddcutil
    check_optional_bin "Clipboard daemon"   "Control Center clipboard history" cliphist
    check_optional_bin "Wayland clipboard"  "wl-copy / wl-paste for copy actions" wl-copy
    check_optional_bin "Notifications CLI"  "notify-send for system helper alerts" notify-send
    check_optional_bin "Wi-Fi manager"      "Control Center & Settings Wi-Fi panel" nmcli
    check_optional_bin "Bluetooth manager"  "Control Center & Settings Bluetooth panel" bluetoothctl
    check_optional_bin "Peripheral power"   "wireless mouse/keyboard/headset battery monitor (optional)" upower
    check_optional_bin "Disks Studio"       "removable drive mount/unmount/eject (optional)" udisksctl
    check_optional_bin "Night light"        "warm color temperature filter" hyprsunset
    check_optional_bin "Idle daemon"        "automatic lock & DPMS sleep" hypridle
    check_optional_bin "File finder"        "Command Palette '~' instant file search" fd fdfind
    check_optional_bin "Terminal"           "default Kova terminal" kitty
    check_optional_bin "File manager"       "default GUI file manager (SUPER + E)" nemo nautilus dolphin thunar
    check_optional_bin "Music player"       "Spotify client (optional)" spotify spotify-launcher
    check_optional_bin "Spicetify"          "dynamic Spotify Material You theming (optional)" spicetify
    check_optional_bin "Shell prompt"       "Zsh + Starship pill prompt" starship

    if command -v python3 >/dev/null 2>&1; then
        if python3 -c "import PIL" >/dev/null 2>&1; then
            ok "Python Pillow (PIL) found (Depth Clock wallpaper masks ready)"
        else
            warn "Python Pillow (PIL) not found — Depth Clock foreground cutouts disabled (install python3-pillow / dev-python/pillow)"
        fi
    fi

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

    # 8. Gentoo-specific runtime sanity checks (OpenRC / PipeWire launcher / Bluetooth SPA / Polkit agent)
    if [[ "$(detect_distro_family)" == "gentoo" ]]; then
        local init_sys
        init_sys="$(detect_init_system)"
        if [[ "$init_sys" == "openrc" ]]; then
            check_optional_bin "Gentoo PipeWire launcher" "recommended on OpenRC to autostart PipeWire + WirePlumber" gentoo-pipewire-launcher
            if [[ ! -x /etc/init.d/elogind && ! -x /etc/init.d/seatd ]]; then
                warn "Neither elogind nor seatd init script found (required for Wayland sessions on OpenRC)"
            fi
        fi
        if command -v bluetoothctl >/dev/null 2>&1; then
            if [[ -d /usr/lib64/spa-0.2/bluez5 || -d /usr/lib/spa-0.2/bluez5 ]]; then
                ok "PipeWire Bluetooth (bluez5 SPA plugin) found"
            else
                warn "PipeWire bluez5 SPA plugin missing (enable USE='bluetooth' on media-video/pipewire and rebuild)"
            fi
        fi
        if [[ -x /usr/libexec/hyprpolkitagent || -x /usr/lib/hyprpolkitagent || -x /usr/bin/lxqt-policykit-agent || -x /usr/libexec/lxqt-policykit-agent || -x /usr/libexec/polkit-kde-authentication-agent-1 || -x /usr/lib/polkit-kde-authentication-agent-1 || -x /usr/libexec/polkit-gnome-authentication-agent-1 || -x /usr/lib/polkit-gnome/polkit-gnome-authentication-agent-1 ]]; then
            ok "Polkit GUI authentication agent found"
        else
            warn "No Polkit GUI agent found (install lxqt-base/lxqt-policykit or kde-plasma/polkit-kde-agent)"
        fi
    fi

    # 9. Fonts & cursor theme check (Inter + JetBrainsMono Nerd Font + Vimix-cursors)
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
