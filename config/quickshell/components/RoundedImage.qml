import QtQuick
import QtQuick.Effects

// Image with crisp rounded corners (stable sourceSize prevents aborting HTTP art fetches during morph animations)
Item {
    id: root

    property url source: ""
    property real radius: 16
    property int fillMode: Image.PreserveAspectCrop
    property real imageOpacity: 1.0
    property int sourceWidth: 0
    property int sourceHeight: 0
    property bool cacheImage: false
    readonly property int status: img.status

    Image {
        id: img
        anchors.fill: parent
        source: root.visible ? root.source : ""
        fillMode: root.fillMode
        asynchronous: true
        cache: root.cacheImage
        sourceSize.width: root.sourceWidth > 0 ? root.sourceWidth : 256
        sourceSize.height: root.sourceHeight > 0 ? root.sourceHeight : 256
        visible: false
    }

    Loader {
        anchors.fill: parent
        active: root.visible && img.status === Image.Ready
        sourceComponent: Item {
            anchors.fill: parent

            Rectangle {
                id: maskRect
                anchors.fill: parent
                radius: root.radius
                color: "#ffffff"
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
            }
        }
    }
}
