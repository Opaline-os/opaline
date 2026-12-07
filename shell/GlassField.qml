import QtQuick

// A frosted text field: optional glyph on the left, placeholder, accent ring
// when focused, red ring when something's wrong.
Rectangle {
    id: root

    property alias text: input.text
    property alias input: input
    property string placeholder: ""
    property var icon: null
    property bool password: false
    property bool failed: false
    property int rightInset: 0
    signal accepted
    signal edited

    function focusField() {
        input.forceActiveFocus();
    }

    width: 296
    height: 46
    radius: 15
    color: Theme.surface(input.activeFocus ? 0.84 : 0.62)
    border.width: 1.5
    border.color: root.failed ? Theme.alpha("#e5484d", 0.55) : input.activeFocus ? Theme.alpha(Theme.accent, 0.55) : Theme.edge(0.9)
    Behavior on border.color {
        ColorAnimation {
            duration: 160
        }
    }
    Behavior on color {
        ColorAnimation {
            duration: 160
        }
    }

    Glyph {
        visible: root.icon !== null
        x: 15
        anchors.verticalCenter: parent.verticalCenter
        icon: root.icon
        size: 18
        color: Theme.ink3
    }

    TextInput {
        id: input
        x: root.icon !== null ? 44 : 16
        width: parent.width - x - 14 - root.rightInset
        anchors.verticalCenter: parent.verticalCenter
        echoMode: root.password ? TextInput.Password : TextInput.Normal
        passwordCharacter: "●"
        color: Theme.ink
        selectionColor: Theme.alpha(Theme.accent, 0.3)
        selectByMouse: true
        font.family: Theme.font
        font.pixelSize: 15
        font.weight: Font.DemiBold
        font.letterSpacing: root.password && text.length ? 2 : 0
        clip: true
        onAccepted: root.accepted()
        onTextEdited: root.edited()

        Text {
            visible: input.text.length === 0
            anchors.verticalCenter: parent.verticalCenter
            text: root.placeholder
            color: Theme.ink3
            font.family: Theme.font
            font.pixelSize: 15
            font.weight: Font.Medium
        }
    }

    TapHandler {
        onTapped: input.forceActiveFocus()
    }
}
