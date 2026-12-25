pragma Singleton
import Quickshell
import Quickshell.Io
import QtQuick

// Colors come from the wallpaper, or from the theme: scripts/recolor writes colors.json, this file follows it.
// A theme (rice/themes) changes shapes and lies on top of some settings, see hypr/scripts/look.
Singleton {
    id: root

    readonly property string font: value("font") || "JetBrainsMono Nerd Font"
    readonly property string mono: "JetBrainsMono Nerd Font"
    readonly property string icons: "JetBrainsMono Nerd Font Propo"

    readonly property color surface: c.surface
    readonly property color raised: c.raised
    readonly property color high: c.high
    readonly property color text: c.text
    readonly property color muted: c.muted
    readonly property color outline: c.outline
    readonly property color primary: c.primary
    readonly property color ink: c.ink
    readonly property color secondary: c.secondary
    readonly property color tertiary: c.tertiary
    readonly property color error: c.error

    readonly property real glassAlpha: value("opacity") / 100
    readonly property color glass: alpha(surface, glassAlpha)
    readonly property color card: alpha(text, 0.07)
    readonly property color cardHover: alpha(text, 0.13)
    readonly property color line: alpha(text, 0.12)

    readonly property int radius: value("rounding")
    readonly property int radiusSmall: Math.min(12, radius)
    readonly property int border: value("border")
    readonly property int fast: Config.s.animations ? 140 : 0
    readonly property int slow: Config.s.animations ? 260 : 0

    // ---- theme ----
    property var loaded: ({})
    readonly property var look: file.name ? loaded : ({})
    readonly property var over: look.settings ?? ({})
    readonly property bool gloss: look.gloss === true
    readonly property real shadow: typeof look.shadow === "number" ? Math.max(0, Math.min(1, look.shadow)) : 0
    readonly property real maxRound: typeof look.maxRound === "number" ? look.maxRound : 999
    // taskbar, start button and title bars, see XpTitle.qml
    readonly property bool xp: look.xp === true
    // a set of shapes of its own: "lantern" (thin ornaments, lanterns, bare bar) or "pixel" (parchment boxes, hotbar)
    readonly property string style: ["lantern", "pixel"].includes(look.style) ? look.style : ""
    readonly property bool lantern: style === "lantern"
    readonly property bool pixel: style === "pixel"
    // panels and windows of the shell have a title bar
    readonly property bool titled: xp || pixel
    // for fonts that are drawn smaller than others
    readonly property real textScale: typeof look.textScale === "number" ? Math.max(0.8, Math.min(1.5, look.textScale)) : 1
    readonly property bool dark: value("dark")
    readonly property bool barBottom: value("barBottom")
    // the picture that goes with the theme, only a name inside rice/wallpapers
    readonly property string wallpaper: picture(look.wallpaper)
    readonly property string wallpaperTall: picture(look.wallpaperTall) || wallpaper // for an upright monitor
    function picture(name) { return /^[\w-]+\.(png|jpg)$/.test(name ?? "") ? Config.configDir + "/rice/wallpapers/" + name : ""; }
    readonly property var themable: ["rounding", "gaps", "border", "opacity", "blur", "font", "accent", "colorStyle", "barBottom", "dark", "workspaceStyle"]
    // the colors are fixed too
    readonly property bool ownColors: typeof look.colors?.primary === "string"
    // true if the theme decides this setting
    function sets(key) { return themable.includes(key) && typeof over[key] === typeof Config.defaults[key]; }
    function value(key) { return sets(key) ? over[key] : Config.s[key]; }
    // for small parts with their own rounding: knobs, tracks, caps
    function round(r) { return Math.min(r, maxRound); }

    FileView {
        id: file
        readonly property string name: /^[\w-]+$/.test(Config.s.theme) ? Config.s.theme : ""
        path: name ? Config.configDir + "/rice/themes/" + name + ".json" : ""
        blockLoading: true
        watchChanges: true
        printErrors: false
        onFileChanged: reload()
        onLoaded: {
            let t = null;
            try { t = JSON.parse(text()); } catch (e) { console.warn("theme:", name, e); }
            root.loaded = t && typeof t === "object" ? t : {};
        }
        onLoadFailed: root.loaded = {}
    }

    function alpha(c, a) { return Qt.rgba(c.r, c.g, c.b, a); }

    FileView {
        path: Config.stateDir + "/colors.json"
        blockLoading: true
        watchChanges: true
        printErrors: false
        onFileChanged: reload()

        JsonAdapter {
            id: c
            property string surface: "#18111a"
            property string raised: "#2f2831"
            property string high: "#3a323c"
            property string text: "#eddfec"
            property string muted: "#cfc3ce"
            property string outline: "#988d98"
            property string primary: "#e5b5f8"
            property string ink: "#442055"
            property string secondary: "#d7c0d9"
            property string tertiary: "#f5b7b6"
            property string error: "#ffb4ab"
        }
    }
}
