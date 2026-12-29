// YEMI-Shell: a round key of the music on the island: "pause", "play" or "next".
import QtQuick
import QtQuick.Shapes

Rectangle {
    id: key
    property string glyph: "pause"
    property real there: 1                    // 0 not there yet
    property bool can: true
    property color ink: "white"
    property color ground: "#2b2b2f"
    function press() { flash.restart() }
    property real lit: 0
    NumberAnimation { id: flash; target: key; property: "lit"; from: 1; to: 0; duration: 280; easing.type: Easing.OutCubic }
    height: width; radius: width / 2
    color: Qt.tint(ground, Qt.rgba(ink.r, ink.g, ink.b, 0.3 * lit))
    opacity: there; scale: 0.5 + 0.5 * there
    Shape {
        id: mark
        anchors.centerIn: parent
        width: key.width * 0.42; height: key.width * 0.38
        opacity: key.can ? 1 : 0.35
        preferredRendererType: Shape.CurveRenderer
        readonly property real u: key.width / 100
        ShapePath {
            fillColor: key.ink; strokeColor: key.ink; strokeWidth: 3 * mark.u; joinStyle: ShapePath.RoundJoin
            PathSvg { path: {
                const u = mark.u, n = v => (v * u).toFixed(2);
                return key.glyph === "pause" ? "M" + n(10) + " " + n(2) + "h" + n(7) + "v" + n(34) + "h" + n(-7) + "ZM" + n(25) + " " + n(2) + "h" + n(7) + "v" + n(34) + "h" + n(-7) + "Z"
                    : key.glyph === "play" ? "M" + n(11) + " " + n(2) + "L" + n(37) + " " + n(19) + "L" + n(11) + " " + n(36) + "Z"
                    : "M" + n(4) + " " + n(3) + "L" + n(29) + " " + n(19) + "L" + n(4) + " " + n(35) + "ZM" + n(34) + " " + n(3) + "h" + n(4) + "v" + n(32) + "h" + n(-4) + "Z" } }
        }
    }
}
