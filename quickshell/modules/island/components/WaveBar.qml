import QtQuick
import QtQuick.Shapes
import "../theme"
import "../lib/wave.js" as Wave

// Wavy progress line (reference cards 5 and 6): the played part is a sine
// wave in the accent colour that travels while `playing` and flattens when
// paused; the rest is a thin flat line; a round knob marks the position.
// Click or drag to seek (`seekRequested(fraction)`).
Item {
    id: root

    property real value: 0              // 0..1
    property bool playing: false
    property color color: Theme.accent
    property real amplitude: 2.6
    property real wavelength: 15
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

    // Unplayed track.
    Rectangle {
        x: root.knobX
        width: Math.max(0, root.width - root.knobX)
        anchors.verticalCenter: parent.verticalCenter
        height: 3
        radius: 1.5
        color: Theme.text
        opacity: 0.18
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

    // Position knob: a short upright bar, like the references.
    Rectangle {
        objectName: "waveKnob"
        x: root.knobX - width / 2
        anchors.verticalCenter: parent.verticalCenter
        width: drag.containsMouse || drag.pressed ? 5 : 4
        height: drag.containsMouse || drag.pressed ? 16 : 13
        radius: width / 2
        color: Theme.text
        Behavior on height { NumberAnimation { duration: 120 } }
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
