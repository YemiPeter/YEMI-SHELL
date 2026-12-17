pragma Singleton
import QtQuick
import Quickshell
// Test fake of modules/pill/Singletons/Walls.qml: entries { path, name, mtime, thumb }; apply(path).
Singleton {
    property var entries: []
    property string applied: ""
    property string current: ""
    function apply(p) { applied = p; }
    function refresh() {}
}
