pragma Singleton
import QtQuick
import Quickshell
// Test fake of singletons/Dyn.qml: the colour tokens the island reads.
Singleton {
    readonly property color surface: "#15130b"
    readonly property color surfaceContainerLow: "#1e1b12"
    readonly property color surfaceContainerHigh: "#2d2a1f"
    readonly property color primary: "#dac76f"
    readonly property color outline: "#9c8f80"
    readonly property color outlineVariant: "#4f4539"
    readonly property color onSurface: Qt.color("#e6e2de")  // a plain literal on an on* name parses as a signal handler
    readonly property color onSurfaceVariant: Qt.color("#cbc6ba")  // a plain literal on an on* name parses as a signal handler
}
