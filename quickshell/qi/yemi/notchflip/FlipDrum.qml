// YEMI-Shell: flip 4 of 4: a drum: the bot rolls up and out of sight while the message rolls in from below.
import QtQuick

Item {
    id: way
    required property Item host
    readonly property real s: Math.sin(host.a * Math.PI / 180)
    readonly property real c: Math.cos(host.a * Math.PI / 180)
    width: host.width; height: host.height
    Rectangle { anchors.fill: parent; color: Qt.rgba(1, 1, 1, 0.09 * way.host.half) }
    FlipBot { host: way.host; visible: way.c > 0.02; opacity: way.c; y: -way.s * way.height / 2; transform: Scale { origin.y: way.height / 2; yScale: way.c } }
    FlipSay { host: way.host; visible: way.s > 0.02; opacity: way.s; y: way.c * way.height / 2; transform: Scale { origin.y: way.height / 2; yScale: way.s } }
}
