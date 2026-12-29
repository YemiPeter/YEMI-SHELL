// The bar's controls with stand-ins for everything they switch (qi/yemi/barpanel/BarModel.qml): no test that uses this one
// touches the real Wi-Fi, Bluetooth, screen, sound or power. Each stand-in keeps what it was asked to do in `calls`.
import QtQuick
import "../../../qi/yemi/barpanel" as Panel

Panel.BarModel {
    id: m
    property var calls: []
    function did(x) { calls = calls.concat([x]) }
    function leavePanel() { did("left") }
    session: QtObject { property bool canHibernate: true; function run(key) { m.did("power " + key) } }      // never a real sleep, restart or shut down

    net: QtObject {
        id: net
        property bool wired: false
        property bool wifiEnabled: true
        property var savedNetworks: ["Studio", "Library"]
        property bool scanning: false
        property int lookers: 0
        property var saved: [{ ssid: "Library", uuid: "2", last: 5 }, { ssid: "Studio", uuid: "1", last: 9 }, { ssid: "Hotel Lagos", uuid: "3", last: 1 }]
        property var networks: [{ ssid: "Studio", strength: 88, active: true, isSecure: true }, { ssid: "Cafe Aroma", strength: 61, active: false, isSecure: false },
            { ssid: "Library", strength: 47, active: false, isSecure: true }, { ssid: "Neighbour 5G", strength: 30, active: false, isSecure: true }]
        signal connectionFailed(string reason)
        function enableWifi(on) { m.did("wifi " + on); wifiEnabled = on; if (!on) disconnectFromNetwork() }
        function rescanWifi() { m.did("scan"); scanning = true }
        function look(on) { lookers += on ? 1 : -1 }
        function loadSaved() { m.did("saved") }
        function forgetNetwork(ssid) { m.did("forget " + ssid); saved = saved.filter(s => s.ssid !== ssid); savedNetworks = savedNetworks.filter(s => s !== ssid); networks = networks.map(n => n.ssid === ssid ? Object.assign({}, n, { active: false }) : n) }
        function disconnectFromNetwork() { m.did("leave"); networks = networks.map(n => Object.assign({}, n, { active: false })) }
        function connectToNetwork(ssid, password) { m.did("join " + ssid + (password ? " with a password" : "")) }
        function arrive(ssid) { networks = networks.map(n => Object.assign({}, n, { active: n.ssid === ssid })) }
    }
    bt: QtObject {
        id: bt
        property var adapter: QtObject { property bool enabled: true; property bool discovering: false }
        property var devices: [dev("Buds Pro", "audio-headset", "A1", true, true, 0.76), dev("MX Keys", "input-keyboard", "B2", true, false, 0),
            dev("Pixel 8", "phone", "C3", false, false, 0), dev("", "", "D4", false, false, 0)]
        function dev(name, icon, address, paired, connected, battery) {
            return { name: name, icon: icon, address: address, paired: paired, connected: connected, battery: battery, batteryAvailable: battery > 0,
                     connect: () => m.did("connect " + address), disconnect: () => { m.did("disconnect " + address); bt.set(address, { connected: false }) },
                     forget: () => { m.did("forget " + address); bt.devices = bt.devices.filter(d => d.address !== address) } };
        }
        function set(address, change) { devices = devices.map(d => d.address === address ? Object.assign({}, d, change) : d) }
        function pair(address) { m.did("pair " + address) }
    }
    light: QtObject { property bool backlightAvailable: true; property real brightness: 0.64; function setBrightness(v) { m.did("light " + v.toFixed(2)); brightness = v } }
    night: QtObject { property bool enabled: true; property int temperature: 3900; function toggle() { enabled = !enabled; m.did("night " + enabled) } function setTemperature(k) { m.did("warmth " + k); temperature = k } }
    sound: QtObject {
        id: sound
        property var speakers: QtObject { property string name: "alsa.speakers"; property string description: "Speakers"; property bool isSink: true; property bool isStream: false; property var audio: QtObject { property real volume: 0.48; property bool muted: false } }
        property var buds: QtObject { property string name: "bluez.buds"; property string description: "Buds Pro"; property bool isSink: true; property bool isStream: false; property var audio: QtObject { property real volume: 0.3; property bool muted: false } }
        property var out: speakers
        property var nodes: [speakers, buds]
        function pick(node) { m.did("output " + node.description); out = node }
    }
    awake: QtObject {
        property bool enabled: false
        property double until: 0
        property real remainingMs: 0
        function start(min) { m.did("awake " + min); enabled = true; remainingMs = min > 0 ? min * 60000 : 0; until = min > 0 ? new Date(2026, 11, 28, 8, 28).getTime() + min * 60000 : 0 }
        function stop() { m.did("asleep"); enabled = false; until = 0; remainingMs = 0 }
    }
    notes: QtObject { property bool on: false; property string level: "dnd"; property int held: 3 }
    power: QtObject {
        property bool present: true
        property int pct: 82
        property bool plugged: true
        property bool charging: true
        property bool full: false
        property real toEmpty: 0
        property real toFull: 2100
        property string mode: "balanced"
        property bool hasPerformance: true
        function setMode(k) { m.did("mode " + k); mode = k }
    }
}
