import Quickshell
import Quickshell.Hyprland
import Quickshell.Networking
import Quickshell.Services.SystemTray
import Quickshell.Wayland
import Quickshell.Widgets
import QtQuick
import QtQuick.Effects

// Which part sits where comes from the settings (Bar): barLeft, barCenter,
// barRight, and barStatus for the icons that share one island.
PanelWindow {
    id: bar
    required property var modelData
    readonly property string name: modelData.name
    readonly property bool compact: width < 1400
    readonly property var monitor: Hyprland.monitorFor(modelData)
    readonly property int h: Config.s.barHeight
    // Matches the 16 px tray icons, measured with JetBrainsMono Nerd Font Propo. If the icons look
    // small and narrow, the shell runs with a fallback font: restart it after installing fonts.
    readonly property int iconSize: 17
    // Same cell as a tray icon, so both islands have an even rhythm.
    readonly property int iconCell: 18

    screen: modelData
    anchors { top: !Theme.barBottom; bottom: Theme.barBottom; left: true; right: true }
    margins { top: Theme.barBottom ? 0 : 8; bottom: Theme.barBottom ? 8 : 0; left: 12; right: 12 }
    implicitHeight: h
    color: "transparent"
    WlrLayershell.namespace: "rice-bar"

    // The lantern theme has no boxes on its own dark picture, only a light shade on any other.
    readonly property color plain: !Theme.lantern ? Theme.glass : Wall.themed && !Wall.peeking ? "transparent" : Theme.alpha(Theme.surface, 0.6)
    // Some themes have clock and workspaces large on the free desktop, see Desktop.qml and Lanterns.qml
    readonly property bool free: Theme.style !== "" && !Spaces.covered(name)
    component Island: Rectangle {
        property alias hovered: hover.hovered
        property bool show: true
        implicitHeight: bar.h
        radius: Math.min(bar.h / 2, Theme.radius + 3)
        property color fill: bar.plain
        color: Theme.pixel ? "transparent" : fill
        Loader { anchors.fill: parent; active: Theme.pixel; sourceComponent: PixelBox { dot: 3; fill: Theme.surface } }
        Gloss {}
        HoverHandler { id: hover }
    }
    // with the taskbar of the kawaii XP theme, window titles and the time are down there
    function only(names) { return Theme.xp ? (names ?? []).filter(n => n !== "title") : names; }
    readonly property var islands: ({ launcher: launcherPart, workspaces: workspacesPart, title: titlePart, clock: clockPart,
        awake: awakePart, mic: micPart, record: recordPart, updates: updatesPart, media: mediaPart, focus: focusPart, tray: trayPart, framegen: framegenPart, equalizer: equalizerPart, usage: usagePart, pet: petPart, status: statusPart })
    readonly property var icons: ({ network: networkIcon, bluetooth: bluetoothIcon, night: nightIcon,
        sound: soundIcon, notifications: bellIcon })

    BarParts { spacing: 8; names: bar.only(Config.s.barLeft); kinds: bar.islands }
    BarParts { spacing: 8; names: bar.only(Config.s.barCenter); kinds: bar.islands; anchors.horizontalCenter: parent.horizontalCenter }
    // these only show when there is something to say, whatever the order in the settings is
    BarParts { spacing: 8; names: ["awake", "mic", "record", "updates", ...bar.only(Config.s.barRight)]; kinds: bar.islands; anchors.right: parent.right }

    Component {
        id: launcherPart
        Island {
            width: 44
            readonly property color tint: logo.containsMouse ? Theme.tertiary : Theme.primary
            fill: Theme.lantern ? bar.plain : tint
            Icon { anchors.centerIn: parent; text: "󰣇"; size: 18; color: Theme.style ? parent.tint : Theme.ink }
            MouseArea {
                id: logo
                anchors.fill: parent
                hoverEnabled: true
                cursorShape: Qt.PointingHandCursor
                acceptedButtons: Qt.LeftButton | Qt.RightButton
                onClicked: e => e.button === Qt.RightButton ? UI.settings() : UI.toggle("dashboard", bar.name)
            }
        }
    }
    Component {
        id: workspacesPart
        Island {
            show: !(Theme.lantern && bar.free)
            width: dots.implicitWidth + 16
            WheelHandler { acceptedDevices: PointerDevice.Mouse | PointerDevice.TouchPad; onWheel: e => Spaces.step(bar.name, e.angleDelta.y > 0 ? -1 : 1) }
            Row {
                id: dots
                anchors.centerIn: parent
                Label { visible: Theme.pixel && !bar.compact; height: bar.h; leftPadding: 6; rightPadding: 8; size: 14; font.bold: true; text: "Workspace " + (Spaces.place(bar.monitor?.activeWorkspace?.id ?? 1).n) }
                Repeater {
                    model: ScriptModel { values: Spaces.shown(bar.name); objectProp: "id" }
                    MouseArea {
                        id: spot
                        required property var modelData
                        readonly property var ws: modelData.ws
                        readonly property var windows: ws?.toplevels.values ?? []
                        width: mark.implicitWidth; height: bar.h
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: ws ? ws.activate() : Spaces.go(modelData.id, bar.name)
                        WorkspaceMark {
                            id: mark
                            anchors.centerIn: parent
                            n: spot.modelData.n
                            active: spot.ws?.active ?? false; focused: spot.ws?.focused ?? false; urgent: spot.ws?.urgent ?? false
                            used: spot.windows.length > 0
                            hovered: spot.containsMouse
                            icons: kind === "apps" ? spot.windows.map(w => Apps.windowIcon(w.wayland?.appId ?? w.lastIpcObject?.class, w.title)) : []
                        }
                    }
                }
                // a new workspace on this monitor
                MouseArea {
                    id: more
                    readonly property int next: Spaces.free(bar.name)
                    visible: Config.s.workspacePlus && next > 0
                    width: 18; height: bar.h
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: Spaces.go(next, bar.name)
                    Icon { anchors.centerIn: parent; text: "󰐕"; size: 11; color: more.containsMouse ? Theme.tertiary : Theme.alpha(Theme.muted, 0.6) }
                }
            }
        }
    }
    Component {
        id: titlePart
        Island {
            readonly property var window: Hyprland.activeToplevel
            show: !bar.compact && window?.monitor?.name === bar.name && title.text !== ""
            width: Math.min(420, title.implicitWidth + 28)
            Label { id: title; anchors { fill: parent; leftMargin: 14; rightMargin: 14 } text: parent.window?.title ?? ""; size: 13; color: Theme.muted }
        }
    }
    Component {
        id: clockPart
        Island {
            id: center
            readonly property bool sky: Config.s.barWeather && Weather.data !== null && (Theme.xp || !bar.compact)
            show: Theme.xp ? sky : !(bar.free && Widgets.bigClock(bar.name))
            width: middle.implicitWidth + 30
            fill: hovered ? Theme.alpha(Theme.raised, Math.max(0.85, Theme.glassAlpha)) : bar.plain
            Row {
                id: middle
                anchors.centerIn: parent
                spacing: 10
                Label { visible: !Theme.xp; text: Qt.formatDateTime(clock.date, UI.clockFormat); size: 14; anchors.verticalCenter: parent.verticalCenter; font.bold: true }
                Label { visible: !Theme.xp && Config.s.barDate && Config.s.clockFormat === ""; text: Qt.locale("en_GB").toString(clock.date, "ddd d MMM"); size: 14; anchors.verticalCenter: parent.verticalCenter; color: Theme.muted }
                Row {
                    anchors.verticalCenter: parent.verticalCenter
                    visible: center.sky
                    spacing: 5
                    Icon { text: Weather.icon(Weather.data?.current.weather_code, Weather.data?.current.is_day); size: bar.iconSize; color: Theme.secondary; anchors.verticalCenter: parent.verticalCenter }
                    Label { text: Weather.data ? Weather.deg(Weather.data.current.temperature_2m) : ""; size: 14; anchors.verticalCenter: parent.verticalCenter }
                }
            }
            SystemClock { id: clock; precision: Config.s.clockSeconds ? SystemClock.Seconds : SystemClock.Minutes }
            MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: UI.toggle("calendar", bar.name) }
        }
    }
    Component {
        id: mediaPart
        Island {
            show: !bar.compact && Media.title !== ""
            width: Math.min(320, media.implicitWidth + 28)
            Row {
                id: media
                anchors { left: parent.left; leftMargin: 14; verticalCenter: parent.verticalCenter }
                spacing: 8
                Icon { text: Media.player?.isPlaying ? "󰝚" : "󰏤"; size: bar.iconSize; color: Theme.secondary; anchors.verticalCenter: parent.verticalCenter }
                Label { width: Math.min(260, implicitWidth); text: Media.title + (Media.artist ? "  ·  " + Media.artist : ""); size: 13; anchors.verticalCenter: parent.verticalCenter }
            }
            // left opens the player, the middle button plays or pauses
            MouseArea {
                anchors.fill: parent
                acceptedButtons: Qt.LeftButton | Qt.MiddleButton
                cursorShape: Qt.PointingHandCursor
                onClicked: e => e.button === Qt.MiddleButton ? Media.player?.togglePlaying() : UI.toggle("player", bar.name, UI.placeOf(parent, bar.margins.left, bar.margins.top || bar.screen.height - bar.h - bar.margins.bottom))
            }
        }
    }
    Component {
        id: focusPart
        Island {
            show: Focus.running
            width: focus.implicitWidth + 28
            Row {
                id: focus
                anchors.centerIn: parent
                spacing: 7
                Icon { text: Focus.onBreak ? "󰅶" : "󰔛"; size: bar.iconSize; color: Focus.onBreak ? Theme.tertiary : Theme.secondary; anchors.verticalCenter: parent.verticalCenter }
                Label { text: Focus.clock; size: 13; font.bold: true; anchors.verticalCenter: parent.verticalCenter }
            }
            MouseArea {
                anchors.fill: parent; cursorShape: Qt.PointingHandCursor
                acceptedButtons: Qt.LeftButton | Qt.RightButton
                onClicked: e => e.button === Qt.RightButton ? Focus.stop() : UI.toggle("focus", bar.name)
            }
        }
    }
    Component {
        id: trayPart
        Island {
            show: !bar.compact && SystemTray.items.values.length > 0
            width: tray.implicitWidth + 24
            Row {
                id: tray
                anchors.centerIn: parent
                spacing: 10
                Repeater {
                    model: SystemTray.items
                    MouseArea {
                        required property var modelData
                        width: 18; height: bar.h
                        acceptedButtons: Qt.LeftButton | Qt.RightButton | Qt.MiddleButton
                        cursorShape: Qt.PointingHandCursor
                        onClicked: e => {
                            if (e.button === Qt.MiddleButton) modelData.secondaryActivate();
                            else if (e.button === Qt.RightButton || modelData.onlyMenu) { TrayState.item = modelData; UI.toggle("tray", bar.name); }
                            else modelData.activate();
                        }
                        // Tray icons in one light color from the wallpaper: first lift dark icons, then tint.
                        // Two steps, as MultiEffect brightens after it tints. Shades inside a logo stay visible.
                        Item {
                            anchors.centerIn: parent; width: 16; height: 16
                            layer.enabled: true
                            layer.effect: MultiEffect { colorization: 1; colorizationColor: Theme.secondary }
                            IconImage {
                                anchors.fill: parent; source: modelData.icon
                                layer.enabled: true
                                layer.effect: MultiEffect { brightness: 0.65 }
                            }
                        }
                    }
                }
            }
        }
    }
    Component {
        id: framegenPart
        Island {
            show: Game.open
            width: framegen.implicitWidth + 24
            Row {
                id: framegen
                anchors.centerIn: parent
                spacing: 7
                Icon { text: "󰓅"; size: bar.iconSize; color: FrameGen.current ? Theme.secondary : Theme.muted; anchors.verticalCenter: parent.verticalCenter }
                Label { text: FrameGen.label + (Stats.gpu >= 0 ? " · " + Math.round(Stats.gpu * 100) + "%" : ""); size: 13; font.bold: true; anchors.verticalCenter: parent.verticalCenter }
            }
            MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: UI.toggle("framegen", bar.name) }
        }
    }
    Component {
        id: equalizerPart
        Island {
            width: equalizer.implicitWidth + 24
            Row {
                id: equalizer
                anchors.centerIn: parent
                spacing: 7
                Icon { text: "󰺢"; size: bar.iconSize; color: Equalizer.on ? Theme.secondary : Theme.muted; anchors.verticalCenter: parent.verticalCenter }
                Label { text: Equalizer.label; size: 13; font.bold: true; color: Equalizer.on ? Theme.text : Theme.muted; anchors.verticalCenter: parent.verticalCenter }
            }
            // left opens the bands, right switches on or off
            MouseArea {
                anchors.fill: parent
                acceptedButtons: Qt.LeftButton | Qt.RightButton
                cursorShape: Qt.PointingHandCursor
                onClicked: e => e.button === Qt.RightButton ? Equalizer.setOn(!Equalizer.on) : UI.toggle("equalizer", bar.name)
            }
        }
    }
    Component {
        id: awakePart
        Island {
            show: Awake.on
            width: 40
            Icon { anchors.centerIn: parent; text: "󰅶"; size: bar.iconSize; color: Theme.secondary }
            MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: Awake.toggle() }
        }
    }
    Component {
        id: micPart
        Island {
            readonly property bool muted: Audio.source?.audio?.muted ?? false
            show: Audio.listeners.length > 0
            width: mic.implicitWidth + 24
            Row {
                id: mic
                anchors.centerIn: parent
                spacing: 7
                Icon { text: parent.parent.muted ? "󰍭" : "󰍬"; size: bar.iconSize; color: parent.parent.muted ? Theme.muted : Theme.error; anchors.verticalCenter: parent.verticalCenter }
                Label {
                    visible: !bar.compact
                    width: Math.min(160, implicitWidth)
                    text: Audio.title(Audio.listeners[0]) + (Audio.listeners.length > 1 ? " +" + (Audio.listeners.length - 1) : ""); size: 13; anchors.verticalCenter: parent.verticalCenter
                }
            }
            // left opens the sound menu, right mutes
            MouseArea {
                anchors.fill: parent
                acceptedButtons: Qt.LeftButton | Qt.RightButton
                cursorShape: Qt.PointingHandCursor
                onClicked: e => e.button === Qt.RightButton ? Audio.toggleMute(Audio.source) : UI.toggle("sound", bar.name)
            }
        }
    }
    Component {
        id: recordPart
        Island {
            show: Recorder.active || Recorder.converting
            width: rec.implicitWidth + 24
            Row {
                id: rec
                anchors.centerIn: parent
                spacing: 7
                Icon { text: "󰑊"; size: bar.iconSize; color: Theme.error; anchors.verticalCenter: parent.verticalCenter }
                Label { text: Recorder.active ? Recorder.clock : "GIF…"; size: 13; font.bold: true; anchors.verticalCenter: parent.verticalCenter }
            }
            MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: Recorder.stop() }
        }
    }
    Component {
        id: updatesPart
        Island {
            show: Config.s.updatesCheck && Updates.count > 0
            width: waiting.implicitWidth + 24
            Row {
                id: waiting
                anchors.centerIn: parent
                spacing: 7
                Icon { text: "󰚰"; size: bar.iconSize; color: Theme.secondary; anchors.verticalCenter: parent.verticalCenter }
                Label { text: Updates.count; size: 13; font.bold: true; anchors.verticalCenter: parent.verticalCenter }
            }
            // left opens the settings with the list, right updates
            MouseArea {
                anchors.fill: parent
                acceptedButtons: Qt.LeftButton | Qt.RightButton
                cursorShape: Qt.PointingHandCursor
                onClicked: e => e.button === Qt.RightButton ? Updates.run() : UI.settings("System")
            }
        }
    }
    Component {
        id: usagePart
        Island {
            width: usage.implicitWidth + 24
            Row {
                id: usage
                anchors.centerIn: parent
                spacing: 7
                // the number is the 5 hour limit, the logo also warns about the week
                ClaudeLogo { size: 15; color: AiUsage.color(AiUsage.used, Theme.secondary); anchors.verticalCenter: parent.verticalCenter }
                readonly property real fiveHour: AiUsage.fiveHour?.used ?? -1
                Label { text: AiUsage.percent(usage.fiveHour); size: 13; font.bold: true; color: AiUsage.color(usage.fiveHour, Theme.text); anchors.verticalCenter: parent.verticalCenter }
            }
            MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: UI.toggle("usage", bar.name) }
        }
    }
    Component {
        id: petPart
        Island {
            width: pet.implicitWidth + 24
            Component.onCompleted: Stats.pets++
            Component.onDestruction: Stats.pets--
            Row {
                id: pet
                anchors.centerIn: parent
                spacing: 7
                readonly property real load: Math.max(0, Config.s.petSource === "gpu" ? Stats.gpu : Config.s.petSource === "mem" ? Stats.mem : Stats.cpu)
                Pet { id: runner; load: pet.load; anchors.verticalCenter: parent.verticalCenter }
                // as wide as two digits, so the bar stays still
                Label {
                    visible: Config.s.petPercent
                    width: Math.max(implicitWidth, digits.advanceWidth)
                    text: Math.round(pet.load * 100) + "%"; size: 13; font.bold: true
                    color: runner.hot ? Theme.error : Theme.text
                    horizontalAlignment: Text.AlignRight; anchors.verticalCenter: parent.verticalCenter
                    TextMetrics { id: digits; font.family: Theme.font; font.pixelSize: 13; font.bold: true; text: "99%" }
                }
            }
            // left opens the resources, right the settings
            MouseArea {
                anchors.fill: parent
                acceptedButtons: Qt.LeftButton | Qt.RightButton
                cursorShape: Qt.PointingHandCursor
                onClicked: e => e.button === Qt.RightButton ? UI.settings("Bar") : UI.toggle("resources", bar.name)
            }
        }
    }
    Component {
        id: statusPart
        Island {
            show: status.width > 0
            width: status.implicitWidth + 24
            BarParts { id: status; anchors.centerIn: parent; spacing: 10; names: Config.s.barStatus; kinds: bar.icons }
        }
    }

    Component {
        id: networkIcon
        Icon {
            readonly property bool show: Networking.devices.values.length > 0 && !Networking.devices.values.some(d => d.connected)
            text: "󰖪"; size: bar.iconSize; color: Theme.error
            width: bar.iconCell; height: bar.h
        }
    }
    Component {
        id: bluetoothIcon
        Icon {
            readonly property bool show: Bt.connected.length > 0
            text: "󰂱"; size: bar.iconSize; color: Theme.secondary; width: bar.iconCell; height: bar.h
            TapHandler { onTapped: UI.settings("Bluetooth") }
        }
    }
    Component {
        id: nightIcon
        Icon { readonly property bool show: Night.active; text: "󰖔"; size: bar.iconSize; color: Theme.secondary; width: bar.iconCell; height: bar.h }
    }
    Component {
        id: soundIcon
        Item {
            width: bar.iconCell; height: bar.h
            // the speaker is drawn smaller than the other glyphs
            Icon { id: vol; anchors.centerIn: parent; text: Audio.icon(Audio.volume, Audio.muted); size: bar.iconSize + 3; color: Audio.muted ? Theme.error : Theme.secondary; height: bar.h }
            // left opens the menu, right mutes, the wheel changes the volume
            MouseArea {
                anchors { fill: parent; leftMargin: -5; rightMargin: -5 }
                acceptedButtons: Qt.LeftButton | Qt.RightButton
                cursorShape: Qt.PointingHandCursor
                onClicked: e => e.button === Qt.RightButton ? Audio.toggleMute(Audio.sink) : UI.toggle("sound", bar.name)
                onWheel: e => Audio.setVolume(Audio.sink, Audio.volume + (e.angleDelta.y > 0 ? 0.05 : -0.05))
            }
        }
    }
    Component {
        id: bellIcon
        Item {
            width: bar.iconCell; height: bar.h
            Icon { id: bell; anchors.centerIn: parent; text: Notifs.dnd ? "󰂛" : Notifs.count ? "󱅫" : "󰂚"; size: bar.iconSize; color: Notifs.dnd ? Theme.muted : Theme.secondary; height: bar.h }
            MouseArea {
                anchors { fill: parent; leftMargin: -5; rightMargin: -5 }
                cursorShape: Qt.PointingHandCursor
                onClicked: UI.toggle("notifications", bar.name)
            }
        }
    }
}
