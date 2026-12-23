import QtQuick
import QtQuick.Shapes
import "../theme"
import "../lib/wave.js" as Wave

// Wavy progress line in the style of reference card 6 (phone island): the
// played part is a long, soft sine wave in the accent colour that travels
// while `playing` and flattens when paused; it ends in a round dot; the rest
// is a thin flat line.
// Click or drag to seek (`seekRequested(fraction)`).
Item {
    id: root

    property real value: 0              // 0..1
    property bool playing: false
    property color color: Theme.accent
    property real amplitude: 3.2
    property real wavelength: 26
    signal seekRequested(real fraction)

    implicitHeight: 18
    readonly property real shownValue: drag.pressed ? drag.fraction : value
    readonly property real knobX: shownValue * width

    // Amplitude eases to 0 when paused, so the wave settles into a line.
    property real liveAmplitude: playing ? amplitude : 0
    Behavior on liveAmplitude { NumberAnimation { duration: 350; easing.type: Easing.OutCubic } }

    property real phase: 0
    NumberAnimation on phase {
        running: root.playing && root.visible
        from: 0; to: -2 * Math.PI
        duration: 1400
        loops: Animation.Infinite
    }

    // Unplayed track. "flat": a thin flat line (the island's own). "groove" (the NotchBar music card,
    // owner 2026-12-23): a 2 px rounded groove that starts just clear of the dot and fades away towards
    // the end, so the wave stays the one thing that is drawn.
    property string trackStyle: "flat"
    property color trackColor: Theme.text
    Rectangle {
        visible: root.trackStyle !== "groove"
        x: root.knobX
        width: Math.max(0, root.width - root.knobX)
        anchors.verticalCenter: parent.verticalCenter
        height: 2
        radius: 1
        color: Theme.text
        opacity: 0.2
    }
    Rectangle {
        objectName: "waveGroove"
        visible: root.trackStyle === "groove" && width > 2
        x: root.knobX + 9
        width: Math.max(0, root.width - x)
        anchors.verticalCenter: parent.verticalCenter
        height: 2
        radius: 1
        gradient: Gradient {
            orientation: Gradient.Horizontal
            GradientStop { position: 0; color: Qt.rgba(root.trackColor.r, root.trackColor.g, root.trackColor.b, 0.26) }
            GradientStop { position: 0.7; color: Qt.rgba(root.trackColor.r, root.trackColor.g, root.trackColor.b, 0.1) }
            GradientStop { position: 1; color: Qt.rgba(root.trackColor.r, root.trackColor.g, root.trackColor.b, 0.03) }
        }
    }

    Shape {
        anchors.fill: parent
        preferredRendererType: Shape.CurveRenderer
        ShapePath {
            fillColor: "transparent"
            strokeColor: root.color
            strokeWidth: 3
            capStyle: ShapePath.RoundCap
            joinStyle: ShapePath.RoundJoin
            PathSvg {
                path: Wave.wavePath(root.width, root.height, root.shownValue, root.liveAmplitude, root.wavelength, root.phase)
            }
        }
    }

    // Position: a round dot where the wave ends (card 6), a little bigger
    // under the pointer.
    Rectangle {
        objectName: "waveKnob"
        x: root.knobX - width / 2
        anchors.verticalCenter: parent.verticalCenter
        width: drag.containsMouse || drag.pressed ? 13 : 10
        height: width
        radius: width / 2
        color: root.color
        Behavior on width { NumberAnimation { duration: 120 } }
    }

    MouseArea {
        id: drag
        property real fraction: 0
        anchors.fill: parent
        anchors.topMargin: -6
        anchors.bottomMargin: -6
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        function at(x) { return Math.max(0, Math.min(1, x / width)); }
        onPressed: mouse => fraction = at(mouse.x)
        onPositionChanged: mouse => { if (pressed) fraction = at(mouse.x); }
        onReleased: mouse => root.seekRequested(at(mouse.x))
    }
}
