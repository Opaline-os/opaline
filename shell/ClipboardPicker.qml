import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Wayland

// Super+Shift+V: everything you've copied lately. Pick one and it's pasted
// right where you were typing.
Scope {
    id: root

    property bool open: false
    property var entries: []   // [{ line, text, picture }]
    property int index: 0
    property string query: ""
    readonly property var shown: query ? entries.filter(e => e.text.toLowerCase().includes(query.toLowerCase())) : entries

    function toggle() {
        if (open) {
            open = false;
            return;
        }
        query = "";
        index = 0;
        lister.running = true;
        open = true;
    }

    IpcHandler {
        target: "clipboard"
        function toggle(): void {
            root.toggle();
        }
    }

    Process {
        id: lister
        command: ["cliphist", "list"]
        stdout: StdioCollector {
            onStreamFinished: {
                root.entries = text.split("\n").filter(l => l.includes("\t")).map(line => {
                    const preview = line.slice(line.indexOf("\t") + 1);
                    const pic = /^\[\[ binary data .* (png|jpe?g|webp|gif|bmp) (\d+)x(\d+) \]\]$/.exec(preview);
                    return {
                        line: line,
                        text: pic ? "Picture · " + pic[2] + " × " + pic[3] : preview,
                        picture: !!pic
                    };
                });
            }
        }
    }

    // the chosen line goes back through cliphist on stdin, never as an argument
    function pick(entry) {
        open = false;
        paster.line = entry.line;
        paster.running = true;
    }
    Process {
        id: paster
        property string line
        stdinEnabled: true
        // copy it, give focus a moment to land back in the app, then paste
        command: ["sh", "-c", "cliphist decode | wl-copy && sleep 0.15 && wtype -M ctrl -k v -m ctrl"]
        onStarted: {
            write(line + "\n");
            stdinEnabled = false;
        }
        onRunningChanged: if (!running) stdinEnabled = true
    }
    function forget(entry) {
        remover.line = entry.line;
        remover.running = true;
        entries = entries.filter(e => e !== entry);
    }
    Process {
        id: remover
        property string line
        stdinEnabled: true
        command: ["cliphist", "delete"]
        onStarted: {
            write(line + "\n");
            stdinEnabled = false;
        }
        onRunningChanged: if (!running) stdinEnabled = true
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
        WlrLayershell.namespace: "opaline-clipboard"
        WlrLayershell.keyboardFocus: WlrKeyboardFocus.Exclusive

        // click outside to close
        MouseArea {
            anchors.fill: parent
            onClicked: root.open = false
        }

        Item {
            width: 520
            height: 500
            anchors.centerIn: parent

            Glass {
                anchors.fill: parent
                radius: 26
            }
            MouseArea {
                anchors.fill: parent
            }

            GlassField {
                id: search
                x: 18
                y: 18
                width: parent.width - 36
                height: 44
                icon: Icons.clipboard
                placeholder: "Search what you've copied"
                text: root.query
                onEdited: {
                    root.query = text;
                    root.index = 0;
                }
                onAccepted: if (root.shown.length) root.pick(root.shown[root.index])
                Component.onCompleted: focusField()
                Connections {
                    target: root
                    function onOpenChanged() {
                        if (root.open)
                            search.focusField();
                    }
                }
                Keys.onPressed: event => {
                    if (event.key === Qt.Key_Down) {
                        root.index = Math.min(root.shown.length - 1, root.index + 1);
                        event.accepted = true;
                    } else if (event.key === Qt.Key_Up) {
                        root.index = Math.max(0, root.index - 1);
                        event.accepted = true;
                    } else if (event.key === Qt.Key_Escape) {
                        root.open = false;
                        event.accepted = true;
                    }
                }
            }

            ListView {
                id: list
                x: 12
                y: search.y + search.height + 10
                width: parent.width - 24
                height: parent.height - y - 52
                clip: true
                spacing: 2
                model: root.shown
                currentIndex: root.index
                boundsBehavior: Flickable.StopAtBounds
                highlightMoveDuration: 0
                delegate: Rectangle {
                    id: item
                    required property var modelData
                    required property int index
                    readonly property bool current: index === root.index
                    width: list.width
                    height: 46
                    radius: 12
                    color: current ? Theme.alpha(Theme.accent, 0.14) : itemHover.hovered ? Theme.surface(0.6) : "transparent"
                    Glyph {
                        x: 12
                        anchors.verticalCenter: parent.verticalCenter
                        icon: item.modelData.picture ? Icons.display : Icons.clipboard
                        size: 16
                        color: item.current ? Theme.accent : Theme.ink3
                    }
                    Text {
                        x: 40
                        width: parent.width - 40 - 44
                        anchors.verticalCenter: parent.verticalCenter
                        elide: Text.ElideRight
                        maximumLineCount: 1
                        text: item.modelData.text.replace(/\s+/g, " ")
                        color: Theme.ink
                        font.family: Theme.font
                        font.pixelSize: 13
                        font.weight: item.current ? Font.Bold : Font.DemiBold
                    }
                    SmallButton {
                        visible: itemHover.hovered
                        anchors.right: parent.right
                        anchors.rightMargin: 8
                        anchors.verticalCenter: parent.verticalCenter
                        icon: Icons.close
                        onClicked: root.forget(item.modelData)
                    }
                    HoverHandler {
                        id: itemHover
                        cursorShape: Qt.PointingHandCursor
                    }
                    TapHandler {
                        onTapped: root.pick(item.modelData)
                    }
                }
            }

            Text {
                anchors.centerIn: list
                visible: root.shown.length === 0
                text: root.entries.length === 0 ? "Nothing copied yet. Copy something and it'll wait here." : "Nothing matches that."
                color: Theme.ink2
                font.family: Theme.font
                font.pixelSize: 13
                font.weight: Font.DemiBold
            }

            Item {
                x: 18
                width: parent.width - 36
                height: 34
                anchors.bottom: parent.bottom
                anchors.bottomMargin: 12
                Text {
                    anchors.verticalCenter: parent.verticalCenter
                    text: "↑↓ to pick · Enter pastes · Esc closes"
                    color: Theme.ink3
                    font.family: Theme.font
                    font.pixelSize: 11
                    font.weight: Font.Bold
                }
                SmallButton {
                    anchors.right: parent.right
                    anchors.verticalCenter: parent.verticalCenter
                    visible: root.entries.length > 0
                    text: "Clear all"
                    onClicked: {
                        Quickshell.execDetached(["cliphist", "wipe"]);
                        root.entries = [];
                    }
                }
            }
        }
    }
}
