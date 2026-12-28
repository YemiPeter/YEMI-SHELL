// YEMI-Shell: the Display button's picture (docs/BAR.md): a sky as bright as the screen, its sun rising with the level, clouds
// passing, hills in front; the night light lays its orange over it.
import QtQuick
import QtQuick.Shapes
import QtQuick.Effects
import "../../../../singletons" as QsSingletons
import "../motion.js" as M
import "../barpanel.js" as P

Item {
    id: s
    property var model
    property real t: 0
    readonly property real level: model ? model.brightness : 0.5
    readonly property var sun: P.tileSun(level)
    readonly property var lk: QsSingletons.Look
    function rgb(c) { return Qt.rgba(c[0], c[1], c[2], 1) }
    Rectangle {
        anchors.fill: parent
        gradient: Gradient { GradientStop { position: 0; color: s.rgb(P.skyTop(s.level)) } GradientStop { position: 0.7; color: s.rgb(P.skyLow(s.level)) } }
    }
    Item {                                    // the sun, its rays turning slowly
        x: s.sun.x; y: s.sun.y
        Repeater {
            model: 12
            Item { required property int index; rotation: index * 30 + 360 * M.phase(s.t, 18)
                   Rectangle { readonly property real far: index % 2 ? 38 : 32; x: -1.5; y: -far - 1.5; width: 3; height: far - (index % 2 ? 28 : 26) + 3; radius: 1.5; color: "#ffe9b0"; opacity: 0.75 } }
        }
        Rectangle { x: -17; y: -17 - 4 * M.swing(s.t, 5); width: 34; height: 34; radius: 17; color: "#fff3c4"
                    RectangularShadow { anchors.fill: parent; z: -1; radius: 17; blur: 22; spread: 7; color: "#b3ffd27a" } }
    }
    Repeater {
        model: [{ y: 10, w: 46, sec: 14, o: 0.55 }, { y: 38, w: 32, sec: 10, o: 0.4 }]
        Shape { required property var modelData; width: 60; height: 27; transformOrigin: Item.TopLeft; scale: modelData.w / 60; preferredRendererType: Shape.CurveRenderer
                x: -60 + 240 * M.phase(s.t, modelData.sec, 0.4); y: modelData.y; opacity: modelData.o
                ShapePath { strokeWidth: -1; fillColor: "#f3f9fc"; PathSvg { path: "M12 26a9 9 0 0 1 0-18 13 13 0 0 1 24-3 10 10 0 0 1 14 9 6 6 0 0 1-2 12z" } } }
    }
    Shape {
        anchors.fill: parent; preferredRendererType: Shape.CurveRenderer
        ShapePath { strokeWidth: -1; fillColor: s.lk.cardTop; PathSvg { path: "M0 76C28 58 56 86 84 70S140 80 167 62V124H0Z" } }
        ShapePath { strokeWidth: -1; fillColor: s.lk.track; PathSvg { path: "M0 90C56 78 110 98 167 84V124H0Z" } }
    }
    Rectangle { anchors.fill: parent; color: "#ff8a3d"; opacity: P.veil(!!(s.model && s.model.nightOn), s.model ? s.model.warmth : 0); Behavior on opacity { NumberAnimation { duration: 400 } } }
}
