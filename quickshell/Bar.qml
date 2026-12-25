import Quickshell
import Quickshell.Hyprland
import Quickshell.Networking
import Quickshell.Services.SystemTray
import Quickshell.Wayland
import Quickshell.Widgets
import QtQuick
import QtQuick.Effects

// Which part sits where comes from the settings (Bar): barLeft, barCenter,
// barRight, and barStatus for the icons that share one island. barShape decides what they lie on:
// pills (each part its own), groups (one for left, middle and right), floating (one for all) or full (from edge to edge).
PanelWindow {
    id: bar
    required property var modelData
    readonly property string name: modelData.name
    readonly property bool compact: width < 1400
    readonly property var monitor: Hyprland.monitorFor(modelData)
    readonly property int h: Config.s.barHeight
    // text and icons grow with the setting, but never out of the bar
    readonly property real zoom: Math.min(h / 24, Math.max(0.7, Math.min(1.6, Config.s.barScale / 100)))
    function px(n) { return Math.round(n * zoom); }
    // Matches the 16 px tray icons, measured with JetBrainsMono Nerd Font Propo. If the icons look
    // small and narrow, the shell runs with a fallback font: restart it after installing fonts.
    readonly property int iconSize: px(17)
    // Same cell as a tray icon, so both islands have an even rhythm.
    readonly property int iconCell: px(18)
    // One rhythm for all parts, on whole pixels or icons get blurred: from what a part shows to its side,
    // between an icon and its text, and between icons that stand next to each other.
    // Without boxes around the parts there is no edge to keep away from, so they move together.
    readonly property int pad: loose ? px(6) : px(12)
    readonly property int near: px(7)
    readonly property int apart: px(10)

    readonly property string shape: ["groups", "floating", "full"].includes(Config.s.barShape) ? Config.s.barShape : "pills"
    // the parts share a box, so they have none of their own
    readonly property bool joined: shape !== "pills"
    // nothing is drawn around a single part
    readonly property bool loose: joined || bare && (line === 0 || Theme.pixel)
    readonly property bool full: shape === "full"
    readonly property bool bare: joined || Theme.lantern || Config.s.barFill === "none"
    readonly property int line: Math.max(0, Config.s.barBorder)
    readonly property int round: full ? 0 : Math.min(h / 2, Config.s.barRound >= 0 ? Config.s.barRound : Theme.radius + 3)
    readonly property int curve: full && Config.s.barCurves && Config.s.barFill !== "none" && !Theme.pixel ? Math.max(10, Theme.radius + 4) : 0
    readonly property int gap: loose ? Math.round(Config.s.barSpacing / 2) : Config.s.barSpacing
    // room between the box and what is in it, so nothing touches its round ends
    readonly property int inset: (loose ? px(12) - pad : 0) + (joined ? Math.max(2, Math.round(round / 3)) : 0)

    screen: modelData
    visible: UI.onScreen(Config.s.barScreens, name)
    anchors { top: !Theme.barBottom; bottom: Theme.barBottom; left: true; right: true }
    // The window reaches the edge of the screen, so the mouse finds a hidden bar there.
    implicitHeight: h + UI.barEdge + curve
    readonly property bool hides: Config.s.barHide !== "never"
    // a hidden one lies over everything else at its edge
    exclusionMode: hides ? ExclusionMode.Ignore : ExclusionMode.Normal
    exclusiveZone: h + UI.barEdge
    color: "transparent"
    WlrLayershell.namespace: "rice-bar"
    mask: Region { item: hiding.shown ? reach : brim }
    Item { id: reach; width: parent.width; height: bar.h + UI.barEdge; y: Theme.barBottom ? bar.curve : 0 }
    Item { id: brim; width: parent.width; height: 2; y: Theme.barBottom ? parent.height - height : 0 }
    HoverHandler { id: over; onHoveredChanged: UI.onBar = hovered ? bar.name : UI.onBar === bar.name ? "" : UI.onBar }
    EdgeHide { id: hiding; mode: Config.s.barHide; screenName: bar.name; hovered: over.hovered; held: (Dock.overBar && UI.onDock === bar.name) || UI.panel !== "" && UI.screen === bar.name && bar.panels.includes(UI.panel) }
    // these open from the bar
    readonly property var panels: ["dashboard", "calendar", "tray", "notifications", "sound", "usage", "player", "resources", "framegen", "equalizer", "focus"]
    // where a part is on the screen, for its panel
    function place(item) { return UI.placeOf(item, 0, Theme.barBottom ? bar.screen.height - bar.height : 0); }

    // panels have their usual spot, but a short bar is far from it
    function open(panel, item) { UI.toggle(panel, name, body.width < body.most * 0.95 ? place(item) : null); }

    readonly property color plain: plate.base
    // Some themes have clock and workspaces large on the free desktop, see Desktop.qml and Lanterns.qml
    readonly property bool free: Theme.style !== "" && !Spaces.covered(name)
    component Island: Rectangle {
        property alias hovered: hover.hovered
        property bool show: true
        // how wide it is without the room at its sides
        property real content: 0
        width: Math.ceil(content) + 2 * bar.pad
        implicitHeight: bar.h
        radius: bar.round
        property color fill: bar.plain
        color: Theme.pixel || bar.joined ? "transparent" : fill
        border { width: Theme.pixel || bar.joined ? 0 : bar.line; color: Theme.alpha(Theme.primary, 0.6) }
        Loader { anchors.fill: parent; active: Theme.pixel && !bar.joined && Config.s.barFill !== "none"; sourceComponent: PixelBox { dot: 3; fill: Qt.rgba(bar.plain.r, bar.plain.g, bar.plain.b, 1) } }
        Gloss { shown: !bar.joined && Config.s.barFill !== "none" }
        // the first one in its row has nothing to be divided from; `parent` is the loader in BarParts
        Rectangle { visible: bar.joined && Config.s.barDividers && (parent.parent?.x ?? 0) > 0; x: -Math.round((bar.gap + 1) / 2); width: 1; height: Math.round(bar.h * 0.45); anchors.verticalCenter: parent.verticalCenter; color: Theme.alpha(Theme.text, 0.22) }
        HoverHandler { id: hover }
    }
    // with the taskbar of the kawaii XP theme, window titles and the time are down there
    function only(names) { return Dock.taskbar ? (names ?? []).filter(n => n !== "title") : names; }
    readonly property var islands: ({ launcher: launcherPart, workspaces: workspacesPart, title: titlePart, clock: clockPart,
        awake: awakePart, mic: micPart, record: recordPart, updates: updatesPart, media: mediaPart, focus: focusPart, tray: trayPart, framegen: framegenPart, equalizer: equalizerPart, usage: usagePart, pet: petPart, status: statusPart })
    readonly property var icons: ({ network: networkIcon, bluetooth: bluetoothIcon, night: nightIcon,
        sound: soundIcon, notifications: bellIcon })

    component Back: Plate { fill: Config.s.barFill; line: bar.line; radius: bar.round; height: bar.h }
    component Group: Back {
        property BarParts row
        shown: bar.shape === "groups" && row.width > 0
        x: row.x - bar.inset; width: row.width + 2 * bar.inset
    }
    Item {
        id: body
        // as long as the settings say, but the parts always fit in
        readonly property int most: bar.width - (bar.full ? 0 : 2 * UI.barEdge)
        readonly property int least: 2 * Math.max(leftParts.width, rightParts.width) + middleParts.width + 4 * Math.max(8, bar.gap) + 2 * bar.inset
        width: bar.full ? most : Math.min(most, Math.max(least, Math.round(most * Math.max(30, Math.min(100, Config.s.barLength)) / 100)))
        height: bar.h
        x: Math.round((parent.width - width) / 2)
        // slides out over the edge
        readonly property int home: Theme.barBottom ? bar.curve : UI.barEdge
        y: home + Math.round((1 - hiding.part) * (Theme.barBottom ? 1 : -1) * (bar.h + UI.barEdge + bar.curve))
        opacity: hiding.part > 0 ? 1 : 0
        // without a background the text gets a glow, or it is lost on a picture as light as itself
        layer.enabled: Config.s.barFill === "none" && !Theme.lantern
        layer.effect: MultiEffect { shadowEnabled: true; shadowColor: Theme.surface; shadowBlur: 0.35; shadowScale: 1; shadowVerticalOffset: 0; blurMax: 16 }

        Back {
            id: plate
            shown: bar.shape === "floating" || bar.full
            width: parent.width
            // from edge to edge only one side has a border, it is the line below
            line: bar.full ? 0 : bar.line
            Rectangle { visible: bar.full && bar.line > 0 && !Theme.pixel; x: bar.curve; width: parent.width - 2 * x; height: bar.line; y: Theme.barBottom ? 0 : parent.height - height; color: plate.border.color }
        }
        Repeater {
            model: bar.curve ? 2 : 0
            Curve {
                required property int index
                mirrored: index === 1; below: Theme.barBottom
                width: bar.curve; height: bar.curve
                x: index ? body.width - width : 0; y: Theme.barBottom ? -height : bar.h
                fill: plate.base; line: plate.border.color; thick: bar.line
            }
        }
        Group { row: leftParts }
        Group { row: middleParts }
        Group { row: rightParts }
        BarParts { id: leftParts; x: bar.inset; spacing: bar.gap; names: bar.only(Config.s.barLeft); kinds: bar.islands }
        BarParts { id: middleParts; spacing: bar.gap; names: bar.only(Config.s.barCenter); kinds: bar.islands; x: Math.round((parent.width - width) / 2) }
        // these only show when there is something to say, whatever the order in the settings is
        BarParts { id: rightParts; spacing: bar.gap; names: ["awake", "mic", "record", "updates", ...bar.only(Config.s.barRight)]; kinds: bar.islands; x: parent.width - width - bar.inset }
    }

    Component {
        id: launcherPart
        Island {
            content: bar.iconCell
            readonly property color tint: logo.containsMouse ? Theme.tertiary : Theme.primary
            fill: bar.bare ? bar.plain : tint
            Icon { anchors.centerIn: parent; text: Config.s.barLogo || "󰣇"; size: bar.iconSize; color: bar.bare || Theme.pixel ? parent.tint : Theme.ink }
            MouseArea {
                id: logo
                anchors.fill: parent
                hoverEnabled: true
                cursorShape: Qt.PointingHandCursor
                acceptedButtons: Qt.LeftButton | Qt.RightButton
                onClicked: e => e.button === Qt.RightButton ? UI.settings() : bar.open("dashboard", parent)
            }
        }
    }
    Component {
        id: workspacesPart
        Island {
            show: !(Theme.lantern && bar.free)
            id: spaces
            content: dots.width - startSlack - endSlack
            readonly property int startSlack: word.visible ? 0 : marks.count ? marks.itemAt(0)?.slack ?? 0 : 0
            readonly property int endSlack: more.visible ? 3 : marks.count ? marks.itemAt(marks.count - 1)?.slack ?? 0 : 0
            WheelHandler { acceptedDevices: PointerDevice.Mouse | PointerDevice.TouchPad; onWheel: e => Spaces.step(bar.name, e.angleDelta.y > 0 ? -1 : 1) }
            Row {
                id: dots
                x: bar.pad - spaces.startSlack
                Label { id: word; visible: Theme.pixel && !bar.compact; height: bar.h; rightPadding: bar.near; size: bar.px(13); font.bold: true; text: "Workspace " + (Spaces.place(bar.monitor?.activeWorkspace?.id ?? 1).n) }
                Repeater {
                    id: marks
                    model: ScriptModel { values: Spaces.shown(bar.name); objectProp: "id" }
                    MouseArea {
                        id: spot
                        required property var modelData
                        readonly property var ws: modelData.ws
                        readonly property var windows: ws?.toplevels.values ?? []
                        width: mark.implicitWidth; height: bar.h
                        readonly property int slack: mark.slack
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
                    Icon { anchors.centerIn: parent; text: "󰐕"; size: bar.px(11); color: more.containsMouse ? Theme.tertiary : Theme.alpha(Theme.muted, 0.6) }
                }
            }
        }
    }
    Component {
        id: titlePart
        Island {
            readonly property var window: Hyprland.activeToplevel
            show: !bar.compact && window?.monitor?.name === bar.name && title.text !== ""
            content: Math.min(392, title.implicitWidth)
            Label { id: title; anchors { fill: parent; leftMargin: bar.pad; rightMargin: bar.pad } text: parent.window?.title ?? ""; size: bar.px(13); color: Theme.muted }
        }
    }
    Component {
        id: clockPart
        Island {
            id: center
            readonly property bool sky: Config.s.barWeather && Weather.data !== null && (Dock.taskbar || !bar.compact)
            show: Dock.taskbar ? sky : !(bar.free && Widgets.bigClock(bar.name))
            content: middle.implicitWidth
            fill: hovered && Config.s.barFill !== "none" ? Theme.alpha(Theme.raised, Math.max(0.85, Theme.glassAlpha)) : bar.plain
            Row {
                id: middle
                anchors.centerIn: parent
                spacing: bar.apart
                Label { visible: !Dock.taskbar; text: Qt.formatDateTime(clock.date, UI.clockFormat); size: bar.px(13); anchors.verticalCenter: parent.verticalCenter; font.bold: true }
                Label { visible: !Dock.taskbar && Config.s.barDate && Config.s.clockFormat === ""; text: Qt.locale("en_GB").toString(clock.date, "ddd d MMM"); size: bar.px(13); anchors.verticalCenter: parent.verticalCenter; color: Theme.muted }
                Row {
                    anchors.verticalCenter: parent.verticalCenter
                    visible: center.sky
                    spacing: bar.near
                    Icon { text: Weather.icon(Weather.data?.current.weather_code, Weather.data?.current.is_day); size: bar.iconSize; color: Theme.secondary; anchors.verticalCenter: parent.verticalCenter }
                    Label { text: Weather.data ? Weather.deg(Weather.data.current.temperature_2m) : ""; size: bar.px(13); anchors.verticalCenter: parent.verticalCenter }
                }
            }
            SystemClock { id: clock; precision: Config.s.clockSeconds ? SystemClock.Seconds : SystemClock.Minutes }
            MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: bar.open("calendar", parent) }
        }
    }
    Component {
        id: mediaPart
        Island {
            show: !bar.compact && Media.title !== ""
            content: media.implicitWidth
            Row {
                id: media
                anchors { left: parent.left; leftMargin: bar.pad; verticalCenter: parent.verticalCenter }
                spacing: bar.near
                Icon { text: Media.player?.isPlaying ? "󰝚" : "󰏤"; size: bar.iconSize; color: Theme.secondary; anchors.verticalCenter: parent.verticalCenter }
                Label { width: Math.min(260, implicitWidth); text: Media.title + (Media.artist ? " · " + Media.artist : ""); size: bar.px(13); anchors.verticalCenter: parent.verticalCenter }
            }
            // left opens the player, the middle button plays or pauses
            MouseArea {
                anchors.fill: parent
                acceptedButtons: Qt.LeftButton | Qt.MiddleButton
                cursorShape: Qt.PointingHandCursor
                onClicked: e => e.button === Qt.MiddleButton ? Media.player?.togglePlaying() : UI.toggle("player", bar.name, bar.place(parent))
            }
        }
    }
    Component {
        id: focusPart
        Island {
            show: Focus.running
            content: focus.implicitWidth
            Row {
                id: focus
                anchors.centerIn: parent
                spacing: bar.near
                Icon { text: Focus.onBreak ? "󰅶" : "󰔛"; size: bar.iconSize; color: Focus.onBreak ? Theme.tertiary : Theme.secondary; anchors.verticalCenter: parent.verticalCenter }
                Label { text: Focus.clock; size: bar.px(13); font.bold: true; anchors.verticalCenter: parent.verticalCenter }
            }
            MouseArea {
                anchors.fill: parent; cursorShape: Qt.PointingHandCursor
                acceptedButtons: Qt.LeftButton | Qt.RightButton
                onClicked: e => e.button === Qt.RightButton ? Focus.stop() : bar.open("focus", parent)
            }
        }
    }
    Component {
        id: trayPart
        Island {
            show: !bar.compact && SystemTray.items.values.length > 0
            content: tray.implicitWidth
            Row {
                id: tray
                anchors.centerIn: parent
                spacing: bar.apart
                Repeater {
                    model: SystemTray.items
                    MouseArea {
                        required property var modelData
                        width: bar.iconCell; height: bar.h
                        acceptedButtons: Qt.LeftButton | Qt.RightButton | Qt.MiddleButton
                        cursorShape: Qt.PointingHandCursor
                        onClicked: e => {
                            if (e.button === Qt.MiddleButton) modelData.secondaryActivate();
                            else if (e.button === Qt.RightButton || modelData.onlyMenu) { TrayState.item = modelData; bar.open("tray", parent); }
                            else modelData.activate();
                        }
                        // Tray icons in one light color from the wallpaper: first lift dark icons, then tint.
                        // Two steps, as MultiEffect brightens after it tints. Shades inside a logo stay visible.
                        // Drawn twice as large and shown at half, so the layers do not cost sharpness.
                        Item {
                            anchors.centerIn: parent; width: 2 * bar.px(16); height: width; scale: 0.5
                            layer.enabled: true
                            layer.smooth: true
                            layer.effect: MultiEffect { colorization: 1; colorizationColor: Theme.secondary }
                            IconImage {
                                anchors.fill: parent; source: modelData.icon; mipmap: true
                                layer.enabled: true
                                layer.smooth: true
                                layer.effect: MultiEffect { brightness: 0.4 }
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
            content: framegen.implicitWidth
            Row {
                id: framegen
                anchors.centerIn: parent
                spacing: bar.near
                Icon { text: "󰓅"; size: bar.iconSize; color: FrameGen.current ? Theme.secondary : Theme.muted; anchors.verticalCenter: parent.verticalCenter }
                Label { text: FrameGen.label + (Stats.gpu >= 0 ? " · " + Math.round(Stats.gpu * 100) + "%" : ""); size: bar.px(13); font.bold: true; anchors.verticalCenter: parent.verticalCenter }
            }
            MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: bar.open("framegen", parent) }
        }
    }
    Component {
        id: equalizerPart
        Island {
            content: equalizer.implicitWidth
            Row {
                id: equalizer
                anchors.centerIn: parent
                spacing: bar.near
                Icon { text: "󰺢"; size: bar.iconSize; color: Equalizer.on ? Theme.secondary : Theme.muted; anchors.verticalCenter: parent.verticalCenter }
                Label { text: Equalizer.label; size: bar.px(13); font.bold: true; color: Equalizer.on ? Theme.text : Theme.muted; anchors.verticalCenter: parent.verticalCenter }
            }
            // left opens the bands, right switches on or off
            MouseArea {
                anchors.fill: parent
                acceptedButtons: Qt.LeftButton | Qt.RightButton
                cursorShape: Qt.PointingHandCursor
                onClicked: e => e.button === Qt.RightButton ? Equalizer.setOn(!Equalizer.on) : bar.open("equalizer", parent)
            }
        }
    }
    Component {
        id: awakePart
        Island {
            show: Awake.on
            content: bar.iconCell
            Icon { anchors.centerIn: parent; text: "󰅶"; size: bar.iconSize; color: Theme.secondary }
            MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: Awake.toggle() }
        }
    }
    Component {
        id: micPart
        Island {
            readonly property bool muted: Audio.source?.audio?.muted ?? false
            show: Audio.listeners.length > 0
            content: mic.implicitWidth
            Row {
                id: mic
                anchors.centerIn: parent
                spacing: bar.near
                Icon { text: parent.parent.muted ? "󰍭" : "󰍬"; size: bar.iconSize; color: parent.parent.muted ? Theme.muted : Theme.error; anchors.verticalCenter: parent.verticalCenter }
                Label {
                    visible: !bar.compact
                    width: Math.min(160, implicitWidth)
                    text: Audio.title(Audio.listeners[0]) + (Audio.listeners.length > 1 ? " +" + (Audio.listeners.length - 1) : ""); size: bar.px(13); anchors.verticalCenter: parent.verticalCenter
                }
            }
            // left opens the sound menu, right mutes
            MouseArea {
                anchors.fill: parent
                acceptedButtons: Qt.LeftButton | Qt.RightButton
                cursorShape: Qt.PointingHandCursor
                onClicked: e => e.button === Qt.RightButton ? Audio.toggleMute(Audio.source) : bar.open("sound", parent)
            }
        }
    }
    Component {
        id: recordPart
        Island {
            show: Recorder.active || Recorder.converting
            content: rec.implicitWidth
            Row {
                id: rec
                anchors.centerIn: parent
                spacing: bar.near
                Icon { text: "󰑊"; size: bar.iconSize; color: Theme.error; anchors.verticalCenter: parent.verticalCenter }
                Label { text: Recorder.active ? Recorder.clock : "GIF…"; size: bar.px(13); font.bold: true; anchors.verticalCenter: parent.verticalCenter }
            }
            MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: Recorder.stop() }
        }
    }
    Component {
        id: updatesPart
        Island {
            show: Config.s.updatesCheck && Updates.count > 0
            content: waiting.implicitWidth
            Row {
                id: waiting
                anchors.centerIn: parent
                spacing: bar.near
                Icon { text: "󰚰"; size: bar.iconSize; color: Theme.secondary; anchors.verticalCenter: parent.verticalCenter }
                Label { text: Updates.count; size: bar.px(13); font.bold: true; anchors.verticalCenter: parent.verticalCenter }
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
            content: usage.implicitWidth
            Row {
                id: usage
                anchors.centerIn: parent
                spacing: bar.near
                // the number is the 5 hour limit, the logo also warns about the week
                ClaudeLogo { size: bar.px(15); color: AiUsage.color(AiUsage.used, Theme.secondary); anchors.verticalCenter: parent.verticalCenter }
                readonly property real fiveHour: AiUsage.fiveHour?.used ?? -1
                Label { text: AiUsage.percent(usage.fiveHour); size: bar.px(13); font.bold: true; color: AiUsage.color(usage.fiveHour, Theme.text); anchors.verticalCenter: parent.verticalCenter }
            }
            MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: bar.open("usage", parent) }
        }
    }
    Component {
        id: petPart
        Island {
            content: pet.implicitWidth
            Component.onCompleted: Stats.pets++
            Component.onDestruction: Stats.pets--
            Row {
                id: pet
                anchors.centerIn: parent
                spacing: bar.near
                readonly property real load: Math.max(0, Config.s.petSource === "gpu" ? Stats.gpu : Config.s.petSource === "mem" ? Stats.mem : Stats.cpu)
                Pet { id: runner; load: pet.load; anchors.verticalCenter: parent.verticalCenter }
                // as wide as two digits, so the bar stays still
                Label {
                    visible: Config.s.petPercent
                    width: Math.max(implicitWidth, digits.advanceWidth)
                    text: Math.round(pet.load * 100) + "%"; size: bar.px(13); font.bold: true
                    color: runner.hot ? Theme.error : Theme.text
                    horizontalAlignment: Text.AlignRight; anchors.verticalCenter: parent.verticalCenter
                    TextMetrics { id: digits; font.family: Theme.font; font.pixelSize: Math.round(bar.px(13) * Theme.textScale); font.bold: true; text: "99%" }
                }
            }
            // left opens the resources, right the settings
            MouseArea {
                anchors.fill: parent
                acceptedButtons: Qt.LeftButton | Qt.RightButton
                cursorShape: Qt.PointingHandCursor
                onClicked: e => e.button === Qt.RightButton ? UI.settings("Bar") : bar.open("resources", parent)
            }
        }
    }
    Component {
        id: statusPart
        Island {
            show: status.width > 0
            content: status.implicitWidth
            BarParts { id: status; anchors.centerIn: parent; spacing: bar.apart; names: Config.s.barStatus; kinds: bar.icons }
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
                onClicked: e => e.button === Qt.RightButton ? Audio.toggleMute(Audio.sink) : bar.open("sound", parent)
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
                onClicked: bar.open("notifications", parent)
            }
        }
    }
}
