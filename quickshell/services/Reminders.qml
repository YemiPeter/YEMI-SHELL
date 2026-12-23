pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io
import "../modules/pill/Singletons" as PillS
import "reminders.js" as R
import "repeats.js" as RP

/**
 * C3 (owner, 2026-12-23): calendar reminders. Every 20 s, over the shell's own events (the island's
 * Calendar card sets `remind`) and the synced ones from Online Accounts (their own alarms), a reminder
 * that is due sends a notification through the shell's notification server (notify-send). Each fires
 * once: what fired is kept in ~/.local/state/yemi-shell/reminders-fired.json, so a restart does not
 * repeat it. Started from shell.qml, so it runs whether or not the dashboard is open.
 */
Singleton {
    id: root

    readonly property string stateFile: (Quickshell.env("XDG_STATE_HOME") || (Quickshell.env("HOME") + "/.local/state")) + "/yemi-shell/reminders-fired.json"
    property var fired: ({})
    property bool loaded: false
    // The island's own repeating events laid out per date (as on the island), plus the synced ones.
    function allEvents() {
        const w = RP.windowAround(new Date());
        return RP.expand(PillS.Events.events, w.from, w.to).concat(OnlineCalendars.events);
    }

    function check() {
        if (!root.loaded) return;
        const now = Date.now();
        const list = R.due(root.allEvents(), now, root.fired);
        if (!list.length) return;
        const next = R.prune(Object.assign({}, root.fired), now);
        for (const r of list) {
            next[r.key] = r.dueMs;
            Quickshell.execDetached(["notify-send", "-a", "Calendar", "-i", "x-office-calendar", r.title, r.body]);
        }
        root.fired = next;
        firedFile.setText(JSON.stringify(next));
    }

    FileView {
        id: firedFile
        path: root.stateFile
        blockLoading: true
        atomicWrites: true
        onLoaded: {
            try { root.fired = JSON.parse(text()) || {}; } catch (e) { root.fired = {}; }
            root.loaded = true;
        }
        onLoadFailed: error => { root.fired = {}; root.loaded = true; }
    }

    Timer {
        interval: 20000
        running: true
        repeat: true
        triggeredOnStart: true
        onTriggered: root.check()
    }
}
