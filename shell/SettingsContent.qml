import QtQuick
import Quickshell
import Quickshell.Bluetooth
import Quickshell.Services.Pipewire

FocusScope {
    id: root

    signal closeRequested

    readonly property var bt: Bluetooth.defaultAdapter
    readonly property var btConnected: bt ? bt.devices.values.find(d => d.connected) || null : null
    readonly property var sink: Pipewire.defaultAudioSink
    readonly property bool hasSound: !!(sink && sink.audio)
    readonly property bool muted: hasSound ? sink.audio.muted : false

    focus: true
    // Esc backs out of a page first, then closes
    Keys.onEscapePressed: {
        if (root.page)
            ShellState.settingsPage = "";
        else
            root.closeRequested();
    }

    PwObjectTracker {
        objects: [root.sink]
    }

    // Settings is a little stack: this home page, and a page per topic that
    // slides in over it (ShellState.settingsPage names the one showing)
    readonly property string page: ShellState.settingsPage
    // the rest lives in the Settings window
    readonly property var pages: ({
            wifi: "SettingsWifi.qml",
            bluetooth: "SettingsBluetooth.qml"
        })
    function open(name) {
        ShellState.settingsPage = name;
    }

    Item {
        id: home
        width: parent.width
        height: parent.height
        x: root.page ? -width * 0.25 : 0
        opacity: root.page ? 0 : 1
        visible: opacity > 0
        Behavior on x {
            NumberAnimation {
                duration: 260
                easing.type: Easing.OutCubic
            }
        }
        Behavior on opacity {
            NumberAnimation {
                duration: 200
            }
        }

    // short laptop screens can't fit everything above the power buttons
    Flickable {
        id: scroller
        width: parent.width
        height: footer.y - 8
        contentHeight: list.implicitHeight + 28
        flickableDirection: Flickable.VerticalFlick
        boundsBehavior: Flickable.StopAtBounds
        interactive: contentHeight > height
        clip: true

    Column {
        id: list
        x: 20
        y: 20
        width: scroller.width - 40
        spacing: 12

        Item {
            width: parent.width
            height: 30
            Text {
                anchors.verticalCenter: parent.verticalCenter
                text: "Quick settings"
                color: Theme.ink
                font.family: Theme.font
                font.pixelSize: 18
                font.weight: Font.ExtraBold
            }
            // the whole Settings window
            Rectangle {
                anchors.right: parent.right
                anchors.rightMargin: 36
                width: 30
                height: 30
                radius: 10
                color: gearHover.hovered ? Theme.wash(0.08) : "transparent"
                Glyph {
                    anchors.centerIn: parent
                    icon: Icons.gear
                    color: Theme.ink2
                    size: 17
                }
                HoverHandler {
                    id: gearHover
                    cursorShape: Qt.PointingHandCursor
                }
                TapHandler {
                    onTapped: ShellState.openSettingsWindow("")
                }
            }
            Rectangle {
                anchors.right: parent.right
                width: 30
                height: 30
                radius: 10
                color: closeHover.hovered ? Theme.wash(0.08) : "transparent"
                Glyph {
                    anchors.centerIn: parent
                    icon: Icons.close
                    color: Theme.ink2
                    size: 16
                }
                HoverHandler {
                    id: closeHover
                }
                TapHandler {
                    onTapped: root.closeRequested()
                }
            }
        }

        Grid {
            columns: 2
            spacing: 10

            QuickTile {
                icon: Net.icon
                title: "Wi-Fi"
                subtitle: Net.summary
                on: Net.wifiOn
                hasMore: Net.wifi !== null
                onToggled: Net.toggleWifi()
                onMore: root.open("wifi")
            }
            QuickTile {
                icon: Icons.bluetooth
                title: "Bluetooth"
                subtitle: !root.bt ? "No adapter" : !root.bt.enabled ? "Off" : root.btConnected ? root.btConnected.name : "On"
                on: root.bt !== null && root.bt.enabled
                enabled: root.bt !== null
                hasMore: root.bt !== null
                onToggled: root.bt.enabled = !root.bt.enabled
                onMore: root.open("bluetooth")
            }
            QuickTile {
                icon: Icons.moon
                title: "Do not disturb"
                subtitle: Prefs.doNotDisturb ? "Holding notifications" : "Off"
                on: Prefs.doNotDisturb
                onToggled: Prefs.doNotDisturb = !Prefs.doNotDisturb
            }
            QuickTile {
                icon: Icons.arrange
                title: "Auto-arrange"
                subtitle: Prefs.autoArrange ? "Windows find their spot" : "Free floating"
                on: Prefs.autoArrange
                onToggled: Prefs.autoArrange = !Prefs.autoArrange
            }
        }

        SettingsLabel {
            text: "Sound and light"
        }
        SettingSlider {
            width: parent.width
            icon: root.muted ? Icons.volumeMute : Icons.volume
            value: root.hasSound ? root.sink.audio.volume : 0
            enabled: root.hasSound
            note: root.hasSound ? "" : "No sound device"
            onMoved: v => {
                root.sink.audio.muted = false;
                root.sink.audio.volume = v;
            }
            onReleased: Sounds.play("audio-volume-change")
            onIconClicked: {
                root.sink.audio.muted = !root.muted;
                Sounds.play("audio-volume-change");
            }
        }
        SettingsToggle {
            icon: Icons.note
            label: "UI sounds"
            checked: Prefs.uiSounds
            onToggled: {
                Prefs.uiSounds = !Prefs.uiSounds;
                Sounds.play("bell");
            }
        }
        SettingSlider {
            width: parent.width
            visible: Brightness.available
            icon: Icons.sun
            value: Brightness.value
            onMoved: v => Brightness.set(v)
        }

        SettingsLabel {
            text: "Accent color"
        }
        AccentPicker {
            width: parent.width
        }

        SettingsLabel {
            text: "Look"
        }
        Segmented {
            width: parent.width
            options: [
                {
                    label: "Light",
                    value: "light"
                },
                {
                    label: "Dark",
                    value: "dark"
                },
                {
                    label: "Auto",
                    value: "auto"
                }
            ]
            current: Prefs.appearance
            onPicked: value => Prefs.appearance = value
        }
        SettingsToggle {
            icon: Icons.drop
            label: "Reduce transparency"
            checked: Prefs.reduceTransparency
            onToggled: Prefs.reduceTransparency = !Prefs.reduceTransparency
        }

        SettingsLabel {
            text: "More in Settings"
        }
        SettingsLink {
            icon: Icons.bell
            label: "Notifications"
            value: Notifs.history.length ? "" : "All caught up"
            badge: Notifs.unread
            onClicked: ShellState.openSettingsWindow("notifications")
        }
        SettingsLink {
            icon: Icons.display
            label: "Displays"
            value: Prefs.nightLight !== "off" ? "Night Light on" : ""
            onClicked: ShellState.openSettingsWindow("display")
        }
        SettingsLink {
            icon: Power.hasBattery ? Icons.battery : Icons.bolt
            label: Power.hasBattery ? "Battery and power" : "Power"
            value: Power.profileName
            onClicked: ShellState.openSettingsWindow("power")
        }
        SettingsLink {
            icon: Icons.download
            label: "Updates"
            value: Updates.staged ? "Restart to finish" : ""
            badge: Updates.staged ? 1 : 0
            onClicked: ShellState.openSettingsWindow("updates")
        }
        SettingsLink {
            icon: Icons.gear
            label: "All settings"
            value: "Mouse, wallpaper, widgets, accounts…"
            onClicked: ShellState.openSettingsWindow("")
        }
    }
    }

    // lock, log out, power off
    Row {
        id: footer
        x: 20
        anchors.bottom: parent.bottom
        anchors.bottomMargin: 20
        width: parent.width - 40
        spacing: 10

        property bool armed: false

        Timer {
            id: disarm
            interval: 3000
            onTriggered: footer.armed = false
        }

        PowerButton {
            width: (footer.width - 20) / 3
            icon: Icons.lock
            label: "Lock"
            onClicked: ShellState.lock()
        }
        PowerButton {
            width: (footer.width - 20) / 3
            icon: Icons.logout
            label: "Log out"
            // let the goodbye chime start before the session goes away
            onClicked: Quickshell.execDetached(["sh", "-c", "opaline-sound desktop-logout & sleep 0.8; hyprctl dispatch 'hl.dsp.exit()'"])
        }
        PowerButton {
            width: (footer.width - 20) / 3
            icon: Icons.power
            label: footer.armed ? "Sure?" : "Power off"
            danger: footer.armed
            onClicked: {
                if (footer.armed) {
                    Quickshell.execDetached(["systemctl", "poweroff"]);
                } else {
                    footer.armed = true;
                    disarm.restart();
                }
            }
        }
    }
    }

    Loader {
        id: detail
        width: parent.width
        height: parent.height
        active: root.page !== ""
        source: root.page ? root.pages[root.page] || "" : ""
        x: root.page ? 0 : width * 0.4
        opacity: root.page ? 1 : 0
        Behavior on x {
            NumberAnimation {
                duration: 260
                easing.type: Easing.OutCubic
            }
        }
        Behavior on opacity {
            NumberAnimation {
                duration: 200
            }
        }
        Connections {
            target: detail.item
            ignoreUnknownSignals: true
            function onBack() {
                ShellState.settingsPage = "";
            }
        }
    }
}
