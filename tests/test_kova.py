#!/usr/bin/env python3
"""Automated unit tests & static regression gates for Kova v4.9.0+.

Uses Python stdlib `unittest` so it runs cleanly on any distro (with or without pytest):
  python3 -m unittest discover -s tests -v
"""

from __future__ import annotations

import importlib.machinery
import importlib.util
import json
import os
import re
import stat
import subprocess
import sys
import tempfile
import unittest

REPO_ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
BIN_DIR = os.path.join(REPO_ROOT, "local", "bin")
sys.path.insert(0, BIN_DIR)

import kova_common  # noqa: E402


def load_script_module(name: str, filename: str):
    """Import an extensionless executable Python script from local/bin/."""
    path = os.path.join(BIN_DIR, filename)
    loader = importlib.machinery.SourceFileLoader(name, path)
    spec = importlib.util.spec_from_loader(name, loader)
    assert spec is not None
    mod = importlib.util.module_from_spec(spec)
    loader.exec_module(mod)
    return mod


class TestKovaCommon(unittest.TestCase):
    def test_atomic_write_and_patch_state_preserves_existing(self):
        with tempfile.TemporaryDirectory() as td:
            sf = os.path.join(td, "state.json")
            kova_common.atomic_write_json(sf, {"mode": "dark", "barStyle": "crown"})
            ok = kova_common.patch_state({"mode": "light", "extra": 42}, state_file=sf)
            self.assertTrue(ok)
            data = kova_common.read_json_safe(sf)
            self.assertEqual(data["mode"], "light")
            self.assertEqual(data["barStyle"], "crown")
            self.assertEqual(data["extra"], 42)

    def test_patch_state_aborts_on_corrupt_json_without_wiping(self):
        with tempfile.TemporaryDirectory() as td:
            sf = os.path.join(td, "state.json")
            corrupt = '{"mode": "dark", "truncated": '
            with open(sf, "w", encoding="utf-8") as f:
                f.write(corrupt)
            ok = kova_common.patch_state({"mode": "light"}, state_file=sf)
            self.assertFalse(ok)
            with open(sf, "r", encoding="utf-8") as f:
                self.assertEqual(f.read(), corrupt)

    def test_is_path_within_blocks_traversal(self):
        with tempfile.TemporaryDirectory() as td:
            base = os.path.join(td, "base")
            os.makedirs(base)
            good = os.path.join(base, "sub", "file.png")
            bad = os.path.join(base, "..", "escape.png")
            self.assertTrue(kova_common.is_path_within(base, good))
            self.assertFalse(kova_common.is_path_within(base, bad))

    def test_pid_matches_cmdline_guards(self):
        self.assertFalse(kova_common.pid_matches_cmdline(-1, ("python3",)))
        self.assertFalse(kova_common.pid_matches_cmdline(0, ("python3",)))
        self.assertFalse(kova_common.pid_matches_cmdline(1, ("systemd", "init")))
        self.assertFalse(kova_common.pid_matches_cmdline(os.getpid(), ("python3",)))

    def test_runtime_dir_is_private_0700(self):
        with tempfile.TemporaryDirectory() as td:
            old = os.environ.get("XDG_RUNTIME_DIR")
            os.environ["XDG_RUNTIME_DIR"] = td
            try:
                rd = kova_common.get_runtime_dir("testsub")
                self.assertTrue(os.path.isdir(rd))
                mode = stat.S_IMODE(os.stat(rd).st_mode)
                self.assertEqual(mode, 0o700)
            finally:
                if old is None:
                    os.environ.pop("XDG_RUNTIME_DIR", None)
                else:
                    os.environ["XDG_RUNTIME_DIR"] = old


