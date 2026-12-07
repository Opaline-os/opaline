import QtQuick
import Quickshell
import Quickshell.Wayland
import Quickshell.Services.Polkit

// "An app wants to make changes": the admin password prompt, in glass. This
// is the session's polkit agent, so pkexec, Software, Settings and friends
// all ask through here.
Scope {
    id: root

    readonly property var flow: agent.flow
    property string typed: ""
    property bool wrong: false

    PolkitAgent {
        id: agent
    }

    Connections {
        target: root.flow
        ignoreUnknownSignals: true
        function onAuthenticationFailed() {
            root.wrong = true;
            root.typed = "";
            card.shake();
            Sounds.play("dialog-error");
        }
        function onIsResponseRequiredChanged() {
            if (root.flow && root.flow.isResponseRequired)
                field.focusField();
        }
    }
    onFlowChanged: {
        typed = "";
        wrong = false;
    }

    function submit() {
        if (!flow || typed.length === 0)
            return;
        wrong = false;
        flow.submit(typed);
        typed = "";
    }
    function cancel() {
        if (flow)
            flow.cancelAuthenticationRequest();
    }

    PanelWindow {
        visible: agent.isActive
        anchors {
            top: true
            bottom: true
            left: true
            right: true
        }
        exclusionMode: ExclusionMode.Ignore
        color: "transparent"
        WlrLayershell.layer: WlrLayer.Overlay
        WlrLayershell.namespace: "opaline-polkit"
        WlrLayershell.keyboardFocus: WlrKeyboardFocus.Exclusive

        Rectangle {
            anchors.fill: parent
            color: Theme.dark ? Qt.rgba(8 / 255, 12 / 255, 20 / 255, 0.45) : Qt.rgba(22 / 255, 32 / 255, 43 / 255, 0.22)
        }

        Item {
            id: card
            width: 400
            height: content.implicitHeight + 56
            anchors.centerIn: parent

            function shake() {
                wiggle.restart();
            }
            transform: Translate {
                id: nudge
            }
            SequentialAnimation {
                id: wiggle
                NumberAnimation { target: nudge; property: "x"; to: -12; duration: 60; easing.type: Easing.OutQuad }
                NumberAnimation { target: nudge; property: "x"; to: 10; duration: 80; easing.type: Easing.InOutQuad }
                NumberAnimation { target: nudge; property: "x"; to: -6; duration: 70; easing.type: Easing.InOutQuad }
                NumberAnimation { target: nudge; property: "x"; to: 0; duration: 60; easing.type: Easing.OutQuad }
            }

            Glass {
                anchors.fill: parent
                radius: 26
            }

            Column {
                id: content
                x: 28
                y: 28
                width: parent.width - 56
                spacing: 14

                Rectangle {
                    width: 48
                    height: 48
                    radius: 16
                    color: Theme.alpha(Theme.accent, 0.14)
                    Glyph {
                        anchors.centerIn: parent
                        icon: Icons.shield
                        size: 26
                        color: Theme.accent
                    }
                }
                Text {
                    width: parent.width
                    text: "Admin password needed"
                    color: Theme.ink
                    font.family: Theme.font
                    font.pixelSize: 19
                    font.weight: Font.ExtraBold
                }
                Text {
                    width: parent.width
                    wrapMode: Text.Wrap
                    text: root.flow ? root.flow.message : ""
                    color: Theme.ink2
                    font.family: Theme.font
                    font.pixelSize: 13
                    font.weight: Font.Medium
                    lineHeight: 1.3
                }
                GlassField {
                    id: field
                    width: parent.width
                    height: 44
                    icon: Icons.lock
                    password: !(root.flow && root.flow.responseVisible)
                    placeholder: root.flow && root.flow.inputPrompt ? root.flow.inputPrompt.replace(/:\s*$/, "") : "Password"
                    failed: root.wrong
                    text: root.typed
                    enabled: root.flow !== null && root.flow.isResponseRequired
                    onEdited: {
                        root.typed = text;
                        root.wrong = false;
                    }
                    onAccepted: root.submit()
                    Component.onCompleted: focusField()
                }
                Text {
                    width: parent.width
                    visible: text !== ""
                    wrapMode: Text.Wrap
                    text: root.wrong ? "That's not it. Try again?" : root.flow ? root.flow.supplementaryMessage : ""
                    color: root.wrong || (root.flow && root.flow.supplementaryIsError) ? Theme.danger : Theme.ink3
                    font.family: Theme.font
                    font.pixelSize: 12
                    font.weight: Font.Bold
                }
                Row {
                    anchors.right: parent.right
                    spacing: 10
                    PillButton {
                        primary: false
                        text: "Cancel"
                        implicitWidth: 110
                        onClicked: root.cancel()
                    }
                    PillButton {
                        text: "Allow"
                        implicitWidth: 110
                        enabled: root.typed.length > 0
                        onClicked: root.submit()
                    }
                }
            }

            Keys.onEscapePressed: root.cancel()
        }
    }
}
