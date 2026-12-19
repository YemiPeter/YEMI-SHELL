pragma Singleton
import QtQuick
import Quickshell
// Test fake of modules/pill/Singletons/Notifs.qml: only the `received` signal
// the qi notch bridge listens to.
Singleton {
    signal received(var notification)
}
