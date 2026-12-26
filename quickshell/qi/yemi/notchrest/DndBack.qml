// YEMI-Shell: behind the resting island while Do Not Disturb is on, look "sky" (owner, 2026-12-26): a night sky, dark at
// the top and violet at the bottom edge, with a few stars that twinkle in steps, clear of the clock, the moon and the
// lights. It sits in rosa's island clip (patch rosawindnd), so it takes the island's shape.
import QtQuick
import "notchrest.js" as R

Item {
    id: db
    property int held: 0
    property int step: 0
    Timer { interval: 1400; repeat: true; running: db.visible; onTriggered: db.step++ }
    Rectangle { anchors.fill: parent
        gradient: Gradient { GradientStop { position: 0; color: "#151233" } GradientStop { position: 0.6; color: "#2b2466" } GradientStop { position: 1; color: "#5f3dc4" } } }
    Repeater {
        model: db.visible ? R.stars(db.width, db.height, db.held) : []
        Rectangle { required property var modelData; required property int index
            objectName: "dndStar"
            x: modelData.x; y: modelData.y; width: modelData.s; height: width; radius: width / 2; color: "white"
            opacity: (db.step + index) % 5 === 0 ? 0.25 : modelData.o }
    }
}
