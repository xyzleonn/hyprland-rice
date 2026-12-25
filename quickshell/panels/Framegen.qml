import QtQuick
import QtQuick.Layouts
import qs

// Opens from the multiplier in the bar or with Super + G: lsfg-vk profiles, GPU load and FPS in the game.
Item {
    id: root
    readonly property int panelWidth: 380
    property string picked: ""
    readonly property var profile: FrameGen.profiles.find(p => p.name === picked) ?? FrameGen.current ?? FrameGen.profiles[0] ?? null
    implicitHeight: head.height + 12 + list.contentHeight
    Component.onCompleted: { Stats.viewers++; FrameGen.forget(); FrameGen.refresh(); }
    Component.onDestruction: Stats.viewers--

    // stays on this profile, also when switching it off takes it away from the game
    Connections { target: FrameGen; function onSettled() { if (!flow.dragging) flow.shown = flow.value; } }
    function set(key, value) { picked = profile.name; FrameGen.set(picked, key, value); }

    component Value: RowLayout {
        property alias name: a.text
        property alias value: b.text
        width: parent.width
        Label { id: a; Layout.fillWidth: true; size: 13 }
        Label { id: b; size: 13; font.bold: true }
    }

    RowLayout {
        id: head
        width: parent.width
        height: 34
        Label { Layout.fillWidth: true; text: "Frame generation"; size: 16; font.bold: true }
        Button { icon: "󰒓"; text: "lsfg-vk-ui"; size: 13; implicitHeight: 32; onClicked: { UI.close(); UI.run(["lsfg-vk-ui"]); } }
    }
    Scroll {
        id: list
        anchors { left: parent.left; right: parent.right; top: head.bottom; topMargin: 12; bottom: parent.bottom }
        Label { visible: FrameGen.error !== ""; width: parent.width; text: FrameGen.error; size: 13; color: Theme.error; wrapMode: Text.Wrap }
        Card {
            visible: FrameGen.profiles.length > 0
            width: parent.width
            spacing: 6
            Repeater {
                model: FrameGen.profiles
                Rectangle {
                    id: row
                    required property var modelData
                    readonly property bool chosen: modelData.name === root.profile?.name
                    width: parent.width; height: 36; radius: Theme.radiusSmall
                    color: chosen ? Theme.primary : area.containsMouse ? Theme.cardHover : Theme.card
                    Label {
                        anchors { fill: parent; leftMargin: 12; rightMargin: 12 }
                        text: row.modelData.name + (row.modelData.on ? "" : "  ·  off")
                        size: 13; color: row.chosen ? Theme.ink : Theme.text
                    }
                    MouseArea { id: area; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: root.picked = row.modelData.name }
                }
            }
            Label { width: parent.width; text: root.profile?.programs.length ? "For " + root.profile.programs.join(", ") : "No game assigned"; size: 12; color: Theme.muted }
            Button {
                visible: FrameGen.game !== null && root.profile !== null && !root.profile.programs.includes(FrameGen.game.name)
                width: parent.width
                icon: "󰐕"; text: "Assign " + (FrameGen.game?.name ?? ""); size: 13
                onClicked: FrameGen.assign(root.profile.name)
            }
        }
        Card {
            visible: root.profile !== null
            width: parent.width
            Setting { title: "On"; Switch { checked: root.profile?.on ?? false; onToggled: on => root.set("on", on) } }
            Setting {
                title: "Multiplier"
                Segments {
                    readonly property int now: root.profile?.multiplier ?? 2
                    options: [...new Set([2, 3, 4, now])].map(n => ({ text: n + "x", value: n }))
                    value: now
                    onPicked: n => root.set("multiplier", n)
                }
            }
            Setting {
                title: "Flow scale"
                Row {
                    spacing: 10
                    Slider { id: flow; width: 170; from: 0.25; to: 1; step: 0.05; value: root.profile?.flow ?? 1; anchors.verticalCenter: parent.verticalCenter; onReleased: v => root.set("flow", v) }
                    Label { width: 42; text: Math.round(flow.shown * 100) + "%"; size: 13; color: Theme.muted; horizontalAlignment: Text.AlignRight; anchors.verticalCenter: parent.verticalCenter }
                }
            }
            Setting { title: "Performance mode"; hint: "Lighter model, a bit less quality"; Switch { checked: root.profile?.performance ?? false; onToggled: on => root.set("performance", on) } }
        }
        Card {
            visible: Stats.gpu >= 0
            width: parent.width
            Value { name: "GPU"; value: Math.round(Stats.gpu * 100) + "%  ·  " + Stats.gpuTemp + "°  ·  " + Math.round(Stats.watts) + " W" }
            Gauge { width: parent.width; value: Stats.gpu }
            Value { name: "VRAM"; value: Stats.vramUsed.toFixed(1) + " / " + Stats.vramTotal.toFixed(1) + " GB" }
            Gauge { width: parent.width; value: Stats.vramTotal ? Stats.vramUsed / Stats.vramTotal : 0 }
        }
        Card {
            width: parent.width
            Setting {
                title: "FPS in the game"
                hint: FrameGen.overlay === null ? "Needs the package mangohud" : "The first time, log out and in once"
                enabled: FrameGen.overlay !== null
                Switch { checked: FrameGen.overlay === true; onToggled: on => FrameGen.setOverlay(on) }
            }
        }
    }
}
