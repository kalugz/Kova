#!/usr/bin/env python3
"""Kova Interactive TUI Installer — Pure Python 3 stdlib (zero external dependencies).
Full-screen dark minimalist wizard with Unicode block-art previews, animated pixel-art
Kova coffee cup (filling 0% -> 100% with rising steam), live step timers & log streaming.
Works in Kitty, Alacritty, Foot, Ghostty, and raw Linux TTY (Gentoo Stage3 / Arch ISO).
"""
import argparse
import glob
import json
import os
import re
import select
import shutil
import signal
import subprocess
import sys
import termios
import threading
import time
import tty

SCRIPT_DIR = os.path.dirname(os.path.realpath(__file__))
REPO_DIR = os.path.dirname(SCRIPT_DIR)
INSTALL_SH = os.path.join(REPO_DIR, "install.sh")
DEPS_SH = os.path.join(REPO_DIR, "deps.sh")
VERSION_FILE = os.path.join(REPO_DIR, "VERSION")

ANSI_RE = re.compile(r"\x1b\[[0-9;?]*[A-Za-z]|\x1b\][^\x07]*\x07|\r")

# ---- Kova Material 3 Espresso & Amber Truecolor Palette ----
RESET = "\x1b[0m"
BOLD = "\x1b[1m"
DIM = "\x1b[2m"


def fg(r, g, b):
    return f"\x1b[38;2;{r};{g};{b}m"


def bg(r, g, b):
    return f"\x1b[48;2;{r};{g};{b}m"


C_TEXT = fg(239, 225, 202)       # Warm bone (#efe1ca)
C_WHITE = fg(252, 248, 240)      # Bright highlight
C_MUTED = fg(145, 134, 118)      # Subtle stone
C_DIM = fg(92, 84, 72)           # Hairlines & inactive borders
C_AMBER = fg(252, 188, 0)        # Kova primary gold (#fcbc00)
C_CREMA = fg(232, 152, 34)       # Rich espresso crema
C_CYAN = fg(86, 212, 221)        # Active highlight / installed status
C_GREEN = fg(134, 226, 152)      # Completed / OK
C_RED = fg(255, 138, 128)        # Warning / error
C_CARD_BG = bg(28, 23, 16)       # Subtle warm dark card fill
C_SEL_BG = bg(38, 32, 20)        # Active selected card fill

SPINNER = ["⠋", "⠙", "⠹", "⠸", "⠼", "⠴", "⠦", "⠧", "⠇", "⠏"]


# ---- Translations (PL / EN) ----
I18N = {
    "pl": {
        "steps": ["Język", "Sprzęt", "Styl", "Komponenty", "Podsumowanie", "Instaluj"],
        "welcome_title": "Witaj w instalatorze Kova",
        "welcome_desc": "Wybierz język instalatora oraz domyślny język powłoki Kova.",
        "hw_title": "Profil sprzętu i sterowniki",
        "hw_desc": "Dopasuj układ baterii, jasności oraz sterowników GPU do tego komputera.",
        "style_title": "Wygląd powłoki na start",
        "style_desc": "Wybierz domyślny układ paska i materiał powierzchni (zmienisz później w Kova Studio).",
        "comp_title": "Komponenty i dodatki",
        "comp_desc": "Zaznacz Space, co zainstalować. Istniejące configi zostaną bezpiecznie zbackupowane.",
        "sum_title": "Gotowe do zaparzenia Kovy",
        "sum_desc": "Sprawdź swoje wybory przed startem. Naciśnij D, aby przełączyć bezpieczny tryb Dry-Run.",
        "inst_title": "Parzenie Kovy...",
        "inst_done_title": "Kova gotowa do użycia!",
        "inst_dry_title": "Podgląd Dry-Run zakończony (brak zmian w plikach)",
        "detected": "wykryto",
        "recommended": "polecany",
        "installed": "zainstalowano",
        "will_install": "zostanie zainstalowane",
        "optional": "opcjonalny",
        "enabled": "włączone",
        "disabled": "wyłączone",
        "doing_now": "Co teraz robi",
        "footer_wizard": "↑ ↓ ruch   Space zaznacz   Enter dalej   Esc wstecz   L język   q wyjdź",
        "footer_summary": "Enter rozpocznij   D tryb Dry-Run   Esc wstecz   q wyjdź",
        "footer_installing": "Ctrl+C przerwij",
        "footer_done": "Enter lub q zamknij instalator",
        "dry_badge": "TRYB DRY-RUN (BEZ ZMIAN)",
        "surface_label": "Powierzchnia",
        "surface_frosted": "Frosted (Silk Frost · Kawase Blur)",
        "surface_solid": "Pure Solid (Matowy · 0% GPU)",
        "gpu_label": "Sterowniki GPU",
        "wm_label": "Kompozytor Wayland",
        "wm_hypr_desc": "Hyprland 0.57+ (Lua) — pełny Kawase blur, GPU shadery i Display Studio.",
        "wm_niri_desc": "Niri (scrollable tiling) — natywny event-stream (0% pollingu) + ~/.config/niri/kova.kdl.",
        "sum_wm": "Kompozytor (WM)",
        "binpkg_title": "Gentoo Portage --binpkg",
        "binpkg_desc": "Użyj pakietów binarnych (--getbinpkg) dla znacznie szybszej instalacji na Gentoo.",
        "lang_pl_desc": "Interfejs kreatora oraz domyślny język Kova Studio po polsku.",
        "lang_en_desc": "English installer interface and default Kova Studio language.",
        "pc_title": "Desktop PC",
        "pc_desc": "Pełny profil stacjonarny — ukrywa zbędną ikonę baterii na pasku.",
        "lap_title": "Laptop",
        "lap_desc": "Włącza wskaźnik baterii, sterowanie jasnością i profile zasilania.",
        "bar_crown_desc": "Pełnoszerokościowy górny pasek z wklęsłymi ramionami C1 i zerowym szwem.",
        "bar_island_desc": "Kompaktowa wyspa (Notch) u góry z okładką albumu, mini-cavą i bocznym panelem.",
        "bar_vert_desc": "Pionowy pasek boczny po lewej krawędzi z pionowymi karaoke lyricsami.",
        "bar_pills_desc": "Pływające, odseparowane kapsułki u góry ekranu.",
        "comp_deps_title": "Zależności systemowe (deps.sh)",
        "comp_deps_desc": "Hyprland 0.57+, Quickshell, Matugen v4, PipeWire 10-band EQ i czcionki.",
        "comp_links_title": "Konfiguracja i skrypty Kova",
        "comp_links_desc": "Symlinki do ~/.config i ~/.local/bin z automatycznym backupem.",
        "comp_zsh_title": "Domyślny shell Zsh",
        "comp_zsh_desc": "Ustawia Zsh z autosuggestions, kolorowaniem składni i Starship.",
        "comp_ff_title": "Fastfetch Kova Branded",
        "comp_ff_desc": "Aplikuje preset Kova Branded z synchronizacją kolorów Matugen (z kopią .bak).",
        "comp_sddm_title": "Menedżer logowania",
        "comp_sddm_desc": "Space / ← → : Zostaw obecny · SDDM + Motyw Kova Qt6 · Ly (Minimal TUI).",
        "dm_none": "Zostaw obecny",
        "dm_sddm": "SDDM + Kova Qt6",
        "dm_ly": "Ly (Minimal TUI)",
        "sum_os": "System / Init",
        "sum_hw": "Sprzęt / GPU",
        "sum_style": "Pasek / Materiał",
        "sum_lang": "Język powłoki",
        "sum_mode": "Tryb wykonania",
        "sum_backup": "Kopia zapasowa",
        "sum_actions": "Wybrane kroki",
        "mode_real": "Pełna instalacja",
        "mode_dry": "Dry-Run (tylko podgląd)",
        "stage_probe": "Sprawdzanie środowiska",
        "stage_deps": "Zależności systemowe",
        "stage_links": "Backup, symlinki i skrypty",
        "stage_style": "Styl Kovy, język i Fastfetch",
        "stage_sddm": "Menedżer logowania (SDDM / Ly)",
        "stage_verify": "Weryfikacja końcowa",
        "next_steps": "Skróty na start: SUPER+Space (Panel) · SUPER+, (Studio) · SUPER+Shift+A (StandBy)",
        "sddm_tip": "SDDM zainstalujesz w dowolnej chwili przez: sudo/doas ~/.local/bin/kova-sddm install",
    },
    "en": {
        "steps": ["Language", "Hardware", "Style", "Components", "Summary", "Install"],
        "welcome_title": "Welcome to Kova Installer",
        "welcome_desc": "Choose the installer language and default Kova shell language.",
        "hw_title": "Hardware Profile & GPU",
        "hw_desc": "Tailor battery indicators, brightness controls and GPU drivers to this machine.",
        "style_title": "Initial Desktop Style",
        "style_desc": "Pick your starting bar layout and surface material (customizable anytime in Kova Studio).",
        "comp_title": "Components & Extras",
        "comp_desc": "Press Space to toggle items. Existing configs are automatically backed up.",
        "sum_title": "Ready to brew Kova",
        "sum_desc": "Review your choices before starting. Press D to toggle safe Dry-Run preview mode.",
        "inst_title": "Brewing Kova...",
        "inst_done_title": "Kova is brewed and ready!",
        "inst_dry_title": "Dry-Run preview finished (no files modified)",
        "detected": "detected",
        "recommended": "recommended",
        "installed": "installed",
        "will_install": "will be installed",
        "optional": "optional",
        "enabled": "enabled",
        "disabled": "disabled",
        "doing_now": "What it's doing",
        "footer_wizard": "↑ ↓ move   Space toggle   Enter next   Esc back   L lang   q quit",
        "footer_summary": "Enter install   D toggle Dry-Run   Esc back   q quit",
        "footer_installing": "Ctrl+C abort",
        "footer_done": "Press Enter or q to exit",
        "dry_badge": "DRY-RUN MODE (NO CHANGES)",
        "surface_label": "Surface Material",
        "surface_frosted": "Frosted (Silk Frost · Kawase Blur)",
        "surface_solid": "Pure Solid (Matte · 0% GPU)",
        "gpu_label": "GPU Drivers",
        "wm_label": "Wayland Compositor",
        "wm_hypr_desc": "Hyprland 0.57+ (Lua) — full Kawase blur, GPU shaders & Display Studio.",
        "wm_niri_desc": "Niri (scrollable tiling) — native event-stream (0% polling) + ~/.config/niri/kova.kdl.",
        "sum_wm": "Compositor (WM)",
        "binpkg_title": "Gentoo Portage --binpkg",
        "binpkg_desc": "Prefer Portage binary packages (--getbinpkg) for much faster Gentoo installs.",
        "lang_pl_desc": "Interfejs kreatora oraz domyślny język Kova Studio po polsku.",
        "lang_en_desc": "English installer interface and default Kova Studio language.",
        "pc_title": "Desktop PC",
        "pc_desc": "Clean desktop profile — hides unnecessary laptop battery widgets on the bar.",
        "lap_title": "Laptop",
        "lap_desc": "Enables battery indicator, screen brightness controls and power profiles.",
        "bar_crown_desc": "Full-width top sculpted bar with C1 concave shoulders and zero-seam drawers.",
        "bar_island_desc": "Compact centered notch island with album art, mini-cava & side Control Center.",
        "bar_vert_desc": "Sleek left-edge vertical sidebar with in-rail vertical karaoke lyrics.",
        "bar_pills_desc": "Floating, cleanly separated pill clusters along the top edge.",
        "comp_deps_title": "System Dependencies (deps.sh)",
        "comp_deps_desc": "Hyprland 0.57+, Quickshell, Matugen v4, PipeWire 10-band EQ & fonts.",
        "comp_links_title": "Kova Configs & Scripts",
        "comp_links_desc": "Symlinks into ~/.config and ~/.local/bin with timestamped backups.",
        "comp_zsh_title": "Default Zsh Shell",
        "comp_zsh_desc": "Switches login shell to Zsh with autosuggestions, highlighting & Starship.",
        "comp_ff_title": "Fastfetch Kova Branded",
        "comp_ff_desc": "Applies the Kova Branded Fastfetch preset with Matugen color sync (.bak safe).",
        "comp_sddm_title": "Login Manager",
        "comp_sddm_desc": "Space / ← → : Keep current · SDDM + Kova Qt6 Theme · Ly (Minimal TUI).",
        "dm_none": "Keep current",
        "dm_sddm": "SDDM + Kova Qt6",
        "dm_ly": "Ly (Minimal TUI)",
        "sum_os": "OS / Init",
        "sum_hw": "Device / GPU",
        "sum_style": "Bar / Surface",
        "sum_lang": "Shell Language",
        "sum_mode": "Execution Mode",
        "sum_backup": "Backup Folder",
        "sum_actions": "Selected Steps",
        "mode_real": "Full installation",
        "mode_dry": "Dry-Run (preview only)",
        "stage_probe": "Checking environment",
        "stage_deps": "System dependencies",
        "stage_links": "Backup, symlinks & scripts",
        "stage_style": "Kova style, language & Fastfetch",
        "stage_sddm": "Login Manager (SDDM / Ly)",
        "stage_verify": "Final verification",
        "next_steps": "Shortcuts: SUPER+Space (Panel) · SUPER+, (Studio) · SUPER+Shift+A (StandBy)",
        "sddm_tip": "Install SDDM anytime later via: sudo/doas ~/.local/bin/kova-sddm install",
    },
}


