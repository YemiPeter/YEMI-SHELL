pragma Singleton
import QtQuick
import Quickshell
// Test fake of the shell service of the same name (only what the island adapters read).
Singleton {
    property bool present: false
    property real pct: 0
    property bool charging: false
    property string stateLabel: ""
}
