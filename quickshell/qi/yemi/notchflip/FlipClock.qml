// YEMI-Shell: flip 3 of 4: a flip clock: the upper half falls over the lower one, with the message on its back.
import QtQuick
import "../../../singletons" as QsSingletons

Item {
    id: way
    required property Item host
    readonly property real a: host.a
    readonly property bool falls: a >= 0.5 && a < 45
    readonly property bool lands: a >= 45 && a < 89.5
    readonly property real middle: height / 2
    width: host.width; height: host.height
    component Half: Item { width: way.width; height: way.middle; clip: true }
    component Flap: Rectangle { property real light; width: way.width; height: way.height; color: Qt.tint(way.host.stage, Qt.rgba(1, 1, 1, light)) }

    Half { FlipBot { host: way.host; visible: way.a < 0.5 } FlipSay { host: way.host; visible: way.a >= 0.5 } }
    Half { y: way.middle; Item { y: -way.middle; FlipBot { host: way.host; visible: way.a < 89.5 } FlipSay { host: way.host; visible: way.a >= 89.5 } } }
    Half {
        id: fall
        visible: way.falls; layer.enabled: visible; layer.smooth: true
        transform: Rotation { origin.x: fall.width / 2; origin.y: fall.height; axis: Qt.vector3d(1, 0, 0); angle: -2 * way.a; distanceToPlane: 6000 }
        Flap { light: 0.05 + 0.13 * way.host.half }
        FlipBot { host: way.host }
    }
    Half {
        id: land
        visible: way.lands; y: way.middle; layer.enabled: visible; layer.smooth: true
        transform: Rotation { origin.x: land.width / 2; axis: Qt.vector3d(1, 0, 0); angle: 180 - 2 * way.a; distanceToPlane: 6000 }
        Item { y: -way.middle; Flap { light: 0.13 * way.host.half } FlipSay { host: way.host } }
    }
    Rectangle { y: way.middle - 1; width: parent.width; height: 2; color: QsSingletons.Look.groove; opacity: way.host.half }          // the seam
}
