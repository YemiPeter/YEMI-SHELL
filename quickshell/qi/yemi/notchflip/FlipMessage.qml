// YEMI-Shell: a message on the closed island (flip.js): the outline grows, what is inside flips from the bot to the message, and back when it
// is over. One of the four flips is picked at random; only that one is made, when the message comes, and it is thrown away afterwards.
//   kind    "power" or "low" while the message has the island, "" when it no longer has it
//   busy    something else needs the island: this goes away at once
//   rest    the closed island's own bot (../notchbot ClosedBot): where it starts from and what it comes back to
//   grow    0..1: how far the window has to open from its closed size to the middle one
import QtQuick
import "../../../services" as QsServices
import "../../../singletons" as QsSingletons
import "../notchpower/notchpower.js" as P
import "flip.js" as F

Item {
    id: flip
    property string kind: ""
    property bool ready: true                 // the island is on the screen
    property bool busy: false
    property bool notch: true
    property real h: 36
    property bool still: false                // reduce motion: it is there, and gone, at once
    property Item rest: null
    property bool restShown: false
    property color stage: QsSingletons.Look.stage

    property real t: -1                       // seconds since it came; below 0: nothing is here
    property string way: ""
    property bool bot: false                  // the island had the bot on it, and will have it again
    property real keep: 1                     // to 0 when something else takes the island
    property string shown: "low"
    property bool again: false                // another one came while this one left
    readonly property bool up: t >= 0
    readonly property bool leaving: up && kind === ""
    readonly property real o: up ? F.open(t) : 0
    readonly property real grow: o * keep
    readonly property real a: F.turn(t)
    readonly property real half: Math.sin(a * Math.PI / 90)          // most half way
    property var demo: null                   // a pretend battery, for the previews: { kind, pct, plugged, full }
    readonly property var say: demo ? P.message(demo.kind, { pct: demo.pct, step: demo.pct, plugged: demo.plugged, full: demo.full, toFull: 3240, toEmpty: demo.pct * 180 }) : QsServices.PowerAlerts.message(shown)
    readonly property real level: F.mix(shown === "low" && !say.bolt ? Math.min(1, say.level + 0.12) : say.bolt ? Math.min(0.05, say.level) : say.level, say.level, pour)
    property real pour: 1
    readonly property string mood: F.mood(t, rest ? rest.mood : "calm", say.mood)
    readonly property real moodT: mood === (rest ? rest.mood : "") && (t < 0.05 || t > F.BACK) && rest ? rest.t : still ? -1 : 0.2
    // the closed island under it: its bot is this one's now, and what else is on it waits until the message has gone
    readonly property bool hides: up && bot && keep === 1
    readonly property bool covers: up && keep === 1 && (still || t > 0.3 && t < F.BACK + 0.3)
    opacity: keep

    onKindChanged: if (kind !== "") { shown = kind; if (up) { if (leaving || t >= F.SHUT) again = true } else begin() } else if (still) end()
    onReadyChanged: if (ready) { if (!up && kind !== "") begin() } else end()
    onBusyChanged: Qt.callLater(settle)       // once everything has changed: for a moment the island still has the message that just left it
    function settle() { if (busy && up) { cut.restart(); gone.restart() } else if (!busy && !up && kind !== "") begin() }
    onStillChanged: if (still && up) { if (kind === "") end(); else { pour = 1; t = F.HOLD } }
    onSayChanged: if (up && say.tone !== tone) { tone = say.tone; fill.wait = 0; fill.restart() }
    property string tone: ""

    function begin() {
        if (!ready || busy) return;
        shown = kind || shown; again = false; keep = 1; tone = say.tone; bot = !!rest && rest.opacity > 0.5; way = F.choose(Date.now(), Math.random());
        if (still) { pour = 1; t = F.HOLD } else { pour = 0; fill.wait = 850; fill.restart(); t = 0 }
    }
    function end() { cut.stop(); gone.stop(); fill.stop(); t = -1; keep = 1; pour = 1; way = ""; if (kind !== "" && ready && !busy) begin(); else again = false }

    SequentialAnimation { id: fill
        property int wait: 0
        PropertyAction { target: flip; property: "pour"; value: flip.still ? 1 : 0 }
        PauseAnimation { duration: fill.wait }
        NumberAnimation { target: flip; property: "pour"; to: 1; duration: flip.still ? 0 : 1000; easing.type: Easing.OutCubic } }
    NumberAnimation { id: cut; target: flip; property: "keep"; to: 0; duration: flip.still ? 0 : 180; easing.type: Easing.OutCubic }
    Timer { id: gone; interval: flip.still ? 0 : 200; onTriggered: flip.end() }       // a timer: under the dashboard nothing is drawn, so nothing moves
    FrameAnimation {
        running: F.moves(flip.t, flip.leaving || flip.t >= F.SHUT) && !flip.still
        onTriggered: {
            const was = flip.t, now = F.step(was, Math.min(0.05, frameTime), flip.leaving || was >= F.SHUT);
            if (was < F.BACK && now >= F.BACK) flip.bot = flip.restShown;
            if (now < F.END) return void (flip.t = now);
            const more = flip.again && flip.kind === ""; flip.end(); if (more) { flip.begin() }
        }
    }
    Loader {
        active: flip.up
        sourceComponent: flip.way === "card" ? card : flip.way === "clock" ? clock : flip.way === "drum" ? drum : roll
    }
    Component { id: roll; FlipRoll { host: flip } }
    Component { id: card; FlipCard { host: flip } }
    Component { id: clock; FlipClock { host: flip } }
    Component { id: drum; FlipDrum { host: flip } }
}
