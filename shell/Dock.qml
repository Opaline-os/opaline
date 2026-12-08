import QtQuick
import Quickshell
import Quickshell.Wayland

// The bottom bar: the grid button and pinned apps on the left, now playing,
// status and the clock on the right.
PanelWindow {
    id: win

    // Settings > Desktop and dock: the bar grows taller and everything on it
    // grows from its own end, so it still spans the screen
    readonly property real k: Math.max(0.75, Math.min(1.5, ShellState.dockPreview || Prefs.dockSize))

    anchors {
        bottom: true
        left: true
        right: true
    }
    exclusiveZone: 14 + Math.round(60 * k)
    // room above for the name tags that pop out of the icons
    implicitHeight: 14 + Math.round(60 * k) + Math.round(56 * k)
    color: "transparent"
    WlrLayershell.namespace: "opaline-dock"
    WlrLayershell.layer: WlrLayer.Top
    mask: Region {
        item: dock
    }

    Glass {
        id: dock
        smoke: true
        radius: Math.round(18 * win.k)
        height: Math.round(60 * win.k)
        Behavior on height {
            SpringAnimation {
                spring: 5
                damping: 0.4
            }
        }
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
            transformOrigin: Item.Left
            scale: win.k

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
            transformOrigin: Item.Right
            scale: win.k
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
                    text: Clock.shortDate
                    color: Theme.onSmoke3
                    font.family: Theme.font
                    font.pixelSize: 13
                    font.weight: Font.Bold
                }
                Text {
                    visible: Prefs.dockClock
                    text: Clock.time + (Clock.ampm ? " " + Clock.ampm : "")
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
