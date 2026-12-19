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
    property int temperature: 4500
    readonly property int minTemperature: 2500
    readonly property int maxTemperature: 6000
    function setTemperature(v) { temperature = Math.max(minTemperature, Math.min(maxTemperature, Math.round(v))); lastAction = "temperature"; }
    onRequestedChanged: { lastAction = requested ? "start" : "kill"; enabled = requested; }
    function setEnabled(on) { lastAction = on ? "start" : "kill"; requested = on; enabled = on; }
}
