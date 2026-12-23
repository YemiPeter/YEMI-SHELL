// From Quickintosh (GPL-3.0-or-later), rosa/overlays/cards/MediaCard.qml @ assembled; see qi/NOTICE.
import QtQuick
import "../../../island-shelf"
import "../../../yemi/notchmusic" as NotchMusic
Item {
 id:root
 property color tint:"white"
 property var demo:({})
 property bool big:false
 readonly property Item hero:player.hero
 NotchMusic.NotchMusic{id:player;anchors.fill:parent} // YEMI-Shell: one media player
}
