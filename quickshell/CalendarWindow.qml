import Quickshell
import QtQuick
import QtQuick.Layouts

// The month with its events, on the right the chosen day or the event being changed.
FloatingWindow {
    id: win
    title: "Calendar"
    implicitWidth: 1040
    implicitHeight: 720
    minimumSize: Qt.size(820, 560)
    color: Theme.alpha(Theme.surface, Math.min(1, Theme.glassAlpha + 0.1))
    onVisibleChanged: if (!visible) Events.window = false
    Component.onCompleted: { Events.online(); if (Events.draft) take(Events.draft); }
    Connections {
        target: Events
        function onDraftChanged() { if (Events.draft) win.take(Events.draft); }
        function onSaved() { win.editing = null; }
        function onDayChanged() { if (!win.taking) win.editing = null; }
    }

    // null, or the event in the form. A new one has no uid.
    property var editing: null
    property bool whole: false
    property string repeat: ""
    property bool sure: false
    property bool taking: false
    readonly property bool series: (editing?.repeat ?? "") !== ""
    SystemClock { id: clock; precision: SystemClock.Minutes }

    function take(e) {
        Events.draft = null;
        Events.error = "";
        sure = false;
        editing = e;
        whole = e.allDay;
        repeat = e.repeat;
        // the end of a whole day event is the day after
        const last = e.allDay ? new Date(e.end.getFullYear(), e.end.getMonth(), e.end.getDate() - 1) : e.end;
        name.text = e.title; place.text = e.where;
        fromDay.text = Events.key(e.start); toDay.text = Events.key(last);
        fromTime.text = e.allDay ? "12:00" : Qt.formatTime(e.start, "HH:mm");
        toTime.text = e.allDay ? "13:00" : Qt.formatTime(e.end, "HH:mm");
        name.input.forceActiveFocus();
    }
    function create(d) {
        taking = true; Events.pick(d); taking = false;
        take(Events.blank(d));
    }
    function submit() {
        if (!form.valid || Events.saving) return;
        const e = { title: name.text, where: place.text, allDay: whole, repeat: repeat };
        if (editing.uid) { e.uid = editing.uid; e.occurrence = Qt.formatDateTime(editing.start, "yyyy-MM-ddTHH:mm:ss"); }
        const end = new Date(toDay.text + "T00:00:00");
        e.start = fromDay.text + "T" + (whole ? "00:00" : fromTime.text) + ":00";
        e.end = whole ? Events.key(new Date(end.getFullYear(), end.getMonth(), end.getDate() + 1)) + "T00:00:00" : toDay.text + "T" + toTime.text + ":00";
        Events.save(e);
    }

    component DayField: Field {
        readonly property bool valid: /^\d{4}-\d\d-\d\d$/.test(text) && Events.key(new Date(text + "T00:00:00")) === text
        size: 13
        input.inputMask: "9999-99-99"
        input.horizontalAlignment: TextInput.AlignHCenter
        border.color: valid ? Theme.primary : Theme.error
        border.width: input.activeFocus || !valid ? 2 : 0
        onAccepted: win.submit()
    }
    component HourField: Field {
        readonly property bool valid: /^([01]\d|2[0-3]):[0-5]\d$/.test(text)
        size: 13
        implicitWidth: 80
        input.inputMask: "99:99"
        input.horizontalAlignment: TextInput.AlignHCenter
        border.color: valid ? Theme.primary : Theme.error
        border.width: input.activeFocus || !valid ? 2 : 0
        onAccepted: win.submit()
    }

    XpTitle { id: bar; visible: Theme.titled; width: parent.width; text: win.title; window: win; onClosed: Events.window = false }
    Item {
        anchors { fill: parent; margins: 20; topMargin: Theme.titled ? bar.height + 12 : 20 }
        focus: true
        Keys.onEscapePressed: if (win.editing) win.editing = null; else Events.window = false

        RowLayout {
            id: head
            width: parent.width
            height: 40
            spacing: 6
            Label { Layout.fillWidth: true; text: Events.en.toString(Events.month, "MMMM yyyy"); size: 22; font.bold: true }
            Button { flat: true; icon: "󰅁"; onClicked: Events.move(-1) }
            Button { flat: true; text: "Today"; size: 13; onClicked: Events.now() }
            Button { flat: true; icon: "󰅂"; onClicked: Events.move(1) }
            Button { checked: true; icon: "󰐕"; text: "New event"; size: 13; onClicked: win.create(Events.day) }
            Button { flat: true; icon: "󰒓"; onClicked: UI.settings("Calendar") }
            Button { visible: !Theme.titled; flat: true; icon: "󰅖"; onClicked: Events.window = false }
        }

        Item {
            id: month
            anchors { left: parent.left; right: side.left; rightMargin: 18; top: head.bottom; topMargin: 12; bottom: parent.bottom }
            readonly property real cell: width / 7
            Row {
                id: names
                Repeater {
                    model: ["Mon", "Tue", "Wed", "Thu", "Fri", "Sat", "Sun"]
                    Label { required property string modelData; width: month.cell; height: 24; leftPadding: 8; text: modelData; size: 12; color: Theme.outline }
                }
            }
            Grid {
                anchors { top: names.bottom; bottom: parent.bottom }
                columns: 7
                Repeater {
                    model: Events.grid
                    Item {
                        id: cell
                        required property date modelData
                        readonly property var list: Events.on(modelData)
                        readonly property bool here: modelData.getMonth() === Events.month.getMonth()
                        readonly property bool today: Events.same(modelData, clock.date)
                        readonly property bool chosen: Events.same(modelData, Events.day)
                        // lines that fit below the number, the last one says how many are left out
                        readonly property int room: Math.max(1, Math.floor((height - 34) / 18))
                        readonly property int shown: list.length > room ? room - 1 : list.length
                        width: month.cell
                        height: (month.height - names.height) / 6
                        Rectangle {
                            anchors { fill: parent; margins: 2 }
                            radius: Theme.radiusSmall
                            color: area.containsMouse ? Theme.cardHover : Theme.card
                            opacity: cell.here ? 1 : 0.5
                            border { width: cell.chosen ? 2 : 0; color: Theme.primary }
                            MouseArea {
                                id: area
                                anchors.fill: parent
                                hoverEnabled: true
                                cursorShape: Qt.PointingHandCursor
                                onClicked: { win.editing = null; Events.pick(cell.modelData); }
                                onDoubleClicked: win.create(cell.modelData)
                            }
                            Rectangle {
                                x: 5; y: 5; width: 22; height: 22; radius: 11
                                color: cell.today ? Theme.primary : "transparent"
                                Label { anchors.fill: parent; horizontalAlignment: Text.AlignHCenter; text: cell.modelData.getDate(); size: 12; font.bold: cell.today; color: cell.today ? Theme.ink : Theme.text }
                            }
                            Column {
                                anchors { left: parent.left; right: parent.right; top: parent.top; topMargin: 29; leftMargin: 6; rightMargin: 6 }
                                Repeater {
                                    model: cell.list.slice(0, cell.shown)
                                    Row {
                                        id: line
                                        required property var modelData
                                        width: parent.width; height: 18; spacing: 5
                                        Rectangle { width: 3; height: 12; radius: 1.5; anchors.verticalCenter: parent.verticalCenter; color: line.modelData.own ? Theme.primary : Theme.secondary }
                                        Label {
                                            width: line.width - 8; height: parent.height; size: 11
                                            text: (line.modelData.allDay || !Events.same(line.modelData.start, cell.modelData) ? "" : Qt.formatTime(line.modelData.start, "HH:mm") + " ") + line.modelData.title
                                        }
                                    }
                                }
                                Label { visible: cell.list.length > cell.shown; height: 18; leftPadding: 8; text: "+" + (cell.list.length - cell.shown) + " more"; size: 11; color: Theme.muted }
                            }
                        }
                    }
                }
            }
            WheelHandler { onWheel: e => Events.move(e.angleDelta.y > 0 ? -1 : 1) }
        }

        Rectangle {
            id: side
            anchors { right: parent.right; top: head.bottom; topMargin: 12; bottom: parent.bottom }
            width: 300
            radius: Theme.radius
            color: Theme.card

            // the chosen day
            Column {
                id: dayHead
                visible: win.editing === null
                x: 14; y: 14; width: parent.width - 28
                spacing: 2
                Label { text: Events.en.toString(Events.day, "dddd"); size: 13; color: Theme.primary; font.bold: true }
                Label { text: Events.en.toString(Events.day, "d MMMM yyyy"); size: 18; font.bold: true }
            }
            Scroll {
                visible: win.editing === null
                anchors { left: parent.left; right: parent.right; top: dayHead.bottom; bottom: parent.bottom; margins: 14 }
                spacing: 8
                Label { visible: Events.today.length === 0; text: "Nothing planned."; size: 13; color: Theme.muted }
                Repeater {
                    model: Events.today
                    EventRow { required property var modelData; width: parent.width; event: modelData; day: Events.day; onClicked: if (event.own) win.take(event) }
                }
                Label { visible: Events.today.some(e => !e.own && !e.holiday); width: parent.width; text: "Online events are changed where they come from."; size: 12; color: Theme.outline; wrapMode: Text.Wrap }
                Repeater { model: Events.problems; Label { required property string modelData; width: parent.width; text: modelData; size: 12; color: Theme.error; wrapMode: Text.Wrap } }
            }

            // the form
            Scroll {
                id: form
                visible: win.editing !== null
                anchors { fill: parent; margins: 14 }
                spacing: 10
                readonly property bool dates: fromDay.valid && toDay.valid && (win.whole || fromTime.valid && toTime.valid)
                readonly property bool order: win.whole ? toDay.text >= fromDay.text : toDay.text + toTime.text >= fromDay.text + fromTime.text
                readonly property bool valid: name.text.trim() !== "" && dates && order
                Label { text: win.editing?.uid ? "Change event" : "New event"; size: 16; font.bold: true }
                Field { id: name; width: parent.width; placeholder: "Title"; onAccepted: win.submit() }
                Field { id: place; width: parent.width; placeholder: "Place"; onAccepted: win.submit() }
                Setting { title: "All day"; Switch { checked: win.whole; onToggled: on => win.whole = on } }
                Label { text: "From"; size: 12; color: Theme.muted }
                RowLayout {
                    width: parent.width
                    DayField {
                        id: fromDay
                        property string before: ""
                        Layout.fillWidth: true
                        input.onActiveFocusChanged: if (input.activeFocus) before = text
                        // the end moves along
                        onEdited: if (valid && toDay.valid && (toDay.text < text || toDay.text === before)) { toDay.text = text; before = text; }
                    }
                    HourField { id: fromTime; visible: !win.whole }
                }
                Label { text: "To"; size: 12; color: Theme.muted }
                RowLayout {
                    width: parent.width
                    DayField { id: toDay; Layout.fillWidth: true }
                    HourField { id: toTime; visible: !win.whole }
                }
                Label { visible: form.dates && !form.order; text: "The end is before the start."; size: 12; color: Theme.error }
                Label { text: "Repeat"; size: 12; color: Theme.muted }
                Segments {
                    width: parent.width
                    options: [{ text: "Never", value: "" }, { text: "Daily", value: "DAILY" }, { text: "Weekly", value: "WEEKLY" }, { text: "Monthly", value: "MONTHLY" }, { text: "Yearly", value: "YEARLY" },
                        ...(win.editing?.repeat === "other" ? [{ text: "As it is", value: "other" }] : [])]
                    value: win.repeat
                    onPicked: v => win.repeat = v
                }
                Label { visible: win.series; width: parent.width; text: "Changes apply to the whole series."; size: 12; color: Theme.muted; wrapMode: Text.Wrap }
                Label { visible: Events.error !== ""; width: parent.width; text: Events.error; size: 12; color: Theme.error; wrapMode: Text.Wrap }
                Row {
                    spacing: 8
                    Button { checked: true; text: "Save"; size: 13; enabled: form.valid && !Events.saving; onClicked: win.submit() }
                    Button { text: "Cancel"; size: 13; onClicked: win.editing = null }
                    Button {
                        visible: (win.editing?.uid ?? "") !== ""
                        flat: true; danger: true; size: 13
                        icon: win.sure ? "" : "󰩹"; text: win.sure ? (win.series ? "Whole series?" : "Sure?") : ""
                        onClicked: { if (!win.sure) { win.sure = true; return; } Events.remove(win.editing.uid); }
                    }
                }
            }
        }
    }
}
