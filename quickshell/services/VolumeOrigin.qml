pragma Singleton
// YEMI-Shell: who changed the volume or brightness, and so who shows it (owner, 2026-12-24, 12-29, 12-30). A change from the keys, the bar's
// controls or a device shows on the closed island (qi/yemi/notchlevel). A change made on the island itself shows on the bar at the screen's
// right edge (qi/yemi/notchosd SidePill), and so does every change while the island is held open: it does not turn into something else then.
//   show(channel, value, muted)   a control on the island sets a level: the bar follows the finger, not the screen's or the speaker's answer
//   island(channel)               the same for a control that does not know the level
//   takes(channel, value, muted)  rosa's Feedback asks for every change; true: not for the island
//   islandOpen(name, on)          the island on that screen is held open
// Logic: qi/yemi/notchosd/notchosd.js (route).
import QtQuick
import Quickshell
import Quickshell.Io
import "../qi/yemi/notchosd/notchosd.js" as O

Singleton {
    id: root
    property double markedAt: 0
    property string markedChannel: ""
    property var told: ({})                    // by kind: the last level a control on the island asked for
    property var opens: ({})
    readonly property bool open: Object.keys(opens).length > 0

    function island(channel) { root.markedAt = Date.now(); root.markedChannel = channel || "sink" }
    function show(channel, value, muted) {
        const c = channel || "sink", k = O.kindOf(c);
        root.island(c);
        root.told[k] = { kind: k, value: value, muted: !!muted, at: root.markedAt };
        root.side(c, value, muted);
    }
    function takes(channel, value, muted) {
        const c = channel || "sink", to = O.route(root.told[O.kindOf(c)], { at: root.markedAt, channel: root.markedChannel }, root.open, c, value, muted, Date.now());
        if (to === "side") root.side(c, value, muted);
        return to !== "island";
    }
    function islandOpen(name, on) {
        if (!!root.opens[name] === !!on) return;
        const o = Object.assign({}, root.opens);
        if (on) o[name] = true; else delete o[name];
        root.opens = o;
    }

    // the bar at the edge
    property string sideChannel: "sink"
    property real sideValue: 0
    property bool sideMuted: false
    property int sidePulse: 0
    // `qs ipc call volumeOrigin mark sink` (or light): the next change counts as the island's. For checks
    // of the bar from a script, the way the island's own controls mark their changes.
    IpcHandler {
        target: "volumeOrigin"
        function mark(channel: string): void { root.island(channel) }
    }

    function side(channel, value, muted) {
        root.sideChannel = channel || "sink";
        root.sideValue = value;
        root.sideMuted = !!muted;
        root.sidePulse++;
    }
}
