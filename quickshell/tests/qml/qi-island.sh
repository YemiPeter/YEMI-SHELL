#!/usr/bin/env bash
# Quickintosh's notch as the island style (docs/QUICKINTOSH-IMPORT.md, phase 3).
# Real Quickshell, fakes of the shell's services, throwaway state folder. Checks:
#  - the dashboard (with the owner's media card and the Settings tab) loads with
#    no errors, and the notch host has no error other than "no PanelWindow
#    backend" (none exists off-screen; the host itself is checked live);
#  - keys and IPC (the island's IslandState) open and close the notch;
#  - a notification from the shell's server reaches their notification service
#    (sent with Do Not Disturb on, so no sound plays during the test).
#   bash quickshell/tests/qml/qi-island.sh        exit 0 = pass
set -u
here="$(cd "$(dirname "$0")" && pwd)"
qs_root="$here/../.."
tmp="$(mktemp -d)"; trap 'rm -rf "$tmp"' EXIT
mkdir -p "$tmp/modules/pill" "$tmp/state"
cp -r "$qs_root/qi" "$tmp/qi"
cp -r "$here/fakes/singletons" "$tmp/singletons"
cp -r "$here/fakes/services" "$tmp/services"
cp -r "$qs_root/modules/island" "$tmp/modules/island"
cp -r "$here/fakes/pill-singletons" "$tmp/modules/pill/Singletons"
# Like the live shell: the root file only has shell.qml's qs.qi registration block,
# and the checks load later through a Loader from modules/island (a qs.qi module
# that is not registered there fails here exactly as it failed live).
cat > "$tmp/modules/island/QiIslandCheck.qml" <<'QML'
import QtQuick
import Quickshell
import qs.qi.services
import qs.qi.ui.topbar.notch
import qs.qi.ui.topbar.statusarea.notifcenter
import qs.qi.yemi as Qi
import "../island/services" as IslandSvc
import "../pill/Singletons" as PillS
Item {
    Qi.NotchBridge {}
    function find(item, name) {
        if (!item) return null;
        if (item.objectName === name) return item;
        var kids = item.children || [];
        for (var i = 0; i < kids.length; i++) { var f = find(kids[i], name); if (f) return f; }
        return null;
    }
    FloatingWindow {
        implicitWidth: 1400; implicitHeight: 300
        NotchDashboard { id: dash; anchors.fill: parent }
    }
    QtObject {
        id: fakeNote
        property string appName: "Test"; property string summary: "hello"; property string body: ""
        property string appIcon: ""; property int urgency: 1; property bool tracked: false
        property var actions: []; property var hints: ({})
        signal closed()
        function dismiss() {}
    }
    Component.onCompleted: { NotchState.expanded; ShellConfig.ready; NotifService.dndEnabled }
    Timer {
        interval: 2500; running: true
        onTriggered: {
            var host = Qt.createComponent(Qt.resolvedUrl("../../qi/yemi/NotchHost.qml"));
            // Off-screen there is no layer-shell backend, so a PanelWindow cannot be
            // created; anything else wrong in the host still fails the test.
            var hostErr = host.status === Component.Ready ? "" : host.errorString().trim();
            var hostOk = hostErr === "" || /^[^\n]*No PanelWindow backend loaded\.$/.test(hostErr);
            if (!hostOk) console.log("host error: " + hostErr);
            var card = find(dash, "yemiMediaCard");
            var cardOk = !!card && card.status === Loader.Ready;
            IslandSvc.IslandState.toggleRequested("media");
            var openOk = NotchState.expanded;
            IslandSvc.IslandState.closeRequested();
            var closeOk = !NotchState.expanded;
            ShellConfig.options.session.focus = true;
            var before = NotifService.unread.length;
            PillS.Notifs.received(fakeNote);
            var noteOk = NotifService.unread.length === before + 1 && fakeNote.tracked;
            var ok = hostOk && cardOk && openOk && closeOk && noteOk;
            console.log("RESULT QIISLAND " + (ok ? "ok" : "bad host=" + hostOk + " card=" + cardOk + " open=" + openOk + " close=" + closeOk + " note=" + noteOk));
            Qt.quit();
        }
    }
}
QML
{ echo 'import QtQuick'; echo 'import Quickshell'; grep -E '^import qs\.qi\.' "$qs_root/shell.qml"; cat <<'QML'
ShellRoot {
    Loader { source: "modules/island/QiIslandCheck.qml"; onStatusChanged: if (status === Loader.Error) console.log("RESULT QIISLAND loader error") }
}
QML
} > "$tmp/shell.qml"
log="$(cd "$tmp" && QML_IMPORT_PATH="${XDG_DATA_HOME:-$HOME/.local/share}/yemi-shell/lib/qt-6/qml" XDG_STATE_HOME="$tmp/state" QT_QPA_PLATFORM=offscreen timeout 25 quickshell -p "$tmp/shell.qml" 2>&1 | sed -E 's/\x1b\[[0-9;]*m//g')"
bad="$(printf '%s\n' "$log" | grep -E 'is not a type|ReferenceError|TypeError|is not defined|Type .* unavailable|failed to load|Unable to assign|host error' || true)"
if ! printf '%s\n' "$log" | grep -q 'RESULT QIISLAND ok'; then
    printf '%s\n' "$log" | grep -E 'RESULT QIISLAND|ERROR|host error' | awk '!s[$0]++' | head -20
    printf '%s\n' "$bad" | awk '!s[$0]++' | head -10
    echo "DONE bad=1"; exit 1
fi
if [ -n "$bad" ]; then printf '%s\n' "$bad" | awk '!s[$0]++' | head -20; echo "DONE bad=1"; exit 1; fi
echo "DONE bad=0"
