import QtQuick
import Quickshell
import Quickshell.Io

// Nearby Wi-Fi networks. Tap one to join; secured ones open a password field
// right there in the row.
Item {
    id: root

    property var networks: []
    property bool scanning: false
    property string opened: ""
    property string joining: ""
    property string error: ""

    signal joined(string ssid)

    function scan() {
        scanning = true;
        lister.running = true;
    }

    function join(ssid, password) {
        error = "";
        joining = ssid;
        joiner.ssid = ssid;
        joiner.password = password;
        joiner.running = true;
    }

    Component.onCompleted: scan()

    Process {
        id: lister
        command: ["opaline-wifi", "list"]
        stdout: StdioCollector {
            onStreamFinished: {
                try {
                    root.networks = JSON.parse(text);
                } catch (e) {
                    root.networks = [];
                }
                root.scanning = false;
            }
        }
    }
    Timer {
        // networks come and go; keep the list fresh while it's on screen
        running: root.visible && root.joining === ""
        interval: 8000
        repeat: true
        onTriggered: root.scan()
    }

    Process {
        id: joiner
        property string ssid
        property string password
        command: ["opaline-wifi", "connect", ssid]
        stdinEnabled: true
        onStarted: {
            write(password + "\n");
            stdinEnabled = false;
        }
        stderr: StdioCollector {
            id: joinErrors
        }
        // the linter has no type info for QProcess::ExitStatus; the handler is fine
        // qmllint disable signal-handler-parameters
        onExited: code => {
            const ssid = root.joining;
            root.joining = "";
            stdinEnabled = true;
            if (code === 0) {
                root.opened = "";
                root.joined(ssid);
                root.scan();
            } else {
                const detail = joinErrors.text.trim();
                root.error = detail.includes("Secrets were required") || detail.includes("password") ? "That password didn't work." : "Couldn't join " + ssid + ". " + (detail.split("\n").pop() || "");
            }
        }
    }

    ListView {
        id: list
        anchors.fill: parent
        clip: true
        spacing: 6
        model: root.networks
        boundsBehavior: Flickable.StopAtBounds

        delegate: Rectangle {
            id: row
            required property var modelData
            readonly property bool open: root.opened === modelData.ssid

            width: list.width
            height: open ? 112 : 52
            radius: 14
            color: Theme.surface(rowHover.hovered || open ? 0.82 : 0.6)
            border.width: modelData.active ? 1.5 : 1
            border.color: modelData.active ? Theme.alpha(Theme.accent, 0.5) : Theme.edge(0.9)
            Behavior on height {
                SpringAnimation {
                    spring: 5
                    damping: 0.4
                }
            }

            Item {
                width: parent.width
                height: 52

                Glyph {
                    x: 16
                    anchors.verticalCenter: parent.verticalCenter
                    icon: Icons.wifi
                    size: 18
                    color: row.modelData.signal > 66 ? Theme.ink : row.modelData.signal > 33 ? Theme.ink2 : Theme.ink3
                }
                Text {
                    x: 46
                    width: parent.width - 46 - 90
                    anchors.verticalCenter: parent.verticalCenter
                    text: row.modelData.ssid
                    elide: Text.ElideRight
                    color: Theme.ink
                    font.family: Theme.font
                    font.pixelSize: 14
                    font.weight: Font.Bold
                }
                Row {
                    anchors.right: parent.right
                    anchors.rightMargin: 16
                    anchors.verticalCenter: parent.verticalCenter
                    spacing: 8
                    Text {
                        visible: row.modelData.active
                        anchors.verticalCenter: parent.verticalCenter
                        text: "Connected"
                        color: Theme.accent
                        font.family: Theme.font
                        font.pixelSize: 12
                        font.weight: Font.ExtraBold
                    }
                    Spinner {
                        visible: root.joining === row.modelData.ssid
                        running: visible
                        color: Theme.accent
                        anchors.verticalCenter: parent.verticalCenter
                    }
                    Glyph {
                        visible: row.modelData.secure && !row.modelData.active
                        anchors.verticalCenter: parent.verticalCenter
                        icon: Icons.lock
                        size: 14
                        color: Theme.ink3
                    }
                }
                HoverHandler {
                    id: rowHover
                    cursorShape: Qt.PointingHandCursor
                }
                TapHandler {
                    enabled: !row.modelData.active && root.joining === ""
                    onTapped: {
                        root.error = "";
                        if (row.modelData.secure && !row.modelData.known) {
                            root.opened = row.open ? "" : row.modelData.ssid;
                        } else {
                            root.join(row.modelData.ssid, "");
                        }
                    }
                }
            }

            Row {
                visible: row.open
                x: 14
                y: 56
                spacing: 8
                GlassField {
                    id: pw
                    width: row.width - 28 - 96
                    height: 42
                    password: true
                    placeholder: "Password"
                    failed: root.error !== ""
                    enabled: root.joining === ""
                    onAccepted: if (text.length) root.join(row.modelData.ssid, text)
                    Component.onCompleted: if (row.open) focusField()
                }
                PillButton {
                    width: 88
                    height: 42
                    text: "Join"
                    busy: root.joining === row.modelData.ssid
                    enabled: pw.text.length > 0
                    onClicked: root.join(row.modelData.ssid, pw.text)
                }
            }
        }
    }

    Text {
        anchors.centerIn: parent
        visible: root.networks.length === 0
        text: root.scanning ? "Looking for networks…" : "No networks around. Is Wi-Fi switched on?"
        color: Theme.ink2
        font.family: Theme.font
        font.pixelSize: 13
        font.weight: Font.DemiBold
    }
}
