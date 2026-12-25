import QtQuick
import qs

// Quick choice between the themes and the saved profiles.
Carousel {
    id: root
    readonly property int panelWidth: 1180
    titles: true
    placeholder: "Looks"
    help: "Arrows flip, Enter takes it, Esc leaves everything as it is. A profile also brings its bar, keys and autostart."
    items: [
        { key: "theme ", title: "Own look", image: Wall.url(Wall.own(UI.screen)) },
        ...Looks.themes.map(t => ({ key: "theme " + t.id, title: t.name, image: t.wallpaper ? Wall.url(t.wallpaper) : "", colors: t.wallpaper ? [] : swatch })),
        ...Looks.profiles.map(p => ({ key: "profile " + p, title: "Profile: " + p, image: Looks.covers[p] ? Wall.url(Looks.covers[p]) : "", colors: Looks.covers[p] ? [] : swatch }))
    ]
    readonly property var swatch: [Theme.primary, Theme.secondary, Theme.tertiary, Theme.raised].map(c => c.toString())
    start: "theme " + Config.s.theme
    Component.onCompleted: Looks.refresh()
    onPicked: item => {
        UI.close();
        if (item.key.startsWith("theme ")) {
            const id = item.key.slice(6);
            // the picture was part of the choice
            Config.setAll(Looks.themes.some(t => t.id === id && t.wallpaper) ? { theme: id, themeWallpaper: true } : { theme: id });
        }
        else Looks.use(item.key.slice(8));
    }
    Button { icon: "󰆓"; text: "Profiles"; size: 13; onClicked: UI.settings("Profiles") }
}
