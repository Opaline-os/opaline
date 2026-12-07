import QtQuick
import Quickshell
import Quickshell.Widgets
import Quickshell.Services.Notifications

// One notification card. Hover to keep it around; it leaves on its own
// after a few seconds otherwise.
Item {
    id: root

    required property var notification
    readonly property var actions: notification.actions.filter(a => a.identifier !== "default")
    readonly property var defaultAction: notification.actions.find(a => a.identifier === "default") || null
    // our own notices ask for a glyph by name, e.g. `notify-send -i opaline:wifi`.
    // Depending on the sender that lands in appIcon or in the image hint
    // (where Quickshell may have wrapped it in an image:// url).
    readonly property string glyphName: glyphIn(notification.appIcon) || glyphIn(notification.image)
    function glyphIn(source) {
        const at = (source || "").indexOf("opaline:");
        return at < 0 ? "" : source.slice(at + "opaline:".length);
    }
    readonly property bool sticky: notification.urgency === NotificationUrgency.Critical || notification.resident
    readonly property int lifetime: notification.expireTimeout > 0 ? notification.expireTimeout : 6000

    width: 372
    height: card.height

    // slide in from the right with a little spring
    property real enter: 0
    Component.onCompleted: enter = 1
    Behavior on enter {
        SpringAnimation {
            spring: 3.2
            damping: 0.28
            epsilon: 0.002
        }
    }

    Glass {
        id: card
        width: parent.width
        height: body.implicitHeight + 15 + 14
        radius: 18
        x: (1 - root.enter) * 60
        opacity: Math.min(1, root.enter * 1.4)

        Row {
            id: body
            x: 16
            y: 15
            width: parent.width - 32
            spacing: 13

            Item {
                width: 32
                height: 32

                // picture first, then the app's icon, then a bell; anything
                // that fails to load falls through to the next one
                ClippingRectangle {
                    id: picture
                    readonly property bool usable: root.glyphName === "" && root.notification.image !== "" && pictureImage.status === Image.Ready
                    visible: usable
                    anchors.fill: parent
                    radius: 9
                    color: "transparent"
                    Image {
                        id: pictureImage
                        anchors.fill: parent
                        source: root.glyphName === "" ? root.notification.image : ""
                        sourceSize: Qt.size(64, 64)
                        fillMode: Image.PreserveAspectCrop
                        asynchronous: true
                    }
                }
                Image {
                    id: appIcon
                    readonly property bool usable: !picture.usable && root.glyphName === "" && root.notification.appIcon !== "" && status === Image.Ready
                    visible: usable
                    anchors.fill: parent
                    source: root.glyphName === "" && root.notification.appIcon !== "" ? Apps.iconFor(root.notification.appIcon) : ""
                    sourceSize: Qt.size(64, 64)
                    asynchronous: true
                }
                Glyph {
                    visible: !picture.usable && !appIcon.usable
                    anchors.centerIn: parent
                    icon: Icons[root.glyphName] || Icons.bell
                    color: Theme.accent
                    size: 28
                    weight: 2.4
                }
            }

            Column {
                width: parent.width - 32 - 13
                spacing: 3

                Text {
                    width: parent.width
                    text: root.notification.summary
                    elide: Text.ElideRight
                    color: Theme.ink
                    font.family: Theme.font
                    font.pixelSize: 14
                    font.weight: Font.ExtraBold
                }
                Text {
                    width: parent.width
                    visible: text !== ""
                    text: root.notification.body
                    textFormat: Text.StyledText
                    wrapMode: Text.Wrap
                    maximumLineCount: 4
                    elide: Text.ElideRight
                    lineHeight: 1.45
                    color: Theme.ink2
                    font.family: Theme.font
                    font.pixelSize: 13
                    font.weight: Font.Medium
                }

                Item {
                    width: parent.width
                    height: 28 + 7
                    Text {
                        anchors.left: parent.left
                        anchors.bottom: parent.bottom
                        anchors.bottomMargin: 7
                        text: root.notification.appName
                        color: Theme.ink3
                        font.family: Theme.font
                        font.pixelSize: 12
                        font.weight: Font.DemiBold
                    }
                    Row {
                        anchors.right: parent.right
                        anchors.bottom: parent.bottom
                        spacing: 6
                        Repeater {
                            model: root.actions
                            delegate: ToastButton {
                                required property var modelData
                                text: modelData.text
                                onClicked: modelData.invoke()
                            }
                        }
                        ToastButton {
                            text: "Got it"
                            primary: true
                            onClicked: root.notification.dismiss()
                        }
                    }
                }
            }
        }

        HoverHandler {
            id: hover
        }
        TapHandler {
            enabled: root.defaultAction !== null
            onTapped: root.defaultAction.invoke()
        }
    }

    Timer {
        running: !root.sticky && !hover.hovered
        interval: root.lifetime
        onTriggered: root.notification.expire()
    }
}
