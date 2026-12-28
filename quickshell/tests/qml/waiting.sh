#!/usr/bin/env bash
# qi/services/Waiting.qml with a stand-in notification list: the waiting symbol comes with a new notification, waits
# while its card covers the island, leaves by itself (sped up here), comes back with them all counted, never for one read, and after Do Not Disturb.
# bash quickshell/tests/qml/waiting.sh   exit 0 = pass
set -u
here="$(cd "$(dirname "$0")" && pwd)"; qs_root="$here/../.."
tmp="$(mktemp -d)"; trap 'rm -rf "${tmp:?}"' EXIT
. "$(dirname "$0")/throwaway-home.inc"
mkdir -p "$tmp/qi/services" "$tmp/qi/yemi/notchrest" "$tmp/singletons" "$tmp/qi/ui/topbar/statusarea/notifcenter"
cp "$qs_root/qi/services/Waiting.qml" "$tmp/qi/services/"
sed 's/var WAITING_MS = 6000/var WAITING_MS = 600/' "$qs_root/qi/yemi/notchrest/notchrest.js" > "$tmp/qi/yemi/notchrest/notchrest.js"
one() { printf 'pragma Singleton\nimport QtQuick\nimport Quickshell\nSingleton { %s }\n' "$2" > "$tmp/$1.qml"; }
one singletons/Flags 'property string islandRestWaiting: "apps"; property string barStyle: "island"'
one qi/services/SettingsPreferences 'function canPreview() { return true }'
one qi/services/LayeredIcons 'function notificationIcon(n) { return "" }'
one qi/services/IconResolver 'function byName(n) { return "" } function forAppId(n) { return "" }'
one qi/ui/topbar/statusarea/notifcenter/NotifService 'property var unread: []; property bool dndEnabled: false; function markRead() { unread = [] } signal arrived(var notification); function forgetUnread(n) { unread = unread.filter(x => x !== n) }'
cat > "$tmp/shell.qml" <<'QML'
import QtQuick
import Quickshell
import qs.qi.services
import qs.singletons
import qs.qi.ui.topbar.statusarea.notifcenter
ShellRoot {
    id: root
    property var bad: []
    QtObject { id: face; property bool ready: false; readonly property bool shown: ready && Waiting.resting; onShownChanged: Waiting.onIsland(shown) }   // the island
    property int i: 0
    function n(k) { return { appName: "Chat", summary: "Ada " + k, body: "Hi", urgency: 1 }; }
    function add(k) { NotifService.unread = NotifService.unread.concat([n(k)]); }
    function is(want, count, when) { if (Waiting.resting !== want || Waiting.items.length !== count) bad.push(when + ": " + Waiting.resting + "/" + Waiting.items.length); }
    readonly property var wait: () => {}
    readonly property var steps: [
        () => { is(false, 0, "nothing yet"); add(1); is(false, 1, "not before its card"); },
        wait, wait, wait, wait, wait, wait,
        () => { is(true, 1, "its card covers the island: the time has not begun"); face.ready = true; },
        wait, wait, wait, wait, wait,
        () => { is(false, 1, "it left by itself"); add(2); },
        wait,
        () => is(true, 2, "back, counting two"),
        wait, wait,
        () => add(3),
        wait, wait,
        () => is(true, 3, "a new one starts the time again"),
        wait, wait, wait,
        () => { is(false, 3, "left again"); NotifService.unread = NotifService.unread.slice(1); },
        () => { is(false, 2, "reading one does not bring it back"); NotifService.dndEnabled = true; add(4); },
        () => { is(false, 3, "quiet in Do Not Disturb"); },
        wait, wait, wait, wait, wait,
        () => { NotifService.dndEnabled = false; },
        () => { is(true, 3, "after Do Not Disturb");
                Waiting.read("Chat", "Ada 4"); is(true, 3, "used alone, an answered preview still counts");
                Flags.barStyle = "mac"; is(false, 3, "on the Mac style the bar's bell has them"); Flags.barStyle = "island"; face.ready = false; },
        wait, wait, wait, wait, wait, wait,
        () => { is(true, 3, "something else took the island: it keeps its moment"); Waiting.clear(); face.ready = true; },
        () => { is(false, 0, "cleared"); Waiting.preview(5); },
        () => is(true, 5, "pretend"),
        wait, wait, wait, wait, wait,
        () => is(false, 0, "pretend leaves too")
    ]
    Timer { interval: 150; repeat: true; running: true; onTriggered: {
        if (root.i < root.steps.length) root.steps[root.i++]();
        else { console.log("RESULT WAITING " + (root.bad.length ? root.bad.join("; ") : "ok")); Qt.quit(); } } }
}
QML
log="$(cd "$tmp" && QT_QPA_PLATFORM=offscreen timeout 30 quickshell -p "$tmp/shell.qml" 2>&1)"
printf '%s\n' "$log" | grep -q 'RESULT WAITING ok' && echo "PASS waiting" || { printf '%s\n' "$log" | tail -12; echo "FAIL waiting"; exit 1; }
