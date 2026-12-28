// YEMI-Shell: the bar's one button for Wi-Fi, volume and battery (owner, 2026-12-28; docs/BAR.md): a press opens the controls
// panel (qi/yemi/barpanel), another closes it. Settings, Bar & Island, Background takes the pill away and leaves the icons.
// What it shows and its colours: bar.js. `model` is the panel's own BarModel, so the button and the panel always agree.
import QtQuick
import QtQuick.Shapes
import qs.qi.services
import "../../../singletons" as QsSingletons
import "../barpanel" as Panel
import "bar.js" as B

Item {
    id: key
    property var model: null
    property color barInk: "white"            // the bar's text colour (Settings, Colours)
    property string mode: "auto"
    property bool backed: QsSingletons.Flags.barBackground
    property bool open: false
    readonly property var lk: QsSingletons.Look
    readonly property var paint: B.paint(open, backed, mode, barInk, lk)
    readonly property var link: B.link(model.wired, model.wifiOn, model.wifi ? { strength: model.wifi.pct } : null)
    property color ink: paint.ink
    Behavior on ink { ColorAnimation { duration: ShellMotion.duration(180) } }
    signal pressed()

    implicitWidth: row.implicitWidth + 28; implicitHeight: B.HEIGHT
    Rectangle {
        anchors.fill: parent; radius: height / 2; color: key.paint.back
        Behavior on color { ColorAnimation { duration: ShellMotion.duration(180) } }
    }
    Row {
        id: row
        anchors.centerIn: parent; spacing: 12
        opacity: press.containsMouse ? 0.75 : 1
        Behavior on opacity { NumberAnimation { duration: ShellMotion.duration(120) } }
        Panel.Icon { objectName: "bar-link"; anchors.verticalCenter: parent.verticalCenter; name: key.link.kind; size: 16; line: 2.2; color: key.ink; opacity: key.link.off ? 0.4 : 1 }
        Panel.Icon { objectName: "bar-sound"; anchors.verticalCenter: parent.verticalCenter; name: key.model.muted ? "mute" : "volume"; size: 16; color: key.ink }
        Row {
            objectName: "bar-battery"
            visible: key.model.batteryThere; spacing: 6; anchors.verticalCenter: parent.verticalCenter
            Item {
                width: 22; height: 14; anchors.verticalCenter: parent.verticalCenter
                Shape {                       // drawn in a 26 x 14 box
                    width: 26; height: 14; preferredRendererType: Shape.CurveRenderer
                    transform: [Scale { xScale: 22 / 26; yScale: 22 / 26 }, Translate { y: 14 * (1 - 22 / 26) / 2 }]
                    ShapePath { strokeColor: key.ink; strokeWidth: 1.8; fillColor: "transparent"; PathRectangle { x: 1; y: 1; width: 21; height: 12; radius: 4 } }
                    ShapePath { strokeWidth: -1; fillColor: key.ink; PathRectangle { x: 3.5; y: 3.5; width: B.charge(key.model.battery.pct); height: 7; radius: Math.min(2, width / 2) } }
                    ShapePath { strokeColor: key.ink; strokeWidth: 2; fillColor: "transparent"; capStyle: ShapePath.RoundCap; PathSvg { path: "M24.5 5v4" } }
                }
            }
            Text { text: key.model.battery.pct + "%"; color: key.ink; font.family: key.lk.font; font.pixelSize: 13; font.weight: Font.DemiBold; anchors.verticalCenter: parent.verticalCenter }
        }
    }
    MouseArea { id: press; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor; onClicked: key.pressed() }
    Accessible.role: Accessible.Button
    Accessible.name: B.words(link, model.wifiName, model.muted, model.volume * 100, model.batteryThere ? model.battery.pct : -1)
    Accessible.onPressAction: key.pressed()
}
