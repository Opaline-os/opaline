pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

// Screen brightness through brightnessctl. Desktops without a backlight
// (and VMs) report nothing, and the slider hides itself.
Singleton {
    id: root

    property bool available: false
    property real value: 1

    function set(v) {
        root.value = v;
        writer.target = Math.max(1, Math.round(v * 100));
        writeLater.restart();
    }

    Process {
        id: reader
        running: true
        command: ["brightnessctl", "-m", "-c", "backlight", "info"]
        stdout: StdioCollector {
            onStreamFinished: {
                // device,class,current,percent%,max
                const parts = text.trim().split(",");
                if (parts.length >= 4 && parts[1] === "backlight") {
                    root.available = true;
                    root.value = parseInt(parts[3]) / 100;
                }
            }
        }
    }

    Timer {
        id: writeLater
        interval: 40
        onTriggered: writer.running = true
    }
    Process {
        id: writer
        property int target: 100
        command: ["brightnessctl", "-q", "-c", "backlight", "set", target + "%"]
    }
}
