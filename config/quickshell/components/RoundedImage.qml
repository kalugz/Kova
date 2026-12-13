import QtQuick
import QtQuick.Effects

// Obraz z idealnie zaokrąglonymi rogami (MultiEffect mask — brak kwadratowych rogów!)
Item {
    id: root

    property url source: ""
    property real radius: 16
    property int fillMode: Image.PreserveAspectCrop
    property real imageOpacity: 1.0
    property int sourceWidth: 0
    property int sourceHeight: 0
    readonly property int status: img.status

    Image {
        id: img
        anchors.fill: parent
        source: root.source
        fillMode: root.fillMode
        asynchronous: true
        sourceSize.width: root.sourceWidth > 0 ? root.sourceWidth : width * 2
        sourceSize.height: root.sourceHeight > 0 ? root.sourceHeight : height * 2
        visible: false
    }

    Rectangle {
        id: maskRect
        anchors.fill: parent
        radius: root.radius
        visible: false
        layer.enabled: true
        layer.smooth: true
    }

    MultiEffect {
        anchors.fill: parent
        source: img
        maskEnabled: true
        maskSource: maskRect
        maskThresholdMin: 0.5
        maskSpreadAtMin: 1.0
        opacity: root.imageOpacity
        visible: img.status === Image.Ready
    }
}
