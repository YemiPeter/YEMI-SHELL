// Search, sort and keyboard moves for the island launcher and wallpaper
// picker. Taken from pibble (github.com/kianblakley/pibble, GPL-3.0,
// commit 378f540): services/Apps.qml (fuzzyScore, termScore) and
// launcher/LauncherState.qml (matches, wallpaperMatches, hMove, vMove,
// moveCarousel), as plain functions so they can be tested with Node.

// Score of `query` as a subsequence of `haystack` (both lower case), or null
// when it does not match. Several words must each match.
function fuzzyScore(haystack, query) {
    var terms = query.split(/\s+/).filter(function (t) { return t.length > 0; });
    if (terms.length <= 1)
        return termScore(haystack, query);
    var total = 0;
    for (var i = 0; i < terms.length; i++) {
        var score = termScore(haystack, terms[i]);
        if (score === null)
            return null;
        total += score;
    }
    return total;
}

function termScore(haystack, query) {
    var score = 0, next = 0, prevMatch = -2, consecutive = 0;
    for (var i = 0; i < query.length; i++) {
        var found = haystack.indexOf(query[i], next);
        if (found < 0)
            return null;
        if (found === 0)
            score += 8;
        else if (" -_./".indexOf(haystack[found - 1]) >= 0)
            score += 6;
        if (found === prevMatch + 1) {
            consecutive++;
            score += 4 + consecutive;
        } else {
            consecutive = 0;
        }
        score -= found - next; // gap penalty
        prevMatch = found;
        next = found + 1;
    }
    if (haystack.indexOf(query) === 0)
        score += 10;
    else if (haystack.indexOf(query) >= 0)
        score += 6;
    return score - haystack.length * 0.1;
}

function countOf(counts, app) {
    return (counts && counts[app.id]) || 0;
}

// Apps for the launcher: no query = most launched first, then by name; a
// query keeps only matches, ordered by launches, score, then name.
function sortApps(apps, counts, query) {
    var list = (apps || []).slice();
    var q = (query || "").toLowerCase().trim();
    if (!q) {
        list.sort(function (a, b) { return countOf(counts, b) - countOf(counts, a) || a.name.localeCompare(b.name); });
        return list;
    }
    var scored = [];
    for (var i = 0; i < list.length; i++) {
        var s = fuzzyScore(list[i].name.toLowerCase(), q);
        if (s !== null)
            scored.push({ entry: list[i], score: s });
    }
    scored.sort(function (x, y) {
        return countOf(counts, y.entry) - countOf(counts, x.entry) || y.score - x.score
            || x.entry.name.localeCompare(y.entry.name);
    });
    return scored.map(function (x) { return x.entry; });
}

function wallName(wall) {
    return wall.path.split("/").pop().replace(/\.[^.]+$/, "");
}

// Wallpapers to show: the carousel keeps the folder's order (typing jumps
// the selection instead); the grid filters and sorts by name match.
function filterWalls(walls, query, style) {
    var list = walls || [];
    var q = (query || "").toLowerCase().trim();
    if (style !== "grid" || !q)
        return list;
    var scored = [];
    for (var i = 0; i < list.length; i++) {
        var s = fuzzyScore(wallName(list[i]).toLowerCase(), q);
        if (s !== null)
            scored.push({ w: list[i], s: s });
    }
    scored.sort(function (x, y) { return y.s - x.s || wallName(x.w).localeCompare(wallName(y.w)); });
    return scored.map(function (x) { return x.w; });
}

// Left/right: one step, wrapping around the whole list.
function hMove(sel, count, dir) {
    if (!count)
        return 0;
    return ((sel + dir) % count + count) % count;
}

// Up/down: walks a column through every page before moving to the next
// column; up mirrors it.
function vMove(sel, count, cols, rows, dir) {
    if (!count)
        return 0;
    var page = cols * rows;
    var p = Math.floor(sel / page);
    var w = sel % page;
    var r = Math.floor(w / cols);
    var c = w % cols;
    var pages = Math.ceil(count / page);
    if (dir > 0) {
        var idx = r < rows - 1 ? sel + cols : (p + 1) * page + c;
        if (idx < count)
            return idx;
        var nc = c + 1;
        return (nc < cols && nc < count) ? nc : 0;
    }
    if (r > 0)
        return sel - cols;
    if (p > 0)
        return (p - 1) * page + (rows - 1) * cols + c;
    var pc = c > 0 ? c - 1 : cols - 1;
    for (var pp = pages - 1; pp >= 0; pp--) {
        for (var rr = rows - 1; rr >= 0; rr--) {
            var j = pp * page + rr * cols + pc;
            if (j < count)
                return j;
        }
    }
    return count - 1;
}

