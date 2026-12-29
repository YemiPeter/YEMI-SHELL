pragma Singleton

import Quickshell
import Quickshell.Io
import Quickshell.Networking
import QtQuick
import "../singletons" as QsSingletons
import "../qi/yemi/notchnet/notchnet.js" as Nets

Singleton {
    id: root

    // ── Native wifi device selection ─────────────────────────────────────────
    // Prefer a Station-mode wifi device; fall back to any wifi device if mode is
    // not exposed. Guards against a phantom / AP-mode / p2p device being first.
    readonly property var wifiDev: Networking.devices.values.find(d =>
        d && d.type === DeviceType.Wifi &&
        (d.mode === undefined || d.mode === WifiDeviceMode.Station)
    ) ?? null

    readonly property var nativeNetworks: wifiDev ? wifiDev.networks.values : []

    // ── Public API (names preserved for UI compatibility) ────────────────────
    readonly property list<AccessPoint> networks: []

    readonly property AccessPoint active: networks.find(n => n.active) ?? null
    property bool wifiEnabled: Networking.wifiEnabled
    readonly property bool scanning: rescanProc.running

    readonly property bool connected: active !== null
    // a cable, or a phone on a cable, that is connected: it carries the internet before Wi-Fi does (the bar's icon)
    readonly property bool wired: Networking.devices.values.some(d => !!d && d.type === DeviceType.Wired && d.connected)
    readonly property string ssid: active ? active.ssid : "Not Connected"
    readonly property int signalStrength: active ? active.strength : 0

    property var savedNetworks: []
    property bool pollingActive: true

    // Surfaces native connection failures (bad password, timeout, etc.) so they
    // are not silently dropped. A future UI may bind this.
    signal connectionFailed(string reason)

    // ── Adapter: native WifiNetwork -> old .ssid/.strength/.active/.isSecure ──
    component AccessPoint: QtObject {
        required property var lastIpcObject
        readonly property string ssid: lastIpcObject?.name ?? ""
        readonly property string bssid: ""            // native WifiNetwork exposes no bssid
        readonly property int strength: Math.round((lastIpcObject?.signalStrength ?? 0) * 100)      // 0..100; Quickshell gives 0..1
        readonly property int frequency: 0            // native exposes none
        readonly property bool active: lastIpcObject?.connected ?? false
        readonly property string security: (lastIpcObject?.security !== undefined) ? String(lastIpcObject.security) : ""
        // isSecure treats every non-Open security as secured, INCLUDING
        // WifiSecurityType.Unknown. ASSUMPTION (unverified): Unknown ==
        // encrypted-but-undetermined; safer to show as secured than open.
        // "Enhanced open" (Owe) is encrypted and asks for nothing.
        readonly property bool isSecure: lastIpcObject?.security !== undefined && ![WifiSecurityType.Open, WifiSecurityType.Owe].includes(lastIpcObject.security)
        readonly property bool known: lastIpcObject?.known ?? false                 // saved, whatever its profile is called
        readonly property bool needsUser: [WifiSecurityType.WpaEap, WifiSecurityType.Wpa2Eap, WifiSecurityType.Wpa3SuiteB192, WifiSecurityType.DynamicWep, WifiSecurityType.Leap].includes(lastIpcObject?.security)
    }

    Component {
        id: apComp
        AccessPoint {}
    }

    // ── Rebuild the adapter list from native networks ────────────────────────
    // Dedupe by SSID (prefer the connected one). Keeps the ListView stable and
    // yields one row per SSID regardless of whether the native model is
    // per-BSSID or per-SSID.
    function rebuildNetworks() {
        const native = Array.from(root.nativeNetworks)
        const byName = new Map()
        for (const n of native) {
            const name = n.name ?? ""
            if (!name) continue
            const ex = byName.get(name)
            if (!ex || (n.connected && !ex.connected))
                byName.set(name, n)
        }
        const chosen = Array.from(byName.values())

        const rNetworks = root.networks
        const destroyed = rNetworks.filter(rn =>
            !chosen.find(n => n.name === rn.lastIpcObject?.name))
        for (const rn of destroyed) {
            rNetworks.splice(rNetworks.indexOf(rn), 1)
            rn.destroy()
        }
        for (const n of chosen) {
            const match = rNetworks.find(rn => rn.lastIpcObject?.name === n.name)
            if (match) match.lastIpcObject = n
            else rNetworks.push(apComp.createObject(root, { lastIpcObject: n }))
        }
    }

    onNativeNetworksChanged: root.rebuildNetworks()
    Component.onCompleted: root.rebuildNetworks()

    // ── Controls ─────────────────────────────────────────────────────────────
    function enableWifi(enabled: bool): void {
        Networking.wifiEnabled = enabled
    }

    function toggleWifi(): void {
        Networking.wifiEnabled = !Networking.wifiEnabled
    }

    // Networks never joined before are in the list only while Quickshell's scanner is on (its WifiDevice.scannerEnabled), so
    // whoever shows networks says so: look(true) while it shows them, look(false) after. A rescan alone keeps it on 2 minutes.
    property int lookers: 0
    function look(on: bool): void { root.lookers = Math.max(0, root.lookers + (on ? 1 : -1)); root.scanner() }
    function scanner(): void { if (root.wifiDev) root.wifiDev.scannerEnabled = root.lookers > 0 || lookEnd.running }
    Timer { id: lookEnd; interval: 120000; onTriggered: root.scanner() }
    onWifiDevChanged: if (root.lookers > 0 || lookEnd.running) root.scanner()

    // `scanning` is this nmcli run: it ends when the hardware has really finished looking.
    function rescanWifi(): void {
        lookEnd.restart()
        root.scanner()
        rescanProc.running = true
    }

    // Join a network. The password goes to NetworkManager over its own bus (connectWithPsk), never on a command line; where the
    // network is saved already it replaces the old one. A failure comes back as connectionFailed(reason), whenever it comes.
    function connectToNetwork(ssid: string, password: string): void {
        if (!ssid || ssid.trim().length === 0) {
            console.error("[Network] Invalid SSID: empty")
            return
        }
        const net = root.nativeNetworks.find(n => n.name === ssid) ?? null
        if (root.trying) { root.trying.destroy(); root.trying = null }
        const psk = !!net && [WifiSecurityType.WpaPsk, WifiSecurityType.Wpa2Psk, WifiSecurityType.Sae].includes(net.security)
        if (net && (!password || psk)) {
            root.trying = tryComp.createObject(root, { net: net, fresh: !net.known })
            if (password) net.connectWithPsk(password)
            else net.connect()
        } else if (password) {
            connectProc.exec(["nmcli", "dev", "wifi", "connect", ssid, "password", password])      // an old kind of lock (WEP)
        } else {
            connectProc.exec(["nmcli", "connection", "up", "id", ssid])                              // saved, not in sight (hidden)
        }
    }

    // One try at joining: it ends joined, refused, or without an answer. A network that was new and could not be joined is
    // forgotten again, or it would count as saved, with the wrong password, and never ask for the right one.
    property var trying: null
    Component {
        id: tryComp
        QtObject {
            id: attempt
            property var net: null
            property bool fresh: false
            property bool began: false
            function end(reason) {
                if (root.trying !== attempt) return
                root.trying = null
                if (reason !== "" && attempt.fresh && attempt.net) attempt.net.forget()
                if (reason !== "") root.connectionFailed(reason)
                checkSavedProc.running = true
                attempt.destroy()
            }
            property var ears: Connections {
                target: attempt.net
                function onConnectionFailed(reason) { attempt.end(ConnectionFailReason.toString(reason)) }
                function onStateChanged() {
                    const s = attempt.net.state
                    if (s === ConnectionState.Connecting) { attempt.began = true; attempt.quiet.stop() }
                    else if (s === ConnectionState.Connected) attempt.end("")
                    else if (s === ConnectionState.Disconnected && attempt.began) attempt.quiet.restart()     // the reason comes just after
                }
            }
            property var quiet: Timer { interval: 400; onTriggered: attempt.end("Unknown") }
            property var late: Timer { interval: 45000; running: true; onTriggered: attempt.end("Timeout") }
        }
    }

    function disconnectFromNetwork(): void {
        const net = root.nativeNetworks.find(n => n.connected) ?? null
        if (net) net.disconnect()
    }

    // Every saved Wi-Fi network, also those out of reach: [{ssid, uuid, last}], `last` the time it was last used (s, 0 never).
    property var saved: []
    function loadSaved(): void { savedProc.running = true }
    Process {
        id: savedProc
        command: ["sh", "-c", "nmcli -t -f UUID,TYPE connection show | sed -n 's/:802-11-wireless$//p' | xargs -r nmcli -e no -g connection.uuid,connection.timestamp,802-11-wireless.ssid connection show"]
        environment: ({ LANG: "C.UTF-8", LC_ALL: "C.UTF-8" })
        stdout: StdioCollector { onStreamFinished: root.saved = Nets.savedOf(text) }
    }

    // Forget a saved network, by its own name (a profile can be called something else), in reach or not.
    function forgetNetwork(ssid: string): void {
        if (!ssid || forgetProc.running) return
        const net = root.nativeNetworks.find(n => n.name === ssid && n.known) ?? null
        const ids = root.saved.filter(s => s.ssid === ssid).map(s => s.uuid)
        root.saved = root.saved.filter(s => s.ssid !== ssid)
        if (net) { net.forget(); forgotten.restart() }
        else if (ids.length) forgetProc.exec(["nmcli", "connection", "delete"].concat(ids))
        else forgetProc.exec(["nmcli", "connection", "delete", "id", ssid])
    }
    Timer { id: forgotten; interval: 600; onTriggered: { checkSavedProc.running = true; root.loadSaved() } }

    function isNetworkSaved(ssid: string): bool {
        return root.savedNetworks.includes(ssid)
    }

    function getWifiStatus(): void {
        // Native Networking.wifiEnabled is already live; nothing to poll.
    }

    // ── nmcli helpers (password connect + saved profiles, kept per project rule) ─
    Process {
        id: rescanProc
        command: ["nmcli", "dev", "wifi", "list", "--rescan", "yes"]
        onExited: (code, status) => {
            if (QsSingletons.Flags.debug)
                console.log("[Network] rescan exited", code, status)
        }
    }

    Process {
        id: connectProc
        onExited: (code, status) => {
            if (code !== 0)
                root.connectionFailed("Connection failed (exit " + code + ")")
            checkSavedProc.running = true
        }
    }

    Process {
        id: forgetProc
        onExited: { checkSavedProc.running = true; root.loadSaved() }
    }

    Process {
        id: checkSavedProc
        command: ["nmcli", "-g", "NAME", "connection", "show"]
        environment: ({ LANG: "C.UTF-8", LC_ALL: "C.UTF-8" })
        stdout: StdioCollector {
            onStreamFinished: {
                root.savedNetworks = text.trim().split("\n").filter(n => n.length > 0)
                if (QsSingletons.Flags.debug)
                    console.log("[Network] saved networks:", root.savedNetworks.length)
            }
        }
    }

    Timer {
        interval: 10000
        running: root.pollingActive
        repeat: true
        onTriggered: checkSavedProc.running = true
    }
}
