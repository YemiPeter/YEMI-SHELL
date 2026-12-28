// YEMI-Shell: the bar's quick controls (owner, 2026-12-28: "toggle on Wi-Fi, Bluetooth, increase brightness, increase
// volume ... without needing to turn on the island"). Only these four: a new one belongs on the island. Made of the
// shell's shared parts (quickshell/look/) and services; its button is in StatusArea.qml (Flags.barQuick hides it).
// Its own changes are marked quiet (VolumeOrigin.panel), so neither the island nor the side pill pops up for them.
// Tests hand in stand-ins (net, adapter, devices, light, outAudio) and never touch the real ones.
import QtQuick
import QtQuick.Layouts
import Quickshell.Bluetooth
import Quickshell.Services.Pipewire
import "../../../look" as Look
import "../../../services" as QsServices
import "../../../singletons" as QsSingletons
import "barquick.js" as B

Item {
    id: panel
    objectName: "barQuickPanel"
    signal closeRequested()
    property bool opened: false

    property var net: QsServices.Network
    property var adapter: Bluetooth.defaultAdapter
    property var devices: Bluetooth.devices ? Bluetooth.devices.values : []
    property var light: QsServices.Brightness
    property var out: Pipewire.defaultAudioSink
    property var outAudio: out ? out.audio : null
    PwObjectTracker { objects: panel.opened && panel.out ? [panel.out] : [] }

    implicitWidth: 320
    implicitHeight: rows.implicitHeight + 24

    // brightness: one brightnessctl run per 60 ms while dragging, always ending on the last value
    property real want: -1
    readonly property real bri: want >= 0 ? want : (light ? light.brightness : 0)
    function setBrightness(p) { want = p / 100; if (!apply.running) apply.start(); settle.restart() }
    Timer { id: apply; interval: 60; onTriggered: if (panel.light && panel.want >= 0) { QsServices.VolumeOrigin.panel("light"); panel.light.setBrightness(panel.want) } }
    Timer { id: settle; interval: 700; onTriggered: panel.want = -1 }
    function setVolume(p) {
        if (!outAudio) return;
        QsServices.VolumeOrigin.panel("sink");
        outAudio.volume = p / 100;
        if (outAudio.muted && p > 0) outAudio.muted = false;
    }

    Rectangle { anchors.fill: parent; radius: 12; color: QsSingletons.Look.stage; border.width: 1; border.color: QsSingletons.Look.rim }
    ColumnLayout {
        id: rows
        x: 12; y: 12; width: parent.width - 24; spacing: 8
        Look.SwitchTile {
            label: "Wi-Fi"; checked: !!(panel.net && panel.net.wifiEnabled)
            hint: B.wifiText(checked, panel.net && panel.net.active ? panel.net.active.ssid : "")
            onToggled: on => { if (panel.net) panel.net.enableWifi(on) }
        }
        Look.SwitchTile {
            label: "Bluetooth"; checked: !!(panel.adapter && panel.adapter.enabled)
            hint: B.bluetoothText(!!panel.adapter, checked, (panel.devices || []).filter(d => d && d.connected).map(d => d.name))
            onToggled: on => { if (panel.adapter) panel.adapter.enabled = on }
        }
        Look.Slider {
            objectName: "quickBrightness"
            visible: !!(panel.light && panel.light.backlightAvailable)
            label: "Brightness"; unit: "%"; from: 5; value: B.percent(panel.bri)
            onMoved: v => panel.setBrightness(v)
        }
        Look.Slider {
            objectName: "quickVolume"
            label: panel.outAudio && panel.outAudio.muted ? "Volume · muted" : "Volume"; unit: "%"
            value: panel.outAudio && !panel.outAudio.muted ? B.percent(panel.outAudio.volume) : 0
            onMoved: v => panel.setVolume(v)
        }
    }
}
