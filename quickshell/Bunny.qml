import QtQuick

// The one who lives in the notes window: long floppy ears, pink cheeks, blinks.
PixelArt {
    id: root
    property bool closed: false
    // left half, the last letter is the middle
    readonly property var half: [
        "...####......",
        "..#wwww#.####",
        ".#wwwwww#wwww",
        ".#wwpwwwwwwww",
        "#wwpw##wwwwww",
        "#wpw#.#wwwwww",
        "#wpw#.#wwEwww",
        "#wpw#.#wwewww",
        "#wpw#.#ppwwwm",
        "#www#..#wwwww",
        "#www#...#####",
        ".#w#...#wwwww",
        "..#...#wwwwww",
        "......#ww#www",
        ".......######"
    ]
    rows: half.map(r => r + [...r].reverse().slice(1).join(""))
    inks: ({ "#": Qt.darker(Theme.primary, Theme.dark ? 2.2 : 1.5).toString(), w: "#fffafc", E: closed ? "#fffafc" : "#4a4466", e: "#4a4466", p: "#ffa9c4", m: "#e07a9b" })
    SequentialAnimation {
        running: root.visible && Config.s.animations
        loops: Animation.Infinite
        PauseAnimation { duration: 3400 }
        PropertyAction { target: root; property: "closed"; value: true }
        PauseAnimation { duration: 150 }
        PropertyAction { target: root; property: "closed"; value: false }
    }
}
