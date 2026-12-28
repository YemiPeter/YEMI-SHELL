// YEMI-Shell: the open apps on the left of the bar (owner, 2026-12-28; docs/BAR.md): an icon for each app that is open, the one in
// use lit and with its name. A press goes to the app, pressed again to its next window. Settings, Menu Bar: Open apps, App name;
// Background off takes the strip away and leaves the icons, with a line under the one in use when it has no name.
// What is open: services/RunningApps.qml. Sizes, and what is left out when there are too many: bar.js.
import QtQuick
import QtQuick.Effects
import Quickshell
import qs.qi.services
import "../../../singletons" as QsSingletons
import "bar.js" as B

Item {
    id: strip
    property var apps: null                   // RunningApps: apps, focus(appId)
    property bool shown: true
    property bool backed: QsSingletons.Flags.barBackground
    property bool named: QsSingletons.Flags.barAppName
    property color barInk: "white"            // the bar's text colour (Settings, Colours)
    property string mode: "auto"
    property real room: 600
    readonly property var paint: B.paint(false, backed, mode, barInk, QsSingletons.Look)
    readonly property color ink: paint.ink
    readonly property var byId: { const o = {}; for (const a of apps.apps) o[a.appId] = a; return o }
    readonly property string current: { const a = apps.apps.find(x => x.focused); return a ? a.appId : "" }
    readonly property var fit: B.fit(apps.apps.map(a => a.appId), current, room, named)
    signal pressed()
    function go(id) { strip.pressed(); strip.apps.focus(id) }

    visible: shown && apps.apps.length > 0
    implicitWidth: row.implicitWidth + 2 * B.PAD; implicitHeight: B.HEIGHT
    Rectangle { objectName: "apps-back"; anchors.fill: parent; radius: height / 2; color: strip.paint.back }
    Row {
        id: row
        x: B.PAD; anchors.verticalCenter: parent.verticalCenter; spacing: B.SPACE
        Repeater {
            model: ScriptModel { values: strip.fit.show }      // by id: an icon stays the same item while its app is open
            Item {
                id: cell
                required property string modelData
                readonly property var app: strip.byId[modelData] || null
                readonly property bool on: !!app && app.focused
                readonly property bool open: on && strip.named
                objectName: "app-" + modelData
                width: open ? 46 + name.width : B.APP; height: 28
                clip: true
                Behavior on width { NumberAnimation { duration: ShellMotion.duration(200); easing.type: Easing.OutCubic } }
                Rectangle {
                    objectName: "app-lit"
                    anchors.fill: parent; radius: height / 2
                    color: Qt.alpha(strip.ink, cell.on && strip.backed ? 0.16 : press.containsMouse ? 0.1 : 0)
                    Behavior on color { ColorAnimation { duration: ShellMotion.duration(180) } }
                }
                Image {
                    id: icon
                    objectName: "app-icon"
                    x: 4; anchors.verticalCenter: parent.verticalCenter; width: 22; height: 22
                    sourceSize: Qt.size(44, 44); fillMode: Image.PreserveAspectFit; asynchronous: true
                    source: cell.app && cell.app.icon ? cell.app.icon : ""
                    layer.enabled: !!cell.app && !!cell.app.drawn       // our own black drawings take the ink
                    layer.effect: MultiEffect { brightness: 1; colorization: 1; colorizationColor: strip.ink }
                }
                Image {
                    objectName: "app-generic"
                    visible: icon.status === Image.Null || icon.status === Image.Error
                    anchors.fill: icon; sourceSize: Qt.size(44, 44)
                    source: Qt.resolvedUrl("../../../assets/icons/fluent/app-generic.svg")
                    layer.enabled: true
                    layer.effect: MultiEffect { brightness: 1; colorization: 1; colorizationColor: strip.ink }
                }
                Text {
                    id: name
                    objectName: "app-name"
                    x: 34; anchors.verticalCenter: parent.verticalCenter
                    width: Math.min(implicitWidth, B.NAME); elide: Text.ElideRight; textFormat: Text.PlainText
                    text: cell.app ? cell.app.name : ""
                    color: strip.ink; font.family: QsSingletons.Look.font; font.pixelSize: 13; font.weight: Font.DemiBold
                    opacity: cell.open ? 1 : 0; visible: opacity > 0
                    Behavior on opacity { NumberAnimation { duration: ShellMotion.duration(180) } }
                }
                Rectangle {
                    objectName: "app-line"
                    visible: cell.on && !strip.backed && !strip.named
                    x: 11; y: parent.height - 2; width: 8; height: 2; radius: 1; color: strip.ink
                }
                MouseArea { id: press; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: strip.go(cell.modelData) }
                Accessible.role: Accessible.Button
                Accessible.name: "Go to " + name.text + (on ? ", in use" : "")
                Accessible.onPressAction: strip.go(modelData)
            }
        }
        // more than fit: how many, and a press goes to the first of them
        Item {
            objectName: "apps-more"
            visible: strip.fit.rest.length > 0
            width: B.APP; height: 28
            Text { objectName: "apps-more-text"; anchors.centerIn: parent; text: "+" + strip.fit.rest.length; color: strip.ink; opacity: more.containsMouse ? 1 : 0.75; font.family: QsSingletons.Look.font; font.pixelSize: 12; font.weight: Font.DemiBold }
            MouseArea { id: more; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: strip.go(strip.fit.rest[0]) }
            Accessible.role: Accessible.Button
            Accessible.name: strip.fit.rest.length + " more open apps"
            Accessible.onPressAction: strip.go(strip.fit.rest[0])
        }
    }
}
