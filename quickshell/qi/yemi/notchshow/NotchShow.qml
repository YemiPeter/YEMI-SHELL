// YEMI-Shell: the closed island's designs (designs.js), one at a time. ShowFeed.qml says which; the island's outline grows by `grow`.
//   kind   what the island has to show now, "" nothing; info: its words; alive: what is still going on under a message
//   free   nothing more important has the island; ready: the island is on the screen; wide: the dashboard or a card covers it
//   rest   the closed island's own bot (../notchbot ClosedBot): where the first one starts from and what the last one comes back to
// Between two designs the first one's row leaves, then the next one comes. What was here before a message comes back without its animation.
import QtQuick
import Quickshell.Widgets
import "../../../singletons" as QsSingletons
import "designs.js" as Dz
import "draw.js" as A
import "show.js" as S

Item {
    id: ns
    property string kind: ""
    property var info: ({})
    property var alive: []
    property bool free: true
    property bool ready: true
    property bool wide: false
    property bool held: false                 // the pointer is on it: an open one stays open
    property bool still: false                // reduce motion
    property bool easy: false                 // a little battery, power saver, animations turned down: nothing moves by itself
    property bool actor: true
    property bool recording: false            // the screen is recorded while something else has the island: a small red dot beside its icon
    property real shape: 1
    property real screenHeight: 1080
    property color stage: QsSingletons.Look.stage
    property Item rest: null
    property bool restShown: false
    signal acted(string kind, string key)

    property string cur: ""                   // the one on the island
    property var d: ({})                      // its words; they stay while it leaves
    property var clock: S.start(false)
    property bool leaving: false
    property bool opened: false               // it opened by itself, or somebody pressed it
    property var seen: ({})
    property real keep: 1                     // to 0 when something else takes the island
    property real botWas: 0
    property string was: ""
    property real roll: 1
    property string pressed: ""
    readonly property bool up: cur !== ""
    readonly property bool message: up && !(S.KINDS[cur] || {}).run
    readonly property bool wantOpen: up && S.opens(cur, d) && (opened || message || cur === "call")
    readonly property real grow: up ? S.grow(clock) * keep : 0
    readonly property bool hides: up && keep === 1
    readonly property bool resting: up && !message && !leaving && clock.op === 0 && clock.t > S.INTRO
    readonly property bool lively: up && !wide && S.moving(clock, { open: wantOpen, leaving: leaving, roll: roll })
    readonly property int pace: up && !lively && !wide && !still ? S.pace(cur, clock, easy) : 0
    readonly property var place: Dz.geometry(shape, up ? S.grow(clock) : 0, screenHeight)
    visible: up && opacity > 0.01

    onKindChanged: Qt.callLater(sync)
    onFreeChanged: Qt.callLater(sync)
    onReadyChanged: Qt.callLater(sync)
    onAliveChanged: { const s = {}; for (const k in seen) if (alive.indexOf(k) >= 0 || k === cur) s[k] = true; seen = s }
    onInfoChanged: Qt.callLater(hear)          // what ends goes first: its words may be empty a moment before its name is
    function hear() { if (up && !leaving && kind === cur && info) tell(info) }
    readonly property bool strikes: cur === "clock" && !!d.hour
    onStrikesChanged: if (strikes && !still) open(S.OPENING + S.STAYS)
    function same(a, b) { const r = (k, v) => k === "p" && typeof v === "number" ? Math.round(v * 400) / 400 : k === "ms" ? 0 : v; return JSON.stringify(a, r) === JSON.stringify(b, r) }
    function tell(now) {
        if (same(now, d)) { if (cur === "stopwatch") d = now; return }
        if (now.text !== undefined && d.text !== undefined && now.text !== d.text && !still && !easy && clock.t > S.INTRO) { was = String(d.text); roll = 0 }
        d = now; art.requestPaint();
    }
    function sync() {
        if (!ready) return end();
        if (!free) { if (up && keep === 1) { if (still) end(); else fade.restart() } return }
        if (!up) { if (kind !== "") begin(!!rest && rest.visible && rest.opacity > 0.5) }
        else if (fade.running) { fade.stop(); keep = 1; if (kind !== cur) end() }
        else leaving = kind !== cur;
        art.requestPaint();
    }
    function begin(fromBot) {
        const known = still || !!seen[kind];
        cur = kind; d = info || ({}); leaving = false; keep = 1; roll = 1; was = ""; pressed = ""; botWas = fromBot && !known ? 1 : 0; clock = S.start(known); opened = false;
        const s = Object.assign({}, seen); s[cur] = true; seen = s;
        if (!known && cur !== "clock") open(S.OPENS + S.OPENING + S.STAYS); else if (cur === "clock" && d.hour && !still) open(S.OPENS + S.OPENING + S.STAYS);
        art.requestPaint();
    }
    function end() { fade.stop(); hold.stop(); cur = ""; leaving = false; opened = false; keep = 1; clock = S.start(false); if (ready && free && kind !== "") Qt.callLater(sync) }
    function open(seconds) { opened = true; hold.interval = seconds * 1000; hold.restart() }
    Timer { id: hold; onTriggered: if (ns.held && ns.clock.op > 0) { interval = 1200; restart() } else ns.opened = false }
    NumberAnimation { id: fade; target: ns; property: "keep"; to: 0; duration: 180; easing.type: Easing.OutCubic; onFinished: ns.end() }

    function step(dt) {
        clock = S.step(clock, dt, { open: wantOpen, leaving: leaving, still: still });
        if (roll < 1) roll = Math.min(1, roll + dt / 0.3);
        art.requestPaint();
        const back = kind === "" && restShown && actor;
        if (leaving && clock.l >= S.end(cur, back)) { if (kind !== "" && free && ready) begin(false); else end() }
    }
    FrameAnimation { running: ns.visible && ns.lively && !fade.running; onTriggered: ns.step(Math.min(0.05, frameTime)) }
    Timer { interval: Math.max(16, ns.pace); repeat: true; running: ns.visible && ns.pace > 0; onTriggered: ns.step(interval / 1000) }

    // ── presses ── scene: a point of the window
    readonly property var keys: up ? S.places(cur, d, place.notch, place.w) : []
    function local(scene) { const q = mapFromItem(null, scene.x, scene.y); return Qt.point((q.x - (width - place.w * place.k) / 2) / place.k, q.y / place.k) }
    function press(scene) {
        if (!up || wide || leaving || clock.op < 0.6) return false;
        const q = local(scene), k = S.hit(keys, q.x, q.y);
        if (k === "") return false;
        pressed = k; let_.restart(); art.requestPaint(); if (!message) open(S.AGAIN);
        acted(cur, k);
        return true;
    }
    Timer { id: let_; interval: 130; onTriggered: { ns.pressed = ""; art.requestPaint() } }
    // A press beside the keys: "open" is done here, the rest is what show.js tap calls it.
    function tap() { if (!up || wide) return ""; const w = S.tap(cur, clock.op > 0.5); if (w === "open") open(S.AGAIN); return w }

    Canvas {
        id: art
        objectName: "showArt"
        readonly property var most: Dz.geometry(ns.shape, 1, ns.screenHeight)
        width: Math.ceil(most.w * most.k) + 4; height: Math.ceil(most.h * most.k) + 2; x: (ns.width - width) / 2
        opacity: ns.keep
        renderTarget: Canvas.Image; renderStrategy: Canvas.Immediate
        onPaint: {
            const c = getContext("2d"), G = ns.place; c.reset();
            if (!ns.up) return;
            A.body(ns.stage); A.who(ns.actor, 1);
            c.translate((width - G.w * G.k) / 2, 0);
            Dz.paint(c, ns.cur, ns.d, ns.clock, G, { easy: ns.easy, still: ns.still, stay: ns.kind === "" && ns.restShown && ns.actor, was: ns.was, roll: ns.roll, pressed: ns.pressed, botWas: ns.botWas, pic: photo.visible });
        }
    }
    Rectangle {
        objectName: "recDot"
        readonly property bool on: ns.recording && ns.up && ns.cur !== "record" && !ns.leaving && ns.clock.t > S.INTRO && (ns.shape > 0.5 || ns.clock.op < 0.1)
        property bool lit: true
        Timer { interval: 700; repeat: true; running: parent.on && !ns.still && !ns.easy; onTriggered: parent.lit = !parent.lit }
        x: (ns.width - ns.place.w * ns.place.k) / 2 + (ns.place.lx + 20) * ns.place.k; y: ns.place.cy * ns.place.k - height / 2
        width: 6 * ns.place.k; height: width; radius: width / 2; color: "#ff5c5c"
        opacity: on ? (lit || ns.still || ns.easy ? 1 : 0.45) : 0; visible: opacity > 0.01
        Behavior on opacity { NumberAnimation { duration: 260 } }
    }
    onShapeChanged: art.requestPaint()
    onStageChanged: if (up) art.requestPaint()
    // a real picture over the drawn one: the screenshot itself
    ClippingRectangle {
        id: photo
        objectName: "showPicture"
        readonly property var at: ns.cur === "shot" ? Dz.picture(ns.cur, ns.clock, ns.place) : null
        readonly property real k: ns.place.k * (at ? at.s : 1)
        visible: !!at && img.status === Image.Ready && at.a > 0.01
        width: 22 * k; height: 17 * k; radius: 4 * k; opacity: at ? at.a * ns.keep : 0; rotation: at ? at.rot * 57.3 : 0; color: "#f3f5f4"; antialiasing: true
        x: at ? (ns.width - ns.place.w * ns.place.k) / 2 + at.x * ns.place.k - width / 2 : 0; y: at ? at.y * ns.place.k - height / 2 : 0
        Image { id: img; anchors { fill: parent; margins: 1.5 * photo.k } source: ns.cur === "shot" ? ns.d.pic || "" : ""; fillMode: Image.PreserveAspectCrop; asynchronous: true; smooth: true; mipmap: true; sourceSize: Qt.size(480, 0); onStatusChanged: art.requestPaint() }
    }
}
