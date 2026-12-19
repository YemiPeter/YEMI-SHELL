#!/usr/bin/env python3
"""YEMI-Shell's changes to the imported Quickintosh files (quickshell/qi).

Run after qi-import.py; safe to run again (each change checks whether it is
already there). Every change is marked "YEMI-Shell:" in the file.

    python3 qi/tools/qi-yemi.py
"""
import os, re, sys

QI = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
fails = []

def patch(rel, fn):
    p = os.path.join(QI, rel)
    if not os.path.exists(p):
        return
    s = open(p, encoding='utf-8').read()
    try:
        n = fn(s)
    except AssertionError as e:
        fails.append('%s: %s' % (rel, e)); return
    if n != s:
        open(p, 'w', encoding='utf-8').write(n); print('patched', rel)

def add_import(s, line):
    if line in s: return s
    m = list(re.finditer(r'^import .*$', s, re.M))
    assert m, 'no imports'
    return s[:m[-1].end()] + '\n' + line + s[m[-1].end():]

SINGLETONS = 'import "../../singletons" as QsSingletons'

def theme(s):
    s = add_import(s, SINGLETONS)
    if 'YEMI-Shell: off' not in s:
        s, n = re.subn(r'(\n\s*)(?:readonly )?property bool applyToCompositor:\s*(?:true|false)',
            r'\1// YEMI-Shell: off. Upstream this sends blur rules to Hyprland and sets the\1// GTK/icon themes; here the theme only supplies colours.\1readonly property bool applyToCompositor: false', s, count=1)
        assert n == 1, 'applyToCompositor not found'
    if 'QsSingletons.Dyn.primary' not in s:
        s, n = re.subn(r'(readonly property color accent:\s*ShellConfig\.options\.appearance\.accentOverride !== "" \? ShellConfig\.options\.appearance\.accentOverride : )root\.current\.accent',
            r'\1QsSingletons.Dyn.primary // YEMI-Shell: accent from the wallpaper colours (Dyn)', s, count=1)
        assert n == 1, 'accent line not found'
    return s

def shellconfig(s):
    s = add_import(s, SINGLETONS)
    if 'island-config.json' not in s:
        s, n = re.subn(r'command: \["mkdir", "-p", Quickshell\.env\("HOME"\) \+ "/\.config/quickintosh/core"\]',
            'command: ["mkdir", "-p", root.stateDir]', s, count=1)
        assert n == 1, 'mkdir not found'
        s, n = re.subn(r'readonly property string filePath: Quickshell\.env\("HOME"\) \+ "/\.config/quickintosh/shell-config\.json"',
            '// YEMI-Shell: kept with the shell\'s other state, not in ~/.config/quickintosh.\n'
            '    readonly property string stateDir: (Quickshell.env("XDG_STATE_HOME") || (Quickshell.env("HOME") + "/.local/state")) + "/quickshell"\n'
            '    readonly property string filePath: root.stateDir + "/island-config.json"', s, count=1)
        assert n == 1, 'filePath not found'
    if 'function seedWallpaper' not in s:
        s, n = re.subn(r'(\n    readonly property var pinnedApps:)',
            '\n    // YEMI-Shell: the wallpaper is set by the shell\'s own wallpaper system\n'
            '    // (skwd, singletons/WallpaperState); the glass reads it from here.\n'
            '    function seedWallpaper() {\n'
            '        const cur = QsSingletons.WallpaperState.current || ""\n'
            '        if (cur !== "" && configAdapter.wallpaper.path !== cur)\n'
            '            configAdapter.wallpaper.path = cur\n'
            '    }\n'
            '    property Connections wallpaperWatch: Connections {\n'
            '        target: QsSingletons.WallpaperState\n'
            '        function onCurrentChanged() { root.seedWallpaper() }\n'
            '    }\n'
            '    // first run (no settings file yet) and every later load\n'
            '    property Connections readyWatch: Connections {\n'
            '        target: root\n'
            '        function onReadyChanged() { if (root.ready) root.seedWallpaper() }\n'
            '    }\n\\1', s, count=1)
        assert n == 1, 'pinnedApps anchor not found'
        s, n = re.subn(r'(onLoaded: \{[^\n]*\n(?:[^\n]*\n)*?\s*root\.ready = true\n)', r'\1            root.seedWallpaper() // YEMI-Shell\n', s, count=1)
        assert n == 1, 'onLoaded ready not found'
    if 'YEMI-Shell: start-up order' not in s:
        s, n = re.subn(r'readonly property bool profileBusy: _getProfileProc\.running \|\| _setProfileProc\.running',
            '// YEMI-Shell: start-up order (read before the Processes exist)\n'
            '    readonly property bool profileBusy: (typeof _getProfileProc !== "undefined" && !!_getProfileProc && _getProfileProc.running) || (typeof _setProfileProc !== "undefined" && !!_setProfileProc && _setProfileProc.running)', s, count=1)
        assert n == 1, 'profileBusy not found'
    return s

