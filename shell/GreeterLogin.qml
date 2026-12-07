import QtQuick
import Quickshell
import Quickshell.Io

// Pick who you are, type your password, you're in.
Item {
    id: root

    readonly property var users: Accounts.users
    property string user: ""
    readonly property var account: users.find(a => a.user === user) || null

    property string typed: ""
    property string status: ""
    property bool failed: false
    property bool busy: false
    // the account list couldn't be read: fall back to typing a username
    readonly property bool askUser: users.length === 0

    property real shown: 0
    Component.onCompleted: {
        pickDefault();
        shown = 1;
    }
    Behavior on shown {
        NumberAnimation {
            duration: 520
            easing.type: Easing.OutCubic
        }
    }

    function pick(name) {
        if (busy || name === user)
            return;
        user = name;
        typed = "";
        status = "";
        failed = false;
        card.focusPassword();
    }

    function submit() {
        const who = askUser ? card.userName.trim() : user;
        if (busy || who.length === 0 || typed.length === 0)
            return;
        busy = true;
        failed = false;
        status = "";
        login.who = who;
        login.running = true;
    }

    function fail(message) {
        busy = false;
        failed = true;
        typed = "";
        status = message;
        card.shake();
        Sounds.play("dialog-error");
    }

    // greetd-login does the talking to greetd; the password goes in on stdin
    Process {
        id: login
        property string who
        property string problem
        command: ["/usr/libexec/opaline/greetd-login"]
        stdinEnabled: true
        onStarted: {
            problem = "";
            write(who + "\n" + root.typed + "\n");
            stdinEnabled = false;
        }
        stdout: SplitParser {
            onRead: line => {
                if (line.startsWith("info: "))
                    root.status = line.slice(6);
                else if (line.startsWith("error: "))
                    login.problem = line.slice(7);
            }
        }
        // qmllint disable signal-handler-parameters
        onExited: code => {
            stdinEnabled = true;
            if (code === 0) {
                remember.setText(who);
                root.status = "Welcome back";
                // greetd starts the session once the greeter is gone
                Qt.quit();
            } else if (code === 1) {
                root.fail("That's not it. Try again?");
            } else {
                root.fail("Couldn't log in: " + (problem || "the login helper exited with " + code));
            }
        }
    }

    // who logged in last gets picked first next time
    FileView {
        id: remember
        path: "/var/cache/opaline-greeter/last-user"
        // written right before the greeter quits, so it has to land first
        blockWrites: true
        onLoaded: {
            const last = text().trim();
            if (root.users.some(a => a.user === last))
                root.user = last;
        }
    }
    function pickDefault() {
        if (!users.some(a => a.user === user) && users.length)
            user = users[0].user;
    }
    onUsersChanged: pickDefault()

    BigClock {
        anchors.horizontalCenter: parent.horizontalCenter
        y: parent.height * 0.2 + (1 - root.shown) * 24
        opacity: root.shown
    }

    LoginCard {
        id: card
        anchors.horizontalCenter: parent.horizontalCenter
        y: parent.height * 0.56 - height / 2 + (1 - root.shown) * 40
        opacity: root.shown
        displayName: root.account ? root.account.name : root.user
        avatar: root.account ? root.account.icon : ""
        askUser: root.askUser
        typed: root.typed
        status: root.status
        failed: root.failed
        busy: root.busy
        onTypedEdited: text => {
            root.typed = text;
            if (root.failed) {
                root.failed = false;
                root.status = "";
            }
        }
        onSubmitted: root.submit()
        Component.onCompleted: focusPassword()
    }

    // everyone else who can log in, as little chips under the card
    Row {
        anchors.horizontalCenter: parent.horizontalCenter
        anchors.top: card.bottom
        anchors.topMargin: 22
        spacing: 10
        visible: root.users.length > 1
        opacity: root.shown

        Repeater {
            model: root.users
            delegate: Rectangle {
                id: chip
                required property var modelData
                readonly property bool current: modelData.user === root.user

                width: chipRow.implicitWidth + 22
                height: 40
                radius: 20
                color: current ? Theme.surface(0.86) : Theme.surface(chipHover.hovered ? 0.7 : 0.48)
                border.width: 1.5
                border.color: current ? Theme.alpha(Theme.accent, 0.5) : Theme.edge(0.85)
                Behavior on color {
                    ColorAnimation {
                        duration: 140
                    }
                }

                Row {
                    id: chipRow
                    anchors.centerIn: parent
                    spacing: 8
                    Avatar {
                        anchors.verticalCenter: parent.verticalCenter
                        size: 26
                        name: chip.modelData.name
                        source: chip.modelData.icon
                    }
                    Text {
                        anchors.verticalCenter: parent.verticalCenter
                        text: chip.modelData.name
                        color: Theme.ink
                        font.family: Theme.font
                        font.pixelSize: 13
                        font.weight: Font.Bold
                    }
                }
                HoverHandler {
                    id: chipHover
                    cursorShape: Qt.PointingHandCursor
                }
                TapHandler {
                    onTapped: root.pick(chip.modelData.user)
                }
            }
        }
    }

    // sleep, restart, shut down
    Row {
        anchors.right: parent.right
        anchors.bottom: parent.bottom
        anchors.margins: 28
        spacing: 12
        opacity: root.shown

        RoundButton {
            icon: Icons.sleep
            label: "Sleep"
            onClicked: Quickshell.execDetached(["systemctl", "suspend"])
        }
        RoundButton {
            icon: Icons.restart
            label: "Restart"
            onClicked: Quickshell.execDetached(["systemctl", "reboot"])
        }
        RoundButton {
            icon: Icons.power
            label: "Shut down"
            onClicked: Quickshell.execDetached(["systemctl", "poweroff"])
        }
    }

    component RoundButton: Item {
        id: button
        property var icon
        property string label
        signal clicked

        width: 48
        height: 48 + 22

        Rectangle {
            width: 48
            height: 48
            radius: 24
            color: Theme.surface(buttonHover.hovered ? 0.82 : 0.55)
            border.width: 1
            border.color: Theme.edge(0.9)
            scale: buttonTap.pressed ? 0.92 : 1
            Behavior on scale {
                SpringAnimation {
                    spring: 6
                    damping: 0.4
                }
            }
            Glyph {
                anchors.centerIn: parent
                icon: button.icon
                size: 20
                color: Theme.ink
            }
            HoverHandler {
                id: buttonHover
                cursorShape: Qt.PointingHandCursor
            }
            TapHandler {
                id: buttonTap
                onTapped: button.clicked()
            }
        }
        Text {
            anchors.horizontalCenter: parent.horizontalCenter
            anchors.bottom: parent.bottom
            text: button.label
            opacity: buttonHover.hovered ? 1 : 0
            color: Theme.ink2
            font.family: Theme.font
            font.pixelSize: 12
            font.weight: Font.Bold
            Behavior on opacity {
                NumberAnimation {
                    duration: 140
                }
            }
        }
    }
}
