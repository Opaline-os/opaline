import QtQuick
import Quickshell
import Quickshell.Io

// Printers on the network or plugged in by USB show up by themselves; this
// lists what the print system can see right now.
SettingsPage {
    id: page
    title: "Printers"

    property var printers: []
    property bool loaded: false

    Component.onCompleted: lister.running = true
    Timer {
        running: true
        repeat: true
        interval: 5000
        onTriggered: lister.running = true
    }
    // lpstat -e lists every destination, including the ones CUPS only makes up
    // when something prints (network printers it found on its own)
    Process {
        id: lister
        command: ["sh", "-c", "lpstat -e 2>/dev/null; echo ---; lpstat -d 2>/dev/null"]
        stdout: StdioCollector {
            onStreamFinished: {
                const [list, def] = text.split("---");
                const fallback = (def || "").split(":").pop().trim();
                page.printers = list.split("\n").map(l => l.trim()).filter(l => l.length).map(name => ({
                            name: name,
                            pretty: name.replace(/_/g, " "),
                            isDefault: name === fallback
                        }));
                page.loaded = true;
            }
        }
    }

    Repeater {
        model: page.printers
        delegate: Rectangle {
            id: row
            required property var modelData
            width: page.bodyWidth
            height: 52
            radius: 14
            color: Theme.surface(0.7)
            border.color: Theme.edge(0.9)
            Glyph {
                x: 14
                anchors.verticalCenter: parent.verticalCenter
                icon: Icons.printer
                size: 18
                color: Theme.ink
            }
            Column {
                x: 44
                width: parent.width - 44 - 16
                anchors.verticalCenter: parent.verticalCenter
                Text {
                    width: parent.width
                    elide: Text.ElideRight
                    text: row.modelData.pretty
                    color: Theme.ink
                    font.family: Theme.font
                    font.pixelSize: 13
                    font.weight: Font.Bold
                }
                Text {
                    text: row.modelData.isDefault ? "Ready · the default" : "Ready"
                    color: Theme.ink3
                    font.family: Theme.font
                    font.pixelSize: 11
                    font.weight: Font.Bold
                }
            }
        }
    }

    Column {
        visible: page.loaded && page.printers.length === 0
        width: page.bodyWidth
        topPadding: 20
        spacing: 6
        Glyph {
            anchors.horizontalCenter: parent.horizontalCenter
            icon: Icons.printer
            size: 30
            color: Theme.ink3
        }
        Text {
            anchors.horizontalCenter: parent.horizontalCenter
            text: "No printers around."
            color: Theme.ink
            font.family: Theme.font
            font.pixelSize: 14
            font.weight: Font.ExtraBold
        }
        Text {
            width: parent.width
            horizontalAlignment: Text.AlignHCenter
            wrapMode: Text.Wrap
            text: "Switch one on, or plug it in. Most printers from the last ten years show up here by themselves."
            color: Theme.ink2
            font.family: Theme.font
            font.pixelSize: 12
            font.weight: Font.Medium
        }
    }

    SettingsLink {
        icon: Icons.globe
        label: "Advanced printer setup"
        value: "Opens in Firefox"
        onClicked: {
            Quickshell.execDetached(["xdg-open", "http://localhost:631/admin"]);
            ShellState.settingsOpen = false;
        }
    }
}
