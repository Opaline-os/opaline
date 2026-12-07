import QtQuick
import Quickshell
import Quickshell.Io

// Puts Opaline on this computer's disk: get online (only if the stick doesn't
// carry Opaline itself and it has to be downloaded), pick the disk, say yes to erasing it, watch it hop, restart. The
// account and the rest get set up on first boot.
Item {
    id: root

    signal dismissed

    // "online" only shows up for a computer that wasn't online when Install got
    // clicked, and stays once it has, so the dots don't jump around
    property bool askOnline: false
    readonly property var steps: askOnline ? ["welcome", "online", "disk", "confirm", "installing", "done"] : ["welcome", "disk", "confirm", "installing", "done"]
    property int step: 0
    readonly property string page: steps[step]

    property var disks: []
    property bool disksLoaded: false
    property var disk: null
    property var diskContents: []
    property bool hasTpm: false
    property bool encrypt: false
    // whether the stick carries Opaline or the installer downloads it
    property bool carried: false

    property string stage: ""
    property real progress: 0
    property real downloaded: 0
    property real downloadSize: 0
    property var log: []
    property string failure: ""
    // install-to-disk's own "error:" line, written for people; bootc's raw
    // errors only ever go to the log behind Details
    property string reason: ""
    property bool showLog: false

    function go(name) {
        step = steps.indexOf(name);
    }

    // --- disks -------------------------------------------------------------
    function refreshDisks() {
        diskLister.running = true;
    }
    Process {
        id: diskLister
        running: true
        command: ["opaline-disks"]
        stdout: StdioCollector {
            onStreamFinished: {
                try {
                    root.disks = JSON.parse(text);
                } catch (e) {
                    root.disks = [];
                }
                root.disksLoaded = true;
                // the chosen disk vanished (unplugged): forget it
                if (root.disk && !root.disks.some(d => d.path === root.disk.path))
                    root.disk = null;
                if (!root.disk && root.disks.length === 1)
                    root.disk = root.disks[0];
            }
        }
    }
    // disks get plugged in while you're looking at the list
    Timer {
        running: root.page === "disk"
        interval: 3000
        repeat: true
        onTriggered: root.refreshDisks()
    }

    // what's on the chosen disk now, so the warning can name it
    Process {
        id: contents
        command: ["lsblk", "-J", "-b", "-o", "NAME,SIZE,FSTYPE,LABEL,PARTLABEL,TYPE", root.disk ? root.disk.path : "/dev/null"]
        stdout: StdioCollector {
            onStreamFinished: {
                let found = [];
                try {
                    const dev = JSON.parse(text).blockdevices[0];
                    for (const part of dev.children || []) {
                        const label = part.label || part.partlabel || "";
                        if (!part.fstype && !label)
                            continue;
                        found.push({
                            name: root.describePart(part.fstype || "", label),
                            size: root.human(part.size)
                        });
                    }
                } catch (e) {}
                root.diskContents = found;
            }
        }
    }
    onDiskChanged: if (disk) contents.running = true

    function human(bytes) {
        return bytes >= 1e12 ? (Math.round(bytes / 1e11) / 10) + " TB" : bytes >= 1e9 ? Math.round(bytes / 1e9) + " GB" : Math.max(1, Math.round(bytes / 1e6)) + " MB";
    }
    function describePart(fstype, label) {
        const l = label.toLowerCase();
        if (fstype === "ntfs" || fstype === "BitLocker" || l.includes("windows") || l.includes("basic data"))
            return label && !l.includes("basic data") ? label + " (Windows)" : "Windows files";
        if (l.includes("efi") || fstype === "vfat" && l === "")
            return "Startup files";
        if (fstype === "apfs" || fstype === "hfsplus")
            return label || "Mac files";
        if (fstype === "crypto_LUKS")
            return "An encrypted Linux system";
        if (fstype === "swap")
            return "Swap space";
        return label || (fstype + " files");
    }

    Process {
        running: true
        command: ["test", "-r", "/run/initramfs/live/images/opaline/index.json"]
        // qmllint disable signal-handler-parameters
        onExited: code => root.carried = code === 0
    }

    Process {
        running: true
        command: ["test", "-e", "/sys/class/tpm/tpm0"]
        // qmllint disable signal-handler-parameters
        onExited: code => root.hasTpm = code === 0
    }

    // --- installing --------------------------------------------------------
    function install() {
        if (!disk)
            return;
        failure = "";
        reason = "";
        showLog = false;
        log = [];
        downloaded = 0;
        downloadSize = 0;
        stage = carried ? "Getting the disk ready" : "Checking the internet connection";
        progress = 0.02;
        go("installing");
        const args = ["pkexec", "/usr/libexec/opaline/install-to-disk", disk.path];
        if (encrypt && hasTpm)
            args.push("--encrypt");
        worker.command = args;
        worker.running = true;
    }

    // the download is most of the wait, so it gets most of the bar
    readonly property real downloadFrom: 0.06
    readonly property real downloadTo: 0.82
    readonly property var stageAt: ({
            "Checking the internet connection": 0.02,
            "Getting the disk ready": 0.04,
            "Downloading Opaline": 0.06,
            "Copying Opaline": 0.1,
            "Setting up startup": 0.88,
            "Finishing up": 0.95,
            "Done": 1
        })

    Process {
        id: worker
        stdout: SplitParser {
            onRead: line => {
                if (line.startsWith("step: ")) {
                    const s = line.slice(6);
                    root.stage = s;
                    root.progress = Math.max(root.progress, root.stageAt[s] || root.progress);
                } else if (line.startsWith("download: ")) {
                    // "download: <bytes so far> <bytes in all>"
                    const [got, all] = line.slice(10).split(" ").map(Number);
                    if (all > 0 && root.stage === "Downloading Opaline") {
                        root.downloaded = Math.min(got, all);
                        root.downloadSize = all;
                        root.progress = Math.max(root.progress, root.downloadFrom + (root.downloadTo - root.downloadFrom) * root.downloaded / all);
                    }
                } else if (line.startsWith("log: ")) {
                    root.keep(line.slice(5));
                }
            }
        }
        stderr: SplitParser {
            onRead: line => {
                root.keep(line);
                if (line.startsWith("error: "))
                    root.reason = line.slice(7);
            }
        }
        // qmllint disable signal-handler-parameters
        onExited: code => {
            if (code === 0) {
                root.progress = 1;
                Sounds.play("complete");
                root.go("done");
            } else {
                const why = root.reason;
                root.failure = why ? why.charAt(0).toUpperCase() + why.slice(1) + (why.endsWith(".") ? "" : ".") : code === 126 || code === 127 ? "The installer wasn't allowed to run." : "Something went wrong partway through (exit " + code + ").";
                Sounds.play("dialog-error");
            }
        }
    }
    function keep(line) {
        const next = log.concat([line]);
        log = next.length > 200 ? next.slice(next.length - 200) : next;
    }

    // bootc says nothing while it copies (or unpacks what it downloaded), so
    // creep toward the next stage: quick at first, slowing as it goes, never past it
    Timer {
        running: root.page === "installing" && root.failure === "" && (root.stage === "Copying Opaline" || root.stage === "Downloading Opaline")
        interval: 500
        repeat: true
        onTriggered: root.progress += (0.86 - root.progress) * 0.006
    }

    // --- the card ----------------------------------------------------------
    property real shown: 0
    Component.onCompleted: shown = 1
    Behavior on shown {
        NumberAnimation {
            duration: 600
            easing.type: Easing.OutCubic
        }
    }

    Item {
        width: 620
        height: 600
        anchors.centerIn: parent
        anchors.verticalCenterOffset: (1 - root.shown) * 40
        opacity: root.shown

        Glass {
            anchors.fill: parent
            radius: 30
        }

        // close, only while nothing's happening yet
        Rectangle {
            x: parent.width - width - 18
            y: 18
            width: 34
            height: 34
            radius: 17
            visible: root.page === "welcome" || root.page === "online" || root.page === "disk"
            color: closeHover.hovered ? Theme.surface(0.8) : "transparent"
            Glyph {
                anchors.centerIn: parent
                icon: Icons.close
                size: 16
                color: Theme.ink2
            }
            HoverHandler {
                id: closeHover
                cursorShape: Qt.PointingHandCursor
            }
            TapHandler {
                onTapped: root.dismissed()
            }
        }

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

        Item {
            id: pages
            x: 44
            y: 60
            width: parent.width - 88
            height: parent.height - 60 - 84
            clip: true

            Repeater {
                model: root.steps
                delegate: Loader {
                    required property string modelData
                    required property int index
                    width: pages.width
                    height: pages.height
                    x: (index - root.step) * (pages.width + 60)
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
                            online: onlinePage,
                            disk: diskPage,
                            confirm: confirmPage,
                            installing: installingPage,
                            done: donePage
                        })[modelData]
                }
            }
        }

        Item {
            x: 44
            width: parent.width - 88
            height: 44
            anchors.bottom: parent.bottom
            anchors.bottomMargin: 28
            visible: root.page === "online" || root.page === "disk" || root.page === "confirm" || root.page === "installing" && root.failure !== ""

            PillButton {
                anchors.left: parent.left
                primary: false
                text: "Back"
                implicitWidth: 100
                onClicked: root.go(root.page === "installing" ? "confirm" : root.steps[root.step - 1])
            }
            PillButton {
                anchors.right: parent.right
                visible: root.page === "installing"
                primary: false
                text: root.showLog ? "Hide details" : "Details"
                implicitWidth: 130
                onClicked: root.showLog = !root.showLog
            }
            PillButton {
                anchors.right: parent.right
                visible: root.page === "online"
                text: "Continue"
                enabled: Net.online
                onClicked: root.go("disk")
            }
            PillButton {
                anchors.right: parent.right
                visible: root.page === "disk"
                text: "Continue"
                enabled: root.disk !== null
                onClicked: root.go("confirm")
            }
            Rectangle {
                id: eraseButton
                anchors.right: parent.right
                visible: root.page === "confirm"
                width: eraseLabel.implicitWidth + 44
                height: 44
                radius: 22
                color: eraseHover.hovered ? "#c4323a" : Theme.danger
                scale: eraseTap.pressed ? 0.95 : 1
                Behavior on scale {
                    SpringAnimation {
                        spring: 6
                        damping: 0.4
                    }
                }
                Text {
                    id: eraseLabel
                    anchors.centerIn: parent
                    text: "Erase and install"
                    color: "white"
                    font.family: Theme.font
                    font.pixelSize: 14
                    font.weight: Font.ExtraBold
                }
                HoverHandler {
                    id: eraseHover
                    cursorShape: Qt.PointingHandCursor
                }
                TapHandler {
                    id: eraseTap
                    onTapped: root.install()
                }
            }
        }
    }

    // --- pages -------------------------------------------------------------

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
            // sits higher than the other pages: they share the card with the
            // Back/Next bar, and at their height these buttons got clipped
            Panes {
                id: hop
                anchors.horizontalCenter: parent.horizontalCenter
                y: 18
            }
            Column {
                anchors.horizontalCenter: parent.horizontalCenter
                anchors.top: hop.bottom
                anchors.topMargin: 28
                spacing: 10
                width: parent.width
                Text {
                    anchors.horizontalCenter: parent.horizontalCenter
                    text: "This is Opaline."
                    color: Theme.ink
                    font.family: Theme.font
                    font.pixelSize: 40
                    font.weight: Font.ExtraBold
                    font.letterSpacing: -1.1
                }
                Text {
                    width: parent.width
                    horizontalAlignment: Text.AlignHCenter
                    wrapMode: Text.Wrap
                    text: "It's running from the USB stick right now, so nothing on this computer has changed. Poke around first, or put it on for real."
                    color: Theme.ink2
                    font.family: Theme.font
                    font.pixelSize: 15
                    font.weight: Font.Medium
                    lineHeight: 1.3
                }
                Item {
                    width: 1
                    height: 22
                }
                Row {
                    anchors.horizontalCenter: parent.horizontalCenter
                    spacing: 12
                    PillButton {
                        primary: false
                        text: "Try it first"
                        implicitWidth: 160
                        onClicked: root.dismissed()
                    }
                    PillButton {
                        text: "Install Opaline"
                        implicitWidth: 180
                        onClicked: {
                            root.askOnline = root.askOnline || !root.carried && !Net.online;
                            root.go(root.askOnline ? "online" : "disk");
                        }
                    }
                }
            }
        }
    }

    Component {
        id: onlinePage
        Item {
            Heading {
                id: onlineHead
                title: Net.online ? "You're online" : "Get online first"
                subtitle: Net.online ? "Opaline downloads while it installs, and this connection will do nicely. On to the disk." : Net.wifi === null ? "Opaline downloads while it installs (about 2 GB), and this computer has no Wi-Fi. Plug in a network cable and it'll notice." : "Opaline downloads while it installs, about 2 GB. Pick your Wi-Fi."
            }
            WifiPicker {
                anchors.top: onlineHead.bottom
                anchors.topMargin: 20
                width: parent.width
                height: parent.height - onlineHead.height - 20
                visible: Net.wifi !== null
            }
        }
    }

    Component {
        id: diskPage
        Item {
            Heading {
                id: diskHead
                title: "Where should it go?"
                subtitle: "Opaline takes over the whole disk you pick. The USB stick you started from isn't listed."
            }
            ListView {
                id: diskList
                anchors.top: diskHead.bottom
                anchors.topMargin: 20
                width: parent.width
                height: parent.height - y
                clip: true
                spacing: 8
                boundsBehavior: Flickable.StopAtBounds
                model: root.disks
                delegate: Rectangle {
                    id: diskRow
                    required property var modelData
                    readonly property bool chosen: root.disk !== null && root.disk.path === modelData.path
                    width: diskList.width
                    height: 64
                    radius: 16
                    color: Theme.surface(chosen ? 0.9 : diskHover.hovered ? 0.75 : 0.55)
                    border.width: chosen ? 2 : 1
                    border.color: chosen ? Theme.accent : Theme.edge(0.9)

                    Glyph {
                        x: 18
                        anchors.verticalCenter: parent.verticalCenter
                        icon: diskRow.modelData.removable || diskRow.modelData.transport === "usb" ? Icons.usb : Icons.drive
                        size: 24
                        color: diskRow.chosen ? Theme.accent : Theme.ink2
                    }
                    Column {
                        x: 58
                        width: parent.width - 58 - 100
                        anchors.verticalCenter: parent.verticalCenter
                        spacing: 2
                        Text {
                            width: parent.width
                            elide: Text.ElideRight
                            text: diskRow.modelData.model || "Disk"
                            color: Theme.ink
                            font.family: Theme.font
                            font.pixelSize: 15
                            font.weight: Font.ExtraBold
                        }
                        Text {
                            text: diskRow.modelData.path.replace("/dev/", "") + (diskRow.modelData.transport ? "  ·  " + diskRow.modelData.transport.toUpperCase() : "") + (diskRow.modelData.removable ? "  ·  removable" : "")
                            color: Theme.ink3
                            font.family: Theme.font
                            font.pixelSize: 12
                            font.weight: Font.DemiBold
                        }
                    }
                    Text {
                        anchors.right: parent.right
                        anchors.rightMargin: 20
                        anchors.verticalCenter: parent.verticalCenter
                        text: diskRow.modelData.sizeLabel
                        color: diskRow.chosen ? Theme.accent : Theme.ink
                        font.family: Theme.font
                        font.pixelSize: 15
                        font.weight: Font.ExtraBold
                    }
                    HoverHandler {
                        id: diskHover
                        cursorShape: Qt.PointingHandCursor
                    }
                    TapHandler {
                        onTapped: root.disk = diskRow.modelData
                    }
                }
            }
            Column {
                anchors.centerIn: diskList
                visible: root.disks.length === 0
                spacing: 6
                Spinner {
                    anchors.horizontalCenter: parent.horizontalCenter
                    visible: !root.disksLoaded
                    running: visible
                    color: Theme.accent
                }
                Text {
                    anchors.horizontalCenter: parent.horizontalCenter
                    text: root.disksLoaded ? "No disk here is big enough." : "Looking for disks…"
                    color: Theme.ink
                    font.family: Theme.font
                    font.pixelSize: 15
                    font.weight: Font.Bold
                }
                Text {
                    anchors.horizontalCenter: parent.horizontalCenter
                    visible: root.disksLoaded
                    text: "Opaline needs one with at least 24 GB. Plug one in and it'll show up."
                    color: Theme.ink2
                    font.family: Theme.font
                    font.pixelSize: 13
                    font.weight: Font.Medium
                }
            }
        }
    }

    Component {
        id: confirmPage
        Item {
            Heading {
                id: confirmHead
                title: "Erase " + (root.disk ? root.disk.model || root.disk.path : "this disk") + "?"
                subtitle: "Everything on this " + (root.disk ? root.disk.sizeLabel : "") + " disk will be gone for good. There's no undo, so back up anything you want to keep."
            }

            // what's on it now, so nobody wipes the wrong thing
            Rectangle {
                id: nowOn
                anchors.top: confirmHead.bottom
                anchors.topMargin: 20
                width: parent.width
                height: nowOnCol.implicitHeight + 28
                radius: 16
                // red only when there's something to lose
                readonly property bool risky: root.diskContents.length > 0
                color: risky ? Qt.rgba(214 / 255, 60 / 255, 66 / 255, 0.07) : Theme.surface(0.7)
                border.width: 1
                border.color: risky ? Qt.rgba(214 / 255, 60 / 255, 66 / 255, 0.25) : Theme.edge(0.9)
                Column {
                    id: nowOnCol
                    x: 16
                    y: 14
                    width: parent.width - 32
                    spacing: 6
                    Text {
                        text: nowOn.risky ? "On it right now" : "This disk looks empty, so there's nothing to lose."
                        color: nowOn.risky ? "#b8343a" : Theme.ink2
                        font.family: Theme.font
                        font.pixelSize: 12
                        font.weight: Font.ExtraBold
                    }
                    Repeater {
                        model: root.diskContents.slice(0, 4)
                        delegate: Item {
                            required property var modelData
                            width: nowOnCol.width
                            height: 20
                            Text {
                                text: parent.modelData.name
                                color: Theme.ink
                                font.family: Theme.font
                                font.pixelSize: 13
                                font.weight: Font.Bold
                            }
                            Text {
                                anchors.right: parent.right
                                text: parent.modelData.size
                                color: Theme.ink2
                                font.family: Theme.font
                                font.pixelSize: 13
                                font.weight: Font.DemiBold
                            }
                        }
                    }
                    Text {
                        visible: root.diskContents.length > 4
                        text: "and " + (root.diskContents.length - 4) + " more"
                        color: Theme.ink2
                        font.family: Theme.font
                        font.pixelSize: 12
                        font.weight: Font.DemiBold
                    }
                }
            }

            Rectangle {
                anchors.top: nowOn.bottom
                anchors.topMargin: 14
                width: parent.width
                height: 72
                radius: 16
                color: Theme.surface(0.6)
                border.width: 1
                border.color: Theme.edge(0.9)
                opacity: root.hasTpm ? 1 : 0.55
                Glyph {
                    x: 16
                    anchors.verticalCenter: parent.verticalCenter
                    icon: Icons.shield
                    size: 22
                    color: root.encrypt ? Theme.accent : Theme.ink2
                }
                Column {
                    x: 52
                    width: parent.width - 52 - 76
                    anchors.verticalCenter: parent.verticalCenter
                    spacing: 2
                    Text {
                        text: "Encrypt the disk"
                        color: Theme.ink
                        font.family: Theme.font
                        font.pixelSize: 14
                        font.weight: Font.ExtraBold
                    }
                    Text {
                        width: parent.width
                        wrapMode: Text.Wrap
                        text: root.hasTpm ? "If the laptop's stolen, your files stay locked. It unlocks itself on this computer only." : "This computer has no security chip (TPM), so this isn't available."
                        color: Theme.ink2
                        font.family: Theme.font
                        font.pixelSize: 12
                        font.weight: Font.Medium
                    }
                }
                Toggle {
                    anchors.right: parent.right
                    anchors.rightMargin: 16
                    anchors.verticalCenter: parent.verticalCenter
                    enabled: root.hasTpm
                    checked: root.encrypt
                    onToggled: root.encrypt = !root.encrypt
                }
            }
        }
    }

    Component {
        id: installingPage
        Item {
            Panes {
                id: workHop
                anchors.horizontalCenter: parent.horizontalCenter
                y: 50
                running: root.failure === ""
                visible: !root.showLog
            }
            Column {
                anchors.horizontalCenter: parent.horizontalCenter
                anchors.top: workHop.bottom
                anchors.topMargin: 34
                width: parent.width
                spacing: 12
                visible: !root.showLog
                Text {
                    anchors.horizontalCenter: parent.horizontalCenter
                    text: root.failure ? "That didn't work" : root.stage + "…"
                    color: Theme.ink
                    font.family: Theme.font
                    font.pixelSize: 28
                    font.weight: Font.ExtraBold
                }
                Text {
                    width: parent.width
                    horizontalAlignment: Text.AlignHCenter
                    wrapMode: Text.Wrap
                    text: root.failure ? root.failure : (root.stage === "Downloading Opaline" && root.downloadSize > 0 && root.downloaded < root.downloadSize ? (root.downloaded / 1e9).toFixed(1) + " of " + (root.downloadSize / 1e9).toFixed(1) + " GB. " : "") + (root.carried ? "This takes a few minutes. Keep the laptop plugged in and the USB stick where it is." : "Keep the laptop plugged in and online, and the USB stick where it is.")
                    color: root.failure ? Theme.danger : Theme.ink2
                    font.family: Theme.font
                    font.pixelSize: 14
                    font.weight: Font.Medium
                    lineHeight: 1.3
                }
                Rectangle {
                    anchors.horizontalCenter: parent.horizontalCenter
                    visible: root.failure === ""
                    width: 360
                    height: 8
                    radius: 4
                    color: Theme.alpha(Theme.ink, 0.1)
                    Rectangle {
                        width: parent.width * root.progress
                        height: parent.height
                        radius: 4
                        color: Theme.accent
                        Behavior on width {
                            NumberAnimation {
                                duration: 500
                                easing.type: Easing.OutCubic
                            }
                        }
                    }
                }
            }
            // the raw output, for when it goes wrong
            Rectangle {
                anchors.fill: parent
                visible: root.showLog
                radius: 14
                color: Theme.wash(0.88)
                ListView {
                    id: logView
                    anchors.fill: parent
                    anchors.margins: 14
                    clip: true
                    model: root.log
                    onCountChanged: positionViewAtEnd()
                    delegate: Text {
                        required property string modelData
                        width: logView.width
                        wrapMode: Text.WrapAnywhere
                        text: modelData
                        color: modelData.startsWith("error") ? "#ff9a9e" : "#dfe6ee"
                        font.family: "monospace"
                        font.pixelSize: 11
                    }
                }
            }
        }
    }

    Component {
        id: donePage
        Item {
            Glyph {
                id: doneCheck
                anchors.horizontalCenter: parent.horizontalCenter
                y: 70
                icon: Icons.check
                size: 84
                weight: 2.6
                color: Theme.accent
            }
            Column {
                anchors.horizontalCenter: parent.horizontalCenter
                anchors.top: doneCheck.bottom
                anchors.topMargin: 30
                width: parent.width
                spacing: 10
                Text {
                    anchors.horizontalCenter: parent.horizontalCenter
                    text: "It's on there."
                    color: Theme.ink
                    font.family: Theme.font
                    font.pixelSize: 34
                    font.weight: Font.ExtraBold
                    font.letterSpacing: -0.8
                }
                Text {
                    width: parent.width
                    horizontalAlignment: Text.AlignHCenter
                    wrapMode: Text.Wrap
                    text: "Restart, pull out the USB stick when the screen goes dark, and Opaline will walk you through making your account."
                    color: Theme.ink2
                    font.family: Theme.font
                    font.pixelSize: 15
                    font.weight: Font.Medium
                    lineHeight: 1.3
                }
                Item {
                    width: 1
                    height: 20
                }
                PillButton {
                    anchors.horizontalCenter: parent.horizontalCenter
                    text: "Restart now"
                    implicitWidth: 180
                    onClicked: Quickshell.execDetached(["systemctl", "reboot"])
                }
            }
        }
    }
}
