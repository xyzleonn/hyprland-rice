import Quickshell.Io
import Quickshell.Networking
import QtQuick
import qs

Scroll {
    id: root
    property var saved: []   // { name, uuid, type, active }
    property string message: ""
    property string busy: ""
    readonly property var wifi: Networking.devices.values.filter(d => d.type === DeviceType.Wifi)
    readonly property var kinds: ({ "802-3-ethernet": "Cable", "802-11-wireless": "Wi-Fi", wireguard: "WireGuard", vpn: "VPN" })
    Component.onCompleted: { list.running = true; for (const d of wifi) d.scannerEnabled = true; }
    Component.onDestruction: { for (const d of wifi) d.scannerEnabled = false; }

    // nmcli -t escapes ":" inside a value
    function fields(line) { return line.replace(/\\:/g, "\u0001").split(":").map(x => x.replace(/\u0001/g, ":").replace(/\\\\/g, "\\")); }
    Process {
        id: list
        command: ["nmcli", "-t", "-f", "NAME,UUID,TYPE,ACTIVE", "connection", "show"]
        stdout: StdioCollector { onStreamFinished: root.saved = text.trim().split("\n").filter(l => l).map(root.fields).map(f => ({ name: f[0], uuid: f[1], type: f[2], active: f[3] === "yes" })).filter(c => root.kinds[c.type]) }
    }
    Process {
        id: job
        stderr: StdioCollector { id: err }
        onExited: code => { root.busy = ""; root.message = code === 0 ? "" : err.text.trim(); list.running = true; }
    }
    Timer { interval: 4000; repeat: true; running: true; onTriggered: if (!list.running) list.running = true }

    Label { visible: root.message !== ""; width: parent.width; wrapMode: Text.Wrap; text: root.message; size: 13; color: Theme.error }
    Section {
        title: "Connections"
        width: parent.width
        Label { visible: root.saved.length === 0; text: "None found."; size: 13; color: Theme.muted }
        Repeater {
            model: root.saved
            Setting {
                id: con
                required property var modelData
                title: modelData.name
                hint: root.kinds[modelData.type] + (root.busy === modelData.uuid ? ", working" : modelData.active ? ", connected" : "")
                Switch {
                    checked: con.modelData.active
                    enabled: root.busy === ""
                    onToggled: on => {
                        root.busy = con.modelData.uuid;
                        job.exec(["nmcli", "connection", on ? "up" : "down", "uuid", con.modelData.uuid]);
                    }
                }
            }
        }
    }
    Repeater {
        model: root.wifi
        Section {
            id: dev
            title: "Wi-Fi"
            required property var modelData
            width: root.width
            Setting { title: "Turn on Wi-Fi"; hint: dev.modelData.name; Switch { checked: Networking.wifiEnabled; onToggled: on => Networking.wifiEnabled = on } }
            Repeater {
                model: [...dev.modelData.networks.values].sort((a, b) => b.connected - a.connected || b.signalStrength - a.signalStrength)
                Column {
                    id: net
                    required property var modelData
                    property bool ask: false
                    readonly property bool open: modelData.security === WifiSecurityType.Open
                    width: parent.width
                    Setting {
                        title: net.modelData.name; hint: net.modelData.connected ? "Connected" : net.modelData.known ? "Saved" : net.open ? "Open" : "Needs a password"
                        Button { text: net.modelData.connected ? "Disconnect" : "Connect"; size: 13; implicitHeight: 32; onClicked: { if (net.modelData.connected) net.modelData.disconnect(); else if (net.modelData.known || net.open) net.modelData.connect(); else net.ask = !net.ask; } }
                    }
                    Field { visible: net.ask; width: parent.width; placeholder: "Password, Enter connects"; input.echoMode: TextInput.Password; onAccepted: { net.modelData.connectWithPsk(text); text = ""; net.ask = false; } }
                }
            }
        }
    }
    Section {
        title: "More"
        width: parent.width
        Setting { title: "More"; hint: "Addresses, DNS and new connections in the terminal."; Button { text: "Open"; size: 13; onClicked: UI.run(["foot", "-a", "rice-tool", "nmtui"]) } }
    }
}
