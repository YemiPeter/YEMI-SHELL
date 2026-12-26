// YEMI-Shell: behind the resting island while it charges, look "liquid" (owner, 2026-12-26): bright green liquid
// fills the island up to the battery level, its surface rolling, a lighter layer behind, a glowing edge and bubbles
// rising and popping (flat for now; 3D later, with the cards). Full: the liquid rests at the top and shimmers. It
// sits in rosa's island clip (IslandWindow activityClip, patch rosawinchargeback), so it takes the island's shape.
import QtQuick
import QtQuick.Shapes
import "notchrest.js" as R

Item {
    id: cb
    property real level: 0
    property bool full: false
    property color hue: "#51cf66"      // green while charging; amber or red on low battery
    property real phase: 0
    property real slow: 0
    readonly property bool moving: visible
    NumberAnimation on phase { running: cb.moving; from: 0; to: 2 * Math.PI; duration: cb.full ? 3200 : 1700; loops: Animation.Infinite }
    NumberAnimation on slow { running: cb.moving; from: 0; to: 2 * Math.PI; duration: 2900; loops: Animation.Infinite }
    readonly property real shownLevel: Math.max(0.06, Math.min(1, level))
    property real lv: shownLevel
    Behavior on lv { NumberAnimation { duration: 1200; easing.type: Easing.InOutSine } }
    readonly property real amp: cb.full ? 1 : 2.2
    // the liquid's outline: a rolling surface at the level, down to the bottom corners
    function surface(level, ph, wl, a) {
        var y0 = cb.height * (1 - level), o = [];
        for (var x = 0; x <= cb.width + 0.1; x += 4)
            o.push(Qt.point(x, y0 + a * Math.sin(x / wl * 2 * Math.PI + ph) + 0.6 * a * Math.sin(x / (wl * 0.53) * 2 * Math.PI - ph * 1.7)));
        o.push(Qt.point(cb.width, cb.height + 2)); o.push(Qt.point(0, cb.height + 2)); o.push(o[0]);
        return o;
    }

    Item {
        objectName: "chargeLiquid"
        anchors.fill: parent
        // the lighter layer behind
        Shape { anchors.fill: parent; preferredRendererType: Shape.CurveRenderer
            ShapePath { strokeColor: "transparent"; fillColor: Qt.alpha(Qt.lighter(cb.hue, 1.35), 0.42)
                PathPolyline { path: cb.surface(Math.min(1, cb.lv + 0.05), cb.slow + 1.7, 70, cb.amp + 0.8) } } }
        // the liquid: acid green, darker at the bottom
        Shape { anchors.fill: parent; preferredRendererType: Shape.CurveRenderer
            ShapePath { strokeColor: Qt.alpha(Qt.lighter(cb.hue, 1.6), 0.9); strokeWidth: 1.2
                fillGradient: LinearGradient { x1: 0; y1: 0; x2: 0; y2: cb.height
                    GradientStop { position: 0; color: Qt.lighter(cb.hue, 1.1) } GradientStop { position: 1; color: Qt.darker(cb.hue, 1.7) } }
                PathPolyline { path: cb.surface(cb.lv, cb.phase, 90, cb.amp) } } }
        // bubbles rising through the liquid and popping at the top
        Repeater { model: 10
            Rectangle { required property int index
                property real t: (index * 0.137) % 1
                readonly property real lane: [0.08, 0.21, 0.33, 0.47, 0.6, 0.72, 0.85, 0.15, 0.53, 0.92][index]
                readonly property real surf: cb.height * (1 - cb.lv) + 4
                width: [3.5, 2.5, 4.5, 3, 2.2, 3.8, 2.8, 2, 3.2, 2.6][index]; height: width; radius: width / 2
                color: Qt.alpha("#ebfbee", 0.25); border.width: 0.9; border.color: "#e0f4fce3"
                x: lane * cb.width + 2 * Math.sin(t * 9 + index)
                y: cb.height - 3 - t * Math.max(0, cb.height - 3 - surf)
                scale: t > 0.9 ? 1 + (t - 0.9) * 6 : 1          // they swell as they pop
                opacity: cb.lv > 0.08 ? (t > 0.9 ? (1 - t) * 10 : Math.min(1, t * 4)) : 0
                NumberAnimation on t { running: cb.moving; from: 0; to: 1; duration: (cb.full ? 2600 : 1500) + index * 190; loops: Animation.Infinite } } }
    }
}
