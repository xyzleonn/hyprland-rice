import Quickshell
import QtQuick
import QtQuick.Layouts

// Notes in a window from the year 2001, a cute one, in the colors of the wallpaper.
FloatingWindow {
    id: win
    title: "Notes"
    implicitWidth: 720
    implicitHeight: 520
    minimumSize: Qt.size(480, 340)
    color: "transparent"
    onVisibleChanged: if (!visible) Notes.window = false

    readonly property string letters: "FantasqueSansM Nerd Font"
    readonly property color face: Theme.raised
    readonly property color light: Qt.lighter(face, 1.5)
    readonly property color dark: Qt.darker(face, 1.7)
    readonly property color paper: Theme.dark ? Theme.surface : Qt.lighter(Theme.surface, 1.03)
    readonly property var shown: {
        const q = search.text.trim().toLowerCase();
        return Notes.notes.filter(n => !q || Notes.plain(n.text).toLowerCase().includes(q));
    }
    function fresh() { search.text = ""; Notes.create(); edit.forceActiveFocus(); }

    component Txt: Text {
        color: Theme.text
        font { family: win.letters; pixelSize: 14 }
        textFormat: Text.PlainText
        elide: Text.ElideRight
        verticalAlignment: Text.AlignVCenter
    }
    // Light from the top left, the other way round when it is sunken.
    component Bevel: Rectangle {
        property bool sunken: false
        color: win.face
        Rectangle { width: parent.width; height: 1; color: parent.sunken ? win.dark : win.light }
        Rectangle { width: 1; height: parent.height; color: parent.sunken ? win.dark : win.light }
        Rectangle { width: parent.width; height: 1; anchors.bottom: parent.bottom; color: parent.sunken ? win.light : win.dark }
        Rectangle { width: 1; height: parent.height; anchors.right: parent.right; color: parent.sunken ? win.light : win.dark }
    }
    component Push: Bevel {
        id: push
        property string text
        property bool strong: false
        readonly property bool pressed: area.pressed
        signal clicked()
        implicitWidth: label.implicitWidth + 24
        implicitHeight: 30
        sunken: pressed
        activeFocusOnTab: true
        opacity: enabled ? 1 : 0.45
        gradient: Gradient {
            GradientStop { position: 0; color: push.strong ? Qt.lighter(Theme.primary, 1.12) : Qt.lighter(win.face, area.containsMouse ? 1.5 : 1.25) }
            GradientStop { position: 1; color: push.strong ? Qt.darker(Theme.primary, 1.12) : win.face }
        }
        Keys.onReturnPressed: clicked()
        Keys.onSpacePressed: clicked()
        Txt { id: label; anchors.centerIn: parent; text: push.text; color: push.strong ? Theme.ink : Theme.text; font.bold: push.strong }
        Rectangle { anchors { fill: parent; margins: 3 } visible: push.activeFocus; color: "transparent"; border { width: 1; color: push.strong ? Theme.ink : Theme.muted } }
        MouseArea { id: area; anchors.fill: parent; hoverEnabled: true; onClicked: push.clicked() }
    }
    component Heart: PixelArt {
        property color ink: Theme.primary
        dot: 2
        rows: [".##.##.", "#######", "#######", ".#####.", "..###..", "...#..."]
        inks: ({ "#": ink.toString() })
    }

    Shortcut { sequence: "Ctrl+N"; onActivated: win.fresh() }
    Shortcut { sequence: "Ctrl+F"; onActivated: search.forceActiveFocus() }

    Rectangle {
        anchors.fill: parent
        topLeftRadius: 9; topRightRadius: 9
        color: Qt.darker(Theme.primary, 1.35)
        Keys.onEscapePressed: Notes.window = false
        // files may have changed while another window was in front
        readonly property bool front: Window.active
        onFrontChanged: if (front) Notes.refresh(); else Notes.flush()

        // ---- title bar ----
        Rectangle {
            id: bar
            width: parent.width; height: 32
            topLeftRadius: 9; topRightRadius: 9
            gradient: Gradient {
                GradientStop { position: 0; color: Qt.darker(Theme.primary, 1.1) }
                GradientStop { position: 0.12; color: Qt.lighter(Theme.primary, 1.15) }
                GradientStop { position: 0.35; color: Theme.primary }
                GradientStop { position: 0.85; color: Theme.primary }
                GradientStop { position: 1; color: Qt.darker(Theme.primary, 1.3) }
            }
            DragHandler { target: null; onActiveChanged: if (active) win.startSystemMove() }
            Row {
                anchors { left: parent.left; leftMargin: 11; verticalCenter: parent.verticalCenter }
                spacing: 8
                Heart { ink: Theme.ink; anchors.verticalCenter: parent.verticalCenter }
                Txt { text: win.title; color: Theme.ink; font { pixelSize: 15; bold: true } }
            }
            Rectangle {
                anchors { right: parent.right; rightMargin: 6; verticalCenter: parent.verticalCenter }
                width: 22; height: 22; radius: 4
                border { width: 1; color: Theme.ink }
                gradient: Gradient {
                    GradientStop { position: 0; color: Qt.lighter(Theme.error, close.containsMouse ? 1.25 : 1.1) }
                    GradientStop { position: 1; color: Qt.darker(Theme.error, close.pressed ? 1.6 : 1.25) }
                }
                Txt { anchors.centerIn: parent; text: "✕"; color: Theme.ink; font.bold: true }
                MouseArea { id: close; anchors.fill: parent; hoverEnabled: true; onClicked: Notes.window = false }
            }
        }

        Rectangle {
            anchors { fill: parent; topMargin: bar.height; leftMargin: 3; rightMargin: 3; bottomMargin: 3 }
            color: win.face

            // ---- left: search, notes, bunny ----
            Item {
                id: side
                anchors { left: parent.left; top: parent.top; bottom: foot.top; margins: 10; rightMargin: 0 }
                width: 190
                RowLayout {
                    id: tools
                    width: parent.width - 10
                    spacing: 6
                    Push { Layout.fillWidth: true; strong: true; text: "New"; onClicked: win.fresh() }
                    Push { Layout.fillWidth: true; text: "Delete"; enabled: Notes.current !== ""; onClicked: Notes.remove() }
                }
                Bevel {
                    id: finder
                    anchors { top: tools.bottom; topMargin: 8 }
                    width: parent.width - 10; height: 28
                    sunken: true
                    color: win.paper
                    TextInput {
                        id: search
                        anchors { fill: parent; leftMargin: 9; rightMargin: 9 }
                        verticalAlignment: TextInput.AlignVCenter
                        color: Theme.text; selectionColor: Theme.primary; selectedTextColor: Theme.ink
                        font { family: win.letters; pixelSize: 14 }
                        clip: true
                        activeFocusOnTab: true
                        onAccepted: if (win.shown.length) { Notes.open(win.shown[0].file); edit.forceActiveFocus(); }
                        Txt { anchors.fill: parent; visible: search.text === ""; text: "Search"; color: Theme.outline }
                    }
                }
                ListView {
                    id: list
                    anchors { top: finder.bottom; topMargin: 10; bottom: bunny.top; bottomMargin: 8 }
                    width: parent.width
                    clip: true
                    spacing: 4
                    boundsBehavior: Flickable.StopAtBounds
                    model: win.shown
                    // paper tabs, the open one runs into the sheet
                    delegate: Rectangle {
                        id: tab
                        required property var modelData
                        readonly property bool on: modelData.file === Notes.current
                        width: list.width; height: 44
                        color: "transparent"
                        Rectangle { // the list sets x of the outer one itself
                            anchors { fill: parent; leftMargin: tab.on ? 0 : 8 }
                            topLeftRadius: 8; bottomLeftRadius: 8
                            color: tab.on ? win.paper : Qt.tint(win.face, Theme.alpha(Theme.primary, over.containsMouse ? 0.3 : 0.16))
                        }
                        Rectangle { width: 4; height: parent.height - 16; radius: 2; x: tab.on ? 6 : 14; anchors.verticalCenter: parent.verticalCenter; color: tab.on ? Theme.primary : Theme.tertiary; opacity: tab.on ? 1 : 0.6 }
                        Column {
                            anchors { left: parent.left; leftMargin: tab.on ? 17 : 25; right: parent.right; rightMargin: 8; verticalCenter: parent.verticalCenter }
                            Txt { width: parent.width; text: Notes.title(tab.modelData); font.bold: tab.on; maximumLineCount: 1 }
                            Txt { width: parent.width; text: Qt.formatDateTime(new Date(tab.modelData.changed), "d MMM, HH:mm"); color: Theme.muted; font.pixelSize: 12 }
                        }
                        MouseArea { id: over; anchors.fill: parent; hoverEnabled: true; onClicked: { Notes.open(tab.modelData.file); edit.forceActiveFocus(); } }
                    }
                }
                Bunny { id: bunny; x: 4; anchors.bottom: parent.bottom }
                Row {
                    anchors { left: bunny.right; leftMargin: 10; verticalCenter: bunny.verticalCenter }
                    spacing: 6
                    Txt { text: search.text ? win.shown.length + " found" : Notes.notes.length === 1 ? "1 note" : Notes.notes.length + " notes"; color: Theme.muted; font.pixelSize: 13 }
                    Heart { anchors.verticalCenter: parent.verticalCenter }
                }
            }

            // ---- right: formats ----
            Row {
                id: formats
                anchors { left: side.right; top: parent.top; topMargin: 10 }
                height: 26
                spacing: 4
                enabled: Notes.current !== ""
                function use(what) { edit.forceActiveFocus(); what(); }
                Repeater {
                    model: [
                        { sign: "B", bold: true, run: () => edit.toggle("bold") },
                        { sign: "I", italic: true, run: () => edit.toggle("italic") },
                        { sign: "S", strikeout: true, run: () => edit.toggle("strikeout") },
                        { sign: "H", bold: true, size: 19, gap: true, run: () => edit.heading() },
                        { sign: "•", size: 20, gap: true, run: () => edit.list("bullet") },
                        { sign: "1.", run: () => edit.list("number") },
                        { sign: "☑", size: 17, run: () => edit.list("open") }
                    ]
                    // no component of its own: a running shell does not learn new inline ones when it reloads
                    delegate: Item {
                        id: tool
                        required property var modelData
                        required property int index
                        readonly property bool on: [edit.bold, edit.italic, edit.strikeout, edit.head, edit.kind === "bullet", edit.kind === "number", edit.kind === "open" || edit.kind === "done"][index]
                        width: modelData.gap ? 36 : 29; height: 26
                        Rectangle { visible: tool.modelData.gap ?? false; x: 2; width: 1; height: 18; anchors.verticalCenter: parent.verticalCenter; color: win.dark }
                        Push { // stays pressed in while the format is on
                            anchors.right: parent.right
                            width: 29; height: 26
                            sunken: tool.on || pressed
                            onClicked: formats.use(tool.modelData.run)
                            Rectangle { anchors { fill: parent; margins: 1 } visible: tool.on; color: Theme.alpha(Theme.primary, 0.35) }
                            Txt {
                                anchors.centerIn: parent
                                text: tool.modelData.sign
                                font { pixelSize: tool.modelData.size ?? 15; bold: tool.modelData.bold ?? false; italic: tool.modelData.italic ?? false; strikeout: tool.modelData.strikeout ?? false }
                            }
                        }
                    }
                }
            }

            // ---- right: the sheet ----
            Rectangle {
                id: sheet
                anchors { left: side.right; right: parent.right; top: formats.bottom; topMargin: 8; bottom: foot.top; bottomMargin: 10; rightMargin: 10 }
                color: win.paper
                clip: true

                // Little stars, coarse and faint. One picture that repeats every `lines`
                // lines, so it can follow the scrolling.
                Canvas {
                    id: sky
                    readonly property real step: Math.max(12, metrics.height)
                    readonly property int lines: 10
                    readonly property real tile: step * lines
                    readonly property int dot: 3
                    readonly property string ink: Theme.primary.toString()
                    readonly property string ink2: Theme.tertiary.toString()
                    width: parent.width
                    height: (Math.ceil(parent.height / tile) + 1) * tile
                    y: -(page.contentY % tile)
                    opacity: 0.15
                    onInkChanged: requestPaint()
                    onInk2Changed: requestPaint()
                    onStepChanged: requestPaint()
                    onPaint: {
                        const ctx = getContext("2d"), d = dot;
                        ctx.clearRect(0, 0, width, height);
                        const snap = v => Math.round(v / d) * d;
                        const big = ["...#...", "...#...", "..###..", "#######", "..###..", "...#...", "...#..."];
                        const small = [".#.", "###", ".#."];
                        // x and y as parts of a 300 px wide tile
                        const stars = [[0.12, 0.08, big], [0.62, 0.2, small], [0.86, 0.34, big], [0.34, 0.42, small], [0.1, 0.6, small], [0.55, 0.66, big], [0.9, 0.8, small], [0.28, 0.88, big]];
                        for (let ty = 0; ty < height; ty += tile)
                            for (let tx = 0; tx < width; tx += 300)
                                stars.forEach(([sx, sy, shape], i) => {
                                    ctx.fillStyle = i % 2 ? ink2 : ink;
                                    shape.forEach((row, r) => [...row].forEach((c, k) => {
                                        if (c === "#") ctx.fillRect(snap(tx + sx * 300) + k * d, Math.round(ty + sy * tile) + r * d, d, d);
                                    }));
                                });
                    }
                }
                FontMetrics { id: metrics; font { family: win.letters; pixelSize: edit.size } }
                // Dashed lines under the text. Headings are higher, so each line is looked up.
                Canvas {
                    id: rules
                    anchors.fill: parent
                    opacity: 0.15
                    readonly property string ink: sky.ink
                    readonly property real from: page.contentY - edit.y
                    onInkChanged: requestPaint()
                    onFromChanged: requestPaint()
                    Connections { target: edit; function onTextChanged() { rules.requestPaint(); } function onContentHeightChanged() { rules.requestPaint(); } function onWidthChanged() { rules.requestPaint(); } }
                    onPaint: {
                        const ctx = getContext("2d");
                        ctx.clearRect(0, 0, width, height);
                        ctx.fillStyle = ink;
                        const end = edit.contentHeight;
                        for (let y = Math.max(0, from); y < from + height;) {
                            let bottom = y + sky.step;
                            if (y < end - 1) {
                                const line = edit.positionToRectangle(edit.positionAt(0, y + 1));
                                if (line.y + line.height >= y + 1) bottom = line.y + line.height;
                            }
                            for (let x = 0; x < width; x += 21) ctx.fillRect(x, Math.round(bottom - from), 12, 2);
                            y = bottom;
                        }
                    }
                }
                Flickable {
                    id: page
                    anchors.fill: parent
                    contentHeight: Math.max(height, edit.height + 24)
                    boundsBehavior: Flickable.StopAtBounds
                    function follow(r) {
                        if (r.y + edit.y < contentY) contentY = Math.max(0, r.y);
                        else if (r.y + r.height + edit.y + 12 > contentY + height) contentY = r.y + r.height + edit.y + 12 - height;
                    }
                    NoteEditor {
                        id: edit
                        x: 18; y: 12
                        width: page.width - 36
                        height: Math.max(implicitHeight, page.height - 24)
                        enabled: Notes.current !== ""
                        focus: true
                        color: Theme.text; selectionColor: Theme.primary; selectedTextColor: Theme.ink
                        font.family: win.letters
                        function show() { take(Notes.text); page.contentY = 0; }
                        onEdited: text => Notes.edit(text)
                        onCursorRectangleChanged: if (activeFocus && !busy) page.follow(cursorRectangle)
                        Component.onCompleted: { show(); forceActiveFocus(); }
                    }
                }
                Connections { target: Notes; function onLoaded() { edit.show(); } }
                Rectangle { // where you are in a long note
                    visible: page.contentHeight > page.height
                    anchors.right: parent.right; anchors.rightMargin: 3
                    width: 4; radius: 2; color: Theme.primary; opacity: 0.5
                    y: page.visibleArea.yPosition * page.height; height: page.visibleArea.heightRatio * page.height
                }
                Column {
                    anchors.centerIn: parent
                    visible: Notes.current === ""
                    spacing: 12
                    Bunny { dot: 5; anchors.horizontalCenter: parent.horizontalCenter }
                    Txt { anchors.horizontalCenter: parent.horizontalCenter; text: "Nothing here yet"; font.pixelSize: 16 }
                    Push { anchors.horizontalCenter: parent.horizontalCenter; strong: true; text: "Write a note"; onClicked: win.fresh() }
                }
            }

            // ---- status bar ----
            Bevel {
                id: foot
                anchors { left: parent.left; right: parent.right; bottom: parent.bottom }
                height: 24
                Txt { anchors { left: parent.left; leftMargin: 10; verticalCenter: parent.verticalCenter } text: Notes.problem || (Notes.dirty ? "Writing …" : "Saved"); color: Notes.problem ? Theme.error : Theme.muted; font.pixelSize: 12 }
                Txt { anchors { right: parent.right; rightMargin: 10; verticalCenter: parent.verticalCenter } visible: Notes.current !== ""; text: edit.length + " characters"; color: Theme.muted; font.pixelSize: 12 }
            }
        }
    }
}
