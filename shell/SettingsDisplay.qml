import QtQuick
import Quickshell
import Quickshell.Io

// Night Light, and how big and sharp each screen is.
SettingsPage {
    id: page
    title: "Display"

    property var monitors: []
    // a resolution change waiting to be kept, and what to go back to if not
    property string pendingOutput: ""
    property var pendingBefore: null
    property int countdown: 0

    function refresh() {
        lister.running = true;
    }
    Component.onCompleted: refresh()
    Process {
        id: lister
        command: ["hyprctl", "monitors", "-j"]
        stdout: StdioCollector {
            onStreamFinished: {
                try {
                    page.monitors = JSON.parse(text);
                } catch (e) {
                    page.monitors = [];
                }
            }
        }
    }

    function settingFor(name) {
        return Prefs.displays[name] || {};
    }
    function save(name, change) {
        const all = Object.assign({}, Prefs.displays);
        all[name] = Object.assign({}, all[name] || {}, change);
        Prefs.displays = all;
        reread.restart();
    }
    // Hyprland reloads a beat after settings are written; ask again after
    Timer {
        id: reread
        interval: 900
        onTriggered: page.refresh()
    }

    function setMode(monitor, mode) {
        pendingOutput = monitor.name;
        pendingBefore = Object.assign({}, settingFor(monitor.name));
        countdown = 15;
        save(monitor.name, {
            mode: mode
        });
    }
    function keep() {
        pendingOutput = "";
        countdown = 0;
    }
    function revert() {
        const all = Object.assign({}, Prefs.displays);
        if (pendingBefore && Object.keys(pendingBefore).length)
            all[pendingOutput] = pendingBefore;
        else
            delete all[pendingOutput];
        Prefs.displays = all;
        keep();
        reread.restart();
    }
    Timer {
        running: page.countdown > 0
        interval: 1000
        repeat: true
        onTriggered: {
            page.countdown -= 1;
            if (page.countdown === 0)
                page.revert();
        }
    }
    Component.onDestruction: if (pendingOutput) revert()

    // --- night light -------------------------------------------------------
    SettingsLabel {
        text: "Night Light"
    }
    Segmented {
        width: page.bodyWidth
        options: [
            {
                label: "Off",
                value: "off"
            },
            {
                label: "Evenings",
                value: "evening"
            },
            {
                label: "Always",
                value: "always"
            }
        ]
        current: Prefs.nightLight
        onPicked: value => Prefs.nightLight = value
    }
    SettingSlider {
        width: page.bodyWidth
        visible: Prefs.nightLight !== "off"
        icon: Icons.moon
        // 5500 K is barely warm, 3000 K is candlelight
        value: (5500 - Prefs.nightWarmth) / 2500
        note: Prefs.nightWarmth > 4700 ? "A little warm" : Prefs.nightWarmth > 3800 ? "Warm" : "Very warm"
        onMoved: v => Prefs.nightWarmth = Math.round((5500 - v * 2500) / 100) * 100
    }
    Text {
        visible: Prefs.nightLight === "evening"
        width: page.bodyWidth
        wrapMode: Text.Wrap
        text: NightLight.active ? "On now, until 7 am." : "Comes on at 9 pm and goes off at 7 am."
        color: Theme.ink2
        font.family: Theme.font
        font.pixelSize: 12
        font.weight: Font.Medium
    }

    // --- screens -----------------------------------------------------------
    Repeater {
        model: page.monitors
        delegate: Column {
            id: screen
            required property var modelData
            required property int index
            readonly property var setting: page.settingFor(modelData.name)
            readonly property string currentMode: modelData.width + "x" + modelData.height + "@" + Math.round(modelData.refreshRate)
            // one entry per resolution, at its best refresh rate, biggest first
            readonly property var modes: {
                const best = {};
                for (const m of modelData.availableModes || []) {
                    const match = /^(\d+)x(\d+)@([\d.]+)Hz$/.exec(m);
                    if (!match)
                        continue;
                    const key = match[1] + "x" + match[2];
                    const hz = Math.round(parseFloat(match[3]));
                    if (!best[key] || best[key].hz < hz)
                        best[key] = {
                            w: +match[1],
                            h: +match[2],
                            hz: hz
                        };
                }
                return Object.values(best).sort((a, b) => b.w * b.h - a.w * a.h).slice(0, 6);
            }

            width: page.bodyWidth
            spacing: 10

            SettingsLabel {
                width: parent.width
                elide: Text.ElideRight
                text: (page.monitors.length > 1 ? "Screen " + (screen.index + 1) + " · " : "Screen · ") + (screen.modelData.model || screen.modelData.name)
            }

            Text {
                text: "Size of everything"
                color: Theme.ink
                font.family: Theme.font
                font.pixelSize: 13
                font.weight: Font.Bold
            }
            Segmented {
                width: parent.width
                options: [1, 1.25, 1.5, 1.75, 2].map(s => ({
                            label: Math.round(s * 100) + "%",
                            value: s
                        }))
                current: [1, 1.25, 1.5, 1.75, 2].reduce((a, b) => Math.abs(b - screen.modelData.scale) < Math.abs(a - screen.modelData.scale) ? b : a)
                onPicked: value => page.save(screen.modelData.name, {
                        scale: value
                    })
            }

            Text {
                text: "Resolution"
                color: Theme.ink
                font.family: Theme.font
                font.pixelSize: 13
                font.weight: Font.Bold
            }
            Flow {
                width: parent.width
                spacing: 8
                Repeater {
                    model: screen.modes
                    delegate: Rectangle {
                        id: chip
                        required property var modelData
                        required property int index
                        readonly property string mode: modelData.w + "x" + modelData.h + "@" + modelData.hz
                        readonly property bool current: modelData.w === screen.modelData.width && modelData.h === screen.modelData.height
                        width: chipText.implicitWidth + 24
                        height: 34
                        radius: 10
                        color: current ? Theme.alpha(Theme.accent, 0.14) : Theme.surface(chipHover.hovered ? 0.85 : 0.7)
                        border.color: current ? Theme.alpha(Theme.accent, 0.5) : Theme.edge(0.9)
                        Text {
                            id: chipText
                            anchors.centerIn: parent
                            text: chip.modelData.w + " × " + chip.modelData.h + (chip.index === 0 ? "  (best)" : "")
                            color: chip.current ? Theme.accent : Theme.ink
                            font.family: Theme.font
                            font.pixelSize: 12
                            font.weight: chip.current ? Font.ExtraBold : Font.Bold
                        }
                        HoverHandler {
                            id: chipHover
                            cursorShape: Qt.PointingHandCursor
                        }
                        TapHandler {
                            enabled: !chip.current && page.pendingOutput === ""
                            onTapped: page.setMode(screen.modelData, chip.mode)
                        }
                    }
                }
            }

            // did the new resolution come out alright?
            Rectangle {
                visible: page.pendingOutput === screen.modelData.name
                width: parent.width
                height: 92
                radius: 14
                color: Theme.surface(0.85)
                border.color: Theme.alpha(Theme.accent, 0.4)
                Text {
                    x: 14
                    y: 12
                    width: parent.width - 28
                    wrapMode: Text.Wrap
                    text: "Keep this resolution? Going back in " + page.countdown + " s."
                    color: Theme.ink
                    font.family: Theme.font
                    font.pixelSize: 13
                    font.weight: Font.Bold
                }
                Row {
                    x: 14
                    anchors.bottom: parent.bottom
                    anchors.bottomMargin: 12
                    spacing: 8
                    SmallButton {
                        text: "Keep it"
                        onClicked: page.keep()
                    }
                    SmallButton {
                        text: "Go back"
                        onClicked: page.revert()
                    }
                }
            }
        }
    }
}
