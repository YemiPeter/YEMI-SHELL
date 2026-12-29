// YEMI-Shell: the window of something that opens under the bar's right side (docs/BAR.md): the controls panel, the board. It pops open
// from its button's side; a press outside closes it. It takes the keyboard only while something is typed (`needsKeyboard`). Built
// once, soon after the start, so the first press is as quick as the next. `body` is told `opened` (also while it fades) and
// `moving`, and begin() when it opens; `free`: how much room there is below the bar.
import qs.qi.startup as Startup
import QtQuick
import Quickshell
import Quickshell.Wayland
import qs.qi.services
import "../../../services" as QsServices
import "../bar/bar.js" as B
import "motion.js" as M

Scope {
    id: root
    property bool opened: false
    property string space: ""                 // the layer's name
    property real pivot: 0.86                 // where it grows from, along its width
    property Component body
    property bool warm: false
    Timer { interval: 1500; running: true; onTriggered: root.warm = true }
    LazyLoader {
        active: root.warm || root.opened
        PanelWindow {
            id: win
            readonly property bool opened: root.opened
            readonly property bool moving: ShellMotion.motionScale > 0
            property real shown: 0            // 0 closed, 1 open
            screen: Quickshell.screens.find(s => s.name === QsServices.BarControls.screen) ?? Quickshell.screens[0]
            visible: opened || shown > 0
            Binding on visible { when: Startup.Gate.pending; value: false }
            anchors { top: true; left: true; right: true }
            implicitHeight: screen ? screen.height : 1080
            color: "transparent"
            exclusiveZone: -1
            WlrLayershell.layer: WlrLayer.Overlay
            WlrLayershell.namespace: root.space
            WlrLayershell.keyboardFocus: opened && panel.item && panel.item.needsKeyboard ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None
            mask: Region { x: 0; y: B.ZONE; width: win.width; height: win.opened ? Math.max(0, win.height - B.ZONE) : 0 }
            onOpenedChanged: turn()
            Component.onCompleted: turn()
            function turn() {
                pop.stop(); fade.stop();
                if (opened) panel.item.begin();
                if (!moving) shown = opened ? 1 : 0;
                else if (opened) pop.start();
                else fade.start();
            }
            NumberAnimation { id: pop; target: win; property: "shown"; from: 0; to: 1; duration: 420; easing.type: Easing.BezierSpline; easing.bezierCurve: M.POP }
            NumberAnimation { id: fade; target: win; property: "shown"; to: 0; duration: 160; easing.type: Easing.InQuad }
            MouseArea { anchors.fill: parent; acceptedButtons: Qt.AllButtons; onPressed: QsServices.BarControls.close() }
            Loader {
                id: panel
                sourceComponent: root.body
                x: win.width - width - B.SIDE; y: B.ZONE + 10
                opacity: Math.max(0, Math.min(1, win.shown))
                transform: Scale { origin.x: panel.width * root.pivot; origin.y: 0; xScale: 0.55 + 0.45 * win.shown; yScale: 0.3 + 0.7 * win.shown }
                Binding { target: panel.item; property: "opened"; value: win.opened || win.shown > 0 }
                Binding { target: panel.item; property: "moving"; value: win.moving }
                Binding { target: panel.item; property: "free"; value: win.height - panel.y - B.SIDE }
            }
        }
    }
}
