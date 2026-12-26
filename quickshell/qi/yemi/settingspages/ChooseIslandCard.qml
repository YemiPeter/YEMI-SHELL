// YEMI-Shell: Settings → Dynamic Island, card 2 "Choose your island" (owner's design, 2026-12-26; page design A). The
// shape as two tiles with a moving picture (Capsule floats under the top edge, Notch is joined to it), the shape on
// other screens (only with two or more screens), the resting look (Clean, Glow), how it opens (Hover, Click), the open island's material (Fade,
// Solid black; Liquid glass later) and its open width and height. Writes rosa's island settings through `config`
// (RosaPage hands in Rosa.IslandConfig; tests a stand-in with s() and setStyle()). Logic in chooseisland.js.
import QtQuick
import QtQuick.Layouts
import Quickshell
import "../../../look" as Look
import "../../../singletons" as QsSingletons
import "chooseisland.js" as K

Look.Section {
    id: card
    objectName: "yemiChooseIsland"
    property var config: null
    property int screens: Quickshell.screens.length
    title: "Choose your island"
    columns: 2
    readonly property var lk: QsSingletons.Look
    function get(name) { return config ? config.s(name) : undefined }
    function set(name, value) { if (config) config.setStyle(name, value) }

    // one loop of the pictures, only while the card shows
    property real t: 0
    NumberAnimation on t { from: 0; to: 1; duration: 2600; loops: Animation.Infinite; running: card.visible }
    readonly property real wave: { var x = t < 0.15 ? 0 : t < 0.45 ? (t - 0.15) / 0.3 : t < 0.7 ? 1 : t < 1.0 ? 1 - (t - 0.7) / 0.3 : 0; return x * x * (3 - 2 * x) }

    // ── the two shapes ──
    Repeater {
        model: [{ key: "island", name: "Capsule", hint: "Floats under the top edge" },
                { key: "notch", name: "Notch", hint: "Joined to the top edge" }]
        Rectangle {
            id: tile
            required property var modelData
            readonly property bool on: K.shape(card.get("surfaceMode")) === modelData.key
            objectName: "shape-" + modelData.key
            Layout.fillWidth: true; implicitHeight: 168; radius: 16
            color: hov.hovered && !on ? card.lk.pill : card.lk.well
            border.width: on ? 2 : 0; border.color: card.lk.accent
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
            Text { x: 14; y: 122; text: tile.modelData.name; color: card.lk.text; font.family: card.lk.font; font.pixelSize: card.lk.size.lg + 1; font.weight: Font.DemiBold }
            Text { x: 14; y: 142; text: tile.modelData.hint; color: card.lk.textDim; font.family: card.lk.font; font.pixelSize: card.lk.size.sm }
            Rectangle { visible: tile.on; anchors.right: parent.right; anchors.rightMargin: 12; y: 124; width: 22; height: 22; radius: 11; color: card.lk.accent
                Text { anchors.centerIn: parent; text: "\u{f012c}"; font.family: card.lk.iconFont; color: card.lk.accentInk; font.pixelSize: 14 } }
            HoverHandler { id: hov; cursorShape: Qt.PointingHandCursor }
            TapHandler { onTapped: card.set("surfaceMode", tile.modelData.key) }
        }
    }

    Look.Choice {
        objectName: "otherScreens"
        Layout.columnSpan: 2; Layout.fillWidth: true
        visible: K.showOtherScreens(card.screens)
        label: "Other screens"; hint: "The island's shape on your other screens"
        options: K.SHAPES
        current: K.shape(card.get("externalSurfaceMode"))
        onPicked: key => card.set("externalSurfaceMode", key)
    }
    Look.Choice {
        objectName: "restingLook"
        Layout.columnSpan: 2; Layout.fillWidth: true
        label: "Resting look"; hint: "Clean: plain black.  Glow: a soft glow, an outline and a little idle animation"
        options: K.RESTING
        current: K.resting(card.get("interactionPreset"))
        onPicked: key => card.set("interactionPreset", K.presetFor(key, card.get("interactionPreset")))
    }

    Look.Choice {
        objectName: "opensOn"
        Layout.columnSpan: 2; Layout.fillWidth: true
        label: "Opens on"; hint: "Hover: rest the pointer on the island to open it, move away to close it"
        options: K.OPENS
        current: K.opensOn(card.get("shelfOpenOnHover"))
        onPicked: key => card.set("shelfOpenOnHover", key === "hover")
    }

    // ── material: three tiles with a sample ──
    Rectangle {
        Layout.columnSpan: 2; Layout.fillWidth: true; implicitHeight: 96; radius: 14; color: card.lk.well
        Text { x: 14; y: 12; text: "Material"; color: card.lk.text; font.family: card.lk.font; font.pixelSize: card.lk.size.md; font.weight: Font.DemiBold }
        Row {
            id: mats
            x: 12; y: 36; spacing: 8
            readonly property real w: (parent.width - 24 - 16) / 3
            Repeater {
                model: K.MATERIALS
                Rectangle {
                    id: mat
                    required property var modelData
                    required property int index
                    readonly property bool on: K.material(card.get("shelfMaterial")) === modelData.key
                    objectName: "material-" + modelData.key
                    width: mats.w; height: 48; radius: 12
                    opacity: modelData.ready ? 1 : 0.55
                    color: on ? card.lk.accentSoft : matHov.hovered && modelData.ready ? card.lk.pillHover : card.lk.pill
                    border.width: on ? 1 : 0; border.color: card.lk.accent
                    Rectangle { x: 10; anchors.verticalCenter: parent.verticalCenter; width: 28; height: 28; radius: 8; border.width: 1; border.color: "#33ffffff"
                        gradient: Gradient {
                            GradientStop { position: 0; color: mat.index === 0 ? Qt.darker(card.lk.accent, 2.6) : mat.index === 1 ? "#000000" : "#7fb6d4ff" }
                            GradientStop { position: 1; color: mat.index === 2 ? "#30ffffff" : "#000000" } } }
                    Column { x: 48; anchors.verticalCenter: parent.verticalCenter
                        Text { text: mat.modelData.label; color: card.lk.text; font.family: card.lk.font; font.pixelSize: card.lk.size.md; font.weight: Font.DemiBold }
                        Text { visible: !mat.modelData.ready; text: "coming later"; color: card.lk.textDim; font.family: card.lk.font; font.pixelSize: card.lk.size.xs } }
                    HoverHandler { id: matHov; cursorShape: mat.modelData.ready ? Qt.PointingHandCursor : Qt.ArrowCursor }
                    TapHandler { enabled: mat.modelData.ready; onTapped: card.set("shelfMaterial", mat.modelData.key) }
                    Accessible.role: Accessible.RadioButton
                    Accessible.name: "Material: " + modelData.label
                    Accessible.checked: on
                }
            }
        }
    }

    // ── the open island's size ──
    Look.Slider {
        objectName: "openWidth"
        label: "Open width"; unit: "px"
        from: K.WIDTH.from; to: K.WIDTH.to; step: K.WIDTH.step
        value: card.get("shelfWidth") || K.WIDTH.from
        onMoved: v => card.set("shelfWidth", v)
    }
    Look.Slider {
        objectName: "openHeight"
        label: "Open height"; unit: "px"
        from: K.HEIGHT.from; to: K.HEIGHT.to; step: K.HEIGHT.step
        value: card.get("shelfHeight") || K.HEIGHT.from
        onMoved: v => card.set("shelfHeight", v)
    }
}
