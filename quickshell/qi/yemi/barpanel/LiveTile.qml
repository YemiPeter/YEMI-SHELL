// YEMI-Shell: a moving button of the controls panel (owner, 2026-12-28; docs/BAR.md): a small picture that lives, its name and
// what it says. A press opens its card, a long press switches the thing itself, with a splash of light.
import QtQuick
import Quickshell.Widgets
import "../../../singletons" as QsSingletons
import "motion.js" as M

Tap {
    id: tile
    property string name: ""
    property string says: ""
    property int order: 0                     // they rise one after another
    property bool lit: true                   // on: its light behind the picture
    property real dim: 0.4                    // how much of the picture stays when it is off
    property color c0: Qt.tint(lk.cardTop, Qt.rgba(lk.accent.r, lk.accent.g, lk.accent.b, 0.22))
    property color c1: Qt.darker(lk.cardBottom, 1.25)
    property real deg: 150
    property real wordsTop: height - 47
    default property alias picture: scene.data
    readonly property var lk: QsSingletons.Look
    property bool rises: true
    property real pull: 0                     // px: a row in a drawer comes a moment after the one below it
    property real up: moving && rises ? 0 : 1
    function splash() { light.go() }
    holds: true
    label: "Open the " + name + " card, " + says
    corner: 22
    lift: moving && hovered ? 3 : 0
    grow: moving && hovered ? 1.025 : 1
    opacity: Math.min(1, up)
    transform: [Scale { origin.x: tile.width / 2; origin.y: tile.height / 2; xScale: 0.9 + 0.1 * tile.up; yScale: xScale }, Translate { y: 16 * (1 - tile.up) + tile.pull }]
    SequentialAnimation {
        running: tile.moving && tile.rises
        PauseAnimation { duration: 30 + tile.order * 45 }
        NumberAnimation { target: tile; property: "up"; from: 0; to: 1; duration: 460; easing.type: Easing.BezierSpline; easing.bezierCurve: M.RISE }
    }
    ClippingRectangle {
        anchors.fill: parent
        radius: 22
        color: "transparent"
        Plate { anchors.fill: parent; radius: 0 }
        Fill { anchors.fill: parent; from: tile.c0; to: tile.c1; deg: tile.deg; opacity: tile.lit ? 1 : 0; Behavior on opacity { NumberAnimation { duration: 300 } } }
        Item { id: scene; anchors.fill: parent; opacity: tile.lit ? 1 : tile.dim; Behavior on opacity { NumberAnimation { duration: 300 } } }
        Splash { id: light; anchors.centerIn: parent; moving: tile.moving }
        Column {
            x: 14; y: tile.wordsTop; width: parent.width - 24; spacing: 2
            Word { objectName: "tileName"; text: tile.name; width: parent.width }
            Word { objectName: "tileSays"; text: tile.says; width: parent.width; size: 12; strong: false }
        }
    }
}
