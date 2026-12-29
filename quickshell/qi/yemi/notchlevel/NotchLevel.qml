// YEMI-Shell: volume and brightness on the closed island, moved by the bot (level.js: the straw, or the lighter toss). The outline stands still.
//   ask()    a change from the keys, the bar or a device (rosa's Feedback has it); on: the island shows it; free: nothing else wants the island
//   easy     save power (level.js easy): the toss. It is looked at when the strip comes, so it never changes under your eyes
//   actor    there is a bot (Settings, Bot). Without it the strip runs to the end
//   rest     the closed island's own bot (../notchbot ClosedBot): this one starts as it stands and leaves as it stands
import QtQuick
import qs.qi.rosa.services
import "../../../services" as QsServices
import "../notchbot/bot.js" as B
import "../notchosd/notchosd.js" as O
import "level.js" as L

Item {
    id: nl
    property bool on: false
    property bool free: true
    property bool ready: true
    property bool still: false                 // reduce motion, Game mode: it is there and gone at once
    property bool easy: false
    property bool actor: true
    property real notch: 1
    property real h: 36
    property Item rest: null
    property bool restShown: false

    property bool up: false
    property bool bot: false                   // the resting bot is this one: no fading
    property bool pending: false               // asked for while the island was hidden
    property string style: "straw"
    property string kind: "volume"             // or "light", "mic" (notchosd.js kindOf)
    property bool muted: false
    property real value: 0                     // the real level
    property real shown: 0                     // what the strip shows, on its way there
    property real speed: 0
    property int dir: 0
    property var drops: []
    property real before: 0
    property var known: ({})                   // the last level of each kind: where the next change begins
    // seconds: since it came, since the last press, since it was told to go (below 0: not yet), and a clock
    property real a: 0
    property real since: 9
    property real leave: -1
    property real t: 0
    property real held: 0
    property bool waits: false                 // going: whether the closed island has the bot again is known a moment later
    property real keep: 1                      // to 0 when something else takes the island
    readonly property real here: still ? 1 : L.here(a, leave, held)
    readonly property bool leaving: up && leave >= 0
    readonly property bool hides: up && bot && keep === 1            // the closed island under it
    readonly property bool covers: up && !bot && keep === 1 && !leaving
    readonly property real goal: style === "toss" && !still ? L.landed(drops, t, before, value) : value
    readonly property bool moving: up && !still && L.moves(style, a, since, leave, shown === goal && drops.every(d => t - d.at >= L.FLY))
    opacity: keep * (bot ? 1 : here)

    function know(k, v) { known[k] = v }
    function ask() {
        const k = O.kindOf(Feedback.channel), v = Feedback.value, was = known[k];
        if (!on || !free) { know(k, v); return }
        if (!ready) { pending = true; patience.restart(); return }
        pending = false; know(k, v);
        if (keep < 1) end();
        const fresh = !up, other = up && kind !== k, now = fresh || other ? (was === undefined ? v : was) : goal;
        if (fresh) { bot = actor && !!rest && rest.opacity > 0.5; style = easy ? "toss" : "straw"; a = 0; held = 0; t = 0 }
        else if (leave >= 0) { held = here; a = 0 }
        leave = -1;
        if (fresh || other) { shown = now; drops = []; dir = 0; since = 9 }
        before = now; kind = k; muted = Feedback.flat;
        const from = fresh || other ? now : value;
        if (v !== from) {
            dir = v > from ? 1 : -1; since = 0;
            if (style === "toss" && !still && actor) drops = L.thrown(drops, t, dir, v);
        }
        value = v;
        if (still) { shown = v; since = 9 }
        up = true;
    }
    function end() { cut.stop(); gone.stop(); up = false; keep = 1; leave = -1; a = 0; since = 9; drops = []; speed = 0; held = 0; bot = false }
    onReadyChanged: { if (!ready) end(); else if (pending) ask() }
    onOnChanged: Qt.callLater(settle)          // once everything has changed
    onFreeChanged: Qt.callLater(settle)
    function settle() {
        if (on && free) { if (!up && ready) ask(); return }       // the dashboard was over it
        pending = false;
        if (!up) return;
        if (still) end(); else if (!free) { cut.restart(); gone.restart() } else if (leave < 0) leave = 0;
    }
    onStillChanged: end()
    Timer { id: patience; interval: 1500; onTriggered: nl.pending = false }
    NumberAnimation { id: cut; target: nl; property: "keep"; to: 0; duration: L.CUT; easing.type: Easing.OutCubic }
    Timer { id: gone; interval: L.CUT + 20; onTriggered: nl.end() }       // a timer: under the dashboard nothing is drawn, so nothing moves
    FrameAnimation {
        running: nl.moving
        onTriggered: {
            const dt = Math.min(0.05, frameTime);
            if (dt <= 0) return;
            nl.t += dt; nl.a += dt; nl.since += dt; if (nl.leave >= 0) { if (nl.leave === 0) nl.waits = true; nl.leave += dt; if (nl.waits && nl.leave > 0.04) { nl.waits = false; if (!nl.restShown) nl.bot = false } }
            const n = L.follow(nl.shown, nl.goal, dt); nl.speed = (n - nl.shown) / dt; nl.shown = n;
            if (L.over(nl.leave)) nl.end();
        }
    }
    // What the levels are before the first change, and after one made on the island itself (the side bar shows that one).
    function look() {
        if (!Feedback.ready) return;
        const s = Feedback.sink, m = Feedback.source;
        if (s && s.audio) know("volume", s.audio.volume);
        if (m && m.audio) know("mic", m.audio.volume);
        know("light", Brightness.value);
    }
    Component.onCompleted: look()
    Connections { target: Feedback; function onReadyChanged() { nl.look() } }
    Connections { target: QsServices.VolumeOrigin; function onSidePulseChanged() { nl.know(O.kindOf(QsServices.VolumeOrigin.sideChannel), QsServices.VolumeOrigin.sideValue) } }

    Loader { active: nl.up; anchors.fill: parent; sourceComponent: LevelRow { host: nl } }
}
