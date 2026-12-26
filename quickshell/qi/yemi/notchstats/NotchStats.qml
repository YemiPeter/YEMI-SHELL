// YEMI-Shell: the island's Stats card, the owner's mix (2026-12-24; layouts in docs/ISLAND-DASHBOARD.md).
// Top: four rings, CPU (with a bar per core), memory (with where it is: programs, cache, free), GPU and
// disk (with read and write speed). Bottom left: one graph, the network by default; a tap on the CPU or
// memory ring (or the chips) shows that instead, over the last minute, hour or 24 hours, with the
// busiest apps. Bottom right: tiles for temperature, fan, battery, uptime, load and swap. Readings turn
// amber, then red, when they run high (notchstats.js LIMITS). Owner, 2026-12-26: the network footer shows a ping;
// a Power tile shows the power mode and a tap moves to the next; each busy app has a quit key (tap, then
// "Quit?" and tap again; never the desktop, shell or sound: notchstats.js canQuit).
// Live readings come from scripts/stats-probe.py, running only while the card shows, into a cache
// (services/StatsCache.qml) the card opens onto; the hour and day come from services/StatsHistory.qml.
import QtQuick
import QtQuick.Shapes
import Quickshell
import Quickshell.Io
import Quickshell.Services.UPower as UP
import "../../../services" as QsServices
import "notchstats.js" as S
import "../notchwidgets" as NotchWidgets
import "../islandstyle.js" as ST
import "../../../singletons" as QsSingletons

