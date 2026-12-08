import QtQuick
import Quickshell
import Quickshell.Io

// Which Opaline this is and what it's running on.
SettingsPage {
    id: page
    title: "About this computer"

    property var info: ({})

    Process {
        running: true
        // key=value lines; every value comes from the system, none from the user
        command: ["sh", "-c", [
                ". /etc/os-release 2>/dev/null; echo \"version=${IMAGE_VERSION:-$VERSION_ID}\"; echo \"base=Fedora ${VERSION_ID:-}\"",
                "echo \"name=$(hostnamectl hostname 2>/dev/null || hostname)\"",
                "echo \"kernel=$(uname -r)\"",
                "echo \"cpu=$(grep -m1 'model name' /proc/cpuinfo | cut -d: -f2- | sed 's/^ *//')\"",
                "echo \"cores=$(nproc)\"",
                "echo \"memory=$(awk '/MemTotal/ { printf \"%.0f\", $2 / 1048576 }' /proc/meminfo)\"",
                "d=/; [ -d /sysroot/ostree ] && d=/sysroot; df -B1 --output=size,avail \"$d\" | tail -1 | awk '{ printf \"disk=%.0f\\nfree=%.0f\\n\", $1 / 1e9, $2 / 1e9 }'",
                "echo \"model=$(cat /sys/class/dmi/id/product_name 2>/dev/null)\""
            ].join("; ")]
        stdout: StdioCollector {
            onStreamFinished: {
                const out = {};
                for (const line of text.split("\n")) {
                    const at = line.indexOf("=");
                    if (at > 0)
                        out[line.slice(0, at)] = line.slice(at + 1).trim();
                }
                page.info = out;
            }
        }
    }

    Item {
        width: page.bodyWidth
        height: 150
        Image {
            id: mark
            anchors.horizontalCenter: parent.horizontalCenter
            y: 8
            width: 84
            height: 84
            sourceSize: Qt.size(168, 168)
            source: "assets/mark.svg"

            // tap it: it hops. Tap it seven times: it says something.
            property int taps: 0
            property real hop: 0
            transform: Translate {
                y: -mark.hop
            }
            rotation: mark.taps % 2 ? -6 : 0
            Behavior on rotation {
                SpringAnimation {
                    spring: 4
                    damping: 0.18
                }
            }
            SequentialAnimation {
                id: hopping
                NumberAnimation {
                    target: mark
                    property: "hop"
                    to: 16
                    duration: 120
                    easing.type: Easing.OutQuad
                }
                NumberAnimation {
                    target: mark
                    property: "hop"
                    to: 0
                    duration: 420
                    easing.type: Easing.OutBounce
                }
            }
            // presses, not clicks: a fast double-click still counts as two
            MouseArea {
                anchors.fill: parent
                cursorShape: Qt.PointingHandCursor
                onPressed: {
                    mark.taps += 1;
                    hopping.restart();
                    if (mark.taps === 7)
                        Sounds.play("complete");
                }
            }
        }
        Text {
            anchors.horizontalCenter: parent.horizontalCenter
            anchors.top: mark.bottom
            anchors.topMargin: 10
            text: "Opaline"
            color: Theme.ink
            font.family: Theme.font
            font.pixelSize: 24
            font.weight: Font.ExtraBold
            font.letterSpacing: -0.5
        }
        Text {
            anchors.horizontalCenter: parent.horizontalCenter
            anchors.bottom: parent.bottom
            text: mark.taps >= 7 ? ["You found the secret. There's no prize, but you're great.", "Still here? Go make something.", "Okay, the panes are getting dizzy."][Math.min(2, Math.floor((mark.taps - 7) / 4))] : page.info.version ? "Version " + page.info.version + "  ·  new updates every Monday" : ""
            color: Theme.ink2
            font.family: Theme.font
            font.pixelSize: 12
            font.weight: Font.DemiBold
        }
    }

    Rectangle {
        width: page.bodyWidth
        height: facts.implicitHeight
        radius: 14
        color: Theme.surface(0.7)
        border.color: Theme.edge(0.9)

        Column {
            id: facts
            width: parent.width
            Repeater {
                model: [
                    ["Computer name", page.info.name],
                    ["Model", page.info.model],
                    ["Processor", page.info.cpu ? page.info.cpu + " (" + page.info.cores + " cores)" : (page.info.cores ? page.info.cores + " cores" : "")],
                    ["Memory", page.info.memory ? page.info.memory + " GB" : ""],
                    ["Storage", page.info.disk ? page.info.free + " GB free of " + page.info.disk + " GB" : ""],
                    ["Built on", page.info.base],
                    ["Linux kernel", page.info.kernel]
                ].filter(f => f[1])
                delegate: Item {
                    id: fact
                    required property var modelData
                    required property int index
                    width: facts.width
                    height: 44
                    Rectangle {
                        visible: fact.index > 0
                        x: 16
                        width: parent.width - 32
                        height: 1
                        color: Theme.line
                    }
                    Text {
                        x: 16
                        anchors.verticalCenter: parent.verticalCenter
                        text: fact.modelData[0]
                        color: Theme.ink2
                        font.family: Theme.font
                        font.pixelSize: 13
                        font.weight: Font.DemiBold
                    }
                    Text {
                        anchors.right: parent.right
                        anchors.rightMargin: 16
                        anchors.verticalCenter: parent.verticalCenter
                        width: parent.width * 0.62
                        horizontalAlignment: Text.AlignRight
                        elide: Text.ElideLeft
                        text: fact.modelData[1]
                        color: Theme.ink
                        font.family: Theme.font
                        font.pixelSize: 13
                        font.weight: Font.Bold
                    }
                }
            }
        }
    }

    Text {
        width: page.bodyWidth
        topPadding: 6
        horizontalAlignment: Text.AlignHCenter
        wrapMode: Text.Wrap
        text: "Made of glass, drawn entirely in code."
        color: Theme.ink3
        font.family: Theme.font
        font.pixelSize: 12
        font.weight: Font.Medium
    }
}
