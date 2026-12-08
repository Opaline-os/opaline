import QtQuick
import Quickshell
import Quickshell.Wayland

// The top bar: one chip per open app. Hidden when nothing's open.
PanelWindow {
    id: bar

    anchors {
        top: true
        left: true
        right: true
    }
    exclusiveZone: 56
    implicitHeight: 14 + 42 + pill.pad
    color: "transparent"
    WlrLayershell.namespace: "opaline-topbar"
    WlrLayershell.layer: WlrLayer.Top
    mask: Region {
        item: pill
    }

    Glass {
        id: pill
        smoke: true
        radius: 14
        y: 14
        height: 42
        width: chips.implicitWidth + 10
        x: Math.round((bar.width - width) / 2)
        opacity: Apps.open.length > 0 ? 1 : 0
        scale: Apps.open.length > 0 ? 1 : 0.96

        Behavior on width {
            SpringAnimation {
                spring: 4
                damping: 0.34
            }
        }
        Behavior on opacity {
            NumberAnimation {
                duration: 180
                easing.type: Easing.OutCubic
            }
        }
        Behavior on scale {
            NumberAnimation {
                duration: 220
                easing.type: Easing.OutCubic
            }
        }

        Row {
            id: chips
            anchors.centerIn: parent
            spacing: 2

            Repeater {
                model: Apps.open

                delegate: Rectangle {
                    id: chip
                    required property var modelData
                    readonly property bool on: modelData.active

                    height: 32
                    width: content.implicitWidth + 8 + 13
                    radius: 10
                    color: on ? Qt.rgba(1, 1, 1, 0.13) : hover.hovered ? Qt.rgba(1, 1, 1, 0.07) : "transparent"
                    scale: tap.pressed ? 0.95 : 1
                    // minimized apps stay here, faded, until you click them back
                    opacity: modelData.minimized && !hover.hovered ? 0.5 : 1
                    Behavior on opacity {
                        NumberAnimation {
                            duration: 160
                        }
                    }

                    Behavior on color {
                        ColorAnimation {
                            duration: 140
                        }
                    }
                    Behavior on scale {
                        SpringAnimation {
                            spring: 6
                            damping: 0.4
                        }
                    }

                    Row {
                        id: content
                        x: 8
                        anchors.verticalCenter: parent.verticalCenter
                        spacing: 8

                        Image {
                            width: 20
                            height: 20
                            sourceSize: Qt.size(40, 40)
                            source: chip.modelData.icon
                            anchors.verticalCenter: parent.verticalCenter
                        }
                        Text {
                            text: chip.modelData.name
                            color: chip.on ? "white" : Theme.onSmoke2
                            font.family: Theme.font
                            font.pixelSize: 13
                            font.weight: Font.DemiBold
                            anchors.verticalCenter: parent.verticalCenter
                        }
                    }

                    HoverHandler {
                        id: hover
                    }
                    TapHandler {
                        id: tap
                        onTapped: Apps.focus(chip.modelData)
                    }
                }
            }
        }
    }
}
