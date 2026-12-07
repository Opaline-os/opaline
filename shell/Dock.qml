import QtQuick
import Quickshell
import Quickshell.Wayland

// The bottom bar: the grid button and pinned apps on the left, now playing,
// status and the clock on the right.
PanelWindow {
    id: win

    anchors {
        bottom: true
        left: true
        right: true
    }
    exclusiveZone: 74
    implicitHeight: 14 + 60 + 56
    color: "transparent"
    WlrLayershell.namespace: "opaline-dock"
    WlrLayershell.layer: WlrLayer.Top
    mask: Region {
        item: dock
    }

    SystemClock {
        id: clock
        precision: SystemClock.Minutes
    }

    Glass {
        id: dock
        smoke: true
        radius: 18
        height: 60
        anchors {
            left: parent.left
            right: parent.right
            bottom: parent.bottom
            leftMargin: 16
            rightMargin: 16
            bottomMargin: 14
        }

        Row {
            anchors.left: parent.left
            anchors.leftMargin: 14
            anchors.verticalCenter: parent.verticalCenter

            Item {
                width: 30
                height: 30
                anchors.verticalCenter: parent.verticalCenter
                scale: markTap.pressed ? 0.88 : markHover.hovered ? 1.06 : 1
                Behavior on scale {
                    SpringAnimation {
                        spring: 5
                        damping: 0.32
                    }
                }
                Image {
                    anchors.fill: parent
                    source: "assets/mark.svg"
                    sourceSize: Qt.size(60, 60)
                }
                HoverHandler {
                    id: markHover
                }
                TapHandler {
                    id: markTap
                    onTapped: ShellState.gridOpen = !ShellState.gridOpen
                }
            }

            Item {
                width: 12 + 1.5 + 14
                height: 22
                anchors.verticalCenter: parent.verticalCenter
                Rectangle {
                    x: 12
                    width: 1.5
                    height: 22
                    radius: 1
                    color: Qt.rgba(1, 1, 1, 0.28)
                }
            }

            Row {
                spacing: 6
                anchors.verticalCenter: parent.verticalCenter
                Repeater {
                    model: Prefs.pinned
                    delegate: DockIcon {
                        required property string modelData
                        appId: modelData
                    }
                }
            }
        }

        Row {
            anchors.right: parent.right
            anchors.rightMargin: 10
            anchors.verticalCenter: parent.verticalCenter
            spacing: 8

            NowPlaying {
                anchors.verticalCenter: parent.verticalCenter
            }
            StatusPill {
                anchors.verticalCenter: parent.verticalCenter
            }
            Row {
                anchors.verticalCenter: parent.verticalCenter
                visible: Prefs.dockWeather && Weather.status === "ok"
                spacing: 6
                leftPadding: 4
                Glyph {
                    anchors.verticalCenter: parent.verticalCenter
                    icon: Weather.icon
                    color: Theme.onSmoke2
                    size: 16
                }
                Text {
                    anchors.verticalCenter: parent.verticalCenter
                    text: Weather.degrees
                    color: Theme.onSmoke
                    font.family: Theme.font
                    font.pixelSize: 13
                    font.weight: Font.Bold
                }
            }
            Row {
                anchors.verticalCenter: parent.verticalCenter
                visible: Prefs.dockClock || Prefs.dockDate
                leftPadding: 6
                rightPadding: 10
                spacing: 8
                Text {
                    visible: Prefs.dockDate
                    text: Qt.formatDateTime(clock.date, "ddd, MMM d")
                    color: Theme.onSmoke3
                    font.family: Theme.font
                    font.pixelSize: 13
                    font.weight: Font.Bold
                }
                Text {
                    visible: Prefs.dockClock
                    text: Qt.formatDateTime(clock.date, Prefs.clock24h ? "HH:mm" : "h:mm AP")
                    color: Theme.onSmoke
                    font.family: Theme.font
                    font.pixelSize: 13
                    font.weight: Font.Bold
                    font.letterSpacing: 0.13
                }
            }
        }
    }
}
