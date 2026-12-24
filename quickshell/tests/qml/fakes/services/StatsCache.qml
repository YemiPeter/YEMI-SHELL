pragma Singleton
// Test fake of services/StatsCache.qml: the same cache, kept in memory (no file), and self-contained
// (other suites copy these fakes without the qi/ tree, so no import of the card's notchstats.js).
import QtQuick
import Quickshell

Singleton {
    id: root
    property var now: null
    property var live: []
    function take(line) {
        let d;
        try { d = typeof line === "string" ? JSON.parse(line) : line } catch (e) { return false }
        if (!d) return false;
        root.now = d;
        const memPct = d.mem && d.mem.total ? 100 * d.mem.apps / d.mem.total : 0;
        const next = root.live.concat([{ t: d.t || Date.now() / 1000, cpu: d.cpu ? d.cpu.pct : 0, mem: memPct,
                                         down: d.net ? d.net.down : 0, up: d.net ? d.net.up : 0 }]);
        root.live = next.length > 40 ? next.slice(next.length - 40) : next;
        return true;
    }
    function save() {}
}
