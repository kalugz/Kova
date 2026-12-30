import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import "../services"

// Reusable Material 3 Expressive Disks & Storage Studio view
// Embedded in both standalone DisksStudio.qml (SUPER+R -> Kova Disks) and Kova Studio Tab16Disks.qml
ColumnLayout {
    id: root
    spacing: 12

    property bool standalone: false
    property var disksData: ({ ok: true, disks: [], capabilities: { hasUdisksctl: false, udisksHint: "" }, summary: {} })
    property bool loading: false
    property string statusMsg: ""
    property bool statusIsError: false
    property string copyHintCmd: ""

    function refresh() {
        loading = true;
        scanProc.running = false;
        scanProc.running = true;
    }

    function runAction(actionName, targetArg) {
        statusMsg = "";
        statusIsError = false;
        copyHintCmd = "";
        actionProc.running = false;
        actionProc.command = [Quickshell.env("HOME") + "/.local/bin/qs-disks", actionName, targetArg];
        actionProc.running = true;
    }

    Component.onCompleted: refresh()

    Process {
        id: scanProc
        command: [Quickshell.env("HOME") + "/.local/bin/qs-disks", "scan"]
        stdout: StdioCollector {
            id: scanCollector
            waitForEnd: true
            onStreamFinished: {
                root.loading = false;
                try {
                    const obj = JSON.parse(String(scanCollector.text || "{}").trim());
                    if (obj && typeof obj === "object") root.disksData = obj;
                } catch (e) {
                    root.statusMsg = "Failed to read disk info";
                    root.statusIsError = true;
                }
            }
        }
        onRunningChanged: if (!running) root.loading = false
    }

    Process {
        id: actionProc
        stdout: StdioCollector {
            id: actCollector
            waitForEnd: true
            onStreamFinished: {
                try {
                    const r = JSON.parse(String(actCollector.text || "{}").trim());
                    if (r && r.ok) {
                        root.statusIsError = false;
                        root.statusMsg = r.message || "";
                        root.copyHintCmd = "";
                        root.refresh();
                    } else {
                        root.statusIsError = true;
                        root.statusMsg = (r && r.error) ? r.error : "Action failed";
                        root.copyHintCmd = (r && r.installHint) ? r.installHint : "";
                    }
                } catch (e) {
                    root.refresh();
                }
            }
        }
    }

    // Summary Telemetry Strip (Total Drives, Mounted Capacity, Refresh, Open Standalone)
    Rectangle {
        Layout.fillWidth: true
        implicitHeight: sumRow.implicitHeight + 20
        radius: Theme.rLg
        color: Theme.tonalMid

        RowLayout {
            id: sumRow
            anchors.left: parent.left
            anchors.right: parent.right
            anchors.verticalCenter: parent.verticalCenter
            anchors.leftMargin: 16
            anchors.rightMargin: 14
            spacing: 14

            Rectangle {
                implicitWidth: 42; implicitHeight: 42; radius: 21
                color: Theme.primaryContainer
                Text { anchors.centerIn: parent; text: "󰋊"; font.family: Theme.fontIcon; font.pixelSize: 20; color: Theme.fgPrimaryContainer }
            }

            ColumnLayout {
                Layout.fillWidth: true
                spacing: 2
                Text {
                    text: {
                        const s = root.disksData.summary || {};
                        const n = s.diskCount || 0;
                        return n + " " + I18n.t("disksDrivesLbl") + "  ·  " + (s.totalStorageLabel || "—");
                    }
                    font.family: Theme.fontUi
                    font.pixelSize: 14
                    font.weight: Font.Bold
                    color: Theme.fgSurface
                }
                Text {
                    text: {
                        const s = root.disksData.summary || {};
                        const caps = root.disksData.capabilities || {};
                        const base = I18n.t("disksMountedLbl") + ": " + (s.mountedUsedLabel || "0 B") + " / " + (s.mountedCapLabel || "0 B") + " (" + (s.mountedPct || 0) + "%)";
                        return caps.hasUdisksctl ? base : (base + "  ·  udisks2: " + I18n.t("disksReadOnly"));
                    }
                    font.family: Theme.fontMono
                    font.pixelSize: 10
                    color: Theme.fgSurfaceVariant
                    elide: Text.ElideRight
                    Layout.fillWidth: true
                }
            }

            // Open Standalone Window button when viewed inside Kova Studio Settings
            Rectangle {
                visible: !root.standalone
                implicitWidth: popOutRow.implicitWidth + 18
                implicitHeight: 32
                radius: 16
                color: popOutM.containsMouse ? Theme.primary : Theme.primaryContainer
                Behavior on color { ColorAnimation { duration: ShellState.animMs(110) } }
                RowLayout {
                    id: popOutRow
                    anchors.centerIn: parent
                    spacing: 6
                    Text { text: "󰏌"; font.family: Theme.fontIcon; font.pixelSize: 13; color: popOutM.containsMouse ? Theme.contrastInk(Theme.primary) : Theme.fgPrimaryContainer }
                    Text { text: I18n.t("disksOpenApp"); font.family: Theme.fontUi; font.pixelSize: 11; font.weight: Font.Bold; color: popOutM.containsMouse ? Theme.contrastInk(Theme.primary) : Theme.fgPrimaryContainer }
                }
                MouseArea {
                    id: popOutM
                    anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor
                    onClicked: ShellState.toggleDisks()
                }
            }

            Rectangle {
                implicitWidth: rfDiskRow.implicitWidth + 16
                implicitHeight: 32
                radius: 16
                color: rfDiskM.containsMouse ? Theme.tonalHigh : Theme.tonalLow
                RowLayout {
                    id: rfDiskRow
                    anchors.centerIn: parent
                    spacing: 5
                    Text { text: "󰑐"; font.family: Theme.fontIcon; font.pixelSize: 13; color: Theme.primary }
                    Text { text: root.loading ? I18n.t("disksScanning") : I18n.t("btnRefresh"); font.family: Theme.fontUi; font.pixelSize: 11; font.weight: Font.Medium; color: Theme.fgSurface }
                }
                MouseArea {
                    id: rfDiskM
                    anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor
                    onClicked: root.refresh()
                }
            }
        }
    }

    // Status / Error / udisks2 Install Hint Banner
    Rectangle {
        visible: root.statusMsg.length > 0
        Layout.fillWidth: true
        implicitHeight: stBanRow.implicitHeight + 14
        radius: Theme.rMd
        color: root.statusIsError
            ? Qt.rgba(Theme.errorColor.r, Theme.errorColor.g, Theme.errorColor.b, 0.16)
            : Theme.primaryContainer
        border.width: 1
        border.color: root.statusIsError
            ? Qt.rgba(Theme.errorColor.r, Theme.errorColor.g, Theme.errorColor.b, 0.36)
            : Qt.rgba(Theme.primary.r, Theme.primary.g, Theme.primary.b, 0.30)

        RowLayout {
            id: stBanRow
            anchors.left: parent.left; anchors.right: parent.right; anchors.verticalCenter: parent.verticalCenter
            anchors.leftMargin: 12; anchors.rightMargin: 10; spacing: 8
            Text {
                text: root.statusIsError ? "󰀨" : "󰄬"
                font.family: Theme.fontIcon; font.pixelSize: 14
                color: root.statusIsError ? Theme.errorColor : Theme.fgPrimaryContainer
            }
            Text {
                Layout.fillWidth: true
                text: root.statusMsg
                font.family: Theme.fontMono; font.pixelSize: 10
                color: root.statusIsError ? Theme.fgSurface : Theme.fgPrimaryContainer
                wrapMode: Text.WordWrap
            }
            Rectangle {
                visible: root.copyHintCmd.length > 0
                implicitWidth: cpUdLbl.implicitWidth + 14; implicitHeight: 22; radius: 11
                color: Theme.primary
                Text { id: cpUdLbl; anchors.centerIn: parent; text: I18n.t("capPrevCopy"); font.family: Theme.fontUi; font.pixelSize: 10; font.bold: true; color: Theme.contrastInk(Theme.primary) }
                MouseArea {
                    anchors.fill: parent; cursorShape: Qt.PointingHandCursor
                    onClicked: {
                        Quickshell.execDetached(["wl-copy", "--", root.copyHintCmd]);
                        root.statusMsg = I18n.t("copiedToast");
                        root.statusIsError = false;
                        root.copyHintCmd = "";
                    }
                }
            }
            Rectangle {
                implicitWidth: 22; implicitHeight: 22; radius: 11; color: Theme.tonalHigh
                Text { anchors.centerIn: parent; text: "󰅖"; font.family: Theme.fontIcon; font.pixelSize: 11; color: Theme.fgSurfaceVariant }
                MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: root.statusMsg = "" }
            }
        }
    }

    // Physical Drives List
    Repeater {
        model: (root.disksData && Array.isArray(root.disksData.disks)) ? root.disksData.disks : []

        Rectangle {
            id: driveCard
            required property var modelData
            Layout.fillWidth: true
            implicitHeight: driveCol.implicitHeight + 26
            radius: Theme.rLg
            color: Theme.tonalMid

            ColumnLayout {
                id: driveCol
                anchors.left: parent.left
                anchors.right: parent.right
                anchors.top: parent.top
                anchors.margins: 13
                spacing: 10

                // Drive Header
                RowLayout {
                    Layout.fillWidth: true
                    spacing: 10

                    Rectangle {
                        implicitWidth: 36; implicitHeight: 36; radius: 12
                        color: driveCard.modelData.removable ? Theme.tertiaryContainer : Theme.primaryContainer
                        Text {
                            anchors.centerIn: parent
                            text: driveCard.modelData.icon || "󰋊"
                            font.family: Theme.fontIcon; font.pixelSize: 18
                            color: driveCard.modelData.removable ? Theme.fgTertiaryContainer : Theme.fgPrimaryContainer
                        }
                    }

                    ColumnLayout {
                        Layout.fillWidth: true
                        spacing: 2
                        RowLayout {
                            Layout.fillWidth: true
                            spacing: 7
                            Text {
                                text: driveCard.modelData.model || driveCard.modelData.name
                                font.family: Theme.fontUi; font.pixelSize: 13; font.weight: Font.Bold
                                color: Theme.fgSurface; elide: Text.ElideRight
                                Layout.maximumWidth: 360
                            }
                            Rectangle {
                                implicitWidth: kindChipTxt.implicitWidth + 12; implicitHeight: 19; radius: 9.5
                                color: driveCard.modelData.removable ? Theme.tertiaryContainer : Theme.tonalHigh
                                Text {
                                    id: kindChipTxt; anchors.centerIn: parent
                                    text: driveCard.modelData.kind
                                    font.family: Theme.fontMono; font.pixelSize: 9; font.bold: true
                                    color: driveCard.modelData.removable ? Theme.fgTertiaryContainer : Theme.primary
                                }
                            }
                            Rectangle {
                                visible: Number(driveCard.modelData.tempC) > 0
                                implicitWidth: tmpTxt.implicitWidth + 12; implicitHeight: 19; radius: 9.5
                                color: Number(driveCard.modelData.tempC) >= 65
                                    ? Qt.rgba(Theme.errorColor.r, Theme.errorColor.g, Theme.errorColor.b, 0.22)
                                    : Theme.tonalHigh
                                Text {
                                    id: tmpTxt; anchors.centerIn: parent
                                    text: "󰔏 " + driveCard.modelData.tempC + "°C"
                                    font.family: Theme.fontMono; font.pixelSize: 9; font.bold: true
                                    color: Number(driveCard.modelData.tempC) >= 65 ? Theme.errorColor : Theme.fgSurface
                                }
                            }
                            Item { Layout.fillWidth: true }
                        }
                        Text {
                            text: driveCard.modelData.path + "  ·  " + driveCard.modelData.sizeLabel + "  ·  " + (driveCard.modelData.partitions ? driveCard.modelData.partitions.length : 0) + " " + I18n.t("disksPartsLbl")
                            font.family: Theme.fontMono; font.pixelSize: 10; color: Theme.fgSurfaceVariant
                        }
                    }

                    // Safe USB Eject Button
                    Rectangle {
                        visible: !!driveCard.modelData.canEject
                        implicitWidth: ejRow.implicitWidth + 16; implicitHeight: 28; radius: 14
                        color: ejM.containsMouse ? Theme.tertiary : Theme.tonalHigh
                        Behavior on color { ColorAnimation { duration: ShellState.animMs(110) } }
                        RowLayout {
                            id: ejRow; anchors.centerIn: parent; spacing: 5
                            Text { text: "󰇖"; font.family: Theme.fontIcon; font.pixelSize: 12; color: ejM.containsMouse ? Theme.contrastInk(Theme.tertiary) : Theme.tertiary }
                            Text { text: I18n.t("disksEject"); font.family: Theme.fontUi; font.pixelSize: 10; font.weight: Font.Bold; color: ejM.containsMouse ? Theme.contrastInk(Theme.tertiary) : Theme.fgSurface }
                        }
                        MouseArea {
                            id: ejM; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor
                            onClicked: root.runAction("eject", driveCard.modelData.path)
                        }
                    }
                }

                // Partitions inside this Drive
                ColumnLayout {
                    Layout.fillWidth: true
                    spacing: 6

                    Repeater {
                        model: driveCard.modelData.partitions || []

                        Rectangle {
                            id: partRowCard
                            required property var modelData
                            Layout.fillWidth: true
                            implicitHeight: partCol.implicitHeight + 16
                            radius: Theme.rMd
                            color: Theme.tonalLow

                            ColumnLayout {
                                id: partCol
                                anchors.left: parent.left
                                anchors.right: parent.right
                                anchors.top: parent.top
                                anchors.margins: 9
                                spacing: 6

                                RowLayout {
                                    Layout.fillWidth: true
                                    spacing: 8

                                    ColumnLayout {
                                        Layout.fillWidth: true
                                        spacing: 2
                                        RowLayout {
                                            Layout.fillWidth: true
                                            spacing: 6
                                            Text {
                                                text: partRowCard.modelData.label
                                                    ? (partRowCard.modelData.label + " (" + partRowCard.modelData.name + ")")
                                                    : partRowCard.modelData.path
                                                font.family: Theme.fontUi; font.pixelSize: 12; font.weight: Font.DemiBold
                                                color: Theme.fgSurface; elide: Text.ElideRight
                                            }
                                            Rectangle {
                                                implicitWidth: fsTxt.implicitWidth + 10; implicitHeight: 17; radius: 8.5
                                                color: Theme.tonalHigh
                                                Text {
                                                    id: fsTxt; anchors.centerIn: parent
                                                    text: String(partRowCard.modelData.fstype || "raw").toUpperCase()
                                                    font.family: Theme.fontMono; font.pixelSize: 8; font.bold: true
                                                    color: Theme.fgSurfaceVariant
                                                }
                                            }
                                            Rectangle {
                                                visible: !!partRowCard.modelData.isSystem
                                                implicitWidth: sysPTxt.implicitWidth + 10; implicitHeight: 17; radius: 8.5
                                                color: Theme.primaryContainer
                                                Text {
                                                    id: sysPTxt; anchors.centerIn: parent
                                                    text: I18n.t("disksSystemBadge")
                                                    font.family: Theme.fontMono; font.pixelSize: 8; font.bold: true
                                                    color: Theme.fgPrimaryContainer
                                                }
                                            }
                                            Item { Layout.fillWidth: true }
                                        }
                                        Text {
                                            text: {
                                                const p = partRowCard.modelData;
                                                if (p.mounted) {
                                                    return p.mountpoint + "  ·  " + p.usedLabel + " / " + p.sizeLabel + "  (" + p.availLabel + " " + I18n.t("disksFreeLbl") + ")";
                                                }
                                                if (p.isSwap) return "[SWAP]  ·  " + p.sizeLabel;
                                                return I18n.t("disksNotMounted") + "  ·  " + p.sizeLabel;
                                            }
                                            font.family: Theme.fontMono; font.pixelSize: 10; color: Theme.fgSurfaceVariant
                                            elide: Text.ElideMiddle; Layout.fillWidth: true
                                        }
                                    }

                                    // Open in File Manager (for mounted partitions)
                                    Rectangle {
                                        visible: !!partRowCard.modelData.mounted
                                        implicitWidth: 28; implicitHeight: 26; radius: 13
                                        color: opFM.containsMouse ? Theme.primaryContainer : Theme.tonalMid
                                        Text { anchors.centerIn: parent; text: "󰉋"; font.family: Theme.fontIcon; font.pixelSize: 13; color: Theme.primary }
                                        MouseArea {
                                            id: opFM; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor
                                            onClicked: root.runAction("open", partRowCard.modelData.mountpoint)
                                        }
                                    }

                                    // Mount button
                                    Rectangle {
                                        visible: !!partRowCard.modelData.canMount
                                        implicitWidth: mntLbl.implicitWidth + 16; implicitHeight: 26; radius: 13
                                        color: mntM.containsMouse ? Theme.primary : Theme.primaryContainer
                                        Behavior on color { ColorAnimation { duration: ShellState.animMs(100) } }
                                        Text {
                                            id: mntLbl; anchors.centerIn: parent
                                            text: I18n.t("disksMount")
                                            font.family: Theme.fontUi; font.pixelSize: 10; font.weight: Font.Bold
                                            color: mntM.containsMouse ? Theme.contrastInk(Theme.primary) : Theme.fgPrimaryContainer
                                        }
                                        MouseArea {
                                            id: mntM; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor
                                            onClicked: root.runAction("mount", partRowCard.modelData.path)
                                        }
                                    }

                                    // Unmount button (non-system mounted partitions only)
                                    Rectangle {
                                        visible: !!partRowCard.modelData.canUnmount
                                        implicitWidth: umntLbl.implicitWidth + 16; implicitHeight: 26; radius: 13
                                        color: umntM.containsMouse ? Theme.errorColor : Theme.tonalHigh
                                        Behavior on color { ColorAnimation { duration: ShellState.animMs(100) } }
                                        Text {
                                            id: umntLbl; anchors.centerIn: parent
                                            text: I18n.t("disksUnmount")
                                            font.family: Theme.fontUi; font.pixelSize: 10; font.weight: Font.Bold
                                            color: umntM.containsMouse ? Theme.contrastInk(Theme.errorColor) : Theme.fgSurface
                                        }
                                        MouseArea {
                                            id: umntM; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor
                                            onClicked: root.runAction("unmount", partRowCard.modelData.path)
                                        }
                                    }
                                }

                                // Material 3 Usage Progress Bar for mounted partitions
                                Rectangle {
                                    visible: !!partRowCard.modelData.mounted
                                    Layout.fillWidth: true
                                    implicitHeight: 6
                                    radius: 3
                                    color: Theme.tonalHigh
                                    clip: true

                                    Rectangle {
                                        height: parent.height
                                        width: parent.width * Math.max(0.02, Math.min(1.0, (Number(partRowCard.modelData.usePct) || 0) / 100.0))
                                        radius: 3
                                        color: Number(partRowCard.modelData.usePct) >= 90 ? Theme.errorColor
                                            : (Number(partRowCard.modelData.usePct) >= 75 ? Theme.tertiary : Theme.primary)
                                        Behavior on width { NumberAnimation { duration: ShellState.animMs(240); easing.type: Easing.OutCubic } }
                                    }
                                }
                            }
                        }
                    }
                }
            }
        }
    }
}
