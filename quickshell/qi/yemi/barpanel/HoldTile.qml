// YEMI-Shell: a tile of the Power card that must be held (owner, 2026-12-29: "every action is a tile that fills while held";
// docs/BAR.md): liquid rises in it while the finger, or Space, stays down; full, it calls `filled` once. Letting go early, or
// sliding off it, lets the liquid sink back and nothing happens. The hold is the island's (notchcontrols.js HOLD_MS), and so is
// the liquid. A press by a screen reader does nothing by itself: it has to be held too.
import QtQuick
import Quickshell.Widgets
import "../../../singletons" as QsSingletons
import "../notchcontrols" as NC
import "../notchcontrols/notchcontrols.js" as C
import "motion.js" as M

Item {
    id: h
    property string name: ""
    property string icon: "power"
    property string line: ""                  // what it says at rest, and once it is done
    property string done: ""
    property color ink: QsSingletons.Look.accent
    property bool moving: true
    property bool free: true                  // false: another one is already on its way
    property bool full: false
    property real level: 0
    property bool typed: false                // held with the keyboard
    readonly property bool held: free && !full && ((area.pressed && area.containsMouse) || typed)
    readonly property var lk: QsSingletons.Look
    signal filled()
    activeFocusOnTab: true
    onActiveFocusChanged: if (!activeFocus) typed = false
    Accessible.role: Accessible.Button
    Accessible.name: name
    Accessible.description: line
    Keys.onPressed: e => { if (e.key !== Qt.Key_Space && e.key !== Qt.Key_Return) return; if (!e.isAutoRepeat) typed = true; e.accepted = true }
    Keys.onReleased: e => { if ((e.key === Qt.Key_Space || e.key === Qt.Key_Return) && !e.isAutoRepeat) { typed = false; e.accepted = true } }
    onHeldChanged: {
        if (held) { sink.stop(); rise.duration = Math.max(1, C.HOLD_MS * (1 - level)); due = Date.now() + rise.duration; rise.start() }
        else if (!full) { rise.stop(); rest.stop(); sink.start() }
    }
    // On a busy computer an animation can run ahead of the clock (once full after 0.8 s): the hold is over when the time is, too.
    property real due: 0
    function reached() {
        if (!held || level < 1) return;
        const left = Math.min(C.HOLD_MS, due - Date.now());
        if (left > 0) { rest.interval = left; rest.restart(); return }
        full = true; filled();
    }
    Timer { id: rest; onTriggered: h.reached() }
    NumberAnimation { id: rise; target: h; property: "level"; to: 1; onFinished: h.reached() }
    NumberAnimation { id: sink; target: h; property: "level"; to: 0; duration: 280; easing.type: Easing.OutCubic }
    ClippingRectangle {
        anchors.fill: parent; radius: 22; color: "transparent"
        scale: h.held ? 0.97 : 1
        Behavior on scale { enabled: h.moving; NumberAnimation { duration: 180; easing.type: Easing.BezierSpline; easing.bezierCurve: M.PRESS } }
        Plate { anchors.fill: parent; radius: 0; on: area.containsMouse && h.level === 0 }
        NC.Liquid { objectName: "liquid"; anchors.fill: parent; visible: h.moving && !h.full; level: h.level; amp: 6; c0: h.ink; c1: Qt.darker(h.ink, 1.15) }
        Rectangle { visible: !h.moving || h.full; width: parent.width; height: parent.height * h.level; anchors.bottom: parent.bottom; color: h.ink }      // no waves with movement off, and no bubbles standing still over the words once it is full
        Icon { x: 16; y: 14; name: h.icon; size: 26; line: 1.9; color: h.level > 0.6 ? "white" : h.lk.text }
        Column {
            x: 16; width: parent.width - 28; anchors.bottom: parent.bottom; anchors.bottomMargin: 13; spacing: 2
            Word { width: parent.width; size: 15; text: h.name; color: h.level > 0.1 ? "white" : h.lk.text }
            Word { objectName: "holdLine"; width: parent.width; size: 12; strong: false; text: h.full ? h.done : h.held ? "Keep holding…" : h.line; color: h.level > 0.1 ? "white" : h.lk.textSoft }
        }
    }
    Rectangle { anchors.fill: parent; radius: 22; visible: h.activeFocus; color: "transparent"; border.width: 2; border.color: h.lk.text }
    MouseArea { id: area; anchors.fill: parent; hoverEnabled: true; preventStealing: true; cursorShape: Qt.PointingHandCursor }
}
