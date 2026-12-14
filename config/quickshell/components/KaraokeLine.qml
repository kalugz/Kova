import QtQuick
import "../services"

// Apple Music Sing-style word-by-word karaoke sweep line (supports single-line bar mode & wrapped popup mode)
Item {
    id: root

    property string text: ""
    property real progress: 0.0
    property int pixelSize: 14
    property bool singleLine: false
    property real maxWidth: 290
    property color activeColor: Theme.primary
    property color dimColor: Theme.fgSurface

    property real enterOffsetY: 0
    property real enterOpacity: 1.0

    onTextChanged: {
        if (singleLine && text.length > 0) {
            lineEnterAnim.restart();
        }
    }

    ParallelAnimation {
        id: lineEnterAnim
        NumberAnimation { target: root; property: "enterOffsetY"; from: 7; to: 0; duration: 220; easing.type: Easing.OutCubic }
        NumberAnimation { target: root; property: "enterOpacity"; from: 0.0; to: 1.0; duration: 200; easing.type: Easing.OutCubic }
    }

    // Split line into character-length-weighted word intervals [start, end] in 0..1
    readonly property var wordsModel: {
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
        ? Math.min(maxWidth, singleRow.implicitWidth + 2)
        : flowWrap.implicitWidth
    implicitHeight: singleLine
        ? (singleRow.implicitHeight + 4)
        : (flowWrap.implicitHeight + 4)
    clip: singleLine

    // Single-line horizontal ticker mode (for Top Bar Dynamic Island)
    Row {
        id: singleRow
        visible: root.singleLine
        spacing: 4
        y: 2 + root.enterOffsetY
        opacity: root.enterOpacity
        x: {
            if (!root.singleLine || implicitWidth <= root.width) return 0;
            const overflow = implicitWidth - root.width;
            const pan = Math.max(0.0, Math.min(1.0, (root.progress - 0.18) / 0.64));
            return -overflow * pan;
        }

        Repeater {
            model: root.singleLine ? root.wordsModel : []

            delegate: Item {
                id: sWord
                required property var modelData
                readonly property real wp: Math.max(0.0, Math.min(1.0, (root.progress - modelData.start) / Math.max(0.01, modelData.end - modelData.start)))
                readonly property real lift: (wp > 0.0 && wp < 1.0) ? (-1.6 * Math.sin(wp * Math.PI)) : 0.0

                width: sBase.implicitWidth
                height: sBase.implicitHeight

                Text {
                    id: sBase
                    y: sWord.lift
                    text: sWord.modelData.word
                    font.family: Theme.fontUi
                    font.pixelSize: root.pixelSize
                    font.weight: Font.DemiBold
                    color: root.dimColor
                    opacity: 0.38
                }

                Item {
                    y: sWord.lift
                    width: sBase.implicitWidth * sWord.wp
                    height: sBase.implicitHeight
                    clip: true

                    Text {
                        text: sWord.modelData.word
                        font.family: Theme.fontUi
                        font.pixelSize: root.pixelSize
                        font.weight: Font.DemiBold
                        color: root.activeColor
                    }
                }
            }
        }
    }

    // Multi-line wrapped karaoke mode (for expanded Dynamic Island MediaPopup)
    Flow {
        id: flowWrap
        visible: !root.singleLine
        width: root.width
        spacing: 5
        y: 2

        Repeater {
            model: !root.singleLine ? root.wordsModel : []

            delegate: Item {
                id: fWord
                required property var modelData
                readonly property real wp: Math.max(0.0, Math.min(1.0, (root.progress - modelData.start) / Math.max(0.01, modelData.end - modelData.start)))
                readonly property real lift: (wp > 0.0 && wp < 1.0) ? (-2.0 * Math.sin(wp * Math.PI)) : 0.0

                width: fBase.implicitWidth
                height: fBase.implicitHeight

                Text {
                    id: fBase
                    y: fWord.lift
                    text: fWord.modelData.word
                    font.family: Theme.fontUi
                    font.pixelSize: root.pixelSize
                    font.weight: Font.Bold
                    color: root.dimColor
                    opacity: 0.34
                }

                Item {
                    y: fWord.lift
                    width: fBase.implicitWidth * fWord.wp
                    height: fBase.implicitHeight
                    clip: true

                    Text {
                        text: fWord.modelData.word
                        font.family: Theme.fontUi
                        font.pixelSize: root.pixelSize
                        font.weight: Font.Bold
                        color: root.activeColor
                    }
                }
            }
        }
    }
}
