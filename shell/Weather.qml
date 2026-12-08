pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

// The weather for the Weather app, the desktop widget and the dock, from
// Open-Meteo (free, no account, no key). It only asks when something is
// showing the weather.
// The place is the one in Settings, or else the city in the time zone name.
Singleton {
    id: root

    // something on screen wants the weather; nothing is fetched until then
    readonly property bool wanted: !Prefs.greeter && (Prefs.widgetWeather || Prefs.dockWeather || ShellState.weatherOpen)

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

    // the rest is for the Weather app
    property int feels: 0
    property int humidity: 0
    property int wind: 0
    property int windFrom: 0
    property real pressure: 0
    property real uv: 0
    property int rainChance: 0
    property string sunrise: ""
    property string sunset: ""
    property date updated: new Date(0)
    // the next 24 hours: { label, temp, code, day, rain }
    property var hours: []
    // the next week: { label, code, high, low, rain }
    property var days: []
    readonly property string windUnit: fahrenheit ? "mph" : "km/h"

    // What the sky is doing, for the Weather app's live background:
    // clear, night, partly, partlyNight, cloudy, fog, drizzle, rain, snow,
    // storm. `preview` forces one (qs ipc call weather sky snow) so you can
    // see snow pile up in July.
    property string preview: ""
    readonly property string sky: preview !== "" ? preview : skyFor(code, day)
    // the summary, or what a previewed sky would be called
    readonly property string words: preview === "" ? summary : ({
            clear: "Clear",
            night: "Clear night",
            partly: "A few clouds",
            partlyNight: "A few clouds",
            cloudy: "Cloudy",
            fog: "Foggy",
            drizzle: "Drizzle",
            rain: "Rain",
            snow: "Snow",
            storm: "Thunderstorms"
        })[preview]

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
    onPreviewChanged: if (preview !== "" && !["clear", "night", "partly", "partlyNight", "cloudy", "fog", "drizzle", "rain", "snow", "storm"].includes(preview))
        preview = ""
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
        const units = root.fahrenheit ? "&temperature_unit=fahrenheit&wind_speed_unit=mph" : "";
        get("https://api.open-meteo.com/v1/forecast?latitude=" + root.lat + "&longitude=" + root.lon
            + "&current=temperature_2m,apparent_temperature,relative_humidity_2m,weather_code,is_day,wind_speed_10m,wind_direction_10m,pressure_msl"
            + "&hourly=temperature_2m,weather_code,precipitation_probability,is_day&forecast_hours=26"
            + "&daily=weather_code,temperature_2m_max,temperature_2m_min,precipitation_probability_max,sunrise,sunset,uv_index_max&forecast_days=7"
            + "&timezone=auto" + units, body => {
            if (!body || !body.current || !body.daily)
                return root.fail();
            const c = body.current;
            const d = body.daily;
            root.temperature = Math.round(c.temperature_2m);
            root.code = c.weather_code;
            root.day = c.is_day === 1;
            root.feels = Math.round(c.apparent_temperature);
            root.humidity = Math.round(c.relative_humidity_2m);
            root.wind = Math.round(c.wind_speed_10m);
            root.windFrom = Math.round(c.wind_direction_10m);
            root.pressure = c.pressure_msl || 0;
            root.high = Math.round(d.temperature_2m_max[0]);
            root.low = Math.round(d.temperature_2m_min[0]);
            root.rainChance = d.precipitation_probability_max[0] || 0;
            root.uv = d.uv_index_max[0] || 0;
            root.sunrise = root.clockText(d.sunrise[0]);
            root.sunset = root.clockText(d.sunset[0]);
            root.hours = root.readHours(body.hourly, c.time);
            root.days = d.time.map((t, i) => ({
                        label: i === 0 ? "Today" : Qt.formatDate(root.localDate(t), "ddd"),
                        code: d.weather_code[i],
                        high: Math.round(d.temperature_2m_max[i]),
                        low: Math.round(d.temperature_2m_min[i]),
                        rain: d.precipitation_probability_max[i] || 0
                    }));
            root.updated = new Date();
            root.status = "ok";
        });
    }

    // Open-Meteo gives times in the place's own zone with no offset
    // ("2026-12-08T13:00"), so read the numbers as they are instead of
    // letting Date shift them into this computer's zone.
    function localDate(t) {
        const n = t.split(/[-T:]/).map(Number);
        return new Date(n[0], n[1] - 1, n[2], n[3] || 0, n[4] || 0);
    }
    function clockText(t) {
        return t ? Qt.formatTime(localDate(t), Prefs.clock24h ? "HH:mm" : "h:mm AP") : "";
    }
    // from this hour on: "Now", then 2 PM, 3 PM... (or 14, 15 on a 24-hour clock)
    function readHours(h, now) {
        if (!h || !h.time)
            return [];
        const thisHour = now.slice(0, 13) + ":00";
        const first = Math.max(0, h.time.findIndex(t => t >= thisHour));
        return h.time.slice(first, first + 24).map((t, i) => ({
                    label: i === 0 ? "Now" : Qt.formatTime(localDate(t), Prefs.clock24h ? "HH" : "h AP"),
                    temp: Math.round(h.temperature_2m[first + i]),
                    code: h.weather_code[first + i],
                    day: h.is_day[first + i] === 1,
                    rain: h.precipitation_probability[first + i] || 0
                }));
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

    function skyFor(c, isDay) {
        if (c === 0)
            return isDay ? "clear" : "night";
        if (c <= 2)
            return isDay ? "partly" : "partlyNight";
        if (c === 3)
            return "cloudy";
        if (c <= 48)
            return "fog";
        if (c <= 57)
            return "drizzle";
        if (c <= 67 || (c >= 80 && c <= 82))
            return "rain";
        if (c <= 86)
            return "snow";
        return "storm";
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