# ---- System Environment Probes (fast, read-only) ----
def read_version():
    try:
        with open(VERSION_FILE, encoding="utf-8") as f:
            v = f.read().strip()
            if v:
                return "v" + v.lstrip("vV")
    except OSError:
        pass
    return "v5.1.0"


def probe_system():
    os_name = "Linux"
    os_id = ""
    id_like = ""
    try:
        with open("/etc/os-release", encoding="utf-8", errors="ignore") as f:
            for line in f:
                if line.startswith("PRETTY_NAME="):
                    os_name = line.split("=", 1)[1].strip().strip("\"'")
                elif line.startswith("ID="):
                    os_id = line.split("=", 1)[1].strip().strip("\"'").lower()
                elif line.startswith("ID_LIKE="):
                    id_like = line.split("=", 1)[1].strip().strip("\"'").lower()
    except OSError:
        pass

    is_gentoo = any(k in f" {os_id} {id_like} " for k in (" gentoo ", " calculate ", " funtoo "))

    if os.path.isdir("/run/systemd/system"):
        init_sys = "systemd"
    elif os.path.isdir("/run/openrc") or shutil.which("rc-service"):
        init_sys = "openrc"
    elif os.path.isdir("/run/runit") and shutil.which("sv"):
        init_sys = "runit"
    else:
        init_sys = "unknown"

    is_laptop = bool(glob.glob("/sys/class/power_supply/BAT*"))

    vendors = ""
    for vp in glob.glob("/sys/class/drm/card*/device/vendor"):
        try:
            vendors += open(vp, encoding="utf-8", errors="ignore").read().lower() + " "
        except OSError:
            pass
    gpus = []
    if "0x10de" in vendors:
        gpus.append("NVIDIA")
    if "0x1002" in vendors:
        gpus.append("AMD")
    if "0x8086" in vendors:
        gpus.append("Intel")
    gpu_label = " + ".join(gpus) if gpus else "Auto"

    has_hyprland = bool(shutil.which("Hyprland") or shutil.which("hyprland"))
    has_niri = bool(shutil.which("niri"))
    detected_wm = "niri" if (os.environ.get("NIRI_SOCKET") or (has_niri and not has_hyprland)) else "hyprland"
    has_core_deps = all(shutil.which(b) for b in ("quickshell", "matugen")) and (has_hyprland or has_niri)
    cur_shell = os.path.basename(os.environ.get("SHELL", ""))
    is_zsh = cur_shell == "zsh"
    sddm_installed = os.path.isfile("/usr/share/sddm/themes/kova/Main.qml")
    has_sddm = bool(shutil.which("sddm") or shutil.which("sddm-greeter-qt6"))
    has_ly = bool(shutil.which("ly") or shutil.which("ly-dm"))
    has_doas_cfg = bool(shutil.which("doas") and os.path.isfile("/etc/doas.conf"))
    priv_cmd = "doas" if has_doas_cfg else ("sudo" if shutil.which("sudo") else ("doas" if shutil.which("doas") else ""))
    env_lang = (os.environ.get("LANG", "") or os.environ.get("LC_ALL", "")).lower()

    return {
        "os_name": os_name,
        "os_id": os_id,
        "is_gentoo": is_gentoo,
        "init": init_sys,
        "is_laptop": is_laptop,
        "gpu_label": gpu_label,
        "has_hyprland": has_hyprland,
        "has_niri": has_niri,
        "detected_wm": detected_wm,
        "has_core_deps": has_core_deps,
        "is_zsh": is_zsh,
        "sddm_installed": sddm_installed,
        "has_sddm": has_sddm,
        "has_ly": has_ly,
        "priv_cmd": priv_cmd,
        "prefer_pl": env_lang.startswith("pl"),
    }


# ---- Animated Half-Block Pixel-Art Coffee Cup (Kova Cup!) ----
# Virtual grid: 18 wide x 18 tall -> 9 terminal rows using upper/lower half-block '▀'
CUP_PALETTE = {
    ".": None,
    "O": (196, 186, 170),    # Ceramic cup outline
    "W": (244, 236, 224),    # Ceramic highlight
    "I": (42, 34, 24),       # Empty interior dark shade
    "H": (164, 152, 136),    # Handle & saucer edge
    "S": (118, 108, 94),     # Saucer shadow
    "C": (112, 60, 26),      # Deep roasted espresso
    "D": (84, 42, 16),       # Espresso depth shade
    "F": (252, 188, 0),      # Golden amber crema surface
    "G": (255, 222, 128),    # Crema shimmer glint
    "1": (132, 124, 114),    # Faint steam
    "2": (214, 200, 176),    # Mid steam
    "3": (252, 220, 148),    # Warm glowing steam
}


