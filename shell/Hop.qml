import QtQuick

// The pebble, hopping in place with a soft shadow: the same bounce as the
// boot screen, so setup picks up right where boot left off.
Item {
    id: root

    property real size: 96
    property real hopHeight: size * 0.9
    property bool running: visible

    width: size
    height: size + hopHeight

    // 0..1 through one hop
    property real t: 0
    NumberAnimation on t {
        running: root.running
        from: 0
        to: 1
        duration: 920
        loops: Animation.Infinite
    }

    readonly property real lift: 4 * hopHeight * t * (1 - t)
    readonly property real near: Math.min(t, 1 - t) / 0.1
    readonly property real squash: near < 1 ? (1 - near) * 0.17 : 0

    Rectangle {
        // the shadow shrinks and fades as the pebble rises
        readonly property real k: 1 - 0.55 * root.lift / root.hopHeight
        width: root.size * 1.1 * k
        height: width * 0.22
        radius: height / 2
        anchors.horizontalCenter: parent.horizontalCenter
        y: parent.height - height / 2 - 2
        color: Theme.alpha(Theme.ink, 0.12 + 0.18 * k)
    }

    Image {
        source: "assets/mark.svg"
        sourceSize: Qt.size(root.size * 2, root.size * 2)
        width: root.size * (1 + root.squash)
        height: root.size * (1 - root.squash)
        anchors.horizontalCenter: parent.horizontalCenter
        y: root.height - height - root.lift
        smooth: true
    }
}
