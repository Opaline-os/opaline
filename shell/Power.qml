pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Services.UPower

// Battery and power modes, plus the nudges: a heads-up at 20%, 10% and 5%,
// and battery saver kicking in by itself at the level picked in Settings.
Singleton {
    id: root

    readonly property var battery: UPower.displayDevice
    readonly property bool hasBattery: !!(battery && battery.isLaptopBattery && battery.isPresent)
    readonly property real level: hasBattery ? battery.percentage : 1
    readonly property int percent: Math.round(level * 100)
    readonly property bool charging: !UPower.onBattery
    readonly property int profile: PowerProfiles.profile
    readonly property string profileName: profile === PowerProfile.PowerSaver ? "Battery saver" : profile === PowerProfile.Performance ? "Performance" : "Balanced"

    // "3 h 20 min left", "Full in 45 min"
    readonly property string estimate: {
        if (!hasBattery)
            return "";
        const secs = charging ? battery.timeToFull : battery.timeToEmpty;
        if (!secs || secs <= 0)
            return charging ? (percent >= 99 ? "Fully charged" : "Charging") : "";
        const h = Math.floor(secs / 3600);
        const m = Math.round((secs % 3600) / 60);
        const span = (h ? h + " h " : "") + m + " min";
        return charging ? "Full in " + span : span + " left";
    }

    function setProfile(p) {
        PowerProfiles.profile = p;
        savedBySaver = -1;
    }

    // --- nudges ------------------------------------------------------------
    property int warnedAt: 101
    // the profile battery saver replaced, to put back once plugged in
    property int savedBySaver: -1

    function notify(title, body, urgency) {
        Quickshell.execDetached(["notify-send", "-a", "Opaline", "-i", "opaline:battery", "-u", urgency, "-h", "string:sound-name:dialog-warning", title, body]);
    }

    onPercentChanged: check()
    onChargingChanged: {
        if (charging) {
            warnedAt = 101;
            if (savedBySaver >= 0) {
                PowerProfiles.profile = savedBySaver;
                savedBySaver = -1;
            }
        } else {
            check();
        }
    }

    function check() {
        if (!hasBattery || charging)
            return;
        const at = Prefs.batterySaverAt;
        if (at > 0 && percent <= at && profile !== PowerProfile.PowerSaver && savedBySaver < 0) {
            savedBySaver = profile;
            PowerProfiles.profile = PowerProfile.PowerSaver;
        }
        for (const step of [5, 10, 20]) {
            if (percent <= step && warnedAt > step) {
                warnedAt = step;
                if (step === 5)
                    notify("Plug in now", "Battery's at " + percent + "%. The laptop will go to sleep on its own soon to save your work.", "critical");
                else if (step === 10)
                    notify("Battery's getting low", percent + "% left. Time to find a charger.", "normal");
                else
                    notify("Battery at " + percent + "%", root.profile === PowerProfile.PowerSaver ? "Battery saver is on to stretch it out." : "About " + root.estimate.replace(" left", "") + " to go.", "normal");
                break;
            }
        }
    }
}
