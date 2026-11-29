.pragma library
function next(items, current, dx, dy, columns, rows) {
    var visible = items.filter(i => i.kind !== "separator" && i.column < columns && i.row < rows);
    if (!visible.length) return -1;
    visible.sort((a, b) => a.row - b.row || a.column - b.column);
    if (current < 0 || !items[current] || visible.indexOf(items[current]) < 0) return items.indexOf(visible[0]);
    var origin = items[current], best = -1, score = Infinity;
    for (var i = 0; i < items.length; ++i) {
        var p = items[i];
        if (p.kind === "separator" || p.column >= columns || p.row >= rows) continue;
        var x = (p.visualX===undefined ? p.column : p.visualX) - (origin.visualX===undefined ? origin.column : origin.visualX);
        var y = (p.visualY===undefined ? p.row : p.visualY) - (origin.visualY===undefined ? origin.row : origin.visualY);
        if (x * dx + y * dy <= 0) continue;
        var cost = Math.abs(dx ? y : x) * 10000 + Math.abs(dx ? x : y);
        if (cost < score) { best = i; score = cost; }
    }
    return best < 0 ? current : best;
}
