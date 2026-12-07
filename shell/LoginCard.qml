import QtQuick

// The glass card you type your password into, shared by the lock screen and the
// login screen: avatar, name, password field with a go button, a status line,
// and a little "nope" wiggle when the password is wrong.
Item {
    id: root

    property string displayName: ""
    property string avatar: ""
    // what's been typed, owned by the parent so several screens can share it
    property string typed: ""
    property string status: ""
    property bool failed: false
    property bool busy: false
    // when there's no account list to pick from, ask for the username too
    property bool askUser: false
    property alias userName: userField.text

    signal typedEdited(string text)
    signal submitted

    function shake() {
        wiggle.restart();
    }
    function focusPassword() {
        (askUser && userField.text.length === 0 ? userField : field).focusField();
    }

    width: 360
    height: column.implicitHeight + 52

    Glass {
        id: card
        anchors.fill: parent
        radius: 26

        transform: Translate {
            id: nudge
        }
        SequentialAnimation {
            id: wiggle
            NumberAnimation { target: nudge; property: "x"; to: -12; duration: 60; easing.type: Easing.OutQuad }
            NumberAnimation { target: nudge; property: "x"; to: 10; duration: 80; easing.type: Easing.InOutQuad }
            NumberAnimation { target: nudge; property: "x"; to: -6; duration: 70; easing.type: Easing.InOutQuad }
            NumberAnimation { target: nudge; property: "x"; to: 3; duration: 60; easing.type: Easing.InOutQuad }
            NumberAnimation { target: nudge; property: "x"; to: 0; duration: 60; easing.type: Easing.OutQuad }
        }

        Column {
            id: column
            anchors.horizontalCenter: parent.horizontalCenter
            y: 26
            spacing: 0

            Avatar {
                anchors.horizontalCenter: parent.horizontalCenter
                size: 64
                name: root.askUser ? (userField.text || "?") : root.displayName
                source: root.askUser ? "" : root.avatar
            }
            Item {
                width: 1
                height: 12
            }
            Text {
                visible: !root.askUser
                anchors.horizontalCenter: parent.horizontalCenter
                text: root.displayName
                color: Theme.ink
                font.family: Theme.font
                font.pixelSize: 17
                font.weight: Font.ExtraBold
            }
            GlassField {
                id: userField
                visible: root.askUser
                placeholder: "Username"
                icon: Icons.person
                enabled: !root.busy
                onAccepted: field.focusField()
            }
            Item {
                width: 1
                height: root.askUser ? 10 : 18
            }

            GlassField {
                id: field
                password: true
                placeholder: "Password"
                icon: Icons.lock
                failed: root.failed
                rightInset: 40
                enabled: !root.busy
                text: root.typed
                onEdited: root.typedEdited(field.text)
                onAccepted: root.submitted()
                input.focus: true

                // go button
                Rectangle {
                    width: 34
                    height: 34
                    radius: 11
                    anchors.right: parent.right
                    anchors.rightMargin: 6
                    anchors.verticalCenter: parent.verticalCenter
                    color: Theme.accent
                    opacity: root.typed.length ? 1 : 0.35
                    scale: goTap.pressed ? 0.92 : 1
                    Behavior on opacity {
                        NumberAnimation {
                            duration: 140
                        }
                    }
                    Behavior on scale {
                        SpringAnimation {
                            spring: 5
                            damping: 0.3
                        }
                    }
                    Text {
                        anchors.centerIn: parent
                        anchors.verticalCenterOffset: -1
                        visible: !root.busy
                        text: "→"
                        color: "white"
                        font.family: Theme.font
                        font.pixelSize: 18
                        font.weight: Font.Bold
                    }
                    Spinner {
                        anchors.centerIn: parent
                        visible: root.busy
                        running: root.busy
                    }
                    HoverHandler {
                        cursorShape: Qt.PointingHandCursor
                    }
                    TapHandler {
                        id: goTap
                        onTapped: root.submitted()
                    }
                }
            }

            Item {
                width: 1
                height: 12
            }
            Text {
                width: 296
                horizontalAlignment: Text.AlignHCenter
                text: root.status
                color: root.failed ? Theme.danger : Theme.ink2
                font.family: Theme.font
                font.pixelSize: 13
                font.weight: Font.DemiBold
                elide: Text.ElideRight
            }
        }
    }
}
