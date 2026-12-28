// YEMI-Shell: the ring of light that runs over a button of the controls panel when it is switched (docs/BAR.md): `go()`.
import QtQuick
import "../../../singletons" as QsSingletons

Rectangle {
    id: s
    property bool moving: true
    function go() { if (moving) run.restart() }
    width: 10; height: 10; radius: 5
    color: QsSingletons.Look.accentPale
    opacity: 0
    ParallelAnimation {
        id: run
        NumberAnimation { target: s; property: "scale"; from: 1; to: 34; duration: 620; easing.type: Easing.OutQuad }
        NumberAnimation { target: s; property: "opacity"; from: 0.45; to: 0; duration: 620; easing.type: Easing.OutQuad }
    }
}
