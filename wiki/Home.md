# Welcome to the Kova Wiki

**Kova** is a lightweight, Material 3 Expressive Wayland desktop shell built for **Hyprland 0.57+ (Lua)**, **Niri**, and **Quickshell (Qt6/QML)** — designed around lazy-loaded overlays (`Loader { active: false }` when closed), dynamic **Matugen v4** color palettes, **~123–145 MB idle PSS RAM**, and **0% idle GPU**.

---

## Documentation Map

| Guide | What You'll Find |
| :--- | :--- |
| **[Installation](Installation)** | Arch/CachyOS `[kova]` pacman repo, local `makepkg -si`, one-liner `get.sh --wm hyprland\|niri`, Gentoo OpenRC/systemd, Fedora, openSUSE & NixOS |
| **[Multi-WM: Hyprland & Niri](Multi-WM-Hyprland-and-Niri)** | How `Compositor.qml` works, full Niri `kova.kdl` setup, and feature comparison matrix |
| **[Custom Widgets & Plugins](Custom-Widgets-and-Plugins)** | Developer guide for custom QML desktop widgets (`~/.config/kova/widgets/`), `manifest.json`, live `kova` API, hot-reload & error isolation |
| **[Kova Studio & Canvas](Kova-Studio-and-Canvas)** | Visual editing (`SUPER + Alt + W`), Depth Lockscreen & iOS 26 Clock Fonts, Editable Control Center, Theme Bundles & Gaming Hub |
| **[CLI & Troubleshooting](CLI-and-Troubleshooting)** | `kova-ctl`, `kova-init`, `kova-shell`, `kova-sddm`, `kova-update`, `--doctor`, and common fixes |

---

## Quick Links

- **Repository:** [github.com/kalugz/Kova](https://github.com/kalugz/Kova)
- **Website:** [kalugz.github.io/Kova](https://kalugz.github.io/Kova/)
- **Releases & Changelog:** [CHANGELOG.md](https://github.com/kalugz/Kova/blob/main/CHANGELOG.md)
- **Versioning Policy (SemVer 5.x.x):** [CONTRIBUTING.md](https://github.com/kalugz/Kova/blob/main/CONTRIBUTING.md)
- **Issues & Bug Reports:** [github.com/kalugz/Kova/issues](https://github.com/kalugz/Kova/issues) *(run `kova-ctl --doctor --copy` before filing!)*
