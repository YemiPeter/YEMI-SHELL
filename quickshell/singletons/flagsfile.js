.pragma library
// flags.json as Flags.qml keeps it: two programs share the file (the shell and the Settings window), so it is taken in and
// written setting by setting. A setting changed here since the file was last read or written is newer than what the file says;
// one this version does not know stays in the file. Tests: tests/js/flagsfile.test.js, tests/qml/flags-shared.sh.

function same(a, b) { return JSON.stringify(a) === JSON.stringify(b); }
// The file's settings, or null when it is not readable (half written, or not a list of settings).
function parse(text) {
    try { var d = JSON.parse(text); } catch (e) { return null; }
    return d && typeof d === "object" && !Array.isArray(d) ? d : null;
}
// A value the setting can hold: of the same kind as the one it has (a hand-written file may say "big" for a number). Lists
// and the like may also be null: "as it comes".
function fits(value, now) { return typeof value === typeof now; }
// What to take over from the file, setting by setting. known: the file as it was last read or written; mine: the settings now.
function news(file, known, mine) {
    var out = {};
    for (var k in mine)
        if (k in file && fits(file[k], mine[k]) && !same(file[k], mine[k]) && (!(k in known) || same(known[k], mine[k]))) out[k] = file[k];
    return out;
}
// The whole file to write: everything known about it, with the settings as they are now.
function whole(known, mine) { return Object.assign({}, known, mine); }
function text(all) {
    var sorted = {};
    Object.keys(all).sort().forEach(function (k) { sorted[k] = all[k]; });
    return JSON.stringify(sorted, null, 4) + "\n";
}
