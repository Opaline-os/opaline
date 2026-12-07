import QtQuick
import QtQuick.Effects

// A big on/off tile: glyph up top, name and state underneath.
Item {
    id: root

    property var icon
    property string title
    property string subtitle
    property bool on: false
    // a chevron on the right that opens more options instead of toggling
    property bool hasMore: false
    signal toggled
    signal more

    width: 165
    height: 76
    opacity: enabled ? 1 : 0.5
    scale: tap.pressed ? 0.96 : 1
    Behavior on scale {
        SpringAnimation {
            spring: 6
            damping: 0.38
        }
    }

    RectangularShadow {
        anchors.fill: face
        radius: face.radius
        offset: Qt.vector2d(0, 6)
        blur: 14
        color: Theme.alpha(Theme.accent, 0.28)
        opacity: root.on ? 1 : 0
        Behavior on opacity {
            NumberAnimation {
                duration: 160
            }
        }
    }
    Rectangle {
        id: face
        anchors.fill: parent
        radius: 16
        color: root.on ? Theme.accent : hover.hovered ? Theme.surface(0.85) : Theme.surface(0.7)
        border.color: root.on ? "transparent" : Theme.edge(0.9)
        Behavior on color {
            ColorAnimation {
                duration: 160
            }
        }
    }

    Glyph {
        x: 14
        y: 13
        icon: root.icon
        color: root.on ? "white" : Theme.ink
        size: 20
    }
    Column {
        x: 14
        anchors.bottom: parent.bottom
        anchors.bottomMargin: 11
        width: parent.width - 28
        Text {
            width: parent.width
            text: root.title
            elide: Text.ElideRight
            color: root.on ? "white" : Theme.ink
            font.family: Theme.font
            font.pixelSize: 13
            font.weight: Font.ExtraBold
        }
        Text {
            width: parent.width
            text: root.subtitle
            elide: Text.ElideRight
            color: root.on ? Qt.rgba(1, 1, 1, 0.82) : Theme.ink2
            font.family: Theme.font
            font.pixelSize: 12
            font.weight: Font.DemiBold
        }
    }

    Rectangle {
        visible: root.hasMore
        anchors.right: parent.right
        anchors.rightMargin: 8
        y: 8
        width: 30
        height: 30
        radius: 10
        color: moreHover.hovered ? (root.on ? Qt.rgba(1, 1, 1, 0.18) : Theme.wash(0.07)) : "transparent"
        Glyph {
            anchors.centerIn: parent
            icon: Icons.chevron
            size: 14
            color: root.on ? Qt.rgba(1, 1, 1, 0.9) : Theme.ink2
        }
        HoverHandler {
            id: moreHover
            cursorShape: Qt.PointingHandCursor
        }
    }

    HoverHandler {
        id: hover
    }
    TapHandler {
        id: tap
        onTapped: (point, button) => {
            if (root.hasMore && point.position.x > root.width - 44 && point.position.y < 44)
                root.more();
            else
                root.toggled();
        }
    }
}
