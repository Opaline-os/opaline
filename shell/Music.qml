pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

// The Music app's side of things: the library and what's playing, from the
// engine (/usr/libexec/opaline/music), which does the actual playing. The
// engine starts the first time Music opens and keeps going after the window
// closes, so the music doesn't stop when you do.
Singleton {
    id: root

    property bool started: false

    // every song, sorted by album artist, album and track
    property var tracks: []
    property var byId: ({})
    property bool scanning: false
    property string folder: ""
    property bool loaded: false

    // albums and artists, worked out from the tracks
    readonly property var albums: {
        const out = [];
        const seen = {};
        for (const t of tracks) {
            let a = seen[t.albumKey];
            if (!a) {
                a = {
                    key: t.albumKey,
                    title: t.album,
                    artist: t.albumArtist,
                    year: t.year,
                    art: t.art,
                    tint: t.tint,
                    added: t.added,
                    tracks: []
                };
                seen[t.albumKey] = a;
                out.push(a);
            }
            a.tracks.push(t);
            a.added = Math.max(a.added, t.added);
            if (!a.year && t.year)
                a.year = t.year;
        }
        return out;
    }
    readonly property var artists: {
        const out = [];
        const seen = {};
        for (const a of albums) {
            let p = seen[a.artist];
            if (!p) {
                p = {
                    name: a.artist,
                    albums: [],
                    songs: 0,
                    art: ""
                };
                seen[a.artist] = p;
                out.push(p);
            }
            p.albums.push(a);
            p.songs += a.tracks.length;
            p.art = p.art || a.art;
        }
        return out.sort((x, y) => x.name.localeCompare(y.name));
    }

    // what's playing
    property bool playing: false
    property string trackId: ""
    readonly property var track: byId[trackId] || null
    property real position: 0
    property real duration: 0
    property real volume: 0.8
    property bool shuffle: false
    property string repeat: "off"
    property var queue: []
    property int at: -1
    property string lastError: ""

    // the engine reports twice a second; this keeps the time moving smoothly in between
    property real reportedAt: 0
    Timer {
        running: root.playing
        interval: 100
        repeat: true
        onTriggered: {
            const now = Date.now();
            if (root.reportedAt > 0)
                root.position = Math.min(root.duration, root.position + (now - root.reportedAt) / 1000);
            root.reportedAt = now;
        }
    }

    signal raised

    function start() {
        started = true;
    }

    function send(cmd) {
        if (!engine.running) {
            started = true;
            pendingCommands.push(cmd);
            return;
        }
        engine.write(JSON.stringify(cmd) + "\n");
    }
    property var pendingCommands: []

    function play(list, index) {
        send({
            cmd: "play",
            queue: list.map(t => t.id),
            index: index || 0
        });
    }
    function playShuffled(list) {
        if (!shuffle)
            send({
                cmd: "shuffle",
                on: true
            });
        play(list, Math.floor(Math.random() * list.length));
    }
    function toggle() {
        send({
            cmd: "toggle"
        });
    }
    function next() {
        send({
            cmd: "next"
        });
    }
    function prev() {
        send({
            cmd: "prev"
        });
    }
    function seek(seconds) {
        position = seconds;
        send({
            cmd: "seek",
            to: seconds
        });
    }
    function setVolume(v) {
        volume = v;
        send({
            cmd: "volume",
            to: v
        });
    }
    function setShuffle(on) {
        send({
            cmd: "shuffle",
            on: on
        });
    }
    function cycleRepeat() {
        send({
            cmd: "repeat",
            mode: repeat === "off" ? "all" : repeat === "all" ? "one" : "off"
        });
    }
    function rescan() {
        send({
            cmd: "rescan"
        });
    }
    // a file from Files, which may not be in the Music folder at all
    function openFile(path) {
        send({
            cmd: "open",
            path: path
        });
    }

    function handle(m) {
        switch (m.type) {
        case "library":
            {
                const map = {};
                for (const t of m.tracks)
                    map[t.id] = t;
                byId = map;
                tracks = m.tracks;
                scanning = m.scanning;
                folder = m.folder || "";
                loaded = true;
                break;
            }
        case "state":
            playing = m.playing;
            trackId = m.track;
            position = m.position;
            duration = m.duration;
            volume = m.volume;
            shuffle = m.shuffle;
            repeat = m.repeat;
            queue = m.queue;
            at = m.at;
            reportedAt = Date.now();
            break;
        case "position":
            position = m.position;
            duration = m.duration;
            reportedAt = Date.now();
            break;
        case "track":
            // a one-off song from outside the library
            {
                const map = Object.assign({}, byId);
                map[m.track.id] = m.track;
                byId = map;
                break;
            }
        case "raise":
            raised();
            break;
        case "error":
            lastError = m.text;
            console.warn(m.text);
            break;
        }
    }

    // "3:07", or "1:02:44" for the long ones
    function clock(seconds) {
        const s = Math.max(0, Math.floor(seconds || 0));
        const h = Math.floor(s / 3600), m = Math.floor(s / 60) % 60, r = s % 60;
        const mm = h > 0 ? String(m).padStart(2, "0") : String(m);
        return (h > 0 ? h + ":" : "") + mm + ":" + String(r).padStart(2, "0");
    }
    // "34 min", "1 hr 12 min"
    function length(seconds) {
        const m = Math.round((seconds || 0) / 60);
        return m >= 60 ? Math.floor(m / 60) + " hr " + (m % 60) + " min" : m + " min";
    }

    Process {
        id: engine
        running: root.started && !Prefs.greeter
        command: ["/usr/libexec/opaline/music"]
        stdinEnabled: true
        stdout: SplitParser {
            onRead: line => {
                let m = null;
                try {
                    m = JSON.parse(line);
                } catch (e) {
                    console.warn("music: odd line from the engine: " + line.slice(0, 120));
                    return;
                }
                root.handle(m);
            }
        }
        stderr: SplitParser {
            onRead: line => console.warn(line)
        }
        onRunningChanged: {
            if (running) {
                const waiting = root.pendingCommands;
                root.pendingCommands = [];
                for (const c of waiting)
                    write(JSON.stringify(c) + "\n");
            } else {
                root.playing = false;
                if (root.started)
                    restart.restart();
            }
        }
    }
    // if the engine falls over, bring it back after a breath
    Timer {
        id: restart
        interval: 2000
        onTriggered: if (root.started && !engine.running)
            engine.running = true
    }
}
