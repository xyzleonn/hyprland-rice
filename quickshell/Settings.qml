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

    // every word has to match somewhere
    readonly property var found: {
        const q = search.text.trim().toLowerCase().split(/\s+/).filter(w => w);
        return Pages.all.filter(p => q.every(w => `${p.name} ${p.words}`.toLowerCase().includes(w)));
    }
    property bool sure: false
    onPageChanged: sure = false
    readonly property var page: Pages.all.find(p => p.name === UI.settingsPage) ?? Pages.all[0]

    XpTitle { id: bar; visible: Theme.titled; width: parent.width; text: win.title; window: win; onClosed: UI.settingsOpen = false }
    Item {
        anchors { fill: parent; topMargin: Theme.titled ? bar.height : 0 }
        focus: true
        Keys.onEscapePressed: UI.settingsOpen = false

        Rectangle {
            id: side
            width: 230; height: parent.height
            color: Theme.alpha(Theme.text, 0.04)
            Label { id: title; x: 22; y: 12; text: "Settings"; size: 20; font.bold: true; height: 48 }
            Field {
                id: search
                anchors { left: parent.left; right: parent.right; top: title.bottom; leftMargin: 12; rightMargin: 12 }
                icon: "󰍉"; placeholder: "Search"
                onAccepted: if (win.found.length) UI.settingsPage = win.found[0].name
            }
            Label { visible: win.found.length === 0; anchors { top: search.bottom; topMargin: 14 } x: 22; text: "Nothing found."; size: 13; color: Theme.muted }
            Scroll {
                anchors { left: parent.left; right: parent.right; top: search.bottom; bottom: parent.bottom; margins: 12; topMargin: 10 }
                spacing: 3
                Repeater {
                    model: win.found
                    Rectangle {
                        id: entry
                        required property var modelData
                        readonly property bool on: win.page.name === modelData.name
                        width: parent.width; height: 42
                        radius: Theme.radiusSmall
                        color: on ? Theme.primary : area.containsMouse ? Theme.cardHover : "transparent"
                        Behavior on color { ColorAnimation { duration: Theme.fast } }
                        Icon { x: 12; width: 20; height: parent.height; text: entry.modelData.icon; size: 18; color: entry.on ? Theme.ink : Theme.primary }
                        Label { x: 44; width: parent.width - 50; height: parent.height; text: entry.modelData.name; size: 14; color: entry.on ? Theme.ink : Theme.text }
                        MouseArea { id: area; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: UI.settingsPage = entry.modelData.name }
                    }
                }
            }
        }
        Label { id: head; anchors { left: side.right; leftMargin: 28; top: parent.top; topMargin: 18 } text: win.page.name; size: 22; font.bold: true }
        Button { visible: !Theme.titled; anchors { right: parent.right; top: parent.top; margins: 14 } flat: true; icon: "󰅖"; onClicked: UI.settingsOpen = false }
        Button {
            visible: (win.page.keys ?? []).length > 0
            anchors { right: parent.right; rightMargin: Theme.titled ? 14 : 60; top: parent.top; topMargin: 14 }
            flat: true; icon: "󰕌"; size: 13; text: win.sure ? "Really reset this page?" : "Reset"
            onClicked: { if (!win.sure) { win.sure = true; return; } win.sure = false; Config.reset(win.page.keys); }
        }
        Loader {
            anchors { left: side.right; leftMargin: 28; right: parent.right; rightMargin: 28; top: head.bottom; topMargin: 16; bottom: parent.bottom; bottomMargin: 20 }
            source: Qt.resolvedUrl("pages/" + win.page.file + ".qml")
        }
    }
}
