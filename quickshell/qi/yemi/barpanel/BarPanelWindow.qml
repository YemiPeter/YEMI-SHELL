// YEMI-Shell: the window of the bar's controls panel (docs/BAR.md): under the button, on the screen whose button was pressed
// (services/BarControls.qml). It pops open from the button's side; a press outside closes it. It takes the keyboard only while
// a Wi-Fi password is typed. Built once, soon after the start, so the first press is as quick as the next.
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
    property var model
    property bool warm: false
    Timer { interval: 1500; running: true; onTriggered: root.warm = true }
    LazyLoader {
        active: root.warm || QsServices.BarControls.opened
        PanelWindow {
            id: win
            readonly property bool opened: QsServices.BarControls.opened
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
            WlrLayershell.namespace: "yemi-bar-controls"
            WlrLayershell.keyboardFocus: opened && panel.needsKeyboard ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None
            mask: Region { x: 0; y: B.ZONE; width: win.width; height: win.opened ? Math.max(0, win.height - B.ZONE) : 0 }
            onOpenedChanged: turn()
            Component.onCompleted: turn()
            function turn() {
                pop.stop(); fade.stop();
                if (!moving) { shown = opened ? 1 : 0; if (opened) panel.start(QsServices.BarControls.card); return }
                if (opened) { panel.start(QsServices.BarControls.card); pop.start() } else fade.start();
            }
            NumberAnimation { id: pop; target: win; property: "shown"; from: 0; to: 1; duration: 420; easing.type: Easing.BezierSpline; easing.bezierCurve: M.POP }
            NumberAnimation { id: fade; target: win; property: "shown"; to: 0; duration: 160; easing.type: Easing.InQuad }
            MouseArea { anchors.fill: parent; acceptedButtons: Qt.AllButtons; onPressed: QsServices.BarControls.close() }
            BarPanel {
                id: panel
                model: root.model; card: QsServices.BarControls.card
                opened: win.opened || win.shown > 0
                moving: win.moving
                x: win.width - width - B.SIDE; y: B.ZONE + 10
                opacity: Math.max(0, Math.min(1, win.shown))
                transform: Scale { origin.x: panel.width * 0.86; origin.y: 0; xScale: 0.55 + 0.45 * win.shown; yScale: 0.3 + 0.7 * win.shown }
            }
        }
    }
}
