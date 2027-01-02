#!/usr/bin/env python3
"""Shared stdlib helpers for Kova backend scripts (v5.0).

Provides:
- Atomic file writes (`NamedTemporaryFile` + `fsync` + `os.replace`)
- Lock-protected `patch_state()` that refuses to wipe `state.json` on parse errors
- Private `$XDG_RUNTIME_DIR/kova` (`0700`) runtime directory management
- User-first -> system (`/usr/share/kova`, `/usr/bin`) path resolution for AUR & git installs
- Safe PID ownership + `/proc/<pid>/cmdline` verification before signaling
- Canonical path containment checks (`realpath` + `commonpath`)
- Consistent `LC_ALL=C` subprocess execution and safe `notify-send`
"""

from __future__ import annotations

import fcntl
import json
import os
import shutil
import subprocess
import tempfile
from typing import Any, Iterable

HOME = os.path.expanduser("~")
XDG_CONFIG_HOME = os.environ.get("XDG_CONFIG_HOME") or os.path.join(HOME, ".config")
USER_BIN_DIR = os.path.join(HOME, ".local", "bin")
SYSTEM_DATA_DIR = os.environ.get("KOVA_SYSTEM_DATA_DIR") or "/usr/share/kova"
SYSTEM_LIB_DIR = os.path.join(SYSTEM_DATA_DIR, "lib")
SYSTEM_BIN_DIR = "/usr/bin"
DEFAULT_STATE_FILE = os.path.join(XDG_CONFIG_HOME, "quickshell", "state.json")


def resolve_bin(name: str, caller_file: str | None = None) -> str:
    """Resolve a Kova executable: ~/.local/bin -> sibling dir -> PATH -> /usr/bin."""
    clean = os.path.basename(str(name or "").strip())
    if not clean:
        return ""
    candidates: list[str] = [os.path.join(USER_BIN_DIR, clean)]
    if caller_file:
        candidates.append(os.path.join(os.path.dirname(os.path.realpath(caller_file)), clean))
    which_hit = shutil.which(clean)
    if which_hit:
        candidates.append(which_hit)
    candidates.append(os.path.join(SYSTEM_BIN_DIR, clean))
    for cand in candidates:
        if cand and os.path.isfile(cand) and os.access(cand, os.X_OK):
            return cand
    return candidates[0]


def resolve_data_file(*rel_parts: str, user_config_rel: tuple[str, ...] | None = None) -> str:
    """Resolve a Kova asset/config file: user ~/.config -> git repo -> /usr/share/kova."""
    candidates: list[str] = []
    if user_config_rel:
        candidates.append(os.path.join(XDG_CONFIG_HOME, *user_config_rel))
    # Git checkout root when running from ~/Kova/local/bin/kova_common.py
    repo_cand = os.path.dirname(os.path.dirname(os.path.dirname(os.path.realpath(__file__))))
    if os.path.isfile(os.path.join(repo_cand, "VERSION")):
        candidates.append(os.path.join(repo_cand, *rel_parts))
    candidates.append(os.path.join(SYSTEM_DATA_DIR, *rel_parts))
    for cand in candidates:
        if os.path.exists(cand):
            return cand
    return candidates[0] if candidates else os.path.join(SYSTEM_DATA_DIR, *rel_parts)


def resolve_state_read_file(state_file: str = DEFAULT_STATE_FILE) -> str:
    """Return user state.json when present, else fall back to /usr/share/kova defaults (read-only)."""
    user_path = os.path.expanduser(state_file)
    if os.path.isfile(user_path):
        return user_path
    sys_path = os.path.join(SYSTEM_DATA_DIR, "config", "quickshell", "state.json")
    if os.path.isfile(sys_path):
        return sys_path
    return user_path


def get_runtime_dir(subdir: str = "") -> str:
    """Return a user-private (0700) runtime directory under XDG_RUNTIME_DIR (or ~/.cache/kova)."""
    base = os.environ.get("XDG_RUNTIME_DIR") or os.path.join(HOME, ".cache")
    root = os.path.join(base, "kova")
    target = os.path.join(root, subdir) if subdir else root
    os.makedirs(target, mode=0o700, exist_ok=True)
    try:
        os.chmod(root, 0o700)
        os.chmod(target, 0o700)
    except OSError:
        pass
    return target


def is_path_within(base_dir: str, candidate_path: str) -> bool:
    """Return True iff realpath(candidate_path) stays strictly inside realpath(base_dir)."""
    try:
        real_base = os.path.realpath(base_dir)
        real_cand = os.path.realpath(candidate_path)
        return os.path.commonpath([real_base, real_cand]) == real_base
    except (ValueError, OSError):
        return False


