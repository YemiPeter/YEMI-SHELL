// Pure window-ordering and walking logic for AltSwitcher.qml (no QML, no
// compositor calls), so it can be unit tested:
//   node --test 'quickshell/tests/js/*.test.js'
//
// A "walk" is one Alt+Tab cycle over a frozen snapshot of the window list;
// AltSwitcher.qml explains the whole model. Window rows are plain objects
// { key, id, address, app, title, wsId }.

/** Hyprland address or niri id -> one comparable string ("0x" stripped, lowercase). */
function censusKey(addr) {
    return String(addr ?? "").toLowerCase().replace(/^0x/, "");
}

function focusKey(w) {
    return String(w.address ?? w.id ?? "").toLowerCase().replace(/^0x/, "");
}

/**
 * Map a niri toplevel { id, app_id, title, workspace_id } or a Hyprland one
 * { address, title, workspace: { id }, lastIpcObject { class, ... } } onto one
 * plain row, so sorting, drawing and focusing never care which compositor runs.
 */
function normalizeWindow(w) {
    if (!w)
        return null;
    var ipc = w.lastIpcObject || {};
    return {
        key: focusKey(w),
        id: w.id ?? w.address ?? "",
        address: w.address ?? null,
        app: w.app_id ?? ipc.class ?? ipc.initialClass ?? w.appid ?? "",
        title: w.title ?? ipc.title ?? "",
        wsId: w.workspace_id ?? (w.workspace ? w.workspace.id : undefined) ?? (ipc.workspace ? ipc.workspace.id : undefined) ?? null
    };
}

/**
 * Recency order of the live windows: keys this shell saw focused (most recent
 * first), then every other live window by the compositor's own history rank
 * (Hyprland focusHistoryID, 0 = most recent), then, for windows without one
 * (niri), by raw list position.
 */
function mruOrder(raw, focusKeys) {
    raw = raw || [];
    var live = {};
    var rank = {};
    for (var i = 0; i < raw.length; i++) {
        var w = normalizeWindow(raw[i]);
        if (!w || !w.key)
            continue;
        live[w.key] = true;
        var fh = raw[i].lastIpcObject ? raw[i].lastIpcObject.focusHistoryID : undefined;
        rank[w.key] = (fh === undefined || fh === null) ? 1000000 + i : Number(fh);
    }
    var out = [];
    var known = {};
    var fk = focusKeys || [];
    for (var j = 0; j < fk.length; j++) {
        var k = fk[j];
        if (live[k] && !known[k]) {
            known[k] = true;
            out.push(k);
        }
    }
    var rest = [];
    for (var key in live)
        if (!known[key])
            rest.push(key);
    rest.sort(function (a, b) { return rank[a] - rank[b]; });
    return out.concat(rest);
}

/**
 * The window list the switcher shows: normalised rows, dead ones dropped when
 * a census (`liveKeys`, null = unknown) is available, sorted by `mruKeys` with
 * the raw list position and then the app name as tiebreaks.
 */
function buildWindows(raw, mruKeys, liveKeys) {
    raw = raw || [];
    var pos = {};
    var mapped = [];
    for (var i = 0; i < raw.length; i++) {
        var w = normalizeWindow(raw[i]);
        if (!w)
            continue;
        if (liveKeys !== null && liveKeys !== undefined && !liveKeys[w.key])
            continue;
        pos[w.key] = i;
        mapped.push(w);
    }
    var mru = mruKeys || [];
    mapped.sort(function (a, b) {
        var ia = mru.indexOf(a.key);
        var ib = mru.indexOf(b.key);
        var ka = ia >= 0 ? ia : 10000;
        var kb = ib >= 0 ? ib : 10000;
        if (ka !== kb)
            return ka - kb;
        var pa = pos[a.key] ?? 0;
        var pb = pos[b.key] ?? 0;
        if (pa !== pb)
            return pa - pb;
        return String(a.app).localeCompare(String(b.app));
    });
    return mapped;
}

/** Move `key` to the front of a recency list (removing any older entry). */
function promoteFocus(focusKeys, key) {
    var next = [];
    var fk = focusKeys || [];
    for (var i = 0; i < fk.length; i++)
        if (fk[i] !== key)
            next.push(fk[i]);
    next.unshift(key);
    return next;
}

