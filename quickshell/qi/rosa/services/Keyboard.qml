pragma Singleton
// From Quickintosh (GPL-3.0-or-later), rosa/services/Keyboard.qml @ assembled; see qi/NOTICE.

import Quickshell
import Quickshell.Io
import Quickshell.Hyprland
import QtQuick

Singleton {
    id: root

    property string layout: ""
    property var codes: []

    function short(x) {
        const m = { us: "EN", gb: "EN", ru: "RU", ua: "UA", de: "DE", fr: "FR", pl: "PL" };
        return m[x.toLowerCase()] || x.slice(0, 2).toUpperCase();
    }

    property bool caps: false
    property var capsLeds: []

    // YEMI-Shell: caps lights: a light that is gone is left alone, and the list is made again
    Timer { id: ledSoon; interval: 2000; onTriggered: ledList.running = true }
    Timer { interval: 60000; repeat: true; running: true; onTriggered: ledList.running = true }
    Process {
        id: ledList
        running: true
        command: ["sh", "-c", "ls -d /sys/class/leds/*::capslock 2>/dev/null"]
        stdout: StdioCollector {
            onStreamFinished: {
                const now = this.text.split("\n").filter(l => l.trim() !== "")
                if (now.join("\n") !== root.capsLeds.join("\n")) root.capsLeds = now
            }
        }
    }

    onCapsLedsChanged: Qt.callLater(root.updateCaps)
    Instantiator {
        id: leds
        model: root.capsLeds
        delegate: FileView {
            required property string modelData
            path: modelData + "/brightness"
            blockLoading: false
            property bool lit: false
            onLoaded: lit = Number(text().trim()) > 0
            property bool gone: false
            onLoadFailed: { lit = false; gone = true; ledSoon.restart() }
            onLitChanged: Qt.callLater(root.updateCaps)
        }
    }

    function updateCaps() {
        for (let i = 0; i < leds.count; i++) {
            const led = leds.objectAt(i)
            if (led && led.lit) {
                root.caps = true
                return
            }
        }
        root.caps = false
    }

    Timer {
        interval: 300
        repeat: true
        running: root.capsLeds.length > 0
        onTriggered: {
            for (let i = 0; i < leds.count; i++) {
                const led = leds.objectAt(i)
                if (led && !led.gone) led.reload()
            }
        }
    }

    readonly property string code: {
        const l = layout.toLowerCase();
        if (l.startsWith("english"))   return "EN";
        if (l.startsWith("russian"))   return "RU";
        if (l.startsWith("ukrainian")) return "UA";
        if (l.startsWith("german"))    return "DE";
        if (l.startsWith("french"))    return "FR";
        if (l.startsWith("polish"))    return "PL";
        return layout === "" ? "--" : layout.slice(0, 2).toUpperCase();
    }

    Process {
        id: query
        command: ["hyprctl", "-j", "devices"]
        stdout: StdioCollector {
            onStreamFinished: {
                try {
                    const kb = JSON.parse(text).keyboards;
                    const main = kb.find(k => k.main) || kb[kb.length - 1];
                    if (main) {
                        root.layout = main.active_keymap;
                        root.codes = (main.layout || "").split(",")
                            .filter(x => x !== "")
                            .map(x => root.short(x));
                    }
                } catch (e) {}
            }
        }
    }

    Component.onCompleted: query.running = true

    Connections {
        target: Hyprland

        function onRawEvent(event) {
            if (event.name !== "activelayout") return;
            const comma = event.data.indexOf(",");
            if (comma !== -1) root.layout = event.data.slice(comma + 1);
        }
    }

    function next() {
        Quickshell.execDetached(["hyprctl", "switchxkblayout", "all", "next"]);
    }
}
