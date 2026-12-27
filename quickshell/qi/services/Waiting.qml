pragma Singleton
// YEMI-Shell (not from Quickintosh): the notifications nobody has seen yet, for the resting island (Flags.islandRestWaiting).
// They come from the shell's one list (NotifService.unread), which empties when the island's Notifications page is seen, when
// one is opened or dismissed, or with clear(). clear() only marks them seen: they stay on the Notifications page.
// preview(n) pretends for 20 seconds, -1 ends it.
import QtQuick
import Quickshell
import qs.qi.ui.topbar.statusarea.notifcenter
import "../../singletons" as QsSingletons
import "../yemi/notchrest/notchrest.js" as R
Singleton {
    id: root
    readonly property bool enabled: QsSingletons.Flags.islandRestWaiting !== "off"
    property int pretend: -1
    readonly property bool words: SettingsPreferences.canPreview()
    // newest first
    readonly property var items: pretend >= 0 ? R.waitingPretend(pretend).map(i => Object.assign({ icon: root.iconFor("", i.app) }, i))
        : !enabled ? [] : NotifService.unread.filter(R.waits).reverse().map(n => R.waitingItem(n, root.words, root.iconFor(LayeredIcons.notificationIcon(n), n.appName)))
    readonly property bool resting: items.length > 0 && (pretend >= 0 || !NotifService.dndEnabled)

    // the app's picture, found as NotifIcon.qml finds it; "" when there is none
    function iconFor(icon, app) {
        if (icon) {
            if (icon.startsWith("file://")) return icon;
            if (icon.startsWith("/")) return "file://" + icon;
            const named = IconResolver.byName(icon);
            if (named !== "") return named;
        }
        if (!app) return "";
        const own = IconResolver.forAppId(app);
        if (own !== "") return own;
        const de = DesktopEntries.heuristicLookup(app);
        return de && de.icon && de.icon.startsWith("/") ? "file://" + de.icon : "";
    }
    function clear() { if (pretend >= 0) pretend = -1; else NotifService.markRead(); }
    function preview(n) { pretend = Math.max(-1, n); if (pretend >= 0) previewEnd.restart(); return pretend; }
    Timer { id: previewEnd; interval: 20000; onTriggered: root.pretend = -1 }
}
