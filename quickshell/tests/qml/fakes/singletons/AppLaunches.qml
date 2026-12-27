pragma Singleton
// YEMI-Shell: "this app was just started from the shell" (dock, launcher). The island listens (qi/yemi/RosaBridge.qml) and
// shows the app's icon until its window opens: the "Apps opening" pop-up.
import QtQuick
import Quickshell

Singleton {
    signal launched(var entry)
    function tell(entry) { if (entry) launched(entry) }
}
