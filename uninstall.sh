#!/usr/bin/env bash
set -euo pipefail

# Kova Uninstaller: safely removes Kova symlinks, cleans hyprland.conf markers,
# and optionally restores the most recent pre-install backup.

# --- Configuration ---
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
CONFIG_DIR="${XDG_CONFIG_HOME:-$HOME/.config}"
BIN_DIR="$HOME/.local/bin"
STATE_DIR="${XDG_DATA_HOME:-$HOME/.local/share}/kova"
LEGACY_STATE_FILE="${XDG_DATA_HOME:-$HOME/.local/share}/vitrum/install.state"
STATE_FILE="$STATE_DIR/install.state"

HYPR_CONF="$CONFIG_DIR/hypr/hyprland.conf"
HYPR_MARKER="# kova-managed"
LEGACY_HYPR_MARKER="# vitrum-managed"

# Must match destination paths in install.sh
TARGETS=(
    "$CONFIG_DIR/hypr"
    "$CONFIG_DIR/quickshell"
    "$CONFIG_DIR/matugen"
    "$CONFIG_DIR/kitty"
    "$CONFIG_DIR/nvim"
    "$CONFIG_DIR/fastfetch"
    "$CONFIG_DIR/btop"
    "$CONFIG_DIR/qt6ct"
    "$CONFIG_DIR/gtk-3.0"
    "$CONFIG_DIR/gtk-4.0"
    "$CONFIG_DIR/starship.toml"
    "$HOME/.zshrc"
    "$BIN_DIR/kova_common.py"
    "$BIN_DIR/rice-theme"
    "$BIN_DIR/qs-capture"
    "$BIN_DIR/qs-depth"
    "$BIN_DIR/qs-livewall"
    "$BIN_DIR/qs-shader"
    "$BIN_DIR/qs-scratchpad"
    "$BIN_DIR/qs-cursor-tint"
    "$BIN_DIR/qs-disks"
    "$HOME/.local/share/applications/kova-disks.desktop"
    "$BIN_DIR/qs-display"
    "$BIN_DIR/qs-cliphist"
    "$BIN_DIR/qs-eq"
    "$BIN_DIR/qs-fastfetch"
    "$BIN_DIR/qs-hypr-sync"
    "$BIN_DIR/qs-lyrics"
    "$BIN_DIR/qs-netbt"
    "$BIN_DIR/qs-record"
    "$BIN_DIR/qs-sysmon"
    "$BIN_DIR/qs-theme"
    "$BIN_DIR/qs-updates"
    "$BIN_DIR/qs-wallhaven"
    "$BIN_DIR/kova-ctl"
    "$BIN_DIR/kova-sddm"
    "$BIN_DIR/kova-update"
    "$BIN_DIR/vitrum-ctl"
    "$BIN_DIR/vitrum-update"
)

DRY_RUN=false
AUTO_RESTORE=false
NO_RESTORE=false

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

Remove Kova symlinks, clean hyprland.conf markers, and optionally restore previous configs.

Options:
  --restore      Automatically restore the last backup without prompting
  --no-restore   Skip backup restoration without prompting
  --dry-run      Preview all actions without modifying any files
  -h, --help     Show this help message
EOF
}

while [[ $# -gt 0 ]]; do
    case "$1" in
        --dry-run)    DRY_RUN=true; shift ;;
        --restore)    AUTO_RESTORE=true; shift ;;
        --no-restore) NO_RESTORE=true; shift ;;
        -h|--help)    usage; exit 0 ;;
        *)            err "Unknown option: $1"; usage; exit 1 ;;
    esac
done

if $AUTO_RESTORE && $NO_RESTORE; then
    err "Cannot combine --restore and --no-restore."
    exit 1
fi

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

REPO_DIR="$(readlink -f "$SCRIPT_DIR")"
LAST_BACKUP=""
if [[ -f "$STATE_FILE" ]]; then
    # shellcheck disable=SC1090
    source "$STATE_FILE"
    [[ -n "${REPO_DIR:-}" ]] && REPO_DIR="$(readlink -f "$REPO_DIR" || echo "$REPO_DIR")"
elif [[ -f "$LEGACY_STATE_FILE" ]]; then
    # shellcheck disable=SC1090
    source "$LEGACY_STATE_FILE"
    [[ -n "${REPO_DIR:-}" ]] && REPO_DIR="$(readlink -f "$REPO_DIR" || echo "$REPO_DIR")"
fi

remove_symlinks() {
    info "Removing Kova symlinks (repo: $REPO_DIR)..."

    local dst resolved
    for dst in "${TARGETS[@]}"; do
        if [[ -L "$dst" ]]; then
            resolved="$(readlink -m "$dst" || true)"
            if [[ "$resolved" == "$REPO_DIR/"* || "$resolved" == "$REPO_DIR" ]]; then
                run rm "$dst"
                ok "Removed symlink: $dst"
            else
                warn "Skipping $dst - symlink points outside Kova ($resolved)."
            fi
        elif [[ -e "$dst" ]]; then
            warn "Skipping $dst - not a symlink (leaving user files intact)."
        fi
    done
}

