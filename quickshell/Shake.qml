import QtQuick

// Short "no" for a wrong password: transform: Translate { x: shake.offset }
SequentialAnimation {
    id: root
    property real offset: 0
    loops: 2
    NumberAnimation { target: root; property: "offset"; to: 10; duration: 50 }
    NumberAnimation { target: root; property: "offset"; to: -10; duration: 80 }
    NumberAnimation { target: root; property: "offset"; to: 0; duration: 50 }
}