def render_coffee_cup(pct: float, frame: int):
    pct = max(0.0, min(100.0, float(pct)))
    # Base 18x18 pixel grid
    grid = [list("." * 18) for _ in range(18)]

    # 1. Animated rising steam wisps (rows 0..4)
    steam_cols = [5, 8, 11]
    for idx, base_x in enumerate(steam_cols):
        phase = (frame + idx * 2) % 6
        for r in range(5):
            # Only show full lush steam as cup warms up; gentle wisps even at 0%
            if pct < 15 and r < 2:
                continue
            wobble = 1 if ((r + phase) % 4 in (1, 2)) else 0
            x = base_x + wobble
            if 0 <= x < 18:
                intensity = (r + phase) % 3
                if r == 0:
                    grid[r][x] = "1"
                elif r in (1, 2):
                    grid[r][x] = "2" if intensity != 0 else "1"
                else:
                    grid[r][x] = "3" if pct >= 50 else "2"

    # 2. Cup rim (row 5)
    for x in range(3, 14):
        grid[5][x] = "W" if x in (4, 5, 6) else "O"

    # 3. Cup body (rows 6..14) with curved tapering bottom
    # Interior cavity rows: 6..13 (8 virtual pixel rows)
    fill_rows = int(round((pct / 100.0) * 8.0))
    fill_top_row = 14 - fill_rows  # e.g. pct=100 -> row 6; pct=0 -> row 14 (empty)

    for r in range(6, 15):
        left = 3 if r <= 12 else (4 if r == 13 else 5)
        right = 13 if r <= 12 else (12 if r == 13 else 11)
        grid[r][left] = "W" if (r in (6, 7, 8) and left == 3) else "O"
        grid[r][right] = "O"
        if r == 14:
            for x in range(left, right + 1):
                grid[r][x] = "O"
        else:
            for x in range(left + 1, right):
                if r >= fill_top_row and fill_rows > 0:
                    if r == fill_top_row:
                        # Golden amber crema with moving glint!
                        glint_x = 5 + ((frame // 2) % max(1, right - left - 3))
                        grid[r][x] = "G" if x in (glint_x, glint_x + 1) else "F"
                    elif r == fill_top_row + 1 and pct > 25:
                        grid[r][x] = "C"
                    else:
                        grid[r][x] = "D" if (x + r) % 3 == 0 else "C"
                else:
                    grid[r][x] = "I"

    # 4. Curved handle on right (rows 7..12, cols 14..16)
    for x in (14, 15):
        grid[7][x] = "H"
        grid[12][x] = "H"
    for r in range(8, 12):
        grid[r][16] = "O" if r in (8, 9) else "H"

    # 5. Ceramic saucer (rows 15..16)
    for x in range(2, 15):
        grid[15][x] = "W" if x in (3, 4, 5) else "H"
    for x in range(4, 13):
        grid[16][x] = "S"

    # Convert 18 virtual rows into 9 terminal half-block lines
    lines = []
    for r in range(0, 18, 2):
        row_top = grid[r]
        row_bot = grid[r + 1]
        buf = []
        for x in range(18):
            ct = CUP_PALETTE[row_top[x]]
            cb = CUP_PALETTE[row_bot[x]]
            if ct is None and cb is None:
                buf.append(" ")
            elif ct is not None and cb is None:
                buf.append(f"{fg(*ct)}▀{RESET}")
            elif ct is None and cb is not None:
                buf.append(f"{fg(*cb)}▄{RESET}")
            elif ct == cb:
                buf.append(f"{fg(*ct)}█{RESET}")
            else:
                buf.append(f"{fg(*ct)}{bg(*cb)}▀{RESET}")
        lines.append("".join(buf))
    return lines


def render_mini_coffee_cup(pct: float, frame: int):
    """Compact 10x10 virtual -> 5 terminal rows steaming coffee cup for tighter terminals."""
    pct = max(0.0, min(100.0, float(pct)))
    grid = [list("." * 10) for _ in range(10)]

    # Animated steam (rows 0..2)
    for idx, bx in enumerate((3, 5)):
        ph = (frame + idx * 2) % 4
        for r in range(3):
            x = bx + (1 if ((r + ph) % 4 in (1, 2)) else 0)
            if 0 <= x < 10:
                grid[r][x] = "1" if r == 0 else ("3" if (r == 2 and pct >= 40) else "2")

    # Rim (row 3) & cup body (rows 4..7)
    for x in range(1, 8):
        grid[3][x] = "W" if x in (2, 3) else "O"
    fill_rows = int(round((pct / 100.0) * 4.0))
    fill_top = 8 - fill_rows
    for r in range(4, 9):
        left = 1 if r <= 7 else 2
        right = 7 if r <= 7 else 6
        grid[r][left] = "W" if (r in (4, 5) and left == 1) else "O"
        grid[r][right] = "O"
        if r == 8:
            for x in range(left, right + 1):
                grid[r][x] = "O"
        else:
            for x in range(left + 1, right):
                if r >= fill_top and fill_rows > 0:
                    grid[r][x] = "G" if (r == fill_top and x == 3 + ((frame // 2) % 3)) else ("F" if r == fill_top else "C")
                else:
                    grid[r][x] = "I"
    # Handle & saucer
    grid[4][8] = "H"
    grid[5][9] = "O"
    grid[6][9] = "H"
    grid[7][8] = "H"
    for x in range(1, 8):
        grid[9][x] = "H"

    lines = []
    for r in range(0, 10, 2):
        rt, rb = grid[r], grid[r + 1]
        buf = []
        for x in range(10):
            ct, cb = CUP_PALETTE[rt[x]], CUP_PALETTE[rb[x]]
            if ct is None and cb is None:
                buf.append(" ")
            elif ct is not None and cb is None:
                buf.append(f"{fg(*ct)}▀{RESET}")
            elif ct is None and cb is not None:
                buf.append(f"{fg(*cb)}▄{RESET}")
            elif ct == cb:
                buf.append(f"{fg(*ct)}█{RESET}")
            else:
                buf.append(f"{fg(*ct)}{bg(*cb)}▀{RESET}")
        lines.append("".join(buf))
    return lines


# ---- Visual Block-Art Card Thumbnails (3 rows x 14 cols each) ----
def thumb_bar(kind, selected):
    acc = C_CYAN if selected else C_AMBER
    blk = C_WHITE if selected else C_TEXT
    dim = C_DIM
    if kind == "crown":
        return [
            f"{acc}▀▀▀▀▀▀▀▀▀▀▀▀▀▀{RESET}",
            f"{blk}███████  █████{RESET}",
            f"{blk}███████  █████{RESET}",
        ]
    if kind == "island":
        return [
            f"{dim}───{acc}████████{dim}───{RESET}",
            f"{blk}████████  ████{RESET}",
            f"{blk}████████  ████{RESET}",
        ]
    if kind == "vertical":
        return [
            f"{acc}█ {blk}█████  █████{RESET}",
            f"{acc}█ {blk}█████  █████{RESET}",
            f"{acc}█ {blk}█████  █████{RESET}",
        ]
    if kind == "pills":
        return [
            f"{acc}▀▀▀  ▀▀▀▀  ▀▀▀{RESET}",
            f"{blk}███████  █████{RESET}",
            f"{blk}███████  █████{RESET}",
        ]
    if kind == "desktop":
        return [
            f"{acc}┌────────────┐{RESET}",
            f"{acc}│ {blk}██████████ {acc}│{RESET}",
            f"{dim}└────▀▀▀▀────┘{RESET}",
        ]
    if kind == "laptop":
        return [
            f"{acc} ┌──────────┐ {RESET}",
            f"{acc} │ {blk}████████ {acc}│ {RESET}",
            f"{blk}▀▀▀▀▀▀▀▀▀▀▀▀▀▀{RESET}",
        ]
    if kind == "pl":
        return [
            f"{C_WHITE}██████████████{RESET}",
            f"{C_WHITE}██████████████{RESET}",
            f"{C_RED}██████████████{RESET}",
        ]
    if kind == "en":
        return [
            f"{C_CYAN}█████{C_WHITE}▌{C_RED}██{C_WHITE}▐{C_CYAN}█████{RESET}",
            f"{C_RED}██████████████{RESET}",
            f"{C_CYAN}█████{C_WHITE}▌{C_RED}██{C_WHITE}▐{C_CYAN}█████{RESET}",
        ]
    if kind == "gentoo":
        return [
            f"{acc}  ▄▄██████▄▄  {RESET}",
            f"{acc} ████ {C_WHITE}██{acc} ████ {RESET}",
            f"{acc}  ▀▀██████▀▀  {RESET}",
        ]
    return [
        f"{acc}██████████████{RESET}",
        f"{blk}██████████████{RESET}",
        f"{dim}██████████████{RESET}",
    ]


def strip_ansi(s):
    return ANSI_RE.sub("", s)


def vis_len(s):
    return len(strip_ansi(s))


def pad_vis(s, width):
    n = vis_len(s)
    if n == width:
        return s
    if n < width:
        return s + (" " * (width - n))
    # Safely truncate plain/ANSI string if narrower terminal forces clipping
    plain = strip_ansi(s)
    return plain[: max(0, width - 1)] + ("…" if width >= 1 else "")


def wrap_plain(text, width):
    words = text.split()
    lines, cur = [], ""
    for w in words:
        if not cur:
            cur = w
        elif len(cur) + 1 + len(w) <= width:
            cur += " " + w
        else:
            lines.append(cur)
            cur = w
    if cur:
        lines.append(cur)
    return lines or [""]


def fmt_elapsed(secs):
    s = max(0, int(secs))
    return f"{s // 60}:{s % 60:02d}"


# ---- Low-Level Raw Terminal Wrapper ----
class Terminal:
    def __init__(self):
        self.fd = sys.stdin.fileno()
        self.old_term = None
        self.in_alt = False

    def enter(self):
        if self.in_alt:
            return
        self.old_term = termios.tcgetattr(self.fd)
        tty.setraw(self.fd)
        sys.stdout.write("\x1b[?1049h\x1b[?25l\x1b[2J\x1b[H")
        sys.stdout.flush()
        self.in_alt = True

    def leave(self):
        if not self.in_alt:
            return
        sys.stdout.write("\x1b[0m\x1b[?25h\x1b[?1049l")
        sys.stdout.flush()
        if self.old_term is not None:
            termios.tcsetattr(self.fd, termios.TCSADRAIN, self.old_term)
        self.in_alt = False

    def size(self):
        sz = shutil.get_terminal_size((100, 32))
        return sz.columns, sz.lines

    def render(self, lines, overlays=None):
        cols, rows = self.size()
        out = ["\x1b[H"]
        for i in range(rows):
            line = lines[i] if i < len(lines) else ""
            out.append(line + "\x1b[K")
            if i < rows - 1:
                out.append("\r\n")
        if overlays:
            for row_1, col_1, text in overlays:
                if 1 <= row_1 <= rows and 1 <= col_1 <= cols:
                    out.append(f"\x1b[{row_1};{col_1}H{text}{RESET}")
        sys.stdout.write("".join(out))
        sys.stdout.flush()

    def read_key(self, timeout=0.12):
        r, _, _ = select.select([self.fd], [], [], timeout)
        if not r:
            return None
        ch = os.read(self.fd, 1)
        if not ch:
            return None
        if ch == b"\x03":
            return "CTRL_C"
        if ch in (b"\r", b"\n"):
            return "ENTER"
        if ch == b" ":
            return "SPACE"
        if ch == b"\t":
            return "TAB"
        if ch == b"\x1b":
            # Check for arrow escape sequence
            r2, _, _ = select.select([self.fd], [], [], 0.03)
            if not r2:
                return "ESC"
            seq = os.read(self.fd, 2)
            if seq == b"[A":
                return "UP"
            if seq == b"[B":
                return "DOWN"
            if seq == b"[C":
                return "RIGHT"
            if seq == b"[D":
                return "LEFT"
            return "ESC"
        try:
            return ch.decode("utf-8", errors="ignore")
        except Exception:
            return None


# ---- Installer TUI App ----
class KovaInstallerApp:
    def __init__(self, args):
        self.sys = probe_system()
        self.version = read_version()
        self.term = Terminal()

        # Wizard selections (pre-seeded from CLI flags & live system probes)
        self.lang = "pl" if self.sys["prefer_pl"] else "en"
        self.step = 0  # 0..5
        self.cursor = 0 if self.lang == "pl" else 1
        self.anim_frame = 0

        self.device = args.device or ("laptop" if self.sys["is_laptop"] else "desktop")
        self.wm_modes = ["hyprland", "niri"]
        req_wm = (args.wm or "").lower()
        self.wm = req_wm if req_wm in self.wm_modes else self.sys["detected_wm"]
        self.gpu_modes = ["auto", "amd", "intel", "nvidia", "none"]
        self.gpu_mode = args.gpu if args.gpu in self.gpu_modes else "auto"
        self.gentoo_binpkg = bool(args.binpkg or self.sys["is_gentoo"])

        self.bar_style = "crown"      # crown | island | vertical | pills
        self.surface_mode = "frosted" # frosted | solid

        self.do_deps = (not args.skip_deps) and (not self.sys["has_core_deps"])
        self.do_links = True
        self.do_zsh = (not args.no_chsh) and (not self.sys["is_zsh"])
        self.do_fastfetch = True
        self.dm_modes = ["none", "sddm", "ly"]
        req_dm = (args.dm or "none").lower()
        self.login_manager = req_dm if req_dm in self.dm_modes else "none"
        self.dry_run = bool(args.dry_run)

    def t(self, key):
        return I18N[self.lang].get(key, I18N["en"].get(key, key))

    def build_frame(self, body_lines, footer_text):
        cols, rows = self.term.size()
        content_w = min(84, max(64, cols - 6))
        left_pad = max(2, (cols - content_w) // 2)
        pad = " " * left_pad

        steps = self.t("steps")
        cur_step_name = steps[self.step]

        # Build progress track: ●───●───●───○───○───○
        track_parts = []
        for i in range(len(steps)):
            if i < self.step:
                track_parts.append(f"{C_CYAN}●{RESET}")
            elif i == self.step:
                track_parts.append(f"{C_AMBER}●{RESET}")
            else:
                track_parts.append(f"{C_DIM}○{RESET}")
            if i < len(steps) - 1:
                conn_col = C_CYAN if i < self.step else C_DIM
                track_parts.append(f"{conn_col}───{RESET}")
        track = "".join(track_parts)

        # Top breathing room
        top_margin = max(1, (rows - max(22, len(body_lines) + 8)) // 4)
        out = [""] * top_margin

        # Header Row 1: Kova  ...  v4.4.1
        h1_l = f"{BOLD}{C_WHITE}Kova{RESET}"
        if self.dry_run:
            h1_l += f"  {C_AMBER}{BOLD}[{self.t('dry_badge')}]{RESET}"
        h1_r = f"{C_MUTED}{self.version}{RESET}"
        gap1 = max(1, content_w - vis_len(h1_l) - vis_len(h1_r))
        out.append(f"{pad}{h1_l}{' ' * gap1}{h1_r}")

        # Header Row 2: Active Step  ...  track
        h2_l = f"{C_CYAN}{BOLD}{cur_step_name}{RESET}"
        gap2 = max(1, content_w - vis_len(h2_l) - vis_len(track))
        out.append(f"{pad}{h2_l}{' ' * gap2}{track}")

        # Divider
        out.append(f"{pad}{C_DIM}{'─' * content_w}{RESET}")
        out.append("")

        # Body (clip safely to viewport height above footer)
        max_body = max(1, rows - len(out) - 3)
        for bl in body_lines[:max_body]:
            out.append(f"{pad}{bl}")

        # Pin footer to bottom
        while len(out) < rows - 2:
            out.append("")
        out = out[: rows - 2]

        # Colorize footer shortcuts (trim cleanly on narrow terminals)
        styled_footer = self._style_footer(footer_text)
        if vis_len(styled_footer) > cols - 2:
            styled_footer = f"{C_MUTED}{strip_ansi(styled_footer)[: max(0, cols - 4)]}{RESET}"
        f_pad = max(1, (cols - vis_len(styled_footer)) // 2)
        out.append(" " * f_pad + styled_footer)
        out.append("")
        return out

    def _style_footer(self, raw):
        tokens = raw.split("   ")
        parts = []
        for tok in tokens:
            if " " in tok:
                k, rest = tok.split(" ", 1)
                if k in ("↑",):
                    k2, rest = rest.split(" ", 1)
                    k = f"{k} {k2}"
                parts.append(f"{C_CYAN}{BOLD}{k}{RESET} {C_MUTED}{rest}{RESET}")
            else:
                parts.append(f"{C_MUTED}{tok}{RESET}")
        return "   ".join(parts)

    def build_corner_cup_overlays(self):
        """Place an animated steaming Kova coffee cup in the bottom-right corner on wizard steps 0..4.
        Automatically picks full (18x9) or compact (10x5) cup and guarantees zero overlap with cards."""
        if self.step >= 5:
            return []
        cols, rows = self.term.size()
        content_w = min(84, max(64, cols - 6))
        left_pad = max(2, (cols - content_w) // 2)
        content_right = left_pad + content_w  # 0-based exclusive end of centered wizard column
        right_free = cols - content_right

        step_pct = [20, 38, 56, 74, 90][min(4, max(0, self.step))]

        if right_free >= 22 and rows >= 14:
            sprite = render_coffee_cup(step_pct, self.anim_frame)
            label = f"  {C_AMBER}{BOLD}KOVA{RESET} {C_DIM}·{RESET} {C_CYAN}{step_pct}%{RESET}   "
            sprite.append(label)
            cup_w = 18
            col_1 = cols - cup_w - 2
            top_row_1 = rows - len(sprite) - 2
        elif right_free >= 13 and rows >= 10:
            sprite = render_mini_coffee_cup(step_pct, self.anim_frame)
            label = f" {C_AMBER}KOVA{RESET} {C_CYAN}{step_pct}%{RESET}"
            sprite.append(label)
            cup_w = 10
            col_1 = cols - cup_w - 1
            top_row_1 = rows - len(sprite) - 2
        else:
            return []

        if top_row_1 < 2 or col_1 <= content_right + 1:
            return []

        return [(top_row_1 + i, col_1, ln) for i, ln in enumerate(sprite)]

    def render_card(self, width, title, badge, badge_col, desc, selected, checked, thumb_lines=None):
        inner_w = width - 2
        bcol = C_CYAN if selected else C_DIM
        mark = f"{C_CYAN}{BOLD}✓{RESET}" if checked else (f"{C_AMBER}○{RESET}" if selected else f"{C_DIM}○{RESET}")

        lines = [f"{bcol}┌{'─' * inner_w}┐{RESET}"]

        if thumb_lines:
            tw = 14
            # Layout inside borders: left_bar(1) + ' '(1) + thumb(14) + '  '(2) + mid(text_w) + ' '(1) + mark(1) + ' '(1) = inner_w
            text_w = max(12, inner_w - tw - 7)
            desc_wrapped = wrap_plain(desc, text_w)[:2]
            while len(desc_wrapped) < 2:
                desc_wrapped.append("")

            t_line = f"{BOLD}{C_WHITE}{title}{RESET}"
            if badge:
                t_line += f" {C_DIM}·{RESET} {badge_col}{badge}{RESET}"

            rows_data = [
                (thumb_lines[0], t_line, mark),
                (thumb_lines[1], f"{C_MUTED}{desc_wrapped[0]}{RESET}", " "),
                (thumb_lines[2], f"{C_MUTED}{desc_wrapped[1]}{RESET}", " "),
            ]
            for idx, (th, mid, rmark) in enumerate(rows_data):
                left_bar = f"{C_CYAN}▌{RESET}" if (selected and idx == 1) else " "
                mid_pad = pad_vis(mid, text_w)
                lines.append(f"{bcol}│{RESET}{left_bar} {th}  {mid_pad} {rmark} {bcol}│{RESET}")
        else:
            # Layout inside borders: left_bar(1) + ' '(1) + mid(text_w) + ' '(1) + mark(1) + ' '(1) = inner_w
            text_w = max(12, inner_w - 5)
            t_line = f"{BOLD}{C_WHITE}{title}{RESET}"
            if badge:
                t_line += f" {C_DIM}·{RESET} {badge_col}{badge}{RESET}"
            desc_wrapped = wrap_plain(desc, text_w)[:1]
            left_bar = f"{C_CYAN}▌{RESET}" if selected else " "
            lines.append(f"{bcol}│{RESET}{left_bar} {pad_vis(t_line, text_w)} {mark} {bcol}│{RESET}")
            lines.append(f"{bcol}│{RESET}  {pad_vis(C_MUTED + desc_wrapped[0] + RESET, text_w)}   {bcol}│{RESET}")

        lines.append(f"{bcol}└{'─' * inner_w}┘{RESET}")
        return lines

    # ---- Step Renderers ----
    def step_items(self):
        if self.step == 0:
            return ["pl", "en"]
        if self.step == 1:
            items = ["desktop", "laptop", "wm", "gpu"]
            if self.sys["is_gentoo"]:
                items.append("binpkg")
            return items
        if self.step == 2:
            return ["crown", "island", "vertical", "pills", "surface"]
        if self.step == 3:
            return ["deps", "links", "zsh", "fastfetch", "dm"]
        return []

    def _add_desc(self, body, text, w):
        for ln in wrap_plain(text, w):
            body.append(f"{C_MUTED}{ln}{RESET}")

    def _fit_cards(self, card_blocks, max_rows):
        """Ensure the selected card (self.cursor) always stays visible even on short 24-row TTYs."""
        total = sum(len(b) for b in card_blocks)
        if total <= max_rows or not card_blocks:
            out = []
            for b in card_blocks:
                out.extend(b)
            return out
        # Expand window around self.cursor until max_rows is filled
        lo = hi = max(0, min(self.cursor, len(card_blocks) - 1))
        used = len(card_blocks[lo])
        while True:
            grew = False
            if hi + 1 < len(card_blocks) and used + len(card_blocks[hi + 1]) <= max_rows:
                hi += 1
                used += len(card_blocks[hi])
                grew = True
            if lo - 1 >= 0 and used + len(card_blocks[lo - 1]) <= max_rows:
                lo -= 1
                used += len(card_blocks[lo])
                grew = True
            if not grew:
                break
        out = []
        if lo > 0:
            out.append(f"{C_DIM}  ▲ +{lo}{RESET}")
        for b in card_blocks[lo : hi + 1]:
            out.extend(b)
        if hi + 1 < len(card_blocks):
            out.append(f"{C_DIM}  ▼ +{len(card_blocks) - 1 - hi}{RESET}")
        return out

    def render_current_step(self):
        cols, rows = self.term.size()
        w = min(84, max(64, cols - 6))
        avail_cards = max(8, rows - 12)
        body = []

        if self.step == 0:
            body.append(f"{BOLD}{C_WHITE}{self.t('welcome_title')}{RESET}")
            self._add_desc(body, self.t("welcome_desc"), w)
            sys_line = (
                f"{C_DIM}OS:{RESET} {C_TEXT}{self.sys['os_name']}{RESET} "
                f"{C_DIM}({self.sys['init']})  ·  GPU:{RESET} {C_TEXT}{self.sys['gpu_label']}{RESET}"
            )
            body.append(pad_vis(sys_line, w).rstrip())
            body.append("")
            pl_badge = self.t("detected") if self.sys["prefer_pl"] else ""
            en_badge = self.t("detected") if not self.sys["prefer_pl"] else ""
            blocks = [
                self.render_card(w, "Polski", pl_badge, C_CYAN, self.t("lang_pl_desc"), self.cursor == 0, self.lang == "pl", thumb_bar("pl", self.cursor == 0)),
                self.render_card(w, "English", en_badge, C_CYAN, self.t("lang_en_desc"), self.cursor == 1, self.lang == "en", thumb_bar("en", self.cursor == 1)),
            ]
            body.extend(self._fit_cards(blocks, avail_cards))
            return self.build_frame(body, self.t("footer_wizard"))

        if self.step == 1:
            body.append(f"{BOLD}{C_WHITE}{self.t('hw_title')}{RESET}")
            self._add_desc(body, self.t("hw_desc"), w)
            body.append("")
            pc_badge = self.t("detected") if not self.sys["is_laptop"] else ""
            lap_badge = self.t("detected") if self.sys["is_laptop"] else ""
            wm_lbl = "Hyprland (Lua)" if self.wm == "hyprland" else "Niri"
            wm_badge = self.t("detected") if self.wm == self.sys["detected_wm"] else "Space / ← →"
            wm_desc = self.t("wm_hypr_desc") if self.wm == "hyprland" else self.t("wm_niri_desc")
            gpu_desc = f"Space / ← → :  auto ({self.sys['gpu_label']})  ·  amd  ·  intel  ·  nvidia  ·  none"
            blocks = [
                self.render_card(w, self.t("pc_title"), pc_badge, C_CYAN, self.t("pc_desc"), self.cursor == 0, self.device == "desktop", thumb_bar("desktop", self.cursor == 0)),
                self.render_card(w, self.t("lap_title"), lap_badge, C_CYAN, self.t("lap_desc"), self.cursor == 1, self.device == "laptop", thumb_bar("laptop", self.cursor == 1)),
                self.render_card(w, f"{self.t('wm_label')}: {wm_lbl}", wm_badge, C_CYAN, wm_desc, self.cursor == 2, True, None),
                self.render_card(w, f"{self.t('gpu_label')}: {self.gpu_mode.upper()}", self.sys["gpu_label"] if self.gpu_mode == "auto" else "", C_AMBER, gpu_desc, self.cursor == 3, self.gpu_mode != "none", None),
            ]
            if self.sys["is_gentoo"]:
                blocks.append(self.render_card(
                    w, self.t("binpkg_title"), self.t("recommended"), C_AMBER,
                    self.t("binpkg_desc"), self.cursor == 4, self.gentoo_binpkg,
                    thumb_bar("gentoo", self.cursor == 4)
                ))
            body.extend(self._fit_cards(blocks, avail_cards))
            return self.build_frame(body, self.t("footer_wizard"))

        if self.step == 2:
            body.append(f"{BOLD}{C_WHITE}{self.t('style_title')}{RESET}")
            self._add_desc(body, self.t("style_desc"), w)
            body.append("")
            bar_opts = [
                ("crown", "Sculpted Crown", self.t("recommended"), C_AMBER, self.t("bar_crown_desc")),
                ("island", "Island (Notch)", "", C_CYAN, self.t("bar_island_desc")),
                ("vertical", "Vertical Sidebar", "v4.4", C_CYAN, self.t("bar_vert_desc")),
                ("pills", "Floating Pills", "", C_CYAN, self.t("bar_pills_desc")),
            ]
            blocks = []
            for idx, (bid, title, badge, bcol, desc) in enumerate(bar_opts):
                blocks.append(self.render_card(
                    w, title, badge, bcol, desc,
                    self.cursor == idx, self.bar_style == bid, thumb_bar(bid, self.cursor == idx)
                ))
            surf_val = self.t("surface_frosted") if self.surface_mode == "frosted" else self.t("surface_solid")
            blocks.append(self.render_card(
                w, f"{self.t('surface_label')}: {surf_val}", "Space", C_AMBER,
                "Frosted Kawase Blur ↔ Pure Solid Matte (0% GPU)",
                self.cursor == 4, self.surface_mode == "frosted", None
            ))
            body.extend(self._fit_cards(blocks, avail_cards))
            return self.build_frame(body, self.t("footer_wizard"))

        if self.step == 3:
            body.append(f"{BOLD}{C_WHITE}{self.t('comp_title')}{RESET}")
            self._add_desc(body, self.t("comp_desc"), w)
            body.append("")
            deps_badge = self.t("installed") if self.sys["has_core_deps"] else f"{self.t('will_install')} · {self.t('recommended')}"
            deps_col = C_CYAN if self.sys["has_core_deps"] else C_AMBER
            zsh_badge = self.t("installed") if self.sys["is_zsh"] else self.t("optional")
            zsh_col = C_CYAN if self.sys["is_zsh"] else C_MUTED

            cards = [
                (self.t("comp_deps_title"), deps_badge, deps_col, self.t("comp_deps_desc"), self.do_deps),
                (self.t("comp_links_title"), self.t("recommended"), C_AMBER, self.t("comp_links_desc"), self.do_links),
                (self.t("comp_zsh_title"), zsh_badge, zsh_col, self.t("comp_zsh_desc"), self.do_zsh),
                (self.t("comp_ff_title"), self.t("recommended"), C_AMBER, self.t("comp_ff_desc"), self.do_fastfetch),
            ]
            dm_lbl = self.t(f"dm_{self.login_manager}")
            dm_badge = f"{self.t('detected')}: SDDM" if self.sys["has_sddm"] else (f"{self.t('detected')}: Ly" if self.sys["has_ly"] else self.t("optional"))
            dm_col = C_CYAN if self.login_manager != "none" else C_MUTED
            cards.append((f"{self.t('comp_sddm_title')}: {dm_lbl}", dm_badge, dm_col, self.t("comp_sddm_desc"), self.login_manager != "none"))

            blocks = [self.render_card(w, title, badge, bcol, desc, self.cursor == idx, checked, None) for idx, (title, badge, bcol, desc, checked) in enumerate(cards)]
            body.extend(self._fit_cards(blocks, avail_cards))
            return self.build_frame(body, self.t("footer_wizard"))

        # Step 4: Summary
        body.append(f"{BOLD}{C_WHITE}{self.t('sum_title')}{RESET}")
        self._add_desc(body, self.t("sum_desc"), w)
        body.append("")
        inner_w = w - 2
        body.append(f"{C_CYAN}┌{'─' * inner_w}┐{RESET}")

        chosen_actions = []
        if self.do_deps:
            chosen_actions.append("deps.sh" + (" (--binpkg)" if (self.sys["is_gentoo"] and self.gentoo_binpkg) else ""))
        if self.do_links:
            chosen_actions.append("Symlinks & Backups")
        if self.do_zsh:
            chosen_actions.append("Zsh")
        if self.do_fastfetch:
            chosen_actions.append("Fastfetch Kova")
        if self.login_manager == "sddm":
            chosen_actions.append("SDDM + Kova Qt6")
        elif self.login_manager == "ly":
            chosen_actions.append("Ly TUI DM")

        bar_lbl = {"crown": "Sculpted Crown", "island": "Island (Notch)", "vertical": "Vertical Sidebar", "pills": "Floating Pills"}[self.bar_style]
        surf_lbl = "Frosted (Silk)" if self.surface_mode == "frosted" else "Pure Solid"

        rows_info = [
            (self.t("sum_os"), f"{self.sys['os_name']} ({self.sys['init']})"),
            (self.t("sum_wm"), "Hyprland (0.57+ Lua)" if self.wm == "hyprland" else "Niri (Multi-WM)"),
            (self.t("sum_hw"), f"{self.device.upper()}  ·  GPU: {self.gpu_mode.upper()} ({self.sys['gpu_label']})"),
            (self.t("sum_style"), f"{bar_lbl}  ·  {surf_lbl}"),
            (self.t("sum_lang"), "Polski (pl)" if self.lang == "pl" else "English (en)"),
            (self.t("sum_actions"), ", ".join(chosen_actions) or "None"),
            (self.t("sum_backup"), "~/.local/share/kova/backups/"),
            (self.t("sum_mode"), f"{C_AMBER}{BOLD}{self.t('mode_dry')}{RESET}" if self.dry_run else f"{C_GREEN}{BOLD}{self.t('mode_real')}{RESET}"),
        ]
        for lbl, val in rows_info:
            row_txt = f"  {C_MUTED}{lbl:<18}{RESET}  {C_WHITE}{val}{RESET}"
            body.append(f"{C_CYAN}│{RESET}{pad_vis(row_txt, inner_w)}{C_CYAN}│{RESET}")
        body.append(f"{C_CYAN}└{'─' * inner_w}┘{RESET}")
        return self.build_frame(body, self.t("footer_summary"))

    def handle_wizard_key(self, key):
        if key in ("q", "Q", "CTRL_C"):
            return "QUIT"

        if key in ("l", "L"):
            self.lang = "en" if self.lang == "pl" else "pl"
            return "OK"

        items = self.step_items()

        if key == "UP" and items:
            self.cursor = (self.cursor - 1) % len(items)
            return "OK"
        if key == "DOWN" and items:
            self.cursor = (self.cursor + 1) % len(items)
            return "OK"

        if key == "ESC":
            if self.step > 0:
                self.step -= 1
                self.cursor = 0
            return "OK"

        if self.step == 0:
            if key in ("SPACE", "ENTER"):
                self.lang = "pl" if self.cursor == 0 else "en"
                if key == "ENTER":
                    self.step = 1
                    self.cursor = 0 if self.device == "desktop" else 1
            return "OK"

        if self.step == 1:
            cur_id = items[self.cursor]
            if key in ("SPACE", "LEFT", "RIGHT"):
                if cur_id == "desktop":
                    self.device = "desktop"
                elif cur_id == "laptop":
                    self.device = "laptop"
                elif cur_id == "wm":
                    idx = self.wm_modes.index(self.wm)
                    delta = -1 if key == "LEFT" else 1
                    self.wm = self.wm_modes[(idx + delta) % len(self.wm_modes)]
                elif cur_id == "gpu":
                    idx = self.gpu_modes.index(self.gpu_mode)
                    delta = -1 if key == "LEFT" else 1
                    self.gpu_mode = self.gpu_modes[(idx + delta) % len(self.gpu_modes)]
                elif cur_id == "binpkg":
                    self.gentoo_binpkg = not self.gentoo_binpkg
            elif key == "ENTER":
                if cur_id in ("desktop", "laptop"):
                    self.device = cur_id
                self.step = 2
                self.cursor = ["crown", "island", "vertical", "pills"].index(self.bar_style)
            return "OK"

        if self.step == 2:
            cur_id = items[self.cursor]
            if key in ("SPACE", "LEFT", "RIGHT"):
                if cur_id in ("crown", "island", "vertical", "pills"):
                    self.bar_style = cur_id
                elif cur_id == "surface":
                    self.surface_mode = "solid" if self.surface_mode == "frosted" else "frosted"
            elif key == "ENTER":
                if cur_id in ("crown", "island", "vertical", "pills"):
                    self.bar_style = cur_id
                self.step = 3
                self.cursor = 0
            return "OK"

        if self.step == 3:
            cur_id = items[self.cursor]
            if key in ("SPACE", "LEFT", "RIGHT"):
                if cur_id == "deps" and key == "SPACE":
                    self.do_deps = not self.do_deps
                elif cur_id == "links" and key == "SPACE":
                    self.do_links = not self.do_links
                elif cur_id == "zsh" and key == "SPACE":
                    self.do_zsh = not self.do_zsh
                elif cur_id == "fastfetch" and key == "SPACE":
                    self.do_fastfetch = not self.do_fastfetch
                elif cur_id == "dm":
                    idx = self.dm_modes.index(self.login_manager)
                    delta = -1 if key == "LEFT" else 1
                    self.login_manager = self.dm_modes[(idx + delta) % len(self.dm_modes)]
            elif key == "ENTER":
                self.step = 4
                self.cursor = 0
            return "OK"

        if self.step == 4:
            if key in ("d", "D"):
                self.dry_run = not self.dry_run
            elif key == "ENTER":
                self.step = 5
                return "INSTALL"
            return "OK"

        return "OK"

    # ---- Live Animated Installation Screen ----
    def render_install_screen(self, stages, active_idx, pct, frame, total_elapsed, active_sub, logs, done=False, failed=False):
        cols, rows = self.term.size()
        w = min(84, max(64, cols - 6))
        body = []

        if done:
            title = self.t("inst_dry_title") if self.dry_run else self.t("inst_done_title")
            tcol = C_AMBER if self.dry_run else C_GREEN
        elif failed:
            title = "Installation finished with warnings"
            tcol = C_RED
        else:
            title = self.t("inst_title")
            tcol = C_WHITE

        t_right = f"{C_MUTED}{fmt_elapsed(total_elapsed)}{RESET}"
        t_left = f"{BOLD}{tcol}{title}{RESET}"
        gap = max(1, w - vis_len(t_left) - vis_len(t_right))
        body.append(f"{t_left}{' ' * gap}{t_right}")
        body.append("")

        # Left: Animated Pixel-Art Coffee Cup (18 cols) + Right: Stage Checklist
        cup_lines = render_coffee_cup(pct, frame)
        pct_str = f"{BOLD}{C_CYAN if not done else C_GREEN}{int(round(pct)):>3}%{RESET}"
        cup_col = cup_lines + [f"      {pct_str}      "]

        right_w = w - 24
        right_col = []
        for idx, st in enumerate(stages):
            state = st["state"]  # pending | running | done | skipped | warn
            dur = st.get("elapsed", 0.0)
            if state == "done":
                ic = f"{C_GREEN}✓{RESET}"
                lbl_col = C_TEXT
                t_s = f"{C_DIM}{fmt_elapsed(dur)}{RESET}"
            elif state == "running":
                ic = f"{C_AMBER}{SPINNER[frame % len(SPINNER)]}{RESET}"
                lbl_col = f"{BOLD}{C_WHITE}"
                t_s = f"{C_AMBER}{fmt_elapsed(dur)}{RESET}"
            elif state == "skipped":
                ic = f"{C_DIM}·{RESET}"
                lbl_col = C_DIM
                t_s = ""
            elif state == "warn":
                ic = f"{C_RED}!{RESET}"
                lbl_col = C_RED
                t_s = f"{C_DIM}{fmt_elapsed(dur)}{RESET}"
            else:
                ic = f"{C_DIM}○{RESET}"
                lbl_col = C_MUTED
                t_s = ""
            lhs = f"{ic} {lbl_col}{st['label']}{RESET}"
            g = max(1, right_w - vis_len(lhs) - vis_len(t_s))
            right_col.append(f"{lhs}{' ' * g}{t_s}")

        right_col.append("")
        if active_sub:
            for wl in wrap_plain(active_sub, right_w)[:2]:
                right_col.append(f"{C_CYAN}{wl}{RESET}")

        total_split = max(len(cup_col), len(right_col))
        for i in range(total_split):
            lc = cup_col[i] if i < len(cup_col) else (" " * 18)
            rc = right_col[i] if i < len(right_col) else ""
            body.append(f"  {pad_vis(lc, 18)}    {rc}")

        body.append("")
        body.append(f"{C_MUTED}{self.t('doing_now')}{RESET}")

        max_log_lines = max(5, rows - len(body) - 10)
        for raw_ln in logs[-max_log_lines:]:
            clean = strip_ansi(raw_ln).strip()
            if len(clean) > w:
                clean = clean[: w - 1] + "…"
            if clean.startswith("[OK]") or clean.startswith("✓"):
                body.append(f"{C_GREEN}{clean}{RESET}")
            elif clean.startswith("[WARN]") or clean.startswith("[dry-run]"):
                body.append(f"{C_AMBER}{clean}{RESET}")
            elif clean.startswith("[ERR]"):
                body.append(f"{C_RED}{clean}{RESET}")
            elif clean.startswith("▸") or clean.startswith("[INFO]"):
                body.append(f"{C_CYAN}{clean}{RESET}")
            else:
                body.append(f"{C_TEXT}{clean}{RESET}")

        if done:
            body.append("")
            for ln in wrap_plain(self.t("next_steps"), w):
                body.append(f"{C_AMBER}{ln}{RESET}")
            if self.sys["has_sddm"] and self.login_manager == "none" and not self.sys["sddm_installed"]:
                for ln in wrap_plain(self.t("sddm_tip"), w):
                    body.append(f"{C_MUTED}{ln}{RESET}")

        footer = self.t("footer_done") if done else self.t("footer_installing")
        return self.build_frame(body, footer)

    def _run_streamed_stage(self, cmd, env, stages, idx, pct_start, pct_end, logs, start_ts, active_sub):
        st = stages[idx]
        st["state"] = "running"
        st_start = time.monotonic()
        frame = 0
        proc = subprocess.Popen(
            cmd,
            stdin=subprocess.DEVNULL,
            stdout=subprocess.PIPE,
            stderr=subprocess.STDOUT,
            text=True,
            bufsize=1,
            env=env,
            start_new_session=True,
        )
        fd = proc.stdout.fileno()
        os.set_blocking(fd, False)
        buf = ""
        line_count = 0

        while True:
            now = time.monotonic()
            st["elapsed"] = now - st_start
            # Smoothly advance progress between pct_start and pct_end
            frac = min(0.94, line_count / 24.0) if line_count > 0 else min(0.5, (now - st_start) / 6.0)
            pct = pct_start + (pct_end - pct_start) * frac
            self.term.render(self.render_install_screen(stages, idx, pct, frame, now - start_ts, active_sub, logs))
            frame += 1

            r, _, _ = select.select([fd, self.term.fd], [], [], 0.09)
            if self.term.fd in r:
                k = self.term.read_key(0.0)
                if k == "CTRL_C":
                    try:
                        os.killpg(proc.pid, signal.SIGTERM)
                    except OSError:
                        proc.terminate()
                    raise KeyboardInterrupt()

            if fd in r:
                try:
                    chunk = os.read(fd, 4096).decode("utf-8", errors="ignore")
                except BlockingIOError:
                    chunk = ""
                if chunk:
                    buf += chunk.replace("\r", "\n")
                    while "\n" in buf:
                        ln, buf = buf.split("\n", 1)
                        ln = strip_ansi(ln).strip()
                        if ln:
                            logs.append(ln)
                            line_count += 1
                            if len(logs) > 200:
                                del logs[:100]
            if proc.poll() is not None:
                # Drain remaining output
                try:
                    rem = proc.stdout.read() or ""
                    for ln in (buf + rem).splitlines():
                        ln = strip_ansi(ln).strip()
                        if ln:
                            logs.append(ln)
                except Exception:
                    pass
                break

        st["elapsed"] = time.monotonic() - st_start
        st["state"] = "done" if proc.returncode == 0 else "warn"
        return proc.returncode

    def _apply_initial_kova_choices(self, logs):
        """Merge chosen language, device profile, bar style, surface & Fastfetch safely into state.json."""
        state_path = os.path.expanduser("~/.config/quickshell/state.json")
        bar_pos = "left" if self.bar_style == "vertical" else "top"
        bar_style_val = "crown" if self.bar_style == "vertical" else self.bar_style

        if self.dry_run:
            logs.append(f"[dry-run] state.json: lang={self.lang}, deviceType={self.device}, barStyle={bar_style_val}, barPosition={bar_pos}, glassMode={self.surface_mode}")
            if self.do_fastfetch:
                logs.append("[dry-run] qs-fastfetch apply kova --matugen 1")
            return 0

        try:
            data = {}
            if os.path.isfile(state_path):
                shutil.copy2(state_path, state_path + ".bak")
                with open(state_path, encoding="utf-8", errors="ignore") as f:
                    raw = json.load(f)
                if isinstance(raw, dict):
                    data = raw
            data["lang"] = self.lang
            data["deviceType"] = self.device
            data["barStyle"] = bar_style_val
            data["barPosition"] = bar_pos
            data["glassMode"] = self.surface_mode
            if self.surface_mode == "solid":
                data["blurPreset"] = "solid"
            os.makedirs(os.path.dirname(state_path), exist_ok=True)
            tmp = state_path + ".tmp"
            with open(tmp, "w", encoding="utf-8") as f:
                json.dump(data, f, indent=4, sort_keys=True)
                f.write("\n")
            os.replace(tmp, state_path)
            logs.append(f"[OK] Updated Kova preferences in {state_path}")
        except Exception as e:
            logs.append(f"[WARN] Could not update state.json: {e}")

        if self.do_fastfetch:
            ff_bin = os.path.expanduser("~/.local/bin/qs-fastfetch")
            if not os.path.isfile(ff_bin):
                ff_bin = os.path.join(REPO_DIR, "local/bin/qs-fastfetch")
            if os.path.isfile(ff_bin) and os.access(ff_bin, os.X_OK):
                r = subprocess.run([ff_bin, "apply", "kova", "--matugen", "1"], capture_output=True, text=True)
                if r.returncode == 0:
                    logs.append("[OK] Applied Fastfetch preset: Kova Branded (Matugen synced)")
                else:
                    logs.append("[WARN] Fastfetch preset skipped (fastfetch not ready yet)")
        return 0

    def _prepare_privileges(self):
        """Pre-authenticate sudo ONCE before brewing so pacman, Zsh chsh & SDDM/Ly stay 100% inside the TUI!"""
        needs_priv = (not self.dry_run) and (self.do_deps or self.do_zsh or self.login_manager != "none")
        if not needs_priv:
            return True, None

        priv = self.sys.get("priv_cmd") or ""
        if priv == "sudo":
            chk = subprocess.run(["sudo", "-n", "true"], stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)
            if chk.returncode != 0:
                self.term.leave()
                msg = (
                    "Wymagane jednorazowe hasło administratora (sudo) — reszta instalacji przebiegnie już w TUI"
                    if self.lang == "pl"
                    else "Administrator password required once (sudo) — installation will stay inside the Kova TUI"
                )
                print(f"\n{C_CYAN}{BOLD}── Kova: {msg} ──{RESET}\n")
                rc = subprocess.call(["sudo", "-v"])
                self.term.enter()
                if rc != 0:
                    return False, None

            stop_evt = threading.Event()
            def _keepalive():
                while not stop_evt.wait(45.0):
                    subprocess.run(["sudo", "-n", "-v"], stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)
            threading.Thread(target=_keepalive, daemon=True).start()
            return True, stop_evt

        if priv == "doas":
            # If doas has `persist` or `nopass` enabled, we can stream inside the TUI too
            chk = subprocess.run(["doas", "-n", "true"], stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)
            return (chk.returncode == 0), None

        return False, None

    def run_install(self):
        stages = [
            {"id": "probe",  "label": self.t("stage_probe"),  "state": "pending", "elapsed": 0.0},
            {"id": "deps",   "label": self.t("stage_deps"),   "state": "pending" if self.do_deps else "skipped", "elapsed": 0.0},
            {"id": "links",  "label": self.t("stage_links"),  "state": "pending" if self.do_links else "skipped", "elapsed": 0.0},
            {"id": "style",  "label": self.t("stage_style"),  "state": "pending", "elapsed": 0.0},
            {"id": "sddm",   "label": self.t("stage_sddm"),   "state": "pending" if self.login_manager != "none" else "skipped", "elapsed": 0.0},
            {"id": "verify", "label": self.t("stage_verify"), "state": "pending", "elapsed": 0.0},
        ]
        logs = []
        can_stream_priv, sudo_stop_evt = self._prepare_privileges()
        start_ts = time.monotonic()
        env = {**os.environ, "KOVA_FROM_INSTALLER": "1"}
        if self.sys.get("priv_cmd"):
            env["KOVA_PRIV_CMD"] = self.sys["priv_cmd"]

        try:
            # Stage 0: Quick environment check animation (0 -> 10%)
            stages[0]["state"] = "running"
            s0 = time.monotonic()
            logs.append(f"▸ Kova {self.version} · {self.sys['os_name']} ({self.sys['init']}) · GPU: {self.sys['gpu_label']}")
            logs.append(f"▸ Repo: {REPO_DIR}")
            for f in range(8):
                stages[0]["elapsed"] = time.monotonic() - s0
                self.term.render(self.render_install_screen(stages, 0, 2 + f, f, time.monotonic() - start_ts, f"{self.sys['os_name']} · {self.device}", logs))
                time.sleep(0.06)
            stages[0]["state"] = "done"

            # Stage 1: Dependencies (deps.sh) (10 -> 45%) — streams LIVE inside the TUI!
            if self.do_deps and os.path.isfile(DEPS_SH):
                deps_cmd = ["bash", DEPS_SH, "--yes", f"--{self.device}", "--wm", self.wm, "--gpu", self.gpu_mode]
                if self.sys["is_gentoo"] and self.gentoo_binpkg:
                    deps_cmd.append("--binpkg")
                if self.dry_run:
                    deps_cmd.append("--dry-run")
                    self._run_streamed_stage(deps_cmd, env, stages, 1, 10, 45, logs, start_ts, "deps.sh --dry-run")
                elif can_stream_priv:
                    self._run_streamed_stage(deps_cmd, env, stages, 1, 10, 45, logs, start_ts, "deps.sh (installing packages)")
                else:
                    # Fallback for non-persist doas: cleanly hand off TTY then resume TUI
                    stages[1]["state"] = "running"
                    s1 = time.monotonic()
                    self.term.leave()
                    print(f"\n{C_CYAN}{BOLD}── Kova: Running dependency manager (deps.sh) ──{RESET}\n")
                    rc = subprocess.call(deps_cmd, env=env)
                    print(f"\n{C_GREEN}── Returning to Kova TUI installer... ──{RESET}")
                    time.sleep(0.5)
                    self.term.enter()
                    stages[1]["elapsed"] = time.monotonic() - s1
                    stages[1]["state"] = "done" if rc == 0 else "warn"
                    logs.append("[OK] Dependency manager completed" if rc == 0 else f"[WARN] deps.sh exited with code {rc}")

            # Stage 2: Symlinks, backups & Zsh default shell via install.sh --no-tui --yes --skip-deps (45 -> 72%)
            if self.do_links:
                inst_cmd = ["bash", INSTALL_SH, "--no-tui", "--yes", "--skip-deps", f"--{self.device}", "--wm", self.wm, "--gpu", self.gpu_mode]
                if not self.do_zsh:
                    inst_cmd.append("--no-chsh")
                if self.dry_run:
                    inst_cmd.append("--dry-run")
                self._run_streamed_stage(inst_cmd, env, stages, 2, 45, 72, logs, start_ts, "install.sh (backup, symlinks & Zsh)")

            # Stage 3: Apply selected Kova bar style, surface, language & Fastfetch (72 -> 84%)
            stages[3]["state"] = "running"
            s3 = time.monotonic()
            self._apply_initial_kova_choices(logs)
            for f in range(8):
                stages[3]["elapsed"] = time.monotonic() - s3
                self.term.render(self.render_install_screen(stages, 3, 72 + f * 1.5, f, time.monotonic() - start_ts, f"{self.bar_style} · {self.surface_mode} · {self.lang}", logs))
                time.sleep(0.06)
            stages[3]["state"] = "done"

            # Stage 4: Optional Login Manager Setup (SDDM + Kova Qt6 Theme OR Ly TUI) (84 -> 92%) — streams inside TUI!
            if self.login_manager != "none":
                dm_cmd = ["bash", INSTALL_SH, "--only-dm", "--dm", self.login_manager]
                if self.sys["is_gentoo"] and self.gentoo_binpkg:
                    dm_cmd.append("--binpkg")
                if self.dry_run:
                    dm_cmd.append("--dry-run")
                    self._run_streamed_stage(dm_cmd, env, stages, 4, 84, 92, logs, start_ts, f"install.sh --only-dm --dm {self.login_manager}")
                elif can_stream_priv:
                    self._run_streamed_stage(dm_cmd, env, stages, 4, 84, 92, logs, start_ts, f"Setting up {self.login_manager.upper()} login manager")
                else:
                    stages[4]["state"] = "running"
                    s4 = time.monotonic()
                    self.term.leave()
                    print(f"\n{C_CYAN}{BOLD}── Kova: Setting up Login Manager ({self.login_manager.upper()}) ──{RESET}\n")
                    rc = subprocess.call(dm_cmd, env=env)
                    time.sleep(0.6)
                    self.term.enter()
                    stages[4]["elapsed"] = time.monotonic() - s4
                    stages[4]["state"] = "done" if rc == 0 else "warn"
                    logs.append(f"[OK] Login Manager ({self.login_manager.upper()}) configured" if rc == 0 else f"[WARN] Login Manager ({self.login_manager}) setup skipped or warned")

            # Stage 5: Final Runtime Verification via deps.sh --check-only (92 -> 100%)
            if os.path.isfile(DEPS_SH):
                self._run_streamed_stage(["bash", DEPS_SH, "--check-only", f"--{self.device}", "--wm", self.wm], env, stages, 5, 92, 100, logs, start_ts, "deps.sh --check-only")
            else:
                stages[5]["state"] = "done"
        finally:
            if sudo_stop_evt is not None:
                sudo_stop_evt.set()

        # Final 100% status screen (reflects actual stage failures cleanly!)
        any_failed = any(st["state"] == "fail" for st in stages)
        total_final = time.monotonic() - start_ts
        frame = 0
        while True:
            self.term.render(self.render_install_screen(stages, 5, 100.0, frame, total_final, "", logs, done=not any_failed, failed=any_failed))
            frame += 1
            k = self.term.read_key(0.16)
            if k in ("ENTER", "q", "Q", "ESC", "CTRL_C"):
                break

    def run(self):
        def _sig_handler(signum, frame):
            self.term.leave()
            sys.exit(130)

        signal.signal(signal.SIGINT, _sig_handler)
        signal.signal(signal.SIGTERM, _sig_handler)

        self.term.enter()
        try:
            while True:
                self.term.render(self.render_current_step(), self.build_corner_cup_overlays())
                key = self.term.read_key(0.18)
                self.anim_frame += 1
                if key is None:
                    continue
                res = self.handle_wizard_key(key)
                if res == "QUIT":
                    return 0
                if res == "INSTALL":
                    self.run_install()
                    return 0
        except KeyboardInterrupt:
            return 130
        finally:
            self.term.leave()


def parse_args():
    p = argparse.ArgumentParser(add_help=False)
    p.add_argument("--dry-run", action="store_true")
    p.add_argument("--skip-deps", "--configs-only", dest="skip_deps", action="store_true")
    p.add_argument("--desktop", "--pc", dest="device", action="store_const", const="desktop")
    p.add_argument("--laptop", dest="device", action="store_const", const="laptop")
    p.add_argument("--gpu", default="auto")
    p.add_argument("--wm", "--compositor", dest="wm", default="")
    p.add_argument("--skip-gpu", dest="gpu", action="store_const", const="none")
    p.add_argument("--binpkg", "--gentoo-binpkg", dest="binpkg", action="store_true")
    p.add_argument("--dm", "--login-manager", dest="dm", default="none")
    p.add_argument("--no-chsh", dest="no_chsh", action="store_true")
    known, _ = p.parse_known_args()
    return known


if __name__ == "__main__":
    sys.exit(KovaInstallerApp(parse_args()).run())
