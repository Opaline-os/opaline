import QtQuick
import Quickshell.Services.UPower

// Power modes, the battery, and when the screen locks and the computer sleeps.
SettingsPage {
    id: page
    title: Power.hasBattery ? "Battery and power" : "Power"

    // the battery, big
    Rectangle {
        visible: Power.hasBattery
        width: page.bodyWidth
        height: 84
        radius: 16
        color: Theme.surface(0.7)
        border.color: Theme.edge(0.9)

        Text {
            id: bigPercent
            x: 16
            anchors.verticalCenter: parent.verticalCenter
            text: Power.percent + "%"
            color: Theme.ink
            font.family: Theme.font
            font.pixelSize: 32
            font.weight: Font.ExtraBold
            font.letterSpacing: -1
        }
        Column {
            anchors.left: bigPercent.right
            anchors.leftMargin: 14
            anchors.right: parent.right
            anchors.rightMargin: 16
            anchors.verticalCenter: parent.verticalCenter
            spacing: 6
            Text {
                text: Power.charging ? (Power.estimate || "Plugged in") : (Power.estimate || "On battery")
                color: Theme.ink
                font.family: Theme.font
                font.pixelSize: 13
                font.weight: Font.Bold
            }
            Rectangle {
                width: parent.width
                height: 8
                radius: 4
                color: Theme.wash(0.1)
                Rectangle {
                    width: parent.width * Power.level
                    height: parent.height
                    radius: 4
                    color: !Power.charging && Power.percent <= 15 ? Theme.danger : Power.charging ? "#1fb37f" : Theme.accent
                }
            }
            Text {
                visible: Power.battery && Power.battery.healthSupported
                text: "Battery health " + Math.round(Power.battery ? Power.battery.healthPercentage : 100) + "%"
                color: Theme.ink3
                font.family: Theme.font
                font.pixelSize: 11
                font.weight: Font.Bold
            }
        }
    }

    SettingsLabel {
        text: "Power mode"
    }
    Segmented {
        width: page.bodyWidth
        options: [
            {
                label: "Battery saver",
                value: PowerProfile.PowerSaver
            },
            {
                label: "Balanced",
                value: PowerProfile.Balanced
            }
        ].concat(PowerProfiles.hasPerformanceProfile ? [
                {
                    label: "Performance",
                    value: PowerProfile.Performance
                }
            ] : [])
        current: Power.profile
        onPicked: value => Power.setProfile(value)
    }
    Text {
        width: page.bodyWidth
        wrapMode: Text.Wrap
        text: Power.profile === PowerProfile.PowerSaver ? "Slows things down a touch so the battery lasts longer." : Power.profile === PowerProfile.Performance ? "Everything at full speed. Fans may join in." : "Fast when you need it, quiet when you don't."
        color: Theme.ink2
        font.family: Theme.font
        font.pixelSize: 12
        font.weight: Font.Medium
    }
    SettingsToggle {
        visible: Power.hasBattery
        icon: Icons.leaf
        label: "Battery saver when low"
        detail: Prefs.batterySaverAt > 0 ? "Turns on by itself at " + Prefs.batterySaverAt + "%" : "Off"
        checked: Prefs.batterySaverAt > 0
        onToggled: Prefs.batterySaverAt = Prefs.batterySaverAt > 0 ? 0 : 20
    }

    SettingsLabel {
        text: "When you step away"
    }
    Text {
        text: "Lock the screen after"
        color: Theme.ink
        font.family: Theme.font
        font.pixelSize: 13
        font.weight: Font.Bold
    }
    Segmented {
        width: page.bodyWidth
        options: [[2, "2 min"], [5, "5 min"], [10, "10 min"], [30, "30 min"], [0, "Never"]].map(o => ({
                    value: o[0],
                    label: o[1]
                }))
        current: Prefs.lockAfter
        onPicked: value => Prefs.lockAfter = value
    }
    Text {
        text: "Go to sleep after"
        color: Theme.ink
        font.family: Theme.font
        font.pixelSize: 13
        font.weight: Font.Bold
    }
    Segmented {
        width: page.bodyWidth
        options: [[10, "10 min"], [20, "20 min"], [45, "45 min"], [120, "2 h"], [0, "Never"]].map(o => ({
                    value: o[0],
                    label: o[1]
                }))
        current: Prefs.sleepAfter
        onPicked: value => Prefs.sleepAfter = value
    }
    Text {
        width: page.bodyWidth
        wrapMode: Text.Wrap
        text: "Playing a video or music keeps it awake either way."
        color: Theme.ink3
        font.family: Theme.font
        font.pixelSize: 12
        font.weight: Font.Medium
    }
}
