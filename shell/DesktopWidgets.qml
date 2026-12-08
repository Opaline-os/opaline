import QtQuick
import Quickshell
import Quickshell.Wayland

// The clock, date and weather on the desktop itself, in a top corner, under
// your windows. Settings > Desktop and dock turns each one on or off.
PanelWindow {
    id: win

    readonly property bool right: Prefs.widgetCorner === "right"
    readonly property bool anything: Prefs.widgetClock || Prefs.widgetDate || (Prefs.widgetWeather && Weather.status === "ok")

    anchors {
        top: true
        left: !right
        right: right
    }
    // room under the top bar and in from the edge
    readonly property int inset: 44
    readonly property int below: 76
    implicitWidth: 460 + inset
    implicitHeight: below + stack.implicitHeight + 20
    exclusionMode: ExclusionMode.Ignore
    color: "transparent"
    visible: anything
    WlrLayershell.layer: WlrLayer.Bottom
    WlrLayershell.namespace: "opaline-widgets"
    // look, don't touch: clicks go to the desktop underneath
    mask: Region {}

    Column {
        id: stack
        x: win.right ? 0 : win.inset
        y: win.below
        width: parent.width - win.inset
        spacing: 6

        Item {
            visible: Prefs.widgetClock
            width: parent.width
            height: bigTime.implicitHeight
            Row {
                x: win.right ? parent.width - width : 0
                spacing: 10
                Text {
                    id: bigTime
                    text: Clock.time
                    color: Theme.ink
                    font.family: Theme.font
                    font.pixelSize: 92
                    font.weight: Font.Light
                    font.letterSpacing: -3
                    // a whisper of shadow so it reads on any wallpaper
                    style: Text.Raised
                    styleColor: Theme.dark ? Qt.rgba(0, 0, 0, 0.18) : Qt.rgba(1, 1, 1, 0.35)
                }
                // AM or PM, small and sitting on the baseline like a footnote
                Text {
                    visible: Clock.ampm !== ""
                    anchors.baseline: bigTime.baseline
                    text: Clock.ampm
                    color: Theme.ink2
                    font.family: Theme.font
                    font.pixelSize: 26
                    font.weight: Font.DemiBold
                    font.letterSpacing: 1
                }
            }
        }
        Text {
            visible: Prefs.widgetDate
            width: parent.width
            horizontalAlignment: win.right ? Text.AlignRight : Text.AlignLeft
            leftPadding: win.right ? 0 : 4
            rightPadding: win.right ? 4 : 0
            text: Clock.longDate
            color: Theme.ink2
            font.family: Theme.font
            font.pixelSize: 20
            font.weight: Font.DemiBold
        }

        Item {
            visible: Prefs.widgetWeather && Weather.status === "ok"
            width: parent.width
            height: 64 + 8

            Rectangle {
                id: pill
                x: win.right ? parent.width - width : 0
                y: 8
                width: row.implicitWidth + 32
                height: 64
                radius: 20
                color: Theme.surface(Theme.solid ? 0.95 : 0.55)
                border.color: Theme.edge(0.9)

                Row {
                    id: row
                    x: 16
                    anchors.verticalCenter: parent.verticalCenter
                    spacing: 12
                    Glyph {
                        anchors.verticalCenter: parent.verticalCenter
                        icon: Weather.icon
                        color: Theme.accent
                        size: 30
                        weight: 2
                    }
                    Text {
                        anchors.verticalCenter: parent.verticalCenter
                        text: Weather.degrees
                        color: Theme.ink
                        font.family: Theme.font
                        font.pixelSize: 30
                        font.weight: Font.Bold
                        font.letterSpacing: -1
                    }
                    Column {
                        anchors.verticalCenter: parent.verticalCenter
                        spacing: 1
                        Text {
                            text: Weather.summary + " in " + Weather.place
                            color: Theme.ink
                            font.family: Theme.font
                            font.pixelSize: 13
                            font.weight: Font.Bold
                        }
                        Text {
                            text: "High " + Weather.high + "°, low " + Weather.low + "°"
                            color: Theme.ink2
                            font.family: Theme.font
                            font.pixelSize: 12
                            font.weight: Font.DemiBold
                        }
                    }
                }
            }
        }
    }
}
