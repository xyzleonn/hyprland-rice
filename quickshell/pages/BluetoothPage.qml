import Quickshell
import Quickshell.Bluetooth
import QtQuick
import qs

Scroll {
    id: root
    Component.onCompleted: Bt.pageOpen = true
    Component.onDestruction: Bt.pageOpen = false

    component Device: Rectangle {
        id: dev
        required property var modelData
        readonly property bool busy: modelData.pairing || modelData.state === BluetoothDeviceState.Connecting || modelData.state === BluetoothDeviceState.Disconnecting
        property bool sure: false
        width: parent.width; height: 56; radius: Theme.radiusSmall
        color: Theme.card
        Icon { id: ico; x: 14; width: 24; height: parent.height; text: Bt.icon(dev.modelData); size: 20; color: dev.modelData.connected ? Theme.primary : Theme.muted }
        Column {
            anchors { left: ico.right; leftMargin: 12; right: buttons.left; rightMargin: 10; verticalCenter: parent.verticalCenter }
            Label { width: parent.width; text: dev.modelData.name }
            Label { width: parent.width; text: Bt.status(dev.modelData); size: 12; color: dev.modelData.connected ? Theme.primary : Theme.muted }
        }
        Row {
            id: buttons
            anchors { right: parent.right; rightMargin: 10; verticalCenter: parent.verticalCenter }
            spacing: 6
            Button {
                visible: dev.modelData.paired; flat: !dev.sure; danger: true; checked: dev.sure
                icon: dev.sure ? "" : "󰩹"; text: dev.sure ? "Forget?" : ""; size: 13
                onClicked: { if (dev.sure) dev.modelData.forget(); else { dev.sure = true; calm.restart(); } }
                Timer { id: calm; interval: 3000; onTriggered: dev.sure = false }
            }
            Button {
                enabled: !dev.busy || dev.modelData.pairing
                checked: !dev.modelData.connected && !dev.busy
                text: dev.modelData.pairing ? "Cancel" : dev.modelData.connected ? "Disconnect" : dev.modelData.paired ? "Connect" : "Pair"
                onClicked: {
                    if (dev.modelData.pairing) dev.modelData.cancelPair();
                    else if (dev.modelData.connected) dev.modelData.disconnect();
                    else if (dev.modelData.paired) Bt.connect(dev.modelData);
                    else Bt.pair(dev.modelData);
                }
            }
        }
    }

    Card {
        width: parent.width
        Setting {
            title: "Bluetooth"
            hint: !Bt.adapter ? "No Bluetooth adapter found. Your board may not have one, a small USB adapter works too."
                : Bt.blocked ? "Blocked. Run \"rfkill unblock bluetooth\" in a terminal." : ""
            enabled: Bt.adapter !== null && !Bt.blocked
            Switch { checked: Bt.on; onToggled: on => Bt.setOn(on) }
        }
        Setting {
            visible: Bt.on
            title: "Visible to other devices"
            hint: Bt.on ? `Phones find this computer as "${Bt.adapter.name}".` : ""
            Switch { checked: Bt.adapter?.discoverable ?? false; onToggled: on => Bt.adapter.discoverable = on }
        }
    }

    // code or question while pairing
    Rectangle {
        visible: Bt.ask !== null
        width: parent.width; implicitHeight: dialog.implicitHeight + 32
        radius: Theme.radius
        color: Theme.card
        border { width: 2; color: Theme.primary }
        Column {
            id: dialog
            anchors { left: parent.left; right: parent.right; top: parent.top; margins: 16 }
            spacing: 10
            readonly property string kind: Bt.ask?.kind ?? ""
            Label {
                width: parent.width; wrapMode: Text.Wrap
                text: dialog.kind === "show" ? "Type this code on the device, then press Enter there."
                    : dialog.kind === "confirm" ? "Does the device show the same code?"
                    : dialog.kind === "enter" ? "Type the code of the device. Often it is 0000 or 1234." : "A device wants to pair. Allow it?"
            }
            Label { visible: text !== "" && dialog.kind !== "enter"; text: Bt.ask?.code ?? ""; size: 30; font.bold: true; font.letterSpacing: 6; color: Theme.primary }
            Row {
                spacing: 8
                visible: dialog.kind !== "show"
                Field { id: code; visible: dialog.kind === "enter"; width: 200; placeholder: "Code"; onAccepted: Bt.answer(text) }
                Button { checked: true; text: dialog.kind === "enter" ? "Pair" : "Yes"; onClicked: Bt.answer(dialog.kind === "enter" ? code.text : "yes") }
                Button { visible: dialog.kind !== "enter"; text: "No"; onClicked: Bt.answer("no") }
            }
        }
    }
    Label { visible: Bt.error !== ""; width: parent.width; text: Bt.error; color: Theme.error; wrapMode: Text.Wrap }

    Label { visible: Bt.on && Bt.known.length > 0; text: "Your devices"; font.bold: true }
    Repeater { model: ScriptModel { values: Bt.on ? Bt.known : [] } Device {} }
    Label { visible: Bt.on; text: "Found nearby"; font.bold: true }
    Label { visible: Bt.on && Bt.found.length === 0; width: parent.width; text: "Searching. Put your device in pairing mode."; size: 13; color: Theme.muted }
    Repeater { model: ScriptModel { values: Bt.on ? Bt.found : [] } Device {} }
}
