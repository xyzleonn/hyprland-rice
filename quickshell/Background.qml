import Quickshell
import Quickshell.Hyprland
import Quickshell.Wayland
import QtQuick

// Desktop: shows the wallpaper of this monitor with the widgets on it, and takes dropped pictures.
PanelWindow {
    id: win
    required property var modelData
    readonly property string path: Wall.of(modelData.name)
    screen: modelData
    anchors { top: true; bottom: true; left: true; right: true }
    exclusionMode: ExclusionMode.Ignore
    WlrLayershell.layer: WlrLayer.Background
    WlrLayershell.namespace: "rice-wallpaper"
    color: Theme.surface

    onPathChanged: show()
    Component.onCompleted: show()
    function show() {
        const back = front === a ? b : a;
        back.path = path;
        back.source = Wall.url(path);
        if (back.status === Image.Ready) front = back;
    }
    property Image front: a

    component Picture: Image {
        id: pic
        property string path
        anchors.fill: parent
        fillMode: Image.PreserveAspectCrop
        asynchronous: true
        cache: false
        sourceSize: Qt.size(win.width * win.devicePixelRatio, win.height * win.devicePixelRatio)
        opacity: win.front === pic ? 1 : 0
        z: win.front === pic ? 1 : 0
        Behavior on opacity { NumberAnimation { duration: Theme.slow * 3; easing.type: Easing.InOutQuad } }
        onStatusChanged: if (status === Image.Ready && path === win.path) win.front = pic
        // faded out: give its memory back, unless it is loading the next one already
        onOpacityChanged: if (opacity === 0 && win.front !== pic && path !== win.path) { path = ""; source = ""; }
    }
    Picture { id: a }
    Picture { id: b }

    DropArea {
        id: drop
        anchors.fill: parent
        onEntered: e => e.accepted = e.hasUrls
        onDropped: e => { e.accept(Qt.CopyAction); Wall.drop(e.urls, win.modelData.name); }
    }
    readonly property var windows: Hyprland.monitorFor(modelData)?.activeWorkspace?.toplevels.values ?? []
    onWindowsChanged: Hyprland.refreshToplevels()
    Desktop {
        z: 2
        anchors.fill: parent
        screenName: win.modelData.name
        seen: !Spaces.covered(win.modelData.name)
    }
    Rectangle {
        z: 5
        anchors { fill: parent; margins: 24; topMargin: 64 }
        radius: Theme.round(24)
        color: Theme.alpha(Theme.surface, 0.55)
        border { width: 3; color: Theme.primary }
        opacity: drop.containsDrag ? 1 : 0
        visible: opacity > 0
        Behavior on opacity { NumberAnimation { duration: Theme.fast } }
        Column {
            anchors.centerIn: parent
            spacing: 12
            Icon { text: "󰸉"; size: 64; color: Theme.primary; anchors.horizontalCenter: parent.horizontalCenter }
            Label { text: "Drop to use as wallpaper on this monitor"; size: 20; anchors.horizontalCenter: parent.horizontalCenter }
        }
    }
}
