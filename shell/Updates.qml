pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

// What the update service last found, from the status file it writes. When a
// new version has been downloaded, say so once; it's used on the next restart.
Singleton {
    id: root

    property var status: ({})
    readonly property string state: status.state || "unknown"
    readonly property bool staged: state === "staged"
    readonly property bool checking: state === "checking" || runner.running
    readonly property string version: status.booted ? status.booted.version || "" : ""
    readonly property string stagedVersion: status.staged ? status.staged.version || "" : ""
    readonly property bool hasSource: state !== "no-source" && state !== "unknown"
    readonly property bool autoUpdates: status.auto !== false
    property string lastError: ""

    FileView {
        path: "/var/lib/opaline/update-status.json"
        watchChanges: true
        onFileChanged: reload()
        onLoaded: {
            try {
                root.status = JSON.parse(text());
            } catch (e) {
                root.status = {};
            }
        }
    }

    onStagedChanged: if (staged) told.running = true
    // once per downloaded version, even across shell restarts
    Process {
        id: told
        command: ["sh", "-c", "f=\"$XDG_RUNTIME_DIR/opaline-update-told\"; v=\"$1\"; [ \"$(cat \"$f\" 2>/dev/null)\" = \"$v\" ] && exit 1; echo \"$v\" > \"$f\"", "sh", root.stagedVersion || "staged"]
        // qmllint disable signal-handler-parameters
        onExited: code => {
            if (code === 0)
                Quickshell.execDetached(["notify-send", "-a", "Opaline", "-i", "opaline:download", "Update ready", "Opaline " + (root.stagedVersion || "") + " is downloaded. Restart whenever suits you to start using it."]);
        }
    }

    function run(args) {
        lastError = "";
        runner.command = ["pkexec", "/usr/libexec/opaline/update"].concat(args);
        runner.running = true;
    }
    function check() {
        run(["check"]);
    }
    function setAuto(on) {
        run(["auto", on ? "on" : "off"]);
    }
    Process {
        id: runner
        stderr: StdioCollector {
            id: runnerErrors
        }
        // qmllint disable signal-handler-parameters
        onExited: code => {
            if (code !== 0 && code !== 126)
                root.lastError = runnerErrors.text.trim().split("\n").pop() || "The update check didn't finish.";
        }
    }
}