// The carousel's bounded selection after `dir` steps (wraps both ways).
function wrapStep(sel, count, dir) {
    if (!count)
        return 0;
    return ((sel + dir) % count + count) % count;
}

// Index of the wallpaper with this path (the one in use), 0 when absent.
function indexOfPath(walls, path) {
    if (!walls || !path)
        return 0;
    for (var i = 0; i < walls.length; i++)
        if (walls[i] && walls[i].path === path)
            return i;
    return 0;
}

// Mouse wheel: one selection move per 120 units (one notch), the rest kept
// for the next event. Wheel down (negative angle) moves forward.
function wheelSteps(acc, delta) {
    var total = acc + delta;
    var steps = 0;
    while (total <= -120) { steps++; total += 120; }
    while (total >= 120) { steps--; total -= 120; }
    return { steps: steps, acc: total };
}

// macOS Launchpad style open/close: t = 0 closed, 1 open. The content settles
// from 6% bigger to its size while it fades in; closing runs it backwards.
function launchpadPose(t) {
    function r(v) { return Math.round(v * 1e6) / 1e6; }
    return { scale: r(1.06 - 0.06 * t), opacity: r(t) };
}

// The app grid on a screen of this size, measured on the owner's picture (a 1920 x 1080 screen): the search field's middle at 6 % of
// the height, the first row of icons at 20 %, the last at 82 %, the dots under them; eight columns of a little over a tenth of the
// width. tile: the icon's square, never bigger than its place.
function launchGrid(w, h) {
    var cols = 8, rows = 5, cellW = w * 0.107, cellH = h * 0.155;
    var tile = Math.round(Math.max(24, Math.min(80 / 1080 * h, cellW * 0.6, cellH - 58)));
    return { cellW: cellW, cellH: cellH, tile: tile, left: (w - cols * cellW) / 2, top: h * 0.2 - tile / 2 - 12,
             search: h * 0.06, dots: h * 0.965, bottom: h * 0.2 - tile / 2 - 12 + rows * cellH };
}

// The page `dir` pages on, never past the first or the last.
function turn(page, pages, dir) { return Math.max(0, Math.min(pages - 1, page + dir)); }

// Up and down in the app grid stay on the page, as on a Mac: the column's end is the end.
function rowMove(sel, count, cols, rows, dir) {
    if (!count) return 0;
    var r = Math.floor(sel % (cols * rows) / cols) + dir, to = sel + dir * cols;
    if (r < 0 || r >= rows) return sel;
    if (to < count) return to;
    return Math.floor(sel / cols) < Math.floor((count - 1) / cols) ? count - 1 : sel;       // a shorter last row: its last app
}

// What an icon looks like, from its alpha values (n x n, 0 to 255): does it bring its own square (own), so it needs no tile behind it?
// A rounded square fills nearly all of the box around it, a circle 79 %, a loose drawing less. size: the drawing's longer side as a
// part of the picture; x, y: how far its middle is from the picture's; sharp: a square with sharp corners, to be rounded.
function iconShape(alpha, n) {
    var l = n, r = -1, t = n, b = -1, filled = 0;
    for (var i = 0; i < n * n; i++) {
        if (alpha[i] < 128) continue;
        var x = i % n, y = Math.floor(i / n);
        filled++; l = Math.min(l, x); r = Math.max(r, x); t = Math.min(t, y); b = Math.max(b, y);
    }
    if (r < 0) return { own: false, sharp: false, size: 1, x: 0, y: 0 };
    var w = r - l + 1, h = b - t + 1, at = function (cx, cy) { return alpha[cy * n + cx] >= 128; };
    var off = function (sum) { var d = (sum - n) / 2; return Math.abs(d) <= 0.5 ? 0 : d / n; };       // half a dot is only rounding
    var own = filled / (w * h) >= 0.83 && Math.min(w, h) / Math.max(w, h) >= 0.85 && Math.max(w, h) >= n * 0.6;
    return { own: own, sharp: own && at(l, t) && at(r, t) && at(l, b) && at(r, b), size: Math.max(w, h) / n,
             x: off(l + r + 1), y: off(t + b + 1) };
}
