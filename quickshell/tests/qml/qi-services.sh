#!/usr/bin/env bash
# The Quickintosh layer's services (qi/services) use YEMI-Shell's own services
# where both exist (docs/QUICKINTOSH-IMPORT.md, phase 2). Runs a real Quickshell
# against fakes of ours, with a throwaway state folder, and checks:
#  - the player follows the shell's player-pick rule (services/Players): with
#    that rule reporting none, theirs reports none, even with Spotify running
#    (this check only bites when a real MPRIS player is on the session bus);
#  - night light drives services/Hyprsunset (one hyprsunset), warmth included;
#  - keep awake drives services/IdleInhibitor, with its timer;
#  - the YouTube artwork lookup (reads browser history) stays off.
#   bash quickshell/tests/qml/qi-services.sh        exit 0 = pass
set -u
here="$(cd "$(dirname "$0")" && pwd)"
qs_root="$here/../.."
tmp="$(mktemp -d)"; trap 'rm -rf "$tmp"' EXIT
cp -r "$qs_root/qi" "$tmp/qi"
cp -r "$here/fakes/singletons" "$tmp/singletons"
cp -r "$here/fakes/services" "$tmp/services"
mkdir -p "$tmp/state"
cat > "$tmp/shell.qml" <<'QML'
import QtQuick
import Quickshell
import qs.qi.services
import "services" as Ours
ShellRoot {
    // Services start when first used; the real shell uses them from start-up.
    Component.onCompleted: console.log("start " + ShellConfig.ready + " " + MprisState.hasPlayer)
    Timer {
        interval: 2500; running: true
        onTriggered: {
            // With the shell's rule reporting no player, theirs reports none either,
            // even when a real player (Spotify...) is on the session bus.
            Ours.Players.active = null;
            var playerOk = MprisState.activePlayer === null && !MprisState.hasPlayer && MprisState.youtubeKey === "";
            NightShift.toggle();
            var nightOn = Ours.Hyprsunset.lastAction === "start" && NightShift.enabled;
            NightShift.setTemperature(3000);
            var warmOk = Ours.Hyprsunset.temperature === 3000 && ShellConfig.options.session.nightTemperature === 3000;
            KeepAwake.start(30);
            var awakeOn = Ours.IdleInhibitor.inhibited && KeepAwake.enabled && KeepAwake.remainingMinutes === 30;
            KeepAwake.stop();
            var awakeOff = !Ours.IdleInhibitor.inhibited && !KeepAwake.enabled && KeepAwake.until === 0;
            var ok = playerOk && nightOn && warmOk && awakeOn && awakeOff;
            console.log("RESULT QISVC " + (ok ? "ok" : "bad player=" + playerOk + " night=" + nightOn + " warm=" + warmOk + " awakeOn=" + awakeOn + " awakeOff=" + awakeOff));
            Qt.quit();
        }
    }
}
QML
log="$(cd "$tmp" && QML_IMPORT_PATH="${XDG_DATA_HOME:-$HOME/.local/share}/yemi-shell/lib/qt-6/qml" XDG_STATE_HOME="$tmp/state" QT_QPA_PLATFORM=offscreen timeout 20 quickshell -p "$tmp/shell.qml" 2>&1 | sed -E 's/\x1b\[[0-9;]*m//g')"
bad="$(printf '%s\n' "$log" | grep -E 'is not a type|ReferenceError|TypeError|is not defined|Type .* unavailable|failed to load|Unable to assign' || true)"
if ! printf '%s\n' "$log" | grep -q 'RESULT QISVC ok'; then
    printf '%s\n' "$log" | grep -E 'RESULT QISVC|ERROR' | head -20
    printf '%s\n' "$bad" | head -10
    echo "DONE bad=1"; exit 1
fi
if [ -n "$bad" ]; then printf '%s\n' "$bad" | head -20; echo "DONE bad=1"; exit 1; fi
echo "DONE bad=0"
