// YEMI-Shell: the Wi-Fi card of the bar's controls (owner's pick: the radar; docs/BAR.md). The network in use is the middle,
// the others are dots round it, nearer when stronger; a press on a dot names it below, with its key: Connect, or the password.
import QtQuick
import Quickshell
import Quickshell.Widgets
import "../../../../singletons" as QsSingletons
import "../../notchnet/notchnet.js" as N
import ".."
import "../pictures" as Pictures
import "../barpanel.js" as P
import "../motion.js" as M

Column {
    id: c
    property var model
    property real t: 0
    property bool moving: true
    property real from: 0
    property string chosen: ""
    readonly property var lk: QsSingletons.Look
    readonly property color pale: lk.accentPale
    readonly property bool busy: model.joining !== ""
    readonly property var pick: { for (const n of model.networks) if (!n.active && n.ssid === chosen) return n; return model.wifi }
    readonly property bool asks: !!pick && N.tapAction(pick) === "password" && !busy
    readonly property bool needsKeyboard: asks
    readonly property var spots: { const by = {}; for (const d of P.dots(model.networks.filter(n => !n.active))) by[d.net.ssid] = d; return by }
    function choose(ssid) { chosen = chosen === ssid ? "" : ssid; model.joinError = "" }
    function go(password) { model.join(pick.ssid, password) }
    width: P.INNER; spacing: P.GAP
    Component.onCompleted: model.scan()
    Connections { target: c.model; function onWifiNameChanged() { if (c.model.wifiName === c.chosen) c.chosen = "" } }      // joined: it is the middle now

    Part {
        from: c.from; moving: c.moving
        ClippingRectangle {
            width: P.RADAR.w; height: P.RADAR.h; radius: 20; color: "transparent"
            Plate { anchors.fill: parent }
            Sweep { x: P.RADAR.cx - r; y: P.RADAR.cy - r; r: 120; part: 0.28; turn: 360 * M.phase(c.t, 3.6); color: Qt.rgba(c.lk.accent.r, c.lk.accent.g, c.lk.accent.b, 0.5) }
            Repeater { model: P.RADAR.rings; Pictures.Ring { required property int modelData; cx: P.RADAR.cx; cy: P.RADAR.cy; r: modelData; border.color: Qt.rgba(c.pale.r, c.pale.g, c.pale.b, 0.24) } }
            Repeater {
                model: ScriptModel { values: Object.keys(c.spots) }
                Tap {
                    id: dot
                    required property string modelData
                    property var d: c.spots[modelData] || d      // its last place while it goes
                    readonly property bool on: c.chosen === modelData
                    readonly property real big: d.named ? 14 : 9
                    objectName: "dot-" + modelData
                    x: d.x - width / 2; y: d.y - 13; z: on || hovered ? 2 : d.named ? 1 : 0
                    width: d.named || on ? 88 : 30; height: d.named || on ? 46 : 26; corner: 8
                    moving: c.moving; checked: on
                    label: modelData + ", " + P.netNote(d.net, c.model.joining, "")
                    onTapped: c.choose(modelData)
                    Behavior on x { enabled: c.moving; NumberAnimation { duration: 600; easing.type: Easing.BezierSpline; easing.bezierCurve: M.MOVE } }
                    Behavior on y { enabled: c.moving; NumberAnimation { duration: 600; easing.type: Easing.BezierSpline; easing.bezierCurve: M.MOVE } }
                    Rectangle {
                        width: dot.big + 10; height: width; radius: width / 2; x: (dot.width - width) / 2; y: 13 - height / 2
                        color: dot.on ? "#59ffffff" : Qt.rgba(c.lk.accent.r, c.lk.accent.g, c.lk.accent.b, 0.2)
                        scale: P.ping(360 * M.phase(c.t, 3.6), dot.d.deg)
                        Rectangle { anchors.centerIn: parent; width: dot.big; height: width; radius: width / 2
                                    color: dot.on ? "white" : N.tapAction(dot.d.net) === "password" ? Qt.tint(c.lk.accent, "#99808a90") : c.lk.accent; Behavior on color { ColorAnimation { duration: 200 } } }
                    }
                    Rectangle {
                        visible: dot.d.named || dot.on || dot.hovered
                        x: (dot.width - width) / 2; y: 25; width: Math.min(128, name.implicitWidth + 14); height: 18; radius: 8; color: Qt.rgba(c.lk.stage.r, c.lk.stage.g, c.lk.stage.b, 0.72)
                        Word { id: name; x: 7; width: parent.width - 14; anchors.verticalCenter: parent.verticalCenter; text: dot.modelData; size: 12 }
                    }
                }
            }
            Rectangle {
                readonly property var w: M.hop(c.busy ? M.phase(c.t, 0.7) : 0)
                x: P.RADAR.cx - 24; y: P.RADAR.cy - 24 + w.y; scale: w.scale; width: 48; height: 48; radius: 24
                color: c.model.wifi ? c.lk.accent : c.lk.lit
                Icon { anchors.centerIn: parent; size: 22; line: 2.2; color: c.model.wifi ? c.lk.accentInk : c.lk.text }
            }
        }
    }
    Part {
        order: 1; from: c.from; moving: c.moving
        Plate {
            width: c.width; height: below.height + 28
            Column {
                id: below
                x: 18; y: 14; width: parent.width - 32; spacing: 12
                Item {
                    width: parent.width; height: Math.max(words.height, 36)
                    Column { id: words; anchors.verticalCenter: parent.verticalCenter; width: parent.width - (key.visible ? key.width + 10 : 0); spacing: 3
                        Word { objectName: "wifiName"; width: parent.width; size: 17; text: c.pick ? c.pick.ssid : "Not connected" }
                        Word { objectName: "wifiNote"; width: parent.width; size: 12; strong: false; text: P.netNote(c.pick, c.model.joining, c.pick && !c.pick.active ? c.model.joinError : "") } }
                    Action { id: key; objectName: "wifiKey"; anchors.right: parent.right; anchors.verticalCenter: parent.verticalCenter; moving: c.moving; strong: false
                             visible: !!c.pick && !c.asks && !c.busy; name: c.pick && c.pick.active ? "Disconnect" : "Connect"
                             onTapped: { if (c.pick.active) c.model.leave(); else c.go("") } }
                }
                Loader {                      // asked for once, typed here, handed on and forgotten
                    active: c.asks; visible: active; width: parent.width; height: active ? 38 : 0
                    sourceComponent: Item {
                        Rectangle {
                            width: parent.width - join.width - 8; height: 38; radius: 19; color: c.lk.groove
                            TextInput {
                                id: field
                                objectName: "wifiPassword"
                                x: 16; width: parent.width - 32; anchors.verticalCenter: parent.verticalCenter; clip: true; focus: true
                                echoMode: TextInput.Password; inputMethodHints: Qt.ImhSensitiveData | Qt.ImhNoPredictiveText
                                color: c.lk.text; font.family: c.lk.font; font.pixelSize: 14; selectByMouse: true; selectionColor: c.lk.accent; selectedTextColor: c.lk.accentInk
                                Accessible.name: "Password"; Accessible.passwordEdit: true
                                onAccepted: if (text !== "") c.go(text)
                                Keys.onEscapePressed: c.chosen = ""
                                Component.onCompleted: forceActiveFocus()
                                Word { anchors.verticalCenter: parent.verticalCenter; visible: field.text === ""; text: "Password"; strong: false; color: c.lk.textDim }
                            }
                        }
                        Action { id: join; objectName: "wifiJoin"; anchors.right: parent.right; height: 38; name: "Connect"; moving: c.moving; onTapped: if (field.text !== "") c.go(field.text) }
                    }
                }
            }
        }
    }
}
