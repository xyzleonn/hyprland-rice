pragma Singleton
import Quickshell
import QtQuick

// The pets for the bar, each in one color. The cat runs in the pictures of RunCat Neo (runcat/, enlarged),
// hypr/scripts/draw-pets draws the others and every nap (pets/). All pictures are 224 x 144.
Singleton {
    id: root
    // files: where the running pictures are, frames: how many
    readonly property var kinds: ({
        cat: { name: "Cat", files: "pets/cat-run-", frames: 5 },
        rabbit: { name: "Rabbit", files: "pets/rabbit-run-", frames: 6 },
        dino: { name: "Dino", files: "pets/dino-run-", frames: 6 }
    })
    readonly property string kind: kinds[Config.s.petKind] ? Config.s.petKind : "cat"
    readonly property var running: pictures(kinds[kind].files, kinds[kind].frames)
    readonly property var napping: pictures("pets/" + kind + "-nap-", 2)
    readonly property var options: Object.entries(kinds).map(([value, k]) => ({ text: k.name, value }))

    readonly property var colors: ({ theme: Theme.secondary, text: Theme.text, orange: "#f5a25d", yellow: "#f2d06b", green: "#8fcf86", blue: "#83b7ee", purple: "#bd9df0" })
    readonly property var colorNames: ({ theme: "Wallpaper", text: "Plain", orange: "Orange", yellow: "Yellow", green: "Green", blue: "Blue", purple: "Purple" })
    readonly property color color: colors[Config.s.petColor] ?? Theme.secondary

    function pictures(files, count) { return Array.from({ length: count }, (_, i) => Qt.resolvedUrl(files + i + ".png")); }
}
