import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import Quickshell.Widgets
import QtQuick

// A small picture of the last screenshot in the corner, to drag into another app.
// scripts/screenshot shows and hides it.
PanelWindow {
    id: win
    property string path: ""
    property bool saved: false
    property bool dragging: false
    property bool copied: false
    readonly property string url: path ? "file://" + path.split("/").map(encodeURIComponent).join("/") : ""

    // false if it will not be shown
    function take(file, isSaved) {
        if (!Config.s.shotPreview || Notifs.dnd || Game.running) return false;
        close();
        screen = Quickshell.screens.find(s => s.name === UI.focusedScreen()) ?? UI.primaryScreen;
        path = file;
        saved = isSaved;
        return true;
    }
    function close() { path = ""; dragging = false; copied = false; keep.running = false; }
    function script(...args) { UI.run([Config.scripts + "screenshot", ...args]); }

    visible: path !== ""
    anchors { bottom: true; right: true }
    margins { bottom: 12; right: 12 }
    implicitWidth: box.width
    implicitHeight: box.height
    color: "transparent"
    exclusiveZone: 0
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.namespace: "rice-shot"
    WlrLayershell.keyboardFocus: WlrKeyboardFocus.None

    Timer { interval: 6000; running: win.visible && !hover.hovered && !win.dragging && !keep.running; onTriggered: win.close() }
    Process {
        id: keep
        stdout: SplitParser { onRead: line => { if (!win.visible) return; win.path = line; win.saved = true; } }
    }

    Frame {
        id: box
        width: Math.max(buttons.implicitWidth, thumb.width) + 20
        height: thumb.height + buttons.height + 28
        shadow: false
        HoverHandler { id: hover }

        ClippingRectangle {
            id: thumb
            anchors { horizontalCenter: parent.horizontalCenter; top: parent.top; topMargin: 10 }
            // as large as the picture, at most 260 x 160
            readonly property real fit: Math.min(1, 260 / Math.max(1, image.implicitWidth), 160 / Math.max(1, image.implicitHeight))
            width: Math.max(48, Math.round(image.implicitWidth * fit))
            height: Math.max(32, Math.round(image.implicitHeight * fit))
            radius: Theme.radiusSmall
            color: Theme.card
            Image {
                id: image
                anchors.fill: parent
                source: win.url
                fillMode: Image.PreserveAspectFit
                asynchronous: true
                cache: false
                smooth: true
                mipmap: true
            }
            Item {
                id: carrier
                Drag.active: grab.drag.active
                Drag.dragType: Drag.Automatic
                Drag.supportedActions: Qt.CopyAction
                Drag.proposedAction: Qt.CopyAction
                Drag.mimeData: ({ "text/uri-list": win.url + "\r\n" })
                Drag.onDragStarted: win.dragging = true
                Drag.onDragFinished: win.dragging = false
            }
            MouseArea {
                id: grab
                anchors.fill: parent
                cursorShape: Qt.PointingHandCursor
                drag.target: carrier
                // the picture that hangs on the pointer
                onPressed: thumb.grabToImage(r => carrier.Drag.imageSource = r.url)
                onClicked: { UI.run(["xdg-open", win.path]); win.close(); }
            }
        }
        Row {
            id: buttons
            anchors { horizontalCenter: parent.horizontalCenter; bottom: parent.bottom; bottomMargin: 8 }
            spacing: 4
            Button { flat: true; icon: "󰏫"; text: "Edit"; size: 12; implicitHeight: 30; onClicked: { win.script("annotate", win.path); win.close(); } }
            Button { flat: true; icon: win.copied ? "󰄬" : "󰆏"; size: 12; implicitWidth: 32; implicitHeight: 30; onClicked: { win.script("put", win.path); win.copied = true; } }
            Button {
                visible: !win.saved
                flat: true; icon: "󰆓"; size: 12; implicitWidth: 32; implicitHeight: 30
                onClicked: { keep.command = [Config.scripts + "screenshot", "keep", win.path]; keep.running = true; }
            }
            Button { flat: true; danger: true; icon: "󰩹"; size: 12; implicitWidth: 32; implicitHeight: 30; enabled: !keep.running; onClicked: { UI.run(win.saved ? ["gio", "trash", "--", win.path] : ["rm", "-f", "--", win.path]); win.close(); } }
            Button { flat: true; icon: "󰅖"; size: 12; implicitWidth: 32; implicitHeight: 30; onClicked: win.close() }
        }
    }
}
