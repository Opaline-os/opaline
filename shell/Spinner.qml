import QtQuick

// A small ring with a bead running around it.
Item {
    id: root

    property bool running: true
    property color color: "white"

    width: 16
    height: 16

    Rectangle {
        anchors.fill: parent
        radius: width / 2
        color: "transparent"
        border.width: 2.2
        border.color: Theme.alpha(root.color, 0.9)
    }
    Item {
        anchors.fill: parent
        RotationAnimation on rotation {
            running: root.running && root.visible
            from: 0
            to: 360
            duration: 800
            loops: Animation.Infinite
        }
        Rectangle {
            width: 6
            height: 6
            radius: 3
            x: root.width / 2 - 3
            y: -2
            color: root.color
        }
    }
}
