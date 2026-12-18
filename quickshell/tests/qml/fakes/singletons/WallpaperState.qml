pragma Singleton
import QtQuick
import Quickshell
// Test fake of singletons/WallpaperState.qml (only what the Quickintosh layer reads).
Singleton {
    property string current: "/tmp/fake-wallpaper.png"
}
