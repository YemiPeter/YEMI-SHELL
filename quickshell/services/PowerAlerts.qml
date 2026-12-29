pragma Singleton
// YEMI-Shell: the island's power displays (owner, 2026-12-24). The battery as the island shows it, and
// when to speak: plugged in or unplugged and fully charged (plugChanged, fullyCharged),
// and the levels picked in Settings (Flags.batteryLevels; warn(step)), once each on the way down. At 5 %
// `critical` holds the message until the laptop is plugged in, unless hidden for a minute (hideAwhile()).
// What the island says: message(kind); how it comes: qi/yemi/notchflip.
// Logic in qi/yemi/notchpower/notchpower.js.
//   qs ipc call powerAlerts fake <pct> <plugged>   pretend (for checks): pct 0..100, plugged 0 or 1
//   qs ipc call powerAlerts real                    back to the real battery
import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Services.UPower
import Quickshell.Services.UPower as UP   // power-profiles-daemon over D-Bus (UP.PowerProfiles)
import "../singletons" as QsSingletons
import "../qi/yemi/notchpower/notchpower.js" as P

Singleton {
    id: root
    readonly property var dev: UPower.displayDevice
    // The tests set YEMI_SHELL_PRETEND_BATTERY=<pct>,<plugged> (tests/qml/throwaway-home.inc): they never see this computer's own battery and
    // power mode, and can never change the mode.
    readonly property var pretend: { const p = String(Quickshell.env("YEMI_SHELL_PRETEND_BATTERY") || "").split(","); return p.length === 2 ? { pct: +p[0], plugged: +p[1] } : null }
    property int fakePct: root.pretend ? root.pretend.pct : -1        // -1: the real battery
    property int fakePlugged: root.pretend ? root.pretend.plugged : -1

    readonly property bool present: root.fakePct >= 0 || (root.dev !== null && root.dev.isLaptopBattery)
    readonly property int pct: root.fakePct >= 0 ? root.fakePct : (root.dev ? Math.round(root.dev.percentage * 100) : 0)
    readonly property bool plugged: root.fakePlugged >= 0 ? root.fakePlugged === 1 : !UPower.onBattery
    readonly property bool full: root.fakePct >= 0 ? (root.plugged && root.fakePct >= 100)
                                 : (root.dev !== null && root.dev.state === UPowerDeviceState.FullyCharged)
    readonly property bool charging: root.plugged && !root.full
    readonly property real timeToEmpty: root.fakePct >= 0 ? root.fakePct * 180 : (root.dev ? root.dev.timeToEmpty : 0)
    readonly property real timeToFull: root.fakePct >= 0 ? (100 - root.fakePct) * 90 : (root.dev ? root.dev.timeToFull : 0)
    function message(kind) { return P.message(kind, { pct: root.pct, plugged: root.plugged, full: root.full, step: root.step, toFull: root.timeToFull, toEmpty: root.timeToEmpty }) }
    readonly property int step: P.lowStep(root.pct, root.plugged, root.present, QsSingletons.Flags.batteryLevels)

    property int warned: 0          // the lowest step warned about in this discharge
    property int from: 100          // the percentage this discharge began with
    readonly property bool low: P.isLow(root.step)
    property bool hidden: false     // the 5 % message hidden for a minute
    readonly property bool critical: root.step === 5 && !root.hidden
    // how long the island shows a warning (ms): 4 s, at 10 % 6 s (5 % is held by `critical`)
    readonly property int lowMs: P.lowLife(root.warned) || 6000

    readonly property int chargeMs: P.CHARGE_MS      // and the charger's message

    signal plugChanged(bool plugged)
    signal fullyCharged()
    signal warn(int step)

    property bool ready: false
    Timer { interval: 3000; running: true; onTriggered: { root.from = root.pct; root.ready = true; root.check() } }

    function check() {
        if (!root.ready) return;
        if (root.step === 0) { if (root.plugged) root.warned = 0; return }
        if (P.speaks(root.warned, root.step, root.from, root.pct)) {
            root.warned = root.step; root.warn(root.step)
            if (root.step <= 10) autoTimer.restart()   // the safety net starts counting
        }
    }
    onPctChanged: if (root.plugged) root.from = root.pct
    onStepChanged: root.check()
    onPluggedChanged: {
        if (root.plugged) { root.from = root.pct; root.warned = 0; root.hidden = false; hideTimer.stop(); root.chose = false; autoTimer.stop() }
        if (root.ready && root.present) root.plugChanged(root.plugged);
    }
    onFullChanged: if (root.ready && root.full) root.fullyCharged()

    function hideAwhile() { root.hidden = true; hideTimer.restart() }
    Timer { id: hideTimer; interval: 60000; onTriggered: root.hidden = false }

    // Power saver, set and read over D-Bus, so it is the real mode whoever changed it.
    readonly property bool saving: !root.pretend && UP.PowerProfiles.profile === UP.PowerProfile.PowerSaver
    property bool chose: false      // a power mode was picked in this discharge (the safety net then stays out)
    property int autoMs: P.AUTO_SAVER_MS   // the safety net's wait (tests shorten it)
    property bool autoWould: false  // with a pretend battery: the safety net would have turned power saver on
    // The safety net: a 10 % or 5 % warning left alone for 30 s turns power saver on (notchpower.js autoSaver).
    Timer {
        id: autoTimer
        interval: root.autoMs
        onTriggered: {
            if (!P.autoSaver(root.step, root.plugged, root.saving, root.chose)) return
            // a pretend battery (tests, demos) never changes the real power mode: it only says it would
            if (root.pretend || root.fakePct >= 0) { root.autoWould = true; console.info("[PowerAlerts] Saver ignored for " + (interval / 1000) + " s (pretend battery): would turn power saver on"); return }
            console.info("[PowerAlerts] Saver ignored for " + (interval / 1000) + " s at " + root.pct + " %: power saver on")
            UP.PowerProfiles.profile = UP.PowerProfile.PowerSaver
        }
    }
    readonly property var mode: UP.PowerProfiles.profile
    onModeChanged: if (root.ready && root.low && root.fakePct < 0) { root.chose = true; autoTimer.stop() }   // chosen, wherever it was

    // Pretend battery, for checks (tests and the ipc below): pct 0..100, plugged 0 or 1.
    function fake(pct, plugged) { root.fakePct = Math.max(0, Math.min(100, pct)); root.fakePlugged = plugged ? 1 : 0 }
    function real() { root.fakePct = root.pretend ? root.pretend.pct : -1; root.fakePlugged = root.pretend ? root.pretend.plugged : -1; root.from = root.pct; root.warned = 0; root.hidden = false; root.chose = false; root.autoWould = false; autoTimer.stop() }

    IpcHandler {
        target: "powerAlerts"
        function fake(pct: int, plugged: int): void { root.fake(pct, plugged) }
        function real(): void { root.real() }
        function state(): string { return JSON.stringify({ pct: root.pct, plugged: root.plugged, full: root.full, step: root.step, warned: root.warned, critical: root.critical, saving: root.saving, chose: root.chose, safetyNet: autoTimer.running, autoWould: root.autoWould }) }
    }
}
