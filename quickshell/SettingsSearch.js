.pragma library
// How the search of the settings window finds things. Without anything of Qt in it, so it can be tested alone.

// Words that mean the same, other languages included. The first ones are how the settings say it.
const same = [
    "bar panel leiste topbar menubar statusbar waybar balken", "dock taskbar hotbar taskleiste", "wallpaper picture background hintergrund hintergrundbild bild tapete",
    "color colors farbe farben", "accent akzent akzentfarbe", "theme look style design aussehen stil", "dark light dunkel hell dunkelmodus nachtmodus",
    "transparency opacity clear glass transparenz durchsichtig deckkraft durchsichtigkeit", "blur unscharf unscharfe weichzeichnen verschwommen",
    "round corners rounding radius rund ecken abgerundet eckig", "gaps spacing room margin padding space distance abstand abstande lucke lucken rand platz",
    "border outline frame rahmen rand umrandung", "shadow schatten", "animation animations motion effect effekt bewegung", "speed fast slow geschwindigkeit schnell langsam tempo",
    "font typeface letters schrift schriftart text", "cursor pointer mauszeiger zeiger", "size height big small grosse hohe gross klein", "length width lange breite",
    "position place side seite ort stelle oben unten links rechts", "hide autohide verstecken ausblenden verbergen", "show visible zeigen anzeigen einblenden",
    "monitor monitors display displays screen bildschirm bildschirme anzeige", "resolution auflosung", "scaling scale zoom skalierung skalieren", "rotation rotate portrait drehen hochkant drehung", "refresh hz hertz fps vrr gsync freesync bildwiederholrate",
    "keyboard layout tastatur", "shortcut shortcuts keybinds hotkeys keys tastenkurzel kurzel tasten tastenkombination", "mouse maus", "acceleration beschleunigung", "umlauts umlaute german deutsch",
    "volume sound audio loudness laut lautstarke ton klang", "microphone mic mikrofon mikro", "equalizer eq bass treble hohen", "music song player musik lied", "lyrics songtext liedtext",
    "network internet wifi wi-fi wlan lan netzwerk verbindung connections", "vpn", "bluetooth headphones kopfhorer",
    "notification notifications popup toast benachrichtigung benachrichtigungen meldung meldungen", "mute muted silent stumm stummschalten", "disturb dnd storen", "focus pomodoro fokus konzentration", "game games gaming spiel spiele",
    "night warm warmth nachtlicht blaulicht blaufilter warme", "sunset sunrise sonnenuntergang sonnenaufgang", "weather wetter", "temperature temperatur celsius fahrenheit", "city location stadt standort ort", "rain regen",
    "calendar kalender events termin termine", "reminder remind erinnerung erinnern", "lock sperren sperre sperrbildschirm lockscreen", "sleep suspend standby schlafen ruhezustand energie", "off ausschalten aus",
    "avatar profile face profilbild", "login anmeldung anmelden autologin", "password passwort kennwort", "autostart startup start starten", "terminal konsole console shell", "browser web", "files folders dateien ordner dateimanager",
    "launcher search suche suchen spotlight raycast starter", "apps app programs programm programme anwendung anwendungen", "workspace workspaces desktop arbeitsflache arbeitsflachen", "window windows fenster", "rule rules regel regeln", "floating schwebend",
    "clock time uhr uhrzeit zeit", "date datum", "seconds sekunden", "pet cat rabbit dino haustier tier katze hase", "icon icons symbol symbole", "tray status", "percentage percent prozent",
    "update updates upgrade aktualisieren aktualisierung", "backup save github sichern sicherung speichern", "disk space storage festplatte speicher speicherplatz", "clean cleanup cache trash aufraumen papierkorb loschen", "warning warnings warnung warnungen", "heat hot hitze heiss",
    "recording record video aufnahme aufnehmen aufzeichnen", "clip clips replay highlight", "screenshot bildschirmfoto", "restart reboot reload neustart neustarten", "reset default zurucksetzen standard", "profile profiles profil profile", "session sitzung", "claude ai ki"
];
const filler = ["the", "a", "an", "of", "my", "how", "to", "do", "i", "in", "on", "for", "and", "change", "set", "setting", "settings", "make", "der", "die", "das", "den", "dem", "ein", "eine", "im", "am", "vom", "von", "zu", "und", "fur", "wie", "ich", "man", "mein", "meine", "andern", "andere", "einstellen", "einstellung", "einstellungen", "machen", "kann"];

// lower case, without accents: Größe, Groesse and grosse are the same
function plain(text) {
    return String(text).toLowerCase().replace(/ß/g, "ss").normalize("NFD").replace(/[\u0300-\u036f]/g, "").replace(/ae/g, "a").replace(/oe/g, "o").replace(/ue/g, "u");
}
function words(text) { return plain(text).split(/[^a-z0-9%]+/).filter(w => w); }
const groups = same.map(line => [...new Set(line.split(" ").map(plain))]);
const skip = filler.map(plain);

