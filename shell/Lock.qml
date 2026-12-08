import QtQuick
import Quickshell
import Quickshell.Wayland
import Quickshell.Services.Pam

// The lock screen. Uses the session-lock protocol, so if the shell ever
// crashes while locked the compositor keeps the screen covered.
Scope {
    id: root

    readonly property string user: Quickshell.env("USER") || ""
    readonly property var account: Accounts.users.find(a => a.user === user) || null
    readonly property string displayName: account ? account.name : (user.length ? user.charAt(0).toUpperCase() + user.slice(1) : "You")
    readonly property string avatar: account ? account.icon : ""

    // shared by every screen, so typing on one monitor shows on all of them
    property string typed: ""
    property string status: ""
    property bool failed: false
    property int shakes: 0

    function submit() {
        if (pam.active || typed.length === 0)
            return;
        status = "Checking…";
        failed = false;
        if (!pam.start()) {
            status = "Couldn't reach the login system. Try again in a sec.";
            failed = true;
        }
    }

    function reset() {
        typed = "";
        status = "";
        failed = false;
    }

    PamContext {
        id: pam
        config: "opaline-lock"

        onPamMessage: {
            if (responseRequired)
                respond(root.typed);
            else if (message.length)
                root.status = message;
        }
        onCompleted: result => {
            if (result === PamResult.Success) {
                Sounds.play("desktop-screen-unlock");
                root.reset();
                ShellState.locked = false;
                return;
            }
            root.typed = "";
            root.failed = true;
            root.shakes++;
            Sounds.play("dialog-error");
            root.status = result === PamResult.MaxTries ? "Too many tries. Give it a minute." : "That's not it. Try again?";
        }
        onError: error => {
            root.typed = "";
            root.failed = true;
            root.status = "Something went wrong checking that (" + PamError.toString(error) + ").";
        }
    }

    WlSessionLock {
        id: lock
        locked: ShellState.locked
        onLockedChanged: {
            if (locked) {
                root.reset();
                Sounds.play("desktop-screen-lock");
            }
        }

        WlSessionLockSurface {
            id: surface
            color: "#eef2f6"

            Item {
                id: scene
                anchors.fill: parent

                Backdrop {
                    anchors.fill: parent
                }

                BigClock {
                    anchors.horizontalCenter: parent.horizontalCenter
                    y: parent.height * 0.2 + (1 - scene.shown) * 24
                    opacity: scene.shown
                    hello: Clock.hello(root.displayName.split(" ")[0])
                }

                property real shown: 0
                Component.onCompleted: shown = 1
                Behavior on shown {
                    NumberAnimation {
                        duration: 520
                        easing.type: Easing.OutCubic
                    }
                }

                LoginCard {
                    id: card
                    anchors.horizontalCenter: parent.horizontalCenter
                    y: parent.height * 0.56 - height / 2 + (1 - scene.shown) * 40
                    opacity: scene.shown
                    displayName: root.displayName
                    avatar: root.avatar
                    typed: root.typed
                    status: root.status
                    failed: root.failed
                    busy: pam.active
                    onTypedEdited: text => {
                        root.typed = text;
                        if (root.failed) {
                            root.failed = false;
                            root.status = "";
                        }
                    }
                    onSubmitted: root.submit()
                    Component.onCompleted: focusPassword()

                    Connections {
                        target: root
                        function onShakesChanged() {
                            card.shake();
                        }
                    }
                }
            }
        }
    }
}
