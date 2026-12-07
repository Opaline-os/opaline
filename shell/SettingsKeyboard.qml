import QtQuick

// Keyboard layout and how held keys repeat.
SettingsPage {
    id: page
    title: "Keyboard"

    readonly property var layouts: [["us", "English (US)"], ["gb", "English (UK)"], ["de", "German"], ["fr", "French"], ["es", "Spanish"], ["it", "Italian"], ["pt", "Portuguese"], ["br", "Portuguese (Brazil)"], ["nl", "Dutch"], ["se", "Swedish"], ["no", "Norwegian"], ["dk", "Danish"], ["fi", "Finnish"], ["pl", "Polish"], ["cz", "Czech"], ["hu", "Hungarian"], ["ch", "Swiss"], ["tr", "Turkish"], ["gr", "Greek"], ["ru", "Russian"], ["ua", "Ukrainian"], ["il", "Hebrew"], ["ara", "Arabic"], ["in", "Hindi"], ["jp", "Japanese"], ["kr", "Korean"], ["latam", "Spanish (Latin America)"], ["ca", "French (Canada)"]]

    SettingsLabel {
        text: "Layout"
    }
    Flow {
        width: page.bodyWidth
        spacing: 6
        Repeater {
            model: page.layouts
            delegate: Rectangle {
                id: chip
                required property var modelData
                readonly property bool picked: Prefs.keyboardLayout === modelData[0]
                width: name.implicitWidth + 24
                height: 32
                radius: 10
                color: picked ? Theme.accent : chipHover.hovered ? Theme.surface(0.9) : Theme.surface(0.65)
                border.color: picked ? "transparent" : Theme.edge(0.9)
                Text {
                    id: name
                    anchors.centerIn: parent
                    text: chip.modelData[1]
                    color: chip.picked ? "white" : Theme.ink
                    font.family: Theme.font
                    font.pixelSize: 12
                    font.weight: Font.Bold
                }
                HoverHandler {
                    id: chipHover
                }
                TapHandler {
                    onTapped: Prefs.keyboardLayout = chip.modelData[0]
                }
            }
        }
    }
    GlassField {
        width: page.bodyWidth
        height: 42
        radius: 12
        icon: Icons.keyboard
        placeholder: "Try typing here"
    }

    SettingsLabel {
        text: "Holding a key down"
    }
    Text {
        text: "Starts repeating after"
        color: Theme.ink
        font.family: Theme.font
        font.pixelSize: 13
        font.weight: Font.Bold
    }
    Segmented {
        width: page.bodyWidth
        options: [[250, "A blink"], [500, "Half a second"], [800, "A moment"]].map(o => ({
                    value: o[0],
                    label: o[1]
                }))
        current: Prefs.repeatDelay
        onPicked: value => Prefs.repeatDelay = value
    }
    Text {
        text: "Then repeats"
        color: Theme.ink
        font.family: Theme.font
        font.pixelSize: 13
        font.weight: Font.Bold
    }
    Segmented {
        width: page.bodyWidth
        options: [[15, "Calmly"], [30, "Normally"], [50, "Quickly"]].map(o => ({
                    value: o[0],
                    label: o[1]
                }))
        current: Prefs.repeatRate
        onPicked: value => Prefs.repeatRate = value
    }

    SettingsLink {
        width: page.bodyWidth
        icon: Icons.keyboard
        label: "Keyboard shortcuts"
        onClicked: ShellState.windowPage = "shortcuts"
    }
}
