pragma Singleton
// YEMI-Shell bridge (not imported): Quickintosh's CalendarState API on top of
// the shell's own events (modules/pill/Singletons/Events.qml), so the island and
// the pill show the same calendar. Upstream reads khal instead (not used).
// Events for today and the next two days, in their shape:
// { day: "yyyy-MM-dd", title, uid, time, allDay }.
import QtQuick
import Quickshell
import "../../modules/pill/Singletons" as PillS

Singleton {
    id: root

    readonly property bool available: true
    property date queryStart: new Date()
    readonly property var events: {
        PillS.Events.events // re-evaluate when the calendar changes
        const out = []
        for (let i = 0; i < 3; i++) {
            const day = new Date(root.queryStart)
            day.setDate(day.getDate() + i)
            const key = Qt.formatDate(day, "yyyy-MM-dd")
            for (const e of (PillS.Events.forDate(key) || []))
                out.push({ day: key, title: e.text || "", uid: e.id !== undefined ? String(e.id) : key + (e.text || ""),
                           time: e.time && e.endTime ? e.time + "–" + e.endTime : (e.time || ""), allDay: !e.time })
        }
        return out
    }
    function refresh() { root.queryStart = new Date() }

    // Roll over at midnight.
    Timer { interval: 60000; repeat: true; running: true; onTriggered: if (Qt.formatDate(new Date(), "yyyy-MM-dd") !== Qt.formatDate(root.queryStart, "yyyy-MM-dd")) root.refresh() }
}
