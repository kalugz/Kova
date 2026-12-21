#!/usr/bin/env bash
set -euo pipefail

# Kova Symlink Installer with Timestamped Backups & Idempotent State Tracking

# --- Configuration ---
REPO_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
REPO_DIR_CANON="$(readlink -f "$REPO_DIR")"
CONFIG_DIR="${XDG_CONFIG_HOME:-$HOME/.config}"
BIN_DIR="$HOME/.local/bin"
STATE_DIR="${XDG_DATA_HOME:-$HOME/.local/share}/kova"
STATE_FILE="$STATE_DIR/install.state"
BACKUP_ROOT="$STATE_DIR/backups"
TIMESTAMP="$(date +%Y%m%d_%H%M%S)"
BACKUP_DIR="$BACKUP_ROOT/backup-$TIMESTAMP"

HYPR_CONF="$CONFIG_DIR/hypr/hyprland.conf"
HYPR_MARKER="# kova-managed"
HYPR_SOURCE_LINE="source = $CONFIG_DIR/hypr/kova.conf $HYPR_MARKER"

# Format: "repo_relative_path|target_path"
# Matches the exact Kova repository layout
LINKS=(
    "config/hypr|$CONFIG_DIR/hypr"
    "config/quickshell|$CONFIG_DIR/quickshell"
    "config/matugen|$CONFIG_DIR/matugen"
    "config/kitty|$CONFIG_DIR/kitty"
    "config/nvim|$CONFIG_DIR/nvim"
    "config/fastfetch|$CONFIG_DIR/fastfetch"
    "config/btop|$CONFIG_DIR/btop"
    "config/qt6ct|$CONFIG_DIR/qt6ct"
    "config/gtk-3.0|$CONFIG_DIR/gtk-3.0"
    "config/gtk-4.0|$CONFIG_DIR/gtk-4.0"
    "config/starship.toml|$CONFIG_DIR/starship.toml"
    "zshrc|$HOME/.zshrc"
    "local/bin/rice-theme|$BIN_DIR/rice-theme"
    "local/bin/qs-capture|$BIN_DIR/qs-capture"
    "local/bin/qs-display|$BIN_DIR/qs-display"
    "local/bin/qs-cliphist|$BIN_DIR/qs-cliphist"
    "local/bin/qs-eq|$BIN_DIR/qs-eq"
    "local/bin/qs-hypr-sync|$BIN_DIR/qs-hypr-sync"
    "local/bin/qs-lyrics|$BIN_DIR/qs-lyrics"
    "local/bin/qs-netbt|$BIN_DIR/qs-netbt"
    "local/bin/qs-record|$BIN_DIR/qs-record"
    "local/bin/qs-sysmon|$BIN_DIR/qs-sysmon"
    "local/bin/qs-theme|$BIN_DIR/qs-theme"
    "local/bin/qs-updates|$BIN_DIR/qs-updates"
    "local/bin/qs-wallhaven|$BIN_DIR/qs-wallhaven"
    "local/bin/kova-ctl|$BIN_DIR/kova-ctl"
    "local/bin/kova-update|$BIN_DIR/kova-update"
    "local/bin/vitrum-ctl|$BIN_DIR/vitrum-ctl"
    "local/bin/vitrum-update|$BIN_DIR/vitrum-update"
)

DRY_RUN=false
SKIP_DEPS=false
SKIP_CHSH=false
AUTO_YES=false
DEVICE_TYPE=""
GPU_MODE=""
BACKUP_CREATED=false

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

Install Kova shell using symlinks with automatic timestamped config backups.

Options:
  --skip-deps    Skip running deps.sh (symlink configs and scripts only)
  --dry-run      Preview all actions without modifying any files
  -y, --yes      Non-interactive mode (accept prompts automatically)
  --desktop      Pass Desktop PC profile to deps.sh
  --laptop       Pass Laptop profile to deps.sh
  --gpu <mode>   Pass GPU driver mode to deps.sh (auto|nvidia|amd|intel|none)
  --skip-gpu     Skip automatic GPU driver detection/installation in deps.sh
  --no-chsh      Skip prompting to change default login shell to Zsh
  -h, --help     Show this help message
EOF
}

