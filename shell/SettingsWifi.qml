import QtQuick

SettingsPage {
    id: page
    title: "Wi-Fi"
    scrolls: false

    SettingsToggle {
        id: power
        icon: Icons.wifi
        label: "Wi-Fi"
        detail: Net.wired ? "You're on a cable too" : Net.summary
        checked: Net.wifiOn
        onToggled: Net.toggleWifi()
    }
    WifiPicker {
        width: page.bodyWidth
        height: parent.height - power.height - 12
        visible: Net.wifiOn
    }
}
