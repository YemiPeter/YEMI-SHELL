pragma Singleton
// YEMI-Shell: the Stats card's cache (owner, 2026-12-24: "it won't have to reload every single time
// afresh"). Holds the probe's last full reading and the last minute of samples while the card is closed,
// and saves them to ~/.cache/yemi-shell/stats-last.json (every 5 s while reading, and when the card
// closes), so the card opens straight onto the last numbers, after a restart too, while a fresh reading
// comes in. Readings come from scripts/stats-probe.py through take().
import QtQuick
import Quickshell
import Quickshell.Io
import "../qi/yemi/notchstats/notchstats.js" as S

Singleton {
    id: root
    property var now: null      // the last full reading (the probe's JSON line)
    property var live: []       // the last minute: {t, cpu, mem, down, up}
    property double savedAt: 0

    function take(line) {
        let d;
        try { d = typeof line === "string" ? JSON.parse(line) : line } catch (e) { return false }
        if (!d) return false;
        root.now = d;
        const memPct = d.mem && d.mem.total ? 100 * d.mem.apps / d.mem.total : 0;
        root.live = S.pushLive(root.live, { t: d.t || Date.now() / 1000, cpu: d.cpu ? d.cpu.pct : 0, mem: memPct,
                                            down: d.net ? d.net.down : 0, up: d.net ? d.net.up : 0 });
        if (Date.now() - root.savedAt > 5000) root.save();
        return true;
    }

    function save() {
        if (!root.now) return;
        root.savedAt = Date.now();
        file.setText(JSON.stringify({ now: root.now, live: root.live }));
    }

    FileView {
        id: file
        path: Quickshell.env("HOME") + "/.cache/yemi-shell/stats-last.json"
        atomicWrites: true
        printErrors: false
        onLoaded: {
            if (root.now) return;   // a fresh reading came first
            try {
                const d = JSON.parse(text());
                root.now = d.now || null;
                root.live = d.live || [];
            } catch (e) { /* missing or half written: start empty */ }
        }
    }
}
