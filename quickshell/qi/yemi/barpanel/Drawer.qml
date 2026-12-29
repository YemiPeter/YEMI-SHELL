// YEMI-Shell: the drawer a button of the bar pulls out (owner, 2026-12-29; docs/BAR.md): its shadow, its body joined to the button,
// and what is in it. Shape and movement: drawer.js. `place`: where the button is and where the drawer ends, in this item
// ({ x0, x1, edge }); x1 0 when there is no button. Nothing runs while it stands still.
import QtQuick
import QtQuick.Effects
import QtQuick.Shapes
import "../../../singletons" as QsSingletons
import "drawer.js" as D

Item {
    id: dr
    property var place: ({ x0: 0, x1: 0, edge: 0 })
    property bool opened: false
    property bool moving: true
    property bool swap: false                 // the other drawer is still closing: wait for it
    property Component body
    property alias item: panel.item
    property alias bodyY: panel.y
    property var way: D.rest(false)
    property int tick: 0                      // `way` changes inside; this tells the bindings
    readonly property bool out: { tick; return D.out(way) }
    readonly property real tall: panel.height
    readonly property bool loose: !(place.x1 > place.x0)
    readonly property var form: { tick; return D.shape(way, tall, place.x0, place.x1, place.edge - panel.width, place.edge) }

    readonly property real warm: { tick; return Math.max(0, Math.min(1, way.b)) }     // it takes the accent as it runs down, and its button with it

    readonly property color back: QsSingletons.Look.drawer(loose ? 1 : warm)
    onOpenedChanged: turn()
    Component.onCompleted: turn()
    function turn() {
        if (way.open === opened) return;
        if (opened) panel.item.begin();
        if (moving) D.go(way, opened, swap ? D.SWAP : 0); else way = D.rest(opened);
        tick++;
    }
    property alias running: clock.running
    FrameAnimation { id: clock; running: { dr.tick; return !dr.way.still } onTriggered: { if (dr.moving) D.step(dr.way, frameTime); else dr.way = D.rest(dr.opened); dr.tick++ } }

    RectangularShadow {
        x: dr.form.left; y: dr.form.top; width: dr.form.right - dr.form.left; height: Math.max(0, dr.form.bottom - dr.form.top)
        visible: dr.out; opacity: { dr.tick; return Math.max(0, Math.min(1, dr.way.c)) }
        radius: D.RADIUS; offset.y: 18; blur: 40; color: "#73000000"
    }
    Shape {
        anchors.fill: parent; visible: dr.out; preferredRendererType: Shape.CurveRenderer
        ShapePath { strokeWidth: -1; fillColor: dr.back; PathSvg { path: dr.form.path } }
    }
    Item {
        objectName: "drawerInside"
        x: dr.form.left; y: D.NECK + D.EDGE; width: dr.form.right - dr.form.left; height: Math.max(0, dr.form.bottom - y)
        clip: true; visible: dr.out
        opacity: { dr.tick; return D.seen(dr.way, dr.loose) }
        Loader {
            id: panel
            sourceComponent: dr.body
            x: dr.place.edge - width - parent.x; y: dr.form.bottom - height - parent.y
            Binding { target: panel.item; property: "opened"; value: dr.opened || dr.out }
            Binding { target: panel.item; property: "moving"; value: dr.moving }
            Binding { target: panel.item; property: "bare"; value: true }
            Binding { target: panel.item; property: "pull"; value: { dr.tick; return dr.way.still ? [0, 0, 0, 0] : [0, 1, 2, 3].map(i => D.pull(dr.way, i, dr.tall)) } }
        }
    }
}
