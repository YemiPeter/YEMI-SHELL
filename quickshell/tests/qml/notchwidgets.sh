#!/usr/bin/env bash
# The island's widget strip (qi/yemi/notchwidgets/WidgetStrip.qml; owner, 2026-12-24, Toppnotch's card
# layout): it loads against the real shell, shows the default cards in order, Edit shows "-" on each card
# and the "Add widget" card, removing / adding / moving a card is saved in Flags.islandWidgets (in a
# throwaway state folder), Add shows only the cards not on the strip, and the island's width follows the
# cards. Also checks that rosa's icon bar has the strip's own tab row (patch rosawidgetstrip). Writes
# strip.png beside the log when SHOT=<path> is set.
#   bash quickshell/tests/qml/notchwidgets.sh        exit 0 = pass
set -u
here="$(cd "$(dirname "$0")" && pwd)"
qs_root="$(cd "$here/../.." && pwd)"
tmp="$(mktemp -d)"
. "$(dirname "$0")/throwaway-home.inc"
trap 'rm -rf "${tmp:?}"' EXIT
cp -a "$qs_root/." "$tmp/"
mkdir -p "$tmp/state"
cat > "$tmp/shell.qml" <<'QML'
import QtQuick
import Quickshell
import "services" as QsServices
import "singletons" as QsS
import "qi/yemi/notchwidgets" as NW
import "qi/yemi/notchwidgets/notchwidgets.js" as W
ShellRoot {
    FloatingWindow {
        implicitWidth: 1000; implicitHeight: 194
        color: "#1c1d21"   // the island while the strip shows
        Rectangle { id: shotArea; anchors.fill: parent; color: "#1c1d21" }
        Item {
            id: pad; anchors.fill: parent; anchors.margins: 22
            NW.WidgetStrip { id: strip; anchors.fill: parent }
        }
    }
    function find(item, name) {
        if (!item) return null;
        if (item.objectName === name) return item;
        var kids = item.children || [];
        for (var i = 0; i < kids.length; i++) { var f = find(kids[i], name); if (f) return f; }
        return null;
    }
    function order() {
        var out = [], row = find(strip, "widgetCard-music") ? find(strip, "widgetCard-music").parent : null;
        if (!row) return out;
        var kids = row.children.slice().filter(k => k.objectName.indexOf("widgetCard-") === 0 && k.visible);
        kids.sort((a, b) => a.x - b.x);
        return kids.map(k => k.objectName.replace("widgetCard-", ""));
    }
    property var bad: []
    property int step: 0
    Timer {
        interval: 700; running: true; repeat: true
        onTriggered: {
            var S = QsServices.WidgetStrip;
            switch (step++) {
            case 0:
                if (JSON.stringify(order()) !== JSON.stringify(W.DEFAULT)) bad.push("default order " + order());
                if (find(strip, "widgetRemove-music").visible) bad.push("remove shows at rest");
                if (find(strip, "widgetAddCard").visible) bad.push("add card shows at rest");
                if (S.layout.width !== W.MAX_W) bad.push("width " + S.layout.width);
                if (Quickshell.env("SHOT")) shotArea.parent.grabToImage(r => r.saveToFile(Quickshell.env("SHOT")));
                S.toggleEdit();
                break;
            case 1:
                if (!find(strip, "widgetRemove-music").visible) bad.push("no remove while editing");
                if (!find(strip, "widgetAddCard").visible) bad.push("no add card while editing");
                if (Quickshell.env("SHOT")) shotArea.parent.grabToImage(r => r.saveToFile(Quickshell.env("SHOT").replace(".png", "-edit.png")));
                S.remove("camera"); S.remove("devices"); S.remove("storage"); S.remove("awake");
                S.move(0, 3);
                break;
            case 2:
                if (JSON.stringify(QsS.Flags.islandWidgets) !== JSON.stringify(["weather", "calendar", "timer", "music"])) bad.push("saved " + JSON.stringify(QsS.Flags.islandWidgets));
                if (JSON.stringify(order()) !== JSON.stringify(["weather", "calendar", "timer", "music"])) bad.push("order after move " + order());
                if (S.layout.width !== W.viewWidth(["weather", "calendar", "timer", "music"], true)) bad.push("width editing " + S.layout.width);
                S.toggleAdd();
                break;
            case 3:
                if (S.editing) bad.push("still editing while adding");
                if (find(strip, "widgetCard-weather") && find(strip, "widgetCard-weather").visible) bad.push("a card on the strip offered to add");
                if (!find(strip, "widgetAdd-notes")) bad.push("notes not offered");
                if (Quickshell.env("SHOT")) shotArea.parent.grabToImage(r => r.saveToFile(Quickshell.env("SHOT").replace(".png", "-add.png")));
                S.add("notes");
                break;
            case 4:
                if (JSON.stringify(S.cards) !== JSON.stringify(["weather", "calendar", "timer", "music", "notes"])) bad.push("after add " + JSON.stringify(S.cards));
                S.done();
                if (S.editing || S.adding) bad.push("done did not end editing");
                if (S.layout.width !== W.viewWidth(S.cards, false)) bad.push("width at rest " + S.layout.width);
                QsS.Flags.islandWidgets = ["music", "weather"];             // Settings, another program, changes the list too
                break;
            case 5:
                if (JSON.stringify(order()) !== JSON.stringify(["music", "weather"])) bad.push("a change made in Settings does not show: " + order());
                console.log("RESULT NOTCHWIDGETS " + (bad.length ? bad.join("; ") : "ok"));
                Qt.quit();
            }
        }
    }
}
QML
log="$(cd "$tmp" && XDG_STATE_HOME="$tmp/state" QT_QPA_PLATFORM=offscreen timeout 40 quickshell -p "$tmp/shell.qml" 2>&1 | sed -E 's/\x1b\[[0-9;]*m//g')"
errors="$(printf '%s\n' "$log" | grep -E 'notchwidgets|WidgetStrip' | grep -E 'is not a type|ReferenceError|TypeError|is not defined|unavailable|Unable to assign|Cannot assign' || true)"
fail=0
if [ -n "$errors" ]; then printf 'errors:\n%s\n' "$errors"; fail=1; fi
if ! printf '%s\n' "$log" | grep -q 'RESULT NOTCHWIDGETS ok'; then
    printf '%s\n' "$log" | grep 'RESULT NOTCHWIDGETS' || printf '%s\n' "$log" | tail -15
    fail=1
fi
# rosa's icon bar: the strip's own tab row, the island sized by the strip, a card opens its page
d="$qs_root/qi/rosa/overlays/IslandDashboard.qml"
grep -qF 'YEMI-Shell: widget strip tab row' "$d" \
  && grep -qF '{key:"edit",page:-1,view:"",icon:"edit-2",label:"Edit",action:"edit"}' "$d" \
  && grep -qF '{key:"widgets",page:8,view:"",icon:"grid",label:"Extensions"}' "$d" \
  && [ "$(grep -c 'QsSvc.WidgetStrip.layout.width' "$d")" -eq 4 ] \
  && grep -qF 'onPageRequested: page => panel.selectPage(page)' "$d" \
  && grep -qF 'YEMI-Shell: widget strip grey' "$d" \
  && grep -qF 'YEMI-Shell: widget strip corners' "$d" \
  && grep -qF 'widgets: "widgets"' "$qs_root/qi/yemi/RosaBridge.qml" \
  || { echo "rosa is not patched for the widget strip (run qi/tools/qi-yemi.py)"; fail=1; }
[ "$fail" = 0 ] && echo "PASS notchwidgets" || { echo "FAIL notchwidgets"; exit 1; }
