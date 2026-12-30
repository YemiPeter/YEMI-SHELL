// YEMI-Shell: the island's Display card (owner, 2026-12-26): brightness and Night light on their own card.
// Three looks, all built, one shown (Flags.islandDisplayLook; a Settings switch comes later):
//   horizon (C, the default): a sky that brightens with the level, the sun rising over hills, the slider on the
//     ground; Night light, warmth and quick levels underneath
//   dial (A): a glowing ring; a Night light card with the warmth strip; quick level pills
//   faders (B): tall brightness and warmth faders; a lit Night light tile with warmth presets; quick levels
// Brightness through services/Brightness.qml (brightnessctl), Night light through NightShift (hyprsunset).
// Tests hand in stand-ins (`light`, `night`), so they never change the real screen.
import QtQuick
import QtQuick.Shapes
import QtQuick.Effects
import qs.qi.services
import "../islandstyle.js" as ST
import "../notchwidgets" as NW
import "../../../services" as QsServices
import "../../../singletons" as QsSingletons
import "notchcontrols.js" as N

Item {
    id: disp
    objectName: "notchDisplay"
    property real u: 1
    property string family: ""
    property var light: QsServices.Brightness
    property var night: NightShift
    readonly property string look: N.normDisplayLook(QsSingletons.Flags.islandDisplayLook)
    readonly property color gold: "#ffc857"
    readonly property color amber: "#ff9f43"

    // what shows: the level being dragged, else the screen's
    property real want: -1
    readonly property real bri: want >= 0 ? want : (light ? light.brightness : 0.5)
    readonly property bool nightOn: !!(night && night.enabled)
    readonly property int kelvin: night ? night.temperature : 4500
    property real wantWarm: -1
    readonly property real warm: wantWarm >= 0 ? wantWarm : N.warmthOf(kelvin)
    // the bar at the screen's edge follows the finger; the screen a little behind it (one brightnessctl run per 60 ms, not per pixel)
    function setBri(v) { want = N.brightness(v); QsServices.VolumeOrigin.show("light", want, false); if (!apply.running) apply.start(); settle.restart() }
    Timer { id: apply; interval: 60; onTriggered: if (disp.light && disp.want >= 0) disp.light.setBrightness(disp.want) }
    Timer { id: settle; interval: 700; onTriggered: disp.want = -1 }
    function setWarm(f) { wantWarm = N.clamp01(f); if (!warmApply.running) warmApply.start(); warmSettle.restart() }
    Timer { id: warmApply; interval: 120; onTriggered: if (disp.night && disp.wantWarm >= 0) disp.night.setTemperature(N.kelvinOf(disp.wantWarm)) }
    Timer { id: warmSettle; interval: 900; onTriggered: disp.wantWarm = -1 }
    function toggleNight() { if (night) night.toggle() }

    // ── shared pieces ─────────────────────────────────────────────
    component T: Text { color: ST.C.text; font.pixelSize: ST.T.md * disp.u; elide: Text.ElideRight }
    component Dim: T { color: ST.C.textDim; font.pixelSize: ST.T.sm * disp.u }
    component G: Text { font.family: ST.ICON_FONT; color: ST.C.text }
    component Head: Row { property string glyph; property string name; spacing: 7 * disp.u
        G { text: parent.glyph; font.pixelSize: 15 * disp.u; color: disp.gold; anchors.verticalCenter: parent.verticalCenter }
        T { text: parent.name; font.weight: Font.DemiBold; font.pixelSize: ST.T.lg * disp.u; anchors.verticalCenter: parent.verticalCenter } }
    component Preset: Rectangle {
        id: pr
        property var p: ({})
        readonly property bool on: N.presetAt(disp.bri) >= 0 && N.PRESETS[N.presetAt(disp.bri)].key === p.key
        objectName: "displayPreset-" + (p.key || "")
        height: 34 * disp.u; radius: height / 2; width: prRow.implicitWidth + 24 * disp.u
        color: on ? disp.gold : hov.hovered ? QsSingletons.IslandTint.pillHover : QsSingletons.IslandTint.pill
        RectangularShadow { anchors.fill: parent; z: -1; radius: parent.radius; offset.y: 2; blur: 8; color: ST.C.shadowSoft }
        Row { id: prRow; anchors.centerIn: parent; spacing: 7 * disp.u
            G { text: pr.p.glyph || ""; font.pixelSize: 15 * disp.u; color: pr.on ? ST.C.ink : ST.C.text; anchors.verticalCenter: parent.verticalCenter }
            T { text: pr.p.name || ""; font.weight: Font.DemiBold; color: pr.on ? ST.C.ink : ST.C.text; anchors.verticalCenter: parent.verticalCenter }
            T { text: N.percent(pr.p.level) + "%"; color: pr.on ? "#5a4210" : ST.C.textDim; font.pixelSize: ST.T.sm * disp.u; anchors.verticalCenter: parent.verticalCenter } }
        HoverHandler { id: hov; cursorShape: Qt.PointingHandCursor }
        TapHandler { onTapped: disp.setBri(pr.p.level) }
    }
    component NightKey: NW.RaisedKey { objectName: "displayNightKey"; filled: disp.nightOn; accent: disp.amber; glyph: "\u{f0594}"; onPressed: disp.toggleNight() }
    component WarmStrip: Strip { objectName: "displayWarmth"; u: disp.u; warmth: true; groove: 10; ring: Qt.rgba(1, 0.62, 0.3, 1); value: disp.warm; onMoved: v => disp.setWarm(v) }

    Loader {
        anchors.fill: parent
        sourceComponent: disp.look === "dial" ? dialLook : disp.look === "faders" ? fadersLook : horizonLook
    }

    // ── C: the horizon (default) ──────────────────────────────────
    Component { id: horizonLook; Item {
        objectName: "displayLook-horizon"
        NW.LiftCard { u: disp.u; width: parent.width; height: 168 * disp.u
            Rectangle {
                id: sky
                objectName: "displaySky"
                x: 8 * disp.u; y: 8 * disp.u; width: parent.width - 16 * disp.u; height: parent.height - 16 * disp.u; radius: 14 * disp.u; clip: true
                readonly property var skyHi: N.skyTop(disp.bri)
                readonly property var skyLo: N.skyLow(disp.bri)
                gradient: Gradient {
                    GradientStop { position: 0; color: Qt.rgba(sky.skyHi[0], sky.skyHi[1], sky.skyHi[2], 1) }
                    GradientStop { position: 0.75; color: Qt.rgba(sky.skyLo[0], sky.skyLo[1], sky.skyLo[2], 1) } }
                Rectangle {
                    readonly property var at: N.sunAt(disp.bri, sky.width, sky.height)
                    width: 54 * disp.u; height: width; radius: width / 2; color: "#fff3c4"
                    x: at.x - width / 2; y: at.y - height / 2
                    layer.enabled: true
                    layer.effect: MultiEffect { shadowEnabled: true; shadowColor: "#ffd27a"; shadowBlur: 1.0; shadowOpacity: 1; shadowHorizontalOffset: 0; shadowVerticalOffset: 0 }
                }
                Shape {
                    anchors.fill: parent; preferredRendererType: Shape.CurveRenderer
                    ShapePath { fillColor: "#211f2b"; strokeColor: "transparent"
                        startX: 0; startY: sky.height * 0.79
                        PathCubic { x: sky.width * 0.49; y: sky.height * 0.74; control1X: sky.width * 0.16; control1Y: sky.height * 0.6; control2X: sky.width * 0.33; control2Y: sky.height * 0.92 }
                        PathCubic { x: sky.width; y: sky.height * 0.68; control1X: sky.width * 0.68; control1Y: sky.height * 0.55; control2X: sky.width * 0.84; control2Y: sky.height * 0.87 }
                        PathLine { x: sky.width; y: sky.height } PathLine { x: 0; y: sky.height } }
                    ShapePath { fillColor: "#12121a"; strokeColor: "transparent"
                        startX: 0; startY: sky.height * 0.91
                        PathCubic { x: sky.width; y: sky.height * 0.86; control1X: sky.width * 0.35; control1Y: sky.height * 0.78; control2X: sky.width * 0.65; control2Y: sky.height }
                        PathLine { x: sky.width; y: sky.height } PathLine { x: 0; y: sky.height } }
                }
                // Night light: a warm veil over the sky
                Rectangle { anchors.fill: parent; color: "#ff8a3d"; opacity: disp.nightOn ? 0.1 + 0.16 * disp.warm : 0
                            Behavior on opacity { NumberAnimation { duration: 300 } } }
                Column { x: 22 * disp.u; y: 16 * disp.u
                    T { objectName: "displayPct"; text: N.percent(disp.bri) + "%"; font.pixelSize: ST.T.d3 * disp.u; font.weight: Font.DemiBold; color: "white"
                        style: Text.Raised; styleColor: "#40000000"; font.features: { "tnum": 1 } }
                    T { text: "Brightness"; color: "#f3eee6"; font.weight: Font.DemiBold } }
                Strip { objectName: "displayStrip"; x: 22 * disp.u; y: sky.height - 38 * disp.u; width: sky.width - 44 * disp.u; u: disp.u
                        track: "#55000000"; c0: "#ffe9b0"; c1: disp.gold; value: disp.bri; onMoved: v => disp.setBri(v) }
            }
        }
        NW.LiftCard { u: disp.u; y: 178 * disp.u; width: 240 * disp.u; height: parent.height - y
            NightKey { x: 14 * disp.u; anchors.verticalCenter: parent.verticalCenter; size: 44 * disp.u }
            Column { x: 70 * disp.u; anchors.verticalCenter: parent.verticalCenter
                T { text: "Night light"; font.weight: Font.DemiBold; font.pixelSize: ST.T.lg * disp.u }
                Dim { text: N.nightLine(disp.nightOn, disp.kelvin) } } }
        NW.LiftCard { u: disp.u; x: 250 * disp.u; y: 178 * disp.u; width: 250 * disp.u; height: parent.height - y
            Dim { x: 14 * disp.u; y: 12 * disp.u; text: "Warmth  ·  " + N.kelvinText(N.kelvinOf(disp.warm)) }
            WarmStrip { x: 14 * disp.u; y: 40 * disp.u; width: parent.width - 28 * disp.u } }
        NW.LiftCard { u: disp.u; x: 510 * disp.u; y: 178 * disp.u; width: parent.width - x; height: parent.height - y
            Row { anchors.centerIn: parent; spacing: 26 * disp.u
                Repeater { model: N.PRESETS
                    Column { required property var modelData; required property int index; spacing: 4 * disp.u
                        objectName: "displayPreset-" + modelData.key
                        NW.RaisedKey { anchors.horizontalCenter: parent.horizontalCenter; size: 38 * disp.u; accent: disp.gold; glyph: modelData.glyph
                                       filled: N.presetAt(disp.bri) === index; onPressed: disp.setBri(modelData.level) }
                        Dim { anchors.horizontalCenter: parent.horizontalCenter; text: modelData.name; font.pixelSize: ST.T.xs * disp.u } } } } }
    } }

    // ── A: the dial ───────────────────────────────────────────────
    Component { id: dialLook; Item {
        objectName: "displayLook-dial"
        NW.LiftCard { u: disp.u; width: 290 * disp.u; height: parent.height
            Head { x: 16 * disp.u; y: 14 * disp.u; glyph: "\u{f05a8}"; name: "Brightness" }
            Dial { objectName: "displayDial"; u: disp.u; family: disp.family; anchors.horizontalCenter: parent.horizontalCenter; y: 40 * disp.u
                   value: disp.bri; glyph: "\u{f05a8}"; glyphGrow: 14; onMoved: v => disp.setBri(v) } }
        NW.LiftCard { u: disp.u; x: 300 * disp.u; width: parent.width - x; height: 140 * disp.u
            NightKey { x: 16 * disp.u; y: 16 * disp.u; size: 48 * disp.u }
            Column { x: 76 * disp.u; y: 18 * disp.u; spacing: 2 * disp.u
                T { text: "Night light"; font.pixelSize: ST.T.xl * disp.u; font.weight: Font.DemiBold }
                Dim { text: N.nightLine(disp.nightOn, disp.kelvin) } }
            // a switch, the same as the key
            Rectangle { objectName: "displayNightSwitch"; anchors.right: parent.right; anchors.rightMargin: 16 * disp.u; y: 26 * disp.u
                width: 52 * disp.u; height: 30 * disp.u; radius: height / 2; color: disp.nightOn ? disp.amber : QsSingletons.IslandTint.track
                Behavior on color { ColorAnimation { duration: 200 } }
                Rectangle { x: disp.nightOn ? parent.width - width - 3 * disp.u : 3 * disp.u; y: 3 * disp.u; width: 24 * disp.u; height: width; radius: width / 2; color: "white"
                            Behavior on x { NumberAnimation { duration: 200; easing.type: Easing.OutCubic } } }
                HoverHandler { cursorShape: Qt.PointingHandCursor }
                TapHandler { onTapped: disp.toggleNight() } }
            Row { x: 16 * disp.u; y: 82 * disp.u; spacing: 10 * disp.u
                Dim { text: "Cool"; anchors.verticalCenter: parent.verticalCenter }
                WarmStrip { width: 300 * disp.u; anchors.verticalCenter: parent.verticalCenter }
                Dim { text: "Warm"; anchors.verticalCenter: parent.verticalCenter } }
            Dim { x: 16 * disp.u; y: 112 * disp.u; text: N.kelvinText(N.kelvinOf(disp.warm)) + "  ·  easier on the eyes after dark"; color: ST.C.textFaint; font.pixelSize: ST.T.xs * disp.u }
        }
        NW.LiftCard { u: disp.u; x: 300 * disp.u; y: 150 * disp.u; width: parent.width - x; height: parent.height - y
            Dim { x: 16 * disp.u; y: 14 * disp.u; text: "Quick levels" }
            Row { x: 16 * disp.u; y: 44 * disp.u; spacing: 10 * disp.u
                Repeater { model: N.PRESETS; Preset { required property var modelData; p: modelData } } } }
    } }

    // ── B: the faders ─────────────────────────────────────────────
    Component { id: fadersLook; Item {
        objectName: "displayLook-faders"
        NW.LiftCard { u: disp.u; width: 120 * disp.u; height: parent.height
            Fader { objectName: "displayFader"; u: disp.u; family: disp.family; x: 14 * disp.u; y: 14 * disp.u; width: parent.width - 28 * disp.u; height: parent.height - 28 * disp.u
                    value: disp.bri; topColor: "#fff4d6"; bottomColor: disp.gold; glyph: "\u{f05a8}"; glyphColor: "#4a3208"; onMoved: v => disp.setBri(v) } }
        NW.LiftCard { u: disp.u; x: 130 * disp.u; width: 120 * disp.u; height: parent.height
            Fader { objectName: "displayWarmFader"; u: disp.u; family: disp.family; x: 14 * disp.u; y: 14 * disp.u; width: parent.width - 28 * disp.u; height: parent.height - 28 * disp.u
                    value: disp.warm; topColor: "#ffd29a"; bottomColor: "#ff7a2f"; glyph: "\u{f0594}"; glyphColor: "#3a1d05"
                    label: N.kelvinText(N.kelvinOf(disp.warm)).replace(" K", "K"); onMoved: v => disp.setWarm(v) } }
        NW.LiftCard { u: disp.u; x: 260 * disp.u; width: parent.width - x; height: 150 * disp.u
            // the Night light tile: lit amber when on
            Rectangle {
                objectName: "displayNightTile"
                x: 14 * disp.u; y: 14 * disp.u; width: 200 * disp.u; height: parent.height - 28 * disp.u; radius: 18 * disp.u
                color: QsSingletons.IslandTint.pill
                gradient: disp.nightOn ? lit : null
                Gradient { id: lit; GradientStop { position: 0; color: "#ffb15e" } GradientStop { position: 1; color: "#f2762e" } }
                RectangularShadow { anchors.fill: parent; z: -1; radius: parent.radius; offset.y: 4; blur: 14; color: disp.nightOn ? "#80ff8a3d" : ST.C.shadowSoft }
                G { x: 14 * disp.u; y: 12 * disp.u; text: "\u{f0594}"; font.pixelSize: 30 * disp.u; color: disp.nightOn ? "#3a1d05" : ST.C.text }
                Column { x: 14 * disp.u; anchors.bottom: parent.bottom; anchors.bottomMargin: 12 * disp.u
                    T { text: "Night light"; font.pixelSize: ST.T.xl * disp.u; font.weight: Font.DemiBold; color: disp.nightOn ? "#2b1503" : ST.C.text }
                    T { text: disp.nightOn ? "On  ·  tap to turn off" : "Off  ·  tap to turn on"; color: disp.nightOn ? "#5a300c" : ST.C.textDim; font.pixelSize: ST.T.sm * disp.u } }
                HoverHandler { cursorShape: Qt.PointingHandCursor }
                TapHandler { onTapped: disp.toggleNight() }
            }
            Column { x: 230 * disp.u; y: 18 * disp.u; spacing: 12 * disp.u
                Dim { text: "Warmth" }
                Row { spacing: 6 * disp.u
                    Repeater { model: N.WARMTH
                        Rectangle { required property var modelData; required property int index
                            readonly property bool on: disp.nightOn && N.warmthAt(disp.kelvin) === index
                            objectName: "displayWarm-" + modelData.label
                            height: 30 * disp.u; width: 70 * disp.u; radius: height / 2
                            color: on ? ST.C.text : wh.hovered ? QsSingletons.IslandTint.pillHover : QsSingletons.IslandTint.pill
                            T { anchors.centerIn: parent; text: modelData.label; font.weight: Font.DemiBold; color: parent.on ? ST.C.ink : ST.C.text }
                            HoverHandler { id: wh; cursorShape: Qt.PointingHandCursor }
                            TapHandler { onTapped: { if (disp.night) { disp.night.setTemperature(modelData.k); if (!disp.nightOn) disp.night.toggle() } } } } } }
                Dim { text: N.kelvinText(disp.kelvin) + "  ·  easier on the eyes after dark"; color: ST.C.textFaint; font.pixelSize: ST.T.xs * disp.u }
            }
        }
        NW.LiftCard { u: disp.u; x: 260 * disp.u; y: 160 * disp.u; width: parent.width - x; height: parent.height - y
            Row { x: 16 * disp.u; anchors.verticalCenter: parent.verticalCenter; spacing: 10 * disp.u
                Repeater { model: N.PRESETS; Preset { required property var modelData; p: modelData } } } }
    } }
}
