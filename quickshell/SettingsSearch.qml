pragma Singleton
import Quickshell
import Quickshell.Io
import QtQuick
import "SettingsSearch.js" as Search

// Everything the settings window has: its pages, their sections and every single setting.
Singleton {
    id: root
    // { page, icon, title, titles, section, hint, words }, a page itself has whole: true
    property var all: []
    Component.onCompleted: {
        const list = [];
        for (const p of Pages.all) {
            list.push({ whole: true, page: p.name, icon: p.icon, title: p.name, words: p.words });
            reader.path = Quickshell.shellPath("pages/" + p.file + ".qml");
            reader.waitForJob();
            for (const e of Search.read(reader.text())) list.push(Object.assign(e, { page: p.name, icon: p.icon, whole: false }));
        }
        all = list;
    }
    FileView { id: reader; blockLoading: true; printErrors: false }
    // [{ entry, score }], the best first
    function find(query, most) { return Search.find(all, query, most); }
}
