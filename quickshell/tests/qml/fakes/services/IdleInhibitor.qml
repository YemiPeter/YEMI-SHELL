pragma Singleton
import QtQuick
import Quickshell
// Test fake of the shell service of the same name. Models the real service's
// behaviour, not the adapter's assumptions.
Singleton {
    // Real: `inhibited` is the input; onInhibitedChanged runs enable/disable,
    // and enableInhibitor()/disableInhibitor() never change `inhibited`.
    property bool inhibited: false
    property int processes: 0
    onInhibitedChanged: inhibited ? enableInhibitor() : disableInhibitor()
    function enableInhibitor() { processes++; }
    function disableInhibitor() { processes = 0; }
}
