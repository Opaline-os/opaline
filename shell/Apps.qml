pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Wayland

// Ties windows to the apps they belong to, for the top bar and the dock.
Singleton {
    id: root

    // Friendlier names than some apps give themselves. Anything not listed
    // uses its own name, and failing that a tidied-up version of its id.
    readonly property var nicknames: ({
            "org.gnome.Nautilus": "Files",
            "org.gnome.Loupe": "Photos",
            "org.gnome.Geary": "Mail",
            "org.gnome.Ptyxis": "Terminal",
            "opaline-settings": "Settings"
        })

    // The app list loads after the shell starts. Reading it here makes
    // anything that looks an app up redo that once the list is there, instead
    // of being stuck showing the raw id (org.gnome.Nautilus) forever.
    readonly property var entries: DesktopEntries.applications.values

    // One entry per app with windows open, in the order they appeared.
    readonly property var open: {
        const byKey = {};
        const out = [];
        for (const t of ToplevelManager.toplevels.values) {
            // the Settings window belongs to the shell itself
            const appId = t.appId === "org.quickshell" ? "opaline-settings" : t.appId;
            const entry = root.entryFor(appId);
            const key = entry ? entry.id : appId;
            if (!key)
                continue;
            let app = byKey[key];
            if (!app) {
                app = {
                    key: key,
                    name: root.nameFor(appId, entry),
                    icon: root.iconFor(entry ? entry.icon : appId),
                    active: false,
                    windows: []
                };
                byKey[key] = app;
                out.push(app);
            }
            app.windows.push(t);
            if (t.activated)
                app.active = true;
        }
        return out;
    }

    function entryFor(appId) {
        if (!appId || root.entries.length === 0)
            return null;
        return DesktopEntries.byId(appId) || DesktopEntries.heuristicLookup(appId);
    }

    // entry is optional, for callers that already looked it up
    function nameFor(appId, entry) {
        const e = entry === undefined ? root.entryFor(appId) : entry;
        return root.nicknames[appId] || (e && root.nicknames[e.id]) || (e && e.name) || root.tidy(appId);
    }

    // "org.gnome.TextEditor" -> "Text Editor", "com.example.my-app" -> "My App"
    function tidy(appId) {
        const last = (appId || "").split(".").pop().replace(/[-_]+/g, " ").replace(/([a-z])([A-Z])/g, "$1 $2").trim();
        return last.split(" ").map(w => w.charAt(0).toUpperCase() + w.slice(1)).join(" ");
    }

    function iconFor(name) {
        return Quickshell.iconPath(name || "", "application-x-executable");
    }

    function appFor(id) {
        return root.open.find(a => a.key === id) || null;
    }

    // Bring an app forward. Clicking an app that's already in front cycles
    // through its windows.
    function focus(app) {
        const ws = app.windows;
        if (ws.length === 0)
            return;
        const current = ws.findIndex(w => w.activated);
        ws[(current + 1) % ws.length].activate();
    }

    function launch(id) {
        const running = root.appFor(id);
        if (running) {
            root.focus(running);
            return;
        }
        if (id === "opaline-settings") {
            ShellState.openSettingsWindow("");
            return;
        }
        const entry = root.entryFor(id);
        if (entry)
            entry.execute();
    }
}
