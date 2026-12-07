import QtQuick
import Quickshell

// Everything that came in this session, newest first.
SettingsPage {
    id: page
    title: "Notifications"

    Component.onCompleted: Notifs.markRead()
    // keep "5 min ago" honest while the page is open
    property int tick: 0
    Timer {
        running: true
        repeat: true
        interval: 30000
        onTriggered: page.tick++
    }

    SettingsToggle {
        icon: Icons.moon
        label: "Do not disturb"
        detail: Prefs.doNotDisturb ? "New ones wait here quietly" : "Pop-ups and sounds are on"
        checked: Prefs.doNotDisturb
        onToggled: Prefs.doNotDisturb = !Prefs.doNotDisturb
    }

    Item {
        width: page.bodyWidth
        height: 30
        visible: Notifs.history.length > 0
        SettingsLabel {
            anchors.verticalCenter: parent.verticalCenter
            text: Notifs.history.length === 1 ? "1 notification" : Notifs.history.length + " notifications"
        }
        SmallButton {
            anchors.right: parent.right
            anchors.verticalCenter: parent.verticalCenter
            text: "Clear all"
            onClicked: Notifs.clear()
        }
    }

    Repeater {
        model: Notifs.history
        delegate: Rectangle {
            id: card
            required property var modelData
            readonly property string glyph: {
                const at = modelData.icon.indexOf("opaline:");
                return at < 0 ? "" : modelData.icon.slice(at + 8);
            }
            width: page.bodyWidth
            height: Math.max(60, words.implicitHeight + 24)
            radius: 14
            color: Theme.surface(0.7)
            border.color: Theme.edge(0.9)

            Item {
                id: iconBox
                x: 12
                y: 12
                width: 28
                height: 28
                Image {
                    id: picture
                    anchors.fill: parent
                    visible: card.glyph === "" && status === Image.Ready
                    source: card.glyph === "" ? (card.modelData.icon.startsWith("/") || card.modelData.icon.includes("://") ? card.modelData.icon : Quickshell.iconPath(card.modelData.icon, true)) : ""
                    sourceSize: Qt.size(56, 56)
                    fillMode: Image.PreserveAspectFit
                    asynchronous: true
                }
                Glyph {
                    anchors.centerIn: parent
                    visible: !picture.visible
                    icon: Icons[card.glyph] || Icons.bell
                    size: 18
                    color: Theme.accent
                }
            }
            Column {
                id: words
                x: 50
                y: 12
                width: parent.width - 50 - 44
                spacing: 2
                Text {
                    width: parent.width
                    elide: Text.ElideRight
                    text: (card.modelData.app ? card.modelData.app + " · " : "") + Notifs.when(card.modelData.time, page.tick)
                    color: Theme.ink3
                    font.family: Theme.font
                    font.pixelSize: 11
                    font.weight: Font.Bold
                }
                Text {
                    width: parent.width
                    visible: text !== ""
                    wrapMode: Text.Wrap
                    maximumLineCount: 2
                    elide: Text.ElideRight
                    text: card.modelData.summary
                    color: Theme.ink
                    font.family: Theme.font
                    font.pixelSize: 13
                    font.weight: Font.Bold
                }
                Text {
                    width: parent.width
                    visible: text !== ""
                    wrapMode: Text.Wrap
                    maximumLineCount: 3
                    elide: Text.ElideRight
                    text: card.modelData.body
                    color: Theme.ink2
                    font.family: Theme.font
                    font.pixelSize: 12
                    font.weight: Font.Medium
                }
            }
            SmallButton {
                x: parent.width - width - 8
                y: 8
                icon: Icons.close
                onClicked: Notifs.remove(card.modelData.key)
            }
        }
    }

    Column {
        visible: Notifs.history.length === 0
        width: page.bodyWidth
        topPadding: 30
        spacing: 6
        Glyph {
            anchors.horizontalCenter: parent.horizontalCenter
            icon: Icons.bell
            size: 30
            color: Theme.ink3
        }
        Text {
            anchors.horizontalCenter: parent.horizontalCenter
            text: "All caught up."
            color: Theme.ink
            font.family: Theme.font
            font.pixelSize: 14
            font.weight: Font.ExtraBold
        }
        Text {
            anchors.horizontalCenter: parent.horizontalCenter
            text: "Nothing's come in since you logged in."
            color: Theme.ink2
            font.family: Theme.font
            font.pixelSize: 12
            font.weight: Font.Medium
        }
    }
}
