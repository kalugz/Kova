#!/usr/bin/env bash
# Kova One-Line Bootstrap Installer
# Usage:
#   curl -fsSL https://raw.githubusercontent.com/kalugz/Kova/main/get.sh | bash
#   curl -fsSL https://raw.githubusercontent.com/kalugz/Kova/main/get.sh | bash -s -- --dry-run
#   curl -fsSL https://raw.githubusercontent.com/kalugz/Kova/main/get.sh | bash -s -- --binpkg
#
# Environment overrides:
#   KOVA_DIR     Target clone directory (default: $HOME/Kova)
#   KOVA_REPO    Git repository URL     (default: https://github.com/kalugz/Kova.git)
#   KOVA_BRANCH  Git branch to clone    (default: main)
set -euo pipefail

main() {
    local REPO_URL="${KOVA_REPO:-https://github.com/kalugz/Kova.git}"
    local BRANCH="${KOVA_BRANCH:-main}"
    local TARGET_DIR="${KOVA_DIR:-$HOME/Kova}"

    local C_CYAN='\033[1;36m'
    local C_BLUE='\033[1;34m'
    local C_GREEN='\033[1;32m'
    local C_YELLOW='\033[1;33m'
    local C_RED='\033[1;31m'
    local C_DIM='\033[2m'
    local C_RESET='\033[0m'

    info() { printf "${C_BLUE}[INFO]${C_RESET} %s\n" "$1"; }
    ok()   { printf "${C_GREEN}[OK]${C_RESET}   %s\n" "$1"; }
    warn() { printf "${C_YELLOW}[WARN]${C_RESET} %s\n" "$1"; }
    err()  { printf "${C_RED}[ERR]${C_RESET}  %s\n" "$1" >&2; }

    # Help flag shortcut before doing any git work
    local arg
    for arg in "$@"; do
        if [[ "$arg" == "-h" || "$arg" == "--help" ]]; then
            cat <<EOF
Kova One-Line Bootstrap Installer

Usage:
  curl -fsSL https://raw.githubusercontent.com/kalugz/Kova/main/get.sh | bash
  curl -fsSL https://raw.githubusercontent.com/kalugz/Kova/main/get.sh | bash -s -- [INSTALL_OPTIONS]

Common install options forwarded to install.sh:
  --dry-run        Preview installation safely without modifying files
  --binpkg         Gentoo: prefer Portage binary packages (--getbinpkg)
  --skip-deps      Deploy config symlinks only (NixOS / manual deps)
  --desktop        Force desktop profile (hide battery widgets)
  --laptop         Force laptop profile (battery & brightness controls)
  --no-tui         Use classic CLI prompts instead of full-screen TUI
  -y, --yes        Non-interactive install (accept defaults)

Environment overrides:
  KOVA_DIR="$HOME/Kova"  KOVA_BRANCH="main"  KOVA_REPO="https://github.com/kalugz/Kova.git"
EOF
            exit 0
        fi
    done

    if [[ "${EUID:-$(id -u)}" -eq 0 && "${KOVA_ALLOW_ROOT:-0}" != "1" ]]; then
        err "Do not run this installer as root (or with sudo/doas). Run it as your regular user."
        exit 1
    fi

    printf "\n"
    printf "  ${C_CYAN}╭──────────────────────────────────────────────────────────╮${C_RESET}\n"
    printf "  ${C_CYAN}│${C_RESET}  ☕  ${C_CYAN}Kova${C_RESET} — Material 3 Expressive Shell for Hyprland     ${C_CYAN}│${C_RESET}\n"
    printf "  ${C_CYAN}│${C_RESET}      ${C_DIM}Arch · Gentoo (OpenRC/systemd) · Fedora · openSUSE${C_RESET}  ${C_CYAN}│${C_RESET}\n"
    printf "  ${C_CYAN}╰──────────────────────────────────────────────────────────╯${C_RESET}\n\n"

    # 1. Verify git is installed
    if ! command -v git >/dev/null 2>&1; then
        err "'git' is required to download Kova."
        printf "  Install git first:\n" >&2
        printf "    Arch:     sudo pacman -S git\n" >&2
        printf "    Gentoo:   doas emerge --ask dev-vcs/git\n" >&2
        printf "    Fedora:   sudo dnf install git\n" >&2
        printf "    openSUSE: sudo zypper install git\n" >&2
        printf "    Debian:   sudo apt install git\n" >&2
        exit 1
    fi

    # 2. Clone or safely fast-forward existing repository (NEVER overwrite local uncommitted changes)
    if [[ ! -e "$TARGET_DIR" ]]; then
        info "Cloning Kova ($BRANCH) into $TARGET_DIR..."
        git clone --branch "$BRANCH" "$REPO_URL" "$TARGET_DIR"
        ok "Repository cloned to $TARGET_DIR"
    elif [[ -d "$TARGET_DIR/.git" ]]; then
        info "Found existing Kova repository at $TARGET_DIR"
        if [[ -n "$(git -C "$TARGET_DIR" status --porcelain 2>/dev/null || true)" ]]; then
            warn "Local uncommitted changes detected in $TARGET_DIR — skipping 'git pull' to protect your edits."
        else
            info "Updating $TARGET_DIR (fast-forward only)..."
            if git -C "$TARGET_DIR" pull --ff-only; then
                ok "Repository is up to date."
            else
                warn "Could not fast-forward $TARGET_DIR (offline or diverged branch) — continuing with local checkout."
            fi
        fi
    else
        err "$TARGET_DIR already exists and is not a git repository."
        err "Move it aside or set KOVA_DIR=/path/to/Kova and re-run."
        exit 1
    fi

    if [[ ! -f "$TARGET_DIR/install.sh" ]]; then
        err "install.sh not found in $TARGET_DIR — incomplete clone?"
        exit 1
    fi
    chmod +x "$TARGET_DIR/install.sh"

    # 3. Launch install.sh, reattaching /dev/tty when piped through 'curl | bash' so the TUI wizard works!
    local install_args=("$@")
    info "Launching Kova installer..."
    cd "$TARGET_DIR"

    if [[ ! -t 0 ]]; then
        if [[ -r /dev/tty && -t 1 ]]; then
            exec "$TARGET_DIR/install.sh" "${install_args[@]}" </dev/tty
        else
            # Truly non-interactive environment (no controlling terminal)
            exec "$TARGET_DIR/install.sh" --no-tui "${install_args[@]}"
        fi
    else
        exec "$TARGET_DIR/install.sh" "${install_args[@]}"
    fi
}

main "$@"
