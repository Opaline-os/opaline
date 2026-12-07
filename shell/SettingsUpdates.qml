import QtQuick
import Quickshell

// Which version you're on, whether a newer one is waiting, and the switch for
// fetching them in the background.
SettingsPage {
    id: page
    title: "Updates"

    Rectangle {
        width: page.bodyWidth
        height: 96
        radius: 16
        color: Theme.surface(0.7)
        border.color: Theme.edge(0.9)
        Image {
            id: logo
            x: 16
            anchors.verticalCenter: parent.verticalCenter
            width: 52
            height: 52
            source: "assets/mark.svg"
            sourceSize: Qt.size(104, 104)
        }
        Column {
            anchors.left: logo.right
            anchors.leftMargin: 14
            anchors.right: parent.right
            anchors.rightMargin: 16
            anchors.verticalCenter: parent.verticalCenter
            spacing: 3
            Text {
                text: "Opaline" + (Updates.version ? " " + Updates.version : "")
                color: Theme.ink
                font.family: Theme.font
                font.pixelSize: 17
                font.weight: Font.ExtraBold
            }
            Text {
                width: parent.width
                wrapMode: Text.Wrap
                text: Updates.checking ? "Checking for updates…" : Updates.staged ? "Version " + (Updates.stagedVersion || "new") + " is downloaded and ready." : Updates.state === "current" ? "You're up to date." : Updates.state === "error" ? "The last check didn't work: " + (Updates.status.message || "no details") : !Updates.hasSource ? "This copy isn't connected to an update source yet." : "Not checked yet."
                color: Updates.state === "error" ? Theme.danger : Theme.ink2
                font.family: Theme.font
                font.pixelSize: 12
                font.weight: Font.Medium
            }
            Text {
                visible: !!Updates.status.checked
                text: "Last checked " + (Updates.status.checked ? new Date(Updates.status.checked).toLocaleString(Qt.locale(), Locale.ShortFormat) : "")
                color: Theme.ink3
                font.family: Theme.font
                font.pixelSize: 11
                font.weight: Font.Bold
            }
        }
    }

    PillButton {
        visible: Updates.staged
        width: page.bodyWidth
        text: "Restart to update"
        onClicked: Quickshell.execDetached(["systemctl", "reboot"])
    }
    PillButton {
        visible: !Updates.staged && Updates.hasSource
        width: page.bodyWidth
        primary: false
        text: "Check now"
        busy: Updates.checking
        enabled: !Updates.checking
        onClicked: Updates.check()
    }
    Text {
        visible: Updates.lastError !== ""
        width: page.bodyWidth
        wrapMode: Text.Wrap
        text: Updates.lastError
        color: Theme.danger
        font.family: Theme.font
        font.pixelSize: 12
        font.weight: Font.Bold
    }

    SettingsToggle {
        visible: Updates.hasSource
        icon: Icons.download
        label: "Download updates automatically"
        detail: "Never restarts on its own. You pick when."
        checked: Updates.autoUpdates
        onToggled: Updates.setAuto(!Updates.autoUpdates)
    }
    Text {
        width: page.bodyWidth
        wrapMode: Text.Wrap
        text: "Updates swap in the whole system at once, so a restart either gets you the new version or leaves the old one exactly as it was. If something's off after an update, pick the previous version in the menu that shows when you hold Shift while starting up."
        color: Theme.ink3
        font.family: Theme.font
        font.pixelSize: 12
        font.weight: Font.Medium
        lineHeight: 1.25
    }
}
