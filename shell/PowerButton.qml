import QtQuick

Rectangle {
    id: root

    property var icon
    property string label
    property bool danger: false
    signal clicked

    height: 58
    radius: 14
    color: danger ? "#e5484d" : hover.hovered ? Theme.surface(0.85) : Theme.surface(0.7)
    border.color: danger ? "transparent" : Theme.edge(0.9)
    scale: tap.pressed ? 0.95 : 1
    Behavior on color {
        ColorAnimation {
            duration: 150
        }
    }
    Behavior on scale {
        SpringAnimation {
            spring: 6
            damping: 0.4
        }
    }

    Column {
        anchors.centerIn: parent
        spacing: 5
        Glyph {
            anchors.horizontalCenter: parent.horizontalCenter
            icon: root.icon
            color: root.danger ? "white" : Theme.ink
            size: 18
        }
        Text {
            anchors.horizontalCenter: parent.horizontalCenter
            text: root.label
            color: root.danger ? "white" : Theme.ink2
            font.family: Theme.font
            font.pixelSize: 12
            font.weight: Font.Bold
        }
    }

    HoverHandler {
        id: hover
    }
    TapHandler {
        id: tap
        onTapped: root.clicked()
    }
}
