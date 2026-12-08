pragma Singleton
import QtQuick
import Quickshell

// One clock for the whole shell, so every time on screen agrees, follows the
// 12- or 24-hour setting, and redraws the moment the time zone changes
// (instead of at the next minute, which looked like it hadn't worked).
Singleton {
    id: root

    SystemClock {
        id: tick
        precision: SystemClock.Minutes
    }

    // bumped when the zone changes: the times below format the same instant
    // again, and formatting is what reads the zone
    property int zoneStamp: 0
    function zoneChanged() {
        zoneStamp += 1;
    }

    readonly property date date: tick.date
    // "8:41" or "20:41". Qt only counts "h" in twelves when "AP" is in the
    // same format, and the AM/PM is shown on its own, so do the 12 by hand.
    readonly property string time: {
        root.zoneStamp;
        if (Prefs.clock24h)
            return Qt.formatDateTime(tick.date, "HH:mm");
        return (tick.date.getHours() % 12 || 12) + Qt.formatDateTime(tick.date, ":mm");
    }
    // "PM", or nothing on a 24-hour clock
    readonly property string ampm: {
        root.zoneStamp;
        return Prefs.clock24h ? "" : Qt.formatDateTime(tick.date, "AP");
    }
    // "Tue, Dec 8"
    readonly property string shortDate: {
        root.zoneStamp;
        return Qt.formatDateTime(tick.date, "ddd, MMM d");
    }
    // "Tuesday, December 8"
    readonly property string longDate: {
        root.zoneStamp;
        return Qt.formatDateTime(tick.date, "dddd, MMMM d");
    }
    // "late" is the small hours, when "good evening" would be a stretch
    readonly property string partOfDay: {
        root.zoneStamp;
        const h = tick.date.getHours();
        return h < 5 ? "late" : h < 12 ? "morning" : h < 17 ? "afternoon" : "evening";
    }
    // "Good evening, Sam", or "Up late, Sam?" after midnight
    function hello(name) {
        const who = name ? ", " + name : "";
        return partOfDay === "late" ? "Up late" + who + "?" : "Good " + partOfDay + who;
    }
}
