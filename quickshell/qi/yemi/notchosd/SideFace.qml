// YEMI-Shell: the bar at the screen's edge, after the owner's animation (2026-12-30; measured in side.js): a thick rounded column that fills from
// the bottom with a flat top, and in it, low in the middle, the sun, or the speaker, that grows and shrinks with the level and at the very bottom
// turns into the moon. It is light on the dark part and dark on the fill, cut exactly where the fill ends. No number. SidePill.qml puts it at the edge.
//   level follows the finger: a short step only softens the jumps between two of its positions
import QtQuick
import QtQuick.Effects
import Quickshell.Widgets
import "../../../singletons" as QsSingletons
import "notchosd.js" as O
import "side.js" as S

Item {
    id: face
    objectName: "sideFace"
    property string channel: "sink"
    property real value: 0
    property bool muted: false
    property bool still: false                 // reduce motion, Game mode
    property bool shown: true                  // away from the screen nothing glides
    property real tall: 190
    readonly property real u: tall / S.COLUMN.h
    readonly property string kind: O.kindOf(channel)
    readonly property bool boost: value > 1.004
    readonly property color light: QsSingletons.Look.text
    property real level: S.cl(value)
    Behavior on level { enabled: face.shown && !face.still; NumberAnimation { duration: 90; easing.type: Easing.OutCubic } }
    width: S.COLUMN.w * u; height: tall

    // the sun or the speaker, drawn twice: once for each side of the fill's edge
    component Mark: Loader {
        id: mark
        property color hue
        readonly property bool quiet: face.still || !face.shown
        scale: face.u * S.INSIDE
        sourceComponent: face.kind === "light" ? sun : speaker
        Component { id: sun; SunMark { objectName: "sideSun"; level: face.level; hue: mark.hue; still: mark.quiet } }
        Component { id: speaker; SpeakerMark { objectName: "sideVolume"; level: face.level; mic: face.kind === "mic"; muted: face.muted; hue: mark.hue; still: mark.quiet } }
    }

    RectangularShadow { anchors.fill: column; radius: column.radius; offset.y: 3; blur: 14; color: QsSingletons.Look.shadow }
    Rectangle {
        id: column
        objectName: "sideColumn"
        anchors.fill: parent
        radius: S.COLUMN.r * face.u
        color: QsSingletons.Look.stage
        border.width: 1; border.color: QsSingletons.Look.rim
        ClippingRectangle {
            id: room
            readonly property real edge: S.COLUMN.edge * face.u
            readonly property real markX: width / 2
            readonly property real markY: height - S.FOOT * face.u
            x: edge; y: edge; width: parent.width - 2 * edge; height: parent.height - 2 * edge
            radius: parent.radius - edge; color: "transparent"
            Mark { objectName: "sideMark"; x: room.markX; y: room.markY; hue: face.light }
            Item {
                objectName: "sideFill"
                width: parent.width; height: parent.height * face.level; y: parent.height - height
                clip: true
                Rectangle { objectName: "sideFillColor"; anchors.fill: parent; color: face.muted ? QsSingletons.Look.pillHover : face.boost ? QsSingletons.Look.warn : face.light }
                Mark { objectName: "sideMarkOn"; x: room.markX; y: room.markY - parent.y; hue: face.muted ? face.light : QsSingletons.Look.ink }
            }
        }
    }
}
