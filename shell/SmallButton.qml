import QtQuick

// A compact text or icon button for inside rows.
Rectangle {
    id: root

    property string text: ""
    property var icon: null
    property bool danger: false
    signal clicked

    implicitWidth: text ? label.implicitWidth + 22 : 30
    implicitHeight: 30
    width: implicitWidth
    height: implicitHeight
    radius: 10
    color: hover.hovered ? (danger ? Qt.rgba(214 / 255, 60 / 255, 66 / 255, 0.12) : Theme.wash(0.08)) : Theme.wash(0.04)
    opacity: enabled ? 1 : 0.45
    scale: tap.pressed ? 0.94 : 1
    Behavior on scale {
        SpringAnimation {
            spring: 6
            damping: 0.4
        }
    }

    Text {
        id: label
        visible: root.text !== ""
        anchors.centerIn: parent
        text: root.text
        color: root.danger ? "#c4323a" : Theme.ink
        font.family: Theme.font
        font.pixelSize: 12
        font.weight: Font.Bold
    }
    Glyph {
        visible: root.text === "" && root.icon !== null
        anchors.centerIn: parent
        icon: root.icon || Icons.close
        size: 15
        color: root.danger ? "#c4323a" : Theme.ink2
    }
    HoverHandler {
        id: hover
        cursorShape: Qt.PointingHandCursor
    }
    TapHandler {
        id: tap
        enabled: root.enabled
        onTapped: root.clicked()
    }
}
