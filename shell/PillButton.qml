import QtQuick

// The main action button (accent filled) or a quiet one (frosted).
Rectangle {
    id: root

    property string text
    property bool primary: true
    property bool busy: false
    signal clicked

    implicitWidth: Math.max(124, label.implicitWidth + 44)
    height: 44
    radius: 14
    color: primary ? (hover.hovered && enabled ? Qt.lighter(Theme.accent, 1.08) : Theme.accent) : Theme.surface(hover.hovered ? 0.85 : 0.6)
    border.width: primary ? 0 : 1
    border.color: Theme.edge(0.9)
    opacity: enabled ? 1 : 0.45
    scale: tap.pressed ? 0.96 : 1
    Behavior on scale {
        SpringAnimation {
            spring: 6
            damping: 0.4
        }
    }
    Behavior on opacity {
        NumberAnimation {
            duration: 140
        }
    }

    Text {
        id: label
        anchors.centerIn: parent
        visible: !root.busy
        text: root.text
        color: root.primary ? "white" : Theme.ink
        font.family: Theme.font
        font.pixelSize: 14
        font.weight: Font.ExtraBold
    }
    Spinner {
        anchors.centerIn: parent
        visible: root.busy
        running: root.busy
        color: root.primary ? "white" : Theme.accent
    }

    HoverHandler {
        id: hover
        cursorShape: Qt.PointingHandCursor
    }
    TapHandler {
        id: tap
        enabled: root.enabled && !root.busy
        onTapped: root.clicked()
    }
}
