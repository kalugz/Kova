pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

// Lightweight QML Desktop Widget Plugin Manager
// Scans ~/.config/kova/widgets/ (user override first) and /usr/share/kova/widgets/ (system fallback)
// once on startup and on manual reload(). Unused plugins are NEVER instantiated (0 MB idle RAM).
QtObject {
    id: root

    readonly property string userWidgetsDir: (Quickshell.env("XDG_CONFIG_HOME") || (Quickshell.env("HOME") + "/.config")) + "/kova/widgets"
    readonly property string systemWidgetsDir: "/usr/share/kova/widgets"

    property var plugins: []
    property var scanErrors: []
    property bool scanning: false
    property int reloadRev: 0

    function widgetKey(pluginId) {
        return "plugin:" + String(pluginId || "").trim();
    }

    function isPluginKey(key) {
        return String(key || "").indexOf("plugin:") === 0;
    }

    function pluginIdFromKey(key) {
        const s = String(key || "");
        return s.indexOf("plugin:") === 0 ? s.slice(7) : s;
    }

    function pluginById(pluginId) {
        const want = String(pluginId || "").trim();
        if (!want) return null;
        const list = plugins || [];
        for (let i = 0; i < list.length; i++) {
            if (list[i] && list[i].id === want) return list[i];
        }
        return null;
    }

    function pluginByKey(key) {
        return pluginById(pluginIdFromKey(key));
    }

    function reload() {
        if (scanProc.running) return;
        scanning = true;
        scanProc.command = [
            "python3", "-c",
            "import json, os, re, sys\n" +
            "user_dir, sys_dir = sys.argv[1], sys.argv[2]\n" +
            "seen = {}\n" +
            "out = []\n" +
            "errs = []\n" +
            "id_re = re.compile(r'^[a-zA-Z0-9][a-zA-Z0-9._-]{0,63}$')\n" +
            "def clamp(v, lo, hi, dv):\n" +
            "    try:\n" +
            "        n = int(round(float(v)))\n" +
            "        return max(lo, min(hi, n))\n" +
            "    except Exception:\n" +
            "        return dv\n" +
            "for src, base in (('user', user_dir), ('system', sys_dir)):\n" +
            "    if not base or not os.path.isdir(base):\n" +
            "        continue\n" +
            "    try:\n" +
            "        names = sorted(os.listdir(base))\n" +
            "    except OSError:\n" +
            "        continue\n" +
            "    for dn in names:\n" +
            "        if dn.startswith('.'):\n" +
            "            continue\n" +
            "        pdir = os.path.join(base, dn)\n" +
            "        if not os.path.isdir(pdir):\n" +
            "            continue\n" +
            "        mf = os.path.join(pdir, 'manifest.json')\n" +
            "        if not os.path.isfile(mf):\n" +
            "            continue\n" +
            "        try:\n" +
            "            with open(mf, 'r', encoding='utf-8') as f:\n" +
            "                m = json.load(f)\n" +
            "            if not isinstance(m, dict):\n" +
            "                raise ValueError('manifest must be a JSON object')\n" +
            "        except Exception as e:\n" +
            "            errs.append({'dir': pdir, 'error': str(e)})\n" +
            "            continue\n" +
            "        pid = str(m.get('id') or dn).strip()\n" +
            "        if not id_re.match(pid):\n" +
            "            errs.append({'dir': pdir, 'error': 'invalid plugin id: ' + pid})\n" +
            "            continue\n" +
            "        if pid in seen:\n" +
            "            continue\n" +
            "        entry = str(m.get('entry') or 'Widget.qml').strip()\n" +
            "        pdir_real = os.path.realpath(pdir)\n" +
            "        entry_path = os.path.realpath(os.path.join(pdir_real, entry))\n" +
            "        if not (entry_path == pdir_real or entry_path.startswith(pdir_real + os.sep)):\n" +
            "            errs.append({'dir': pdir, 'error': 'entry escapes plugin directory'})\n" +
            "            continue\n" +
            "        if not os.path.isfile(entry_path) or not entry_path.endswith('.qml'):\n" +
            "            errs.append({'dir': pdir, 'error': 'missing or non-QML entry: ' + entry})\n" +
            "            continue\n" +
            "        seen[pid] = True\n" +
            "        out.append({\n" +
            "            'id': pid,\n" +
            "            'key': 'plugin:' + pid,\n" +
            "            'name': str(m.get('name') or pid).strip()[:48],\n" +
            "            'version': str(m.get('version') or '1.0.0').strip()[:24],\n" +
            "            'author': str(m.get('author') or '').strip()[:48],\n" +
            "            'description': str(m.get('description') or '').strip()[:180],\n" +
            "            'icon': str(m.get('icon') or '󰏖').strip()[:8],\n" +
            "            'entry': entry,\n" +
            "            'entryPath': entry_path,\n" +
            "            'dirPath': pdir_real,\n" +
            "            'source': src,\n" +
            "            'defaultWidth': clamp(m.get('defaultWidth'), 120, 900, 280),\n" +
            "            'defaultHeight': clamp(m.get('defaultHeight'), 64, 700, 140),\n" +
            "        })\n" +
            "print(json.dumps({'plugins': out, 'errors': errs}, ensure_ascii=False))\n",
            root.userWidgetsDir,
            root.systemWidgetsDir
        ];
        scanProc.running = true;
    }

    // Read-only context API snapshot injected into custom widgets that expose `property var kova`
    function buildPluginApi(manifest, widthPx, heightPx, isEditMode) {
        return {
            manifest: manifest || ({}),
            width: Number(widthPx || (manifest ? manifest.defaultWidth : 280)),
            height: Number(heightPx || (manifest ? manifest.defaultHeight : 140)),
            editMode: !!isEditMode,
            theme: {
                isDark: Theme.isDark,
                primary: Theme.primary,
                fgPrimary: Theme.fgPrimary,
                primaryContainer: Theme.primaryContainer,
                fgPrimaryContainer: Theme.fgPrimaryContainer,
                secondary: Theme.secondary,
                secondaryContainer: Theme.secondaryContainer,
                tertiary: Theme.tertiary,
                surface: Theme.surface,
                surfaceContainer: Theme.surfaceContainer,
                surfaceContainerHigh: Theme.surfaceContainerHigh,
                fgSurface: Theme.fgSurface,
                fgSurfaceVariant: Theme.fgSurfaceVariant,
                outline: Theme.outline,
                outlineVariant: Theme.outlineVariant,
                errorColor: Theme.errorColor,
                tonalLow: Theme.tonalLow,
                tonalMid: Theme.tonalMid,
                tonalHigh: Theme.tonalHigh,
                hairline: Theme.hairline,
                fontUi: Theme.fontUi,
                fontMono: Theme.fontMono,
                fontIcon: Theme.fontIcon,
                rSm: Theme.rSm,
                rMd: Theme.rMd,
                rLg: Theme.rLg
            },
            compositor: {
                name: Compositor.name,
                isHyprland: Compositor.isHyprland,
                isNiri: Compositor.isNiri,
                activeWorkspaceId: Compositor.activeWorkspaceId,
                activeWindowTitle: Compositor.activeWindowTitle,
                activeWindowClass: Compositor.activeWindowClass,
                focusedMonitorName: Compositor.focusedMonitorName,
                focusWorkspace: id => Compositor.focusWorkspace(id),
                dispatch: cmd => Compositor.dispatch(cmd)
            }
        };
    }

    property Process scanProc: Process {
        id: scanProc
        stdout: StdioCollector {
            id: scanCollector
            waitForEnd: true
            onStreamFinished: {
                root.scanning = false;
                try {
                    const parsed = JSON.parse(String(scanCollector.text || "{}").trim());
                    root.plugins = Array.isArray(parsed.plugins) ? parsed.plugins : [];
                    root.scanErrors = Array.isArray(parsed.errors) ? parsed.errors : [];
                    root.reloadRev += 1;
                } catch (e) {
                    root.plugins = [];
                    root.scanErrors = [{ dir: root.userWidgetsDir, error: String(e) }];
                }
            }
        }
        onRunningChanged: {
            if (!running) root.scanning = false;
        }
    }

    Component.onCompleted: reload()
}
