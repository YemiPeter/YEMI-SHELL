// YEMI-Shell: the drawing of a volume or brightness change (level.js), made when it comes and thrown away afterwards: what and how much at
// the left, the strip, the bot at the right.
import QtQuick
import "../../../singletons" as QsSingletons
import "../notchbot" as Bot
import "../notchbot/bot.js" as B
import "../notchosd" as Osd
import "../notchosd/notchosd.js" as O
import "level.js" as L

Item {
    id: row
    property Item host
    readonly property real k: host.h / L.TALL
    readonly property real wide: width / k
    readonly property real mid: B.place(host.notch, wide, L.TALL)
    readonly property var room: L.room(host.notch, wide, mid, host.actor, host.style)
    readonly property real here: host.bot ? host.here : 1
    readonly property real level: L.cl(host.shown)
    readonly property bool light: host.kind === "light"
    readonly property bool boost: host.shown > 1.004
    readonly property color hue: host.muted ? QsSingletons.Look.textFaint : boost ? QsSingletons.Look.warn : light ? "#ffcf6b" : QsSingletons.Look.accent
    readonly property color pale: host.muted ? QsSingletons.Look.textDim : light ? "#fff0c4" : QsSingletons.Look.accentPale
    clip: true

    Item {
        width: row.wide; height: L.TALL
        transform: Scale { xScale: row.k; yScale: row.k }
        Item {
            objectName: "levelWhat"
            opacity: row.here; x: 12 + row.host.notch - 8 * (1 - row.here); width: 22 + number.width; height: L.TALL
            Osd.SunGlyph { visible: row.light; width: 17; height: 17; y: 9.5; level: row.level; tint: row.hue; glow: "#ffc46b" }
            Text { visible: !row.light; y: 18 - height / 2; font.family: "Material Design Icons"; font.pixelSize: 17; color: row.hue; text: O.glyph(row.host.kind === "mic" ? "source" : "sink", row.host.shown, row.host.muted) }
            Text { id: number; objectName: "levelNumber"; x: 22; y: 18 - height / 2; font.pixelSize: 13; font.weight: Font.DemiBold; font.features: { "tnum": 1 }
                color: row.boost && !row.host.muted ? QsSingletons.Look.warn : row.host.muted ? QsSingletons.Look.textDim : QsSingletons.Look.text; text: L.amount(row.host.shown, row.host.muted) }
        }
        Item {
            id: strip
            objectName: "levelStrip"
            readonly property real grow: row.host.still ? 1 : Math.max(row.host.held, L.out(row.host.a / 0.34))
            opacity: row.here; x: row.room.from; y: 13.5; width: row.room.to - row.room.from; height: 9
            Rectangle { width: parent.width; height: 9; radius: 4.5; color: QsSingletons.Look.pill }
            Loader {
                anchors.fill: parent
                sourceComponent: row.host.style === "straw" ? straw : toss
                Component { id: straw; StrawStrip { host: row.host; hue: row.hue; level: row.level; grow: strip.grow; mouth: Qt.point(row.mid - 5 - row.room.from, 9.1) } }
                Component { id: toss; TossStrip { host: row.host; hue: row.hue; pale: row.pale; level: row.level; grow: strip.grow; mouth: row.mid - 7 - row.room.from } }
            }
        }
        Bot.BotFace {
            id: face; objectName: "levelBot"
            readonly property bool own: row.host.leave < L.GO * 0.55
            readonly property var p: row.host.still ? L.bot("toss", 0, 9) : L.bot(row.host.style, row.host.dir, row.host.since)
            visible: row.host.actor
            unit: L.TALL / B.TALL; width: implicitWidth; height: implicitHeight; moving: false
            mood: own || !row.host.rest ? L.mood(row.host.style, row.host.still ? 0 : row.host.dir, row.host.since, row.host.value, row.host.muted) : row.host.rest.mood
            t: !own && row.host.rest ? row.host.rest.t : -1
            x: row.mid - width / 2 + p.x; y: 18 - height / 2 + p.y; rotation: p.turn; scale: p.size
            onMoodChanged: if (!row.host.still && row.host.up) blink.restart()
            NumberAnimation { id: blink; target: face; property: "lids"; from: 0.1; to: 1; duration: 110; easing.type: Easing.OutQuad }
        }
    }
}
