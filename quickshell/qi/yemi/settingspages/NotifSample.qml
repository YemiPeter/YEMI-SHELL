// YEMI-Shell: how a notification arrives, drawn small for Settings (IslandDesignsCard.qml). A lookalike, not the real
// NotifPop: that one would start a second notification listener and the update check inside the Settings window.
import QtQuick
import "../../../singletons" as QsSingletons

Item {
    id: ns
    property string look: "drop"
    readonly property var lk: QsSingletons.Look
    readonly property bool line: look === "glance"
    readonly property bool stack: look === "stack"
    implicitWidth: line ? 340 : 440
    implicitHeight: line ? 40 : stack ? 150 : 124
    component Word: Text { color: ns.lk.text; font.family: ns.lk.font; font.pixelSize: 13; elide: Text.ElideRight }
    component App: Rectangle { width: 34; height: width; radius: width * 0.27; color: "#e0484d"
        Text { anchors.centerIn: parent; text: "WH"; color: "white"; font.family: ns.lk.font; font.pixelSize: parent.width * 0.38; font.weight: Font.DemiBold } }
    Rectangle { visible: ns.line; anchors.fill: parent; radius: 20; color: ns.lk.stage
        App { x: 10; anchors.verticalCenter: parent.verticalCenter; width: 24 }
        Word { x: 44; anchors.verticalCenter: parent.verticalCenter; text: "Tolu: Are we still on for tonight?" }
        Rectangle { anchors.right: parent.right; anchors.rightMargin: 14; anchors.verticalCenter: parent.verticalCenter; width: 8; height: 8; radius: 4; color: ns.lk.accent } }
    Repeater { model: ns.stack ? 2 : 0
        Rectangle { required property int index; z: -index; x: 12 + index * 12; width: ns.width - 2 * x; y: 40; height: 93 + index * 9; radius: 20
            color: ns.lk.cardBottom; opacity: 0.75 - 0.25 * index; border.width: 1; border.color: ns.lk.rim } }
    Rectangle { visible: !ns.line; z: 1; width: parent.width; height: 124; radius: 20; border.width: 1; border.color: ns.lk.rim
        gradient: Gradient { GradientStop { position: 0; color: ns.lk.cardTop } GradientStop { position: 1; color: ns.lk.cardBottom } }
        App { x: 14; y: 14 }
        Word { x: 58; y: 13; text: "Tolu"; font.weight: Font.DemiBold }
        Word { x: 58; y: 31; text: "WhatsApp · now"; color: ns.lk.textDim; font.pixelSize: 11 }
        Row { anchors.right: parent.right; anchors.rightMargin: 14; y: 16; spacing: 6
            Repeater { model: ["\u{f04d2}", "\u{f0150}", "\u{f0156}"]
                Rectangle { required property string modelData; width: 26; height: 26; radius: 13; color: ns.lk.pill
                    Text { anchors.centerIn: parent; text: parent.modelData; color: ns.lk.text; font.family: ns.lk.iconFont; font.pixelSize: 14 } } } }
        Word { x: 14; y: 56; text: "Are we still on for tonight?" }
        Rectangle { x: 14; y: 82; width: parent.width - 100; height: 28; radius: 14; color: ns.lk.well
            Word { x: 14; anchors.verticalCenter: parent.verticalCenter; text: "Reply..."; color: ns.lk.textFaint; font.pixelSize: 12 } }
        Rectangle { anchors.right: parent.right; anchors.rightMargin: 14; y: 82; width: 62; height: 28; radius: 14; color: ns.lk.pill
            Word { anchors.centerIn: parent; text: "Open"; font.pixelSize: 12; font.weight: Font.DemiBold } } }
}
