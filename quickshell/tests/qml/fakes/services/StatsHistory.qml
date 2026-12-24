pragma Singleton
import QtQuick
import Quickshell
// Test fake of services/StatsHistory.qml: a history the test sets, no recorder.
Singleton {
    property var points: []
    property var today: ({ rx: 0, tx: 0 })
}
