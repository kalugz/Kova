# Contributing to Kova

Thanks for helping improve **Kova**! Keeping Kova lightweight (~123–145 MB PSS, 0% idle GPU), portable across Linux distributions, and clean to maintain is our top priority.

---

## Versioning Policy (Semantic Versioning `5.x.x`)

Kova follows [Semantic Versioning 2.0.0](https://semver.org/spec/v2.0.0.html) and documents every release in [CHANGELOG.md](CHANGELOG.md) using the [Keep a Changelog](https://keepachangelog.com/en/1.1.0/) format.

| Version Line | Scope & Guarantees |
| :--- | :--- |
| **`5.0.x` (Patch)** | Bugfixes, multi-monitor edge cases, memory/GPU optimizations, packaging/system-path compatibility fixes, and small UI polish. Strictly backwards-compatible drop-in updates. |
| **`5.1.0` / `5.x.0` (Minor)** | Backwards-compatible new features, including planned **multi-WM support** (e.g., **Niri** and other Wayland compositors), a **QML plugin system**, new Studio modules, and widgets. Existing `state.json` configs continue working seamlessly. |
| **`6.0.0` (Major)** | Breaking changes to configuration schemas (`state.json` / Hyprland Lua layout), CLI/IPC contracts, or QML plugin APIs — always accompanied by migration notes. |

### Canonical Version Locations

When cutting a new release (`vX.Y.Z`), keep these files in sync:

1. `VERSION` — single source of truth read by Quickshell (`UpdateService.qml`), `install.sh`, `kova-ctl`, `kova-init`, and `scripts/kova-tui-installer.py`.
2. `sddm/kova/metadata.desktop` (`Version=X.Y.Z`) — SDDM Qt6 theme manifest.
3. `packaging/aur/kova-shell/PKGBUILD` (`pkgver=X.Y.Z`, `pkgrel=1`, plus `updpkgsums` & `makepkg --printsrcinfo > .SRCINFO` after tagging on GitHub).
4. `CHANGELOG.md` — move entries from `[Unreleased]` into `## [X.Y.Z] - YYYY-MM-DD` and update the bottom compare links.

---

## Engineering Guidelines

- **Zero idle RAM & GPU overhead:** Mount popups, editors, overlays, and optional widgets strictly under `Loader { active: ... }` so closed surfaces allocate `0 MB` RAM and run `0` timers/processes in the background.
- **System-path & AUR portability:** Never hardcode `~/.local/bin/...` or personal `/home/<user>` paths in QML, Lua, or scripts.
  - In QML: use `ShellState.bin("<tool>")` and `ShellState.userDataPath("<file>")`.
  - In Python scripts: use `resolve_bin()` / `resolve_data_file()` from `kova_common.py` (with `/usr/share/kova/lib` on `sys.path`).
  - In Bash/Lua: check user config/bin first (`~/.config/...`, `~/.local/bin/...`), then fall back to `/usr/share/kova/...` and `/usr/bin/...`.
- **Atomic state writes:** Always mutate `state.json` through `kova_common.patch_state()` (flock-protected atomic writes) in backend scripts.

---

## Running Checks Before Opening a PR

```bash
# 1. Automated unit tests & static regression gates
python3 -m unittest discover -s tests -v

# 2. Shell script & AUR PKGBUILD syntax check
bash -n install.sh deps.sh uninstall.sh sync-from-system.sh \
  local/bin/kova-init local/bin/kova-shell local/bin/kova-update local/bin/rice-theme \
  packaging/aur/kova-shell/PKGBUILD packaging/aur/kova-shell/kova-shell.install \
  packaging/aur/kova-shell-git/PKGBUILD packaging/aur/kova-shell-git/kova-shell.install

# 3. QML static check (if qt6-declarative / qmllint is installed)
qmllint --bare config/quickshell/services/*.qml config/quickshell/components/*.qml
```
