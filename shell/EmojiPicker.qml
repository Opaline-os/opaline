import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Wayland

// Super+. : search every emoji by name, pick one, and it's typed where you
// were. The ones you use most float to the top.
Scope {
    id: root

    property bool open: false
    property var all: []        // [{ e, name, group }]
    property string query: ""
    property int index: 0
    readonly property int columns: 9
    readonly property var recent: Prefs.recentEmoji.map(e => all.find(x => x.e === e)).filter(x => !!x)
    readonly property var shown: {
        const q = query.trim().toLowerCase();
        if (!q)
            return recent.concat(all.filter(x => !Prefs.recentEmoji.includes(x.e)));
        const words = q.split(/\s+/);
        return all.filter(x => words.every(w => x.name.includes(w) || x.group.toLowerCase().includes(w)));
    }

    // Unicode's own list, from the unicode-emoji package
    FileView {
        path: "/usr/share/unicode/emoji/emoji-test.txt"
        blockLoading: false
        onLoaded: {
            const out = [];
            let group = "";
            for (const line of text().split("\n")) {
                if (line.startsWith("# group: ")) {
                    group = line.slice(9).trim();
                    continue;
                }
                // skin tones and hair bits on their own aren't emoji anyone picks
                if (group === "Component" || !line.includes("; fully-qualified"))
                    continue;
                const m = /#\s(\S+)\sE[\d.]+\s(.+)$/.exec(line);
                if (m)
                    out.push({
                        e: m[1],
                        name: m[2].toLowerCase(),
                        group: group
                    });
            }
            root.all = out;
        }
    }

    function toggle() {
        open = !open;
        if (open) {
            query = "";
            index = 0;
        }
    }
    IpcHandler {
        target: "emoji"
        function toggle(): void {
            root.toggle();
        }
    }

    function pick(item) {
        if (!item)
            return;
        open = false;
        Prefs.recentEmoji = [item.e].concat(Prefs.recentEmoji.filter(e => e !== item.e)).slice(0, 18);
        // a beat for focus to land back in the app, then type it
        typer.command = ["sh", "-c", "sleep 0.15; wtype -- \"$1\"", "sh", item.e];
        typer.running = true;
    }
    Process {
        id: typer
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
        WlrLayershell.namespace: "opaline-emoji"
        WlrLayershell.keyboardFocus: WlrKeyboardFocus.Exclusive

        MouseArea {
            anchors.fill: parent
            onClicked: root.open = false
        }

        Item {
            width: 470
            height: 460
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
                icon: Icons.smile
                placeholder: "Search emoji"
                text: root.query
                onEdited: {
                    root.query = text;
                    root.index = 0;
                }
                onAccepted: root.pick(root.shown[root.index])
                Component.onCompleted: focusField()
                Connections {
                    target: root
                    function onOpenChanged() {
                        if (root.open)
                            search.focusField();
                    }
                }
                Keys.onPressed: event => {
                    const n = root.shown.length;
                    const moves = {
                        [Qt.Key_Right]: 1,
                        [Qt.Key_Left]: -1,
                        [Qt.Key_Down]: root.columns,
                        [Qt.Key_Up]: -root.columns
                    };
                    if (event.key in moves && n) {
                        root.index = Math.max(0, Math.min(n - 1, root.index + moves[event.key]));
                        event.accepted = true;
                    } else if (event.key === Qt.Key_Escape) {
                        root.open = false;
                        event.accepted = true;
                    }
                }
            }

            GridView {
                id: grid
                x: 14
                y: search.y + search.height + 10
                width: parent.width - 28
                height: parent.height - y - 46
                cellWidth: width / root.columns
                cellHeight: cellWidth
                clip: true
                model: root.shown
                currentIndex: root.index
                boundsBehavior: Flickable.StopAtBounds
                highlightMoveDuration: 0
                delegate: Rectangle {
                    id: cell
                    required property var modelData
                    required property int index
                    width: grid.cellWidth
                    height: grid.cellHeight
                    radius: 12
                    color: index === root.index ? Theme.alpha(Theme.accent, 0.16) : cellHover.hovered ? Theme.surface(0.6) : "transparent"
                    Text {
                        anchors.centerIn: parent
                        text: cell.modelData.e
                        font.family: "Noto Color Emoji"
                        font.pixelSize: 26
                    }
                    HoverHandler {
                        id: cellHover
                        cursorShape: Qt.PointingHandCursor
                        onHoveredChanged: if (hovered) root.index = cell.index
                    }
                    TapHandler {
                        onTapped: root.pick(cell.modelData)
                    }
                }
            }

            Text {
                anchors.centerIn: grid
                visible: root.shown.length === 0
                text: root.all.length === 0 ? "Couldn't find the emoji list." : "No emoji called that."
                color: Theme.ink2
                font.family: Theme.font
                font.pixelSize: 13
                font.weight: Font.DemiBold
            }

            Text {
                x: 18
                anchors.bottom: parent.bottom
                anchors.bottomMargin: 16
                width: parent.width - 36
                elide: Text.ElideRight
                text: root.shown.length ? root.shown[Math.min(root.index, root.shown.length - 1)].name : ""
                color: Theme.ink2
                font.family: Theme.font
                font.pixelSize: 12
                font.weight: Font.Bold
            }
        }
    }
}
