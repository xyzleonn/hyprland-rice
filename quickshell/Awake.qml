pragma Singleton
import Quickshell
import Quickshell.Io
import QtQuick

// Keeps the computer from locking, turning the monitors off and going to sleep, until it is switched off
// or the shell ends. hypridle respects what systemd-inhibit announces. A recording does the same.
Singleton {
    id: root
    property bool on: false
    function toggle() { on = !on; }

    Process {
        running: root.on || Recorder.active
        // tail ends with the shell, also if that crashes
        command: ["systemd-inhibit", "--what=idle", "--who=Desktop", "--why=Keep awake", "--mode=block", "tail", "--pid=" + Quickshell.processId, "-f", "/dev/null"]
    }
}
