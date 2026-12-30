// YEMI-Shell: the island's Volume card (owner, 2026-12-26): the all-sound volume, mute, where the sound goes,
// the mic and the apps playing, on their own card. Three looks, all built, one shown (Flags.islandVolumeLook;
// a Settings switch comes later):
//   wave (C, the default): a sound wave lit up to the level, the slider under it; mute, outputs, mic underneath
//   dial (A): a glowing ring; mute and output pills; the apps playing with their own lines
//   faders (B): tall volume and mic faders; big output tiles; mute everything with the apps playing
// Data: Pipewire through Quickshell (the defaults, the outputs, the app streams grouped by rosa's AudioApps;
// words from notchsound.js). Tests hand in stand-ins (`outAudio`, `micAudio`, `devices`, `apps`, `pickFn`).
import QtQuick
import QtQuick.Effects
import Quickshell.Services.Pipewire
import qs.qi.services
import "../islandstyle.js" as ST
import "../notchwidgets" as NW
import "../notchsound/notchsound.js" as S
import "../../../services" as QsServices
import "../../../singletons" as QsSingletons
import "notchcontrols.js" as N

Item {
    id: vol
    objectName: "notchVolume"
    property real u: 1
    property string family: ""
    readonly property string look: N.normVolumeLook(QsSingletons.Flags.islandVolumeLook)
    readonly property color hi: "#a99bff"
    readonly property color lo: "#5f6cf0"
    readonly property color micTint: "#3fcf8e"

    property var out: Pipewire.defaultAudioSink
    property var mic: Pipewire.defaultAudioSource
    property var outAudio: out ? out.audio : null
    property var micAudio: mic ? mic.audio : null
    readonly property var nodes: Pipewire.nodes.values
    readonly property var streams: S.appStreams(nodes, false)
    property var apps: AudioApps.groups(streams, true)
    property var devices: S.devices(nodes, out, false)
    property var pickFn: null
    PwObjectTracker { objects: vol.visible ? [vol.out, vol.mic].filter(x => !!x).concat(vol.streams, S.devices(vol.nodes, vol.out, false)) : [] }

    // what shows: the level being dragged, else the speaker's (it answers late)
    property real want: -1
    property real wantMic: -1
    Timer { id: settle; interval: 700; onTriggered: { vol.want = -1; vol.wantMic = -1 } }
    readonly property real level: want >= 0 ? want : outAudio ? Math.min(1, outAudio.volume) : 0
    readonly property bool muted: !!(outAudio && outAudio.muted)
    readonly property real micLevel: wantMic >= 0 ? wantMic : micAudio ? Math.min(1, micAudio.volume) : 0
    readonly property string outName: S.deviceName(out) || (devices.length ? S.deviceName(devices[0]) : "")
    // changed on the island: the bar at the screen's right edge shows it (services/VolumeOrigin.qml)
    function setVol(v) { if (outAudio) { want = N.clamp01(v); settle.restart(); QsServices.VolumeOrigin.show("sink", want, muted && !(v > 0)); outAudio.volume = want; if (outAudio.muted && v > 0) outAudio.muted = false } }
    function toggleMute() { if (outAudio) { QsServices.VolumeOrigin.show("sink", level, !outAudio.muted); outAudio.muted = !outAudio.muted } }
    function setMic(v) { if (micAudio) { wantMic = N.clamp01(v); settle.restart(); QsServices.VolumeOrigin.show("source", wantMic, micAudio.muted); micAudio.volume = wantMic } }
    function pick(node) { if (pickFn) pickFn(node); else Pipewire.preferredDefaultAudioSink = node }
    function appAudio(app) { return app && app.nodes && app.nodes.length ? app.nodes[0].audio : null }
    function setApp(app, v) { for (const n of (app.nodes || [])) if (n.audio) n.audio.volume = N.clamp01(v) }

    // ── shared pieces ─────────────────────────────────────────────
    component T: Text { color: ST.C.text; font.pixelSize: ST.T.md * vol.u; elide: Text.ElideRight }
    component Dim: T { color: ST.C.textDim; font.pixelSize: ST.T.sm * vol.u }
    component G: Text { font.family: ST.ICON_FONT; color: ST.C.text }
    component Head: Row { property string glyph; property string name; spacing: 7 * vol.u
        G { text: parent.glyph; font.pixelSize: 15 * vol.u; color: vol.hi; anchors.verticalCenter: parent.verticalCenter }
        T { text: parent.name; font.weight: Font.DemiBold; font.pixelSize: ST.T.lg * vol.u; anchors.verticalCenter: parent.verticalCenter } }
    component MuteKey: NW.RaisedKey { objectName: "volumeMute"; filled: vol.muted; accent: "#ff6b6b"; glyph: vol.muted ? "\u{f0581}" : "\u{f057e}"; onPressed: vol.toggleMute() }
    // a device pill: its glyph and name, the current one lit
    component Dev: Rectangle {
        id: dv
        property var node: null
        readonly property bool on: node === vol.out || (vol.devices.length && node === vol.devices[0] && !vol.out)
        objectName: "volumeDevice-" + S.deviceName(node)
        height: 34 * vol.u; radius: height / 2; width: Math.min(150 * vol.u, dvRow.implicitWidth + 24 * vol.u)
        color: on ? ST.C.text : dh.hovered ? QsSingletons.IslandTint.pillHover : QsSingletons.IslandTint.pill
        RectangularShadow { anchors.fill: parent; z: -1; radius: parent.radius; offset.y: 2; blur: 8; color: ST.C.shadowSoft }
        Row { id: dvRow; anchors.centerIn: parent; spacing: 7 * vol.u
            G { text: S.kindGlyph(S.deviceKind(dv.node)); font.pixelSize: 15 * vol.u; color: dv.on ? ST.C.ink : ST.C.text; anchors.verticalCenter: parent.verticalCenter }
            T { text: S.deviceName(dv.node); width: Math.min(implicitWidth, 100 * vol.u); font.weight: Font.DemiBold; color: dv.on ? ST.C.ink : ST.C.text; anchors.verticalCenter: parent.verticalCenter } }
        HoverHandler { id: dh; cursorShape: Qt.PointingHandCursor }
        TapHandler { onTapped: if (!dv.on) vol.pick(dv.node) }
    }
    // an app: its letter tile, name, own line and percentage
    component AppLine: Item {
        id: al
        property var app: null
        readonly property var audio: vol.appAudio(app)
        objectName: "volumeApp-" + S.appName(app)
        height: 26 * vol.u
        Rectangle { width: 22 * vol.u; height: width; radius: 7 * vol.u; color: N.appTint(S.appName(al.app)); anchors.verticalCenter: parent.verticalCenter
            T { anchors.centerIn: parent; text: N.appLetter(S.appName(al.app)); color: "white"; font.weight: Font.Bold; font.pixelSize: 11 * vol.u } }
        T { x: 30 * vol.u; width: 70 * vol.u; text: S.appName(al.app); anchors.verticalCenter: parent.verticalCenter }
        Strip { x: 104 * vol.u; width: al.width - 104 * vol.u - 42 * vol.u; anchors.verticalCenter: parent.verticalCenter; u: vol.u; groove: 6
                c0: ST.C.text; c1: ST.C.text; value: al.audio ? Math.min(1, al.audio.volume) : 0; onMoved: v => vol.setApp(al.app, v) }
        Dim { anchors.right: parent.right; text: al.audio && al.audio.muted ? "Muted" : N.percent(al.audio ? al.audio.volume : 0) + "%"; anchors.verticalCenter: parent.verticalCenter }
    }

    Loader {
        anchors.fill: parent
        sourceComponent: vol.look === "dial" ? dialLook : vol.look === "faders" ? fadersLook : waveLook
    }

    // ── C: the wave (default) ─────────────────────────────────────
    Component { id: waveLook; Item {
        objectName: "volumeLook-wave"
        NW.LiftCard { u: vol.u; width: parent.width; height: 168 * vol.u
            Rectangle {
                id: stage
                x: 8 * vol.u; y: 8 * vol.u; width: parent.width - 16 * vol.u; height: parent.height - 16 * vol.u; radius: 14 * vol.u; clip: true
                gradient: Gradient { GradientStop { position: 0; color: "#1b1838" } GradientStop { position: 1; color: "#0f0e1f" } }
                Row {
                    objectName: "volumeWave"
                    anchors.bottom: parent.bottom; anchors.bottomMargin: 46 * vol.u; anchors.right: parent.right; anchors.rightMargin: 22 * vol.u
                    spacing: 5 * vol.u
                    readonly property var bars: N.wave(56)
                    Repeater { model: parent.bars
                        Rectangle { required property var modelData; required property int index
                            readonly property real f: index / 55
                            readonly property bool lit: !vol.muted && f <= vol.level
                            width: 4 * vol.u; height: (8 + 70 * modelData) * vol.u; radius: 2 * vol.u; anchors.bottom: parent.bottom
                            color: lit ? Qt.rgba(0.66 + 0.25 * f, 0.6 + 0.1 * f, 1, 1) : "#33325a"
                            Behavior on color { ColorAnimation { duration: 140 } } } }
                }
                Column { x: 22 * vol.u; y: 16 * vol.u
                    T { objectName: "volumePct"; text: vol.muted ? "Muted" : N.percent(vol.level) + "%"; font.pixelSize: ST.T.d3 * vol.u; font.weight: Font.DemiBold; color: "white"; font.features: { "tnum": 1 } }
                    T { text: "Volume  ·  " + (vol.outName || "No output"); width: 170 * vol.u; color: "#cfc9ff"; font.weight: Font.DemiBold } }
                Strip { objectName: "volumeStrip"; x: 22 * vol.u; y: stage.height - 38 * vol.u; width: stage.width - 44 * vol.u; u: vol.u
                        track: "#2a2850"; c0: "#e4ddff"; c1: vol.hi; value: vol.level; onMoved: v => vol.setVol(v) }
            }
        }
        NW.LiftCard { u: vol.u; y: 178 * vol.u; width: 240 * vol.u; height: parent.height - y
            MuteKey { x: 14 * vol.u; anchors.verticalCenter: parent.verticalCenter; size: 44 * vol.u }
            Column { x: 70 * vol.u; anchors.verticalCenter: parent.verticalCenter
                T { text: vol.muted ? "Muted" : "Mute"; font.weight: Font.DemiBold; font.pixelSize: ST.T.lg * vol.u }
                Dim { text: vol.muted ? "Tap to bring the sound back" : "Sound is on" } } }
        NW.LiftCard { u: vol.u; x: 250 * vol.u; y: 178 * vol.u; width: 250 * vol.u; height: parent.height - y
            Row { anchors.centerIn: parent; spacing: 18 * vol.u
                Repeater { model: vol.devices.slice(0, 3)
                    Column { required property var modelData; spacing: 4 * vol.u
                        readonly property bool on: modelData === vol.out || (!vol.out && index === 0)
                        required property int index
                        objectName: "volumeOut-" + index
                        NW.RaisedKey { anchors.horizontalCenter: parent.horizontalCenter; size: 38 * vol.u; filled: parent.on; accent: vol.hi
                                       glyph: S.kindGlyph(S.deviceKind(modelData)); onPressed: if (!parent.on) vol.pick(modelData) }
                        Dim { anchors.horizontalCenter: parent.horizontalCenter; width: Math.min(implicitWidth, 64 * vol.u); horizontalAlignment: Text.AlignHCenter
                              text: S.deviceName(modelData); font.pixelSize: ST.T.xs * vol.u } } }
                Dim { visible: vol.devices.length === 0; text: "No outputs" } } }
        NW.LiftCard { u: vol.u; x: 510 * vol.u; y: 178 * vol.u; width: parent.width - x; height: parent.height - y
            G { x: 14 * vol.u; y: 14 * vol.u; text: "\u{f036c}"; font.pixelSize: 18 * vol.u; color: vol.micTint }
            Dim { x: 38 * vol.u; y: 15 * vol.u; text: vol.micAudio ? "Mic  ·  " + (vol.micAudio.muted ? "Muted" : N.percent(vol.micLevel) + "%") : "No microphone" }
            Strip { objectName: "volumeMic"; x: 14 * vol.u; y: 40 * vol.u; width: parent.width - 28 * vol.u; u: vol.u; c0: "#9af0c4"; c1: vol.micTint
                    value: vol.micLevel; onMoved: v => vol.setMic(v) } }
    } }

    // ── A: the dial ───────────────────────────────────────────────
    Component { id: dialLook; Item {
        objectName: "volumeLook-dial"
        NW.LiftCard { u: vol.u; width: 290 * vol.u; height: parent.height
            Head { x: 16 * vol.u; y: 14 * vol.u; glyph: "\u{f057e}"; name: "Volume" }
            Dial { objectName: "volumeDial"; u: vol.u; family: vol.family; anchors.horizontalCenter: parent.horizontalCenter; y: 40 * vol.u
                   value: vol.muted ? 0 : vol.level; c0: "#e4ddff"; c1: vol.hi; c2: vol.lo; glyph: vol.muted ? "\u{f0581}" : "\u{f057e}"; onMoved: v => vol.setVol(v) } }
        NW.LiftCard { u: vol.u; x: 300 * vol.u; width: parent.width - x; height: 120 * vol.u
            MuteKey { x: 16 * vol.u; y: 16 * vol.u; size: 48 * vol.u }
            Column { x: 76 * vol.u; y: 18 * vol.u; spacing: 2 * vol.u
                T { text: vol.muted ? "Muted" : "Sound on"; font.pixelSize: ST.T.xl * vol.u; font.weight: Font.DemiBold }
                Dim { text: vol.muted ? "Tap the key to bring it back" : "Tap the key to mute" } }
            Row { x: 16 * vol.u; y: 74 * vol.u; spacing: 8 * vol.u
                Repeater { model: vol.devices.slice(0, 3); Dev { required property var modelData; node: modelData } } }
        }
        NW.LiftCard { u: vol.u; x: 300 * vol.u; y: 130 * vol.u; width: parent.width - x; height: parent.height - y
            Dim { x: 16 * vol.u; y: 12 * vol.u; text: vol.apps.length ? "Playing now" : "Nothing playing" }
            Column { x: 16 * vol.u; y: 36 * vol.u; width: parent.width - 32 * vol.u; spacing: 6 * vol.u
                Repeater { model: vol.apps.slice(0, 3); AppLine { required property var modelData; width: parent.width; app: modelData } } }
        }
    } }

    // ── B: the faders ─────────────────────────────────────────────
    Component { id: fadersLook; Item {
        objectName: "volumeLook-faders"
        NW.LiftCard { u: vol.u; width: 120 * vol.u; height: parent.height
            Fader { objectName: "volumeFader"; u: vol.u; family: vol.family; x: 14 * vol.u; y: 14 * vol.u; width: parent.width - 28 * vol.u; height: parent.height - 28 * vol.u
                    value: vol.muted ? 0 : vol.level; topColor: "#ece8ff"; bottomColor: vol.hi; glyph: vol.muted ? "\u{f0581}" : "\u{f057e}"; glyphColor: "#1d1a33"
                    label: vol.muted ? "Muted" : N.percent(vol.level) + "%"; onMoved: v => vol.setVol(v) } }
        NW.LiftCard { u: vol.u; x: 130 * vol.u; width: 120 * vol.u; height: parent.height
            Fader { objectName: "volumeMicFader"; u: vol.u; family: vol.family; x: 14 * vol.u; y: 14 * vol.u; width: parent.width - 28 * vol.u; height: parent.height - 28 * vol.u
                    value: vol.micLevel; topColor: "#c9f7dd"; bottomColor: vol.micTint; glyph: "\u{f036c}"; glyphColor: "#0b3320"; onMoved: v => vol.setMic(v) } }
        NW.LiftCard { u: vol.u; x: 260 * vol.u; width: parent.width - x; height: 150 * vol.u
            Dim { x: 16 * vol.u; y: 14 * vol.u; text: "Sound goes to" }
            Row { x: 16 * vol.u; y: 40 * vol.u; spacing: 10 * vol.u
                Repeater { model: vol.devices.slice(0, 3)
                    Rectangle { required property var modelData; required property int index
                        readonly property bool on: modelData === vol.out || (!vol.out && index === 0)
                        objectName: "volumeTile-" + index
                        width: 148 * vol.u; height: 94 * vol.u; radius: 16 * vol.u
                        color: QsSingletons.IslandTint.pill
                        gradient: on ? lit : null
                        Gradient { id: lit; GradientStop { position: 0; color: "#b8adff" } GradientStop { position: 1; color: "#6d6af2" } }
                        RectangularShadow { anchors.fill: parent; z: -1; radius: parent.radius; offset.y: 3; blur: 10; color: parent.on ? "#806d6af2" : ST.C.shadowSoft }
                        G { x: 12 * vol.u; y: 10 * vol.u; text: S.kindGlyph(S.deviceKind(modelData)); font.pixelSize: 24 * vol.u; color: parent.on ? "#16133a" : ST.C.text }
                        Column { x: 12 * vol.u; width: parent.width - 24 * vol.u; anchors.bottom: parent.bottom; anchors.bottomMargin: 10 * vol.u
                            T { width: parent.width; text: S.deviceName(modelData); font.weight: Font.DemiBold; color: parent.parent.on ? "#16133a" : ST.C.text }
                            T { text: S.kindLine(S.deviceKind(modelData)); font.pixelSize: ST.T.xs * vol.u; color: parent.parent.on ? "#2d2870" : ST.C.textDim } }
                        HoverHandler { cursorShape: Qt.PointingHandCursor }
                        TapHandler { onTapped: if (!parent.on) vol.pick(modelData) } } }
                Dim { visible: vol.devices.length === 0; text: "No outputs" } }
        }
        NW.LiftCard { u: vol.u; x: 260 * vol.u; y: 160 * vol.u; width: parent.width - x; height: parent.height - y
            MuteKey { x: 16 * vol.u; anchors.verticalCenter: parent.verticalCenter; size: 44 * vol.u }
            Column { x: 72 * vol.u; anchors.verticalCenter: parent.verticalCenter
                T { text: vol.muted ? "Everything muted" : "Mute everything"; font.weight: Font.DemiBold; font.pixelSize: ST.T.lg * vol.u }
                Dim { text: "Mic stays as it is" } }
            Row { anchors.right: parent.right; anchors.rightMargin: 16 * vol.u; anchors.verticalCenter: parent.verticalCenter; spacing: -6 * vol.u
                Repeater { model: vol.apps.slice(0, 4)
                    Rectangle { required property var modelData; width: 30 * vol.u; height: width; radius: 10 * vol.u; color: N.appTint(S.appName(modelData)); border.width: 2; border.color: "#2b2c32"
                        T { anchors.centerIn: parent; text: N.appLetter(S.appName(modelData)); color: "white"; font.weight: Font.Bold } } }
                Dim { leftPadding: 14 * vol.u; text: N.appsLine(vol.apps.length); anchors.verticalCenter: parent.verticalCenter } }
        }
    } }
}