def read_json_safe(path: str, default: Any = None) -> Any:
    """Read and parse a JSON file safely, returning `default` on missing/corrupt files."""
    if default is None:
        default = {}
    if not path or not os.path.isfile(path):
        return default
    try:
        with open(path, "r", encoding="utf-8", errors="ignore") as f:
            return json.load(f)
    except Exception:
        return default


def atomic_write_text(path: str, content: str, mode: int | None = None) -> None:
    """Write text atomically via temp file in target directory + fsync + os.replace."""
    abs_path = os.path.abspath(os.path.expanduser(path))
    parent = os.path.dirname(abs_path)
    if parent:
        os.makedirs(parent, exist_ok=True)
    fd, tmp_path = tempfile.mkstemp(prefix=".kova-tmp-", dir=parent or ".")
    try:
        with os.fdopen(fd, "w", encoding="utf-8") as f:
            f.write(content)
            f.flush()
            try:
                os.fsync(f.fileno())
            except OSError:
                pass
        if mode is not None:
            os.chmod(tmp_path, mode)
        os.replace(tmp_path, abs_path)
    except Exception:
        try:
            os.unlink(tmp_path)
        except OSError:
            pass
        raise


def atomic_write_json(
    path: str,
    data: Any,
    indent: int = 2,
    sort_keys: bool = False,
    mode: int | None = None,
) -> None:
    """Serialize JSON and write atomically."""
    payload = json.dumps(data, indent=indent, sort_keys=sort_keys, ensure_ascii=False) + "\n"
    atomic_write_text(path, payload, mode=mode)


def patch_state(patch: dict[str, Any], state_file: str = DEFAULT_STATE_FILE) -> bool:
    """Merge `patch` into `state.json` under an exclusive advisory flock.

    CRITICAL SAFETY: If an existing non-empty `state.json` fails to parse (e.g., mid-write
    or corruption), this function ABORTS and returns False instead of wiping the file!
    """
    abs_state = os.path.abspath(os.path.expanduser(state_file))
    parent = os.path.dirname(abs_state)
    os.makedirs(parent, exist_ok=True)
    lock_path = abs_state + ".lock"
    try:
        with open(lock_path, "a+", encoding="utf-8") as lock_fh:
            fcntl.flock(lock_fh.fileno(), fcntl.LOCK_EX)
            try:
                data: dict[str, Any] = {}
                if os.path.isfile(abs_state) and os.path.getsize(abs_state) > 0:
                    with open(abs_state, "r", encoding="utf-8") as f:
                        loaded = json.load(f)
                    if not isinstance(loaded, dict):
                        return False
                    data = loaded
                data.update(patch)
                atomic_write_json(abs_state, data, indent=4, sort_keys=True)
                return True
            finally:
                fcntl.flock(lock_fh.fileno(), fcntl.LOCK_UN)
    except Exception:
        return False


def pid_matches_cmdline(pid: int, expected_names: Iterable[str]) -> bool:
    """Verify PID > 1, owned by current UID, and /proc/<pid>/cmdline argv[0] matches."""
    if not isinstance(pid, int) or pid <= 1 or pid == os.getpid():
        return False
    proc_dir = f"/proc/{pid}"
    try:
        st = os.stat(proc_dir)
        if st.st_uid != os.getuid():
            return False
        with open(os.path.join(proc_dir, "cmdline"), "rb") as f:
            raw = f.read()
    except OSError:
        return False
    if not raw:
        return False
    argv = [a.decode("utf-8", "ignore") for a in raw.split(b"\x00") if a]
    if not argv:
        return False
    exe_base = os.path.basename(argv[0])
    allowed = set(expected_names)
    return exe_base in allowed


def run_cmd(
    cmd: list[str],
    timeout: float = 5.0,
    lc_all: bool = True,
    input_text: str | None = None,
) -> tuple[int, str, str]:
    """Run subprocess safely without raising on missing binary or timeout."""
    env = os.environ.copy()
    if lc_all:
        env["LC_ALL"] = "C"
    try:
        r = subprocess.run(
            cmd,
            capture_output=True,
            text=True,
            timeout=timeout,
            input=input_text,
            env=env,
        )
        return r.returncode, r.stdout or "", r.stderr or ""
    except subprocess.TimeoutExpired:
        return 124, "", "Command timed out"
    except FileNotFoundError:
        return 127, "", f"Command not found: {cmd[0]}"
    except Exception as exc:
        return 1, "", str(exc)


def safe_notify(app_name: str, summary: str, body: str = "", urgency: str = "normal") -> None:
    """Send a desktop notification safely with `--` terminator and shutil.which guard."""
    if not shutil.which("notify-send"):
        return
    cmd = ["notify-send", "-a", str(app_name), "-u", str(urgency), "--", str(summary)]
    if body:
        cmd.append(str(body))
    try:
        subprocess.Popen(cmd, stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)
    except OSError:
        pass
