#!/usr/bin/env bash
# Settings → Dynamic Island, card 2 "Choose your island" (qi/yemi/settingspages/ChooseIslandCard.qml; owner's design,
# 2026-12-26), against a stand-in for rosa's island settings: a shape tile picks Capsule or Notch, the resting look
# writes droppy / classic (custom stays custom), Opens on writes open-on-hover, a material tile writes it and Liquid glass cannot be picked yet, the
# sliders write the open width and height in rosa's steps, Other screens shows only with two or more screens, and the
# moving pictures run while the card shows. Card 3 "Workspaces": the pop-up switch writes srcDesk; rosa's dots are gone. Also checks the Dynamic Island page uses the card. SHOT=<dir> saves it.
#   bash quickshell/tests/qml/chooseisland.sh        exit 0 = pass
set -u
here="$(cd "$(dirname "$0")" && pwd)"
qs_root="$(cd "$here/../.." && pwd)"
tmp="$(mktemp -d)"
. "$(dirname "$0")/throwaway-home.inc"
trap 'rm -rf "${tmp:?}"' EXIT
mkdir -p "$tmp/qi/yemi"
cp -r "$qs_root/look" "$tmp/look"
cp -r "$qs_root/qi/yemi/settingspages" "$qs_root/qi/yemi/notchwidgets" "$tmp/qi/yemi/"
cp "$qs_root/qi/yemi/islandstyle.js" "$tmp/qi/yemi/"
cp -r "$here/fakes/singletons" "$tmp/singletons"
cat > "$tmp/shell.qml" <<'QML'
import QtQuick
import Quickshell
import "qi/yemi/settingspages" as SP
ShellRoot {
    id: root
    QtObject { id: cfg
        property var vals: ({ surfaceMode: "island", externalSurfaceMode: "island", interactionPreset: "custom", shelfMaterial: "dynamic", shelfWidth: 640, shelfHeight: 490, shelfOpenOnHover: false, srcDesk: true })
        function s(n) { return vals[n] }
        function setStyle(n, v) { var o = Object.assign({}, vals); o[n] = v; vals = o } }
    QtObject { id: navStub; property bool gestures: true; function set(k, v) { if (k === "navigationGestures") gestures = v } }
    QtObject { id: polStub; property var preferences: ({}); readonly property var spec: ({ defaults: { iconPolicySmart: true } }); function set(k, v) { var o = Object.assign({}, preferences); o[k] = v; preferences = o } }
    FloatingWindow {
        implicitWidth: 760; implicitHeight: 900; color: "#17181b"
        Rectangle { id: shot; width: 760; height: 900; color: "#17181b"
            SP.ChooseIslandCard { id: card; x: 22; y: 22; width: 716; config: cfg; screens: 1 }
            SP.WorkspacesCard { id: ws; x: 22; y: 640; width: 716; config: cfg }
            SP.GesturesCard { id: gestCard; x: 22; y: 760; width: 350; nav: navStub }
            SP.ContextIconsCard { id: iconCard; x: 388; y: 760; width: 350; policy: polStub } }
    }
    function find(item, name) {
        if (!item) return null;
        if (item.objectName === name) return item;
        var kids = item.children || [];
        for (var i = 0; i < kids.length; i++) { var x = find(kids[i], name); if (x) return x; }
        return null;
    }
    function tap(item) { if (!item) return false; for (var i = 0; i < item.data.length; i++) if (String(item.data[i]).indexOf("TapHandler") >= 0 && item.data[i].enabled) { item.data[i].tapped(null, Qt.LeftButton); return true } return false }
    property var bad: []
    property real t0: 0
    property int step: 0
    property var steps: [
        () => { if (find(card, "shape-island").on !== true || find(card, "shape-notch").on) bad.push("Capsule is not shown as chosen");
                if (find(card, "otherScreens").visible) bad.push("Other screens shows with one screen");
                if (find(card, "restingLook").current !== "glow") bad.push("custom does not show as Glow");
                root.t0 = card.t;
                var s = Quickshell.env("SHOT"); if (s) shot.grabToImage(r => r.saveToFile(s + "/choose-island.png")) },
        () => { if (card.t === root.t0) bad.push("the pictures do not move");
                tap(find(card, "shape-notch")) },
        () => { if (cfg.vals.surfaceMode !== "notch") bad.push("Notch was not picked: " + cfg.vals.surfaceMode);
                if (!find(card, "shape-notch").on) bad.push("Notch is not lit");
                tap(find(find(card, "restingLook"), "choice-glow")) },
        () => { if (cfg.vals.interactionPreset !== "custom") bad.push("Glow turned custom into " + cfg.vals.interactionPreset);
                tap(find(find(card, "restingLook"), "choice-clean")) },
        () => { if (cfg.vals.interactionPreset !== "droppy") bad.push("Clean did not write droppy: " + cfg.vals.interactionPreset);
                tap(find(find(card, "restingLook"), "choice-glow")) },
        () => { if (cfg.vals.interactionPreset !== "classic") bad.push("Glow did not write classic: " + cfg.vals.interactionPreset);
                tap(find(card, "material-black")) },
        () => { if (cfg.vals.shelfMaterial !== "black") bad.push("Solid black not picked: " + cfg.vals.shelfMaterial);
                tap(find(card, "material-glass")) },
        () => { if (cfg.vals.shelfMaterial !== "black") bad.push("Liquid glass could be picked");
                var w = find(card, "openWidth"); w.moved(w.snap(733)) },
        () => { if (cfg.vals.shelfWidth !== 740) bad.push("open width not snapped to rosa's steps: " + cfg.vals.shelfWidth);
                var h = find(card, "openHeight"); h.moved(h.snap(9999)) },
        () => { if (cfg.vals.shelfHeight !== 520) bad.push("open height not kept in rosa's limits: " + cfg.vals.shelfHeight);
                card.screens = 2 },
        () => { if (!find(card, "otherScreens").visible) bad.push("Other screens hidden with two screens");
                tap(find(find(card, "otherScreens"), "choice-notch")) },
        () => { if (cfg.vals.externalSurfaceMode !== "notch") bad.push("Other screens not written");
                if (find(card, "opensOn").current !== "click") bad.push("Opens on does not show Click");
                tap(find(find(card, "opensOn"), "choice-hover")) },
        () => { if (cfg.vals.shelfOpenOnHover !== true) bad.push("Hover did not turn open-on-hover on");
                tap(find(find(card, "opensOn"), "choice-click")) },
        () => { if (cfg.vals.shelfOpenOnHover !== false) bad.push("Click did not turn it off");
                var sw = find(ws, "switch-Workspace pop-up"); if (!sw || !sw.checked) bad.push("the workspace pop-up switch is not on"); tap(sw) },
        () => { if (cfg.vals.srcDesk !== false) bad.push("the workspace pop-up switch did not turn it off");
                var g = find(gestCard, "switch-Swipe between pages"); if (!g || !g.checked) bad.push("the swipe switch does not show on"); tap(g) },
        () => { if (navStub.gestures !== false) bad.push("the swipe switch did not turn the gesture off");
                var i = find(iconCard, "switch-Contextual icons"); if (!i || !i.checked) bad.push("the contextual icons switch does not show on"); tap(i) },
        () => { if (polStub.preferences.iconPolicySmart !== false) bad.push("the contextual icons switch did not turn them off");
                console.log("RESULT CHOOSEISLAND " + (bad.length ? bad.join("; ") : "ok")); Qt.quit() }
    ]
    Timer { interval: 400; running: true; repeat: true; onTriggered: { var s = root.step++; if (s < root.steps.length) root.steps[s]() } }
}
QML
log="$(cd "$tmp" && QT_QPA_PLATFORM=offscreen QT_QUICK_BACKEND=rhi QSG_RHI_BACKEND=opengl QT_OPENGL=es2 timeout 60 quickshell -p "$tmp/shell.qml" 2>&1 | sed -E 's/\x1b\[[0-9;]*m//g')"
fail=0
errors="$(printf '%s\n' "$log" | grep -E 'look/|settingspages/' | grep -E 'is not a type|ReferenceError|TypeError|is not defined|unavailable|Unable to assign|Cannot assign|Cannot read|non-existent|cannot begin' || true)"
if [ -n "$errors" ]; then printf 'errors:\n%s\n' "$errors" | head; fail=1; fi
if ! printf '%s\n' "$log" | grep -q 'RESULT CHOOSEISLAND ok'; then
    printf '%s\n' "$log" | grep 'RESULT CHOOSEISLAND' || printf '%s\n' "$log" | tail -20
    fail=1
