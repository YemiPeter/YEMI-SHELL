pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io

// Installed apps and how often each was launched from the island launcher.
// From pibble services/Apps.qml (GPL-3.0); search and sorting live in
// ../lib/match.js. Counts: $XDG_STATE_HOME/quickshell/island-launch-counts.json.
Singleton {
    id: root

    readonly property var all: {
        const list = Array.from(DesktopEntries.applications.values).filter(e => !e.noDisplay);
        list.sort((a, b) => a.name.localeCompare(b.name));
        return list;
    }

    property var counts: ({})

    function launchCount(entry) {
        return (root.counts && entry && root.counts[entry.id]) || 0;
    }

    function recordLaunch(entry) {
        if (!entry)
            return;
        const next = Object.assign({}, root.counts);
        next[entry.id] = (next[entry.id] || 0) + 1;
        root.counts = next;
        store.setText(JSON.stringify(next));
    }

    property FileView store: FileView {
        path: (Quickshell.env("XDG_STATE_HOME") || (Quickshell.env("HOME") + "/.local/state")) + "/quickshell/island-launch-counts.json"
        printErrors: false
        onLoaded: {
            try { root.counts = JSON.parse(text()) || {}; } catch (e) { root.counts = {}; }
        }
    }
}
