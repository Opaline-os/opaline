import QtQuick
import Quickshell
import Quickshell.Io

// You (picture, name, password) and, if you're an admin, everyone else.
SettingsPage {
    id: page
    title: "Accounts"

    readonly property string me: Quickshell.env("USER")
    readonly property var mine: Accounts.users.find(a => a.user === me) || ({
            user: me,
            name: me,
            icon: "",
            admin: false
        })
    readonly property var others: Accounts.users.filter(a => a.user !== me)

    property string open: ""        // "picture", "password", "add", or a username to remove
    property string message: ""
    property bool failed: false

    Component.onCompleted: Accounts.refresh()

    // every change goes through one helper process; the password (if any)
    // goes in on stdin so it never shows up in a process list
    function run(args, secret, done) {
        message = "";
        failed = false;
        worker.secret = secret || "";
        worker.done = done || "";
        worker.command = ["opaline-accounts"].concat(args);
        worker.running = true;
    }
    Process {
        id: worker
        property string secret
        property string done
        stdinEnabled: true
        onStarted: {
            if (secret.length)
                write(secret + "\n");
            stdinEnabled = false;
        }
        stderr: StdioCollector {
            id: workerErrors
        }
        // qmllint disable signal-handler-parameters
        onExited: code => {
            stdinEnabled = true;
            secret = "";
            if (code === 0) {
                page.message = done;
                page.open = "";
                Accounts.refresh();
            } else {
                page.failed = true;
                page.message = code === 126 ? "That needs an admin's password." : (workerErrors.text.trim().split("\n").pop().replace(/^opaline-accounts: /, "") || "That didn't work.");
            }
        }
    }

    // --- you ------------------------------------------------------------------
    Row {
        width: page.bodyWidth
        spacing: 14
        Avatar {
            size: 64
            name: page.mine.name
            source: page.mine.icon

            // Your own pictures get cropped square and shrunk to 512 px first:
            // AccountsService turns down anything over about a megabyte, and
            // a phone photo is several. Drawn off to the side, only to be saved.
            Image {
                id: cropper
                x: -10000
                width: 512
                height: 512
                sourceSize: Qt.size(512, 512)
                fillMode: Image.PreserveAspectCrop
                autoTransform: true
                function take(path) {
                    page.message = "";
                    source = "";
                    source = "file://" + path;
                }
                onStatusChanged: {
                    if (status === Image.Error) {
                        page.failed = true;
                        page.message = "Couldn't open that picture.";
                        source = "";
                    } else if (status === Image.Ready && source != "") {
                        grabToImage(shot => {
                            const out = Quickshell.env("XDG_RUNTIME_DIR") + "/opaline-picture.png";
                            if (shot.saveToFile(out)) {
                                page.run(["set-icon", out], "", "Picture updated.");
                            } else {
                                page.failed = true;
                                page.message = "Couldn't save the cropped picture.";
                            }
                            cropper.source = "";
                        });
                    }
                }
            }
            HoverHandler {
                cursorShape: Qt.PointingHandCursor
            }
            TapHandler {
                onTapped: page.open = page.open === "picture" ? "" : "picture"
            }
        }
        Column {
            width: parent.width - 64 - 14
            anchors.verticalCenter: parent.verticalCenter
            spacing: 4
            GlassField {
                id: nameField
                width: parent.width
                height: 38
                text: page.mine.name
                placeholder: "Your name"
                onAccepted: if (text.trim().length && text.trim() !== page.mine.name) page.run(["set-name", text.trim()], "", "Name saved.")
            }
            Text {
                text: page.mine.user + (page.mine.admin ? " · admin" : "")
                color: Theme.ink3
                font.family: Theme.font
                font.pixelSize: 12
                font.weight: Font.Bold
            }
        }
    }

    // pick a picture: one of ours, or one of yours
    PicturePicker {
        visible: page.open === "picture"
        width: page.bodyWidth
        round: true
        tileWidth: Math.min(64, (page.bodyWidth - 60) / 7)
        tileHeight: tileWidth
        builtIn: ["wave", "sun", "moon", "leaf", "mountain", "drop", "star", "cloud", "note", "spark", "rings", "paw"].map(a => ({
                    path: "/usr/share/opaline/avatars/" + a + ".png",
                    label: ""
                }))
        onPicked: path => {
            if (path.startsWith("/usr/share/opaline/avatars/"))
                page.run(["set-icon", path], "", "Picture updated.");
            else
                cropper.take(path);
        }
    }

    // change password
    SettingsLink {
        icon: Icons.lock
        label: "Change password"
        visible: page.open !== "password"
        onClicked: page.open = "password"
    }
    Column {
        visible: page.open === "password"
        width: page.bodyWidth
        spacing: 8
        GlassField {
            id: pw1
            width: parent.width
            height: 40
            password: true
            icon: Icons.lock
            placeholder: "New password"
            onAccepted: pw2.focusField()
        }
        GlassField {
            id: pw2
            width: parent.width
            height: 40
            password: true
            icon: Icons.lock
            placeholder: "New password again"
            failed: text.length > 0 && text !== pw1.text.slice(0, text.length)
            onAccepted: savePw.clicked()
        }
        Row {
            spacing: 8
            SmallButton {
                id: savePw
                text: "Save password"
                enabled: pw1.text.length > 0 && pw1.text === pw2.text && !/[\n\r]/.test(pw1.text)
                onClicked: page.run(["set-password"], pw1.text, "Password changed. Use the new one next time.")
            }
            SmallButton {
                text: "Cancel"
                onClicked: page.open = ""
            }
        }
    }

    Text {
        visible: page.message !== ""
        width: page.bodyWidth
        wrapMode: Text.Wrap
        text: page.message
        color: page.failed ? Theme.danger : Theme.accent
        font.family: Theme.font
        font.pixelSize: 12
        font.weight: Font.Bold
    }

    // --- everyone else ----------------------------------------------------------
    SettingsLabel {
        visible: page.others.length > 0 || page.mine.admin
        text: "Other people"
    }
    Repeater {
        model: page.others
        delegate: Rectangle {
            id: person
            required property var modelData
            readonly property bool confirming: page.open === modelData.user
            width: page.bodyWidth
            height: 56
            radius: 14
            color: Theme.surface(0.7)
            border.color: Theme.edge(0.9)
            Avatar {
                x: 12
                anchors.verticalCenter: parent.verticalCenter
                size: 34
                name: person.modelData.name
                source: person.modelData.icon
            }
            Column {
                x: 56
                width: parent.width - 56 - 120
                anchors.verticalCenter: parent.verticalCenter
                Text {
                    width: parent.width
                    elide: Text.ElideRight
                    text: person.confirming ? "Remove " + person.modelData.name + "?" : person.modelData.name
                    color: person.confirming ? Theme.danger : Theme.ink
                    font.family: Theme.font
                    font.pixelSize: 13
                    font.weight: Font.Bold
                }
                Text {
                    width: parent.width
                    elide: Text.ElideRight
                    text: person.confirming ? "Their files go too." : person.modelData.user + (person.modelData.admin ? " · admin" : "")
                    color: Theme.ink3
                    font.family: Theme.font
                    font.pixelSize: 11
                    font.weight: Font.Bold
                }
            }
            Row {
                visible: page.mine.admin
                anchors.right: parent.right
                anchors.rightMargin: 10
                anchors.verticalCenter: parent.verticalCenter
                spacing: 4
                SmallButton {
                    visible: person.confirming
                    text: "Remove"
                    danger: true
                    onClicked: page.run(["remove", person.modelData.user], "", person.modelData.name + " was removed.")
                }
                SmallButton {
                    visible: person.confirming
                    text: "Keep"
                    onClicked: page.open = ""
                }
                SmallButton {
                    visible: !person.confirming
                    icon: Icons.trash
                    onClicked: page.open = person.modelData.user
                }
            }
        }
    }

    // add someone
    SettingsLink {
        visible: page.mine.admin && page.open !== "add"
        icon: Icons.plus
        label: "Add someone"
        onClicked: page.open = "add"
    }
    Column {
        id: addForm
        visible: page.open === "add"
        width: page.bodyWidth
        spacing: 8
        readonly property string suggested: {
            const first = (newName.text.trim().split(/\s+/)[0] || "").normalize("NFD").replace(/[̀-ͯ]/g, "").toLowerCase().replace(/[^a-z0-9_-]/g, "");
            return /^[a-z_]/.test(first) ? first.slice(0, 32) : "";
        }
        readonly property string username: newUser.text || suggested
        readonly property bool valid: newName.text.trim().length > 0 && /^[a-z_][a-z0-9_-]{0,31}$/.test(username) && !Accounts.users.some(a => a.user === username) && newPw.text.length > 0 && !/[\n\r]/.test(newPw.text)

        GlassField {
            id: newName
            width: parent.width
            height: 40
            icon: Icons.person
            placeholder: "Their name"
        }
        GlassField {
            id: newUser
            width: parent.width
            height: 40
            placeholder: addForm.suggested ? "Username (" + addForm.suggested + ")" : "Username"
        }
        GlassField {
            id: newPw
            width: parent.width
            height: 40
            password: true
            icon: Icons.lock
            placeholder: "A password for them"
        }
        SettingsToggle {
            id: newAdmin
            icon: Icons.people
            label: "Admin"
            detail: "Can install apps and change anything"
            checked: false
            onToggled: checked = !checked
        }
        Row {
            spacing: 8
            SmallButton {
                text: "Add"
                enabled: addForm.valid
                onClicked: page.run(["add", addForm.username, newName.text.trim()].concat(newAdmin.checked ? ["--admin"] : []), newPw.text, newName.text.trim() + " can log in now.")
            }
            SmallButton {
                text: "Cancel"
                onClicked: page.open = ""
            }
        }
    }
}
