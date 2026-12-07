pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

// Who can log in to this computer (from opaline-accounts).
Singleton {
    id: root

    property var users: []
    property bool loaded: false
    // true only when the list was read and came back empty, which is what
    // first-time setup waits for; a failed read never counts as "nobody"
    property bool empty: false

    function refresh() {
        lister.running = true;
    }

    Process {
        id: lister
        running: true
        command: ["opaline-accounts", "list"]
        stdout: StdioCollector {
            onStreamFinished: {
                try {
                    const list = JSON.parse(text);
                    root.users = list;
                    root.empty = list.length === 0;
                } catch (e) {
                    console.warn("Accounts: couldn't read the account list:", e);
                    root.users = [];
                    root.empty = false;
                }
                root.loaded = true;
            }
        }
    }
}
