pragma Singleton
import QtQuick
import Quickshell

// Notifications that have come in, newest first, so the ones you missed (or
// that Do not disturb held back) are still there in Settings. Kept for this
// session only.
Singleton {
    id: root

    property var history: []
    property int unread: 0
    readonly property int keep: 60

    function add(n) {
        const entry = {
            key: Date.now() + "-" + n.id,
            app: n.appName || "",
            summary: n.summary || "",
            body: (n.body || "").replace(/<[^>]*>/g, ""),
            icon: n.image || n.appIcon || "",
            time: new Date()
        };
        if (!entry.summary && !entry.body)
            return;
        history = [entry].concat(history).slice(0, keep);
        unread += 1;
    }
    function remove(key) {
        history = history.filter(e => e.key !== key);
    }
    function clear() {
        history = [];
        unread = 0;
    }
    function markRead() {
        unread = 0;
    }

    // "just now", "5 min ago", "2:14 pm"; pass a ticking value as `now` so
    // bindings re-run as time passes
    function when(time, now) {
        const minutes = Math.floor((Date.now() - time.getTime()) / 60000);
        if (minutes < 1)
            return "just now";
        if (minutes < 60)
            return minutes + " min ago";
        return Qt.formatTime(time, Prefs.clock24h ? "HH:mm" : "h:mm ap");
    }
}
