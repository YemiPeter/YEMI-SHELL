pragma Singleton
// YEMI-Shell: who changed the volume or brightness (owner, 2026-12-24). The island marks its own touches
// (island(channel) just before it sets a level); rosa's Feedback then asks fromIsland(channel): a change
// from the keys or a device morphs the island into the 16-step strip (D), a change made on the island
// brings out the side pill at the screen's edge (E) through side(). Logic: qi/yemi/notchosd/notchosd.js.
import QtQuick
import Quickshell
import Quickshell.Io
import "../qi/yemi/notchosd/notchosd.js" as O

Singleton {
    id: root
    property double markedAt: 0
    property string markedChannel: ""
    property bool markedQuiet: false

    function island(channel) { root.markedQuiet = false; root.markedAt = Date.now(); root.markedChannel = channel || "sink" }
    // the bar's quick controls (qi/yemi/barquick) show the level themselves: nothing pops up for their changes
    function panel(channel) { root.island(channel); root.markedQuiet = true }
    function fromIsland(channel) { return O.fromIsland(root.markedAt, root.markedChannel, channel || "sink", Date.now()) }

    // the side pill (E)
    property string sideChannel: "sink"
    property real sideValue: 0
    property bool sideMuted: false
    property int sidePulse: 0
    // `qs ipc call volumeOrigin mark sink` (or light): the next change counts as the island's. For checks
    // of the side pill from a script, the way the island's own controls mark their changes.
    IpcHandler {
        target: "volumeOrigin"
        function mark(channel: string): void { root.island(channel) }
    }

    function side(channel, value, muted) {
        if (root.markedQuiet) return;
        root.sideChannel = channel || "sink";
        root.sideValue = value;
        root.sideMuted = !!muted;
        root.sidePulse++;
    }
}
