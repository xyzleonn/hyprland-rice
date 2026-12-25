.pragma library
// The decisions of Warnings.qml, on their own so rice/tests/test_warnings.py can try them with node.

var day = 86400000;

// The rain of the next two hours out of an open-meteo forecast, if it is dry now:
// { kind, time: "15:00", chance } or null. age: milliseconds since it was loaded.
function rain(data, age) {
    if (!data?.current || !data.hourly || data.current.weather_code >= 51) return null;
    // the times are those of the city, so count on from its own clock
    const now = new Date(Date.parse(data.current.time + "Z") + age).toISOString().slice(0, 16);
    const h = data.hourly, first = h.time.findIndex(t => t > now);
    if (first < 0) return null;
    for (let i = first; i < Math.min(first + 2, h.time.length); i++) {
        const code = h.weather_code[i], chance = h.precipitation_probability[i];
        if (code >= 51 && chance >= 60)
            return { kind: code >= 95 ? "Thunderstorm" : (code >= 71 && code <= 77) || code === 85 || code === 86 ? "Snow" : "Rain", time: h.time[i].slice(11, 16), chance: chance };
    }
    return null;
}

// disks: [{ name, used, total }], told: { name: when }. Gives the full ones to tell about and the new told.
// Told again after a day, or when it was 2 points below the limit in between.
function full(disks, told, limit, now) {
    const kept = {}, warn = [];
    for (const name in told) if (now - told[name] < day) kept[name] = told[name];
    for (const d of disks) {
        if (!(d.total > 0)) continue;
        const percent = Math.ceil(100 * d.used / d.total); // as df rounds
        if (percent <= limit - 2) delete kept[d.name];
        else if (percent >= limit && !(d.name in kept)) {
            kept[d.name] = now;
            warn.push({ name: d.name, percent: percent, free: d.total - d.used });
        }
    }
    return { warn: warn, told: kept };
}

// state: { count, told }, temp in °C or null. warn: at the third check in a row at or above the limit,
// and again only after it was 5 degrees below.
function heat(state, temp, limit) {
    const known = temp !== null && temp > 0;
    const told = state.told && !(known && temp <= limit - 5);
    const count = known && temp >= limit ? state.count + 1 : 0;
    const warn = !told && count >= 3;
    return { count: count, told: told || warn, warn: warn };
}
