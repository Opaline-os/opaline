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
        height: aiNote.implicitHeight + 28
        radius: 14
        color: Theme.surface(0.7)
        border.color: Theme.edge(0.9)
        Text {
            id: aiNote
            x: 16
            y: 14
            width: parent.width - 32
            wrapMode: Text.Wrap
            text: "A small AI that lives on this computer reads what went wrong and tells you in plain words, right in the notice. Explain shows what to try. It starts with the computer, so it's ready when you need it. No account, nothing to pay for, and nothing leaves the computer."
            lineHeight: 1.3
            color: Theme.ink2
            font.family: Theme.font
            font.pixelSize: 12
            font.weight: Font.Medium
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
