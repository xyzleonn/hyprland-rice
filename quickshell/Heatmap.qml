import QtQuick
import QtQuick.Layouts

// GitHub contributions of two months, one column per week. Hover a day for its number,
// the arrows for other months show up with the mouse. Goes back as far as the data, a year.
Column {
    id: root
    // how many months back, the later month counts
    property int back: 0
    property var day: null
    readonly property var levels: ({ NONE: 0, FIRST_QUARTILE: 0.3, SECOND_QUARTILE: 0.5, THIRD_QUARTILE: 0.75, FOURTH_QUARTILE: 1 })
    readonly property var all: {
        const m = {};
        for (const w of GitHub.weeks) for (const d of w.contributionDays) m[d.date] = d;
        return m;
    }
    readonly property string oldest: GitHub.weeks[0]?.contributionDays[0].date ?? ""
    readonly property date first: { const n = new Date(); return new Date(n.getFullYear(), n.getMonth() - back - 1, 1, 12); }
    readonly property date second: new Date(first.getFullYear(), first.getMonth() + 1, 1, 12)
    readonly property var days: {
        const y = first.getFullYear(), m = first.getMonth(), list = [];
        for (let i = 1; new Date(y, m, i) < new Date(y, m + 2, 1); i++) {
            const key = Qt.formatDate(new Date(y, m, i, 12), "yyyy-MM-dd");
            list.push(all[key] ?? { date: key, contributionCount: -1, contributionLevel: "NONE" });
        }
        return list;
    }
    // empty cells before the 1st, weeks start on Monday
    readonly property int lead: (first.getDay() + 6) % 7
    readonly property int total: days.reduce((a, d) => a + Math.max(0, d.contributionCount), 0)
    readonly property int secondAt: lead + new Date(first.getFullYear(), first.getMonth() + 1, 0).getDate()
    readonly property real cell: width / Math.ceil((lead + days.length) / 7)
    readonly property int row: 17
    // room for the month names
    readonly property int names: 16
    readonly property bool hovered: hover.hovered || area.containsMouse || older.hovered || newer.hovered || older.activeFocus || newer.activeFocus
    spacing: 8

    HoverHandler { id: hover }
    function text(date, format) { return Qt.locale("en_GB").toString(date, format); }
    function go(n) { day = null; back += n; }

    component Arrow: Button {
        property bool shown
        flat: true
        size: 13
        implicitWidth: 26; implicitHeight: 28
        activeFocusOnTab: enabled
        opacity: enabled && shown ? 1 : 0
        Behavior on opacity { NumberAnimation { duration: Theme.fast } }
    }

    RowLayout {
        width: parent.width
        spacing: 0
        Column {
            Layout.fillWidth: true
            Label { width: parent.width; text: root.text(root.first, "MMM") + " – " + root.text(root.second, "MMM yyyy"); size: 13; font.bold: true }
            Label {
                width: parent.width; size: 12; color: Theme.muted
                text: root.day ? `${root.day.contributionCount} on ${root.text(new Date(root.day.date + "T12:00:00"), "ddd d MMM")}`
                    : GitHub.weeks.length ? root.total + " on GitHub" : "GitHub"
            }
        }
        Arrow { id: older; shown: root.hovered; icon: "󰅁"; enabled: root.oldest !== "" && root.oldest < root.days[0].date; onClicked: root.go(1) }
        Arrow { id: newer; shown: root.hovered; icon: "󰅂"; enabled: root.back > 0; onClicked: root.go(-1) }
    }
    Label {
        visible: GitHub.weeks.length === 0
        width: parent.width; size: 12; color: Theme.muted; wrapMode: Text.Wrap
        text: GitHub.failed ? "GitHub did not answer. Check \"gh auth status\"." : "Loading…"
    }
    Item {
        visible: GitHub.weeks.length > 0
        width: parent.width; height: root.names + root.row * 7
        Label { text: root.text(root.first, "MMM"); size: 10; color: Theme.muted }
        Label { x: Math.floor(root.secondAt / 7) * root.cell; text: root.text(root.second, "MMM"); size: 10; color: Theme.muted }
        Repeater {
            model: root.days
            Rectangle {
                required property var modelData
                required property int index
                readonly property int place: index + root.lead
                readonly property real level: root.levels[modelData.contributionLevel] ?? 0
                x: Math.floor(place / 7) * root.cell; y: root.names + (place % 7) * root.row
                width: root.cell - 3; height: root.row - 3; radius: Theme.round(3)
                color: level ? Theme.alpha(Theme.primary, level) : Theme.line
                // days to come, or older than the data
                opacity: modelData.contributionCount < 0 ? 0.4 : 1
                border { width: root.day === modelData ? 1 : 0; color: Theme.text }
            }
        }
        MouseArea {
            id: area
            anchors.fill: parent
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            onPositionChanged: e => {
                const line = Math.floor((e.y - root.names) / root.row);
                const d = line < 0 || line > 6 ? null : root.days[Math.floor(e.x / root.cell) * 7 + line - root.lead];
                root.day = d && d.contributionCount >= 0 ? d : null;
            }
            onExited: root.day = null
            onClicked: { UI.close(); UI.run(["xdg-open", "https://github.com/" + GitHub.login]); }
        }
    }
}
