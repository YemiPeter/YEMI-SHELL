// YEMI-Shell: the drawing of a workspace change (desk.js), made when it comes and thrown away afterwards.
import QtQuick
import QtQuick.Shapes
import "../../../singletons" as QsSingletons
import "../notchbot" as Bot
import "../notchbot/bot.js" as B
import "desk.js" as D

Item {
    id: tr
    property Item host
    readonly property var run: host.run || ({ from: "", to: "", back: false, way: "plain", face: "", held: 0, quick: false })
    readonly property string way: run.way
    readonly property real a: host.a
    readonly property real since: host.since
    readonly property real k: host.h / D.TALL
    readonly property real mid: host.actor ? B.place(host.notch, width / k, D.TALL) : width / k / 2 + D.LEFT
    readonly property real spot: mid - D.LEFT
    readonly property real here: D.here(a, since, run.held)
    readonly property real middle: D.TALL / 2
    clip: true

    component Number: Text {
        property var p
        property real slip: Math.min(0, 8 - width / 2) * (tr.host.actor ? 1 : 0)       // a long one grows to the left, away from the bot
        width: Math.min(implicitWidth, D.WIDE)
        x: tr.spot + p.x + slip - width / 2; y: tr.middle + p.y - height / 2
        rotation: p.turn; scale: p.size; opacity: tr.here * p.seen; visible: opacity > 0.01
        color: QsSingletons.Look.text; font.pixelSize: 18; font.weight: Font.Bold; font.features: { "tnum": 1 }
        textFormat: Text.PlainText; elide: Text.ElideRight
    }
    component Star: Shape {
        property var q
        visible: !!q; x: q ? tr.spot + q.x : 0; y: q ? tr.middle + q.y : 0
        preferredRendererType: Shape.CurveRenderer
        ShapePath { strokeColor: "transparent"; strokeWidth: -1; fillColor: q ? q.color : "transparent"; PathSvg { path: "M0 -10Q1.4 -1.4 10 0Q1.4 1.4 0 10Q-1.4 1.4 -10 0Q-1.4 -1.4 0 -10Z" } }
        transform: [Scale { xScale: q ? q.size / 10 : 0; yScale: xScale }, Rotation { angle: q ? q.turn : 0 }]
    }

    Item {
        width: tr.width / tr.k; height: D.TALL
        transform: Scale { xScale: tr.k; yScale: tr.k }
        Rectangle { readonly property var g: D.glow(tr.way, tr.a); visible: !!g; width: g ? g.size : 0; height: width; radius: width / 2
            x: tr.spot - width / 2; y: tr.middle - height / 2; color: g ? g.color : "transparent"; opacity: g ? g.seen : 0 }
        Number { objectName: "deskOld"; text: tr.run.from; p: D.old(tr.way, tr.run.back, tr.a) }
        Rectangle { readonly property real s: D.bubble(tr.way, tr.a); visible: s > 0; width: Math.max(s, (num.width + 12) * s / 29); height: s; radius: s / 2
            x: num.x + num.width / 2 - width / 2; y: num.y + num.height / 2 - height / 2; color: "#1affffff"; border.width: 1.2; border.color: "#a0cfe8ff" }
        Number { id: num; objectName: "deskNow"; text: tr.run.to; p: D.now(tr.way, tr.run.back, tr.a, tr.since, tr.run.quick) }
        Bot.BotFace {
            id: face; objectName: "deskBot"
            readonly property var p: D.bot(tr.way, tr.run.back, tr.a)
            readonly property string own: D.mood(tr.way, tr.a, tr.since, tr.run.face)
            visible: tr.host.actor
            unit: D.TALL / B.TALL; width: implicitWidth; height: implicitHeight
            moving: false; mood: own || (tr.host.rest ? tr.host.rest.mood : "calm"); t: own === "" && tr.host.rest ? tr.host.rest.t : -1; lids: D.lids(tr.way, tr.a)
            x: tr.mid - width / 2 + p.x; y: tr.middle - height / 2 + p.y; rotation: p.turn; scale: p.size
        }
        Repeater { model: tr.way === "spell" ? D.SPARKS : 0; Star { required property int index; q: D.spark(index, tr.a) } }
        Item { readonly property var q: tr.way === "bomb" ? D.bomb(tr.a) : null; visible: !!q; x: q ? tr.spot + q.x : 0; y: q ? tr.middle + q.y : 0; rotation: q ? q.turn : 0
            Rectangle { width: 10; height: 10; radius: 5; x: -5; y: -5; color: "#7a7e8a"; Rectangle { width: 3; height: 3; radius: 1.5; x: 2; y: 2; color: "#d5d8e0" } }
            Rectangle { width: 3; height: 3; x: -1.5; y: -7; radius: 0.8; color: "#a7abb6" }
            Rectangle { readonly property real s: 3.4 + Math.sin(tr.a * 70); width: s; height: s; radius: s / 3; x: 1.5 - s / 2; y: -8.5 - s / 2; color: "#ffb74a"; rotation: tr.a * 500 } }
        Repeater { model: tr.way === "bomb" ? D.BITS : 0
            Rectangle { required property int index; readonly property var q: D.bit(index, tr.a); visible: !!q; width: q ? q.w : 0; height: q ? q.h : 0; radius: q && q.round ? width / 2 : 0.6
                x: q ? tr.spot + q.x - width / 2 : 0; y: q ? tr.middle + q.y - height / 2 : 0; rotation: q ? q.turn : 0; color: q ? q.color : "transparent"; opacity: q ? q.seen : 0 } }
        Repeater { model: tr.way === "bump" || tr.way === "swallow" ? D.RAYS : 0
            Rectangle { required property int index; readonly property var q: D.ray(tr.way, index, tr.a, tr.run.back); visible: !!q; width: q ? q.w : 0; height: 1.5; radius: 0.75
                x: q ? tr.spot + q.x - width / 2 : 0; y: q ? tr.middle + q.y - height / 2 : 0; rotation: q ? q.turn : 0; color: q ? q.color : "transparent" } }
    }
}
