// YEMI-Shell: the Display card of the bar's controls (owner's pick: the horizon; docs/BAR.md): the sun stands as high as the
// screen is bright, the slider on the ground; the night light and its warmth below, and four quick levels.
import QtQuick
import QtQuick.Shapes
import QtQuick.Effects
import Quickshell.Widgets
import "../../../../singletons" as QsSingletons
import "../../notchcontrols/notchcontrols.js" as C
import ".."
import "../barpanel.js" as P
import "../motion.js" as M

Column {
    id: c
    property var model
    property real t: 0
    property bool moving: true
    property real from: 0
    readonly property var lk: QsSingletons.Look
    readonly property var sun: P.sun(model.brightness)
    function rgb(v) { return Qt.rgba(v[0], v[1], v[2], 1) }
    width: P.INNER; spacing: P.GAP

    Part {
        from: c.from; moving: c.moving; visible: c.model.lightThere
        ClippingRectangle {
            width: c.width; height: 190; radius: 20; color: "transparent"
            Rectangle { anchors.fill: parent; gradient: Gradient { GradientStop { position: 0; color: c.rgb(P.skyTop(c.model.brightness)) } GradientStop { position: 0.75; color: c.rgb(P.skyLow(c.model.brightness)) } } }
            Rectangle {
                id: sun
                readonly property real glow: M.swing(c.t, 4)
                x: c.sun.x - 27; y: c.sun.y - 27; width: 54; height: 54; radius: 27; color: "#fff3c4"
                Behavior on x { enabled: c.moving; NumberAnimation { duration: 300; easing.type: Easing.OutCubic } }
                Behavior on y { enabled: c.moving; NumberAnimation { duration: 300; easing.type: Easing.OutCubic } }
                RectangularShadow { anchors.fill: parent; z: -1; radius: 27; blur: 34 + 12 * sun.glow; spread: 10 + 6 * sun.glow; color: Qt.rgba(1, 0.82, 0.48, 0.7 + 0.1 * sun.glow) }
            }
            Shape {
                anchors.fill: parent; preferredRendererType: Shape.CurveRenderer
                ShapePath { strokeWidth: -1; fillColor: c.lk.cardTop; PathSvg { path: "M0 146C55 112 113 172 168 138S289 162 344 126V190H0Z" } }
                ShapePath { strokeWidth: -1; fillColor: c.lk.track; PathSvg { path: "M0 170C120 146 224 188 344 160V190H0Z" } }
            }
            Rectangle { anchors.fill: parent; color: "#ff8a3d"; opacity: P.veil(c.model.nightOn, c.model.warmth); Behavior on opacity { NumberAnimation { duration: 400 } } }
            Word { objectName: "brightBig"; x: 18; y: 10; size: 38; text: C.percent(c.model.brightness) + "%"; style: Text.Raised; styleColor: "#80061118" }
            Word { x: 18; y: 57; text: "Brightness"; style: Text.Raised; styleColor: "#80061118" }
            RoundSlider { objectName: "brightSlider"; x: 18; y: parent.height - 40; width: parent.width - 36; label: "Brightness"; c0: "#ffe9b0"; c1: "#ffc857"; value: c.model.brightness; onMoved: v => c.model.setBrightness(v) }
        }
    }
    Part {
        order: 1; from: c.from; moving: c.moving
        Plate {
            width: c.width; height: 70
            Tap {
                objectName: "nightKey"; x: 12; y: 12; width: 46; height: 46; moving: c.moving; checked: c.model.nightOn; label: "Night light"; onTapped: c.model.setNight(!c.model.nightOn)
                Rectangle { anchors.fill: parent; radius: 23; color: c.model.nightOn ? "#ffc98f" : c.lk.lit; Behavior on color { ColorAnimation { duration: 200 } }
                            Icon { anchors.centerIn: parent; name: "moon"; size: 20; color: c.model.nightOn ? "#111111" : c.lk.text } }
            }
            Word { x: 72; y: c.model.nightOn ? 14 : 27; size: 13; text: "Night light" }
            Word { objectName: "nightText"; anchors.right: parent.right; anchors.rightMargin: 16; y: c.model.nightOn ? 14 : 27; size: 13; strong: false; text: c.model.nightOn ? C.kelvinText(C.kelvinOf(c.model.warmth)) : "Off" }
            RoundSlider { objectName: "warmSlider"; visible: c.model.nightOn; x: 72; y: 38; width: parent.width - 88; height: 20; label: "Warmth"; c0: "#ffe2b8"; c1: "#ff9f43"; value: c.model.warmth; onMoved: v => c.model.setWarmth(v) }
        }
    }
    Part {
        order: 2; from: c.from; moving: c.moving; visible: c.model.lightThere
        Row {
            spacing: 8
            Repeater { model: P.LEVELS
                Pick { required property var modelData; objectName: "level-" + modelData.name; width: (c.width - 24) / 4; moving: c.moving; name: modelData.name
                       checked: C.percent(c.model.brightness) === Math.round(modelData.level * 100); onTapped: c.model.setBrightness(modelData.level) } }
        }
    }
}
