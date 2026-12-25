import QtQuick
import QtQuick.Effects
import QtQuick.Window

// One picture of a pet in one color. The pictures are black: first white, then the color.
// Two steps, as MultiEffect brightens after it tints.
Item {
    id: root
    property alias source: picture.source
    property color ink
    layer.enabled: true
    layer.effect: MultiEffect { colorization: 1; colorizationColor: root.ink }
    Image {
        id: picture
        anchors.fill: parent
        smooth: true; mipmap: true
        // shrunk once to the size on screen, that is sharper than shrinking while drawing
        sourceSize: Qt.size(Math.ceil(root.width * Screen.devicePixelRatio), Math.ceil(root.height * Screen.devicePixelRatio))
        layer.enabled: true
        layer.effect: MultiEffect { brightness: 1 }
    }
}
