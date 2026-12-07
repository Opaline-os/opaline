import QtQuick
import Quickshell
import Quickshell.Io

// Things most people never touch.
SettingsPage {
    id: page
    title: "Advanced"

    readonly property string helper: "/usr/libexec/opaline/boot-messages"
    // only an installed system can change how it starts (not the live USB, not a dev box)
    property bool canChange: false
    property bool messages: false
    property bool busy: false
    property string problem: ""
    // what it was when this page opened, to tell whether a restart is pending
    property string startedAs: ""

    Component.onCompleted: {
        installed.running = true;
        status.running = true;
        keyCheck.running = true;
    }

    // the Claude key for Explain lives in a file only you can read
    // (/usr/libexec/opaline/explain keeps it); it goes over on stdin, never as an argument
    readonly property string explainer: "/usr/libexec/opaline/explain"
    property bool hasKey: false
    property bool keyBusy: false
    property string keyProblem: ""
    property string pendingKey: ""

    function saveKey(key) {
        const trimmed = key.trim();
        if (!/^sk-ant-[A-Za-z0-9_-]{20,}$/.test(trimmed)) {
            keyProblem = "That doesn't look like a Claude API key. They start with sk-ant-.";
            return;
        }
        pendingKey = trimmed;
        keyBusy = true;
        keyWrite.command = [explainer, "--set-key"];
        keyWrite.running = true;
    }
    function forgetKey() {
        keyBusy = true;
        keyWrite.command = [explainer, "--forget-key"];
        keyWrite.running = true;
    }
    Process {
        id: keyCheck
        command: [page.explainer, "--has-key"]
        // qmllint disable signal-handler-parameters
        onExited: code => page.hasKey = code === 0
    }
    Process {
        id: keyWrite
        stdinEnabled: true
        stderr: StdioCollector {
            id: keyErrors
        }
        onStarted: {
            write(page.pendingKey + "\n");
            page.pendingKey = "";
            stdinEnabled = false;
        }
        onExited: code => {
            page.keyBusy = false;
            stdinEnabled = true;
            page.keyProblem = code === 0 ? "" : (keyErrors.text.trim().replace(/^explain: /, "") || "Couldn't save the key.");
            if (code === 0)
                keyField.text = "";
            keyCheck.running = true;
        }
        // qmllint enable signal-handler-parameters
    }
    Process {
        id: installed
        command: ["test", "-e", "/run/ostree-booted"]
        // the linter has no type info for QProcess::ExitStatus; the handler is fine
        // qmllint disable signal-handler-parameters
        onExited: code => page.canChange = code === 0
    }
    Process {
        id: status
        command: [page.helper, "status"]
        stdout: StdioCollector {
            onStreamFinished: {
                page.messages = text.trim() === "on";
                if (page.startedAs === "")
                    page.startedAs = text.trim();
            }
        }
    }
    Process {
        id: change
        stderr: StdioCollector {
            id: changeErrors
        }
        onExited: code => {
            page.busy = false;
            // 126/127 is pkexec saying you closed the password dialog
            page.problem = code === 0 || code === 126 || code === 127 ? "" : "Couldn't change it: " + (changeErrors.text.trim().split("\n").pop().replace(/^boot-messages: /, "") || "the helper failed");
            status.running = true;
        }
        // qmllint enable signal-handler-parameters
    }

    SettingsLabel {
        text: "Starting up"
    }
    SettingsToggle {
        enabled: page.canChange && !page.busy
        icon: Icons.sliders
        label: "Show messages while starting up"
        detail: !page.canChange ? "Only on an installed Opaline" : page.busy ? "Changing…" : page.messages ? "The classic scrolling text, for the curious" : "Just the boot screen, nothing else"
        checked: page.messages
        onToggled: {
            page.busy = true;
            page.problem = "";
            change.command = ["pkexec", page.helper, page.messages ? "off" : "on"];
            change.running = true;
        }
    }
    Text {
        width: page.bodyWidth
        wrapMode: Text.Wrap
        visible: page.startedAs !== "" && (page.messages ? "on" : "off") !== page.startedAs
        text: "Takes effect the next time you restart."
        color: Theme.accent
        font.family: Theme.font
        font.pixelSize: 12
        font.weight: Font.Bold
    }
    Text {
        visible: page.problem !== ""
        width: page.bodyWidth
        wrapMode: Text.Wrap
        text: page.problem
        color: Theme.danger
        font.family: Theme.font
        font.pixelSize: 12
        font.weight: Font.DemiBold
    }

    SettingsLabel {
        text: "When something breaks"
    }
    SettingsToggle {
        icon: Icons.alert
        label: "Tell me when something breaks"
        detail: Prefs.errorHelp ? "Apps crashing, services failing, a full disk, running out of memory" : "Off: problems stay in the system log, quietly"
        checked: Prefs.errorHelp
        onToggled: Prefs.errorHelp = !Prefs.errorHelp
    }
    Rectangle {
        width: page.bodyWidth
        height: keyBox.implicitHeight + 32
        radius: 14
        color: Theme.surface(0.7)
        border.color: Theme.edge(0.9)

        Column {
            id: keyBox
            x: 16
            y: 16
            width: parent.width - 32
            spacing: 12

            Text {
                width: parent.width
                wrapMode: Text.Wrap
                text: "Each notice has an Explain button. Crashes and failed services get a closer look from Claude, using your own API key from console.anthropic.com (any use is billed to that account). Only that one problem's log lines are sent, with your name and home folder taken out, and only when you press Explain."
                lineHeight: 1.3
                color: Theme.ink2
                font.family: Theme.font
                font.pixelSize: 12
                font.weight: Font.Medium
            }

            Item {
                visible: page.hasKey
                width: parent.width
                height: 36
                Text {
                    anchors.verticalCenter: parent.verticalCenter
                    text: "Claude API key added"
                    color: Theme.ink
                    font.family: Theme.font
                    font.pixelSize: 13
                    font.weight: Font.Bold
                }
                PillButton {
                    anchors.right: parent.right
                    anchors.verticalCenter: parent.verticalCenter
                    primary: false
                    text: "Remove"
                    implicitWidth: 100
                    busy: page.keyBusy
                    onClicked: page.forgetKey()
                }
            }
            Row {
                visible: !page.hasKey
                width: parent.width
                spacing: 10
                GlassField {
                    id: keyField
                    width: parent.width - saveKey.width - 10
                    height: 40
                    icon: Icons.lock
                    password: true
                    placeholder: "Paste a Claude API key (sk-ant-…)"
                    failed: page.keyProblem !== ""
                    onEdited: page.keyProblem = ""
                    onAccepted: page.saveKey(text)
                }
                PillButton {
                    id: saveKey
                    anchors.verticalCenter: parent.verticalCenter
                    text: "Save"
                    implicitWidth: 90
                    busy: page.keyBusy
                    enabled: keyField.text.trim().length > 0
                    onClicked: page.saveKey(keyField.text)
                }
            }
            Text {
                visible: page.keyProblem !== ""
                width: parent.width
                wrapMode: Text.Wrap
                text: page.keyProblem
                color: Theme.danger
                font.family: Theme.font
                font.pixelSize: 12
                font.weight: Font.DemiBold
            }
        }
    }

    SettingsLabel {
        text: "Graphics"
    }
    Rectangle {
        width: page.bodyWidth
        height: lite.implicitHeight + 28
        radius: 14
        color: Theme.surface(0.7)
        border.color: Theme.edge(0.9)
        Text {
            id: lite
            x: 16
            y: 14
            width: parent.width - 32
            wrapMode: Text.Wrap
            text: Theme.lite ? "Low-power drawing is on: this computer has no graphics acceleration (or it's a virtual machine without it), so blur and shadows are switched off to keep things smooth." : "Full effects: blur, shadows and animations, all drawn by the graphics card."
            color: Theme.ink2
            font.family: Theme.font
            font.pixelSize: 12
            font.weight: Font.Medium
        }
    }
}
