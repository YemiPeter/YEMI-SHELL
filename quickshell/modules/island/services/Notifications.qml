pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Services.Notifications
import Quickshell.Wayland
import "../../pill/Singletons" as PillS
import "../../../singletons" as QsSingletons
import "../lib/notify.js" as Notify
import "../lib/style.js" as Style

// Adapter: latto's Notifications API on the shell's one notification server
// (modules/pill/Singletons/Notifs.qml). The server decides what pops up (Do
// Not Disturb with critical passthrough, startup noise, reloads); the island
// banners each popup once and takes it off the server's popup list, so the
// pill never shows it as a toast too. Do Not Disturb is Flags.dnd, shared
// with the pill.
QtObject {
    id: root

    // Newest first.
    readonly property var history: (PillS.Notifs.tracked || []).slice().reverse()
    readonly property int count: history.length

    readonly property bool doNotDisturb: !!QsSingletons.Flags.dnd

    function setDoNotDisturb(on) {
        if (QsSingletons.Flags.dnd === on)
            return;
        QsSingletons.Flags.dnd = on;
        Activities.show("dnd", 72, { label: on ? "Do Not Disturb on" : "Do Not Disturb off", value: -1 }, 1600);
    }

    function toggleDoNotDisturb() {
        setDoNotDisturb(!doNotDisturb);
    }

    function isCritical(notification) {
        return notification.urgency === NotificationUrgency.Critical;
    }

    // The action a click on the notification should run, if the app offered one.
    function defaultAction(notification) {
        for (const action of notification.actions) {
            if (action.identifier === "default")
                return action;
        }
        return null;
    }

    // Actions shown as buttons (everything except the click action).
    function buttonActions(notification) {
        return notification.actions.filter(action => action.identifier !== "default");
    }

    function activate(notification) {
        const action = defaultAction(notification);
        if (action)
            action.invoke();
        else
            notification.dismiss();
    }

    function clearAll() {
        PillS.Notifs.clearAll();
    }

    // Body text without markup. Markup is not advertised, but some apps send it anyway.
    function plainText(text) {
        return (text || "")
            .replace(/<[^>]*>/g, "")
            .replace(/&lt;/g, "<")
            .replace(/&gt;/g, ">")
            .replace(/&quot;/g, "\"")
            .replace(/&#39;/g, "'")
            .replace(/&amp;/g, "&")
            .trim();
    }

    // "now", "5m", "2h" or "3d" since the notification arrived.
    function age(notification, now) {
        const at = (PillS.Notifs.arrivalMs || {})[notification.id];
        if (!at)
            return "";
        const minutes = Math.floor((now - at) / 60000);
        if (minutes < 1) return "now";
        if (minutes < 60) return minutes + "m";
        if (minutes < 1440) return Math.floor(minutes / 60) + "h";
        return Math.floor(minutes / 1440) + "d";
    }

    // True when the notification comes from the app whose window is focused:
    // you are already looking at it, so a banner would only get in the way.
    // Matched on the window's app id and its desktop entry (VS Code's window
    // is "code", its notifications say "Visual Studio Code"), never on partial
    // names, so "Claude Code" doesn't match a focused VS Code.
    function fromFocusedApp(notification) {
        const focused = ToplevelManager.activeToplevel;
        return !!(focused && focused.activated) && isFromApp(notification, focused.appId);
    }

    // Whether a notification was sent by the app with this window app id.
    function isFromApp(notification, appId) {
        if (!appId)
            return false;
        const plain = text => (text || "").toLowerCase().replace(/[^a-z0-9]/g, "");
        const appNames = [plain(appId)];
        const entry = DesktopEntries.heuristicLookup(appId);
        if (entry)
            appNames.push(plain(entry.id), plain(entry.name), plain(entry.icon));

        return [notification.desktopEntry, notification.appName, notification.appIcon]
            .map(plain)
            .filter(name => name !== "")
            .some(name => appNames.includes(name));
    }

    // Window list and desktop entries load lazily; touching them starts that.
    readonly property int knownWindows: ToplevelManager.toplevels.values.length
    readonly property int knownApps: DesktopEntries.applications.values.length

    // Ids already bannered.
    property var seen: ({})

    // Only while the island is the bar style: the singleton outlives the
    // island windows, and in pill style the pill shows these as toasts.
    readonly property bool islandStyle: Style.normalizeBarStyle(QsSingletons.Flags.barStyle) === "island"

    function bannerNewPopups() {
        if (!islandStyle)
            return;
        const fresh = Notify.newPopups(PillS.Notifs.popups, seen);
        if (fresh.length === 0)
            return;
        const marks = Object.assign({}, seen);
        for (const notification of fresh) {
            marks[notification.id] = true;
            if (!(Settings.quietWhenFocused && fromFocusedApp(notification))) {
                Activities.show("notification", Notify.bannerPriority(notification, NotificationUrgency.Critical),
                    { notification: notification, label: notification.summary, value: -1 },
                    Notify.bannerDuration(notification, Settings.notificationDuration, NotificationUrgency.Critical));
            }
            PillS.Notifs.removePopup(notification);
            if (notification.closed)
                notification.closed.connect(() => root.forget(notification));
        }
        seen = marks;
    }

    function forget(notification) {
        // Ids can be reused once a notification closes: let it banner again.
        if (seen[notification.id]) {
            const marks = Object.assign({}, seen);
            delete marks[notification.id];
            seen = marks;
        }
        const shown = Activities.current;
        if (shown && shown.kind === "notification" && shown.data.notification === notification)
            Activities.dismiss("notification");
    }

    // Leaving island style: drop any banner still queued.
    onIslandStyleChanged: if (!islandStyle) Activities.dismiss("notification")

    property Connections popupWatch: Connections {
        target: PillS.Notifs
        enabled: root.islandStyle
        function onPopupsChanged() { root.bannerNewPopups(); }
    }
}
