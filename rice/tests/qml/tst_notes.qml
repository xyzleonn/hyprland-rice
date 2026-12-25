import QtQuick
import QtTest
import "../../../quickshell"
import "../../../quickshell/NoteText.js" as NoteText

Item {
    width: 500; height: 600
    NoteEditor { id: edit; width: 480; height: 580; focus: true; font.family: "FantasqueSansM Nerd Font" }
    TextEdit { id: other; visible: false }
    SignalSpy { id: spy; target: edit; signalName: "edited" }

    TestCase {
        name: "Notes"
        when: windowShown

        function init() { edit.take(""); edit.forceActiveFocus(); spy.clear(); }
        function type(s) { for (const c of s) c === "\n" ? keyClick(Qt.Key_Return) : keyClick(c); }
        function at(s) { return edit.getText(0, edit.length).indexOf(s); }
        function pick(s) { edit.select(at(s), at(s) + s.length); }

        // ---- file > editor > file ----
        function test_same_after_opening_data() {
            return ["", "a", "a\n", "\n\na\n\n\nb\n\n", "# Kopf", "- a\n- b", "1. a\n2. b", "- [ ] a\n- [x] b", "**a**", "*a*", "~~a~~", "***a***",
                "x **a *b* ~~c~~** y", "Haus**tür**", "*a***b**", "**a***b*", "- [ ] **a** b", "2 * 3 * 4", "\\\\server\\share", "a\tb", "  a  b   c  ",
                "a ** b", "****", "* a", "## a", "- ", "- [ ] ", "<b>x</b> & \"y\" &amp;", "🐰 Grüße", "a_b_c", "~~", "**", "\\*a\\*", "\\# a", "24. Dezember",
                "C:\\Windows\\", "**a ~~b~~** c", "~~a **b**~~", "`code`"].map(t => ({ tag: JSON.stringify(t), text: t }));
        }
        function test_same_after_opening(data) {
            edit.take(data.text);
            compare(edit.value(), data.text);
            compare(spy.count, 0);
        }
        function test_windows_lines() { edit.take("a\r\nb"); compare(edit.value(), "a\nb"); compare(spy.count, 0); }
        function test_plain() { compare(NoteText.plain("# K *x*\n- [x] **a**\n- b\n2 * 3"), "K x\na\nb\n2 * 3"); }
        function test_styled() { compare(NoteText.styled("# K\n- [ ] **a** <b>\n*x* ~~y~~"), "<b>K</b><br>☐ <b>a</b> &lt;b&gt;<br><i>x</i> <s>y</s>"); }

        // ---- formats ----
        function test_bold_selection() {
            edit.take("eins zwei"); pick("zwei");
            keyClick(Qt.Key_B, Qt.ControlModifier);
            compare(edit.value(), "eins **zwei**"); verify(edit.bold); compare(edit.selectedText, "zwei");
            keyClick(Qt.Key_B, Qt.ControlModifier);
            compare(edit.value(), "eins zwei"); verify(!edit.bold);
        }
        function test_bold_while_typing() {
            type("a "); keyClick(Qt.Key_B, Qt.ControlModifier); verify(edit.bold); type("bc"); keyClick(Qt.Key_B, Qt.ControlModifier); type(" d");
            compare(edit.value(), "a **bc** d");
        }
        function test_italic_while_typing() { keyClick(Qt.Key_I, Qt.ControlModifier); type("ab"); compare(edit.value(), "*ab*"); }
        function test_space_at_the_edge() { edit.take("eins zwei"); pick("eins "); edit.toggle("bold"); compare(edit.value(), "**eins** zwei"); }
        function test_other_formats_stay() {
            edit.take("# Kopf\na *b* c"); edit.selectAll(); edit.toggle("strikeout");
            compare(edit.value(), "# ~~Kopf~~\n~~a *b* c~~");
        }
        function test_typed_signs_stay_text() {
            type("**x**\n# y"); const saved = edit.value();
            compare(saved, "\\*\\*x\\*\\*\n\\# y");
            edit.take(saved); compare(edit.getText(0, 5), "**x**"); verify(!edit.head); compare(edit.value(), saved);
        }
        function test_typed_html() { type("<b>x</b> &amp;"); compare(edit.value(), "<b>x</b> &amp;"); }
        function test_undo() { edit.take("eins"); edit.selectAll(); edit.toggle("bold"); edit.undo(); compare(edit.value(), "eins"); compare(spy.signalArguments[1][0], "eins"); }
        function test_old_note_stays_when_edited_elsewhere() {
            const old = "2 * 3 * 4\n\\\\server\\share\n\ta  b\n\n";
            edit.take(old); type("x"); compare(edit.value(), old + "x");
        }

        function test_overlapping_formats_data() {
            const out = [];
            for (const f of ["bi", "bs", "is", "ib", "sb", "si"]) out.push({ tag: f, first: f[0], second: f[1] });
            return out;
        }
        function test_overlapping_formats(data) {
            const names = { b: "bold", i: "italic", s: "strikeout" };
            edit.take("abc"); pick("ab"); edit.toggle(names[data.first]); pick("bc"); edit.toggle(names[data.second]);
            const runs = JSON.stringify(edit.lines()[0].runs), saved = edit.value();
            edit.take(saved); compare(JSON.stringify(edit.lines()[0].runs), runs, saved);
        }
        function test_format_does_not_leak_into_the_next_note() { edit.take("**a**"); edit.take("x\n"); type("b"); compare(edit.value(), "x\nb"); }
        function test_backslash_before_a_format() { edit.take("a\\b"); pick("b"); edit.toggle("bold"); edit.take(edit.value()); verify(edit.lines()[0].runs[1].b); }

        // ---- headings and lists ----
        function test_heading() {
            edit.take("Kopf\ntext"); edit.cursorPosition = 2; edit.heading();
            compare(edit.value(), "# Kopf\ntext"); verify(edit.head); verify(!edit.bold); compare(edit.cursorPosition, 2);
            edit.heading(); compare(edit.value(), "Kopf\ntext");
        }
        function test_heading_on_an_empty_line() { edit.heading(); verify(edit.head); type("Kopf\ntext"); compare(edit.value(), "# Kopf\ntext"); }
        function test_heading_replaces_the_list() { edit.take("- [ ] a"); edit.heading(); compare(edit.value(), "# a"); edit.list("bullet"); compare(edit.value(), "- a"); }
        function test_lists() {
            edit.take("a\nb\n\nc"); edit.selectAll(); edit.list("bullet"); compare(edit.value(), "- a\n- b\n\n- c"); compare(edit.kind, "bullet");
            edit.selectAll(); edit.list("number"); compare(edit.value(), "1. a\n2. b\n\n3. c");
            edit.selectAll(); edit.list("open"); compare(edit.value(), "- [ ] a\n- [ ] b\n\n- [ ] c");
            edit.selectAll(); edit.list("open"); compare(edit.value(), "a\nb\n\nc");
        }
        function test_list_keeps_formats() { edit.take("**a** b"); edit.list("bullet"); compare(edit.value(), "- **a** b"); }
        function test_enter_goes_on() {
            edit.list("open"); type("Milch\nBrot\n\nEnde");
            compare(edit.value(), "- [ ] Milch\n- [ ] Brot\nEnde");
        }
        function test_enter_counts() {
            edit.take("1. a\n2. b\n3. c\n7. d"); edit.cursorPosition = 4; type("\nx");
            compare(edit.value(), "1. a\n2. x\n3. b\n4. c\n7. d");
        }
        function test_enter_after_done() { edit.take("- [x] a"); type("\nb"); compare(edit.value(), "- [x] a\n- [ ] b"); }
        function test_enter_in_the_middle() { edit.take("- ab"); edit.cursorPosition = 3; type("\n"); compare(edit.value(), "- a\n- b"); }
        function test_bold_then_enter() { edit.take("- **a**"); type("\nb"); compare(edit.value(), "- **a**\n- **b**"); }
        function test_enter_with_selection() { edit.take("abc"); pick("b"); type("\n"); compare(edit.value(), "a\nc"); }
        function test_backspace_takes_the_mark() { edit.take("- a"); edit.cursorPosition = 2; keyClick(Qt.Key_Backspace); compare(edit.value(), "a"); }
        function test_tick() {
            edit.take("- [ ] **a** b\nc");
            const box = edit.positionToRectangle(0);
            mouseClick(edit, box.x + 4, box.y + box.height / 2);
            compare(edit.value(), "- [x] **a** b\nc");
            wait(600); mouseClick(edit, box.x + 4, box.y + box.height / 2);
            compare(edit.value(), "- [ ] **a** b\nc");
            wait(600); mouseClick(edit, edit.positionToRectangle(4).x, box.y + box.height / 2);
            compare(edit.value(), "- [ ] **a** b\nc");
        }

        // ---- paste ----
        function test_paste_is_plain() {
            other.textFormat = TextEdit.RichText; other.text = "<p style='color:red'><b>rot</b> &lt;i&gt;</p><p>zwei</p>"; other.selectAll(); other.copy();
            edit.take("a c"); edit.cursorPosition = 2;
            keyClick(Qt.Key_V, Qt.ControlModifier);
            compare(edit.value(), "a rot <i>\nzweic"); verify(!edit.getFormattedText(0, edit.length).includes("color:"));
            type("x"); compare(edit.value(), "a rot <i>\nzweixc");
        }
        function test_long_note() {
            const text = Array(3000).fill("- [ ] ein **ziemlich** langer Text").join("\n");
            let t = Date.now(); edit.take(text); console.log("open", Date.now() - t, "ms"); compare(edit.value(), text);
            type("y"); t = Date.now(); type("x"); console.log("key", Date.now() - t, "ms");
        }
    }
}
