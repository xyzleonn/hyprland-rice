pragma Singleton
import Quickshell
import Quickshell.Io
import QtQuick

// Wallpapers: one per monitor. The one on the main monitor sets the colors.
Singleton {
    id: root
    property var files: []
    readonly property string fallback: Config.wallpaperDir + "/dusk.jpg"

    readonly property string themed: Config.s.themeWallpaper ? Theme.wallpaper : ""
    function scene(screenName) { const s = Quickshell.screens.find(x => x.name === screenName); return themed && s && s.height > s.width ? Theme.wallpaperTall : themed; }
    // shown for a moment while choosing, nothing is saved: a path, and for which monitor ("" = every one)
    property string peekPath: ""
    property string peekScreen: ""
    readonly property bool peeking: peekPath !== ""
    function peek(path, screenName) { peekScreen = screenName; peekPath = path; }
    function of(screenName) { return peeking && (!peekScreen || peekScreen === screenName) ? peekPath : scene(screenName) || own(screenName); }
    function own(screenName) {
        const w = Config.s.wallpapers ?? {};
        return w[screenName] ?? w[UI.primaryScreen?.name] ?? Object.values(w)[0] ?? fallback;
    }
    function url(path) { return "file://" + path.split("/").map(encodeURIComponent).join("/"); }
    function name(path) { return path.split("/").pop().replace(/\.[^.]+$/, ""); }

    // screenName "" = every monitor
    function set(path, screenName) {
        const was = themed !== "";
        const w = Object.assign({}, Config.s.wallpapers);
        for (const s of Quickshell.screens)
            w[s.name] = !screenName || s.name === screenName ? path : own(s.name);
        Config.set("themeWallpaper", false);
        Config.set("wallpapers", w);
        if (was || !screenName || screenName === UI.primaryScreen?.name) recolor();
    }
    function random(screenName) {
        const liked = Config.s.wallFavoritesOnly ? files.filter(f => favorites.includes(f)) : [];
        const others = (liked.length ? liked : files).filter(f => f !== of(screenName || UI.primaryScreen.name));
        if (others.length) set(others[Math.floor(Math.random() * others.length)], screenName);
    }
    readonly property var favorites: Array.from(Config.s.wallFavorites)
    function star(path) { Config.set("wallFavorites", favorites.includes(path) ? favorites.filter(f => f !== path) : [...favorites, path]); }

    // ---- changes by itself, but not during a game or while someone is choosing ----
    readonly property string auto: Config.s.wallAuto
    readonly property bool still: Game.running || UI.panel === "wallpapers" || !Config.ready
    // by the sun: only when it rises or sets, so choosing by hand counts until then
    readonly property string sunny: auto !== "sun" || still || !Sun.known ? "" : Sun.up ? Config.s.wallDay : Config.s.wallNight
    property string sunDone: ""
    onSunnyChanged: {
        if (auto !== "sun") sunDone = "";
        if (!sunny || sunny === sunDone) return;
        sunDone = sunny;
        if (own(UI.primaryScreen?.name) !== sunny) set(sunny, "");
    }
    function turn() {
        const every = Number(auto) * 60000, now = Date.now();
        if (!(every > 0) || still || !files.length) return;
        // "daily" means on another day
        const due = auto === "1440" ? new Date(memory.changed).toDateString() !== new Date(now).toDateString() : now - memory.changed >= every;
        if (!due) return;
        const first = memory.changed === 0;
        memory.changed = now;
        memoryFile.writeAdapter();
        if (!first) for (const s of Quickshell.screens) random(s.name);
    }
    Timer { interval: 60000; repeat: true; triggeredOnStart: true; running: Number(root.auto) > 0 && root.files.length > 0; onTriggered: root.turn() }
    FileView {
        id: memoryFile
        path: Config.stateDir + "/wallpaper.json"
        blockLoading: true
        printErrors: false
        JsonAdapter { id: memory; property real changed: 0 }
    }
    function recolor() {
        Config.flush();
        colors.running = false;
        colorTimer.restart();
    }
    // Something was dropped: a local file or a picture from the browser.
    function drop(urls, screenName) {
        if (!urls.length) return;
        importer.target = screenName;
        importer.exec([Config.scripts + "import-wallpaper", urls[0].toString()]);
    }
    function refresh() { lister.running = true; }

    Timer {
        id: colorTimer; interval: 60
        onTriggered: colors.exec([Config.scripts + "recolor", root.of(UI.primaryScreen.name)])
    }
    Process {
        id: colors
        stderr: StdioCollector { onStreamFinished: if (text.trim()) console.warn("recolor:", text.trim()) }
    }
    Process {
        id: importer
        property string target
        stdout: StdioCollector {
            onStreamFinished: {
                const path = text.trim();
                if (!path) return;
                root.refresh();
                root.set(path, importer.target);
            }
        }
    }
    Process {
        id: lister
        running: true
        command: ["sh", "-c", `find -L "$1" /usr/share/wallpapers -type f \\( -iname '*.jpg' -o -iname '*.jpeg' -o -iname '*.png' -o -iname '*.webp' \\) 2>/dev/null | awk -v own="$1/" '{ print (index($0, own) == 1 ? 0 : 1) "\\t" $0 }' | sort | cut -f2-`, "sh", Config.wallpaperDir]
        stdout: StdioCollector { onStreamFinished: root.files = text.trim() ? text.trim().split("\n") : [] }
    }
}
