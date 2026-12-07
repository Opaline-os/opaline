import QtQuick
import Quickshell.Widgets

// Someone's picture, or their initial on an accent gradient when there isn't one.
Item {
    id: root

    property string name: ""
    property string source: ""
    property real size: 64

    width: size
    height: size

    Rectangle {
        anchors.fill: parent
        radius: width / 2
        visible: picture.status !== Image.Ready
        gradient: Gradient {
            GradientStop { position: 0; color: Qt.lighter(Theme.accent, 1.35) }
            GradientStop { position: 1; color: Theme.accent }
        }
        Text {
            anchors.centerIn: parent
            text: root.name.length ? root.name.charAt(0).toUpperCase() : "?"
            color: "white"
            font.family: Theme.font
            font.pixelSize: Math.round(root.size * 0.42)
            font.weight: Font.ExtraBold
        }
    }
    ClippingRectangle {
        anchors.fill: parent
        radius: width / 2
        color: "transparent"
        visible: picture.status === Image.Ready
        Image {
            id: picture
            anchors.fill: parent
            source: root.source ? "file://" + root.source : ""
            sourceSize: Qt.size(root.size * 2, root.size * 2)
            fillMode: Image.PreserveAspectCrop
            asynchronous: true
            // pictures change in place (same path), so don't trust the cache
            cache: false
        }
    }
    Rectangle {
        anchors.fill: parent
        radius: width / 2
        color: "transparent"
        border.width: 2
        border.color: Theme.edge(0.9)
    }
}
