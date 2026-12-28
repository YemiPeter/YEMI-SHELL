.pragma library
// YEMI-Shell: the island's small pop-ups in the one design (owner, 2026-12-26: "they're all looking good"), in
// place of rosa's activity drawing (island-shelf/ActivitySurface.qml). Rosa's ActivityData still says what
// happened (kind, title, label, subtitle, value, fraction, action); this says how it looks:
//   a pill in the notch for the quick ones (copied, caps lock, keyboard layout, workspace, sound output,
//   Do not disturb, print, done / failed), and one lifted card with a round icon key, the words and a key for
//   the ones that need a look or a tap (call, timer, alarm, reminder, recording, command, device battery,
//   weather, a picture copied).
// Pure logic, tested in tests/js/notchevents.test.js.

// The colours (the accent is the wallpaper's, passed in).
var GOOD = "#4ade80", BAD = "#ef4444", WARN = "#ffa94d", SKY = "#4a90e2", MOON = "#a78bfa";

// The icon (rosa's shelf icon names) and colour of each kind.
function look(kind, act, accent) {
    var a = act || {};
    switch (kind) {
    case "clip":   return { icon: "check", tint: GOOD };
    case "caps":   return { icon: "", tint: accent, glyph: "⇪" };
    case "keys":   return { icon: "command", tint: accent };
    case "desk":   return { icon: "laptop", tint: accent };
    case "route":  return { icon: "headphones", tint: accent };
    case "focus":  return { icon: "moon", tint: MOON };
    case "print":  return { icon: "document", tint: accent };
    case "done":   return { icon: "check", tint: GOOD };
    case "fail": case "cmdfail": case "taskfail": return { icon: "close", tint: BAD };
    case "cmd":    return { icon: "terminal", tint: a.status === "failed" ? BAD : GOOD };
    case "timer":  return { icon: "clock", tint: WARN };
    case "alarm":  return { icon: "bell", tint: WARN };
    case "remind": return { icon: "bell", tint: WARN };
    case "record": return { icon: "video", tint: BAD };
    case "call":   return { icon: "phone", tint: GOOD };
    case "peri":   return { icon: "battery", tint: (a.fraction >= 0 && a.fraction <= 0.2) ? BAD : GOOD };
    case "weather": return { icon: "cloud", tint: SKY };
    case "away":   return { icon: "bell", tint: accent };
    case "updates": return { icon: "archive", tint: "#1793d1" };
    case "download": return { icon: a.status === "completed" ? "check" : "download", tint: a.status === "failed" ? BAD : GOOD };
    }
    return { icon: a.icon || "bell", tint: accent };
}

// The words of the pill: one short line.
function pillText(kind, act, dndOn) {
    var a = act || {}, label = String(a.label || a.title || "");
    switch (kind) {
    case "clip":  return "Copied · " + label.replace(/\s+/g, " ").trim();
    case "caps":  return /off/i.test(label) ? "Caps lock off" : "Caps lock on";
    case "keys":  return "Keyboard · " + label;
    case "desk":  return label;
    case "route": return "Now playing on · " + label;
    case "focus": return dndOn ? "Do not disturb on" : "Do not disturb off";
    }
    return label;
}

// Do not disturb turning off says how many waited: "Do not disturb off · 3 held back".
function focusText(dndOn, held, name) {
    if (dndOn) return (name || "Do not disturb") + " on";
    return "Do not disturb off" + (held > 0 ? " · " + held + " held back" : "");
}

// The screenshot's folder in words.
function shotWhere(folder) {
    var f = String(folder || "").replace(/\/+$/, "");
    var name = f.slice(f.lastIndexOf("/") + 1);
    return name ? "Saved to " + name : "Saved";
}

// Edit a picture: satty if it is installed, else swappy.
function editCommand(path) {
    return ["sh", "-c", "if command -v satty >/dev/null; then exec satty --filename \"$1\"; else exec swappy -f \"$1\"; fi", "sh", String(path || "")];
}

// The card's two lines: the main thing big, what it is under it ("2:14" / "Screen recording", "cargo build" /
// "Completed", "Rain in 20 min" / "Weather").
function lines(act) {
    var a = act || {}, title = String(a.title || ""), label = String(a.label || "");
    var main = label !== "" && label !== title ? label : title;
    var sub = a.subtitle ? String(a.subtitle) : (label !== "" && label !== title ? title : "");
    return { main: main, sub: sub };
}

