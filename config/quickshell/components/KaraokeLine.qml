import QtQuick
import QtQuick.Effects
import "../services"

// Apple Music Sing-style word-by-word karaoke sweep line (single-line bar mode & wrapped StandBy/popup mode)
// Optional single-pass MultiEffect bloom glow strictly on the active revealed words (0% extra GPU when off/paused/Solid/GameMode).
Item {
    id: root

    property string text: ""
    property real progress: 0.0
    property int pixelSize: 14
    property bool singleLine: false
    property real maxWidth: 290
    property color activeColor: Theme.primary
    property color dimColor: Theme.fgSurface
    property bool glowEnabled: false
    property real glowStrength: 0.85
    property bool textShadow: false

    readonly property bool glowActive: root.visible && glowEnabled && text.length > 0 && !ShellState.gameMode && ShellState.glassMode !== "solid"

    property real enterOffsetY: 0
    property real enterOpacity: 1.0

    onTextChanged: {
        lineEnterAnim.stop();
        if (root.visible && singleLine && text.length > 0 && ShellState.animMs(1) > 0) {
            enterOffsetY = 7;
            enterOpacity = 0.0;
            lineEnterAnim.start();
        } else {
            enterOffsetY = 0;
            enterOpacity = 1.0;
        }
    }

    ParallelAnimation {
        id: lineEnterAnim
        NumberAnimation { target: root; property: "enterOffsetY"; from: 7; to: 0; duration: ShellState.animMs(220); easing.type: Easing.OutCubic }
        NumberAnimation { target: root; property: "enterOpacity"; from: 0.0; to: 1.0; duration: ShellState.animMs(200); easing.type: Easing.OutCubic }
    }

    // Split line into character-length-weighted word intervals [start, end] in 0..1
    readonly property var wordsModel: {
        if (!root.visible) return [];
        const cleaned = (text || "").trim();
        if (cleaned.length === 0) return [];
        const raw = cleaned.split(/\s+/);
        let totalWeight = 0;
        const weights = [];
        for (let i = 0; i < raw.length; i++) {
            const w = raw[i].length + 1.4;
            weights.push(w);
            totalWeight += w;
        }
        const out = [];
        let acc = 0;
        for (let j = 0; j < raw.length; j++) {
            const s = acc / totalWeight;
            acc += weights[j];
            const e = acc / totalWeight;
            out.push({ word: raw[j], start: s, end: e });
        }
        return out;
    }

    implicitWidth: singleLine
        ? Math.min(maxWidth, singleDimRow.implicitWidth + 2)
        : flowDimWrap.implicitWidth
    implicitHeight: singleLine
        ? (singleDimRow.implicitHeight + 4)
        : (flowDimWrap.implicitHeight + 4)
    clip: singleLine && !glowActive

    readonly property real singlePanX: {
        if (!root.singleLine || singleDimRow.implicitWidth <= root.width) return 0;
        const overflow = singleDimRow.implicitWidth - root.width;
        const pan = Math.max(0.0, Math.min(1.0, (root.progress - 0.18) / 0.64));
        return -overflow * pan;
    }

    // =========================================================================
    // SINGLE-LINE MODE (Bar / Sidebar / Vinyl Subtitle)
    // =========================================================================
    Row {
        id: singleDimRow
        visible: root.singleLine
        spacing: 4
        x: root.singlePanX
        y: 2 + root.enterOffsetY
        opacity: root.enterOpacity

        Repeater {
            model: root.singleLine ? root.wordsModel : []
            delegate: Item {
                id: sdWord
                required property var modelData
                readonly property real wp: Math.max(0.0, Math.min(1.0, (root.progress - modelData.start) / Math.max(0.01, modelData.end - modelData.start)))
                readonly property real lift: (wp > 0.0 && wp < 1.0) ? (-1.6 * Math.sin(wp * Math.PI)) : 0.0
                width: sdTxt.implicitWidth
                height: sdTxt.implicitHeight

                Text {
                    id: sdTxt
                    y: sdWord.lift
                    text: sdWord.modelData.word
                    font.family: Theme.fontUi
                    font.pixelSize: root.pixelSize
                    font.weight: Font.DemiBold
                    color: root.dimColor
                    opacity: 0.38
                }
            }
        }
    }

    // Single-pass lazy bloom halo strictly behind revealed single-line active words
    Loader {
        active: root.singleLine && root.glowActive
        anchors.fill: singleActiveRow
        z: 1
        sourceComponent: MultiEffect {
            source: singleActiveRow
            autoPaddingEnabled: true
            paddingRect: Qt.rect(20, 16, 20, 16)
            blurEnabled: true
            blur: 0.78
            blurMax: 24
            brightness: 0.25
            opacity: root.glowStrength
        }
    }

    Row {
        id: singleActiveRow
        visible: root.singleLine
        z: 2
        spacing: 4
        x: root.singlePanX
        y: 2 + root.enterOffsetY
        opacity: root.enterOpacity

        Repeater {
            model: root.singleLine ? root.wordsModel : []
            delegate: Item {
                id: saWord
                required property var modelData
                readonly property real wp: Math.max(0.0, Math.min(1.0, (root.progress - modelData.start) / Math.max(0.01, modelData.end - modelData.start)))
                readonly property real lift: (wp > 0.0 && wp < 1.0) ? (-1.6 * Math.sin(wp * Math.PI)) : 0.0
                width: saTxt.implicitWidth
                height: saTxt.implicitHeight

                Item {
                    y: saWord.lift
                    width: saTxt.implicitWidth * saWord.wp
                    height: saTxt.implicitHeight
                    clip: true

                    Text {
                        id: saTxt
                        text: saWord.modelData.word
                        font.family: Theme.fontUi
                        font.pixelSize: root.pixelSize
                        font.weight: Font.DemiBold
                        color: root.activeColor
                    }
                }
            }
        }
    }

    // =========================================================================
    // MULTI-LINE WRAPPED MODE (Ambient StandBy & Media Hub)
    // =========================================================================
    Flow {
        id: flowDimWrap
        visible: !root.singleLine
        width: root.width
        spacing: Math.max(5, Math.round(root.pixelSize * 0.20))
        y: 2

        Repeater {
            model: !root.singleLine ? root.wordsModel : []
            delegate: Item {
                id: fdWord
                required property var modelData
                readonly property real wp: Math.max(0.0, Math.min(1.0, (root.progress - modelData.start) / Math.max(0.01, modelData.end - modelData.start)))
                readonly property real lift: (wp > 0.0 && wp < 1.0) ? (-2.2 * Math.sin(wp * Math.PI)) : 0.0
                width: fdTxt.implicitWidth
                height: fdTxt.implicitHeight

                Text {
                    id: fdTxt
                    y: fdWord.lift
                    text: fdWord.modelData.word
                    font.family: Theme.fontUi
                    font.pixelSize: root.pixelSize
                    font.weight: Font.Bold
                    color: root.dimColor
                    opacity: root.textShadow ? 0.48 : 0.34
                    style: root.textShadow ? Text.Raised : Text.Normal
                    styleColor: Qt.rgba(0, 0, 0, 0.52)
                }
            }
        }
    }

    // Single-pass lazy Apple Music Sing bloom strictly on illuminated active words
    Loader {
        active: !root.singleLine && root.glowActive
        anchors.fill: flowActiveWrap
        z: 1
        sourceComponent: MultiEffect {
            source: flowActiveWrap
            autoPaddingEnabled: true
            paddingRect: Qt.rect(24, 20, 24, 20)
            blurEnabled: true
            blur: 0.82
            blurMax: 28
            brightness: 0.28
            opacity: root.glowStrength
        }
    }

    Flow {
        id: flowActiveWrap
        visible: !root.singleLine
        z: 2
        width: root.width
        spacing: Math.max(5, Math.round(root.pixelSize * 0.20))
        y: 2

        Repeater {
            model: !root.singleLine ? root.wordsModel : []
            delegate: Item {
                id: faWord
                required property var modelData
                readonly property real wp: Math.max(0.0, Math.min(1.0, (root.progress - modelData.start) / Math.max(0.01, modelData.end - modelData.start)))
                readonly property real lift: (wp > 0.0 && wp < 1.0) ? (-2.2 * Math.sin(wp * Math.PI)) : 0.0
                width: faTxt.implicitWidth
                height: faTxt.implicitHeight

                Item {
                    y: faWord.lift
                    width: faTxt.implicitWidth * faWord.wp
                    height: faTxt.implicitHeight
                    clip: true

                    Text {
                        id: faTxt
                        text: faWord.modelData.word
                        font.family: Theme.fontUi
                        font.pixelSize: root.pixelSize
                        font.weight: Font.Bold
                        color: root.activeColor
                        style: root.textShadow ? Text.Raised : Text.Normal
                        styleColor: Qt.rgba(0, 0, 0, 0.56)
                    }
                }
            }
        }
    }
}
