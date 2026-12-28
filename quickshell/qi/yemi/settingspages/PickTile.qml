// YEMI-Shell: a tile that is on (lit) or off (dim), with an icon; the whole tile is the button. `tall`: the icon over the name.
import QtQuick
import "../../../singletons" as QsSingletons

Rectangle {
    id: pt
    property string label: ""
    property string glyph: ""
    property color tint: lk.accent
    property bool checked: false
    property bool tall: false
    readonly property alias hovered: hov.hovered
    signal toggled(bool on)
    readonly property var lk: QsSingletons.Look
    implicitHeight: tall ? 82 : 44; radius: 14
    color: checked ? hov.hovered ? Qt.lighter(lk.pillHover, 1.12) : lk.pillHover : hov.hovered ? lk.pill : lk.well
    border.width: activeFocus ? 2 : 0; border.color: Qt.lighter(lk.accent, 1.3)
    Behavior on color { ColorAnimation { duration: 140 } }
    activeFocusOnTab: true
    Accessible.role: Accessible.CheckBox
    Accessible.name: label
    Accessible.checked: checked
    Rectangle {
        id: badge
        x: pt.tall ? (parent.width - width) / 2 : 9; y: pt.tall ? 11 : (parent.height - height) / 2
        width: pt.tall ? 36 : 26; height: width; radius: pt.tall ? 11 : 13
        color: pt.checked ? pt.tint : pt.lk.track
        Behavior on color { ColorAnimation { duration: 140 } }
        Text { anchors.centerIn: parent; text: pt.glyph; font.family: pt.lk.iconFont; font.pixelSize: badge.width * 0.58; color: pt.checked ? pt.lk.ink : pt.lk.textDim }
    }
    Text {
        x: pt.tall ? 2 : 43; y: pt.tall ? 55 : (parent.height - height) / 2; width: pt.tall ? parent.width - 4 : parent.width - 72
        horizontalAlignment: pt.tall ? Text.AlignHCenter : Text.AlignLeft
        text: pt.label; elide: Text.ElideRight; color: pt.checked ? pt.lk.text : pt.lk.textDim
        font.family: pt.lk.font; font.pixelSize: pt.lk.size.md; font.weight: Font.DemiBold
    }
    Text { visible: pt.checked; anchors.right: parent.right; anchors.rightMargin: pt.tall ? 7 : 10; y: pt.tall ? 6 : (parent.height - height) / 2
           text: "\u{f012c}"; font.family: pt.lk.iconFont; font.pixelSize: 14; color: pt.lk.accent }
    HoverHandler { id: hov; cursorShape: Qt.PointingHandCursor }
    TapHandler { onTapped: pt.toggled(!pt.checked) }
    Keys.onSpacePressed: pt.toggled(!pt.checked)
}
