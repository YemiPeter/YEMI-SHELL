pragma Singleton
import QtQuick
import Quickshell
// Test fake of the shell service of the same name (what the island and NotchHome use).
Singleton {
    id: root
    property var events: []
    property int nextId: 100
    function forDate(d) { return events.filter(function(e) { return e.date === d; }); }
    function add(dateStr, endDate, time, endTime, text, remind, repeat) {
        const next = root.events.slice();
        next.push({ id: root.nextId, date: dateStr, endDate: endDate || "", time: time || "", endTime: endTime || "",
                    text: text || "", remind: typeof remind === "number" ? remind : -1, repeat: repeat || "" });
        root.nextId += 1;
        root.events = next;
    }
    function update(id, fields) {
        root.events = root.events.map(function (e) { return e.id === id ? Object.assign({}, e, fields, { id: id }) : e; });
    }
    function remove(id) { root.events = root.events.filter(function (e) { return e.id !== id; }); }
}
