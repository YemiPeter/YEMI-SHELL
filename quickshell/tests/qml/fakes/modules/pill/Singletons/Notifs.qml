pragma Singleton
import QtQuick
import Quickshell
// Test fake of modules/pill/Singletons/Notifs.qml (only what the island reads).
Singleton {
    property var popups: []
    property var tracked: []
    property var arrivalMs: ({})
    property int cleared: 0
    readonly property int count: tracked.length
    function removePopup(n) { popups = popups.filter(function(p) { return p !== n; }); }
    function clearAll() { cleared++; popups = []; tracked = []; }
}