def backdrop(s):
    if 'YEMI-Shell: desktop icons' in s: return s
    s, n = re.subn(r'\n(\s*)DesktopSnapshot \{\n\s*anchors\.fill: parent\n\s*shown: ([^\n]+)\n\s*widgetsShown: ([^\n]+)\n\s*\}',
        lambda m: ('\n{i}// YEMI-Shell: desktop icons and widgets behind the glass come with the\n'
                   '{i}// desktop-widgets phase (docs/QUICKINTOSH-IMPORT.md, phase 5); until then\n'
                   '{i}// this loads nothing and the glass shows the wallpaper (and windows).\n'
                   '{i}Loader {{\n{i}    anchors.fill: parent\n{i}    source: Qt.resolvedUrl("DesktopSnapshot.qml")\n{i}    active: false\n'
                   '{i}    onLoaded: {{ item.shown = Qt.binding(() => {a}); item.widgetsShown = Qt.binding(() => {b}) }}\n{i}}}').format(
                   i=m.group(1), a=m.group(2), b=m.group(3)), s, count=1)
    assert n == 1, 'DesktopSnapshot block not found'
    return s

SERVICES = 'import "../../services" as QsServices'

def mpris(s):
    # The active player follows YEMI-Shell's one player-pick rule (services/Players.qml),
    # which the media keys and the pill use too; a player the user picks still wins.
    s = add_import(s, SERVICES)
    if 'QsServices.Players' not in s:
        s, n = re.subn(r'readonly property var players: Mpris\.players\.values',
            '// YEMI-Shell: the shell\'s player list, without skwd\'s and playerctld\'s endpoints\n'
            '    readonly property var players: Mpris.players.values.filter(p => p && !QsServices.Players.ignored(p))', s, count=1)
        assert n == 1, 'players not found'
        s, n = re.subn(r'(if\(root\.preferredPlayer && root\.players\.includes\(root\.preferredPlayer\)\)return root\.preferredPlayer;)\s*'
                       r'for \(var i = 0; i < root\.players\.length; i\+\+\) \{\s*if \(root\.players\[i\]\.isPlaying\) return root\.players\[i\]\s*\}\s*'
                       r'return root\.players\.length > 0 \? root\.players\[0\] : null',
            r'\1\n        return QsServices.Players.active // YEMI-Shell: player-pick rule of services/Players.qml', s, count=1)
        assert n == 1, 'activePlayer rule not found'
    if 'YEMI-Shell: no YouTube lookup' not in s:
        # Upstream finds YouTube artwork for browser players by reading the
        # browser's history databases, then downloads the thumbnail. That is
        # private data: off here (opt-in later); the app icon is shown instead.
        s, n = re.subn(r'readonly property string youtubeKey: root\.browserPlayer',
            'readonly property string youtubeKey: "" /* YEMI-Shell: no YouTube lookup (reads browser history); opt-in later */ && root.browserPlayer', s, count=1)
        assert n == 1, 'youtubeKey not found'
    return s

def weather(s):
    # The place comes from YEMI-Shell's settings (Flags.islandWeatherPlace), not
    # rosa's preferences; empty means no weather, nothing is fetched.
    s = add_import(s, SINGLETONS)
    s = re.sub(r'^import qs\.qi\.rosa\.services as Rosa\n', '', s, flags=re.M)
    if 'Flags.islandWeatherPlace' not in s:
        s, n = re.subn(r'readonly property string configuredPlace:\s*Rosa\.Prefs\.weatherPlace\.trim\(\)',
            'readonly property string configuredPlace: String(QsSingletons.Flags.islandWeatherPlace || "").trim() // YEMI-Shell', s, count=1)
        assert n == 1, 'configuredPlace not found'
    assert 'Rosa.' not in s, 'rosa reference left'
    return s

patch('services/Theme.qml', theme)
patch('services/WeatherState.qml', weather)
patch('services/MprisState.qml', mpris)
patch('services/ShellConfig.qml', shellconfig)
patch('components/glass/LiquidGlassBackdrop.qml', backdrop)
if fails:
    print('FAILED:\n  ' + '\n  '.join(fails)); sys.exit(1)
