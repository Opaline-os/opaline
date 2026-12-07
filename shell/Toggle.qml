import QtQuick

// A switch whose knob springs across.
Rectangle {
    id: root

    property bool checked: false
    signal toggled

    width: 44
    height: 26
    radius: 13
    color: checked ? Theme.accent : Theme.wash(0.14)
    Behavior on color {
        ColorAnimation {
            duration: 160
        }
    }

    Rectangle {
        y: 3
        x: root.checked ? root.width - width - 3 : 3
        width: 20
        height: 20
        radius: 10
        color: "white"
        Behavior on x {
            SpringAnimation {
                spring: 5
                damping: 0.32
            }
        }
    }

    TapHandler {
        onTapped: root.toggled()
    }
}
