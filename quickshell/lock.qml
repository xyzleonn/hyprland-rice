//@ pragma IconTheme Papirus-Dark
//@ pragma AppId rice-lock
import Quickshell
import Quickshell.Wayland
import QtQuick

// Lock screen, a process of its own so that restarting the shell does not touch it.
// Started by hypr/scripts/lock. Ends with 0 only after the right password. If it dies
// in any other way, Hyprland keeps the session locked and the script starts hyprlock.
ShellRoot {
    id: root
    Component.onCompleted: Quickshell.watchFiles = false

    LockAuth {
        id: checker
        onUnlocked: { lock.locked = false; Qt.exit(0); }
    }
    WlSessionLock {
        id: lock
        locked: true
        WlSessionLockSurface {
            id: surface
            color: Theme.surface
            LockView {
                anchors.fill: parent
                focus: true
                auth: checker
                screenName: surface.screen?.name ?? ""
                main: screenName === UI.primaryScreen?.name
            }
        }
    }
    Timer {
        interval: 10000; running: true
        onTriggered: if (!lock.secure) { console.error("the session could not be locked"); Qt.exit(1); }
    }
}
