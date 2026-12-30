// YEMI-Shell: the sun in the bar at the screen's edge (side.js, the owner's animation): the lower the light, the smaller its disc and the shorter
// its rays, down to dots; at the very bottom a bite makes a moon of it, with a small pop. Drawn round its middle, in side.js' pixels.
import QtQuick
import QtQuick.Shapes
import "side.js" as S

Item {
    id: sun
    property real level: 1
    property color hue: "white"
    property bool still: false
    property bool night: false
    readonly property var at: S.sun(level)
    property real moon: night ? 1 : 0
    onLevelChanged: night = S.dark(level, night)
    Component.onCompleted: night = S.dark(level, false)
    Behavior on moon { enabled: !sun.still; NumberAnimation { duration: sun.night ? 300 : 180; easing.type: sun.night ? Easing.OutBack : Easing.OutCubic; easing.overshoot: 1.4 } }

    Repeater {
        model: 8
        Item {
            required property int index
            objectName: "sideRay-" + index
            rotation: index * S.CORNER
            opacity: 1 - Math.min(1, sun.moon * 2)
            Rectangle { x: -S.RAY / 2; y: -sun.at.end; width: S.RAY; height: sun.at.ray; radius: S.RAY / 2; color: sun.hue; antialiasing: true }
        }
    }
    Rectangle { objectName: "sideDisc"; visible: sun.moon <= 0; x: -width / 2; y: -width / 2; width: sun.at.core * 2; height: width; radius: width / 2; color: sun.hue; antialiasing: true }
    Shape {
        objectName: "sideMoon"
        visible: sun.moon > 0
        preferredRendererType: Shape.CurveRenderer
        ShapePath { strokeWidth: -1; fillColor: sun.hue; PathSvg { path: S.moon(sun.moon) } }
    }
}
