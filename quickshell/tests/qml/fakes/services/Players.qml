pragma Singleton
import QtQuick
import Quickshell
// Test fake of the shell service of the same name (only what the island adapters read).
Singleton {
    property var active: null
    function ignored(p) { return p.identity === "skwd-music" || p.identity === "playerctld"; }
}
