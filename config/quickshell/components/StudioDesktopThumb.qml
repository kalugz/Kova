import QtQuick
import QtQuick.Layouts
import "../services"

// Kova Material 3 Live Desktop Thumbnail Preview (shared bounded 420x240 wallpaper pixmap, 0% idle GPU)
// Renders the user's real wallpaper + miniature translucent app window + exact Kova Bar silhouette.
Rectangle {
    id: thumb

    property string barStyleOverride: ""
    property string barPosOverride: ""
    property real surfaceOpacityOverride: -1
    property bool solidOverride: false
    property bool showDock: false
    property real thumbRadius: 14

    readonly property string effStyle: barStyleOverride.length > 0 ? barStyleOverride : (ShellState.barStyle || "crown")
    readonly property string effPos: barPosOverride.length > 0 ? barPosOverride : (ShellState.barPosition || "top")
    readonly property bool isVert: effPos === "left" || effPos === "right"
    readonly property bool effSolid: surfaceOpacityOverride >= 0 ? solidOverride : (ShellState.glassMode === "solid")
    readonly property real effAlpha: surfaceOpacityOverride >= 0
        ? surfaceOpacityOverride
        : (effSolid ? 1.0 : Math.max(0.45, Math.min(0.95, ShellState.frostedOpacity)))
    readonly property color barFill: Qt.rgba(Theme.surface.r, Theme.surface.g, Theme.surface.b, effSolid ? 0.98 : Math.min(0.94, effAlpha + 0.08))
    readonly property color winFill: Qt.rgba(Theme.surfaceContainer.r, Theme.surfaceContainer.g, Theme.surfaceContainer.b, effSolid ? 0.98 : Math.max(0.50, effAlpha))
    readonly property real winRad: Math.max(4, Math.min(12, Math.round((ShellState.rounding || 16) * 0.55)))

    radius: thumbRadius
    color: Theme.surfaceContainerLow
    clip: true

    // Fallback ambient Material You gradient when wallpaper hasn't loaded
    Rectangle {
        anchors.fill: parent
        visible: wallImg.status !== Image.Ready
        gradient: Gradient {
            GradientStop { position: 0.0; color: Qt.tint(Theme.surface, Qt.rgba(Theme.primaryContainer.r, Theme.primaryContainer.g, Theme.primaryContainer.b, 0.45)) }
            GradientStop { position: 1.0; color: Theme.surfaceContainerLowest }
        }
    }

    // Real user wallpaper (shared cached low-res 420x240 pixmap across all Studio cards!)
    Image {
        id: wallImg
        anchors.fill: parent
        source: ShellState.currentWallpaper ? ("file://" + encodeURI(ShellState.currentWallpaper)) : ""
        fillMode: Image.PreserveAspectCrop
        asynchronous: true
        cache: true
        sourceSize.width: 420
        sourceSize.height: 240
    }

    // Subtle vignette for miniature bar contrast
    Rectangle {
        anchors.fill: parent
        gradient: Gradient {
            GradientStop { position: 0.0; color: Qt.rgba(0, 0, 0, 0.16) }
            GradientStop { position: 0.5; color: "transparent" }
            GradientStop { position: 1.0; color: Qt.rgba(0, 0, 0, 0.24) }
        }
    }

    // Miniature App Window (reflects active surface translucency, rounding & border accent)
    Rectangle {
        id: miniWin
        width: Math.round(parent.width * 0.58)
        height: Math.round(parent.height * 0.56)
        x: thumb.effPos === "left"
            ? Math.round(parent.width * 0.26)
            : (thumb.effPos === "right" ? Math.round(parent.width * 0.14) : Math.round(parent.width * 0.18))
        y: thumb.effPos === "bottom" ? Math.round(parent.height * 0.14) : Math.round(parent.height * 0.24)
        radius: thumb.winRad
        color: thumb.winFill
        border.width: 1
        border.color: Qt.rgba(Theme.primary.r, Theme.primary.g, Theme.primary.b, thumb.effSolid ? 0.42 : 0.28)

        Column {
            anchors.left: parent.left
            anchors.right: parent.right
            anchors.top: parent.top
            anchors.margins: Math.max(7, Math.round(parent.height * 0.12))
            spacing: Math.max(4, Math.round(parent.height * 0.08))

            Rectangle {
                width: parent.width * 0.44
                height: Math.max(3, Math.round(miniWin.height * 0.055))
                radius: height / 2
                color: Qt.rgba(Theme.fgSurface.r, Theme.fgSurface.g, Theme.fgSurface.b, 0.55)
            }
            Rectangle {
                width: parent.width * 0.72
                height: Math.max(3, Math.round(miniWin.height * 0.045))
                radius: height / 2
                color: Qt.rgba(Theme.fgSurfaceVariant.r, Theme.fgSurfaceVariant.g, Theme.fgSurfaceVariant.b, 0.34)
            }
            Rectangle {
                width: parent.width * 0.32
                height: Math.max(3, Math.round(miniWin.height * 0.045))
                radius: height / 2
                color: Qt.rgba(Theme.primary.r, Theme.primary.g, Theme.primary.b, 0.55)
            }
        }
    }

    // ---- HORIZONTAL BAR PREVIEWS (Top / Bottom) ----
    Item {
        visible: !thumb.isVert
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.top: thumb.effPos === "top" ? parent.top : undefined
        anchors.bottom: thumb.effPos === "bottom" ? parent.bottom : undefined
        height: Math.max(14, Math.round(parent.height * 0.125))

        // 1. Attached OR Sculpted ("crown") edge-to-edge bar
        Rectangle {
            visible: thumb.effStyle === "attached" || thumb.effStyle === "crown"
            anchors.fill: parent
            color: thumb.barFill

            // Left dots (emblem + workspaces)
            Row {
                anchors.left: parent.left
                anchors.verticalCenter: parent.verticalCenter
                anchors.leftMargin: 8
                spacing: 4
                Rectangle { width: 5; height: 5; radius: 2.5; color: Theme.primary; anchors.verticalCenter: parent.verticalCenter }
                Rectangle { width: 14; height: 4; radius: 2; color: Qt.rgba(Theme.primary.r, Theme.primary.g, Theme.primary.b, 0.72); anchors.verticalCenter: parent.verticalCenter }
                Rectangle { width: 4; height: 4; radius: 2; color: Qt.rgba(Theme.fgSurface.r, Theme.fgSurface.g, Theme.fgSurface.b, 0.38); anchors.verticalCenter: parent.verticalCenter }
            }

            // Center Dynamic Island pill (extra prominent in Sculpted/crown!)
            Rectangle {
                anchors.centerIn: parent
                width: Math.round(parent.width * (thumb.effStyle === "crown" ? 0.22 : 0.16))
                height: Math.max(5, Math.round(parent.height * 0.44))
                radius: height / 2
                color: thumb.effStyle === "crown"
                    ? Qt.rgba(Theme.primaryContainer.r, Theme.primaryContainer.g, Theme.primaryContainer.b, 0.95)
                    : Qt.rgba(Theme.fgSurface.r, Theme.fgSurface.g, Theme.fgSurface.b, 0.72)
            }

            // Right system icons
            Row {
                anchors.right: parent.right
                anchors.verticalCenter: parent.verticalCenter
                anchors.rightMargin: 8
                spacing: 4
                Rectangle { width: 4; height: 4; radius: 2; color: Qt.rgba(Theme.fgSurface.r, Theme.fgSurface.g, Theme.fgSurface.b, 0.55) }
                Rectangle { width: 4; height: 4; radius: 2; color: Qt.rgba(Theme.fgSurface.r, Theme.fgSurface.g, Theme.fgSurface.b, 0.55) }
                Rectangle { width: 5; height: 5; radius: 2.5; color: Theme.tertiary }
            }
        }

        // 2. Floating single rounded bar
        Rectangle {
            visible: thumb.effStyle === "floating"
            anchors.fill: parent
            anchors.leftMargin: 7
            anchors.rightMargin: 7
            anchors.topMargin: thumb.effPos === "top" ? 5 : 2
            anchors.bottomMargin: thumb.effPos === "bottom" ? 5 : 2
            radius: height / 2
            color: thumb.barFill
            border.width: 1
            border.color: Qt.rgba(Theme.fgSurface.r, Theme.fgSurface.g, Theme.fgSurface.b, 0.14)

            Row {
                anchors.left: parent.left; anchors.verticalCenter: parent.verticalCenter; anchors.leftMargin: 7; spacing: 4
                Rectangle { width: 5; height: 5; radius: 2.5; color: Theme.primary }
                Rectangle { width: 12; height: 4; radius: 2; color: Qt.rgba(Theme.fgSurface.r, Theme.fgSurface.g, Theme.fgSurface.b, 0.45) }
            }
            Rectangle {
                anchors.centerIn: parent
                width: Math.round(parent.width * 0.16); height: 4; radius: 2
                color: Qt.rgba(Theme.fgSurface.r, Theme.fgSurface.g, Theme.fgSurface.b, 0.78)
            }
            Row {
                anchors.right: parent.right; anchors.verticalCenter: parent.verticalCenter; anchors.rightMargin: 7; spacing: 3
                Rectangle { width: 4; height: 4; radius: 2; color: Qt.rgba(Theme.fgSurface.r, Theme.fgSurface.g, Theme.fgSurface.b, 0.55) }
                Rectangle { width: 4; height: 4; radius: 2; color: Theme.primary }
            }
        }

        // 3. Pills (3 separated floating capsules)
        RowLayout {
            visible: thumb.effStyle === "pills"
            anchors.fill: parent
            anchors.leftMargin: 7
            anchors.rightMargin: 7
            anchors.topMargin: thumb.effPos === "top" ? 5 : 2
            anchors.bottomMargin: thumb.effPos === "bottom" ? 5 : 2

            Rectangle {
                implicitWidth: Math.round(thumb.width * 0.22)
                Layout.fillHeight: true
                radius: height / 2
                color: thumb.barFill
                Row {
                    anchors.centerIn: parent; spacing: 3
                    Rectangle { width: 4; height: 4; radius: 2; color: Theme.primary }
                    Rectangle { width: 10; height: 3; radius: 1.5; color: Qt.rgba(Theme.fgSurface.r, Theme.fgSurface.g, Theme.fgSurface.b, 0.55) }
                }
            }
            Item { Layout.fillWidth: true }
            Rectangle {
                implicitWidth: Math.round(thumb.width * 0.20)
                Layout.fillHeight: true
                radius: height / 2
                color: thumb.barFill
                Rectangle { anchors.centerIn: parent; width: parent.width * 0.55; height: 3.5; radius: 2; color: Qt.rgba(Theme.fgSurface.r, Theme.fgSurface.g, Theme.fgSurface.b, 0.80) }
            }
            Item { Layout.fillWidth: true }
            Rectangle {
                implicitWidth: Math.round(thumb.width * 0.20)
                Layout.fillHeight: true
                radius: height / 2
                color: thumb.barFill
                Row {
                    anchors.centerIn: parent; spacing: 3
                    Rectangle { width: 4; height: 4; radius: 2; color: Qt.rgba(Theme.fgSurface.r, Theme.fgSurface.g, Theme.fgSurface.b, 0.55) }
                    Rectangle { width: 4; height: 4; radius: 2; color: Theme.tertiary }
                }
            }
        }

        // 4. Island (Dynamic Island centered notch)
        Rectangle {
            visible: thumb.effStyle === "island"
            anchors.horizontalCenter: parent.horizontalCenter
            anchors.top: thumb.effPos === "top" ? parent.top : undefined
            anchors.bottom: thumb.effPos === "bottom" ? parent.bottom : undefined
            width: Math.round(parent.width * 0.36)
            height: parent.height + 2
            radius: Math.round(height * 0.5)
            color: thumb.barFill
            border.width: 1
            border.color: Qt.rgba(Theme.primary.r, Theme.primary.g, Theme.primary.b, 0.35)

            Row {
                anchors.centerIn: parent
                spacing: 6
                Rectangle { width: 5; height: 5; radius: 2.5; color: Theme.primary }
                Rectangle { width: Math.round(thumb.width * 0.12); height: 4; radius: 2; color: Qt.rgba(Theme.fgSurface.r, Theme.fgSurface.g, Theme.fgSurface.b, 0.85) }
                Rectangle { width: 5; height: 5; radius: 2.5; color: Theme.tertiary }
            }
        }
    }

    // ---- VERTICAL SIDEBAR PREVIEW (Left / Right) ----
    Rectangle {
        visible: thumb.isVert
        anchors.top: parent.top
        anchors.bottom: parent.bottom
        anchors.left: thumb.effPos === "left" ? parent.left : undefined
        anchors.right: thumb.effPos === "right" ? parent.right : undefined
        anchors.margins: (thumb.effStyle === "floating" || thumb.effStyle === "pills") ? 5 : 0
        width: Math.max(14, Math.round(parent.width * 0.085))
        radius: (thumb.effStyle === "floating" || thumb.effStyle === "pills") ? width / 2 : 0
        color: thumb.barFill

        Column {
            anchors.centerIn: parent
            spacing: 5
            Rectangle { width: 6; height: 6; radius: 3; color: Theme.primary; anchors.horizontalCenter: parent.horizontalCenter }
            Rectangle { width: 4; height: 14; radius: 2; color: Qt.rgba(Theme.primary.r, Theme.primary.g, Theme.primary.b, 0.72); anchors.horizontalCenter: parent.horizontalCenter }
            Rectangle { width: 4; height: 4; radius: 2; color: Qt.rgba(Theme.fgSurface.r, Theme.fgSurface.g, Theme.fgSurface.b, 0.45); anchors.horizontalCenter: parent.horizontalCenter }
            Rectangle { width: 6; height: 6; radius: 3; color: Theme.tertiary; anchors.horizontalCenter: parent.horizontalCenter }
        }
    }

    // Optional mini bottom dock preview (used on Home Hero card)
    Rectangle {
        visible: thumb.showDock && thumb.effPos !== "bottom"
        anchors.horizontalCenter: parent.horizontalCenter
        anchors.bottom: parent.bottom
        anchors.bottomMargin: 5
        width: Math.round(parent.width * 0.34)
        height: 11
        radius: 5.5
        color: thumb.barFill
        border.width: 1
        border.color: Qt.rgba(Theme.fgSurface.r, Theme.fgSurface.g, Theme.fgSurface.b, 0.14)

        Row {
            anchors.centerIn: parent
            spacing: 5
            Rectangle { width: 5; height: 5; radius: 1.5; color: Theme.primary }
            Rectangle { width: 5; height: 5; radius: 1.5; color: Theme.secondary }
            Rectangle { width: 5; height: 5; radius: 1.5; color: Theme.tertiary }
            Rectangle { width: 5; height: 5; radius: 1.5; color: Theme.fgSurfaceVariant }
        }
    }
}
