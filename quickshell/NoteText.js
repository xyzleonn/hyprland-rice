.pragma library
// Notes between the file (Markdown signs) and the editor (rich text). One line in the file is one paragraph.
// In the editor a list mark is ordinary text at the start of the line: "• ", "1. ", "☐ ", "☑ ".

const FLAGS = ["b", "i", "s"];
const SIGNS = { b: "**", i: "*", s: "~~" };
const FILE_MARKS = [["☐ ", "- [ ] "], ["☑ ", "- [x] "], ["• ", "- "]];
const HEAD_FROM = 20; // px, larger text is a heading

// The list mark a line in the editor starts with.
function mark(line) {
    const m = line.match(/^(?:([☐☑•-]) |(\d{1,3})\. )/);
    if (!m) return { kind: "", length: 0, number: 0 };
    return { kind: m[2] ? "number" : m[1] === "☐" ? "open" : m[1] === "☑" ? "done" : "bullet", length: m[0].length, number: Number(m[2] ?? 0) };
}

function escape(s) { return s.replace(/&/g, "&amp;").replace(/</g, "&lt;").replace(/>/g, "&gt;").replace(/"/g, "&quot;"); }
function unescape(s) {
    const names = { lt: "<", gt: ">", amp: "&", quot: "\"", apos: "'", nbsp: "\u00a0" };
    return s.replace(/&(?:#x([0-9a-f]+)|#(\d+)|(\w+));/gi, (all, hex, dec, name) =>
        hex ? String.fromCodePoint(parseInt(hex, 16)) : dec ? String.fromCodePoint(Number(dec)) : names[name?.toLowerCase()] ?? all);
}

function join(runs) {
    const out = [];
    for (const r of runs) {
        if (!r.t) continue;
        const last = out[out.length - 1];
        if (last && FLAGS.every(f => last[f] === r[f])) last.t += r.t;
        else out.push({ t: r.t, b: r.b, i: r.i, s: r.s });
    }
    return out;
}

// ---- file > runs ----

function inline(s) {
    const parts = []; // text, or a sign that may turn a format on or off
    for (let at = 0; at < s.length;) {
        const rest = s.slice(at, at + 4);
        const found = rest.match(/^\\[*~]/) ? null : rest.match(/^\*+/) ?? rest.match(/^~~/);
        if (!found) {
            const skip = /^\\[*~]/.test(rest) ? 1 : 0;
            parts.push({ t: s[at + skip] });
            at += skip + 1;
            continue;
        }
        const sign = found[0], opens = /\S/.test(s[at + sign.length] ?? " "), closes = /\S/.test(s[at - 1] ?? " ");
        for (const f of sign === "~~" ? ["s"] : [[], ["i"], ["b"], ["b", "i"], []][sign.length])
            parts.push({ t: SIGNS[f], flag: f, opens: opens, closes: closes });
        if (sign.length > 3) parts.push({ t: sign });
        at += sign.length;
    }
    for (const f of FLAGS) {
        let open = null;
        for (const p of parts) {
            if (p.flag !== f) continue;
            if (open && p.closes) { open.on = p.off = true; open = null; }
            else if (!open && p.opens) open = p;
        }
    }
    const now = { b: false, i: false, s: false }, runs = [];
    for (const p of parts) {
        if (p.on) now[p.flag] = true;
        else if (p.off) now[p.flag] = false;
        else runs.push({ t: p.t, b: now.b, i: now.i, s: now.s });
    }
    return join(runs);
}

function parse(line) {
    if (line.startsWith("# ")) return { head: true, mark: "", runs: inline(line.slice(2)) };
    for (const [shown, saved] of FILE_MARKS)
        if (line.toLowerCase().startsWith(saved)) return { head: false, mark: shown, runs: inline(line.slice(saved.length)) };
    return { head: false, mark: "", runs: inline(/^\\[#-] /.test(line) ? line.slice(1) : line) };
}

// ---- runs > file ----

// Spaces at the edge of a format do not carry it, `**so **` would not be read as bold.
function trimmed(runs) {
    const chars = [];
    for (const r of runs) for (const c of r.t) chars.push({ t: c, b: r.b, i: r.i, s: r.s });
    for (const f of FLAGS)
        for (const list of [chars, chars.slice().reverse()]) {
            let before = false;
            for (const c of list) { if (c[f] && !before && /\s/.test(c.t)) c[f] = false; before = c[f]; }
        }
    return join(chars);
}

// Nested: `**a ~~b~~**`, as other programs expect it. Where that puts too many stars side by side, not nested.
function signed(runs, text, nested) {
    let out = "", open = [];
    runs.concat({ t: "", b: false, i: false, s: false }).forEach((r, n, all) => {
        const reach = f => { let k = n; while (all[k]?.[f]) k++; return k; };
        const stays = open.findIndex(f => !r[f]);
        const close = stays < 0 ? [] : nested ? open.slice(stays).reverse() : open.filter(f => !r[f]);
        open = open.filter(f => !close.includes(f));
        const start = FLAGS.filter(f => r[f] && !open.includes(f)).sort((x, y) => reach(y) - reach(x));
        open = open.concat(start);
        const signs = close.concat(start).map(f => SIGNS[f]).join("");
        if (signs && out.endsWith("\\")) out += "\u200b"; // or it would take the sign for text
        out += signs + text(r.t);
    });
    return out;
}

// Signs that are only text get a backslash, but only in lines that would be read wrongly without.
function write(block) {
    const runs = trimmed(block.runs);
    const same = line => { const p = parse(line); return p.head === block.head && p.mark === block.mark && JSON.stringify(p.runs) === JSON.stringify(runs); };
    const start = block.head ? "# " : FILE_MARKS.find(m => m[0] === block.mark)?.[1] ?? "";
    const as = t => t, escaped = t => t.replace(/[*~]/g, "\\$&");
    const tries = [[as, true], [as, false], [escaped, true], [escaped, false]].map(([text, nested]) => start + signed(runs, text, nested));
    if (!start) tries.push(...tries.map(t => t.replace(/^[#-] /, "\\$&")));
    return tries.find(same) ?? tries[tries.length - 1];
}

// ---- editor ----

function css(run, head, font) {
    return "font-family:'" + escape(font.family).replace(/'/g, "\\'") + "';font-size:" + (head ? font.head : font.size) + "px;font-weight:" + (head || run.b ? 700 : 400)
        + ";font-style:" + (run.i ? "italic" : "normal") + ";text-decoration:" + (run.s ? "line-through" : "none") + ";white-space:pre-wrap;";
}

function toHtml(text, font) {
    return text.split(/\r?\n/).map(line => {
        const p = parse(line), runs = p.mark ? [{ t: p.mark }, ...p.runs] : p.runs;
        const style = "margin:0px;white-space:pre-wrap;";
        if (!runs.length) return "<p style=\"-qt-paragraph-type:empty;" + style + css({}, p.head, font) + "\"><br /></p>";
        return "<p style=\"" + style + "\">" + runs.map(r => "<span style=\"" + css(r, p.head, font) + "\">" + escape(r.t) + "</span>").join("") + "</p>";
    }).join("");
}

function paragraphs(html) {
    const start = html.indexOf("<body");
    return (start < 0 ? html : html.slice(start)).match(/<(p|h[1-6]|li|pre)\b[^>]*>[\s\S]*?<\/\1>/g) ?? [];
}

// The lines of one paragraph: { head, runs }, the list mark is still in the text.
function read(paragraph) {
    const out = [], empty = paragraph.slice(0, paragraph.indexOf(">")).includes("-qt-paragraph-type:empty");
    let block = { head: false, runs: [] }, style = "";
    for (const part of paragraph.split(/(<[^>]*>)/)) {
        if (part.startsWith("<span")) style = part;
        else if (part === "</span>") style = "";
        else if (part.startsWith("<br") && !empty) { out.push(block); block = { head: false, runs: [] }; }
        else if (part && !part.startsWith("<")) {
            const head = Number(style.match(/font-size:([\d.]+)px/)?.[1] ?? 0) >= HEAD_FROM;
            block.head = block.head || head;
            block.runs.push({ t: unescape(part), b: !head && Number(style.match(/font-weight:(\d+)/)?.[1] ?? 400) >= 600, i: style.includes("font-style:italic"), s: style.includes("line-through") });
        }
    }
    out.push(block);
    for (const b of out) b.runs = join(b.runs);
    return out;
}
function blocks(html) { return [].concat(...paragraphs(html).map(read)); }

function save(b) {
    const m = mark(b.runs.map(r => r.t).join(""));
    if (b.head || !m.kind || m.kind === "number") return write({ head: b.head, mark: "", runs: b.runs });
    let left = m.length; // without the mark
    const runs = b.runs.map(r => { const cut = Math.min(left, r.t.length); left -= cut; return { t: r.t.slice(cut), b: r.b, i: r.i, s: r.s }; });
    return write({ head: false, mark: { open: "☐ ", done: "☑ ", bullet: "• " }[m.kind], runs: runs });
}

// Most paragraphs are the same as one letter ago.
let known = new Map();
function fromHtml(html) {
    const now = new Map();
    const lines = paragraphs(html).map(p => {
        const line = now.get(p) ?? known.get(p) ?? read(p).map(save).join("\n");
        now.set(p, line);
        return line;
    });
    known = now;
    return lines.join("\n");
}

// ---- where notes are only shown ----

function plain(text) { return text.split(/\r?\n/).map(l => parse(l).runs.map(r => r.t).join("")).join("\n"); }

// For Text.StyledText, which knows only a few tags.
function styled(text) {
    return text.split(/\r?\n/).map(line => {
        const p = parse(line);
        let space = !p.mark; // StyledText keeps only the first of several
        const body = p.runs.map(r => {
            let s = escape(r.t.replace(/\t/g, "    ").replace(/ /g, (c, at, all) => (at ? all[at - 1] === " " : space) ? "\u00a0" : c));
            space = /\s$/.test(r.t);
            if (r.b || p.head) s = "<b>" + s + "</b>";
            if (r.i) s = "<i>" + s + "</i>";
            return r.s ? "<s>" + s + "</s>" : s;
        }).join("");
        return p.mark + body;
    }).join("<br>");
}
