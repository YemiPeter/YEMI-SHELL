pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Services.Notifications
import "../../../singletons" as QsSingletons

Singleton {
    id: root

    property var seenIds: ({})
    property var arrivalMs: ({})
    property var popups: []
    // Startup guard: skwd-walld emits a "Wallpaper Changed" toast on every apply,
    // including the login-time initial paint. Suppress those during the startup
    // window unless an explicit user change has armed the allow flag below.
    property bool wallpaperStartupGrace: true
    property int pendingWallpaperNotifications: 0
    Timer {
        interval: 180000
        running: true
        repeat: false
        onTriggered: root.wallpaperStartupGrace = false
    }
    property int tick: 0
    property var expandedApps: ({})
    property var history: []
    property var userDismissed: ({})
    property var expireAt: ({})
    property var hookedIds: ({})

    // Configurable popup timeouts (Waffle: Normal / Low / Critical / Ignore-app).
    // Defaults mirror the previous hardcoded values; bind to a Config service later.
    property int lowTimeout: 4000
    property int normalTimeout: 6000
    property int criticalTimeout: 6000
    property var ignoreAppTimeout: []

    // Waffle API parity: DND toggle + `silent` mirror of Flags.dnd
    readonly property bool silent: QsSingletons.Flags.dnd
    function toggleSilent() { QsSingletons.Flags.dnd = !QsSingletons.Flags.dnd }

    readonly property var tracked: server.trackedNotifications.values
    readonly property int count: tracked.length + history.length

    readonly property int unread: {
        var u = 0;
        for (var i = 0; i < tracked.length; i++)
            if (!seenIds[tracked[i].id]) u++;
        return u;
    }

    readonly property var groups: {
        var map = {};
        var order = [];
        for (var i = 0; i < tracked.length; i++) {
            var n = tracked[i];
            var app = (n.appName && n.appName.length) ? n.appName : "System";
            if (map[app] === undefined) { map[app] = []; order.push(app); }
            map[app].push({ live: true, n: n, t: arrivalMs[n.id] || 0 });
        }
        for (var j = 0; j < history.length; j++) {
            var h = history[j];
            if (map[h.app] === undefined) { map[h.app] = []; order.push(h.app); }
            map[h.app].push({ live: false, n: h, t: h.ts || 0 });
        }
        function coalesce(list, it) {
            var last = list.length > 0 ? list[list.length - 1] : null;
            if (last && last.n.summary === it.n.summary && last.n.body === it.n.body) {
                last.count++;
                last.items.push(it.n);
            } else {
                list.push({ live: it.live, n: it.n, count: 1, items: [it.n] });
            }
        }
        var gs = order.map(function(app) {
            var items = map[app];
            items.sort(function(a, b) { return b.t - a.t; });
            var criticals = [];
            var entries = [];
            for (var k = 0; k < items.length; k++)
                coalesce(items[k].n.urgency === NotificationUrgency.Critical ? criticals : entries, items[k]);
            var preview = items.find(function(it) { return it.n.urgency !== NotificationUrgency.Critical; });
            return {
                app: app,
                count: items.length,
                t: items[0].t,
                newest: items[0].n,
                preview: preview ? preview.n : items[0].n,
                criticals: criticals,
                entries: entries
            };
        });
        gs.sort(function(a, b) { return b.t - a.t; });
        return gs;
    }

    function iconFor(n) {
        if (!n) return "";
        var img = n.image || "";
        var names = [];
        if (img.indexOf("image://icon/") === 0) {
            names.push(img.substring(13));
        } else if (img.length && !/\.svg$/i.test(img)) {
            return img;
        }
        names.push(n.appIcon, n.desktopEntry, (n.appName || n.app || "").toLowerCase());
        for (var i = 0; i < names.length; i++) {
            var nm = names[i];
            if (!nm || !nm.length) continue;
            if (nm.indexOf("/") === 0 || nm.indexOf("file://") === 0) return nm;
            var p = Quickshell.iconPath(nm, true);
            if (p.length) return p;
        }
        return "";
    }

    function dismissEntry(e) {
        if (!e || !e.items) return;
        var d = Object.assign({}, userDismissed);
        var gone = {};
        var live = [];
        for (var i = 0; i < e.items.length; i++) {
            var n = e.items[i];
            if (typeof n.dismiss === "function") {
                d[n.id] = true;
                live.push(n);
            } else {
                gone[n.id] = true;
            }
        }
        root.userDismissed = d;
        for (var j = 0; j < live.length; j++) live[j].dismiss();
        root.history = root.history.filter(function(h) { return !gone[h.id]; });
    }

    /**
     * Open the app behind a notification entry: invoke its default action when
     * present, then (on Hyprland) focus the app's window by matching
     * desktopEntry/appName against window classes. On Niri or any other
     * compositor the focus step is skipped gracefully — no crash, the default
     * action still fires and the entry is dismissed, mirroring stock
     * notification-center behavior.
     */
    function activateEntry(e) {
        if (!e || !e.n) return;
        var n = e.n;
        var acts = n.actions || [];
        for (var i = 0; i < acts.length; i++) {
            if (acts[i].identifier === "default") {
                acts[i].invoke();
                break;
            }
        }
        var token = String(n.desktopEntry && n.desktopEntry.length ? n.desktopEntry : (n.appName || "")).toLowerCase();
        // Window-focus-on-click is Hyprland-only (uses `hyprctl clients`).
        // Niri and other compositors have no equivalent, so skip gracefully.
        var desktop = (Quickshell.env("XDG_CURRENT_DESKTOP") || "").toLowerCase();
        if (token.length > 0 && desktop.indexOf("hyprland") >= 0) {
            Quickshell.execDetached(["sh", "-c",
                "addr=$(hyprctl clients -j | jq -r --arg q \"$1\" '[.[] | select((.class // \"\") | ascii_downcase | contains($q)) or ((.initialClass // \"\") | ascii_downcase | contains($q))][0].address // empty'); [ -n \"$addr\" ] && hyprctl dispatch \"hl.dsp.focus({ window = \\\"address:$addr\\\" })\"",
                "sh", token]);
        }
        dismissEntry(e);
    }

    function dismissApp(app) {
        var doomed = tracked.filter(function(n) {
            return ((n.appName && n.appName.length) ? n.appName : "System") === app;
        });
        var d = Object.assign({}, userDismissed);
        for (var i = 0; i < doomed.length; i++) d[doomed[i].id] = true;
        root.userDismissed = d;
        for (var j = 0; j < doomed.length; j++) doomed[j].dismiss();
        root.history = root.history.filter(function(h) { return h.app !== app; });
    }

    function markAllSeen() {
        var m = {};
        for (var i = 0; i < tracked.length; i++) m[tracked[i].id] = true;
        root.seenIds = m;
    }

    function clearAll() {
        var l = tracked.slice();
        var d = Object.assign({}, userDismissed);
        for (var i = 0; i < l.length; i++) d[l[i].id] = true;
        root.userDismissed = d;
        for (var j = 0; j < l.length; j++) l[j].dismiss();
        root.history = [];
        root.popups = [];
    }

    function removePopup(n) {
        root.popups = root.popups.filter(function(p) { return p !== n; });
    }

    function toggleExpanded(app) {
        var e = Object.assign({}, expandedApps);
        e[app] = e[app] !== true;
        root.expandedApps = e;
    }

    /**
     * Bind the history-snapshot handler to a notification's `closed` signal once.
     * `keepOnReload` re-runs Component.onCompleted on every QS reload over the
     * still-tracked notifications, so the id set gates re-hooks: without it each
     * reload would stack another handler and a single close would push duplicate
     * history rows. The id is cleared inside the handler so a later notification
     * reusing the id re-hooks cleanly.
     */
    function hookClosed(n) {
        if (root.hookedIds[n.id])
            return;
        var hooked = Object.assign({}, root.hookedIds);
        hooked[n.id] = true;
        root.hookedIds = hooked;
        n.closed.connect(function(reason) {
            if (!root.userDismissed[n.id])
                root.history = [{
                    app: (n.appName && n.appName.length) ? n.appName : "System",
                    summary: n.summary,
                    body: n.body,
                    appIcon: n.appIcon,
                    desktopEntry: n.desktopEntry,
                    image: n.image,
                    urgency: n.urgency,
                    ts: root.arrivalMs[n.id] || Date.now(),
                    id: "h" + n.id + "-" + Date.now()
                }].concat(root.history).slice(0, 50);
            else {
                var du = Object.assign({}, root.userDismissed);
                delete du[n.id];
                root.userDismissed = du;
            }
            root.removePopup(n);
            var b = Object.assign({}, root.arrivalMs);
            delete b[n.id];
            root.arrivalMs = b;
            var c = Object.assign({}, root.expireAt);
            delete c[n.id];
            root.expireAt = c;
            var h = Object.assign({}, root.hookedIds);
            delete h[n.id];
            root.hookedIds = h;
        });
    }

    function ageLabel(n) {
        void root.tick;
        var t = arrivalMs[n.id] || n.ts;
        if (!t) return "";
        var m = Math.floor((Date.now() - t) / 60000);
        if (m < 1) return "now";
        if (m < 60) return m + "m";
        return Math.floor(m / 60) + "h";
    }

    Timer {
        interval: 30000
        running: root.count > 0
        repeat: true
        onTriggered: root.tick++
    }

    // Every notification this server keeps (not the suppressed start-up
    // wallpaper toasts), for other views of the same notifications: the island
    // style's YEMI SHELL notch forwards it to its notification service.
    signal received(var notification)

    NotificationServer {
        id: server
        keepOnReload: true
        bodySupported: true
        actionsSupported: true
        imageSupported: true
        // apps offer an answer only when they are told it can be given: the Mac style has the box for it (the island's preview, the board)
        inlineReplySupported: QsSingletons.Flags.barStyle === "mac"

        Component.onCompleted: {
            var l = trackedNotifications.values;
            var a = Object.assign({}, root.arrivalMs);
            for (var i = 0; i < l.length; i++) {
                if (!a[l[i].id]) a[l[i].id] = Date.now();
                root.hookClosed(l[i]);
            }
            root.arrivalMs = a;
        }

        onNotification: function(n) {
            var summary = (n.summary || "");
            var lower = summary.toLowerCase();
            var isWallpaperChanged = (lower.indexOf("wallpaper") >= 0 && lower.indexOf("changed") >= 0);
            // Suppress the spurious wallpaper-change toast that skwd-walld fires
            // during the initial login/startup paint sequence. Explicit changes
            // (Walls.apply) set allowNextWallpaperNotification so they still toast.
            if (isWallpaperChanged) {
                if (root.pendingWallpaperNotifications > 0) {
                    root.pendingWallpaperNotifications--;
                } else if (root.wallpaperStartupGrace) {
                    n.tracked = false;
                    return;
                }
            }
            var a = Object.assign({}, root.arrivalMs);
            a[n.id] = Date.now();
            root.arrivalMs = a;
            var app = (n.appName && n.appName.length) ? n.appName : "System";
            if (root.ignoreAppTimeout.indexOf(app) < 0) {
                var ttl = (n.urgency === NotificationUrgency.Low) ? root.lowTimeout
                        : (n.urgency === NotificationUrgency.Critical) ? root.criticalTimeout
                        : root.normalTimeout;
                var e = Object.assign({}, root.expireAt);
                e[n.id] = Date.now() + ttl;
                root.expireAt = e;
            }
            n.tracked = true;
            root.hookClosed(n);
            var critical = n.urgency === NotificationUrgency.Critical;
            var isReloaded = (n.lastGeneration === true);
            if (!isReloaded)
                root.received(n);
            if (!isReloaded && (!QsSingletons.Flags.dnd || critical))
                root.popups = root.popups.concat([n]).slice(-3);
        }
    }
}
