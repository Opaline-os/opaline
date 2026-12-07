pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

// The weather for the desktop widget and the dock, from Open-Meteo (free, no
// account, no key). It only asks when something is showing the weather.
// The place is the one in Settings, or else the city in the time zone name.
Singleton {
    id: root

    // something on screen wants the weather; nothing is fetched until then
    readonly property bool wanted: !Prefs.greeter && (Prefs.widgetWeather || Prefs.dockWeather)

    property string zone: ""
    property string zoneCity: ""
    readonly property string city: Prefs.weatherCity.trim() || root.zoneCity
    // Automatic: the language's own units, and with no language set (plain C)
    // Fahrenheit if the time zone is in the US
    readonly property bool usZone: /^(America\/(New_York|Chicago|Denver|Los_Angeles|Phoenix|Anchorage|Detroit|Boise|Juneau|Sitka|Nome|Adak|Yakutat|Metlakatla|Menominee|Indiana|Kentucky|North_Dakota)|Pacific\/Honolulu)/.test(root.zone)
    readonly property bool fahrenheit: Prefs.weatherUnits === "f" || (Prefs.weatherUnits === "auto" && (Qt.locale().measurementSystem === Locale.ImperialUSSystem || (Qt.locale().name === "C" && root.usZone)))

    // "" until the first answer arrives; "error" if it couldn't get one
    property string status: ""
    property string place: ""
    property int temperature: 0
    property int high: 0
    property int low: 0
    property int code: 0
    property bool day: true
    readonly property string summary: describe(code)
    readonly property var icon: iconFor(code, day)
    readonly property string degrees: temperature + "°"

    property real lat: NaN
    property real lon: NaN

    // Settings > Date and time calls this after the zone changes
    function readZone() {
        zoneReader.running = true;
    }
    Process {
        id: zoneReader
        running: !Prefs.greeter
        command: ["timedatectl", "show", "-p", "Timezone", "--value"]
        stdout: StdioCollector {
            // "America/North_Dakota/New_Salem" is in New Salem
            onStreamFinished: {
                const zone = text.trim();
                root.zone = zone;
                root.zoneCity = zone.includes("/") ? zone.split("/").pop().replace(/_/g, " ") : "";
            }
        }
    }

    onCityChanged: {
        lat = NaN;
        lon = NaN;
        refresh();
    }
    onFahrenheitChanged: refresh()
    onWantedChanged: refresh()

    Timer {
        // half-hourly is plenty for weather
        running: root.wanted
        repeat: true
        interval: 30 * 60 * 1000
        onTriggered: root.refresh()
    }
    // a little patience after a failure (no network yet, say) before trying again
    Timer {
        id: retry
        interval: 2 * 60 * 1000
        onTriggered: root.refresh()
    }

    function get(url, done) {
        const req = new XMLHttpRequest();
        req.onreadystatechange = () => {
            if (req.readyState !== XMLHttpRequest.DONE)
                return;
            let body = null;
            if (req.status === 200) {
                try {
                    body = JSON.parse(req.responseText);
                } catch (e) {
                    body = null;
                }
            }
            done(body);
        };
        req.open("GET", url);
        req.send();
    }

    function fail() {
        root.status = "error";
        retry.restart();
    }

    function refresh() {
        if (!root.wanted || root.city === "")
            return;
        if (isNaN(root.lat)) {
            get("https://geocoding-api.open-meteo.com/v1/search?count=1&name=" + encodeURIComponent(root.city), body => {
                const hit = body && body.results && body.results[0];
                if (!hit)
                    return root.fail();
                root.lat = hit.latitude;
                root.lon = hit.longitude;
                root.place = hit.name;
                root.fetch();
            });
        } else {
            fetch();
        }
    }

    function fetch() {
        get("https://api.open-meteo.com/v1/forecast?latitude=" + root.lat + "&longitude=" + root.lon + "&current=temperature_2m,weather_code,is_day&daily=temperature_2m_max,temperature_2m_min&forecast_days=1&timezone=auto" + (root.fahrenheit ? "&temperature_unit=fahrenheit" : ""), body => {
            if (!body || !body.current)
                return root.fail();
            root.temperature = Math.round(body.current.temperature_2m);
            root.code = body.current.weather_code;
            root.day = body.current.is_day === 1;
            root.high = Math.round(body.daily.temperature_2m_max[0]);
            root.low = Math.round(body.daily.temperature_2m_min[0]);
            root.status = "ok";
        });
    }

    // WMO weather codes, which is what Open-Meteo speaks
    function describe(c) {
        if (c === 0)
            return root.day ? "Clear" : "Clear night";
        if (c <= 2)
            return "A few clouds";
        if (c === 3)
            return "Cloudy";
        if (c <= 48)
            return "Foggy";
        if (c <= 57)
            return "Drizzle";
        if (c <= 67)
            return c >= 65 ? "Heavy rain" : "Rain";
        if (c <= 77)
            return "Snow";
        if (c <= 82)
            return "Showers";
        if (c <= 86)
            return "Snow showers";
        return "Thunderstorms";
    }

    function iconFor(c, isDay) {
        if (c === 0)
            return isDay ? Icons.sun : Icons.moon;
        if (c <= 3)
            return Icons.cloud;
        if (c <= 48)
            return Icons.fog;
        if (c <= 67 || (c >= 80 && c <= 82))
            return Icons.rain;
        if (c <= 77 || c <= 86)
            return Icons.snow;
        return Icons.storm;
    }
}
