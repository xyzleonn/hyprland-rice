pragma Singleton
import Quickshell
import QtQuick

// The looks of the workspaces in the bar, drawn by WorkspaceMark.qml
Singleton {
    id: root
    readonly property var all: [
        { id: "dots", name: "Dots" }, { id: "pills", name: "Pills" }, { id: "lines", name: "Lines" }, { id: "squares", name: "Squares" },
        { id: "numbers", name: "Numbers" }, { id: "roman", name: "Roman" }, { id: "symbols", name: "Symbols" }, { id: "apps", name: "App icons" },
        { id: "pacman", name: "Pac-Man" }, { id: "hearts", name: "Hearts" }, { id: "stars", name: "Stars" }, { id: "paws", name: "Paws" }, { id: "lanterns", name: "Lanterns" }, { id: "own", name: "Own" }
    ]
    // full or active, empty
    readonly property var signs: ({ hearts: ["󰋑", "󰋕"], stars: ["󰓎", "󰓒"], paws: ["󰏩", "󰏩"] })
    readonly property var ghosts: ["#ff5c57", "#ffa6d9", "#5fe3f0", "#ffb254"]
    readonly property var roman: ["I", "II", "III", "IV", "V", "VI", "VII", "VIII", "IX", "X"]
    // terminal, web, code, files, chat, music, game, pictures, film, star
    readonly property var symbols: ["󰆍", "󰖟", "󰅩", "󰉋", "󰭹", "󰝚", "󰊴", "󰋩", "󰕧", "󰓎"]
    readonly property var own: Config.s.workspaceOwn.trim().split(/\s+/).filter(x => x)
    function word(kind, n) {
        const list = kind === "roman" ? roman : kind === "symbols" ? symbols : kind === "own" ? own : [];
        return list[n - 1] ?? String(n);
    }
}
