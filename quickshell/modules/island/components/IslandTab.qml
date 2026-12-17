import QtQuick
import "../theme"

// One tab of the expanded view's icon row: a thin line icon, and under the
// selected one a small dot (after the reference shots in ~/Pictures/notch-references,
// screenshots 17-19). No capsule, no highlight behind it.
Item {
    id: root

    signal activated()

    property string icon: ""
    // The tab's name, for screen readers.
    property string text: ""
    property bool selected: false

    implicitWidth: 28
    implicitHeight: 30

    Accessible.role: Accessible.PageTab
    Accessible.name: text

    LineIcon {
        id: glyph
        anchors.horizontalCenter: parent.horizontalCenter
        anchors.top: parent.top
        anchors.topMargin: 4
        name: root.icon
        size: 15
        weight: 1.8
        color: root.selected ? Theme.text : mouse.containsMouse ? Theme.textSecondary : Theme.textTertiary
        scale: mouse.pressed ? 0.85 : 1

        Behavior on color { ColorAnimation { duration: Theme.fadeDuration } }
        Behavior on scale { NumberAnimation { duration: 160; easing.type: Easing.OutCubic } }
    }

    // The active-tab dot.
    Rectangle {
        objectName: "islandTabDot"
        anchors.horizontalCenter: parent.horizontalCenter
        anchors.top: glyph.bottom
        anchors.topMargin: 5
        width: 4
        height: 4
        radius: 2
        color: Theme.text
        opacity: root.selected ? 1 : 0
        scale: root.selected ? 1 : 0.3
        Behavior on opacity { NumberAnimation { duration: 180; easing.type: Easing.OutCubic } }
        Behavior on scale { NumberAnimation { duration: 180; easing.type: Easing.OutCubic } }
    }

    MouseArea {
        id: mouse
        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onClicked: root.activated()
    }
}
