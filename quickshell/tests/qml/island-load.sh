#!/usr/bin/env bash
# Loads the island's compact and expanded views (and every tab) in a real
# Quickshell, against stub YEMI-Shell singletons and fake services, and fails
# if any QML load or binding error is logged. No window is shown.
#   bash quickshell/tests/qml/island-load.sh        exit 0 = pass
set -u
here="$(cd "$(dirname "$0")" && pwd)"
qs_root="$here/../.."
tmp="$(mktemp -d)"; trap 'rm -rf "$tmp"' EXIT
mkdir -p "$tmp/modules" "$tmp/singletons" "$tmp/services"
cp -r "$qs_root/modules/island" "$tmp/modules/island"
# Fakes for the shell's own services and singletons the adapters read.
cp -r "$here/fakes/." "$tmp/" 2>/dev/null || true

cat > "$tmp/shell.qml" <<'QML'
import QtQuick
import Quickshell
import "modules/island/components"
import "modules/island/components/tabs"
import "modules/island/services"
import "singletons" as FakeS
ShellRoot {
    // Background services the island starts (IslandRoot.background).
    readonly property var background: [Hud, Lyrics, Clipboard, Caffeine, Privacy, Downloads, Timers, Bluetooth,
        Network, Calendar, Notifications, Claude, NightLight]
    property var views: Item {
        width: 600; height: 300
        CompactView { width: 340; height: 36; mode: "idle" }
        CompactView { width: 340; height: 36; mode: "media" }
        ExpandedView { id: ev; width: 564; height: 240; screenName: "DP-1" }
        CalendarTab {} ClipboardTab {} MediaTab {} NotificationsTab {} OverviewTab {} StatsTab {} TimersTab {}
    }
    function find(item, name) {
        if (!item) return null;
        if (item.objectName === name) return item;
        var kids = item.children || [];
        for (var i = 0; i < kids.length; i++) { var f = find(kids[i], name); if (f) return f; }
        return null;
    }
    Timer {
        interval: 2500; running: true
        onTriggered: {
            // The island's settings button opens the pill's Settings surface on
            // this monitor, so the way back to the pill style always exists.
            var btn = find(ev, "islandSettingsButton");
            if (btn) btn.clicked();
            console.log("RESULT SETTINGS " + (btn && FakeS.PillState.lastSurface === "settings" && FakeS.PillState.lastMon === "DP-1" ? "ok" : "missing"));
            console.log("RESULT LOADED"); Qt.quit();
        }
    }
}
QML
log="$(cd "$tmp" && timeout 20 quickshell -p "$tmp/shell.qml" 2>&1 | sed -E 's/\x1b\[[0-9;]*m//g')"
bad="$(printf '%s\n' "$log" | grep -E 'is not a type|ReferenceError|TypeError|Cannot |is not defined|Type .* unavailable|failed to load|Unable to assign' | grep -v 'Cannot open' || true)"
if ! printf '%s\n' "$log" | grep -q 'RESULT LOADED'; then
    printf '%s\n' "$log" | tail -20
    echo "DONE bad=1 (did not finish loading)"
    exit 1
fi
if ! printf '%s\n' "$log" | grep -q 'RESULT SETTINGS ok'; then
    echo "settings button missing or not wired to PillState.toggleSurface(<monitor>, \"settings\")"
    echo "DONE bad=1"
    exit 1
fi
if [ -n "$bad" ]; then
    printf '%s\n' "$bad" | head -20
    echo "DONE bad=$(printf '%s\n' "$bad" | wc -l)"
    exit 1
fi
echo "DONE bad=0"
