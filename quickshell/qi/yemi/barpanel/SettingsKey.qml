// YEMI-Shell: the small key of the controls panel (docs/BAR.md): it opens Settings where the panel's buttons are chosen.
import QtQuick
import "../../../singletons" as QsSingletons
import "motion.js" as M

Tap {
    id: k
    property real size: 20
    property int order: 0
    property bool rises: false
    property real up: rises && moving ? 0 : 1
    objectName: "settingsKey"
    label: "Choose the buttons, in Settings"
    opacity: Math.min(1, up)
    transform: [Scale { origin.x: k.width / 2; origin.y: k.height / 2; xScale: 0.9 + 0.1 * k.up; yScale: xScale }, Translate { y: 16 * (1 - k.up) }]
    SequentialAnimation {
        running: k.rises && k.moving
        PauseAnimation { duration: 30 + k.order * 45 }
        NumberAnimation { target: k; property: "up"; from: 0; to: 1; duration: 460; easing.type: Easing.BezierSpline; easing.bezierCurve: M.RISE }
    }
    Plate { anchors.fill: parent; radius: k.corner; on: k.hovered; Icon { anchors.centerIn: parent; name: "sliders"; size: k.size; color: QsSingletons.Look.text } }
}
