// YEMI-Shell: Settings → Bar & Island → Island → Animations (owner, 2026-12-27): Full, Calm or Minimal in place of rosa's many
// effect switches (islandpage.js says which each one turns off). Each tile moves a small island its own way.
import QtQuick
import QtQuick.Layouts
import "../../../look" as Look
import "islandpage.js" as P

Look.Section {
    id: card
    property var config: null
    property bool front: Window.active
    readonly property string pick: config ? P.motion(k => config.s(k)) : ""
    property bool wide: false
    readonly property bool playing: front && visible
    pad: 12; gap: 10
    Timer { interval: 1500; repeat: true; running: card.playing; onTriggered: card.wide = !card.wide }
    Text {
        objectName: "ownMix"
        visible: !card.pick
        Layout.fillWidth: true; Layout.margins: 6; wrapMode: Text.WordWrap
        text: "You have your own mix now. A pick here replaces it."
        color: card.lk.textDim; font.family: card.lk.font; font.pixelSize: 13
    }
    RowLayout {
        Layout.fillWidth: true; spacing: 10
        Repeater {
            model: P.MOTIONS
            Rectangle {
                id: tile
                required property var modelData
                readonly property bool on: card.pick === modelData.key
                objectName: "motion-" + modelData.key
                Layout.fillWidth: true; Layout.preferredWidth: 1; implicitHeight: 116; radius: 16
                color: on ? card.lk.accentSoft : hov.hovered ? card.lk.pillHover : card.lk.stage
                border.width: on || activeFocus ? 2 : 0; border.color: on ? card.lk.accent : card.lk.textDim
                function choose() { P.motionWrites(modelData.key).forEach(w => card.config.setStyle(w[0], w[1])) }
                activeFocusOnTab: true
                Keys.onSpacePressed: choose()
                Keys.onReturnPressed: choose()
                Rectangle {
                    x: 8; y: 8; width: parent.width - 16; height: 56; radius: 10; clip: true
                    gradient: Gradient { orientation: Gradient.Horizontal
                        GradientStop { position: 0; color: Qt.darker(card.lk.accent, 2.4) } GradientStop { position: 1; color: Qt.darker(card.lk.accent, 3.6) } }
                    Rectangle {
                        anchors.centerIn: parent; height: 24; radius: 12; color: "black"; width: card.wide ? 92 : 48
                        Behavior on width { NumberAnimation { duration: tile.modelData.key === "full" ? 620 : tile.modelData.key === "calm" ? 420 : 160
                            easing.type: tile.modelData.key === "full" ? Easing.OutBack : Easing.OutCubic; easing.overshoot: 3.2 } }
                        Rectangle { visible: tile.modelData.key !== "minimal"; anchors.fill: parent; radius: 12; color: "transparent"; border.width: 1; border.color: card.lk.accent
                            opacity: card.wide ? (tile.modelData.key === "full" ? 0.9 : 0.35) : 0; Behavior on opacity { NumberAnimation { duration: 400 } } }
                    }
                }
                Text { x: 12; y: 71; text: tile.modelData.label; color: tile.on ? card.lk.accent : card.lk.text; font.family: card.lk.font; font.pixelSize: 15; font.weight: Font.DemiBold }
                Text { x: 12; y: 91; width: parent.width - 18; elide: Text.ElideRight; text: tile.modelData.hint; color: card.lk.textDim; font.family: card.lk.font; font.pixelSize: card.lk.size.sm }
                HoverHandler { id: hov; cursorShape: Qt.PointingHandCursor }
                TapHandler { onTapped: tile.choose() }
                Accessible.role: Accessible.RadioButton; Accessible.name: "Animations: " + modelData.label; Accessible.checked: on
            }
        }
    }
}
