import QtQuick
import Quickshell
import Quickshell.Io

// The clock format, the time zone, and keeping the time right.
SettingsPage {
    id: page
    title: "Date and time"

    property string zone: ""
    property bool ntp: true
    property var zones: []
    readonly property string query: search.text.trim().toLowerCase().replace(/ /g, "_")
    readonly property var found: query.length < 2 ? [] : zones.filter(z => z.toLowerCase().includes(page.query)).slice(0, 8)
    property string problem: ""

    function read() {
        show.running = true;
    }
    Component.onCompleted: {
        read();
        list.running = true;
    }

    Process {
        id: show
        command: ["timedatectl", "show", "-p", "Timezone", "-p", "NTP"]
        stdout: StdioCollector {
            onStreamFinished: {
                for (const line of text.split("\n")) {
                    if (line.startsWith("Timezone="))
                        page.zone = line.slice(9);
                    else if (line.startsWith("NTP="))
                        page.ntp = line.slice(4) === "yes";
                }
            }
        }
    }
    Process {
        id: list
        command: ["timedatectl", "list-timezones"]
        stdout: StdioCollector {
            onStreamFinished: page.zones = text.split("\n").filter(z => z !== "")
        }
    }
    // timedatectl asks for an admin password (through the usual dialog) when it needs one
    Process {
        id: change
        stderr: StdioCollector {
            id: changeErrors
        }
        // the linter has no type info for QProcess::ExitStatus; the handler is fine
        // qmllint disable signal-handler-parameters
        onExited: code => {
            page.problem = code === 0 ? "" : "Couldn't change it: " + (changeErrors.text.trim().split("\n").pop() || "timedatectl failed");
            page.read();
            Clock.zoneChanged();
            Weather.readZone();
        }
        // qmllint enable signal-handler-parameters
    }
    function run(args) {
        change.command = ["timedatectl"].concat(args);
        change.running = true;
    }

    SystemClock {
        id: clock
        precision: SystemClock.Seconds
    }

    Rectangle {
        width: page.bodyWidth
        height: 84
        radius: 16
        color: Theme.surface(0.7)
        border.color: Theme.edge(0.9)
        Column {
            x: 18
            anchors.verticalCenter: parent.verticalCenter
            spacing: 2
            Text {
                text: Qt.formatDateTime(clock.date, Prefs.clock24h ? "HH:mm:ss" : "h:mm:ss AP")
                color: Theme.ink
                font.family: Theme.font
                font.pixelSize: 28
                font.weight: Font.ExtraBold
                font.letterSpacing: -0.5
            }
            Text {
                text: Qt.formatDateTime(clock.date, "dddd, MMMM d, yyyy") + (page.zone ? "  ·  " + page.zone.replace(/_/g, " ") : "")
                color: Theme.ink2
                font.family: Theme.font
                font.pixelSize: 12
                font.weight: Font.DemiBold
            }
        }
    }

    SettingsToggle {
        icon: Icons.clock
        label: "24-hour clock"
        detail: Prefs.clock24h ? "13:45" : "1:45 PM"
        checked: Prefs.clock24h
        onToggled: Prefs.clock24h = !Prefs.clock24h
    }
    SettingsToggle {
        icon: Icons.globe
        label: "Set the time automatically"
        detail: "Keeps the clock right using the internet"
        checked: page.ntp
        onToggled: page.run(["set-ntp", page.ntp ? "false" : "true"])
    }

    SettingsLabel {
        text: "Time zone"
    }
    GlassField {
        id: search
        width: page.bodyWidth
        height: 42
        radius: 12
        icon: Icons.search
        placeholder: "Find a city, like Chicago or Tokyo"
        onAccepted: if (page.found.length)
            page.run(["set-timezone", page.found[0]])
    }
    Repeater {
        model: page.found
        delegate: Rectangle {
            id: hit
            required property string modelData
            readonly property bool picked: modelData === page.zone
            width: page.bodyWidth
            height: 40
            radius: 12
            color: picked ? Theme.alpha(Theme.accent, Theme.dark ? 0.28 : 0.12) : hitHover.hovered ? Theme.surface(0.85) : Theme.surface(0.6)
            border.color: Theme.edge(0.9)
            Text {
                x: 14
                anchors.verticalCenter: parent.verticalCenter
                text: hit.modelData.split("/").pop().replace(/_/g, " ")
                color: Theme.ink
                font.family: Theme.font
                font.pixelSize: 13
                font.weight: Font.Bold
            }
            Text {
                anchors.right: parent.right
                anchors.rightMargin: 14
                anchors.verticalCenter: parent.verticalCenter
                text: hit.modelData.replace(/_/g, " ")
                color: Theme.ink3
                font.family: Theme.font
                font.pixelSize: 12
                font.weight: Font.Medium
            }
            HoverHandler {
                id: hitHover
            }
            TapHandler {
                onTapped: {
                    page.run(["set-timezone", hit.modelData]);
                    search.text = "";
                }
            }
        }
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
}