while [[ $# -gt 0 ]]; do
    case "$1" in
        --dry-run)             DRY_RUN=true; shift ;;
        --skip-deps|--configs-only) SKIP_DEPS=true; shift ;;
        -y|--yes)              AUTO_YES=true; shift ;;
        --desktop|--pc)        DEVICE_TYPE="desktop"; shift ;;
        --laptop)              DEVICE_TYPE="laptop"; shift ;;
        --skip-gpu)            GPU_MODE="none"; shift ;;
        --gpu)
            if [[ $# -lt 2 ]]; then
                err "--gpu requires an argument: auto, nvidia, amd, intel, or none"
                exit 1
            fi
            GPU_MODE="${2,,}"
            shift 2
            ;;
        --no-chsh)             SKIP_CHSH=true; shift ;;
        -h|--help)             usage; exit 0 ;;
        *)                     err "Unknown option: $1"; usage; exit 1 ;;
    esac
done

if [[ "$EUID" -eq 0 ]]; then
    err "Do not run this script as root or with sudo/doas. Run it as your normal user."
    exit 1
fi

detect_pretty_os() {
    if [[ -r /etc/os-release ]]; then
        # shellcheck disable=SC1091
        source /etc/os-release
        echo "${PRETTY_NAME:-${NAME:-Linux}}"
    else
        echo "Linux"
    fi
}

detect_summary_profile() {
    if [[ -n "$DEVICE_TYPE" ]]; then
        echo "$DEVICE_TYPE"
    elif compgen -G "/sys/class/power_supply/BAT*" >/dev/null 2>&1; then
        echo "laptop (auto)"
    else
        echo "desktop (auto)"
    fi
}