// The word on the card's key for rosa's action ("" = no key).
var WORDS = { pause: "Pause", stop: "Stop", dismiss: "Dismiss", open: "Open" };
function keyWord(action) { return WORDS[action] || ""; }

// A workspace switch: the numbers round the new one (at least 1..5), the new one lit.
function deskNumbers(current) {
    var c = Math.max(1, current | 0), lo = Math.max(1, c - 2), hi = Math.max(5, c + 2);
    if (hi - lo > 4) lo = hi - 4;
    var out = [];
    for (var i = lo; i <= hi; i++) out.push(i);
    return out;
}

// A device's charge as 0..1 from rosa's fraction, or -1 when it does not say.
function charge(act) { var f = act ? Number(act.fraction) : -1; return isFinite(f) && f >= 0 ? Math.min(1, f) : -1; }

// Two letters for a caller with no picture.
function initials(name) {
    var w = String(name || "?").trim().split(/\s+/);
    return (w.length > 1 ? w[0][0] + w[1][0] : w[0].slice(0, 2)).toUpperCase();
}

var CARD_W = 400;     // the island's width for a card
var CARD_H = 64;      // a card's height inside the island

// While you were away: add one notification to the counts by app ("" = "Other"); a new object each time.
function countIn(counts, app) {
    var out = {}, k;
    for (k in counts) out[k] = counts[k];
    var name = String(app || "").trim() || "Other";
    out[name] = (out[name] || 0) + 1;
    return out;
}
// The counts as the card's pills: most first, then by name, at most four (the rest in "+N more").
function awaySummary(counts) {
    var list = [];
    for (var k in counts) list.push({ app: k, count: counts[k] });
    list.sort(function (a, b) { return b.count - a.count || (a.app < b.app ? -1 : a.app > b.app ? 1 : 0); });
    if (list.length > 4) {
        var rest = 0;
        for (var i = 3; i < list.length; i++) rest += list[i].count;
        list = list.slice(0, 3).concat([{ app: "Other", count: rest, more: true }]);
    }
    return list;
}
function total(list) { var t = 0; for (var i = 0; i < (list || []).length; i++) t += list[i].count; return t; }
function awayText(total) { return total + " new while you were away"; }

// Favourite people (owner, 2026-12-26): their notifications get through Do not disturb with a warm edge. A
// notification is theirs when its title (the sender, for chat apps) or app is one of the names, whole words,
// any case. The list is Flags.islandFavourites; the star on a notification card adds or removes the sender.
function norm(s) { return String(s || "").toLowerCase().replace(/\s+/g, " ").trim(); }
function isFavourite(list, app, summary) {
    var names = Array.prototype.slice.call(list || []).map(norm).filter(function (n) { return n !== ""; });
    var hay = [norm(summary), norm(app)];
    for (var i = 0; i < names.length; i++)
        for (var j = 0; j < hay.length; j++)
            if (hay[j] === names[i] || (" " + hay[j] + " ").indexOf(" " + names[i] + " ") >= 0) return true;
    return false;
}
function toggleFavourite(list, name) {
    var n = norm(name), out = Array.prototype.slice.call(list || []).filter(function (x) { return norm(x) !== n; });
    if (out.length === Array.prototype.slice.call(list || []).length && n !== "") out.push(String(name).trim());
    return out;
}

// System updates (owner, 2026-12-26): checkupdates prints "name old -> new" per line; the count and the first
// names ("linux, mesa, firefox +9"). Read only: the island never updates anything itself.
function updates(output) {
    var names = String(output || "").split("\n").map(function (l) { return l.trim().split(/\s+/)[0]; }).filter(function (n) { return n; });
    var first = names.slice(0, 3).join(", ");
    return { count: names.length, line: names.length > 3 ? first + " +" + (names.length - 3) : first };
}
function updatesText(count) { return count === 1 ? "1 update ready" : count + " updates ready"; }
// What the Update key runs: a terminal that shows the command and waits for Enter before running it.
var UPDATE_CMD = ["kitty", "--title", "System update", "sh", "-c",
    "printf 'Updates are ready. This runs:  sudo pacman -Syu\\nPress Enter to run it, or close this window.\\n'; read _; sudo pacman -Syu; printf '\\nDone. Press Enter to close.'; read _"];
