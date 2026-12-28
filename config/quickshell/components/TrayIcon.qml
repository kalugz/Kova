import QtQuick
import Quickshell
import "../services"

// Bulletproof SystemTray icon renderer:
// - Resolves theme icons through Quickshell.iconPath(..., true) so missing icons NEVER render
//   Quickshell's magenta/black checkerboard texture.
// - Tries smart variants (non-symbolic, stripped tray suffixes, DesktopEntries lookup).
// - Falls back to a clean Material You Nerd Font glyph (or monogram) if no icon exists on disk.
Item {
    id: root

    required property var trayItem
    property int iconSize: 18
    property bool hovered: false

    readonly property string rawIcon: trayItem ? String(trayItem.icon || "").trim() : ""
    readonly property string itemId: trayItem ? String(trayItem.id || "").trim() : ""
    readonly property string itemTitle: trayItem ? String(trayItem.title || trayItem.tooltipTitle || "").trim() : ""

    readonly property string resolvedSource: {
        const raw = root.rawIcon;
        if (!raw) return resolveFromDesktopEntries();

        // Embedded pixmaps (image://qsimage/...), explicit file URLs, or custom IconThemePath (?path=)
        if (raw.startsWith("image://qsimage/") || raw.startsWith("file://") || raw.startsWith("/") || raw.indexOf("?path=") !== -1) {
            return raw;
        }

        // Theme lookup URL: image://icon/<name>
        if (raw.startsWith("image://icon/")) {
            let namePart = raw.slice("image://icon/".length);
            const qIdx = namePart.indexOf("?");
            if (qIdx !== -1) namePart = namePart.slice(0, qIdx);
            try { namePart = decodeURIComponent(namePart); } catch (e) {}
            namePart = namePart.trim();

            const found = tryIconCandidates(namePart);
            if (found) return found;
            return resolveFromDesktopEntries(namePart);
        }

        // Plain icon name or other URL
        if (raw.indexOf("://") === -1) {
            const found = tryIconCandidates(raw);
            if (found) return found;
            return resolveFromDesktopEntries(raw);
        }
        return raw;
    }

    function tryIconCandidates(primaryName) {
        const cands = [];
        function add(s) {
            const v = String(s || "").trim();
            if (v && cands.indexOf(v) === -1) cands.push(v);
        }

        const p = String(primaryName || "").trim();
        add(p);
        if (/-symbolic$/i.test(p)) add(p.replace(/-symbolic$/i, ""));
        add(p.toLowerCase());
        if (/-symbolic$/i.test(p)) add(p.replace(/-symbolic$/i, "").toLowerCase());

        const idRaw = root.itemId;
        const idLow = idRaw.toLowerCase();
        add(idRaw);
        add(idLow);
        const stripped = idLow.replace(/[-_](client|tray|indicator|applet|status|icon|desktop)$/g, "");
        add(stripped);

        const tLow = root.itemTitle.toLowerCase();
        if (tLow && tLow.indexOf(" ") === -1) add(tLow);

        for (let i = 0; i < cands.length; i++) {
            const hit = Quickshell.iconPath(cands[i], true);
            if (hit && hit.length > 0) return hit;
        }
        return "";
    }

    function resolveFromDesktopEntries(hintName) {
        const keys = [];
        function addKey(s) {
            const v = String(s || "").trim().toLowerCase();
            if (v && keys.indexOf(v) === -1) keys.push(v);
        }
        addKey(hintName);
        if (hintName && /-symbolic$/i.test(hintName)) addKey(hintName.replace(/-symbolic$/i, ""));
        addKey(root.itemId);
        addKey(root.itemId.replace(/[-_](client|tray|indicator|applet|status|icon)$/i, ""));
        addKey(root.itemTitle);

        const apps = DesktopEntries.applications ? DesktopEntries.applications.values : [];
        if (!apps || apps.length === 0 || keys.length === 0) return "";

        for (let i = 0; i < apps.length; i++) {
            const app = apps[i];
            if (!app || !app.icon) continue;
            const aid = String(app.id || "").toLowerCase();
            const aname = String(app.name || "").toLowerCase();
            const acls = String(app.startupClass || "").toLowerCase();
            for (let k = 0; k < keys.length; k++) {
                const key = keys[k];
                if (key.length < 3) continue;
                if (aid === key || aname === key || acls === key
                    || aid.indexOf(key) !== -1 || acls.indexOf(key) !== -1) {
                    const hit = Quickshell.iconPath(app.icon, true);
                    if (hit && hit.length > 0) return hit;
                }
            }
        }
        return "";
    }

    readonly property string fallbackGlyph: {
        const hay = (root.itemId + " " + root.itemTitle + " " + root.rawIcon).toLowerCase();
        if (hay.indexOf("spotify") !== -1) return "󰓇";
        if (hay.indexOf("discord") !== -1 || hay.indexOf("vesktop") !== -1 || hay.indexOf("armcord") !== -1 || hay.indexOf("webcord") !== -1) return "󰙯";
        if (hay.indexOf("steam") !== -1) return "󰓓";
        if (hay.indexOf("telegram") !== -1) return "";
        if (hay.indexOf("obs") !== -1) return "󰑋";
        if (hay.indexOf("vpn") !== -1 || hay.indexOf("mullvad") !== -1 || hay.indexOf("proton") !== -1 || hay.indexOf("tailscale") !== -1 || hay.indexOf("nm-applet") !== -1 || hay.indexOf("network") !== -1) return "󰖂";
        if (hay.indexOf("blueman") !== -1 || hay.indexOf("bluetooth") !== -1) return "󰂯";
        if (hay.indexOf("easyeffects") !== -1 || hay.indexOf("pipewire") !== -1 || hay.indexOf("pulse") !== -1 || hay.indexOf("pavucontrol") !== -1 || hay.indexOf("volume") !== -1) return "󰕾";
        if (hay.indexOf("fcitx") !== -1 || hay.indexOf("ibus") !== -1 || hay.indexOf("keyboard") !== -1) return "󰌌";
        if (hay.indexOf("nextcloud") !== -1 || hay.indexOf("syncthing") !== -1 || hay.indexOf("dropbox") !== -1 || hay.indexOf("onedrive") !== -1) return "󰅟";
        if (hay.indexOf("keepass") !== -1 || hay.indexOf("bitwarden") !== -1 || hay.indexOf("1password") !== -1) return "󰌋";
        if (hay.indexOf("qbittorrent") !== -1 || hay.indexOf("transmission") !== -1 || hay.indexOf("deluge") !== -1) return "󰇚";
        if (hay.indexOf("udiskie") !== -1 || hay.indexOf("usb") !== -1) return "󱊟";
        if (hay.indexOf("flameshot") !== -1 || hay.indexOf("spectacle") !== -1) return "󰄀";
        if (hay.indexOf("thunderbird") !== -1 || hay.indexOf("betterbird") !== -1 || hay.indexOf("mail") !== -1) return "󰇮";
        if (hay.indexOf("slack") !== -1 || hay.indexOf("element") !== -1 || hay.indexOf("signal") !== -1 || hay.indexOf("viber") !== -1) return "󰭹";
        return "";
    }

    readonly property string fallbackLetter: {
        const label = root.itemTitle || root.itemId;
        const m = label.match(/[A-Za-z0-9]/);
        return m ? m[0].toUpperCase() : "●";
    }

    readonly property bool imageReady: root.resolvedSource !== "" && trayImg.status === Image.Ready && trayImg.implicitWidth > 0

    Image {
        id: trayImg
        anchors.centerIn: parent
        width: root.iconSize
        height: root.iconSize
        sourceSize.width: root.iconSize * 2
        sourceSize.height: root.iconSize * 2
        source: root.resolvedSource
        fillMode: Image.PreserveAspectFit
        smooth: true
        mipmap: true
        asynchronous: true
        visible: root.imageReady
    }

    // Crisp Nerd Font fallback when icon is missing from the active theme
    Text {
        anchors.centerIn: parent
        visible: !root.imageReady && root.fallbackGlyph !== ""
        text: root.fallbackGlyph
        font.family: Theme.fontIcon
        font.pixelSize: Math.max(13, root.iconSize - 2)
        color: root.hovered ? Theme.primary : Theme.fgSurface
        Behavior on color { ColorAnimation { duration: 110 } }
    }

    // Clean Material You monogram badge for unknown apps without a theme icon
    Rectangle {
        anchors.centerIn: parent
        visible: !root.imageReady && root.fallbackGlyph === ""
        width: root.iconSize
        height: root.iconSize
        radius: root.iconSize * 0.34
        color: root.hovered ? Theme.primary : Theme.tonalHigh
        Behavior on color { ColorAnimation { duration: 110 } }

        Text {
            anchors.centerIn: parent
            text: root.fallbackLetter
            font.family: Theme.fontUi
            font.pixelSize: Math.max(9, Math.round(root.iconSize * 0.56))
            font.bold: true
            color: root.hovered ? Theme.contrastInk(Theme.primary) : Theme.fgSurface
        }
    }
}
