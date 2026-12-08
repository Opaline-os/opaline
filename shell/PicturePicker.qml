import QtQuick
import Quickshell.Io
import Quickshell.Widgets

// A grid of pictures to choose from: the ones given in `builtIn`, then your
// own from Pictures, Downloads and the Desktop, newest first.
Column {
    id: root

    // [{ path, label }] shown before your own pictures
    property var builtIn: []
    property string current: ""
    property real tileWidth: 132
    property real tileHeight: 84
    property bool round: false
    signal picked(string path)

    property var mine: []

    spacing: 10

    function refresh() {
        finder.running = true;
    }
    Component.onCompleted: refresh()

    Process {
        id: finder
        // just file names, newest first; nothing from the user goes into this command
        command: ["sh", "-c", "find \"$HOME/Pictures\" \"$HOME/Downloads\" \"$HOME/Desktop\" -maxdepth 2 -type f \\( -iname '*.png' -o -iname '*.jpg' -o -iname '*.jpeg' -o -iname '*.webp' \\) -size +8k -printf '%T@\\t%p\\n' 2>/dev/null | sort -rn | head -60 | cut -f2-"]
        stdout: StdioCollector {
            onStreamFinished: root.mine = text.split("\n").filter(l => l !== "")
        }
    }

    Flow {
        width: root.width
        spacing: 10
        Repeater {
            model: root.builtIn.concat(root.mine.map(p => ({
                        path: p,
                        label: ""
                    })))
            delegate: Item {
                id: tile
                required property var modelData
                readonly property bool picked: root.current === modelData.path
                width: root.tileWidth
                height: root.tileHeight + (modelData.label ? 22 : 0)

                Rectangle {
                    id: frame
                    width: root.tileWidth
                    height: root.tileHeight
                    radius: root.round ? width / 2 : 12
                    color: Theme.wash(0.06)
                    border.width: tile.picked ? 3 : 1
                    border.color: tile.picked ? Theme.accent : Theme.edge(0.9)
                    scale: tileTap.pressed ? 0.95 : tileHover.hovered ? 1.03 : 1
                    Behavior on scale {
                        SpringAnimation {
                            spring: 5
                            damping: 0.35
                        }
                    }

                    ClippingRectangle {
                        anchors.fill: parent
                        anchors.margins: tile.picked ? 4 : 1
                        radius: root.round ? width / 2 : 9
                        color: "transparent"
                        Image {
                            id: pic
                            anchors.fill: parent
                            // a tile can show something other than what it picks (the night version in dark mode)
                            source: "file://" + (tile.modelData.preview || tile.modelData.path)
                            sourceSize: Qt.size(root.tileWidth * 2, root.tileHeight * 2)
                            fillMode: Image.PreserveAspectCrop
                            asynchronous: true
                        }
                    }
                    Spinner {
                        anchors.centerIn: parent
                        visible: pic.status === Image.Loading
                        running: visible
                        color: Theme.ink3
                    }
                }
                Text {
                    visible: tile.modelData.label !== ""
                    anchors.horizontalCenter: frame.horizontalCenter
                    y: frame.height + 5
                    text: tile.modelData.label
                    color: tile.picked ? Theme.ink : Theme.ink2
                    font.family: Theme.font
                    font.pixelSize: 12
                    font.weight: tile.picked ? Font.Bold : Font.DemiBold
                }
                HoverHandler {
                    id: tileHover
                    cursorShape: Qt.PointingHandCursor
                }
                TapHandler {
                    id: tileTap
                    onTapped: root.picked(tile.modelData.path)
                }
            }
        }
    }

    Text {
        width: root.width
        wrapMode: Text.Wrap
        text: root.mine.length ? "Yours come from Pictures, Downloads and the Desktop." : "Put pictures in your Pictures folder and they'll show up here too."
        color: Theme.ink3
        font.family: Theme.font
        font.pixelSize: 12
        font.weight: Font.Medium
    }
}
