import QtQuick

// The accent colours as swatches, plus a box for your own hex code.
Column {
    id: root
    spacing: 12
    width: parent ? parent.width : 300

    Row {
        width: root.width
        // spread across the quick panel, but not across a whole wide window
        spacing: Math.min(18, (width - Theme.accents.length * 30) / (Theme.accents.length - 1))
        Repeater {
            model: Theme.accents
            delegate: Rectangle {
                id: swatch
                required property var modelData
                readonly property bool picked: Prefs.accent.toLowerCase() === modelData.color
                width: 30
                height: 30
                radius: 15
                color: modelData.color
                border.width: picked ? 3 : 0
                border.color: "white"
                scale: swatchTap.pressed ? 0.88 : swatchHover.hovered ? 1.1 : 1
                Behavior on scale {
                    SpringAnimation {
                        spring: 5
                        damping: 0.3
                    }
                }
                Glyph {
                    visible: swatch.picked
                    anchors.centerIn: parent
                    icon: Icons.check
                    color: "white"
                    size: 16
                    weight: 2.8
                }
                HoverHandler {
                    id: swatchHover
                }
                TapHandler {
                    id: swatchTap
                    onTapped: Prefs.accent = swatch.modelData.color
                }
            }
        }
    }
    Rectangle {
        width: root.width
        height: 40
        radius: 12
        color: Theme.surface(0.7)
        border.color: hexInput.activeFocus ? Theme.accent : Theme.edge(0.9)

        Rectangle {
            x: 10
            anchors.verticalCenter: parent.verticalCenter
            width: 20
            height: 20
            radius: 6
            color: hexInput.valid ? "#" + hexInput.clean : Theme.accent
        }
        Text {
            x: 40
            anchors.verticalCenter: parent.verticalCenter
            text: "#"
            color: Theme.ink3
            font.family: Theme.font
            font.pixelSize: 14
            font.weight: Font.Bold
        }
        TextInput {
            id: hexInput
            readonly property string clean: text.replace("#", "").trim().toLowerCase()
            readonly property bool valid: /^[0-9a-f]{6}$/.test(clean)
            x: 52
            width: root.width - 52 - 90
            anchors.verticalCenter: parent.verticalCenter
            text: Prefs.accent.replace("#", "")
            maximumLength: 7
            color: Theme.ink
            font.family: Theme.font
            font.pixelSize: 14
            font.weight: Font.Bold
            selectByMouse: true
            onAccepted: if (valid)
                Prefs.accent = "#" + clean
        }
        Text {
            anchors.right: parent.right
            anchors.rightMargin: 12
            anchors.verticalCenter: parent.verticalCenter
            text: hexInput.activeFocus ? (hexInput.valid ? "Enter to use" : "6 hex digits") : "Your own"
            color: hexInput.activeFocus && !hexInput.valid ? "#d84a4a" : Theme.ink3
            font.family: Theme.font
            font.pixelSize: 12
            font.weight: Font.DemiBold
        }
    }
}
