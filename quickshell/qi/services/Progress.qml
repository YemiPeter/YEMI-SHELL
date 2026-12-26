pragma Singleton
// YEMI-Shell (not from Quickintosh): what is in progress, for the resting island (Flags.islandRestProgress): a browser
// download, a file copy or a system update (scripts/progress-watch.py, which only looks), or an app that sends its own
// progress to the shelf (a "download" or "task" activity with a number). `shown` waits a moment, so a quick copy never
// flashes by. preview(percent) pretends for 20 seconds: -1 = the percentage is not known, below that ends it.
import QtQuick
import Quickshell
import Quickshell.Io
import "../../singletons" as QsSingletons
import "../yemi/notchrest/notchrest.js" as R
Singleton {
    id: root
    readonly property bool enabled: QsSingletons.Flags.islandRestProgress !== "off"
    property var jobs: []
    property int pretend: -2
    readonly property var raw: pretend > -2 ? R.progressPretend(pretend) : enabled ? R.progressPick(jobs, ShelfState.primaryActivity) : null
    property var job: R.progressPretend(-1)      // the last one, kept while the face fades out
    property bool shown: false
    onRawChanged: {
        if (raw) { hideSoon.stop(); job = raw; if (!shown && !showSoon.running) showSoon.start(); }
        else { showSoon.stop(); if (shown && !hideSoon.running) hideSoon.start(); }
    }
    Timer { id: showSoon; interval: root.pretend > -2 ? 50 : 1200; onTriggered: root.shown = !!root.raw }
    Timer { id: hideSoon; interval: 800; onTriggered: root.shown = !!root.raw }
    // an app's own activity this face shows, so rosa's small sign for it stays away
    function takes(a) { return root.enabled && R.progressOf(a) !== null; }

    function preview(percent) { pretend = Math.max(-2, Math.min(100, percent)); if (pretend > -2) previewEnd.restart(); return pretend; }
    Timer { id: previewEnd; interval: 20000; onTriggered: root.pretend = -2 }

    Process { id: watch; running: root.enabled; command: ["python3", Quickshell.shellPath("scripts/progress-watch.py")]
        stdout: SplitParser { onRead: line => { try { root.jobs = JSON.parse(line); } catch (e) {} } }
        onExited: { root.jobs = []; if (root.enabled) again.restart(); } }
    Timer { id: again; interval: 10000; onTriggered: if (root.enabled) watch.running = true }
}
