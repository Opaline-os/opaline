pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

// Warms the screen up in the evening through hyprsunset. Changes fade in over
// a few seconds instead of snapping.
Singleton {
    id: root

    readonly property int neutral: 6500
    readonly property bool evening: {
        const h = clock.hours;
        return h >= 21 || h < 7;
    }
    readonly property int target: Prefs.nightLight === "always" || (Prefs.nightLight === "evening" && evening) ? Prefs.nightWarmth : neutral
    readonly property bool active: target !== neutral
    property int current: neutral

    SystemClock {
        id: clock
        precision: SystemClock.Minutes
    }

    onTargetChanged: fade.start()
    Component.onCompleted: if (!Prefs.greeter) fade.start()

    Timer {
        id: fade
        interval: 120
        repeat: true
        onTriggered: {
            const step = 90;
            const diff = root.target - root.current;
            root.current = Math.abs(diff) <= step ? root.target : root.current + Math.sign(diff) * step;
            root.push();
            if (root.current === root.target)
                stop();
        }
    }

    function push() {
        if (current >= neutral)
            Quickshell.execDetached(["hyprctl", "hyprsunset", "identity"]);
        else
            Quickshell.execDetached(["hyprctl", "hyprsunset", "temperature", String(current)]);
    }
}
