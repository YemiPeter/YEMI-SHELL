#!/usr/bin/env bash
# What stayed of the old launcher, and the desktop without the widgets panel (docs/NOT-DONE.md, attic/): the clipboard
# record starts one watcher for text and one for pictures (a stand-in wl-paste, throwaway home) and keeps what it gets; the
# desktop, the notification banners, the wallpaper layer and the settings of Desktop & Dock load without a missing name.
# The windows are real ones, on an invisible screen of its own (KWin's virtual one, private session and folders): nothing
# shows on the user's desktop. Without KWin the test is skipped.
#   bash quickshell/tests/qml/desktopparts.sh     exit 0 = pass
set -u
command -v kwin_wayland dbus-run-session >/dev/null || { echo "SKIP desktop parts (no kwin_wayland)"; exit 0; }
here="$(cd "$(dirname "$0")" && pwd)"; qs_root="$(cd "$here/../.." && pwd)"
tmp="$(mktemp -d)"; trap 'rm -rf "${tmp:?}"' EXIT
. "$(dirname "$0")/throwaway-home.inc"
mkdir -p "$tmp/bin" "$tmp/s"
for d in "$qs_root"/*/; do d="$(basename "$d")"; case "$d" in tests|attic) ;; *) ln -s "$qs_root/$d" "$tmp/s/$d" ;; esac; done
cat > "$tmp/bin/wl-paste" <<'SH'
#!/usr/bin/env bash
# wl-paste --type T --watch bash SCRIPT KIND
echo "$2" >> "$HOME/watchers"
printf 'copied as %s' "$2" | "${@:4}"
sleep 20
SH
chmod +x "$tmp/bin/wl-paste"
{ grep -E '^import qs\.qi\..* as QiModule' "$qs_root/shell.qml"; cat <<'QML'
import QtQuick
import Quickshell
import "qi/yemi/desktop" as D
import qs.qi.services
import qs.qi.ui.desktop
import qs.qi.ui.topbar.statusarea.notifcenter
ShellRoot {
    D.ClipboardRecord {}
    D.WallpaperLayer {}
    DesktopLayer {}
    NotifPopup { notifServer: null }
    Loader { Component.onCompleted: setSource("qi/ui/settings/pages/DockPage.qml"); onStatusChanged: if (status === Loader.Error) console.log("RESULT FAIL dock page") }
    Timer { interval: 3500; running: true; onTriggered: {
        var labels = []; (function walk(l) { l.forEach(e => { labels.push(e.label || "-"); if (e.children) walk(e.children) }) })(DesktopFiles.desktopMenu());
        console.log("RESULT MENU " + labels.join("|")); console.log("RESULT DONE"); Qt.quit() } }
}
QML
} > "$tmp/s/shell.qml"
mkdir -m 700 "$tmp/run"
cat > "$tmp/go.sh" <<SH
cd "$tmp/s" && QT_QPA_PLATFORM=wayland timeout 45 quickshell -p "$tmp/s/shell.qml" > "$tmp/log" 2>&1
SH
env -u WAYLAND_DISPLAY -u DISPLAY -u HYPRLAND_INSTANCE_SIGNATURE -u NIRI_SOCKET PATH="$tmp/bin:$PATH" XDG_RUNTIME_DIR="$tmp/run" \
    timeout 60 setpriv --no-new-privs dbus-run-session -- kwin_wayland --virtual --width 1280 --height 800 --no-lockscreen --no-global-shortcuts \
    --exit-with-session "bash $tmp/go.sh" > "$tmp/kwin" 2>&1
log="$(sed -E 's/\x1b\[[0-9;]*m//g' "$tmp/log" 2>/dev/null)"
fail=0; no() { echo "FAIL $1"; fail=1; }
grep -q "RESULT DONE" <<<"$log" || no "did not run"
grep -q "RESULT FAIL" <<<"$log" && no "a page did not load"
grep -E "ReferenceError|TypeError|is not a type|unavailable|non-existent property|Cannot assign|Unable to assign" <<<"$log" && no "a name is missing"
[ "$(sort "$HOME/watchers" 2>/dev/null | tr '\n' ' ')" = "image/png text " ] || no "watchers: $(cat "$HOME/watchers" 2>/dev/null)"
got="$(cat "$HOME"/.cache/quickshell/spotlight_clip/* 2>/dev/null | sort)"; case "$got" in *"copied as"*"copied as"*) ;; *) no "kept: $got" ;; esac
menu="$(grep "RESULT MENU" <<<"$log")"
grep -q "Sort By" <<<"$menu" || no "the desktop's menu: $menu"
grep -qi "widget" <<<"$menu" && no "widgets are still in the desktop's menu: $menu"
[ "$fail" = 0 ] && echo "PASS desktop parts" || { tail -15 <<<"$log"; tail -8 "$tmp/kwin"; exit 1; }
