// From Quickintosh (GPL-3.0-or-later), rosa/overlays/cards/MediaCard.qml @ assembled; see qi/NOTICE.
import QtQuick
import "../../../island-shelf"
Item {
 id:root
 property color tint:"white"
 property var demo:({})
 property bool big:false
 readonly property Item hero:player.hero
 ShelfMedia{id:player;anchors.fill:parent;demo:root.demo}
}
