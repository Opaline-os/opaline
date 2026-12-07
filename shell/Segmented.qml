import QtQuick

// A row of choices where exactly one is picked; the highlight slides over.
Rectangle {
    id: root

    property var options: []   // [{ label, value }]
    property var current
    signal picked(var value)

    readonly property int index: options.findIndex(o => o.value === current)

    width: parent ? parent.width : 300
    height: 38
    radius: 12
    color: Theme.wash(0.06)

    Rectangle {
        visible: root.index >= 0
        x: 3 + root.index * (root.width - 6) / Math.max(1, root.options.length)
        y: 3
        width: (root.width - 6) / Math.max(1, root.options.length)
        height: root.height - 6
        radius: 9
        color: Theme.dark ? Qt.rgba(1, 1, 1, 0.14) : "white"
        border.color: Theme.alpha(Theme.accent, 0.35)
        Behavior on x {
            SpringAnimation {
                spring: 5
                damping: 0.38
            }
        }
    }
    Row {
        x: 3
        y: 3
        Repeater {
            model: root.options
            delegate: Item {
                id: option
                required property var modelData
                required property int index
                width: (root.width - 6) / Math.max(1, root.options.length)
                height: root.height - 6
                Text {
                    anchors.centerIn: parent
                    text: option.modelData.label
                    color: option.index === root.index ? Theme.accent : Theme.ink2
                    font.family: Theme.font
                    font.pixelSize: 12
                    font.weight: option.index === root.index ? Font.ExtraBold : Font.Bold
                }
                HoverHandler {
                    cursorShape: Qt.PointingHandCursor
                }
                TapHandler {
                    onTapped: root.picked(option.modelData.value)
                }
            }
        }
    }
}
