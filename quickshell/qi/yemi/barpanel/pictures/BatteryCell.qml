// YEMI-Shell: the battery as a cell of water (docs/BAR.md; water.js moves it): as high as the level; while it charges it rocks,
// bubbles rise and the cell glows; on battery it settles flat and nothing is drawn again. With `touch` the pointer stirs it.
import QtQuick
import QtQuick.Effects
import "../../../../singletons" as QsSingletons
import "../motion.js" as M
import "../water.js" as W

Item {
    id: c
    property real cell: 92                    // without its small end
    property real tall: 46
    property real corner: 13
    property real line: 3
    property int pct: 50
    property bool charging: false
    property bool moving: true
    property bool touch: false
    property real t: 0
    readonly property var lk: QsSingletons.Look
    readonly property var look: W.colours(pct, charging)
    readonly property color rim: look.rim || lk.text
    readonly property real beat: charging ? M.swing(t, 2) : 0
    property var water: null
    property bool calm: false                 // nothing moves: no more drawing
    property real last: 0
    width: cell + 7; height: tall

    function fill() {
        water = W.make(tank.width, tank.height, pct / 100);
        if (moving) W.tilt(water, 0.5);
        calm = false; tank.requestPaint();
    }
    function wake() { calm = false }
    Component.onCompleted: fill()
    onPctChanged: if (water) { W.setLevel(water, pct / 100); wake(); tank.requestPaint() }
    onChargingChanged: { wake(); tank.requestPaint() }
    onMovingChanged: if (!moving && water) { W.still(water); tank.requestPaint() }
    onTChanged: {
        const ms = (t - last) * 1000; last = t;
        if (!water || !moving || calm) return;
        W.run(water, ms, charging);
        if (!charging && W.settled(water)) { W.still(water); calm = true }
        tank.requestPaint();
    }

    Rectangle {
        width: c.cell; height: c.tall; radius: c.corner; color: "transparent"; border.width: c.line; border.color: c.rim
        Behavior on border.color { ColorAnimation { duration: 500 } }
        RectangularShadow { visible: c.charging; anchors.fill: parent; z: -1; radius: parent.radius; blur: 8 + 16 * c.beat; spread: 1 + 5 * c.beat; color: Qt.rgba(0.51, 0.98, 0.37, 0.45 + 0.4 * c.beat) }
        Rectangle { visible: c.charging; anchors.fill: parent; z: -1; radius: parent.radius; color: c.lk.cardBottom }      // the glow stays outside the cell
    }
    Rectangle { x: c.cell + 2; y: Math.round(c.tall * 0.32); width: 5; height: Math.round(c.tall * 0.36); topRightRadius: 4; bottomRightRadius: 4; color: c.rim; Behavior on color { ColorAnimation { duration: 500 } } }
    Canvas {
        id: tank
        x: 2 * c.line; y: 2 * c.line; width: c.cell - 4 * c.line; height: c.tall - 4 * c.line
        onPaint: {
            const g = getContext("2d"), s = c.water;
            g.reset();
            if (!s) return;
            const w = s.w, h = s.h, n = s.y.length, k = s.k, col = c.look, round = c.corner - 2 * c.line;
            function edge(f) { g.beginPath(); g.moveTo(0, f(0)); for (let i = 1; i < n; i++) g.lineTo(i / (n - 1) * w, f(i)) }
            function body(f, paint) { edge(f); g.lineTo(w, h); g.lineTo(0, h); g.closePath(); g.fillStyle = paint; g.fill() }
            const surface = i => s.top + s.y[i];
            g.beginPath(); g.roundedRect(0, 0, w, h, round, round); g.clip();
            g.fillStyle = String(c.lk.groove); g.fillRect(0, 0, w, h);
            body(i => s.top - 2.5 * k + s.y[n - 1 - i] * 0.55, col.back);
            const deep = g.createLinearGradient(0, s.top, 0, h);
            deep.addColorStop(0, col.body[0]); deep.addColorStop(0.35, col.body[1]); deep.addColorStop(1, col.body[2]);
            body(surface, deep);
            if (c.charging) {
                const light = g.createRadialGradient(w / 2, h, 0, w / 2, h, w * 0.6), a = 0.3 + 0.16 * Math.sin(s.t * 3.1);
                light.addColorStop(0, "rgba(215,255,150," + a.toFixed(3) + ")"); light.addColorStop(1, "rgba(215,255,150,0)");
                body(surface, light);
            }
            for (const b of s.bubbles) { g.beginPath(); g.arc(b.x, b.y, b.r, 0, 2 * Math.PI); g.fillStyle = "rgba(230,255,176,0.28)"; g.fill(); g.lineWidth = 0.8; g.strokeStyle = "rgba(240,255,210,0.85)"; g.stroke() }
            edge(surface); g.lineWidth = Math.max(1.1, 1.8 * k); g.strokeStyle = col.line; g.stroke();
            g.fillStyle = "#c8ff9b";
            for (const d of s.drops) { g.beginPath(); g.arc(d.x, d.y, d.r, 0, 2 * Math.PI); g.fill() }
        }
        MouseArea {
            property real from: 0
            anchors.fill: parent; visible: c.touch && c.moving; hoverEnabled: true
            function stir(x, f) { if (c.water) { W.push(c.water, x / width, f * c.water.k, 0.05); c.wake() } }
            onEntered: from = mouseX
            onPositionChanged: e => { stir(e.x, Math.min(60, Math.abs(e.x - from) * 9)); from = e.x }
            onPressed: e => stir(e.x, 190)
        }
    }
}
