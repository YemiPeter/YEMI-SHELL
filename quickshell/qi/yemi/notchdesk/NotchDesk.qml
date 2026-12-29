// YEMI-Shell: the bot changes the workspace on the closed island (desk.js). The outline stands still. It waits for nothing: when something else
// has the island (a message, the dashboard) a change is not shown, and one that comes meanwhile takes the island at once.
//   ask()   the workspace changed; free: the island is closed and without a message; ready: it is on the screen
//   actor   there is a bot (Mac style, Settings, Bot). Without it only the number comes, in the middle
//   rest    the closed island's own bot (../notchbot ClosedBot): this one starts as it stands and leaves as it stands
import QtQuick
import "../../../singletons" as QsSingletons
import "../notchbot/bot.js" as B
import "desk.js" as D

Item {
    id: nd
    property bool free: true
    property bool ready: true
    property bool still: false                 // reduce motion
    property bool actor: true
    property real notch: 1
    property real h: 36
    property string want: "random"
    property Item rest: null
    property bool restShown: false

    property var run: null
    property var pending: null                 // asked for while the island was hidden: it comes out first
    property real a: 0
    property real since: 0
    property real keep: 1                      // to 0 when something else takes the island
    property bool bot: false                   // the resting bot is this one: no fading
    readonly property bool up: run !== null
    readonly property bool wanted: up || pending !== null
    readonly property bool leaving: up && since > D.STAY
    readonly property bool hides: up && bot && keep === 1            // the closed island under it
    readonly property bool covers: up && !bot && keep === 1 && !leaving
    readonly property string way: up ? run.way : "plain"
    opacity: keep * (bot ? 1 : D.cl((a + D.LEAD) / 0.15) * (1 - D.cl((since - D.STAY) / D.GONE)))

    function ask(from, to, dir) {
        if (!free && !up) return;
        if (!ready) { pending = { from: pending ? pending.from : from, to: to, dir: dir }; patience.restart(); return }
        begin(from, to, dir);
    }
    function begin(from, to, dir) {
        pending = null; patience.stop();
        if (keep < 1) end();
        if (!up) bot = actor && restShown && !!rest && rest.opacity > 0.5;
        const r = D.change(up ? Object.assign({}, run, { a: a, since: since }) : null, from, to, dir, actor && !still ? D.choose(want, Date.now(), Math.random()) : "plain", bot);
        run = r; a = still ? 1 : r.a; since = still ? 0.2 : r.since;
        if (still) stand.restart();
    }
    function end() { cut.stop(); gone.stop(); stand.stop(); run = null; keep = 1; a = 0; since = 0; bot = false }
    onReadyChanged: { if (!ready) end(); else if (pending && free) { const p = pending; begin(p.from, p.to, p.dir) } }
    onFreeChanged: Qt.callLater(settle)        // once everything has changed
    function settle() { if (!free) { pending = null; if (up) { cut.restart(); gone.restart() } } }
    onStillChanged: end()
    onRestShownChanged: if (!restShown) bot = false
    Timer { id: patience; interval: 1500; onTriggered: nd.pending = null }
    Timer { id: stand; interval: (D.STAY + D.GONE) * 1000; onTriggered: nd.end() }
    NumberAnimation { id: cut; target: nd; property: "keep"; to: 0; duration: nd.still ? 0 : 180; easing.type: Easing.OutCubic }
    Timer { id: gone; interval: nd.still ? 0 : 200; onTriggered: nd.end() }       // a timer: under the dashboard nothing is drawn, so nothing moves
    FrameAnimation {
        running: nd.up && !nd.still
        onTriggered: { const dt = Math.min(0.05, frameTime); nd.a += dt; nd.since += dt; if (D.over(nd.since)) nd.end() }
    }
    Loader { active: nd.up; anchors.fill: parent; sourceComponent: DeskTrick { host: nd } }
}