fi
grep -qF 'YemiCards.GesturesCard { Layout.fillWidth: true; visible: root.islandOn; nav: ShelfNavigation }' "$qs_root/qi/ui/settings/pages/RosaPage.qml" \
  && grep -qF 'YemiCards.ContextIconsCard { Layout.fillWidth: true; visible: root.islandOn; policy: ActivityIconPolicy }' "$qs_root/qi/ui/settings/pages/RosaPage.qml" \
  && ! grep -qF 'NavigationSettings{' "$qs_root/qi/ui/settings/pages/RosaPage.qml" && ! grep -qF 'IconSettings{' "$qs_root/qi/ui/settings/pages/RosaPage.qml" \
  || { echo "the Gestures and Contextual icons cards are not in place"; fail=1; }
grep -qF 'YemiCards.WorkspacesCard { Layout.fillWidth: true; visible: root.islandOn; config: Rosa.IslandConfig }' "$qs_root/qi/ui/settings/pages/RosaPage.qml" \
  && ! grep -qF 'workspaceIndicators' "$qs_root/qi/ui/settings/pages/RosaPage.qml" "$qs_root/qi/rosa/overlays/IslandWindow.qml" \
  || { echo "card 3 Workspaces is not in place, or rosa's workspace dots are still on the island"; fail=1; }
grep -qF 'YemiCards.ChooseIslandCard { Layout.fillWidth: true; visible: root.islandOn; config: Rosa.IslandConfig }' "$qs_root/qi/ui/settings/pages/RosaPage.qml" \
  && ! grep -qF 'title:I18n.tr("Shape & Material")' "$qs_root/qi/ui/settings/pages/RosaPage.qml" \
  || { echo "the Dynamic Island page does not use the Choose your island card (run qi/tools/qi-yemi.py)"; fail=1; }
[ "$fail" = 0 ] && echo "PASS chooseisland" || { echo "FAIL chooseisland"; exit 1; }
