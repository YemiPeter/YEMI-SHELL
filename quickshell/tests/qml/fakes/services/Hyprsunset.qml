pragma Singleton
import QtQuick
import Quickshell
// Test fake of the shell service of the same name. Models the real service's
// behaviour, not the adapter's assumptions.
Singleton {
    // Real: `enabled` comes from pgrep; `requested` only acts when it changes;
    // setEnabled(on) always starts or stops hyprsunset.
    property bool enabled: false
    property bool requested: false
    property string lastAction: ""
    onRequestedChanged: { lastAction = requested ? "start" : "kill"; enabled = requested; }
    function setEnabled(on) { lastAction = on ? "start" : "kill"; requested = on; enabled = on; }
}
