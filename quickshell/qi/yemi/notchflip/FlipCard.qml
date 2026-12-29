// YEMI-Shell: flip 2 of 4: the inside turns over like a card, round its own middle: the bot on one side, the message on the other.
import QtQuick

Item {
    id: way
    required property Item host
    readonly property bool front: host.a < 45
    width: host.width; height: host.height
    Item {
        id: card
        anchors.fill: parent
        layer.enabled: host.half > 0.001; layer.smooth: true         // drawn as one picture only while it turns, so it is sharp at rest
        transform: Rotation { origin.x: card.width / 2; origin.y: card.height / 2; axis: Qt.vector3d(1, 0, 0); distanceToPlane: 1500; angle: (way.front ? 0 : 180) - 2 * way.host.a }
        Rectangle { visible: way.host.half > 0.001; anchors.fill: parent; anchors.margins: 0.1 * way.host.h; radius: way.host.notch ? 0.34 * way.host.h : height / 2; color: Qt.rgba(1, 1, 1, 0.13 * way.host.half) }
        FlipBot { host: way.host; visible: way.front }
        FlipSay { host: way.host; visible: !way.front }
    }
}
