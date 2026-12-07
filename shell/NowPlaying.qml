import QtQuick
import Quickshell
import Quickshell.Widgets
import Quickshell.Services.Mpris

// Whatever's actually playing, from any app that speaks MPRIS. Disappears
// when nothing is. Click to pause or resume.
Rectangle {
    id: root

    readonly property var player: {
        const all = Mpris.players.values;
        return all.find(p => p.isPlaying) || all.find(p => p.trackTitle) || null;
    }
    readonly property string label: !player ? "" : (player.trackArtist ? player.trackTitle + " · " + player.trackArtist : player.trackTitle)

    visible: player !== null && label !== ""
    height: 36
    width: row.implicitWidth + 7 + 13
    radius: 11
    color: hover.hovered ? Qt.rgba(1, 1, 1, 0.12) : Qt.rgba(1, 1, 1, 0.08)
    border.color: Qt.rgba(1, 1, 1, 0.10)
    border.width: 1

    Row {
        id: row
        x: 7
        anchors.verticalCenter: parent.verticalCenter
        spacing: 9

        ClippingRectangle {
            width: 24
            height: 24
            radius: 7
            anchors.verticalCenter: parent.verticalCenter
            color: Theme.accent

            Image {
                id: art
                anchors.fill: parent
                source: root.player ? root.player.trackArtUrl : ""
                sourceSize: Qt.size(48, 48)
                fillMode: Image.PreserveAspectCrop
                asynchronous: true
            }
            Glyph {
                visible: art.status !== Image.Ready
                anchors.centerIn: parent
                icon: Icons.note
                color: "white"
                size: 14
                weight: 2.2
            }
        }

        Text {
            text: root.label
            width: Math.min(implicitWidth, 220)
            elide: Text.ElideRight
            color: Theme.onSmoke
            font.family: Theme.font
            font.pixelSize: 13
            font.weight: Font.Bold
            anchors.verticalCenter: parent.verticalCenter
        }

        // little equalizer: dances while playing, rests when paused
        Row {
            spacing: 2
            height: 12
            anchors.verticalCenter: parent.verticalCenter
            Repeater {
                model: [6, 12, 8, 10]
                delegate: Rectangle {
                    id: bar
                    required property int modelData
                    required property int index
                    width: 2.5
                    radius: 1.25
                    height: modelData
                    anchors.bottom: parent.bottom
                    color: Theme.playing

                    SequentialAnimation on height {
                        running: root.player !== null && root.player.isPlaying
                        loops: Animation.Infinite
                        alwaysRunToEnd: true
                        PauseAnimation {
                            duration: bar.index * 90
                        }
                        NumberAnimation {
                            to: 12
                            duration: 260 + bar.index * 40
                            easing.type: Easing.InOutSine
                        }
                        NumberAnimation {
                            to: 4
                            duration: 300 + bar.index * 30
                            easing.type: Easing.InOutSine
                        }
                        NumberAnimation {
                            to: bar.modelData
                            duration: 240
                            easing.type: Easing.InOutSine
                        }
                    }
                }
            }
        }
    }

    HoverHandler {
        id: hover
    }
    TapHandler {
        onTapped: if (root.player && root.player.canTogglePlaying)
            root.player.togglePlaying()
    }
}
