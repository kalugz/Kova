import QtQuick
import "../services"

// Kova Rolling Clock — Smooth Per-Character Vertical Slot-Reel Digit Animation
// Only the specific digits that actually change roll upward smoothly (old slides out,
// new springs in from below); colons and unchanged digits stay completely still.
// Zero idle timers, 0% idle GPU!
Row {
    id: root

    property string text: ""
    property string fontFamily: Theme.fontUi
    property int pixelSize: 14
    property int fontWeight: Font.DemiBold
    property color textColor: Theme.primary
    property int animDuration: 300

    spacing: 0

    Repeater {
        model: root.text.length

        Item {
            id: slot
            required property int index
            readonly property string ch: (index < root.text.length) ? root.text.charAt(index) : ""

            property string currCh: ch
            property string prevCh: ""
            property real prog: 1.0

            // Measure exact glyph width & height without horizontal jitter
            Text {
                id: metricRef
                visible: false
                text: slot.ch === " " ? " " : (/[0-9]/.test(slot.ch) ? "0" : slot.ch)
                font.family: root.fontFamily
                font.pixelSize: root.pixelSize
                font.weight: root.fontWeight
            }

            width: Math.ceil(metricRef.implicitWidth)
            height: Math.ceil(metricRef.implicitHeight)
            clip: true

            onChChanged: {
                if (ch !== currCh) {
                    prevCh = currCh;
                    currCh = ch;
                    rollAnim.restart();
                }
            }

            NumberAnimation {
                id: rollAnim
                target: slot
                property: "prog"
                from: 0.0
                to: 1.0
                duration: ShellState.animMs(root.animDuration)
                easing.type: Easing.OutBack
                easing.overshoot: 0.45
                onStopped: slot.prevCh = ""
            }

            // Outgoing previous digit sliding smoothly upward
            Text {
                visible: slot.prevCh.length > 0 && slot.prog < 0.99
                anchors.horizontalCenter: parent.horizontalCenter
                y: -slot.height * 0.85 * Math.min(1.0, slot.prog)
                opacity: Math.max(0.0, 1.0 - slot.prog * 1.45)
                text: slot.prevCh
                font.family: root.fontFamily
                font.pixelSize: root.pixelSize
                font.weight: root.fontWeight
                color: root.textColor
            }

            // Incoming new digit springing cleanly up into place
            Text {
                anchors.horizontalCenter: parent.horizontalCenter
                y: slot.height * 0.85 * (1.0 - slot.prog)
                opacity: Math.min(1.0, 0.25 + slot.prog * 0.85)
                text: slot.currCh
                font.family: root.fontFamily
                font.pixelSize: root.pixelSize
                font.weight: root.fontWeight
                color: root.textColor
            }
        }
    }
}
