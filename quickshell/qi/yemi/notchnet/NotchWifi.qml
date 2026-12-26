// YEMI-Shell: the island's Wi-Fi card (owner, 2026-12-26), on rosa's page 13. Three looks, all built, one shown
// (Flags.islandWifiLook; a Settings switch comes later):
//   radar (B, the default): networks as dots on a sweeping radar, stronger nearer the middle; tap one for
//     Connect / Forget; your connection with Scan, Disconnect and Settings
//   list (A): your network with signal, address and traffic, the Wi-Fi switch; nearby networks, a password row
//   glow (C): your network big with glowing arcs, speed down and up; the switch, saved networks, all networks
// The network through services/Network.qml (Quickshell's Networking and nmcli); band and signal from
// services/NetEvents.qml's probe; the address and traffic from /sys while the card shows. Tests hand in
// stand-ins (`net`, `probe`, `statsSource`), so they never touch the real Wi-Fi.
import QtQuick
import QtQuick.Shapes
import QtQuick.Effects
import Quickshell
import Quickshell.Io
import "../islandstyle.js" as ST
import "../notchwidgets" as NW
import "../notchhome/notchhome.js" as NH
import "../../../services" as QsServices
import "../../../singletons" as QsSingletons
import "notchnet.js" as N

Item {
    id: wifi
    objectName: "notchWifi"
    property real u: 1
    property bool shown: visible
    property var net: QsServices.Network
    property var probe: QsServices.NetEvents.probe
    property bool statsSource: true          // read /sys for the address and traffic (tests turn it off)
    readonly property string look: N.normWifiLook(QsSingletons.Flags.islandWifiLook)

    readonly property color blue: "#4dabf7"
    readonly property color lit: "#a5d8ff"

    // ── what shows ────────────────────────────────────────────────
    readonly property bool on: !!(net && net.wifiEnabled)
    readonly property var list: on && net ? N.networks(net.networks, net.savedNetworks) : []
    readonly property var current: list.length && list[0].active ? list[0] : null
    readonly property var wprobe: probe && probe.wifi ? probe.wifi : null
    readonly property int pct: current ? current.pct : 0
    readonly property string band: wprobe && current && wprobe.ssid === current.ssid ? (wprobe.band || "") : ""
    property string selected: ""             // the network tapped on the radar
    readonly property var picked: { for (var i = 0; i < list.length; i++) if (list[i].ssid === selected) return list[i]; return null }
    property string askFor: ""               // the network whose password row is open
    property string error: ""
    property bool showAll: false             // the glow look's "all networks" list

    function toggle() { if (net) net.enableWifi(!on) }
    function scan() { if (net) net.rescanWifi() }
    function disconnect() { if (net) net.disconnectFromNetwork() }
    function join(ssid, password) { error = ""; if (net) net.connectToNetwork(ssid, password || ""); askFor = "" }
    function forget(ssid) { if (net && net.forgetNetwork) net.forgetNetwork(ssid); if (selected === ssid) selected = "" }
    function tap(n) {
        var a = N.tapAction(n);
        if (a === "disconnect") disconnect();
        else if (a === "join") join(n.ssid, "");
        else if (a === "password") { askFor = askFor === n.ssid ? "" : n.ssid; error = "" }
    }
    function openSettings() {
        Quickshell.execDetached(["bash", Quickshell.shellDir + "/scripts/open-settings.sh", NH.settingsPage("wifi")]);
    }
    Connections {
        target: wifi.net
        ignoreUnknownSignals: true
        function onConnectionFailed(reason) { wifi.error = "Could not join: " + (reason || "try again") }
    }
    // a fresh scan each time the card opens; leaving it closes the password row and the full list
    onShownChanged: { if (shown) scan(); else { askFor = ""; showAll = false; selected = ""; error = "" } }

    // ── address and traffic, each second while the card shows ────
    property var stats: ({ rx: 0, tx: 0, ip: "" })
    property real down: 0                    // bytes per second
    property real up: 0
    readonly property string dev: wprobe && wprobe.device ? wprobe.device : ""
    Process {
        id: reader
        command: ["sh", "-c", 'd="$1"; cat "/sys/class/net/$d/statistics/rx_bytes" "/sys/class/net/$d/statistics/tx_bytes" 2>/dev/null | tr "\\n" " "; ip -4 -o addr show dev "$d" 2>/dev/null | awk "{print \\$4; exit}"', "sh", wifi.dev]
        stdout: StdioCollector { onStreamFinished: {
            var s = N.parseStats(this.text);
            if (wifi.stats.rx > 0 && s.rx >= wifi.stats.rx) { wifi.down = s.rx - wifi.stats.rx; wifi.up = s.tx - wifi.stats.tx }
            wifi.stats = s
        } }
    }
    Timer { interval: 1000; repeat: true; triggeredOnStart: true
        running: wifi.shown && wifi.statsSource && wifi.dev !== "" && wifi.current !== null
        onTriggered: if (!reader.running) reader.running = true }

    // ── shared pieces ─────────────────────────────────────────────
    component T: Text { color: ST.C.text; font.pixelSize: ST.T.md * wifi.u; elide: Text.ElideRight }
    component Dim: T { color: ST.C.textDim; font.pixelSize: ST.T.sm * wifi.u }
    component G: Text { font.family: ST.ICON_FONT; color: ST.C.text }
    component Bars: Row {
        property int n: 0
        property color tint: wifi.lit
        spacing: 2 * wifi.u
        Repeater { model: 4; Rectangle { required property int index; width: 4 * wifi.u; height: (5 + index * 3) * wifi.u; radius: 1.5 * wifi.u
            anchors.bottom: parent.bottom; color: index < parent.n ? parent.tint : ST.C.track } }
    }
    component Toggle: Rectangle {
        property bool onState: wifi.on
        objectName: "wifiToggle"
        width: 52 * wifi.u; height: 30 * wifi.u; radius: height / 2
        color: onState ? wifi.blue : ST.C.track
        Behavior on color { ColorAnimation { duration: 160 } }
        Rectangle { width: 24 * wifi.u; height: width; radius: width / 2; y: 3 * wifi.u; x: parent.onState ? parent.width - width - 3 * wifi.u : 3 * wifi.u; color: "white"
            Behavior on x { NumberAnimation { duration: 160; easing.type: Easing.OutCubic } } }
        TapHandler { onTapped: wifi.toggle() }
        HoverHandler { cursorShape: Qt.PointingHandCursor }
    }
    component Chip: Rectangle {
        id: chip
        property string glyph: ""
        property string word: ""
        property bool lit: false
        signal tapped()
        height: 34 * wifi.u; radius: height / 2; width: chipRow.implicitWidth + 26 * wifi.u
        color: lit ? Qt.rgba(0.30, 0.67, 0.97, 0.22) : chipHov.hovered ? ST.C.pillHover : ST.C.pill
        border.width: lit ? 1 : 0; border.color: wifi.blue
        RectangularShadow { anchors.fill: parent; z: -1; radius: parent.radius; offset.y: 2; blur: 8; color: ST.C.shadowSoft }
        Row { id: chipRow; anchors.centerIn: parent; spacing: 7 * wifi.u
            G { text: chip.glyph; visible: text !== ""; font.pixelSize: 15 * wifi.u; color: chip.lit ? wifi.lit : ST.C.text; anchors.verticalCenter: parent.verticalCenter }
            T { text: chip.word; font.weight: Font.DemiBold; anchors.verticalCenter: parent.verticalCenter } }
        HoverHandler { id: chipHov; cursorShape: Qt.PointingHandCursor }
        TapHandler { onTapped: chip.tapped() }
    }
    component Button: Rectangle {
        id: btn
        property string word: ""
        property bool primary: true
        signal tapped()
        height: 28 * wifi.u; radius: height / 2; width: Math.max(96 * wifi.u, btnText.implicitWidth + 28 * wifi.u)
        color: primary ? (btnHov.hovered ? Qt.lighter(wifi.blue, 1.1) : wifi.blue) : (btnHov.hovered ? ST.C.pillHover : ST.C.pill)
        T { id: btnText; anchors.centerIn: parent; text: btn.word; color: btn.primary ? "white" : ST.C.text; font.weight: Font.DemiBold }
        HoverHandler { id: btnHov; cursorShape: Qt.PointingHandCursor }
        TapHandler { onTapped: btn.tapped() }
    }
    // a password row: the box and Join
    component PasswordRow: Row {
        id: pw
        property string ssid: ""
        spacing: 8 * wifi.u
        Rectangle {
            width: pw.width - joinBtn.width - pw.spacing; height: 28 * wifi.u; radius: 8 * wifi.u
            color: "#17181b"; border.width: 1; border.color: pwField.activeFocus ? wifi.blue : "#3a3b42"
            TextInput {
                id: pwField
                objectName: "wifiPassword"
                anchors.fill: parent; anchors.leftMargin: 10 * wifi.u; anchors.rightMargin: 10 * wifi.u
                verticalAlignment: TextInput.AlignVCenter
                echoMode: TextInput.Password; color: ST.C.text; font.pixelSize: ST.T.md * wifi.u
                clip: true
                Component.onCompleted: forceActiveFocus()
                onAccepted: if (text.length) wifi.join(pw.ssid, text)
                Keys.onEscapePressed: wifi.askFor = ""
            }
            Dim { anchors.left: parent.left; anchors.leftMargin: 10 * wifi.u; anchors.verticalCenter: parent.verticalCenter
                  text: "Password for " + pw.ssid; visible: pwField.text.length === 0 }
        }
        Button { id: joinBtn; objectName: "wifiJoin"; word: "Join"; width: 96 * wifi.u; onTapped: if (pwField.text.length) wifi.join(pw.ssid, pwField.text) }
    }
    // one network in a list
    component NetRow: Rectangle {
        id: row
        property var n: ({})
        readonly property bool asking: wifi.askFor === n.ssid
        objectName: "wifiRow-" + (n.ssid || "")
        height: (asking ? 72 : 38) * wifi.u; radius: 12 * wifi.u
        color: n.active ? Qt.rgba(0.30, 0.67, 0.97, 0.16) : rowHov.hovered ? "#26272c" : ST.C.well
        Behavior on height { NumberAnimation { duration: 140; easing.type: Easing.OutCubic } }
        clip: true
        Item { width: parent.width; height: 38 * wifi.u
            HoverHandler { id: rowHov; cursorShape: Qt.PointingHandCursor }
            TapHandler { onTapped: wifi.tap(row.n) }
            Row { x: 12 * wifi.u; anchors.verticalCenter: parent.verticalCenter; spacing: 10 * wifi.u
                Bars { n: N.bars(row.n.pct); tint: row.n.active ? wifi.lit : "#c9ccd2"; anchors.verticalCenter: parent.verticalCenter }
                T { text: row.n.ssid || ""; width: row.width - 190 * wifi.u; font.weight: row.n.active ? Font.DemiBold : Font.Normal; anchors.verticalCenter: parent.verticalCenter } }
            Row { anchors.right: parent.right; anchors.rightMargin: 12 * wifi.u; anchors.verticalCenter: parent.verticalCenter; spacing: 8 * wifi.u
                Dim { text: N.tag(row.n); color: row.n.active ? wifi.lit : ST.C.textDim; anchors.verticalCenter: parent.verticalCenter }
                G { text: "\u{f033e}"; visible: !!row.n.secure; font.pixelSize: 13 * wifi.u; color: ST.C.textDim; anchors.verticalCenter: parent.verticalCenter } }
        }
        Loader { active: row.asking; x: 12 * wifi.u; y: 38 * wifi.u; width: row.width - 24 * wifi.u
                 sourceComponent: PasswordRow { ssid: row.n.ssid } }
    }
    // the nearby list with its title and scan key (the list look, and the glow look's "all networks")
    component Nearby: NW.LiftCard {
        id: nearby
        property bool back: false
        u: wifi.u
        Row { x: 18 * wifi.u; y: 16 * wifi.u; spacing: 8 * wifi.u
            NW.RaisedKey { visible: nearby.back; size: 26 * wifi.u; filled: false; glyph: "\u{f0141}"; onPressed: wifi.showAll = false; anchors.verticalCenter: parent.verticalCenter }
            T { text: "Nearby"; font.weight: Font.DemiBold; font.pixelSize: ST.T.lg * wifi.u; anchors.verticalCenter: parent.verticalCenter }
            Dim { text: !wifi.on ? "Wi-Fi is off" : wifi.net && wifi.net.scanning ? "scanning…" : wifi.list.length + (wifi.list.length === 1 ? " network" : " networks")
                  color: wifi.net && wifi.net.scanning ? wifi.lit : ST.C.textDim; anchors.verticalCenter: parent.verticalCenter } }
        NW.RaisedKey { objectName: "wifiScan"; x: parent.width - width - 14 * wifi.u; y: 10 * wifi.u; size: 30 * wifi.u; filled: false; glyph: "\u{f0450}"; onPressed: wifi.scan() }
        Dim { visible: wifi.error !== ""; text: wifi.error; color: ST.C.warn; x: 18 * wifi.u; y: parent.height - 24 * wifi.u; width: parent.width - 36 * wifi.u }
        ListView {
            objectName: "wifiList"
            x: 12 * wifi.u; y: 50 * wifi.u; width: parent.width - 24 * wifi.u; height: parent.height - y - (wifi.error ? 30 : 12) * wifi.u
            clip: true; spacing: 4 * wifi.u; boundsBehavior: Flickable.StopAtBounds
            model: wifi.list
            delegate: NetRow { required property var modelData; n: modelData; width: ListView.view.width }
        }
    }

    Loader {
        anchors.fill: parent
        sourceComponent: wifi.look === "list" ? listLook : wifi.look === "glow" ? (wifi.showAll ? allLook : glowLook) : radarLook
    }

    // ── B: the radar (default) ────────────────────────────────────
    Component { id: radarLook; Item {
        objectName: "wifiLook-radar"
        NW.LiftCard {
            id: radarCard
            u: wifi.u; width: 300 * wifi.u; height: parent.height
            Item {
                id: radar
                anchors.fill: parent; clip: true
                readonly property real cx: width / 2
                readonly property real cy: height / 2
                readonly property real r: Math.min(width, height) / 2 - 16 * wifi.u
                Repeater { model: 4; Rectangle { required property int index; anchors.centerIn: parent
                    width: radar.r * 2 * (0.3 + 0.7 * index / 3); height: width; radius: width / 2; color: "transparent"
                    border.width: 1; border.color: Qt.rgba(0.65, 0.85, 1, 0.12 + 0.05 * (3 - index)) } }
                // the sweep
                Shape {
                    objectName: "wifiSweep"
                    anchors.fill: parent; preferredRendererType: Shape.CurveRenderer
                    visible: wifi.on
                    ShapePath { strokeWidth: 0; strokeColor: "transparent"
                        fillGradient: ConicalGradient { centerX: radar.cx; centerY: radar.cy; angle: 0
                            GradientStop { position: 0; color: Qt.rgba(0.30, 0.67, 0.97, 0.45) } GradientStop { position: 0.2; color: "transparent" } }
                        startX: radar.cx; startY: radar.cy
                        PathAngleArc { centerX: radar.cx; centerY: radar.cy; radiusX: radar.r; radiusY: radar.r; startAngle: -72; sweepAngle: 72 }
                        PathLine { x: radar.cx; y: radar.cy } }
                    RotationAnimation on rotation { from: 0; to: 360; duration: 3600; loops: Animation.Infinite; running: wifi.shown && wifi.on }
                }
                // the networks around you (not the one you are on: that is the middle)
                readonly property var dots: wifi.list.filter(n => !n.active).slice(0, 9)
                readonly property var order: N.radarOrder(dots)
                Repeater {
                    model: radar.dots
                    Item {
                        id: dot
                        required property var modelData
                        readonly property var spot: N.radarSpot(modelData.ssid, modelData.pct, radar.r, radar.order.indexOf(modelData.ssid), radar.order.length)
                        readonly property bool chosen: wifi.selected === modelData.ssid
                        objectName: "wifiDot-" + modelData.ssid
                        x: radar.cx + spot.x - width / 2; y: radar.cy + spot.y - 6 * wifi.u
                        width: 76 * wifi.u; height: 34 * wifi.u
                        Rectangle { id: ring; anchors.horizontalCenter: parent.horizontalCenter; y: 0; width: 12 * wifi.u; height: width; radius: width / 2
                            color: dot.chosen ? "white" : dot.modelData.saved ? wifi.lit : "#7f9fbf"
                            Rectangle { anchors.centerIn: parent; width: (dot.chosen ? 26 : 22) * wifi.u; height: width; radius: width / 2; color: "transparent"
                                border.color: Qt.rgba(0.65, 0.85, 1, dot.chosen ? 0.8 : 0.3) } }
                        Dim { anchors.horizontalCenter: parent.horizontalCenter; y: 15 * wifi.u; width: parent.width; horizontalAlignment: Text.AlignHCenter
                              text: dot.modelData.ssid; font.pixelSize: ST.T.xs * wifi.u; color: dot.chosen ? ST.C.text : ST.C.textDim }
                        TapHandler { onTapped: { wifi.selected = dot.chosen ? "" : dot.modelData.ssid; wifi.askFor = ""; wifi.error = "" } }
                        HoverHandler { cursorShape: Qt.PointingHandCursor }
                    }
                }
                NW.RaisedKey { objectName: "wifiCentre"; x: radar.cx - width / 2; y: radar.cy - height / 2; size: 44 * wifi.u
                    filled: wifi.on; accent: wifi.blue; glyph: wifi.on ? "\u{f05a9}" : "\u{f05aa}"; onPressed: wifi.toggle() }
                Dim { visible: wifi.on && wifi.list.length <= (wifi.current ? 1 : 0); anchors.horizontalCenter: parent.horizontalCenter; y: radar.cy + 34 * wifi.u
                      text: wifi.net && wifi.net.scanning ? "Looking…" : "No other networks" }
            }
        }
        // your connection
        NW.LiftCard {
            u: wifi.u; x: radarCard.width + 12 * wifi.u; width: parent.width - x; height: 160 * wifi.u
            Column { x: 20 * wifi.u; y: 20 * wifi.u; spacing: 3 * wifi.u; width: parent.width - 120 * wifi.u
                Dim { text: !wifi.on ? "WI-FI" : wifi.current ? "CONNECTED" : "NOT CONNECTED"; font.letterSpacing: 1.2 * wifi.u; font.pixelSize: ST.T.xs * wifi.u }
                T { objectName: "wifiName"; width: parent.width; text: !wifi.on ? "Wi-Fi is off" : wifi.current ? wifi.current.ssid : "Pick a network"
                    font.pixelSize: ST.T.d1 * wifi.u; font.weight: Font.DemiBold }
                Dim { text: wifi.current ? [wifi.band, N.signalWord(wifi.pct), wifi.stats.ip].filter(s => s).join("  ·  ")
                                         : wifi.on ? "Tap a dot on the radar" : "Turn it on to see networks" } }
            Toggle { x: parent.width - width - 20 * wifi.u; y: 22 * wifi.u }
            Row { x: 20 * wifi.u; y: parent.height - 56 * wifi.u; spacing: 10 * wifi.u
                Chip { objectName: "wifiScanChip"; glyph: "\u{f0450}"; word: "Scan"; visible: wifi.on; onTapped: wifi.scan() }
                Chip { objectName: "wifiDisconnect"; glyph: "\u{f05aa}"; word: "Disconnect"; visible: !!wifi.current; onTapped: wifi.disconnect() }
                Chip { glyph: "\u{f0493}"; word: "Settings"; onTapped: wifi.openSettings() } }
        }
        // the network tapped on the radar
        NW.LiftCard {
            objectName: "wifiPicked"
            u: wifi.u; x: radarCard.width + 12 * wifi.u; y: 172 * wifi.u; width: parent.width - x; height: parent.height - y
            Dim { visible: !wifi.picked; anchors.centerIn: parent; text: wifi.error || (wifi.on ? "Tap a network on the radar to join it" : "")
                  color: wifi.error ? ST.C.warn : ST.C.textDim }
            Row { visible: !!wifi.picked; x: 20 * wifi.u; y: 14 * wifi.u; spacing: 8 * wifi.u
                G { text: wifi.picked && wifi.picked.secure ? "\u{f033e}" : "\u{f05a9}"; font.pixelSize: 14 * wifi.u; color: wifi.lit; anchors.verticalCenter: parent.verticalCenter }
                T { text: wifi.picked ? wifi.picked.ssid : ""; font.weight: Font.DemiBold; font.pixelSize: ST.T.lg * wifi.u; anchors.verticalCenter: parent.verticalCenter }
                Dim { text: wifi.picked ? "·  " + [N.signalWord(wifi.picked.pct), wifi.picked.saved ? "saved" : wifi.picked.secure ? "needs a password" : "open"].join("  ·  ") : ""
                      anchors.verticalCenter: parent.verticalCenter } }
            Row { visible: !!wifi.picked && wifi.askFor !== wifi.selected; x: 20 * wifi.u; y: 44 * wifi.u; spacing: 10 * wifi.u
                Button { objectName: "wifiConnect"; word: "Connect"; width: 120 * wifi.u; onTapped: wifi.tap(wifi.picked) }
                Button { objectName: "wifiForget"; word: "Forget"; primary: false; visible: !!wifi.picked && wifi.picked.saved; onTapped: wifi.forget(wifi.selected) } }
            Loader { active: !!wifi.picked && wifi.askFor === wifi.selected; x: 20 * wifi.u; y: 44 * wifi.u; width: parent.width - 40 * wifi.u
                     sourceComponent: PasswordRow { ssid: wifi.selected } }
        }
    } }

    // ── A: the list ───────────────────────────────────────────────
    Component { id: listLook; Item {
        objectName: "wifiLook-list"
        NW.LiftCard {
            id: mine
            u: wifi.u; width: 250 * wifi.u; height: parent.height
            Column { x: 18 * wifi.u; y: 18 * wifi.u; spacing: 10 * wifi.u; width: parent.width - 36 * wifi.u
                Row { spacing: 12 * wifi.u
                    NW.RaisedKey { size: 48 * wifi.u; filled: wifi.on; accent: wifi.blue; glyph: wifi.on ? "\u{f05a9}" : "\u{f05aa}"; onPressed: wifi.toggle() }
                    Column { anchors.verticalCenter: parent.verticalCenter; spacing: 2 * wifi.u
                        T { text: !wifi.on ? "Wi-Fi is off" : wifi.current ? wifi.current.ssid : "Not connected"; width: 140 * wifi.u; font.pixelSize: ST.T.xl * wifi.u; font.weight: Font.DemiBold }
                        Dim { text: wifi.current ? ["Connected", wifi.band].filter(s => s).join("  ·  ") : wifi.on ? "Pick a network" : "" } } }
                Item { width: 1; height: 4 * wifi.u }
                Repeater {
                    model: wifi.current ? [["Signal", N.signalWord(wifi.pct)], ["Address", wifi.stats.ip || "…"], ["Since boot", wifi.stats.rx ? N.bytes(wifi.stats.rx + wifi.stats.tx) : "…"]] : []
                    Row { required property var modelData; required property int index; spacing: 8 * wifi.u
                        Dim { text: modelData[0]; width: 76 * wifi.u }
                        Bars { visible: index === 0; n: N.bars(wifi.pct); anchors.verticalCenter: parent.verticalCenter }
                        Dim { text: modelData[1]; color: ST.C.text } }
                }
            }
            Row { x: 18 * wifi.u; y: parent.height - 48 * wifi.u; spacing: 10 * wifi.u
                Toggle { }
                Dim { text: wifi.on ? "Wi-Fi on" : "Wi-Fi off"; color: ST.C.text; anchors.verticalCenter: parent.verticalCenter } }
        }
        Nearby { x: mine.width + 12 * wifi.u; width: parent.width - x; height: parent.height }
    } }

    // ── C: the glow ───────────────────────────────────────────────
    Component { id: glowLook; Item {
        objectName: "wifiLook-glow"
        NW.LiftCard {
            u: wifi.u; width: parent.width; height: 168 * wifi.u; topColor: "#1d2a3d"; bottomColor: "#131a26"
            Column { x: 24 * wifi.u; y: 24 * wifi.u; spacing: 4 * wifi.u; width: parent.width * 0.58
                T { width: parent.width; text: !wifi.on ? "Wi-Fi is off" : wifi.current ? wifi.current.ssid : "Not connected"
                    color: "white"; font.pixelSize: ST.T.d2 * wifi.u; font.weight: Font.DemiBold }
                T { text: wifi.current ? N.connectedLine(wifi.band, wifi.pct) : wifi.on ? "Pick a network from the list" : "Turn it on below"
                    color: wifi.lit; font.weight: Font.DemiBold; font.pixelSize: ST.T.lg * wifi.u }
                Item { width: 1; height: 14 * wifi.u }
                Row { spacing: 22 * wifi.u; visible: !!wifi.current
                    Repeater { model: [["Down", wifi.stats.rx ? N.rate(wifi.down) : "…"], ["Up", wifi.stats.rx ? N.rate(wifi.up) : "…"], ["Since boot", wifi.stats.rx ? N.bytes(wifi.stats.rx + wifi.stats.tx) : "…"]]
                        Column { required property var modelData
                            Dim { text: modelData[0] }
                            T { text: modelData[1]; font.pixelSize: ST.T.xl * wifi.u; font.weight: Font.DemiBold } } } }
            }
            // the glowing arcs, lit by signal
            Item {
                x: parent.width - 286 * wifi.u; width: 280 * wifi.u; height: parent.height
                Repeater { model: 4
                    Shape {
                        id: arc
                        objectName: "wifiArc"
                        required property int index
                        readonly property bool litArc: !!wifi.current && index < Math.max(1, N.bars(wifi.pct))
                        anchors.fill: parent; preferredRendererType: Shape.CurveRenderer
                        layer.enabled: litArc; layer.effect: MultiEffect { shadowEnabled: true; shadowColor: wifi.blue; shadowBlur: 0.8; shadowVerticalOffset: 0; shadowHorizontalOffset: 0 }
                        ShapePath { strokeColor: arc.litArc ? Qt.rgba(0.65, 0.85, 1, 0.95) : Qt.rgba(1, 1, 1, 0.1); strokeWidth: 9 * wifi.u; capStyle: ShapePath.RoundCap; fillColor: "transparent"
                            PathAngleArc { centerX: 140 * wifi.u; centerY: 150 * wifi.u; radiusX: (24 + index * 30) * wifi.u; radiusY: radiusX; startAngle: -135; sweepAngle: 90 } } } }
                Rectangle { x: 134 * wifi.u; y: 144 * wifi.u; width: 12 * wifi.u; height: width; radius: width / 2; color: wifi.current ? "white" : ST.C.textDim }
            }
        }
        Item {
            y: 180 * wifi.u; width: parent.width; height: parent.height - y
            readonly property real w: (width - 24 * wifi.u) / 3
            NW.LiftCard { u: wifi.u; width: parent.w; height: parent.height
                NW.RaisedKey { objectName: "wifiPower"; x: 16 * wifi.u; anchors.verticalCenter: parent.verticalCenter; size: 36 * wifi.u; filled: wifi.on; accent: wifi.blue; glyph: wifi.on ? "\u{f05a9}" : "\u{f05aa}"; onPressed: wifi.toggle() }
                Column { x: 64 * wifi.u; anchors.verticalCenter: parent.verticalCenter
                    T { text: "Wi-Fi"; font.weight: Font.DemiBold; font.pixelSize: ST.T.lg * wifi.u }
                    Dim { text: wifi.on ? "On  ·  tap to turn off" : "Off  ·  tap to turn on" } } }
            NW.LiftCard { u: wifi.u; x: parent.w + 12 * wifi.u; width: parent.w; height: parent.height
                Dim { x: 16 * wifi.u; y: 12 * wifi.u; text: "Saved nearby" }
                Row { x: 14 * wifi.u; y: 32 * wifi.u; spacing: 8 * wifi.u
                    Repeater { model: wifi.list.filter(n => n.saved && !n.active).slice(0, 2)
                        Chip { required property var modelData; glyph: N.wifiGlyph(modelData.pct, true); word: modelData.ssid.length > 10 ? modelData.ssid.slice(0, 9) + "…" : modelData.ssid
                               onTapped: wifi.join(modelData.ssid, "") } }
                    Dim { visible: wifi.list.filter(n => n.saved && !n.active).length === 0; text: wifi.on ? "None in reach" : "Wi-Fi is off"; height: 34 * wifi.u; verticalAlignment: Text.AlignVCenter } } }
            NW.LiftCard { objectName: "wifiAllCard"; u: wifi.u; x: 2 * (parent.w + 12 * wifi.u); width: parent.w; height: parent.height
                NW.RaisedKey { x: 16 * wifi.u; anchors.verticalCenter: parent.verticalCenter; size: 36 * wifi.u; filled: false; glyph: "\u{f0450}"; onPressed: wifi.scan() }
                Column { x: 64 * wifi.u; anchors.verticalCenter: parent.verticalCenter
                    T { text: wifi.list.length + (wifi.list.length === 1 ? " network" : " networks"); font.weight: Font.DemiBold; font.pixelSize: ST.T.lg * wifi.u }
                    Dim { text: "Tap to see them all" } }
                TapHandler { onTapped: wifi.showAll = true }
                HoverHandler { cursorShape: Qt.PointingHandCursor } }
        }
    } }
    // the glow look's full list, with a back key
    Component { id: allLook; Item {
        objectName: "wifiLook-all"
        Nearby { back: true; anchors.fill: parent }
    } }
}
