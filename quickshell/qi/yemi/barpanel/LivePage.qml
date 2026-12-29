// YEMI-Shell: the controls panel's animated page (owner, 2026-12-28; docs/BAR.md): a moving button for each thing, the battery
// below with two small keys, Power and Settings (owner, 2026-12-29). The default (Flags.barControlsAnimated).
import QtQuick
import "../../../singletons" as QsSingletons
import "barpanel.js" as P
import "pictures" as Pictures

Column {
    id: page
    property var model
    property real t: 0
    property bool moving: true
    property bool rises: true                  // the buttons rise one after another; not when a drawer brings them
    property var pull: [0, 0, 0, 0]            // how far each row is behind, from the bottom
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
                order: index; moving: page.moving; rises: page.rises
                pull: page.pull[Math.min(3, Math.ceil(page.keys.split(" ").length / 2) - Math.floor(index / 2))]
                name: P.button(key).name; says: page.model.says[key]; more: P.hint(key, page.model.on[key])
                lit: page.lit[key]; dim: key === "awake" ? 0.55 : key === "quiet" ? 1 : 0.4
                onTapped: page.openTile(tile)
                onHeld: { splash(); page.model.flip(key) }
                Loader { anchors.fill: parent; sourceComponent: page.scenes[tile.key] }
            }
        }
    }
    Item {
        id: foot
        readonly property real key: page.battery ? 68 : (width - 10) / 2      // no battery: the two share the row
        width: page.width; height: 72
        LiveTile {
            id: bat
            readonly property string key: "battery"
            objectName: "tile-battery"
            visible: page.battery
            width: parent.width - 2 * (foot.key + 10); height: 72
            order: 6; moving: page.moving; rises: page.rises; wordsTop: 18
            // only the percentage fits; the rest is on its card, and said by a screen reader
            name: page.model && page.model.on.battery ? "Saver on" : "Battery"; says: page.model ? page.model.battery.pct + "%" : ""
            label: page.model ? "Open the Battery card, " + page.model.says.battery : ""; more: page.model ? P.hint("battery", page.model.on.battery) : ""
            c0: lk.cardTop; c1: Qt.tint(lk.cardBottom, Qt.rgba(lk.good.r, lk.good.g, lk.good.b, 0.2)); deg: 100
            onTapped: page.openTile(bat)
            onHeld: { splash(); page.model.flip("battery") }
            Pictures.BatteryCell { cell: 86; x: parent.width - width - 12; y: 13; t: page.t; moving: page.moving
                                   pct: page.model ? page.model.battery.pct : 0; charging: !!page.model && page.model.battery.charging }
        }
        SmallKey { id: powerKey; readonly property string key: "power"
                   objectName: "powerKey"; label: "Open the Power card: lock, sleep, restart, shut down"; icon: "power"
                   x: parent.width - 2 * width - 10; width: foot.key; height: 72; corner: 22; size: 22; order: 7; rises: page.rises; moving: page.moving; onTapped: page.openTile(powerKey) }
        SmallKey { objectName: "settingsKey"; label: "Open Settings"; icon: "gear"
                   x: parent.width - width; width: foot.key; height: 72; corner: 22; size: 22; order: 8; rises: page.rises; moving: page.moving; onTapped: page.settings() }
    }
}
