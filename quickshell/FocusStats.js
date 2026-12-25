.pragma library
// Dates and sums for Focus.qml. A day is "yyyy-MM-dd" in local time, `days` maps it to the minutes worked.

function key(date) { return date.getFullYear() + "-" + String(date.getMonth() + 1).padStart(2, "0") + "-" + String(date.getDate()).padStart(2, "0"); }
// noon, so that the change of the clock in spring and autumn does not move the day
function date(day) { const p = day.split("-"); return new Date(Number(p[0]), Number(p[1]) - 1, Number(p[2]), 12); }
function back(day, n) { const d = date(day); d.setDate(d.getDate() - n); return key(d); }
function at(days, day) { return Number((days || {})[day]) || 0; }

// a copy with the minutes added, only the last 60 days stay
function add(days, day, minutes) {
    const first = back(day, 59), out = {};
    for (const k in days || {}) if (k >= first) out[k] = days[k];
    out[day] = Math.round((at(out, day) + minutes) * 100) / 100;
    return out;
}
// since Monday
function week(days, today) {
    let sum = 0;
    for (let i = (date(today).getDay() + 6) % 7; i >= 0; i--) sum += at(days, back(today, i));
    return sum;
}
function last7(days, today) {
    const names = ["Sun", "Mon", "Tue", "Wed", "Thu", "Fri", "Sat"];
    return [6, 5, 4, 3, 2, 1, 0].map(i => ({ label: names[date(back(today, i)).getDay()], minutes: Math.floor(at(days, back(today, i))), today: i === 0 }));
}
// days in a row with a minute or more, today may still be empty
function streak(days, today) {
    const first = at(days, today) >= 1 ? 0 : 1;
    let n = 0;
    while (at(days, back(today, first + n)) >= 1) n++;
    return n;
}
function text(minutes) {
    const all = Math.floor(minutes), h = Math.floor(all / 60), m = all % 60;
    return !h ? m + " min" : m ? h + " h " + m + " min" : h + " h";
}
// seconds of a phase that are over, never more than its length, also after sleep
function worked(length, endsAt, now) { return Math.max(0, Math.min(length, length - (endsAt - now) / 1000)); }
