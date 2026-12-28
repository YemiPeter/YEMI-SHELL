pragma Singleton
// YEMI-Shell (not from Quickintosh): the notifications nobody has seen yet, for the resting island (Flags.islandRestWaiting).
// They come from the shell's one list (NotifService.unread), which empties when the island's Notifications page is seen, when
// one is opened or dismissed, or with clear(). clear() only marks them seen: they stay on the Notifications page.
// It comes and goes (owner, 2026-12-28: "it won't stay there permanently"): after a new one's card has gone it shows for
// R.WAITING_MS, then the island is clean again; the next one brings it back with them all counted. The time runs only while
// the island really shows it (onIsland), so the card or a recording never uses it up. Reading or clearing some never brings
// it back; the end of Do Not Disturb does, when something came in meanwhile.
// preview(n) pretends (it leaves the same way, after 20 seconds at most), -1 ends it.
import QtQuick
import Quickshell
import qs.qi.ui.topbar.statusarea.notifcenter
import "../../singletons" as QsSingletons
import "../yemi/notchrest/notchrest.js" as R
Singleton {
    id: root
    // On the Mac style the bar's bell does this (owner, 2026-12-28; docs/BAR.md, step 3; qi/yemi/bar/BarBell.qml), and the island never
    // shows its symbol. `count` is the bell's number; rang(): a new one that may make itself heard, in the moment its preview opens.
    readonly property bool bell: QsSingletons.Flags.barStyle === "mac"
    readonly property int count: pretend >= 0 ? pretend : unseen
    signal rang()
    Connections { target: NotifService; function onArrived(notification) { if (R.waits(notification)) root.rang() } }
    // The preview was answered, opened or closed: this sender's messages are read. Used alone the island keeps counting them, as before.
    function read(app, summary) {
        if (bell) for (const n of NotifService.unread.filter(n => (n.appName || "") === app && (n.summary || "") === summary)) NotifService.forgetUnread(n);
    }
    readonly property bool enabled: QsSingletons.Flags.islandRestWaiting !== "off"
    property int pretend: -1
    readonly property bool words: SettingsPreferences.canPreview()
    // newest first
    readonly property var items: pretend >= 0 ? R.waitingPretend(pretend).map(i => Object.assign({ icon: root.iconFor("", i.app) }, i))
        : !enabled ? [] : NotifService.unread.filter(R.waits).reverse().map(n => R.waitingItem(n, root.words, root.iconFor(LayeredIcons.notificationIcon(n), n.appName)))
    readonly property int unseen: NotifService.unread.filter(R.waits).length
    property int before: 0
    property bool fresh: false               // one came in and has not had its moment on the island yet
    property bool seen: false                // the island is showing it now
    function show() { fresh = true; if (seen) leave.restart(); }
    function onIsland(on) { seen = on; if (on) leave.restart(); else leave.stop(); }
    onUnseenChanged: { if (R.waitingReturns(before, unseen)) arrive.restart(); before = unseen; }
    Component.onCompleted: { before = unseen; if (unseen > 0) show(); }
    Connections { target: NotifService; function onDndEnabledChanged() { if (!NotifService.dndEnabled && root.unseen > 0) root.show(); } }
    Timer { id: arrive; interval: 250; onTriggered: if (root.unseen > 0) root.show() }   // its card opens first: no flicker of the symbol before it
    Timer { id: leave; interval: R.WAITING_MS; onTriggered: { root.fresh = false; root.pretend = -1 } }
    readonly property bool resting: !bell && items.length > 0 && (pretend >= 0 || (fresh && !NotifService.dndEnabled))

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
    function preview(n) { pretend = Math.max(-1, n); if (pretend >= 0) previewEnd.restart(); if (pretend > 0) rang(); return pretend; }
    Timer { id: previewEnd; interval: 20000; onTriggered: root.pretend = -1 }
}
