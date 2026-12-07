import QtQuick
import QtQuick.Effects

// The wallpaper, softly out of focus, with a pale wash over it. Behind the
// lock screen, the login screen and setup.
Item {
    id: root

    property string source: Prefs.wallpaper

    Rectangle {
        anchors.fill: parent
        color: "#eef2f6"
    }
    Image {
        id: wall
        anchors.fill: parent
        source: "file://" + root.source
        fillMode: Image.PreserveAspectCrop
        sourceSize: Qt.size(root.width, root.height)
        asynchronous: true
        visible: false
    }
    MultiEffect {
        source: wall
        anchors.fill: parent
        scale: 1.06
        blurEnabled: true
        blurMax: 64
        blur: 0.85
        saturation: 0.1
        opacity: wall.status === Image.Ready ? 1 : 0
        Behavior on opacity {
            NumberAnimation {
                duration: 500
            }
        }
    }
    Rectangle {
        anchors.fill: parent
        color: Theme.dark ? Qt.rgba(16 / 255, 22 / 255, 34 / 255, 0.55) : Qt.rgba(238 / 255, 242 / 255, 246 / 255, 0.30)
    }
}
