import QtQuick
import Quickshell
import Quickshell.Io

// First-time setup. Six short steps, then it makes your account. Normally it
// runs in the opaline-setup account's session (OPALINE_SETUP_SESSION=1) and
// ends by handing over to the login screen, which has the new account picked;
// inside the login screen itself it logs you straight in instead.
Item {
    id: root

    // --- answers -----------------------------------------------------------
    property string fullName: ""
    property string userName: ""
    property bool userNameTouched: false
    property string password: ""
    property string password2: ""
    property string avatar: "/usr/share/opaline/avatars/" + ["wave", "sun", "leaf", "moon", "drop", "star"][Math.floor(Math.random() * 6)] + ".png"
    property string hostName: ""
    property bool hostNameTouched: false
    property string timeZone: ""
    property string chassis: "computer"

    // --- flow --------------------------------------------------------------
    readonly property bool hasWifi: Net.wifi !== null
    readonly property var steps: hasWifi ? ["welcome", "wifi", "you", "computer", "look", "done"] : ["welcome", "you", "computer", "look", "done"]
    property int step: 0
    readonly property string page: steps[Math.min(step, steps.length - 1)]
    property string problem: ""
    property bool working: false
    property bool finished: false
    readonly property bool setupSession: Quickshell.env("OPALINE_SETUP_SESSION") === "1"

    function suggestUser(name) {
        const first = name.trim().split(/\s+/)[0] || "";
        const plain = first.normalize("NFD").replace(/[̀-ͯ]/g, "").toLowerCase().replace(/[^a-z0-9_-]/g, "");
        return plain.length && /^[a-z_]/.test(plain) ? plain.slice(0, 32) : "";
    }
    onFullNameChanged: {
        if (!userNameTouched)
            userName = suggestUser(fullName);
        if (!hostNameTouched)
            hostName = (suggestUser(fullName) || "my") + "-" + chassis;
    }

    readonly property string youProblem: {
        if (fullName.trim().length === 0)
            return "What should we call you?";
        if (!/^[a-z_][a-z0-9_-]{0,31}$/.test(userName))
            return "Usernames are lowercase letters, numbers, - and _.";
        if (["root", "greetd", "opaline-setup", "admin", "daemon", "nobody", "bin"].includes(userName))
            return "That username is taken by the system. Try another?";
        if (password.length === 0)
            return "Pick a password.";
        if (/[\n\r]/.test(password))
            return "Passwords can't contain line breaks.";
        if (password !== password2)
            return "The two passwords don't match yet.";
        return "";
    }
    readonly property string computerProblem: {
        if (!/^[a-zA-Z0-9]([a-zA-Z0-9-]{0,61}[a-zA-Z0-9])?$/.test(hostName))
            return "Computer names are letters, numbers and dashes.";
        if (timeZone.length === 0)
            return "Pick your time zone.";
        return "";
    }
    readonly property bool canContinue: page === "you" ? youProblem === "" : page === "computer" ? computerProblem === "" : true

    function next() {
        if (!canContinue)
            return;
        problem = "";
        if (page === "look") {
            finish();
            return;
        }
        step = Math.min(step + 1, steps.length - 1);
    }
    function back() {
        problem = "";
        step = Math.max(0, step - 1);
    }

    // --- finishing: make the account, then log in with it -------------------
    function finish() {
        working = true;
        problem = "";
        step = steps.indexOf("done");
        maker.running = true;
    }

    Process {
        id: maker
        // Setup runs as opaline-setup (or greetd), whose shell is nologin, and
        // pkexec refuses outright when $SHELL isn't in /etc/shells. It isn't needed.
        // If polkit ever says no, pkexec would otherwise sit waiting for a
        // password on the console, which nobody can see: fail instead.
        command: ["env", "-u", "SHELL", "pkexec", "--disable-internal-agent", "/usr/libexec/opaline/setup-finish"]
        stdinEnabled: true
        onStarted: {
            write(JSON.stringify({
                user: root.userName,
                name: root.fullName.trim(),
                password: root.password,
                hostname: root.hostName,
                timezone: root.timeZone,
                accent: Prefs.accent,
                autoArrange: Prefs.autoArrange,
                avatar: root.avatar
            }));
            stdinEnabled = false;
        }
        stderr: StdioCollector {
            id: makerErrors
        }
        // the linter has no type info for QProcess::ExitStatus; the handler is fine
        // qmllint disable signal-handler-parameters
        onExited: code => {
            stdinEnabled = true;
            if (code === 0 && root.setupSession) {
                // greetd only lets the login screen log people in, so say so
                // and hand over to it
                root.working = false;
                root.finished = true;
                handOver.start();
            } else if (code === 0) {
                login.running = true;
            } else {
                root.working = false;
                root.step = root.steps.indexOf("you");
                const why = makerErrors.text.trim().split("\n").pop().replace(/^setup-finish: /, "");
                root.problem = "Couldn't create your account: " + (why || "pkexec exited with " + code);
            }
        }
    }

    Timer {
        id: handOver
        interval: 2200
        onTriggered: Qt.quit()
    }

    // log straight in with the new account. If that trips up, hand over to the
    // normal login screen (the account exists now, so refreshing the list
    // swaps setup out for it)
    Process {
        id: login
        command: ["/usr/libexec/opaline/greetd-login"]
        stdinEnabled: true
        onStarted: {
            write(root.userName + "\n" + root.password + "\n");
            stdinEnabled = false;
        }
        // qmllint disable signal-handler-parameters
        onExited: code => {
            stdinEnabled = true;
            if (code === 0) {
                remember.setText(root.userName);
                Qt.quit();
            } else {
                root.working = false;
                Accounts.refresh();
            }
        }
    }
    FileView {
        id: remember
        path: "/var/cache/opaline-greeter/last-user"
        blockWrites: true
    }

    // what kind of computer this is, for the suggested name
    Process {
        running: true
        command: ["hostnamectl", "chassis"]
        stdout: StdioCollector {
            onStreamFinished: {
                const kind = text.trim();
                if (["laptop", "desktop", "tablet", "convertible", "server"].includes(kind))
                    root.chassis = kind;
                if (!root.hostNameTouched)
                    root.hostName = (root.suggestUser(root.fullName) || "my") + "-" + root.chassis;
            }
        }
    }

    // --- the card --------------------------------------------------------------
    property real shown: 0
    Component.onCompleted: shown = 1
    Behavior on shown {
        NumberAnimation {
            duration: 600
            easing.type: Easing.OutCubic
        }
    }

    Item {
        id: holder
        width: 620
        height: 600
        anchors.centerIn: parent
        anchors.verticalCenterOffset: (1 - root.shown) * 40
        opacity: root.shown

        Glass {
            anchors.fill: parent
            radius: 30
        }

        // step dots
        Row {
            anchors.horizontalCenter: parent.horizontalCenter
            y: 24
            spacing: 7
            visible: root.page !== "welcome"
            Repeater {
                model: root.steps.length
                delegate: Rectangle {
                    required property int index
                    width: index === root.step ? 22 : 7
                    height: 7
                    radius: 3.5
                    color: index <= root.step ? Theme.accent : Theme.alpha(Theme.ink, 0.15)
                    Behavior on width {
                        SpringAnimation {
                            spring: 5
                            damping: 0.4
                        }
                    }
                }
            }
        }

        // pages slide sideways as you go
        Item {
            id: stage
            x: 44
            y: 60
            width: parent.width - 88
            height: parent.height - 60 - 84
            clip: true

            Repeater {
                model: root.steps
                delegate: Loader {
                    id: slot
                    required property string modelData
                    required property int index
                    width: stage.width
                    height: stage.height
                    x: (index - root.step) * (stage.width + 60)
                    opacity: index === root.step ? 1 : 0
                    active: Math.abs(index - root.step) <= 1
                    Behavior on x {
                        SpringAnimation {
                            spring: 3.2
                            damping: 0.34
                        }
                    }
                    Behavior on opacity {
                        NumberAnimation {
                            duration: 220
                        }
                    }
                    sourceComponent: ({
                            welcome: welcomePage,
                            wifi: wifiPage,
                            you: youPage,
                            computer: computerPage,
                            look: lookPage,
                            done: donePage
                        })[modelData]
                }
            }
        }

        // footer: what's wrong (if anything), back, continue
        Item {
            x: 44
            width: parent.width - 88
            height: 44
            anchors.bottom: parent.bottom
            anchors.bottomMargin: 28
            visible: root.page !== "welcome" && root.page !== "done"

            PillButton {
                anchors.left: parent.left
                primary: false
                text: "Back"
                implicitWidth: 100
                onClicked: root.back()
            }
            Text {
                anchors.centerIn: parent
                width: parent.width - 260
                horizontalAlignment: Text.AlignHCenter
                wrapMode: Text.Wrap
                maximumLineCount: 2
                text: root.problem || (root.page === "you" && root.fullName.length ? root.youProblem : root.page === "computer" ? root.computerProblem : "")
                color: root.problem ? Theme.danger : Theme.ink3
                font.family: Theme.font
                font.pixelSize: 12
                font.weight: Font.DemiBold
            }
            PillButton {
                anchors.right: parent.right
                text: root.page === "wifi" && !Net.online ? "Skip for now" : root.page === "look" ? "Finish" : "Continue"
                primary: !(root.page === "wifi" && !Net.online)
                enabled: root.canContinue
                onClicked: root.next()
            }
        }
    }

    // --- pages -----------------------------------------------------------------

    component Heading: Column {
        id: heading
        property string title
        property string subtitle
        width: parent ? parent.width : 0
        spacing: 6
        Text {
            text: heading.title
            color: Theme.ink
            font.family: Theme.font
            font.pixelSize: 28
            font.weight: Font.ExtraBold
            font.letterSpacing: -0.5
        }
        Text {
            width: heading.width
            text: heading.subtitle
            wrapMode: Text.Wrap
            color: Theme.ink2
            font.family: Theme.font
            font.pixelSize: 14
            font.weight: Font.Medium
            lineHeight: 1.3
        }
    }

    Component {
        id: welcomePage
        Item {
            Panes {
                id: hop
                anchors.horizontalCenter: parent.horizontalCenter
                y: 60
            }
            Column {
                anchors.horizontalCenter: parent.horizontalCenter
                anchors.top: hop.bottom
                anchors.topMargin: 34
                spacing: 10
                Text {
                    anchors.horizontalCenter: parent.horizontalCenter
                    text: "Hi there."
                    color: Theme.ink
                    font.family: Theme.font
                    font.pixelSize: 44
                    font.weight: Font.ExtraBold
                    font.letterSpacing: -1.2
                }
                Text {
                    anchors.horizontalCenter: parent.horizontalCenter
                    text: "Let's get Opaline set up. It takes about a minute."
                    color: Theme.ink2
                    font.family: Theme.font
                    font.pixelSize: 15
                    font.weight: Font.Medium
                }
                Item {
                    width: 1
                    height: 26
                }
                PillButton {
                    anchors.horizontalCenter: parent.horizontalCenter
                    text: "Get started"
                    implicitWidth: 180
                    onClicked: root.next()
                }
            }
        }
    }

    Component {
        id: wifiPage
        Item {
            Heading {
                id: wifiHead
                title: "Get online"
                subtitle: Net.online ? "You're connected. Carry on whenever you're ready." : "Pick your Wi-Fi so the clock, updates and the app store work. You can do this later too."
            }
            WifiPicker {
                anchors.top: wifiHead.bottom
                anchors.topMargin: 20
                width: parent.width
                height: parent.height - wifiHead.height - 20
            }
        }
    }

    Component {
        id: youPage
        Item {
            Heading {
                id: youHead
                title: "About you"
                subtitle: "This makes your account. You'll be the admin of this computer."
            }
            Row {
                anchors.top: youHead.bottom
                anchors.topMargin: 22
                spacing: 26

                Column {
                    spacing: 10
                    GlassField {
                        id: nameField
                        width: 300
                        placeholder: "Your name"
                        icon: Icons.person
                        text: root.fullName
                        onEdited: root.fullName = text
                        onAccepted: userField.focusField()
                        Component.onCompleted: focusField()
                    }
                    GlassField {
                        id: userField
                        width: 300
                        placeholder: "Username"
                        text: root.userName
                        onEdited: {
                            root.userNameTouched = text.length > 0;
                            root.userName = text;
                        }
                        onAccepted: pw1.focusField()
                    }
                    GlassField {
                        id: pw1
                        width: 300
                        placeholder: "Password"
                        icon: Icons.lock
                        password: true
                        text: root.password
                        onEdited: root.password = text
                        onAccepted: pw2.focusField()
                    }
                    GlassField {
                        id: pw2
                        width: 300
                        placeholder: "Password again"
                        icon: Icons.lock
                        password: true
                        text: root.password2
                        failed: root.password2.length > 0 && root.password2 !== root.password.slice(0, root.password2.length)
                        onEdited: root.password2 = text
                        onAccepted: root.next()
                    }
                }

                // pick a picture
                Column {
                    spacing: 12
                    Avatar {
                        anchors.horizontalCenter: parent.horizontalCenter
                        size: 84
                        name: root.fullName
                        source: root.avatar
                    }
                    Grid {
                        columns: 4
                        spacing: 8
                        Repeater {
                            model: ["wave", "sun", "moon", "leaf", "mountain", "drop", "star", "cloud", "note", "spark", "rings", "paw"]
                            delegate: Item {
                                id: choice
                                required property string modelData
                                readonly property string path: "/usr/share/opaline/avatars/" + modelData + ".png"
                                width: 38
                                height: 38
                                Image {
                                    anchors.fill: parent
                                    anchors.margins: root.avatar === choice.path ? 0 : 3
                                    source: "file://" + choice.path
                                    sourceSize: Qt.size(76, 76)
                                }
                                Rectangle {
                                    anchors.fill: parent
                                    radius: width / 2
                                    color: "transparent"
                                    border.width: 2.5
                                    border.color: Theme.accent
                                    visible: root.avatar === choice.path
                                }
                                HoverHandler {
                                    cursorShape: Qt.PointingHandCursor
                                }
                                TapHandler {
                                    onTapped: root.avatar = choice.path
                                }
                            }
                        }
                    }
                }
            }
        }
    }

    Component {
        id: computerPage
        Item {
            Heading {
                id: compHead
                title: "This computer"
                subtitle: "A name for it on your network, and where in the world it is."
            }
            GlassField {
                id: hostField
                anchors.top: compHead.bottom
                anchors.topMargin: 22
                width: parent.width
                icon: Icons.laptop
                placeholder: "Computer name"
                text: root.hostName
                onEdited: {
                    root.hostNameTouched = true;
                    root.hostName = text;
                }
            }
            GlassField {
                id: zoneSearch
                anchors.top: hostField.bottom
                anchors.topMargin: 12
                width: parent.width
                icon: Icons.globe
                placeholder: root.timeZone ? root.timeZone.replace(/_/g, " ") : "Search for your city or region"
                onEdited: zoneList.currentIndex = -1
            }
            ListView {
                id: zoneList
                anchors.top: zoneSearch.bottom
                anchors.topMargin: 8
                width: parent.width
                height: parent.height - y
                clip: true
                spacing: 2
                boundsBehavior: Flickable.StopAtBounds
                readonly property string query: zoneSearch.text.trim().toLowerCase().replace(/ /g, "_")
                model: zones.list.filter(z => query.length === 0 || z.toLowerCase().includes(query))
                delegate: Rectangle {
                    id: zoneRow
                    required property string modelData
                    width: zoneList.width
                    height: 34
                    radius: 10
                    color: root.timeZone === modelData ? Theme.alpha(Theme.accent, 0.14) : zoneHover.hovered ? Theme.surface(0.6) : "transparent"
                    Text {
                        x: 14
                        anchors.verticalCenter: parent.verticalCenter
                        text: zoneRow.modelData.replace(/_/g, " ").replace(/\//g, "  ·  ")
                        color: root.timeZone === zoneRow.modelData ? Theme.accent : Theme.ink
                        font.family: Theme.font
                        font.pixelSize: 13
                        font.weight: root.timeZone === zoneRow.modelData ? Font.ExtraBold : Font.DemiBold
                    }
                    HoverHandler {
                        id: zoneHover
                        cursorShape: Qt.PointingHandCursor
                    }
                    TapHandler {
                        onTapped: root.timeZone = zoneRow.modelData
                    }
                }
            }
        }
    }

    // every time zone the system knows, and the one it's set to now
    QtObject {
        id: zones
        property var list: []
    }
    Process {
        running: true
        command: ["timedatectl", "list-timezones"]
        stdout: StdioCollector {
            onStreamFinished: zones.list = text.split("\n").filter(z => z.includes("/"))
        }
    }
    Process {
        running: true
        command: ["timedatectl", "show", "-p", "Timezone", "--value"]
        stdout: StdioCollector {
            // a fresh install says UTC, which is almost never where anyone is,
            // so only take it as a default if it's something more specific
            onStreamFinished: {
                const zone = text.trim();
                if (zone.includes("/") && !root.timeZone)
                    root.timeZone = zone;
            }
        }
    }

    Component {
        id: lookPage
        Item {
            Heading {
                id: lookHead
                title: "Make it yours"
                subtitle: "Pick a color. Everything follows along. You can change it any time in Settings."
            }
            Row {
                id: swatches
                anchors.top: lookHead.bottom
                anchors.topMargin: 22
                spacing: (parent.width - Theme.accents.length * 40) / (Theme.accents.length - 1)
                Repeater {
                    model: Theme.accents
                    delegate: Rectangle {
                        id: swatch
                        required property var modelData
                        readonly property bool current: Prefs.accent.toLowerCase() === modelData.color
                        width: 40
                        height: 40
                        radius: 20
                        color: modelData.color
                        scale: current ? 1.12 : swatchHover.hovered ? 1.06 : 1
                        Behavior on scale {
                            SpringAnimation {
                                spring: 5
                                damping: 0.35
                            }
                        }
                        Glyph {
                            anchors.centerIn: parent
                            visible: swatch.current
                            icon: Icons.check
                            color: "white"
                            size: 18
                            weight: 2.8
                        }
                        HoverHandler {
                            id: swatchHover
                            cursorShape: Qt.PointingHandCursor
                        }
                        TapHandler {
                            onTapped: Prefs.accent = swatch.modelData.color
                        }
                    }
                }
            }

            Text {
                id: arrangeLabel
                anchors.top: swatches.bottom
                anchors.topMargin: 30
                text: "Windows"
                color: Theme.ink3
                font.family: Theme.font
                font.pixelSize: 12
                font.weight: Font.Bold
            }
            Row {
                anchors.top: arrangeLabel.bottom
                anchors.topMargin: 10
                spacing: 14
                ArrangeChoice {
                    tiled: false
                    title: "Free floating"
                    subtitle: "Put windows wherever you like"
                }
                ArrangeChoice {
                    tiled: true
                    title: "Auto-arrange"
                    subtitle: "Windows tile themselves into place"
                }
            }
        }
    }

    component ArrangeChoice: Rectangle {
        id: arrange
        property bool tiled
        property string title
        property string subtitle
        readonly property bool current: Prefs.autoArrange === tiled

        width: 252
        height: 172
        radius: 18
        color: Theme.surface(current ? 0.86 : arrangeHover.hovered ? 0.72 : 0.55)
        border.width: current ? 2 : 1
        border.color: current ? Theme.accent : Theme.edge(0.9)

        // a tiny drawing of the desktop with two windows
        Rectangle {
            x: 16
            y: 16
            width: parent.width - 32
            height: 92
            radius: 10
            color: Theme.alpha(Theme.accent, 0.12)
            Rectangle {
                x: arrange.tiled ? 6 : 18
                y: arrange.tiled ? 6 : 12
                width: arrange.tiled ? parent.width / 2 - 9 : 104
                height: arrange.tiled ? parent.height - 12 : 56
                radius: 6
                color: "white"
                border.color: Theme.alpha(Theme.ink, 0.08)
            }
            Rectangle {
                x: arrange.tiled ? parent.width / 2 + 3 : 96
                y: arrange.tiled ? 6 : 30
                width: arrange.tiled ? parent.width / 2 - 9 : 96
                height: arrange.tiled ? parent.height - 12 : 52
                radius: 6
                color: "white"
                border.color: Theme.alpha(Theme.ink, 0.08)
            }
        }
        Column {
            x: 16
            y: 118
            spacing: 2
            Text {
                text: arrange.title
                color: Theme.ink
                font.family: Theme.font
                font.pixelSize: 14
                font.weight: Font.ExtraBold
            }
            Text {
                text: arrange.subtitle
                color: Theme.ink2
                font.family: Theme.font
                font.pixelSize: 12
                font.weight: Font.Medium
            }
        }
        HoverHandler {
            id: arrangeHover
            cursorShape: Qt.PointingHandCursor
        }
        TapHandler {
            onTapped: Prefs.autoArrange = arrange.tiled
        }
    }

    Component {
        id: donePage
        Item {
            Panes {
                id: doneHop
                anchors.horizontalCenter: parent.horizontalCenter
                y: 90
                // all set up: the panes click together, like the end of boot
                snapped: true
            }
            Column {
                anchors.horizontalCenter: parent.horizontalCenter
                anchors.top: doneHop.bottom
                anchors.topMargin: 34
                spacing: 10
                width: parent.width
                Text {
                    anchors.horizontalCenter: parent.horizontalCenter
                    text: root.finished ? "You're all set" : root.working ? "Setting things up…" : "Almost there"
                    color: Theme.ink
                    font.family: Theme.font
                    font.pixelSize: 30
                    font.weight: Font.ExtraBold
                }
                Text {
                    width: parent.width
                    horizontalAlignment: Text.AlignHCenter
                    wrapMode: Text.Wrap
                    text: root.problem || (root.finished ? "Log in with the password you just picked and you're in." : "Making your account, " + (root.fullName.trim().split(/\s+/)[0] || "friend") + (root.setupSession ? "." : ". Your desktop opens in a moment."))
                    color: root.problem ? Theme.danger : Theme.ink2
                    font.family: Theme.font
                    font.pixelSize: 14
                    font.weight: Font.Medium
                }
            }
        }
    }
}
