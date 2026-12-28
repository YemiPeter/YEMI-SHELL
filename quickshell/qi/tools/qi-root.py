#!/usr/bin/env python3
"""Builds qi/yemi/YemiShellRoot.qml from Quickintosh's assembled shell.qml (the Mac desktop style).

    python3 quickshell/qi/tools/qi-root.py <assembled tree>

Their root, as it is, with only these changes (each marked "YEMI-Shell:" in the output):
  - ShellRoot becomes a Scope loaded by quickshell/shell.qml when Flags.barStyle is "mac";
    imports point at qs.qi.*;
  - no NotificationServer: the shell's one server (pill Singletons/Notifs) feeds their notification
    service through yemi/NotchBridge (two servers cannot own the D-Bus name);
  - locking runs the owner's lock (hypr/scripts/lock.sh, qylock) instead of their session lock,
    and the shell never locks at start-up;
  - off: SettingsRuntime (applies Hyprland input settings and its own auto-lock), WallpaperTheming
    (pushes colours into Hyprland and GTK; the shell's theme pipeline does that), the audio-share
    router (reroutes the microphone), the boot-screen notifier;
  - rosa's island follows Flags.islandKind, like the island style.
"""
import os, re, sys
from rename import rename

asm = sys.argv[1]
src = rename(open(os.path.join(asm, "shell.qml"), encoding="utf-8").read())
out = os.path.join(os.path.dirname(os.path.dirname(os.path.abspath(__file__))), "yemi", "YemiShellRoot.qml")
fails = []

def sub(pattern, repl, s, count=1, flags=0, what=""):
    n_s, n = re.subn(pattern, repl, s, count=count, flags=flags)
    if n == 0:
        fails.append(what or pattern)
    return n_s

s = src
# imports
s = sub(r'^import "island-shelf"$', 'import "../island-shelf"', s, flags=re.M, what="island-shelf import")
s = sub(r'^import qs\.theming\n', '', s, flags=re.M, what="theming import")
s = re.sub(r'^import qs\.(?!qi\b)', 'import qs.qi.', s, flags=re.M)
s = s.replace('import QtQuick\n', 'import QtQuick\nimport ".."\nimport "../../singletons" as QsSingletons\nimport "../../modules/island" as FirstIsland\n', 1)
s = s.replace('Quickshell.shellPath("', 'Quickshell.shellPath("qi/')
s = s.replace('Quickshell.shellDir + "/BootScreen.qml"', '(Quickshell.shellDir + "/qi") + "/BootScreen.qml"')
# root
s = sub(r'^ShellRoot \{\n    id: appRoot\n', '''// From Quickintosh (GPL-3.0-or-later), shell.qml @ assembled, built by qi/tools/qi-root.py; see qi/NOTICE.
// The Mac desktop style (Flags.barStyle "mac"): their whole desktop, as they ship it.
Scope {
    id: appRoot
    // YEMI-Shell: the shell's notification server feeds theirs (no second server); the notch
    // bridge also hands each notification to the notch.
    NotchBridge { keys: false }
    // YEMI-Shell: the first island (modules/island, with the media card) when rosa is not chosen,
    // sitting in their menu bar.
    LazyLoader {
        active: QsSingletons.Flags.islandKindUsed !== "rosa"
        FirstIsland.FirstIsland { inMenuBar: true; ownLive: true }
    }
    // YEMI-Shell: island keys and `qs ipc call island open|close ...` drive rosa's island here too
    // (yemi/RosaBridge: Home, Stats, Calendar, Music...), as they do in the island bar style.
    LazyLoader {
        active: QsSingletons.Flags.islandKindUsed === "rosa"
        RosaBridge { integration: rosaIsland }
    }
''', s, flags=re.M, what="ShellRoot")
# audio-share router off
s = sub(r'    Timer \{ id: retryAudio;[^\n]*\n    Process \{\n        id: shareRouter\n(?:.*\n)*?    \}\n',
        '    // YEMI-Shell: no audio-share router (intelligence/share_audio.py reroutes the microphone)\n', s, what="shareRouter")
# SettingsRuntime and WallpaperTheming off
s = sub(r'    SettingsRuntime\{[^\n]*\}\n', '    // YEMI-Shell: no SettingsRuntime (applies Hyprland input settings and its own auto-lock)\n', s, what="SettingsRuntime")
s = sub(r'    WallpaperTheming \{[^\n]*\}\n', '    // YEMI-Shell: no WallpaperTheming (the shell\'s theme pipeline sets Hyprland and GTK colours)\n', s, what="WallpaperTheming")
# rosa follows Flags.islandKind
s = sub(r'&& ShellConfig\.options\.topbar\.islandProvider === "rosa"', '&& QsSingletons.Flags.islandKindUsed === "rosa" /* YEMI-Shell: Flags.islandKind */', s, what="rosa provider")
s = s.replace('            TopBar {\n                id: _topBarItem\n',
              '            // YEMI-Shell: their notch is not used (Flags.islandKind: the first island or rosa)\n'
              '            Binding { target: ShellConfig.options.topbar; property: "islandProvider"; value: "rosa" }\n'
              '            TopBar {\n                id: _topBarItem\n', 1)
# no notification server
s = sub(r'                notifServer:      _globalNotifServer\n', '                notifServer:      null // YEMI-Shell: NotchBridge feeds the notch\n', s, what="TopBar notifServer")
s = sub(r'        notifServer: _globalNotifServer\n        onClosing', '        notifServer: null // YEMI-Shell\n        onClosing', s, what="NotifCenter notifServer")
s = sub(r'    NotifPopup \{\n        notifServer: _globalNotifServer\n    \}', '    NotifPopup {\n        notifServer: null // YEMI-Shell: reads NotifService\n    }', s, what="NotifPopup notifServer")
s = sub(r'    NotificationServer \{\n(?:.*\n)*?    \}\n', '    // YEMI-Shell: no NotificationServer here (the shell owns the one server)\n', s, what="NotificationServer")
# lock: the owner's lock, never at start-up
s = sub(r'    LockScreen \{\n        id: lockScreen\n    \}\n', '''    // YEMI-Shell: locking runs the owner's lock (hypr/scripts/lock.sh, qylock), not their session lock
    QtObject {
        id: lockScreen
        readonly property bool locked: false
        function lock() { Quickshell.execDetached(["sh", "-c", "exec \\"$HOME/.config/hypr/scripts/lock.sh\\""]) }
    }
''', s, what="LockScreen")
s = sub(r'        if \(ShellConfig\.options\.lockscreen\.lockAtStartup\) startupLockCheck\.running = true\n        else interfaceShown = true',
        '        interfaceShown = true // YEMI-Shell: never lock at start-up', s, what="lockAtStartup")
if fails:
    print("FAILED:", *fails, sep="\n  "); sys.exit(1)
open(out, "w", encoding="utf-8").write(s)
print("wrote", os.path.relpath(out))
