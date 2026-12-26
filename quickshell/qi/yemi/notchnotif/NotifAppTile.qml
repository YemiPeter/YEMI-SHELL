// YEMI-Shell: an app's icon on a rounded tile (the Notifications page, both looks), or its two letters on
// a steady colour of its own when the app has no icon.
import QtQuick
import QtQuick.Effects
import qs.qi.services
import qs.qi.ui.topbar.statusarea.notifcenter
import "../islandstyle.js" as ST
import "notchnotif.js" as N

Item {
    id: tile
    property string name: ""
    property var sample: null      // one of the app's notifications (for its icon)
    property string iconName: ""   // or the icon itself (the island's pop-up)
    property real s: 30
    property real u: 1
    width: s * u; height: width
    readonly property var tint: N.tint(name)
    RectangularShadow { anchors.fill: parent; radius: width * 0.27; offset.y: 2; blur: 6; color: ST.C.shadowSoft }
    Rectangle { anchors.fill: parent; radius: width * 0.27; border.width: 1; border.color: "#33ffffff"
        gradient: Gradient { GradientStop { position: 0; color: tile.tint[0] } GradientStop { position: 1; color: tile.tint[1] } } }
    Text { anchors.centerIn: parent; visible: !icon.resolvedSource; text: N.initials(tile.name); color: "white"
        font.weight: Font.DemiBold; font.pixelSize: tile.width * 0.38 }
    NotifIcon { id: icon; anchors.fill: parent; anchors.margins: tile.width * 0.12; size: tile.width * 0.76
        icon: tile.iconName !== "" ? tile.iconName : tile.sample ? LayeredIcons.notificationIcon(tile.sample) : ""; appName: tile.name; visible: !!resolvedSource }
}
