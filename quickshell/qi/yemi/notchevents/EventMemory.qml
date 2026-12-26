pragma Singleton
// YEMI-Shell: what the island's pop-ups need to remember (owner, 2026-12-26): the sound output before the last
// change (for "Switch back") and how many notifications arrived while Do not disturb was on (for "3 held
// back" when it turns off). Counts notifications from the shell's one server, read only.
import QtQuick
import Quickshell
import Quickshell.Services.Pipewire
import qs.qi.ui.topbar.statusarea.notifcenter
import "../../../modules/pill/Singletons" as PillS

Singleton {
    id: mem
    property string sinkNow: Pipewire.defaultAudioSink ? Pipewire.defaultAudioSink.name : ""
    property string sinkBefore: ""
    property int held: 0
    readonly property bool dnd: NotifService.dndEnabled

    Connections {
        target: Pipewire
        function onDefaultAudioSinkChanged() {
            const name = Pipewire.defaultAudioSink ? Pipewire.defaultAudioSink.name : "";
            if (name === "" || name === mem.sinkNow) return;
            mem.sinkBefore = mem.sinkNow;
            mem.sinkNow = name;
        }
    }
    // the output before the change, if it is still there
    readonly property var before: {
        const list = Pipewire.nodes ? Pipewire.nodes.values : [];
        for (let i = 0; i < list.length; i++) if (list[i] && list[i].name === mem.sinkBefore && list[i].isSink && !list[i].isStream) return list[i];
        return null;
    }
    function switchBack() { if (mem.before) Pipewire.preferredDefaultAudioSink = mem.before; }

    onDndChanged: if (mem.dnd) mem.held = 0
    Connections {
        target: PillS.Notifs
        function onReceived(notification) { if (mem.dnd) mem.held++; }
    }
}
