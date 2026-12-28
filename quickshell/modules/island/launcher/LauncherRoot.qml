import QtQuick
import Quickshell
import "services"

// One launcher window per monitor; only the one LauncherState opens on shows. The island style has the wallpaper picker in it too.
Item {
    id: root
    property bool walls: true
    property real motion: 1                   // 0: nothing moves
    Variants {
        model: Quickshell.screens
        delegate: LauncherWindow { walls: root.walls; motion: root.motion }
    }

    // The app icons, drawn one at a time a while after the start and kept (about 8 MB), so the launcher opens without a hitch.
    property int prepared: 0
    Timer { interval: 8000; running: true; onTriggered: prepare.start() }
    Timer { id: prepare; interval: 60; repeat: true; onTriggered: { if (root.prepared < Apps.all.length) root.prepared++; else stop() } }
    Repeater {
        model: root.prepared
        Image {
            required property int index
            readonly property string from: Icons.url(Apps.all[index] ? Apps.all[index].icon : "")
            visible: false
            sourceSize: Qt.size(Icons.drawn, Icons.drawn); fillMode: Image.PreserveAspectFit
            asynchronous: Icons.background(from); source: from
        }
    }
}
