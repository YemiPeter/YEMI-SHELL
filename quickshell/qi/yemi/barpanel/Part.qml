// YEMI-Shell: a part of a page of the controls panel (docs/BAR.md). It slides in from the side (`from`, px) and appears, the
// next part (`order`) a moment after the one before. As high as what is in it.
import QtQuick
import "motion.js" as M

Item {
    id: p
    property int order: 0
    property real from: 26
    property bool moving: true
    property real shown: moving ? 0 : 1
    default property alias content: box.data
    width: parent ? parent.width : 0
    implicitHeight: box.childrenRect.height
    height: implicitHeight
    Item {
        id: box
        width: p.width; height: childrenRect.height
        x: p.from * (1 - p.shown)
        opacity: Math.min(1, p.shown)
    }
    SequentialAnimation {
        running: p.moving
        PauseAnimation { duration: p.order * 50 }
        NumberAnimation { target: p; property: "shown"; from: 0; to: 1; duration: 380; easing.type: Easing.BezierSpline; easing.bezierCurve: M.IN }
    }
}