class TestBackendHelpers(unittest.TestCase):
    def test_qs_theme_strip_jsonc_preserves_strings(self):
        mod = load_script_module("qs_theme_mod", "qs-theme")
        raw = '''{
            // line comment
            "regex": "foo,}",
            "arr": "bar, ]", /* block comment */
            "list": [1, 2, ],
        }'''
        parsed = json.loads(mod._strip_jsonc(raw))
        self.assertEqual(parsed["regex"], "foo,}")
        self.assertEqual(parsed["arr"], "bar, ]")
        self.assertEqual(parsed["list"], [1, 2])

    def test_qs_theme_marked_block_clean_syntax(self):
        mod = load_script_module("qs_theme_mod2", "qs-theme")
        with tempfile.TemporaryDirectory() as td:
            cfg = os.path.join(td, "config")
            with open(cfg, "w", encoding="utf-8") as f:
                f.write("font-size = 12\ntheme = kova # kova-managed\n")
            mod._update_marked_line(cfg, "theme = kova", "kova-managed", True)
            with open(cfg, encoding="utf-8") as f:
                content = f.read()
            lines = content.splitlines()
            self.assertIn("theme = kova", lines)
            self.assertNotIn("theme = kova # kova-managed", lines)
            self.assertIn("# kova-managed-begin", lines)
            self.assertIn("# kova-managed-end", lines)
            # Disable removes block cleanly
            mod._update_marked_line(cfg, "", "kova-managed", False)
            with open(cfg, encoding="utf-8") as f:
                content_off = f.read()
            self.assertNotIn("theme = kova", content_off)
            self.assertIn("font-size = 12", content_off)

    def test_qs_eq_parse_gains_rejects_inf_nan(self):
        mod = load_script_module("qs_eq_mod", "qs-eq")
        gains = mod.parse_gains(["inf", "-inf", "nan", "15", "-20", "3.26", "bad"])
        self.assertEqual(len(gains), 10)
        self.assertEqual(gains[:7], [0.0, 0.0, 0.0, 12.0, -12.0, 3.5, 0.0])

    def test_qs_wallhaven_url_validation(self):
        mod = load_script_module("qs_wh_mod", "qs-wallhaven")
        self.assertTrue(mod._is_allowed_url("https://w.wallhaven.cc/full/ab/wallhaven-ab1234.jpg"))
        self.assertTrue(mod._is_allowed_url("https://th.wallhaven.cc/lg/ab/ab1234.jpg"))
        self.assertFalse(mod._is_allowed_url("file:///etc/passwd"))
        self.assertFalse(mod._is_allowed_url("http://wallhaven.cc/api/v1/search"))
        self.assertFalse(mod._is_allowed_url("https://evil.example.com/wall.jpg"))

    def test_qs_netbt_mac_validation(self):
        mod = load_script_module("qs_netbt_mod", "qs-netbt")
        self.assertTrue(mod.is_valid_mac("AA:BB:CC:DD:EE:FF"))
        self.assertFalse(mod.is_valid_mac("--help"))
        self.assertFalse(mod.is_valid_mac("not-a-mac"))

    def test_qs_disks_unescape_and_dev_validation(self):
        mod = load_script_module("qs_disks_mod", "qs-disks")
        self.assertEqual(mod._unescape_mount("/mnt/My\\040Drive\\011Tab"), "/mnt/My Drive\tTab")
        self.assertFalse(mod._valid_dev("/dev/../etc/passwd"))
        self.assertFalse(mod._valid_dev("/etc/passwd"))
        self.assertFalse(mod._valid_dev("/dev/nonexistent_kova_blk_999"))

    def test_qs_livewall_path_traversal_blocked(self):
        mod = load_script_module("qs_lw_mod", "qs-livewall")
        with tempfile.TemporaryDirectory() as td:
            item_dir = os.path.join(td, "workshop", "12345")
            os.makedirs(item_dir)
            secret = os.path.join(td, "secret.mp4")
            with open(secret, "w", encoding="utf-8") as f:
                f.write("x")
            self.assertEqual(mod._resolve_case_insensitive_file(item_dir, "../../secret.mp4"), "")
            self.assertEqual(mod._resolve_case_insensitive_file(item_dir, secret), "")
            good = os.path.join(item_dir, "Video.MP4")
            with open(good, "w", encoding="utf-8") as f:
                f.write("v")
            self.assertEqual(mod._resolve_case_insensitive_file(item_dir, "video.mp4"), good)

    def test_qs_fastfetch_ansi_parser_handles_complex_csi(self):
        mod = load_script_module("qs_ff_mod", "qs-fastfetch")
        html_out = mod.ansi_to_html("\x1b[?25h\x1b[1;2C\x1b[38;2;999;10;20mHello\x1b[0m")
        self.assertIn("Hello", html_out)
        self.assertIn("#ff0a14", html_out)


