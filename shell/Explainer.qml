import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Wayland

// What the Explain button on a problem notice opens: what happened and what
// to try, in plain words. /usr/libexec/opaline/explain does the work (its own
// notes, or the small AI that runs on this computer); this is just the card.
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
    // asking the AI for another go at the same problem
    property bool rephrasing: false
    readonly property bool fromAi: answer !== null && answer.source === "ai"

    function show(id) {
        problemId = id;
        answer = null;
        failure = "";
        copied = false;
        loading = true;
        rephrasing = false;
        open = true;
        // a second Explain while the first is still thinking replaces it
        helper.running = false;
        helper.command = ["/usr/libexec/opaline/explain", id];
        helper.running = true;
    }
    // a small model sometimes says it clumsily; one tap gets a fresh take
    function rephrase() {
        answer = null;
        failure = "";
        loading = true;
        rephrasing = true;
        helper.running = false;
        helper.command = ["/usr/libexec/opaline/explain", "--again", problemId];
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
            id: backdrop
            anchors.fill: parent
            color: Theme.dark ? Qt.rgba(8 / 255, 12 / 255, 20 / 255, 0.45) : Qt.rgba(22 / 255, 32 / 255, 43 / 255, 0.22)
            // Tap handlers only grab passively, so a tap on a card button
            // reaches this one too. Close only for presses that began off the
            // card, checked at press time: the card can change size mid-tap
            // (Say it differently shrinks it to the spinner).
            TapHandler {
                property bool offCard: false
                onPressedChanged: {
                    if (pressed) {
                        const at = card.mapFromItem(backdrop, point.position.x, point.position.y);
                        offCard = !card.contains(at);
                    }
                }
                onTapped: {
                    if (offCard)
                        root.close();
                }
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
                        text: root.answer ? root.answer.headline : root.failure !== "" ? "Couldn't open this one" : root.rephrasing ? "Trying different words…" : "Taking a look…"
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
                            width: content.width - 26
                            wrapMode: Text.Wrap
                            text: root.rephrasing ? "Same problem, fresh explanation. Just a few seconds." : "Reading what the computer wrote down. The AI runs right here, so give it a moment."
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
                        text: root.copied ? "Copied." : root.fromAi ? "Explained by the AI built into Opaline. It can be wrong." : "From Opaline's own notes."
                        color: Theme.ink3
                        font.family: Theme.font
                        font.pixelSize: 11
                        font.weight: Font.DemiBold
                    }
                    Item {
                        width: parent.width
                        height: 40
                        PillButton {
                            visible: root.fromAi
                            anchors.left: parent.left
                            anchors.verticalCenter: parent.verticalCenter
                            primary: false
                            text: "Say it differently"
                            implicitWidth: 150
                            onClicked: root.rephrase()
                        }
                        Row {
                            id: buttons
                            anchors.right: parent.right
                            anchors.verticalCenter: parent.verticalCenter
                            spacing: 10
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
