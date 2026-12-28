// YEMI-Shell: the controls panel's animated page (owner, 2026-12-28; docs/BAR.md): a moving button for each thing, the battery
// below with the small key that opens Settings where these buttons are chosen. The default (Flags.barControlsAnimated).
import QtQuick
import "../../../singletons" as QsSingletons
import "barpanel.js" as P
import "pictures" as Pictures

Column {
    id: page
    property var model
    property real t: 0
    property bool moving: true
    signal open(string key, real x, real y)    // where from, in this page
    signal settings()
    readonly property string keys: model ? model.buttons.filter(k => k !== "battery").join(" ") : ""     // a string: the same buttons are not built again
    readonly property bool battery: !!model && model.buttons.indexOf("battery") >= 0
    readonly property var scenes: ({ wifi: wifiScene, bluetooth: btScene, display: sunScene, volume: volScene, awake: cupScene, quiet: moonScene })
    readonly property var lit: model ? ({ wifi: model.wifiOn, bluetooth: model.btOn, display: true, volume: !model.muted, awake: model.awakeOn, quiet: model.quietOn }) : ({})
    function openTile(tile) { const at = tile.mapToItem(page, tile.width / 2, tile.height / 2); page.open(tile.key, at.x, at.y) }
    width: P.INNER; spacing: 10

    Component { id: wifiScene; Pictures.WifiTile { model: page.model; t: page.t; moving: page.moving } }
    Component { id: btScene; Pictures.BluetoothTile { model: page.model; t: page.t } }
    Component { id: sunScene; Pictures.SunTile { model: page.model; t: page.t } }
    Component { id: volScene; Pictures.VolumeTile { model: page.model; t: page.t } }
    Component { id: cupScene; Pictures.AwakeTile { model: page.model; t: page.t } }
    Component { id: moonScene; Pictures.QuietTile { model: page.model; t: page.t } }

    Grid {
        columns: 2; spacing: 10; visible: page.keys !== ""
        Repeater {
            model: page.keys ? page.keys.split(" ") : []
            LiveTile {
                id: tile
                required property string modelData
                required property int index
                readonly property string key: modelData
                objectName: "tile-" + key
                width: (page.width - 10) / 2; height: 124
                order: index; moving: page.moving
                name: P.button(key).name; says: page.model.says[key]; more: P.hint(key, page.model.on[key])
                lit: page.lit[key]; dim: key === "awake" ? 0.55 : key === "quiet" ? 1 : 0.4
                onTapped: page.openTile(tile)
                onHeld: { splash(); page.model.flip(key) }
                Loader { anchors.fill: parent; sourceComponent: page.scenes[tile.key] }
            }
        }
    }
    Item {
        width: page.width; height: 72
        LiveTile {
            id: bat
            readonly property string key: "battery"
            objectName: "tile-battery"
            visible: page.battery
            width: parent.width - 82; height: 72
            order: 6; moving: page.moving; wordsTop: 18
            name: "Battery"; says: page.model ? page.model.says.battery : ""; more: page.model ? P.hint("battery", page.model.on.battery) : ""
            c0: lk.cardTop; c1: Qt.tint(lk.cardBottom, Qt.rgba(lk.good.r, lk.good.g, lk.good.b, 0.2)); deg: 100
            onTapped: page.openTile(bat)
            onHeld: { splash(); page.model.flip("battery") }
            Pictures.BatteryCell { x: parent.width - width - 12; y: 13; t: page.t; moving: page.moving
                                   pct: page.model ? page.model.battery.pct : 0; charging: !!page.model && page.model.battery.charging }
        }
        SettingsKey { x: parent.width - 72; width: 72; height: 72; corner: 22; size: 20; order: 7; rises: true; moving: page.moving; onTapped: page.settings() }
    }
}
