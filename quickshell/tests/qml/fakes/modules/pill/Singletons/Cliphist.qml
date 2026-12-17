pragma Singleton
import QtQuick
import Quickshell
// Test fake of the shell service of the same name (only what the island adapters read).
Singleton {
    property var entries: []
    property var copied: null
    property int wiped: 0
    function refresh() {}
    function copy(e) { copied = e; }
    function remove(e) { entries = entries.filter(function(x) { return x.id !== e.id; }); }
    function wipe() { wiped++; entries = []; }
}
