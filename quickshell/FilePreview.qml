import Quickshell
import Quickshell.Io
import Quickshell.Widgets
import QtQuick

// What a file of the launcher looks like: the picture, the first lines or its icon.
Rectangle {
    id: root
    property var file: null
    readonly property bool picture: (file?.image ?? false) && shot.status !== Image.Error
    property string start: ""
    radius: Theme.radiusSmall
    color: Theme.card
    clip: true

    function size(bytes) {
        const units = ["B", "kB", "MB", "GB", "TB"];
        let n = bytes, i = 0;
        while (n >= 1000 && i < 4) { n /= 1000; i++; }
        return `${i && n < 10 ? n.toFixed(1) : Math.round(n)} ${units[i]}`;
    }
    onFileChanged: { start = ""; if (file && !file.dir && !file.image && file.size) wait.restart(); else wait.stop(); }
    // not for every row that is only passed by
    Timer { id: wait; interval: 80; onTriggered: { reader.path = root.file.path; // around the line that was found
            const n = root.file.line ?? 0;
            reader.exec(n ? ["sh", "-c", 'sed -n -e "$1" -- "$2" | cut -c -300 | head -c 1200', "sh", `${Math.max(1, n - 3)},${n + 30}p;${n + 30}q`, root.file.path] : ["head", "-c", "1200", "--", root.file.path]); } }
    Process {
        id: reader
        property string path
        // no text if there are bytes no text has
        stdout: StdioCollector { onStreamFinished: if (root.file?.path === reader.path && !/[\x00-\x08\x0e-\x1a]|\ufffd(?!$)/.test(text)) root.start = text.replace(/\ufffd$/, "") }
    }

    Item {
        id: top
        anchors { left: parent.left; right: parent.right; top: parent.top; bottom: facts.top; margins: 14 }
        Image {
            id: shot
            anchors.fill: parent
            visible: root.picture
            source: root.file?.image ? Wall.url(root.file.path) : ""
            sourceSize: Qt.size(480, 480)
            fillMode: Image.PreserveAspectFit
            asynchronous: true
        }
        Text {
            anchors.fill: parent
            visible: root.start !== ""
            text: root.start
            textFormat: Text.PlainText
            wrapMode: Text.WrapAnywhere
            clip: true
            color: Theme.muted
            font { family: Theme.mono; pixelSize: 10 }
        }
        IconImage {
            anchors.centerIn: parent
            visible: !root.picture && root.start === ""
            implicitSize: 96
            source: root.file ? Quickshell.iconPath(root.file.icon, root.file.dir ? "folder" : "text-x-generic") : ""
        }
    }
    Column {
        id: facts
        anchors { left: parent.left; right: parent.right; bottom: parent.bottom; margins: 14 }
        spacing: 3
        Label { width: parent.width; text: root.file?.name ?? ""; size: 13; font.bold: true; wrapMode: Text.WrapAnywhere; maximumLineCount: 2 }
        Label { width: parent.width; text: root.file?.folder ?? ""; size: 11; color: Theme.muted; elide: Text.ElideMiddle }
        Label { width: parent.width; text: root.file ? [root.file.dir ? "Folder" : root.size(root.file.size), Qt.locale("en_GB").toString(new Date(root.file.changed), "d MMM yyyy, HH:mm")].join(" · ") : ""; size: 11; color: Theme.muted }
    }
}
