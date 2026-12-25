import QtQuick

Text {
    property int size: 14
    color: Theme.text
    font.family: Theme.font
    font.pixelSize: Math.round(size * Theme.textScale)
    elide: Text.ElideRight
    textFormat: Text.PlainText
    verticalAlignment: Text.AlignVCenter
}
