pragma Singleton
import Quickshell
import Quickshell.Bluetooth
import Quickshell.Io
import QtQuick

// Bluetooth: devices, pairing and the PIN dialog. bluetoothctl runs as pairing
// agent while the settings page is open, because Quickshell has none of its own.
Singleton {
    id: root
    readonly property var adapter: Bluetooth.defaultAdapter
    readonly property bool on: adapter?.enabled ?? false
    readonly property bool blocked: adapter?.state === BluetoothAdapterState.Blocked
    readonly property var devices: Bluetooth.devices.values
    readonly property var known: devices.filter(d => d.paired).sort((a, b) => b.connected - a.connected || a.name.localeCompare(b.name))
    // devices without a name are neighbours' gadgets nobody can tell apart
    readonly property var found: devices.filter(d => !d.paired && d.deviceName).sort((a, b) => a.name.localeCompare(b.name))
    readonly property var connected: devices.filter(d => d.connected)

    property bool pageOpen: false
    property var target: null      // the device last clicked
    property string wish: ""       // what should happen to it: pair, connect
    property string error: ""

    function setOn(value) {
        Config.set("bluetooth", value);
        if (adapter) adapter.enabled = value;
    }
    // BlueZ turns the adapter on at every boot, so "off" is applied again
    function restore() { if (adapter && !Config.s.bluetooth) adapter.enabled = false; }
    onAdapterChanged: { restore(); scan(); }
    onOnChanged: scan()
    onPageOpenChanged: { error = ""; ask = null; scan(); }
    function scan() { if (adapter && on && adapter.discovering !== pageOpen) adapter.discovering = pageOpen; }

    function pair(d) { error = ""; target = d; wish = "pair"; d.pair(); }
    function connect(d) { error = ""; target = d; wish = "connect"; d.connect(); }
    function icon(d) {
        const i = d.icon;
        return i.includes("head") ? "󰋋" : i.includes("keyboard") ? "󰌌" : i.includes("mouse") ? "󰍽" : i.includes("phone") ? "󰏲"
            : i.includes("gaming") ? "󰊴" : i.includes("audio") ? "󰓃" : i.includes("computer") ? "󰌢" : "󰂯";
    }
    function status(d) {
        if (d.pairing) return "Pairing";
        if (d.state === BluetoothDeviceState.Connecting) return "Connecting";
        if (d.state === BluetoothDeviceState.Disconnecting) return "Disconnecting";
        if (d.connected) return "Connected" + (d.batteryAvailable ? `, battery ${Math.round(d.battery * 100)} %` : "");
        return d.paired ? "Not connected" : "New";
    }

    Connections {
        target: root.target
        function onPairedChanged() {
            if (!root.target.paired || root.wish !== "pair") return;
            root.ask = null;
            root.target.trusted = true; // may reconnect by itself from now on
            root.connect(root.target);
        }
        function onPairingChanged() { if (!root.target.pairing) pairCheck.restart(); }
        function onStateChanged() {
            if (root.target.state === BluetoothDeviceState.Connected) root.wish = "";
            else if (root.target.state === BluetoothDeviceState.Disconnected && root.wish === "connect") {
                root.wish = "";
                root.error = `Could not connect to ${root.target.name}. Is it turned on and close by?`;
            }
        }
    }
    // "paired" arrives a moment after the pairing call ends
    Timer {
        id: pairCheck; interval: 600
        onTriggered: {
            root.ask = null;
            if (root.wish !== "pair" || !root.target || root.target.paired) return;
            root.wish = "";
            root.error = `Pairing with ${root.target.name} failed. Put it in pairing mode and try again.`;
        }
    }

    // { kind: "show" | "confirm" | "accept" | "enter", code }
    property var ask: null
    property string log: ""
    function answer(text) { agent.write(text + "\n"); ask = null; }
    function read(chunk) {
        log = (log + chunk.replace(/\x1b\[[0-9;?]*[A-Za-z]|[\x01\x02\r]/g, "")).slice(-1500);
        const kinds = [
            [/Confirm passkey (\d{6}) \(yes\/no\):/g, "confirm"], [/Accept pairing \(yes\/no\):/g, "accept"],
            [/Authorize service (\S+) \(yes\/no\):/g, "service"], [/Enter PIN code:/g, "enter"], [/Enter passkey[^:]*:/g, "enter"],
            [/(?:Passkey|PIN code): (\w+)\s/g, "show"], [/Request canceled/g, ""], [/Agent registered/g, "ready"]
        ];
        let last = null;
        for (const [re, kind] of kinds)
            for (let m; (m = re.exec(log)) !== null;)
                if (!last || m.index > last.at) last = { at: m.index, end: m.index + m[0].length, kind, code: m[1] ?? "" };
        if (!last) return;
        log = log.slice(last.end);
        // a device that is already paired may use its services
        if (last.kind === "service") agent.write("yes\n");
        else if (last.kind === "ready") agent.write("default-agent\n");
        else ask = last.kind ? last : null;
    }
    Process {
        id: agent
        running: root.pageOpen && root.on
        command: ["bluetoothctl", "--agent", "KeyboardDisplay"]
        environment: ({ TERM: "dumb" })
        stdinEnabled: true
        stdout: SplitParser { splitMarker: ""; onRead: data => root.read(data) }
    }
}
