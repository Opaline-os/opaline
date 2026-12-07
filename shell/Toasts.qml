import QtQuick
import Quickshell
import Quickshell.Wayland
import Quickshell.Services.Notifications

// The notification server, and the stack of cards in the top-right corner.
Scope {
    id: root

    // Apps can ask for a specific sound, or none, through the standard hints.
    function chime(n) {
        const hints = n.hints || {};
        if (hints["suppress-sound"] || hints["sound-file"])
            return;
        if (hints["sound-name"])
            Sounds.play(hints["sound-name"]);
        else if (n.urgency !== NotificationUrgency.Low)
            Sounds.play("message-new-instant");
    }

    NotificationServer {
        id: server
        keepOnReload: false
        actionsSupported: true
        bodySupported: true
        bodyMarkupSupported: true
        imageSupported: true
        persistenceSupported: true

        onNotification: n => {
            Notifs.add(n);
            const quiet = Prefs.doNotDisturb && n.urgency !== NotificationUrgency.Critical;
            n.tracked = !quiet;
            if (!quiet)
                root.chime(n);
        }
    }

    PanelWindow {
        id: win

        readonly property real padX: 110
        readonly property real padBottom: 140

        anchors {
            top: true
            right: true
        }
        exclusionMode: ExclusionMode.Ignore
        implicitWidth: 372 + 24 + padX
        implicitHeight: 70 + Math.max(stack.implicitHeight, 1) + padBottom
        visible: server.trackedNotifications.values.length > 0
        color: "transparent"
        WlrLayershell.layer: WlrLayer.Overlay
        WlrLayershell.namespace: "opaline-toasts"
        mask: Region {
            item: stack
        }

        Column {
            id: stack
            x: win.padX
            y: 70
            width: 372
            spacing: 12

            Repeater {
                model: server.trackedNotifications
                delegate: Toast {
                    required property var modelData
                    notification: modelData
                }
            }
        }
    }
}
