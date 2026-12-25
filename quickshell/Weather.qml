pragma Singleton
import Quickshell
import Quickshell.Io
import QtQuick

// Forecast from open-meteo.com (no account needed). Nothing is requested until a place is set.
Singleton {
    id: root
    readonly property bool configured: Config.s.placeName !== ""
    property var data: null
    property string error: ""
    property real updated: 0
    property var places: []
    readonly property string unit: Config.s.celsius ? "°C" : "°F"

    readonly property var codes: ({
        0: ["󰖙", "Clear"], 1: ["󰖙", "Mostly clear"], 2: ["󰖕", "Partly cloudy"], 3: ["󰖐", "Cloudy"],
        45: ["󰖑", "Fog"], 48: ["󰖑", "Icy fog"],
        51: ["󰖗", "Light drizzle"], 53: ["󰖗", "Drizzle"], 55: ["󰖗", "Heavy drizzle"], 56: ["󰙿", "Freezing drizzle"], 57: ["󰙿", "Freezing drizzle"],
        61: ["󰖗", "Light rain"], 63: ["󰖗", "Rain"], 65: ["󰖖", "Heavy rain"], 66: ["󰙿", "Freezing rain"], 67: ["󰙿", "Freezing rain"],
        71: ["󰖘", "Light snow"], 73: ["󰖘", "Snow"], 75: ["󰼶", "Heavy snow"], 77: ["󰖘", "Snow grains"],
        80: ["󰖗", "Light showers"], 81: ["󰖗", "Showers"], 82: ["󰖖", "Heavy showers"], 85: ["󰖘", "Snow showers"], 86: ["󰼶", "Snow showers"],
        95: ["󰖓", "Thunderstorm"], 96: ["󰙾", "Thunderstorm, hail"], 99: ["󰙾", "Thunderstorm, hail"]
    })
    function icon(code, day) { return day === 0 && code <= 1 ? "󰖔" : day === 0 && code === 2 ? "󰼱" : codes[code]?.[0] ?? "󰖐"; }
    function text(code) { return codes[code]?.[1] ?? "Unknown"; }
    function deg(t) { return Math.round(t) + "°"; }

    function load(force) {
        if (!configured || get.running || (!force && Date.now() - updated < 600000)) return;
        const q = `latitude=${Config.s.placeLat}&longitude=${Config.s.placeLon}`
            + "&current=temperature_2m,apparent_temperature,relative_humidity_2m,is_day,weather_code,wind_speed_10m"
            + "&hourly=temperature_2m,weather_code,is_day,precipitation_probability"
            + "&daily=weather_code,temperature_2m_max,temperature_2m_min,precipitation_probability_max,sunrise,sunset"
            + "&timezone=auto&forecast_days=6" + (Config.s.celsius ? "" : "&temperature_unit=fahrenheit");
        get.exec(["curl", "-sf", "--max-time", "15", "https://api.open-meteo.com/v1/forecast?" + q]);
    }
    function search(name) {
        if (name.trim().length < 2) { places = []; return; }
        find.exec(["curl", "-sf", "--max-time", "10", "-G", "https://geocoding-api.open-meteo.com/v1/search",
            "--data-urlencode", "name=" + name.trim(), "-d", "count=6", "-d", "language=en"]);
    }
    function pick(p) {
        Config.set("placeLat", p.latitude);
        Config.set("placeLon", p.longitude);
        Config.set("placeName", p.name);
        places = [];
        data = null;
        load(true);
    }

    // the next 8 hours
    readonly property var hours: {
        if (!data) return [];
        const start = Math.max(0, data.hourly.time.findIndex(t => t > data.current.time));
        return data.hourly.time.slice(start, start + 8).map((t, i) => ({
            time: t.slice(11, 16), temp: data.hourly.temperature_2m[start + i],
            code: data.hourly.weather_code[start + i], day: data.hourly.is_day[start + i]
        }));
    }
    readonly property var days: !data ? [] : data.daily.time.slice(1).map((t, i) => ({
        date: new Date(t + "T12:00"), code: data.daily.weather_code[i + 1],
        max: data.daily.temperature_2m_max[i + 1], min: data.daily.temperature_2m_min[i + 1],
        rain: data.daily.precipitation_probability_max[i + 1]
    }))

    Process {
        id: get
        stdout: StdioCollector {
            onStreamFinished: {
                try {
                    const d = JSON.parse(text);
                    if (!d.current) throw "empty";
                    root.data = d;
                    root.updated = Date.now();
                    root.error = "";
                    root.tries = 0;
                } catch (e) { root.error = "Could not load the weather."; again.interval = Math.min(1800, 15 * 2 ** root.tries++) * 1000; again.restart(); }
            }
        }
    }
    Process {
        id: find
        stdout: StdioCollector {
            onStreamFinished: { try { root.places = JSON.parse(text).results ?? []; } catch (e) { root.places = []; } }
        }
    }
    // After login the network may not be there yet: again after 15 s, 30 s, 1 min and so on.
    property int tries: 0
    Timer { id: again; onTriggered: root.load(true) }
    Timer { interval: 1800000; repeat: true; running: root.configured; triggeredOnStart: true; onTriggered: root.load(true) }
}
