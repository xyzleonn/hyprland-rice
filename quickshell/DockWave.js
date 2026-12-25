.pragma library

// Where the icons of the dock are along the edge, and how large.
// lines: true for each cell that is only a line. most: how much the icon under the mouse grows, 1 is not at all.
// Gives { start, total, cells: [{ start, size, by }] }, the cells counted from start.
function layout(lines, length, size, spacing, most, mouse) {
    const widths = lines.map(l => l ? 9 + spacing : size + spacing);
    const flat = widths.reduce((a, b) => a + b, 0), first = (length - flat) / 2;
    // beyond the ends nothing moves any more
    const m = Math.max(first, Math.min(first + flat, mouse));
    const cells = [];
    let at = first, total = 0, reached = 0;
    widths.forEach((w, i) => {
        const far = Math.abs(m - at - w / 2) / (size + spacing);
        const by = lines[i] || far > 2.5 ? 1 : 1 + (most - 1) * (Math.cos(far / 2.5 * Math.PI) + 1) / 2;
        const grown = lines[i] ? w : size * by + spacing;
        // the same spot of the same icon stays under the mouse
        if (m >= at) reached = total + Math.min(1, (m - at) / w) * grown;
        cells.push({ start: total, size: grown, by });
        at += w;
        total += grown;
    });
    return { start: m - reached, total, cells };
}
