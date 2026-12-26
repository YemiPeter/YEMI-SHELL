// YEMI-Shell: rosa's minute ruler on a sunk well (the Stay awake page, looks A and C): ticks every minute, a
// long one every five with its number, the chosen minute in the middle under a small arrow, the ticks to its
// left lit. Drag it sideways (left for more), tap a spot, scroll, or use the arrow keys; `picked(minutes)`
// says where it stopped. `compact`: the slim strip (no numbers).
import QtQuick
import "../islandstyle.js" as ST
import "notchawake.js" as A
import "../../../singletons" as QsSingletons

Rectangle {
    id: ruler
    property int minutes: 45
    property color tint: "#ffa94d"
    property real u: 1
    property bool compact: false
    signal picked(int minutes)
    radius: ST.R.well * u
    color: QsSingletons.IslandTint.well
    clip: true
    readonly property real pitch: Math.max(7 * u, Math.round(width / 40))
    readonly property int side: Math.ceil(width / (2 * pitch))
    activeFocusOnTab: true
    Accessible.role: Accessible.Slider
    Accessible.name: "Stay awake for"
    Accessible.description: A.length(minutes)
    Keys.onLeftPressed: picked(A.clamp(minutes - 1))
    Keys.onRightPressed: picked(A.clamp(minutes + 1))

    Repeater {
        model: ruler.side * 2 + 1
        Item {
            required property int index
            readonly property int off: index - ruler.side
            readonly property int minute: ruler.minutes + off
            readonly property bool major: minute % 5 === 0
            visible: minute >= A.MIN && minute <= A.MAX
            x: ruler.width / 2 + off * ruler.pitch
            height: ruler.height
            opacity: Math.max(0, 1 - Math.pow(Math.abs(off) / Math.max(1, ruler.side), 2))
            Text {
                visible: parent.major && !ruler.compact
                anchors.horizontalCenter: parent.horizontalCenter; y: 6 * ruler.u
                text: parent.minute; font.pixelSize: ST.T.xs * ruler.u; font.weight: Font.Medium; font.features: { "tnum": 1 }
                color: parent.off === 0 ? ruler.tint : ST.C.textDim
            }
            Rectangle {
                anchors.horizontalCenter: parent.horizontalCenter
                anchors.bottom: parent.bottom; anchors.bottomMargin: (ruler.compact ? 8 : 11) * ruler.u
                width: parent.major ? 2 : 1; radius: 1
                height: Math.max(4 * ruler.u, (ruler.height - (ruler.compact ? 16 : 34) * ruler.u) * (parent.major ? 1 : 0.65))
                color: parent.off <= 0 ? ruler.tint : "#5c5d63"
            }
        }
    }
    Text { anchors.horizontalCenter: parent.horizontalCenter; anchors.bottom: parent.bottom; anchors.bottomMargin: -1
           text: "▲"; font.pixelSize: 9 * ruler.u; color: ruler.tint }
    Rectangle { anchors.fill: parent; radius: parent.radius; color: "transparent"; border.width: ruler.activeFocus ? 1 : 0; border.color: ruler.tint }
    MouseArea {
        anchors.fill: parent
        preventStealing: true
        cursorShape: pressed ? Qt.ClosedHandCursor : Qt.OpenHandCursor
        property real origin: 0
        property int start: 0
        property bool moved: false
        onPressed: m => { origin = m.x; start = ruler.minutes; moved = false; ruler.forceActiveFocus() }
        onPositionChanged: m => { if (!pressed) return; if (Math.abs(m.x - origin) > 3) moved = true; if (moved) ruler.picked(A.rulerDrag(start, m.x - origin, ruler.pitch)) }
        onReleased: m => { if (!moved) ruler.picked(A.rulerTap(ruler.minutes, m.x, width, ruler.pitch)) }
        onWheel: w => { var d = w.angleDelta.y || w.angleDelta.x; if (d) ruler.picked(A.clamp(ruler.minutes + Math.sign(d) * Math.max(1, Math.round(Math.abs(d) / 120)))); w.accepted = true }
    }
}