/** Step a wrapping cursor: dir +1 forward, -1 backward. */
function stepIndex(index, count, dir) {
    if (count <= 0)
        return 0;
    return (((index + dir) % count) + count) % count;
}

/**
 * Where the first press of a fresh no-UI walk lands: index 0 is the window you
 * are on, so forward goes to the next one and backward to the least recently
 * used (the last).
 */
function noUiStart(total, direction) {
    if (total <= 1)
        return 0;
    return direction > 0 ? 1 : total - 1;
}

/**
 * What a focus event for window `key` means to a live walk.
 *   "none"     no walk is running
 *   "target"   it is the window the cursor points at
 *   "self"     the switcher focused it itself (event may arrive late)
 *   "member"   a delayed event for another window in the walk's snapshot
 *   "external" the user focused something else: the walk is broken
 * state: { runActive, targetKey, selfFocusKeys, runKeys }
 */
function classifyFocus(key, state) {
    if (!state.runActive)
        return "none";
    if (key === state.targetKey)
        return "target";
    if ((state.selfFocusKeys || []).indexOf(key) >= 0)
        return "self";
    if ((state.runKeys || []).indexOf(key) >= 0)
        return "member";
    return "external";
}

/**
 * Drop members of a frozen walk that the census says are gone, re-anchoring
 * the cursor on the same window when it survived (else clamping it).
 * Returns { items, index, changed }.
 */
function pruneRun(runItems, liveKeys, cursor) {
    if (liveKeys === null || liveKeys === undefined)
        return { items: runItems, index: cursor, changed: false };
    var kept = [];
    for (var i = 0; i < runItems.length; i++)
        if (liveKeys[runItems[i].key])
            kept.push(runItems[i]);
    if (kept.length === runItems.length)
        return { items: runItems, index: cursor, changed: false };
    if (kept.length === 0)
        return { items: [], index: 0, changed: true };
    var anchor = runItems[cursor] ? runItems[cursor].key : "";
    var idx = -1;
    for (var j = 0; j < kept.length; j++) {
        if (kept[j].key === anchor) {
            idx = j;
            break;
        }
    }
    if (idx < 0)
        idx = Math.min(cursor, kept.length - 1);
    return { items: kept, index: idx, changed: true };
}

// First part of a two-part reverse-DNS id (org.quickshell), as opposed to a
// plain id with an extension (firefox.desktop).
var DOMAIN_PREFIXES = ["org", "com", "io", "net", "dev", "app", "me", "co"];
// A trailing segment that names the kind of thing, not the app (org.telegram.desktop).
var GENERIC_TAILS = ["desktop", "app", "client", "gui", "application"];

function titleCase(s) {
    var parts = String(s).replace(/[._-]+/g, " ").split(/\s+/);
    for (var i = 0; i < parts.length; i++)
        if (parts[i])
            parts[i] = parts[i].charAt(0).toUpperCase() + parts[i].slice(1);
    return parts.join(" ");
}

/**
 * Display name for a window's app id. A desktop entry's own name wins
 * (`entryName`, looked up by the caller); otherwise reverse-DNS ids shed their
 * domain ("com.anthropic.Claude" -> "Claude", "org.telegram.desktop" ->
 * "Telegram") and plain ids are title-cased ("brave-browser" -> "Brave Browser").
 */
function appLabel(appId, entryName) {
    if (!appId)
        return "Window";
    if (entryName && String(entryName).length > 0) {
        // Entry names are sometimes all lowercase ("kitty"); start with a capital
        // so the list reads evenly.
        var n = String(entryName);
        return n.charAt(0).toUpperCase() + n.slice(1);
    }
    var id = String(appId);
    var segs = id.split(".").filter(function (x) { return x.length > 0; });
    // Three or more dotted segments is a reverse-DNS id: the first is a domain.
    if (segs.length >= 3) {
        var tail = segs[segs.length - 1];
        if (GENERIC_TAILS.indexOf(tail.toLowerCase()) >= 0)
            tail = segs[segs.length - 2];
        return titleCase(tail);
    }
    // org.quickshell, io.github ...: a domain-ish first part and one name.
    if (segs.length === 2 && DOMAIN_PREFIXES.indexOf(segs[0].toLowerCase()) >= 0)
        return titleCase(segs[1]);
    return titleCase(id);
}
