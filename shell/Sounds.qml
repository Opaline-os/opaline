pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Services.UPower

// UI sounds. Each call is its own short-lived pw-play, so sounds can overlap
// naturally; the same sound can't fire again within a beat, so a burst of
// events doesn't turn into a machine gun.
Singleton {
    id: root

    readonly property string dir: "/usr/share/sounds/opaline/stereo/"
    property var lastPlayed: ({})

    function play(name) {
        if (!Prefs.uiSounds)
            return;
        const now = Date.now();
        if (now - (lastPlayed[name] || 0) < 90)
            return;
        lastPlayed[name] = now;
        Quickshell.execDetached(["pw-play", "--media-role=Notification", dir + name + ".wav"]);
    }

    // Charger in, charger out. UPower settles its state just after startup,
    // so ignore changes until it has.
    property bool settled: false
    Timer {
        running: true
        interval: 4000
        onTriggered: root.settled = true
    }
    Connections {
        target: UPower
        function onOnBatteryChanged() {
            const battery = UPower.displayDevice;
            if (root.settled && battery && battery.isLaptopBattery)
                root.play(UPower.onBattery ? "power-unplug" : "power-plug");
        }
    }

    // The login chime, once per session: restarting the shell shouldn't replay it.
    function greet() {
        if (Prefs.uiSounds)
            greeter.running = true;
    }
    Process {
        id: greeter
        command: ["sh", "-c", "f=\"$XDG_RUNTIME_DIR/opaline-greeted\"; [ -e \"$f\" ] && exit 0; touch \"$f\"; exec pw-play --media-role=Notification " + root.dir + "desktop-login.wav"]
    }
}
