import QtQuick
import Quickshell
import Quickshell.Io

// A virtual machine's screen starts at 1280 × 800, which the Mac then
// stretches to fill its window, so every letter comes out soft. The first time
// Opaline finds one with nothing picked for it, it picks 4K at 200%: the same
// size on screen, but one dot here is one dot there. Saved like any choice in
// Settings > Display, and only once, so going back sticks.
//
// Not when the CPU does the drawing (no graphics acceleration): four times the
// dots would make everything crawl.
Scope {
    Process {
        running: !Prefs.greeter && !Prefs.sharpScreenDone && !Theme.lite
        command: ["hyprctl", "monitors", "-j"]
        stdout: StdioCollector {
            onStreamFinished: {
                let monitors = [];
                try {
                    monitors = JSON.parse(text);
                } catch (e) {
                    return;
                }
                const virtual = monitors.filter(m => m.name.startsWith("Virtual-"));
                if (!virtual.length)
                    return;
                const all = Object.assign({}, Prefs.displays);
                for (const m of virtual) {
                    const uhd = (m.availableModes || []).find(x => /^3840x2160@(60|59\.9)/.test(x));
                    if (all[m.name] || !uhd)
                        continue;
                    all[m.name] = {
                        mode: "3840x2160@" + Math.round(parseFloat(uhd.split("@")[1])),
                        scale: 2
                    };
                }
                Prefs.displays = all;
                Prefs.sharpScreenDone = true;
            }
        }
    }
}
