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

    def test_bash_and_python_syntax_all_scripts(self):
        for rel in ("install.sh", "deps.sh", "get.sh", "uninstall.sh", "sync-from-system.sh"):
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
