import QtQuick

// The pet in the bar: the higher `load` (0 to 1), the faster it runs. With nothing to do it takes a nap.
// Pictures and colors are in Pets.qml.
Item {
    id: root
    property real load: 0
    // 1 fits the bar
    property int size: 1
    readonly property bool hot: Config.s.petWarn && load >= 0.9
    // wakes up a little later than it falls asleep, so it does not flicker between both
    property bool idle: false
    readonly property bool asleep: Config.s.petSleep && idle
    readonly property int count: asleep ? Pets.napping.length : Pets.running.length
    property int step: 0
    onLoadChanged: idle = load < (idle ? 0.08 : 0.05)
    implicitWidth: 44 * size
    implicitHeight: 28 * size

    // All pictures are loaded once, then only shown and hidden: first the run, then the nap.
    Repeater {
        model: [...Pets.running, ...Pets.napping]
        Runner {
            required property var modelData
            required property int index
            width: root.implicitWidth; height: root.implicitHeight
            source: modelData
            ink: root.hot ? Theme.error : Pets.color
            opacity: index === (root.asleep ? Pets.running.length : 0) + root.step % root.count ? 1 : 0
        }
    }
    Timer {
        // it stands still while a game runs
        running: root.visible && Config.s.animations && !Game.running
        repeat: true
        // RunCat's own speed: half a second per picture, 20 times as fast at full load
        interval: root.asleep ? 1400 : Math.max(16, 500 / Math.max(1, Math.min(20, root.load * 20)) * 100 / Config.s.petSpeed)
        onTriggered: root.step = (root.step + 1) % root.count
    }
}
