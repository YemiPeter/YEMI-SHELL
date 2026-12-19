pragma Singleton
import QtQuick
import Quickshell
// Test fake of modules/pill/Singletons/Events.qml (what the qi calendar bridge
// reads): events [{ id, date, endDate, time, endTime, text }], forDate(), add().
Singleton {
    id: root
    property var events: []
    property int nextId: 1
    function forDate(dateStr) { return root.events.filter(e => e.date === dateStr); }
    function add(dateStr, endDate, time, endTime, text) {
        const next = root.events.slice();
        next.push({ id: root.nextId, date: dateStr, endDate: endDate || "", time: time || "", endTime: endTime || "", text: text || "" });
        root.nextId += 1;
        root.events = next;
    }
}
