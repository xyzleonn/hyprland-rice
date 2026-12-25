import Quickshell
import QtQuick
import qs

Scroll {
    id: page
    // "update" or "undo" waits for the second click
    property string sure: ""
    Component.onCompleted: { Backup.refresh(); Updates.refresh(); RiceUpdate.check(false); }
    Section {
        title: "System updates"
        width: parent.width
        Setting {
            title: "Update the system"
            hint: Updates.checking ? "Looking for updates…" : Updates.problem || (Updates.count ? Updates.count + " updates wait. A snapshot comes first, if snapper or timeshift is set up." : "Everything is up to date.")
            Button { text: "Update"; size: 13; onClicked: Updates.run() }
        }
        Label {
            visible: Updates.count > 0
            width: parent.width; wrapMode: Text.Wrap; size: 12; color: Theme.muted; maximumLineCount: 6
            text: [...Updates.repo, ...Updates.aur].join(", ")
        }
        Label {
            visible: text !== ""
            width: parent.width; wrapMode: Text.Wrap; size: 12; color: Theme.muted
            text: Updates.newsProblem || (Updates.news.length ? "Arch news since your last upgrade:" : "")
        }
        Repeater {
            model: Updates.news
            Label {
                required property var modelData
                width: parent.width; wrapMode: Text.Wrap; size: 12
                color: modelData.manual ? Theme.error : Theme.primary
                font.underline: over.hovered
                text: modelData.date + "  " + modelData.title + (modelData.manual ? "  ·  Needs manual steps" : "")
                HoverHandler { id: over; cursorShape: Qt.PointingHandCursor }
                TapHandler { onTapped: UI.run(["xdg-open", modelData.link]) }
            }
        }
        SettingSwitch { title: "Show updates in the bar"; hint: "Looks every three hours."; key: "updatesCheck" }
        Setting { title: "Files"; hint: "Also with Super + E."; Button { text: "Open"; size: 13; onClicked: UI.run([Config.s.files || "luciole"]) } }
    }
    Section {
        title: "Rice"
        width: parent.width
        Setting {
            title: "Save the rice to GitHub"
            hint: {
                const s = Backup.state;
                if (Backup.saving) return "Saving…";
                if (!s) return "Looking…";
                if (s.problem) return s.problem;
                const parts = [s.changed.length ? s.changed.length + " changed files" : "No file changed", ...(s.ahead ? [s.ahead + " commits not pushed yet"] : []), ...(s.new ? [s.new + " new files stay out until rice-git add"] : [])];
                return parts.join(", ") + ". Settings come along if the repository is private.";
            }
            Button { text: "Save"; size: 13; enabled: !Backup.saving && !Backup.state?.problem; onClicked: Backup.save() }
        }
        Setting {
            title: "Update the rice"
            hint: {
                const s = RiceUpdate.state;
                if (RiceUpdate.working) return "Working, the shell restarts in a moment…";
                if (RiceUpdate.checking) return "Looking on GitHub…";
                if (!s) return "Not looked yet.";
                const news = s.available ? RiceUpdate.count + (RiceUpdate.count === 1 ? " new change" : " new changes") + "." : s.problem ? "" : "Up to date.";
                return [s.problem, news, s.current ? "Now: " + s.current : ""].filter(t => t).join(" ");
            }
            Row {
                id: buttons
                spacing: 8
                readonly property bool idle: !RiceUpdate.working && !RiceUpdate.checking
                Button { visible: page.sure !== ""; text: "Cancel"; size: 13; flat: true; onClicked: page.sure = "" }
                Button {
                    visible: RiceUpdate.state?.undo === true && page.sure !== "update"
                    enabled: buttons.idle && !RiceUpdate.state?.undoBlocked
                    text: page.sure === "undo" ? "Yes, go back" : "Undo"; size: 13
                    onClicked: { if (page.sure !== "undo") { page.sure = "undo"; return; } page.sure = ""; RiceUpdate.undo(); }
                }
                Button {
                    visible: RiceUpdate.state?.available === true && page.sure !== "undo"
                    enabled: buttons.idle && !RiceUpdate.state?.blocked
                    checked: page.sure === "update"
                    text: page.sure === "update" ? "Yes, update" : "Update"; size: 13
                    onClicked: { if (page.sure !== "update") { page.sure = "update"; return; } page.sure = ""; RiceUpdate.apply(); }
                }
            }
        }
        Label {
            visible: RiceUpdate.count > 0
            width: parent.width; wrapMode: Text.Wrap; size: 12; color: Theme.muted
            text: (RiceUpdate.state?.commits ?? []).slice(0, 20).map(c => "•  " + c.subject).join("\n") + (RiceUpdate.count > 20 ? "\nand " + (RiceUpdate.count - 20) + " more" : "")
        }
        Label {
            visible: text !== ""
            width: parent.width; wrapMode: Text.Wrap; size: 12; color: Theme.error
            text: RiceUpdate.state?.blocked || (RiceUpdate.state?.undoBlocked ? "Undo is not possible: " + RiceUpdate.state.undoBlocked : "")
        }
        Label {
            visible: RiceUpdate.last !== null
            width: parent.width; wrapMode: Text.Wrap; size: 12; color: Theme.muted
            text: RiceUpdate.last ? RiceUpdate.last.time + "  " + RiceUpdate.last.text : ""
        }
        SettingSwitch { title: "Look for rice updates"; hint: "Once a day. Nothing is installed on its own."; key: "riceCheck" }
    }
    Section {
        title: "Desktop"
        width: parent.width
        Setting { title: "Restart the desktop shell"; hint: "Windows stay open. Also with Super + Shift + R."; Button { text: "Restart"; size: 13; onClicked: UI.run([Config.scripts + "restart-shell"]) } }
        Setting { title: "All config files"; Button { text: "Open folder"; size: 13; onClicked: UI.run([Config.s.files || "luciole", Config.configDir]) } }
    }
    Section {
        title: "Warnings"
        width: parent.width
        SettingSwitch { title: "Warnings: full disk"; hint: "A notification, at most once a day per disk."; key: "warnDisk" }
        SettingSlider { title: "A disk counts as full at"; key: "warnDiskAt"; from: 70; to: 98; unit: " %"; enabled: Config.s.warnDisk }
        SettingSwitch { title: "Warnings: heat"; hint: "When it stays hot for a few minutes. Also during games."; key: "warnHeat" }
        SettingSlider { title: "CPU is too hot at"; key: "warnCpuAt"; from: 70; to: 100; unit: " °C"; enabled: Config.s.warnHeat }
        SettingSlider { title: "GPU is too hot at"; key: "warnGpuAt"; from: 70; to: 95; unit: " °C"; enabled: Config.s.warnHeat }
    }
}
