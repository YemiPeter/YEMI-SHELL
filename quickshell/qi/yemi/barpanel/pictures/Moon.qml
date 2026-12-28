// YEMI-Shell: the moon of Do not disturb (docs/BAR.md): while it is on, its light dims and comes back, slowly.
import QtQuick
import QtQuick.Effects
import ".."
import "../motion.js" as M

Item {
    id: m
    property real size: 46
    property real t: 0
    property bool on: true
    property color color: "#fff3c4"
    readonly property real dim: on ? M.swing(t, 5) : 0
    width: size; height: size
    opacity: 1 - 0.62 * dim
    Icon { id: face; anchors.fill: parent; name: "moon"; size: m.size; line: 0.01; color: m.color; fill: m.color; layer.enabled: m.on; visible: !m.on }
    MultiEffect { anchors.fill: parent; source: face; visible: m.on; autoPaddingEnabled: true; shadowEnabled: true; shadowColor: m.color; shadowBlur: 1; blurMax: 28; shadowOpacity: 0.75 - 0.6 * m.dim }
}
