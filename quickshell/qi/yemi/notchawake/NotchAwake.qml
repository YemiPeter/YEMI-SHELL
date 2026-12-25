// YEMI-Shell: the island's Stay awake page (owner, 2026-12-25), in place of rosa's (page 12), on the shell's one
// keep-awake switch (KeepAwake: the bar's coffee cup is the same switch). Three looks, chosen by
// Flags.islandAwakeLook (a switch later; "ruler" the default):
//   "ruler" A: the countdown and rosa's drag ruler on a big card, quick times and Start / Stop beside it
//   "dial"  B: a dial you turn (one turn is two hours), quick times, - and + by five minutes, Start / Stop
//   "cup"   C: a coffee cup that empties as the time runs out; quick times and a slim ruler; Start / Stop; Today
// While it is on, picking a new time restarts it for that long. Logic in notchawake.js.
import QtQuick
import qs.qi.services
import "../islandstyle.js" as ST
import "../notchhome/notchhome.js" as NH
import "../../../singletons" as QsSingletons
import "notchawake.js" as A

Item {
    id: root
    objectName: "notchAwake"
    property real u: 1
    readonly property var wantSize: A.size(u)
    property string lookOverride: ""   // tests
    readonly property string look: A.look(lookOverride || QsSingletons.Flags.islandAwakeLook)
    readonly property color tint: "#ffa94d"      // the coffee's colour, as on its icon everywhere
    // rosa's page sits 16 px in; this evens the island's margin to 22 all round, like Home
    transform: Translate { y: NH.FRAME_NUDGE }

    // the switch (tests hand in their own state through `fake`)
    property var fake: null
    readonly property bool on: fake ? fake.on : KeepAwake.enabled
    readonly property bool indefinite: on && (fake ? fake.indefinite : KeepAwake.until === 0)
    readonly property double remainingMs: fake ? fake.remainingMs : KeepAwake.remainingMs
    readonly property double totalMs: fake ? fake.totalMs : KeepAwake.total
    readonly property double endsAt: fake ? (fake.on && !fake.indefinite ? Date.now() + fake.remainingMs : 0) : KeepAwake.until
    readonly property double todayMs: fake ? fake.todayMs : KeepAwake.todayMs
    readonly property int todaySessions: fake ? fake.sessions : KeepAwake.todaySessions
    // the time being picked: while on, the time left; while off, the last one chosen
    property int chosen: 45
    readonly property int minutes: on && !indefinite ? A.clamp(Math.ceil(remainingMs / 60000)) : chosen
    readonly property int presetLit: on ? (indefinite ? -1 : Math.round(totalMs / 60000)) : chosen

    // start for m minutes (-1: until turned off); while on, a new time restarts it
    function start(m) { if (m > 0) chosen = A.clamp(m); if (fake) { fake.started = m; return } KeepAwake.start(m > 0 ? A.clamp(m) : -1) }
    function stop() { if (fake) { fake.stopped = true; return } KeepAwake.stop() }
    function pick(m) { chosen = A.clamp(m); if (on && !indefinite) start(chosen) }

    AwakeRulerLook { anchors.fill: parent; visible: root.look === "ruler"; page: root }
    AwakeDialLook { anchors.fill: parent; visible: root.look === "dial"; page: root }
    AwakeCupLook { anchors.fill: parent; visible: root.look === "cup"; page: root }
}
