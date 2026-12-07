import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Wayland

// What the Explain button on a problem notice opens: what happened and what
// to try, in plain words. /usr/libexec/opaline/explain does the work (its own
// notes, or Claude when there's a key); this is just the card.
// `qs ipc call problem explain <id>` opens it. (Not "show": that word is taken
// by `qs ipc show`, and the command line trips over it.)
Scope {
    id: root

    property string problemId: ""
    property bool open: false
    property bool loading: false
    property var answer: null
    property string failure: ""
    property bool copied: false
    readonly property bool fromClaude: answer !== null && answer.source === "claude"

    function show(id) {
        problemId = id;
        answer = null;
        failure = "";
        copied = false;
        loading = true;
        open = true;
        helper.command = ["/usr/libexec/opaline/explain", id];
        helper.running = true;
    }
    function close() {
        open = false;
        helper.running = false;
    }
    function copy(text) {
        clipboard.pending = text;
        clipboard.running = true;
        copied = true;
        copiedReset.restart();
    }

    IpcHandler {
        target: "problem"
        function explain(id: string): void {
            root.show(id);
        }
    }

    Process {
        id: helper
        stdout: StdioCollector {
            onStreamFinished: {
                root.loading = false;
                try {
                    const reply = JSON.parse(text);
                    if (reply.ok)
                        root.answer = reply;
                    else
                        root.failure = reply.problem;
                } catch (e) {
                    if (root.open)
                        root.failure = "The explainer didn't answer. Try again in a bit.";
                }
            }
        }
    }
    // the text goes in on stdin: error details can be long, and wl-copy stays
    // around to serve the clipboard after we hang up
    Process {
        id: clipboard
        property string pending: ""
        command: ["wl-copy"]
        stdinEnabled: true
        onStarted: {
            write(pending);
            stdinEnabled = false;
        }
        onRunningChanged: if (!running) stdinEnabled = true
    }
    Timer {
        id: copiedReset
        interval: 1800
        onTriggered: root.copied = false
    }

    PanelWindow {
        visible: root.open
        anchors {
            top: true
            bottom: true
            left: true
            right: true
        }
        exclusionMode: ExclusionMode.Ignore
        color: "transparent"
        WlrLayershell.layer: WlrLayer.Overlay
        WlrLayershell.namespace: "opaline-explain"
        WlrLayershell.keyboardFocus: WlrKeyboardFocus.Exclusive

        Rectangle {
            anchors.fill: parent
            color: Theme.dark ? Qt.rgba(8 / 255, 12 / 255, 20 / 255, 0.45) : Qt.rgba(22 / 255, 32 / 255, 43 / 255, 0.22)
            TapHandler {
                onTapped: root.close()
            }
        }

        Item {
            id: card
            width: 480
            height: Math.min(content.implicitHeight + 56, parent.height - 80)
            anchors.centerIn: parent
            focus: true
            Keys.onEscapePressed: root.close()

            // rise in a little each time it opens
            property real enter: root.open ? 1 : 0
            Behavior on enter {
                SpringAnimation {
                    spring: 3.6
                    damping: 0.3
                    epsilon: 0.002
                }
            }
            opacity: Math.min(1, enter * 1.3)
            transform: Translate {
                y: (1 - card.enter) * 24
            }

            Glass {
                anchors.fill: parent
                radius: 26
                // swallow taps so clicking the card doesn't count as clicking away
                TapHandler {}
            }

            Flickable {
                anchors.fill: parent
                anchors.margins: 28
                contentHeight: content.implicitHeight
                clip: true
                boundsBehavior: Flickable.StopAtBounds

                Column {
                    id: content
                    width: parent.width
                    spacing: 14

                    Rectangle {
                        width: 48
                        height: 48
                        radius: 16
                        color: Theme.alpha(Theme.accent, 0.14)
                        Glyph {
                            anchors.centerIn: parent
                            icon: Icons.alert
                            size: 26
                            color: Theme.accent
                        }
                    }
                    Text {
                        width: parent.width
                        wrapMode: Text.Wrap
                        text: root.answer ? root.answer.headline : root.failure !== "" ? "Couldn't open this one" : "Taking a look…"
                        color: Theme.ink
                        font.family: Theme.font
                        font.pixelSize: 20
                        font.weight: Font.ExtraBold
                    }

                    Row {
                        visible: root.loading
                        spacing: 10
                        Spinner {
                            anchors.verticalCenter: parent.verticalCenter
                            color: Theme.accent
                        }
                        Text {
                            anchors.verticalCenter: parent.verticalCenter
                            text: "Reading what the computer wrote down. This can take a few seconds."
                            color: Theme.ink2
                            font.family: Theme.font
                            font.pixelSize: 13
                            font.weight: Font.Medium
                        }
                    }

                    Text {
                        width: parent.width
                        visible: text !== ""
                        wrapMode: Text.Wrap
                        text: root.answer ? root.answer.what : root.failure
                        lineHeight: 1.35
                        color: Theme.ink2
                        font.family: Theme.font
                        font.pixelSize: 14
                        font.weight: Font.Medium
                    }

                    Text {
                        visible: root.answer !== null && root.answer.steps.length > 0
                        topPadding: 4
                        text: "Try this"
                        color: Theme.ink
                        font.family: Theme.font
                        font.pixelSize: 13
                        font.weight: Font.ExtraBold
                    }
                    Column {
                        width: parent.width
                        spacing: 9
                        Repeater {
                            model: root.answer ? root.answer.steps : []
                            delegate: Row {
                                id: step
                                required property string modelData
                                required property int index
                                width: parent.width
                                spacing: 11
                                Rectangle {
                                    width: 22
                                    height: 22
                                    radius: 11
                                    color: Theme.alpha(Theme.accent, 0.14)
                                    Text {
                                        anchors.centerIn: parent
                                        text: step.index + 1
                                        color: Theme.accent
                                        font.family: Theme.font
                                        font.pixelSize: 11
                                        font.weight: Font.ExtraBold
                                    }
                                }
                                Text {
                                    width: parent.width - 33
                                    topPadding: 2
                                    wrapMode: Text.Wrap
                                    text: step.modelData
                                    lineHeight: 1.3
                                    color: Theme.ink
                                    font.family: Theme.font
                                    font.pixelSize: 13
                                    font.weight: Font.DemiBold
                                }
                            }
                        }
                    }

                    // for whoever's helping, when the fix needs a terminal
                    Rectangle {
                        visible: root.answer !== null && root.answer.command !== ""
                        width: parent.width
                        height: command.implicitHeight + 24
                        radius: 12
                        color: Theme.wash(0.06)
                        border.color: Theme.edge(0.9)
                        Text {
                            id: command
                            x: 14
                            y: 12
                            width: parent.width - 28 - copyCommand.width - 8
                            wrapMode: Text.WrapAnywhere
                            text: root.answer ? root.answer.command : ""
                            color: Theme.ink
                            font.family: "monospace"
                            font.pixelSize: 12
                        }
                        ToastButton {
                            id: copyCommand
                            anchors.right: parent.right
                            anchors.rightMargin: 8
                            anchors.verticalCenter: parent.verticalCenter
                            text: "Copy"
                            onClicked: root.copy(root.answer.command)
                        }
                    }

                    Text {
                        width: parent.width
                        visible: root.answer !== null && root.answer.hint !== ""
                        wrapMode: Text.Wrap
                        text: root.answer ? root.answer.hint : ""
                        color: Theme.ink3
                        font.family: Theme.font
                        font.pixelSize: 12
                        font.weight: Font.Bold
                    }

                    Text {
                        width: parent.width
                        visible: root.answer !== null
                        text: root.copied ? "Copied." : root.fromClaude ? "Explained by Claude. It can be wrong." : "From Opaline's own notes."
                        color: Theme.ink3
                        font.family: Theme.font
                        font.pixelSize: 11
                        font.weight: Font.DemiBold
                    }
                    Item {
                        width: parent.width
                        height: 40
                        Row {
                            id: buttons
                            anchors.right: parent.right
                            anchors.verticalCenter: parent.verticalCenter
                            spacing: 10
                            PillButton {
                                visible: root.answer !== null && root.answer.needsKey
                                primary: false
                                text: "Add a key"
                                implicitWidth: 112
                                onClicked: {
                                    root.close();
                                    ShellState.openSettingsWindow("advanced");
                                }
                            }
                            PillButton {
                                visible: root.answer !== null && root.answer.details !== ""
                                primary: false
                                text: "Copy details"
                                implicitWidth: 130
                                onClicked: root.copy(root.answer.title + "\n\n" + root.answer.details)
                            }
                            PillButton {
                                text: "Done"
                                implicitWidth: 96
                                onClicked: root.close()
                            }
                        }
                    }
                }
            }
        }
    }
}
