// YEMI-Shell: small shared pieces of the Stay awake page (all three looks): the coffee badge, a quick-time pill,
// the big round Start / Stop key with its words. Used as AwakeParts.Badge etc. through `component` types below.
import QtQuick
import QtQuick.Effects
import "../islandstyle.js" as ST
import "notchawake.js" as A
import "../../../singletons" as QsSingletons

QtObject {
    component Badge: Item {
        id: badge
        property real s: 34
        property real u: 1
        width: s * u; height: width
        RectangularShadow { anchors.fill: parent; radius: width / 2; offset.y: 2; blur: 7; color: ST.C.shadowSoft }
        Rectangle { anchors.fill: parent; radius: width / 2
            gradient: Gradient { GradientStop { position: 0; color: "#d8b894" } GradientStop { position: 1; color: "#7c5a3c" } } }
        Text { anchors.centerIn: parent; text: "\u{f0176}"; font.family: ST.ICON_FONT; font.pixelSize: badge.width * 0.55; color: ST.C.ink }
    }
    component Pill: Rectangle {
        id: pill
        property int minutes: 15
        property bool lit: false
        property color tint: "#ffa94d"
        property real u: 1
        signal pressed()
        objectName: "awakePreset-" + minutes
        width: Math.max(52 * u, lbl.implicitWidth + 22 * u); height: 30 * u; radius: height / 2
        color: lit ? tint : (ph.hovered ? QsSingletons.IslandTint.pillHover : QsSingletons.IslandTint.pill)
        RectangularShadow { anchors.fill: parent; z: -1; radius: pill.radius; offset.y: ST.SHADOW.pill.y; blur: ST.SHADOW.pill.blur; color: ST.C.shadowSoft }
        Text { id: lbl; anchors.centerIn: parent; text: A.presetLabel(pill.minutes); font.pixelSize: ST.T.lg * pill.u; font.weight: Font.DemiBold
               color: pill.lit ? ST.C.ink : ST.C.text }
        HoverHandler { id: ph; cursorShape: Qt.PointingHandCursor }
        TapHandler { onTapped: pill.pressed() }
        Accessible.role: Accessible.Button; Accessible.name: "Stay awake " + A.presetWords(minutes)
    }
    component Go: Row {
        id: go
        property bool on: false
        property color tint: "#ffa94d"
        property real u: 1
        property real size: 52
        signal pressed()
        spacing: 12 * u
        Rectangle {
            objectName: go.on ? "awakeStop" : "awakeStart"
            width: go.size * go.u; height: width; radius: width / 2; color: go.tint
            scale: gh.hovered ? 1.06 : 1
            Behavior on scale { NumberAnimation { duration: 120 } }
            RectangularShadow { anchors.fill: parent; z: -1; radius: parent.radius; offset.y: ST.SHADOW.key.y; blur: ST.SHADOW.key.blur; color: ST.C.shadowSoft }
            Text { anchors.centerIn: parent; text: go.on ? "\u{f04db}" : "\u{f040a}"; font.family: ST.ICON_FONT; font.pixelSize: parent.width * 0.48; color: ST.C.ink }
            HoverHandler { id: gh; cursorShape: Qt.PointingHandCursor }
            TapHandler { onTapped: go.pressed() }
            Accessible.role: Accessible.Button; Accessible.name: go.on ? "Stop staying awake" : "Start staying awake"
        }
        Column {
            anchors.verticalCenter: parent.verticalCenter
            Text { text: go.on ? "Stop" : "Start"; color: ST.C.text; font.pixelSize: ST.T.xl * go.u; font.weight: Font.DemiBold }
            Text { text: go.on ? "Let it sleep again" : "Keep it awake"; color: ST.C.textDim; font.pixelSize: ST.T.md * go.u }
        }
    }
}
