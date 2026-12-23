pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

/**
 * Events from the calendars in GNOME Online Accounts (owner, 2026-12-23): Google, Microsoft, iCloud
 * (CalDAV), Nextcloud... signed in by the owner in the Online Accounts window and kept in sync by
 * Evolution Data Server. scripts/calendar-sync.py reads that store (read only, about a second) every
 * 5 minutes and whenever the island dashboard opens (refresh()). `events` has the same shape as the
 * shell's own events (modules/pill/Singletons/Events.qml) plus `colour` and `calendar`.
 */
Singleton {
    id: root

    property var events: []
    property var calendars: []
    property bool ok: false
    property string error: ""
    readonly property string script: Quickshell.shellDir + "/scripts/calendar-sync.py"

    // Calendars the island may add to, edit and delete in (C2/C4): signed-in ones that take writes, and
    // the local "Personal" one. Each is { name, colour, backend, uid, writable }.
    readonly property var writableCalendars: root.calendars.filter(c => c.writable === true)

    // One change at a time through scripts/calendar-write.py: { action: "add"|"edit"|"delete", calendar,
    // uid, title, date, allDay, time, endTime, remind }. Re-reads the calendars afterwards.
    property bool writing: false
    property string lastError: ""
    signal written(bool ok, string error)
    function write(change) {
        if (writer.running) return false;
        root.writing = true;
        root.lastError = "";
        writer.command = ["python3", "-I", Quickshell.shellDir + "/scripts/calendar-write.py", JSON.stringify(change)];
        writer.running = true;
        return true;
    }
    Process {
        id: writer
        stdout: StdioCollector {
            onStreamFinished: {
                let j = { ok: false, error: "no answer" };
                try { j = JSON.parse(text); } catch (e) {}
                root.writing = false;
                root.lastError = j.ok ? "" : (j.error || "failed");
                root.written(!!j.ok, root.lastError);
                root.refresh();
            }
        }
    }

    function refresh() {
        if (!reader.running) reader.running = true;
        else root.refreshAgain = true;
    }
    // A refresh asked for while one runs (after a write) runs again when it ends.
    property bool refreshAgain: false

    function apply(text) {
        let j;
        try { j = JSON.parse(text); } catch (e) { root.ok = false; root.error = "unreadable"; return; }
        root.ok = !!j.ok;
        root.error = j.error || "";
        root.calendars = j.calendars || [];
        root.events = j.events || [];
    }

    Process {
        id: reader
        command: ["python3", "-I", root.script]
        stdout: StdioCollector { onStreamFinished: { root.apply(text); if (root.refreshAgain) { root.refreshAgain = false; Qt.callLater(root.refresh); } } }
    }

    Timer {
        interval: 300000
        running: true
        repeat: true
        triggeredOnStart: true
        onTriggered: root.refresh()
    }

    // The Online Accounts window, where the owner signs in to Google, Microsoft, iCloud (CalDAV)...
    // gnome-control-center refuses to start outside GNOME unless it is told it is in GNOME.
    function openAccounts() {
        Quickshell.execDetached(["env", "XDG_CURRENT_DESKTOP=GNOME", "gnome-control-center", "online-accounts"]);
    }
}
