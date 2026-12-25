pragma Singleton
import Quickshell
import Quickshell.Io
import QtQuick

// Themes and saved profiles, for the settings and the quick choice.
Singleton {
    id: root
    property var themes: []     // { id, name, hint }
    property var profiles: []   // names
    property var covers: ({})   // name of a profile -> its wallpaper
    property string message: ""
    property bool bad: false
    readonly property string dir: Config.configDir + "/rice/profiles/"
    function refresh() { themer.running = true; lister.running = true; }
    // a profile was read and is in place now
    function use(name) { loader.name = name; loader.path = ""; loader.path = dir + name + ".json"; }

    Process { id: themer; command: [Config.scripts + "look", "themes"]; stdout: StdioCollector { onStreamFinished: { try { root.themes = JSON.parse(text || "[]"); } catch (e) {} } } }
    Process {
        id: lister
        command: [Config.scripts + "profile", "covers"]
        stdout: StdioCollector {
            onStreamFinished: {
                let all;
                try { all = JSON.parse(text || "{}"); } catch (e) { return; }
                root.covers = all; root.profiles = Object.keys(all);
            }
        }
    }
    FileView {
        id: loader
        property string name
        printErrors: false
        onLoaded: {
            let p;
            try { p = JSON.parse(text()); } catch (e) { root.bad = true; root.message = "This profile is damaged."; return; }
            // only known settings of the right kind, the rest goes back to its default
            const v = {};
            for (const k of Object.keys(Config.defaults)) {
                const d = Config.defaults[k];
                v[k] = typeof p[k] === typeof d && Array.isArray(p[k]) === Array.isArray(d) ? p[k] : d;
            }
            if (p.wallpapers && Object.keys(p.wallpapers).length) v.wallpapers = p.wallpapers;
            if (Array.isArray(p.widgets)) v.widgets = p.widgets;
            if (p.fetch && Object.keys(p.fetch).length) v.fetch = p.fetch;
            Config.setAll(v);
            root.bad = false; root.message = `"${name}" is on.`;
        }
        onLoadFailed: { root.bad = true; root.message = "Could not read this profile."; }
    }
}
