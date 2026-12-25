import Quickshell
import Quickshell.Services.Pam
import QtQuick

// Checks the password of the lock screen. All monitors share it, so typing works on each of them.
// unlocked() is only ever sent after PAM said yes.
Scope {
    id: root
    property string password: ""
    property string message: ""
    property bool failed: false
    readonly property bool busy: pam.active
    property alias config: pam.config
    property alias configDirectory: pam.configDirectory
    signal unlocked()
    signal rejected()

    function type(value) { password = value; failed = false; message = ""; }
    function submit() {
        if (busy || password === "") return;
        failed = false;
        message = "";
        if (!pam.start()) reject("Could not check the password.");
    }
    function reject(why) { password = ""; message = why; failed = true; rejected(); }

    PamContext {
        id: pam
        config: "login"
        onPamMessage: {
            if (responseRequired) respond(root.password);
            else if (message) root.message = message; // such as: account locked for 10 minutes
        }
        onCompleted: result => {
            if (result === PamResult.Success) { root.password = ""; root.unlocked(); }
            else root.reject(root.message || (result === PamResult.Error ? "Could not check the password." : "Wrong password. Try again."));
        }
    }
}
