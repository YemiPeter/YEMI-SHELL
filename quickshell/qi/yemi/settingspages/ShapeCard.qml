// YEMI-Shell: Settings → Bar & Island → Island → Shape (owner's design, 2026-12-26): the two shapes with a moving picture (Capsule
// floats under the top edge, Notch is joined to it) and, with two or more screens, the shape on the other ones. Writes the
// island's settings through `config` (tests give a stand-in with s() and setStyle()). Logic in chooseisland.js.
import QtQuick
import QtQuick.Layouts
import "../../../look" as Look
import "chooseisland.js" as K

Look.Section {
    id: card
    property var config: null
    property int screens: 1
    property bool front: Window.active
    columns: 2; pad: 12; gap: 10
    function get(name) { return config ? config.s(name) : undefined }

    // one loop of the pictures, only while the window is in front
    property real t: 0
    NumberAnimation on t { from: 0; to: 1; duration: 2600; loops: Animation.Infinite; running: card.front && card.visible }
    readonly property real wave: { var x = t < 0.15 ? 0 : t < 0.45 ? (t - 0.15) / 0.3 : t < 0.7 ? 1 : t < 1.0 ? 1 - (t - 0.7) / 0.3 : 0; return x * x * (3 - 2 * x) }

    // ── the two shapes ──
    Repeater {
        model: [{ key: "island", name: "Capsule", hint: "Floats under the top edge" },
                { key: "notch", name: "Notch", hint: "Joined to the top edge" }]
        Rectangle {
            id: tile
            required property var modelData
            readonly property bool on: K.shape(card.get("surfaceMode")) === modelData.key
            function pick() { card.config.setStyle("surfaceMode", modelData.key) }
            objectName: "shape-" + modelData.key
            Layout.fillWidth: true; Layout.preferredWidth: 1; implicitHeight: 168; radius: 16
            color: hov.hovered && !on ? card.lk.pillHover : card.lk.stage
            border.width: on || activeFocus ? 2 : 0; border.color: on ? card.lk.accent : card.lk.textDim
            Accessible.role: Accessible.RadioButton
            Accessible.name: "Island shape: " + modelData.name
            Accessible.checked: on
            Rectangle {
                id: screen
                x: 12; y: 12; width: parent.width - 24; height: 100; radius: 10; clip: true
                gradient: Gradient { orientation: Gradient.Horizontal
                    GradientStop { position: 0; color: Qt.darker(card.lk.accent, 3.2) } GradientStop { position: 1; color: "#2a2326" } }
                Rectangle { x: 24; y: 40; width: parent.width - 48; height: 70; radius: 8; color: "#22ffffff"; border.width: 1; border.color: "#18ffffff" }
                readonly property real w: 64 + 70 * card.wave
                readonly property real h: tile.modelData.key === "notch" ? 16 + 20 * card.wave : 16 + 14 * card.wave
                component Playing: Row {
                    spacing: 6; opacity: Math.max(0, card.wave * 1.6 - 0.6)
                    Rectangle { width: 12; height: 12; radius: 4; color: card.lk.accent; anchors.verticalCenter: parent.verticalCenter }
                    Repeater { model: 4; Rectangle { required property int index; width: 3; radius: 1.5; anchors.verticalCenter: parent.verticalCenter
                        height: 4 + 6 * Math.abs(Math.sin(card.t * Math.PI * 6 + index)); color: Qt.lighter(card.lk.accent, 1.3) } }
                }
                Rectangle {
                    visible: tile.modelData.key === "island"
                    anchors.horizontalCenter: parent.horizontalCenter; y: 6
                    width: screen.w; height: screen.h; radius: height / 2; color: "black"
                    Playing { anchors.centerIn: parent }
                }
                Item {
                    visible: tile.modelData.key === "notch"
                    anchors.horizontalCenter: parent.horizontalCenter
                    width: screen.w; height: screen.h
                    Rectangle { anchors.fill: parent; radius: 9; color: "black" }
                    Rectangle { width: parent.width; height: 10; color: "black" }
                    Playing { anchors.horizontalCenter: parent.horizontalCenter; anchors.bottom: parent.bottom; anchors.bottomMargin: 5 }
                }
            }
            Text { x: 14; y: 122; text: tile.modelData.name; color: card.lk.text; font.family: card.lk.font; font.pixelSize: 15; font.weight: Font.DemiBold }
            Text { x: 14; y: 142; text: tile.modelData.hint; color: card.lk.textDim; font.family: card.lk.font; font.pixelSize: 13 }
            Rectangle { visible: tile.on; anchors.right: parent.right; anchors.rightMargin: 12; y: 124; width: 22; height: 22; radius: 11; color: card.lk.accent
                Text { anchors.centerIn: parent; text: "\u{f012c}"; font.family: card.lk.iconFont; color: card.lk.accentInk; font.pixelSize: 14 } }
            HoverHandler { id: hov; cursorShape: Qt.PointingHandCursor }
            TapHandler { onTapped: tile.pick() }
            activeFocusOnTab: true
            Keys.onSpacePressed: pick()
            Keys.onReturnPressed: pick()
        }
    }

    Look.Choice {
        objectName: "otherScreens"
        Layout.columnSpan: 2
        visible: K.showOtherScreens(card.screens)
        label: "Other screens"; note: "The island's shape on your other screens"
        options: K.SHAPES
        current: K.shape(card.get("externalSurfaceMode"))
        onPicked: key => card.config.setStyle("externalSurfaceMode", key)
    }
}
