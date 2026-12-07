import QtQuick
import Quickshell.Bluetooth

// Your paired gear up top, things nearby you could pair underneath. The
// adapter scans for as long as this page is open.
SettingsPage {
    id: page
    title: "Bluetooth"

    readonly property var adapter: Bluetooth.defaultAdapter
    readonly property var all: adapter ? adapter.devices.values : []
    readonly property var mine: all.filter(d => d.paired || d.bonded)
    // nameless devices are mostly beacons and TVs nobody wants to pair with
    readonly property var nearby: all.filter(d => !d.paired && !d.bonded && d.name && d.name !== d.address.replace(/:/g, "-"))
    property string problem: ""

    Component.onCompleted: if (adapter && adapter.enabled) adapter.discovering = true
    Component.onDestruction: if (adapter) adapter.discovering = false
    Connections {
        target: page.adapter
        function onEnabledChanged() {
            if (page.adapter.enabled)
                page.adapter.discovering = true;
        }
    }

    SettingsToggle {
        icon: Icons.bluetooth
        label: "Bluetooth"
        detail: !page.adapter ? "No Bluetooth on this computer" : page.adapter.enabled ? "Visible as \"" + page.adapter.name + "\"" : "Off"
        checked: page.adapter !== null && page.adapter.enabled
        enabled: page.adapter !== null
        onToggled: page.adapter.enabled = !page.adapter.enabled
    }

    Text {
        visible: page.problem !== ""
        width: page.bodyWidth
        wrapMode: Text.Wrap
        text: page.problem
        color: Theme.danger
        font.family: Theme.font
        font.pixelSize: 12
        font.weight: Font.DemiBold
    }

    SettingsLabel {
        visible: page.mine.length > 0 && page.adapter.enabled
        text: "My devices"
    }
    Repeater {
        model: page.adapter && page.adapter.enabled ? page.mine : []
        delegate: DeviceRow {}
    }

    SettingsLabel {
        visible: page.adapter !== null && page.adapter.enabled
        text: "Nearby"
    }
    Repeater {
        model: page.adapter && page.adapter.enabled ? page.nearby : []
        delegate: DeviceRow {}
    }
    Row {
        visible: page.adapter !== null && page.adapter.enabled && page.nearby.length === 0
        spacing: 10
        Spinner {
            anchors.verticalCenter: parent.verticalCenter
            running: parent.visible
            color: Theme.accent
        }
        Text {
            anchors.verticalCenter: parent.verticalCenter
            text: "Looking around. Put your device in pairing mode."
            color: Theme.ink2
            font.family: Theme.font
            font.pixelSize: 12
            font.weight: Font.DemiBold
        }
    }

    component DeviceRow: Rectangle {
        id: row
        required property var modelData
        readonly property bool busy: modelData.pairing || modelData.state === BluetoothDeviceState.Connecting || modelData.state === BluetoothDeviceState.Disconnecting
        readonly property bool known: modelData.paired || modelData.bonded

        width: page.bodyWidth
        height: 52
        radius: 14
        color: Theme.surface(rowHover.hovered ? 0.85 : 0.7)
        border.width: modelData.connected ? 1.5 : 1
        border.color: modelData.connected ? Theme.alpha(Theme.accent, 0.5) : Theme.edge(0.9)

        Glyph {
            x: 14
            anchors.verticalCenter: parent.verticalCenter
            icon: Icons.bluetooth
            size: 18
            color: row.modelData.connected ? Theme.accent : Theme.ink2
        }
        Column {
            x: 44
            width: parent.width - 44 - 110
            anchors.verticalCenter: parent.verticalCenter
            Text {
                width: parent.width
                elide: Text.ElideRight
                text: row.modelData.name
                color: Theme.ink
                font.family: Theme.font
                font.pixelSize: 13
                font.weight: Font.Bold
            }
            Text {
                width: parent.width
                elide: Text.ElideRight
                text: row.busy ? (row.modelData.pairing ? "Pairing…" : "Connecting…") : row.modelData.connected ? "Connected" + (row.modelData.batteryAvailable ? " · " + Math.round(row.modelData.battery * 100) + "%" : "") : row.known ? "Not connected" : "Tap to pair"
                color: row.modelData.connected ? Theme.accent : Theme.ink2
                font.family: Theme.font
                font.pixelSize: 11
                font.weight: Font.DemiBold
            }
        }
        Row {
            anchors.right: parent.right
            anchors.rightMargin: 10
            anchors.verticalCenter: parent.verticalCenter
            spacing: 4
            Spinner {
                visible: row.busy
                running: visible
                anchors.verticalCenter: parent.verticalCenter
                color: Theme.accent
            }
            SmallButton {
                visible: row.known && !row.busy
                text: row.modelData.connected ? "Disconnect" : "Connect"
                onClicked: {
                    page.problem = "";
                    if (row.modelData.connected)
                        row.modelData.disconnect();
                    else
                        row.modelData.connect();
                }
            }
            SmallButton {
                visible: row.known && !row.busy && !row.modelData.connected
                icon: Icons.trash
                onClicked: row.modelData.forget()
            }
        }
        HoverHandler {
            id: rowHover
            cursorShape: row.known ? Qt.ArrowCursor : Qt.PointingHandCursor
        }
        TapHandler {
            enabled: !row.known && !row.busy
            onTapped: {
                page.problem = "";
                row.modelData.trusted = true;
                row.modelData.pair();
            }
        }
        Connections {
            target: row.modelData
            // once paired, connect straight away like every other OS does
            function onPairedChanged() {
                if (row.modelData.paired && !row.modelData.connected)
                    row.modelData.connect();
            }
        }
    }
}
