pragma Singleton
import QtQuick
import Quickshell
// Test fake of the shell service of the same name (only what the island adapters read).
Singleton {
    property var events: []
    function forDate(d) { return events.filter(function(e) { return e.date === d; }); }
}
