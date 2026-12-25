pragma Singleton
// YEMI-Shell: the island's power displays (owner, 2026-12-24). The battery as the island shows it, and
// when to speak: plugged in or unplugged and fully charged (plugChanged, fullyCharged: the split notch),
// and the low warnings at 20, 10 and 5 % (warn(step): the low card), once each on the way down. At 5 %
// `critical` holds the card until the laptop is plugged in, unless hidden for a minute (hideAwhile()).
// Logic in qi/yemi/notchpower/notchpower.js.
//   qs ipc call powerAlerts fake <pct> <plugged>   pretend (for checks): pct 0..100, plugged 0 or 1
//   qs ipc call powerAlerts real                    back to the real battery
import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Services.UPower
import Quickshell.Services.UPower as UP   // power-profiles-daemon over D-Bus (UP.PowerProfiles)
import "../qi/yemi/notchpower/notchpower.js" as P

Singleton {
    id: root
    readonly property var dev: UPower.displayDevice
    property int fakePct: -1        // -1: the real battery
    property int fakePlugged: -1

    readonly property bool present: root.fakePct >= 0 || (root.dev !== null && root.dev.isLaptopBattery)
    readonly property int pct: root.fakePct >= 0 ? root.fakePct : (root.dev ? Math.round(root.dev.percentage * 100) : 0)
    readonly property bool plugged: root.fakePlugged >= 0 ? root.fakePlugged === 1 : !UPower.onBattery
    readonly property bool full: root.fakePct >= 0 ? (root.plugged && root.fakePct >= 100)
                                 : (root.dev !== null && root.dev.state === UPowerDeviceState.FullyCharged)
    readonly property bool charging: root.plugged && !root.full
    readonly property real timeToEmpty: root.fakePct >= 0 ? root.fakePct * 180 : (root.dev ? root.dev.timeToEmpty : 0)
    readonly property int step: P.lowStep(root.pct, root.plugged, root.present)

    property int warned: 0          // the lowest step warned about in this discharge
    property bool hidden: false     // the 5 % card hidden for a minute
    readonly property bool critical: root.step === 5 && !root.hidden
    // how long the island shows a warning (ms): 4 s at 20 %, 6 s at 10 % (5 % is held by `critical`)
    readonly property int lowMs: P.lowLife(root.warned) || 6000

    signal plugChanged(bool plugged)
    signal fullyCharged()
    signal warn(int step)

    property bool ready: false
    Timer { interval: 3000; running: true; onTriggered: { root.ready = true; root.check() } }

    function check() {
        if (!root.ready) return;
        if (root.step === 0) { if (root.plugged) root.warned = 0; return }
        if (P.shouldWarn(root.warned, root.step)) { root.warned = root.step; root.warn(root.step) }
    }
    onStepChanged: root.check()
    onPluggedChanged: {
        if (root.plugged) { root.warned = 0; root.hidden = false; hideTimer.stop() }
        if (root.ready && root.present) root.plugChanged(root.plugged);
    }
    onFullChanged: if (root.ready && root.full) root.fullyCharged()

    function hideAwhile() { root.hidden = true; hideTimer.restart() }
    Timer { id: hideTimer; interval: 60000; onTriggered: root.hidden = false }

    // Power saver, from the low card.
    // Power saver (the low card's Saver key). Set and read over D-Bus, so the key shows the real mode at once,
    // whoever changed it (owner, 2026-12-25: the key gave no sign, so it looked as if nothing happened).
    // Tapping it again goes back to balanced.
    readonly property bool saving: UP.PowerProfiles.profile === UP.PowerProfile.PowerSaver
    function saver() {
        var on = !root.saving
        console.info("[PowerAlerts] Saver tapped: power saver " + (on ? "on" : "off"))
        UP.PowerProfiles.profile = on ? UP.PowerProfile.PowerSaver : UP.PowerProfile.Balanced
    }

    // Pretend battery, for checks (tests and the ipc below): pct 0..100, plugged 0 or 1.
    function fake(pct, plugged) { root.fakePct = Math.max(0, Math.min(100, pct)); root.fakePlugged = plugged ? 1 : 0 }
    function real() { root.fakePct = -1; root.fakePlugged = -1; root.warned = 0; root.hidden = false }

    IpcHandler {
        target: "powerAlerts"
        function fake(pct: int, plugged: int): void { root.fake(pct, plugged) }
        function real(): void { root.real() }
        function state(): string { return JSON.stringify({ pct: root.pct, plugged: root.plugged, full: root.full, step: root.step, warned: root.warned, critical: root.critical, saving: root.saving }) }
    }
}