Item {
    id: root
    objectName: "notchStatsCard"
    property bool shown: true
    property real u: 1
    property string family: ""
    function p(x) { return Math.round(x * u) }

    // ---- readings ------------------------------------------------------------------------------------
    // From the cache (services/StatsCache.qml), so the card opens straight onto the last readings (kept
    // while it is closed and across restarts) and the probe only refreshes them. Until the first fresh
    // reading of this opening lands, the numbers are shown a little dimmed.
    readonly property var cache: QsServices.StatsCache
    readonly property var now: cache.now                       // the probe's last line
    readonly property var live: S.freshLive(cache.live, 90)    // the last minute, for the 1m graph
    property bool fresh: false
    property string graphMetric: "net"  // "net", "cpu" or "mem"
    property string range: "1m"
    property bool probeEnabled: true    // tests feed readings themselves

    function take(line) { if (root.cache.take(line)) root.fresh = true }
    onShownChanged: {
        if (shown) { fresh = false; return }
        graphMetric = "net"; range = "1m";
        cache.save();
    }

    // ping: one small ping every few seconds while the network graph shows
    property var pingMs: null
    property bool pingEnabled: true     // tests set it off
    Process {
        id: pinger
        command: ["ping", "-n", "-c", "1", "-W", "2", S.PING_HOST]
        stdout: StdioCollector { onStreamFinished: root.pingMs = S.pingMs(this.text) }
    }
    Timer {
        interval: S.PING_MS; repeat: true; triggeredOnStart: true
        running: root.shown && root.pingEnabled && root.graphMetric === "net" && QsServices.Network.connected
        onTriggered: if (!pinger.running) pinger.running = true
    }
    // power mode, through power-profiles-daemon
    readonly property string powerMode: UP.PowerProfiles.profile === UP.PowerProfile.PowerSaver ? "saver"
                                      : UP.PowerProfiles.profile === UP.PowerProfile.Performance ? "performance" : "balanced"
    function setPower(mode) {
        UP.PowerProfiles.profile = mode === "saver" ? UP.PowerProfile.PowerSaver : mode === "performance" ? UP.PowerProfile.Performance : UP.PowerProfile.Balanced
    }
    // quit an app: the first tap asks, the second quits every process of that name (the user's own only)
    property string quitAsk: ""
    Timer { id: quitReset; interval: 3000; onTriggered: root.quitAsk = "" }
    function quitTap(name) {
        if (!S.canQuit(name)) return;
        if (quitAsk !== name) { quitAsk = name; quitReset.restart(); return }
        quitAsk = "";
        Quickshell.execDetached(["pkill", "-u", Quickshell.env("USER") || "", "-x", name]);
    }

    Process {
        id: probe
        running: root.shown && root.probeEnabled
        command: ["python3", "-I", Quickshell.shellDir + "/scripts/stats-probe.py", "live", "1.5"]
        stdout: SplitParser { onRead: data => root.take(data) }
    }

    readonly property var cpu: now ? now.cpu : null
    readonly property var mem: now ? now.mem : null
    readonly property var disk: now ? now.disk : null
    readonly property var gpu: S.gpuView(now ? now.gpu : null)
    readonly property real memPct: mem && mem.total ? 100 * mem.apps / mem.total : NaN
    readonly property real diskPct: disk && disk.total ? 100 * disk.used / disk.total : NaN
    readonly property var split: S.memSplit(mem)
    readonly property var history: QsServices.StatsHistory

    readonly property color panel: "#0e0e10"
    readonly property color edge: "#1c1c20"
    readonly property color dim: ST.C.textDim

    // ---- pieces ----------------------------------------------------------------------------------------
    component Ring: Item {
        id: ring
        property real frac: 0
        property color tint: "white"
        property string value: ""
        property string unit: ""
        width: root.p(64); height: width
        Behavior on frac { NumberAnimation { duration: 500; easing.type: Easing.OutCubic } }
        Shape {
            anchors.fill: parent
            preferredRendererType: Shape.CurveRenderer
            ShapePath {
                strokeColor: S.COLOURS.track; strokeWidth: root.p(6); fillColor: "transparent"; capStyle: ShapePath.RoundCap
                PathAngleArc { centerX: ring.width / 2; centerY: ring.height / 2; radiusX: ring.width / 2 - root.p(4); radiusY: radiusX; startAngle: 0; sweepAngle: 360 }
            }
            ShapePath {
                strokeColor: ring.tint; strokeWidth: root.p(6); fillColor: "transparent"; capStyle: ShapePath.RoundCap
                Behavior on strokeColor { ColorAnimation { duration: 300 } }
                PathAngleArc { centerX: ring.width / 2; centerY: ring.height / 2; radiusX: ring.width / 2 - root.p(4); radiusY: radiusX; startAngle: -90; sweepAngle: 360 * Math.max(0.002, Math.min(1, ring.frac)) }
            }
        }
        Column {
            anchors.centerIn: parent
            Text {
                anchors.horizontalCenter: parent.horizontalCenter
                text: ring.value; color: "white"
                font.family: root.family; font.pixelSize: root.p(15); font.weight: Font.DemiBold; font.features: { "tnum": 1 }
            }
            Text {
                anchors.horizontalCenter: parent.horizontalCenter
                visible: text !== ""
                text: ring.unit; color: root.dim
                font.family: root.family; font.pixelSize: root.p(9)
            }
        }
    }

    // every tile in the island's one design (owner, 2026-12-24, layout A): a lifted card
    component Panel: Rectangle {
        radius: root.p(ST.R.card)
        color: "transparent"
        border.width: 0; border.color: "transparent"
        NotchWidgets.LiftCard { anchors.fill: parent; z: -1; u: root.u }
    }

    component Caption: Text {
        color: root.dim
        font.family: root.family; font.pixelSize: root.p(10.5); font.weight: Font.DemiBold; font.letterSpacing: root.p(0.8)
    }

    component Detail: Text {
        color: "#c7c7cc"; elide: Text.ElideRight
        font.family: root.family; font.pixelSize: root.p(11.5); font.features: { "tnum": 1 }
    }

    component RingCell: Panel {
        id: cell
        property real ringFrac: 0
        property color ringTint: "white"
        property string ringValue: ""
        property string ringUnit: ""
        property string caption
        property string line1
        property string line2
        property bool tappable: false
        property bool selected: false
        default property alias extra: extraSlot.data
        signal tapped()
        // the ring the graph shows: a thin outline in its colour
        border.width: selected ? 1 : 0
        border.color: selected ? Qt.alpha(ringItem.tint, 0.55) : "transparent"
        Behavior on border.color { ColorAnimation { duration: 200 } }
        Ring { id: ringItem; anchors.left: parent.left; anchors.leftMargin: root.p(10); anchors.verticalCenter: parent.verticalCenter
               frac: cell.ringFrac; tint: cell.ringTint; value: cell.ringValue; unit: cell.ringUnit }
        Column {
            anchors.left: ringItem.right; anchors.leftMargin: root.p(10)
            anchors.right: parent.right; anchors.rightMargin: root.p(10)
            anchors.verticalCenter: parent.verticalCenter
            spacing: root.p(3)
            Caption { text: cell.caption }
            Detail { width: parent.width; text: cell.line1; color: "white"; font.weight: Font.DemiBold }
            Detail { width: parent.width; text: cell.line2; visible: text !== "" }
            Item { id: extraSlot; width: parent.width; height: childrenRect.height }
        }
        HoverHandler { enabled: cell.tappable; cursorShape: Qt.PointingHandCursor }
        TapHandler { enabled: cell.tappable; onTapped: cell.tapped() }
    }

    component Tile: Panel {
        id: tile
        property string caption
        property string value
        property string sub
        property color valueColor: "white"
        default property alias extra: tileExtra.data
        Column {
            anchors.fill: parent; anchors.margins: root.p(10)
            spacing: root.p(2)
            Caption { text: tile.caption }
            Text {
                width: parent.width; elide: Text.ElideRight
                text: tile.value; color: tile.valueColor
                Behavior on color { ColorAnimation { duration: 300 } }
                font.family: root.family; font.pixelSize: root.p(17); font.weight: Font.DemiBold; font.features: { "tnum": 1 }
            }
            Text {
                width: parent.width; elide: Text.ElideRight
                text: tile.sub; visible: text !== ""; color: root.dim
                font.family: root.family; font.pixelSize: root.p(10)
            }
            Item { id: tileExtra; width: parent.width; height: childrenRect.height }
        }
        property bool tappable: false
        signal tapped()
        HoverHandler { enabled: tile.tappable; cursorShape: Qt.PointingHandCursor }
        TapHandler { enabled: tile.tappable; onTapped: tile.tapped() }
    }

    component Chip: Rectangle {
        id: chip
        property string label
        property bool on: false
        signal picked()
        height: root.p(22); width: chipText.implicitWidth + root.p(16); radius: height / 2
        color: on ? QsSingletons.IslandTint.pillHover : chipHover.hovered ? QsSingletons.IslandTint.pill : "transparent"
        Behavior on color { ColorAnimation { duration: 140 } }
        Text {
            id: chipText; anchors.centerIn: parent
            text: chip.label; color: chip.on ? "white" : root.dim
            font.family: root.family; font.pixelSize: root.p(11); font.weight: Font.DemiBold
        }
        HoverHandler { id: chipHover; cursorShape: Qt.PointingHandCursor }
        TapHandler { onTapped: chip.picked() }
    }

    // ---- layout ----------------------------------------------------------------------------------------
    readonly property real gap: p(ST.S.gap)
    readonly property real topH: Math.round(height * 0.4)

    // Top row: the four rings.
    Row {
        id: rings
        opacity: root.fresh ? 1 : 0.7   // cached numbers, a little dimmed until the fresh reading
        Behavior on opacity { NumberAnimation { duration: 300 } }
        width: parent.width; height: root.topH
        spacing: root.gap
        readonly property real cellW: (width - 3 * spacing) / 4

        RingCell {
            objectName: "notchRingCpu"
            width: rings.cellW; height: rings.height
            readonly property string lvl: S.level("cpu", root.cpu ? root.cpu.pct : null)
            ringFrac: root.cpu ? root.cpu.pct / 100 : 0
            ringTint: S.colour("cpu", lvl)
            ringValue: S.pct(root.cpu ? root.cpu.pct : null)
            caption: "CPU"
            line1: root.cpu && root.cpu.ghz ? root.cpu.ghz.toFixed(2) + " GHz" : "--"
            line2: root.cpu && root.cpu.temp ? Math.round(root.cpu.temp) + "°C" : ""
            tappable: true; selected: root.graphMetric === "cpu"
            onTapped: root.graphMetric = root.graphMetric === "cpu" ? "net" : "cpu"
            // a bar per core
            Row {
                objectName: "notchCoreBars"
                height: root.p(14); spacing: root.p(2)
                Repeater {
                    model: root.cpu ? root.cpu.cores : []
                    Rectangle {
                        required property var modelData
                        width: root.p(5); height: parent.height; radius: root.p(1.5); color: S.COLOURS.track
                        Rectangle {
                            anchors.bottom: parent.bottom; width: parent.width; radius: parent.radius
                            height: Math.max(root.p(1.5), parent.height * Math.min(1, modelData / 100))
                            color: S.colour("cpu", S.level("cpu", modelData))
                            Behavior on height { NumberAnimation { duration: 400; easing.type: Easing.OutCubic } }
                        }
                    }
                }
            }
        }

        RingCell {
            objectName: "notchRingMem"
            width: rings.cellW; height: rings.height
            readonly property string lvl: S.level("mem", root.memPct)
            ringFrac: isNaN(root.memPct) ? 0 : root.memPct / 100
            ringTint: S.colour("mem", lvl)
            ringValue: S.pct(isNaN(root.memPct) ? null : root.memPct)
            caption: "MEMORY"
            line1: root.mem ? S.pair(root.mem.apps, root.mem.total) : "--"
            line2: root.mem ? S.bytes(root.mem.cache) + " cache" : ""
            tappable: true; selected: root.graphMetric === "mem"
            onTapped: root.graphMetric = root.graphMetric === "mem" ? "net" : "mem"
            // where the memory is: programs, cache, free
            Rectangle {
                objectName: "notchMemSplit"
                width: parent.width; height: root.p(6); radius: height / 2; color: S.COLOURS.track; clip: true
                Row {
                    anchors.fill: parent
                    Rectangle { width: parent.width * root.split.apps; height: parent.height; color: S.COLOURS.mem
                                Behavior on width { NumberAnimation { duration: 400 } } }
                    Rectangle { width: parent.width * root.split.cache; height: parent.height; color: Qt.alpha(S.COLOURS.mem, 0.38)
                                Behavior on width { NumberAnimation { duration: 400 } } }
                }
            }
        }

        RingCell {
            objectName: "notchRingGpu"
            width: rings.cellW; height: rings.height
            readonly property string lvl: root.gpu && root.now && root.now.gpu && root.now.gpu.kind === "busy" ? S.level("gpu", root.gpu.pct) : "ok"
            ringFrac: root.gpu.pct !== null ? root.gpu.pct / 100 : 0
            ringTint: S.colour("gpu", lvl)
            ringValue: root.gpu.value
            ringUnit: root.now && root.now.gpu && root.now.gpu.kind === "clock" ? "MHz" : ""
            caption: "GPU"
            line1: root.now && root.now.gpu && root.now.gpu.kind === "clock" ? "Clock" : root.gpu.detail
            line2: root.now && root.now.gpu && root.now.gpu.maxMhz ? "of " + root.now.gpu.maxMhz + " MHz" : ""
        }

        RingCell {
            objectName: "notchRingDisk"
            width: rings.cellW; height: rings.height
            readonly property string lvl: S.level("disk", root.diskPct)
            ringFrac: isNaN(root.diskPct) ? 0 : root.diskPct / 100
            ringTint: S.colour("disk", lvl)
            ringValue: S.pct(isNaN(root.diskPct) ? null : root.diskPct)
            caption: "DISK"
            line1: root.disk ? S.pair(root.disk.used, root.disk.total) : "--"
            line2: root.disk ? S.rate(root.disk.read + root.disk.write) + " busy" : ""
        }
    }

    // Bottom left: the graph.
    Panel {
        id: graphCard
        opacity: root.fresh ? 1 : 0.7   // cached numbers, a little dimmed until the fresh reading
        Behavior on opacity { NumberAnimation { duration: 300 } }
        objectName: "notchStatsGraph"
        anchors.left: parent.left; anchors.top: rings.bottom; anchors.topMargin: root.gap; anchors.bottom: parent.bottom
        width: Math.round((parent.width - root.gap) * 0.52)

        readonly property var values: S.series(root.graphMetric, root.range, root.live, root.history.points, Date.now() / 1000)
        readonly property real scaleMax: root.graphMetric === "net" ? S.niceMax(values.down.concat(values.up)) : 100
        readonly property color tint: S.COLOURS[root.graphMetric === "net" ? "down" : root.graphMetric]

        Row {
            id: metricChips
            anchors.left: parent.left; anchors.top: parent.top; anchors.margins: root.p(10)
            spacing: root.p(2)
            Chip { objectName: "notchGraphNet"; label: "Network"; on: root.graphMetric === "net"; onPicked: root.graphMetric = "net" }
            Chip { objectName: "notchGraphCpu"; label: "CPU"; on: root.graphMetric === "cpu"; onPicked: root.graphMetric = "cpu" }
            Chip { objectName: "notchGraphMem"; label: "Memory"; on: root.graphMetric === "mem"; onPicked: root.graphMetric = "mem" }
        }
        Row {
            anchors.right: parent.right; anchors.top: parent.top; anchors.margins: root.p(10)
            spacing: root.p(2)
            Repeater {
                model: ["1m", "1h", "24h"]
                Chip {
                    required property string modelData
                    objectName: "notchRange" + modelData
                    label: modelData; on: root.range === modelData; onPicked: root.range = modelData
                }
            }
        }

        Item {
            id: plot
            anchors.left: parent.left; anchors.right: parent.right; anchors.top: metricChips.bottom; anchors.bottom: footer.top
            anchors.leftMargin: root.p(14); anchors.rightMargin: root.p(14); anchors.topMargin: root.p(8); anchors.bottomMargin: root.p(6)
            readonly property var mainPts: S.graphPoints(root.graphMetric === "net" ? graphCard.values.down : graphCard.values, width, height, graphCard.scaleMax)
            readonly property var upPts: root.graphMetric === "net" ? S.graphPoints(graphCard.values.up, width, height, graphCard.scaleMax) : []
            Repeater {   // faint guide lines at a quarter, a half and three quarters
                model: [0.25, 0.5, 0.75]
                Rectangle { required property real modelData; width: plot.width; height: 1; y: Math.round(plot.height * modelData); color: "#0fffffff" }
            }
            Shape {
                anchors.fill: parent
                visible: plot.mainPts.length > 1
                preferredRendererType: Shape.CurveRenderer
                ShapePath {   // the area under the main line
                    strokeColor: "transparent"
                    fillColor: Qt.alpha(graphCard.tint, 0.16)
                    startX: 0; startY: plot.height
                    PathPolyline { path: [Qt.point(0, plot.height)].concat(plot.mainPts.map(q => Qt.point(q.x, q.y)), [Qt.point(plot.width, plot.height)]) }
                }
                ShapePath {
                    strokeColor: graphCard.tint; strokeWidth: root.p(2); fillColor: "transparent"
                    joinStyle: ShapePath.RoundJoin; capStyle: ShapePath.RoundCap
                    startX: plot.mainPts.length ? plot.mainPts[0].x : 0; startY: plot.mainPts.length ? plot.mainPts[0].y : 0
                    PathPolyline { path: plot.mainPts.map(q => Qt.point(q.x, q.y)) }
                }
                ShapePath {   // upload, for the network
                    strokeColor: plot.upPts.length > 1 ? S.COLOURS.up : "transparent"; strokeWidth: root.p(1.5); fillColor: "transparent"
                    joinStyle: ShapePath.RoundJoin; capStyle: ShapePath.RoundCap
                    startX: plot.upPts.length ? plot.upPts[0].x : 0; startY: plot.upPts.length ? plot.upPts[0].y : 0
                    PathPolyline { path: plot.upPts.map(q => Qt.point(q.x, q.y)) }
                }
            }
            Text {
                objectName: "notchGraphTop"
                anchors.right: parent.right; anchors.top: parent.top
                visible: plot.mainPts.length > 1
                text: root.graphMetric === "net" ? S.rate(graphCard.scaleMax) : "100%"
                color: "#55555c"; font.family: root.family; font.pixelSize: root.p(9)
            }
            Text {
                objectName: "notchGraphEmpty"
                anchors.centerIn: parent
                visible: plot.mainPts.length < 2
                text: root.range === "1m" ? "Reading…" : "Collecting history. Check back in a few minutes."
                color: root.dim; font.family: root.family; font.pixelSize: root.p(11.5)
            }
        }

        // footer: speeds and today's total, or the busiest apps
        Row {
            id: footer
            objectName: "notchGraphFooter"
            anchors.left: parent.left; anchors.right: parent.right; anchors.bottom: parent.bottom
            anchors.leftMargin: root.p(14); anchors.rightMargin: root.p(14); anchors.bottomMargin: root.p(10)
            height: root.p(16)
            spacing: root.p(14)
            readonly property var apps: root.graphMetric === "cpu" ? (root.cpu ? root.cpu.top : [])
                                      : root.graphMetric === "mem" ? (root.mem ? root.mem.top : []) : []
            Detail {
                visible: root.graphMetric === "net"
                text: "↓ " + S.rate(root.now ? root.now.net.down : 0)
                color: S.COLOURS.down
            }
            Detail {
                visible: root.graphMetric === "net"
                text: "↑ " + S.rate(root.now ? root.now.net.up : 0)
                color: S.COLOURS.up
            }
            Detail {
                objectName: "notchNetToday"
                visible: root.graphMetric === "net"
                text: "Today " + S.bytes(root.history.today.rx + root.history.today.tx)
            }
            Detail {
                objectName: "notchPing"
                visible: root.graphMetric === "net" && QsServices.Network.connected && root.pingEnabled
                text: "Ping " + S.pingLine(root.pingMs)
                color: S.pingLevel(root.pingMs) === "ok" ? "#c7c7cc" : S.colour("cpu", S.pingLevel(root.pingMs))
            }
            Detail {
                visible: root.graphMetric === "net" && QsServices.Network.connected
                width: Math.max(0, footer.width - x)
                text: QsServices.Network.ssid + (QsServices.Network.signalStrength > 0 ? " · " + QsServices.Network.signalStrength + "%" : "")
                color: root.dim
            }
            Repeater {
                model: footer.apps
                Row {
                    id: appRow
                    required property var modelData
                    readonly property bool asking: root.quitAsk === modelData.name
                    objectName: "notchApp-" + modelData.name
                    spacing: root.p(4)
                    Detail {
                        text: appRow.modelData.name + "  " + (root.graphMetric === "cpu" ? appRow.modelData.pct + "%" : S.bytes(appRow.modelData.bytes))
                        color: "#c7c7cc"
                    }
                    Rectangle {
                        objectName: "notchQuit-" + appRow.modelData.name
                        visible: S.canQuit(appRow.modelData.name)
                        anchors.verticalCenter: parent.verticalCenter
                        width: appRow.asking ? quitText.implicitWidth + root.p(10) : root.p(14); height: root.p(14); radius: height / 2
                        color: appRow.asking ? "#c0392b" : quitHover.hovered ? "#4a4b52" : "#33343a"
                        Behavior on width { NumberAnimation { duration: 160 } }
                        Text { id: quitText; anchors.centerIn: parent; text: appRow.asking ? "Quit?" : "\u00d7"; color: "white"
                               font.family: root.family; font.pixelSize: root.p(appRow.asking ? 9.5 : 11); font.weight: Font.DemiBold }
                        HoverHandler { id: quitHover; cursorShape: Qt.PointingHandCursor }
                        TapHandler { onTapped: root.quitTap(appRow.modelData.name) }
                        Accessible.role: Accessible.Button; Accessible.name: "Quit " + appRow.modelData.name
                    }
                }
            }
        }
    }

    // Bottom right: the tiles.
    Grid {
        id: tiles
        opacity: root.fresh ? 1 : 0.7   // cached numbers, a little dimmed until the fresh reading
        Behavior on opacity { NumberAnimation { duration: 300 } }
        anchors.left: graphCard.right; anchors.leftMargin: root.gap; anchors.right: parent.right
        anchors.top: graphCard.top; anchors.bottom: parent.bottom
        columns: 3; spacing: root.p(8)
        readonly property real tileW: (width - 2 * spacing) / 3
        readonly property real tileH: (height - spacing) / 2
        readonly property var temps: S.temps(root.now ? root.now.temps : [], root.cpu ? root.cpu.temp : null)
        readonly property var fan: S.fan(root.now ? root.now.fans : [])
        readonly property var battery: root.now ? root.now.battery : null
        readonly property var swapPct: root.mem && root.mem.swapTotal ? 100 * root.mem.swapUsed / root.mem.swapTotal : null

        Tile {
            objectName: "notchTileTemp"
            width: tiles.tileW; height: tiles.tileH
            caption: "TEMP"
            value: tiles.temps.length ? Math.round(tiles.temps[0].c) + "°" : "--"
            valueColor: tiles.temps.length ? S.colour("cpu", S.level("temp", tiles.temps[0].c)).toString() === S.COLOURS.cpu ? "white" : S.colour("cpu", S.level("temp", tiles.temps[0].c)) : "white"
            sub: tiles.temps.slice(1).map(t => t.label + " " + Math.round(t.c) + "°").join(" · ")
        }
        Tile {
            objectName: "notchTileFan"
            width: tiles.tileW; height: tiles.tileH
            caption: "FAN"
            value: tiles.fan ? tiles.fan.rpm.toLocaleString(Qt.locale("en_US"), "f", 0) : "--"
            sub: tiles.fan ? "RPM" + (tiles.fan.max ? " of " + tiles.fan.max.toLocaleString(Qt.locale("en_US"), "f", 0) : "") : "No fan reading"
            Rectangle {
                visible: !!tiles.fan && tiles.fan.frac !== null
                width: parent.width; height: root.p(4); radius: height / 2; color: S.COLOURS.track
                Rectangle { height: parent.height; radius: parent.radius; color: "#c7c7cc"
                            width: parent.width * (tiles.fan && tiles.fan.frac !== null ? tiles.fan.frac : 0)
                            Behavior on width { NumberAnimation { duration: 400 } } }
            }
        }
        Tile {
            objectName: "notchTileBattery"
            width: tiles.tileW; height: tiles.tileH
            readonly property string lvl: S.batteryLevel(tiles.battery)
            caption: "BATTERY"
            value: tiles.battery ? tiles.battery.pct + "%" : "--"
            valueColor: lvl === "ok" ? "white" : S.colour("cpu", lvl)
            sub: tiles.battery ? S.batteryLine(tiles.battery) : "No battery"
        }
        Tile {
            objectName: "notchTileUptime"
            width: tiles.tileW; height: tiles.tileH
            caption: "UPTIME"
            value: root.now ? S.uptimeText(root.now.uptime) : "--"
            sub: root.now ? "Load " + root.now.load[0].toFixed(2) : "Since start"
        }
        // the power mode (owner, 2026-12-26: in place of the load tile; the load is under the uptime)
        Tile {
            objectName: "notchTilePower"
            width: tiles.tileW; height: tiles.tileH
            caption: "POWER"
            value: S.powerName(root.powerMode)
            valueColor: root.powerMode === "saver" ? S.COLOURS.cpu : root.powerMode === "performance" ? "#F0997B" : "white"
            sub: "Tap to change"
            tappable: true
            onTapped: root.setPower(S.nextPower(root.powerMode, UP.PowerProfiles.hasPerformanceProfile))
        }
        Tile {
            objectName: "notchTileSwap"
            width: tiles.tileW; height: tiles.tileH
            readonly property string lvl: S.level("swap", tiles.swapPct)
            caption: "SWAP"
            value: root.mem ? S.bytes(root.mem.swapUsed) : "--"
            valueColor: lvl === "ok" ? "white" : S.colour("cpu", lvl)
            sub: root.mem && root.mem.swapTotal ? "of " + S.bytes(root.mem.swapTotal) : "No swap"
        }
    }
}