// how many letters are wrong, missing, extra or swapped; stops counting above max
function typos(a, b, max) {
    if (Math.abs(a.length - b.length) > max) return max + 1;
    let before = [], last = Array.from({ length: b.length + 1 }, (_, i) => i);
    for (let i = 1; i <= a.length; i++) {
        const row = [i];
        for (let j = 1; j <= b.length; j++) {
            row[j] = Math.min(last[j] + 1, row[j - 1] + 1, last[j - 1] + (a[i - 1] === b[j - 1] ? 0 : 1));
            if (i > 1 && j > 1 && a[i - 1] === b[j - 2] && a[i - 2] === b[j - 1]) row[j] = Math.min(row[j], before[j - 2] + 1);
        }
        before = last; last = row;
    }
    return last[b.length];
}
// 1 is the word itself, 0 is nothing like it
function alike(typed, word) {
    if (typed === word) return 1;
    if (word.startsWith(typed)) return 0.85;
    if (typed.length > 2 && word.includes(typed)) return 0.6;
    // the first letter is hardly ever the wrong one
    if (typed.length < 3 || typed[0] !== word[0]) return 0;
    if (typed.length === 3) return word.length === 4 && typos(typed, word, 1) <= 1 ? 0.5 : 0;
    const max = typed.length > 7 ? 2 : 1;
    if (word.length > 3 && typos(typed, word, max) <= max) return 0.55;
    return typed.length > 4 && word.length > typed.length && typos(typed, word.slice(0, typed.length), 1) <= 1 ? 0.45 : 0;
}
// what else somebody may mean by a word: { word: how sure }
function meant(typed) {
    const all = {};
    for (const g of groups) {
        let sure = 0;
        for (const w of g) {
            // the start of a longer word counts too, and so does a part of a German compound such as Eckenradius
            const s = typed === w ? 0.8 : typed.length > 3 && w.startsWith(typed) ? 0.65 : w.length > 3 && typed.length > w.length && typed.includes(w) ? 0.55 : typed.length > 4 && alike(typed, w) >= 0.55 ? 0.45 : 0;
            sure = Math.max(sure, s);
        }
        if (sure) for (const w of g) all[w] = Math.max(all[w] ?? 0, sure);
    }
    return all;
}

// QML has no matchAll
function matches(what, text) {
    const all = [];
    for (let m = what.exec(text); m; m = what.exec(text)) all.push(m);
    return all;
}
// Takes a page apart: { title, titles, hint, section, words }. Reads the file itself, so nothing has to be listed twice.
// Titles that are only known while the page is open, such as the name of a monitor, are left out.
function read(source) {
    const list = [];
    let section = "", now = null;
    const literals = text => matches(/"((?:[^"\\]|\\.)*)"/g, text).map(m => m[1]).filter(t => /[a-z]/i.test(t));
    // up to the ; or the end of the line, but not inside of a text
    const value = from => source.slice(from).match(/^(?:"(?:[^"\\]|\\.)*"|[^;"\n])*/)[0];
    for (const m of matches(/\b(Section|Setting\w*|Default|Level) \{|\b(title|hint|text): /g, source)) {
        if (m[1]) { now = { kind: m[1], title: "", titles: [], hint: "", words: "", section: m[1] === "Section" ? "" : section }; if (m[1] === "Section") section = ""; list.push(now); continue; }
        if (!now) continue;
        const found = literals(value(m.index + m[0].length));
        if (m[2] === "title") {
            if (now.titles.length || now.named) { now.words += " " + found.join(" "); continue; }
            now.named = true;
            // Theme.pixel ? "Show the hotbar" : "Show the dock": the last one is the usual one
            now.titles = found; now.title = found[found.length - 1] ?? "";
            if (now.kind === "Section") section = now.title;
        } else if (m[2] === "hint" && !now.hint) now.hint = found.join(" ");
        else now.words += " " + found.join(" ");
    }
    return list.filter(e => e.title);
}

// entries: { title, titles, section, page, hint, words }. The best first.
function find(entries, query, most) {
    const all = words(query), typed = all.some(w => !skip.includes(w)) ? all.filter(w => !skip.includes(w)) : all;
    if (!typed.length) return [];
    const wanted = typed.map(w => ({ w, more: Object.entries(meant(w)) })), whole = typed.join(" ");
    const rated = [];
    for (const e of entries) {
        const parts = e.parts ?? (e.parts = [[10, words((e.titles ?? [e.title]).join(" "))], [6, words(e.section ?? "")], [5, words(e.page ?? "")], [4, words(e.hint ?? "")], [3, words(e.words ?? "")]]);
        let sum = 0;
        for (const { w, more } of wanted) {
            let best = 0;
            for (const [weight, list] of parts) for (const word of list) {
                let s = alike(w, word);
                for (const [other, sure] of more) if (s < sure && (other === word || other + "s" === word)) s = sure;
                best = Math.max(best, s * weight);
            }
            // every word has to be somewhere
            if (!best) { sum = 0; break; }
            sum += best;
        }
        if (!sum) continue;
        const title = words(e.title).join(" ");
        if (title === whole) sum += 6; else if (title.startsWith(whole)) sum += 3;
        // a short title says it more clearly than a long one
        rated.push({ entry: e, score: sum / typed.length + 1 / (1 + title.length) });
    }
    rated.sort((a, b) => b.score - a.score);
    // a section is often called like the setting in it
    const seen = r => rated.some(o => o !== r && o.entry.kind !== "Section" && !o.entry.whole && o.entry.page === r.entry.page && o.entry.title === r.entry.title);
    return rated.filter(r => r.score > rated[0].score * 0.45 && (r.entry.kind !== "Section" || !seen(r))).slice(0, most ?? 30);
}
