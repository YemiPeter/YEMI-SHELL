// YEMI-Shell: a setting that is a number, a row on its card (Section.qml): its name and value on top, the track lit in the
// accent to the value, a white knob. Drag, click on the track, or use the arrow keys (not the wheel: that scrolls the page).
// Reports `moved(value)` (snapped to `step`) while dragging; `value` is what it shows.
import QtQuick
import QtQuick.Layouts
import "../singletons" as QsSingletons

Rectangle {
    id: sl
    property string label: ""
    property real value: 0
    property real from: 0
    property real to: 100
    property real step: 1
    property string unit: ""
    signal moved(real value)
    readonly property var lk: QsSingletons.Look
    readonly property real frac: to > from ? Math.max(0, Math.min(1, (value - from) / (to - from))) : 0
    function snap(v) { var s = step > 0 ? Math.round((v - from) / step) * step + from : v; return Math.max(from, Math.min(to, s)) }
    function setFrom(x) { sl.moved(snap(from + Math.max(0, Math.min(1, x / track.width)) * (to - from))) }
    Layout.fillWidth: true
    implicitHeight: 70; radius: 14; color: "transparent"
    activeFocusOnTab: true
    border.width: activeFocus ? 2 : 0; border.color: lk.accent
    Accessible.role: Accessible.Slider
    Accessible.name: label
    Text { x: 12; y: 12; text: sl.label; color: sl.lk.text; font.family: sl.lk.font; font.pixelSize: 15; font.weight: Font.Medium }
    Text { objectName: "sliderValue"; anchors.right: parent.right; anchors.rightMargin: 12; y: 14
           text: Math.round(sl.value) + (sl.unit ? " " + sl.unit : ""); color: sl.lk.textDim; font.family: sl.lk.font; font.pixelSize: 13; font.weight: Font.Medium }
    Item {
        id: track
        objectName: "sliderTrack"
        x: 12; y: 38; width: parent.width - 24; height: 22
        Rectangle { anchors.verticalCenter: parent.verticalCenter; width: parent.width; height: 6; radius: 3; color: sl.lk.groove
            Rectangle { width: parent.width * sl.frac; height: parent.height; radius: parent.radius; color: sl.lk.accent } }
        Rectangle { x: track.width * sl.frac - width / 2; anchors.verticalCenter: parent.verticalCenter; width: 18; height: 18; radius: 9; color: "white" }
        MouseArea {
            anchors.fill: parent; anchors.margins: -6
            cursorShape: Qt.PointingHandCursor
            preventStealing: true
            onPressed: e => sl.setFrom(e.x - 6)
            onPositionChanged: e => { if (pressed) sl.setFrom(e.x - 6) }
        }
        // no wheel: scrolling the page over a slider must scroll the page, not change the setting (owner's open size
        // was pushed to the minimum that way, 2026-12-26)
    }
    Keys.onLeftPressed: sl.moved(sl.snap(sl.value - sl.step))
    Keys.onRightPressed: sl.moved(sl.snap(sl.value + sl.step))
}
