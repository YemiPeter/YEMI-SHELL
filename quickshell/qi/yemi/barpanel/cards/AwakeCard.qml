// YEMI-Shell: the Stay awake card of the bar's controls (owner's pick: the cup; docs/BAR.md): as much coffee as there is time
// left. Slide or pick how long; while it runs, a new length counts from now.
import QtQuick
import "../../../../singletons" as QsSingletons
import ".."
import "../pictures" as Pictures
import "../barpanel.js" as P

Column {
    id: c
    property var model
    property real t: 0
    property bool moving: true
    property real from: 0
    readonly property var lk: QsSingletons.Look
    width: P.INNER; spacing: P.GAP

    Part {
        from: c.from; moving: c.moving
        Plate {
            width: c.width; height: 182
            Pictures.Cup { x: 18; y: 14; t: c.t; moving: c.moving; on: c.model.awakeOn; fill: P.cupFill(c.model.endless, c.model.minutes) }
            Column {
                x: 172; width: parent.width - 190; anchors.verticalCenter: parent.verticalCenter
                Word { objectName: "awakeBig"; width: parent.width; size: 30; text: P.awakeBig(c.model.endless, c.model.minutes) }
                Word { objectName: "awakeLine"; width: parent.width; size: 13; strong: false; topPadding: 4; bottomPadding: 14; lineHeight: 1.2; wrapMode: Text.Wrap; text: P.awakeLine(c.model.awakeOn, c.model.awakeUntil) }
                RoundSlider { objectName: "awakeSlider"; width: parent.width; height: 22; label: "How long"; c0: P.MILK; c1: P.COFFEE; step: 1 / (P.STEPS - 1); value: c.model.endless ? 1 : P.awakeSlide(c.model.minutes); onMoved: v => c.model.setSteps(P.slideSteps(v)) }
            }
        }
    }
    Part {
        order: 2; from: c.from; moving: c.moving
        Row { spacing: 8
            Repeater { model: P.TIMES
                Pick { required property var modelData; objectName: "time-" + modelData.steps; width: (c.width - 24) / 4; moving: c.moving; name: modelData.name; tone: P.COFFEE; ink: "#111111"
                       checked: c.model.steps === modelData.steps; onTapped: c.model.setSteps(modelData.steps) } } }
    }
    Part {
        order: 3; from: c.from; moving: c.moving
        Tap { objectName: "awakeKey"; width: c.width; height: 44; moving: c.moving; label: c.model.awakeOn ? "Stop" : "Start"; onTapped: c.model.setAwake(!c.model.awakeOn)
              Rectangle { anchors.fill: parent; radius: 22; color: c.model.awakeOn ? c.lk.lit : P.COFFEE; Behavior on color { ColorAnimation { duration: 200 } } }
              Word { anchors.centerIn: parent; text: parent.parent.label; size: 13; color: c.model.awakeOn ? c.lk.text : "#111111" } }
    }
}
