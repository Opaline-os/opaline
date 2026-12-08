pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

// User preferences, kept in ~/.config/opaline/settings.json. Edits from the
// shell write straight back; edits to the file by hand are picked up live.
Singleton {
    id: root

    readonly property string dir: (Quickshell.env("XDG_CONFIG_HOME") || (Quickshell.env("HOME") + "/.config")) + "/opaline"
    // The login screen borrows these components but has no settings of its own:
    // it keeps the defaults in memory and never writes a file.
    readonly property bool greeter: Quickshell.env("OPALINE_GREETER") === "1"

    property alias accent: json.accent
    // "light", "dark" or "auto"
    property alias appearance: json.appearance
    property alias autoArrange: json.autoArrange
    // which side of a window's title bar its buttons sit on: "left" or "right"
    property alias windowButtons: json.windowButtons
    property alias reduceTransparency: json.reduceTransparency
    property alias doNotDisturb: json.doNotDisturb
    property alias clock24h: json.clock24h
    property alias uiSounds: json.uiSounds
    property alias pinned: json.pinned
    property alias wallpaper: json.wallpaper
    // "off", "evening" (9 pm to 7 am) or "always"
    property alias nightLight: json.nightLight
    property alias nightWarmth: json.nightWarmth
    // minutes; 0 means never
    property alias lockAfter: json.lockAfter
    property alias sleepAfter: json.sleepAfter
    // switch to battery saver at this charge (percent); 0 turns that off
    property alias batterySaverAt: json.batterySaverAt
    // per screen, by connector name: { "eDP-1": { mode: "2880x1800@120", scale: 1.5 } }
    property alias displays: json.displays
    property alias recentEmoji: json.recentEmoji
    // a virtual machine's screen got its sharp first-time size (SharpScreen.qml)
    property alias sharpScreenDone: json.sharpScreenDone

    // mouse and touchpad. pointerSpeed runs from -1 (slow) to 1 (fast)
    property alias pointerSpeed: json.pointerSpeed
    property alias pointerAccel: json.pointerAccel
    property alias mouseNaturalScroll: json.mouseNaturalScroll
    property alias touchpadNaturalScroll: json.touchpadNaturalScroll
    // how far one notch or swipe scrolls, 1 being normal
    property alias scrollSpeed: json.scrollSpeed
    property alias smoothScroll: json.smoothScroll
    property alias leftHanded: json.leftHanded
    property alias tapToClick: json.tapToClick
    property alias ignoreTouchpadWhileTyping: json.ignoreTouchpadWhileTyping
    property alias cursorSize: json.cursorSize
    // keyboard: delay before a held key repeats (ms), then repeats per second
    property alias repeatDelay: json.repeatDelay
    property alias repeatRate: json.repeatRate
    property alias keyboardLayout: json.keyboardLayout

    // widgets on the desktop ("left" or "right" top corner) and in the dock
    property alias widgetClock: json.widgetClock
    property alias widgetDate: json.widgetDate
    property alias widgetWeather: json.widgetWeather
    property alias widgetCorner: json.widgetCorner
    property alias dockClock: json.dockClock
    property alias dockDate: json.dockDate
    property alias dockWeather: json.dockWeather
    // 1 is normal; Settings offers 0.75 to 1.5
    property alias dockSize: json.dockSize
    // empty means the city in the time zone; units are "auto", "c" or "f"
    property alias weatherCity: json.weatherCity
    property alias weatherUnits: json.weatherUnits

    // Settings > Advanced; /usr/libexec/opaline/error-watch reads it straight from the file
    property alias errorHelp: json.errorHelp

    FileView {
        id: file
        path: root.greeter ? "" : root.dir + "/settings.json"
        blockLoading: true
        watchChanges: true
        onFileChanged: reload()
        onAdapterUpdated: if (!root.greeter) writeAdapter()
        onLoadFailed: error => {
            if (error === FileViewError.FileNotFound && !root.greeter)
                writeAdapter();
        }

        JsonAdapter {
            id: json
            property string accent: "#1f7aec"
            property string appearance: "light"
            property bool autoArrange: false
            property string windowButtons: "right"
            property bool reduceTransparency: false
            property bool doNotDisturb: false
            property bool clock24h: false
            property bool uiSounds: true
            property string wallpaper: "/usr/share/backgrounds/opaline/swell.png"
            property string nightLight: "off"
            property int nightWarmth: 4200
            property int lockAfter: 10
            property int sleepAfter: 20
            property int batterySaverAt: 20
            property var displays: ({})
            property var recentEmoji: []
            property bool sharpScreenDone: false
            property real pointerSpeed: 0
            property bool pointerAccel: true
            property bool mouseNaturalScroll: false
            property bool touchpadNaturalScroll: true
            property real scrollSpeed: 1
            property bool smoothScroll: true
            property bool leftHanded: false
            property bool tapToClick: true
            property bool ignoreTouchpadWhileTyping: true
            property int cursorSize: 24
            property int repeatDelay: 500
            property int repeatRate: 30
            property string keyboardLayout: "us"
            property bool widgetClock: true
            property bool widgetDate: true
            property bool widgetWeather: true
            property string widgetCorner: "left"
            property bool dockClock: true
            property bool dockDate: true
            property bool dockWeather: false
            property real dockSize: 1
            property string weatherCity: ""
            property string weatherUnits: "auto"
            property bool errorHelp: true
            property var pinned: ["org.gnome.Nautilus", "opaline-music", "org.gnome.Calculator", "org.gnome.Loupe", "org.mozilla.firefox", "org.gnome.Geary", "org.gnome.Software", "org.gnome.Ptyxis", "opaline-settings"]
        }
    }

    // The compositor and GTK can't read this file, so a small helper mirrors the
    // bits they care about. Debounced so dragging through swatches doesn't spam it.
    Timer {
        id: applyLater
        interval: 160
        onTriggered: if (!root.greeter) apply.running = true
    }
    Process {
        id: apply
        command: ["opaline-apply"]
    }
    // for things that change without a setting changing (auto dark mode at 9 pm)
    function applyNow() {
        applyLater.restart();
    }
    onAccentChanged: applyLater.restart()
    onAppearanceChanged: applyLater.restart()
    onAutoArrangeChanged: applyLater.restart()
    onWindowButtonsChanged: applyLater.restart()
    onReduceTransparencyChanged: applyLater.restart()
    onLockAfterChanged: applyLater.restart()
    onSleepAfterChanged: applyLater.restart()
    onDisplaysChanged: applyLater.restart()
    onPointerSpeedChanged: applyLater.restart()
    onPointerAccelChanged: applyLater.restart()
    onMouseNaturalScrollChanged: applyLater.restart()
    onTouchpadNaturalScrollChanged: applyLater.restart()
    onScrollSpeedChanged: applyLater.restart()
    onSmoothScrollChanged: applyLater.restart()
    onLeftHandedChanged: applyLater.restart()
    onTapToClickChanged: applyLater.restart()
    onIgnoreTouchpadWhileTypingChanged: applyLater.restart()
    onCursorSizeChanged: applyLater.restart()
    onRepeatDelayChanged: applyLater.restart()
    onRepeatRateChanged: applyLater.restart()
    onKeyboardLayoutChanged: applyLater.restart()
    Component.onCompleted: applyLater.restart()

    // GNOME Music isn't in the image any more; a dock that still has it
    // pinned gets ours in the same spot
    onPinnedChanged: if (pinned && pinned.includes("org.gnome.Music"))
        pinned = pinned.map(id => id === "org.gnome.Music" ? "opaline-music" : id)
}
