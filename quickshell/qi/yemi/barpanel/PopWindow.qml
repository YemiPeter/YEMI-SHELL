// YEMI-Shell: the window of something that opens under the bar's right side (docs/BAR.md): the controls panel, the board. Its button
// pulls it out as a drawer (Drawer.qml); a press outside closes it. It takes the keyboard only while something is typed
// (`needsKeyboard`). Built once, soon after the start, so the first press is as quick as the next. `body` is told `opened` (also while
// it closes) and `moving`, and begin() when it opens; `free`: how much room there is below the bar.
import qs.qi.startup as Startup
import QtQuick
import Quickshell
import Quickshell.Wayland
import qs.qi.services
import "../../../services" as QsServices
import "../bar/bar.js" as B
import "drawer.js" as D

Scope {
    id: root
    property string space: ""                 // the layer's name
    property string what: ""                  // whose drawer it is: "controls" or "board"
    readonly property bool opened: QsServices.BarControls.opened && QsServices.BarControls.what === what
    property Component body
    property bool warm: false
    Timer { interval: 1500; running: true; onTriggered: root.warm = true }
    LazyLoader {
        active: root.warm || root.opened
        PanelWindow {
            id: win
            readonly property bool opened: root.opened
            readonly property bool moving: ShellMotion.motionScale > 0
            screen: Quickshell.screens.find(s => s.name === QsServices.BarControls.screen) ?? Quickshell.screens[0]
            visible: opened || drawer.out
            Binding on visible { when: Startup.Gate.pending; value: false }
            anchors { top: true; left: true; right: true }
            implicitHeight: screen ? screen.height : 1080
            color: "transparent"
            exclusiveZone: -1
            WlrLayershell.layer: WlrLayer.Overlay
            WlrLayershell.namespace: root.space
            WlrLayershell.keyboardFocus: opened && drawer.item && drawer.item.needsKeyboard ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None
            mask: Region { x: 0; y: B.ZONE; width: win.width; height: win.opened ? Math.max(0, win.height - B.ZONE) : 0 }
            // Where the button is. It keeps the last place while it closes, also when the button goes away.
            readonly property var spot: QsServices.BarControls.places[screen ? screen.name : ""] ?? null
            property var place: ({ x0: 0, x1: 0, edge: 0 })
            onSpotChanged: if (opened) settle()
            onWidthChanged: if (opened) settle()
            function settle() {
                const at = spot && spot[root.what], edge = spot ? spot.edge : width - B.SIDE;
                if (at) place = { x0: at[0], x1: at[1], edge: edge };
                else if (!drawer.out) place = { x0: 0, x1: 0, edge: edge };
            }
            onOpenedChanged: { if (opened) settle(); drawer.opened = opened }
            Component.onCompleted: { if (opened) settle(); drawer.opened = opened }
            MouseArea { anchors.fill: parent; acceptedButtons: Qt.AllButtons; onPressed: QsServices.BarControls.close() }
            Drawer {
                id: drawer
                anchors.fill: parent
                body: root.body; place: win.place; moving: win.moving; swap: QsServices.BarControls.swapped
                onOutChanged: QsServices.BarControls.pulled(root.what, out)
                onWarmChanged: QsServices.BarControls.warmed(root.what, warm)
                Binding { target: drawer.item; property: "free"; value: win.height - D.NECK - B.SIDE }
            }
        }
    }
}
