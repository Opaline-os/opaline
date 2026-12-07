pragma Singleton
import QtQuick
import Quickshell

// Every color and size the shell uses, lifted from mockup/desktop-light.html.
Singleton {
    readonly property color accent: Prefs.accent
    // the lighter accent used on dark glass (running-app dot, active states)
    readonly property color accentOnDark: Qt.lighter(accent, 1.55)

    // Light or dark. "auto" goes dark with the evening, on the same 9 pm to
    // 7 am clock Night Light uses.
    readonly property bool dark: Prefs.appearance === "dark" || (Prefs.appearance === "auto" && NightLight.evening)

    readonly property color ink: dark ? "#eef2f7" : "#16202b"
    readonly property color ink2: dark ? "#a9b4c2" : "#566474"
    readonly property color ink3: dark ? "#76828f" : "#8b97a4"
    readonly property color line: wash(0.08)
    readonly property color danger: dark ? "#ff7a7f" : "#d63c42"

    // Light frost for panels and rows: white in light mode, a cool slate in
    // dark. `a` is how solid it is, in light-mode terms.
    function surface(a) {
        return dark ? Qt.rgba(58 / 255, 68 / 255, 82 / 255, a * 0.72) : Qt.rgba(1, 1, 1, a);
    }
    // the bright hairline along an edge
    function edge(a) {
        return dark ? Qt.rgba(1, 1, 1, a * 0.13) : Qt.rgba(1, 1, 1, a);
    }
    // a faint tint of the text color, for pressed states and tracks
    function wash(a) {
        return dark ? Qt.rgba(1, 1, 1, a * 1.15) : Qt.rgba(22 / 255, 32 / 255, 43 / 255, a);
    }

    readonly property color onSmoke: "#f4f7fb"
    readonly property color onSmoke2: Qt.rgba(244 / 255, 247 / 255, 251 / 255, 0.66)
    readonly property color onSmoke3: Qt.rgba(244 / 255, 247 / 255, 251 / 255, 0.6)

    readonly property color playing: "#7ee2b8"

    readonly property string font: "Plus Jakarta Sans"

    // "Reduce transparency" makes the glass nearly opaque instead of see-through.
    readonly property bool solid: Prefs.reduceTransparency

    // Low-power mode, decided by opaline-session: no GPU, so skip the
    // offscreen shadow layers that make software rendering crawl.
    readonly property bool lite: Quickshell.env("OPALINE_LITE") === "1"

    // Swatches offered in settings. Names match libadwaita's accent names,
    // so GTK apps can follow along.
    readonly property var accents: [
        { name: "blue", color: "#1f7aec" },
        { name: "teal", color: "#119eb4" },
        { name: "green", color: "#1fb37f" },
        { name: "yellow", color: "#e9a400" },
        { name: "orange", color: "#f2741d" },
        { name: "red", color: "#e5484d" },
        { name: "pink", color: "#e3266f" },
        { name: "purple", color: "#8b5cf6" },
        { name: "slate", color: "#5b6778" }
    ]

    function alpha(c, a) {
        return Qt.rgba(c.r, c.g, c.b, a);
    }
}
