import QtQuick
import QtQuick.Dialogs
import qs

Scroll {
    FileDialog { id: pick; title: "Profile picture"; nameFilters: ["Pictures (*.jpg *.jpeg *.png *.webp)"]; onAccepted: Avatar.set(selectedFile) }
    Card {
        width: parent.width
        pad: 24
        Item {
            width: parent.width; height: 160
            AvatarPicture {
                id: picture
                size: 160
                opacity: Avatar.busy ? 0.5 : 1
                Behavior on opacity { NumberAnimation { duration: Theme.fast } }
            }
            Rectangle {
                anchors.fill: picture
                radius: width / 2
                color: "transparent"
                border { width: drop.containsDrag || area.containsMouse ? 3 : 0; color: Theme.text }
            }
            MouseArea { id: area; anchors.fill: picture; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: pick.open() }
            Column {
                anchors { left: picture.right; leftMargin: 28; right: parent.right; verticalCenter: parent.verticalCenter }
                spacing: 14
                Label {
                    width: parent.width; wrapMode: Text.Wrap; size: 13; color: Theme.muted
                    text: "Choose a picture or drag one here, from a folder or a web page. The middle is cut out as a square. JPG, PNG and WebP work."
                }
                Row {
                    spacing: 8
                    Button { icon: "󰋩"; text: Avatar.busy ? "One moment" : "Choose picture"; size: 13; checked: true; enabled: !Avatar.busy; onClicked: pick.open() }
                    Button { visible: Avatar.exists; icon: "󰩹"; text: "Remove"; size: 13; danger: true; enabled: !Avatar.busy; onClicked: Avatar.remove() }
                }
            }
            DropArea { id: drop; anchors.fill: parent; onDropped: e => { if (!e.urls.length) return; e.accept(Qt.CopyAction); Avatar.set(e.urls[0]); } }
        }
    }
    Card {
        width: parent.width
        SettingSwitch { title: "Show on the lock and login screen"; key: "lockAvatar"; onApplied: { Config.flush(); Config.after([key]); } }
    }
    Label { width: parent.width; wrapMode: Text.Wrap; size: 13; color: Theme.muted; text: "Also shown in the dashboard. Saved as ~/.face, your original stays where it is." }
}
