// YEMI-Shell: the island's Bluetooth card (owner, 2026-12-26), on rosa's page 13. Three looks, all built, one shown
// (Flags.islandBluetoothLook; a Settings switch comes later):
//   device (C, the default): your connected device big with its battery and Disconnect; the switch, your other
//     devices as chips, Scan
//   list (A): Bluetooth on/off and its name; every device with its battery and Connect / Disconnect / Pair
//   tiles (B): one tile per device with a battery ring, connected ones lit; the switch on the last tile
// Devices through Quickshell's Bluetooth (BlueZ); a new device pairs with bluetoothctl pair, trust, connect, like
// the pill's Bluetooth panel. Tests hand in a stand-in (`source`), so they never touch the real Bluetooth.
import QtQuick
import QtQuick.Shapes
import QtQuick.Effects
import Quickshell
import Quickshell.Io
import Quickshell.Bluetooth
import "../islandstyle.js" as ST
import "../notchwidgets" as NW
import "../notchhome/notchhome.js" as NH
import "../notchbt/notchbt.js" as B
import "../../../singletons" as QsSingletons
import "notchnet.js" as N

Item {
    id: bt
    objectName: "notchBluetooth"
    property real u: 1
    property bool shown: visible
    property var source: null                // a stand-in {adapter, devices, pair(address)} for tests
    readonly property string look: N.normBtLook(QsSingletons.Flags.islandBluetoothLook)

    readonly property color blue: "#748ffc"
    readonly property color lit: "#bac8ff"

    // ── what shows ────────────────────────────────────────────────
    readonly property var adapter: source ? source.adapter : (Bluetooth.defaultAdapter || null)
    readonly property bool present: !!adapter
    readonly property bool on: present && !!adapter.enabled
    readonly property bool scanning: present && !!adapter.discovering
    readonly property var list: on ? N.devices(source ? source.devices : (Bluetooth.devices ? Bluetooth.devices.values : [])) : []
    readonly property var main: N.mainDevice(list)
    readonly property var others: list.filter(d => d !== main && d.named)
    readonly property int connectedCount: N.connectedCount(list)
    readonly property string myName: present ? String(adapter.name || adapter.adapterId || "this computer") : ""
    property string pairing: ""              // the address being paired
    property string failed: ""               // the address that would not pair

    function toggle() { if (present) adapter.enabled = !adapter.enabled }
    function scan() {
        if (!on) return;
        adapter.discovering = !adapter.discovering;
        if (adapter.discovering) scanStop.restart(); else scanStop.stop();
    }
    function act(d) {
        if (!d) return;
        failed = "";
        if (d.connected) { if (d.ref && d.ref.disconnect) d.ref.disconnect(); return }
        if (d.paired) { if (d.ref && d.ref.connect) d.ref.connect(); return }
        pair(d.address);
    }
    function pair(address) {
        if (!address || pairing) return;
        pairing = address;
        if (source && source.pair) { source.pair(address); pairing = ""; return }
        pairProc.exec(["sh", "-c", 'timeout 30 bluetoothctl pair "$1" && bluetoothctl trust "$1" && timeout 30 bluetoothctl connect "$1"', "sh", address]);
    }
    function openSettings() {
        Quickshell.execDetached(["bash", Quickshell.shellDir + "/scripts/open-settings.sh", NH.settingsPage("bluetooth")]);
    }
    function actWord(d) { return !d ? "" : d.address === pairing ? "Pairing…" : d.address === failed ? "Try again" : N.action(d) }
    Timer { id: scanStop; interval: 25000; onTriggered: if (bt.present) bt.adapter.discovering = false }
    Timer { id: failClear; interval: 4000; onTriggered: bt.failed = "" }
    Process {
        id: pairProc
        stdout: StdioCollector {}
        stderr: StdioCollector {}
        onExited: code => { var a = bt.pairing; bt.pairing = ""; if (code !== 0) { bt.failed = a; failClear.restart() } }
    }
    // leaving the card stops a scan
    onShownChanged: if (!shown && scanning) { adapter.discovering = false; scanStop.stop() }

    // ── shared pieces ─────────────────────────────────────────────
    component T: Text { color: ST.C.text; font.pixelSize: ST.T.md * bt.u; elide: Text.ElideRight }
    component Dim: T { color: ST.C.textDim; font.pixelSize: ST.T.sm * bt.u }
    component G: Text { font.family: ST.ICON_FONT; color: ST.C.text }
    component Toggle: Rectangle {
        objectName: "btToggle"
        width: 52 * bt.u; height: 30 * bt.u; radius: height / 2
        color: bt.on ? bt.blue : ST.C.track
        opacity: bt.present ? 1 : 0.4
        Behavior on color { ColorAnimation { duration: 160 } }
        Rectangle { width: 24 * bt.u; height: width; radius: width / 2; y: 3 * bt.u; x: bt.on ? parent.width - width - 3 * bt.u : 3 * bt.u; color: "white"
            Behavior on x { NumberAnimation { duration: 160; easing.type: Easing.OutCubic } } }
        TapHandler { onTapped: bt.toggle() }
        HoverHandler { cursorShape: Qt.PointingHandCursor }
    }
    component Chip: Rectangle {
        id: chip
        property string glyph: ""
        property string word: ""
        property string tail: ""
        property bool lit: false
        signal tapped()
        height: 34 * bt.u; radius: height / 2; width: chipRow.implicitWidth + 26 * bt.u
        color: lit ? Qt.rgba(0.45, 0.56, 0.99, 0.22) : chipHov.hovered ? ST.C.pillHover : ST.C.pill
        border.width: lit ? 1 : 0; border.color: bt.blue
        RectangularShadow { anchors.fill: parent; z: -1; radius: parent.radius; offset.y: 2; blur: 8; color: ST.C.shadowSoft }
        Row { id: chipRow; anchors.centerIn: parent; spacing: 7 * bt.u
            G { text: chip.glyph; visible: text !== ""; font.pixelSize: 15 * bt.u; color: chip.lit ? bt.lit : ST.C.text; anchors.verticalCenter: parent.verticalCenter }
            T { text: chip.word; font.weight: Font.DemiBold; anchors.verticalCenter: parent.verticalCenter }
            Dim { text: chip.tail; visible: text !== ""; anchors.verticalCenter: parent.verticalCenter } }
        HoverHandler { id: chipHov; cursorShape: Qt.PointingHandCursor }
        TapHandler { onTapped: chip.tapped() }
    }
    component Button: Rectangle {
        id: btn
        property string word: ""
        property bool primary: true
        property bool onDark: false
        signal tapped()
        height: 28 * bt.u; radius: height / 2; width: Math.max(92 * bt.u, btnText.implicitWidth + 28 * bt.u)
        color: primary ? (btnHov.hovered ? Qt.lighter(bt.blue, 1.1) : bt.blue) : onDark ? Qt.rgba(1, 1, 1, btnHov.hovered ? 0.18 : 0.12) : (btnHov.hovered ? ST.C.pillHover : ST.C.pill)
        T { id: btnText; anchors.centerIn: parent; text: btn.word; color: btn.primary || btn.onDark ? "white" : ST.C.text; font.weight: Font.DemiBold; font.pixelSize: ST.T.sm * bt.u }
        HoverHandler { id: btnHov; cursorShape: Qt.PointingHandCursor }
        TapHandler { onTapped: btn.tapped() }
    }
    // the line under a card when there is nothing to list
    component Empty: Dim {
        text: !bt.present ? "No Bluetooth on this computer" : !bt.on ? "Bluetooth is off" : bt.scanning ? "Looking for devices…" : "No devices yet: tap Scan"
    }

    Loader {
        anchors.fill: parent
        sourceComponent: bt.look === "list" ? listLook : bt.look === "tiles" ? tilesLook : deviceLook
    }

    // ── C: the device (default) ───────────────────────────────────
    Component { id: deviceLook; Item {
        objectName: "btLook-device"
        NW.LiftCard {
            objectName: "btHero"
            u: bt.u; width: parent.width; height: 168 * bt.u; topColor: "#262b4a"; bottomColor: "#171a2c"
            Item { x: 24 * bt.u; y: 24 * bt.u; width: 120 * bt.u; height: width
                Rectangle { anchors.fill: parent; radius: width / 2; color: Qt.rgba(0.45, 0.56, 0.99, bt.main ? 0.18 : 0.08) }
                G { anchors.centerIn: parent; text: bt.main ? B.iconFor(bt.main.icon) : "\u{f00af}"; font.pixelSize: 60 * bt.u; color: bt.main ? "white" : ST.C.textDim } }
            Column { x: 170 * bt.u; y: 26 * bt.u; spacing: 4 * bt.u; width: parent.width - 330 * bt.u
                Dim { text: bt.main ? "CONNECTED" : "BLUETOOTH"; font.letterSpacing: 1.2 * bt.u; font.pixelSize: ST.T.xs * bt.u; color: bt.main ? bt.lit : ST.C.textDim }
                T { objectName: "btMainName"; width: parent.width; text: bt.main ? bt.main.name : !bt.present ? "Not available" : bt.on ? "Nothing connected" : "Bluetooth is off"
                    color: "white"; font.pixelSize: ST.T.d2 * bt.u; font.weight: Font.DemiBold }
                Dim { text: bt.main ? N.kindWord(bt.main.icon) + (bt.connectedCount > 1 ? "  ·  " + (bt.connectedCount - 1) + " more connected" : "")
                                    : bt.on ? "Pick one of your devices below" : bt.present ? "Turn it on below" : "" } }
            Column { visible: !!bt.main && bt.main.battery >= 0; x: 170 * bt.u; y: 112 * bt.u; spacing: 5 * bt.u
                Row { spacing: 6 * bt.u; Dim { text: "Battery" } T { text: bt.main ? bt.main.battery + "%" : ""; font.pixelSize: ST.T.sm * bt.u; font.weight: Font.DemiBold } }
                Rectangle { width: 240 * bt.u; height: 6 * bt.u; radius: height / 2; color: ST.C.track
                    Rectangle { width: parent.width * (bt.main ? bt.main.battery / 100 : 0); height: parent.height; radius: height / 2
                        color: bt.main && bt.main.battery <= 15 ? ST.C.bad : bt.main && bt.main.battery <= 25 ? ST.C.warn : bt.lit } } }
            Button { objectName: "btMainAction"; visible: !!bt.main; primary: false; onDark: true; word: "Disconnect"; width: 116 * bt.u; height: 32 * bt.u
                     x: parent.width - width - 24 * bt.u; y: 26 * bt.u; onTapped: bt.act(bt.main) }
        }
        Item {
            y: 180 * bt.u; width: parent.width; height: parent.height - y
            NW.LiftCard { id: powerCard; u: bt.u; width: 244 * bt.u; height: parent.height
                NW.RaisedKey { objectName: "btPower"; x: 16 * bt.u; anchors.verticalCenter: parent.verticalCenter; size: 36 * bt.u; filled: bt.on; accent: bt.blue; glyph: bt.on ? "\u{f00af}" : "\u{f00b2}"; onPressed: bt.toggle() }
                Column { x: 64 * bt.u; anchors.verticalCenter: parent.verticalCenter
                    T { text: "Bluetooth"; font.weight: Font.DemiBold; font.pixelSize: ST.T.lg * bt.u }
                    Dim { text: !bt.present ? "Not available" : bt.on ? "On  ·  tap to turn off" : "Off  ·  tap to turn on" } } }
            NW.LiftCard { id: othersCard; u: bt.u; x: powerCard.width + 12 * bt.u; width: parent.width - x - 128 * bt.u; height: parent.height
                Dim { x: 16 * bt.u; y: 12 * bt.u; text: bt.main ? "Other devices" : "Your devices" }
                ListView {
                    objectName: "btOthers"
                    x: 14 * bt.u; y: 32 * bt.u; width: parent.width - 28 * bt.u; height: 34 * bt.u
                    orientation: ListView.Horizontal; spacing: 8 * bt.u; clip: true; boundsBehavior: Flickable.StopAtBounds
                    model: bt.others
                    delegate: Chip { required property var modelData; objectName: "btChip-" + modelData.name; glyph: B.iconFor(modelData.icon); lit: modelData.connected
                        word: modelData.name.length > 12 ? modelData.name.slice(0, 11) + "…" : modelData.name
                        tail: modelData.address === bt.pairing ? "pairing…" : modelData.battery >= 0 ? modelData.battery + "%" : !modelData.paired ? "new" : ""
                        onTapped: bt.act(modelData) }
                }
                Empty { visible: bt.others.length === 0; x: 16 * bt.u; y: 40 * bt.u } }
            NW.LiftCard { objectName: "btScanCard"; u: bt.u; x: parent.width - 116 * bt.u; width: 116 * bt.u; height: parent.height
                Column { anchors.centerIn: parent; spacing: 4 * bt.u
                    NW.RaisedKey { objectName: "btScan"; anchors.horizontalCenter: parent.horizontalCenter; size: 32 * bt.u; filled: bt.scanning; accent: bt.blue; glyph: "\u{f0450}"; onPressed: bt.scan() }
                    Dim { anchors.horizontalCenter: parent.horizontalCenter; text: bt.scanning ? "Scanning…" : "Scan"; color: bt.scanning ? bt.lit : ST.C.textDim } } }
        }
    } }

    // ── A: the list ───────────────────────────────────────────────
    Component { id: listLook; Item {
        objectName: "btLook-list"
        NW.LiftCard {
            id: mine
            u: bt.u; width: 250 * bt.u; height: parent.height
            Column { x: 18 * bt.u; y: 18 * bt.u; spacing: 10 * bt.u; width: parent.width - 36 * bt.u
                Row { spacing: 12 * bt.u
                    NW.RaisedKey { size: 48 * bt.u; filled: bt.on; accent: bt.blue; glyph: bt.on ? "\u{f00af}" : "\u{f00b2}"; onPressed: bt.toggle() }
                    Column { anchors.verticalCenter: parent.verticalCenter; spacing: 2 * bt.u
                        T { text: "Bluetooth"; font.pixelSize: ST.T.xl * bt.u; font.weight: Font.DemiBold }
                        Dim { text: !bt.present ? "Not available" : N.adapterLine(bt.on, bt.connectedCount) } } }
                Item { width: 1; height: 4 * bt.u }
                Row { visible: bt.present; spacing: 8 * bt.u; Dim { text: "Visible as"; width: 76 * bt.u } Dim { text: bt.myName; color: ST.C.text; width: 120 * bt.u } }
                Row { visible: bt.on; spacing: 8 * bt.u; Dim { text: "Paired"; width: 76 * bt.u } Dim { text: bt.list.filter(d => d.paired).length + " devices"; color: ST.C.text } }
            }
            Row { x: 18 * bt.u; y: parent.height - 48 * bt.u; spacing: 10 * bt.u
                Toggle { }
                Dim { text: bt.on ? "Bluetooth on" : "Bluetooth off"; color: ST.C.text; anchors.verticalCenter: parent.verticalCenter } }
        }
        NW.LiftCard {
            u: bt.u; x: mine.width + 12 * bt.u; width: parent.width - x; height: parent.height
            Row { x: 18 * bt.u; y: 16 * bt.u; spacing: 8 * bt.u
                T { text: "Devices"; font.weight: Font.DemiBold; font.pixelSize: ST.T.lg * bt.u }
                Dim { text: bt.scanning ? "scanning…" : ""; color: bt.lit; anchors.verticalCenter: parent.verticalCenter } }
            NW.RaisedKey { objectName: "btScan"; x: parent.width - width - 14 * bt.u; y: 10 * bt.u; size: 30 * bt.u; filled: bt.scanning; accent: bt.blue; glyph: "\u{f0450}"; onPressed: bt.scan() }
            Empty { visible: bt.list.length === 0; anchors.centerIn: parent }
            ListView {
                objectName: "btList"
                x: 12 * bt.u; y: 50 * bt.u; width: parent.width - 24 * bt.u; height: parent.height - y - 12 * bt.u
                clip: true; spacing: 4 * bt.u; boundsBehavior: Flickable.StopAtBounds
                model: bt.list
                delegate: Rectangle {
                    required property var modelData
                    objectName: "btRow-" + modelData.name
                    width: ListView.view.width; height: 44 * bt.u; radius: 12 * bt.u
                    color: modelData.connected ? Qt.rgba(0.45, 0.56, 0.99, 0.16) : ST.C.well
                    G { x: 12 * bt.u; anchors.verticalCenter: parent.verticalCenter; text: B.iconFor(modelData.icon); font.pixelSize: 18 * bt.u; color: modelData.connected ? bt.lit : ST.C.text }
                    Column { x: 42 * bt.u; anchors.verticalCenter: parent.verticalCenter; width: parent.width - 150 * bt.u
                        T { width: parent.width; text: modelData.name; font.weight: Font.DemiBold }
                        Dim { text: N.statusLine(modelData); font.pixelSize: ST.T.xs * bt.u; color: modelData.connected ? bt.lit : ST.C.textDim } }
                    Button { objectName: "btRowAction-" + modelData.name; anchors.right: parent.right; anchors.rightMargin: 8 * bt.u; anchors.verticalCenter: parent.verticalCenter
                             word: bt.actWord(modelData); primary: !modelData.connected; onTapped: bt.act(modelData) }
                }
            }
        }
    } }

    // ── B: the tiles ──────────────────────────────────────────────
    Component { id: tilesLook; Item {
        objectName: "btLook-tiles"
        ListView {
            objectName: "btTiles"
            width: parent.width - 160 * bt.u; height: 200 * bt.u
            orientation: ListView.Horizontal; spacing: 12 * bt.u; clip: true; boundsBehavior: Flickable.StopAtBounds
            model: bt.list.filter(d => d.named)
            delegate: NW.LiftCard {
                id: tile
                required property var modelData
                objectName: "btTile-" + modelData.name
                u: bt.u; width: 140 * bt.u; height: 200 * bt.u
                topColor: modelData.connected ? "#3b4370" : ST.C.cardTop; bottomColor: modelData.connected ? "#262b4a" : ST.C.cardBottom
                Item { x: 30 * bt.u; y: 22 * bt.u; width: 80 * bt.u; height: width
                    Shape { anchors.fill: parent; preferredRendererType: Shape.CurveRenderer; visible: tile.modelData.battery >= 0
                        ShapePath { strokeColor: ST.C.track; strokeWidth: 6 * bt.u; fillColor: "transparent"
                            PathAngleArc { centerX: 40 * bt.u; centerY: 40 * bt.u; radiusX: 36 * bt.u; radiusY: radiusX; startAngle: 0; sweepAngle: 360 } }
                        ShapePath { strokeColor: tile.modelData.connected ? bt.lit : "#c9ccd2"; strokeWidth: 6 * bt.u; capStyle: ShapePath.RoundCap; fillColor: "transparent"
                            PathAngleArc { centerX: 40 * bt.u; centerY: 40 * bt.u; radiusX: 36 * bt.u; radiusY: radiusX; startAngle: -90; sweepAngle: 3.6 * Math.max(0, tile.modelData.battery) } } }
                    G { anchors.centerIn: parent; text: B.iconFor(tile.modelData.icon); font.pixelSize: 32 * bt.u; color: tile.modelData.connected ? "white" : ST.C.text } }
                Column { y: 116 * bt.u; width: parent.width; spacing: 3 * bt.u
                    T { width: parent.width - 16 * bt.u; x: 8 * bt.u; horizontalAlignment: Text.AlignHCenter; text: tile.modelData.name; font.pixelSize: ST.T.lg * bt.u; font.weight: Font.DemiBold }
                    Dim { width: parent.width; horizontalAlignment: Text.AlignHCenter; text: N.statusLine(tile.modelData); color: tile.modelData.connected ? bt.lit : ST.C.textDim } }
                Button { x: 20 * bt.u; y: 158 * bt.u; width: 100 * bt.u; height: 26 * bt.u; primary: false; onDark: tile.modelData.connected
                         word: bt.actWord(tile.modelData); onTapped: bt.act(tile.modelData) }
            }
        }
        NW.LiftCard { u: bt.u; width: parent.width - 160 * bt.u; height: 200 * bt.u; visible: bt.list.filter(d => d.named).length === 0
            Empty { anchors.centerIn: parent } }
        NW.LiftCard {
            u: bt.u; x: parent.width - 148 * bt.u; width: 148 * bt.u; height: 200 * bt.u
            Column { anchors.centerIn: parent; spacing: 14 * bt.u
                NW.RaisedKey { objectName: "btPower"; anchors.horizontalCenter: parent.horizontalCenter; size: 52 * bt.u; filled: bt.on; accent: bt.blue; glyph: bt.on ? "\u{f00af}" : "\u{f00b2}"; onPressed: bt.toggle() }
                Toggle { anchors.horizontalCenter: parent.horizontalCenter }
                Dim { anchors.horizontalCenter: parent.horizontalCenter; width: 128 * bt.u; horizontalAlignment: Text.AlignHCenter
                      text: !bt.present ? "Not available" : bt.on ? "On  ·  " + bt.myName : "Off" } }
        }
        Row { y: 214 * bt.u; spacing: 10 * bt.u
            Chip { objectName: "btScanChip"; glyph: "\u{f0450}"; word: bt.scanning ? "Scanning… tap to stop" : "Scan for new devices"; lit: bt.scanning; visible: bt.on; onTapped: bt.scan() }
            Chip { glyph: "\u{f0493}"; word: "Bluetooth settings"; onTapped: bt.openSettings() } }
    } }
}
