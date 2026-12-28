#!/usr/bin/env bash
# flags.json, the settings the shell and the Settings window (another program) share, with the real singletons/Flags.qml in a
# throwaway state folder:
#  - quick changes, one after the other or several in one go, all stay: the end of a write or the file read back a moment late
#    never undoes a newer one;
#  - what the other program changes arrives here at once, also right after a change of our own;
#  - a setting this version does not know stays in the file, one it cannot use does not stop the others, and the file has all
#    of our own.
#   bash quickshell/tests/qml/flags-shared.sh        exit 0 = pass
set -u
here="$(cd "$(dirname "$0")" && pwd)"
qs_root="$(cd "$here/../.." && pwd)"
tmp="$(mktemp -d)"; trap 'rm -rf "${tmp:?}"' EXIT
. "$(dirname "$0")/throwaway-home.inc"
mkdir -p "$tmp/q" "$tmp/state/quickshell" "$tmp/home"
cp -a "$qs_root/." "$tmp/q/"
file="$tmp/state/quickshell/flags.json"
echo '{"schemaVersion": 1, "barStyle": "mac", "islandRestClock": "light"}' > "$file"
cat > "$tmp/other.py" <<'PY'
# the other program: changes one setting the way FileView does (a new file in its place)
import json, os, sys
p, key, value = sys.argv[1], sys.argv[2], json.loads(sys.argv[3])
d = json.load(open(p)); d[key] = value; t = p + ".other"; open(t, "w").write(json.dumps(d)); os.replace(t, p)
PY
cat > "$tmp/q/shell.qml" <<'QML'
import QtQuick
import Quickshell
import Quickshell.Io
import "singletons" as S
ShellRoot {
    id: root
    property var bad: []
    property int undone: 0
    property int n: 0
    property var want: []
    readonly property string file: Quickshell.env("XDG_STATE_HOME") + "/quickshell/flags.json"
    function other(key, value) { Quickshell.execDetached(["python3", Quickshell.env("OTHER"), file, key, JSON.stringify(value)]) }
    Component.onCompleted: S.Flags.barStyle
    FileView { id: now; path: root.file; preload: false; blockAllReads: true }
    function written() { now.reload(); return now.text() }
    // the shell is busy drawing: what the file has to say waits in line meanwhile
    function busy(ms) { var end = Date.now() + ms; while (Date.now() < end); }
    // quick changes to two settings in turn, at every distance from 1 to 40 ms, some while the shell is busy
    Timer { id: quick; interval: 600; running: true; onTriggered: {
        if (root.n > 0 && JSON.stringify([S.Flags.barClock, S.Flags.barControlsOff]) !== JSON.stringify(root.want)) { root.undone++; }
        root.n++;
        busy(root.n % 5 * 5);
        if (root.n > 400) { settle.start(); return }
        if (root.n % 2) S.Flags.barClock = "x" + root.n; else S.Flags.barControlsOff = ["a" + root.n, "b"];
        if (root.n % 3 === 0) { busy(root.n % 4); S.Flags.barControlsOff = ["c" + root.n]; S.Flags.recordFps = root.n; if (S.Flags.barControlsOff[0] !== "c" + root.n) root.undone++ }     // three at once
        root.want = [S.Flags.barClock, S.Flags.barControlsOff];
        interval = 1 + (root.n * 7) % 40; start() } }
    Timer { id: settle; interval: 700; onTriggered: {
        if (root.undone) root.bad.push(root.undone + " of 400 quick changes were undone");
        if (JSON.stringify([S.Flags.barClock, S.Flags.barControlsOff]) !== JSON.stringify(root.want)) root.bad.push("the last change is gone: " + S.Flags.barClock);
        var d = JSON.parse(root.written());
        if (JSON.stringify([d.barClock, d.barControlsOff]) !== JSON.stringify(root.want)) root.bad.push("the last change is not in the file: " + d.barClock);
        during.start() } }
    // a change while the one before is being written: it is written too
    property int turn: 0
    Timer { id: during; interval: 80; onTriggered: {
        if (root.turn > 0 && JSON.parse(root.written()).barClock !== "q" + root.turn) root.bad.push("a change during a write is not in the file");
        if (root.turn === 8) { root.other("zzzUnknown", 7); unusable.start(); return }
        root.turn++; S.Flags.barClock = "p" + root.turn; soon.interval = root.turn % 2; soon.start(); start() } }
    Timer { id: soon; onTriggered: S.Flags.barClock = "q" + root.turn }
    Timer { id: unusable; interval: 300; onTriggered: { root.other("uiScale", "big"); theirs.start() } }
    property real asked: 0
    property var next: ["day", "thin"]          // the same setting twice
    Timer { id: theirs; interval: 300; onTriggered: { root.other("islandRestClock", root.next[0]); root.asked = Date.now(); seen.start() } }
    Timer { id: seen; interval: 10; repeat: true; onTriggered: {
        var took = Date.now() - root.asked;
        if (S.Flags.islandRestClock === root.next[0] || took > 2500) { stop();
            if (S.Flags.islandRestClock !== root.next[0]) root.bad.push("a change by the other program did not arrive"); else if (took > 700) root.bad.push("a change by the other program took " + took + " ms");
            console.log("took " + took + " ms"); root.next = root.next.slice(1); if (root.next.length) theirs.start(); else last.start() } } }
    Timer { id: last; interval: 100; onTriggered: {
        if (root.written().indexOf("\n") >= 0) root.bad.push("reading writes the file");           // the other program writes it on one line
        S.Flags.barClock = "mine"; end.start() } }
    Timer { id: end; interval: 400; onTriggered: { console.log("RESULT " + (root.bad.length ? root.bad.join(" ;; ") : "ok")); Qt.quit() } }
}
QML
out="$(cd "$tmp/q" && HOME="$tmp/home" XDG_STATE_HOME="$tmp/state" XDG_CACHE_HOME="$tmp/home/.cache" OTHER="$tmp/other.py" QT_QPA_PLATFORM=offscreen timeout 40 quickshell -p "$tmp/q/shell.qml" 2>&1 | sed -E 's/\x1b\[[0-9;]*m//g')"
fail=0
printf '%s\n' "$out" | grep -q "RESULT ok" || { printf '%s\n' "$out" | grep -E "RESULT|ERROR|took" | head -5; printf '%s\n' "$out" | grep -q RESULT || printf '%s\n' "$out" | tail -5; fail=1; }
python3 - "$file" "$qs_root/singletons/Flags.qml" <<'PY' || fail=1
import json, re, sys
d = json.load(open(sys.argv[1])); bad = []
if d.get("zzzUnknown") != 7: bad.append("a setting of a newer version was dropped")
if d.get("islandRestClock") != "thin": bad.append("the other program's change was written over")
if d.get("barClock") != "mine": bad.append("our own last change is not in the file")
if d.get("uiScale") != 1: bad.append("an unusable value was kept: %r" % d.get("uiScale"))
src = open(sys.argv[2]).read(); src = src[src.index("JsonAdapter {"):]
missing = [k for k in re.findall(r"^ +property [a-z<>]+ (\w+):", src, re.M) if k not in d]
if missing: bad.append("not in the file: " + ", ".join(missing))
extra = [k for k in d if k != "zzzUnknown" and not re.search(r"property [a-z<>]+ %s:" % k, src)]
if extra: bad.append("not a setting: " + ", ".join(extra))
print("; ".join(bad)) if bad else None; sys.exit(bool(bad))
PY
[ "$fail" = 0 ] && echo "flags-shared: ok" || { echo "flags-shared: FAILED"; exit 1; }