detect_summary_gpu() {
    if [[ -n "$GPU_MODE" ]]; then
        echo "$GPU_MODE"
        return
    fi
    local found=()
    if compgen -G "/sys/class/drm/card*/device/vendor" >/dev/null 2>&1; then
        local vendors
        vendors="$(cat /sys/class/drm/card*/device/vendor 2>/dev/null | tr '[:upper:]' '[:lower:]' || true)"
        grep -q "0x10de" <<< "$vendors" && found+=("nvidia")
        grep -q "0x1002" <<< "$vendors" && found+=("amd")
        grep -q "0x8086" <<< "$vendors" && found+=("intel")
    fi
    if [[ ${#found[@]} -gt 0 ]]; then
        echo "${found[*]} (auto)"
    else
        echo "auto"
    fi
}

print_banner_and_confirm() {
    local os_name profile_name gpu_name mode_label
    os_name="$(detect_pretty_os)"
    profile_name="$(detect_summary_profile)"
    gpu_name="$(detect_summary_gpu)"

    if $DRY_RUN; then
        mode_label="Dry-run preview (no files will be modified)"
    elif $SKIP_DEPS; then
        mode_label="Symlink configs & scripts only (--skip-deps)"
    else
        mode_label="Dependencies + Symlinked configs & scripts"
    fi

    printf "\n"
    printf "${C_CYAN}  ╔══════════════════════════════════════════════════════════╗${C_RESET}\n"
    printf "${C_CYAN}  ║${C_RESET}  ${C_BOLD}KOVA${C_RESET} ${C_DIM}v4.0 — Material 3 Expressive Shell Installer${C_RESET}       ${C_CYAN}║${C_RESET}\n"
    printf "${C_CYAN}  ╚══════════════════════════════════════════════════════════╝${C_RESET}\n"
    printf "  ${C_DIM}OS      :${C_RESET} %s\n" "$os_name"
    printf "  ${C_DIM}Profile :${C_RESET} %s\n" "$profile_name"
    printf "  ${C_DIM}GPU     :${C_RESET} %s\n" "$gpu_name"
    printf "  ${C_DIM}Repo    :${C_RESET} %s\n" "$REPO_DIR_CANON"
    printf "  ${C_DIM}Backups :${C_RESET} %s\n" "$BACKUP_DIR"
    printf "  ${C_DIM}Mode    :${C_RESET} %s\n\n" "$mode_label"

    if ! $DRY_RUN && ! $AUTO_YES && [[ -t 0 ]]; then
        local ans
        read -r -p "Proceed with Kova installation? [Y/n]: " ans
        if [[ -n "$ans" && "${ans,,}" != "y" && "${ans,,}" != "yes" ]]; then
            warn "Installation cancelled by user."
            exit 0
        fi
        printf "\n"
    fi
}

run() {
    if $DRY_RUN; then
        printf "  ${C_YELLOW}[dry-run]${C_RESET} %s\n" "$*"
    else
        "$@"
    fi
}

backup_existing() {
    local target="$1"
    local backup_target

    if [[ "$target" == "$CONFIG_DIR/"* ]]; then
        backup_target="$BACKUP_DIR/config/${target#"$CONFIG_DIR/"}"
    elif [[ "$target" == "$HOME/"* ]]; then
        backup_target="$BACKUP_DIR/home/${target#"$HOME/"}"
    else
        backup_target="$BACKUP_DIR/other/${target#/}"
    fi

    if ! $BACKUP_CREATED; then
        run mkdir -p "$BACKUP_DIR"
        BACKUP_CREATED=true
    fi

    run mkdir -p "$(dirname "$backup_target")"
    run mv "$target" "$backup_target"
    warn "Backed up existing path: $target -> $backup_target"
}

link_configs() {
    info "Linking Kova configuration files and helper scripts..."

    local entry rel_src dst src current_target expected_target
    for entry in "${LINKS[@]}"; do
        IFS='|' read -r rel_src dst <<< "$entry"
        src="$REPO_DIR/$rel_src"

        if [[ ! -e "$src" ]]; then
            err "Missing source path in repository: $src (skipping)"
            continue
        fi

        expected_target="$(readlink -f "$src")"
        if [[ -L "$dst" ]]; then
            current_target="$(readlink -f "$dst" || true)"
            if [[ "$current_target" == "$expected_target" ]]; then
                ok "Already linked: $dst"
                continue
            fi
        fi

        if [[ -e "$dst" || -L "$dst" ]]; then
            backup_existing "$dst"
        fi

        run mkdir -p "$(dirname "$dst")"
        run ln -sfn "$src" "$dst"
        ok "Linked: $dst -> $src"
    done
}

patch_hyprland() {
    local hypr_dir="$CONFIG_DIR/hypr"
    local repo_hypr="$REPO_DIR_CANON/config/hypr"

    # Kova uses Hyprland 0.57+ native Lua (config/hypr/hyprland.lua).
    # When ~/.config/hypr is symlinked directly to the Kova repo, do not create
    # a conflicting hyprland.conf inside the repository.
    if [[ -L "$hypr_dir" && "$(readlink -f "$hypr_dir" || true)" == "$repo_hypr" ]]; then
        ok "Hyprland Lua config linked directly ($hypr_dir/hyprland.lua)."
        return
    fi

    if $DRY_RUN && [[ -f "$REPO_DIR/config/hypr/hyprland.lua" ]]; then
        ok "Hyprland Lua config will be linked directly ($hypr_dir/hyprland.lua)."
        return
    fi

    # Fallback: if a user keeps a custom non-symlinked hypr directory with kova.conf,
    # manage a single idempotent source line in hyprland.conf.
    if [[ ! -f "$CONFIG_DIR/hypr/kova.conf" ]]; then
        info "Skipping hyprland.conf source patch (using Hyprland Lua entry point)."
        return
    fi

    info "Checking $HYPR_CONF..."
    if [[ ! -f "$HYPR_CONF" ]]; then
        warn "$HYPR_CONF not found - creating a new file."
        run mkdir -p "$(dirname "$HYPR_CONF")"
        run touch "$HYPR_CONF"
    fi

    if [[ -f "$HYPR_CONF" ]] && grep -Fq "$HYPR_MARKER" "$HYPR_CONF"; then
        ok "Kova source line already exists in hyprland.conf."
        return
    fi

    if $DRY_RUN; then
        printf "  ${C_YELLOW}[dry-run]${C_RESET} Append to %s: %s\n" "$HYPR_CONF" "$HYPR_SOURCE_LINE"
    else
        printf '\n%s\n' "$HYPR_SOURCE_LINE" >> "$HYPR_CONF"
    fi
    ok "Added Kova source line to hyprland.conf."
}

finalize_environment() {
    info "Preparing runtime directories and script permissions..."

    run mkdir -p \
        "$HOME/Pictures/Wallpapers" \
        "$HOME/Videos/Recordings" \
        "$BIN_DIR" \
        "$REPO_DIR/config/matugen/generated" \
        "$REPO_DIR/config/btop/themes" \
        "$REPO_DIR/config/qt6ct/colors"

    run chmod +x "$REPO_DIR/local/bin/"*

    # Adapt default repository template paths when installing for another username
    if [[ "$HOME" != "/home/kalugz" ]]; then
        info "Adapting absolute template paths for user $USER ($HOME)..."
        local path_files=(
            "$REPO_DIR/config/matugen/config.toml"
            "$REPO_DIR/config/btop/btop.conf"
            "$REPO_DIR/config/qt6ct/qt6ct.conf"
        )
        local pf
        for pf in "${path_files[@]}"; do
            if [[ -f "$pf" ]] && grep -q "/home/kalugz" "$pf"; then
                run sed -i "s|/home/kalugz|$HOME|g" "$pf"
            fi
        done
    fi

    # Provide 'fd' shim on distros shipping 'fdfind' (Debian/Ubuntu/Fedora)
    if ! command -v fd >/dev/null 2>&1 && command -v fdfind >/dev/null 2>&1; then
        run ln -sfn "$(command -v fdfind)" "$BIN_DIR/fd"
        ok "Linked $BIN_DIR/fd -> $(command -v fdfind)"
    fi

    # Detect and optionally disable conflicting notification daemons or third-party bars
    handle_conflicting_daemons
}

handle_conflicting_daemons() {
    local notif_daemons=(dunst mako swaync)
    local bar_daemons=(waybar hyprpanel eww)
    local active_svcs=()
    local active_procs=()
    local d

    for d in "${notif_daemons[@]}" "${bar_daemons[@]}"; do
        if command -v systemctl >/dev/null 2>&1 && systemctl --user is-active --quiet "${d}.service" 2>/dev/null; then
            active_svcs+=("${d}.service")
        elif command -v pgrep >/dev/null 2>&1 && pgrep -x "$d" >/dev/null 2>&1; then
            active_procs+=("$d")
        fi
    done

    if [[ ${#active_svcs[@]} -eq 0 && ${#active_procs[@]} -eq 0 ]]; then
        return 0
    fi

    warn "Detected conflicting bar / notification daemon(s): ${active_svcs[*]} ${active_procs[*]}"
    warn "Kova includes its own native bar and org.freedesktop.Notifications daemon via Quickshell."

    local disable_it=false
    if $DRY_RUN || $AUTO_YES; then
        disable_it=true
    elif [[ -t 0 ]]; then
        local ans
        read -r -p "Disable conflicting daemon(s) now? [Y/n]: " ans
        if [[ -z "$ans" || "${ans,,}" == "y" || "${ans,,}" == "yes" ]]; then
            disable_it=true
        fi
    fi

    if $disable_it; then
        local svc proc
        for svc in "${active_svcs[@]}"; do
            run systemctl --user disable --now "$svc" || true
            # Mask notification services so D-Bus activation does not respawn them over Quickshell
            case "$svc" in
                dunst.service|mako.service|swaync.service)
                    run systemctl --user mask "$svc" || true
                    ;;
            esac
            ok "Disabled conflicting user service: $svc"
        done
        for proc in "${active_procs[@]}"; do
            run pkill -x "$proc" || true
            ok "Stopped conflicting process: $proc"
        done
    else
        info "Left existing daemons running; disable them manually if notifications or bars overlap."
    fi
}

save_state() {
    local prev_backup=""
    if [[ -f "$STATE_FILE" ]]; then
        # shellcheck disable=SC1090
        source "$STATE_FILE"
        prev_backup="${LAST_BACKUP:-}"
    fi

    local final_backup="$prev_backup"
    if $BACKUP_CREATED; then
        final_backup="$BACKUP_DIR"
    fi

    if $DRY_RUN; then
        printf "  ${C_YELLOW}[dry-run]${C_RESET} Save install state to %s (REPO_DIR=%s)\n" "$STATE_FILE" "$REPO_DIR_CANON"
        return
    fi

    mkdir -p "$STATE_DIR"
    {
        printf 'REPO_DIR=%q\n' "$REPO_DIR_CANON"
        printf 'LAST_BACKUP=%q\n' "$final_backup"
    } > "$STATE_FILE"
    ok "Saved install state to $STATE_FILE"
}

offer_zsh_shell() {
    $SKIP_CHSH && return 0

    local zsh_bin
    zsh_bin="$(command -v zsh 2>/dev/null || true)"
    [[ -z "$zsh_bin" ]] && return 0

    local current_shell=""
    if command -v getent >/dev/null 2>&1; then
        current_shell="$(getent passwd "$USER" 2>/dev/null | cut -d: -f7 || true)"
    fi
    [[ -z "$current_shell" ]] && current_shell="${SHELL:-}"

    if [[ "$(basename "$current_shell")" == "zsh" ]]; then
        ok "Default login shell is already Zsh ($current_shell)."
        return 0
    fi

    if $DRY_RUN; then
        printf "  ${C_YELLOW}[dry-run]${C_RESET} Prompt to set Zsh as default login shell: chsh -s %s\n" "$zsh_bin"
        return 0
    fi

    if $AUTO_YES; then
        if chsh -s "$zsh_bin" </dev/null 2>/dev/null; then
            ok "Default login shell changed to $zsh_bin (log out and back in to apply)."
        else
            info "Tip: switch your default shell to Zsh with: chsh -s $zsh_bin"
        fi
    elif [[ -t 0 ]]; then
        read -r -p "Set Zsh ($zsh_bin) as your default login shell? [y/N]: " ans
        if [[ "${ans,,}" == "y" || "${ans,,}" == "yes" ]]; then
            if chsh -s "$zsh_bin"; then
                ok "Default login shell changed to $zsh_bin (log out and back in to apply)."
            else
                warn "Could not run chsh automatically. Run manually: chsh -s $zsh_bin"
            fi
        fi
    else
        info "Tip: switch your default shell to Zsh with: chsh -s $zsh_bin (then log out and back in)."
    fi
}

print_quickstart() {
    printf "\n"
    printf "${C_GREEN}  ╔══════════════════════════════════════════════════════════╗${C_RESET}\n"
    printf "${C_GREEN}  ║${C_RESET}  ${C_BOLD}Kova installation complete!${C_RESET}                             ${C_GREEN}║${C_RESET}\n"
    printf "${C_GREEN}  ╚══════════════════════════════════════════════════════════╝${C_RESET}\n"
    printf "  ${C_BOLD}Next step:${C_RESET} Log out and select Hyprland (or run ${C_CYAN}hyprctl reload${C_RESET})\n\n"
    printf "  ${C_BOLD}Essential Shortcuts:${C_RESET}\n"
    printf "    ${C_CYAN}%-15s${C_RESET} Control Center, Wi-Fi/BT & 10-Band PipeWire EQ\n" "SUPER + Space"
    printf "    ${C_CYAN}%-15s${C_RESET} Kova Studio (Appearance, Blur Presets, Bar & Layout)\n" "SUPER + ,"
    printf "    ${C_CYAN}%-15s${C_RESET} Searchable Keybinds Cheat Sheet\n" "SUPER + /"
    printf "    ${C_CYAN}%-15s${C_RESET} Power & Session Menu (Lock / Sleep / Logout / Reboot)\n\n" "SUPER + Esc"
    printf "  ${C_BOLD}CLI Helpers:${C_RESET} ${C_CYAN}kova-update${C_RESET} (safe updates) · ${C_CYAN}kova-ctl --doctor${C_RESET} (diagnostics)\n"
    printf "  ${C_BOLD}Uninstall  :${C_RESET} ${C_CYAN}%s/uninstall.sh${C_RESET} (restores backed-up configs)\n\n" "$REPO_DIR_CANON"
}

main() {
    print_banner_and_confirm
    $DRY_RUN && warn "DRY-RUN mode active - no files will be modified."

    if ! $SKIP_DEPS; then
        if [[ -x "$REPO_DIR/deps.sh" ]]; then
            info "Running dependency manager..."
            local deps_args=()
            $DRY_RUN && deps_args+=(--dry-run)
            $AUTO_YES && deps_args+=(--yes)
            [[ -n "$DEVICE_TYPE" ]] && deps_args+=("--$DEVICE_TYPE")
            [[ -n "$GPU_MODE" ]] && deps_args+=(--gpu "$GPU_MODE")
            KOVA_FROM_INSTALLER=1 "$REPO_DIR/deps.sh" "${deps_args[@]}" || warn "Dependency check reported issues; continuing with config setup."
        else
            warn "deps.sh is missing or not executable at $REPO_DIR/deps.sh (skipping)."
        fi
    fi

    link_configs
    patch_hyprland
    finalize_environment
    save_state
    offer_zsh_shell
    print_quickstart
}

main
