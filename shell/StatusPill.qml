import QtQuick
import Quickshell
import Quickshell.Networking
import Quickshell.Services.Pipewire
import Quickshell.Services.UPower

// Network, sound and battery at a glance. Click for settings.
Rectangle {
    id: root

    readonly property var sink: Pipewire.defaultAudioSink
    readonly property bool hasSound: !!(sink && sink.audio)
    readonly property bool muted: hasSound ? (sink.audio.muted || sink.audio.volume < 0.005) : false
    readonly property var battery: UPower.displayDevice
    readonly property bool hasBattery: battery && battery.isLaptopBattery && battery.isPresent

    height: 36
    width: row.implicitWidth + 26
    radius: 11
    color: hover.hovered ? Qt.rgba(1, 1, 1, 0.12) : Qt.rgba(1, 1, 1, 0.08)
    border.color: Qt.rgba(1, 1, 1, 0.10)
    border.width: 1

    PwObjectTracker {
        objects: [root.sink]
    }

    Row {
        id: row
        anchors.centerIn: parent
        spacing: 9

        Glyph {
            anchors.verticalCenter: parent.verticalCenter
            icon: Net.icon
            color: Theme.onSmoke
            size: 16
            weight: 2.4
        }
        Glyph {
            visible: root.hasSound
            anchors.verticalCenter: parent.verticalCenter
            icon: root.muted ? Icons.volumeMute : Icons.volume
            color: Theme.onSmoke
            size: 16
            weight: 2.4
        }
        Battery {
            visible: root.hasBattery
            anchors.verticalCenter: parent.verticalCenter
            level: root.hasBattery ? root.battery.percentage : 1
            charging: !UPower.onBattery
        }
        Text {
            visible: root.hasBattery
            anchors.verticalCenter: parent.verticalCenter
            text: Math.round((root.hasBattery ? root.battery.percentage : 1) * 100) + "%"
            color: Theme.onSmoke
            font.family: Theme.font
            font.pixelSize: 13
            font.weight: Font.Bold
        }
    }

    HoverHandler {
        id: hover
    }
    TapHandler {
        onTapped: ShellState.settingsOpen = !ShellState.settingsOpen
    }
}
