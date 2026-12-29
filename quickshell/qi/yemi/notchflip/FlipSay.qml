// YEMI-Shell: the message's side of a flip, as in the owner's charging picture (docs/ISLAND-PILL.md, rule 3): the battery at the left, the
// name and the line under it, the number at the right. The notch has a small row above it, which stays for a moment when the rest has gone; on
// the capsule the one row itself becomes small.
import QtQuick
import "../../../singletons" as QsSingletons
import "flip.js" as F

Item {
    id: m
    required property Item host
    readonly property real h: host.h
    readonly property real o: host.o
    readonly property bool notch: host.notch
    readonly property var say: host.say
    readonly property var tones: F.TONES[say.tone]
    readonly property real middle: notch ? 1.80 * h : height / 2          // of the large row
    readonly property real large: notch ? Math.min(1, o * 1.6) : 1
    readonly property alias small: smallBattery
    readonly property alias smallNumber: smallPct
    readonly property alias battery: bigBattery
    readonly property alias words: lines
    readonly property alias number: pct
    width: host.width; height: host.height
    component T: Text { font.family: QsSingletons.Look.font; font.features: { "tnum": 1 }; textFormat: Text.PlainText }

    FlipBattery { id: smallBattery; visible: m.notch; h: m.h; x: 0.43 * m.h; y: (m.h - height) / 2; width: 0.84 * m.h; height: 0.41 * m.h; level: m.host.level; tones: m.tones; bolt: m.say.bolt }
    T { id: smallPct; visible: m.notch; x: m.width - 0.46 * m.h - width; y: (m.h - height) / 2; text: m.say.value; color: m.tones.ink; font.weight: Font.Medium; font.pixelSize: 0.44 * m.h }

    FlipBattery {
        id: bigBattery; objectName: "flipBattery"
        h: m.notch ? m.h : F.mix(0.62, 1, m.o) * m.h; framed: m.notch || m.o > 0.35; level: m.host.level; tones: m.tones; bolt: m.say.bolt; opacity: m.large
        width: (m.notch ? 1.64 : F.mix(0.84, 1.64, m.o)) * m.h; height: (m.notch ? 0.9 : F.mix(0.41, 0.9, m.o)) * m.h
        x: (m.notch ? 0.43 : F.mix(0.34, 0.78, m.o)) * m.h; y: m.middle - height / 2
    }
    Column {
        id: lines
        x: (m.notch ? 2.62 : 2.95) * m.h; y: m.middle - height / 2; spacing: 0.06 * m.h
        width: Math.max(0, pct.x - x - 0.3 * m.h)
        opacity: m.host.t < F.SHUT ? Math.min(1, m.o * 1.6) : F.words(m.host.t)
        T { objectName: "flipTitle"; width: parent.width; elide: Text.ElideRight; text: m.say.title; color: QsSingletons.Look.text; font.weight: Font.DemiBold; font.pixelSize: 0.42 * m.h }
        T { objectName: "flipSub"; width: parent.width; elide: Text.ElideRight; text: m.say.sub; color: QsSingletons.Look.textDim; font.pixelSize: 0.34 * m.h }
    }
    T {
        id: pct; objectName: "flipNumber"
        x: m.width - (m.notch ? 0.46 : F.mix(0.36, 0.86, m.o)) * m.h - width; y: m.middle - height / 2; text: m.say.value; color: m.tones.ink; opacity: m.large
        font.weight: m.notch || m.o > 0.5 ? Font.DemiBold : Font.Medium; font.pixelSize: (m.notch ? 0.69 : F.mix(0.44, 0.69, m.o)) * m.h
    }
}
