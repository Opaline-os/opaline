import QtQuick

// A fat slider: the fill is the value, the glyph rides inside it.
// Click the glyph to mute (or whatever iconClicked means for it).
Item {
    id: root

    property var icon
    property real value: 0
    // shown instead of the percentage, e.g. when there's nothing to control
    property string note: ""
    signal moved(real value)
    signal released
    signal iconClicked

    height: 44
    opacity: enabled ? 1 : 0.5

    Rectangle {
        anchors.fill: parent
        radius: 14
        color: Theme.surface(0.7)
        border.color: Theme.edge(0.9)
    }
    Rectangle {
        id: fill
        height: parent.height
        width: Math.max(44, Math.min(1, root.value) * root.width)
        radius: 14
        gradient: Gradient {
            orientation: Gradient.Horizontal
            GradientStop {
                position: 0
                color: Qt.lighter(Theme.accent, 1.18)
            }
            GradientStop {
                position: 1
                color: Theme.accent
            }
        }
        Behavior on width {
            enabled: !drag.pressed
            SpringAnimation {
                spring: 5
                damping: 0.4
            }
        }
    }

    MouseArea {
        id: drag
        anchors.fill: parent
        // inside a scrolling list, a sideways drag still belongs to the slider
        preventStealing: true
        function update(x) {
            root.moved(Math.max(0, Math.min(1, x / root.width)));
        }
        onPressed: mouse => {
            if (mouse.x < 40)
                root.iconClicked();
            else
                update(mouse.x);
        }
        onReleased: root.released()
        onPositionChanged: mouse => {
            if (pressed && mouse.x >= 40)
                update(mouse.x);
        }
    }

    Glyph {
        x: 13
        anchors.verticalCenter: parent.verticalCenter
        icon: root.icon
        color: "white"
        size: 18
        weight: 2.4
    }
    Text {
        anchors.right: parent.right
        anchors.rightMargin: 14
        anchors.verticalCenter: parent.verticalCenter
        text: root.note || Math.round(root.value * 100) + "%"
        color: !root.note && fill.width > root.width - 50 ? "white" : Theme.ink2
        font.family: Theme.font
        font.pixelSize: 12
        font.weight: Font.Bold
    }
}