class TestRepoStaticGates(unittest.TestCase):
    def test_no_legacy_non_lua_hyprland_dispatches(self):
        legacy_re = re.compile(
            r'Hyprland\.dispatch\(\s*["\'](?:workspace|focuswindow|closewindow|movetoworkspacesilent)\b'
        )
        qs_root = os.path.join(REPO_ROOT, "config", "quickshell")
        offenders = []
        for rdir, _, files in os.walk(qs_root):
            for fn in files:
                if not fn.endswith(".qml"):
                    continue
                fp = os.path.join(rdir, fn)
                with open(fp, "r", encoding="utf-8") as f:
                    for idx, line in enumerate(f, 1):
                        if legacy_re.search(line):
                            offenders.append(f"{os.path.relpath(fp, REPO_ROOT)}:{idx}: {line.strip()}")
        self.assertEqual(offenders, [], "Found legacy non-Lua Hyprland.dispatch calls:\n" + "\n".join(offenders))

    def test_no_hardcoded_author_home_in_shipped_configs(self):
        checked_files = [
            "config/matugen/config.toml",
            "config/btop/btop.conf",
            "zshrc",
            "config/quickshell/services/I18n.qml",
        ]
        for rel in checked_files:
            fp = os.path.join(REPO_ROOT, rel)
            with open(fp, "r", encoding="utf-8") as f:
                text = f.read()
            self.assertNotIn("/home/kalugz", text, f"Hardcoded /home/kalugz found in {rel}")

    def test_i18n_en_pl_parity_and_valid_qml_keys(self):
        i18n_path = os.path.join(REPO_ROOT, "config", "quickshell", "services", "I18n.qml")
        with open(i18n_path, "r", encoding="utf-8") as f:
            lines = f.readlines()
        cur = None
        langs: dict[str, set[str]] = {}
        for line in lines:
            s = line.strip()
            m = re.match(r"^([a-z]{2}):\s*\{$", s)
            if m:
                cur = m.group(1)
                langs[cur] = set()
                continue
            if s.startswith("function "):
                cur = None
            if cur:
                km = re.match(r"^([A-Za-z0-9_]+)\s*:\s*[\"']", s)
                if km:
                    langs[cur].add(km.group(1))

        self.assertEqual(langs["en"], langs["pl"], "EN and PL I18n keys diverged")
        for lang_code in ("fr", "de", "es"):
            orphans = langs[lang_code] - langs["en"]
            self.assertEqual(orphans, set(), f"Orphan keys in {lang_code}: {orphans}")

        # Verify every literal I18n.t("key") across QML exists in en
        qs_root = os.path.join(REPO_ROOT, "config", "quickshell")
        missing = []
        for rdir, _, files in os.walk(qs_root):
            for fn in files:
                if not fn.endswith(".qml"):
                    continue
                fp = os.path.join(rdir, fn)
                with open(fp, "r", encoding="utf-8") as f:
                    for idx, line in enumerate(f, 1):
                        for m in re.finditer(r'I18n\.t\(\s*["\']([A-Za-z0-9_.-]+)["\']', line):
                            if m.group(1) not in langs["en"]:
                                missing.append(f"{os.path.relpath(fp, REPO_ROOT)}:{idx}: {m.group(1)}")
        self.assertEqual(missing, [], "Missing I18n keys referenced in QML:\n" + "\n".join(missing))

    def test_phase1_studio_canvas_lazy_and_lockscreen_safety(self):
        qs_root = os.path.join(REPO_ROOT, "config", "quickshell")

        # 1. Studio previews & HUD must be strictly lazy-loaded (0 MB idle RAM invariant)
        with open(os.path.join(qs_root, "components", "DesktopWidgets.qml"), "r", encoding="utf-8") as f:
            dw = f.read()
        self.assertIn("sourceComponent: StudioLockPreview", dw)
        self.assertIn("sourceComponent: StudioDockPreview", dw)
        self.assertIn("sourceComponent: DesktopEditHud", dw)
        self.assertIn('active: deskWin.isStudioHost && ShellState.studioEditTab === "lockscreen"', dw)
        self.assertIn('active: deskWin.isStudioHost && ShellState.studioEditTab === "dock"', dw)

        # 2. shell.qml must keep LockScreen mounted (never inside Loader) & hide Dock during Studio Canvas
        with open(os.path.join(qs_root, "shell.qml"), "r", encoding="utf-8") as f:
            sh = f.read()
        self.assertIn("LockScreen {}", sh)
        self.assertIn("!ShellState.desktopEditMode", sh)
        self.assertIn("function openStudioCanvas(", sh)

        # 3. LockScreen must preserve PAM fallback, Two-Stage Ambient Lock, Centered Hero Auth & shared DepthClockView
        with open(os.path.join(qs_root, "components", "LockScreen.qml"), "r", encoding="utf-8") as f:
            ls = f.read()
        self.assertIn('pam.config = "login"', ls)
        self.assertIn("property bool authStageOpen:", ls)
        self.assertIn("id: ambientKeyCatcher", ls)
        self.assertIn("id: heroAuthStage", ls)
        self.assertIn("id: clockDrawAnim", ls)
        self.assertIn("DepthClockView {", ls)
        self.assertIn("Keys.onEscapePressed: lockRoot.closeAuthStage()", ls)

        with open(os.path.join(qs_root, "components", "StretchClockCanvas.qml"), "r", encoding="utf-8") as f:
            sc = f.read()
        self.assertIn("property real drawProgress:", sc)
        self.assertIn("ctx.setLineDash(", sc)

        with open(os.path.join(qs_root, "components", "DepthClockView.qml"), "r", encoding="utf-8") as f:
            dc = f.read()
        self.assertIn("leftPadding: dClock.safePadX", dc)
        self.assertIn('"hairline"', dc)
        self.assertIn('"poster"', dc)
        self.assertIn('"ios26"', dc)
        self.assertIn("StretchClockCanvas", dc)

        # 4. ShellState unified snapshot must cover all 3 Studio Canvas domains + Desktop Depth Clock
        with open(os.path.join(qs_root, "services", "ShellState.qml"), "r", encoding="utf-8") as f:
            ss = f.read()
        for field in ("widgetShapesJson", "widgetOpacitiesJson", "widgetLocksJson", "lockAmbientStage", "desktopDepthClock", "lockDepthStretch", "resetStudioCurrentTab"):
            self.assertIn(field, ss)

        # 5. Notification image attachments must enforce Image.Ready guards (zero missing-texture!)
        for rel in ("components/NotificationToasts.qml", "components/ControlCenter.qml", "components/IslandControlCenter.qml"):
            with open(os.path.join(qs_root, rel), "r", encoding="utf-8") as f:
                txt = f.read()
            self.assertIn("NotificationService.safeImageUrl(", txt, f"Missing safeImageUrl guard in {rel}")
            self.assertIn("status === Image.Ready", txt, f"Missing Image.Ready guard in {rel}")

    def test_phase2_cc_tile_grid_and_launcher_categories(self):
        qs_root = os.path.join(REPO_ROOT, "config", "quickshell")

        # 1. ControlCenterTileGrid must lazy-load edit toolbar and add-tile palette
        with open(os.path.join(qs_root, "components", "ControlCenterTileGrid.qml"), "r", encoding="utf-8") as f:
            grid = f.read()
        self.assertIn("active: gridRoot.editMode", grid)
        self.assertIn("active: gridRoot.editMode && gridRoot.availableToAdd.length > 0", grid)
        self.assertIn("ShellState.toggleCcTileSpan(", grid)
        self.assertIn("ShellState.moveCcTile(", grid)

        # 2. Both ControlCenter & IslandControlCenter must host the editable grid
        for rel in ("components/ControlCenter.qml", "components/IslandControlCenter.qml"):
            with open(os.path.join(qs_root, rel), "r", encoding="utf-8") as f:
                txt = f.read()
            self.assertIn("ControlCenterTileGrid {", txt, f"Missing ControlCenterTileGrid in {rel}")
            self.assertIn("property bool ccEditMode:", txt, f"Missing ccEditMode in {rel}")

        # 3. ShellState must persist & mutate ccTilesJson and ccGridCols
        with open(os.path.join(qs_root, "services", "ShellState.qml"), "r", encoding="utf-8") as f:
            ss = f.read()
        for sym in ("ccTilesJson", "ccGridCols", "addCcTile", "removeCcTile", "moveCcTile", "toggleCcTileSpan", "resetCcTiles"):
            self.assertIn(sym, ss)

        # 4. AppLauncher must expose Most Used strip & smart Category filter pills
        with open(os.path.join(qs_root, "components", "AppLauncher.qml"), "r", encoding="utf-8") as f:
            al = f.read()
        for sym in ("classifyApp(", "mostUsedApps", "availableCategories", "cycleCategory("):
            self.assertIn(sym, al)

    def test_phase3_bundles_visual_styles_and_gaming_hub(self):
        qs_root = os.path.join(REPO_ROOT, "config", "quickshell")

        # 1. GameBar must be strictly lazy-loaded in shell.qml (0 MB idle RAM invariant)
        with open(os.path.join(qs_root, "shell.qml"), "r", encoding="utf-8") as f:
            sh = f.read()
        self.assertIn("sourceComponent: GameBar {", sh)
        self.assertIn("function toggleGameBar()", sh)
        self.assertIn("active: ShellState.gameBarOpen", sh)

        # 2. Keybind SUPER+SHIFT+G bound cleanly without colliding with SUPER+G (Notes)
        with open(os.path.join(REPO_ROOT, "config", "hypr", "modules", "binds.lua"), "r", encoding="utf-8") as f:
            bl = f.read()
        self.assertIn("toggleNotes", bl)
        self.assertIn("toggleGameBar", bl)

        # 3. ShellState must support 1-click theme bundles, revert, granular Gaming Hub & battery style
        with open(os.path.join(qs_root, "services", "ShellState.qml"), "r", encoding="utf-8") as f:
            ss = f.read()
        for sym in (
            "gameBarOpen", "toggleGameBar(", "applyThemeBundle(", "revertThemeBundle(",
            "applyGameModeHypr(", "gameKeepBlur", "gameKeepAnims", "gameKeepShadows",
            "gamePauseLiveWall", "barBatteryStyle", "bundleKeepWallColors", "hasPreBundleSnapshot",
        ):
            self.assertIn(sym, ss)

        # 4. All 7 workspace styles supported in both horizontal & vertical bars + Studio visual cards
        for rel in ("components/LiquidWorkspaces.qml", "components/VerticalBar.qml", "components/settings/Tab02PanelDock.qml"):
            with open(os.path.join(qs_root, rel), "r", encoding="utf-8") as f:
                txt = f.read()
            for st in ('"dots"', '"lines"', '"letters"', '"pacman"'):
                self.assertIn(st, txt, f"Missing workspace style {st} in {rel}")

        # 5. BatteryIndicator must support all 4 styles & lazy-load ring Canvas
        with open(os.path.join(qs_root, "components", "BatteryIndicator.qml"), "r", encoding="utf-8") as f:
            bi = f.read()
        for st in ('"pill"', '"ring"', '"bar"', '"icon"'):
            self.assertIn(st, bi)
        self.assertIn('active: batRoot.visible && batRoot.style === "ring"', bi)

        # 6. Tab00Appearance must host 1-click Theme Bundles + Revert; Tab09System hosts Gaming Hub
        with open(os.path.join(qs_root, "components", "settings", "Tab00Appearance.qml"), "r", encoding="utf-8") as f:
            t0 = f.read()
        self.assertIn("ShellState.applyThemeBundle(", t0)
        self.assertIn("ShellState.revertThemeBundle()", t0)

        with open(os.path.join(qs_root, "components", "settings", "Tab09System.qml"), "r", encoding="utf-8") as f:
            t9 = f.read()
        self.assertIn("ShellState.toggleGameBar()", t9)
        self.assertIn("ShellState.applyGameModeHypr()", t9)

    def test_phase4_peripherals_weather_calendar_and_wall_color(self):
        qs_root = os.path.join(REPO_ROOT, "config", "quickshell")

        # 1. PowerService peripheral batteries must poll strictly on-demand while Control Center is open
        with open(os.path.join(qs_root, "services", "PowerService.qml"), "r", encoding="utf-8") as f:
            ps = f.read()
        self.assertIn("property var peripheralBatteries:", ps)
        self.assertIn("running: ShellState.controlCenterOpen && !ShellState.lockScreenOpen", ps)
        self.assertIn("onControlCenterOpenChanged()", ps)

        for rel in ("components/ControlCenter.qml", "components/IslandControlCenter.qml"):
            with open(os.path.join(qs_root, rel), "r", encoding="utf-8") as f:
                txt = f.read()
            self.assertIn("PowerService.peripheralBatteries", txt, f"Missing peripheral batteries strip in {rel}")

        # 2. WeatherService + SolarArcWeather must expose Moon Phase, UV Index & Atmospheric Pressure
        with open(os.path.join(qs_root, "services", "WeatherService.qml"), "r", encoding="utf-8") as f:
            ws = f.read()
        for sym in ("surface_pressure", "uv_index", "uv_index_max", "moonInfo", "pressureHpa", "uvIndex"):
            self.assertIn(sym, ws)

        with open(os.path.join(qs_root, "components", "SolarArcWeather.qml"), "r", encoding="utf-8") as f:
            sw = f.read()
        for sym in ("WeatherService.moonInfo", "WeatherService.pressureHpa", "heroUv"):
            self.assertIn(sym, sw)

        # 3. CalendarService must be registered in qmldir and wired into MediaPopup & DesktopWidgets
        with open(os.path.join(qs_root, "services", "qmldir"), "r", encoding="utf-8") as f:
            qm = f.read()
        self.assertIn("singleton CalendarService 1.0 CalendarService.qml", qm)

        with open(os.path.join(qs_root, "services", "CalendarService.qml"), "r", encoding="utf-8") as f:
            cs = f.read()
        for sym in ("easterDate(", "holidaysForMonth(", "nextHolidayInMonth(", "Wielkanoc", "Thanksgiving"):
            self.assertIn(sym, cs)

        for rel in ("components/MediaPopup.qml", "components/DesktopWidgets.qml"):
            with open(os.path.join(qs_root, rel), "r", encoding="utf-8") as f:
                txt = f.read()
            self.assertIn("CalendarService.holidaysForMonth(", txt, f"Missing CalendarService in {rel}")

        # 4. Wallpaper-only color grading (qs-livewall + ShellState + WallpaperPicker)
        mod = load_script_module("qs_livewall_p4", "qs-livewall")
        self.assertEqual(mod._clamp_color(180), 100)
        self.assertEqual(mod._clamp_color(-250), -100)
        self.assertEqual(mod._clamp_color("bad"), 0)
        with tempfile.TemporaryDirectory() as td:
            with open(os.path.join(td, "project.json"), "w", encoding="utf-8") as f:
                json.dump({"general": {"properties": {"u_saturation": {"min": 0.0, "max": 2.0, "value": 1.0}}}}, f)
            props = mod._scene_color_props(td, 50, 0, 0)
            self.assertEqual(props, ["--set-property", "u_saturation=1.500"])

        with open(os.path.join(qs_root, "components", "WallpaperPicker.qml"), "r", encoding="utf-8") as f:
            wp = f.read()
        for sym in ("wallColorOpen", "ShellState.setWallpaperColor(", "ShellState.resetWallpaperColor()"):
            self.assertIn(sym, wp)

    def test_v5_pre_release_audit_fixes(self):
        qs_root = os.path.join(REPO_ROOT, "config", "quickshell")

        # 1. GameBar: no bottom clip, valid qs-capture full copy, Vibrance strength API, destruction cleanup
        with open(os.path.join(qs_root, "components", "GameBar.qml"), "r", encoding="utf-8") as f:
            gb = f.read()
        self.assertIn("gbCard.anchors.topMargin", gb)
        self.assertIn('"full", "copy"', gb)
        self.assertIn("ShellState.setScreenShaderStrength(", gb)
        self.assertIn("Component.onDestruction:", gb)

        # 2. PowerService exponential brightness read (-e4) & CC/LockScreen OSD guard
        with open(os.path.join(qs_root, "services", "PowerService.qml"), "r", encoding="utf-8") as f:
            ps = f.read()
        self.assertIn("'-e4', '-m'", ps)
        self.assertIn("ShellState.controlCenterOpen || ShellState.lockScreenOpen", ps)

        # 3. MediaService smoothPosition fallback & player exit reset
        with open(os.path.join(qs_root, "services", "MediaService.qml"), "r", encoding="utf-8") as f:
            ms = f.read()
        self.assertIn("selectedPlayerKey", ms)
        self.assertIn("if (!smoothTicker.running)", ms)

        # 4. SystemStatsService declarative backoff (no imperative statsStream.running = true zombie leak)
        with open(os.path.join(qs_root, "services", "SystemStatsService.qml"), "r", encoding="utf-8") as f:
            sysmon = f.read()
        self.assertIn("_backoffPause", sysmon)
        self.assertNotIn("statsStream.running = true", sysmon)

        # 5. DesktopWidgets lazy-loading (Widgets 1-8 behind Loader)
        with open(os.path.join(qs_root, "components", "DesktopWidgets.qml"), "r", encoding="utf-8") as f:
            dw = f.read()
        for key in ("ShellState.wClock", "ShellState.wWeather", "ShellState.wMedia", "ShellState.wStats", "ShellState.wNotes", "ShellState.wCalendar", "ShellState.wCountdown", "ShellState.wQuickLaunch"):
            self.assertIn(f"active: {key}", dw)

        # 6. RoundedImage skips decoding when hidden; Bar lazy-loads CrownBarSurface & islandNotch
        with open(os.path.join(qs_root, "components", "RoundedImage.qml"), "r", encoding="utf-8") as f:
            ri = f.read()
        self.assertIn('root.visible ? root.source : ""', ri)

        with open(os.path.join(qs_root, "components", "Bar.qml"), "r", encoding="utf-8") as f:
            bar = f.read()
        self.assertIn("id: islandNotchLoader", bar)
        self.assertIn("CrownBarSurface {", bar)
        self.assertIn("implicitHeight: expandedSurface", bar)
        self.assertIn(": baseBarH", bar)

        with open(os.path.join(qs_root, "components", "VerticalBar.qml"), "r", encoding="utf-8") as f:
            vbar = f.read()
        self.assertIn("implicitWidth: hasActiveDrawer ? (barW + 592) : baseBarW", vbar)

        with open(os.path.join(REPO_ROOT, "config", "hypr", "modules", "rules.lua"), "r", encoding="utf-8") as f:
            rl = f.read()
        self.assertIn("quickshell-desktop-no-blur", rl)
        self.assertIn("spotify-opaque", rl)

        # Desktop lyrics animation target fix + big clock font picker wiring
        self.assertIn("target: deskLyricBox", dw)
        self.assertIn("KaraokeLine {", dw)
        with open(os.path.join(qs_root, "components", "DepthClockView.qml"), "r", encoding="utf-8") as f:
            dcv = f.read()
        self.assertIn("ShellState.lockClockFont", dcv)

        # 7. ShellState monitor fallback helper + lockTransitioning IPC guard
        with open(os.path.join(qs_root, "services", "ShellState.qml"), "r", encoding="utf-8") as f:
            ss = f.read()
        self.assertIn("function resolveScreenName(", ss)
        self.assertIn("function reopenLauncher(", ss)
        self.assertIn("lockClockFont", ss)
        self.assertIn("lockClockWeight", ss)
        self.assertIn("clockFontPresets", ss)
        with open(os.path.join(qs_root, "components", "ClockFontPicker.qml"), "r", encoding="utf-8") as f:
            cfp = f.read()
        self.assertIn("preset:stencil", cfp)
        self.assertIn("wedgeCanvas", cfp)
        with open(os.path.join(qs_root, "components", "StretchClockCanvas.qml"), "r", encoding="utf-8") as f:
            scc = f.read()
        self.assertIn("carveStencilCuts", scc)
        self.assertIn("property real weight:", scc)
        with open(os.path.join(qs_root, "shell.qml"), "r", encoding="utf-8") as f:
            sh = f.read()
        self.assertIn("ShellState.lockTransitioning", sh)
        self.assertIn("ShellState.resolveScreenName(", sh)

        # 8. Backend safety & optimization gates
        with open(os.path.join(BIN_DIR, "qs-depth"), "r", encoding="utf-8") as f:
            qd = f.read()
        self.assertIn("ImageChops.subtract", qd)
        self.assertIn("Missing python3-pillow", qd)

        with open(os.path.join(BIN_DIR, "qs-display"), "r", encoding="utf-8") as f:
            qdisp = f.read()
        self.assertIn("None of this profile's active monitors are currently connected", qdisp)

        with open(os.path.join(BIN_DIR, "qs-hypr-sync"), "r", encoding="utf-8") as f:
            qhs = f.read()
        self.assertNotIn("if False else", qhs)
        self.assertIn("atomic_write_text(", qhs)

        with open(os.path.join(BIN_DIR, "qs-disks"), "r", encoding="utf-8") as f:
            qdk = f.read()
        self.assertIn('fstype != "crypto_LUKS"', qdk)

        # 9. README valid HTML tag
        with open(os.path.join(REPO_ROOT, "README.md"), "r", encoding="utf-8") as f:
            rd = f.read()
        self.assertNotIn("<<div", rd)

    def test_v502_aur_packaging_system_paths_and_semver(self):
        # 1. kova_common system-path fallback resolvers
        resolved_ctl = kova_common.resolve_bin("kova-ctl", os.path.join(BIN_DIR, "kova-ctl"))
        self.assertTrue(os.path.isfile(resolved_ctl), f"resolve_bin failed: {resolved_ctl}")
        resolved_ver = kova_common.resolve_data_file("VERSION")
        self.assertTrue(os.path.isfile(resolved_ver), f"resolve_data_file failed: {resolved_ver}")
        resolved_logo = kova_common.resolve_data_file(
            "config", "fastfetch", "kova-cup.txt",
            user_config_rel=("fastfetch", "kova-cup.txt"),
        )
        self.assertTrue(os.path.isfile(resolved_logo), f"resolve_data_file logo failed: {resolved_logo}")

        # 2. Every Python script importing kova_common must include /usr/share/kova/lib fallback
        for fn in sorted(os.listdir(BIN_DIR)):
            fp = os.path.join(BIN_DIR, fn)
            if not os.path.isfile(fp) or fn == "kova_common.py" or fn.endswith(".pyc"):
                continue
            with open(fp, "r", encoding="utf-8", errors="ignore") as f:
                src = f.read()
            if "from kova_common import" in src or "import kova_common" in src:
                self.assertIn("/usr/share/kova/lib", src, f"{fn} imports kova_common without /usr/share/kova/lib fallback")

        # 3. Zero hardcoded ~/.local/bin paths in QML outside ShellState.qml's binDir resolver
        qs_root = os.path.join(REPO_ROOT, "config", "quickshell")
        for root_dir, _, files in os.walk(qs_root):
            for fn in files:
                if not fn.endswith(".qml"):
                    continue
                fp = os.path.join(root_dir, fn)
                rel = os.path.relpath(fp, qs_root)
                with open(fp, "r", encoding="utf-8") as f:
                    txt = f.read()
                if rel == os.path.join("services", "ShellState.qml"):
                    self.assertIn("function bin(name)", txt)
                    self.assertIn("function userDataPath(relPath)", txt)
                    self.assertIn("property Process binProbeProc:", txt)
                    self.assertNotIn('Quickshell.env("HOME") + "/.local/bin/', txt)
                else:
                    self.assertNotIn(".local/bin", txt, f"Hardcoded .local/bin leak in {rel}")

        # 4. System-path fallbacks in UpdateService, CheatSheet, MediaService, and Hyprland Lua
        with open(os.path.join(qs_root, "services", "UpdateService.qml"), "r", encoding="utf-8") as f:
            self.assertIn("/usr/share/kova/VERSION", f.read())
        with open(os.path.join(qs_root, "components", "CheatSheet.qml"), "r", encoding="utf-8") as f:
            self.assertIn("/usr/share/kova/config/hypr/modules/binds.lua", f.read())
        with open(os.path.join(qs_root, "services", "MediaService.qml"), "r", encoding="utf-8") as f:
            self.assertIn("/usr/share/kova/config/quickshell/cava.conf", f.read())
        for lua_rel in ("appearance.lua", "input.lua"):
            with open(os.path.join(REPO_ROOT, "config", "hypr", "modules", lua_rel), "r", encoding="utf-8") as f:
                self.assertIn("/usr/share/kova/config/quickshell/state.json", f.read())
        with open(os.path.join(REPO_ROOT, "config", "hypr", "modules", "binds.lua"), "r", encoding="utf-8") as f:
            bl = f.read()
            self.assertIn("local function kbin(name)", bl)
            self.assertNotIn('"~/.local/bin/', bl)

        # 5. AUR PKGBUILDs & install hooks exist, install to /usr/share/kova + /usr/bin, never touch ~/.config
        for pkg_dir in ("kova-shell", "kova-shell-git"):
            pkgbuild = os.path.join(REPO_ROOT, "packaging", "aur", pkg_dir, "PKGBUILD")
            inst = os.path.join(REPO_ROOT, "packaging", "aur", pkg_dir, "kova-shell.install")
            self.assertTrue(os.path.isfile(pkgbuild), f"Missing {pkgbuild}")
            self.assertTrue(os.path.isfile(inst), f"Missing {inst}")
            with open(pkgbuild, "r", encoding="utf-8") as f:
                pb = f.read()
            self.assertIn("/usr/share/kova", pb)
            self.assertIn("/usr/bin/", pb)
            self.assertIn("kova-shell.install", pb)
            self.assertNotIn("~/.config", pb)
            with open(inst, "r", encoding="utf-8") as f:
                ih = f.read()
            self.assertIn("post_install()", ih)
            self.assertIn("post_upgrade()", ih)
            self.assertIn("kova-init", ih)
            # Ensure install hook never writes to user home/config
            for bad in ("cp ", "mv ", "mkdir ", "ln ", "rm "):
                self.assertNotIn(bad, ih, f"{inst} must not execute filesystem writes ({bad.strip()})")

        # 6. Keep a Changelog & SemVer 5.x.x policy checks
        with open(os.path.join(REPO_ROOT, "CHANGELOG.md"), "r", encoding="utf-8") as f:
            cl = f.read()
        for hdr in ("Keep a Changelog", "## [Unreleased]", "## [5.0.1]", "## [5.0.0]"):
            self.assertIn(hdr, cl)
        with open(os.path.join(REPO_ROOT, "CONTRIBUTING.md"), "r", encoding="utf-8") as f:
            ct = f.read()
        for tok in ("5.0.x", "5.1.0", "6.0.0", "Niri", "plugin"):
            self.assertIn(tok, ct)

    def test_v51_multi_wm_compositor_and_plugin_system(self):
        qs_root = os.path.join(REPO_ROOT, "config", "quickshell")

        # 1. qmldir registers both Compositor and PluginManager singletons
        with open(os.path.join(qs_root, "services", "qmldir"), "r", encoding="utf-8") as f:
            qm = f.read()
        self.assertIn("singleton Compositor 1.0 Compositor.qml", qm)
        self.assertIn("singleton PluginManager 1.0 PluginManager.qml", qm)

        # 2. Quickshell.Hyprland MUST be strictly isolated inside services/compositors/hyprland.qml
        allowed_hypr = os.path.join("services", "compositors", "hyprland.qml")
        for root_dir, _, files in os.walk(qs_root):
            for fn in files:
                if not fn.endswith(".qml"):
                    continue
                fp = os.path.join(root_dir, fn)
                rel = os.path.relpath(fp, qs_root)
                with open(fp, "r", encoding="utf-8") as f:
                    txt = f.read()
                if rel == allowed_hypr:
                    self.assertIn("import Quickshell.Hyprland", txt)
                else:
                    self.assertNotIn("Quickshell.Hyprland", txt, f"Direct Quickshell.Hyprland import leaked into {rel}")
                    self.assertIsNone(re.search(r"\bHyprland\.", txt), f"Direct Hyprland.* reference leaked into {rel}")

        # 3. Compositor.qml lazy Loader & common API contract
        with open(os.path.join(qs_root, "services", "Compositor.qml"), "r", encoding="utf-8") as f:
            comp = f.read()
        for sym in (
            "HYPRLAND_INSTANCE_SIGNATURE", "NIRI_SOCKET",
            'Qt.resolvedUrl("compositors/" + root.name + ".qml")',
            "readonly property var workspaces:",
            "readonly property int activeWorkspaceId:",
            "readonly property string activeWindowTitle:",
            "readonly property string activeWindowClass:",
            "function focusWorkspace(id)",
            "function dispatch(actionOrCmd)",
        ):
            self.assertIn(sym, comp)

        # 4. Niri backend uses push-driven event-stream (zero polling) and focus-workspace action
        with open(os.path.join(qs_root, "services", "compositors", "niri.qml"), "r", encoding="utf-8") as f:
            niri = f.read()
        for sym in (
            '"niri", "msg", "--json", "event-stream"',
            '"niri", "msg", "action", "focus-workspace"',
            "WorkspacesChanged", "WorkspaceActivated", "WindowsChanged", "WindowFocusChanged",
        ):
            self.assertIn(sym, niri)

        # 5. Hyprland-only calls in ShellState guarded by Compositor.isHyprland
        with open(os.path.join(qs_root, "services", "ShellState.qml"), "r", encoding="utf-8") as f:
            ss = f.read()
        for sym in ("Compositor.isHyprland", "customWidgetsJson", "isPluginWidgetKey(", "activeCustomWidgetCount"):
            self.assertIn(sym, ss)

        # 6. PluginManager, DesktopWidgets error-isolated Loader, and Studio Canvas HUD integration
        with open(os.path.join(qs_root, "services", "PluginManager.qml"), "r", encoding="utf-8") as f:
            pm = f.read()
        for sym in ("/kova/widgets", "/usr/share/kova/widgets", "entry escapes plugin directory", "buildPluginApi("):
            self.assertIn(sym, pm)

        with open(os.path.join(qs_root, "components", "DesktopWidgets.qml"), "r", encoding="utf-8") as f:
            dw = f.read()
        for sym in ("activePluginManifests", "Loader.Error", "PluginManager.buildPluginApi("):
            self.assertIn(sym, dw)

        with open(os.path.join(qs_root, "components", "DesktopEditHud.qml"), "r", encoding="utf-8") as f:
            hud = f.read()
        for sym in ("Custom Plugins", "PluginManager.reload()", "PluginManager.plugins"):
            self.assertIn(sym, hud)

        # 7. Example hello-kova plugin manifest & QML entry validity
        ex_dir = os.path.join(REPO_ROOT, "examples", "widgets", "hello-kova")
        mf_path = os.path.join(ex_dir, "manifest.json")
        self.assertTrue(os.path.isfile(mf_path))
        with open(mf_path, "r", encoding="utf-8") as f:
            mf = json.load(f)
        for req in ("id", "name", "version", "author", "entry", "defaultWidth", "defaultHeight", "description"):
            self.assertIn(req, mf)
        entry_fp = os.path.join(ex_dir, mf["entry"])
        self.assertTrue(os.path.isfile(entry_fp))
        with open(entry_fp, "r", encoding="utf-8") as f:
            w_qml = f.read()
        self.assertIn("property var kova:", w_qml)
        self.assertIn("kova.theme", w_qml)
        self.assertIn("kova.compositor", w_qml)

        # 8. Installer --wm niri support, Arch pacman [kova] repo workflow & GitHub Wiki sources
        self.assertTrue(os.path.isfile(os.path.join(REPO_ROOT, "config", "niri", "kova.kdl")))
        for script_rel in ("install.sh", "deps.sh", "local/bin/kova-init", "scripts/kova-tui-installer.py"):
            with open(os.path.join(REPO_ROOT, script_rel), "r", encoding="utf-8") as f:
                txt = f.read()
            self.assertIn("--wm", txt, f"Missing --wm option in {script_rel}")
            self.assertIn("niri", txt, f"Missing niri handling in {script_rel}")

        for wf in (".github/workflows/arch-repo.yml", ".github/workflows/sync-wiki.yml"):
            self.assertTrue(os.path.isfile(os.path.join(REPO_ROOT, wf)), f"Missing workflow {wf}")
        with open(os.path.join(REPO_ROOT, "packaging", "aur", "kova-shell", "PKGBUILD"), "r", encoding="utf-8") as f:
            pb = f.read()
        self.assertIn("'niri:", pb)
        self.assertIn("'hyprland:", pb)
        for page in (
            "Home.md", "_Sidebar.md", "Installation.md",
            "Multi-WM-Hyprland-and-Niri.md", "Custom-Widgets-and-Plugins.md",
            "Kova-Studio-and-Canvas.md", "CLI-and-Troubleshooting.md",
        ):
            self.assertTrue(os.path.isfile(os.path.join(REPO_ROOT, "wiki", page)), f"Missing wiki/{page}")

    def test_bash_and_python_syntax_all_scripts(self):
        for rel in (
            "install.sh", "deps.sh", "get.sh", "uninstall.sh", "sync-from-system.sh",
            "packaging/aur/kova-shell/PKGBUILD",
            "packaging/aur/kova-shell/kova-shell.install",
            "packaging/aur/kova-shell-git/PKGBUILD",
            "packaging/aur/kova-shell-git/kova-shell.install",
        ):
            r = subprocess.run(["bash", "-n", os.path.join(REPO_ROOT, rel)], capture_output=True, text=True)
            self.assertEqual(r.returncode, 0, f"bash -n failed for {rel}: {r.stderr}")

        for fn in sorted(os.listdir(BIN_DIR)):
            fp = os.path.join(BIN_DIR, fn)
            if not os.path.isfile(fp) or fn.endswith(".pyc"):
                continue
            with open(fp, "rb") as f:
                head = f.read(80)
            if b"python" in head or fn.endswith(".py"):
                r = subprocess.run([sys.executable, "-m", "py_compile", fp], capture_output=True, text=True)
                self.assertEqual(r.returncode, 0, f"py_compile failed for {fn}: {r.stderr}")
            elif b"bash" in head or b"/bin/sh" in head:
                r = subprocess.run(["bash", "-n", fp], capture_output=True, text=True)
                self.assertEqual(r.returncode, 0, f"bash -n failed for {fn}: {r.stderr}")


if __name__ == "__main__":
    unittest.main()