unpatch_hyprland() {
    # Never modify files inside the repository itself
    if [[ ! -f "$HYPR_CONF" || -L "$HYPR_CONF" ]]; then
        return
    fi

    local resolved_conf
    resolved_conf="$(readlink -m "$HYPR_CONF" || true)"
    if [[ "$resolved_conf" == "$REPO_DIR/"* ]]; then
        return
    fi

    if ! grep -Fq "$HYPR_MARKER" "$HYPR_CONF" && ! grep -Fq "$LEGACY_HYPR_MARKER" "$HYPR_CONF"; then
        info "No Kova marker found in $HYPR_CONF."
        return
    fi

    info "Cleaning $HYPR_CONF..."
    if $DRY_RUN; then
        printf "  ${C_YELLOW}[dry-run]${C_RESET} Remove lines containing '%s' / '%s' from %s\n" "$HYPR_MARKER" "$LEGACY_HYPR_MARKER" "$HYPR_CONF"
    else
        local tmp_file
        tmp_file="$(mktemp)"
        grep -Fv -e "$HYPR_MARKER" -e "$LEGACY_HYPR_MARKER" "$HYPR_CONF" > "$tmp_file" || true
        mv "$tmp_file" "$HYPR_CONF"
    fi
    ok "Removed Kova source line from hyprland.conf."
}

restore_backup() {
    if [[ -z "$LAST_BACKUP" || ! -d "$LAST_BACKUP" ]]; then
        info "No backup available to restore."
        return
    fi

    if $NO_RESTORE; then
        info "Skipping backup restoration (backup kept at: $LAST_BACKUP)."
        return
    fi

    if $DRY_RUN; then
        printf "  ${C_YELLOW}[dry-run]${C_RESET} Would prompt/restore backup from %s\n" "$LAST_BACKUP"
        return
    fi

    local do_restore=false
    if $AUTO_RESTORE; then
        do_restore=true
    elif [[ -t 0 ]]; then
        local ans=""
        read -rp "Backup found at $LAST_BACKUP. Restore it? [y/N]: " ans || ans=""
        [[ "${ans,,}" =~ ^(y|yes)$ ]] && do_restore=true
    else
        info "Non-interactive shell detected; pass --restore to restore backup automatically ($LAST_BACKUP)."
    fi

    if $do_restore; then
        if [[ -d "$LAST_BACKUP/config" ]]; then
            cp -a "$LAST_BACKUP/config/." "$CONFIG_DIR/"
        fi
        if [[ -d "$LAST_BACKUP/home" ]]; then
            cp -a "$LAST_BACKUP/home/." "$HOME/"
        fi
        # Backwards compatibility with flat backup layout
        if [[ ! -d "$LAST_BACKUP/config" && ! -d "$LAST_BACKUP/home" ]]; then
            cp -a "$LAST_BACKUP/." "$CONFIG_DIR/"
        fi
        ok "Restored backup from $LAST_BACKUP."
    else
        info "Backup kept at: $LAST_BACKUP"
    fi
}

note_gentoo_portage_files() {
    local found=()
    local f
    for f in \
        /etc/portage/package.use/kova \
        /etc/portage/package.use/kova-gpu \
        /etc/portage/package.accept_keywords/kova \
        /etc/portage/package.license/kova-gpu; do
        [[ -f "$f" ]] && found+=("$f")
    done

    # Also detect legacy single-file Portage snippets written with kova-managed markers
    for f in \
        /etc/portage/package.use \
        /etc/portage/package.accept_keywords \
        /etc/portage/package.license; do
        if [[ -f "$f" && ! -d "$f" ]] && grep -q "# >>> kova-managed" "$f" 2>/dev/null; then
            found+=("$f (# >>> kova-managed block)")
        fi
    done

    if [[ -r /etc/polkit-1/rules.d/50-elogind-power.rules ]]; then
        found+=("/etc/polkit-1/rules.d/50-elogind-power.rules")
    fi

    if [[ ${#found[@]} -gt 0 ]]; then
        info "Gentoo system/Portage config files were left intact to avoid breaking installed packages:"
        printf "       %s\n" "${found[@]}"
        info "Remove them manually only if you also unmerge Kova's dependencies."
    elif [[ -d /etc/portage && -x /etc/init.d/elogind ]]; then
        info "Note: if you installed /etc/polkit-1/rules.d/50-elogind-power.rules via deps.sh, it was left intact."
    fi
}

main() {
    $DRY_RUN && warn "DRY-RUN mode active - no files will be modified."

    remove_symlinks
    unpatch_hyprland
    restore_backup

    if [[ -f "$STATE_FILE" ]]; then
        run rm "$STATE_FILE"
    fi

    note_gentoo_portage_files

    ok "Kova uninstalled cleanly. Run 'hyprctl reload' to apply changes."
}

main
