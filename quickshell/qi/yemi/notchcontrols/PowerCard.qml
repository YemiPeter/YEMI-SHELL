// YEMI-Shell: the island's Power card (owner, 2026-12-26: look B, "tiles"): Lock, Sleep, Restart and Shut down
// on four big tiles, the battery on a ring, the power mode (Battery saver, Balanced, Performance) and Log out.
// Hibernate joined the top row (owner, 2026-12-26; hidden where the computer cannot).
// Lock and Sleep fire on a tap; Hibernate, Restart, Shut down and Log out need the tile held (a ring fills; letting go
// early cancels). Commands as the pill's power menu (notchcontrols.js actionArgv); the power mode through
// power-profiles-daemon, the battery through UPower. Tests hand in stand-ins (`session`, `power`).
import QtQuick
import QtQuick.Shapes
import QtQuick.Effects
import Quickshell
import Quickshell.Io
import Quickshell.Widgets
import Quickshell.Services.UPower as UP
import qs.compositor
import "../islandstyle.js" as ST
import "../notchwidgets" as NW
import "notchcontrols.js" as N
import "../../../singletons" as QsSingletons

Item {
    id: pw
    objectName: "notchPowerCard"
    property real u: 1
    readonly property color red: "#ff6b6b"
    // stand-ins: session.run(key); power { canHibernate, mode, hasPerformance, setMode(k), pct, plugged, toEmpty, toFull }
    property var session: null
    property var power: null
    readonly property var dev: UP.UPower.displayDevice
    readonly property string mode: power ? power.mode
        : UP.PowerProfiles.profile === UP.PowerProfile.PowerSaver ? "saver" : UP.PowerProfiles.profile === UP.PowerProfile.Performance ? "performance" : "balanced"
    readonly property bool hasPerformance: power ? power.hasPerformance : UP.PowerProfiles.hasPerformanceProfile
    readonly property int pct: power ? power.pct : (dev ? Math.round(dev.percentage * 100) : 0)
    readonly property bool plugged: power ? power.plugged : !UP.UPower.onBattery
    readonly property real toEmpty: power ? power.toEmpty : (dev ? dev.timeToEmpty : 0)
    readonly property real toFull: power ? power.toFull : (dev ? dev.timeToFull : 0)
    property bool loginHibernate: false
    readonly property bool canHibernate: power ? power.canHibernate === true : loginHibernate
    Process { running: pw.power === null
        command: ["busctl", "call", "org.freedesktop.login1", "/org/freedesktop/login1", "org.freedesktop.login1.Manager", "CanHibernate"]
        stdout: StdioCollector { onStreamFinished: pw.loginHibernate = /"(yes|challenge)"/.test(text) } }
    function setMode(k) {
        if (power) { power.setMode(k); return }
        UP.PowerProfiles.profile = k === "saver" ? UP.PowerProfile.PowerSaver : k === "performance" ? UP.PowerProfile.Performance : UP.PowerProfile.Balanced
    }
    function run(key) {
        if (session) { session.run(key); return }
        var home = Quickshell.env("RICE_HOME") || (Quickshell.env("HOME") + "/.config");
        var argv = N.actionArgv(key, home, Compositor.runningCompositor);
        if (argv.length) Quickshell.execDetached(argv);
    }

    component T: Text { color: ST.C.text; font.pixelSize: ST.T.md * pw.u; elide: Text.ElideRight }
    component Dim: T { color: ST.C.textDim; font.pixelSize: ST.T.sm * pw.u }
    component G: Text { font.family: ST.ICON_FONT; color: ST.C.text }
    // a hold-to-confirm ring: fills while held, runs `done` when full, empties if let go early
    component Hold: Item {
        id: hd
        property bool needed: false
        property bool pressed: false
        property real progress: 0
        signal done()
        onPressedChanged: {
            if (!needed) { if (pressed) done(); return }
            if (pressed) { back.stop(); fill.from = progress; fill.duration = N.HOLD_MS * (1 - progress); fill.restart() }
            else if (progress < 1) { fill.stop(); back.from = progress; back.restart() }
        }
        NumberAnimation { id: fill; target: hd; property: "progress"; to: 1; onFinished: if (hd.progress >= 1) { hd.done(); hd.progress = 0 } }
        NumberAnimation { id: back; target: hd; property: "progress"; to: 0; duration: 220; easing.type: Easing.OutCubic }
    }
    component Ring: Shape {
        id: rg
        property real v: 0; property color tint: pw.red; property real s: 34; property real w: 4
        width: s * pw.u; height: width; preferredRendererType: Shape.CurveRenderer
        ShapePath { strokeColor: QsSingletons.IslandTint.track; strokeWidth: rg.w * pw.u; fillColor: "transparent"
            PathAngleArc { centerX: rg.width / 2; centerY: rg.height / 2; radiusX: rg.width / 2 - rg.w * pw.u; radiusY: radiusX; startAngle: -90; sweepAngle: 360 } }
        ShapePath { strokeColor: rg.tint; strokeWidth: rg.w * pw.u; fillColor: "transparent"; capStyle: ShapePath.RoundCap
            PathAngleArc { centerX: rg.width / 2; centerY: rg.height / 2; radiusX: rg.width / 2 - rg.w * pw.u; radiusY: radiusX; startAngle: -90; sweepAngle: 360 * N.clamp01(rg.v) } }
    }

    // ── the tiles: Lock, Sleep and Hibernate over Restart and Shut down ──
    Column {
        spacing: 10 * pw.u
        Repeater { model: N.tileRows(pw.canHibernate)
        Row { id: tiles
        required property var modelData
        spacing: 10 * pw.u
        Repeater {
            model: tiles.modelData
            NW.LiftCard {
                id: tile
                required property var modelData
                readonly property var a: N.ACTIONS[modelData]
                readonly property bool holding: hold.progress > 0
                readonly property color hot: modelData === "hibernate" ? "#66d9e8" : pw.red     // the held tile's colour
                readonly property real across: tiles.modelData.length
                // its liquid: red for Shut down, amber for Restart, ice blue for Hibernate; Lock and Sleep ripple instead
                readonly property var liquid: ({ shutdown: ["#ff8787", "#c92a2a"], restart: ["#ffd8a8", "#e8590c"], hibernate: ["#99e9f2", "#0c8599"], lock: ["#a5d8ff", "#1c7ed6"], sleep: ["#d0bfff", "#6741d9"] })[modelData]
                readonly property bool wet: hold.progress > 0.08      // the liquid reaches the words (at the bottom): write them white
                readonly property bool wetTop: hold.progress > 0.68   // ... and the icon and ring at the top
                objectName: "powerTile-" + modelData
                u: pw.u; width: (366 - 10 * (across - 1)) / across * pw.u; height: 123 * pw.u
                lifted: ma.pressed
                scale: ma.pressed ? 0.97 : ma.containsMouse ? 1.02 : 1
                Behavior on scale { NumberAnimation { duration: 140; easing.type: Easing.OutCubic } }
                // the liquid (hold) and the ripple (tap), kept inside the tile's rounded corners
                ClippingRectangle {
                    anchors.fill: parent; radius: ST.R.card * pw.u; color: "transparent"
                    Liquid { objectName: "powerLiquid-" + tile.modelData; anchors.fill: parent; visible: tile.a.hold
                             level: hold.progress; dir: "up"; amp: 6 * pw.u; c0: tile.liquid[0]; c1: tile.liquid[1] }
                    Ripple { id: ripple; anchors.fill: parent; tint: tile.liquid[0] }
                }
                G { x: 16 * pw.u; y: 14 * pw.u; text: tile.a.glyph; font.pixelSize: 28 * pw.u
                    color: tile.wetTop ? "white" : tile.holding || tile.modelData === "shutdown" ? tile.hot : ST.C.text
                    Behavior on color { ColorAnimation { duration: 160 } } }
                Ring { visible: tile.a.hold; x: parent.width - width - 16 * pw.u; y: 14 * pw.u; v: hold.progress; opacity: tile.holding ? 1 : 0.35
                       tint: tile.wetTop ? "white" : tile.hot }
                Column { x: 16 * pw.u; anchors.bottom: parent.bottom; anchors.bottomMargin: 14 * pw.u
                    T { text: tile.a.name; font.weight: Font.DemiBold; font.pixelSize: ST.T.xl * pw.u
                        color: tile.wet ? "white" : tile.holding || tile.modelData === "shutdown" ? tile.hot : ST.C.text
                        Behavior on color { ColorAnimation { duration: 160 } } }
                    Dim { text: tile.holding ? "Keep holding…" : tile.a.line; font.pixelSize: ST.T.xs * pw.u; color: tile.wet ? "#ffeeee" : ST.C.textDim } }
                Hold { id: hold; objectName: "powerHold-" + tile.modelData; needed: tile.a.hold; pressed: ma.pressed; onDone: pw.run(tile.modelData) }
                MouseArea { id: ma; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor
                            onPressed: m => { if (!tile.a.hold) ripple.splash(m.x, m.y) } }
                function splash() { ripple.splash(width / 2, height / 2) }
            }
        }
        } }
    }

    // ── the battery, the power mode, Log out ──────────────────────
    NW.LiftCard {
        u: pw.u; x: 378 * pw.u; width: parent.width - x; height: parent.height
        Item { x: 16 * pw.u; y: 16 * pw.u; width: 110 * pw.u; height: width
            Ring { objectName: "powerBattery"; anchors.fill: parent; s: 110; w: 10; v: pw.pct / 100; tint: N.batteryTint(pw.pct, pw.plugged) }
            Column { anchors.centerIn: parent
                Row { anchors.horizontalCenter: parent.horizontalCenter; spacing: 2 * pw.u
                    G { visible: pw.plugged; text: "\u{f140b}"; font.pixelSize: 16 * pw.u; color: "#69db7c"; anchors.verticalCenter: parent.verticalCenter }
                    T { objectName: "powerPct"; text: pw.pct + "%"; font.pixelSize: ST.T.d1 * pw.u; font.weight: Font.DemiBold } }
                Dim { objectName: "powerBatteryLine"; anchors.horizontalCenter: parent.horizontalCenter; text: N.batteryLine(pw.plugged, pw.toEmpty, pw.toFull, pw.pct); font.pixelSize: ST.T.xs * pw.u } } }
        Column {
            x: 142 * pw.u; y: 18 * pw.u; spacing: 8 * pw.u; width: parent.width - x - 16 * pw.u
            Dim { text: "Power mode" }
            Repeater {
                model: N.modesFor(pw.hasPerformance)
                Rectangle {
                    required property var modelData
                    readonly property bool on: pw.mode === modelData.key
                    objectName: "powerMode-" + modelData.key
                    width: parent.width; height: 30 * pw.u; radius: height / 2
                    color: on ? Qt.alpha(modelData.tint, 0.22) : mh.hovered ? QsSingletons.IslandTint.pill : "transparent"
                    border.width: on ? 1 : 0; border.color: Qt.alpha(modelData.tint, 0.6)
                    Behavior on color { ColorAnimation { duration: 160 } }
                    G { x: 10 * pw.u; anchors.verticalCenter: parent.verticalCenter; text: modelData.glyph; font.pixelSize: 16 * pw.u; color: modelData.tint }
                    T { x: 34 * pw.u; anchors.verticalCenter: parent.verticalCenter; text: modelData.name; font.weight: parent.on ? Font.DemiBold : Font.Normal }
                    Rectangle { anchors.right: parent.right; anchors.rightMargin: 10 * pw.u; anchors.verticalCenter: parent.verticalCenter
                        width: 14 * pw.u; height: width; radius: width / 2; color: "transparent"; border.width: 2; border.color: parent.on ? modelData.tint : ST.C.textFaint
                        Rectangle { visible: parent.parent.on; anchors.centerIn: parent; width: 6 * pw.u; height: width; radius: width / 2; color: modelData.tint } }
                    HoverHandler { id: mh; cursorShape: Qt.PointingHandCursor }
                    TapHandler { onTapped: pw.setMode(modelData.key) }
                }
            }
        }
        Item {
            id: logout
            objectName: "powerLogout"
            x: 16 * pw.u; anchors.bottom: parent.bottom; anchors.bottomMargin: 16 * pw.u; width: parent.width - 32 * pw.u; height: 44 * pw.u
            RectangularShadow { anchors.fill: parent; radius: 14 * pw.u; offset.y: 2; blur: 8; color: ST.C.shadowSoft }
            // the bar clips its children to its rounded shape, so the hold fill never shows square corners
            ClippingRectangle {
                anchors.fill: parent; radius: 14 * pw.u
                color: lma.containsMouse ? QsSingletons.IslandTint.pillHover : QsSingletons.IslandTint.pill
                Behavior on color { ColorAnimation { duration: 140 } }
                Pour { id: pour; objectName: "powerLogoutFill"; anchors.fill: parent; level: lhold.progress; bulge: 16 * pw.u; wobble: 3 * pw.u }
                // the arrow rides on the front of the liquid
                G { objectName: "powerLogoutArrow"
                    x: Math.max(14 * pw.u, Math.min(countText.x - 30 * pw.u, pour.front - 30 * pw.u)); anchors.verticalCenter: parent.verticalCenter
                    text: N.ACTIONS.logout.glyph; font.pixelSize: 18 * pw.u
                    color: lhold.progress > 0 ? "white" : ST.C.text
                    Behavior on x { enabled: lhold.progress === 0; NumberAnimation { duration: 220; easing.type: Easing.OutCubic } } }
                T { x: 42 * pw.u; anchors.verticalCenter: parent.verticalCenter; text: "Log out"; font.weight: Font.DemiBold
                    opacity: lhold.progress > 0.04 ? 0 : 1
                    Behavior on opacity { NumberAnimation { duration: 140 } } }
                Dim { id: countText; anchors.right: parent.right; anchors.rightMargin: 14 * pw.u; anchors.verticalCenter: parent.verticalCenter
                      text: lhold.progress > 0 ? N.countdown(lhold.progress, N.HOLD_MS) : "Hold: your apps close"; font.pixelSize: ST.T.xs * pw.u
                      font.weight: lhold.progress > 0 ? Font.DemiBold : Font.Normal; font.features: { "tnum": 1 }
                      color: pour.front > countText.x + 12 * pw.u ? "white" : lhold.progress > 0 ? "#ffd0e0" : ST.C.textDim }
            }
            Hold { id: lhold; objectName: "powerHold-logout"; needed: true; pressed: lma.pressed; onDone: { pour.flash(); pw.run("logout") } }
            MouseArea { id: lma; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor }
        }
    }
}
