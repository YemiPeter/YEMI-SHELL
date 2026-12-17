pragma Singleton
import QtQuick
import Quickshell
// Test fake of the shell service of the same name (only what the island adapters read).
Singleton {
    property bool inhibited: false
    function enableInhibitor() { inhibited = true; }
    function disableInhibitor() { inhibited = false; }
}
