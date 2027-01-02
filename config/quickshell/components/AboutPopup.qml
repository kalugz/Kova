import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import "../services"

PanelWindow {
    id: aboutWin

    // Kova "About This System" — Pure M3 Expressive Tonal Card (auto-detects any Linux distro)
    WlrLayershell.namespace: "quickshell-glass-about"
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.keyboardFocus: WlrKeyboardFocus.OnDemand
    exclusionMode: ExclusionMode.Ignore

    implicitWidth: 484
    implicitHeight: 492
    color: "transparent"

    property bool entered: false
    property bool copied: false

    property string osName: ShellState.distroName
    property string distroIcon: ShellState.distroIcon
    property string distroLogoUrl: ""
    property string hostStr: ""
    property string hyprVer: Compositor.isNiri ? "Niri" : "Hyprland"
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
            "Desktop: Kova • " + hyprVer,
            "Kernel: " + kernelVer,
            "CPU: " + cpuModel,
            "GPU: " + gpuModel,
            "RAM: " + ramTotal,
            "Uptime: " + uptimeStr
        ].join("\n");
        Quickshell.execDetached(["wl-copy", "--", text]);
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
            "    try: return subprocess.check_output(c, shell=True, text=True, stderr=subprocess.DEVNULL, timeout=2).strip()\n" +
            "    except: return ''\n" +
            "os_name = 'Linux'\n" +
            "os_id = ''\n" +
            "os_like = ''\n" +
            "os_logo = ''\n" +
            "if os.path.exists('/etc/os-release'):\n" +
            "    with open('/etc/os-release', encoding='utf-8', errors='ignore') as f:\n" +
            "        for l in f:\n" +
            "            l = l.strip()\n" +
            "            if l.startswith('PRETTY_NAME='): os_name = l.split('=',1)[1].strip().strip('\"\\'')\n" +
            "            elif l.startswith('ID='): os_id = l.split('=',1)[1].strip().strip('\"\\'')\n" +
            "            elif l.startswith('ID_LIKE='): os_like = l.split('=',1)[1].strip().strip('\"\\'')\n" +
            "            elif l.startswith('LOGO='): os_logo = l.split('=',1)[1].strip().strip('\"\\'')\n" +
            "cpu = sh(\"awk -F: '/model name/{gsub(/^ +/,\\\"\\\",$2); print $2; exit}' /proc/cpuinfo\")\n" +
            "cpu = re.sub(r'\\s+\\d+-Core Processor$', '', cpu).strip()\n" +
            "cpu = re.sub(r'\\s+CPU\\s+@\\s+[0-9.]+GHz$', '', cpu).strip()\n" +
            "gpu_raw = sh(\"lspci | grep -iE 'vga|3d|display' | head -n 1\")\n" +
            "m = re.findall(r'\\[([^\\]]+)\\]', gpu_raw)\n" +
            "gpu = m[-1] if m else (gpu_raw.split(':',2)[-1].strip() if ':' in gpu_raw else 'GPU')\n" +
            "ram = sh(\"awk '/MemTotal/{printf \\\"%.1f GiB\\\", $2/1048576}' /proc/meminfo\")\n" +
            "kern = sh('uname -r')\n" +
            "if os.getenv('NIRI_SOCKET'):\n" +
            "    hv = sh(\"niri --version | head -n 1\") or 'niri'\n" +
            "else:\n" +
            "    hv = (sh(\"Hyprland --version | head -n 1 | awk '{print $1, $2}'\") or 'Hyprland') + ' (Lua)'\n" +
            "up = sh('uptime -p').replace('up ', '')\n" +
            "host = f\"{os.getenv('USER','user')}@{sh('uname -n')}\"\n" +
            "print(json.dumps({'os':os_name,'id':os_id,'like':os_like,'logo':os_logo,'host':host,'hypr':hv,'kernel':kern,'cpu':cpu,'gpu':gpu,'ram':ram,'uptime':up}))\n"
        ]
        stdout: StdioCollector {
            id: infoCollector
            waitForEnd: true
            onStreamFinished: {
                try {
                    const d = JSON.parse(String(infoCollector.text || "").trim());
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

        Rectangle {
            anchors.centerIn: parent
            width: 468
            height: mainCol.implicitHeight + Theme.padLg * 2
            radius: Theme.rXl
            color: Theme.panelBg
            border.width: Theme.isSolid ? 1 : 0
            border.color: Theme.hairline
            clip: true

            opacity: aboutWin.entered ? 1.0 : 0.0
            scale: aboutWin.entered ? 1.0 : 0.95

            Behavior on opacity { NumberAnimation { duration: ShellState.animMs(135); easing.type: Easing.OutCubic } }
            Behavior on scale { NumberAnimation { duration: ShellState.animMs(175); easing.type: Easing.OutExpo } }

            ColumnLayout {
                id: mainCol
                anchors.left: parent.left
                anchors.right: parent.right
                anchors.top: parent.top
                anchors.margins: Theme.padLg
                spacing: Theme.gapMd

                // Top bar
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

                    Rectangle {
                        implicitWidth: 28
                        implicitHeight: 28
                        radius: Theme.rSm
                        color: closeM.containsMouse ? Theme.tonalHigh : Theme.tonalMid

                        Text {
                            anchors.centerIn: parent
                            text: "󰅖"
                            font.family: Theme.fontIcon
                            font.pixelSize: 13
                            color: Theme.fgSurface
                        }

                        MouseArea {
                            id: closeM
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onClicked: ShellState.closeAll()
                        }
                    }
                }

                // Hero: Dynamic distro logo + distro name + Kova badge (zero bordered boxes!)
                RowLayout {
                    Layout.fillWidth: true
                    spacing: 16

                    Rectangle {
                        implicitWidth: 68
                        implicitHeight: 68
                        radius: Theme.rLg
                        color: Theme.primaryContainer

                        Image {
                            id: distroImg
                            anchors.centerIn: parent
                            width: 40
                            height: 40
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
                            font.pixelSize: 36
                            color: Theme.fgPrimaryContainer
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
                                elide: Text.ElideRight
                                Layout.maximumWidth: 260
                            }

                            Rectangle {
                                implicitWidth: shellBadge.implicitWidth + 14
                                implicitHeight: 22
                                radius: Theme.rSm
                                color: Theme.primary

                                Text {
                                    id: shellBadge
                                    anchors.centerIn: parent
                                    text: "󰅶 Kova v" + UpdateService.kovaCurrentVersion
                                    font.family: Theme.fontMono
                                    font.pixelSize: 10
                                    font.bold: true
                                    color: Theme.contrastInk(Theme.primary)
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

                // Hardware & system specs tonal card
                Rectangle {
                    Layout.fillWidth: true
                    implicitHeight: specCol.implicitHeight + Theme.padMd * 2
                    radius: Theme.rLg
                    color: Theme.tonalLow

                    ColumnLayout {
                        id: specCol
                        anchors.left: parent.left
                        anchors.right: parent.right
                        anchors.top: parent.top
                        anchors.margins: Theme.padMd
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

                // Dynamic distro-aware quote
                Rectangle {
                    Layout.fillWidth: true
                    implicitHeight: quoteTxt.implicitHeight + 20
                    radius: Theme.rMd
                    color: Theme.tonalMid

                    Text {
                        id: quoteTxt
                        anchors.left: parent.left
                        anchors.right: parent.right
                        anchors.top: parent.top
                        anchors.margins: 10
                        text: I18n.t("aboutQuote").replace("{distro}", aboutWin.osName || ShellState.distroName)
                        font.family: Theme.fontUi
                        font.pixelSize: 11
                        font.italic: true
                        color: Theme.fgSurfaceVariant
                        wrapMode: Text.WordWrap
                        lineHeight: 1.32
                    }
                }

                // Footer actions
                RowLayout {
                    Layout.fillWidth: true
                    spacing: 8

                    Rectangle {
                        implicitWidth: copyRow.implicitWidth + 22
                        implicitHeight: 34
                        radius: Theme.rMd
                        color: aboutWin.copied
                            ? Theme.primary
                            : (cpSpecM.containsMouse ? Theme.tonalHigh : Theme.tonalMid)
                        Behavior on color { ColorAnimation { duration: ShellState.animMs(110) } }

                        RowLayout {
                            id: copyRow
                            anchors.centerIn: parent
                            spacing: 6
                            Text {
                                text: aboutWin.copied ? "󰄬" : "󰆏"
                                font.family: Theme.fontIcon
                                font.pixelSize: 14
                                color: aboutWin.copied ? Theme.fgPrimary : Theme.primary
                            }
                            Text {
                                text: aboutWin.copied ? I18n.t("aboutCopied") : I18n.t("aboutCopy")
                                font.family: Theme.fontUi
                                font.pixelSize: 12
                                font.weight: Font.Medium
                                color: aboutWin.copied ? Theme.fgPrimary : Theme.fgSurface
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
                        radius: Theme.rMd
                        color: cpDocM.containsMouse ? Theme.tonalHigh : Theme.tonalMid
                        Behavior on color { ColorAnimation { duration: ShellState.animMs(110) } }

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
                            onClicked: Quickshell.execDetached(["bash", "-c", "\"$1\" --doctor --copy && notify-send -a 'Kova' 'Diagnostics Copied' 'Doctor report copied to clipboard!'", "_", ShellState.bin("kova-ctl")])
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
