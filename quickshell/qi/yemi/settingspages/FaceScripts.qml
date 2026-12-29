// YEMI-Shell: Settings → Bot (owner's drawing, 2026-12-28; docs/BAR.md): what the bot does when
// something happens. Pick what happens, then its steps: an expression and how long it lasts. Play shows the whole script above.
// Everything is kept at once (Flags.islandFaceScripts). Logic, expressions and starting scripts: qi/yemi/notchface/faces.js.
import QtQuick
import QtQuick.Layouts
import QtQuick.Shapes
import "../../../look" as Look
import "../../../singletons" as QsSingletons
import "../notchbot" as Bot
import "../notchbot/bot.js" as B
import "../notchface/faces.js" as F

ColumnLayout {
    id: page
    property bool front: Window.active             // faces move only while the window is in front
    readonly property var lk: QsSingletons.Look
    readonly property var scripts: F.scripts(QsSingletons.Flags.islandFaceScripts)
    property string event: F.EVENTS[0][0]
    property int step: 0
    property bool playing: false
    readonly property var script: scripts[event]
    readonly property var chosen: script.steps[Math.min(step, script.steps.length - 1)]
    spacing: 16

    function stop() { playing = false; next.stop() }
    function play(i) {
        if (i >= script.steps.length) { if (!script.loop) { stop(); return } i = 0 }
        step = i; playing = true; next.interval = script.steps[i][1] * 1000; next.restart()
    }
    Timer { id: next; onTriggered: page.play(page.step + 1) }
    function change(to) { stop(); QsSingletons.Flags.islandFaceScripts = F.save(QsSingletons.Flags.islandFaceScripts, event, to) }
    function pick(event) { stop(); step = 0; page.event = event }

    component Head: Item {
        property string label: ""
        default property alias keys: ends.data
        Layout.fillWidth: true; Layout.leftMargin: 4; implicitHeight: Math.max(18, ends.height)
        Text { anchors.verticalCenter: parent.verticalCenter; width: parent.width - ends.width - 12; text: parent.label; elide: Text.ElideRight
               color: page.lk.textDim; font.family: page.lk.font; font.pixelSize: page.lk.size.sm }
        Row { id: ends; anchors.right: parent.right; spacing: 8 }
    }
    component Name: Text { color: page.lk.text; font.family: page.lk.font; font.pixelSize: 13; font.weight: Font.DemiBold }

    // ── the face, big ──
    Rectangle {
        Layout.fillWidth: true; implicitHeight: 178; radius: 22
        gradient: Gradient { orientation: Gradient.Horizontal
            GradientStop { position: 0; color: Qt.darker(page.lk.accent, 2.4) } GradientStop { position: 1; color: Qt.darker(page.lk.accent, 3.6) } }
        Rectangle {
            anchors.centerIn: parent; width: Math.min(400, parent.width * 0.92); height: 122; radius: 61; color: page.lk.stage
            Bot.BotFace { objectName: "bigFace"; anchors.centerIn: parent; unit: 118 / B.TALL; mood: page.chosen[0]; moving: page.front }
        }
    }

    Look.Section {
        Layout.fillWidth: true
        Head { label: "When this happens" }
        Flow {
            Layout.fillWidth: true; spacing: 8
            Repeater {
                model: F.EVENTS
                Look.Key { required property var modelData; objectName: "event-" + modelData[0]; choice: true
                           label: modelData[1]; lit: page.event === modelData[0]; onPressed: page.pick(modelData[0]) }
            }
        }
        Head {
            Layout.topMargin: 8
            label: "The bot does this"
            Look.Key { objectName: "repeat"; label: "Repeat"; lit: page.script.loop; Accessible.role: Accessible.CheckBox; onPressed: page.change(F.repeat(page.script, !page.script.loop)) }
            Look.Key { objectName: "play"; label: page.playing ? "Stop" : "Play"; lit: true; onPressed: page.playing ? page.stop() : page.play(0) }
        }
        Flow {
            Layout.fillWidth: true; spacing: 10
            Repeater {
                model: page.script.steps.length              // a number: a tile stays the same one while its step changes
                Rectangle {
                    id: tile
                    required property int index
                    readonly property var what: page.script.steps[index] || ["calm", 1]
                    readonly property string name: F.face(what[0]).name
                    readonly property bool on: page.step === index
                    function pick() { page.stop(); page.step = index }
                    objectName: "step-" + index
                    width: 132; height: 122; radius: 18; color: page.lk.stage
                    border.width: 2; border.color: on ? page.lk.accent : "transparent"
                    Rectangle {
                        x: 6; y: 6; width: 120; height: 72; radius: 12; color: page.lk.groove
                        border.width: activeFocus ? 2 : 0; border.color: page.lk.text
                        activeFocusOnTab: true
                        Accessible.role: Accessible.RadioButton; Accessible.checked: tile.on
                        Accessible.name: "Step " + (tile.index + 1) + ", " + tile.name; Accessible.onPressAction: tile.pick()
                        Bot.BotFace { anchors.horizontalCenter: parent.horizontalCenter; y: 4; unit: 0.8; width: implicitWidth; height: 42; mood: tile.what[0]; moving: false }
                        Name { anchors.horizontalCenter: parent.horizontalCenter; y: 48; text: tile.name }
                        HoverHandler { cursorShape: Qt.PointingHandCursor }
                        TapHandler { onTapped: tile.pick() }
                        Keys.onSpacePressed: tile.pick()
                        Keys.onReturnPressed: tile.pick()
                    }
                    component Round: Look.Key { property int by: 1; implicitWidth: 32; implicitHeight: 32; y: 84; color: page.lk.cardBottom
                        label: by < 0 ? "−" : "+"; Accessible.name: (by < 0 ? "Shorter" : "Longer") + ", step " + (tile.index + 1)
                        enabled: F.seconds(tile.what[1] + by) !== tile.what[1]; onPressed: page.change(F.longer(page.script, tile.index, by)) }
                    Round { objectName: "less"; by: -1; x: 6 }
                    Name { objectName: "secs"; anchors.horizontalCenter: parent.horizontalCenter; y: 92; text: tile.what[1] + " s"; font.weight: Font.Medium }
                    Round { objectName: "more"; x: 94 }
                }
            }
            Rectangle {
                id: add
                objectName: "add"
                visible: page.script.steps.length < F.MOST
                function press() { const n = page.script.steps.length; page.change(F.add(page.script)); page.step = n }
                width: 104; height: 122; radius: 18; color: addHov.hovered ? page.lk.line : "transparent"
                activeFocusOnTab: true
                Accessible.role: Accessible.Button; Accessible.name: "Add a step"; Accessible.onPressAction: press()
                Shape {
                    anchors.fill: parent; preferredRendererType: Shape.CurveRenderer
                    ShapePath { strokeWidth: 2; strokeColor: add.activeFocus ? page.lk.accent : page.lk.textFaint; fillColor: "transparent"; strokeStyle: ShapePath.DashLine; dashPattern: [3.5, 3]
                        PathRectangle { x: 1; y: 1; width: 102; height: 120; radius: 17 } }
                }
                Name { anchors.centerIn: parent; text: "Add a step"; color: page.lk.textSoft }
                HoverHandler { id: addHov; cursorShape: Qt.PointingHandCursor }
                TapHandler { onTapped: add.press() }
                Keys.onSpacePressed: press()
                Keys.onReturnPressed: press()
            }
        }
    }

    Look.Section {
        Layout.fillWidth: true
        Head {
            label: "Expression for step " + (page.step + 1)
            Look.Key { objectName: "remove"; label: "Remove step"; enabled: page.script.steps.length > 1
                       onPressed: { page.change(F.remove(page.script, page.step)); page.step = Math.max(0, page.step - 1) } }
        }
        Grid {
            id: grid
            Layout.fillWidth: true
            columns: Math.max(1, Math.floor((width + spacing) / (118 + spacing))); spacing: 8
            readonly property real w: (width - spacing * (columns - 1)) / columns
            Repeater {
                model: F.FACES
                Rectangle {
                    id: one
                    required property var modelData
                    required property int index
                    readonly property bool on: page.chosen[0] === modelData[0]
                    function pick() { page.change(F.setFace(page.script, page.step, modelData[0])) }
                    objectName: "face-" + modelData[0]
                    width: grid.w; height: 76; radius: 16; color: hov.hovered && !on ? page.lk.stage : page.lk.groove
                    border.width: on || activeFocus ? 2 : 0; border.color: on ? page.lk.accent : page.lk.text
                    activeFocusOnTab: true
                    Accessible.role: Accessible.RadioButton; Accessible.name: modelData[1]; Accessible.checked: on; Accessible.onPressAction: pick()
                    Bot.BotFace { anchors.horizontalCenter: parent.horizontalCenter; y: 6; unit: 0.8; width: implicitWidth; height: 42; mood: one.modelData[0]; moving: page.front && (one.on || hov.hovered) }
                    Name { anchors.horizontalCenter: parent.horizontalCenter; y: 49; text: one.modelData[1]; font.weight: Font.Medium }
                    HoverHandler { id: hov; cursorShape: Qt.PointingHandCursor }
                    TapHandler { onTapped: one.pick() }
                    Keys.onSpacePressed: pick()
                    Keys.onReturnPressed: pick()
                }
            }
        }
    }
}
