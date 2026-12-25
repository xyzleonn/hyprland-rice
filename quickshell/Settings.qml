import Quickshell
import QtQuick

FloatingWindow {
    id: win
    title: "Settings"
    implicitWidth: 1040
    implicitHeight: 720
    minimumSize: Qt.size(820, 520)
    color: Theme.alpha(Theme.surface, Math.min(1, Theme.glassAlpha + 0.1))
    onVisibleChanged: if (!visible) UI.settingsOpen = false

    // the pages, or while something is typed also single settings, see SettingsSearch.qml
    readonly property bool searching: search.text.trim() !== ""
    readonly property var found: searching ? SettingsSearch.find(search.text).map(r => r.entry) : Pages.all.map(p => ({ whole: true, page: p.name, title: p.name, icon: p.icon }))
    // the one the arrow keys are at
    property int at: 0
    onFoundChanged: at = 0
    function go(entry) {
        if (!entry) return;
        UI.settingsPage = entry.page;
        UI.settingsGoal = entry.whole ? null : entry;
    }
    function step(by) {
        if (!searching || !found.length) return;
        at = (at + by + found.length) % found.length;
        const item = results.itemAt(at);
        if (item) list.contentY = Math.max(0, Math.min(list.contentHeight - list.height, Math.max(item.y + item.height - list.height, Math.min(list.contentY, item.y))));
    }

    // everything in the open page, from top to bottom: { item, section }
    function walk(item, section, out) {
        for (const c of Array.from(item?.children ?? [])) {
            const s = c.section === true ? c : section;
            if (typeof c.flash === "function") out.push({ item: c, section: s });
            walk(c, s, out);
        }
        return out;
    }
    property var sections: []
    function look() { sections = walk(body.item, null, []).filter(x => x.item === x.section).map(x => x.item); }
    Connections { target: UI; function onSectionsMoved() { Qt.callLater(win.look); } }
    readonly property bool someOpen: sections.some(s => s?.open)
    function foldAll(close) {
        const keys = sections.filter(s => s).map(s => { s.peek = false; return s.key; }), others = Array.from(Config.s.settingsFolded).filter(k => !keys.includes(k));
        Config.set("settingsFolded", close ? [...others, ...keys] : others);
    }
    // scrolls to what was searched and lights it up
    readonly property var goal: UI.settingsGoal
    onGoalChanged: if (goal) arrive.restart()
    Timer {
        id: arrive
        property var target: null
        interval: 60
        onTriggered: {
            const g = win.goal;
            if (!body.item || !g || g.page !== win.page.name) return;
            const all = win.walk(body.item, null, []), title = x => x.item.title, inPlace = x => !g.section || x.section?.title === g.section;
            const hit = all.find(x => g.titles.includes(title(x)) && inPlace(x) && (x.item === x.section) === (g.kind === "Section")) ?? all.find(x => g.titles.includes(title(x)))
                ?? all.find(x => x.item === x.section && x.item.title === g.section);
            UI.settingsGoal = null;
            if (!hit) return;
            if (hit.section && !hit.section.open) hit.section.peek = true;
            // the section needs a moment to open. A setting that is hidden right now leaves its section.
            target = hit; settle.restart();
        }
    }
    Timer {
        id: settle
        interval: 60
        onTriggered: {
            const t = arrive.target, item = t?.item?.visible ? t.item : t?.section;
            arrive.target = null;
            if (!item?.visible) return;
            let view = item.parent;
            while (view && view.contentY === undefined) view = view.parent;
            if (view) view.contentY = Math.max(0, Math.min(view.contentHeight - view.height, item.mapToItem(view.contentItem, 0, 0).y - Math.max(12, Math.min(view.height / 3, (view.height - item.height) / 2))));
            item.flash();
        }
    }
    property bool sure: false
    onPageChanged: {
        sure = false;
        // opened from somewhere else: the old search says nothing about it
        if (searching && page.name !== found[at]?.page) search.text = "";
    }
    readonly property var page: Pages.all.find(p => p.name === UI.settingsPage) ?? Pages.all[0]

    XpTitle { id: bar; visible: Theme.titled; width: parent.width; text: win.title; window: win; onClosed: UI.settingsOpen = false }
    Item {
        anchors { fill: parent; topMargin: Theme.titled ? bar.height : 0 }
        focus: true
        Keys.onEscapePressed: if (win.searching) search.text = ""; else UI.settingsOpen = false
        Keys.onUpPressed: win.step(-1)
        Keys.onDownPressed: win.step(1)

        Rectangle {
            id: side
            width: 230; height: parent.height
            color: Theme.alpha(Theme.text, 0.04)
            Label { id: title; x: 22; y: 12; text: "Settings"; size: 20; font.bold: true; height: 48 }
            Field {
                id: search
                anchors { left: parent.left; right: parent.right; top: title.bottom; leftMargin: 12; rightMargin: 12 }
                icon: "󰍉"; placeholder: "Search"
                Component.onCompleted: input.forceActiveFocus()
                onAccepted: win.go(win.found[win.at])
            }
            Label { visible: win.found.length === 0; anchors { top: search.bottom; topMargin: 14 } x: 22; text: "Nothing found."; size: 13; color: Theme.muted }
            Scroll {
                id: list
                anchors { left: parent.left; right: parent.right; top: search.bottom; bottom: parent.bottom; margins: 12; topMargin: 10 }
                spacing: 3
                Repeater {
                    id: results
                    model: win.found
                    Rectangle {
                        id: entry
                        required property var modelData
                        required property int index
                        readonly property bool on: win.searching ? win.at === index : win.page.name === modelData.page
                        width: parent.width; height: modelData.whole ? 42 : 48
                        radius: Theme.radiusSmall
                        color: on ? Theme.primary : area.containsMouse ? Theme.cardHover : "transparent"
                        Behavior on color { ColorAnimation { duration: Theme.fast } }
                        Icon { x: 12; width: 20; height: parent.height; text: entry.modelData.icon; size: 18; color: entry.on ? Theme.ink : Theme.primary }
                        Column {
                            x: 44; width: parent.width - 50
                            anchors.verticalCenter: parent.verticalCenter
                            Label { width: parent.width; text: entry.modelData.title; size: 14; color: entry.on ? Theme.ink : Theme.text }
                            // where it is
                            Label { visible: !entry.modelData.whole; width: parent.width; text: entry.modelData.page + (entry.modelData.section ? " › " + entry.modelData.section : ""); size: 11; color: entry.on ? Theme.alpha(Theme.ink, 0.75) : Theme.muted }
                        }
                        MouseArea { id: area; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: { win.at = entry.index; win.go(entry.modelData); } }
                    }
                }
            }
        }
        Label { id: head; anchors { left: side.right; leftMargin: 28; top: parent.top; topMargin: 18 } text: win.page.name; size: 22; font.bold: true }
        Button { visible: !Theme.titled; anchors { right: parent.right; top: parent.top; margins: 14 } flat: true; icon: "󰅖"; onClicked: UI.settingsOpen = false }
        Button {
            visible: win.sections.length > 1
            anchors { right: reset.visible ? reset.left : parent.right; rightMargin: reset.visible ? 4 : Theme.titled ? 14 : 60; top: parent.top; topMargin: 14 }
            flat: true; icon: win.someOpen ? "󰡍" : "󰡏"; size: 13; text: win.someOpen ? "Fold all" : "Open all"
            onClicked: win.foldAll(win.someOpen)
        }
        Button {
            id: reset
            visible: (win.page.keys ?? []).length > 0
            anchors { right: parent.right; rightMargin: Theme.titled ? 14 : 60; top: parent.top; topMargin: 14 }
            flat: true; icon: "󰕌"; size: 13; text: win.sure ? "Really reset this page?" : "Reset"
            onClicked: { if (!win.sure) { win.sure = true; return; } win.sure = false; Config.reset(win.page.keys); }
        }
        Loader {
            id: body
            onLoaded: { Qt.callLater(win.look); if (win.goal) arrive.restart(); }
            anchors { left: side.right; leftMargin: 28; right: parent.right; rightMargin: 28; top: head.bottom; topMargin: 16; bottom: parent.bottom; bottomMargin: 20 }
            source: Qt.resolvedUrl("pages/" + win.page.file + ".qml")
        }
    }
}
