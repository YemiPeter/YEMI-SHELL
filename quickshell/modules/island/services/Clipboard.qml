pragma Singleton

import QtQuick
import "../../pill/Singletons" as PillS

// Adapter: the shell's clipboard history (pill Singletons/Cliphist.qml)
// under latto's Clipboard API: items are { id, text }, newest first.
QtObject {
    readonly property int maxItems: 40
    readonly property var items: (PillS.Cliphist.entries || []).slice(0, maxItems)
        .map(e => ({ id: String(e.id), text: e.preview || e.label || "" }))

    function entryFor(id) {
        return (PillS.Cliphist.entries || []).find(e => String(e.id) === String(id)) || null;
    }
    function refresh() { PillS.Cliphist.refresh(); }
    function copy(id) { const e = entryFor(id); if (e) PillS.Cliphist.copy(e); }
    function remove(id) { const e = entryFor(id); if (e) PillS.Cliphist.remove(e); }
    function clear() { PillS.Cliphist.wipe(); }

    Component.onCompleted: refresh()
}
