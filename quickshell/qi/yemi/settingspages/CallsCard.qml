// YEMI-Shell: Settings → Bar & Island → Pop-ups and calls → Calls and privacy (owner, 2026-12-27). The two call looks are lookalikes of
// rosa/overlays/VoiceView.qml (the real one would listen to Discord from the Settings window). Writes rosa's settings.
import QtQuick
import QtQuick.Layouts
import "../../../look" as Look
import "islandpage.js" as P

Look.Section {
    id: card
    property var config: null
    property bool front: Window.active
    readonly property bool timeOn: get("voiceDuration") === true
    function get(k) { return config ? config.s(k) : undefined }
    component Word: Text { color: card.lk.text; font.family: card.lk.font; font.pixelSize: card.lk.size.md; font.weight: Font.DemiBold; elide: Text.ElideRight }

    RowLayout {
        Layout.fillWidth: true; Layout.margins: 2; Layout.bottomMargin: 8; spacing: 10
        Repeater {
            model: P.CALL_LOOKS
            Rectangle {
                id: tile
                required property var modelData
                readonly property bool classic: modelData.key === "classic"
                readonly property bool on: (card.get("voiceClassic") === true) === classic
                objectName: "call-" + modelData.key
                Layout.fillWidth: true; Layout.preferredWidth: 1; implicitHeight: 124; radius: 16
                color: on ? card.lk.accentSoft : hov.hovered ? card.lk.pillHover : card.lk.stage
                border.width: on || activeFocus ? 2 : 0; border.color: on ? card.lk.accent : card.lk.textDim
                function choose() { card.config.setStyle("voiceClassic", classic) }
                activeFocusOnTab: true
                Keys.onSpacePressed: choose()
                Keys.onReturnPressed: choose()
                Rectangle {
                    x: 10; y: 10; width: parent.width - 20; height: 62; radius: 10
                    gradient: Gradient { orientation: Gradient.Horizontal
                        GradientStop { position: 0; color: Qt.darker(card.lk.accent, 2.4) } GradientStop { position: 1; color: Qt.darker(card.lk.accent, 3.6) } }
                    Rectangle {
                        anchors.centerIn: parent; height: 34; radius: 17; color: "black"; width: tile.classic ? 140 : waveRow.implicitWidth + 58
                        Rectangle { x: 4; y: 4; width: 26; height: 26; radius: 13; color: "#e0484d"; border.width: 2; border.color: "#23a55a"
                            Text { anchors.centerIn: parent; text: "T"; color: "white"; font.family: card.lk.font; font.pixelSize: 13; font.weight: Font.Bold } }
                        Word { visible: tile.classic; anchors.centerIn: parent; text: "14:32"; color: "white"; font.pixelSize: 14 }
                        Text { visible: tile.classic; anchors.right: parent.right; anchors.rightMargin: 10; anchors.verticalCenter: parent.verticalCenter; text: "\u{f03f2}"; color: "#23a55a"; font.family: card.lk.iconFont; font.pixelSize: 18 }
                        Row { id: waveRow; visible: !tile.classic; x: 44; anchors.verticalCenter: parent.verticalCenter; spacing: 3
                            Repeater { model: 5
                                Rectangle { id: bar; required property int index; width: 3; radius: 1.5; color: "#54e57b"; anchors.verticalCenter: parent.verticalCenter
                                    property real beat: 0
                                    height: 6 + 11 * Math.abs(Math.sin(beat + index * 1.1 + 0.6))
                                    NumberAnimation on beat { from: 0; to: Math.PI * 2; duration: 1800; loops: Animation.Infinite; running: card.front && !tile.classic } } }
                            Item { width: 8; height: 1 }
                            Word { anchors.verticalCenter: parent.verticalCenter; text: card.timeOn ? "4:12" : "In call"; color: "#54e57b"; font.pixelSize: 14 } }
                    }
                }
                Word { x: 14; y: 80; text: tile.modelData.label; font.pixelSize: 15; color: tile.on ? card.lk.accent : card.lk.text }
                Word { x: 14; y: 100; width: parent.width - 28; text: tile.modelData.hint; color: card.lk.textDim; font.pixelSize: 13; font.weight: Font.Normal }
                HoverHandler { id: hov; cursorShape: Qt.PointingHandCursor }
                TapHandler { onTapped: tile.choose() }
                Accessible.role: Accessible.RadioButton; Accessible.name: "Call look: " + modelData.label; Accessible.checked: on
            }
        }
    }
    Look.Choice {
        objectName: "callPlace"
        label: "Where a call shows"; note: "Automatic: aside for music"
        options: P.CALL_PLACES; current: card.get("voiceLayout") || "auto"
        onPicked: key => card.config.setStyle("voiceLayout", key)
    }
    Look.SettingRow { label: "Incoming calls"; note: "A ringing call opens on the island"
        checked: card.get("voiceIncoming") === true && card.get("srcCall") === true
        onToggled: on => { card.config.setStyle("voiceIncoming", on); card.config.setStyle("srcCall", on) } }
    Look.SettingRow { label: "Call time"; note: "How long you have been talking"
        checked: card.timeOn; onToggled: on => card.config.setStyle("voiceDuration", on) }
    Look.SettingRow { label: "Call buttons"; note: "Mute, deafen and leave on the open call"
        checked: card.get("voiceControls") === true; onToggled: on => card.config.setStyle("voiceControls", on) }
    Look.SettingRow { label: "Privacy dot"; note: "A dot while an app uses the camera, the microphone or the screen"
        checked: card.get("privacy") === true; onToggled: on => card.config.setStyle("privacy", on) }
}
