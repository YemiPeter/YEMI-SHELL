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
    property var snoozed: []
    property var live: []
    // The meeting about to start or just started (an event with a link), for the resting island's
    // heads-up (rosa's island shows it on its left badge with Join; qi-yemi.py rosameeting).
    property double now: Date.now()
    readonly property var meeting: R.nextMeeting(root.allEvents(), root.now)
    readonly property string meetingKey: root.meeting ? root.meeting.key : ""                // notifications waiting for a tap (kept so they are not collected)
    property bool loaded: false
    // The island's own repeating events laid out per date (as on the island), plus the synced ones.
    function allEvents() {
        const w = RP.windowAround(new Date());
        return RP.expand(PillS.Events.events, w.from, w.to).concat(OnlineCalendars.events);
    }

    function save() {
        firedFile.setText(JSON.stringify({ fired: root.fired, snoozed: root.snoozed }));
    }

    function check() {
        root.now = Date.now();
        if (!root.loaded) return;
        const now = root.now;
        const list = R.due(root.allEvents(), now, root.fired);
        const back = R.takeSnoozed(root.snoozed, now);
        if (!list.length && !back.due.length) return;
        const next = R.prune(Object.assign({}, root.fired), now);
        for (const r of list) {
            next[r.key] = r.dueMs;
            root.notify(r);
        }
        for (const r of back.due) root.notify(r);
        root.fired = next;
        root.snoozed = back.rest;
        root.save();
    }

    // One notification with a "Snooze 5 min" button (owner, 2026-12-23). notify-send waits for the
    // notification to close and prints "snooze" when that button was pressed.
    function notify(r) {
        const p = notifier.createObject(root, { reminder: r });
        root.live = root.live.concat([p]);
        p.running = true;
    }
    Component {
        id: notifier
        Process {
            id: proc
            property var reminder
            command: ["notify-send", "-a", "Calendar", "-i", "x-office-calendar", "-A", "snooze=Snooze 5 min",
                      reminder.title, reminder.body]
            stdout: StdioCollector { id: out }
            onExited: {
                if (out.text.trim() === "snooze") {
                    root.snoozed = R.snooze(root.snoozed, proc.reminder, Date.now());
                    root.save();
                }
                root.live = root.live.filter(x => x !== proc);
                proc.destroy();
            }
        }
    }

    FileView {
        id: firedFile
        path: root.stateFile
        blockLoading: true
        atomicWrites: true
        onLoaded: {
            const st = R.readState(text());
            root.fired = st.fired;
            root.snoozed = st.snoozed;
            root.loaded = true;
            Qt.callLater(root.check);   // a reminder due at login fires now, not at the next tick
        }
        onLoadFailed: error => { root.fired = {}; root.loaded = true; Qt.callLater(root.check); }
    }

    Timer {
        interval: 20000
        running: true
        repeat: true
        triggeredOnStart: true
        onTriggered: root.check()
    }
}
