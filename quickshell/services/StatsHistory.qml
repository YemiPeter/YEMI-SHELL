pragma Singleton
// YEMI-Shell: history for the island's Stats card (owner, 2026-12-24). Once a minute,
// scripts/stats-probe.py records CPU, memory and network into
// ~/.local/state/yemi-shell/stats-history.json (24 hours kept), so the card can show the last hour,
// the last day and today's network total. One short Python run a minute; nothing else polls.
import QtQuick
import Quickshell
import Quickshell.Io

Singleton {
    id: root
    readonly property string file: Quickshell.env("HOME") + "/.local/state/yemi-shell/stats-history.json"
    property var points: []
    property var today: ({ rx: 0, tx: 0 })

    function load(text) {
        try {
            const d = JSON.parse(text);
            root.points = d.points || [];
            root.today = d.today || { rx: 0, tx: 0 };
        } catch (e) { /* missing or half written: keep the last good copy */ }
    }

    FileView {
        id: view
        path: root.file
        printErrors: false
        onLoaded: root.load(text())
    }

    Process {
        id: recorder
        command: ["python3", "-I", Quickshell.shellDir + "/scripts/stats-probe.py", "record"]
        onExited: view.reload()
    }

    Timer {
        interval: 60000; repeat: true; running: true; triggeredOnStart: true
        onTriggered: if (!recorder.running) recorder.running = true
    }
}
