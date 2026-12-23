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

    function refresh() {
        if (!reader.running) reader.running = true;
    }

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
        stdout: StdioCollector { onStreamFinished: root.apply(text) }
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
