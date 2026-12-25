import QtQuick

// The weather in big pixels: sun, moon, cloud, rain, snow or lightning.
PixelArt {
    property int code: 0
    property int day: 1
    readonly property var cloud: ["....###....", "..#######..", ".#########.", "###########", "###########", ".#########."]
    rows: code <= 1 ? (day ? [".....o.....", ".o...o...o.", "...ooooo...", "...ooooo...", "...ooooo...", "oo.ooooo.oo", "...ooooo...", "...ooooo...", ".o...o...o.", ".....o....."]
                           : ["...mmmm....", "..mmmm.....", ".mmmm......", ".mmmm......", ".mmmm......", ".mmmmm...m.", "..mmmmmmmm.", "...mmmmmm.."])
        : code === 2 ? [".......o...", ".....ooooo.", ".....ooooo.", ...cloud.slice(1)]
        : code >= 95 ? [...cloud, ".....oo....", "....oo.....", ".....o....."]
        : (code >= 71 && code <= 77) || code === 85 || code === 86 ? [...cloud, "..w...w..w.", "...........", "....w...w.."]
        : code >= 51 ? [...cloud, "..b..b..b..", ".b..b..b..."]
        : cloud
    inks: ({ o: "#f0a52c", m: "#7a6be0", "#": "#8a9bb4", b: "#5f8bff", w: "#5f8bff" })
}
