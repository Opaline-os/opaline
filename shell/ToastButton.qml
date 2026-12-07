import QtQuick

Rectangle {
    id: root

    property alias text: label.text
    property bool primary: false
    signal clicked

    height: 28
    width: label.implicitWidth + 24
    radius: 9
    color: primary ? (hover.hovered ? Qt.darker(Theme.accent, 1.08) : Theme.accent) : (hover.hovered ? Theme.wash(0.1) : Theme.wash(0.06))
    scale: tap.pressed ? 0.95 : 1
    Behavior on scale {
        SpringAnimation {
            spring: 6
            damping: 0.4
        }
    }

    Text {
        id: label
        anchors.centerIn: parent
        color: root.primary ? "white" : Theme.ink
        font.family: Theme.font
        font.pixelSize: 12
        font.weight: Font.Bold
    }

    HoverHandler {
        id: hover
    }
    TapHandler {
        id: tap
        onTapped: root.clicked()
    }
}
