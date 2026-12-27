// YEMI-Shell: the closed island in one situation and one design, with sample content, for Settings (IslandDesignsCard.qml).
// It draws the island's own faces (qi/yemi/notchrest), so the picture is the real design; nothing real is read. `notch`: joined to
// the top edge (flat top) or a floating capsule, as the user's island is.
import QtQuick
import Quickshell.Widgets
import "../notchrest" as NR
import "../../../singletons" as QsSingletons

Item {
    id: fs
    property string kind: "clock"
    property string look: "twotone"
    property bool notch: false
    readonly property var lk: QsSingletons.Look
    readonly property color accent: lk.accent
    readonly property date at: new Date(2026, 11, 26, 14, 32)
    implicitWidth: kind === "notif" ? notif.implicitWidth : pill.width
    implicitHeight: kind === "notif" ? notif.implicitHeight : 38

    NotifSample { id: notif; visible: fs.kind === "notif"; look: fs.look; width: implicitWidth; height: implicitHeight }

    ClippingRectangle {
        id: pill
        visible: fs.kind !== "notif"
        width: Math.max(96, (face.item ? face.item.implicitWidth : 0) + 32); height: 38
        color: fs.kind === "music" && fs.look === "glow" ? Qt.tint(fs.lk.stage, "#61ff6a88") : fs.lk.stage
        topLeftRadius: fs.notch ? 0 : 19; topRightRadius: topLeftRadius
        bottomLeftRadius: fs.notch ? 14 : 19; bottomRightRadius: bottomLeftRadius
        Loader { anchors.fill: parent; sourceComponent: fs.backs[fs.kind + "-" + fs.look] || null }
        Loader { id: face; anchors.centerIn: parent; sourceComponent: fs.faces[fs.kind] || null }
    }

    readonly property var faces: ({ clock: clockC, music: musicC, timer: timerC, stopwatch: stopC, pomodoro: pomoC, meeting: meetC, charge: chargeC,
                                    low: lowC, hot: hotC, record: recC, miccam: micC, progress: progC, waiting: waitC, dnd: dndC, awake: awakeC })
    readonly property var backs: ({ "timer-liquid": timerB, "charge-liquid": chargeB, "low-liquid": lowB, "hot-embers": hotB, "dnd-sky": dndB, "awake-coffee": awakeB })

    Component { id: clockC; NR.RestFace { look: fs.look; now: fs.at; accent: fs.accent; well: fs.lk.well } }
    Component { id: musicC; NR.MusicFace { look: fs.look; now: fs.at; accent: fs.accent; playing: true; songTitle: "Blinding Lights"; artist: "The Weeknd"; progress: 0.42 } }
    Component { id: timerC; NR.TimerFace { look: fs.look; now: fs.at; accent: fs.accent; well: fs.lk.well; secsLeft: 272; level: 0.45; name: "Tea" } }
    Component { id: timerB; NR.TimerBack { liquid: true; level: 0.45 } }
    Component { id: stopC; NR.StopwatchFace { look: fs.look; now: fs.at; accent: fs.accent; well: fs.lk.well; secs: 745 } }
    Component { id: pomoC; NR.PomodoroFace { look: fs.look; now: fs.at; accent: fs.accent; secs: 1122; phaseSecs: 1500; done: 2; rounds: 4 } }
    Component { id: meetC; NR.MeetingFace { look: fs.look; title: "Standup"; link: "https://meet.google.com/abc-defg-hij"; nowMs: 1000000000000; startMs: 1000000240000; progress: 0.2 } }
    Component { id: chargeC; NR.ChargeFace { look: fs.look; now: fs.at; accent: fs.accent; pct: 74; secsToFull: 2280 } }
    Component { id: chargeB; NR.ChargeBack { level: 0.74 } }
    Component { id: lowC; NR.ChargeFace { look: fs.look; now: fs.at; accent: fs.accent; mode: "low"; pct: 18; secsToEmpty: 2880 } }
    Component { id: lowB; NR.ChargeBack { level: 0.18; hue: "#ffa94d" } }
    Component { id: hotC; NR.HeatFace { look: fs.look; now: fs.at; accent: fs.accent; temp: 86; rpm: 3620; fanMax: 5800 } }
    Component { id: hotB; NR.HeatBack { temp: 86 } }
    Component { id: recC; NR.RecordFace { look: fs.look; now: fs.at; accent: fs.accent; secs: 134 } }
    Component { id: micC; NR.MicCamFace { look: fs.look; now: fs.at; accent: fs.accent; mic: true; app: "Discord" } }
    Component { id: progC; NR.ProgressFace { look: fs.look; now: fs.at; accent: fs.accent; job: ({ src: "copy", name: "holiday.zip", part: 0.64, bytes: 9 }) } }
    Component { id: waitC; NR.WaitingFace { look: fs.look; now: fs.at; accent: fs.accent; base: fs.lk.stage
        items: [{ app: "Mail", who: "Ada", what: "See you at eight?", icon: "", glyph: "\u{f01ee}" }, { app: "Chat", who: "Sam", what: "Hi", icon: "", glyph: "\u{f0361}" }, { app: "Mail", who: "Ada", what: "Hi", icon: "" }] } }
    Component { id: dndC; NR.DndFace { look: fs.look; now: fs.at; accent: fs.accent; held: 3 } }
    Component { id: dndB; NR.DndBack { held: 3 } }
    Component { id: awakeC; NR.AwakeFace { look: fs.look; now: fs.at; accent: fs.accent; left_ms: 2520000; total: 3600000; end: new Date(2026, 11, 26, 15, 14).getTime() } }
    Component { id: awakeB; NR.AwakeBack { level: 0.7 } }
}
