import QtQuick
import "NoteText.js" as NoteText

// The sheet in NotesWindow.qml: shows formats while writing, NoteText.js turns them into signs for the file.
TextEdit {
    id: edit
    property int size: 16
    property int headSize: 24
    // what is on at the cursor, for the buttons
    readonly property bool bold: now.b
    readonly property bool italic: now.i
    readonly property bool strikeout: now.s
    readonly property bool head: now.head
    readonly property string kind: now.kind // of the list: "", bullet, number, open, done
    signal edited(string text)

    property var now: ({ b: false, i: false, s: false, head: false, kind: "" })
    property var next: null   // format for the letters typed next: { at, length, b, i, s, head }
    property var after: null  // what is left to do once Enter has made its line
    property bool busy: false
    property int caret: 0
    property string last: ""

    textFormat: TextEdit.RichText
    wrapMode: TextEdit.Wrap
    selectByMouse: true
    font.pixelSize: size

    function take(value) {
        busy = true;
        next = after = null;
        text = NoteText.toHtml(value, { family: font.family, size: size, head: headSize });
        cursorPosition = length;
        last = edit.value();
        busy = false;
        look();
        // an empty line would go on with the format of the note before
        if (!lineAt(length).text) prepare({ b: false, i: false, s: false, head: false });
    }
    function value() { return NoteText.fromHtml(getFormattedText(0, length)); }
    // Only for real changes: just opening a note must never write its file.
    function report() {
        const text = value();
        if (text === last) return;
        last = text;
        edited(text);
    }

    // ---- reading ----
    // The lines with their place: { start, end, text, head, runs }
    function lines() {
        let at = 0;
        const all = NoteText.blocks(getFormattedText(0, length));
        return (all.length ? all : [{ head: false, runs: [] }]).map(b => {
            const text = b.runs.map(r => r.t).join(""), start = at;
            at += text.length + 1;
            return { start: start, end: start + text.length, text: text, head: b.head, runs: b.runs };
        });
    }
    function touched() { return lines().filter(l => l.end >= selectionStart && l.start <= selectionEnd); }
    function lineAt(pos) {
        const all = getText(0, length).replace(/[\u2028\u2029]/g, "\n");
        const start = pos > 0 ? all.lastIndexOf("\n", pos - 1) + 1 : 0, end = all.indexOf("\n", pos);
        return { start: start, text: all.slice(start, end < 0 ? all.length : end) };
    }
    function look() {
        const f = cursorSelection.font, head = next?.head ?? f.pixelSize >= 20;
        now = { b: !head && (next?.b ?? f.bold), i: next?.i ?? f.italic, s: next?.s ?? f.strikeout, head: head, kind: NoteText.mark(lineAt(cursorPosition).text).kind };
    }

    // ---- changing ----
    // `what` moves `caret` along when it adds or removes something.
    function change(what) {
        const from = selectionStart, to = selectionEnd;
        busy = true;
        caret = cursorPosition;
        const keep = what(from, to) === true;
        if (keep) select(from, to); else { deselect(); cursorPosition = Math.min(caret, length); }
        busy = false;
        next = null;
        look();
        report();
    }
    function paint(from, to, f) {
        if (from >= to) return;
        select(from, to);
        cursorSelection.font = Qt.font({ family: font.family, pixelSize: f.head ? headSize : size, bold: f.head || f.b, italic: f.i, strikeout: f.s });
    }
    // Every piece on its own, so that it keeps its other formats.
    function repaint(from, to, how) {
        for (const l of lines()) {
            let at = l.start;
            for (const r of l.runs) {
                paint(Math.max(from, at), Math.min(to, at + r.t.length), Object.assign({ b: r.b, i: r.i, s: r.s, head: l.head }, how));
                at += r.t.length;
            }
        }
    }
    function prepare(how) {
        next = Object.assign({ b: now.b, i: now.i, s: now.s, head: now.head }, how, { at: cursorPosition, length: length });
        look();
    }
    function put(at, text, f) {
        insert(at, "<span style=\"white-space:pre-wrap;\">" + NoteText.escape(text).replace(/\r?\n/g, "<br />") + "</span>");
        const size = text.replace(/\r\n/g, "\n").length;
        paint(at, at + size, f);
        if (caret >= at) caret += size;
    }
    function setMark(line, mark) {
        const old = NoteText.mark(line.text).length;
        if (old) {
            remove(line.start, line.start + old);
            if (caret > line.start) caret = Math.max(line.start, caret - old);
        }
        if (mark) put(line.start, mark, { b: false, i: false, s: false, head: false });
    }

    function toggle(name) {
        const f = { bold: "b", italic: "i", strikeout: "s" }[name];
        if (selectionStart === selectionEnd) return prepare({ [f]: !now[f] });
        change((from, to) => {
            let on = false;
            for (const l of lines()) {
                let at = l.start;
                for (const r of l.runs) { if (at < to && at + r.t.length > from && r.t.trim() && !r[f]) on = true; at += r.t.length; }
            }
            repaint(from, to, { [f]: on });
            return true;
        });
    }
    function heading() {
        const all = touched(), full = all.filter(l => l.text);
        if (!full.length) return prepare({ head: !now.head, b: false });
        const on = !full.every(l => l.head);
        change(() => {
            for (const l of full.reverse()) {
                const list = on && !["", "number"].includes(NoteText.mark(l.text).kind);
                if (list) setMark(l, "");
                repaint(l.start, l.end - (list ? NoteText.mark(l.text).length : 0), { head: on, b: false });
            }
        });
        if (full.length < all.length && all.length === 1) prepare({ head: on });
    }
    function list(kind) {
        const same = l => { const k = NoteText.mark(l.text).kind; return k === kind || (kind === "open" && k === "done"); };
        const all = touched().filter((l, i, every) => l.text || every.length === 1), on = !all.every(same);
        if (!all.length) return;
        const before = all[0].start > 0 ? NoteText.mark(lineAt(all[0].start - 1).text) : null;
        const first = before?.kind === "number" ? before.number + 1 : 1;
        change(() => {
            for (let n = all.length - 1; n >= 0; n--) {
                const l = all[n];
                if (l.head) repaint(l.start, l.end, { head: false, b: false });
                if (on && same(l) && kind !== "number") continue;
                setMark(l, on ? { bullet: "• ", number: (first + n) + ". ", open: "☐ " }[kind] : "");
            }
        });
    }
    function tick(line) { change(() => setMark(line, line.text[0] === "☐" ? "☑ " : "☐ ")); }
    function pastePlain() {
        clip.text = "";
        clip.paste();
        const text = clip.text;
        if (!text) return;
        const f = Object.assign({}, now);
        change((from, to) => {
            if (from !== to) { remove(from, to); caret = from; }
            put(caret, text, f);
        });
    }

    // True when there is nothing left for the editor itself to do.
    function enter() {
        const line = lineAt(cursorPosition), m = NoteText.mark(line.text), column = cursorPosition - line.start;
        const plain = selectionStart === selectionEnd;
        if (plain && m.kind && line.text.length === m.length) { change(() => setMark(line, "")); return true; }
        const format = { b: now.b, i: now.i, s: now.s, head: now.head && column < line.text.length };
        const goOn = plain && m.kind && column >= m.length;
        after = () => {
            if (goOn) change(() => {
                put(cursorPosition, { bullet: "• ", number: (m.number + 1) + ". ", open: "☐ ", done: "☐ " }[m.kind], { b: false, i: false, s: false, head: false });
                // the numbers below move on, as long as they were in a row
                if (m.kind !== "number") return;
                let expected = m.number + 1;
                for (let l = below(cursorOf()); l; l = below(l)) {
                    const k = NoteText.mark(l.text);
                    if (k.kind !== "number" || k.number !== expected) break;
                    setMark(l, ++expected + ". ");
                    l = lineAt(l.start);
                }
            });
            prepare(format);
        };
        return false;
    }
    function cursorOf() { return lineAt(caret); }
    function below(line) { const at = line.start + line.text.length + 1; return at <= length ? lineAt(at) : null; }

    onTextChanged: {
        if (busy) return;
        if (after) { const f = after; after = null; f(); }
        else if (next && length > next.length && cursorPosition > next.at) {
            const f = next;
            change(() => paint(f.at, cursorPosition, f));
        } else next = null;
        look();
        report();
    }
    onCursorPositionChanged: {
        if (busy) return;
        if (next && length === next.length && cursorPosition !== next.at) next = null;
        look();
    }
    onSelectionStartChanged: if (!busy) look()
    onSelectionEndChanged: if (!busy) look()

    Keys.onPressed: event => {
        const ctrl = event.modifiers === Qt.ControlModifier, free = selectionStart === selectionEnd;
        event.accepted = true;
        if (ctrl && event.key === Qt.Key_B) toggle("bold");
        else if (ctrl && event.key === Qt.Key_I) toggle("italic");
        else if (event.matches(StandardKey.Paste)) pastePlain();
        else if ((event.key === Qt.Key_Return || event.key === Qt.Key_Enter) && !ctrl) event.accepted = enter();
        else if (event.key === Qt.Key_Backspace && !event.modifiers && free) {
            // right behind a list mark it takes the whole mark
            const line = lineAt(cursorPosition), m = NoteText.mark(line.text);
            if (m.length && m.kind !== "number" && cursorPosition - line.start === m.length) change(() => setMark(line, ""));
            else event.accepted = false;
        } else event.accepted = false;
    }

    TextEdit { id: clip; visible: false; textFormat: TextEdit.PlainText }
    TapHandler {
        onTapped: point => {
            const line = edit.lineAt(edit.positionAt(point.position.x, point.position.y));
            if (!["open", "done"].includes(NoteText.mark(line.text).kind)) return;
            const box = edit.positionToRectangle(line.start), end = edit.positionToRectangle(line.start + 2);
            if (point.position.x >= box.x - 2 && point.position.x < end.x && point.position.y >= box.y && point.position.y <= box.y + box.height) edit.tick(line);
        }
    }
    // The middle button pastes by itself, with foreign fonts and colors.
    PointHandler {
        acceptedButtons: Qt.MiddleButton
        onActiveChanged: if (!active) Qt.callLater(() => {
            const before = edit.last, at = edit.cursorPosition;
            Qt.callLater(() => { if (edit.last !== before || edit.cursorPosition !== at) { const c = edit.cursorPosition; edit.take(edit.value()); edit.cursorPosition = Math.min(c, edit.length); } });
        })
    }
}
