// YEMI-Shell: the round slider of the controls panel (docs/BAR.md): a dark groove as high as the slider, filled up to the
// white knob. Drag, press anywhere on it, scroll, or use the arrow keys. `moved(value)` while it moves; `value` is what it shows.
import QtQuick
import "../../../singletons" as QsSingletons

Item {
    id: sl
    property real value: 0                    // 0..1
    property real step: 0.05                  // one notch of the wheel, one arrow key
    property string label: ""
    property color c0: QsSingletons.Look.accent
    property color c1: c0
    signal moved(real value)
    readonly property var lk: QsSingletons.Look
    readonly property real frac: Math.max(0, Math.min(1, value))
    function to(v) { sl.moved(Math.max(0, Math.min(1, v))) }
    implicitHeight: 26
    activeFocusOnTab: true
    Accessible.role: Accessible.Slider
    Accessible.name: label
    Keys.onLeftPressed: to(frac - step)
    Keys.onRightPressed: to(frac + step)
    Rectangle { anchors.fill: parent; radius: height / 2; color: sl.lk.groove; border.width: sl.activeFocus ? 2 : 0; border.color: sl.lk.text }
    Rectangle {
        width: knob.x + knob.width + (parent.height - knob.height) / 2; height: parent.height; radius: height / 2
        gradient: Gradient { orientation: Gradient.Horizontal; GradientStop { position: 0; color: sl.c0 } GradientStop { position: 1; color: sl.c1 } }
    }
    Rectangle {
        id: knob
        objectName: "knob"
        width: Math.min(20, sl.height - 2); height: width; radius: width / 2
        x: (sl.height - width) / 2 + (sl.width - sl.height) * sl.frac; anchors.verticalCenter: parent.verticalCenter
        color: sl.lk.text; border.width: 3; border.color: sl.lk.groove
        scale: area.pressed ? 1.12 : 1
        Behavior on scale { NumberAnimation { duration: 120 } }
    }
    MouseArea {
        id: area
        anchors.fill: parent
        cursorShape: Qt.PointingHandCursor
        preventStealing: true
        function at(e) { sl.to((e.x - sl.height / 2) / Math.max(1, sl.width - sl.height)) }
        onPressed: e => at(e)
        onPositionChanged: e => { if (pressed) at(e) }
        onWheel: w => sl.to(sl.frac + (w.angleDelta.y > 0 ? sl.step : -sl.step))
    }
}
