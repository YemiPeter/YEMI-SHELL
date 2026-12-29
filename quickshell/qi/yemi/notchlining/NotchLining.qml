// YEMI-Shell: when the light runs round the closed island (lining.js; the light itself is rosa's IslandRim). `ask(kind)`: the island has
// something to say; when it is over and `rest` (the closed island is back, standing still) the light runs once. One lap for several messages.
import QtQuick
import "lining.js" as L

QtObject {
    id: nl
    property bool rest: false
    property bool still: false                // reduce motion, Game mode, or switched off
    property bool due: false
    property bool on: false
    property int laps: 0                      // for the tests

    function ask(kind) { if (!still && L.earns(kind)) due = true; turn() }
    function turn() {
        if (still) due = false;
        if (still || !rest) { settle.stop(); lap.stop(); on = false }
        else if (due) settle.restart();
    }
    onRestChanged: turn()
    onStillChanged: turn()
    readonly property Timer settle: Timer { interval: L.SETTLE; onTriggered: { nl.due = false; nl.on = true; nl.laps++; nl.lap.restart() } }
    readonly property Timer lap: Timer { interval: L.LAP; onTriggered: nl.on = false }
}
