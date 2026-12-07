import QtQuick

// The keys worth knowing.
SettingsPage {
    id: page
    title: "Keyboard shortcuts"

    readonly property var groups: [
        {
            title: "Getting around",
            keys: [["Super", "All apps"], ["Alt + Tab", "Switch windows"], ["Super + 1…9", "Go to desktop 1 to 9"], ["Super + ,", "Quick settings"], ["Super + I", "Settings"], ["Super + L", "Lock"]]
        },
        {
            title: "Windows",
            keys: [["Super + ← / →", "Snap left or right"], ["Super + ↑", "Fill the screen"], ["Super + ↓", "Put it back"], ["Super + Alt + arrows", "Focus the window that way"], ["Super + F", "Full screen"], ["Super + Q", "Close"], ["Super + V", "Float or tile"], ["Super + Shift + 1…9", "Move to desktop 1 to 9"]]
        },
        {
            title: "Handy",
            keys: [["Super + Shift + V", "Clipboard history"], ["Super + .", "Emoji"], ["Super + S", "Screenshot an area"], ["Super + Shift + S", "Screenshot everything"], ["Print Screen", "Screenshot an area, too"], ["Super + Return", "Terminal"], ["Super + E", "Files"]]
        }
    ]

    Repeater {
        model: page.groups
        delegate: Column {
            id: group
            required property var modelData
            width: page.bodyWidth
            spacing: 6
            SettingsLabel {
                text: group.modelData.title
            }
            Repeater {
                model: group.modelData.keys
                delegate: Item {
                    id: line
                    required property var modelData
                    width: group.width
                    height: 30
                    Text {
                        anchors.verticalCenter: parent.verticalCenter
                        text: line.modelData[1]
                        color: Theme.ink
                        font.family: Theme.font
                        font.pixelSize: 13
                        font.weight: Font.DemiBold
                    }
                    Rectangle {
                        anchors.right: parent.right
                        anchors.verticalCenter: parent.verticalCenter
                        width: keyText.implicitWidth + 16
                        height: 24
                        radius: 7
                        color: Theme.wash(0.06)
                        border.color: Theme.wash(0.1)
                        Text {
                            id: keyText
                            anchors.centerIn: parent
                            text: line.modelData[0]
                            color: Theme.ink2
                            font.family: Theme.font
                            font.pixelSize: 11
                            font.weight: Font.ExtraBold
                        }
                    }
                }
            }
        }
    }
}
