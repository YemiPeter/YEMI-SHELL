pragma Singleton
// YEMI-Shell: which Bluetooth device just connected or left (owner, 2026-12-24), for the island's
// Bluetooth strip. Checks the connected devices once a second while the adapter is on (a handful of
// devices; cheap) and emits changed(on) with `last` set to the device: name, type, battery, and the
// earbud parts when something reports them. Logic in qi/yemi/notchbt/notchbt.js.
//   qs ipc call btEvents fake connect "Sony Pulse Elite" audio-headset 0.82 ""
//   qs ipc call btEvents fake connect "AirPods Pro" audio-headset -1 "L:0.82,R:0.79,Case:0.15"
//   qs ipc call btEvents fake disconnect "Sony Pulse Elite" audio-headset -1 ""     (pretend, for checks)
import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Bluetooth
import "../qi/yemi/notchbt/notchbt.js" as B

Singleton {
    id: root
    readonly property var adapter: Bluetooth.defaultAdapter
    property var connectedNow: []
    property var last: null         // the device the island shows
    property bool lastOn: true      // connected (true) or left (false)
    signal changed(bool on)

    function snapshot() {
        const src = root.adapter && root.adapter.devices ? (root.adapter.devices.values || []) : [];
        const out = [];
        for (let i = 0; i < src.length; i++) {
            const d = src[i];
            if (d && d.connected)
                out.push(B.info(d.address, d.name || d.deviceName, d.icon, d.batteryAvailable, d.battery, []));
        }
        return out;
    }

    property bool ready: false
    Timer { interval: 3000; running: true; onTriggered: { root.connectedNow = root.snapshot(); root.ready = true } }
    Timer {
        interval: 1000; repeat: true
        running: root.ready && root.adapter !== null && root.adapter.enabled
        onTriggered: root.rescan()
    }

    // Bluetooth switched off takes every device along: nothing left to report when it is switched on again
    Connections { target: root.adapter; function onEnabledChanged() { if (!root.adapter.enabled) root.connectedNow = [] } }

    function rescan() {
        const now = root.snapshot();
        const d = B.diff(root.connectedNow, now);
        root.connectedNow = now;
        for (const it of d.removed) { root.last = it; root.lastOn = false; root.changed(false) }
        for (const it of d.added) { root.last = it; root.lastOn = true; root.changed(true) }
    }

    // Pretend (for checks): action "connect" or "disconnect"; battery -1 for none; parts "L:0.8,R:0.7,Case:0.2".
    function fake(action, name, kind, battery, parts) {
        root.last = B.info("fake", name, kind, battery >= 0, battery, B.parseParts(parts));
        root.lastOn = action !== "disconnect";
        root.changed(root.lastOn);
    }

    IpcHandler {
        target: "btEvents"
        function fake(action: string, name: string, kind: string, battery: real, parts: string): void { root.fake(action, name, kind, battery, parts) }
        function state(): string { return JSON.stringify({ last: root.last, on: root.lastOn, connected: root.connectedNow }) }
    }
}
