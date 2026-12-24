// From Quickintosh (GPL-3.0-or-later), rosa/services/Feedback.qml @ assembled; see qi/NOTICE.
import qs.qi.services
pragma Singleton

import Quickshell
import Quickshell.Services.Pipewire
import QtQuick
import "../../../services" as QsSvc

Singleton {
    id: root

    property bool shown: false
    property string icon: ""
    property string label: ""
    property real value: 0
    property bool showBar: true
    property bool flat: false

    property string channel: "sink"

    property int way: 0
    property real lastValue: -1

    property int pulse: 0

    readonly property var sink: Pipewire.defaultAudioSink
    readonly property var source: Pipewire.defaultAudioSource

    property bool ready: false
    Component.onCompleted: settle.start()
    Timer { id: settle; interval: 1500; onTriggered: root.ready = true }

    Timer {
        id: life
        interval: 1600
        onTriggered: root.shown = false
    }

    Connections{target:AudioFeedback;function onSuppressedChanged(){if(AudioFeedback.suppressed && ["sink","source"].includes(root.channel)){root.shown=false;life.stop()}}}
    function flash(icon, value, withBar, label, isFlat, channel) {
        // YEMI-Shell: osd origin: a change made on the island brings out the side pill instead
        if (QsSvc.VolumeOrigin.fromIsland(channel === undefined ? "sink" : channel)) {
            QsSvc.VolumeOrigin.side(channel === undefined ? "sink" : channel, value, isFlat === true); return }
        if(["sink","source"].includes(channel || "sink") && AudioFeedback.suppressed)return
        const from = root.channel === channel ? root.lastValue : -1;
        root.way = (isFlat === true || from < 0)
            ? 0 : (value > from ? 1 : (value < from ? -1 : root.way));
        root.lastValue = value;

        root.channel = channel === undefined ? "sink" : channel;
        root.icon = icon;
        root.value = value;
        root.showBar = withBar;
        root.flat = isFlat === true;
        root.label = label;
        root.shown = true;
        root.pulse++;
        life.restart();
    }

    function percent(v) {
        return Math.round(v * 100) + "%";
    }

    Connections {
        target: root.sink && root.sink.audio ? root.sink.audio : null
        enabled: root.ready

        function onVolumeChanged() {
            if (root.sink.audio.muted)
                return;
            root.flash("󰕾", root.sink.audio.volume, true,
                       root.percent(root.sink.audio.volume), false, "sink");
        }

        function onMutedChanged() {
            const m = root.sink.audio.muted;
            root.flash(m ? "󰝟" : "󰕾", root.sink.audio.volume, true,
                       m ? I18n.t("audio.mutedShort") : root.percent(root.sink.audio.volume),
                       m, "sink");
        }
    }

    Connections {
        target: root.source && root.source.audio ? root.source.audio : null
        enabled: root.ready

        function onMutedChanged() {
            const m = root.source.audio.muted;
            root.flash(m ? "󰍭" : "󰍬", root.source.audio.volume, true,
                       m ? I18n.t("audio.micOff") : root.percent(root.source.audio.volume),
                       m, "source");
        }

        function onVolumeChanged() {
            if (root.source.audio.muted)
                return;
            root.flash("󰍬", root.source.audio.volume, true,
                       root.percent(root.source.audio.volume), false, "source");
        }
    }

    Connections {
        target: Brightness
        enabled: root.ready

        function onValueChanged() {
            root.flash("󰃞", Brightness.value, true,
                       root.percent(Brightness.value), false, "light");
        }
    }
}
