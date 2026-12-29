// YEMI-Shell: what the bar's controls show and change (owner, 2026-12-28; docs/BAR.md), in one place: the bar's button, the
// panel's two pages and its cards all read this one. It only joins the shell's own services, so the panel, the island and
// Settings are always the same switch. Its brightness and volume changes are marked quiet (VolumeOrigin.panel): the panel
// shows the level itself, nothing pops up for them. Tests hand in stand-ins (`net`, `bt`, `light`, `night`, `sound`,
// `awake`, `notes`, `power`, `session`) and never touch the real ones.
import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Bluetooth
import Quickshell.Services.Pipewire
import Quickshell.Services.UPower as UP
import qs.compositor
import qs.qi.services
import qs.qi.ui.topbar.statusarea.notifcenter
import "../../../services" as QsServices
import "../../../singletons" as QsSingletons
import "../notchnet/notchnet.js" as N
import "../notchcontrols/notchcontrols.js" as C
import "../notchsound/notchsound.js" as S
import "../dnd/dndlevels.js" as D
import "../bar/bar.js" as B
import "barpanel.js" as P

Item {
    id: m
    visible: false
    property bool live: false                 // the panel is open: follow every device's sound, not only the main one's
    // The night light's service looks every second whether it is on, so it starts with the panel's first opening, not before.
    property bool woken: false
    onLiveChanged: if (live) woken = true

    // ── Wi-Fi ─────────────────────────────────────────────────────
    property var net: QsServices.Network
    readonly property bool wired: !!(net && net.wired)
    readonly property bool wifiOn: !!(net && net.wifiEnabled)
    readonly property var networks: wifiOn ? N.networks(net.networks, net.savedNetworks) : []
    readonly property var wifi: networks.length && networks[0].active ? networks[0] : null       // the one in use
    readonly property string wifiName: wifi ? wifi.ssid : ""
    // the bar's icon, and the panel's: a cable, or how many of the Wi-Fi's parts are lit (bar.js)
    readonly property int signalNow: wifi ? wifi.pct : 0
    property int bars: 0
    onSignalNowChanged: bars = B.parts(signalNow, bars)
    Component.onCompleted: bars = B.parts(signalNow, 0)
    readonly property var link: B.link(wired, wifiOn, !!wifi, bars)
    readonly property int wifiBars: B.link(false, wifiOn, !!wifi, bars).bars                      // of the Wi-Fi itself, also with a cable in
    property string joining: ""
    property string joinError: ""
    property string refused: ""               // the network whose password was wrong: it is asked for again, also where it is saved
    readonly property bool searching: wifiOn && !!net && !!net.scanning
    readonly property var savedNets: net && net.saved ? P.savedList(net.saved, networks) : []
    onWifiNameChanged: if (joining && wifiName === joining) { joining = ""; joinError = ""; refused = "" }
    function setWifi(on) { joining = ""; joinError = ""; if (net) net.enableWifi(on) }
    function scan() { if (net && wifiOn) net.rescanWifi() }
    function watchWifi(on) { if (net && net.look) net.look(on); if (on && net && net.loadSaved) net.loadSaved() }     // while a card shows them
    function forgetWifi(ssid) { if (refused === ssid) refused = ""; if (net) net.forgetNetwork(ssid) }
    function leave() { if (net) net.disconnectFromNetwork() }
    function join(ssid, password) { joinError = ""; if (password) refused = ""; joining = ssid; joinEnd.restart(); if (net) net.connectToNetwork(ssid, password || "") }
    Timer { id: joinEnd; interval: 50000; onTriggered: m.unjoined("late") }
    Connections {
        target: m.net
        ignoreUnknownSignals: true
        function onConnectionFailed(reason) { const n = m.networks.find(x => x.ssid === m.joining); m.unjoined(P.failWhy(reason, !!n && n.secure)) }
    }
    function unjoined(why) {
        if (!joining) return;
        if (why === "password") refused = joining;
        joinError = P.failLine(why); joining = "";
    }

    // ── Bluetooth ─────────────────────────────────────────────────
    property var bt: null                     // a stand-in {adapter, devices, pair(address)}
    readonly property var adapter: bt ? bt.adapter : (Bluetooth.defaultAdapter || null)
    readonly property bool btThere: !!adapter
    readonly property bool btOn: btThere && !!adapter.enabled
    readonly property var devices: btOn ? N.devices(bt ? bt.devices : (Bluetooth.devices ? Bluetooth.devices.values : [])) : []
    readonly property var device: N.mainDevice(devices)                                            // the one shown big
    function iconOf(d) { return d ? P.deviceIcon(N.kindWord(d.icon), d.name) : "" }
    readonly property var blue: B.blue(btOn, iconOf(device))
    readonly property var connectedNames: devices.filter(d => d.connected).map(d => d.name)
    readonly property bool headphones: devices.some(d => d.connected && N.isAudio(d.icon))
    property string btBusy: ""                // the address being connected or paired
    property string btFailed: ""
    onDevicesChanged: if (btBusy && !pairing.running && devices.some(d => d.address === btBusy && d.connected)) btBusy = ""
    function setBluetooth(on) { if (btThere) adapter.enabled = on }
    function look(on) { if (btThere && adapter.discovering !== on && (btOn || !on)) adapter.discovering = on; if (on) lookEnd.restart(); else lookEnd.stop() }
    readonly property bool looking: btOn && !!adapter.discovering
    function forgetDevice(d) {                // gone from the list, and disconnected
        if (!d) return;
        if (btBusy === d.address) btBusy = "";
        if (btFailed === d.address) btFailed = "";
        if (d.ref && d.ref.forget) d.ref.forget();
    }
    function press(d) {                       // disconnect, connect or pair, whichever it needs
        if (!d) return;
        btFailed = "";
        if (d.connected) { if (d.ref && d.ref.disconnect) d.ref.disconnect(); return }
        if (btBusy) return;
        btBusy = d.address; btEnd.restart();
        if (d.paired) { if (d.ref && d.ref.connect) d.ref.connect(); return }
        if (bt && bt.pair) { bt.pair(d.address); return }
        pairing.exec(["sh", "-c", 'timeout 30 bluetoothctl pair "$1" && bluetoothctl trust "$1" && timeout 30 bluetoothctl connect "$1"', "sh", d.address]);
    }
    function deviceNote(d) {
        if (!d) return btOn ? "Pick a device below" : "";
        if (d.address === btBusy) return d.paired ? "Connecting…" : "Pairing…";
        if (d.address === btFailed) return "Did not answer";
        return d.connected ? (d.battery >= 0 ? "Battery " + d.battery + "%" : "Connected") : d.paired ? "Not connected" : "New";
    }
    Timer { id: lookEnd; interval: 25000; onTriggered: m.look(false) }
    Timer { id: btEnd; interval: 30000; onTriggered: if (m.btBusy && !pairing.running) { m.btFailed = m.btBusy; m.btBusy = "" } }
    Process {
        id: pairing
        stdout: StdioCollector {}
        stderr: StdioCollector {}
        onExited: code => { const a = m.btBusy; m.btBusy = ""; if (code !== 0) m.btFailed = a }
    }

    // ── Display ───────────────────────────────────────────────────
    property var light: QsServices.Brightness
    property var night: woken ? NightShift : null
    readonly property bool lightThere: !!(light && light.backlightAvailable)
    property real wantLight: -1               // what the finger asks for, until the screen has it
    readonly property real brightness: wantLight >= 0 ? wantLight : light ? light.brightness : 0.5
    readonly property bool nightOn: !!(night && night.enabled)
    property real wantWarm: -1
    readonly property real warmth: wantWarm >= 0 ? wantWarm : C.warmthOf(night ? night.temperature : 4500)
    // one brightnessctl run per 60 ms while dragging, always ending on the last value
    function setBrightness(v) { wantLight = C.brightness(v); if (!lightApply.running) lightApply.start(); lightSettle.restart() }
    function setNight(on) { if (night && nightOn !== on) night.toggle() }
    function setWarmth(f) { wantWarm = C.clamp01(f); warmApply.restart(); warmSettle.restart() }
    Timer { id: lightApply; interval: 60; onTriggered: if (m.light && m.wantLight >= 0) { QsServices.VolumeOrigin.panel("light"); m.light.setBrightness(m.wantLight) } }
    Timer { id: lightSettle; interval: 700; onTriggered: m.wantLight = -1 }
    Timer { id: warmApply; interval: 120; onTriggered: if (m.night && m.wantWarm >= 0) m.night.setTemperature(C.kelvinOf(m.wantWarm)) }
    Timer { id: warmSettle; interval: 900; onTriggered: m.wantWarm = -1 }

    // ── Volume ────────────────────────────────────────────────────
    property var sound: null                  // a stand-in {out, nodes, pick(node)}
    readonly property var out: sound ? sound.out : Pipewire.defaultAudioSink
    readonly property var outAudio: out ? out.audio : null
    readonly property var outs: S.devices(sound ? sound.nodes : Pipewire.nodes.values, null, false)
    readonly property string outName: S.deviceName(out) || "No output"
    readonly property real volume: outAudio ? outAudio.volume : 0
    readonly property bool muted: !outAudio || !!outAudio.muted || volume <= 0.001
    PwObjectTracker { objects: m.sound ? [] : [m.out].concat(m.live ? m.outs : []).filter(n => !!n) }
    function setVolume(v) {
        if (!outAudio) return;
        QsServices.VolumeOrigin.panel("sink");
        outAudio.volume = C.clamp01(v);
        if (outAudio.muted && v > 0) outAudio.muted = false;
    }
    function setSound(on) {                   // a volume of nothing comes back at 20 %, or turning it on would do nothing
        if (!outAudio) return;
        QsServices.VolumeOrigin.panel("sink");
        if (on && volume <= 0.001) outAudio.volume = 0.2;
        outAudio.muted = !on;
    }
    function pickOut(node) { if (sound) sound.pick(node); else Pipewire.preferredDefaultAudioSink = node }

    // ── Stay awake ────────────────────────────────────────────────
    property var awake: KeepAwake
    readonly property bool awakeOn: !!(awake && awake.enabled)
    property int steps: 12                    // the length picked, in 5 minutes; 0: no end
    readonly property bool endless: awakeOn ? !(awake.until > 0) : steps === 0
    readonly property real awakeUntil: awakeOn ? awake.until : 0
    readonly property real minutes: awakeOn && awake.until > 0 ? awake.remainingMs / 60000 : steps * P.STEP_MIN      // to go, or picked
    function setAwake(on) { if (!awake) return; if (on) awake.start(steps ? steps * P.STEP_MIN : -1); else awake.stop() }
    function setSteps(n) { steps = n ? P.clampSteps(n) : 0; if (awakeOn) awakeApply.restart() }                       // while it runs: from now on
    Timer { id: awakeApply; interval: 250; onTriggered: if (m.awakeOn) m.setAwake(true) }

    // ── Do not disturb ────────────────────────────────────────────
    property var notes: null                  // a stand-in {on, level, held}
    readonly property bool quietOn: notes ? notes.on : QsSingletons.Flags.dnd === true
    readonly property string level: D.level(notes ? notes.level : QsSingletons.Flags.dndLevel).key
    readonly property int held: notes ? notes.held : (NotifService.held ? NotifService.held.length : 0)
    function setQuiet(on) { if (notes) notes.on = on; else QsSingletons.Flags.dnd = on }
    function setLevel(k) { if (notes) { notes.level = k; notes.on = true } else { QsSingletons.Flags.dndLevel = k; QsSingletons.Flags.dnd = true } }

    // ── Battery ───────────────────────────────────────────────────
    property var power: null                  // a stand-in {present, pct, plugged, charging, full, toEmpty, toFull, mode, hasPerformance, setMode(k)}
    readonly property var alerts: QsServices.PowerAlerts
    readonly property bool batteryThere: power ? power.present : alerts.present
    readonly property var battery: power || ({ pct: alerts.pct, plugged: alerts.plugged, full: alerts.full, toEmpty: alerts.timeToEmpty,
        charging: alerts.fakePct >= 0 ? alerts.charging : !!alerts.dev && alerts.dev.state === UP.UPowerDeviceState.Charging, toFull: alerts.dev ? alerts.dev.timeToFull : 0 })
    readonly property string mode: power ? power.mode : UP.PowerProfiles.profile === UP.PowerProfile.PowerSaver ? "saver"
        : UP.PowerProfiles.profile === UP.PowerProfile.Performance ? "performance" : "balanced"
    readonly property bool hasPerformance: power ? power.hasPerformance : UP.PowerProfiles.hasPerformanceProfile
    function setMode(k) {
        if (power) { power.setMode(k); return }
        UP.PowerProfiles.profile = k === "saver" ? UP.PowerProfile.PowerSaver : k === "performance" ? UP.PowerProfile.Performance : UP.PowerProfile.Balanced;
    }

    // ── Power: lock, sleep, restart... ────────────────────────────
    property var session: null                // a stand-in {canHibernate, run(key)}
    property bool logindHibernate: false
    readonly property bool canHibernate: session ? session.canHibernate === true : logindHibernate
    Process {                                 // only asks
        running: m.woken && !m.session
        command: ["busctl", "call", "org.freedesktop.login1", "/org/freedesktop/login1", "org.freedesktop.login1.Manager", "CanHibernate"]
        stdout: StdioCollector { onStreamFinished: m.logindHibernate = P.canHibernate(text) }
        stderr: StdioCollector {}
    }
    // Never while the panel is closing: a hold that was going on then ends nothing.
    function act(key) {
        if (!live) return false;
        if (session) { session.run(key); return true }
        const argv = C.actionArgv(key, Quickshell.env("RICE_HOME") || (Quickshell.env("HOME") + "/.config"), Compositor.runningCompositor);
        if (!argv.length) return false;
        Quickshell.execDetached(argv);
        return true;
    }
    function leavePanel() { QsServices.BarControls.close() }

    // ── the buttons ───────────────────────────────────────────────
    readonly property var missing: [btThere ? "" : "bluetooth", batteryThere ? "" : "battery", outAudio ? "" : "volume", ""]
    readonly property var buttons: P.shown(QsSingletons.Flags.barControlsOff, missing)
    readonly property var on: ({ wifi: wifiOn, bluetooth: btOn, display: nightOn, volume: !muted, awake: awakeOn, quiet: quietOn, battery: mode === "saver" })    // what a hold switches
    readonly property var says: ({
        wifi: P.wifiState(wifiOn, wifiName), bluetooth: P.bluetoothState(btOn, connectedNames), display: P.displayState(lightThere, C.percent(brightness), nightOn),
        volume: P.volumeState(muted, Math.round(volume * 100)), awake: P.awakeState(awakeOn, awakeUntil), quiet: quietOn ? D.level(level).name : "Off",
        battery: P.batteryState(battery, mode === "saver") })
    function flip(key) {
        const to = !on[key];
        if (key === "wifi") setWifi(to); else if (key === "bluetooth") setBluetooth(to); else if (key === "display") setNight(to);
        else if (key === "volume") setSound(to); else if (key === "awake") setAwake(to); else if (key === "quiet") setQuiet(to);
        else if (key === "battery") setMode(to ? "saver" : "balanced");
    }
    function openSettings(page) { QsServices.BarControls.close(); SettingsLauncher.open(page) }
}
