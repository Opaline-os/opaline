pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Networking

// Network state boiled down to what the shell shows. Wi-Fi comes from
// Quickshell; cables come from nmcli, since Quickshell only knows Wi-Fi.
Singleton {
    id: root

    readonly property var wifi: Networking.devices.values.find(d => d.type === DeviceType.Wifi) || null
    readonly property var wifiNetwork: wifi ? (wifi.networks.values.find(n => n.connected) || null) : null
    property bool wired: false

    readonly property bool online: wired || (wifi !== null && wifi.connected)
    readonly property bool wifiOn: Networking.wifiEnabled

    readonly property var icon: wired ? Icons.ethernet : (wifi && wifi.connected ? Icons.wifi : Icons.wifiOff)
    readonly property string summary: wired ? "Wired" : wifi === null ? "No Wi-Fi here" : wifiNetwork ? wifiNetwork.name : wifiOn ? "Not connected" : "Off"

    function toggleWifi() {
        Networking.wifiEnabled = !Networking.wifiEnabled;
    }

    // Losing Wi-Fi is worth a word, but only once it has really gone: hopping
    // between access points drops it for a second or two, and switching Wi-Fi
    // off yourself isn't news. Coming back gets a word too, after a real drop.
    readonly property bool onWifi: !wired && wifi !== null && wifi.connected
    property string lastName: ""
    property string lostName: ""
    property bool saidLost: false
    // remember the name while we have it: wifiNetwork is null once it's gone
    onWifiNetworkChanged: if (wifiNetwork) lastName = wifiNetwork.name
    onOnWifiChanged: {
        if (Prefs.greeter || onWifi || wired || !wifiOn)
            return;
        lostName = lastName;
        dropped.restart();
    }
    onOnlineChanged: {
        if (!online)
            return;
        dropped.stop();
        if (saidLost) {
            saidLost = false;
            notify("wifi", "Back online", wired ? "Connected by cable." : wifiNetwork ? "Connected to " + wifiNetwork.name + " again." : "The internet's back.");
        }
    }
    Timer {
        id: dropped
        interval: 8000
        onTriggered: {
            if (root.online || !root.wifiOn)
                return;
            root.saidLost = true;
            root.notify("wifiOff", "Wi-Fi dropped", (root.lostName ? "Lost the connection to " + root.lostName + "." : "Lost the Wi-Fi connection.") + " Opaline will hop back on as soon as it can.");
        }
    }
    function notify(icon, title, body) {
        Quickshell.execDetached(["notify-send", "-a", "Opaline", "-i", "opaline:" + icon, title, body]);
    }

    Process {
        id: devices
        running: true
        command: ["nmcli", "-t", "-f", "TYPE,STATE", "device"]
        stdout: StdioCollector {
            onStreamFinished: {
                // TYPE:STATE per device, e.g. "ethernet:connected"; neither
                // field can contain a colon, so a plain split is safe
                root.wired = text.split("\n").some(line => {
                    const [type, state] = line.split(":");
                    return type === "ethernet" && (state || "").startsWith("connected");
                });
            }
        }
    }

    // nmcli monitor prints a line per change; a cable going in produces a
    // burst of them, so settle for a moment before asking again
    Timer {
        id: settle
        interval: 350
        onTriggered: devices.running = true
    }
    Process {
        id: monitor
        running: true
        command: ["nmcli", "monitor"]
        stdout: SplitParser {
            onRead: settle.restart()
        }
        // NetworkManager restarting ends the monitor; pick it back up
        onRunningChanged: if (!running) restartMonitor.start()
    }
    Timer {
        id: restartMonitor
        interval: 3000
        onTriggered: {
            monitor.running = true;
            devices.running = true;
        }
    }
}
