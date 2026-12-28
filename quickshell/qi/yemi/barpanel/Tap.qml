// YEMI-Shell: a button of the bar's controls panel (docs/BAR.md): it gives under the finger; a press calls `tapped`. With
// `holds`, a long press (barpanel.js HOLD_MS) calls `held` and letting go then does nothing more.
import QtQuick
import "../../../singletons" as QsSingletons
import "barpanel.js" as P
import "motion.js" as M

Item {
    id: b
    property string label: ""
    property string more: ""                  // said after the label by a screen reader
    property bool holds: false
    property bool checked: false
    property bool moving: true
    property real corner: height / 2          // of the ring that shows the keyboard is on it
    property real lift: 0                     // px up, and how much bigger, while pointed at
    property real grow: 1
    readonly property bool hovered: area.containsMouse
    readonly property bool pressed: area.pressed
    default property alias content: body.data
    signal tapped()
    signal held()
    activeFocusOnTab: true
    Accessible.role: Accessible.Button
    Accessible.name: label
    Accessible.description: more
    Accessible.checked: checked
    Accessible.onPressAction: b.tapped()
    Keys.onSpacePressed: b.tapped()
    Keys.onReturnPressed: b.tapped()
    Item {
        id: body
        width: b.width; height: b.height; y: -b.lift
        scale: area.pressed ? 0.95 : b.grow
        Behavior on scale { enabled: b.moving; NumberAnimation { duration: 180; easing.type: Easing.BezierSpline; easing.bezierCurve: M.PRESS } }
        Behavior on y { enabled: b.moving; NumberAnimation { duration: 180; easing.type: Easing.BezierSpline; easing.bezierCurve: M.PRESS } }
    }
    Rectangle { anchors.fill: parent; radius: b.corner; visible: b.activeFocus; color: "transparent"; border.width: 2; border.color: QsSingletons.Look.text }
    MouseArea {
        id: area
        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        pressAndHoldInterval: P.HOLD_MS
        onPressAndHold: e => { if (b.holds) b.held(); else e.accepted = false }      // taken: no click follows
        onClicked: b.tapped()
    }
}
