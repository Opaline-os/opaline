import QtQuick
import Quickshell

// One pinned app. A dot underneath means it's running; a wide dot in the
// accent color means it's the one you're using.
Item {
    id: root

    required property string appId
    readonly property var entry: Apps.entryFor(appId)
    readonly property var running: Apps.appFor(appId)
    readonly property bool on: running !== null && running.active
    readonly property string label: Apps.nameFor(appId, entry)

    width: 44
    height: 44

    Rectangle {
        anchors.fill: parent
        radius: 12
        color: root.on ? Qt.rgba(1, 1, 1, 0.10) : hover.hovered ? Qt.rgba(1, 1, 1, 0.06) : "transparent"
        Behavior on color {
            ColorAnimation {
                duration: 140
            }
        }
    }

    Image {
        anchors.centerIn: parent
        width: 32
        height: 32
        sourceSize: Qt.size(64, 64)
        source: root.appId === "opaline-settings" ? Apps.iconFor("opaline-settings") : Apps.iconFor(root.entry ? root.entry.icon : root.appId)
        scale: tap.pressed ? 0.86 : hover.hovered ? 1.08 : 1
        Behavior on scale {
            SpringAnimation {
                spring: 5
                damping: 0.3
            }
        }
    }

    Rectangle {
        visible: root.running !== null
        anchors.horizontalCenter: parent.horizontalCenter
        anchors.bottom: parent.bottom
        anchors.bottomMargin: 2
        height: 4
        radius: 2
        width: root.on ? 12 : 4
        // a hollow dot for an app that's only minimized
        color: root.on ? Theme.accentOnDark : root.running !== null && root.running.minimized ? "transparent" : Qt.rgba(1, 1, 1, 0.55)
        border.width: root.running !== null && root.running.minimized && !root.on ? 1 : 0
        border.color: Qt.rgba(1, 1, 1, 0.6)
        Behavior on width {
            SpringAnimation {
                spring: 5
                damping: 0.35
            }
        }
    }

    // name tag that floats above on hover
    Rectangle {
        id: tag
        anchors.horizontalCenter: parent.horizontalCenter
        y: hover.hovered ? -40 : -34
        opacity: hover.hovered ? 1 : 0
        width: tagText.implicitWidth + 20
        height: 26
        radius: 9
        color: Qt.rgba(28 / 255, 34 / 255, 44 / 255, 0.92)
        border.color: Qt.rgba(1, 1, 1, 0.1)
        Behavior on opacity {
            NumberAnimation {
                duration: 140
            }
        }
        Behavior on y {
            NumberAnimation {
                duration: 180
                easing.type: Easing.OutCubic
            }
        }
        Text {
            id: tagText
            anchors.centerIn: parent
            text: root.label
            color: Theme.onSmoke
            font.family: Theme.font
            font.pixelSize: 12
            font.weight: Font.Bold
        }
    }

    HoverHandler {
        id: hover
    }
    TapHandler {
        id: tap
        onTapped: Apps.launch(root.appId)
    }
}
