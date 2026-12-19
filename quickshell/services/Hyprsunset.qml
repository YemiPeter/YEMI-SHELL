pragma Singleton
import QtQuick 6.10
import Quickshell
import Quickshell.Io

Singleton {
    id: root

    property bool enabled: false
    property bool requested: false
    // Colour temperature in kelvin (lower = warmer). The pill uses the default;
    // the island's night light (qi NightShift) can change it.
    property int temperature: 4500
    readonly property int minTemperature: 2500
    readonly property int maxTemperature: 6000

    // Change the warmth; if the night light is on, restart hyprsunset with it.
    function setTemperature(value) {
        const t = Math.max(minTemperature, Math.min(maxTemperature, Math.round(value)))
        if (t === temperature) return
        temperature = t
        if (enabled || requested) restartProc.running = true
    }

    // Start or stop hyprsunset now, whatever `requested` was (it may have
    // been started outside the shell, so `requested` can disagree with it).
    function setEnabled(on) {
        if (on) startProc.running = true
        else killProc.running = true
        requested = on
    }

    onRequestedChanged: {
        if (requested) {
            startProc.running = true
        } else {
            killProc.running = true
        }
    }

    Process {
        id: startProc
        command: ["nohup", "hyprsunset", "-t", String(root.temperature)]
        onExited: checkProc.running = true
    }

    Process {
        id: killProc
        command: ["pkill", "-x", "hyprsunset"]
        onExited: checkProc.running = true
    }

    Process {
        id: restartProc
        command: ["sh", "-c", "pkill -x hyprsunset; sleep 0.2; exec nohup hyprsunset -t \"$1\"", "sh", String(root.temperature)]
        onExited: checkProc.running = true
    }

    Process {
        id: checkProc
        command: ["bash", "-c", "sleep 0.3 && pgrep -x hyprsunset"]
        onExited: code => { root.enabled = (code === 0) }
    }

    Timer {
        interval: 1000
        running: true
        repeat: true
        onTriggered: checkProc.running = true
    }

    Component.onCompleted: checkProc.running = true
}
