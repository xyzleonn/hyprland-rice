pragma Singleton
import Quickshell
import Quickshell.Io
import QtQuick

// The profile picture, ~/.face. scripts/set-avatar cuts it to size and passes it on
// to the lock and login screen.
Singleton {
    id: root
    readonly property string path: Config.home + "/.face"
    property bool exists: false
    readonly property alias busy: change.running
    // counts up with every new picture, as images are cached by their address
    property int version: 0
    readonly property string url: exists ? "file://" + path + "?" + version : ""

    function set(address) { if (address && !busy) change.exec([Config.scripts + "set-avatar", address.toString()]); }
    function remove() { set("--remove"); }

    Process { id: change; onExited: file.reload() }
    FileView {
        id: file
        path: root.path
        watchChanges: true
        printErrors: false
        onFileChanged: reload()
        onLoaded: { root.version++; root.exists = true; }
        onLoadFailed: root.exists = false
    }
}
