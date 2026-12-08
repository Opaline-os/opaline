pragma Singleton
import QtQuick
import Quickshell

// Everything in the Weather app that rain can land on (WeatherLedge registers
// itself here) and what the sky is doing, shared with the falling weather.
Singleton {
    // plain list, read once a frame by WeatherFx; nothing binds to it
    property var ledges: []

    // the Weather app's sky, or a preview of another one
    readonly property string sky: Weather.sky
    readonly property bool raining: sky === "rain" || sky === "drizzle" || sky === "storm"
    readonly property bool snowing: sky === "snow"

    // night skies for everything but the clear/partly ones, which say so themselves
    readonly property bool night: sky === "night" || sky === "partlyNight" || (!Weather.day && Weather.preview === "" && sky !== "clear" && sky !== "partly")

    // [top, bottom] of the sky, and whether it's bright enough for dark text
    readonly property var palette: {
        if (night) {
            switch (sky) {
            case "night":
                return ["#0a1530", "#25406b", false];
            case "partlyNight":
                return ["#111c33", "#34496b", false];
            case "snow":
                return ["#263245", "#55657c", false];
            case "storm":
                return ["#0d1219", "#2a3442", false];
            case "fog":
                return ["#2a323d", "#4f5966", false];
            default:
                return ["#151c27", "#364354", false];
            }
        }
        switch (sky) {
        case "clear":
            return ["#2f86ea", "#9fd2ff", false];
        case "partly":
            return ["#3f8ddf", "#b4d8f6", false];
        case "cloudy":
            return ["#7d92aa", "#c3cfdc", false];
        case "fog":
            return ["#aab6c2", "#e2e7ec", true];
        case "drizzle":
            return ["#6f8299", "#aebccb", false];
        case "rain":
            return ["#4f6178", "#8d9db0", false];
        case "storm":
            return ["#263040", "#5a6678", false];
        case "snow":
            return ["#9fb0c2", "#e6ecf2", true];
        default:
            return ["#2f86ea", "#9fd2ff", false];
        }
    }
    readonly property color top: palette[0]
    readonly property color bottom: palette[1]
    readonly property bool bright: palette[2]

    // text and glass that read well on this sky
    readonly property color ink: bright ? "#17212d" : "#ffffff"
    readonly property color ink2: bright ? Qt.rgba(23 / 255, 33 / 255, 45 / 255, 0.66) : Qt.rgba(1, 1, 1, 0.74)
    readonly property color glass: Theme.solid ? (bright ? Qt.rgba(1, 1, 1, 0.82) : Qt.rgba(18 / 255, 26 / 255, 38 / 255, 0.72)) : (bright ? Qt.rgba(1, 1, 1, 0.4) : Qt.rgba(1, 1, 1, 0.13))
    readonly property color rim: bright ? Qt.rgba(1, 1, 1, 0.75) : Qt.rgba(1, 1, 1, 0.22)
    readonly property color wet: bright ? "#1d6fd1" : "#d2ecff"

    function add(ledge) {
        if (ledges.indexOf(ledge) < 0)
            ledges.push(ledge);
    }
    function remove(ledge) {
        const i = ledges.indexOf(ledge);
        if (i >= 0)
            ledges.splice(i, 1);
    }
}
