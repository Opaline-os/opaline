import QtQuick

// The battery from the mockup: outline, nub, and a fill that tracks charge.
Item {
    id: root

    property real level: 1
    property bool charging: false
    readonly property color tint: !charging && level < 0.15 ? "#ff8a80" : Theme.onSmoke

    implicitWidth: 16
    implicitHeight: 16

    Rectangle {
        x: 1.7
        y: 4.7
        width: 11.3
        height: 6.7
        radius: 2
        color: "transparent"
        border.color: root.tint
        border.width: 1.5
        Rectangle {
            x: 1.7
            y: 1.7
            height: parent.height - 3.4
            width: Math.max(1.2, (parent.width - 3.4) * Math.min(1, root.level))
            radius: 0.9
            color: root.tint
        }
    }
    Rectangle {
        x: 13.9
        y: 7
        width: 1.5
        height: 2
        radius: 0.75
        color: root.tint
    }
}
