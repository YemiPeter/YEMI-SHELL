// YEMI-Shell: the words the controls button says when something changes (docs/BAR.md, step 2). The owner, 2026-12-28: "I don't want the bar
// to be as wide as that ... like a billboard, it swipes in, it moves in and it goes ... two, 3 times, then it disappears". So a small
// window of one size opens left of the icons, the words slide in from its right, rest a moment, and go out on its left. What is said and
// how often: speak.js, services/BarSpeech.qml. `wide` is the room it takes, for a moment a little under nothing as it springs back.
// Without movement the words stand still in the window, one after another when they do not fit.
import QtQuick
import QtQuick.Effects
import "../../../singletons" as QsSingletons
import "../barpanel/motion.js" as M
import "speak.js" as S

Item {
    id: sp
    property var saying: null                 // one of speak.js, null: nothing
    property bool hurry: false                // others wait: once is enough
    property bool moving: true
    property color ink: "white"
    property color alarm: ink                 // the value of a battery that is nearly empty
    property var shown: null                  // what is written: the last one stays while it closes
    property int passes: 0                    // how often it went by
    signal finished(var item)
    readonly property int gap: 5
    readonly property int fade: 9             // the edge, in the empty end of the pill, so the first letter is whole while it rests
    readonly property int space: 10           // before the icons
    readonly property real long: [before, name, after, value].reduce((w, t) => w + (t.text ? t.width + gap : 0), -gap)
    readonly property var parts: [before, name, after, value].filter(t => t.text)
    readonly property var alone: !moving && parts.length && long > S.ROOM ? parts[passes % parts.length] : null      // they stand still and do not fit
    readonly property real want: saying ? S.ROOM + space : 0
    property real wide: want
    Behavior on wide { enabled: sp.moving; NumberAnimation { duration: sp.want > 0 ? 520 : 400; easing.type: Easing.BezierSpline; easing.bezierCurve: M.GROW } }
    width: Math.max(0, wide)
    visible: width > 0
    onSayingChanged: start()
    onMovingChanged: if (saying) start(); else stop()
    Component.onCompleted: if (saying) start()

    function stop() { ride.stop(); still.stop(); swap.stop() }
    function start() {
        if (!saying) { if (moving) { swap.stop(); if (ride.running) leave.start() } else stop(); return }
        leave.stop();
        // the same words once more, or a new number in them: it goes on
        if (shown && moving && ride.running && line.opacity === 1 && saying.topic === shown.topic && saying.name === shown.name && saying.after === shown.after) { shown = saying; return }
        const talking = ride.running && moving && visible;
        stop();
        if (talking) swap.start(); else enter();
    }
    function enter() {
        shown = saying; passes = 0; line.opacity = 1;
        if (moving) { line.x = S.ROOM; ride.start() } else { line.x = 0; still.restart() }
    }
    // it went by once
    function passed() {
        passes++;
        if (!saying) return;
        if (passes >= S.times(saying, hurry)) { const item = saying; finished(item); if (saying !== item || !moving) return }
        ride.start();
    }
    NumberAnimation { id: leave; target: line; property: "opacity"; to: 0; duration: 160; onFinished: ride.stop() }
    SequentialAnimation {
        id: swap
        NumberAnimation { target: line; property: "opacity"; to: 0; duration: 130 }
        onFinished: if (sp.saying) sp.enter()
    }
    SequentialAnimation {
        id: ride
        NumberAnimation { target: line; property: "x"; from: S.ROOM; to: 0; duration: S.IN; easing.type: Easing.OutCubic }
        PauseAnimation { duration: S.REST }
        NumberAnimation { target: line; property: "x"; to: -sp.long - sp.fade; duration: S.out(sp.long + sp.fade) }
        onFinished: sp.passed()
    }
    Timer { id: still; interval: S.STILL; repeat: true; onTriggered: { if (++sp.passes < Math.max(2, sp.parts.length)) return; stop(); const item = sp.saying; sp.finished(item); if (sp.saying === item && item) { sp.passes = 0; restart() } } }

    component Word: Text {
        visible: text !== "" && (!sp.alone || sp.alone === this)
        textFormat: Text.PlainText; color: sp.ink; height: view.height; verticalAlignment: Text.AlignVCenter
        font.family: QsSingletons.Look.font; font.pixelSize: 13; font.weight: Font.DemiBold; font.features: { "tnum": 1 }
    }
    Item {
        id: view
        objectName: "speakWindow"
        x: -sp.fade; width: sp.fade + Math.max(0, Math.min(parent.width - sp.space, S.ROOM)); height: parent.height; clip: true
        // the words come out of nothing and go into nothing, with or without a pill behind them
        layer.enabled: sp.visible && sp.moving
        layer.effect: MultiEffect { maskEnabled: true; maskSource: edges; maskThresholdMin: 0.5; maskSpreadAtMin: 1 }
        Item { x: sp.fade; height: parent.height; Row {
            id: line
            objectName: "speakLine"
            height: parent.height; spacing: sp.gap
            Word { id: before; objectName: "speakBefore"; text: sp.shown ? sp.shown.before : "" }
            Word { id: name; objectName: "speakName"; text: sp.shown ? sp.shown.name : ""; elide: Text.ElideRight
                   width: Math.ceil(Math.min(implicitWidth, sp.moving ? 190 : S.ROOM)) }
            Word { id: after; objectName: "speakAfter"; text: sp.shown ? sp.shown.after : "" }
            Word { id: value; objectName: "speakValue"; text: sp.shown ? sp.shown.value : ""; font.weight: Font.Bold; color: sp.shown && sp.shown.rank >= 3 ? sp.alarm : sp.ink }
        } }
    }
    Rectangle {
        id: edges
        width: view.width; height: view.height; visible: false; layer.enabled: true
        gradient: Gradient {
            orientation: Gradient.Horizontal
            GradientStop { position: 0; color: "transparent" } GradientStop { position: sp.fade / Math.max(sp.fade, edges.width); color: "white" }
            GradientStop { position: 1 - sp.fade / Math.max(sp.fade, edges.width); color: "white" } GradientStop { position: 1; color: "transparent" }
        }
    }
}
