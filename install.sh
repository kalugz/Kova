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
DEVICE_TYPE=""
BACKUP_CREATED=false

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
  --desktop      Pass Desktop PC profile to deps.sh
  --laptop       Pass Laptop profile to deps.sh
  -h, --help     Show this help message
EOF
}

while [[ $# -gt 0 ]]; do
    case "$1" in
        --dry-run)             DRY_RUN=true; shift ;;
        --skip-deps|--configs-only) SKIP_DEPS=true; shift ;;
        --desktop|--pc)        DEVICE_TYPE="desktop"; shift ;;
        --laptop)              DEVICE_TYPE="laptop"; shift ;;
        -h|--help)             usage; exit 0 ;;
        *)                     err "Unknown option: $1"; usage; exit 1 ;;
    esac
done

if [[ "$EUID" -eq 0 ]]; then
    err "Do not run this script as root or with sudo/doas. Run it as your normal user."
    exit 1
fi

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

    # Note if dunst is active (Quickshell provides org.freedesktop.Notifications)
    if command -v systemctl >/dev/null 2>&1 && systemctl --user is-active --quiet dunst.service 2>/dev/null; then
        warn "dunst.service is active and may conflict with Quickshell notifications."
        warn "Disable it with: systemctl --user disable --now dunst.service && systemctl --user mask dunst.service"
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

main() {
    $DRY_RUN && warn "DRY-RUN mode active - no files will be modified."

    if ! $SKIP_DEPS; then
        if [[ -x "$REPO_DIR/deps.sh" ]]; then
            info "Running dependency manager..."
            local deps_args=()
            $DRY_RUN && deps_args+=(--dry-run)
            [[ -n "$DEVICE_TYPE" ]] && deps_args+=("--$DEVICE_TYPE")
            "$REPO_DIR/deps.sh" "${deps_args[@]}" || warn "Dependency check reported issues; continuing with config setup."
        else
            warn "deps.sh is missing or not executable at $REPO_DIR/deps.sh (skipping)."
        fi
    fi

    link_configs
    patch_hyprland
    finalize_environment
    save_state

    ok "Kova installation complete. Run 'hyprctl reload' or log back in."
}

main
