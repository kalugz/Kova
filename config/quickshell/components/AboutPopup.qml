import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import "../services"

PanelWindow {
    id: aboutWin

    // "About This System" popup in Liquid Glass + Material You style
    WlrLayershell.namespace: "quickshell-glass-about"
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.keyboardFocus: WlrKeyboardFocus.OnDemand
    exclusionMode: ExclusionMode.Ignore

    readonly property bool isSolid:  ShellState.glassMode === "solid"
    readonly property bool isLiquid: ShellState.glassMode === "prism" || ShellState.glassMode === "optical"
    readonly property color cardBg: isSolid
        ? Qt.rgba(Theme.surfaceContainerHigh.r, Theme.surfaceContainerHigh.g, Theme.surfaceContainerHigh.b, 0.90)
        : (isLiquid
            ? Qt.rgba(Theme.surfaceContainerHigh.r, Theme.surfaceContainerHigh.g, Theme.surfaceContainerHigh.b, Theme.isDark ? 0.11 : 0.18)
            : Qt.rgba(Theme.surfaceContainerHigh.r, Theme.surfaceContainerHigh.g, Theme.surfaceContainerHigh.b, Theme.isDark ? 0.26 : 0.38))
    readonly property color cardBorder: isSolid
        ? Qt.rgba(Theme.glassBorder.r, Theme.glassBorder.g, Theme.glassBorder.b, 0.50)
        : (isLiquid
            ? Qt.rgba(1, 1, 1, Theme.isDark ? 0.20 : 0.58)
            : Qt.rgba(1, 1, 1, Theme.isDark ? 0.12 : 0.42))

    implicitWidth: 492
    implicitHeight: 500
    color: "transparent"

    readonly property real winScreenX: Math.round(((screen ? screen.width : 1920) - aboutWin.width) / 2)
    readonly property real winScreenY: Math.round(((screen ? screen.height : 1080) - aboutWin.height) / 2)

    VitrumBackdrop {
        id: aboutBackdrop
        screen: aboutWin.screen
        active: true
        captureWindows: true
        refreshMs: 500
        regionX: aboutWin.winScreenX - 44
        regionY: aboutWin.winScreenY - 44
        regionW: aboutWin.width + 88
        regionH: aboutWin.height + 88
    }

    property bool entered: false
    property bool copied: false

    property string osName: ShellState.distroName
    property string distroIcon: ShellState.distroIcon
    property string distroLogoUrl: ""
    property string hostStr: ""
    property string hyprVer: "Hyprland"
    property string kernelVer: ""
    property string cpuModel: ""
    property string gpuModel: ""
    property string ramTotal: ""
    property string uptimeStr: ""

    Component.onCompleted: {
        infoProc.running = true;
        Qt.callLater(() => { entered = true; });
    }

    function copySpecs() {
        const text = [
            osName + " (" + hostStr + ")",
            "Desktop: Vitrum • " + hyprVer,
            "Kernel: " + kernelVer,
            "CPU: " + cpuModel,
            "GPU: " + gpuModel,
            "RAM: " + ramTotal,
            "Uptime: " + uptimeStr
        ].join("\n");
        Quickshell.execDetached(["wl-copy", text]);
        copied = true;
        copyReset.restart();
    }

    Timer {
        id: copyReset
        interval: 1600
        repeat: false
        onTriggered: aboutWin.copied = false
    }

    Process {
        id: infoProc
        command: [
            "python3", "-c",
            "import json, os, re, subprocess\n" +
            "def sh(c):\n" +
            "    try: return subprocess.check_output(c, shell=True, text=True, stderr=subprocess.DEVNULL).strip()\n" +
            "    except: return ''\n" +
            "os_name = 'Linux'\n" +
            "os_id = ''\n" +
            "os_like = ''\n" +
            "os_logo = ''\n" +
            "if os.path.exists('/etc/os-release'):\n" +
            "    for l in open('/etc/os-release'):\n" +
            "        l = l.strip()\n" +
            "        if l.startswith('PRETTY_NAME='): os_name = l.split('=',1)[1].strip().strip('\"')\n" +
            "        elif l.startswith('ID='): os_id = l.split('=',1)[1].strip().strip('\"')\n" +
            "        elif l.startswith('ID_LIKE='): os_like = l.split('=',1)[1].strip().strip('\"')\n" +
            "        elif l.startswith('LOGO='): os_logo = l.split('=',1)[1].strip().strip('\"')\n" +
            "cpu = sh(\"awk -F: '/model name/{gsub(/^ +/,\\\"\\\",$2); print $2; exit}' /proc/cpuinfo\")\n" +
            "cpu = re.sub(r'\\s+\\d+-Core Processor$', '', cpu).strip()\n" +
            "gpu_raw = sh(\"lspci | grep -iE 'vga|3d|display' | head -n 1\")\n" +
            "m = re.findall(r'\\[([^\\]]+)\\]', gpu_raw)\n" +
            "gpu = m[-1] if m else (gpu_raw.split(':',2)[-1].strip() if ':' in gpu_raw else 'GPU')\n" +
            "ram = sh(\"awk '/MemTotal/{printf \\\"%.1f GiB\\\", $2/1048576}' /proc/meminfo\")\n" +
            "kern = sh('uname -r')\n" +
            "hv = sh(\"Hyprland --version | head -n 1 | awk '{print $1, $2}'\") or 'Hyprland'\n" +
            "up = sh('uptime -p').replace('up ', '')\n" +
            "host = f\"{os.getenv('USER','user')}@{sh('uname -n')}\"\n" +
            "print(json.dumps({'os':os_name,'id':os_id,'like':os_like,'logo':os_logo,'host':host,'hypr':hv + ' (Lua)','kernel':kern,'cpu':cpu,'gpu':gpu,'ram':ram,'uptime':up}))\n"
        ]
        stdout: SplitParser {
            splitMarker: ""
            onRead: data => {
                try {
                    const d = JSON.parse(data.trim());
                    aboutWin.osName     = d.os     || ShellState.distroName;
                    aboutWin.distroIcon = ShellState.resolveDistroIcon(d.id || ShellState.distroId, d.like || ShellState.distroIdLike);
                    const logoKey = d.logo || ShellState.distroLogoName;
                    aboutWin.distroLogoUrl = (aboutWin.distroIcon === "\uf31a" && logoKey) ? Quickshell.iconPath(logoKey, true) : "";
                    aboutWin.hostStr    = d.host   || "";
                    aboutWin.hyprVer    = d.hypr   || "Hyprland";
                    aboutWin.kernelVer  = d.kernel || "";
                    aboutWin.cpuModel   = d.cpu    || "";
                    aboutWin.gpuModel   = d.gpu    || "";
                    aboutWin.ramTotal   = d.ram    || "";
                    aboutWin.uptimeStr  = d.uptime || "";
                } catch (e) {}
            }
        }
    }

    FocusScope {
        anchors.fill: parent
        focus: true
        Keys.onEscapePressed: ShellState.closeAll()

        GlassPill {
            backdrop: aboutBackdrop
            screenX: aboutWin.winScreenX + x
            screenY: aboutWin.winScreenY + y
            dropShadow: true
            shadowPad: 10
            refractTintAlpha: Theme.isDark ? 0.17 : 0.24
            anchors.centerIn: parent
            width: 468
            height: mainCol.implicitHeight + 40
            cornerRadius: 28

            opacity: aboutWin.entered ? 1.0 : 0.0
            scale: aboutWin.entered ? 1.0 : 0.92

            Behavior on opacity { NumberAnimation { duration: ShellState.animMs(170); easing.type: Easing.OutCubic } }
            Behavior on scale { NumberAnimation { duration: ShellState.animMs(260); easing.type: Easing.OutBack; easing.overshoot: 0.7 } }

            ColumnLayout {
                id: mainCol
                anchors.left: parent.left
                anchors.right: parent.right
                anchors.top: parent.top
                anchors.margins: 20
                spacing: 14

                // Top bar with close button
                RowLayout {
                    Layout.fillWidth: true

                    Text {
                        text: I18n.t("aboutTitle")
                        font.family: Theme.fontUi
                        font.pixelSize: 13
                        font.weight: Font.DemiBold
                        color: Theme.fgSurfaceVariant
                        Layout.fillWidth: true
                    }

                    GlassPill {
                        implicitWidth: 28
                        implicitHeight: 28
                        cornerRadius: 14
                        interactive: true

                        Text {
                            anchors.centerIn: parent
                            text: "󰅖"
                            font.family: Theme.fontIcon
                            font.pixelSize: 13
                            color: Theme.fgSurface
                        }

                        MouseArea {
                            anchors.fill: parent
                            cursorShape: Qt.PointingHandCursor
                            onClicked: ShellState.closeAll()
                        }
                    }
                }

                // Hero: Dynamic distro logo (Arch, CachyOS, EndeavourOS, Fedora, NixOS, etc.) + distro name + Vitrum badge
                RowLayout {
                    Layout.fillWidth: true
                    spacing: 16

                    Rectangle {
                        implicitWidth: 74
                        implicitHeight: 74
                        radius: 22
                        gradient: Gradient {
                            GradientStop { position: 0.0; color: Qt.rgba(Theme.primaryContainer.r, Theme.primaryContainer.g, Theme.primaryContainer.b, 0.75) }
                            GradientStop { position: 1.0; color: Qt.rgba(Theme.tertiary.r, Theme.tertiary.g, Theme.tertiary.b, 0.35) }
                        }
                        border.width: 1
                        border.color: Qt.rgba(Theme.primary.r, Theme.primary.g, Theme.primary.b, 0.75)

                        Image {
                            id: distroImg
                            anchors.centerIn: parent
                            width: 44
                            height: 44
                            source: aboutWin.distroLogoUrl
                            sourceSize.width: 44
                            sourceSize.height: 44
                            cache: false
                            asynchronous: true
                            fillMode: Image.PreserveAspectFit
                            visible: aboutWin.distroLogoUrl.length > 0 && status === Image.Ready
                        }

                        Text {
                            anchors.centerIn: parent
                            text: aboutWin.distroIcon
                            font.family: Theme.fontIcon
                            font.pixelSize: 38
                            color: Theme.primary
                            visible: !distroImg.visible
                        }
                    }

                    ColumnLayout {
                        Layout.fillWidth: true
                        spacing: 4

                        RowLayout {
                            spacing: 8

                            Text {
                                text: aboutWin.osName
                                font.family: Theme.fontUi
                                font.pixelSize: 20
                                font.weight: Font.Bold
                                color: Theme.fgSurface
                            }

                            Rectangle {
                                implicitWidth: shellBadge.implicitWidth + 14
                                implicitHeight: 22
                                radius: 11
                                color: Qt.rgba(Theme.primary.r, Theme.primary.g, Theme.primary.b, 0.22)
                                border.width: 1
                                border.color: Qt.rgba(Theme.primary.r, Theme.primary.g, Theme.primary.b, 0.55)

                                Text {
                                    id: shellBadge
                                    anchors.centerIn: parent
                                    text: "Vitrum"
                                    font.family: Theme.fontMono
                                    font.pixelSize: 10
                                    font.bold: true
                                    color: Theme.primary
                                }
                            }
                        }

                        Text {
                            text: aboutWin.hostStr
                            font.family: Theme.fontMono
                            font.pixelSize: 12
                            color: Theme.fgSurfaceVariant
                        }
                    }
                }

                // Hardware & system specs card
                Rectangle {
                    Layout.fillWidth: true
                    implicitHeight: specCol.implicitHeight + 22
                    radius: 20
                    color: aboutWin.cardBg
                    border.width: 1
                    border.color: aboutWin.cardBorder

                    Rectangle {
                        visible: aboutWin.isLiquid
                        anchors.fill: parent
                        radius: 20
                        gradient: Gradient {
                            GradientStop { position: 0.0; color: Qt.rgba(1, 1, 1, Theme.isDark ? 0.07 : 0.24) }
                            GradientStop { position: 0.35; color: "transparent" }
                        }
                    }

                    ColumnLayout {
                        id: specCol
                        anchors.left: parent.left
                        anchors.right: parent.right
                        anchors.top: parent.top
                        anchors.margins: 12
                        spacing: 8

                        Repeater {
                            model: [
                                { icon: "", label: "WM",     val: aboutWin.hyprVer,   col: Theme.primary },
                                { icon: "󰌽", label: "Kernel", val: aboutWin.kernelVer, col: Theme.tertiary },
                                { icon: "󰻠", label: "CPU",    val: aboutWin.cpuModel,  col: Theme.primary },
                                { icon: "󰢮", label: "GPU",    val: aboutWin.gpuModel,  col: Theme.tertiary },
                                { icon: "󰍛", label: "RAM",    val: aboutWin.ramTotal,  col: Theme.secondary },
                                { icon: "󰅐", label: "Uptime", val: aboutWin.uptimeStr, col: Theme.secondary }
                            ]

                            delegate: RowLayout {
                                required property var modelData
                                Layout.fillWidth: true
                                spacing: 10

                                Text {
                                    text: modelData.icon
                                    font.family: Theme.fontIcon
                                    font.pixelSize: 14
                                    color: modelData.col
                                    Layout.preferredWidth: 18
                                    horizontalAlignment: Text.AlignHCenter
                                }

                                Text {
                                    text: modelData.label
                                    font.family: Theme.fontMono
                                    font.pixelSize: 11
                                    font.bold: true
                                    color: Theme.fgSurfaceVariant
                                    Layout.preferredWidth: 54
                                }

                                Text {
                                    Layout.fillWidth: true
                                    text: modelData.val
                                    font.family: Theme.fontUi
                                    font.pixelSize: 12
                                    font.weight: Font.Medium
                                    color: Theme.fgSurface
                                    elide: Text.ElideRight
                                    horizontalAlignment: Text.AlignRight
                                }
                            }
                        }
                    }
                }

                // Quote about the Linux kernel (Linus Torvalds, 1991)
                Rectangle {
                    Layout.fillWidth: true
                    implicitHeight: quoteTxt.implicitHeight + 20
                    radius: 16
                    color: Qt.rgba(Theme.primaryContainer.r, Theme.primaryContainer.g, Theme.primaryContainer.b, 0.22)
                    border.width: 1
                    border.color: Qt.rgba(Theme.primary.r, Theme.primary.g, Theme.primary.b, 0.28)

                    Text {
                        id: quoteTxt
                        anchors.left: parent.left
                        anchors.right: parent.right
                        anchors.top: parent.top
                        anchors.margins: 10
                        text: I18n.t("aboutQuote")
                        font.family: Theme.fontUi
                        font.pixelSize: 11
                        font.italic: true
                        color: Theme.fgSurfaceVariant
                        wrapMode: Text.WordWrap
                        lineHeight: 1.32
                    }
                }

                // Footer: copy specs + doctor report + Esc hint
                RowLayout {
                    Layout.fillWidth: true
                    spacing: 8

                    Rectangle {
                        implicitWidth: copyRow.implicitWidth + 22
                        implicitHeight: 34
                        radius: 14
                        color: aboutWin.copied
                            ? Theme.primaryContainer
                            : (cpSpecM.containsMouse ? Qt.rgba(Theme.surfaceContainerHighest.r, Theme.surfaceContainerHighest.g, Theme.surfaceContainerHighest.b, aboutWin.isLiquid ? 0.26 : 0.52) : aboutWin.cardBg)
                        border.width: 1
                        border.color: aboutWin.copied ? Theme.primary : aboutWin.cardBorder

                        RowLayout {
                            id: copyRow
                            anchors.centerIn: parent
                            spacing: 6
                            Text {
                                text: aboutWin.copied ? "󰄬" : "󰆏"
                                font.family: Theme.fontIcon
                                font.pixelSize: 14
                                color: aboutWin.copied ? Theme.fgPrimaryContainer : Theme.primary
                            }
                            Text {
                                text: aboutWin.copied ? I18n.t("aboutCopied") : I18n.t("aboutCopy")
                                font.family: Theme.fontUi
                                font.pixelSize: 12
                                font.weight: Font.Medium
                                color: aboutWin.copied ? Theme.fgPrimaryContainer : Theme.fgSurface
                            }
                        }

                        MouseArea {
                            id: cpSpecM
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onClicked: aboutWin.copySpecs()
                        }
                    }

                    Rectangle {
                        implicitWidth: docRow.implicitWidth + 20
                        implicitHeight: 34
                        radius: 14
                        color: cpDocM.containsMouse
                            ? Qt.rgba(Theme.surfaceContainerHighest.r, Theme.surfaceContainerHighest.g, Theme.surfaceContainerHighest.b, aboutWin.isLiquid ? 0.26 : 0.52)
                            : aboutWin.cardBg
                        border.width: 1
                        border.color: aboutWin.cardBorder

                        RowLayout {
                            id: docRow
                            anchors.centerIn: parent
                            spacing: 6
                            Text { text: "󰓙"; font.family: Theme.fontIcon; font.pixelSize: 14; color: Theme.tertiary }
                            Text { text: "Doctor"; font.family: Theme.fontMono; font.pixelSize: 11; font.bold: true; color: Theme.fgSurface }
                        }

                        MouseArea {
                            id: cpDocM
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onClicked: Quickshell.execDetached(["bash", "-lc", "$HOME/.local/bin/vitrum-ctl --doctor --copy && notify-send -a 'Vitrum' 'Diagnostics Copied' 'vitrum-ctl --doctor copied to clipboard!'"])
                        }
                    }

                    Item { Layout.fillWidth: true }

                    Text {
                        text: I18n.t("closeHint")
                        font.family: Theme.fontMono
                        font.pixelSize: 11
                        color: Theme.fgSurfaceVariant
                    }
                }
            }
        }
    }
}
