// YEMI-Shell: the closed island in one situation, with sample content, for Settings (IslandDesignsCard.qml). It draws the island's own
// design (qi/yemi/notchshow), so the picture is the real one; nothing real is read. `notch`: joined to the top edge (flat top) or a
// floating capsule, as the user's island is; a little narrower than the real notch, so that it can be read in a thin strip.
import QtQuick
import "../../../singletons" as QsSingletons
import "../notchshow/designs.js" as Dz
import "../notchshow/draw.js" as A
import "../notchshow/show.js" as S

Item {
    id: fs
    property string kind: "clock"
    property string look: ""
    property bool notch: false
    readonly property var lk: QsSingletons.Look
    readonly property real cut: notch ? 146 : 0
    readonly property var at: { const g = Dz.geometry(notch ? 1 : 0, 0, 1080); g.w -= cut; g.rx -= cut; g.bx -= cut; return g }
    readonly property var samples: ({ clock: { now: new Date(2026, 11, 30, 14, 32) }, timer: { left: 272, total: 600, label: "Tea" }, stopwatch: { ms: 745000, laps: 2, lapAt: 600000 },
        pomodoro: { left: 1122, total: 1500, phase: "work", done: 2, rounds: 4 }, meeting: { at: 1000000240000, now: 1000000000000, title: "Standup", link: "https://meet.google.com/x" },
        record: { secs: 134 }, miccam: { app: "Discord", mic: true }, progress: { src: "copy", name: "holiday.zip", part: 0.64, bytes: 9e6 }, waiting: { count: 3 }, dnd: { held: 3 },
        awake: { left: 2520000, total: 3600000, end: 1000002520000 }, hot: { temp: 86, rpm: 3620 } })
    property var clock: S.start(true)
    implicitWidth: kind === "notif" ? notif.implicitWidth : Math.round(at.w * at.k)
    implicitHeight: kind === "notif" ? notif.implicitHeight : Math.round(at.h * at.k)

    NotifSample { id: notif; visible: fs.kind === "notif"; look: fs.look; width: implicitWidth; height: implicitHeight }

    Canvas {
        id: art
        objectName: "design"
        anchors.fill: parent; visible: fs.kind !== "notif"
        renderTarget: Canvas.Image; renderStrategy: Canvas.Immediate
        readonly property string sort: fs.kind + fs.notch + fs.lk.stage
        onSortChanged: requestPaint()
        onPaint: {
            const c = getContext("2d"), G = fs.at, what = fs.samples[fs.kind]; c.reset(); if (!what) return;
            A.body(fs.lk.stage); c.save(); c.scale(G.k, G.k); A.outline(c, G); c.fillStyle = fs.lk.stage; c.fill(); c.restore();
            Dz.paint(c, fs.kind, S.data(fs.kind, what), fs.clock, G, { easy: false, still: false, stay: false, was: "", roll: 1, pressed: "", botWas: 0 });
        }
    }
    Timer { interval: 80; repeat: true; running: art.visible && fs.visible; onTriggered: { fs.clock = S.step(fs.clock, 0.08, { open: false, leaving: false, still: false }); art.requestPaint() } }
}
