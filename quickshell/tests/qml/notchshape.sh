#!/usr/bin/env bash
# From notch to capsule and back, and the capsule growing for a message (owner, 2026-12-29: "it doesn't morph ... I can even see the lag behind the
# morph"; qi/yemi/notchsize/size.js between, IslandWindow.qml shape): the real island window on an invisible screen of its own (KWin's virtual one).
# Pictures are taken one frame after another and what is DRAWN is measured in them, not only what the island believes:
#  - on every frame the body on the picture is as wide and as high as it should be at that moment (no part a frame late), and in its place;
#  - it goes one way, bit by bit, over many frames, from the exact size of the one to the exact size of the other, in the middle of the screen;
#  - no movement: there at once.
# SHOT=<dir> keeps the pictures. Needs PIL; without it or KWin the test is skipped.
#   bash quickshell/tests/qml/notchshape.sh        exit 0 = pass
set -u
command -v kwin_wayland dbus-run-session >/dev/null && python3 -I -c 'import PIL' 2>/dev/null || { echo "SKIP notchshape (no kwin_wayland or PIL)"; exit 0; }
here="$(cd "$(dirname "$0")" && pwd)"; qs_root="$(cd "$here/../.." && pwd)"
tmp="$(mktemp -d)"; plugin="${XDG_DATA_HOME:-$HOME/.local/share}/yemi-shell/lib/qt-6/qml"
trap 'rm -rf "${tmp:?}"' EXIT
. "$(dirname "$0")/throwaway-home.inc"
mkdir -p "$tmp/q" "$tmp/home/.config/yemi-shell/rosa" "$tmp/home/.cache" "$tmp/state/quickshell" "$tmp/pic"; mkdir -m 700 "$tmp/run"
for d in "$qs_root"/*/; do d="$(basename "$d")"; case "$d" in tests|attic) ;; *) cp -a "$qs_root/$d" "$tmp/q/$d" ;; esac; done
echo 'echo "||"' > "$tmp/q/scripts/heat-sensors.sh"      # not this computer's own heat
{ grep -E '^import qs\.qi\..* as QiModule' "$qs_root/shell.qml"; cat <<'QML'
import QtQuick
import Quickshell
import qs.qi.rosa.overlays as Rosa
ShellRoot { Rosa.Island {} }
QML
} > "$tmp/q/shell.qml"
python3 -I - "$tmp/q/qi/rosa/overlays/IslandWindow.qml" "$tmp/q/qi/yemi/notchflip/FlipMessage.qml" <<'P'
import sys
p = sys.argv[1]; s = open(p).read(); mark = '    MorphSpring {\n        id: morph\n'; assert s.count(mark) == 1
k = 'enabled: win.visible && win.presentationProgress'; assert s.count(k) == 1; s = s.replace(k, 'enabled: !probe.hand && win.visible && win.presentationProgress')
open(p, 'w').write(s.replace(mark, '''    // the test: every frame is set by hand, drawn, and saved with what the island believes of itself
    QtObject { id: probe
        property int n: 0; property int at: 0; property var bad: []; property var runs: []; property bool hand: true
        // [name, how many frames, set frame i]
        function plan() { const on = i => i / 24
            runs = [["to-capsule", 25, i => { if (!i) IslandConfig.setStyle("surfaceMode", "island"); win.shape = 1 - on(i) }], ["grow", 25, i => { flip.shown = "low"; flip.way = "card"; flip.t = 0.3 + 0.03 * i }], ["shrink", 25, i => { flip.t = 3.55 + 0.03 * i }], ["to-notch", 25, i => { if (!i) IslandConfig.setStyle("surfaceMode", "notch"); flip.t = -1; win.shape = on(i) }]] }
        function step() { if (at >= runs.length) return free(); const r = runs[at]; r[2](n); const y = surface.mapToItem(null, 0, 0).y, x = surface.mapToItem(null, 0, 0).x
            eye.grabToImage(g => { g.saveToFile(Quickshell.env("PIC") + "/" + r[0] + "-" + String(n).padStart(2, "0") + ".png"); console.log(["FRAME", r[0], n, x - 700, y, surface.width, surface.height, win.closedSize.top].join(" ")); if (++n >= r[1]) { n = 0; at++ } Qt.callLater(step) }) }
        // and by itself, as when somebody presses the other shape in Settings
        property var film: []; property var gaps: []; property real t0: 0
        function free() { hand = false; win.shape = Qt.binding(() => win.attachedNotch ? 1 : 0); film = []; gaps = []; t0 = Date.now(); IslandConfig.setStyle("surfaceMode", "island"); second.start() }
    }
    Item { id: eye; x: 700; y: 0; width: 520; height: 130; ShaderEffectSource { id: shot; sourceItem: stage; anchors.fill: parent; live: true; sourceRect: Qt.rect(700 - stage.x, -stage.y, 520, 130) } z: -1 }
    FrameAnimation { running: true; onTriggered: { probe.film.push(surface.width); probe.gaps.push(stage.gap); if (probe.film.length > 900) { probe.film = []; probe.gaps = [] } } }
    Timer { interval: 3600; running: true; onTriggered: { const f = QsSingletons.Flags; f.islandTime = false; f.islandRestCharge = "off"; f.islandRestLow = "off"; QsSvc.PowerAlerts.fake(64, 0); quiet.start() } }
    Timer { id: quiet; interval: 900; onTriggered: { win.hub.dismiss(); flip.end(); probe.plan(); probe.step() } }
    Timer { id: second; interval: 1100; onTriggered: { const v = probe.film, w = [...new Set(v)]; if (w.length < 12) probe.bad.push("by itself: only " + w.length + " widths: " + w); const g = new Set(probe.gaps).size; if (g < 6) probe.bad.push("by itself: it comes away from the edge in " + g + " steps"); if (v.some((x, i) => i && x > v[i - 1])) probe.bad.push("by itself: not one way"); if (surface.width !== 196) probe.bad.push("by itself: ends at " + surface.width)
        NativeSettings.SettingsPreferences.accessibility.reduceMotion = true; probe.film = []; IslandConfig.setStyle("surfaceMode", "notch"); last.start() } }
    Timer { id: last; interval: 400; onTriggered: { const w = [...new Set(probe.film)]; if (surface.width !== 356 || w.length > 2) probe.bad.push("no movement: " + w); console.log("RESULT " + (probe.bad.length ? "bad " + probe.bad.join(" ;; ") : "ok") + " |"); Qt.quit() } }
''' + mark))
p = sys.argv[2]; s = open(p).read(); a = s.index("    FrameAnimation {\n"); assert s.count("    FrameAnimation {\n") == 1       # the message's own clock stands still: the test sets it
open(p, 'w').write(s[:a] + s[a:].replace("running: F.moves", "running: false && F.moves", 1))
P
echo '{"barStyle":"mac","schemaVersion":1}' > "$tmp/state/quickshell/flags.json"; echo '{"style":{"surfaceMode":"notch"}}' > "$tmp/home/.config/yemi-shell/rosa/island.json"
echo "PIC='$tmp/pic' QT_QPA_PLATFORM=wayland timeout 50 quickshell -p '$tmp/q/shell.qml' > '$tmp/log' 2>&1" > "$tmp/go.sh"
env -u WAYLAND_DISPLAY -u DISPLAY -u HYPRLAND_INSTANCE_SIGNATURE -u NIRI_SOCKET HOME="$tmp/home" XDG_CONFIG_HOME="$tmp/home/.config" XDG_CACHE_HOME="$tmp/home/.cache" XDG_STATE_HOME="$tmp/state" \
    XDG_RUNTIME_DIR="$tmp/run" QML_IMPORT_PATH="$plugin" timeout 60 setpriv --no-new-privs dbus-run-session -- kwin_wayland --virtual --width 1920 --height 1080 --no-lockscreen --no-global-shortcuts \
    --exit-with-session "bash $tmp/go.sh" > "$tmp/kwin" 2>&1
sed -E 's/\x1b\[[0-9;]*m//g' "$tmp/log" > "$tmp/plain" 2>/dev/null; [ -n "${SHOT:-}" ] && mkdir -p "$SHOT" && cp "$tmp"/pic/*.png "$SHOT/"
grep -E "IslandWindow|IslandPill|notchflip|Sheen|Blobs" "$tmp/plain" | grep -E "is not a type|ReferenceError|TypeError|Unable to assign|Binding loop|Cannot" | sort -u | head -5 | cut -c1-300 | grep . && { echo "notchshape: FAILED"; exit 1; }
python3 -I - "$tmp/plain" "$tmp/pic" <<'P'
import re, sys
from PIL import Image
log = open(sys.argv[1]).read(); bad = []; runs = {}
for name, n, x, y, w, h, top in re.findall(r"FRAME (\S+) (\d+) (\S+) (\S+) (\S+) (\S+) (\S+)", log): runs.setdefault(name, []).append((int(n), *map(float, (x, y, w, h, top))))
def drawn(im, line, along):          # from where to where the body is on that line; a shadow is never this solid
    size = im.size[0] if along else im.size[1]; at = [i for i in range(size) if (im.getpixel((i, line)) if along else im.getpixel((line, i)))[3] > 200]
    return (at[0], at[-1] + 1) if at else (0, 0)
for name in ("to-capsule", "grow", "shrink", "to-notch"):
    f = runs.get(name, [])
    if len(f) != 25: bad.append(f"{name}: {len(f)} frames"); continue
    seen = []
    for n, x, y, w, h, top in f:
        im = Image.open(f"{sys.argv[2]}/{name}-{n:02d}.png").convert("RGBA")
        l, r = drawn(im, int(y + h / 2), True); a, b = drawn(im, int(x + 60), False); seen.append((l, r, a, b))
        for what, got, want in (("left", l, x), ("right", r, x + w), ("top", a, y), ("bottom", b, y + h)):
            if abs(got - want) > 1.6: bad.append(f"{name} {n}: {what} is drawn at {got}, should be {want:.1f}")
        if abs((l + r) / 2 - 260) > 1.1: bad.append(f"{name} {n}: not in the middle: {(l + r) / 2}")
    wide = [r - l for l, r, a, b in seen]; way = 1 if wide[-1] > wide[0] else -1
    if any((q - p) * way < -1 for p, q in zip(wide, wide[1:])): bad.append(f"{name}: not one way: {wide}")
    if len(set(wide)) < 12: bad.append(f"{name}: in steps: {wide}")
    inset = [sum(1 for i in range(int(x) + 1, int(x) + 24) if Image.open(f"{sys.argv[2]}/{name}-{n:02d}.png").convert("RGBA").getpixel((i, int(round(y)) + 1))[3] < 120) for n, x, y, w, h, top in f]
    gap = [y for n, x, y, w, h, top in f]                                      # how far from the screen's edge, and how round the top corner
    for what, v, most in (("the gap above", gap, 1.2), ("the top corner", inset, 4)):
        way = 1 if v[-1] > v[0] else -1
        if any((q - p) * way < -1 or abs(q - p) > most for p, q in zip(v, v[1:])): bad.append(f"{name}: {what} jumps: {v}")
    if name == "to-capsule" and not (gap[0] == 0 and gap[-1] >= 3 and inset[0] == 0 and inset[-1] >= 8): bad.append(f"{name}: the gap {gap[0]} to {gap[-1]}, the corner {inset[0]} to {inset[-1]}")
    want = {"to-capsule": (356, 196), "grow": (196, 344), "shrink": (344, 196), "to-notch": (196, 356)}[name]
    if abs(wide[0] - want[0]) > 1 or abs(wide[-1] - want[1]) > 1: bad.append(f"{name}: from {wide[0]} to {wide[-1]}")
if "RESULT ok |" not in log: bad += [l[-600:] for l in log.split("\n") if "RESULT" in l] or [log[-600:]]
print("\n".join(bad[:14])); print("notchshape: " + (f"FAILED ({len(bad)})" if bad else "ok")); sys.exit(bool(bad))
P
