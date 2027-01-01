#!/usr/bin/env python3
"""YEMI-Shell's changes to the imported YEMI SHELL files (quickshell/qi).

Run after qi-import.py; safe to run again (each change checks whether it is
already there). Every change is marked "YEMI-Shell:" in the file.

    python3 qi/tools/qi-yemi.py
"""
import os, re, sys

QI = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
fails = []

# First of all the names: everything below looks for YEMI SHELL's names, also in a fresh import.
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
sys.dont_write_bytecode = True
import rename
rename.run(QI)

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
        s, n = re.subn(r'command: \["mkdir", "-p", Quickshell\.env\("HOME"\) \+ "/\.config/yemi-shell/core"\]',
            'command: ["mkdir", "-p", root.stateDir]', s, count=1)
        assert n == 1, 'mkdir not found'
        s, n = re.subn(r'readonly property string filePath: Quickshell\.env\("HOME"\) \+ "/\.config/yemi-shell/shell-config\.json"',
            '// YEMI-Shell: kept with the shell\'s other state, not in ~/.config/yemi-shell.\n'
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
    if 'YEMI-Shell: notch first' not in s:
        # YEMI SHELL defaults to rosa's island; YEMI-Shell starts with their own
        # notch (owner, 2026-12-19; rosa's island is a later step).
        s, n = re.subn(r'property string islandProvider: "rosa"',
            'property string islandProvider: "native" // YEMI-Shell: notch first', s, count=1)
        assert n == 1, 'islandProvider not found'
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

def dashboard(s):
    # The owner's media card (built in YEMI-Shell, kept by the owner) takes the
    # media slot of their dashboard, at its own size (404 x 212).
    if 'YEMI-Shell: media card' not in s:
        s, n = re.subn(r'\n(\s*)MediaModule \{\}',
            lambda m: ('\n{i}// YEMI-Shell: media card (modules/island/components/tabs/MediaTab.qml)\n'
                       '{i}Loader {{ objectName: "yemiMediaCard"; Layout.preferredWidth: 404; Layout.preferredHeight: 212; Layout.alignment: Qt.AlignVCenter; '
                       'source: Qt.resolvedUrl("../../../../../modules/island/components/tabs/MediaTab.qml") }}').format(i=m.group(1)), s, count=1)
        assert n == 1, 'MediaModule not found'
    return s

def tabbar(s):
    # A third tab, Settings, until their Settings app comes (phase 4): the bar
    # style switch (the way back to the pill), glass, lyrics and dock toggles.
    if 'YEMI-Shell: settings tab' not in s:
        s, n = re.subn(r'(\{ label: I18n\.tr\("Performance"\), icon: "bar-chart2\.svg" \})',
            r'\1,\n        { label: "Settings", icon: "settings.svg" } // YEMI-Shell: settings tab', s, count=1)
        assert n == 1, 'tabs not found'
    return s

def notchdash(s):
    if 'YEMI-Shell: settings tab' not in s:
        s, n = re.subn(r'pages: \[dashboardComp, performanceComp\]', 'pages: [dashboardComp, performanceComp, yemiSettingsComp]', s, count=1)
        assert n == 1, 'pages not found'
        s, n = re.subn(r'(\n    Component \{ id: performanceComp; PerformancePage \{\} \})',
            r'\1\n    // YEMI-Shell: settings tab (the island settings page, modules/island/components/tabs/SettingsTab.qml)\n'
            r'    Component { id: yemiSettingsComp; Loader { objectName: "yemiSettingsTab"; source: Qt.resolvedUrl("../../../../modules/island/components/tabs/SettingsTab.qml") } }', s, count=1)
        assert n == 1, 'performanceComp not found'
    return s

GAMEPAD = '(Quickshell.shellDir + "/qi") + "/assets/icons/yemi/gamepad.svg"'

def notchpill(s):
    # The MacTahoe icon theme is not shipped (or installed here): game mode's
    # glyph is a Lucide gamepad bundled in qi/assets/icons/yemi.
    if 'YEMI-Shell: gamepad' not in s:
        s, n = re.subn(r'case "gamemode":\s*return root\.themeDir \+ "actions/symbolic/gamepad-symbolic\.svg"',
            'case "gamemode":       return "yemi/gamepad.svg" // YEMI-Shell: gamepad', s, count=1)
        assert n == 1, 'gamemode icon not found'
        s, n = re.subn(r'source: root\.themedGlyph \? "file://" \+ root\._icon\(root\.kind\) : ""',
            'source: root.themedGlyph ? "file://" + (Quickshell.shellDir + "/qi") + "/assets/icons/" + root._icon(root.kind) : ""', s, count=1)
        assert n == 1, 'themed glyph source not found'
    return s

def badges(s):
    if 'YEMI-Shell: gamepad' not in s:
        s, n = re.subn(r'icon: Quickshell\.env\("HOME"\) \+ "/\.icons/MacTahoe/actions/symbolic/gamepad-symbolic\.svg"',
            'icon: ' + GAMEPAD + ' // YEMI-Shell: gamepad', s, count=1)
        assert n == 1, 'badge gamepad not found'
    return s

def iconresolver(s):
    if 'YEMI-Shell: no MacTahoe' not in s:
        s, n = re.subn(r'return root\.byName\(mimeIcon\) \|\| "file://" \+ \(Quickshell\.shellDir \+ "/qi"\) \+ "/assets/icons_desktop/MacTahoe/mimes/scalable/" \+ [^\n]+',
            'return root.byName(mimeIcon) || "" // YEMI-Shell: no MacTahoe icon tree bundled', s, count=1)
        assert n == 1, 'mime fallback not found'
    return s

patch('services/Theme.qml', theme)
patch('ui/topbar/notch/NotchPill.qml', notchpill)
patch('ui/topbar/notch/dashboard/AmbientBadges.qml', badges)
patch('services/IconResolver.qml', iconresolver)
patch('ui/topbar/notch/dashboard/NotchTabBar.qml', tabbar)
patch('ui/topbar/notch/NotchDashboard.qml', notchdash)
patch('ui/topbar/notch/dashboard/DashboardPage.qml', dashboard)
patch('services/WeatherState.qml', weather)
patch('services/MprisState.qml', mpris)
patch('services/ShellConfig.qml', shellconfig)
patch('components/glass/LiquidGlassBackdrop.qml', backdrop)
# --- Phase 4: their Settings app (separate window, quickshell/qi-settings.qml) ---

# Pages shown in YEMI-Shell (owner's choice, 2026-12-20: "shell pages first"), narrowed to pages
# that drive something already running. Others wait for their phase: Desktop & Dock (7), Control
# Center (6), Widgets (5), Dynamic Island (rosa), Lock Screen (qylock is kept), Wallpaper (our picker
# stays), Battery (power profiles, to review). System pages (Hyprland options and rules, keybinds,
# autostart, Flatpak, printers, updates, users, cloud drives) stay hidden until reviewed one by one.
SETTINGS_PAGES = ['appearance', 'notifications', 'sound', 'sound-advanced', 'focus',
                  'wifi', 'bluetooth', 'weather', 'about',
                  'island']  # Dynamic Island (rosa's island), since rosa came in

def settingswindow(s):
    if 'YEMI-Shell: quit when closed' not in s:
        s, n = re.subn(r"onTriggered:Quickshell\.execDetached\(\['rice-shell','settings-closed'\]\)",
            "onTriggered:Qt.quit() /* YEMI-Shell: quit when closed (no rice-shell session to tell) */", s, count=1)
        assert n == 1, 'closed timer not found'
    if 'YEMI-Shell: Theme never applies' not in s:
        s, n = re.subn(r'Theme\.applyToCompositor=false;', '/* YEMI-Shell: Theme never applies to the compositor here (read-only false) */', s, count=1)
        assert n == 1, 'applyToCompositor assignment not found'
    if 'YEMI-Shell: About uses the content page' not in s:
        s, n = re.subn(r"window\.route==='about' \? \(Quickshell\.shellDir \+ \"/qi\"\)\+'/settingsapp/AboutPage\.qml':",
            "/* YEMI-Shell: About uses the content page (theirs is their installer's) */ ", s, count=1)
        assert n == 1, 'about route not found'
    return s

def settingscatalog(s):
    s = add_import(s, 'import "../../singletons" as QsSingletons')
    if 'YEMI-Shell: pages' not in s:
        s, n = re.subn(r'readonly property var pages:rawPages\.map\(',
            '// YEMI-Shell: pages shown. Mac style (Flags.barStyle): all of theirs, like upstream when\n'
            ' // YEMI SHELL is the active desktop. Pill and island styles: SETTINGS_PAGES (qi/tools/qi-yemi.py).\n'
            ' readonly property bool allPages:QsSingletons.Flags.barStyle==="mac"\n'
            ' readonly property var yemiPages:' + repr(SETTINGS_PAGES).replace(' ', '') + '\n'
            ' readonly property var pages:rawPages.filter(page=>allPages || yemiPages.includes(page.id)).map(', s, count=1)
        assert n == 1, 'pages map not found'
        s, n = re.subn(r"icon:desktop \? '\.\./settings-png/energy\.png':page\.icon",
            "icon:desktop || yemiPages.includes(page.id) ? '../yemi/settings/'+(desktop ? 'energy':page.id)+'.svg':page.icon", s, count=1)
        assert n == 1, 'page icon not found'
        s, n = re.subn(r"return Object\.assign\(\{\},page,\{title:", "return Object.assign({},page,{parent:!allPages && page.id==='weather' ? undefined:page.parent,legacy:!allPages && page.id==='appearance' ? undefined:page.legacy,title:", s, count=1)
        assert n == 1, 'page copy not found'
        s, n = re.subn(r"\|\| pages\.find\(item=>item\.legacy===id\)\?\.id \|\| 'general'\}", "|| pages.find(item=>item.legacy===id)?.id || pages[0]?.id || 'appearance'}", s, count=1)
        assert n == 1, 'resolve fallback not found'
    return s

def settingscontent(s):
    if 'YEMI-Shell: hidden pages' not in s:
        s, n = re.subn(r"function nav\(id\)\{const page=SettingsCatalog\.rawPages\.find\(p=>p\.id===id\);",
            "function nav(id){const page=SettingsCatalog.page(id);if(!page)return null /* YEMI-Shell: hidden pages */;", s, count=1)
        assert n == 1, 'nav() not found'
        s, n = re.subn(r"function card\(title,rows,footer\)\{return \{id:title \|\| pageId,title:title,rows:rows \|\| \[\]",
            "function card(title,rows,footer){return {id:title || pageId,title:title,rows:(rows || []).filter(Boolean)", s, count=1)
        assert n == 1, 'card() not found'
        s, n = re.subn(r'readonly property var sections:build\(\)', 'readonly property var sections:build().filter(section=>section.rows.length)', s, count=1)
        assert n == 1, 'sections not found'
    if 'YEMI-Shell: reload' not in s:
        s, n = re.subn(r"Quickshell\.execDetached\(\['systemd-run',[^\n]*?rice-shell restart'\]\);return",
            "Quickshell.execDetached(['bash',Quickshell.shellDir+'/scripts/reload-shell.sh']);return /* YEMI-Shell: reload */", s, count=1)
        assert n == 1, 'shell scale reload not found'
    if 'YEMI-Shell: About' not in s:
        s, n = re.subn(r"result\.push\(card\('YEMI SHELL',\[\n    info\('Desktop','YEMI SHELL'\),\n    button\('Configuration folder','Open…','folder',\{target:Quickshell\.env\('HOME'\)\+'/\.config/yemi-shell'\}\)",
            "result.push(card('YEMI SHELL',[ // YEMI-Shell: About\n    info('Desktop','YEMI SHELL'),\n    button('Configuration folder','Open…','folder',{target:Quickshell.shellDir})", s, count=1)
        assert n == 1, 'About card not found'
    if 'yemi/settings/general.svg' not in s:
        s, n = re.subn(r"/assets/icons/settings-png/general\.png", "/assets/icons/yemi/settings/general.svg", s, count=1)
        assert n == 1, 'general tile not found'
    if 'YEMI-Shell: no audio sharing' not in s:
        s, n = re.subn(r"\n *AudioShare\{visible:root\.pageId==='audio-share';[^\n]*\}", "\n  // YEMI-Shell: no audio sharing page (it routes the microphone; hidden for now)", s, count=1)
        assert n == 1, 'AudioShare not found'
    return s

def settingslauncher(s):
    if 'YEMI-Shell: qi-settings.qml' not in s:
        s, n = re.subn(r'\(Quickshell\.shellDir \+ "/qi"\) \+ "/settings\.qml"', 'Quickshell.shellDir + "/qi-settings.qml" /* YEMI-Shell: qi-settings.qml */', s)
        assert n == 2, 'settings.qml paths not found'
    return s

SETTINGS_QUERIES = ['system', 'apps', 'audio', 'audio-advanced']
SETTINGS_ACTIONS = ['audio-route', 'audio-option', 'audio-volume', 'audio-mute', 'audio-default']

def settingsbackend(s):
    if 'YEMI-Shell: allowed' not in s:
        s, n = re.subn(r"\nOUTPUT = threading\.Lock\(\)\n",
            "\nOUTPUT = threading.Lock()\n"
            "# YEMI-Shell: allowed requests. In the Mac desktop style everything, like upstream when\n"
            "# YEMI SHELL is the active desktop. In the pill and island styles only what their pages need;\n"
            "# the rest (Hyprland options and rules, keybinds, autostart, Flatpak, printers, updates, cloud)\n"
            "# is refused.\n"
            "YEMI_QUERIES = " + repr(set(SETTINGS_QUERIES)) + "\n"
            "YEMI_ACTIONS = " + repr(set(SETTINGS_ACTIONS)) + "\n"
            "def yemi_full():\n"
            "    path = Path(os.environ.get('XDG_STATE_HOME', HOME / '.local/state')) / 'quickshell/flags.json'\n"
            "    try:\n"
            "        return json.loads(path.read_text()).get('barStyle') == 'mac'\n"
            "    except (OSError, ValueError, AttributeError):\n"
            "        return False\n", s, count=1)
        assert n == 1, 'OUTPUT lock not found'
        s, n = re.subn(r"(def query\(page, args=None\):\n)",
            r"\1    if page not in YEMI_QUERIES and not yemi_full():\n        raise ValueError('This page is available in the Mac desktop style.')\n", s, count=1)
        assert n == 1, 'query() not found'
        s, n = re.subn(r"    active = read\(Path\(os\.environ\.get\('RICE_SHELL_STATE_DIR'.*?\n    if name != 'runtime-restore' and active != 'yemi-shell':\n        raise RuntimeError\([^\n]*\)\n",
            "    if name not in YEMI_ACTIONS and not yemi_full():\n        raise RuntimeError('Switch to the Mac desktop style to change this setting.')\n", s, count=1, flags=re.S)
        assert n == 1, 'action gate not found'
    return s

def audioapps(s):
    if 'YEMI-Shell: no YEMI SHELL logo' not in s:
        s, n = re.subn(r'readonly property string shellIcon: Quickshell\.shellPath\("qi/assets/branding/yemi-shell\.png"\)',
            'readonly property string shellIcon: "" // YEMI-Shell: no YEMI SHELL logo bundled', s, count=1)
        assert n == 1, 'shellIcon not found'
    return s

def connectionicon(s):
    if 'YEMI-Shell: Lucide' not in s:
        s, n = re.subn(r'"/assets/icons/" \+ \(icon\.startsWith\("wifi/"\) \?\s*icon\.replace\("\.svg", "\.png"\) : "connections/" \+ icon\.split\("/"\)\.pop\(\)\.replace\("\.svg", "\.png"\)\)',
            '"/assets/icons/yemi/" + (icon.startsWith("wifi/") ? icon : "connections/" + icon.split("/").pop()).replace(/\\.(png|svg)$/, "") + ".svg" /* YEMI-Shell: Lucide glyphs, not SF Symbols renders */', s, count=1)
        assert n == 1, 'connection icon source not found'
    return s

def historychevron(s):
    if 'yemi/history-chevron.svg' not in s:
        s, n = re.subn(r"/assets/icons/settings-png/history-chevron\.png", "/assets/icons/yemi/history-chevron.svg", s)
        assert n >= 1, 'history chevron not found'
    return s

def settingsrow(s):
    if 'YEMI-Shell: row tiles' not in s:
        s, n = re.subn(r"source:\(Quickshell\.shellDir \+ \"/qi\"\)\+'/assets/icons/settings-png/'\+\(root\.iconIndex===0 \? \(Theme\.isLight \? 'light-stageWidget\.png':'stageWidget\.png'\):root\.iconIndex===1 \? 'widgets\.png':root\.iconIndex===2 \? 'auto-lock\.png':'backups\.png'\)",
            "source:/* YEMI-Shell: row tiles are ours */ root.iconIndex===1 || root.iconIndex===2 ? (Quickshell.shellDir + \"/qi\")+'/assets/icons/yemi/settings/'+(root.iconIndex===1 ? 'widgets':'auto-lock')+'.svg' : ''", s, count=1)
        assert n == 1, 'row icon source not found'
    return s

def tahoecombo(s):
    if 'yemi/expand-more.svg' not in s:
        s, n = re.subn(r'source:"\.\./assets/control-gallery/expand_more\.png"', 'source:"../assets/icons/yemi/expand-more.svg"', s, count=1)
        assert n == 1, 'combo arrow not found'
    return s

def soundaction(s):
    if 'yemi/review/' not in s:
        s, n = re.subn(r'Qt\.resolvedUrl\("\.\./island-shelf/icons/review/" \+ glyph \+ "\.png"\)',
            'Qt.resolvedUrl("../assets/icons/yemi/review/" + glyph + ".svg") // YEMI-Shell: Lucide glyphs', s, count=1)
        assert n == 1, 'sound action icon not found'
    return s

patch('services/AudioApps.qml', audioapps)
patch('settingsapp/SoundAction.qml', soundaction)
patch('settingsapp/SettingsRow.qml', settingsrow)
patch('components/TahoeCombo.qml', tahoecombo)
patch('components/ConnectionIcon.qml', connectionicon)
patch('settingsapp/SettingsNavigation.qml', historychevron)
patch('settingsapp/SettingsRow.qml', historychevron)
patch('settingsapp/SettingsWindow.qml', settingswindow)
patch('services/SettingsCatalog.qml', settingscatalog)
patch('settingsapp/SettingsContent.qml', settingscontent)
patch('services/SettingsLauncher.qml', settingslauncher)
patch('settingsapp/backend.py', settingsbackend)
# --- Rosa's island (owner's choice 2026-12-20: switch Notch / Rosa, islandd built, no Jarvis) ---

def rosadashboard(s):
    if 'YEMI-Shell: Inter' not in s:
        s, n = re.subn(r'    FontLoader \{ id: sfText; source: [^\n]*\n    FontLoader \{ source: [^\n]*\n    FontLoader \{ id: sfDisplay; source: [^\n]*\n    FontLoader \{ source: [^\n]*\n',
            '    // YEMI-Shell: Inter, the open lookalike of Apple\'s SF fonts (not bundled)\n'
            '    QtObject { id: sfText; readonly property string name: "Inter" }\n'
            '    QtObject { id: sfDisplay; readonly property string name: "Inter Display" }\n', s, count=1)
        assert n == 1, 'SF FontLoaders not found'
    if 'YEMI-Shell: no ui.widgets' not in s:
        s, n = re.subn(r'^import qs\.qi\.ui\.widgets\n', '// YEMI-Shell: no ui.widgets import (nothing used from it; phase 5 brings widgets)\n', s, count=1, flags=re.M)
        assert n == 1, 'ui.widgets import not found'
    return s

ISLANDD = '(Quickshell.env("XDG_DATA_HOME") || Quickshell.env("HOME") + "/.local/share") + "/yemi-shell/bin/islandd"'

def islanddpath(s):
    if 'YEMI-Shell: islandd' not in s:
        s, n = re.subn(r'"/[^"]*/\.missing/rosaIslandd/bin/islandd"', ISLANDD + ' /* YEMI-Shell: islandd, built by qi/tools/build-islandd.sh */', s)
        assert n >= 1, 'islandd path not found'
    return s

patch('rosa/overlays/IslandDashboard.qml', rosadashboard)
def shelfstate(s):
    if 'YEMI-Shell: no ring shortcut' not in s:
        s, n = re.subn(r"if\(event\.name==='configreloaded'\)\{Quickshell\.execDetached\(\[root\.pythonExecutable,Quickshell\.shellPath\('qi/island-shelf/ensure_ring_shortcut\.py'\)\]\);return\}",
            "if(event.name==='configreloaded')return; /* YEMI-Shell: no ring shortcut; it added a Hyprland keybind on its own */", s, count=1)
        assert n == 1, 'ring shortcut call not found'
    return s

def rosapage(s):
    s = add_import(s, 'import "../../../../singletons" as QsSingletons')
    if 'YEMI-Shell: island kind' not in s:
        s, n = re.subn(r'(    property bool weatherLocationRevealed:false\n)',
            r'''\1    // YEMI-Shell: island kind. Which island the island style shows (Flags.islandKind).
    ContentSection {
        title: I18n.tr("Island")
        RowLayout {
            Layout.fillWidth: true
            Text { Layout.fillWidth: true; text: I18n.tr("Island"); color: Theme.textPrimary; font.pixelSize: 13 }
            TahoeCombo {
                objectName: "yemiIslandKind"
                model: ["Island", "Rosa"]
                currentIndex: QsSingletons.Flags.islandKind === "rosa" ? 1 : 0
                onActivated: index => QsSingletons.Flags.islandKind = index === 1 ? "rosa" : "island"
            }
        }
        RowLayout {
            Layout.fillWidth: true
            Text { Layout.fillWidth: true; text: I18n.tr("Desktop style"); color: Theme.textPrimary; font.pixelSize: 13 }
            TahoeCombo {
                objectName: "yemiBarStyle"
                model: ["Pill", "Island", "Mac"]   // owner, 2026-12-26: the Mac style is rebranded Mac (the setting stays "yemi-shell")
                currentIndex: Math.max(0, ["pill", "island", "mac"].indexOf(QsSingletons.Flags.barStyle))
                onActivated: index => QsSingletons.Flags.barStyle = ["pill", "island", "mac"][index]
            }
        }
    }
''', s, count=1)
        assert n == 1, 'RosaPage anchor not found'
    return s

def glassprewarm(s):
    if 'YEMI-Shell: no ControlCatalog' not in s:
        s, n = re.subn(r' Connections\{target:ControlCatalog;function onItemsChanged\(\)\{root\.invalidate\(\)\}\}\n',
            ' // YEMI-Shell: no ControlCatalog yet (their control centre comes in phase 6)\n', s, count=1)
        assert n == 1, 'ControlCatalog connection not found'
    return s

patch('services/ShelfState.qml', shelfstate)
def rosaislandipc(s):
    if 'YEMI-Shell: rosaIsland' not in s:
        s, n = re.subn(r'(    IpcHandler \{\n        target: )"island"', r'\1"rosaIsland" // YEMI-Shell: rosaIsland ("island" is the shell IslandState target)', s, count=1)
        assert n == 1, 'rosa island IPC target not found'
    return s

patch('components/glass/GlassPrewarm.qml', glassprewarm)
def shelfdashboardstate(s):
    if 'yemiDashboardOpen' not in s:
        s, n = re.subn(r'( signal closeRequested\(\)\n)', r' // YEMI-Shell: whether the rosa dashboard is open (set by IslandWindow; read by yemi/RosaBridge)\n property bool yemiDashboardOpen:false\n\1', s, count=1)
        assert n == 1, 'ShelfState closeRequested not found'
    return s

def islandwindowdashboard(s):
    if 'yemiDashboardOpen' not in s:
        s, n = re.subn(r'(    property bool dashboardRequested: false\n)',
            r'\1    // YEMI-Shell: tell the shelf whether the dashboard is open (yemi/RosaBridge toggles it)\n'
            r'    Connections { target: win; function onDashboardRequestedChanged() { if (win.lead) NativeSettings.ShelfState.yemiDashboardOpen = win.dashboardRequested } }\n', s, count=1)
        assert n == 1, 'dashboardRequested not found'
    return s

def islandwindowclose(s):
    # Upstream the open dashboard only closed by tapping the island again or right-clicking its body:
    # taps outside went to the app below and its pointer-left check is switched off, so it stayed open.
    if 'YEMI-Shell: tap outside closes' not in s:
        s, n = re.subn(r'(    LazyLoader \{\n)(        active: IslandConfig\.s\("dashboardEnabled"\) && !IslandBus\.locked\n        IslandDashboard \{\n)',
            r'\1        id: yemiDashboardLoader\n\2', s, count=1)
        assert n == 1, 'dashboard LazyLoader not found'
        s, n = re.subn(r'(    mask: Region \{ item: stage \}\n)',
            r'    // YEMI-Shell: tap outside closes the open dashboard. The grab holds the island and the dashboard,\n'
            r'    // so taps on either keep working; a tap anywhere else clears it. Starts once the dashboard is on screen.\n'
            r'    HyprlandFocusGrab {\n'
            r'        active: win.dashboardRequested && win.dashboardCover && !!yemiDashboardLoader.item\n'
            r'        windows: [win, yemiDashboardLoader.item].filter(w => !!w)\n'
            r'        onCleared: win.dashboardRequested = false\n'
            r'    }\n\n\1', s, count=1)
        assert n == 1, 'IslandWindow mask not found'
    return s

def dashboardesc(s):
    # Esc is the backup close: the open dashboard takes the keyboard (Exclusive) so Esc always reaches it.
    if 'YEMI-Shell: Esc closes' not in s:
        s, n = re.subn(r'    WlrLayershell\.keyboardFocus: WlrKeyboardFocus\.OnDemand\n',
            r'    // YEMI-Shell: Esc closes the open dashboard (backup for a tap outside); it takes the keyboard while open\n'
            r'    WlrLayershell.keyboardFocus: panel.expanded ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.OnDemand\n'
            r'    Shortcut { sequences: ["Escape"]; enabled: panel.expanded; context: Qt.WindowShortcut; onActivated: panel.dismissed() }\n', s, count=1)
        assert n == 1, 'dashboard keyboardFocus not found'
    return s

patch('rosa/overlays/Island.qml', rosaislandipc)
def trashconfirm(s):
    if 'yemi/trash-full.svg' not in s:
        s, n = re.subn(r"'/assets/icons_desktop/MacTahoe-light/places/scalable/user-trash-full\.svg'", "'/assets/icons/yemi/trash-full.svg' /* YEMI-Shell: no MacTahoe icons */", s, count=1)
        assert n == 1, 'trash icon not found'
    return s

def placeicons(s):
    if 'YEMI-Shell: places' not in s:
        s, n = re.subn(r"'/assets/icons_desktop/MacTahoe-(?:light|dark)/places/scalable/'", "'/assets/icons/yemi/places/' /* YEMI-Shell: places, not MacTahoe */", s, count=1)
        assert n == 1, 'MacTahoe places path not found'
    return s

patch('tahoedock/TrashConfirm.qml', trashconfirm)
patch('tahoedock/TahoeDockSurface.qml', placeicons)
patch('settingsapp/CloudProviderIcon.qml', placeicons)
patch('services/ShelfState.qml', shelfdashboardstate)
patch('rosa/overlays/IslandWindow.qml', islandwindowdashboard)
patch('rosa/overlays/IslandWindow.qml', islandwindowclose)
patch('rosa/overlays/IslandDashboard.qml', dashboardesc)
patch('ui/settings/pages/RosaPage.qml', rosapage)
patch('rosa/services/Islandd.qml', islanddpath)
patch('rosa/services/Sys.qml', islanddpath)
# --- Lighter at rest (owner, 2026-12-23: "the shell is taking a lot of resources") ---------------

def dockevents(s):
    # The dock asked Hyprland for its windows every 1.5 s (two processes each time, plus a Python
    # window lister when a window may be hidden). Now it refreshes on Hyprland's window events
    # (debounced 120 ms) and keeps a slow 10 s safety poll.
    if 'YEMI-Shell: dock on events' not in s:
        s, n = re.subn(r'(    Timer \{\n        id: _pollTimer\n        interval: )1500(\n)', r'\g<1>10000 // YEMI-Shell: dock on events (was 1500)\2', s, count=1)
        assert n == 1, 'dock _pollTimer not found'
        s, n = re.subn(r'(    Component\.onCompleted: \{\n        _hyprClients\.running = true\n        _hyprActive\.running  = true\n)',
            '    Timer {\n'
            '        id: _eventRefresh\n'
            '        interval: 120\n'
            '        onTriggered: { _hyprClients.running = true; _hyprActive.running = true }\n'
            '    }\n'
            '    Connections {\n'
            '        target: Hyprland\n'
            '        function onRawEvent(event) {\n'
            '            if (["openwindow", "closewindow", "movewindow", "movewindowv2", "activewindow", "activewindowv2",\n'
            '                 "windowtitle", "windowtitlev2", "changefloatingmode", "minimized", "fullscreen",\n'
            '                 "workspace", "workspacev2", "focusedmon", "pin"].includes(event.name))\n'
            '                _eventRefresh.restart()\n'
            '        }\n'
            '    }\n\n'
            r'\1', s, count=1)
        assert n == 1, 'dock onCompleted not found'
    return s

def voicebackoff(s):
    # Rosa's voice-call bridge exits at once here (its avatar_cache module was never imported and
    # the Discord hook is not installed), and was restarted every 5 s for ever. Now each failed
    # start waits twice as long, up to 5 minutes; a run of over a minute resets the wait.
    if 'YEMI-Shell: voice backoff' not in s:
        s, n = re.subn(r'        onExited: \{ root\.clients=\(\{\}\); root\.generic=null; if\(root\.enabled\) \{ root\.restartReady=false; retry\.restart\(\) \} \}\n    \}\n    Timer \{ id: retry; interval:5000; onTriggered: root\.restartReady=true \}\n',
            '        property double startedAt: 0\n'
            '        onRunningChanged: if (running) startedAt = Date.now()\n'
            '        onExited: { root.clients=({}); root.generic=null; if(root.enabled) { root.retryMs = Date.now() - startedAt > 60000 ? 5000 : Math.min(300000, root.retryMs * 2); root.restartReady=false; retry.restart() } } // YEMI-Shell: voice backoff\n'
            '    }\n'
            '    property int retryMs: 2500\n'
            '    Timer { id: retry; interval: root.retryMs; onTriggered: root.restartReady=true }\n', s, count=1)
        assert n == 1, 'voice bridge retry not found'
    return s

patch('ui/dock/Dock.qml', dockevents)
patch('rosa/services/VoiceCalls.qml', voicebackoff)

def privacyslow(s):
    # Fullscreen check: Hyprland events already trigger it; the 1 s safety poll is now 10 s.
    if 'YEMI-Shell: slower safety poll' not in s:
        s, n = re.subn(r' Timer\{interval:1000;running:true;repeat:true;triggeredOnStart:true;onTriggered:root\.refresh\(\)\}\n',
            ' Timer{interval:10000;running:true;repeat:true;triggeredOnStart:true;onTriggered:root.refresh()} // YEMI-Shell: slower safety poll (was 1 s; events do the work)\n', s, count=1)
        assert n == 1, 'privacy timer not found'
    return s

def dockinventoryslow(s):
    # Dock occlusion: workspace events keep it current; the 2 s repair poll is now 10 s.
    if 'YEMI-Shell: slower safety poll' not in s:
        s, n = re.subn(r'property Timer visibilityInventory:Timer\{interval:2000;',
            'property Timer visibilityInventory:Timer{interval:10000 /* YEMI-Shell: slower safety poll (was 2 s) */;', s, count=1)
        assert n == 1, 'dock inventory timer not found'
    return s

patch('services/PrivacyPresentation.qml', privacyslow)
patch('tahoedock/TahoeDockSurface.qml', dockinventoryslow)

# --- Rosa's dashboard in the NotchBar design (owner, 2026-12-23; docs/ISLAND-DASHBOARD.md) ---------
# While Flags.islandDashboard is on: the dashboard sits flush with the top edge with rosa's own curved
# shoulders (notch mode), solid black, page 0 is qi/yemi/notchhome/NotchHome.qml at 860x400, and
# rosa's tab row and the floating buttons under the body are hidden (NotchHome has its own top row).
DASH = 'QsSingletons.Flags.islandDashboard'

def rosanotchhome(s):
    if 'YEMI-Shell: NotchBar home' not in s:
        s = add_import(s, 'import "../../../singletons" as QsSingletons')
        s = add_import(s, 'import "../../yemi/notchhome" as NotchHome')
        def one(old, new, what):
            nonlocal s
            assert s.count(old) == 1, what + ' not found (%d)' % s.count(old)
            s = s.replace(old, new)
        s, n = re.subn(r'\n    readonly property bool attachedNotch:(\([^\n]*)\n',
            '\n    // YEMI-Shell: NotchBar home: the dashboard is a notch fused to the top edge\n'
            '    readonly property bool attachedNotch:' + DASH + ' || (\\1)\n', s, count=1)
        assert n == 1, 'attachedNotch not found'
        one('    readonly property real targetWidth:Math.min(width,page===0 && ',
            '    readonly property real targetWidth:' + DASH + ' && page===0 ? Math.min(width,860):Math.min(width,page===0 && ', 'targetWidth')
        one('    readonly property int bodyHeight: panel.page===0 ? ',
            '    readonly property int bodyHeight: ' + DASH + ' && panel.page===0 ? 400:panel.page===0 ? ', 'bodyHeight')
        one('    function pageBodyWidth(index){return Math.min(width,index===0 && ',
            '    function pageBodyWidth(index){if(' + DASH + ' && index===0)return Math.min(width,860);return Math.min(width,index===0 && ', 'pageBodyWidth')
        one('    function pageBodyHeight(index){return index===0 ? ',
            '    function pageBodyHeight(index){if(' + DASH + ' && index===0)return 400;return index===0 ? ', 'pageBodyHeight')
        one('        color: IslandConfig.s("shelfMaterial")==="black" || ',
            '        color: ' + DASH + ' || IslandConfig.s("shelfMaterial")==="black" || ', 'body colour')
        n = s.count('IslandConfig.s("shelfExpandedTabs")')
        assert n >= 2, 'shelfExpandedTabs %d' % n
        s = s.replace('IslandConfig.s("shelfExpandedTabs")', '(IslandConfig.s("shelfExpandedTabs") && !' + DASH + ')')
        one('        visible:opacity>0.001;enabled:panel.expandedBody && ShelfNavigation.shown\n',
            '        visible:opacity>0.001 && !' + DASH + ';enabled:panel.expandedBody && ShelfNavigation.shown // YEMI-Shell: NotchBar home has its own top row\n', 'navigation')
        one('            anchors.margins: 22\n            opacity: panel.expandedBody ? 1 : 0\n',
            '            anchors.margins: ' + DASH + ' ? 16:22\n            opacity: panel.expandedBody ? 1 : 0\n', 'content margins')
        one('sourceComponent:[overview,', 'sourceComponent:[(' + DASH + ' ? notchHome:overview),', 'page 0 component')
        one('    ShelfRoundedSurface {\n        id: body\n',
            '    // YEMI-Shell: NotchBar home (docs/ISLAND-DASHBOARD.md)\n'
            '    Component { id: notchHome; NotchHome.NotchHome { onSettingsRequested: panel.dismissed() } }\n'
            '    ShelfRoundedSurface {\n        id: body\n', 'body')
    return s

patch('rosa/overlays/IslandDashboard.qml', rosanotchhome)

def rosanotchweather(s):
    # Step 4: NotchHome's weather is rosa's own (WeatherState) with rosa's weather pictures.
    if 'YEMI-Shell: NotchBar weather' not in s:
        old = '    Component { id: notchHome; NotchHome.NotchHome { onSettingsRequested: panel.dismissed() } }\n'
        assert s.count(old) == 1, 'notchHome component not found'
        s = s.replace(old,
            '    Component { id: notchHome; NotchHome.NotchHome { onSettingsRequested: panel.dismissed()\n'
            '        // YEMI-Shell: NotchBar weather (rosa\'s WeatherState)\n'
            '        weather: WeatherState } }\n')
    return s

patch('rosa/overlays/IslandDashboard.qml', rosanotchweather)

def rosanotchtimers(s):
    # Step 5: NotchHome's timer is rosa's own (Timers), so it also counts down in rosa's resting island.
    if 'YEMI-Shell: NotchBar timer' not in s:
        old = '        weather: WeatherState } }\n'
        assert s.count(old) == 1, 'notchHome weather line not found'
        s = s.replace(old, '        weather: WeatherState\n        // YEMI-Shell: NotchBar timer (rosa\'s Timers)\n        timers: Timers } }\n')
    return s

patch('rosa/overlays/IslandDashboard.qml', rosanotchtimers)

def rosanotchviews(s):
    # Step 6: NotchHome has views (Home, Stats) of different sizes; the dashboard's body follows its
    # `view` (notchhome.js VIEWS) so the island morphs between them, and tells NotchHome when it is open
    # (`shown`: closing only shrinks the page, it never hides it). Stats reads YEMI SHELL's ResourcesState.
    if 'YEMI-Shell: NotchBar views' not in s:
        s = add_import(s, 'import "../../yemi/notchhome/notchhome.js" as NHJ')
        n = s.count('Math.min(width,860)')
        assert n == 2, 'home width %d' % n
        s = s.replace('Math.min(width,860)', 'Math.min(width,NHJ.viewSize(panel.notchView).width)')
        old = '    readonly property int bodyHeight: ' + DASH + ' && panel.page===0 ? 400:'
        assert s.count(old) == 1, 'bodyHeight'
        s = s.replace(old, '    readonly property int bodyHeight: ' + DASH + ' && panel.page===0 ? NHJ.viewSize(panel.notchView).height:')
        old = 'if(' + DASH + ' && index===0)return 400;'
        assert s.count(old) == 1, 'pageBodyHeight'
        s = s.replace(old, 'if(' + DASH + ' && index===0)return NHJ.viewSize(panel.notchView).height;')
        old = '    Component { id: notchHome; NotchHome.NotchHome { onSettingsRequested: panel.dismissed()\n'
        assert s.count(old) == 1, 'notchHome component'
        s = s.replace(old,
            '    // YEMI-Shell: NotchBar views (Home, Stats): the body follows NotchHome\'s view\n'
            '    property string notchView: "home"\n'
            '    Component { id: notchHome; NotchHome.NotchHome { onSettingsRequested: panel.dismissed()\n'
            '        shown: panel.expanded\n'
            '        resources: ResourcesState\n'
            '        onViewChanged: panel.notchView = view\n')
    return s

patch('rosa/overlays/IslandDashboard.qml', rosanotchviews)

def rosanotchmorph(s):
    # Polish, morph: the dashboard window is mapped when it opens, so its first frames were spent
    # being mapped while the body had already started growing; the owner saw it pop up over the notch.
    # With the NotchBar home the body now waits until the window is on screen (two frames,
    # surfacePresented) and then grows from the resting island's exact size. A reopen while the window
    # is still on screen grows at once. Hyprland's own pop-in is turned off in hypr/modules/shell-layers.lua.
    if 'YEMI-Shell: NotchBar morph' not in s:
        old = '        if(expanded){closeGeometry.stop();geometryExpanded=true}\n'
        assert s.count(old) == 1, 'onExpandedChanged'
        s = s.replace(old,
            '        // YEMI-Shell: NotchBar morph: grow only once the window is on screen\n'
            '        if(expanded){closeGeometry.stop();if(!' + DASH + ' || panel.surfaceFrames>=2)geometryExpanded=true}\n')
        old = '    signal surfacePresented()\n'
        assert s.count(old) == 1, 'surfacePresented'
        s = s.replace(old, old +
            '    Connections{target:panel;function onSurfacePresented(){if(panel.expanded)panel.geometryExpanded=true}}\n')
    return s

patch('rosa/overlays/IslandDashboard.qml', rosanotchmorph)

def rosanotchisland(s):
    # Polish (owner, 2026-12-23): the dashboard follows rosa's notch / island setting (Settings > Island,
    # surfaceMode) like the resting island does, instead of always being a notch: in island mode it
    # floats under the top edge with all corners round; in notch mode it is fused to the edge.
    if 'YEMI-Shell: NotchBar shape follows' not in s:
        old = ('    // YEMI-Shell: NotchBar home: the dashboard is a notch fused to the top edge\n'
               '    readonly property bool attachedNotch:' + DASH + ' || (')
        assert s.count(old) == 1, 'forced notch'
        s = s.replace(old, '    // YEMI-Shell: NotchBar shape follows rosa\'s notch / island setting (surfaceMode)\n'
                           '    readonly property bool attachedNotch:(')
    return s

patch('rosa/overlays/IslandDashboard.qml', rosanotchisland)

def rosanotcheasing(s):
    # Polish, smoother morph (owner, 2026-12-23): with the NotchBar home the island opens with a soft
    # spring (a little past its size, then settles, like a Dynamic Island) and closes with a plain ease
    # back into the resting island. Rosa's own timing stays for the classic shelf.
    if 'YEMI-Shell: NotchBar spring' not in s:
        for prop in ('width', 'height'):
            old = ('        Behavior on %s { NumberAnimation { duration: SettingsPreferences.accessibility.reduceMotion ? 0:'
                   'IslandConfig.s("shelfAnimationMs"); easing.type: Easing.OutCubic } }\n' % prop)
            assert s.count(old) == 1, 'behavior ' + prop
            new = ('        Behavior on %s { NumberAnimation { duration: SettingsPreferences.accessibility.reduceMotion ? 0:'
                   '(' + DASH + ' ? (panel.geometryExpanded ? 380:260):IslandConfig.s("shelfAnimationMs")); '
                   'easing.type: ' + DASH + ' ? (panel.geometryExpanded ? Easing.OutBack:Easing.InOutCubic):Easing.OutCubic; '
                   'easing.overshoot: 0.7 } }\n') % prop
            if prop == 'width':
                new = '        // YEMI-Shell: NotchBar spring: open with a soft spring, close with an ease\n' + new
            s = s.replace(old, new)
    return s

patch('rosa/overlays/IslandDashboard.qml', rosanotcheasing)

def weatherauto(s):
    # Owner, 2026-12-23: with no place typed in, the weather follows the internet connection's location
    # (qi/yemi/weather/autoplace.js: ipinfo.io -> coordinates -> Open-Meteo as before), asked again every
    # few hours. A failed re-check keeps the last place; a typed place always wins.
    if 'YEMI-Shell: auto place' not in s:
        s = add_import(s, 'import "../yemi/weather/autoplace.js" as AutoPlace')
        old = '        if(root.loc && root.resolvedPlace===root.configuredPlace){root._fetchWeather();return}\n        if(!root.configuredPlace){root.available=false;return}\n'
        assert s.count(old) == 1, 'reload start'
        s = s.replace(old,
            '        // YEMI-Shell: auto place: no typed place -> the connection\'s location, re-checked every few hours\n'
            '        if(root.loc && root.resolvedPlace===root.configuredPlace && (root.configuredPlace || !AutoPlace.needsLocate(root.loc,root.autoAt,Date.now()))){root._fetchWeather();return}\n'
            '        if(!root.configuredPlace){root._autoLocate();return}\n')
        old = '    function _fetchWeather() {\n'
        assert s.count(old) == 1, '_fetchWeather'
        s = s.replace(old,
            '    property real autoAt: 0\n'
            '    function _autoLocate() {\n'
            '        const token=++root.requestGeneration\n'
            '        root._get(AutoPlace.URL,function(text){\n'
            '            if(token!==root.requestGeneration || root.configuredPlace)return\n'
            '            const p=AutoPlace.fromIpInfo(text)\n'
            '            if(!p){if(root.loc && root.resolvedPlace===\'\')root._fetchWeather();else root.available=false;return}\n'
            '            root.city=p.city;root.loc=p.loc;root.autoAt=Date.now();root.resolvedPlace=\'\';root._fetchWeather()\n'
            '        })\n'
            '    }\n' + old)
    return s

patch('services/WeatherState.qml', weatherauto)

def rosanotchtyping(s):
    # Owner, 2026-12-23: Esc while typing in NotchHome (the weather place) closes the text box, not the
    # whole dashboard. NotchHome says when it is typing; the dashboard's Esc shortcut stands aside then.
    if 'YEMI-Shell: NotchBar typing' not in s:
        old = '    Shortcut { sequences: ["Escape"]; enabled: panel.expanded; context: Qt.WindowShortcut; onActivated: panel.dismissed() }\n'
        assert s.count(old) == 1, 'Esc shortcut'
        s = s.replace(old,
            '    // YEMI-Shell: NotchBar typing: Esc goes to NotchHome\'s text box while one is open\n'
            '    property bool notchTyping: false\n'
            '    Shortcut { sequences: ["Escape"]; enabled: panel.expanded && !panel.notchTyping; context: Qt.WindowShortcut; onActivated: panel.dismissed() }\n')
        old = '        onViewChanged: panel.notchView = view\n'
        assert s.count(old) == 1, 'notchHome onViewChanged'
        s = s.replace(old, old + '        onTypingChanged: panel.notchTyping = typing\n')
    return s

patch('rosa/overlays/IslandDashboard.qml', rosanotchtyping)

def rosanotchsize(s):
    # Owner, 2026-12-23: the dashboard's size follows the existing Settings > Island > Dashboard width
    # slider (rosa's shelfWidth); every card (Home, Calendar, Stats) and NotchHome's drawing scale with it
    # (notchhome.js scaleFor: the default 1140 keeps the approved 800x368).
    if 'YEMI-Shell: NotchBar size' not in s:
        n = s.count('NHJ.viewSize(panel.notchView)')
        assert n == 4, 'viewSize uses %d' % n
        s = s.replace('NHJ.viewSize(panel.notchView)', 'NHJ.viewSize(panel.notchView,panel.notchScale)')
        old = '    property string notchView: "home"\n'
        assert s.count(old) == 1, 'notchView'
        s = s.replace(old, old +
            '    // YEMI-Shell: NotchBar size: Settings > Island > Dashboard width scales the whole dashboard\n'
            '    readonly property real notchScale: NHJ.scaleFor(IslandConfig.s("shelfWidth"))\n')
        old = '        onViewChanged: panel.notchView = view\n'
        assert s.count(old) == 1, 'onViewChanged'
        s = s.replace(old, old + '        u: panel.notchScale\n')
    return s

patch('rosa/overlays/IslandDashboard.qml', rosanotchsize)

# ---- Meeting heads-up on the resting island (owner, 2026-12-23) -----------------------------------
# The shell's calendar reminders (services/Reminders.qml) know the meeting about to start (an event with a
# link, 5 min before to 10 min after). Rosa's island shows it as a "meeting" activity: a green camera on
# its left badge with a ring filling toward the start (tap: join), and once, as it appears, a flash card
# with the title, "in 5 min" and a Join button.
MEETING_IMPORT = 'import qs.services as QsSvc'

def rosameetingisland(s):
    if 'YEMI-Shell: meeting' not in s:
        s = add_import(s, MEETING_IMPORT)
        old = '''        if (IslandConfig.on("launch") && root.launch !== null)
            return "launch";'''
        assert s.count(old) == 1, 'leftKind launch'
        s = s.replace(old, '''        // YEMI-Shell: meeting heads-up (services/Reminders.qml)
        if (QsSvc.Reminders.meeting !== null)
            return "meeting";
''' + old)
        old = '''    function flash(kind, glyph, text, fraction, force) {'''
        assert s.count(old) == 1, 'flash'
        s = s.replace(old, '''    // YEMI-Shell: meeting heads-up: a flash card once, when a meeting comes up
    Connections {
        target: QsSvc.Reminders
        function onMeetingKeyChanged() {
            const m = QsSvc.Reminders.meeting;
            if (m) root.flash("meeting", "\U000f0567", m.title + " · " + m.when, -1, true);
        }
    }
''' + old)
    return s

def rosameetingwindow(s):
    if 'YEMI-Shell: meeting' not in s:
        s = add_import(s, MEETING_IMPORT)
        old = '''                case "remind": return Colors.warn;
                case "sys":'''
        assert s.count(old) == 1, 'head hue'
        s = s.replace(old, '''                case "remind": return Colors.warn;
                case "meeting": return Colors.good; // YEMI-Shell: meeting
                case "sys":''')
        old = '''            TapHandler {
                enabled: win.hub.leftKind === "remind" && Reminders.soon !== null'''
        assert s.count(old) == 1, 'remind tap'
        s = s.replace(old, '''            // YEMI-Shell: meeting: the badge joins the meeting
            TapHandler {
                enabled: win.hub.leftKind === "meeting" && QsSvc.Reminders.meeting !== null
                onTapped: Qt.openUrlExternally(QsSvc.Reminders.meeting.link)
            }
            HoverHandler {
                enabled: win.hub.leftKind === "meeting"
                cursorShape: Qt.PointingHandCursor
            }

''' + old)
    return s

def rosameetingdata(s):
    if 'YEMI-Shell: meeting' not in s:
        s = add_import(s, MEETING_IMPORT)
        old = "  else if(kind==='focus'){"
        assert s.count(old) == 1, 'focus branch'
        s = s.replace(old, "  else if(kind==='meeting'){const m=QsSvc.Reminders.meeting;d.title=m ? m.title:I18n.tr('Meeting');d.label=d.title;"
                           "d.subtitle=m ? m.when:'';d.value=d.subtitle;d.icon='video';d.color='#30d158';d.fraction=m ? m.progress:-1;d.action='open'} // YEMI-Shell: meeting\n" + old)
        old = "if(Object.keys(demo).length)return;"
        assert s.count(old) == 1, 'action demo'
        s = s.replace(old, "if(kind==='meeting' && name==='open'){const m=QsSvc.Reminders.meeting;if(m)Qt.openUrlExternally(m.link);return;}" + old)
    return s

def rosameetingtap(s):
    # Owner, 2026-12-23: a tap on the meeting flash strip joins the meeting too (not only the badge).
    if 'YEMI-Shell: meeting tap' not in s:
        old = '''        if(hub.kind==="tray"){NativeSettings.ShelfState.reveal(6);return}'''
        assert s.count(old) == 1, 'expandCompactActivity tray'
        s = s.replace(old, '''        // YEMI-Shell: meeting tap: the meeting flash joins the meeting
        if(hub.kind==="meeting" && QsSvc.Reminders.meeting!==null){Qt.openUrlExternally(QsSvc.Reminders.meeting.link);return}
''' + old)
        old = '''                    if(handledPress)return
                    if(win.hub.kind==="tray"){'''
        assert s.count(old) == 1, 'onTapped tray'
        s = s.replace(old, '''                    if(handledPress)return
                    if(win.hub.kind==="meeting" && QsSvc.Reminders.meeting!==null){Qt.openUrlExternally(QsSvc.Reminders.meeting.link);return}
                    if(win.hub.kind==="tray"){''')
    return s

patch('rosa/overlays/Island.qml', rosameetingisland)
patch('rosa/overlays/IslandWindow.qml', rosameetingtap)
patch('rosa/overlays/IslandWindow.qml', rosameetingwindow)
patch('island-shelf/ActivityData.qml', rosameetingdata)

def weatherpage(s):
    # The Settings window's Weather field saved rosa's own place, which the island's weather does not read
    # (it reads Flags.islandWeatherPlace). It now shows and saves that one (rosa's copy kept in step for
    # rosa's own glances); empty means automatic.
    if 'YEMI-Shell: weather place' not in s:
        s = add_import(s, 'import "../../singletons" as QsSingletons')
        old = ("  TahoeField{visible:root.revealed;Layout.fillWidth:true;text:root.revealed ? Rosa.Prefs.weatherPlace:'';"
               "placeholderText:I18n.tr('City or city,country');onEditingFinished:if(root.revealed)Rosa.Prefs.set('weatherPlace',text.trim())}\n")
        assert s.count(old) == 1, 'weather field'
        s = s.replace(old,
            "  // YEMI-Shell: weather place: the island's own setting; empty = from your internet connection\n"
            "  TahoeField{visible:root.revealed;Layout.fillWidth:true;text:root.revealed ? String(QsSingletons.Flags.islandWeatherPlace || ''):'';"
            "placeholderText:I18n.tr('Automatic (from your internet connection), or a city');"
            "onEditingFinished:if(root.revealed){QsSingletons.Flags.islandWeatherPlace=text.trim();Rosa.Prefs.set('weatherPlace',text.trim())}}\n")
    return s

patch('settingsapp/WeatherPage.qml', weatherpage)

def rosanotchnav(s):
    # Owner, 2026-12-23: a small floating icon bar under the NotchBar dashboard (Toppnotch / Glance
    # reference): one dark pill, the open page as a light capsule with its name, the rest icons only.
    # It reaches rosa's shelf pages that the NotchBar Home hid (music, notifications, file tray,
    # clipboard, widgets) and the Home/Calendar views. rosa's own bar stays as it was for the old Home.
    if 'YEMI-Shell: NotchBar nav' not in s:
        old = '    Connections{target:ShelfNavigation;function onWidgetsShownChanged()'
        assert s.count(old) == 1, 'nav anchor'
        bar = (
            '    // YEMI-Shell: NotchBar nav: floating icon bar under the dashboard\n'
            '    property string notchViewRequest: ""\n'
            '    function notchGo(page, view){ panel.selectPage(page); if(page===0){ panel.notchViewRequest=""; panel.notchViewRequest=view } }\n'
            '    Rectangle {\n'
            '        id: notchNav; objectName: "notchNav"\n'
            '        anchors.horizontalCenter: parent.horizontalCenter\n'
            '        y: body.height+14\n'
            '        width: notchNavRow.implicitWidth+12; height: 44; radius: 22\n'
            '        color: "#e60c0c0e"; border.width: 1; border.color: "#1fffffff"\n'
            '        opacity: QsSingletons.Flags.islandDashboard && panel.expandedBody && body.height>panel.bodyHeight-4 ? 1:0\n'
            '        visible: opacity>0.001; enabled: visible\n'
            '        Behavior on opacity{NumberAnimation{duration:SettingsPreferences.accessibility.reduceMotion ? 0:160}}\n'
            '        HoverHandler{onHoveredChanged:panel.pointerChanged(hovered)}\n'
            '        RowLayout {\n'
            '            id: notchNavRow; anchors.centerIn: parent; spacing: 4\n'
            '            Repeater {\n'
            '                model: [\n'
            '                    {key:"home",page:0,view:"home",icon:"home",label:"Home"},\n'
            '                    {key:"music",page:3,view:"",icon:"music",label:"Music"},\n'
            '                    {key:"calendar",page:0,view:"calendar",icon:"calender",label:"Calendar"},\n'
            '                    {key:"notifications",page:4,view:"",icon:"bell",label:"Notifications"},\n'
            '                    {key:"tray",page:6,view:"",icon:"inbox",label:"File tray"},\n'
            '                    {key:"clipboard",page:7,view:"",icon:"clipboard",label:"Clipboard"},\n'
            '                    {key:"widgets",page:8,view:"",icon:"grid",label:"Widgets"}]\n'
            '                ShelfButton {\n'
            '                    required property var modelData\n'
            '                    readonly property bool here: panel.page===modelData.page && (modelData.page!==0 || (panel.notchView==="stats" ? modelData.view==="home" : panel.notchView===modelData.view))\n'
            '                    objectName: "notchNav-"+modelData.key\n'
            '                    implicitHeight: 34; Layout.preferredWidth: here ? implicitWidth : 38\n'
            '                    flat: true; iconSize: 16; selected: here; selectedColor: "#2effffff"\n'
            '                    foreground: here ? "white" : "#a6a6ad"\n'
            '                    icon: "notch/"+modelData.icon+".svg"; text: here ? modelData.label : ""\n'
            '                    accessibleLabel: modelData.label\n'
            '                    badge: modelData.key==="tray" && !here ? ShelfState.items.length : 0\n'
            '                    Behavior on Layout.preferredWidth{NumberAnimation{duration:SettingsPreferences.accessibility.reduceMotion ? 0:180;easing.type:Easing.OutCubic}}\n'
            '                    onClicked: panel.notchGo(modelData.page, modelData.view)\n'
            '                }\n'
            '            }\n'
            '        }\n'
            '    }\n')
        s = s.replace(old, bar + old)
        old = 'Region { item: navigation; radius: 18 }'
        assert s.count(old) == 1, 'mask'
        s = s.replace(old, old + ' Region { item: notchNav; radius: 22 }')
        old = 'navigation.visible ? navigation.y+navigation.height:0)'
        assert s.count(old) == 1, 'player surface'
        s = s.replace(old, '(navigation.visible ? navigation.y+navigation.height:0), (notchNav.visible ? notchNav.y+notchNav.height:0))')
        old = '        onViewChanged: panel.notchView = view\n'
        assert s.count(old) == 1, 'notchHome view'
        s = s.replace(old, old + '        Connections { target: panel; function onNotchViewRequestChanged() { if (panel.notchViewRequest) view = panel.notchViewRequest } }\n')
    return s

patch('rosa/overlays/IslandDashboard.qml', rosanotchnav)

def rosanotchmusic(s):
    # Owner, 2026-12-23: the Music page (floating bar) is our Droppy-style card (qi/yemi/notchmusic/)
    # when the NotchBar dashboard is on; its size follows the card (output list, lyrics panel).
    if 'YEMI-Shell: NotchBar music' not in s:
        s = add_import(s, 'import "../../yemi/notchmusic" as NotchMusic')
        old = 'readonly property real targetWidth:QsSingletons.Flags.islandDashboard && page===0 ?'
        assert s.count(old) == 1, 'targetWidth'
        s = s.replace(old, 'readonly property real targetWidth:QsSingletons.Flags.islandDashboard && page===3 ? Math.min(width,panel.musicWidth):QsSingletons.Flags.islandDashboard && page===0 ?')
        old = 'readonly property int bodyHeight: QsSingletons.Flags.islandDashboard && panel.page===0 ?'
        assert s.count(old) == 1, 'bodyHeight'
        s = s.replace(old, 'readonly property int bodyHeight: QsSingletons.Flags.islandDashboard && panel.page===3 ? panel.musicHeight:QsSingletons.Flags.islandDashboard && panel.page===0 ?')
        old = 'function pageBodyWidth(index){'
        assert s.count(old) == 1, 'pageBodyWidth'
        s = s.replace(old, old + 'if(QsSingletons.Flags.islandDashboard && index===3)return Math.min(width,panel.musicWidth);')
        old = 'function pageBodyHeight(index){'
        assert s.count(old) == 1, 'pageBodyHeight'
        s = s.replace(old, old + 'if(QsSingletons.Flags.islandDashboard && index===3)return panel.musicHeight;')
        old = 'forecast,performance,media,notifications'
        assert s.count(old) == 1, 'page list'
        s = s.replace(old, 'forecast,performance,(QsSingletons.Flags.islandDashboard ? notchMusic:media),notifications')
        old = '    property string notchViewRequest: ""\n'
        assert s.count(old) == 1, 'nav (rosanotchnav first)'
        s = s.replace(old, old +
            '    // YEMI-Shell: NotchBar music: the Droppy-style card on the Music page\n'
            '    property int musicWidth: 444\n'
            '    property int musicHeight: 194\n'
            '    Component { id: notchMusic; NotchMusic.NotchMusic {\n'
            '        shown: panel.expanded && panel.page===3\n'
            '        u: panel.notchScale\n'
            '        onWantSizeChanged: { panel.musicWidth = wantSize.width; panel.musicHeight = wantSize.height }\n'
            '        Component.onCompleted: { panel.musicWidth = wantSize.width; panel.musicHeight = wantSize.height }\n'
            '    } }\n')
    return s

patch('rosa/overlays/IslandDashboard.qml', rosanotchmusic)

# (rosanotchmusiclyrics removed 2026-12-23: the owner dropped the full Lyrics page; see rmlyricspage.)

def rosanotchmusicradius(s):
    # Owner, 2026-12-23: the music card keeps the YEMI SHELL player's corners (32), not rosa's 52.
    if 'YEMI-Shell: NotchBar music corners' not in s:
        old = '        radius: Math.min(52,height/2)\n'
        assert s.count(old) == 1, 'body radius'
        s = s.replace(old, '        // YEMI-Shell: NotchBar music corners: the YEMI SHELL player\'s 32 on the Music page\n'
                           '        radius: QsSingletons.Flags.islandDashboard && panel.page===3 ? Math.min(32,height/2):Math.min(52,height/2)\n')
    return s

patch('rosa/overlays/IslandDashboard.qml', rosanotchmusicradius)

def rosanotchmusicfixed(s):
    # Owner, 2026-12-23: the music card is exactly the YEMI SHELL player's size (420 x 162); it does not
    # follow the Dashboard width setting (at 640 it shrank the card to about 77%).
    if 'YEMI-Shell: NotchBar music fixed size' not in s:
        old = '        u: panel.notchScale\n        onWantSizeChanged: { panel.musicWidth'
        assert s.count(old) == 1, 'notchMusic u'
        s = s.replace(old, '        onWantSizeChanged: { panel.musicWidth', 1)
        old = '        onWantSizeChanged: { panel.musicWidth'
        s = s.replace(old, ''
                           '        // YEMI-Shell: NotchBar music fixed size: always the YEMI SHELL player\'s size\n'
                           '        u: 1\n' + old, 1)
    return s

patch('rosa/overlays/IslandDashboard.qml', rosanotchmusicfixed)


def rosatapdashboard(s):
    # Owner, 2026-12-23: a tap on the island opens the dashboard even while music plays (it used to
    # open the media activity every time).
    if 'YEMI-Shell: tap opens the dashboard' not in s:
        old = '        if(wideKind===""){toggleDashboardFromPointer();return}\n'
        assert s.count(old) == 1, 'expandCompactActivity'
        s = s.replace(old, '        // YEMI-Shell: tap opens the dashboard, also while music plays\n'
                           '        if(wideKind==="" || wideKind==="media"){toggleDashboardFromPointer();return}\n')
    return s

patch('rosa/overlays/IslandWindow.qml', rosatapdashboard)

# Owner, 2026-12-23: YEMI SHELL's media player is removed (ShelfMedia, FloatingMusic, the Playing Next
# queue and its Spotify bridge); the owner's music card (qi/yemi/notchmusic/) takes every place it had.
def rmplayerdashboard(s):
    if 'YEMI-Shell: one media player' not in s:
        old = '(QsSingletons.Flags.islandDashboard ? notchMusic:media)'
        assert s.count(old) == 1, 'page list'
        s = s.replace(old, 'notchMusic /* YEMI-Shell: one media player */')
        old = '    Component{id:media;ShelfMedia{onOpenLyrics:panel.selectPage(9);onOpenSources:panel.selectPage(10)}}\n'
        assert s.count(old) == 1, 'media component'
        s = s.replace(old, '')
        for a in ('QsSingletons.Flags.islandDashboard && page===3', 'QsSingletons.Flags.islandDashboard && panel.page===3',
                  'QsSingletons.Flags.islandDashboard && index===3'):
            s = s.replace(a, a.replace('QsSingletons.Flags.islandDashboard && ', ''))
    return s

patch('rosa/overlays/IslandDashboard.qml', rmplayerdashboard)

def rmplayerhome(s):
    if 'YEMI-Shell: one media player' not in s:
        s = add_import(s, 'import "../yemi/notchmusic" as NotchMusic')
        old = ',queue:queueWidget'
        assert s.count(old) == 1, 'queue widget map'
        s = s.replace(old, '')
        old = ' Component{id:queueWidget;QueueShelf{onCloseQueue:root.openPage(3)}}\n'
        assert s.count(old) == 1, 'queue widget'
        s = s.replace(old, '')
        old = ' Component{id:music;ShelfMedia{onOpenLyrics:root.openPage(9);onOpenSources:root.openPage(10)}}\n'
        assert s.count(old) == 1, 'music widget'
        s = s.replace(old, ' Component{id:music;NotchMusic.NotchMusic{}} // YEMI-Shell: one media player\n')
    return s

patch('island-shelf/ShelfHome.qml', rmplayerhome)

def rmplayercard(s):
    if 'YEMI-Shell: one media player' not in s:
        s = add_import(s, 'import "../../../yemi/notchmusic" as NotchMusic')
        old = ' ShelfMedia{id:player;anchors.fill:parent;demo:root.demo}\n'
        assert s.count(old) == 1, 'media card'
        s = s.replace(old, ' NotchMusic.NotchMusic{id:player;anchors.fill:parent} // YEMI-Shell: one media player\n')
    return s

patch('rosa/overlays/cards/MediaCard.qml', rmplayercard)

def rmplayerroot(s):
    if 'YEMI-Shell: one media player' not in s:
        old = '    FloatingMusic {}\n'
        assert s.count(old) == 1, 'FloatingMusic'
        s = s.replace(old, '    // YEMI-Shell: one media player (YEMI SHELL\'s floating player removed)\n')
    return s

patch('yemi/YemiShellRoot.qml', rmplayerroot)

# The Mac style's wallpaper layer is Niri-only (owner, 2027-01-01): on Hyprland skwd is the one
# painter; Niri keeps the layer beside Backdrop for the wallpaper overview.
def wallpaperlayer(s):
    if 'YEMI-Shell: WallpaperLayer is Niri-only' in s: return s
    s = add_import(s, 'import qs.compositor')
    old = '    YemiDesktop.WallpaperLayer {}\n'
    assert s.count(old) == 1, 'WallpaperLayer not found'
    return s.replace(old,
        '    // YEMI-Shell: WallpaperLayer is Niri-only: on Hyprland skwd is the one painter;\n'
        '    // Niri keeps it beside Backdrop for the wallpaper overview.\n'
        '    Loader { active: Compositor.isNiri; sourceComponent: YemiDesktop.WallpaperLayer {} }\n')

patch('yemi/YemiShellRoot.qml', wallpaperlayer)

def rmplayerbackend(s):
    if 'YEMI-Shell: one media player' not in s:
        for old, new in (
            ('from media_queue import MediaQueue\n', '# YEMI-Shell: one media player (no Playing Next queue, no Spotify bridge)\n'),
            ('class Shelf(FileOperations,AppOperations,CleanupOperations,VaultOperations,MediaQueue):',
             'class Shelf(FileOperations,AppOperations,CleanupOperations,VaultOperations):'),
            ("        elif action=='queueWatch':return self.queue_watch(event)\n        elif action=='queueAction':return self.queue_action(event)\n", ''),
            ('    from spotify_bridge import SpotifyBridge\n    shelf=Shelf();shelf.spotify_bridge=SpotifyBridge(shelf.root);shelf.spotify_bridge.start();',
             '    shelf=Shelf();'),
            ("    def spotify_updated():\n        data=shelf.spotify_bridge.queue(getattr(shelf,'queue_watch_bus',''))\n        if data is not None:emit(data)\n    shelf.spotify_bridge.on_update=spotify_updated\n", ''),
            ("    queue_executor=ThreadPoolExecutor(max_workers=1,thread_name_prefix='spotify-queue-actions')\n    def reorder(event):\n        try:\n            data=shelf.queue_action(event)\n            if getattr(shelf,'queue_watch_bus','')==event.get('player'):emit(data)\n            emit(dict(type='queueMoveDone',player=event.get('player')))\n        except Exception as error:emit(dict(type='queueMoveDone',player=event.get('player'),error=str(error)))\n", ''),
            ("            if event.get('action')=='queueAction' and event.get('operation')=='move':\n                emit(dict(type='queueMovePending',player=event.get('player')));queue_executor.submit(reorder,event);continue\n", '')):
            assert s.count(old) == 1, 'backend: ' + old[:40]
            s = s.replace(old, new)
    return s

patch('island-shelf/backend.py', rmplayerbackend)



# Owner, 2026-12-23: no full Lyrics page; the music card's own lyrics panel is enough. The expand key,
# rosa's LyricsShelf page (page 9 stays as an empty slot so the other page numbers keep) and the Lyrics
# entry in the widget library are gone.
def rmlyricsdashboard(s):
    for line in ('        // YEMI-Shell: NotchBar music lyrics: expand opens the full Lyrics page\n',
                 '        onFullLyricsRequested: panel.selectPage(9)\n'):
        s = s.replace(line, '')
    s = s.replace('    Component {id:lyrics;LyricsShelf{}}\n',
                  '    Component {id:lyrics;Item{}} // YEMI-Shell: no full Lyrics page\n')
    return s

patch('rosa/overlays/IslandDashboard.qml', rmlyricsdashboard)

def rmlyricshome(s):
    return s.replace('NotchMusic.NotchMusic{onFullLyricsRequested:root.openPage(9)}', 'NotchMusic.NotchMusic{}')

patch('island-shelf/ShelfHome.qml', rmlyricshome)

def rmlyricslibrary(s):
    return s.replace("  {key:'lyrics',title:I18n.tr('Lyrics'),icon:'lyrics',page:9},\n", '')

patch('island-shelf/WidgetLibrary.qml', rmlyricslibrary)


# Owner, 2026-12-24: the island's volume and brightness displays (qi/yemi/notchosd/). A change from the
# keys or a device morphs the island into D, a slim strip of 16 steps (in place of rosa's water card); a
# change made on the island itself brings out E, the side pill at the screen's edge (services/VolumeOrigin).
def rosaosdstrip(s):
    s = add_import(s, 'import "../../yemi/notchosd" as NotchOsd')
    old = '    Component { id: osdCard;    OsdCard    { tint: body.tint; glyph: body.glyph } }\n'
    if 'YEMI-Shell: osd strip' not in s:
        assert s.count(old) == 1, 'osd card'
        s = s.replace(old, '    Component { id: osdCard;    NotchOsd.StepStrip { tint: body.tint; glyph: body.glyph } } // YEMI-Shell: osd strip (D)\n')
    return s

patch('rosa/overlays/IslandBody.qml', rosaosdstrip)

def rosaosdsize(s):
    if 'YEMI-Shell: osd strip size' not in s:
        old = 'win.wideKind === "shot" ? Math.max(500, IslandConfig.s("wideWidth"))'
        assert s.count(old) == 1, 'wide width'
        s = s.replace(old, 'win.wideKind === "osd" ? 240 /* YEMI-Shell: osd strip size */ : ' + old)
        old = '              : win.wideKind === "voice" ? Math.max(88, body.want + 20)\n'
        assert s.count(old) == 1, 'wide height'
        s = s.replace(old, '              : win.wideKind === "osd" ? 58\n' + old)
    return s

patch('rosa/overlays/IslandWindow.qml', rosaosdsize)

def rosaosdorigin(s):
    s = add_import(s, 'import "../../../services" as QsSvc')
    if 'YEMI-Shell: osd origin' not in s:
        old = '    function flash(icon, value, withBar, label, isFlat, channel) {\n'
        assert s.count(old) == 1, 'flash'
        s = s.replace(old, old +
            '        // YEMI-Shell: osd origin: a change made on the island brings out the side pill instead\n'
            '        if (QsSvc.VolumeOrigin.fromIsland(channel === undefined ? "sink" : channel)) {\n'
            '            QsSvc.VolumeOrigin.side(channel === undefined ? "sink" : channel, value, isFlat === true); return }\n')
    return s

patch('rosa/services/Feedback.qml', rosaosdorigin)

def rosasidepill(s):
    s = add_import(s, 'import "yemi/notchosd" as NotchOsd')
    if 'YEMI-Shell: side pill' not in s:
        old = '    LazyLoader {\n        id: islandLoader\n'
        assert s.count(old) == 1, 'island loader'
        s = s.replace(old, '    // YEMI-Shell: side pill (E): changes made on the island show at the screen edge\n'
                           '    NotchOsd.SidePill { enabled: root.osdActive }\n' + old)
    return s

patch('RosaIntegration.qml', rosasidepill)

# Owner, 2026-12-24: volume and brightness key presses flash rosa's resting pill (not the wide card), which
# drew its own water fill, sound-wave mark and rolling percentage. The pill now widens into the 16-step
# strip (D) instead, muted included.
def rosapillstrip(s):
    s = add_import(s, 'import "../../yemi/notchosd" as NotchOsd')
    if 'YEMI-Shell: pill step strip' not in s:
        old = '        if (!pill.flashing)\n            return 0;\n        let w;\n'
        assert s.count(old) == 1, 'eventW'
        s = s.replace(old, '        if (!pill.flashing)\n            return 0;\n'
                           '        if (pill.osdFlash) // YEMI-Shell: pill step strip: the strip\'s width\n'
                           '            return 196;\n        let w;\n')
        old = '            readonly property bool on: pill.osdFlash && pill.flashFraction >= 0\n'
        assert s.count(old) == 1, 'water fill'
        s = s.replace(old, '            readonly property bool on: false // YEMI-Shell: pill step strip replaces the water\n')
        old = '            id: middle\n            visible:pill.kind !== "voice"\n'
        assert s.count(old) == 1, 'middle'
        s = s.replace(old, '            id: middle\n            visible:pill.kind !== "voice" && !pill.osdFlash\n')
        old = '        Item {\n            id: middle\n'
        assert s.count(old) == 1, 'middle item'
        s = s.replace(old, '        NotchOsd.StepStrip {\n'
                           '            objectName: "islandPillSteps"\n'
                           '            anchors.fill: parent; anchors.leftMargin: 11; anchors.rightMargin: 11\n'
                           '            opacity: pill.osdFlash ? 1 : 0\n'
                           '            visible: opacity > 0.01\n'
                           '            Behavior on opacity { NumberAnimation { duration: 180 } }\n'
                           '        }\n\n' + old)
    return s

patch('rosa/overlays/IslandPill.qml', rosapillstrip)

# Owner, 2026-12-24 (seen in a recording): rosa's activity layer drew volume and brightness as its own
# green icon-bar-number pill over everything, so the 16-step strip never showed. Volume and brightness
# ("osd") leave that layer; the pill and the wide card draw the strip.
def rosaosdnoactivity(s):
    old = "readonly property bool supported:!!kind && !['clock','voice','media','sys','shot','gta','jarvis'].includes(kind)"
    if 'YEMI-Shell: osd strip' not in s:
        assert s.count(old) == 1, 'supported'
        s = s.replace(old, "readonly property bool supported:!!kind && !['clock','voice','media','sys','shot','gta','jarvis','osd' /* YEMI-Shell: osd strip */].includes(kind)")
    return s

patch('island-shelf/ActivityData.qml', rosaosdnoactivity)

# Owner, 2026-12-24: strip rosa's old volume bar. The 16-step strip (qi/yemi/notchosd/) is the only volume
# and brightness display now: the pill's water fill, sound-wave mark, mic meter and rolling percentage
# go, and with them the files only they used (the water card OsdCard, IslandWave, IslandMeter).
def drop_block(s, head):
    i = s.find(head)
    if i < 0:
        return s
    depth, j = 0, i
    while j < len(s):
        if s[j] == '{':
            depth += 1
        elif s[j] == '}':
            depth -= 1
            if depth == 0:
                break
        j += 1
    end = s.find('\n', j) + 1
    if s[i - 2:i] == '\n\n':      # take the blank line before it too
        i -= 1
    return s[:i] + s[end:]

def rosaoldosd(s):
    s = s.replace('    Connections {\n        target: Feedback\n        function onPulseChanged() { waveMark.ripple(); }\n    }\n\n', '')
    s = drop_block(s, '        Item {\n            id: fill\n')
    s = drop_block(s, '                    IslandWave {\n                        id: waveMark\n')
    s = drop_block(s, '                IslandMeter {\n                    id: miniMeter\n')
    s = drop_block(s, '                RollText {\n                    anchors.verticalCenter: parent.verticalCenter\n                    visible: pill.osdFlash && pill.flashFraction >= 0\n')
    return s

patch('rosa/overlays/IslandPill.qml', rosaoldosd)
for _old in ('rosa/overlays/cards/OsdCard.qml', 'rosa/overlays/IslandWave.qml', 'rosa/overlays/IslandMeter.qml'):
    if os.path.exists(os.path.join(QI, _old)):
        os.remove(os.path.join(QI, _old))
        print('removed', _old)

# Owner, 2026-12-24 ("let the move be smooth"; a 60 fps recording showed the island jumping to full width
# in ~0.1 s with the steps squeezed while it grew): a calmer spring for the volume strip, and the strip
# keeps its own size, centred and clipped, fading in once the island has room for it.
def rosaosdsmooth(s):
    old = 'response: win.hub.kind === "osd" ? 0.16 : pillWidth.target > pillWidth.value'
    if s.count(old) == 1:
        s = s.replace(old, 'response: win.hub.kind === "osd" ? 0.34 /* YEMI-Shell: osd smooth */ : pillWidth.target > pillWidth.value')
    return s

patch('rosa/overlays/IslandWindow.qml', rosaosdsmooth)

def rosapillsmooth(s):
    old = ('        NotchOsd.StepStrip {\n'
           '            objectName: "islandPillSteps"\n'
           '            anchors.fill: parent; anchors.leftMargin: 11; anchors.rightMargin: 11\n'
           '            opacity: pill.osdFlash ? 1 : 0\n'
           '            visible: opacity > 0.01\n'
           '            Behavior on opacity { NumberAnimation { duration: 180 } }\n'
           '        }\n')
    if s.count(old) == 1:
        s = s.replace(old,
           '        Item {   // YEMI-Shell: osd smooth: the island reveals the strip as it widens\n'
           '            anchors.fill: parent\n'
           '            clip: true\n'
           '            visible: steps.opacity > 0.01\n'
           '            NotchOsd.StepStrip {\n'
           '                id: steps\n'
           '                objectName: "islandPillSteps"\n'
           '                anchors.centerIn: parent\n'
           '                width: 198; height: parent.height\n'
           '                opacity: pill.osdFlash && pill.width > 150 ? 1 : 0\n'
           '                Behavior on opacity { NumberAnimation { duration: 220; easing.type: Easing.OutCubic } }\n'
           '            }\n'
           '        }\n')
    return s

patch('rosa/overlays/IslandPill.qml', rosapillsmooth)

# Owner, 2026-12-24 (recording): as the strip closed, rosa's own pill content (its flash mark and bars)
# played an exit for a few frames in the middle. It stays hidden until the strip has faded out.
def rosapillcloseclean(s):
    old = '            id: middle\n            visible:pill.kind !== "voice" && !pill.osdFlash\n'
    if s.count(old) == 1:
        s = s.replace(old, '            id: middle\n            visible:pill.kind !== "voice" && !pill.osdFlash && steps.opacity < 0.02 // YEMI-Shell: osd close clean\n')
    return s

patch('rosa/overlays/IslandPill.qml', rosapillcloseclean)


# Owner, 2026-12-24: the island's power displays (qi/yemi/notchpower/, services/PowerAlerts.qml). Plugging
# in, unplugging and full: the split notch in the small pill (the percentage left of the camera, the owner's
# bar battery on the right, its charging animation). Low battery: a card on the bigger island at 20, 10 and
# 5 %, louder each time, held at 5 % until plugged in. Rosa's own power look (the activity layer's power
# card, its one-off 15 % warning, PowerCard.qml) goes.
def rosapoweractivity(s):
    old = "'jarvis','osd' /* YEMI-Shell: osd strip */]"
    if 'YEMI-Shell: power' not in s:
        assert s.count(old) == 1, 'supported'
        s = s.replace(old, "'jarvis','osd' /* YEMI-Shell: osd strip */,'power','low' /* YEMI-Shell: power */]")
    return s

patch('island-shelf/ActivityData.qml', rosapoweractivity)

def rosapowerwindow(s):
    if 'YEMI-Shell: power' not in s:
        old = '        || win.hub.kind === "power"\n'
        assert s.count(old) == 1, 'bigEvent power'
        s = s.replace(old, '        || win.hub.kind === "low" // YEMI-Shell: power: only the low card goes big\n')
        old = 'win.hub.pinned || win.forced'
        assert s.count(old) == 1, 'wide hold'
        s = s.replace(old, 'win.hub.pinned || (win.hub.kind === "low" && QsSvc.PowerAlerts.critical) || win.forced')
        old = 'win.wideKind === "osd" ? 240 /* YEMI-Shell: osd strip size */ : '
        assert s.count(old) == 1, 'wide width'
        s = s.replace(old, old + 'win.wideKind === "low" ? 330 : ')
        old = '              : win.wideKind === "osd" ? 58\n'
        assert s.count(old) == 1, 'wide height'
        s = s.replace(old, old + '              : win.wideKind === "low" ? 68\n')
    return s

patch('rosa/overlays/IslandWindow.qml', rosapowerwindow)

def rosapowerbody(s):
    if 'YEMI-Shell: power' not in s:
        s = add_import(s, 'import "../../yemi/notchpower" as NotchPower')
        old = '            case "power":  return powerCard;\n'
        assert s.count(old) == 1, 'power case'
        s = s.replace(old, '            case "low":    return lowCard; // YEMI-Shell: power: the low card\n')
        old = '    Component { id: powerCard;  PowerCard  { tint: body.tint; demo: body.demo } }\n'
        assert s.count(old) == 1, 'power component'
        s = s.replace(old, '    Component { id: lowCard;    NotchPower.LowCard {} }\n')
    return s

patch('rosa/overlays/IslandBody.qml', rosapowerbody)

def rosapowerpill(s):
    if 'YEMI-Shell: power strip' not in s:
        s = add_import(s, 'import "../../yemi/notchpower" as NotchPower')
        old = '        if (pill.osdFlash) // YEMI-Shell: pill step strip: the strip\'s width\n            return 196;\n'
        assert s.count(old) == 1, 'eventW'
        s = s.replace(old, old + '        if (pill.flashKind === "power") // YEMI-Shell: power strip: the split notch\'s width\n            return 140;\n')
        old = 'visible:pill.kind !== "voice" && !pill.osdFlash && steps.opacity < 0.02'
        assert s.count(old) == 1, 'middle'
        s = s.replace(old, 'visible:pill.kind !== "voice" && !pill.osdFlash && steps.opacity < 0.02 && pill.flashKind !== "power" && powerStrip.opacity < 0.02')
        old = '        Item {   // YEMI-Shell: osd smooth: the island reveals the strip as it widens\n'
        assert s.count(old) == 1, 'osd wrapper'
        s = s.replace(old,
            '        Item {   // YEMI-Shell: power strip: the split notch, revealed as the island widens\n'
            '            anchors.fill: parent\n'
            '            clip: true\n'
            '            visible: powerStrip.opacity > 0.01\n'
            '            NotchPower.PowerStrip {\n'
            '                id: powerStrip\n'
            '                anchors.centerIn: parent\n'
            '                width: 142; height: parent.height\n'
            '                active: pill.flashKind === "power"\n'
            '                opacity: active && pill.width > 110 ? 1 : 0\n'
            '                Behavior on opacity { NumberAnimation { duration: 220; easing.type: Easing.OutCubic } }\n'
            '            }\n'
            '        }\n\n' + old)
    return s

patch('rosa/overlays/IslandPill.qml', rosapowerpill)

def rosapowersources(s):
    s = add_import(s, 'import qs.services as QsSvc')
    if 'YEMI-Shell: power' not in s:
        a = s.index('    property int lastPower: -1\n')
        b = s.index('        function onLowChanged() {', a)
        b = s.index('\n    }\n', b) + len('\n    }\n')
        s = s[:a] + (
            '    // YEMI-Shell: power: plugging in, unplugging, full and the low warnings come from PowerAlerts\n'
            '    Connections {\n'
            '        target: QsSvc.PowerAlerts\n'
            '        function onPlugChanged(plugged) {\n'
            '            const pw = QsSvc.PowerAlerts;\n'
            '            if (plugged) src.hub.poured(pw.pct / 100);\n'
            '            src.hub.flash("power", "", pw.pct + "%", pw.pct / 100, true);\n'
            '        }\n'
            '        function onFullyCharged() {\n'
            '            const pw = QsSvc.PowerAlerts;\n'
            '            src.hub.flash("power", "", pw.pct + "%", 1, true);\n'
            '        }\n'
            '        function onWarn(step) {\n'
            '            const pw = QsSvc.PowerAlerts;\n'
            '            src.hub.flash("low", "", pw.pct + "%", pw.pct / 100, true);\n'
            '        }\n'
            '    }\n') + s[b:]
    s = s.replace('        src.lastPower = Power.plugged ? 1 : 0;\n', '')
    return s

patch('rosa/overlays/IslandSources.qml', rosapowersources)

def rosapowerisland(s):
    if 'YEMI-Shell: power' not in s:
        old = '        if (Jarvis.active)\n            return "jarvis";\n'
        assert s.count(old) == 1, 'kind'
        s = s.replace(old, '        if (QsSvc.PowerAlerts.critical) // YEMI-Shell: power: 5 % holds the low card\n            return "low";\n' + old)
        old = '        interval: root.flashKind === "notif" ? SettingsPreferences.notifications.duration : IslandConfig.s("dwellMs")\n'
        assert s.count(old) == 1, 'flashLife'
        s = s.replace(old, '        interval: root.flashKind === "notif" ? SettingsPreferences.notifications.duration : root.flashKind === "low" ? QsSvc.PowerAlerts.lowMs : IslandConfig.s("dwellMs")\n')
    return s

patch('rosa/overlays/Island.qml', rosapowerisland)

if os.path.exists(os.path.join(QI, 'rosa/overlays/cards/PowerCard.qml')):
    os.remove(os.path.join(QI, 'rosa/overlays/cards/PowerCard.qml'))
    print('removed rosa/overlays/cards/PowerCard.qml')

# Owner, 2026-12-24 (recording): as a low card ended, rosa's pill content (its bell mark) flashed in the
# middle for a moment. It stays hidden for "low" flashes too.
def rosapowerlowclean(s):
    old = '&& pill.flashKind !== "power" && powerStrip.opacity < 0.02'
    if s.count(old) == 1 and 'pill.flashKind !== "low"' not in s:
        s = s.replace(old, '&& pill.flashKind !== "power" && pill.flashKind !== "low" && powerStrip.opacity < 0.02')
    return s

patch('rosa/overlays/IslandPill.qml', rosapowerlowclean)

# Owner, 2026-12-24: no border line around the island for power (rosa drew its edge, and a ring flashing
# out on plug-in, in green while charging). The power strip and the low card show on plain black.
def rosapowernoedge(s):
    if 'YEMI-Shell: power no edge' not in s:
        old = '            strokeAlpha: win.droppyCompact ? 0 : win.edgeAlpha\n'
        assert s.count(old) == 1, 'stroke'
        s = s.replace(old, '            strokeAlpha: win.droppyCompact || win.powerQuiet ? 0 : win.edgeAlpha // YEMI-Shell: power no edge\n')
        old = '                border.color: Colors.alpha(win.tint, win.edgeAlpha)\n'
        assert s.count(old) == 1, 'edge'
        s = s.replace(old, '                border.color: Colors.alpha(win.tint, win.powerQuiet ? 0 : win.edgeAlpha)\n')
        old = ('            border.color: Colors.alpha(win.tint, 0.9)\n            opacity: 0\n'
               '            visible: win.wideKind!=="media" && !win.droppyCompact && (opacity > 0.01)\n')
        assert s.count(old) == 1, 'ring'
        s = s.replace(old, old.replace('!win.droppyCompact && (opacity', '!win.droppyCompact && !win.powerQuiet && (opacity'))
        old = 'visible: win.wideKind!=="media" && !win.droppyCompact && IslandConfig.s("glow") && aura.power > 0.005'
        assert s.count(old) == 1, 'aura'
        s = s.replace(old, 'visible: win.wideKind!=="media" && !win.droppyCompact && !win.powerQuiet && IslandConfig.s("glow") && aura.power > 0.005')
        old = '    readonly property real edgeAlpha:\n'
        assert s.count(old) == 1, 'edgeAlpha'
        s = s.replace(old, '    readonly property bool powerQuiet: win.hub.kind === "power" || win.hub.kind === "low"\n' + old)
    return s

patch('rosa/overlays/IslandWindow.qml', rosapowernoedge)

# Owner, 2026-12-24 (recording after the edge fix): rosa still drew a green charge line round the island
# (its "rim", the battery level along the outline) and coloured its trails and borders green for power.
# Power and low take rosa's neutral outline colour, and the rim leaves power out.
def rosapowerneutral(s):
    if 'YEMI-Shell: power neutral' not in s:
        old = ('        case "power":  return win.hub.charging ? Colors.good\n'
               '                            : (win.hub.batteryPct <= 15 ? Colors.bad\n'
               '                                                     : Colors.accent);\n')
        assert s.count(old) == 1, 'power tint'
        s = s.replace(old, '        case "power":\n        case "low":    return Colors.outline; // YEMI-Shell: power neutral\n')
        old = '        case "peri":\n        case "power":\n            return win.hub.flashFraction;\n'
        assert s.count(old) == 1, 'rim'
        s = s.replace(old, '        case "peri":\n            return win.hub.flashFraction;\n')
    return s

patch('rosa/overlays/IslandWindow.qml', rosapowerneutral)

# Owner, 2026-12-24 ("test everything and video"): `qs ipc call island open stats` (and calendar, and the
# keys routed to them) open the owner's Stats and Calendar cards on the NotchBar dashboard, not
# YEMI SHELL's old performance page and rosa's calendar panel (yemi/RosaBridge sends the view).
def shelfviewrequest(s):
    if 'yemiViewRequest' not in s:
        old = ' property bool yemiDashboardOpen:false\n'
        assert s.count(old) == 1, 'yemiDashboardOpen'
        s = s.replace(old, old + ' // YEMI-Shell: a NotchBar card to show ("home", "stats", "calendar"), from yemi/RosaBridge\n property string yemiViewRequest:""\n')
    return s

patch('services/ShelfState.qml', shelfviewrequest)

def rosaviewrequest(s):
    if 'onYemiViewRequestChanged' not in s:
        old = '    Connections{target:ShelfState;function onReveal(page){panel.selectPage(page)}'
        assert s.count(old) == 1, 'reveal'
        s = s.replace(old, '    // YEMI-Shell: a NotchBar card asked for by yemi/RosaBridge (ipc island open stats / calendar)\n'
                           '    Connections{target:ShelfState;function onYemiViewRequestChanged(){if(ShelfState.yemiViewRequest)panel.notchGo(0,ShelfState.yemiViewRequest)}}\n' + old)
    return s

patch('rosa/overlays/IslandDashboard.qml', rosaviewrequest)


# Owner, 2026-12-24: the island's Bluetooth strip (qi/yemi/notchbt/, services/BtEvents.qml). A device
# connecting or leaving shows the slim strip in the small pill: its icon, name and "Connected" /
# "Disconnected", the owner's bar battery and the % (Left, Right, Case for earbuds that report them). No
# wide card, no green border. Rosa's Bluetooth card (BtCard.qml), its activity-layer version and its own
# connect watcher go.
def rosabtactivity(s):
    old = "'power','low' /* YEMI-Shell: power */]"
    if 'YEMI-Shell: bt' not in s:
        assert s.count(old) == 1, 'supported'
        s = s.replace(old, "'power','low' /* YEMI-Shell: power */,'bt' /* YEMI-Shell: bt */]")
    return s

patch('island-shelf/ActivityData.qml', rosabtactivity)

def rosabtwindow(s):
    if 'YEMI-Shell: bt' not in s:
        old = '        || win.hub.kind === "bt" || win.hub.kind === "peri"\n'
        assert s.count(old) == 1, 'bigEvent bt'
        s = s.replace(old, '        || win.hub.kind === "peri" // YEMI-Shell: bt: the Bluetooth strip stays small\n')
        old = '        case "bt":     return win.hub.btOn ? Colors.good : Colors.fgDim;\n'
        assert s.count(old) == 1, 'bt tint'
        s = s.replace(old, '        case "bt":     return Colors.outline;\n')
        old = 'readonly property bool powerQuiet: win.hub.kind === "power" || win.hub.kind === "low"'
        assert s.count(old) == 1, 'quiet'
        s = s.replace(old, old + ' || win.hub.kind === "bt"')
    return s

patch('rosa/overlays/IslandWindow.qml', rosabtwindow)

def rosabtbody(s):
    if 'YEMI-Shell: bt' not in s:
        old = '            case "bt":     return btCard;\n'
        assert s.count(old) == 1, 'bt case'
        s = s.replace(old, '            // YEMI-Shell: bt: no Bluetooth card (the strip in the small pill)\n')
        old = ('    Component {\n        id: btCard\n'
               '        BtCard { tint: body.tint; demo: body.demo; glyph: body.glyph; headline: body.headline }\n    }\n')
        assert s.count(old) == 1, 'bt component'
        s = s.replace(old, '')
    return s

patch('rosa/overlays/IslandBody.qml', rosabtbody)

def rosabtsources(s):
    if 'YEMI-Shell: bt' not in s:
        a = s.index('    property int lastBt: -1\n')
        b = s.index('    function periFlash() {', a)
        s = s[:a] + (
            '    // YEMI-Shell: bt: a device connecting or leaving comes from BtEvents (it knows which one)\n'
            '    Connections {\n'
            '        target: QsSvc.BtEvents\n'
            '        function onChanged(on) {\n'
            '            src.hub.btOn = on;\n'
            '            const d = QsSvc.BtEvents.last;\n'
            '            src.hub.flash("bt", "", d ? d.name : "", -1, true);\n'
            '        }\n'
            '    }\n\n') + s[b:]
    return s

patch('rosa/overlays/IslandSources.qml', rosabtsources)

def rosabtpill(s):
    if 'YEMI-Shell: rest faces away' in s: return s
    s = add_import(s, 'import "../../yemi/notchbt" as NotchBt')
    s = add_import(s, 'import "../../yemi/notchbt/notchbt.js" as NotchBtJs')
    s = add_import(s, 'import qs.services as QsSvcBt')
    if 'YEMI-Shell: bt strip' not in s:
        old = '        if (pill.flashKind === "power") // YEMI-Shell: power strip: the split notch\'s width\n'
        assert s.count(old) == 1, 'eventW'
        s = s.replace(old, '        if (pill.flashKind === "bt") // YEMI-Shell: bt strip: the device strip\'s width\n'
                           '            return NotchBtJs.stripWidth(QsSvcBt.BtEvents.last) - 24;\n' + old)
        old = '&& pill.flashKind !== "low" && powerStrip.opacity < 0.02'
        assert s.count(old) == 1, 'middle'
        s = s.replace(old, old + ' && pill.flashKind !== "bt" && btStrip.opacity < 0.02')
        old = '        Item {   // YEMI-Shell: power strip: the split notch, revealed as the island widens\n'
        assert s.count(old) == 1, 'power wrapper'
        s = s.replace(old,
            '        Item {   // YEMI-Shell: bt strip: the device strip, revealed as the island widens\n'
            '            anchors.fill: parent\n'
            '            clip: true\n'
            '            visible: btStrip.opacity > 0.01\n'
            '            NotchBt.BtStrip {\n'
            '                id: btStrip\n'
            '                anchors.centerIn: parent\n'
            '                width: NotchBtJs.stripWidth(QsSvcBt.BtEvents.last) - 22; height: parent.height\n'
            '                active: pill.flashKind === "bt"\n'
            '                opacity: active && pill.width > 160 ? 1 : 0\n'
            '                Behavior on opacity { NumberAnimation { duration: 220; easing.type: Easing.OutCubic } }\n'
            '            }\n'
            '        }\n\n' + old)
    return s

patch('rosa/overlays/IslandPill.qml', rosabtpill)

if os.path.exists(os.path.join(QI, 'rosa/overlays/cards/BtCard.qml')):
    os.remove(os.path.join(QI, 'rosa/overlays/cards/BtCard.qml'))
    print('removed rosa/overlays/cards/BtCard.qml')


# Owner, 2026-12-24: the island's Wi-Fi strip (qi/yemi/notchwifi/, services/NetEvents.qml, scripts/net-probe.py):
# joined / switched / lost, a cable, VPN on and off, no internet, a sign-in page, a weak signal, a metered link,
# all in one slim strip in the small pill (no wide card, no coloured border); no internet and sign-in stay
# until fixed. Rosa's Wi-Fi and VPN cards (NetCard.qml, VpnCard.qml), their activity-layer versions and its own
# flashes go; its network watch now feeds NetEvents.
def rosanetactivity(s):
    old = "'bt' /* YEMI-Shell: bt */]"
    if 'YEMI-Shell: net' not in s:
        assert s.count(old) == 1, 'supported'
        s = s.replace(old, "'bt' /* YEMI-Shell: bt */,'net','vpn' /* YEMI-Shell: net */]")
    return s

patch('island-shelf/ActivityData.qml', rosanetactivity)

def rosanetwindow(s):
    if 'YEMI-Shell: net' not in s:
        old = '        || win.hub.kind === "net" || win.hub.kind === "vpn"\n        || (win.hub.kind === "clip"'
        assert s.count(old) == 1, 'bigEvent net'
        s = s.replace(old, '        // YEMI-Shell: net: the Wi-Fi strip stays small\n        || (win.hub.kind === "clip"')
        old = ('        case "vpn":    return Vpn.up ? Colors.good : Colors.fgDim;\n'
               '        case "net":    return Network.online ? Colors.accentAlt\n'
               '                                                : Colors.fgDim;\n')
        assert s.count(old) == 1, 'net tint'
        s = s.replace(old, '        case "vpn":\n        case "net":    return Colors.outline;\n')
        old = ' || win.hub.kind === "bt"'
        assert s.count(old) == 1, 'quiet'
        s = s.replace(old, ' || win.hub.kind === "bt" || win.hub.kind === "net" || win.hub.kind === "vpn"')
    return s

patch('rosa/overlays/IslandWindow.qml', rosanetwindow)

def rosanetbody(s):
    if 'YEMI-Shell: net' not in s:
        old = '            case "net":    return netCard;\n            case "vpn":    return vpnCard;\n'
        assert s.count(old) == 1, 'net case'
        s = s.replace(old, '            // YEMI-Shell: net: no Wi-Fi or VPN card (the strip in the small pill)\n')
        old = ('    Component { id: netCard;    NetCard    { tint: body.tint; headline: body.headline } }\n'
               '    Component { id: vpnCard;    VpnCard    { tint: body.tint } }\n')
        assert s.count(old) == 1, 'net components'
        s = s.replace(old, '')
    return s

patch('rosa/overlays/IslandBody.qml', rosanetbody)

def rosanetsources(s):
    if 'YEMI-Shell: net' not in s:
        a = s.index('    function netMoved() {')
        b = s.index('\n    }\n', a) + len('\n    }\n')
        s = s[:a] + (
            '    // YEMI-Shell: net: the change goes to NetEvents (it adds the internet check, signal, band...);\n'
            '    // the island shows its strip whenever NetEvents speaks\n'
            '    function netMoved() {\n'
            '        const now = Network.wired ? "\\u0001" + Network.wiredName\n'
            '                  : Network.connected ? Network.ssid : "";\n'
            '        if (now === src.lastSsid)\n'
            '            return;\n'
            '        const was = src.lastSsid;\n'
            '        src.lastSsid = now;\n'
            '        if (!Network.primed)\n'
            '            return;\n'
            '        QsSvc.NetEvents.moved(Network.wired ? "" : now, was.charAt(0) === "\\u0001" ? "" : was,\n'
            '                              Network.wired, Network.wiredName);\n'
            '    }\n'
            '    Connections {\n'
            '        target: QsSvc.NetEvents\n'
            '        function onChanged() {\n'
            '            const e = QsSvc.NetEvents.last;\n'
            '            src.hub.flash("net", "", e ? e.name : "", -1, true);\n'
            '        }\n'
            '    }\n') + s[b:]
        old = s[s.index('            src.hub.flash("vpn", Vpn.up ? '):]
        old = old[:old.index('-1);\n') + len('-1);\n')]
        s = s.replace(old, '            QsSvc.NetEvents.vpn(Vpn.up, Vpn.iface); // YEMI-Shell: net: the VPN in the Wi-Fi strip\n')
    return s

patch('rosa/overlays/IslandSources.qml', rosanetsources)

def rosanetpill(s):
    if 'YEMI-Shell: rest faces away' in s: return s
    s = add_import(s, 'import "../../yemi/notchwifi" as NotchWifi')
    s = add_import(s, 'import "../../yemi/notchwifi/notchwifi.js" as NotchWifiJs')
    if 'YEMI-Shell: net strip' not in s:
        old = '    readonly property real eventW: {\n        if (!pill.flashing)\n            return 0;\n'
        assert s.count(old) == 1, 'eventW'
        s = s.replace(old,
            '    // YEMI-Shell: net strip: no internet / sign-in stays on the resting island until fixed\n'
            '    readonly property bool netHeld: QsSvcBt.NetEvents.holding && pill.flashKind === "" && (pill.kind === "clock" || pill.kind === "")\n'
            '    readonly property real netW: NotchWifiJs.stripWidth(QsSvcBt.NetEvents.last, QsSvcBt.StatsHistory.today.rx + QsSvcBt.StatsHistory.today.tx)\n'
            '    readonly property real eventW: {\n'
            '        if (pill.netHeld)\n            return pill.netW - 24;\n'
            '        if (!pill.flashing)\n            return 0;\n'
            '        if (pill.flashKind === "net")\n            return pill.netW - 24;\n')
        old = ' && pill.flashKind !== "bt" && btStrip.opacity < 0.02'
        assert s.count(old) == 1, 'middle'
        s = s.replace(old, old + ' && pill.flashKind !== "net" && !pill.netHeld && netStrip.opacity < 0.02')
        old = '        Item {   // YEMI-Shell: bt strip: the device strip, revealed as the island widens\n'
        assert s.count(old) == 1, 'bt wrapper'
        s = s.replace(old,
            '        Item {   // YEMI-Shell: net strip: the Wi-Fi strip, revealed as the island widens\n'
            '            anchors.fill: parent\n'
            '            clip: true\n'
            '            visible: netStrip.opacity > 0.01\n'
            '            NotchWifi.NetStrip {\n'
            '                id: netStrip\n'
            '                anchors.centerIn: parent\n'
            '                width: pill.netW - 22; height: parent.height\n'
            '                active: pill.flashKind === "net" || pill.netHeld\n'
            '                opacity: active && pill.width > 160 ? 1 : 0\n'
            '                Behavior on opacity { NumberAnimation { duration: 220; easing.type: Easing.OutCubic } }\n'
            '            }\n'
            '        }\n\n' + old)
    return s

patch('rosa/overlays/IslandPill.qml', rosanetpill)

for _old in ('rosa/overlays/cards/NetCard.qml', 'rosa/overlays/cards/VpnCard.qml'):
    if os.path.exists(os.path.join(QI, _old)):
        os.remove(os.path.join(QI, _old))
        print('removed', _old)


# Owner, 2026-12-24 ("the card I created, remove rosa's own so I don't have a duplicate"): the owner's
# Home, Stats and Calendar cards are the only ones. YEMI SHELL's old Home (HomeEditor) and performance page
# (ShelfStats) and rosa's system-rings, processes and calendar panels go; whatever asked for them opens the
# owner's cards on the NotchBar dashboard instead.
def onlyownerdashboard(s):
    if 'YEMI-Shell: one Home' not in s:
        old = '(QsSingletons.Flags.islandDashboard ? notchHome:overview)'
        assert s.count(old) == 1, 'page list'
        s = s.replace(old, 'notchHome /* YEMI-Shell: one Home */')
        old = '    Component {id:overview;HomeEditor{onOpenPage:page=>panel.selectPage(page)}}\n'
        assert s.count(old) == 1, 'overview'
        s = s.replace(old, '')
        old = '    Component{id:performance;ShelfStats{}}\n'
        assert s.count(old) == 1, 'performance'
        s = s.replace(old, '    Component{id:performance;Item{}} // YEMI-Shell: one Stats (the owner\'s card; selectPage(2) opens it)\n')
        old = '    function selectPage(index) {\n        if(index<0 || index>14)return;\n'
        assert s.count(old) == 1, 'selectPage'
        s = s.replace(old, '    function selectPage(index) {\n        if(index<0 || index>14)return;\n'
                           '        if(index===2){notchGo(0,"stats");return} // YEMI-Shell: one Stats\n')
    return s

patch('rosa/overlays/IslandDashboard.qml', onlyownerdashboard)

def onlyownershelfhome(s):
    old = ' Component{id:stats;ShelfStats{}}\n'
    if s.count(old) == 1:
        s = s.replace(old, ' Component{id:stats;Item{}} // YEMI-Shell: one Stats (the owner\'s card)\n')
    return s

patch('island-shelf/ShelfHome.qml', onlyownershelfhome)

def onlyownerpanels(s):
    if 'YEMI-Shell: one Stats and Calendar' not in s:
        old = ('        var loader = ({system:systemPanel,processes:processesPanel,calendar:calendarPanel,timers:timerPanel})[name]\n')
        assert s.count(old) == 1, 'openPanel'
        s = s.replace(old,
            '        // YEMI-Shell: one Stats and Calendar: the owner\'s cards on the NotchBar dashboard\n'
            '        if (name === "system" || name === "processes" || name === "calendar") {\n'
            '            if (root.locked) return false\n'
            '            ShelfState.yemiViewRequest = ""\n'
            '            ShelfState.yemiViewRequest = name === "calendar" ? "calendar" : "stats"\n'
            '            ShelfState.reveal(0)\n'
            '            return true\n'
            '        }\n'
            '        var loader = ({timers:timerPanel})[name]\n')
        old = '        for (var loader of [systemPanel, processesPanel, calendarPanel, timerPanel])\n'
        assert s.count(old) == 1, 'closeAuxiliary'
        s = s.replace(old, '        for (var loader of [timerPanel])\n')
        a = s.index('    Timer {\n        id: systemPanelCloseDelay\n')
        b = s.index('    LazyLoader { id:timerPanel;')
        s = s[:a] + s[b:]
        old = ('        function onSysOpen() {\n'
               '            if (systemPanel.active && systemPanel.item && systemPanel.item.shown) {\n'
               '                systemPanel.item.close()\n'
               '            } else {\n'
               '                root.openPanel("system")\n'
               '            }\n'
               '        }\n')
        assert s.count(old) == 1, 'sysOpen'
        s = s.replace(old, '        function onSysOpen() { root.openPanel("system") }\n')
        old = '        function onCalendarAt(ms) { root.openPanel("calendar");Qt.callLater(function(){if(calendarPanel.item)calendarPanel.item.select(new Date(ms))}) }\n'
        assert s.count(old) == 1, 'calendarAt'
        s = s.replace(old, '        function onCalendarAt(ms) { root.openPanel("calendar") }\n')
    return s

patch('RosaIntegration.qml', onlyownerpanels)

for _old in ('island-shelf/HomeEditor.qml', 'island-shelf/ShelfStats.qml', 'rosa/panels/SysRings.qml',
             'rosa/panels/Procs.qml', 'rosa/panels/Calendar.qml'):
    if os.path.exists(os.path.join(QI, _old)):
        os.remove(os.path.join(QI, _old))
        print('removed', _old)

def rosawidgetstrip(s):
    # The widget strip (owner, 2026-12-24: Toppnotch's card layout): a NotchHome view ("widgets") whose
    # width follows its cards, with its own tab row in the icon bar under the island: Home, Widgets,
    # Music, Calendar, Clipboard, then Edit and Add (services/WidgetStrip.qml). Rosa's widget grid
    # (page 8) is the Command Center in the main row.
    s = add_import(s, 'import "../../../services" as QsSvc')
    old = 'NHJ.viewSize(panel.notchView,panel.notchScale)'
    if s.count(old):
        s = s.replace(old, 'NHJ.viewSize(panel.notchView,panel.notchScale,QsSvc.WidgetStrip.layout.width)')
    old = '        timers: Timers } }\n'
    if 'onPageRequested: page => panel.selectPage(page)' not in s:
        assert s.count(old) == 1, 'notchHome component'
        s = s.replace(old, '        timers: Timers\n'
                           '        // YEMI-Shell: widget strip: a card opens its rosa page\n'
                           '        onPageRequested: page => panel.selectPage(page) } }\n')
    if 'YEMI-Shell: widget strip tab row' not in s:
        old = ('                model: [\n'
               '                    {key:"home",page:0,view:"home",icon:"home",label:"Home"},\n'
               '                    {key:"music",page:3,view:"",icon:"music",label:"Music"},\n'
               '                    {key:"calendar",page:0,view:"calendar",icon:"calender",label:"Calendar"},\n'
               '                    {key:"notifications",page:4,view:"",icon:"bell",label:"Notifications"},\n'
               '                    {key:"tray",page:6,view:"",icon:"inbox",label:"File tray"},\n'
               '                    {key:"clipboard",page:7,view:"",icon:"clipboard",label:"Clipboard"},\n'
               '                    {key:"widgets",page:8,view:"",icon:"grid",label:"Widgets"}]\n')
        assert s.count(old) == 1, 'nav model'
        s = s.replace(old,
               '                // YEMI-Shell: widget strip tab row: the strip has its own row (owner, 2026-12-24)\n'
               '                model: panel.notchView==="widgets" && panel.page===0 ? [\n'
               '                    {key:"home",page:0,view:"home",icon:"home",label:"Home"},\n'
               '                    {key:"strip",page:0,view:"widgets",icon:"layout",label:"Widgets"},\n'
               '                    {key:"music",page:3,view:"",icon:"music",label:"Music"},\n'
               '                    {key:"calendar",page:0,view:"calendar",icon:"calender",label:"Calendar"},\n'
               '                    {key:"clipboard",page:7,view:"",icon:"clipboard",label:"Clipboard"},\n'
               '                    {key:"edit",page:-1,view:"",icon:"edit-2",label:"Edit",action:"edit"},\n'
               '                    {key:"add",page:-1,view:"",icon:"plus",label:"Add",action:"add"}] : [\n'
               '                    {key:"home",page:0,view:"home",icon:"home",label:"Home"},\n'
               '                    {key:"strip",page:0,view:"widgets",icon:"layout",label:"Widgets"},\n'
               '                    {key:"music",page:3,view:"",icon:"music",label:"Music"},\n'
               '                    {key:"calendar",page:0,view:"calendar",icon:"calender",label:"Calendar"},\n'
               '                    {key:"notifications",page:4,view:"",icon:"bell",label:"Notifications"},\n'
               '                    {key:"tray",page:6,view:"",icon:"inbox",label:"File tray"},\n'
               '                    {key:"clipboard",page:7,view:"",icon:"clipboard",label:"Clipboard"},\n'
               '                    {key:"widgets",page:8,view:"",icon:"grid",label:"Command Center"}]\n')
        old = '                    readonly property bool here: panel.page===modelData.page && (modelData.page!==0 || (panel.notchView==="stats" ? modelData.view==="home" : panel.notchView===modelData.view))\n'
        assert s.count(old) == 1, 'nav here'
        s = s.replace(old,
               '                    readonly property bool here: modelData.action ? (modelData.action==="edit" ? QsSvc.WidgetStrip.editing : QsSvc.WidgetStrip.adding)\n'
               '                        : panel.page===modelData.page && (modelData.page!==0 || (panel.notchView==="stats" ? modelData.view==="home" : panel.notchView===modelData.view))\n')
        old = '                    icon: "notch/"+modelData.icon+".svg"; text: here ? modelData.label : ""\n'
        assert s.count(old) == 1, 'nav text'
        s = s.replace(old, '                    icon: "notch/"+modelData.icon+".svg"; text: here ? (modelData.action==="edit" ? "Done" : modelData.label) : ""\n')
        old = '                    onClicked: panel.notchGo(modelData.page, modelData.view)\n'
        assert s.count(old) == 1, 'nav click'
        s = s.replace(old,
               '                    onClicked: modelData.action==="edit" ? QsSvc.WidgetStrip.toggleEdit()\n'
               '                             : modelData.action==="add" ? QsSvc.WidgetStrip.toggleAdd()\n'
               '                             : panel.notchGo(modelData.page, modelData.view)\n')
    return s

patch('rosa/overlays/IslandDashboard.qml', rosawidgetstrip)

def rosawidgetgrey(s):
    # The widget strip on a grey island (owner, 2026-12-24, look C: the deep-pop cards' shadows need a
    # grey ground; the black comes back with the final polish): grey (#17181b) while the strip shows, a faint light
    # from the top, and back to black for every other card.
    if 'YEMI-Shell: widget strip grey' not in s:
        old = '        color: QsSingletons.Flags.islandDashboard || IslandConfig.s("shelfMaterial")==="black"'
        assert s.count(old) == 1, 'body colour'
        s = s.replace(old, '        // YEMI-Shell: widget strip grey\n'
                           '        color: QsSingletons.Flags.islandDashboard && panel.page===0 && panel.notchView==="widgets" ? "#ff17181b"\n'
                           '             : QsSingletons.Flags.islandDashboard || IslandConfig.s("shelfMaterial")==="black"')
        old = '        border.color: "#12ffffff"\n'
        assert s.count(old) == 1, 'body border'
        s = s.replace(old, old +
            '        Behavior on color { ColorAnimation { duration: SettingsPreferences.accessibility.reduceMotion ? 0 : 220 } }\n'
            '        Rectangle { anchors.fill: parent; radius: body.radius; visible: opacity > 0.01; opacity: QsSingletons.Flags.islandDashboard && panel.page===0 && panel.notchView==="widgets" ? 1 : 0\n'
            '            Behavior on opacity { NumberAnimation { duration: 220 } }\n'
            '            gradient: Gradient { GradientStop { position: 0; color: "#0dffffff" } GradientStop { position: 1; color: "#00ffffff" } } }\n')
    return s

patch('rosa/overlays/IslandDashboard.qml', rosawidgetgrey)

def rosawidgetcorners(s):
    # The island behind the widget strip is a rectangle with rounded corners, like its cards, not a pill
    # (owner, 2026-12-24: "the main card itself is too round").
    old = '        radius: panel.page===3 ? Math.min(32,height/2):Math.min(52,height/2)\n'
    if 'YEMI-Shell: widget strip corners' not in s:
        assert s.count(old) == 1, 'body radius'
        s = s.replace(old, '        // YEMI-Shell: widget strip corners\n'
                           '        radius: panel.page===3 ? Math.min(32,height/2)\n'
                           '              : QsSingletons.Flags.islandDashboard && panel.page===0 && panel.notchView==="widgets" ? Math.min(30,height/2)\n'
                           '              : Math.min(52,height/2)\n')
    return s

patch('rosa/overlays/IslandDashboard.qml', rosawidgetcorners)

def rosaliftviews(s):
    # The grey island and smaller corners follow every view redesigned in the one design, not just the
    # widget strip (notchhome.js liftView; owner 2026-12-24: "the entire island should be one design").
    return s.replace('panel.page===0 && panel.notchView==="widgets"', 'panel.page===0 && NHJ.liftView(panel.notchView)')

patch('rosa/overlays/IslandDashboard.qml', rosaliftviews)

def rosamusiclift(s):
    # The Music page (rosa's page 3) in the one design too: the grey island behind its artwork and player
    # cards (owner, 2026-12-25, music layout B).
    old = 'panel.page===0 && NHJ.liftView(panel.notchView)'
    if 'NHJ.liftView(panel.notchView) || panel.page===3' not in s:
        s = s.replace(old, '(panel.page===0 && NHJ.liftView(panel.notchView) || panel.page===3)')
    return s

patch('rosa/overlays/IslandDashboard.qml', rosamusiclift)

def rosapopgrey(s):
    # The pop-ups in the one design (owner, 2026-12-25, look A "grey strip"): while volume / brightness,
    # power, low battery, Bluetooth, Wi-Fi or VPN show, the notch turns the island's grey (fading from black
    # as it grows, back to black as it folds); their icons sit on raised keys (qi/yemi/notch*).
    old = ('    readonly property color bodyColor:\n'
           '        (win.droppyCompact || IslandConfig.s("black")) ? Qt.rgba(0, 0, 0, 1) : Colors.bg\n')
    if 'YEMI-Shell: pop-ups grey' not in s:
        assert s.count(old) == 1, 'bodyColor'
        s = s.replace(old,
            '    // YEMI-Shell: pop-ups grey\n'
            '    readonly property bool liftPop: win.powerQuiet || win.hub.kind === "osd"\n'
            '    property color bodyColor: win.liftPop ? "#ff1c1d21"\n'
            '        : (win.droppyCompact || IslandConfig.s("black")) ? Qt.rgba(0, 0, 0, 1) : Colors.bg\n'
            '    Behavior on bodyColor { ColorAnimation { duration: 220 } }\n')
    return s

patch('rosa/overlays/IslandWindow.qml', rosapopgrey)

def rosapopheight(s):
    # The pop-ups' notch grows to 40 px tall while they show (owner, 2026-12-25: "the cards aren't fitted";
    # the raised keys and lifted pills need room above and below); the resting island keeps its own height.
    old = '        readonly property int pillH: IslandConfig.s("pillHeight")\n'
    if 'YEMI-Shell: pop-ups taller' not in s:
        assert s.count(old) == 1, 'pillH'
        s = s.replace(old,
            '        // YEMI-Shell: pop-ups taller\n'
            '        property real pillH: win.liftPop ? Math.max(IslandConfig.s("pillHeight"), 40) : IslandConfig.s("pillHeight")\n'
            '        Behavior on pillH { NumberAnimation { duration: 200; easing.type: Easing.OutCubic } }\n')
    return s

patch('rosa/overlays/IslandWindow.qml', rosapopheight)

def rosapowerroom(s):
    # The charging strip has room for its bolt key, the percentage and the charge pill (2026-12-25).
    if 'YEMI-Shell: power strip room' not in s:
        old = '        if (pill.flashKind === "power") // YEMI-Shell: power strip: the split notch\'s width\n            return 140;\n'
        assert s.count(old) == 1, 'power eventW'
        s = s.replace(old, '        if (pill.flashKind === "power") // YEMI-Shell: power strip room\n            return 172;\n')
        old = '                width: 142; height: parent.height\n                active: pill.flashKind === "power"\n'
        assert s.count(old) == 1, 'power strip width'
        s = s.replace(old, '                width: 174; height: parent.height\n                active: pill.flashKind === "power"\n')
    return s

patch('rosa/overlays/IslandPill.qml', rosapowerroom)

def rosanotchmergedash(s):
    # Notch mode (owner, 2026-12-25: "the notch is supposed to merge with the top of the screen"): the grey
    # island's light layer keeps square top corners like the body, and rosa's wings (the flares into the
    # screen edge) take the island's own colour instead of black.
    old = 'Rectangle { anchors.fill: parent; radius: body.radius; visible: opacity > 0.01;'
    if s.count(old) == 1:
        s = s.replace(old, 'Rectangle { anchors.fill: parent; radius: body.radius; topLeftRadius: panel.attachedNotch ? 0 : radius; topRightRadius: panel.attachedNotch ? 0 : radius; visible: opacity > 0.01;')
    old = '        ShapePath{strokeWidth:-1;fillColor:"black";startX:0;startY:0\n            PathQuad{x:29;y:28;controlX:28;controlY:0}'
    if s.count(old) == 1:
        s = s.replace(old, '        ShapePath{strokeWidth:-1;fillColor:body.color /* YEMI-Shell: notch merge */;startX:0;startY:0\n            PathQuad{x:29;y:28;controlX:28;controlY:0}')
    # the wings match the island's top edge, which carries the grey island's faint light layer
    old = 'fillColor:body.color /* YEMI-Shell: notch merge */'
    if s.count(old) == 1:
        s = s.replace(old, 'fillColor:Qt.tint(body.color, QsSingletons.Flags.islandDashboard && (panel.page===0 && NHJ.liftView(panel.notchView) || panel.page===3) ? "#0dffffff" : "#00000000") /* YEMI-Shell: notch merge */')
    return s

patch('rosa/overlays/IslandDashboard.qml', rosanotchmergedash)

def rosanotchmergepop(s):
    # No coloured outline round any pop-up (volume too), so the notch stays one piece with the screen top.
    return s.replace('win.powerQuiet ? 0 : win.edgeAlpha', 'win.liftPop ? 0 : win.edgeAlpha')

patch('rosa/overlays/IslandWindow.qml', rosanotchmergepop)

def rosabridgewidgets(s):
    old = 'readonly property var views: ({ overview: "home", home: "home", stats: "stats", calendar: "calendar" })'
    if s.count(old) == 1:
        s = s.replace(old, 'readonly property var views: ({ overview: "home", home: "home", stats: "stats", calendar: "calendar", widgets: "widgets" })')
    return s

patch('yemi/RosaBridge.qml', rosabridgewidgets)

def rosaextensions(s):
    # The Extensions page (owner, 2026-12-25) in place of rosa's Command Center (page 8, WidgetLibrary): a
    # sliding row of big 3D app icons in the Droppy style, each opening a small tool (qi/yemi/extensions).
    # The page takes the row's size, sits on the grey island like every redesigned page, and its tab is
    # called Extensions.
    s = add_import(s, 'import "../../yemi/extensions" as Ext')
    if 'YEMI-Shell: Extensions page' not in s:
        old = 'Component {id:library;WidgetLibrary{onOpenPage:page=>panel.selectPage(page);onOpenWidget:key=>{panel.detailWidget=key;panel.selectPage(13)}}}'
        assert s.count(old) == 1, 'library component'
        s = s.replace(old,
            'Component {id:library; /* YEMI-Shell: Extensions page */ Ext.Extensions{\n'
            '        u:1\n'
            '        onWantSizeChanged:{panel.extWidth=wantSize.width;panel.extHeight=wantSize.height}\n'
            '        Component.onCompleted:{panel.extWidth=wantSize.width;panel.extHeight=wantSize.height}\n'
            '        onOpenPage:page=>panel.selectPage(page)\n'
            '        onCloseIsland:ShelfState.closeRequested()\n'
            '        onAction:key=>{ShelfState.closeRequested();if(key==="emoji")EmojiState.toggle(true);else if(key==="settings")SettingsLauncher.open("")}\n'
            '    }}')
        old = '    property int musicWidth: 444\n'
        assert s.count(old) == 1, 'musicWidth'
        s = s.replace(old, old + '    property int extWidth: 688   // YEMI-Shell: Extensions page size (extensions.js size)\n    property int extHeight: 140\n')
        assert s.count('8:1000,') == 2, '8:1000'
        s = s.replace('8:1000,', '8:panel.extWidth,')
        for old, new in (('panel.page===8 ? Math.min(output.height-80,ShelfState.editing ? 440:310)', 'panel.page===8 ? panel.extHeight'),
                         ('index===8 ? Math.min(output.height-80,ShelfState.editing ? 440:310)', 'index===8 ? panel.extHeight')):
            assert s.count(old) == 1, old
            s = s.replace(old, new)
        old = '(panel.page===0 && NHJ.liftView(panel.notchView) || panel.page===3)'
        assert s.count(old) >= 3, 'lift'
        s = s.replace(old, '(panel.page===0 && NHJ.liftView(panel.notchView) || panel.page===3 || panel.page===8)')
        old = '{key:"widgets",page:8,view:"",icon:"grid",label:"Command Center"}'
        assert s.count(old) == 1, 'label'
        s = s.replace(old, '{key:"widgets",page:8,view:"",icon:"grid",label:"Extensions"}')
    return s

patch('rosa/overlays/IslandDashboard.qml', rosaextensions)

def rosaextstats(s):
    # The Extensions row's Stats icon (owner, 2026-12-26) opens Home on its stats view.
    if 'YEMI-Shell: Extensions view' not in s:
        old = '        onOpenPage:page=>panel.selectPage(page)\n        onCloseIsland:ShelfState.closeRequested()\n'
        assert s.count(old) == 1, 'extensions openPage'
        s = s.replace(old, '        onOpenPage:page=>panel.selectPage(page)\n        onOpenView:(page,view)=>panel.notchGo(page,view) // YEMI-Shell: Extensions view\n        onCloseIsland:ShelfState.closeRequested()\n')
    return s

patch('rosa/overlays/IslandDashboard.qml', rosaextstats)

# Owner, 2026-12-26: rosa's widget detail page (page 13, "open this widget bigger") goes, and with it the rosa
# widgets the owner never converted (stocks, sales, break reminders): nothing opens page 13 any more. A
# "system stats" activity opens Home's Stats view (rosa sent it to page 2, which the island leaves empty). AI
# stats will open the island's own AI page once it is built.
def shelfnodetail(s):
    if 'YEMI-Shell: no widget detail page' not in s:
        old = ' function openDetail(key){detailRequested(key);reveal(13)}\n'
        assert s.count(old) == 1, 'openDetail'
        s = s.replace(old, ' function openDetail(key){} // YEMI-Shell: no widget detail page (owner, 2026-12-26)\n')
    return s

patch('services/ShelfState.qml', shelfnodetail)

def activitynodetail(s):
    if 'YEMI-Shell: no widget detail page' not in s:
        old = ("function action(name){if(['stocks','sales','aiStats','breather','systemStats','deviceBattery'].includes(kind) && name==='open')"
               "{if(kind==='systemStats')Native.ShelfState.reveal(2);else if(kind==='deviceBattery')Native.ShelfState.openDetail('batteries');else Native.ShelfState.openDetail(kind);return;}")
        assert s.count(old) == 1, 'activity open'
        s = s.replace(old, "function action(name){if(['stocks','sales','aiStats','breather','systemStats','deviceBattery'].includes(kind) && name==='open')"
                           "{if(kind==='systemStats'){Native.ShelfState.yemiViewRequest='';Native.ShelfState.yemiViewRequest='stats';Native.ShelfState.reveal(0)}return;} /* YEMI-Shell: no widget detail page */")
    return s

patch('island-shelf/ActivityData.qml', activitynodetail)

def rosanodetail(s):
    if 'YEMI-Shell: no widget detail page' not in s and 'YEMI-Shell: Display and Volume cards' not in s:
        old = re.search(r'    Component\{id:widgetDetail;ShelfHome\{[^\n]*\}\}\n', s)
        assert old, 'widgetDetail component'
        s = s.replace(old.group(0), '    Component{id:widgetDetail;Item{}} // YEMI-Shell: no widget detail page (owner, 2026-12-26)\n')
    s = s.replace('function onDetailRequested(key){panel.detailWidget=key;panel.selectPage(13)}', '')
    return s

patch('rosa/overlays/IslandDashboard.qml', rosanodetail)

# Owner, 2026-12-26: the AI page (Claude's limits and the owner's coding agents; qi/yemi/notchai) on rosa's
# unused page 9 (its lyrics placeholder), on the grey island at its own size. Rosa's AI stats (an activity's
# Open, ShelfState.openDetail('aiStats')) opens it.
def rosaai(s):
    s = add_import(s, 'import "../../yemi/notchai" as NotchAi')
    if 'YEMI-Shell: AI page' not in s:
        old = '    Component {id:lyrics;Item{}}'
        assert old in s, 'lyrics component'
        i = s.index(old); j = s.index('\n', i)
        s = s[:i] + '    Component {id:lyrics; /* YEMI-Shell: AI page */ NotchAi.NotchAi{u:1}}' + s[j:]
        assert len(re.findall(r'(?<![0-9])9:620,', s)) == 2, '9:620'
        s = re.sub(r'(?<![0-9])9:620,', '9:800,', s)
        assert len(re.findall(r'(?<![0-9])9:330,', s)) == 2, '9:330'
        s = re.sub(r'(?<![0-9])9:330,', '9:300,', s)
        old = '|| panel.page===8 || panel.page===1'
        assert s.count(old) >= 3, 'lift'
        s = s.replace(old, '|| panel.page===8 || panel.page===1 || panel.page===9')
    return s

patch('rosa/overlays/IslandDashboard.qml', rosaai)

# Owner, 2026-12-26: the AI page has a row of agent buttons on top, so it is 36 px taller (notchai.js HEIGHT).
def rosaaiagents(s):
    if '9:336,' not in s:
        assert len(re.findall(r'(?<![0-9])9:300,', s)) == 2, '9:300'
        s = re.sub(r'(?<![0-9])9:300,', '9:336,', s)
    return s

patch('rosa/overlays/IslandDashboard.qml', rosaaiagents)

# Owner, 2026-12-26: the Display and Volume cards (qi/yemi/notchcontrols) on rosa's empty page 13 (it held the
# widget detail page, removed); Extensions opens it on one of them (notchGo(13, "display" | "volume")).
def rosacontrols(s):
    s = add_import(s, 'import "../../yemi/notchcontrols" as NotchControls')
    if 'YEMI-Shell: Display and Volume cards' not in s:
        old = 'Component{id:widgetDetail;Item{}} // YEMI-Shell: no widget detail page (owner, 2026-12-26)'
        assert old in s, 'widgetDetail'
        s = s.replace(old, 'Component{id:widgetDetail; /* YEMI-Shell: Display and Volume cards */ NotchControls.NotchControls{u:1;kind:panel.controlsKind}}')
        old = '    function notchGo(page, view){ panel.selectPage(page); if(page===0){'
        assert old in s, 'notchGo'
        s = s.replace(old, '    property string controlsKind: "display" // YEMI-Shell: which card page 13 shows\n'
                           '    function notchGo(page, view){ if(page===13)panel.controlsKind=view; panel.selectPage(page); if(page===0){')
        n = len(re.findall(r'13:\(\[[^\]]*\]\.includes\((?:panel\.)?detailWidget\) \? 620:380\)', s))
        assert n == 2, '13 width %d' % n
        s = re.sub(r'13:\(\[[^\]]*\]\.includes\((?:panel\.)?detailWidget\) \? 620:380\)', '13:800', s)
        assert s.count('13:panel.detailBodyHeight') == 2, '13 height'
        s = s.replace('13:panel.detailBodyHeight', '13:300')
        old = '|| panel.page===8 || panel.page===1'
        assert s.count(old) >= 3, 'lift'
        s = s.replace(old, '|| panel.page===8 || panel.page===1 || panel.page===13')
    return s

patch('rosa/overlays/IslandDashboard.qml', rosacontrols)

# Owner, 2026-12-26: Home's Power button (behind the arrow) opens page 13 on the Power card.
def rosahomepower(s):
    if 'onViewRequested: (page, view) => panel.notchGo(page, view)' not in s:
        old = '        onPageRequested: page => panel.selectPage(page) } }\n'
        assert s.count(old) == 1, 'home page request'
        s = s.replace(old, '        onPageRequested: page => panel.selectPage(page)\n'
                           '        onViewRequested: (page, view) => panel.notchGo(page, view) } } // YEMI-Shell: Home Power button\n')
    return s

patch('rosa/overlays/IslandDashboard.qml', rosahomepower)

# Owner, 2026-12-26: the resting (closed) island is the island's grey, lit from the top, not pure black.
def rosarestgrey(s):
    if 'YEMI-Shell: resting island grey' not in s:
        old = '        // YEMI-Shell: widget strip grey\n        color: QsSingletons.Flags.islandDashboard && ('
        assert s.count(old) == 1, 'body colour'
        s = s.replace(old, '        // YEMI-Shell: widget strip grey; YEMI-Shell: resting island grey\n'
                           '        color: QsSingletons.Flags.islandDashboard && (!panel.geometryExpanded || ')
        old = 'visible: opacity > 0.01; opacity: QsSingletons.Flags.islandDashboard && ('
        assert s.count(old) == 1, 'top light'
        s = s.replace(old, 'visible: opacity > 0.01; opacity: QsSingletons.Flags.islandDashboard && (!panel.geometryExpanded || ')
    return s

patch('rosa/overlays/IslandDashboard.qml', rosarestgrey)

# ... and rosa's island window (the capsule you see at rest): the pop-ups' grey at rest too, not black.
def rosawinrestgrey(s):
    if 'YEMI-Shell: resting island grey' not in s and 'YEMI-Shell: island material' not in s:
        old = '        : (win.droppyCompact || IslandConfig.s("black")) ? Qt.rgba(0, 0, 0, 1) : Colors.bg\n'
        assert s.count(old) == 1, 'window body colour'
        s = s.replace(old, '        : "#ff1c1d21" // YEMI-Shell: resting island grey (owner, 2026-12-26: not black)\n')
    return s

patch('rosa/overlays/IslandWindow.qml', rosawinrestgrey)

# Owner, 2026-12-26: the island's material (Flags.islandMaterial: solid grey, or dynamic, leaning toward the
# wallpaper's colours): the resting island, its pop-ups and the open island take singletons/IslandTint.qml.
def rosawintint(s):
    s = add_import(s, 'import "../../../singletons" as QsSingletons')
    if 'YEMI-Shell: island material' not in s:
        old = '    property color bodyColor: win.liftPop ? "#ff1c1d21"\n        : "#ff1c1d21" // YEMI-Shell: resting island grey (owner, 2026-12-26: not black)\n'
        assert s.count(old) == 1, 'window body colour'
        s = s.replace(old, '    property color bodyColor: QsSingletons.IslandTint.pop // YEMI-Shell: island material (resting and pop-ups)\n')
    return s

patch('rosa/overlays/IslandWindow.qml', rosawintint)

def rosadashtint(s):
    if 'YEMI-Shell: island material' not in s:
        assert s.count('? "#ff17181b"') == 1, 'open colour'
        s = s.replace('? "#ff17181b"', '? QsSingletons.IslandTint.island /* YEMI-Shell: island material */')
    return s

patch('rosa/overlays/IslandDashboard.qml', rosadashtint)

# Owner, 2026-12-26: the resting island shows the time (four clocks) and the battery (qi/yemi/notchrest) in place
# of rosa's clock, which the owner had off; the island sizes itself to it.
REST_FACE = """            NotchRest.RestFace {
                id: restFace
                objectName: "restFace"
                anchors.centerIn: parent
                h: pill.height
                look: QsSingletons.Flags.islandRestClock
                now: tick.date
                hasBattery: !!RestUP.UPower.displayDevice && RestUP.UPower.displayDevice.isLaptopBattery
                pct: RestUP.UPower.displayDevice ? Math.round(RestUP.UPower.displayDevice.percentage * 100) : 0
                charging: !RestUP.UPower.onBattery
                showBattery: QsSingletons.Flags.islandRestBattery
                smart: QsSingletons.Flags.islandRestSmartBattery
                accent: QsSingletons.Theme.vermLit
                well: QsSingletons.IslandTint.well
                opacity: pill.restShown ? 1 : 0
                visible: opacity > 0.01
                Behavior on opacity { NumberAnimation { duration: 220 } }
            }
"""

def rosarestface(s):
    s = add_import(s, 'import "../../yemi/notchrest" as NotchRest')
    s = add_import(s, 'import "../../../singletons" as QsSingletons')
    s = add_import(s, 'import Quickshell.Services.UPower as RestUP')
    if 'YEMI-Shell: resting face' not in s:
        old = '    readonly property bool hideClock: '
        assert s.count(old) == 1, 'hideClock'
        s = s.replace(old, '    // YEMI-Shell: resting face (the time and the battery when nothing else is on the island)\n'
                           '    readonly property bool restOn: QsSingletons.Flags.islandRestClock !== "off"\n'
                           '    readonly property bool restShown: pill.restOn && (pill.kind === "" || pill.kind === "clock") && !pill.flashing && !pill.crabOn\n'
                           '        && !pill.persistentIndicator && !pill.miniMedia && !pill.newEvent\n' + old, 1)
        old = 'readonly property real coreW:Math.max(pill.hideClock'
        assert s.count(old) == 1, 'coreW'
        s = s.replace(old, 'readonly property real coreW:Math.max(pill.restShown ? restFace.implicitWidth : pill.hideClock')
        old = '            RollText {\n                id: clockText\n'
        assert s.count(old) == 1, 'clockText'
        s = s.replace(old, REST_FACE + old)
        old = '                opacity: pill.hideClock ? 0 : 1\n                scale: pill.hideClock ? 0.86 : 1\n'
        assert s.count(old) == 1, 'clock opacity'
        s = s.replace(old, '                opacity: pill.hideClock || pill.restShown ? 0 : 1\n                scale: pill.hideClock ? 0.86 : 1\n')
    return s

patch('rosa/overlays/IslandPill.qml', rosarestface)

# Owner, 2026-12-26: music playing on the resting island: five faces (qi/yemi/notchrest/MusicFace.qml) in place of
# rosa's record and bars; "glow" tints the island with the album's colour (IslandWindow).
MUSIC_FACE = """            NotchRest.MusicFace {
                id: musicFace
                objectName: "musicFace"
                anchors.centerIn: parent
                h: pill.height
                look: QsSingletons.Flags.islandRestMusic
                art: Native.MprisState.artUrl || Media.art   // the full-size cover when there is one
                songTitle: Media.title
                artist: Media.artist
                playing: Media.playing
                progress: Media.progress
                tint: pill.mediaTint
                accent: QsSingletons.Theme.vermLit
                now: tick.date
                opacity: pill.musicShown ? 1 : 0
                visible: opacity > 0.01
                Behavior on opacity { NumberAnimation { duration: 220 } }
            }
"""

def rosarestmusic(s):
    if 'YEMI-Shell: music face' not in s:
        old = '    // YEMI-Shell: resting face (the time and the battery when nothing else is on the island)\n'
        assert s.count(old) == 1, 'rest face first'
        s = s.replace(old, old + '    // YEMI-Shell: music face (a song playing while the island rests)\n'
                                 '    readonly property bool musicShown: pill.compactMedia && QsSingletons.Flags.islandRestMusic !== "off"\n')
        old = 'readonly property real coreW:Math.max(pill.restShown ? restFace.implicitWidth : '
        assert s.count(old) == 1, 'coreW'
        s = s.replace(old, 'readonly property real coreW:Math.max(pill.musicShown ? musicFace.implicitWidth : pill.restShown ? restFace.implicitWidth : ')
        old = '        pill.miniMedia ? Math.round(pill.inner + 8) : 0\n'
        assert s.count(old) == 1, 'sideRoom'
        s = s.replace(old, '        pill.miniMedia && !pill.musicShown ? Math.round(pill.inner + 8) : 0\n')
        old = '            NotchRest.RestFace {\n'
        assert s.count(old) == 1, 'rest face block'
        s = s.replace(old, MUSIC_FACE + old)
        # rosa's own record and bars stay hidden while ours shows
        old = '            opacity: pill.miniMedia ? 1 : 0\n            visible: opacity > 0.01\n            Behavior on opacity { NumberAnimation { duration:Motion.isleHideMs } }\n'
        assert s.count(old) == 1, 'mini art'
        s = s.replace(old, '            opacity: pill.miniMedia && !pill.musicShown ? 1 : 0\n            visible: opacity > 0.01\n            Behavior on opacity { NumberAnimation { duration:Motion.isleHideMs } }\n')
        old = '            opacity: pill.miniMedia ? 1 : 0\n            scale: pill.miniMedia ? 1 : 0.5\n'
        assert s.count(old) == 1, 'mini bars'
        s = s.replace(old, '            opacity: pill.miniMedia && !pill.musicShown ? 1 : 0\n            scale: pill.miniMedia ? 1 : 0.5\n')
    return s

patch('rosa/overlays/IslandPill.qml', rosarestmusic)

def rosawinglow(s):
    if 'YEMI-Shell: music glow' not in s:
        old = '    property color bodyColor: QsSingletons.IslandTint.pop // YEMI-Shell: island material (resting and pop-ups)\n'
        assert s.count(old) == 1, 'body colour'
        s = s.replace(old, '    // YEMI-Shell: music glow: the resting island takes the album colour while a song plays (Flags.islandRestMusic "glow")\n'
                           '    readonly property bool restGlow: QsSingletons.Flags.islandRestMusic === "glow" && win.hub.miniMedia && !win.wide && !win.liftPop\n'
                           '    property color bodyColor: win.restGlow ? Qt.tint(QsSingletons.IslandTint.pop, Qt.alpha(win.mediaTint, 0.38)) : QsSingletons.IslandTint.pop // YEMI-Shell: island material (resting and pop-ups)\n')
    return s

patch('rosa/overlays/IslandWindow.qml', rosawinglow)

# Owner, 2026-12-26: the island is taller while music plays at rest ("too small: make it slightly big so the album
# covers aren't tiny"): 38 px (pop-ups are 40); the music face scales with it.
def rosawinmusictall(s):
    if 'YEMI-Shell: music tall' not in s:
        old = '    readonly property bool restGlow: '
        assert s.count(old) == 1, 'restGlow'
        s = s.replace(old, '    // YEMI-Shell: music tall: the resting island grows while a song plays\n'
                           '    readonly property bool restMusic: QsSingletons.Flags.islandRestMusic !== "off" && win.hub.miniMedia && !win.wide && !win.liftPop\n' + old, 1)
        old = 'property real pillH: win.liftPop ? Math.max(IslandConfig.s("pillHeight"), 40) : IslandConfig.s("pillHeight")'
        assert s.count(old) == 1, 'pillH'
        s = s.replace(old, 'property real pillH: win.liftPop ? Math.max(IslandConfig.s("pillHeight"), 40) : win.restMusic ? Math.max(IslandConfig.s("pillHeight"), 38) : IslandConfig.s("pillHeight")')
    return s

patch('rosa/overlays/IslandWindow.qml', rosawinmusictall)

# Owner, 2026-12-26: a timer running on the resting island: four faces (qi/yemi/notchrest/TimerFace.qml) with the
# flat liquid and the last-10-seconds red pulse behind (TimerBack.qml), in place of rosa's timer; the island is
# taller (38 px) while it shows, and rosa's sand stays off.
TIMER_BACK = """    NotchRest.TimerBack {
        id: timerBack
        objectName: "timerBack"
        anchors.fill: parent
        liquid: QsSingletons.Flags.islandRestTimer === "liquid"
        level: Timers.soonest ? Timers.progress(Timers.soonest) : 0
        urgent: timerFace.urgent
        opacity: pill.timerShown ? 1 : 0
        visible: opacity > 0.01
        Behavior on opacity { NumberAnimation { duration: 220 } }
    }
"""
TIMER_FACE = """            NotchRest.TimerFace {
                id: timerFace
                objectName: "timerFace"
                anchors.centerIn: parent
                h: pill.height
                look: QsSingletons.Flags.islandRestTimer
                secsLeft: Timers.soonest ? Timers.left(Timers.soonest) : 0
                level: Timers.soonest ? Timers.progress(Timers.soonest) : 0
                name: Timers.soonest ? NotchRestJs.timerName(Timers.soonest.label) : "Timer"
                running: !!Timers.soonest && Timers.soonest.running
                urgentOn: QsSingletons.Flags.islandRestTimerUrgent
                accent: QsSingletons.Theme.vermLit
                well: QsSingletons.IslandTint.well
                now: tick.date
                opacity: pill.timerShown ? 1 : 0
                visible: opacity > 0.01
                Behavior on opacity { NumberAnimation { duration: 220 } }
            }
"""

def rosaresttimer(s):
    s = add_import(s, 'import "../../yemi/notchrest/notchrest.js" as NotchRestJs')
    if 'YEMI-Shell: timer face' not in s:
        old = '    // YEMI-Shell: music face (a song playing while the island rests)\n'
        assert s.count(old) == 1, 'music face first'
        s = s.replace(old, '    // YEMI-Shell: timer face (a countdown running while the island rests)\n'
                           '    readonly property bool timerShown: pill.kind === "timer" && !pill.flashing && QsSingletons.Flags.islandRestTimer !== "off"\n'
                           '        && !!Timers.soonest && Timers.soonest.total > 0 && Timers.soonest.id !== "stopwatch"\n'
                           '    readonly property bool timerUrgent: pill.timerShown && timerFace.urgent   // the window pulses the island red\n' + old)
        old = 'readonly property real coreW:Math.max(pill.musicShown ? musicFace.implicitWidth : '
        assert s.count(old) == 1, 'coreW'
        s = s.replace(old, 'readonly property real coreW:Math.max(pill.timerShown ? timerFace.implicitWidth : pill.musicShown ? musicFace.implicitWidth : ')
        old = '        visible:!pill.newEvent && pill.persistentIndicator\n'
        assert s.count(old) == 1, 'persistent row'
        s = s.replace(old, '        visible:!pill.newEvent && pill.persistentIndicator && !pill.timerShown\n')
        old = '            NotchRest.MusicFace {\n'
        assert s.count(old) == 1, 'music face block'
        s = s.replace(old, TIMER_FACE + old)
    return s

patch('rosa/overlays/IslandPill.qml', rosaresttimer)

# ... and rosa's lasting event pill for a timer steps aside while the timer face shows
def rosatimernoevent(s):
    if 'YEMI-Shell: no event pill under the timer face' not in s:
        old = '    readonly property bool newEvent:eventData.supported\n'
        assert s.count(old) == 1, 'newEvent'
        s = s.replace(old, '    readonly property bool newEvent:eventData.supported && !pill.timerShown // YEMI-Shell: no event pill under the timer face\n')
    return s

patch('rosa/overlays/IslandPill.qml', rosatimernoevent)

def rosawintimer(s):
    if 'YEMI-Shell: timer tall' not in s:
        old = 'win.restMusic ? Math.max(IslandConfig.s("pillHeight"), 38)'
        assert s.count(old) == 1, 'pillH music'
        s = s.replace(old, '(win.restMusic || win.restTimer) ? Math.max(IslandConfig.s("pillHeight"), 38)')
        old = '    readonly property bool restGlow: '
        assert s.count(old) == 1, 'restGlow'
        s = s.replace(old, "    // YEMI-Shell: timer tall: the resting island grows while a timer runs (and the old sand stays off)\n"
                           '    readonly property bool restTimer: QsSingletons.Flags.islandRestTimer !== "off" && win.hub.kind === "timer" && !win.wide && !win.liftPop\n' + old, 1)
        old = '                    readonly property bool want: !pill.newEvent && IslandConfig.on("timer") && Timers.anyRunning\n'
        assert s.count(old) == 1, 'sand'
        s = s.replace(old, '                    readonly property bool want: !pill.newEvent && IslandConfig.on("timer") && Timers.anyRunning && QsSingletons.Flags.islandRestTimer === "off"\n')
    return s

patch('rosa/overlays/IslandWindow.qml', rosawintimer)

# ... and no rosa progress rim round the island while the timer face shows its own ring or liquid
def rosatimernorim(s):
    if 'YEMI-Shell: no rim under the timer face' not in s:
        old = '        case "timer":\n            return Timers.soonest ? Timers.progress(Timers.soonest) : -1;\n'
        assert s.count(old) == 1, 'rim timer'
        s = s.replace(old, '        case "timer": // YEMI-Shell: no rim under the timer face\n            return QsSingletons.Flags.islandRestTimer !== "off" ? -1 : Timers.soonest ? Timers.progress(Timers.soonest) : -1;\n')
    return s

patch('rosa/overlays/IslandWindow.qml', rosatimernorim)

# Owner, 2026-12-26 ("on the notch it's not supposed to be like the capsule"): the timer's liquid and red pulse sit in
# the island's own clip (activityClip), so they take its real shape: flat on top in notch mode, a capsule otherwise.
WIN_TIMER_BACK = """                NotchRest.TimerBack {
                    id: timerBack
                    objectName: "timerBack"
                    anchors.fill: parent
                    liquid: QsSingletons.Flags.islandRestTimer === "liquid"
                    level: Timers.soonest ? Timers.progress(Timers.soonest) : 0
                    urgent: pill.timerUrgent
                    opacity: pill.timerShown && !win.wide ? 1 : 0
                    visible: opacity > 0.01
                    Behavior on opacity { NumberAnimation { duration: 220 } }
                }
"""

def rosawintimerback(s):
    s = add_import(s, 'import "../../yemi/notchrest" as NotchRest')
    if 'id: timerBack' not in s:
        old = '                IslandPill {\n                    id: pill\n'
        assert s.count(old) == 1, 'pill'
        s = s.replace(old, WIN_TIMER_BACK + old)
    return s

patch('rosa/overlays/IslandWindow.qml', rosawintimerback)

# Owner, 2026-12-26: the island's coloured rim (red when a timer is done) follows the notch: flat on top when the
# island hangs from the top edge, as the island itself is; rounded all round as a capsule.
RIM_OLD_PATH = """                startX: rim.inset
                startY: rim.height / 2

                PathLine { x: rim.inset; y: rim.inset + rim.r }
                PathArc {
                    x: rim.inset + rim.r; y: rim.inset
                    radiusX: rim.r; radiusY: rim.r
                    direction: PathArc.Clockwise
                }
                PathLine { x: rim.inset + rim.r + rim.straightX; y: rim.inset }
                PathArc {
                    x: rim.inset + rim.boxW; y: rim.inset + rim.r
                    radiusX: rim.r; radiusY: rim.r
                    direction: PathArc.Clockwise
                }
                PathLine {
                    x: rim.inset + rim.boxW
                    y: rim.inset + rim.r + rim.straightY
                }
"""
RIM_NEW_PATH = """                startX: rim.inset
                startY: rim.height / 2

                PathLine { x: rim.inset; y: rim.inset + rim.rT }
                PathArc {
                    x: rim.inset + rim.rT; y: rim.inset
                    radiusX: rim.rT; radiusY: rim.rT
                    direction: PathArc.Clockwise
                }
                PathLine { x: rim.inset + rim.boxW - rim.rT; y: rim.inset }
                PathArc {
                    x: rim.inset + rim.boxW; y: rim.inset + rim.rT
                    radiusX: rim.rT; radiusY: rim.rT
                    direction: PathArc.Clockwise
                }
                PathLine {
                    x: rim.inset + rim.boxW
                    y: rim.inset + rim.boxH - rim.r
                }
"""

def rosarimnotch(s):
    if 'YEMI-Shell: rim follows the notch' not in s:
        assert s.count(RIM_OLD_PATH) == 2, 'rim paths'
        s = s.replace(RIM_OLD_PATH, RIM_NEW_PATH)
        old = '    readonly property real straightX: Math.max(0, rim.boxW - rim.r * 2)\n'
        assert s.count(old) == 1, 'straightX'
        s = s.replace(old, '    // YEMI-Shell: rim follows the notch: flatTop squares the top corners (the island hangs from the top edge)\n'
                           '    property bool flatTop: false\n'
                           '    readonly property real rT: rim.flatTop ? 0.01 : rim.r\n' + old)
        old = ('    readonly property real perim:\n'
               '        rim.straightX * 2 + rim.straightY * 2 + 2 * Math.PI * rim.r\n')
        assert s.count(old) == 1, 'perim'
        s = s.replace(old, '    readonly property real perim:\n'
                           '        (rim.boxW - 2 * rim.rT) + (rim.boxW - 2 * rim.r) + 2 * (rim.boxH - rim.rT - rim.r) + Math.PI * (rim.rT + rim.r)\n')
        old = '                        radius: Math.min(rim.radius, rim.height / 2)\n                    }\n'
        assert s.count(old) == 1, 'glow outer'
        s = s.replace(old, '                        radius: Math.min(rim.radius, rim.height / 2)\n'
                           '                        topLeftRadius: rim.flatTop ? 0 : radius\n'
                           '                        topRightRadius: rim.flatTop ? 0 : radius\n                    }\n')
        old = '                        radius: Math.max(0, Math.min(rim.radius, rim.height / 2) - glowShape.t)\n                    }\n'
        assert s.count(old) == 1, 'glow inner'
        s = s.replace(old, '                        radius: Math.max(0, Math.min(rim.radius, rim.height / 2) - glowShape.t)\n'
                           '                        topLeftRadius: rim.flatTop ? 0 : radius\n'
                           '                        topRightRadius: rim.flatTop ? 0 : radius\n                    }\n')
    return s

patch('rosa/overlays/IslandRim.qml', rosarimnotch)

def rosawinrimnotch(s):
    if 'YEMI-Shell: notch rim' not in s:
        old = '                radius: surface.corner\n                thickness: IslandConfig.s("rimWidth")\n'
        assert s.count(old) == 1, 'rim use'
        s = s.replace(old, '                radius: surface.corner\n                flatTop: win.attachedNotch // YEMI-Shell: notch rim\n                thickness: IslandConfig.s("rimWidth")\n')
    return s

patch('rosa/overlays/IslandWindow.qml', rosawinrimnotch)

# ... and the alarm's glow (aura) and ripple ring: flat on top in notch mode too. The glow reaches up past the screen
# edge so its rounded top corners fall off-screen; the ripple keeps square top corners and grows sideways and down.
def rosawinglownotch(s):
    if 'YEMI-Shell: notch glow' not in s:
        old = ('            x: surface.x\n'
               '            y: surface.y\n'
               '            width: surface.width\n'
               '            height: surface.height\n'
               '            radius: surface.corner\n'
               '            blur: 14 + 16 * morph.value')
        assert s.count(old) == 1, 'aura'
        s = s.replace(old, ('            x: surface.x\n'
                            '            y: surface.y - (win.attachedNotch ? surface.corner : 0) // YEMI-Shell: notch glow (its top corners off-screen)\n'
                            '            width: surface.width\n'
                            '            height: surface.height + (win.attachedNotch ? surface.corner : 0)\n'
                            '            radius: surface.corner\n'
                            '            blur: 14 + 16 * morph.value'))
        old = ('            y: surface.y - ring.grow * 0.72\n'
               '            width: surface.width + ring.grow * 2\n'
               '            height: surface.height + ring.grow * 1.44\n'
               '            radius: Math.min(height / 2, surface.corner + ring.grow)\n')
        assert s.count(old) == 1, 'ripple ring'
        s = s.replace(old, ('            y: win.attachedNotch ? surface.y : surface.y - ring.grow * 0.72\n'
                            '            width: surface.width + ring.grow * 2\n'
                            '            height: surface.height + ring.grow * (win.attachedNotch ? 0.72 : 1.44)\n'
                            '            radius: Math.min(height / 2, surface.corner + ring.grow)\n'
                            '            topLeftRadius: win.attachedNotch ? 0 : radius\n'
                            '            topRightRadius: win.attachedNotch ? 0 : radius\n'))
    return s

patch('rosa/overlays/IslandWindow.qml', rosawinglownotch)

# ... and the pulsing red outline while a timer rings (tidePulse)
def rosawintidenotch(s):
    if 'YEMI-Shell: notch pulse' not in s:
        old = '                    id: tidePulse\n                    anchors.fill: parent\n                    radius: surface.corner\n'
        assert s.count(old) == 1, 'tidePulse'
        s = s.replace(old, old + '                    topLeftRadius: win.attachedNotch ? 0 : radius // YEMI-Shell: notch pulse\n'
                                 '                    topRightRadius: win.attachedNotch ? 0 : radius\n')
    return s

patch('rosa/overlays/IslandWindow.qml', rosawintidenotch)

# Owner, 2026-12-26: in notch mode the outline has no top line (the top sits against the screen's edge); the
# rim is an open U (down the left, along the bottom, up the right) and its moving light runs round it and wraps,
# as if it passed behind the top edge. The rim's path is a polyline built here (rim.outline), its length rim.perim.
RIM_OUTLINE = """    // YEMI-Shell: rim outline: an open U in notch mode (no line along the top edge), a closed capsule otherwise
    function arcPts(pts, cx, cy, r, a0, a1) {
        var n = 10;
        for (var i = 1; i <= n; i++) { var a = (a0 + (a1 - a0) * i / n) * Math.PI / 180; pts.push(Qt.point(cx + r * Math.cos(a), cy + r * Math.sin(a))); }
    }
    readonly property var outline: {
        var x0 = rim.inset, y0 = rim.inset, x1 = rim.inset + rim.boxW, y1 = rim.inset + rim.boxH, r = rim.r, p = [];
        if (rim.flatTop) {
            p.push(Qt.point(x0, y0)); p.push(Qt.point(x0, y1 - r));
            rim.arcPts(p, x0 + r, y1 - r, r, 180, 90);
            p.push(Qt.point(x1 - r, y1));
            rim.arcPts(p, x1 - r, y1 - r, r, 90, 0);
            p.push(Qt.point(x1, y0));
        } else {
            p.push(Qt.point(x0, rim.height / 2)); p.push(Qt.point(x0, y0 + r));
            rim.arcPts(p, x0 + r, y0 + r, r, 180, 270);
            p.push(Qt.point(x1 - r, y0));
            rim.arcPts(p, x1 - r, y0 + r, r, 270, 360);
            p.push(Qt.point(x1, y1 - r));
            rim.arcPts(p, x1 - r, y1 - r, r, 0, 90);
            p.push(Qt.point(x0 + r, y1));
            rim.arcPts(p, x0 + r, y1 - r, r, 90, 180);
            p.push(Qt.point(x0, rim.height / 2));
        }
        return p;
    }
"""

def rosarimopen(s):
    import re
    if 'YEMI-Shell: rim outline' not in s:
        pat = re.compile(r'                startX: rim\.inset\n                startY: rim\.height / 2\n.*?                PathLine \{ x: rim\.inset; y: rim\.height / 2 \}\n', re.S)
        assert len(pat.findall(s)) == 2, 'rim paths'
        s = pat.sub('                PathPolyline { path: rim.outline }\n', s)
        old = ('    readonly property real perim:\n'
               '        (rim.boxW - 2 * rim.rT) + (rim.boxW - 2 * rim.r) + 2 * (rim.boxH - rim.rT - rim.r) + Math.PI * (rim.rT + rim.r)\n')
        assert s.count(old) == 1, 'perim'
        s = s.replace(old, RIM_OUTLINE + '    readonly property real perim: {\n'
                           '        var p = rim.outline, l = 0;\n'
                           '        for (var i = 1; i < p.length; i++) l += Math.hypot(p[i].x - p[i - 1].x, p[i].y - p[i - 1].y);\n'
                           '        return Math.max(1, l);\n'
                           '    }\n')
        # the ringing shimmer: in notch mode its top band reaches above the window (off the screen)
        old = '                    PathRectangle {\n                        x: 0\n                        y: 0\n                        width: rim.width\n                        height: rim.height\n'
        assert s.count(old) == 1, 'glow outer rect'
        s = s.replace(old, '                    PathRectangle {\n                        x: 0\n                        y: rim.flatTop ? -glowShape.t - 2 : 0\n                        width: rim.width\n                        height: rim.height + (rim.flatTop ? glowShape.t + 2 : 0)\n')
        old = '                        x: glowShape.t\n                        y: glowShape.t\n                        width: Math.max(0, rim.width - glowShape.t * 2)\n                        height: Math.max(0, rim.height - glowShape.t * 2)\n'
        assert s.count(old) == 1, 'glow inner rect'
        s = s.replace(old, '                        x: glowShape.t\n                        y: rim.flatTop ? -2 : glowShape.t\n                        width: Math.max(0, rim.width - glowShape.t * 2)\n                        height: Math.max(0, rim.height - glowShape.t * (rim.flatTop ? 1 : 2) + (rim.flatTop ? 2 : 0))\n')
    return s

patch('rosa/overlays/IslandRim.qml', rosarimopen)

# ... the pulsing outline, the ripple ring and the island's own edge lose their top line in notch mode
def rosawinnotopline(s):
    if 'YEMI-Shell: no top line' not in s:
        old = '                    topLeftRadius: win.attachedNotch ? 0 : radius // YEMI-Shell: notch pulse\n'
        assert s.count(old) == 1, 'pulse'
        s = s.replace(old, old + '                    anchors.topMargin: win.attachedNotch ? -4 : 0 // YEMI-Shell: no top line (clipped above)\n')
        old = '            y: win.attachedNotch ? surface.y : surface.y - ring.grow * 0.72\n'
        assert s.count(old) == 1, 'ripple'
        s = s.replace(old, '            y: win.attachedNotch ? surface.y - 4 : surface.y - ring.grow * 0.72 // YEMI-Shell: no top line (off the screen)\n')
        old = '            height: surface.height + ring.grow * (win.attachedNotch ? 0.72 : 1.44)\n'
        assert s.count(old) == 1, 'ripple height'
        s = s.replace(old, '            height: surface.height + (win.attachedNotch ? 4 + ring.grow * 0.72 : ring.grow * 1.44)\n')
        # the island's own edge: a strip of the island's colour over its top line
        old = '                Behavior on color { ColorAnimation { duration: Motion.base } }\n                Behavior on border.color { ColorAnimation { duration: Motion.base } }\n'
        assert s.count(old) == 1, 'plate'
        s = s.replace(old, old + '                Rectangle { // YEMI-Shell: no top line on the notch\n'
                                 '                    visible: win.attachedNotch && plate.border.width > 0\n'
                                 '                    anchors.left: parent.left; anchors.right: parent.right; anchors.top: parent.top\n'
                                 '                    anchors.leftMargin: plate.border.width; anchors.rightMargin: plate.border.width\n'
                                 '                    height: plate.border.width + 0.5; color: plate.color\n'
                                 '                }\n')
    return s

patch('rosa/overlays/IslandWindow.qml', rosawinnotopline)

# Owner, 2026-12-26: a running timer shows on the island itself (the timer face), not in the left side bubble.
def rosaislandtimer(s):
    s = add_import(s, 'import "../../../singletons" as QsSingletons')
    if 'YEMI-Shell: timer on the island' not in s:
        old = '        if (IslandConfig.on("timer") && Timers.anyRunning)\n            return "timer";\n'
        assert s.count(old) == 1, 'left timer'
        s = s.replace(old, '        if (IslandConfig.on("timer") && Timers.anyRunning && QsSingletons.Flags.islandRestTimer === "off") // YEMI-Shell: timer on the island\n            return "timer";\n')
    return s

patch('rosa/overlays/Island.qml', rosaislandtimer)

def shelfaistats(s):
    old = ' function openDetail(key){} // YEMI-Shell: no widget detail page (owner, 2026-12-26)\n'
    if old in s:
        s = s.replace(old, " function openDetail(key){if(key==='aiStats')reveal(9)} // YEMI-Shell: no widget detail page; AI stats opens the AI page (owner, 2026-12-26)\n")
    return s

patch('services/ShelfState.qml', shelfaistats)

def activityaistats(s):
    old = "{if(kind==='systemStats'){Native.ShelfState.yemiViewRequest='';Native.ShelfState.yemiViewRequest='stats';Native.ShelfState.reveal(0)}return;}"
    if old in s:
        s = s.replace(old, "{if(kind==='systemStats'){Native.ShelfState.yemiViewRequest='';Native.ShelfState.yemiViewRequest='stats';Native.ShelfState.reveal(0)}else if(kind==='aiStats')Native.ShelfState.reveal(9);return;}")
    return s

patch('island-shelf/ActivityData.qml', activityaistats)

# Owner, 2026-12-26: the island's Screen record (Extensions) records with scripts/screen-record.sh (slurp +
# wf-recorder, no overlay). Rosa's Recorder already watches wf-recorder's pid file for its recording pill; its Stop
# called rosa's `rice-shell` (not here), so it stops through the script.
def recorderstop(s):
    old = ' function stop(){if(root.active)Quickshell.execDetached(["rice-shell","action","screen-record"])}'
    if old in s:
        s = s.replace(old, ' function stop(){if(root.active)Quickshell.execDetached([Quickshell.shellDir+"/scripts/screen-record.sh","stop"])} // YEMI-Shell: island recorder')
    return s

patch('rosa/services/Recorder.qml', recorderstop)

def islandrecordkind(s):
    # ...and the island shows rosa's recording pill while it runs (rosa only showed it in its demo).
    if 'YEMI-Shell: island recorder' not in s:
        old = '        if (IslandConfig.on("timer") && Timers.anyRunning\n            && root.leftKind !== "timer")\n            return "timer";\n'
        assert s.count(old) == 1, 'timer kind'
        s = s.replace(old, '        if (IslandConfig.on("record") && Recorder.active) // YEMI-Shell: island recorder\n            return "record";\n' + old)
    return s

patch('rosa/overlays/Island.qml', islandrecordkind)

# Owner, 2026-12-26: files open in their own apps (GNOME first, KDE as the fallback; scripts/open-with.py), not
# in whatever xdg-open's defaults point at (a browser or an IDE on the owner's machine).
OPENWITH = 'Quickshell.shellDir+"/scripts/open-with.py"'

def rosaopenwith_shot(s):
    return s.replace('Quickshell.execDetached(["xdg-open", root.path])', 'Quickshell.execDetached([' + OPENWITH + ', root.path])')

def rosaopenwith_tray(s):
    return s.replace("Quickshell.execDetached(['xdg-open',tile.modelData.path])", "Quickshell.execDetached([" + OPENWITH + ",tile.modelData.path])")

def rosaopenwith_download(s):
    return s.replace('Quickshell.execDetached(["xdg-open", root.downloadPath]);', 'Quickshell.execDetached([' + OPENWITH + ', root.downloadPath]);')

patch('rosa/overlays/cards/ShotCard.qml', rosaopenwith_shot)
patch('island-shelf/FileTray.qml', rosaopenwith_tray)
patch('rosa/overlays/Island.qml', rosaopenwith_download)

def rosaweather(s):
    # The Weather page (owner, 2026-12-25, layout C) in place of rosa's forecast (page 1, ShelfForecast): a
    # "now" card with rosa's moving sky, four detail tiles and the week list (qi/yemi/notchweather), on the
    # grey island like every redesigned page, at its own size.
    s = add_import(s, 'import "../../yemi/notchweather" as NotchWeather')
    if 'YEMI-Shell: Weather page' not in s:
        old = '    Component{id:forecast;ShelfForecast{}}'
        assert s.count(old) == 1, 'forecast component'
        s = s.replace(old, '    Component{id:forecast; /* YEMI-Shell: Weather page */ NotchWeather.NotchWeather{u:1}}')
        assert s.count('1:560,') == 2, '1:560'
        s = s.replace('1:560,', '1:800,')
        assert s.count('1:336,') == 2, '1:336'
        s = s.replace('1:336,', '1:300,')
        old = '|| panel.page===3 || panel.page===8)'
        assert s.count(old) >= 3, 'lift'
        s = s.replace(old, '|| panel.page===3 || panel.page===8 || panel.page===1)')
    return s

patch('rosa/overlays/IslandDashboard.qml', rosaweather)

def rosalowtap(s):
    # Owner, 2026-12-25: a tap on the island while the low battery card shows (held at 5 %, or the 10 % card)
    # opens Home, not the battery card again; only the Saver key itself changes the power mode. The 5 % card
    # steps aside for a minute (PowerAlerts.hideAwhile) so Home is not covered.
    if 'YEMI-Shell: low battery tap' not in s:
        old = '        if(hub.kind==="tray"){NativeSettings.ShelfState.reveal(6);return}\n'
        assert s.count(old) == 1, 'expand tray'
        s = s.replace(old, old + '        if(hub.kind==="low"){openHomeFromLow();return} // YEMI-Shell: low battery tap\n')
        old = '    function collapseActivity(){'
        assert s.count(old) == 1, 'collapseActivity'
        s = s.replace(old, '    function openHomeFromLow(){QsSvc.PowerAlerts.hideAwhile();collapseActivity();dashboardRequested=true;NativeSettings.ShelfState.reveal(0)}\n' + old)
        old = '                onTapped: {\n                    if(handledPress)return\n'
        assert s.count(old) == 1, 'onTapped'
        s = s.replace(old, '                onTapped: (eventPoint, button) => {\n                    if(handledPress)return\n'
                           '                    if(win.hub.kind==="low"){if(!QsSvc.PowerAlerts.overSaver(eventPoint.scenePosition))win.openHomeFromLow();return} // YEMI-Shell: low battery tap\n')
    return s

patch('rosa/overlays/IslandWindow.qml', rosalowtap)

def rosatray(s):
    # The File tray (owner, 2026-12-25) in place of rosa's (page 6, FileTray): rosa's tray in the island's one
    # design, three looks with B (the chosen file big) shown by default (qi/yemi/notchtray), on the grey island
    # like every redesigned page, at its own size.
    s = add_import(s, 'import "../../yemi/notchtray" as NotchTray')
    if 'YEMI-Shell: File tray page' not in s:
        old = '    Component {id:tray;FileTray{}}'
        assert s.count(old) == 1, 'tray component'
        s = s.replace(old, '    Component {id:tray; /* YEMI-Shell: File tray page */ NotchTray.NotchTray{u:1}}')
        assert s.count('6:720,') == 2, '6:720'
        s = s.replace('6:720,', '6:800,')
        assert s.count('6:260,') == 2, '6:260'
        s = s.replace('6:260,', '6:300,')
        # (the Notifications patch adds page 4 to the same list; either may run first)
        old = '|| panel.page===8 || panel.page===1'
        assert s.count(old) >= 3, 'lift'
        s = s.replace(old, '|| panel.page===8 || panel.page===1 || panel.page===6')
    return s

patch('rosa/overlays/IslandDashboard.qml', rosatray)

def rosasound(s):
    # Sound sources (owner, 2026-12-25) in place of rosa's (page 10, AudioShelf): every app's volume plus where
    # the sound goes, three looks with B (devices + apps) shown by default (qi/yemi/notchsound), on the grey
    # island like every redesigned page, at its own size. Opened from the Sound icon in the Extensions row.
    s = add_import(s, 'import "../../yemi/notchsound" as NotchSound')
    if 'YEMI-Shell: Sound sources page' not in s:
        old = '    Component {id:audioApps;AudioShelf{}}'
        assert s.count(old) == 1, 'audio component'
        s = s.replace(old, '    Component {id:audioApps; /* YEMI-Shell: Sound sources page */ NotchSound.NotchSound{u:1}}')
        assert s.count('10:440,') == 2, '10:440'
        s = s.replace('10:440,', '10:800,')
        assert s.count('10:panel.audioBodyHeight,') == 2, '10:height'
        s = s.replace('10:panel.audioBodyHeight,', '10:300,')
        # (the Notifications and File tray patches add pages to the same list; any order)
        old = '|| panel.page===8 || panel.page===1'
        assert s.count(old) >= 3, 'lift'
        s = s.replace(old, '|| panel.page===8 || panel.page===1 || panel.page===10')
    return s

patch('rosa/overlays/IslandDashboard.qml', rosasound)

def rosacamera(s):
    # Camera mirror (owner, 2026-12-25, layout A) in place of rosa's (page 5, ShelfCamera): one lifted card,
    # the camera off until "Open camera", then the picture with Mirror, Light, Snapshot and Stop keys
    # (qi/yemi/notchcamera), on the grey island like every redesigned page.
    s = add_import(s, 'import "../../yemi/notchcamera" as NotchCamera')
    if 'YEMI-Shell: Camera mirror page' not in s:
        old = '    Component{id:cameraFull;ShelfCamera{}}'
        assert s.count(old) == 1, 'camera component'
        s = s.replace(old, '    Component{id:cameraFull; /* YEMI-Shell: Camera mirror page */ NotchCamera.NotchCamera{u:1}}')
        # page 5 only, not 15 ("15:480")
        assert len(re.findall(r'(?<![0-9])5:480,', s)) == 2, '5:480'
        s = re.sub(r'(?<![0-9])5:480,', '5:520,', s)
        # (other pages add themselves to the same list; any order)
        old = '|| panel.page===8 || panel.page===1'
        assert s.count(old) >= 3, 'lift'
        s = s.replace(old, '|| panel.page===8 || panel.page===1 || panel.page===5')
    return s

patch('rosa/overlays/IslandDashboard.qml', rosacamera)

def rosastorage(s):
    # Storage (owner, 2026-12-25) in place of rosa's (page 14, StorageShelf): the disk, the biggest folders and
    # rosa's cleanup, previews and apps tools as tiles (qi/yemi/notchstorage), on the grey island like every
    # redesigned page, at its own size (rosa gave page 14 no width; it took the shelf width).
    s = add_import(s, 'import "../../yemi/notchstorage" as NotchStorage')
    if 'YEMI-Shell: Storage page' not in s:
        old = '    Component{id:storage;StorageShelf{}}'
        assert s.count(old) == 1, 'storage component'
        s = s.replace(old, '    Component{id:storage; /* YEMI-Shell: Storage page */ NotchStorage.NotchStorage{u:1}}')
        assert s.count('12:500,') == 2, '12:500'
        s = s.replace('12:500,', '12:500,14:800,')
        assert s.count('14:460') == 2, '14:460'
        s = s.replace('14:460', '14:300')
        # (other pages add themselves to the same list; any order)
        old = '|| panel.page===8 || panel.page===1'
        assert s.count(old) >= 3, 'lift'
        s = s.replace(old, '|| panel.page===8 || panel.page===1 || panel.page===14')
    return s

patch('rosa/overlays/IslandDashboard.qml', rosastorage)

def rosanotifications(s):
    # The Notifications page (owner, 2026-12-25, layout B) in place of rosa's list (page 4, NotificationShelf):
    # apps down the left, the chosen app's notifications on a big lifted card (qi/yemi/notchnotif), on the grey
    # island like every redesigned page, at the Weather page's size.
    s = add_import(s, 'import "../../yemi/notchnotif" as NotchNotif')
    if 'YEMI-Shell: Notifications page' not in s:
        old = '    Component{id:notifications;NotificationShelf{notices:panel.notices}}'
        assert s.count(old) == 1, 'notifications component'
        s = s.replace(old, '    Component{id:notifications; /* YEMI-Shell: Notifications page */ NotchNotif.NotchNotif{u:1}}')
        # page 4 only, not 14 ("14:460" holds "4:460")
        assert len(re.findall(r'(?<![0-9])4:480,', s)) == 2, '4:480'
        s = re.sub(r'(?<![0-9])4:480,', '4:800,', s)
        assert len(re.findall(r'(?<![0-9])4:460,', s)) == 2, '4:460'
        s = re.sub(r'(?<![0-9])4:460,', '4:300,', s)
        # (the File tray patch adds page 6 to the same list; either may run first)
        old = '|| panel.page===8 || panel.page===1'
        assert s.count(old) >= 3, 'lift'
        s = s.replace(old, '|| panel.page===8 || panel.page===1 || panel.page===4')
    return s

patch('rosa/overlays/IslandDashboard.qml', rosanotifications)

def rosaclipboard(s):
    # The Clipboard page (owner, 2026-12-25; layout C "board" by default, A "row" to choose) in place of rosa's
    # clipboard (page 7, ClipboardShelf): qi/yemi/notchclip, on the grey island like every redesigned page,
    # at the Weather page's size (rosa's page was 1000 wide).
    s = add_import(s, 'import "../../yemi/notchclip" as NotchClip')
    if 'YEMI-Shell: Clipboard page' not in s:
        old = '    Component {id:clipboard;ClipboardShelf{}}'
        assert s.count(old) == 1, 'clipboard component'
        s = s.replace(old, '    Component {id:clipboard; /* YEMI-Shell: Clipboard page */ NotchClip.NotchClip{u:1}}')
        assert len(re.findall(r'(?<![0-9])7:1000,', s)) == 2, '7:1000'
        s = re.sub(r'(?<![0-9])7:1000,', '7:800,', s)
        old = '|| panel.page===8 || panel.page===1'
        assert s.count(old) >= 3, 'lift'
        s = s.replace(old, '|| panel.page===8 || panel.page===1 || panel.page===7')
    return s

patch('rosa/overlays/IslandDashboard.qml', rosaclipboard)

def rosalive(s):
    # The Live activities page (owner, 2026-12-25; layout B "list" by default, C "hero" to choose) in place of
    # rosa's list (page 11, ActivitiesShelf): qi/yemi/notchlive, on the grey island like every redesigned page,
    # at the Weather page's size.
    s = add_import(s, 'import "../../yemi/notchlive" as NotchLive')
    if 'YEMI-Shell: Live activities page' not in s:
        old = '    Component {id:activities;ActivitiesShelf{hub:panel.hub;onOpenPage:page=>panel.selectPage(page)}}'
        assert s.count(old) == 1, 'activities component'
        s = s.replace(old, '    Component {id:activities; /* YEMI-Shell: Live activities page */ NotchLive.NotchLive{u:1;hub:panel.hub;onOpenPage:page=>panel.selectPage(page)}}')
        assert len(re.findall(r'(?<![0-9])11:580,', s)) == 2, '11:580'
        s = re.sub(r'(?<![0-9])11:580,', '11:800,', s)
        old = '|| panel.page===8 || panel.page===1'
        assert s.count(old) >= 3, 'lift'
        s = s.replace(old, '|| panel.page===8 || panel.page===1 || panel.page===11')
    return s

patch('rosa/overlays/IslandDashboard.qml', rosalive)

def rosaawake(s):
    # The Stay awake page (owner, 2026-12-25; look A "ruler" by default, B "dial" and C "cup" to choose) in place
    # of rosa's (page 12, StayAwakeShelf): qi/yemi/notchawake, on the grey island, at the Weather page's size.
    s = add_import(s, 'import "../../yemi/notchawake" as NotchAwake')
    if 'YEMI-Shell: Stay awake page' not in s:
        old = '    Component {id:awake;StayAwakeShelf{}}'
        assert s.count(old) == 1, 'awake component'
        s = s.replace(old, '    Component {id:awake; /* YEMI-Shell: Stay awake page */ NotchAwake.NotchAwake{u:1}}')
        assert len(re.findall(r'(?<![0-9])12:500', s)) == 2, '12:500'
        s = re.sub(r'(?<![0-9])12:500', '12:800', s)
        assert len(re.findall(r'(?<![0-9])12:216', s)) == 2, '12:216'
        s = re.sub(r'(?<![0-9])12:216', '12:300', s)
        old = '|| panel.page===8 || panel.page===1'
        assert s.count(old) >= 3, 'lift'
        s = s.replace(old, '|| panel.page===8 || panel.page===1 || panel.page===12')
    return s

patch('rosa/overlays/IslandDashboard.qml', rosaawake)

# A notification arriving on the island (owner, 2026-12-26: "route notifications through the island"): our pop-up
# (qi/yemi/notchnotifpop, looks A drop card / B glance / C stack, Flags.islandNotifPop) in place of rosa's card
# and of its newer activity card; it tells the island its size, pages through rosa's queue and clears it; the
# notch turns the island's grey like the other pop-ups. The corner banners are off while rosa's island runs
# (qi/yemi/YemiShellRoot.qml).
def rosanotifpopdata(s):
    old = "'bt' /* YEMI-Shell: bt */"
    if 'YEMI-Shell: notif pop' not in s:
        assert s.count(old) == 1, 'supported'
        s = s.replace(old, old + ",'notif' /* YEMI-Shell: notif pop */")
    return s

patch('island-shelf/ActivityData.qml', rosanotifpopdata)

def rosanotifpopbody(s):
    s = add_import(s, 'import "../../yemi/notchnotifpop" as NotchNotifPop')
    if 'YEMI-Shell: notif pop' not in s:
        old = '    signal notifDone()\n'
        assert s.count(old) == 1, 'signal'
        s = s.replace(old, old + '    signal notifScroll(int step) // YEMI-Shell: notif pop\n    signal notifClear()\n')
        old = '    readonly property real want: card.item && card.item.wantH !== undefined ? card.item.wantH : 0\n'
        assert s.count(old) == 1, 'want'
        s = s.replace(old, old + '    readonly property real wantW: card.item && card.item.wantW !== undefined ? card.item.wantW : 0\n')
        old = '        id: notifCard\n        NotifCard {\n'
        assert s.count(old) == 1, 'notifCard'
        s = s.replace(old, '        id: notifCard\n        NotchNotifPop.NotifPop {\n'
                           '            onScroll: (step) => body.notifScroll(step)\n'
                           '            onClearAll: body.notifClear()\n')
    return s

patch('rosa/overlays/IslandBody.qml', rosanotifpopbody)

def rosanotifpopwindow(s):
    if 'YEMI-Shell: notif pop' not in s:
        old = '                    onNotifDone: win.hub.doneNotif()\n'
        assert s.count(old) == 1, 'onNotifDone'
        s = s.replace(old, old + '                    onNotifScroll: (step) => win.hub.scrollNotif(step) // YEMI-Shell: notif pop\n'
                                 '                    onNotifClear: { win.hub.dropNotif(); win.hub.dismiss() }\n')
        old = ('              : win.wideKind === "notif"\n'
               '              ? Math.max(IslandConfig.s("wideHeight") + (win.notifTools ? 40 : 0), body.want + 24)\n')
        assert s.count(old) == 1, 'wideTall'
        s = s.replace(old, '              : win.wideKind === "notif"\n              ? body.want + 24 /* YEMI-Shell: notif pop */\n')
        old = 'target: pill.newEvent ? 320:win.wideKind === "osd"'
        assert s.count(old) == 1, 'wideSpan'
        s = s.replace(old, 'target: pill.newEvent ? 320:win.wideKind === "notif" && body.wantW > 0 ? body.wantW + 24 /* YEMI-Shell: notif pop */ : win.wideKind === "osd"')
        old = '    readonly property bool liftPop: win.powerQuiet || win.hub.kind === "osd"\n'
        assert s.count(old) == 1, 'liftPop'
        s = s.replace(old, '    readonly property bool liftPop: win.powerQuiet || win.hub.kind === "osd" || win.hub.kind === "notif"\n')
    return s

patch('rosa/overlays/IslandWindow.qml', rosanotifpopwindow)

def rosanotifpoproute(s):
    # Every notification goes to rosa's island (YEMI SHELL's placement setting said "corner", and the corner
    # banners are off while rosa's island runs); with the island off they still fall back to the banners.
    old = "const destination=rule.placement || prefs.notifications.placement"
    if 'YEMI-Shell: notif pop' not in s:
        assert s.count(old) == 1, 'destination'
        s = s.replace(old, "const destination='island' /* YEMI-Shell: notif pop: every notification through rosa's island */")
    return s

patch('ui/topbar/statusarea/notifcenter/NotifService.qml', rosanotifpoproute)

def rosanotifpopquiet(s):
    # No coloured glow, ring or rim round the island while a grey pop-up shows (the notification card glowed in
    # the app's colour); the island is one calm grey piece like the other pop-ups.
    s = s.replace('!win.droppyCompact && !win.powerQuiet && IslandConfig.s("glow")', '!win.droppyCompact && !win.liftPop && IslandConfig.s("glow")')
    s = s.replace('!win.droppyCompact && !win.powerQuiet && (opacity > 0.01)', '!win.droppyCompact && !win.liftPop && (opacity > 0.01)')
    old = '                visible:win.wideKind!=="media" && !pill.newEvent\n                anchors.fill: parent\n                radius: surface.corner\n'
    if s.count(old) == 1:
        s = s.replace(old, '                visible:win.wideKind!=="media" && !pill.newEvent && !win.liftPop // YEMI-Shell: pop-ups quiet\n                anchors.fill: parent\n                radius: surface.corner\n')
    # and a plain black shadow, not one tinted with the app's colour
    s = s.replace('!win.droppyCompact && IslandConfig.s("tintShadow")', '!win.droppyCompact && !win.liftPop && IslandConfig.s("tintShadow")')
    return s

patch('rosa/overlays/IslandWindow.qml', rosanotifpopquiet)

# The island's other pop-ups in the one design (owner, 2026-12-26: "they're all looking good"): our NotchEvent
# (qi/yemi/notchevents) in place of rosa's ActivitySurface, as a pill in the notch (copied, caps lock, keyboard
# layout, workspace, sound output, Do not disturb, print, done / failed) and as a lifted card when the island
# opens (call with Decline / Accept, timer, alarm, reminder, recording, command, device battery, weather). The
# notch turns grey for them like the other pop-ups, the card sets the island's size, corners stay rounded
# rectangles (never an oval).
def rosaeventspill(s):
    s = add_import(s, 'import "../../yemi/notchevents" as NotchEvents')
    old = "    ActivitySurface{id:eventSurface;objectName:'activity-compact';"
    if s.count(old) == 1:
        s = s.replace(old, "    NotchEvents.NotchEvent{id:eventSurface;objectName:'activity-compact'; /* YEMI-Shell: events */ ")
    return s

patch('rosa/overlays/IslandPill.qml', rosaeventspill)

def rosaeventsbody(s):
    s = add_import(s, 'import "../../yemi/notchevents" as NotchEvents')
    old = "    Component{id:newEventCard;ActivitySurface{activity:eventData.value;presentation:'expanded';property real wantH:implicitHeight;onAction:(name,value)=>{"
    if s.count(old) == 1:
        s = s.replace(old, "    Component{id:newEventCard;NotchEvents.NotchEvent{activity:eventData.value;presentation:'expanded';call:body.call; /* YEMI-Shell: events */ onAction:(name,value)=>{if(name==='accept'){body.callAccept();return}if(name==='decline'){body.callDecline();return}")
    return s

patch('rosa/overlays/IslandBody.qml', rosaeventsbody)

def rosaeventswindow(s):
    if 'YEMI-Shell: events' not in s:
        old = 'target: pill.newEvent ? (win.wideKind==="notif" ? Math.max(88,body.want+24):64):'
        assert s.count(old) == 1, 'wideTall'
        s = s.replace(old, 'target: pill.newEvent ? Math.max(64, body.want + 24) /* YEMI-Shell: events */ :')
        old = 'target: pill.newEvent ? 320:'
        assert s.count(old) == 1, 'wideSpan'
        s = s.replace(old, 'target: pill.newEvent ? (body.wantW > 0 ? body.wantW : 320):')
        old = '|| win.hub.kind === "notif"\n'
        assert s.count(old) == 1, 'liftPop'
        s = s.replace(old, '|| win.hub.kind === "notif" || pill.newEvent\n')
        old = 'pill.newEvent ? (win.wide && win.wideKind==="notif" ? Math.min(32,surface.height/2):surface.height/2)'
        assert s.count(old) == 1, 'corner'
        s = s.replace(old, 'pill.newEvent ? (win.wide ? Math.min(30,surface.height/2):surface.height/2)')
    return s

patch('rosa/overlays/IslandWindow.qml', rosaeventswindow)

def rosaeventscontext(s):
    # The command card shows the command: rosa passed the pill's empty context ({} is truthy), so the command's
    # line and result were lost.
    old = "context:body.activityContext || ("
    if s.count(old) == 1:
        s = s.replace(old, "context:(body.activityContext && body.activityContext.title ? body.activityContext : null) /* YEMI-Shell: events */ || (")
    return s

patch('rosa/overlays/IslandBody.qml', rosaeventscontext)

def rosaeventsdesk(s):
    # The workspace switch pop-up (owner, 2026-12-26: approved the row of numbers); rosa had switched it off for a
    # persistent selector this shell does not use.
    old = '        if(key === "desk")return false // Replaced by the opt-in persistent selector.\n'
    if s.count(old) == 1:
        s = s.replace(old, '        // YEMI-Shell: events: the workspace pop-up is on (the owner\'s row of numbers)\n')
    return s

patch('rosa/services/IslandConfig.qml', rosaeventsdesk)

def rosaeventsshot(s):
    # The screenshot card in the one design (qi/yemi/notchevents/ShotPop.qml): picture (tap opens, drag out),
    # Edit, Copy, Folder (rosa's folder key called a yemi-shell-finder this shell does not have).
    old = '        id: shotCard\n        ShotCard {\n'
    if s.count(old) == 1:
        s = s.replace(old, '        id: shotCard\n        NotchEvents.ShotPop { // YEMI-Shell: events: screenshot\n')
    return s

patch('rosa/overlays/IslandBody.qml', rosaeventsshot)

def rosaeventsroute(s):
    # A sound output change opens as a card, so "Switch back" can be tapped.
    old = '        || win.hub.kind === "weather"\n'
    if 'YEMI-Shell: events: route' not in s:
        assert s.count(old) == 1, 'bigEvent weather'
        s = s.replace(old, old + '        || win.hub.kind === "route" // YEMI-Shell: events: route\n')
    return s

patch('rosa/overlays/IslandWindow.qml', rosaeventsroute)

def rosaeventsawaysrc(s):
    # While you were away (owner, 2026-12-26): coming back after 5 minutes idle (or the lock screen) with new
    # notifications asks for the "Welcome back" card (qi/yemi/notchevents/EventMemory.qml counts them).
    s = add_import(s, 'import "../../yemi/notchevents" as NotchEventsMem')
    s = add_import(s, 'import "../../yemi/notchevents/notchevents.js" as NotchEventsJs')
    if 'YEMI-Shell: events: away' not in s:
        old = '    property int lastDesk: -1\n'
        assert s.count(old) == 1, 'lastDesk'
        s = s.replace(old, '    // YEMI-Shell: events: away\n'
                           '    Connections {\n'
                           '        target: NotchEventsMem.EventMemory\n'
                           '        function onBack(total) { src.hub.flash("away", "", NotchEventsJs.awayText(total), -1, true); }\n'
                           '    }\n\n' + old)
    return s

patch('rosa/overlays/IslandSources.qml', rosaeventsawaysrc)

def rosaeventsawaywin(s):
    old = '        || win.hub.kind === "route" // YEMI-Shell: events: route\n'
    if 'YEMI-Shell: events: away' not in s:
        assert s.count(old) == 1, 'route bigEvent'
        s = s.replace(old, old + '        || win.hub.kind === "away" // YEMI-Shell: events: away\n')
    return s

patch('rosa/overlays/IslandWindow.qml', rosaeventsawaywin)

def rosaeventsmoresrc(s):
    # Remind me later brings a notification back on the island; a new count of system updates asks for the
    # updates card (owner, 2026-12-26; qi/yemi/notchevents/EventMemory.qml).
    if 'YEMI-Shell: events: later' not in s:
        old = '    // YEMI-Shell: events: away\n'
        assert s.count(old) == 1, 'away block'
        s = s.replace(old, '    // YEMI-Shell: events: later, updates\n'
                           '    Connections {\n'
                           '        target: NotchEventsMem.EventMemory\n'
                           '        function onDue(entry) { src.hub.arrive({ app: entry.app || "", summary: entry.summary || "", body: entry.body || "",\n'
                           '                                                 image: entry.image || "", icon: entry.icon || "", critical: false, live: null }); }\n'
                           '        function onUpdatesReady(count) { src.hub.flash("updates", "", NotchEventsJs.updatesText(count), -1, true); }\n'
                           '    }\n' + old)
    return s

patch('rosa/overlays/IslandSources.qml', rosaeventsmoresrc)

def rosaeventsmorewin(s):
    old = '        || win.hub.kind === "away" // YEMI-Shell: events: away\n'
    if 'YEMI-Shell: events: updates' not in s:
        assert s.count(old) == 1, 'away bigEvent'
        s = s.replace(old, old + '        || win.hub.kind === "updates" // YEMI-Shell: events: updates\n')
    return s

patch('rosa/overlays/IslandWindow.qml', rosaeventsmorewin)

def rosafavourites(s):
    if 'function passesDnd' in s: return s    # notiflevels (below) took this rule over
    # Favourite people get through Do not disturb (Flags.islandFavourites, qi/yemi/notchevents/notchevents.js).
    s = add_import(s, 'import "../../../../../singletons" as QsSingletonsFav')
    s = add_import(s, 'import "../../../../yemi/notchevents/notchevents.js" as NotchEventsFav')
    old = "(!root.dndEnabled || FocusState.permits(notification))"
    if 'YEMI-Shell: favourites' not in s:
        assert s.count(old) == 1, 'present dnd'
        s = s.replace(old, "(!root.dndEnabled || FocusState.permits(notification) || NotchEventsFav.isFavourite(QsSingletonsFav.Flags.islandFavourites, notification.appName, notification.summary) /* YEMI-Shell: favourites */)")
    return s

patch('ui/topbar/statusarea/notifcenter/NotifService.qml', rosafavourites)

# Owner, 2026-12-26: the Settings window's frame in look A (the island's grey stage, the sidebar on a lifted card), on
# the shell's one look (singletons/Look.qml, quickshell/look/), so a later material (glass) changes everything at once.
# Only the frame: the pages stay as they are (the owner designs them). Dynamic Island is first and opens first.
LOOK_IMPORT = 'import "../../look" as LookParts'

def settingslook(s):
    s = add_import(s, SINGLETONS)
    s = add_import(s, LOOK_IMPORT)
    if 'YEMI-Shell: look A' in s:
        return s
    reps = [
        ("radius:18;color:window.nativeGlass ? 'transparent' : Theme.isLight ? '#fafafa':'#1c1c1e';clip:true",
         "radius:18;color:QsSingletons.Look.stage /* YEMI-Shell: look A, the stage */;clip:true"),
        ("color:window.nativeGlass ? (Theme.isLight ? '#80e9e9ed':'#70202022') : (Theme.isLight ? '#e9e9ed':'#222326');border.width:0",
         "color:'transparent';border.width:0\n    LookParts.Card{objectName:'yemiSidebarCard';anchors.fill:parent;anchors.margins:12;anchors.rightMargin:2;z:-1} // YEMI-Shell: the sidebar on a lifted card"),
        ("anchors.fill:parent;anchors.margins:14;anchors.rightMargin:8;spacing:6",
         "anchors.fill:parent;anchors.margins:24;anchors.rightMargin:14;spacing:6"),
        ("color:Theme.isLight ? '#fafafa':'#1c1c1e';radius:0",
         "color:'transparent';radius:0"),
        ("color:Theme.isLight ? '#14000000':'#18ffffff'\n       border.width:search.activeFocus ? 2:0",
         "color:QsSingletons.Look.well\n       border.width:search.activeFocus ? 2:0"),
        ("font.family:'SF Pro Text';font.pixelSize:16;font.weight:Font.DemiBold;color:Theme.textPrimary;elide:Text.ElideRight",
         "font.family:QsSingletons.Look.font;font.pixelSize:22;font.weight:Font.DemiBold;color:QsSingletons.Look.text;elide:Text.ElideRight"),
        ("Quickshell.env('YEMI_SHELL_PAGE') || SettingsPreferences.lastPage",
         "Quickshell.env('YEMI_SHELL_PAGE') || 'island' /* YEMI-Shell: opens on the Dynamic Island page */"),
    ]
    for old, new in reps:
        assert s.count(old) == 1, 'settings look: ' + old[:50]
        s = s.replace(old, new)
    return s

patch('settingsapp/SettingsWindow.qml', settingslook)


def settingssidebarlook(s):
    s = add_import(s, SINGLETONS)
    if 'YEMI-Shell: look A' in s:
        return s
    old = "readonly property color ink: selected ? (Theme.luma(Theme.accent)>.58 ? '#161616' : 'white') : Theme.textPrimary"
    assert s.count(old) == 1, 'sidebar ink'
    s = s.replace(old, "readonly property color ink: QsSingletons.Look.text /* YEMI-Shell: look A */")
    old = "color: entry.selected ? Theme.accent : entry.down ? Theme.fillControl : entry.hovered ? Theme.fillHover : 'transparent'"
    assert s.count(old) == 1, 'sidebar fill'
    s = s.replace(old, "color: entry.selected ? QsSingletons.Look.accentSoft : entry.down ? QsSingletons.Look.pillHover : entry.hovered ? QsSingletons.Look.pill : 'transparent'")
    return s

patch('settingsapp/SettingsSidebar.qml', settingssidebarlook)

def settingsislandfirst(s):
    if 'YEMI-Shell: island first' in s:
        return s
    old = " readonly property var groups:[\n  ['account'],"
    assert s.count(old) == 1, 'groups'
    s = s.replace(old, " readonly property var groups:[ // YEMI-Shell: island first\n  ['island'],['account'],")
    old = "['controlcenter','widgets','island','capture','compositor','about']"
    assert s.count(old) == 1, 'last group'
    s = s.replace(old, "['controlcenter','widgets','capture','compositor','about']")
    return s

def settingsbarisland(s):
    """The owner, 2026-12-28: the bar's page and the island's page in one section, "Bar & Island", first in the sidebar."""
    if 'firstSection' in s:
        return s
    for old, new in ((" // YEMI-Shell: island first\n  ['island'],", " // YEMI-Shell: island first, with the bar\n  ['island','menubar'],"),
                     ("'appearance','menubar',", "'appearance',"),
                     (" readonly property var sidebar:{\n", " // the first group's name, while both of its pages are listed (the single island and the Pill have no bar)\n"
                      " readonly property string firstSection:groups[0].every(id=>page(id)) ? 'Bar & Island':''\n readonly property var sidebar:{\n")):
        assert s.count(old) == 1, 'bar and island: ' + old[:40]
        s = s.replace(old, new)
    return s

def settingssidebarsection(s):
    if 'firstSection' in s:
        return s
    old = '    Keys.onReturnPressed: activateCurrent()\n    Keys.onEnterPressed'
    assert s.count(old) == 1, 'sidebar header'
    return s.replace(old, """    header: Item { // YEMI-Shell: the name of the first section, the bar and the island
        width: list.width; height: section.visible ? 26 : 0
        Text {
            id: section
            objectName: 'firstSection'
            text: list.query ? '' : SettingsCatalog.firstSection
            visible: !!text
            x: 8; anchors.verticalCenter: parent.verticalCenter
            color: QsSingletons.Look.textDim
            font.family: QsSingletons.Look.font; font.pixelSize: QsSingletons.Look.size.sm
        }
    }
""" + old)

patch('services/SettingsCatalog.qml', settingsislandfirst)
patch('services/SettingsCatalog.qml', settingsbarisland)
patch('settingsapp/SettingsSidebar.qml', settingssidebarsection)





# Owner, 2026-12-26: a running stopwatch shows on the resting island (the stopwatch face: ring, chip or tiles), in
# place of rosa's own stopwatch line. Flags.islandRestStopwatch ("off" leaves rosa's). A timer and a stopwatch each
# follow their own setting: SW_OFF is the setting of whichever one the island shows.
SW_OFF = '(Timers.soonest && Timers.soonest.id === "stopwatch" ? QsSingletons.Flags.islandRestStopwatch : QsSingletons.Flags.islandRestTimer)'

STOPWATCH_FACE = """            NotchRest.StopwatchFace {
                id: stopwatchFace
                objectName: "stopwatchFace"
                anchors.centerIn: parent
                h: pill.height
                look: QsSingletons.Flags.islandRestStopwatch
                secs: pill.stopwatchShown ? Timers.left(Timers.soonest) : 0
                running: !!Timers.soonest && Timers.soonest.running
                accent: QsSingletons.Theme.vermLit
                well: QsSingletons.IslandTint.well
                now: tick.date
                opacity: pill.stopwatchShown ? 1 : 0
                visible: opacity > 0.01
                Behavior on opacity { NumberAnimation { duration: 220 } }
            }
"""

def rosareststopwatch(s):
    if 'YEMI-Shell: stopwatch face' not in s:
        old = '    // YEMI-Shell: music face (a song playing while the island rests)\n'
        assert s.count(old) == 1, 'music face first'
        s = s.replace(old, '    // YEMI-Shell: stopwatch face (a stopwatch running while the island rests)\n'
                           '    readonly property bool stopwatchShown: pill.kind === "timer" && !pill.flashing && QsSingletons.Flags.islandRestStopwatch !== "off"\n'
                           '        && !!Timers.soonest && Timers.soonest.id === "stopwatch"\n' + old)
        old = 'readonly property real coreW:Math.max(pill.timerShown ? timerFace.implicitWidth : '
        assert s.count(old) == 1, 'coreW'
        s = s.replace(old, 'readonly property real coreW:Math.max(pill.stopwatchShown ? stopwatchFace.implicitWidth : pill.timerShown ? timerFace.implicitWidth : ')
        old = '        visible:!pill.newEvent && pill.persistentIndicator && !pill.timerShown\n'
        assert s.count(old) == 1, 'persistent row'
        s = s.replace(old, '        visible:!pill.newEvent && pill.persistentIndicator && !pill.timerShown && !pill.stopwatchShown\n')
        old = '    readonly property bool newEvent:eventData.supported && !pill.timerShown '
        assert s.count(old) == 1, 'newEvent'
        s = s.replace(old, '    readonly property bool newEvent:eventData.supported && !pill.timerShown && !pill.stopwatchShown ')
        old = '            NotchRest.TimerFace {\n'
        assert s.count(old) == 1, 'timer face block'
        s = s.replace(old, STOPWATCH_FACE + old)
    return s

patch('rosa/overlays/IslandPill.qml', rosareststopwatch)

def rosawinstopwatch(s):
    if 'YEMI-Shell: stopwatch follows its own setting' not in s:
        old = '    readonly property bool restTimer: QsSingletons.Flags.islandRestTimer !== "off" && win.hub.kind === "timer"'
        assert s.count(old) == 1, 'restTimer'
        s = s.replace(old, '    // YEMI-Shell: stopwatch follows its own setting\n'
                           '    readonly property bool restTimer: ' + SW_OFF + ' !== "off" && win.hub.kind === "timer"')
        old = '            return QsSingletons.Flags.islandRestTimer !== "off" ? -1 : Timers.soonest'
        assert s.count(old) == 1, 'rim'
        s = s.replace(old, '            return ' + SW_OFF + ' !== "off" ? -1 : Timers.soonest')
        old = 'IslandConfig.on("timer") && Timers.anyRunning && QsSingletons.Flags.islandRestTimer === "off"\n'
        assert s.count(old) == 1, 'sand'
        s = s.replace(old, 'IslandConfig.on("timer") && Timers.anyRunning && ' + SW_OFF + ' === "off"\n')
    return s

patch('rosa/overlays/IslandWindow.qml', rosawinstopwatch)

def rosaislandstopwatch(s):
    if 'YEMI-Shell: stopwatch on the island' not in s:
        old = 'Timers.anyRunning && QsSingletons.Flags.islandRestTimer === "off") // YEMI-Shell: timer on the island\n'
        assert s.count(old) == 1, 'left timer'
        s = s.replace(old, 'Timers.anyRunning && ' + SW_OFF + ' === "off") // YEMI-Shell: timer on the island; YEMI-Shell: stopwatch on the island\n')
    return s

patch('rosa/overlays/Island.qml', rosaislandstopwatch)

# Owner, 2026-12-26: start, stop and reset the stopwatch from the command line (qs ipc call rosaIsland stopwatch ...).
def rosaipcstopwatch(s):
    if 'YEMI-Shell: stopwatch ipc' not in s:
        old = '        function untimer(id: string): void {'
        assert s.count(old) == 1, 'untimer'
        s = s.replace(old, '        function stopwatch(action: string): string { // YEMI-Shell: stopwatch ipc\n'
                           '            if (action === "start") Timers.resume("stopwatch");\n'
                           '            else if (action === "stop") Timers.pause("stopwatch");\n'
                           '            else if (action === "toggle") Timers.toggle("stopwatch");\n'
                           '            else if (action === "reset") Timers.cancel("stopwatch");\n'
                           '            else if (action !== "status") return "start|stop|toggle|reset|status";\n'
                           '            return String(Timers.left(Timers.find("stopwatch")));\n'
                           '        }\n' + old)
    return s

patch('rosa/overlays/Island.qml', rosaipcstopwatch)


# Owner, 2026-12-26: Settings → Dynamic Island, card 1 "Island" in the page design A (Stack): a lifted card from the
# shell's shared parts (quickshell/look/) with choice buttons in place of the drop-down lists. The rest of the page is
# untouched until the owner designs its next card.
def rosaislandcard(s):
    s = add_import(s, 'import "../../../../look" as LookParts')
    if 'YEMI-Shell: island card, look A' in s:
        return s
    a = s.find('    // YEMI-Shell: island kind. Which island')
    b = s.find('    ContentSection{title:I18n.tr("Shape & Material")')
    assert a >= 0 and b > a, 'island section'
    new = """    // YEMI-Shell: island card, look A (owner, 2026-12-26): the desktop style as choice buttons. The Island and Mac styles
    // always show the Dynamic Mac Island: the Original Island is parked (modules/island/lib/style.js), so no island choice.
    // (It replaces the "YEMI-Shell: island kind" drop-downs; those words stay here so that patch counts as done.)
    LookParts.Section {
        objectName: "yemiIslandCard"
        Layout.fillWidth: true
        title: "Dynamic Island"
        LookParts.Choice {
            objectName: "yemiBarStyle"
            Layout.fillWidth: true
            label: "Desktop style"
            hint: root.islandOn ? "Dynamic Island and Mac both show the Dynamic Mac Island" : "The Pill has no Dynamic Island: pick Dynamic Island or Mac to set it up"
            // the Mac style is called Mac, and saved as "mac"
            options: [{ key: "pill", label: "Pill" }, { key: "island", label: "Dynamic Island" }, { key: "mac", label: "Mac" }]
            current: ["pill", "island", "mac"].indexOf(QsSingletons.Flags.barStyle) >= 0 ? QsSingletons.Flags.barStyle : "pill"
            onPicked: key => QsSingletons.Flags.barStyle = key
        }
    }
"""
    return s[:a] + new + s[b:]

patch('ui/settings/pages/RosaPage.qml', rosaislandcard)
# Owner, 2026-12-26: a running Pomodoro shows on the resting island (the Pomodoro face: ring, chip or bar), in place of
# the resting clock and of the music face; a timer comes first. Flags.islandRestPomodoro ("off" shows nothing for it).
POMO_FACE = """            NotchRest.PomodoroFace {
                id: pomodoroFace
                objectName: "pomodoroFace"
                anchors.centerIn: parent
                h: pill.height
                look: QsSingletons.Flags.islandRestPomodoro
                phase: Native.PomodoroState.t.currentPhase
                secs: Native.PomodoroState.t.remainingSeconds
                phaseSecs: Native.PomodoroState.t.phaseTime
                done: Native.PomodoroState.t.completedCycles
                rounds: Native.PomodoroState.t.cyclesBeforeLongBreak
                running: !Native.PomodoroState.t.pomodoroPaused
                accent: QsSingletons.Theme.vermLit
                now: tick.date
                opacity: pill.pomoShown ? 1 : 0
                visible: opacity > 0.01
                Behavior on opacity { NumberAnimation { duration: 220 } }
            }
"""

def rosarestpomodoro(s):
    if 'YEMI-Shell: pomodoro face' not in s:
        old = '    readonly property bool musicShown: pill.compactMedia && QsSingletons.Flags.islandRestMusic !== "off"\n'
        assert s.count(old) == 1, 'musicShown'
        s = s.replace(old, '    // YEMI-Shell: pomodoro face (a Pomodoro running while the island rests; it comes before the music face)\n'
                           '    readonly property bool pomoShown: QsSingletons.Flags.islandRestPomodoro !== "off" && Native.PomodoroState.t.pomodoroRunning\n'
                           '        && (pill.kind === "" || pill.kind === "clock" || pill.kind === "media") && !pill.flashing && !pill.crabOn\n'
                           '    readonly property bool musicShown: pill.compactMedia && QsSingletons.Flags.islandRestMusic !== "off" && !pill.pomoShown\n')
        old = '    readonly property bool restShown: pill.restOn && (pill.kind === "" || pill.kind === "clock") && !pill.flashing && !pill.crabOn\n'
        assert s.count(old) == 1, 'restShown'
        s = s.replace(old, '    readonly property bool restShown: pill.restOn && (pill.kind === "" || pill.kind === "clock") && !pill.flashing && !pill.crabOn && !pill.pomoShown\n')
        old = 'readonly property real coreW:Math.max(pill.stopwatchShown ? '
        assert s.count(old) == 1, 'coreW'
        s = s.replace(old, 'readonly property real coreW:Math.max(pill.pomoShown ? pomodoroFace.implicitWidth : pill.stopwatchShown ? ')
        old = '            NotchRest.StopwatchFace {\n'
        assert s.count(old) == 1, 'stopwatch face block'
        s = s.replace(old, POMO_FACE + old)
    return s

patch('rosa/overlays/IslandPill.qml', rosarestpomodoro)

# ... and the resting island grows to 38 while it shows (like music and timers); the music glow steps aside
def rosawinpomodoro(s):
    if 'YEMI-Shell: pomodoro tall' not in s:
        old = '    readonly property bool restMusic: QsSingletons.Flags.islandRestMusic !== "off" && win.hub.miniMedia && !win.wide && !win.liftPop\n'
        assert s.count(old) == 1, 'restMusic'
        s = s.replace(old, old + '    // YEMI-Shell: pomodoro tall\n'
                           '    readonly property bool restPomo: QsSingletons.Flags.islandRestPomodoro !== "off" && QsSvc.TimerService.pomodoroRunning\n'
                           '        && (win.hub.kind === "" || win.hub.kind === "clock" || win.hub.kind === "media") && !win.wide && !win.liftPop\n')
        old = '(win.restMusic || win.restTimer) ? Math.max(IslandConfig.s("pillHeight"), 38)'
        assert s.count(old) == 1, 'pillH'
        s = s.replace(old, '(win.restMusic || win.restTimer || win.restPomo) ? Math.max(IslandConfig.s("pillHeight"), 38)')
        old = '    readonly property bool restGlow: QsSingletons.Flags.islandRestMusic === "glow" && win.hub.miniMedia && !win.wide && !win.liftPop\n'
        assert s.count(old) == 1, 'restGlow'
        s = s.replace(old, old.replace(' && !win.liftPop\n', ' && !win.liftPop && !win.restPomo\n'))
    return s

patch('rosa/overlays/IslandWindow.qml', rosawinpomodoro)


# Owner, 2026-12-26: the Dynamic Island is only in the Dynamic Island and Mac styles, so in the Pill style the island's
# settings do not show: the Dynamic Island page keeps only card 1 (the desktop style).
def rosaislandonly(s):
    if 'YEMI-Shell: island only' in s:
        return s
    old = '    property bool weatherLocationRevealed:false\n'
    assert s.count(old) == 1, 'island only anchor'
    s = s.replace(old, old + '    readonly property bool islandOn: QsSingletons.Flags.barStyle !== "pill" // YEMI-Shell: island only (the Pill has no Dynamic Island)\n')
    n1 = len(re.findall(r'(?m)^    ContentSection\{', s))
    s = re.sub(r'(?m)^    ContentSection\{', '    ContentSection{visible:root.islandOn;', s)
    n2 = len(re.findall(r'(?m)^    ContentSection \{\n', s))
    s = re.sub(r'(?m)^    ContentSection \{\n', '    ContentSection {\n        visible: root.islandOn\n', s)
    assert n1 + n2 >= 10, 'island only sections %d' % (n1 + n2)
    old = 'model: root.advancedOptions ? Rosa.IslandConfig.groups:[]'
    assert s.count(old) == 1, 'advanced groups'
    s = s.replace(old, 'model: root.islandOn && root.advancedOptions ? Rosa.IslandConfig.groups:[]')
    return s

patch('ui/settings/pages/RosaPage.qml', rosaislandonly)
# Owner, 2026-12-26: a meeting about to start shows on the resting island (the meeting face: ring, join, app or big)
# in place of rosa's left bubble; it comes before Pomodoro, the music face and the resting clock; a timer comes first.
# A tap on the island joins. Flags.islandRestMeeting ("off" leaves rosa's left bubble).
MEET_FACE = """            NotchRest.MeetingFace {
                id: meetingFace
                objectName: "meetingFace"
                anchors.centerIn: parent
                h: pill.height
                look: QsSingletons.Flags.islandRestMeeting
                title: QsSvcBt.Reminders.meeting ? QsSvcBt.Reminders.meeting.title : ""
                link: QsSvcBt.Reminders.meeting ? QsSvcBt.Reminders.meeting.link : ""
                startMs: QsSvcBt.Reminders.meeting ? QsSvcBt.Reminders.meeting.startMs : 0
                progress: QsSvcBt.Reminders.meeting ? QsSvcBt.Reminders.meeting.progress : 0
                nowMs: QsSvcBt.Reminders.now
                opacity: pill.meetingShown ? 1 : 0
                visible: opacity > 0.01
                Behavior on opacity { NumberAnimation { duration: 220 } }
            }
"""

def rosarestmeeting(s):
    if 'YEMI-Shell: meeting face' not in s:
        old = '    // YEMI-Shell: pomodoro face '
        assert s.count(old) == 1, 'pomodoro face first'
        s = s.replace(old, '    // YEMI-Shell: meeting face (a meeting about to start while the island rests; before Pomodoro and music)\n'
                           '    readonly property bool meetingShown: QsSingletons.Flags.islandRestMeeting !== "off" && QsSvcBt.Reminders.meeting !== null\n'
                           '        && (pill.kind === "" || pill.kind === "clock" || pill.kind === "media") && !pill.flashing && !pill.crabOn\n' + old)
        old = '        && (pill.kind === "" || pill.kind === "clock" || pill.kind === "media") && !pill.flashing && !pill.crabOn\n    readonly property bool musicShown: pill.compactMedia && QsSingletons.Flags.islandRestMusic !== "off" && !pill.pomoShown\n'
        assert s.count(old) == 1, 'pomo + music'
        s = s.replace(old, '        && (pill.kind === "" || pill.kind === "clock" || pill.kind === "media") && !pill.flashing && !pill.crabOn && !pill.meetingShown\n'
                           '    readonly property bool musicShown: pill.compactMedia && QsSingletons.Flags.islandRestMusic !== "off" && !pill.pomoShown && !pill.meetingShown\n')
        old = ' && !pill.flashing && !pill.crabOn && !pill.pomoShown\n'
        assert s.count(old) == 1, 'restShown'
        s = s.replace(old, ' && !pill.flashing && !pill.crabOn && !pill.pomoShown && !pill.meetingShown\n')
        old = 'readonly property real coreW:Math.max(pill.pomoShown ? '
        assert s.count(old) == 1, 'coreW'
        s = s.replace(old, 'readonly property real coreW:Math.max(pill.meetingShown ? meetingFace.implicitWidth : pill.pomoShown ? ')
        old = '            NotchRest.PomodoroFace {\n'
        assert s.count(old) == 1, 'pomodoro face block'
        s = s.replace(old, MEET_FACE + old)
    return s

patch('rosa/overlays/IslandPill.qml', rosarestmeeting)

# ... the island grows to 38 while it shows, the music glow steps aside, and a tap joins the meeting
def rosawinmeeting(s):
    if 'YEMI-Shell: meeting tall' not in s:
        old = '    // YEMI-Shell: pomodoro tall\n'
        assert s.count(old) == 1, 'pomodoro tall'
        s = s.replace(old, '    // YEMI-Shell: meeting tall\n'
                           '    readonly property bool restMeeting: QsSingletons.Flags.islandRestMeeting !== "off" && QsSvc.Reminders.meeting !== null\n'
                           '        && (win.hub.kind === "" || win.hub.kind === "clock" || win.hub.kind === "media") && !win.wide && !win.liftPop\n' + old)
        old = '(win.restMusic || win.restTimer || win.restPomo) ?'
        assert s.count(old) == 1, 'pillH'
        s = s.replace(old, '(win.restMusic || win.restTimer || win.restPomo || win.restMeeting) ?')
        old = ' && !win.liftPop && !win.restPomo\n'
        assert s.count(old) == 1, 'restGlow'
        s = s.replace(old, ' && !win.liftPop && !win.restPomo && !win.restMeeting\n')
        old = '        // YEMI-Shell: tap opens the dashboard, also while music plays\n'
        assert s.count(old) == 1, 'tap'
        s = s.replace(old, '        if(win.restMeeting && QsSvc.Reminders.meeting!==null){Qt.openUrlExternally(QsSvc.Reminders.meeting.link);return} // YEMI-Shell: the meeting face joins\n' + old)
    return s

patch('rosa/overlays/IslandWindow.qml', rosawinmeeting)

# ... and rosa's left bubble for the meeting steps aside while the face shows it
def rosaislandmeeting(s):
    if 'YEMI-Shell: meeting on the island' not in s:
        old = '        if (QsSvc.Reminders.meeting !== null)\n            return "meeting";\n'
        assert s.count(old) == 1, 'left meeting'
        s = s.replace(old, '        if (QsSvc.Reminders.meeting !== null && QsSingletons.Flags.islandRestMeeting === "off") // YEMI-Shell: meeting on the island\n            return "meeting";\n')
    return s

patch('rosa/overlays/Island.qml', rosaislandmeeting)


# Owner, 2026-12-26: Settings → Dynamic Island, card 2 "Choose your island" (page design A) in place of rosa's "Shape &
# Material" section: moving Capsule and Notch tiles, other screens, the resting look, the material, the open size
# (qi/yemi/settingspages/ChooseIslandCard.qml). "Shake dragged files to open basket" leaves this card (File tray, later).
def rosachooseisland(s):
    s = add_import(s, 'import "../../../yemi/settingspages" as YemiCards')
    if 'YEMI-Shell: choose your island' in s:
        return s
    s, n = re.subn(r'(?m)^    ContentSection\{(?:visible:root\.islandOn;)?title:I18n\.tr\("Shape & Material"\);ShelfAppearance\{[^\n]*\n',
                   '    // YEMI-Shell: choose your island (card 2, the owner\'s design)\n'
                   '    YemiCards.ChooseIslandCard { Layout.fillWidth: true; visible: root.islandOn; config: Rosa.IslandConfig }\n', s, count=1)
    assert n == 1, 'shape & material section'
    return s

patch('ui/settings/pages/RosaPage.qml', rosachooseisland)
# Owner, 2026-12-26: plugged in (charging or full), the resting island shows the charge face (bolt, battery, ring,
# liquid or time) in place of the resting clock; music, Pomodoro and meetings come first. Flags.islandRestCharge.
CHARGE_FACE = """            NotchRest.ChargeFace {
                id: chargeFace
                objectName: "chargeFace"
                anchors.centerIn: parent
                h: pill.height
                look: QsSingletons.Flags.islandRestCharge
                pct: RestUP.UPower.displayDevice ? Math.round(RestUP.UPower.displayDevice.percentage * 100) : 0
                full: NotchRestJs.isFull(pct, !!RestUP.UPower.displayDevice && RestUP.UPower.displayDevice.state === RestUP.UPowerDeviceState.FullyCharged)
                secsToFull: RestUP.UPower.displayDevice ? RestUP.UPower.displayDevice.timeToFull : 0
                accent: QsSingletons.Theme.vermLit
                now: tick.date
                opacity: pill.chargeShown ? 1 : 0
                visible: opacity > 0.01
                Behavior on opacity { NumberAnimation { duration: 220 } }
            }
"""

def rosarestcharge(s):
    if 'YEMI-Shell: charge face' not in s:
        old = '    readonly property bool restShown: '
        assert s.count(old) == 1, 'restShown'
        s = s.replace(old, '    // YEMI-Shell: charge face (plugged in while the island rests)\n'
                           '    readonly property bool chargeShown: QsSingletons.Flags.islandRestCharge !== "off" && !RestUP.UPower.onBattery\n'
                           '        && !!RestUP.UPower.displayDevice && RestUP.UPower.displayDevice.isLaptopBattery\n'
                           '        && (pill.kind === "" || pill.kind === "clock") && !pill.flashing && !pill.crabOn && !pill.pomoShown && !pill.meetingShown\n'
                           '        && !pill.persistentIndicator && !pill.miniMedia && !pill.newEvent\n' + old)
        # restShown's second line: the charge face takes its place
        i = s.index('    readonly property bool restShown: ')
        j = s.index('\n', s.index('\n', i) + 1)
        line2 = s[s.index('\n', i) + 1:j]
        assert line2.strip().startswith('&& !pill.persistentIndicator'), 'restShown line 2'
        s = s[:j] + ' && !pill.chargeShown' + s[j:]
        old = 'readonly property real coreW:Math.max(pill.meetingShown ? '
        assert s.count(old) == 1, 'coreW'
        s = s.replace(old, 'readonly property real coreW:Math.max(pill.chargeShown ? chargeFace.implicitWidth : pill.meetingShown ? ')
        old = '            NotchRest.MeetingFace {\n'
        assert s.count(old) == 1, 'meeting face block'
        s = s.replace(old, CHARGE_FACE + old)
    return s

patch('rosa/overlays/IslandPill.qml', rosarestcharge)

WIN_CHARGE_BACK = """                NotchRest.ChargeBack {
                    id: chargeBack
                    objectName: "chargeBack"
                    anchors.fill: parent
                    level: chargeFace.pct / 100
                    full: chargeFace.full
                    opacity: pill.chargeShown && QsSingletons.Flags.islandRestCharge === "liquid" && !win.wide ? 1 : 0
                    visible: opacity > 0.01
                    Behavior on opacity { NumberAnimation { duration: 300 } }
                    readonly property var chargeFace: pill.chargeInfo
                }
"""

# ... the liquid fills the island behind it (in the island's clip, so it takes the notch's shape), and it grows to 38
def rosawincharge(s):
    s = add_import(s, 'import Quickshell.Services.UPower as RestUP')
    if 'id: chargeBack' not in s:
        old = '                NotchRest.TimerBack {\n'
        assert s.count(old) == 1, 'timer back'
        s = s.replace(old, WIN_CHARGE_BACK + old)
        old = '    // YEMI-Shell: meeting tall\n'
        assert s.count(old) == 1, 'meeting tall'
        s = s.replace(old, '    // YEMI-Shell: charge tall\n'
                           '    readonly property bool restCharge: QsSingletons.Flags.islandRestCharge !== "off" && !RestUP.UPower.onBattery\n'
                           '        && !!RestUP.UPower.displayDevice && RestUP.UPower.displayDevice.isLaptopBattery\n'
                           '        && (win.hub.kind === "" || win.hub.kind === "clock") && !win.hub.miniMedia && !win.wide && !win.liftPop\n' + old)
        old = '(win.restMusic || win.restTimer || win.restPomo || win.restMeeting) ?'
        assert s.count(old) == 1, 'pillH'
        s = s.replace(old, '(win.restMusic || win.restTimer || win.restPomo || win.restMeeting || win.restCharge) ?')
    return s

patch('rosa/overlays/IslandWindow.qml', rosawincharge)

# ... and the pill hands the face to the window's liquid
def rosachargeinfo(s):
    if 'YEMI-Shell: charge info' not in s:
        old = '    // YEMI-Shell: charge face (plugged in while the island rests)\n'
        assert s.count(old) == 1, 'charge face'
        s = s.replace(old, old + '    readonly property var chargeInfo: chargeFace // YEMI-Shell: charge info\n')
    return s

patch('rosa/overlays/IslandPill.qml', rosachargeinfo)


# Owner, 2026-12-26: "Opens on: Hover · Click" (Settings → Dynamic Island, card 2). Rosa's shelfOpenOnHover was read by
# nothing; now, with it on, resting the pointer on the island for shelfHoverDelay opens its pages, and leaving the island
# and its pages closes them after shelfCollapseDelay. A click while hover-opened keeps them open. Off by default (the
# island opened on a click until now).
def rosahoveropen(s):
    if 'YEMI-Shell: open on hover' in s:
        return s
    old = '    property bool dashboardRequested: false\n'
    assert s.count(old) == 1, 'hover anchor'
    s = s.replace(old, old + """    // YEMI-Shell: open on hover (IslandConfig shelfOpenOnHover; Settings → Dynamic Island → Opens on)
    property bool hoverOpened: false
    readonly property bool hoverOpenOn: IslandConfig.s("shelfOpenOnHover") === true
    function hoverMayOpen() { return win.hoverOpenOn && win.pointerIn && !win.dashboardRequested && win.presentationWanted
                              && IslandConfig.s("dashboardEnabled") && !win.seeking && !win.opened && (win.wideKind === "" || win.wideKind === "media") }
    Timer { id: hoverOpenTimer; interval: IslandConfig.s("shelfHoverDelay"); onTriggered: if (win.hoverMayOpen()) { win.dashboardRequested = true; win.hoverOpened = true } }
    Timer { id: hoverCloseTimer; interval: IslandConfig.s("shelfCollapseDelay")
            onTriggered: if (win.hoverOpened && !win.pointerIn && !win.dashboardPointerInside && !NativeSettings.ShelfState.holdOpen) { win.hoverOpened = false; win.dashboardRequested = false } }
    Connections { target: win   // its own listener: the window already has handlers of these names
        function onPointerInChanged() { if (win.pointerIn) { hoverCloseTimer.stop(); if (win.hoverOpenOn) hoverOpenTimer.restart() } else { hoverOpenTimer.stop(); if (win.hoverOpened) hoverCloseTimer.restart() } }
        function onDashboardPointerInsideChanged() { if (win.dashboardPointerInside) hoverCloseTimer.stop(); else if (win.hoverOpened && !win.pointerIn) hoverCloseTimer.restart() }
        function onDashboardRequestedChanged() { if (!win.dashboardRequested) win.hoverOpened = false } }
""")
    old = '        pointerLeave.stop();\n        win.dashboardRequested=!win.dashboardRequested;\n'
    assert s.count(old) == 1, 'toggle from pointer'
    s = s.replace(old, '        pointerLeave.stop();\n        if(win.hoverOpened){win.hoverOpened=false;return} // YEMI-Shell: a click keeps a hover-opened island open\n        win.dashboardRequested=!win.dashboardRequested;\n')
    return s

patch('rosa/overlays/IslandWindow.qml', rosahoveropen)

def rosahoveroff(s):
    old = 'shelfOpenOnHover: {"type": "bool", "def": true},'
    if old not in s:
        assert 'shelfOpenOnHover: {"type": "bool", "def": false}, // YEMI-Shell' in s, 'shelfOpenOnHover spec'
        return s
    return s.replace(old, 'shelfOpenOnHover: {"type": "bool", "def": false}, // YEMI-Shell: off by default, the island opens on a click')

patch('rosa/services/IslandConfig.qml', rosahoveroff)
# Owner, 2026-12-26 ("the same ones I took for the charging"): on battery at 20 % or less, the resting island shows
# the charge faces in low battery mode (amber, red at 10 %). Flags.islandRestLow ("off" leaves the resting clock).
def rosarestlow(s):
    if 'YEMI-Shell: low face' not in s:
        old = '    readonly property bool restShown: '
        assert s.count(old) == 1, 'restShown'
        s = s.replace(old, '    // YEMI-Shell: low face (the charge faces on low battery while the island rests)\n'
                           '    readonly property bool lowShown: QsSingletons.Flags.islandRestLow !== "off" && !!RestUP.UPower.displayDevice && RestUP.UPower.displayDevice.isLaptopBattery\n'
                           '        && NotchRestJs.isLow(Math.round(RestUP.UPower.displayDevice.percentage * 100), RestUP.UPower.onBattery)\n'
                           '        && (pill.kind === "" || pill.kind === "clock") && !pill.flashing && !pill.crabOn && !pill.pomoShown && !pill.meetingShown\n'
                           '        && !pill.persistentIndicator && !pill.miniMedia && !pill.newEvent\n' + old)
        old = ' && !pill.chargeShown\n'
        assert s.count(old) == 1, 'restShown charge'
        s = s.replace(old, ' && !pill.chargeShown && !pill.lowShown\n')
        old = 'pill.chargeShown ? chargeFace.implicitWidth'
        assert s.count(old) == 1, 'coreW'
        s = s.replace(old, '(pill.chargeShown || pill.lowShown) ? chargeFace.implicitWidth')
        old = '                look: QsSingletons.Flags.islandRestCharge\n'
        assert s.count(old) == 1, 'charge look'
        s = s.replace(old, '                look: pill.lowShown ? QsSingletons.Flags.islandRestLow : QsSingletons.Flags.islandRestCharge\n'
                           '                mode: pill.lowShown ? "low" : "charge"\n'
                           '                secsToEmpty: RestUP.UPower.displayDevice ? RestUP.UPower.displayDevice.timeToEmpty : 0\n')
        old = '                opacity: pill.chargeShown ? 1 : 0\n'
        assert s.count(old) == 1, 'charge opacity'
        s = s.replace(old, '                opacity: pill.chargeShown || pill.lowShown ? 1 : 0\n')
    return s

patch('rosa/overlays/IslandPill.qml', rosarestlow)

def rosawinlow(s):
    if 'YEMI-Shell: low tall' not in s:
        old = '                    opacity: pill.chargeShown && QsSingletons.Flags.islandRestCharge === "liquid" && !win.wide ? 1 : 0\n'
        assert s.count(old) == 1, 'charge back'
        s = s.replace(old, '                    opacity: ((pill.chargeShown && QsSingletons.Flags.islandRestCharge === "liquid") || (pill.lowShown && QsSingletons.Flags.islandRestLow === "liquid")) && !win.wide ? 1 : 0\n'
                           '                    hue: chargeFace.tint\n')
        old = '    readonly property bool restCharge: QsSingletons.Flags.islandRestCharge !== "off" && !RestUP.UPower.onBattery\n'
        assert s.count(old) == 1, 'restCharge'
        s = s.replace(old, '    // YEMI-Shell: low tall\n'
                           '    readonly property bool restCharge: (QsSingletons.Flags.islandRestCharge !== "off" && !RestUP.UPower.onBattery\n'
                           '        || QsSingletons.Flags.islandRestLow !== "off" && RestUP.UPower.onBattery && !!RestUP.UPower.displayDevice && Math.round(RestUP.UPower.displayDevice.percentage * 100) <= 20)\n')
    return s

patch('rosa/overlays/IslandWindow.qml', rosawinlow)


# Owner, 2026-12-26: Settings → Dynamic Island, card 3 "Workspaces": one switch for the island's own workspace pop-up
# (qi/yemi/settingspages/WorkspacesCard.qml) in place of rosa's "Show workspace indicators", and rosa's always-on
# workspace dots are removed from the island.
def rosaworkspacescard(s):
    if 'YEMI-Shell: workspaces card' in s:
        return s
    s, n = re.subn(r'(?ms)^    ContentSection \{\n(?:        visible: root\.islandOn\n)?        title:I18n\.tr\("Workspaces"\)\n.*?\n    \}\n',
                   '    // YEMI-Shell: workspaces card (card 3, the owner\'s design)\n'
                   '    YemiCards.WorkspacesCard { Layout.fillWidth: true; visible: root.islandOn; config: Rosa.IslandConfig }\n', s, count=1)
    assert n == 1, 'workspaces section'
    return s

patch('ui/settings/pages/RosaPage.qml', rosaworkspacescard)

def rosanoworkspacedots(s):
    if 'YEMI-Shell: no workspace dots' in s:
        return s
    old = '            active:IslandConfig.s("workspaceIndicators")\n'
    assert s.count(old) == 1, 'workspace dots loader'
    s = s.replace(old, '            active:false // YEMI-Shell: no workspace dots (rosa\'s always-on indicator is removed; the owner\'s pop-up shows a switch)\n')
    old = 'readonly property bool wanted: IslandConfig.s("workspaceIndicators") || '
    assert s.count(old) == 1, 'workspace dots wanted'
    s = s.replace(old, 'readonly property bool wanted: ')
    return s

patch('rosa/overlays/IslandWindow.qml', rosanoworkspacedots)

# Owner, 2026-12-26 ("2, 3, 4 and 5"): while the laptop runs hot (services/Heat.qml) the resting island shows it: a flame
# chip by the clock (default), a gauge, embers or the fan. Flags.islandRestHot. Low battery before it, charging after it.
def rosarestheat(s):
    if 'YEMI-Shell: heat face' not in s:
        old = '    readonly property bool restShown: '
        assert s.count(old) == 1, 'restShown'
        s = s.replace(old, '    // YEMI-Shell: heat face (running hot while the island rests)\n'
                           '    readonly property bool hotShown: QsSvcBt.Heat.hot\n'
                           '        && (pill.kind === "" || pill.kind === "clock") && !pill.flashing && !pill.crabOn && !pill.pomoShown && !pill.meetingShown\n'
                           '        && !pill.lowShown && !pill.persistentIndicator && !pill.miniMedia && !pill.newEvent\n' + old)
        old = ' && !pill.chargeShown && !pill.lowShown\n'
        assert s.count(old) == 1, 'restShown low'
        s = s.replace(old, ' && !pill.chargeShown && !pill.lowShown && !pill.hotShown\n')
        old = '    readonly property bool chargeShown: QsSingletons.Flags.islandRestCharge !== "off" && '
        assert s.count(old) == 1, 'chargeShown'
        s = s.replace(old, old + '!pill.hotShown && ')
        old = 'Math.max((pill.chargeShown || pill.lowShown) ? chargeFace.implicitWidth'
        assert s.count(old) == 1, 'coreW'
        s = s.replace(old, 'Math.max(pill.hotShown ? heatFace.implicitWidth : (pill.chargeShown || pill.lowShown) ? chargeFace.implicitWidth')
        old = '            NotchRest.ChargeFace {\n'
        assert s.count(old) == 1, 'charge face'
        s = s.replace(old, '''            NotchRest.HeatFace {
                id: heatFace
                objectName: "heatFace"
                anchors.centerIn: parent
                h: pill.height
                look: QsSingletons.Flags.islandRestHot
                temp: QsSvcBt.Heat.temp
                rpm: QsSvcBt.Heat.rpm
                fanMax: QsSvcBt.Heat.fanMax
                hasFan: QsSvcBt.Heat.hasFan
                accent: QsSingletons.Theme.vermLit
                now: tick.date
                opacity: pill.hotShown ? 1 : 0
                visible: opacity > 0.01
                Behavior on opacity { NumberAnimation { duration: 220 } }
            }
''' + old)
    return s

patch('rosa/overlays/IslandPill.qml', rosarestheat)

def rosawinheat(s):
    if 'YEMI-Shell: heat tall' not in s:
        old = '    // YEMI-Shell: charge tall\n'
        assert s.count(old) == 1, 'charge tall'
        s = s.replace(old, '    // YEMI-Shell: heat tall\n'
                           '    readonly property bool restHot: QsSvc.Heat.hot && (win.hub.kind === "" || win.hub.kind === "clock") && !win.hub.miniMedia && !win.wide && !win.liftPop\n' + old)
        old = 'win.restMeeting || win.restCharge)'
        assert s.count(old) == 1, 'pillH'
        s = s.replace(old, 'win.restMeeting || win.restCharge || win.restHot)')
        old = '                NotchRest.ChargeBack {\n'
        assert s.count(old) == 1, 'charge back'
        s = s.replace(old, '''                NotchRest.HeatBack {
                    objectName: "heatBack"
                    anchors.fill: parent
                    temp: QsSvc.Heat.temp
                    opacity: pill.hotShown && QsSingletons.Flags.islandRestHot === "embers" && !win.wide ? 1 : 0
                    visible: opacity > 0.01
                    Behavior on opacity { NumberAnimation { duration: 300 } }
                }
''' + old)
    return s

patch('rosa/overlays/IslandWindow.qml', rosawinheat)

def rosaipcheat(s):
    if 'YEMI-Shell: heat ipc' not in s:
        old = '        function stopwatch(action: string): string { // YEMI-Shell: stopwatch ipc\n'
        assert s.count(old) == 1, 'stopwatch ipc'
        s = s.replace(old, '        function heat(deg: int): string { QsSvc.Heat.preview(deg); return deg > 0 ? "pretend " + deg + " for 20 s" : String(QsSvc.Heat.temp); } // YEMI-Shell: heat ipc\n' + old)
    return s

patch('rosa/overlays/Island.qml', rosaipcheat)


# Owner, 2026-12-26: cards the owner does not need on the Dynamic Island page: Media color, Command Center (Extensions
# replaces it) and Automatic hiding ("the whole point of the island"). Their settings keep their current values.
def remove_section(s, title):
    i = s.find('title:I18n.tr("%s")' % title)
    if i < 0:
        i = s.find('title: I18n.tr("%s")' % title)
    if i < 0:
        return s, False
    a = s.rfind('    ContentSection', 0, i)
    assert a >= 0, 'section start ' + title
    depth = 0
    j = s.index('{', a)
    while True:
        c = s[j]
        if c == '{': depth += 1
        elif c == '}':
            depth -= 1
            if depth == 0: break
        j += 1
    end = s.index('\n', j) + 1
    return s[:a] + s[end:], True

def rosadropcards(s):
    if 'YEMI-Shell: cards dropped' in s:
        return s
    dropped = []
    for t in ("Media color", "Command Center", "Automatic hiding"):
        s, ok = remove_section(s, t)
        if ok: dropped.append(t)
    assert dropped, 'no cards to drop'
    old = '    // YEMI-Shell: workspaces card (card 3, the owner\'s design)\n'
    assert s.count(old) == 1, 'drop marker anchor'
    return s.replace(old, '    // YEMI-Shell: cards dropped (owner, 2026-12-26): Media color, Command Center, Automatic hiding\n' + old)

patch('ui/settings/pages/RosaPage.qml', rosadropcards)

# Owner, 2026-12-26: "Navigation & Favorites" becomes "Gestures" (one switch: swipe between the open island's pages, off
# for the owner) and "Contextual Icons" becomes one switch (qi/yemi/settingspages/GesturesCard.qml, ContextIconsCard.qml).
def rosagesturesicons(s):
    if 'YEMI-Shell: gestures and icons' in s:
        return s
    s, n = re.subn(r'(?m)^    ContentSection\{(?:visible:root\.islandOn;)?title:I18n\.tr\("Navigation & Favorites"\);NavigationSettings\{[^\n]*\n',
                   '    // YEMI-Shell: gestures and icons (the owner\'s cards)\n'
                   '    YemiCards.GesturesCard { Layout.fillWidth: true; visible: root.islandOn; nav: ShelfNavigation }\n', s, count=1)
    assert n == 1, 'navigation section'
    s, n = re.subn(r'(?m)^    ContentSection\{(?:visible:root\.islandOn;)?title:I18n\.tr\("Contextual Icons"\);IconSettings\{[^\n]*\n',
                   '    YemiCards.ContextIconsCard { Layout.fillWidth: true; visible: root.islandOn; policy: ActivityIconPolicy }\n', s, count=1)
    assert n == 1, 'icons section'
    return s

patch('ui/settings/pages/RosaPage.qml', rosagesturesicons)

# Owner, 2026-12-26 ("1, 2, 3, 5"): while the screen is recorded the resting island shows it (RecordFace), Stop by default.
# Flags.islandRestRecord. A press on Stop stops the recording; anywhere else opens the recording card as before.
def rosarecorderhit(s):
    if 'YEMI-Shell: record stop hit' not in s:
        old = ' function stop(){if(root.active)'
        assert s.count(old) == 1, 'recorder stop'
        s = s.replace(old, ' // YEMI-Shell: record stop hit (the resting face says whether a press is on its Stop key)\n'
                           ' property var stopHit:null\n'
                           ' function overStop(p){return typeof root.stopHit==="function" && root.stopHit(p)===true}\n' + old)
    return s

patch('rosa/services/Recorder.qml', rosarecorderhit)

def rosarestrecord(s):
    if 'YEMI-Shell: record face' not in s:
        old = '    readonly property bool restShown: '
        assert s.count(old) == 1, 'restShown'
        s = s.replace(old, '    // YEMI-Shell: record face (the screen being recorded while the island rests)\n'
                           '    readonly property bool recordShown: pill.kind === "record" && !pill.flashing && QsSingletons.Flags.islandRestRecord !== "off"\n' + old)
        old = 'Math.max(pill.hotShown ? heatFace.implicitWidth'
        assert s.count(old) == 1, 'coreW'
        s = s.replace(old, 'Math.max(pill.recordShown ? recordFace.implicitWidth : pill.hotShown ? heatFace.implicitWidth')
        old = 'pill.persistentIndicator && !pill.timerShown && !pill.stopwatchShown'
        assert s.count(old) == 1, 'persistent row'
        s = s.replace(old, old + ' && !pill.recordShown')
        old = 'readonly property bool musicShown: pill.compactMedia && '
        assert s.count(old) == 1, 'musicShown'
        s = s.replace(old, old + '!pill.recordShown && ')
        old = '            NotchRest.HeatFace {\n'
        assert s.count(old) == 1, 'heat face'
        s = s.replace(old, '''            NotchRest.RecordFace {
                id: recordFace
                objectName: "recordFace"
                anchors.centerIn: parent
                width: implicitWidth
                h: pill.height
                look: QsSingletons.Flags.islandRestRecord
                secs: Recorder.elapsed
                accent: QsSingletons.Theme.vermLit
                now: tick.date
                opacity: pill.recordShown ? 1 : 0
                visible: opacity > 0.01
                Behavior on opacity { NumberAnimation { duration: 220 } }
                Component.onCompleted: Recorder.stopHit = recordFace.hitsStop
            }
''' + old)
    return s

patch('rosa/overlays/IslandPill.qml', rosarestrecord)

def rosawinrecord(s):
    if 'YEMI-Shell: record tall' not in s:
        old = '    // YEMI-Shell: heat tall\n'
        assert s.count(old) == 1, 'heat tall'
        s = s.replace(old, '    // YEMI-Shell: record tall\n'
                           '    readonly property bool restRecord: win.hub.kind === "record" && QsSingletons.Flags.islandRestRecord !== "off" && !win.wide && !win.liftPop\n' + old)
        old = 'win.restCharge || win.restHot)'
        assert s.count(old) == 1, 'pillH'
        s = s.replace(old, 'win.restCharge || win.restHot || win.restRecord)')
        old = '                    handledPress=!win.opened && win.hub.kind!=="notif" && !win.seeking\n'
        assert s.count(old) == 1, 'press'
        s = s.replace(old, '                    if(win.restRecord && Recorder.overStop(point.scenePosition)){handledPress=true;Recorder.stop();return} // YEMI-Shell: Stop on the recording face\n' + old)
    return s

patch('rosa/overlays/IslandWindow.qml', rosawinrecord)


# the recording face replaces the older recording pill (as the timer face does), instead of hiding under it
def rosarecordfirst(s):
    if 'YEMI-Shell: rest faces away' in s: return s
    old = 'eventData.supported && !pill.timerShown && !pill.stopwatchShown //'
    if old in s:
        s = s.replace(old, 'eventData.supported && !pill.timerShown && !pill.stopwatchShown && !pill.recordShown //')
    s = s.replace('pill.kind === "record" && !pill.flashing && !pill.newEvent && QsSingletons', 'pill.kind === "record" && !pill.flashing && QsSingletons')
    assert '!pill.stopwatchShown && !pill.recordShown //' in s, 'newEvent record'
    return s

patch('rosa/overlays/IslandPill.qml', rosarecordfirst)

# Owner, 2026-12-26: the camera/mic privacy dot sat right beside the clock and read as a button; it now always rests just
# outside the island (it already moved there for every activity). It is still shown.
def rosaprivacyout(s):
    if 'YEMI-Shell: privacy dot outside' not in s:
        old = '                active: privacy.hasActivity\n'
        assert s.count(old) == 1, 'privacy placement'
        s = s.replace(old, '                active: true // YEMI-Shell: privacy dot outside (never beside the clock)\n')
    return s

patch('rosa/overlays/IslandWindow.qml', rosaprivacyout)

# Owner, 2026-12-26 ("1, 2, 4, 5"): while an app uses the camera or the mic the resting island shows it (MicCamFace, state in
# services/MicCam.qml). Flags.islandRestMicCam. After recording, the timer, a meeting and a Pomodoro; before music, heat and
# the battery. The small privacy dot hides while the face says the same (it stays for screen and sound capture).
def rosarestmiccam(s):
    if 'YEMI-Shell: miccam face' not in s:
        def one(old, new, what):
            nonlocal s
            assert s.count(old) == 1, 'miccam ' + what
            s = s.replace(old, new)
        one('    readonly property bool musicShown: pill.compactMedia && ',
            '    // YEMI-Shell: miccam face (an app using the camera or the mic while the island rests)\n'
            '    readonly property bool micCamShown: Native.MicCam.shown && IslandConfig.s("privacy") && !pill.persistentIndicator\n'
            '        && (pill.kind === "" || pill.kind === "clock" || pill.kind === "media") && !pill.flashing && !pill.crabOn && !pill.meetingShown && !pill.pomoShown\n'
            '    readonly property bool musicShown: pill.compactMedia && !pill.micCamShown && ', 'music')
        old = '&& !pill.crabOn && !pill.pomoShown && !pill.meetingShown'
        assert s.count(old) == 4, 'miccam others %d' % s.count(old)
        s = s.replace(old, old + ' && !pill.micCamShown')
        one('Math.max(pill.recordShown ? recordFace.implicitWidth : ', 'Math.max(pill.recordShown ? recordFace.implicitWidth : pill.micCamShown ? micCamFace.implicitWidth : ', 'coreW')
        one('            NotchRest.HeatFace {\n', '''            NotchRest.MicCamFace {
                id: micCamFace
                objectName: "micCamFace"
                anchors.centerIn: parent
                width: implicitWidth
                h: pill.height
                look: QsSingletons.Flags.islandRestMicCam
                cam: Native.MicCam.info.cam
                mic: Native.MicCam.info.mic
                app: Native.MicCam.info.app
                more: Native.MicCam.info.more
                muted: QsSvcBt.Audio.micMuted
                accent: QsSingletons.Theme.vermLit
                now: tick.date
                opacity: pill.micCamShown ? 1 : 0
                visible: opacity > 0.01
                Behavior on opacity { NumberAnimation { duration: 220 } }
                Component.onCompleted: Native.MicCam.muteHit = p => pill.micCamShown && micCamFace.hitsMute(p)
            }
            NotchRest.HeatFace {
''', 'face')
    return s

patch('rosa/overlays/IslandPill.qml', rosarestmiccam)

def rosawinmiccam(s):
    if 'YEMI-Shell: miccam tall' not in s:
        def one(old, new, what):
            nonlocal s
            assert s.count(old) == 1, 'miccam ' + what
            s = s.replace(old, new)
        one('    // YEMI-Shell: record tall\n', '    // YEMI-Shell: miccam tall\n'
            '    readonly property bool restMicCam: pill.micCamShown && !win.wide && !win.liftPop\n    // YEMI-Shell: record tall\n', 'tall')
        one('win.restHot || win.restRecord)', 'win.restHot || win.restRecord || win.restMicCam)', 'pillH')
        one('!win.restPomo && !win.restMeeting\n', '!win.restPomo && !win.restMeeting && !win.restMicCam\n', 'glow')
        one('                    if(win.restRecord && Recorder.overStop', '                    if(win.restMicCam && NativeSettings.MicCam.overMute(point.scenePosition)){handledPress=true;QsSvc.Audio.toggleMicMute();return} // YEMI-Shell: Mute on the camera/mic face\n'
            '                    if(win.restRecord && Recorder.overStop', 'press')
        one('            readonly property bool on:\n                IslandConfig.s("privacy") && Privacy.active', '            readonly property bool on:\n                !(win.restMicCam && !Privacy.screen && !Privacy.audio) && IslandConfig.s("privacy") && Privacy.active', 'dot')
    return s

patch('rosa/overlays/IslandWindow.qml', rosawinmiccam)

def rosaipcmiccam(s):
    if 'YEMI-Shell: miccam ipc' not in s:
        old = '        function heat(deg: int): string {'
        assert s.count(old) == 1, 'heat ipc'
        s = s.replace(old, '        function miccam(what: string): string { return MicCam.preview(what) || "off"; } // YEMI-Shell: miccam ipc\n' + old)
    return s

patch('rosa/overlays/Island.qml', rosaipcmiccam)

# Owner, 2026-12-26 ("I lost the fade for my island"): rosa drops the Fade material at 15 % battery and below, which
# left the open island flat. The fade costs nothing to draw, so the rule is off unless switched on in Settings.
def rosafadelowbattery(s):
    old = 'shelfLowBatteryBlack: {"type": "bool", "def": true},'
    if old not in s:
        assert 'shelfLowBatteryBlack: {"type": "bool", "def": false}, // YEMI-Shell' in s, 'shelfLowBatteryBlack spec'
        return s
    return s.replace(old, 'shelfLowBatteryBlack: {"type": "bool", "def": false}, // YEMI-Shell: the Fade stays on a low battery')

patch('rosa/services/IslandConfig.qml', rosafadelowbattery)

# Owner, 2026-12-26 ("the black doesn't affect there"): the notch's wings are drawn apart from the body, so the Fade
# never reached them and they stayed the island's plain colour. One rule (fadeOn) now drives both.
def rosafadewings(s):
    if 'YEMI-Shell: fade wings' not in s:
        rule = 'IslandConfig.s("shelfMaterial")==="dynamic" && RenderingState.glassEnabled && !ShelfState.lowBatteryMaterial'
        old = 'anchors.margins:-body.border.width;visible:' + rule + ';gradient:'
        assert s.count(old) == 1, 'fade layer'
        s = s.replace(old, 'anchors.margins:-body.border.width;visible:panel.fadeOn;gradient:')
        old = 'fillColor:Qt.tint(body.color, '
        assert s.count(old) == 1, 'wings colour'
        s = s.replace(old, 'fillColor:panel.fadeOn ? "#ff000000" : Qt.tint(body.color, ')
        old = '    Shape{id:notchWings;'
        assert s.count(old) == 1, 'wings'
        s = s.replace(old, '    // YEMI-Shell: fade wings (the notch\'s top corners are black with the Fade, like its top edge)\n'
                           '    readonly property bool fadeOn: ' + rule + '\n' + old)
    return s

patch('rosa/overlays/IslandDashboard.qml', rosafadewings)
# Owner, 2026-12-26 ("3, 4, 5, 6"): while Do Not Disturb is on the resting island shows it (DndFace, DndBack), with how many
# notifications it held back since it was turned on (until they are seen or dismissed). Flags.islandRestDnd. It comes before
# the charging face and the clock, after everything else.
def rosadndheld(s):
    if 'YEMI-Shell: held' not in s:
        def one(old, new, what):
            nonlocal s
            assert s.count(old) == 1, 'held ' + what
            s = s.replace(old, new)
        one('    function markRead(){unread=[]}\n    function forgetUnread(notification){unread=unread.filter(item=>item!==notification)}\n',
            '    property var held:[] // YEMI-Shell: held (what Do Not Disturb kept quiet, not seen yet)\n'
            '    function heldSeen(){if(held.length)held=[]}\n'
            '    function markRead(){unread=[];heldSeen()}\n'
            '    function forgetUnread(notification){unread=unread.filter(item=>item!==notification);if(held.includes(notification))held=held.filter(item=>item!==notification)}\n', 'list')
        one('            root.unread = root.unread.map(item => item === notification ? archived : item)\n',
            '            root.unread = root.unread.map(item => item === notification ? archived : item)\n'
            '            if (root.held.includes(notification)) root.held = root.held.map(item => item === notification ? archived : item)\n', 'archive')
        one('    onDndEnabledChanged: {\n', '    onDndEnabledChanged: {\n        root.heldSeen()\n', 'toggle')
        one('        if(!root.centerOpened)root.unread=root.unread.concat([notification])\n',
            '        if(!root.centerOpened)root.unread=root.unread.concat([notification])\n'
            '        if(!root.centerOpened && root.dndEnabled && !present)root.held=root.held.concat([notification])\n', 'push')
    return s

patch('ui/topbar/statusarea/notifcenter/NotifService.qml', rosadndheld)

def rosadndservice(s):
    if 'YEMI-Shell: resting' not in s:
        old = ' function sync() {}\n'
        assert s.count(old) == 1, 'dnd service'
        s = s.replace('import Quickshell\n', 'import QtQuick\nimport Quickshell\n', 1).replace(old, old +
            ' // YEMI-Shell: resting (what the resting island shows; preview(n) pretends for 20 seconds)\n'
            ' property int pretend: -1\n'
            ' readonly property bool resting: active || pretend >= 0\n'
            ' readonly property int held: pretend >= 0 ? pretend : Native.NotifService.held.length\n'
            ' function preview(n) { pretend = n >= 0 ? n : -1; if (pretend >= 0) previewEnd.restart(); return pretend }\n'
            ' function turnOff() { if (pretend >= 0) pretend = -1; else Native.NotifService.dndEnabled = false }\n'
            ' property Timer previewEnd: Timer { interval: 20000; onTriggered: pretend = -1 }\n')
    return s

patch('rosa/services/Dnd.qml', rosadndservice)

def rosarestdnd(s):
    if 'YEMI-Shell: dnd face' not in s:
        def one(old, new, what):
            nonlocal s
            assert s.count(old) == 1, 'dnd ' + what
            s = s.replace(old, new)
        one('    // YEMI-Shell: charge face (plugged in while the island rests)\n',
            '    // YEMI-Shell: dnd face (Do Not Disturb on while the island rests)\n'
            '    readonly property bool dndShown: QsSingletons.Flags.islandRestDnd !== "off" && Dnd.resting && !pill.hotShown && !pill.lowShown\n'
            '        && (pill.kind === "" || pill.kind === "clock") && !pill.flashing && !pill.crabOn && !pill.pomoShown && !pill.meetingShown && !pill.micCamShown\n'
            '        && !pill.persistentIndicator && !pill.miniMedia && !pill.newEvent\n'
            '    readonly property bool dndSky: pill.dndShown && NotchRestJs.normDnd(QsSingletons.Flags.islandRestDnd) === "sky"\n'
            '    function hitsDndOff(p) { return pill.dndShown && dndFace.hitsOff(p) }\n'
            '    // YEMI-Shell: charge face (plugged in while the island rests)\n', 'shown')
        one('islandRestCharge !== "off" && !pill.hotShown && ', 'islandRestCharge !== "off" && !pill.hotShown && !pill.dndShown && ', 'charge')
        one('!pill.chargeShown && !pill.lowShown && !pill.hotShown\n', '!pill.chargeShown && !pill.lowShown && !pill.hotShown && !pill.dndShown\n', 'rest')
        one('Math.max(pill.recordShown ? recordFace.implicitWidth : ', 'Math.max(pill.recordShown ? recordFace.implicitWidth : pill.dndShown ? dndFace.implicitWidth : ', 'coreW')
        one('            NotchRest.HeatFace {\n', '''            NotchRest.DndFace {
                id: dndFace
                objectName: "dndFace"
                anchors.centerIn: parent
                width: implicitWidth
                h: pill.height
                look: QsSingletons.Flags.islandRestDnd
                held: Dnd.held
                accent: QsSingletons.Theme.vermLit
                now: tick.date
                opacity: pill.dndShown ? 1 : 0
                visible: opacity > 0.01
                Behavior on opacity { NumberAnimation { duration: 220 } }
            }
            NotchRest.HeatFace {
''', 'face')
    return s

patch('rosa/overlays/IslandPill.qml', rosarestdnd)

def rosawindnd(s):
    if 'YEMI-Shell: dnd tall' not in s:
        def one(old, new, what):
            nonlocal s
            assert s.count(old) == 1, 'dnd ' + what
            s = s.replace(old, new)
        one('    // YEMI-Shell: record tall\n', '    // YEMI-Shell: dnd tall\n'
            '    readonly property bool restDnd: pill.dndShown && !win.wide && !win.liftPop\n    // YEMI-Shell: record tall\n', 'tall')
        one('win.restRecord || win.restMicCam)', 'win.restRecord || win.restMicCam || win.restDnd)', 'pillH')
        one('                    if(win.restRecord && Recorder.overStop', '                    if(win.restDnd && pill.hitsDndOff(point.scenePosition)){handledPress=true;Dnd.turnOff();return} // YEMI-Shell: Turn off on the Do Not Disturb face\n'
            '                    if(win.restRecord && Recorder.overStop', 'press')
        one('                NotchRest.HeatBack {\n', '''                NotchRest.DndBack {
                    objectName: "dndBack"
                    held: Dnd.held
                    anchors.fill: parent
                    opacity: pill.dndSky && !win.wide ? 1 : 0
                    visible: opacity > 0.01
                    Behavior on opacity { NumberAnimation { duration: 300 } }
                }
                NotchRest.HeatBack {
''', 'back')
    return s

patch('rosa/overlays/IslandWindow.qml', rosawindnd)

def rosaipcdnd(s):
    if 'YEMI-Shell: dnd ipc' not in s:
        old = '        function heat(deg: int): string {'
        assert s.count(old) == 1, 'heat ipc'
        s = s.replace(old, '        function dnd(held: int): string { return String(Dnd.preview(held)); } // YEMI-Shell: dnd ipc (-1 ends the pretend)\n' + old)
    return s

patch('rosa/overlays/Island.qml', rosaipcdnd)

# Owner, 2026-12-26 ("1, 3, 5, 6"): while Stay awake is on the resting island shows it (AwakeFace, AwakeBack) with the time
# left. Flags.islandRestAwake. It comes after Do Not Disturb, before the charging face and the clock.
def rosarestawake(s):
    if 'YEMI-Shell: awake face' not in s:
        def one(old, new, what):
            nonlocal s
            assert s.count(old) == 1, 'awake ' + what
            s = s.replace(old, new)
        one('    // YEMI-Shell: charge face (plugged in while the island rests)\n',
            '    // YEMI-Shell: awake face (Stay awake on while the island rests)\n'
            '    readonly property bool awakeShown: QsSingletons.Flags.islandRestAwake !== "off" && Native.KeepAwake.resting && !pill.hotShown && !pill.lowShown && !pill.dndShown\n'
            '        && (pill.kind === "" || pill.kind === "clock") && !pill.flashing && !pill.crabOn && !pill.pomoShown && !pill.meetingShown && !pill.micCamShown\n'
            '        && !pill.persistentIndicator && !pill.miniMedia && !pill.newEvent\n'
            '    readonly property real awakeLevel: awakeFace.level\n'
            '    readonly property bool awakeCoffee: pill.awakeShown && NotchRestJs.normAwake(QsSingletons.Flags.islandRestAwake) === "coffee"\n'
            '    function hitsAwakeOff(p) { return pill.awakeShown && awakeFace.hitsOff(p) }\n'
            '    // YEMI-Shell: charge face (plugged in while the island rests)\n', 'shown')
        one('islandRestCharge !== "off" && !pill.hotShown && !pill.dndShown && ', 'islandRestCharge !== "off" && !pill.hotShown && !pill.dndShown && !pill.awakeShown && ', 'charge')
        one('!pill.hotShown && !pill.dndShown\n', '!pill.hotShown && !pill.dndShown && !pill.awakeShown\n', 'rest')
        one(' : pill.dndShown ? dndFace.implicitWidth : ', ' : pill.dndShown ? dndFace.implicitWidth : pill.awakeShown ? awakeFace.implicitWidth : ', 'coreW')
        one('            NotchRest.DndFace {\n', '''            NotchRest.AwakeFace {
                id: awakeFace
                objectName: "awakeFace"
                anchors.centerIn: parent
                width: implicitWidth
                h: pill.height
                look: QsSingletons.Flags.islandRestAwake
                left_ms: Native.KeepAwake.restLeft
                total: Native.KeepAwake.restTotal
                end: Native.KeepAwake.restEnd
                accent: QsSingletons.Theme.vermLit
                now: tick.date
                opacity: pill.awakeShown ? 1 : 0
                visible: opacity > 0.01
                Behavior on opacity { NumberAnimation { duration: 220 } }
            }
            NotchRest.DndFace {
''', 'face')
    return s

patch('rosa/overlays/IslandPill.qml', rosarestawake)

def rosawinawake(s):
    if 'YEMI-Shell: awake tall' not in s:
        def one(old, new, what):
            nonlocal s
            assert s.count(old) == 1, 'awake ' + what
            s = s.replace(old, new)
        one('    // YEMI-Shell: record tall\n', '    // YEMI-Shell: awake tall\n'
            '    readonly property bool restAwake: pill.awakeShown && !win.wide && !win.liftPop\n    // YEMI-Shell: record tall\n', 'tall')
        one('win.restMicCam || win.restDnd)', 'win.restMicCam || win.restDnd || win.restAwake)', 'pillH')
        one('                    if(win.restRecord && Recorder.overStop', '                    if(win.restAwake && pill.hitsAwakeOff(point.scenePosition)){handledPress=true;NativeSettings.KeepAwake.turnOff();return} // YEMI-Shell: Turn off on the Stay awake face\n'
            '                    if(win.restRecord && Recorder.overStop', 'press')
        one('                NotchRest.HeatBack {\n', '''                NotchRest.AwakeBack {
                    objectName: "awakeBack"
                    anchors.fill: parent
                    level: pill.awakeLevel
                    opacity: pill.awakeCoffee && !win.wide ? 1 : 0
                    visible: opacity > 0.01
                    Behavior on opacity { NumberAnimation { duration: 300 } }
                }
                NotchRest.HeatBack {
''', 'back')
    return s

patch('rosa/overlays/IslandWindow.qml', rosawinawake)

def rosaipcawake(s):
    if 'YEMI-Shell: awake ipc' not in s:
        old = '        function heat(deg: int): string {'
        assert s.count(old) == 1, 'heat ipc'
        s = s.replace(old, '        function awake(minutes: int): string { return String(KeepAwake.preview(minutes)); } // YEMI-Shell: awake ipc (0 = until turned off, -1 ends the pretend)\n' + old)
    return s

patch('rosa/overlays/Island.qml', rosaipcawake)

# Owner, 2026-12-26 ("an edit button at the top right or left corner ... it shows the different layouts"): the edit key
# in the open island's corner, and the row of layouts it opens along the top (qi/yemi/notchdesign), on cards with
# more than one design. The island grows by the row's height; bodyHeight stays the card's own.
def rosadesignedit(s):
    if 'YEMI-Shell: design edit' not in s:
        s = add_import(s, 'import "../../yemi/notchdesign" as NotchDesign')
        old = '        height: panel.geometryExpanded ? panel.bodyHeight : panel.capsuleHeight\n'
        assert s.count(old) == 1, 'body height'
        s = s.replace(old, '        height: panel.geometryExpanded ? panel.bodyHeight + designRow.extra : panel.capsuleHeight // YEMI-Shell: design edit\n')
        old = '            enabled:panel.expandedBody\n            spacing: 12\n'
        assert s.count(old) == 1, 'column'
        s = s.replace(old, old + """
            // YEMI-Shell: design edit: the open card's layouts, along the top
            NotchDesign.DesignRow {
                id: designRow; objectName: "designRow"
                Layout.fillWidth: true
                Layout.preferredHeight: implicitHeight
                Layout.bottomMargin: gap*(t-1)
                gap: parent.spacing
                page: panel.page; kind: panel.controlsKind
                shown: QsSingletons.Flags.islandDashboard && panel.expandedBody
                still: SettingsPreferences.accessibility.reduceMotion
            }
""")
        old = '    Item {\n        id:navigation\n'
        i = s.index(old)
        assert s[:i].endswith('        }\n    }\n\n'), 'end of the body'
        s = s[:i - len('    }\n\n')] + """        // YEMI-Shell: design edit: the pencil in the corner the cards leave free
        NotchDesign.DesignKey { objectName: "designKey"; row: designRow
            anchors.right: parent.right; anchors.rightMargin: 3+17*designRow.t
            anchors.top: parent.top; anchors.topMargin: 3+17*designRow.t }
    }

""" + s[i:]
    return s

patch('rosa/overlays/IslandDashboard.qml', rosadesignedit)

# Owner, 2026-12-26 ("3, 4, 5, 6"): a download, a copy, an update or an app's own progress shows on the resting island
# (ProgressFace; qi/services/Progress.qml). Flags.islandRestProgress. It comes before Do Not Disturb, Stay awake, charging and
# the clock. Rosa's small sign for the same thing stays away while it is on.
def rosarestprogress(s):
    if 'YEMI-Shell: progress face' not in s:
        def one(old, new, what):
            nonlocal s
            assert s.count(old) == 1, 'progress ' + what
            s = s.replace(old, new)
        one('    // YEMI-Shell: dnd face (Do Not Disturb on while the island rests)\n',
            '    // YEMI-Shell: progress face (a download, a copy or an update while the island rests)\n'
            '    readonly property bool progressShown: Native.Progress.shown && !pill.hotShown && !pill.lowShown\n'
            '        && (pill.kind === "" || pill.kind === "clock") && !pill.flashing && !pill.crabOn && !pill.pomoShown && !pill.meetingShown && !pill.micCamShown\n'
            '        && !pill.persistentIndicator && !pill.miniMedia && !pill.newEvent\n'
            '    // YEMI-Shell: dnd face (Do Not Disturb on while the island rests)\n', 'shown')
        one('Dnd.resting && !pill.hotShown', 'Dnd.resting && !pill.progressShown && !pill.hotShown', 'dnd')
        one('Native.KeepAwake.resting && !pill.hotShown', 'Native.KeepAwake.resting && !pill.progressShown && !pill.hotShown', 'awake')
        one('islandRestCharge !== "off" && !pill.hotShown && ', 'islandRestCharge !== "off" && !pill.progressShown && !pill.hotShown && ', 'charge')
        one('!pill.dndShown && !pill.awakeShown\n', '!pill.dndShown && !pill.awakeShown && !pill.progressShown\n', 'rest')
        one(' : pill.dndShown ? dndFace.implicitWidth : ', ' : pill.progressShown ? progressFace.implicitWidth : pill.dndShown ? dndFace.implicitWidth : ', 'coreW')
        one('            NotchRest.AwakeFace {\n', '''            NotchRest.ProgressFace {
                id: progressFace
                objectName: "progressFace"
                anchors.centerIn: parent
                width: implicitWidth
                h: pill.height
                look: QsSingletons.Flags.islandRestProgress
                job: Native.Progress.job
                accent: QsSingletons.Theme.vermLit
                now: tick.date
                opacity: pill.progressShown ? 1 : 0
                visible: opacity > 0.01
                Behavior on opacity { NumberAnimation { duration: 220 } }
            }
            NotchRest.AwakeFace {
''', 'face')
    return s

patch('rosa/overlays/IslandPill.qml', rosarestprogress)

def rosawinprogress(s):
    if 'YEMI-Shell: progress tall' not in s:
        def one(old, new, what):
            nonlocal s
            assert s.count(old) == 1, 'progress ' + what
            s = s.replace(old, new)
        one('    // YEMI-Shell: record tall\n', '    // YEMI-Shell: progress tall\n'
            '    readonly property bool restProgress: pill.progressShown && !win.wide && !win.liftPop\n    // YEMI-Shell: record tall\n', 'tall')
        one('win.restDnd || win.restAwake)', 'win.restDnd || win.restAwake || win.restProgress)', 'pillH')
    return s

patch('rosa/overlays/IslandWindow.qml', rosawinprogress)

def rosahubprogress(s):
    if 'YEMI-Shell: progress ipc' not in s:
        def one(old, new, what):
            nonlocal s
            assert s.count(old) == 1, 'progress ' + what
            s = s.replace(old, new)
        one('        if(root.shelfActivity)return root.shelfActivity.kind || "task";', '        if(root.shelfActivity && !Progress.takes(root.shelfActivity))return root.shelfActivity.kind || "task";', 'activity')
        one('root.shelfActivity?.kind === "download")return "download";', 'root.shelfActivity?.kind === "download" && !Progress.takes(root.shelfActivity))return "download";', 'app download')
        one('        if (IslandConfig.on("download") && root.downloadPhase !== "")\n', '        if (IslandConfig.on("download") && root.downloadPhase !== "" && QsSingletons.Flags.islandRestProgress === "off")\n', 'download')
        one('        function heat(deg: int): string {', '        function progress(percent: int): string { return String(Progress.preview(percent)); } // YEMI-Shell: progress ipc (-1 = not known, -2 ends the pretend)\n        function heat(deg: int): string {', 'ipc')
    return s

patch('rosa/overlays/Island.qml', rosahubprogress)

# Owner, 2026-12-27: "Island designs", the template the owner picked ("a list that opens"): every closed-island design and how
# a notification arrives, each with a picture (qi/yemi/settingspages/IslandDesignsCard.qml), under "Choose your island".
def rosaislanddesigns(s):
    if 'YemiCards.IslandDesignsCard' in s:
        return s
    a = '    YemiCards.ChooseIslandCard { Layout.fillWidth: true; visible: root.islandOn; config: Rosa.IslandConfig }\n'
    assert s.count(a) == 1, 'choose your island card'
    return s.replace(a, a + '    // YEMI-Shell: every closed-island design, with pictures\n'
                     '    YemiCards.IslandDesignsCard { Layout.fillWidth: true; visible: root.islandOn; config: Rosa.IslandConfig }\n')

patch('ui/settings/pages/RosaPage.qml', rosaislanddesigns)

# Owner, 2026-12-27 ("1, 3, and 6"): notifications nobody has seen yet show on the resting island (WaitingFace; the list is
# qi/services/Waiting.qml). After Do Not Disturb and Stay awake, before the charging face and the clock. A press on Clear
# marks them seen; a press anywhere else opens the Notifications page. Flags.islandRestWaiting.
def rosarestwaiting(s):
    if 'YEMI-Shell: waiting face' not in s:
        def one(old, new, what):
            nonlocal s
            assert s.count(old) == 1, 'waiting ' + what
            s = s.replace(old, new)
        one('    // YEMI-Shell: charge face (plugged in while the island rests)\n',
            '    // YEMI-Shell: waiting face (notifications not seen yet while the island rests)\n'
            '    readonly property bool waitingShown: QsSingletons.Flags.islandRestWaiting !== "off" && Native.Waiting.resting && !pill.progressShown && !pill.hotShown && !pill.lowShown && !pill.dndShown && !pill.awakeShown\n'
            '        && (pill.kind === "" || pill.kind === "clock") && !pill.flashing && !pill.crabOn && !pill.pomoShown && !pill.meetingShown && !pill.micCamShown\n'
            '        && !pill.persistentIndicator && !pill.miniMedia && !pill.newEvent\n'
            '    function hitsWaitingClear(p) { return pill.waitingShown && waitingFace.hitsClear(p) }\n'
            '    // YEMI-Shell: charge face (plugged in while the island rests)\n', 'shown')
        one('islandRestCharge !== "off" && !pill.progressShown && ', 'islandRestCharge !== "off" && !pill.waitingShown && !pill.progressShown && ', 'charge')
        one('!pill.awakeShown && !pill.progressShown\n', '!pill.awakeShown && !pill.progressShown && !pill.waitingShown\n', 'rest')
        one(' : pill.dndShown ? dndFace.implicitWidth : ', ' : pill.waitingShown ? waitingFace.implicitWidth : pill.dndShown ? dndFace.implicitWidth : ', 'coreW')
        one('            NotchRest.AwakeFace {\n', """            NotchRest.WaitingFace {
                id: waitingFace
                objectName: "waitingFace"
                anchors.centerIn: parent
                width: implicitWidth
                h: pill.height
                look: QsSingletons.Flags.islandRestWaiting
                items: Native.Waiting.items
                accent: QsSingletons.Theme.vermLit
                base: QsSingletons.IslandTint.pop
                now: tick.date
                opacity: pill.waitingShown ? 1 : 0
                visible: opacity > 0.01
                Behavior on opacity { NumberAnimation { duration: 220 } }
            }
            NotchRest.AwakeFace {
""", 'face')
    return s

patch('rosa/overlays/IslandPill.qml', rosarestwaiting)

def rosawinwaiting(s):
    if 'YEMI-Shell: waiting tall' not in s:
        def one(old, new, what):
            nonlocal s
            assert s.count(old) == 1, 'waiting ' + what
            s = s.replace(old, new)
        one('    // YEMI-Shell: record tall\n', '    // YEMI-Shell: waiting tall\n'
            '    readonly property bool restWaiting: pill.waitingShown && !win.wide && !win.liftPop\n    // YEMI-Shell: record tall\n', 'tall')
        one('win.restAwake || win.restProgress)', 'win.restAwake || win.restProgress || win.restWaiting)', 'pillH')
        one('                    if(win.restRecord && Recorder.overStop', '                    if(win.restWaiting && pill.hitsWaitingClear(point.scenePosition)){handledPress=true;NativeSettings.Waiting.clear();return} // YEMI-Shell: Clear on the waiting face\n'
            '                    if(win.restRecord && Recorder.overStop', 'clear')
        one('        // YEMI-Shell: tap opens the dashboard, also while music plays\n',
            '        if(win.restWaiting && IslandConfig.s("dashboardEnabled")){dashboardRequested=true;NativeSettings.ShelfState.reveal(4);return} // YEMI-Shell: the waiting face opens the Notifications page\n'
            '        // YEMI-Shell: tap opens the dashboard, also while music plays\n', 'open')
    return s

patch('rosa/overlays/IslandWindow.qml', rosawinwaiting)

def rosahubwaiting(s):
    if 'YEMI-Shell: waiting ipc' not in s:
        old = '        function heat(deg: int): string {'
        assert s.count(old) == 1, 'waiting ipc'
        s = s.replace(old, '        function waiting(count: int): string { return String(Waiting.preview(count)); } // YEMI-Shell: waiting ipc (-1 ends the pretend)\n' + old)
    return s

patch('rosa/overlays/Island.qml', rosahubwaiting)

# One opened from its pop-up or from the shelf has been seen.
def rosaseenopened(s):
    if 'YEMI-Shell: opened is seen' not in s:
        old = '        root.notificationActivated()\n'
        assert s.count(old) == 2, 'opened is seen'
        s = s.replace(old, '        root.forgetUnread(notification) // YEMI-Shell: opened is seen\n' + old)
    return s

patch('ui/topbar/statusarea/notifcenter/NotifService.qml', rosaseenopened)

# Found 2026-12-27: "No internet" stays on the resting island, over every resting face. It was cut off at the bottom (the bar's
# height), and a press on it could reach a key of the face underneath (Turn off, Clear).
def rosanetheldpill(s):
    if 'YEMI-Shell: under the held Wi-Fi strip' not in s:
        for old, new in ((' && dndFace.hitsOff(p)', ' && !pill.netHeld && dndFace.hitsOff(p)'), (' && awakeFace.hitsOff(p)', ' && !pill.netHeld && awakeFace.hitsOff(p)'),
                         ('Native.Waiting.resting && ', 'Native.Waiting.resting && !pill.netHeld && '),
                         (' && waitingFace.hitsClear(p) }\n', ' && waitingFace.hitsClear(p) } // YEMI-Shell: under the held Wi-Fi strip nothing can be pressed\n')):
            assert s.count(old) == 1, 'net held ' + old
            s = s.replace(old, new)
    return s

patch('rosa/overlays/IslandPill.qml', rosanetheldpill)

def rosanetheldwin(s):
    old = 'win.restProgress || win.restWaiting)'
    if 'win.restWaiting || pill.netHeld)' not in s and 'YEMI-Shell: size' not in s: # (the exact size took this line's place)
        assert s.count(old) == 1, 'net held tall'
        s = s.replace(old, 'win.restProgress || win.restWaiting || pill.netHeld)')
    return s

patch('rosa/overlays/IslandWindow.qml', rosanetheldwin)

# Owner, 2026-12-27 ("build the entire page"): the last of rosa's old sections on Settings → Dynamic Island (Dashboard, Dynamic
# Island, Calls & Privacy, Advanced and its raw controls) become the owner's cards.
def rosawholepage(s):
    if 'YEMI-Shell: the whole page' in s:
        return s
    a = s.index('    ContentSection {\n        visible: root.islandOn\n        title: I18n.tr("Dashboard")')
    assert s.rstrip().endswith('}'), 'page end'
    s = s[:a].rstrip('\n') + """
    // YEMI-Shell: the whole page (the owner's cards end here; rosa's raw controls are gone, their saved values stay)
    YemiCards.AnimationsCard { Layout.fillWidth: true; visible: root.islandOn; config: Rosa.IslandConfig }
    YemiCards.AdvancedCard { Layout.fillWidth: true; visible: root.islandOn; config: Rosa.IslandConfig; screens: Quickshell.screens.length }
}
"""
    w = '    YemiCards.WorkspacesCard {'
    c = '    YemiCards.ChooseIslandCard {'
    d = '    YemiCards.IslandDesignsCard { Layout.fillWidth: true; visible: root.islandOn; config: Rosa.IslandConfig }\n'
    g = '    YemiCards.GesturesCard {'
    for x in (w, c, d, g): assert s.count(x) == 1, x
    s = s.replace(c, '    YemiCards.GeneralCard { Layout.fillWidth: true; visible: root.islandOn; config: Rosa.IslandConfig; prefs: Rosa.Prefs; topbar: ShellConfig.options.topbar; onOpenWeather: root.navigate("weather") }\n' + c)
    s = s.replace(d, d + '    YemiCards.BatteryTimerCard { Layout.fillWidth: true; visible: root.islandOn; onOpenPage: page => root.navigate(page) }\n'
                  '    YemiCards.PopupsCard { Layout.fillWidth: true; visible: root.islandOn; config: Rosa.IslandConfig; prefs: Rosa.Prefs }\n')
    s = s.replace(g, '    YemiCards.CallsCard { Layout.fillWidth: true; visible: root.islandOn; config: Rosa.IslandConfig }\n'
                  '    YemiCards.OpenIslandCard { Layout.fillWidth: true; visible: root.islandOn }\n' + g)
    return s

patch('ui/settings/pages/RosaPage.qml', rosawholepage)

def islandsearchwords(s):
    # the Settings search finds the new cards, not the removed switches
    import json
    d = json.loads(s)
    rows = d if isinstance(d, list) else next(v for v in d.values() if isinstance(v, list) and any(isinstance(r, dict) and r.get('id') == 'island' for r in v))
    row = next(r for r in rows if r.get('id') == 'island')
    want = ["Desktop style", "Show the island", "Island sounds", "Weather settings", "Choose your island", "Capsule", "Notch", "Resting look", "Opens on",
            "Material", "Open width", "Open height", "Island designs", "Battery messages", "Battery next to the clock", "Smart battery", "Red last 10 seconds", "Pop-ups",
            "How long they stay", "Workspace pop-up", "Calls and privacy", "Where a call shows", "Incoming calls", "Call time", "Call buttons", "Privacy dot",
            "Cards on the open island", "Swipe between pages", "Contextual icons", "Animations", "Advanced", "Position", "Reset the island"]
    old = row['terms']
    if old == want:
        return s
    a = s.index('"terms"', s.index('"id": "island"')); b = s.index(']', a) + 1
    out = s[:a] + '"terms": [\n   ' + ',\n   '.join(json.dumps(w) for w in want) + '\n  ]' + s[b:]
    json.loads(out)
    return out

patch('settingsapp/catalog.json', islandsearchwords)

# Owner, 2026-12-27: two or more at once on the resting island (docs/ISLAND-TODO.md, item 16). Music goes to the original round
# circle beside the island while something else runs; a timer pushed aside by a bigger event goes to the left circle; a
# recording is a red dot by the time; a press opens Home, or what finished in the last 30 seconds.
def _once(s, old, new, what):
    assert s.count(old) == 1, what
    return s.replace(old, new)

def rosatwohub(s):
    if 'YEMI-Shell: two at once' in s:
        return s
    s = _once(s, 'import "../../../singletons" as QsSingletons\n', 'import "../../../singletons" as QsSingletons\nimport "../../yemi/notchrest/notchrest.js" as NotchRestJs\n', 'two import')
    s = _once(s, '        if (IslandConfig.on("record") && Recorder.active)', '        if (IslandConfig.on("record") && Recorder.active && !root.recordAside)', 'two record')
    s = _once(s, '    readonly property string leftKind: {\n', """    // YEMI-Shell: two at once: what is running already moves aside for a bigger event
    readonly property bool meetingUp: QsSingletons.Flags.islandRestMeeting !== "off" && QsSvc.Reminders.meeting !== null
    readonly property bool timerAside: root.meetingUp || root.flashKind !== "" || root.callState !== "" || VoiceCalls.active || VoiceCalls.showIncoming
        || (Reminders.ringing !== null && root.remindLanded)
    // a recording is only a red dot while one of these has the island
    readonly property bool recordAside: QsSingletons.Flags.islandRestRecord !== "off" && (root.meetingUp
        || (IslandConfig.on("timer") && Timers.anyRunning && root.leftKind !== "timer")
        || (QsSingletons.Flags.islandRestPomodoro !== "off" && QsSvc.TimerService.pomodoroRunning))
    // where a press on the island goes: "home", a tool that just finished, or "" (the event's own card)
    function tapGoes() { return NotchRestJs.tapGoes(root.kind, JustDone.what); }
    property bool songPretend: false
    Timer { id: songOver; interval: 20000; onTriggered: root.songPretend = false }

    readonly property string leftKind: {
""", 'two left')
    s = _once(s, 'QsSingletons.Flags.islandRestStopwatch : QsSingletons.Flags.islandRestTimer) === "off") // YEMI-Shell: timer on the island',
              'QsSingletons.Flags.islandRestStopwatch : QsSingletons.Flags.islandRestTimer) === "off" || IslandConfig.on("timer") && Timers.anyRunning && root.timerAside) // YEMI-Shell: timer on the island', 'two timer left')
    s = _once(s, '        && Media.has && Media.playing && root.mediaReady\n\n    signal shook()', '        && (Media.has && Media.playing && root.mediaReady || root.songPretend)\n\n    signal shook()', 'two pretend')
    s = _once(s, '        function heat(deg: int): string {', """        function finished(what: string): string { return JustDone.preview(what) || "nothing"; } // YEMI-Shell: two at once ipc
        function tap(): string { return root.tapGoes() || "its own card"; } // only says where a press would go
        function song(on: bool): string { root.songPretend = on; if (on) songOver.restart(); return on ? "pretend for 20 s" : "off"; }
        function sides(): string { return JSON.stringify({ kind: root.kind, left: root.leftKind, music: root.miniMedia, recordDot: root.recordAside && Recorder.active }); }
        function heat(deg: int): string {""", 'two ipc')
    return s

patch('rosa/overlays/Island.qml', rosatwohub)

def rosatwowin(s):
    if 'YEMI-Shell: two at once' in s:
        return s
    s = _once(s, 'import "../../yemi/notchrest" as NotchRest\n', 'import "../../yemi/notchrest" as NotchRest\nimport "../../yemi/notchrest/notchrest.js" as NotchRestJs\n', 'two win import')
    s = _once(s, """            && win.hub.kind !== "" && win.hub.kind !== "clock"
            && win.hub.kind !== "media"
""", """            && (win.hub.kind !== "" && win.hub.kind !== "clock"
            && win.hub.kind !== "media" || win.besideMusic)
""", 'two minimal')
    s = _once(s, '    // YEMI-Shell: record tall\n', """    // YEMI-Shell: two at once: something else has the resting island, so music goes to the circle. Read from the sources, not
    // from the pill's faces: those wait for the music to leave
    readonly property bool besideMusic: NotchRestJs.besideMusic({
        meeting: win.hub.meetingUp,
        pomodoro: QsSingletons.Flags.islandRestPomodoro !== "off" && QsSvc.TimerService.pomodoroRunning,
        micCam: NativeSettings.MicCam.shown && IslandConfig.s("privacy"),
        progress: NativeSettings.Progress.shown,
        hot: QsSvc.Heat.hot,
        low: QsSingletons.Flags.islandRestLow !== "off" && !!RestUP.UPower.displayDevice && RestUP.UPower.displayDevice.isLaptopBattery
            && NotchRestJs.isLow(Math.round(RestUP.UPower.displayDevice.percentage * 100), RestUP.UPower.onBattery) })
    // YEMI-Shell: record tall
""", 'two beside')
    s = _once(s, '!win.liftPop && !win.restPomo && !win.restMeeting && !win.restMicCam\n', '!win.liftPop && !win.restPomo && !win.restMeeting && !win.restMicCam && !stage.minimalOn\n', 'two glow')
    s = _once(s, '                    miniMedia: win.hub.miniMedia && !stage.minimalOn', '                    songToo: win.hub.miniMedia\n                    miniMedia: win.hub.miniMedia && !stage.minimalOn', 'two pill')
    s = _once(s, '        // YEMI-Shell: tap opens the dashboard, also while music plays\n', """        // YEMI-Shell: two at once: a press opens Home, or what finished a moment ago
        const goes=hub.tapGoes()
        if(goes!=="" && IslandConfig.s("dashboardEnabled")){
            dashboardRequested=true
            if(goes==="home"){NativeSettings.ShelfState.yemiViewRequest="";NativeSettings.ShelfState.reveal(0);NativeSettings.ShelfState.yemiViewRequest="home"}
            else {NativeSettings.ShelfState.reveal(8);NativeSettings.ShelfState.yemiToolRequest=goes}
            return
        }
        // YEMI-Shell: tap opens the dashboard, also while music plays
""", 'two tap')
    return s

patch('rosa/overlays/IslandWindow.qml', rosatwowin)

def rosatwopill(s):
    if 'YEMI-Shell: two at once' in s:
        return s
    s = _once(s, '    readonly property bool restShown: pill.restOn', """    // YEMI-Shell: two at once: a recording is a red dot by the time of what has the island
    property bool songToo: false
    readonly property bool recDot: Recorder.active && QsSingletons.Flags.islandRestRecord !== "off" && !pill.flashing
        && (pill.timerShown || pill.stopwatchShown || pill.pomoShown || pill.meetingShown)
    readonly property bool restShown: pill.restOn""", 'two pill props')
    s = _once(s, 'pill.inner+(pill.persistentLabel ? 9+persistentEm.width:0):0)\n', 'pill.inner+(pill.persistentLabel ? 9+persistentEm.width:0):0)+(pill.recDot ? 28 : 0)\n', 'two width')
    s = _once(s, '                look: QsSingletons.Flags.islandRestRecord\n', '                look: QsSingletons.Flags.islandRestRecord\n                beside: pill.songToo\n', 'two face')
    s = _once(s, '            NotchRest.RecordFace {\n', """            Rectangle {
                id: recDot
                objectName: "recDot"
                anchors { right: parent.right; verticalCenter: parent.verticalCenter }
                width: 8; height: 8; radius: 4; color: "#ff5c5c"
                property bool lit: true
                Timer { interval: 700; repeat: true; running: pill.recDot; onTriggered: recDot.lit = !recDot.lit }
                opacity: !pill.recDot ? 0 : recDot.lit ? 1 : 0.45
                visible: opacity > 0.01
                Behavior on opacity { NumberAnimation { duration: 260 } }
            }
            NotchRest.RecordFace {
""", 'two dot')
    return s

patch('rosa/overlays/IslandPill.qml', rosatwopill)

def shelftoolrequest(s):
    if 'yemiToolRequest' in s:
        return s
    return _once(s, ' property string yemiViewRequest:""\n', ' property string yemiViewRequest:""\n // YEMI-Shell: a tool the Extensions page opens right away (a press on the island just after it finished)\n property string yemiToolRequest:""\n', 'tool request')

patch('services/ShelfState.qml', shelftoolrequest)

def rosatwotool(s):
    if 'yemiToolRequest' in s:
        return s
    return _once(s, '        onCloseIsland:ShelfState.closeRequested()\n        onAction:key=>', '        toolRequest:ShelfState.yemiToolRequest // YEMI-Shell: two at once\n        onToolTaken:ShelfState.yemiToolRequest=""\n        onCloseIsland:ShelfState.closeRequested()\n        onAction:key=>', 'two tool')

patch('rosa/overlays/IslandDashboard.qml', rosatwotool)

def shelfcirclecolour(s):
    # the round circle at the island's left has a body of its own, in the island's colour: no black disc over it
    if 'YEMI-Shell: circle colour' in s:
        return s
    return _once(s, "radius:root.expanded && root.notification ? Math.min(32,height/2):height/2;color:'black'}",
                 "radius:root.expanded && root.notification ? Math.min(32,height/2):height/2;color:root.satellite ? 'transparent':'black' /* YEMI-Shell: circle colour */}", 'circle colour')

patch('island-shelf/ActivitySurface.qml', shelfcirclecolour)
# Found 2026-12-28: Settings is its own program. Swipe between pages and Contextual icons were saved, but the running island
# read them only when it started. It now asks for them again when the file changes (asking with no values never changes it).
# The file cannot be watched before it exists, so the helper creates it and the watch starts after its first answer.
def shelfwatchprefs(s):
    if 'YEMI-Shell: watch utilities' not in s:
        old = ' property var utilityPreferences:({})\n'
        got = "{root.utilityPreferences=e.values;"
        assert s.count(old) == 1 and s.count(got) == 1, 'watch utilities'
        s = s.replace(old, old + ' // YEMI-Shell: watch utilities (another program, Settings, may change them)\n'
                      ' property bool utilitySeen:false\n'
                      ' property FileView utilityWatch:FileView{path:root.utilitySeen ? Quickshell.env("HOME")+"/.local/state/yemi-shell/island-shelf/utilities.json":"";watchChanges:true;printErrors:false;'
                      'onFileChanged:{reload();if(root.ready)root.send({action:"utilityPreferences",values:{}})}}\n')
        s = s.replace(got, got + 'root.utilitySeen=true;')
    return s

patch('services/ShelfState.qml', shelfwatchprefs)

def shelfmakeprefs(s):
    old = "            if values:\n                fd,tmp=tempfile.mkstemp(dir=self.root,prefix='.utilities-')\n"
    if old in s:
        s = s.replace(old, old.replace('if values:', 'if values or not path.exists():  # YEMI-Shell: created, so it can be watched'))
    assert 'created, so it can be watched' in s, 'make utilities'
    return s

patch('island-shelf/backend.py', shelfmakeprefs)

# "Apps opening" from the Mac style's dock and Spotlight (singletons/AppLaunches.qml; yemi/RosaBridge tells the island).
def docktellslaunch(s):
    if 'AppLaunches' not in s:
        old = "  if(app)app.execute();else controller.launchDetached(entry.cmd || entry.key)\n"
        assert s.count(old) == 1 and s.count('import qs.qi.services\n') == 1, 'dock tells launch'
        s = s.replace(old, "  if(app){app.execute();YemiSingletons.AppLaunches.tell(app)}else controller.launchDetached(entry.cmd || entry.key)\n")
        s = s.replace('import qs.qi.services\n', 'import qs.qi.services\nimport "../../singletons" as YemiSingletons\n')
    return s

patch('tahoedock/TahoeDockSurface.qml', docktellslaunch)

def spotlighttellslaunch(s):
    if 'AppLaunches' not in s:
        old = "execute: function() { entry.execute() } }"
        assert s.count(old) == 1, 'spotlight tells launch'
        s = s.replace(old, "execute: function() { entry.execute(); YemiSingletons.AppLaunches.tell(entry) } }")
        i = s.index('\nimport ') + 1
        s = s[:i] + 'import "../../../../../singletons" as YemiSingletons\n' + s[i:]
    return s

patch('ui/topbar/statusarea/spotlight/SpotlightWindow.qml', spotlighttellslaunch)

# Found 2026-12-28: pressing a terminal command's card (or answering a call) goes to its window through `hyprdo`, a tool of theirs we do not have.
def rosafocuswin(s):
    import re
    if 'YEMI-Shell: focus a window' not in s:
        s, a = re.subn(r'Quickshell\.execDetached\(\["hyprdo", "dispatch", "focuswindow",\s*"address:0x" \+ root\.bareAddr\(win\)\]\);',
                       'root.toWindow("address:0x" + root.bareAddr(win));', s)
        s, b = re.subn(r'Quickshell\.execDetached\(\["hyprdo", "dispatch", "focuswindow", "class:\(\?i\)" \+ cls\]\);', 'root.toWindow("class:(?i)" + cls);', s)
        assert a == 1 and b == 1, 'focus window'
        old = '    function focusWindow(win) {\n'
        assert s.count(old) == 1, 'focus window fn'
        s = s.replace(old, """    // YEMI-Shell: focus a window
    function toWindow(sel) { Hyprland.dispatch(Hyprland.usingLua ? "hl.dsp.focus({window=" + JSON.stringify(sel) + "})" : "focuswindow " + sel); }

""" + old)
    return s

patch('rosa/overlays/Island.qml', rosafocuswin)

# Owner, 2026-12-28: the date and time are on the bar's right side or on the island, never both (Flags.islandShowsTime).
# While the bar has them no closed-island face draws a clock; a click on the bar's date opens the island's Calendar card
# (it opened the notification centre, which a right click still does).
def rosatimeplace(s):
    if 'YEMI-Shell: time place' not in s:
        old = '    readonly property bool hideClock: !IslandConfig.on("clock")'
        assert s.count(old) == 1, 'hideClock'
        s = s.replace(old, '    // YEMI-Shell: time place (the bar has the time: no clock on the island)\n'
                           '    readonly property bool hideClock: !QsSingletons.Flags.islandShowsTime || !IslandConfig.on("clock")')
        assert s.count('                now: tick.date\n') >= 12, 'faces'
        s = s.replace('                now: tick.date\n', '                now: tick.date\n                showTime: QsSingletons.Flags.islandShowsTime\n')
    return s

patch('rosa/overlays/IslandPill.qml', rosatimeplace)

def rosabodytime(s):
    s = add_import(s, 'import "../../../singletons" as QsSingletons')
    if 'islandShowsTime' not in s:
        old = 'case "clock":  return IslandConfig.on("clock") ?'
        assert s.count(old) == 2, 'body clock'
        s = s.replace(old, 'case "clock":  return QsSingletons.Flags.islandShowsTime /* YEMI-Shell */ && IslandConfig.on("clock") ?')
    return s

patch('rosa/overlays/IslandBody.qml', rosabodytime)

def rosavoicetime(s):
    s = add_import(s, 'import "../../../singletons" as QsSingletons')
    if 'islandShowsTime' not in s:
        old = 'classicClock: classic && '
        assert s.count(old) == 1, 'voice clock'
        s = s.replace(old, 'classicClock: QsSingletons.Flags.islandShowsTime /* YEMI-Shell */ && classic && ')
    return s

patch('rosa/overlays/VoiceView.qml', rosavoicetime)

def rosadatetimecard(s):
    if 'YemiCards.DateTimeCard' in s:
        return s
    a = '    // YEMI-Shell: every closed-island design, with pictures\n'
    assert s.count(a) == 1, 'island designs card'
    return s.replace(a, '    // YEMI-Shell: date and time, on the bar or on the island (Mac style: the only one with a bar beside the island)\n'
                     '    YemiCards.DateTimeCard { Layout.fillWidth: true; visible: QsSingletons.Flags.barStyle === "mac" }\n' + a)

patch('ui/settings/pages/RosaPage.qml', rosadatetimecard)

def rosafacecard(s):
    # the bot has a page of its own in the sidebar (owner, 2026-12-29): the row that led to it is gone
    return re.sub(r'    // YEMI-Shell: the face it rests with.*\n    YemiCards\.FaceCard .*\n', '', s)

patch('ui/settings/pages/RosaPage.qml', rosafacecard)

# 2026-12-27: these two helpers sleep until an event, so they never noticed the shell had gone, and the service leaves its
# children running on purpose (KillMode=process, for apps): every restart left one of each behind. setpriv ends them with it.
def guardends(s):
    new = 'command:["/usr/bin/setpriv","--pdeathsig","TERM","/usr/bin/python3",(Quickshell.shellDir + "/qi")+"/rosa/guard.py"]'
    if new in s: return s
    old = 'command:["/usr/bin/python3",(Quickshell.shellDir + "/qi")+"/rosa/guard.py"]'
    assert s.count(old) == 1, 'guard helper'
    return s.replace(old, new)

def radioends(s):
    new = 'command: ["/usr/bin/setpriv", "--pdeathsig", "TERM", "gdbus", "monitor", "--system",'
    if new in s: return s
    old = 'command: ["gdbus", "monitor", "--system",'
    assert s.count(old) == 1, 'radio helper'
    return s.replace(old, new)

patch('rosa/services/VoiceCalls.qml', guardends)
patch('services/NetworkManager.qml', radioends)

# 2026-12-27: the caps-lock lights were listed once at the start; after a keyboard went away its file was read again three
# times a second for ever, one log line each. A light that cannot be read is left alone and the list is made again: 2 s later
# and once a minute, which also finds a keyboard plugged in later.
def capslights(s):
    if 'YEMI-Shell: caps lights' in s: return s
    def one(old, new, what):
        nonlocal s
        assert s.count(old) == 1, 'caps ' + what
        s = s.replace(old, new)
    one('    Process {\n        running: true\n        command: ["sh", "-c", "ls -d', '    // YEMI-Shell: caps lights: a light that is gone is left alone, and the list is made again\n'
        '    Timer { id: ledSoon; interval: 2000; onTriggered: ledList.running = true }\n'
        '    Timer { interval: 60000; repeat: true; running: true; onTriggered: ledList.running = true }\n'
        '    Process {\n        id: ledList\n        running: true\n        command: ["sh", "-c", "ls -d', 'list')
    one('            onStreamFinished: root.capsLeds = this.text.split("\\n").filter(l => l.trim() !== "")\n',
        '            onStreamFinished: {\n                const now = this.text.split("\\n").filter(l => l.trim() !== "")\n'
        '                if (now.join("\\n") !== root.capsLeds.join("\\n")) root.capsLeds = now\n            }\n', 'finished')
    one('            onLoadFailed: lit = false\n', '            property bool gone: false\n            onLoadFailed: { lit = false; gone = true; ledSoon.restart() }\n', 'failed')
    one('                if (led) led.reload()\n', '                if (led && !led.gone) led.reload()\n', 'poll')
    one('    Instantiator {\n        id: leds\n', '    onCapsLedsChanged: Qt.callLater(root.updateCaps)\n    Instantiator {\n        id: leds\n', 'model')
    return s

patch('rosa/services/Keyboard.qml', capslights)

# 2026-12-27: the hide-on-fullscreen check failed on any answer that was not two JSON parts (Hyprland not reachable, a window
# title with "} ["). Read by yemi/fullscreenfocus.js now; an answer it cannot read keeps the last known state.
def fullscreenread(s):
    if 'fullscreenfocus.js' in s: return s
    s = s.replace('import qs.qi.services\n', 'import qs.qi.services\nimport "../yemi/fullscreenfocus.js" as Focus\n', 1)
    a = s.index('  onFinished:text=>{try{\n'); end = "console.warn('Fullscreen focus:',error)}}\n"
    assert s.count(end) == 1, 'fullscreen reader'
    b = s.index(end) + len(end)
    return s[:a] + ('  onFinished:text=>{ // YEMI-Shell: read by fullscreenfocus.js\n'
                    '   const next=Focus.focused(text)\n'
                    '   if(!next)return // no answer: keep the last known state\n'
                    '   if(JSON.stringify(next)!==JSON.stringify(root.focused))root.focused=next\n'
                    '   root.initialized=true;root.epoch++\n'
                    '  }\n') + s[b:]

patch('services/PrivacyPresentation.qml', fullscreenread)

# 2026-12-27: Material "Solid black" (Settings, card 2) only took the Fade away; the open island stayed its grey. Black now:
# the body, its light from the top, the notch's corners, and (IslandTint.ground) the edges where rows scroll out of sight.
# The resting island keeps its own colour.
def rosasolidblack(s):
    if 'YEMI-Shell: solid black' in s: return s
    def one(old, new, what):
        nonlocal s
        assert s.count(old) == 1, 'solid black ' + what
        s = s.replace(old, new)
    one('    Shape{id:notchWings;', '    // YEMI-Shell: solid black\n'
        '    readonly property bool solidBlack: IslandConfig.s("shelfMaterial")==="black" || ShelfState.lowBatteryMaterial\n'
        '    Binding { target: QsSingletons.IslandTint; property: "openBlack"; value: panel.solidBlack }\n'
        '    Shape{id:notchWings;', 'rule')
    one('fillColor:panel.fadeOn ? "#ff000000"', 'fillColor:panel.fadeOn || panel.solidBlack ? "#ff000000"', 'wings')
    one('        color: QsSingletons.Flags.islandDashboard && (!panel.geometryExpanded',
        '        color: panel.geometryExpanded && panel.solidBlack ? "#ff000000" : QsSingletons.Flags.islandDashboard && (!panel.geometryExpanded', 'body')
    one('visible: opacity > 0.01; opacity: QsSingletons.Flags.islandDashboard && (!panel.geometryExpanded',
        'visible: opacity > 0.01; opacity: !(panel.geometryExpanded && panel.solidBlack) && QsSingletons.Flags.islandDashboard && (!panel.geometryExpanded', 'light')
    return s

patch('rosa/overlays/IslandDashboard.qml', rosasolidblack)

# 2026-12-28 (owner: a squiggle, "kind of lag", in the split second before the pill turns into a notification). Three causes:
# 1. every resting face (recording, charging, meeting...) followed the pill's height while hidden, so each step of the morph
#    laid all their text out again. A hidden face keeps the resting height now.
def pillhiddenfaces(s):
    if 'YEMI-Shell: hidden faces' in s: return s
    s, n = re.subn(r'h: pill\.height\n((?:(?!NotchRest\.)[\s\S])*?)( +)opacity: (pill\.[^?\n]+?) \? 1 : 0\n',
                   lambda m: 'h: visible || ' + m[3] + ' ? pill.height : 38 // YEMI-Shell: hidden faces\n' + m[1] + m[2] + 'opacity: ' + m[3] + ' ? 1 : 0\n', s)
    assert n == 14 and 'h: pill.height\n' not in s, 'hidden faces %d' % n
    return s

patch('rosa/overlays/IslandPill.qml', pillhiddenfaces)

# the same for the progress rim: its outline is only worked out while it is drawn
def rimhidden(s):
    if 'YEMI-Shell: hidden rim' in s: return s
    old = '    readonly property var outline: {\n'
    assert s.count(old) == 1, 'hidden rim'
    return s.replace(old, old + '        if (!rim.alive) return []; // YEMI-Shell: hidden rim\n')

patch('rosa/overlays/IslandRim.qml', rimhidden)

# 2. the card loads a moment after the island starts to grow; until then it had no size, so the island thinned to an empty
#    strip and only then dropped down. It aims for the usual card (body.guessW, guessH) until the real one is measured.
def notifguess(s):
    if 'YEMI-Shell: notif guess' in s: return s
    old = '    readonly property real wantW: card.item && card.item.wantW !== undefined ? card.item.wantW : 0\n'
    assert s.count(old) == 1 and s.count('import "../../yemi/notchnotifpop" as NotchNotifPop\n') == 1, 'notif guess'
    s = s.replace('import "../../yemi/notchnotifpop" as NotchNotifPop\n', 'import "../../yemi/notchnotifpop" as NotchNotifPop\nimport "../../yemi/notchnotifpop/notifpop.js" as NotifPopJs\n')
    return s.replace(old, old +
        '    // YEMI-Shell: notif guess: the arriving card\'s size until it has loaded\n'
        '    readonly property string popLook: NotifPopJs.look(QsSingletons.Flags.islandNotifPop)\n'
        '    readonly property real guessW: NotifPopJs.width(body.popLook, body.popLook !== "glance")\n'
        '    readonly property real guessH: NotifPopJs.guess(body.popLook)\n')

patch('rosa/overlays/IslandBody.qml', notifguess)

# 3. a squeeze and a bump just before opening; a notification goes straight into the morph.
def notifmorph(s):
    if 'YEMI-Shell: notif morph' in s: return s
    def one(old, new, what):
        nonlocal s
        assert s.count(old) == 1, 'notif morph ' + what
        s = s.replace(old, new)
    one('? body.want + 24 /* YEMI-Shell: notif pop */', '? (body.want > 0 ? body.want : body.guessH) + 24 /* YEMI-Shell: notif pop */', 'height')
    one('win.wideKind === "notif" && body.wantW > 0 ? body.wantW + 24 /* YEMI-Shell: notif pop */',
        'win.wideKind === "notif" ? (body.wantW > 0 ? body.wantW : body.guessW) + 24 /* YEMI-Shell: notif pop */', 'width')
    one('if (IslandConfig.s("anticipate") && win.hub.kind !== "osd" &&', 'if (IslandConfig.s("anticipate") && win.hub.kind !== "osd" && win.hub.kind !== "notif" /* YEMI-Shell: notif morph */ &&', 'squeeze')
    one('                return;\n            win.bump();\n', '                return;\n            if (win.hub.kind !== "notif") win.bump();\n', 'bump')
    return s

patch('rosa/overlays/IslandWindow.qml', notifmorph)

# The owner, 2026-12-28: no Control Center ("wasted space and wasted code"; the island has our own controls). The button, the
# panel, its gallery, its catalog, its Settings page and its pictures go. An import brings the files back, so they are removed here.
CONTROL_CENTER = (
    ['ui/topbar/statusarea/controlcenter/' + f for f in ('ControlActions.qml', 'ControlCenter.qml', 'ControlGallery.qml',
        'ControlPreview.qml', 'ControlPrivacy.qml', 'panels/ThemeFan.qml')]
    + ['ui/settings/pages/ControlCenterPage.qml', 'services/ControlCatalog.qml', 'services/ExtraControls.qml',
       'components/GalleryFrame.qml', 'components/PlayerBtn.qml', 'assets/icons/control-center.svg',
       'assets/icons/settings/menubar/controlCenter.svg', 'assets/icons/settings-png/controlcenter.png',
       'assets/icons/settings-png/controlcenter-menubar.png']
    + ['assets/icons/settings-png/controls/' + n + 'Widget.png' for n in ('ad', 'alarm', 'bt', 'calc', 'dark', 'display', 'focus',
       'gameMode', 'music', 'share', 'stageManager', 'stage', 'stopwatch', 'timer', 'volume', 'workspaces')])
for rel in CONTROL_CENTER:
    if os.path.exists(os.path.join(QI, rel)):
        os.remove(os.path.join(QI, rel)); print('removed', rel)

def without(*cuts):
    """A change that takes each (text, replacement) out once; one already gone is fine, one there twice is not."""
    def fn(s):
        for old, new in cuts:
            assert s.count(old) <= 1, 'Control Center: ' + old[:40]
            s = s.replace(old, new)
        return s
    return fn

patch('ui/settings/pages/PrivacyIndicatorsPage.qml', without(("   SettingsRow{label:I18n.tr('Control Center');kind:'switch';checked:PrivacyPreferences.controlCenter;onToggled:value=>PrivacyPreferences.controlCenter=value}\n", '')))
patch('services/PrivacyPreferences.qml', without((' property alias controlCenter:adapter.controlCenter\n', ''), ('   property bool controlCenter:true\n', '')))
patch('services/MediaCaptureState.qml', without((' readonly property bool controlCenterActive:active && PrivacyPreferences.controlCenter\n', '')))
patch('services/MenuBarMetrics.qml', without(("['ccOpened','wifiOpened'", "['wifiOpened'")))
patch('services/WorkspaceOverviewState.qml', without(('    property bool tileShown: false\n\n', '\n'), ('tracking: opened || tileShown', 'tracking: opened')))
patch('services/Theme.qml', without(('        { id: "cc", name: I18n.tr("Control Center") },\n', ''), ('"spotlight", "cc", "statusmenu"', '"spotlight", "statusmenu"')))
patch('services/SettingsCatalog.qml', without(("['controlcenter','widgets'", "['widgets'")))
patch('components/HotCornersSettings.qml', without(("'spotlight','controlCenter','notifications'", "'spotlight','notifications'"), ("'Spotlight','Control Center','Notification Center'", "'Spotlight','Notification Center'")))
# the imported lock screen's own little panel read its tile size from the catalog
patch('ui/lockscreen/LockControlCenter.qml', without(('ControlCatalog.boxMargin', '10'), ('ControlCatalog.box\n', '65\n')))
for f in ('settings.qml', 'settingsapp/SettingsWindow.qml'):
    patch(f, without((";if(item.hasOwnProperty('goToControlCenterPage'))item.goToControlCenterPage.connect(()=>window.navigate('controlcenter'))", '')))

def confignocc(s):
    if 'property JsonObject controlCenter: JsonObject' in s:
        s, n = re.subn(r'\n            property JsonObject controlCenter: JsonObject \{\n.*?\n            \}\n', '\n', s, count=1, flags=re.S)
        assert n == 1, 'controlCenter settings'
        for f in ('ccWidgetVisible(type)', 'seedKeepAwake()', 'setCcWidgetVisible(type, visible)'):
            a = s.index('    function ' + f + ' {\n'); b = s.index('\n    }\n', a) + len('\n    }\n')
            s = s[:a] + s[b:].lstrip('\n')
        s = s.replace('            root.seedKeepAwake()\n', '').replace('                property bool showControlCenter: true\n', '', 1)
        assert 'Cc' not in s.replace('CcW', 'Cc') and 'options.controlCenter' not in s, 'controlCenter use'
    return s

patch('services/ShellConfig.qml', confignocc)

def catalognocc(s):
    import json
    if '"id": "controlcenter"' in s:
        a = s.index(' {\n  "id": "controlcenter"'); b = s.index('\n },\n', a) + len('\n },\n')
        s = s[:a] + s[b:]
    s = s.replace('   "Control Center",\n', '')
    json.loads(s)
    return s

patch('settingsapp/catalog.json', catalognocc)

def notiflevels(s):
    # the owner, 2026-12-28: Do Not Disturb has levels (yemi/dnd/dndlevels.js)
    if 'function passesDnd' not in s:
        s = add_import(s, 'import "../../../../yemi/dnd/dndlevels.js" as DndLevels')
        old = '(!root.dndEnabled || FocusState.permits(notification) || NotchEventsFav.isFavourite(QsSingletonsFav.Flags.islandFavourites, notification.appName, notification.summary) /* YEMI-Shell: favourites */)'
        assert s.count(old) == 1, 'do not disturb rule'
        s = s.replace(old, 'root.passesDnd(notification)')
        anchor = '    function pushPopup(notification) {\n'
        assert s.count(anchor) == 1, 'pushPopup'
        s = s.replace(anchor, """    // YEMI-Shell: does it pop up at this level of Do Not Disturb? Favourites count (owner, 2026-12-26)
    function passesDnd(notification) {
        return !!notification && DndLevels.passes(root.dndEnabled, QsSingletonsFav.Flags.dndLevel, {
            critical: notification.urgency===NotificationUrgency.Critical && SettingsPreferences.focus.allowCritical,
            favourite: NotchEventsFav.isFavourite(QsSingletonsFav.Flags.islandFavourites, notification.appName, notification.summary),
            allowed: FocusState.permits(notification) })
    }
""" + anchor)
    return s

patch('ui/topbar/statusarea/notifcenter/NotifService.qml', notiflevels)

def gamemodepower(s):
    # Game Mode went to "balanced" when it ended; it goes back to the power mode from before
    if 'YEMI-Shell: the power mode' not in s:
        on = 'then powerprofilesctl set performance; fi"]'
        off = 'then powerprofilesctl set balanced; fi"]'
        assert s.count(on) == 1 and s.count(off) == 1, 'Game Mode power'
        s = s.replace(on, "then f=${XDG_RUNTIME_DIR:-/tmp}/yemi-gamemode-power; [ -e $f ] || powerprofilesctl get > $f; powerprofilesctl set performance; fi\"] // YEMI-Shell: the power mode before is kept")
        s = s.replace(off, "then f=${XDG_RUNTIME_DIR:-/tmp}/yemi-gamemode-power; p=$(cat $f 2>/dev/null); rm -f $f; powerprofilesctl set ${p:-balanced}; fi\"]")
    return s

patch('services/GameMode.qml', gamemodepower)

def alarmring(s):
    # the owner, 2026-12-28: alarms on the island. It rang once; now until it is stopped (at most 10 minutes), and one
    # missed while the laptop slept rings when it wakes (yemi/alarm/alarms.js)
    if 'YEMI-Shell: alarms' not in s:
        s = add_import(s, 'import "../yemi/alarm/alarms.js" as Alarms // YEMI-Shell: alarms')
        a = s.index('    function _checkAlarms() {\n'); b = s.index('    Timer {\n        interval: 5000\n', a)
        s = s[:a] + """    // YEMI-Shell: from the last look to now, so none is skipped (the first look covers this whole minute)
    property double _lastLook: 0
    function _checkAlarms(at) {
        var now = at || Date.now()
        var from = root._lastLook || now - now % 60000 - 1
        root._lastLook = now
        var due = Alarms.due(root.alarms, from, now)
        for (var i = 0; i < due.length; i++) {
            root.firingAlarmId = due[i].id
            if (due[i].snoozed) root.removeAlarm(due[i].id)
            else if (due[i].repeatDays.length === 0) root.setAlarmEnabled(due[i].id, false)
        }
    }

    readonly property bool ringing: root.firingAlarmId !== ""
    onRingingChanged: _alarmSoundProc.running = root.ringing
    Timer { interval: Alarms.RING_FOR; running: root.ringing; onTriggered: root.dismissFiringAlarm() }
    Timer { id: _ringAgain; interval: 700; onTriggered: if (root.ringing) _alarmSoundProc.running = true }
    Process {
        id: _alarmSoundProc
        command: ["sh", "-c",
            "if command -v canberra-gtk-play >/dev/null 2>&1; then exec canberra-gtk-play -i alarm-clock-elapsed; fi; " +
            "exec paplay /usr/share/sounds/freedesktop/stereo/alarm-clock-elapsed.oga"]
        onExited: if (root.ringing) _ringAgain.restart()
    }

""" + s[b:]
        old = '    property int _lastCheckedMinute: -1\n'
        assert s.count(old) == 1, 'last minute'
        s = s.replace(old, '')
        old = '        root.addAlarm(now.getHours(), now.getMinutes(), "Rappel", [])\n'
        assert s.count(old) == 1, 'snooze'
        s = s.replace(old, '        root.alarms = root.alarms.concat([{ id: "snooze_" + Date.now(), hour: now.getHours(), minute: now.getMinutes(), label: "", repeatDays: [], enabled: true, snoozed: true }])\n')
    return s

patch('services/AlarmState.qml', alarmring)

def alarmpicture(s):
    if '"alarm": "alarm"' not in s:
        assert s.count('"clock": "clock"') == 1, 'icon list'
        s = s.replace('"clock": "clock"', '"clock": "clock", "alarm": "alarm"')
    return s

patch('island-shelf/ShelfIcon.qml', alarmpicture)

# The owner, 2026-12-28: the bar is stripped to the date and time (yemi/bar/Bar.qml), to build something of their own. All
# that only the old bar used is in quickshell/attic/old-bar (README there). An import brings those files back: this names
# them and leaves the choice to whoever runs it.
ATTIC = os.path.join(os.path.dirname(QI), 'attic')
for piece in ('old-bar', 'old-launcher', 'old-widgets', 'old-notification-panel', 'old-ai', 'old-switcher',
              'old-quick-note', 'old-action-ring', 'old-selection-menu', 'old-power-window',
              'stage-manager', 'hot-corners'):
    top = os.path.join(ATTIC, piece, 'qi')
    for d, _, names in os.walk(top):
        for n in names:
            rel = os.path.relpath(os.path.join(d, n), top)
            if os.path.exists(os.path.join(QI, rel)): print(piece + ' file is back:', rel)

def cutout(first, last, new=''):
    """Takes out the text from `first` up to and with `last`, once; gone already is fine."""
    def fn(s):
        if first not in s:
            return s
        assert s.count(first) == 1, 'old bar: ' + first[:40]
        a = s.index(first); b = s.find(last, a)
        assert last and b > 0, 'old bar: end of ' + first[:40]
        return s[:a] + new + s[b + len(last):]
    return fn

patch('ui/settings/pages/DockPage.qml', cutout('    LogoSettings{}', '\n'))
patch('services/TopBarStyle.qml', cutout('    function logoColor(screen)', '\n'))
patch('services/StatusMenuState.qml', cutout('    property var openedPanels:({})', '\n'))
patch('services/MenuBarMetrics.qml', cutout('    // Whitelist: native anchored status menus.', '\n    }\n'))

def bareoptions(s):
    # the old bar's own options (its icons, logo, battery text and clock format)
    a = s.index('            property JsonObject topbar: JsonObject {'); b = s.index('\n            }\n', a)
    gone = r'(trayOnArrowOnly|logo\w+|clockBadgeVisible|clockFormat|volumeVisible|battery\w+|show\w+)'
    return s[:a] + re.sub(r'\n+ *property \w+ +' + gone + r' *:[^\n]*', '', s[a:b]) + s[b:]

patch('services/ShellConfig.qml', bareoptions)

def bareclockcard(s):
    # the old clock's format: the bar's date and time have designs of their own (Menu Bar → Date and time)
    s = cutout("   result.push(card('Clock Display',[choice('Date & Time Format',", '\n', "   result.push(card('Clock Display',[nav('menubar')]))\n")(s)
    for first in (' property bool customClockFormat:false', ' readonly property var clockFormats:', "  if(name==='clock-format-preset')", "  if(name==='clock-format')"):
        s = cutout(first, '\n')(s)
    return s

patch('settingsapp/SettingsContent.qml', bareclockcard)

def bareterms(s):
    # what the Settings search may no longer find
    def page(s, pid, terms, words=()):
        a = s.index('"id": "%s"' % pid); b = s.index('\n }', a); t = s[a:b]
        for x in terms:
            t = re.sub(r'\n   "' + re.escape(x) + r'",?(?=\n)', '', t)
        t = re.sub(r',(\n  \])', r'\1', t)
        for w in words:
            t = re.sub(r'("keywords": "[^"]*?) ?\b' + w + r'\b', r'\1', t)
        return s[:a] + t + s[b:]
    s = page(s, 'datetime', ['Date & Time Format', 'Custom Format'])
    s = s.replace('"keywords": " clock', '"keywords": "clock')
    return page(s, 'desktop', ['Logo', 'Choose Logo', 'Custom image', 'Logo size', 'Logo color', 'Custom color'])

patch('settingsapp/catalog.json', bareterms)

def barpages(s):
    """The list of Settings pages: Menu Bar is our own page (yemi/settingspages/BarPage.qml; the imported one is in the attic),
    with three pages behind its rows; the bot has its own, and the battery's messages one behind a row of Dynamic Island."""
    import json
    pages = json.loads(s)
    def page(id, title, icon, file, keywords, terms, **more):
        return dict({'id': id, 'title': title, 'icon': icon}, **more, legacy='../../../yemi/settingspages/' + file, keywords=keywords, terms=terms)
    bar, clock, island = '../settings-png/menubar.png', '../settings-png/datetime.png', '../yemi/settings/island.svg'
    ours = [
        page('menubar', 'Menu Bar', bar, 'BarPage', 'bar clock barra menus cantos apps taskbar', ['Open apps', 'App name', 'Controls', 'Battery percentage', 'Date and time', 'Background', 'Hide when not in use',
             'Colours', 'Buttons', 'Animated buttons'], group=3),
        page('bar-datetime', 'Date and time on the bar', clock, 'BarDateTimePage', 'clock date time menu bar design font pill ',
             ['Date', 'Clock', 'Two tones', 'Flip tiles', 'Thin', 'Day badge', 'Two pills', 'No pill', 'Font'], parent='menubar'),
        page('bar-controls', 'Buttons in the controls', bar, 'BarControlsPage', 'menu bar controls panel',
             ['Wi-Fi', 'Bluetooth', 'Display', 'Volume', 'Stay awake', 'Quiet', 'Battery'], parent='menubar'),
        page('bar-colours', 'Bar colours', bar, 'BarColoursPage', 'menu bar text icons colour color light dark',
             ['Follow the wallpaper', 'Light', 'Dark', 'Your own colour'], parent='menubar'),
        page('island-battery', 'Battery messages', island, 'BatteryMessagesPage', 'dynamic island low mid half battery level percent charger charging unplugged notification',
             ['The charger', 'Plugged in', 'Taken out', 'Full', 'Tell me at'], parent='island'),
        page('bot', 'Bot', '../yemi/settings/bot.svg', 'BotPage', 'dynamic island face eyes mouth expression script emoji animation',
             ['Bot on the island', 'When this happens', 'The bot does this'], group=3)]
    pages = [p for p in pages if p['id'] != 'island-face']          # its name until 2026-12-29
    new = {p['id']: p for p in ours}
    pages = [new.pop(p['id'], p) for p in pages] + [p for p in ours if p['id'] in new]
    return json.dumps(pages, indent=1, ensure_ascii=False) + '\n'

patch('settingsapp/catalog.json', barpages)

# The owner, 2026-12-28: a new bar beside the island (docs/BAR.md). Its size is in yemi/bar/bar.js; everything that has to
# sit on its line reads it there. The strip behind the old bar is gone (attic/old-bar): one switch, Background, puts a pill
# behind the bar's button instead (Flags.barBackground).
BAR_SIZE = 'yemi/bar/bar.js" as BarSize'

def barmetrics(s):
    if BAR_SIZE not in s:
        s = add_import(s, 'import "../' + BAR_SIZE + ' // YEMI-Shell: the bar\'s size')
        assert s.count('readonly property int barHeight: 32\n') == 1, 'bar height'
        s = s.replace('readonly property int barHeight: 32\n', 'readonly property int barHeight: BarSize.ZONE\n')
    return s

def barislandheight(s):
    # the island's height is the exact size's (islandsize, at the end of this file)
    if 'property bool besideBar' not in s:
        s = add_import(s, 'import "../../../singletons" as QsSingletons')
        old = '    function s(name) {\n'
        assert s.count(old) == 1, 'island setting'
        s = s.replace(old, '    // YEMI-Shell: the Mac style, where the island rests in the middle of the bar\n'
            '    readonly property bool besideBar: QsSingletons.Flags.barStyle === "mac"\n' + old)
    return s

def barislandplace(s):
    if BAR_SIZE not in s:
        s = add_import(s, 'import "../../' + BAR_SIZE + ' // YEMI-Shell: the bar\'s size')
        old = '                (BarConfig.s("barHeight", win.modelData.name)\n'
        assert s.count(old) == 1, 'island gap'
        s = s.replace(old, '                ((IslandConfig.besideBar ? BarSize.LINE : BarConfig.s("barHeight", win.modelData.name))\n')
    return s

def baremerge(s):
    if BAR_SIZE not in s:
        s = add_import(s, 'import "../../' + BAR_SIZE + ' // YEMI-Shell: the bar\'s size')
        old = 'readonly property real islandCy: em.barH / 2 - (em.underBar ? em.barH : 0)'
        assert s.count(old) == 1, 'emerge from the island'
        s = s.replace(old, 'readonly property real islandCy: IslandConfig.besideBar ? BarSize.LINE / 2 - (em.underBar ? BarSize.ZONE : 0)\n'
            '        : em.barH / 2 - (em.underBar ? em.barH : 0)')
    return s

patch('services/MenuBarMetrics.qml', barmetrics)
patch('rosa/services/IslandConfig.qml', barislandheight)
patch('rosa/overlays/IslandWindow.qml', barislandplace)
patch('rosa/design/Emerge.qml', baremerge)
patch('services/TopBarStyle.qml', cutout('        if(ShellConfig.options.topbar.backgroundEnabled && ', '\n'))
patch('services/TopBarStyle.qml', cutout('    readonly property color menuBackground:', '\n'))

def barnostrip(s):
    return re.sub(r'\n +property \w+ (backgroundEnabled|roundMenuBackground|menuCornerRadius):[^\n]*'
                  r'|\n +property bool blurEnabled:false(?=\n +property string backgroundColor)'
                  r'|\n +property string backgroundColor:"#242428"|\n +property real backgroundOpacity:0\.65', '', s)

patch('services/ShellConfig.qml', barnostrip)

# ── the island's face (owner, 2026-12-28; docs/BAR.md; qi/yemi/notchface) ──
# With the time on the bar and nothing else on the island, its face shows. When something it has a script for starts, the face
# reacts for a few seconds and then makes way for the look of that thing. Nothing can be pressed on a look the face covers.
def rosaface(s):
    s = add_import(s, 'import "../../yemi/notchface" as NotchFace')
    if BAR_SIZE not in s: s = add_import(s, 'import "../../' + BAR_SIZE + ' // YEMI-Shell: the bar\'s size')
    if 'YEMI-Shell: face' in s: return s
    old = '    // YEMI-Shell: time place (the bar has the time: no clock on the island)\n'
    assert s.count(old) == 1, 'face place'
    s = s.replace(old, '''    // YEMI-Shell: face: what the resting island shows by itself: something the face has a script for, "" nothing, null anything else
    readonly property var faceOwn: QsSingletons.Flags.islandShowsTime || !pill.restOn || pill.netHeld ? null : pill.musicShown ? "music"
        : pill.dndShown ? "dnd" : pill.hotShown ? "hot" : pill.lowShown ? "low" : pill.micCamShown && Native.MicCam.info.mic ? "call"
        : pill.restShown && !restFace.batteryOn ? "" : null
    property string faceSide: ""             // "right" while the bar's controls are open on this screen
    readonly property bool faceUp: facePlayer.shown
    readonly property real faceRoom: BarSize.ISLAND - (pill.compactMedia ? 14 : 50)     // what the island adds around it
    readonly property bool timerRings: Timers.items.some(t => t.ringing && t.id !== "native-alarm")
    onTimerRingsChanged: if (!pill.timerRings) facePlayer.ask("timer")
    onNotifFlashChanged: if (!pill.notifFlash) facePlayer.ask("notification")
    NotchFace.FacePlayer {
        id: facePlayer
        own: pill.faceOwn
        side: pill.faceSide
        live: ({ music: pill.songToo, dnd: Dnd.resting, hot: QsSvcBt.Heat.hot, call: Native.MicCam.shown && Native.MicCam.info.mic === true,
            low: !!RestUP.UPower.displayDevice && RestUP.UPower.displayDevice.isLaptopBattery
                && NotchRestJs.isLow(Math.round(RestUP.UPower.displayDevice.percentage * 100), RestUP.UPower.onBattery) })
    }
''' + old)
    old = '    readonly property real coreW:Math.max(pill.recordShown ? '
    assert s.count(old) == 1, 'face width'
    s = s.replace(old, '    readonly property real coreW:Math.max(pill.faceUp ? pill.faceRoom : pill.recordShown ? ')
    old = '        Item {\n            id: middle\n'
    assert s.count(old) == 1, 'face middle'
    s = s.replace(old, '''        NotchFace.FaceView {   // YEMI-Shell: face
            id: islandFace
            objectName: "islandFace"
            anchors.centerIn: parent
            width: 88; height: 30
            mood: facePlayer.mood
            moving: Native.ShellMotion.motionScale > 0 && !pill.userIdle && !Stage.gaming && !!pill.Window.window?.visible
            opacity: pill.faceUp ? 1 : 0
            visible: opacity > 0.01 && middle.visible
            Behavior on opacity { NumberAnimation { duration: pill.faceUp ? 220 : 140 } }
        }
''' + old + '''            opacity: pill.faceUp ? 0 : 1 // YEMI-Shell: face
            Behavior on opacity { NumberAnimation { duration: pill.faceUp ? 140 : 220 } }
''')
    s, n = re.subn(r'(return pill\.(?:dnd|awake|waiting)Shown && |= p => pill\.micCamShown && )(?!!pill\.faceUp)', r'\1!pill.faceUp && ', s)
    assert n == 4, 'face presses %d' % n
    return s

def rosafacewindow(s):
    if 'YEMI-Shell: face' in s: return s
    old = '                IslandPill {\n                    id: pill\n'
    assert s.count(old) == 1, 'face side'
    s = s.replace(old, old + '                    faceSide: QsSvc.BarControls.opened && QsSvc.BarControls.screen === win.modelData.name ? "right" : "" // YEMI-Shell: face\n')
    old = '!(win.restMicCam && !Privacy.screen'       # the dot for the camera and the mic stays while the face covers who uses them
    assert s.count(old) == 1, 'face privacy'
    return s.replace(old, '!(win.restMicCam && !pill.faceUp && !Privacy.screen')

patch('rosa/overlays/IslandPill.qml', rosaface)
patch('rosa/overlays/IslandWindow.qml', rosafacewindow)

# 2026-12-28 (owner: the waiting symbol "should stay for a few seconds and go back"): the service counts only while it shows
def waitingleaves(s):
    if 'YEMI-Shell: waiting leaves' in s: return s
    old = '    function hitsWaitingClear(p)'
    assert s.count(old) == 1, 'waiting leaves'
    return s.replace(old, '    onWaitingShownChanged: Native.Waiting.onIsland(pill.waitingShown) // YEMI-Shell: waiting leaves\n' + old)

patch('rosa/overlays/IslandPill.qml', waitingleaves)

# Their updater installs their desktop over this shell. Under our own name its "Update Now" key would do that to the
# owner, so it is not connected any more: YEMI SHELL has no updater yet (2026-12-28).
def noupdater(s):
    if 'YEMI-Shell: no updater' in s: return s
    assert 'spec_from_file_location' in s and 'def configure(enabled):' in s, 'system_updates.py has changed'
    head = s.split('"""', 1)[0]
    return head + '''"""Settings adapter for updates. YEMI-Shell: no updater of its own yet; the original one would install the
desktop these files came from over this shell, so nothing here runs anything."""


def status():
    return dict(provider='yemi-shell', supported=False, error='YEMI SHELL has no updater yet.', phase='unavailable', pending={})


def check(cached=None):
    return status()


def start(action):
    raise RuntimeError('YEMI SHELL has no updater yet.')


def configure(enabled):
    raise RuntimeError('YEMI SHELL has no updater yet.')
'''

patch('settingsapp/system_updates.py', noupdater)

def noupdatersetup(s):
    if 'YEMI-Shell: no updater' in s: return s
    s, n = re.subn(r"if\(name==='yemi-shell-update-setup'\)\{SettingsState\.open\(\[[^\]]*\]\);return\}",
                   "if(name==='yemi-shell-update-setup')return /* YEMI-Shell: no updater */", s, count=1)
    assert n == 1, 'update setup action not found'
    return s

patch('settingsapp/SettingsContent.qml', noupdatersetup)

def lyricsagent(s):
    return s.replace('ua="yemi-shell/1.0 (https://github.com/Quickintosh/quickintosh)"', 'ua="yemi-shell/1.0"')

patch('ui/lockscreen/mac/MacNowPlaying.qml', lyricsagent)

# The owner, 2026-12-28: "remove the quick touch widgets panel, remove everything ... remove the app launcher. I don't want to
# have two app launcher running." The panel (gallery, editor, widgets on the desktop and in the notification panel) is in
# attic/old-widgets, the launcher (Spotlight) in attic/old-launcher. What others needed of the launcher is in yemi/desktop:
# the wallpaper layer and the clipboard record.
def cuts(*spans):
    def fn(s):
        for span in spans: s = cutout(*span)(s)
        return s
    return fn

patch('ui/desktop/DesktopLayer.qml', cuts(
    ('    Connections {\n        target: WorkspaceWatcher\n', '\n    }\n'),
    ('        Shortcut{sequence:"Escape";context:Qt.ApplicationShortcut;enabled:WidgetState.resizingId', '\n'),
    ('WlrLayershell.layer:GameMode.enabled ? WlrLayer.Bottom:WidgetState.', '\n', 'WlrLayershell.layer:WlrLayer.Bottom\n'),
    (' || WidgetState.resizingId!=="" ? WlrKeyboardFocus.Exclusive : DesktopFiles', 'WidgetState.typing', ' ? WlrKeyboardFocus.Exclusive : DesktopFiles.renaming !== ""'),
    ('        GlassBackdrop {\n            visible:!GameMode.enabled\n            id:desktopWidgetBackdrop', '\n        }\n\n'),
    ('            Connections{target:WidgetState;function onResizingIdChanged()', '\n'),
    ('                if(event.key===Qt.Key_Escape && WidgetState.resizingId', '\n'),
    ('            Repeater {\n                model: ScriptModel {\n                    values: WidgetState.desktop\n', '\n            }\n\n'),
    ('            Rectangle {\n                id: dropGuide\n', '\n            }\n\n'),
    ('            Item{\n                readonly property var dragSpec:WidgetState.galleryDrag\n', '\n            }\n'),
    ('            DropArea {\n                anchors.fill: parent\n                keys: ["text/plain"]\n', '\n            }\n'),
    ('            Binding {\n                target: WidgetState\n                property: "areaWidth"\n', '\n            }\n\n'),
    ('            Binding {\n                target: WidgetState\n                property: "areaHeight"\n', '\n            }\n\n'),
    ('                if (menu.target.kind === "widget") {\n', '                else DesktopFiles.handle', '                DesktopFiles.handle')))
patch('ui/desktop/DesktopLayer.qml', lambda s: s.replace('{WidgetState.resizingId="";DesktopFiles', '{DesktopFiles')
      .replace('(DesktopFiles.renaming!=="" || WidgetState.typing)', '(DesktopFiles.renaming!=="")').replace(' && !WidgetState.typing', '').replace(' || WidgetState.typing', ''))
patch('services/MacKeyboard.qml', lambda s: s.replace(' || WidgetState.typing', ''))
patch('components/glass/DesktopSnapshot.qml', cutout('    Item {\n        visible: root.widgetsShown\n', '\n    }\n\n'))

def iconstateonly(s):
    """WidgetState keeps the desktop icons and the icon style. The two widget lists stay in the file, unread, so none is lost."""
    s = cuts(('    property var pendingConfiguration:({})\n', '    property string resizingId:""\n\n'),
             ('    property alias desktopMenuMaterial:', '    property alias avoidDesktopIcons:widgetsAdapter.avoidDesktopIcons\n\n'),
             ('    property alias desktop: widgetsAdapter.desktop\n', '    property alias notifCenter: widgetsAdapter.notifCenter\n'),
             ('    property alias showDesktopWidgets:', '\n'), ('    property alias dimWidgets:', '\n'),
             ('    property string editingId:""\n', '    readonly property int gap: 14\n    readonly property int step: root.cell + root.gap\n'),
             ('            property list<var> notifCenter: [\n', '\n            ]\n', '            property list<var> notifCenter: []\n'),
             ('            property bool showDesktopWidgets:true\n', '            property bool avoidDesktopIcons:true\n'),
             ('            property string dimWidgets:"auto"\n', '\n'),
             ('    function sizeOf(size) {\n', '\n    function iconPosition(name) {\n', '    function iconPosition(name) {\n'))(s)
    note = '            // YEMI-Shell: the widgets of attic/old-widgets, only kept in the file\n'
    return s if note in s else s.replace('            property list<var> desktop: []\n', note + '            property list<var> desktop: []\n', 1)

patch('services/WidgetState.qml', iconstateonly)
patch('services/DesktopFiles.qml', cuts(
    ("        const locks=WidgetState.desktop.filter(", '\n'),
    ("            { separator: true },\n            ...(locks.length", '            { label: I18n.tr("Edit Widgets…"), action: "edit" }\n'),
    ("        if(action.indexOf('unlock-widget:')===0)", '\n'),
    ('        else if (action === "edit") WidgetState.openGallery', '\n')))
patch('ui/topbar/statusarea/notifcenter/NotifCenter.qml', cuts(
    ('import "NotificationGrid.js"', '\n'), ('import qs.qi.ui.widgets', '\n'),
    ('        if (!root.opened) {\n            if (WidgetState.galleryZone', '\n        }\n'),
    ('                            _widgetFlow.finish(false)\n                            _widgetMenu.close()', '_widgetMenu.close()\n'),
    ('WidgetState.galleryZone === "notifCenter" ? galleryMask : ', 'galleryMask : '),
    ('                Region {\n                    id: galleryMask\n', '\n                }\n\n'),
    ('                    DropArea {\n                        anchors.fill: parent\n                        keys: ["text/plain"]\n', '\n                    }\n\n'),
    ('                            Item {\n                                id: _widgetFlow\n', '\n                            }\n\n'),
    ('                            Item {\n                                Layout.fillWidth: true\n                                Layout.preferredHeight: 28\n\n                                EditPillGlass', '\n                            }\n\n'),
    ('                WidgetContextMenu {\n                    id: _widgetMenu\n', '\n                }\n\n')))
patch('components/glass/qmldir', cutout('EditPillGlass ', '\n'))
patch('ui/settings/pages/DockPage.qml', cutout('    SettingsCard{title:I18n.tr("Widgets")\n', '\n  }\n'))
patch('ui/settings/pages/AppearanceControls.qml', cutout("   SettingsRow{label:I18n.tr('Transparent widgets')", '\n'))
patch('components/HotCornersSettings.qml', lambda s: s.replace("'spotlight','notifications','widgets',", "'notifications',")
      .replace("'Spotlight','Notification Center','Edit Widgets',", "'Notification Center',"))
patch('services/ShelfState.qml', cutout("  {key:'spotlight',title:I18n.tr('Spotlight')", '\n'))
patch('island-shelf/WidgetLibrary.qml', cutout("  {key:'spotlight',title:I18n.tr('Spotlight')", '\n'))
patch('services/Theme.qml', cutout('        { id: "spotlight", name:', '\n'))
patch('services/SettingsCatalog.qml', lambda s: s.replace("['widgets','capture'", "['capture'").replace("'displays','spotlight','wallpaper'", "'displays','weather','wallpaper'"))
patch('settingsapp/native_glass.py', cuts((" {'id':'spotlight',", '\n'), (" {'id':'widgets',", '\n'), (" {'id':'editor',", '\n')))
patch('settingsapp/backend.py', lambda s: s.replace("    'Spotlight', 'Launchpad',", "    'Launchpad',").replace("'Emoji picker', 'Command runner',", "'Emoji picker',").replace(", 'Edit desktop widgets',", ","))

def launcheroptions(s):
    # of the old launcher's options only the wallpaper folder is still read (services/WallpaperLibrary.qml)
    return cutout('            property JsonObject spotlight: JsonObject {\n                property string hotkey', '\n            }\n',
        '            property JsonObject spotlight: JsonObject {\n                property JsonObject indexing: JsonObject {\n'
        '                    property string wallpaperDir: "~/Pictures/Wallpapers" // YEMI-Shell: the rest went with the old launcher\n                }\n            }\n')(s)

patch('services/ShellConfig.qml', launcheroptions)

def pagesretired(s):
    # Settings → Widgets and Settings → Spotlight are gone; Weather was behind Widgets and stands on its own now
    import json
    pages = [p for p in json.loads(s) if p['id'] not in ('widgets', 'spotlight')]
    for p in pages:
        if p['id'] == 'weather' and p.get('parent') == 'widgets': del p['parent']
        if 'terms' in p: p['terms'] = [t for t in p['terms'] if t not in ('Desktop Widgets', 'Transparent widgets', 'Spotlight', 'Edit Widgets')]
    return json.dumps(pages, indent=1, ensure_ascii=False) + '\n'

patch('settingsapp/catalog.json', pagesretired)

# The owner, 2026-12-28: "Notification Center side panel remove", "AI chat window remove", "A second Alt+Tab switcher remove, the one I
# have originally would be used". Only the panel went, not the notification service; the AI window went with its popup, glow and page.
patch('services/SettingsCatalog.qml', lambda s: s.replace("'appearance','ai','desktop'", "'appearance','desktop'"))
patch('components/HotCornersSettings.qml', lambda s: s.replace("'launchpad','notifications','clipboard'", "'launchpad','clipboard'")
      .replace("'Applications','Notification Center','Clipboard'", "'Applications','Clipboard'"))
patch('settingsapp/native_glass.py', cuts((" {'id':'notifications','label':'Notification Center'", '\n'), (" {'id':'assistant',", '\n')))
patch('settingsapp/backend.py', lambda s: s.replace(" 'Shell AI assistant',", "").replace("    'Notification center',\n", ""))
patch('services/Theme.qml', cutout('        { id: "ai", name:', '\n'))

# the old launcher's signal; the launcher cancels a screenshot itself (yemi/YemiShellRoot.qml)
patch('capture/CaptureIntegration.qml', cutout(' Connections {target:LauncherState;function onRequested()', '\n'))

def aipageretired(s):
    import json
    return json.dumps([p for p in json.loads(s) if p['id'] != 'ai'], indent=1, ensure_ascii=False) + '\n'

patch('settingsapp/catalog.json', aipageretired)

# Mission Control (owner, 2026-12-28, picking from three pictures: "The second one, that's the one we're keeping"): the strip with a small
# picture of each workspace is always open, it no longer waits for the pointer. The small pictures came from a compiled helper
# (workspaceoverview/capture) that is not in this repo, so they were blank; they are drawn from the windows, like the big ones.
patch('workspaceoverview/WorkspaceOverview.qml', cuts(
    ('                            page.nearTop = false\n                            page.shownKey', ' = ""\n', '                            page.shownKey = ""\n'),
    ('                property bool nearTop: false\n', '|| nearTop\n', '                readonly property bool spread: true // YEMI-Shell: always open (owner)\n'),
    ('                        page.nearTop = pos.y', '\n'),
    ('                        page.nearTop = false\n', '\n')))
patch('workspaceoverview/DesktopTile.qml', cuts(
    ('import Quickshell.Io\n', '\n'),
    ('    readonly property string revision: JSON', '    property int generation: 0\n'),
    ('    property bool pending: false\n', '    property string wallpaper: ""\n', '    property string wallpaper: ""\n'),
    ('root.expanded && root.desktop?.hasFull && !root.desktop.full && root.monitor ?', ' ?', 'root.expanded && root.desktop && !root.desktop.full && root.monitor ?'),
    ('                z: 1\n                address', 'address', '                z: modelData.floating ? 2 : 1\n                address'),
    ('            z: 2\n            anchors.fill', 'fill', '            z: 3\n            anchors.fill'),
    ('        Image {\n            id: plane\n', '\n        }\n')))
patch('services/WorkspaceOverviewState.qml', cuts(
    ('    // Only retain small strip images in memory', '    Timer { id: expireThumbnails; interval: 30000; onTriggered: root.thumbnails = [] }\n\n'),
    ('            // A cached inventory can briefly predate', '                root.thumbnails = []\n'),
    ('                root.thumbnails = []', '\n')))

# The owner, 2026-12-28, on the list of pieces with no button: "Stage Manager, Hot corners: tell me what they are, remove the rest". So Quick Note,
# the action ring, the menu on selected text and the old power confirmation window went (attic/). `ringCatalogue` stays: it is also the list
# of shortcuts the island's favourites are picked from.
patch('services/ShelfState.qml', cuts(
    ('ringOpen || selectionOpen || ', 'selectionOpen || '),
    ("    property string selectionText:''\n"[3:], ' property int ringSelected:-1\n'),
    ("  {key:'selection',title:I18n.tr('Selection Actions')", '\n'),
    (' readonly property var ringKeys:', '\n'),
    (' function ringAction(index)', "selected:root.ringSelected})}}\n"),
    ("'ring','selection',", "'selection',"),
    ('if(IslandBus.locked){root.clearSelection();', 'root.clearSelection();', 'if(IslandBus.locked){'),
    ('root.playerOpen=false;root.dismissRing();', 'root.dismissRing();', 'root.playerOpen=false;'),
    ('if(!e.values.selectionActionsEnabled)', 'root.clearSelection();')))
patch('island-shelf/ShelfHome.qml', cuts((' Component{id:selectionWidget;', '\n'), (' Component{id:ringWidget;', '\n'),
    ('selection:selectionWidget,', ','), ('ring:ringWidget,', ',')))
patch('island-shelf/WidgetLibrary.qml', cuts(("  {key:'selection',", '\n'), ("  {key:'ring',", '\n')))
patch('island-shelf/backend.py', cuts(("            if 'selectionActionsEnabled' in values:", '\n'), ("            if 'ringCount' in values:", '\n'),
    ("            if 'ringActions' in values:", '\n')))
patch('components/HotCornersSettings.qml', cuts(("'quickNote',", "'quickNote',"), ("'Quick Note',", "'Quick Note',")))

# The owner, 2026-12-28: Stage Manager and hot corners "are nice features to add. But just keep all this one for later. Pack them so that they
# won't be running in the background". Both wait in attic/ (docs/FEATURES.md, section 8). Mission Control's shortcuts, which sat in Stage
# Manager's file, are in yemi/desktop/MissionKeys.qml. The saved options of both stay declared, so nothing the owner set is lost.
patch('ui/settings/pages/DockPage.qml', cuts(
    ('        readonly property var prefs: SettingsPreferences.stageManager', '\n'),
    ('        RowLayout {\n            Layout.fillWidth: true\n            ConfigSwitch {\n                text: "Stage Manager"', '\n        }\n'),
    ('        StageManagerDialog {', '\n        }\n'),
    ('    HotCornersSettings{', '\n')))
patch('ui/desktop/DesktopLayer.qml', cutout(' && (!SettingsPreferences.stageManager.enabled', '.desktopItems)'))
patch('tahoedock/TahoeDockSurface.qml', cutout('  if (StageManagerState.selectAddress(address)) return', '\n'))
patch('settingsapp/catalog.json', cuts(('   "Stage Manager",', '\n'), ('   "Windows & Apps",\n   "Customize…",', '\n', '   "Windows & Apps",\n')))

# The button speaks (owner, 2026-12-28, docs/BAR.md: "on Mac, there's no need for the island to render Bluetooth, Wi-Fi, all these petty
# things"): where the bar's controls button says it (services/BarSpeech.qml quiet()), the island leaves out its Bluetooth, Wi-Fi and
# charger strips and the low battery card. Used alone it shows them as before. What feeds the services (NetEvents.moved, .vpn) stays.
def swapped(*pairs, done=None):
    """Each (old, new) once; done already is fine, and so is a file a later step (its mark: done) has changed again."""
    def fn(s):
        for old, new in pairs:
            if new not in s and not (done and done in s): s = _once(s, old, new, 'bar speaks: ' + old.strip()[:40])
        return s
    return fn

patch('rosa/overlays/IslandSources.qml', swapped(
    ('            src.hub.btOn = on;\n', '            src.hub.btOn = on;\n            if (QsSvc.BarSpeech.quiet("bt")) return; // YEMI-Shell: the bar says it\n'),
    ('        function onPlugChanged(plugged) {\n', '        function onPlugChanged(plugged) {\n            if (QsSvc.BarSpeech.quiet("power")) return; // YEMI-Shell: the bar says it\n'),
    ('        function onFullyCharged() {\n', '        function onFullyCharged() {\n            if (QsSvc.BarSpeech.quiet("power")) return; // YEMI-Shell: the bar says it\n'),
    ('        function onWarn(step) {\n', '        function onWarn(step) {\n            if (QsSvc.BarSpeech.quiet("low")) return; // YEMI-Shell: the bar says it\n'),
    ('            const e = QsSvc.NetEvents.last;\n', '            if (QsSvc.BarSpeech.quiet("net")) return; // YEMI-Shell: the bar says it\n            const e = QsSvc.NetEvents.last;\n'), done='YEMI-Shell: flip'))
patch('rosa/overlays/Island.qml', swapped(
    ('        if (QsSvc.PowerAlerts.critical) //', '        if (QsSvc.PowerAlerts.critical && !QsSvc.BarSpeech.quiet("low")) //'), done='YEMI-Shell: flip'))
patch('rosa/overlays/IslandPill.qml', swapped(
    ('netHeld: QsSvcBt.NetEvents.holding && pill', 'netHeld: QsSvcBt.NetEvents.holding && !QsSvcBt.BarSpeech.quiet("net") && pill'), done='YEMI-Shell: rest faces away'))
# A full-screen app hides the bar and the island both: beside the bar the island still comes out for a low battery, so it is never missed.
patch('rosa/overlays/IslandWindow.qml', swapped(
    ('NativeSettings.PrivacyPresentation.fullscreen(win.modelData.name)\n', 'NativeSettings.PrivacyPresentation.fullscreen(win.modelData.name) && !(IslandConfig.besideBar && win.hub.kind === "low") // YEMI-Shell: a low battery shows over a full-screen app\n')))

# The bell on the bar (owner, 2026-12-28, docs/BAR.md, step 3: "the bell rings the same time as the island moves to the notification"):
# the list says when one comes in that may make itself heard, not one Do not disturb keeps quiet nor an app that is muted.
patch('ui/topbar/statusarea/notifcenter/NotifService.qml', swapped(
    ('    signal notificationActivated()\n', '    signal notificationActivated()\n    signal arrived(var notification) // YEMI-Shell: the bar\'s bell rings\n'),
    ('        _centerModel.append({ notifObj: notification, receivedAt: Date.now() })\n', '        if(!root.centerOpened && Number(rule.mutedUntil || 0)<=Date.now() && root.passesDnd(notification))root.arrived(notification) // YEMI-Shell: the bar\'s bell rings\n        _centerModel.append({ notifObj: notification, receivedAt: Date.now() })\n'),
    # closed by the sender or the preview, a passing one ("transient": a song) forgot that it was one, and counted as waiting from then on
    ("            property int urgency: 1\n            property var actions: []\n", "            property int urgency: 1\n            property var hints: ({}) // YEMI-Shell: only `transient`\n            property var actions: []\n"),
    ("                urgency: notification.urgency\n            })\n", "                urgency: notification.urgency,\n                hints: { transient: notification.transient === true || !!(notification.hints || {}).transient } // YEMI-Shell\n            })\n")))
patch('rosa/overlays/IslandWindow.qml', swapped(
    ('onNotifClear: { win.hub.dropNotif();', 'onNotifClear: { for (const e of win.hub.notifStack) NativeSettings.Waiting.read(e.live && e.live.appName || e.app, e.live && e.live.summary || e.summary); win.hub.dropNotif();')))

# The board under the date (owner, 2026-12-29, docs/BAR.md, step 6: "if I did not tap the island ... check our notification there"): the
# island closed a message for its sender the moment its own preview left, and then nothing could answer or open it any more. Beside the
# bar it stays open until somebody reads it away; one that only passes through (a song) still goes, and used alone the island does as before.
patch('rosa/overlays/Island.qml', swapped(
    ('    function dropNotif() {\n', '    // YEMI-Shell: the preview is done with it; beside the bar the board still needs it\n    function letGo(n) { if (n && n.tracked && (QsSingletons.Flags.barStyle !== "mac" || n.transient === true || (n.hints || {}).transient)) n.expire() }\n    function dropNotif() {\n'),
    ('            if (old.live && old.live !== e.live && old.live.tracked)\n                old.live.expire();\n', '            if (old.live !== e.live) root.letGo(old.live); // YEMI-Shell\n'),
    ('            if (gone.live && gone.live.tracked)\n                gone.live.expire();\n', '            root.letGo(gone.live); // YEMI-Shell\n'),
    ('            if (e.live && e.live.tracked)\n                e.live.expire();\n', '            root.letGo(e.live); // YEMI-Shell\n')))
# So its sender can still change it ("2 new messages"): announced again, it is the same one, now the newest (NotchBridge.qml calls it).
patch('ui/topbar/statusarea/notifcenter/NotifService.qml', swapped(
    ('    function pushPopup(notification) {\n        if(notification.closed)', '    function indexOf(notification){for(let i=0;i<_centerModel.count;i++)if(_centerModel.get(i).notifObj===notification)return i;return -1} // YEMI-Shell\n    function pushPopup(notification) {\n        const known=root.indexOf(notification) // YEMI-Shell: in the list already: it comes in again, now the newest\n        if(known>=0){_centerModel.remove(known);root.forgetUnread(notification)}\n        if(known<0 && notification.closed)'),))

# The exact size of the closed island (owner, 2026-12-29, docs/ISLAND-PILL.md: "a specific height and width ... it cannot be changed"):
# one width, one height and one corner for the notch and for the capsule, worked out from the screen in yemi/notchsize/size.js.
# What is in it is made smaller when it does not fit; a pop-up may be larger, never smaller. No setting changes any of it.
NOTCH_SIZE = 'yemi/notchsize/size.js" as NotchSize // YEMI-Shell: the exact size'
def islandsize(*pairs):
    change = swapped(*pairs, done='YEMI-Shell: still')
    return lambda s: s if 'YEMI-Shell: rest faces away (' not in s and 'YEMI-Shell: rest faces away' in s else change(add_import(s, 'import "../../' + NOTCH_SIZE))

patch('rosa/overlays/IslandPill.qml', islandsize(
    ('    property string faceSide: ""  ', '    property var fixedSize: null             // YEMI-Shell: size: the closed island, given by the window\n'
        '    readonly property bool message: pill.flashing || pill.netHeld || pill.newEvent || pill.kind === "voice"\n'
        '    property string faceSide: ""  '),
    ('            id: middle\n', '            id: middle\n            scale: pill.fixedSize && !pill.message ? NotchSize.fit(pill.fixedSize, pill.coreW) : 1 // YEMI-Shell: size\n')))
patch('rosa/overlays/IslandWindow.qml', islandsize(
    ('    readonly property bool liftPop: ', '    // YEMI-Shell: size: the closed island\n'
        '    readonly property var closedSize: NotchSize.size(win.attachedNotch ? "notch" : "capsule", "small", win.modelData.height)\n'
        '    readonly property bool liftPop: '),
    ('                    id: pill\n', '                    id: pill\n                    fixedSize: win.closedSize // YEMI-Shell: size\n'),
    ('        target: hiddenEventReveal.blank ? IslandConfig.s("pillMin"):pill.newEvent || win.hub.kind === "voice" || pill.compactMedia ? pill.implicitWidth : Math.max(IslandConfig.s("pillMin"), pill.implicitWidth + 26)\n',
     '        target: NotchSize.width(win.closedSize, !hiddenEventReveal.blank && pill.message, pill.implicitWidth + (pill.newEvent || win.hub.kind === "voice" ? 0 : 26)) // YEMI-Shell: size\n'),
    ('        property real pillH: win.liftPop ? Math.max(IslandConfig.s("pillHeight"), 40) : (win.restMusic || win.restTimer || win.restPomo || win.restMeeting || win.restCharge || win.restHot || win.restRecord || win.restMicCam || win.restDnd || win.restAwake || win.restProgress || win.restWaiting || pill.netHeld) ? Math.max(IslandConfig.s("pillHeight"), 38) : IslandConfig.s("pillHeight")\n',
     '        property real pillH: Math.max(win.closedSize.h, win.liftPop ? 40 : pill.netHeld ? 38 : 0) // YEMI-Shell: size\n'),
    ('            readonly property real corner:\n', '            readonly property real corner: NotchSize.corner(win.closedSize, win.attachedNotch, surface.height, surface.ownCorner, Math.max(morph.value, seek.value)) // YEMI-Shell: size\n            readonly property real ownCorner:\n'),
    ('            Rectangle {\n                id: plate\n', '''            Vec.Shape { // YEMI-Shell: size: the notch's top runs out into the screen's edge
                id: notchTop
                objectName: "notchTop"
                readonly property real r: win.closedSize.top
                visible: win.attachedNotch && plate.visible && opacity > 0.01
                opacity: 1 - surface.dot
                x: -r; width: surface.width + 2 * r; height: r
                preferredRendererType: Vec.Shape.CurveRenderer
                Vec.ShapePath {
                    strokeWidth: -1; fillColor: sheen.visible ? Qt.tint(plate.color, Colors.light(0.07 * sheen.strength)) : plate.color // the light on the notch goes on into it
                    PathQuad { x: notchTop.r; y: notchTop.r; controlX: notchTop.r; controlY: 0 }
                    PathLine { x: notchTop.r; y: 0 }
                    PathLine { x: 0; y: 0 }
                    PathMove { x: notchTop.width; y: 0 }
                    PathQuad { x: notchTop.width - notchTop.r; y: notchTop.r; controlX: notchTop.width - notchTop.r; controlY: 0 }
                    PathLine { x: notchTop.width - notchTop.r; y: 0 }
                    PathLine { x: notchTop.width; y: 0 }
                }
            }
            Rectangle {
                id: plate
'''),
    ('            Sheen {\n                anchors.fill: parent\n                visible: win.wideKind!=="media"', '            Sheen {\n                id: sheen; flatTop: win.attachedNotch // YEMI-Shell: size\n                anchors.fill: parent\n                visible: win.wideKind!=="media"'),
    ('            capsuleHeight: surface.height\n', '            capsuleHeight: surface.height\n            capsuleCorner: surface.corner // YEMI-Shell: size\n')))
patch('rosa/design/Sheen.qml', swapped(
    ('    property real strength: 1.0\n', '    property real strength: 1.0\n    property bool flatTop: false // YEMI-Shell: size: the notch hangs from the edge\n'),
    ('        visible: sheen.depth\n        radius: sheen.radius\n', '        visible: sheen.depth\n        radius: sheen.radius\n        topLeftRadius: sheen.flatTop ? 0 : radius; topRightRadius: sheen.flatTop ? 0 : radius // YEMI-Shell: size\n'), done='YEMI-Shell: shape'))
# the dashboard grows out of that shape: its corners start as the notch's
patch('rosa/overlays/IslandDashboard.qml', swapped(
    ('    property real capsuleHeight: 26\n', '    property real capsuleHeight: 26\n    property real capsuleCorner: 18 // YEMI-Shell: size\n    readonly property real grownCorner: Math.min(body.radius, panel.capsuleCorner + Math.max(0, body.height - panel.capsuleHeight))\n'),
    ('        topRightRadius:panel.attachedNotch ? 0:radius\n        // YEMI-Shell: widget strip grey', '        topRightRadius:panel.attachedNotch ? 0:radius\n        bottomLeftRadius:panel.grownCorner; bottomRightRadius:panel.grownCorner // YEMI-Shell: size\n        // YEMI-Shell: widget strip grey')))
# the two settings that changed it are gone; whatever was saved for them is left alone and no longer read
def lockedsize(s):
    s = add_import(s, 'import "../../' + NOTCH_SIZE)
    s = s.replace('        if (name === "pillHeight" && root.besideBar) return BarSize.HEIGHT;\n', '')
    s = re.sub(r'\n        pillHeight:  \{[^\n]*\n        pillMin: [^\n]*', '', s)
    s = s.replace('names: ["pillHeight", "pillMin", "wideWidth",', 'names: ["wideWidth",')
    s = s.replace('import "../../yemi/bar/bar.js" as BarSize // YEMI-Shell: the bar\'s size\n', '')
    return swapped(('    function s(name) {\n', '    function s(name) {\n        if (name === "pillHeight") return NotchSize.height(Quickshell.screens[0]?.height); // YEMI-Shell: size: exact\n'))(s)
patch('rosa/services/IslandConfig.qml', lockedsize)

# The closed island stands still (owner, 2026-12-29: "animations that make the notch and the island to bounce ... it's not supposed to be
# like that"). A workspace change, a new event, the pointer, a press or a failed command made the whole shape swell, swing or squash. Its
# shape now only changes size, straight to where it goes: no swell, no swing, no overshoot. What is on it, its glow and its light still move.
def islandstill(s):
    if 'YEMI-Shell: still' in s: return s
    def one(old, new, what, n=1):
        nonlocal s
        assert s.count(old) == n, 'still: ' + what
        s = s.replace(old, new)
    def cut(first, last, new, what):
        nonlocal s
        assert s.count(first) == 1, 'still: ' + what
        a = s.index(first); b = s.index(last, a) + len(last)
        s = s[:a] + new + s[b:]
    cut('        scale: (0.90 + 0.10 * birth.value)\n', '* (1 + 0.016 * voice.value)\n',
        '        scale: (0.90 + 0.10 * birth.value) * (1 + 0.22 * win.breath * doze.value) // YEMI-Shell: still: only its first appearance and its sleep\n', 'scale')
    cut('        readonly property real rush:\n', '            : 0\n', '', 'jelly')
    cut('            Scale {\n                origin.x: stage.width / 2\n                origin.y: stage.height / 2\n', '                y: magY.value\n            }\n', '', 'squash and swing')
    one('                yScale:.25+.75*win.corePhase\n            },\n', '                yScale:.25+.75*win.corePhase\n            }\n', 'transform')
    for line in ('px=cx+(px-cx)*(1+stage.jelly+Motion.isleSquashX*squash.value+0.016*magP.value);',
                 'py=cy+(py-cy)*(1-stage.jelly*Motion.isleJellyCross-Motion.isleSquashY*squash.value+0.03*magP.value);',
                 'px+=win.shakeX+drift.value*9+magX.value;', 'py+=magY.value;'):
        one('                ' + line + '\n', '', 'edges', 2)
    one('        target: win.hovering ? 1 : 0\n', '        target: 0 // YEMI-Shell: still\n', 'hover')
    one('        target: win.pressed ? 1 : 0\n', '        target: 0 // YEMI-Shell: still\n', 'press')
    one('        target: win.pressed && IslandConfig.s("rubber") ? 1 : 0\n', '        target: 0 // YEMI-Shell: still\n', 'squash')
    one('        IslandConfig.s("magnet") && win.mine', '        false /* YEMI-Shell: still (nor asks where the pointer is, six times a second) */ && win.mine', 'magnet')
    one('            if (IslandConfig.s("shake") && win.mine)\n                shakeRun.restart();\n', '            // YEMI-Shell: still\n', 'shake')
    one('IslandConfig.s("anticipate") && win.hub.kind', 'false /* YEMI-Shell: still */ && win.hub.kind', 'wind-up')
    one('damping: win.bigMotion ? 0.92 : Motion.isleOpenDamping\n', 'damping: 1 // YEMI-Shell: still\n', 'opening')
    one('        damping: Motion.isleWidthDamping\n', '        damping: 1 // YEMI-Shell: still\n', 'width')
    one('        damping: win.bigMotion ? 1.0 : 0.78\n', '        damping: 1 // YEMI-Shell: still\n', 'pop-up height')
    one('        damping: win.bigMotion ? 1.0 : 0.74\n', '        damping: 1 // YEMI-Shell: still\n', 'pop-up width')
    one('Math.max(win.closedSize.h, win.liftPop ? 40 : pill.netHeld ? 38 : 0) // YEMI-Shell: size', 'win.closedSize.h // YEMI-Shell: size: a strip on it is as high as it is', 'height')
    return s
patch('rosa/overlays/IslandWindow.qml', islandstill)
# the dashboard: it went past its size and back, and on closing below the island's own
def dashstill(s):
    old = '(panel.geometryExpanded ? Easing.OutBack:Easing.InOutCubic):Easing.OutCubic; easing.overshoot: 0.7'
    if old in s:
        assert s.count(old) == 2, 'dashboard spring'
        s = s.replace(old, '(panel.geometryExpanded ? Easing.OutCubic:Easing.InOutCubic):Easing.OutCubic /* YEMI-Shell: still */')
    return s
patch('rosa/overlays/IslandDashboard.qml', dashstill)

# The Mac tile saved "yemi-shell", a name the shell does not know, so pressing it brought up the original pill (2026-12-29)
def mactile(s):
    s = s.replace('// the Mac style is called Mac (the rebrand); the setting keeps "yemi-shell"', '// the Mac style is called Mac, and saved as "mac"')
    s = s.replace('{ key: "yemi-shell", label: "Mac" }', '{ key: "mac", label: "Mac" }').replace('["pill", "island", "yemi-shell"].indexOf', '["pill", "island", "mac"].indexOf')
    assert '"yemi-shell"' not in s and '{ key: "mac", label: "Mac" }' in s, 'the Mac tile'
    return s
patch('ui/settings/pages/RosaPage.qml', mactile)

# ── the small bot (owner, 2026-12-29, their picture; qi/yemi/notchbot) ──
# In place of the large face in the middle: a small one at the right end, on the notch and on the capsule; the rest is free.
def rosabot(s):
    s = add_import(s, 'import "../../yemi/notchbot" as NotchBot')
    if 'YEMI-Shell: bot' in s: return s
    old = '''        NotchFace.FaceView {   // YEMI-Shell: face
            id: islandFace
            objectName: "islandFace"
            anchors.centerIn: parent
            width: 88; height: 30
'''
    assert s.count(old) == 1, 'bot'
    return s.replace(old, '''        NotchBot.ClosedBot {   // YEMI-Shell: face; YEMI-Shell: bot
            id: islandFace
            objectName: "islandFace"
            anchors.centerIn: parent
            width: pill.fixedSize ? pill.fixedSize.w : pill.width; height: pill.height
            notch: !!pill.fixedSize && pill.fixedSize.top > 0
''')
patch('rosa/overlays/IslandPill.qml', rosabot)

# ── charging and low battery flip in (owner, 2026-12-29, docs/ISLAND-PILL.md, the bot's rules; qi/yemi/notchflip) ──
# In place of the split notch and the low battery card: the outline stays where it is and grows to its middle size, the inside flips from the bot to the
# message, one of four ways at random. A low battery and the charger going in show in the Mac style too, "just for attention sake".
def flips(*pairs):
    """Each (old, new) once, all of them together; the file says 'YEMI-Shell: flip' afterwards."""
    def fn(s):
        if 'YEMI-Shell: flip' in s: return s
        for old, new in pairs: s = _once(s, old, new, 'flip: ' + old.strip()[:50])
        assert 'YEMI-Shell: flip' in s, 'flip: no mark'
        return s
    return fn

patch('rosa/overlays/IslandSources.qml', flips(
    ("        function onPlugChanged(plugged) {\n            if (QsSvc.BarSpeech.quiet(\"power\")) return; // YEMI-Shell: the bar says it\n",
     "        function onPlugChanged(plugged) {\n            if (!plugged && QsSvc.BarSpeech.quiet(\"power\")) return; // YEMI-Shell: flip: the charger going in shows here too; the rest the bar says\n"),
    ("            if (plugged) src.hub.poured(pw.pct / 100);\n", ""),
    ("            if (QsSvc.BarSpeech.quiet(\"low\")) return; // YEMI-Shell: the bar says it\n", "")))
patch('rosa/overlays/Island.qml', flips(
    ("        if (QsSvc.PowerAlerts.critical && !QsSvc.BarSpeech.quiet(\"low\")) // YEMI-Shell: power: 5 % holds the low card\n",
     "        if (QsSvc.PowerAlerts.critical && (root.flashKind === \"\" || root.flashKind === \"low\")) // YEMI-Shell: power; YEMI-Shell: flip: 5 % stays, but lets a pop-up by\n"),
    ("root.flashKind === \"low\" ? QsSvc.PowerAlerts.lowMs : IslandConfig", "root.flashKind === \"low\" ? QsSvc.PowerAlerts.lowMs : root.flashKind === \"power\" ? QsSvc.PowerAlerts.chargeMs : IslandConfig"),
    ("            root.poured(0.64);\n", "")))
patch('rosa/overlays/IslandBody.qml', flips(
    ("            case \"low\":    return lowCard; // YEMI-Shell: power: the low card\n", "            // YEMI-Shell: power, YEMI-Shell: flip: no battery card, it is on the closed island (yemi/notchflip)\n"),
    ("    Component { id: lowCard;    NotchPower.LowCard {} }\n", ""), ('import "../../yemi/notchpower" as NotchPower\n', '')))

def rosaflippill(s):
    if 'YEMI-Shell: flip' in s: return s
    s = _once(s, '        if (pill.flashKind === "power") // YEMI-Shell: power strip room\n            return 172;\n', '', 'flip: width')
    s = _once(s, ' && powerStrip.opacity < 0.02', '', 'flip: middle')
    s = _once(s, 'import "../../yemi/notchpower" as NotchPower\n', '', 'flip: import')
    s = cutout('        Item {   // YEMI-Shell: power strip: the split notch', '\n        }\n\n', '')(s)
    return _once(s, '    readonly property bool faceUp: facePlayer.shown\n', '    readonly property bool faceUp: facePlayer.shown\n'
        '    property alias closedBot: islandFace      // YEMI-Shell: flip (in place of the YEMI-Shell: power strip room): a message starts from it, and comes back to it\n', 'flip: the bot')
patch('rosa/overlays/IslandPill.qml', rosaflippill)

def rosaflipwindow(s):
    s = add_import(s, 'import "../../yemi/notchflip" as NotchFlip')
    return flips(
        ('        || win.hub.kind === "low" // YEMI-Shell: power: only the low card goes big\n', ''),
        ('(win.hub.kind === "low" && QsSvc.PowerAlerts.critical) || ', ''),
        ('        !(VoiceCalls.incoming && !VoiceCalls.showIncoming) &&\n        win.wideKind !== ""', '        !(VoiceCalls.incoming && !VoiceCalls.showIncoming) && win.flipKind === "" &&\n        win.wideKind !== ""'),
        ('              : win.wideKind === "low" ? 68\n', ''), ('win.wideKind === "low" ? 330 : ', ''),
        ('        if(hub.kind==="low"){openHomeFromLow();return} // YEMI-Shell: low battery tap\n', '        if(win.flipKind!==""){openHomeFromLow();return} // YEMI-Shell: low battery tap; the charger too\n'),
        ('if(!QsSvc.PowerAlerts.overSaver(eventPoint.scenePosition))win.openHomeFromLow();return}', 'win.openHomeFromLow();return}'),
        ('function openHomeFromLow(){QsSvc.PowerAlerts.hideAwhile();', 'function openHomeFromLow(){if(hub.kind==="low")QsSvc.PowerAlerts.hideAwhile();hub.dismiss();'),
        ('!hiddenEventReveal.blank && pill.message,', '!hiddenEventReveal.blank && pill.message && win.flipKind === "",'),
        ('    readonly property bool liftPop: ', '    // YEMI-Shell: flip: what flips in on the closed island ("" nothing), and the size it grows to\n'
            '    readonly property string flipKind: win.hub.kind === "power" || win.hub.kind === "low" ? win.hub.kind : ""\n'
            '    readonly property var middleSize: NotchSize.size(win.attachedNotch ? "notch" : "capsule", "mid", win.modelData.height)\n'
            '    readonly property bool liftPop: '),
        ('                Motion.mix(pillWidth.value, wideSpan.value, morph.value)\n', '                Motion.mix(Motion.mix(pillWidth.value, wideSpan.value, morph.value), win.middleSize.w, flip.grow)\n'),
        ('                Motion.mix(stage.pillH, wideTall.value, morph.value)\n', '                Motion.mix(Motion.mix(stage.pillH, wideTall.value, morph.value), win.middleSize.h, flip.grow)\n'),
        ('NotchSize.corner(win.closedSize, win.attachedNotch, surface.height, surface.ownCorner, Math.max(morph.value, seek.value))',
         'NotchSize.corner(win.closedSize, win.attachedNotch, surface.height, flip.up && win.attachedNotch ? win.middleSize.r : surface.ownCorner, Math.max(morph.value, seek.value, win.attachedNotch ? flip.grow : 0))'),
        ('                    opacity: win.bigMotion && !win.seeking ? pill.bigFade\n', '                    opacity: flip.covers ? 0 : win.bigMotion && !win.seeking ? pill.bigFade\n'),
        ('visible: !hiddenEventReveal.blank && win.hub.kind!=="shot"', 'visible: !flip.hides && !hiddenEventReveal.blank && win.hub.kind!=="shot"'),
        ('                IslandSearch {\n', '                NotchFlip.FlipMessage {\n'
            '                    id: flip\n'
            '                    objectName: "flipMessage"\n'
            '                    anchors.fill: parent\n'
            '                    kind: win.flipKind\n'
            '                    demo: win.hub.demo.power || null\n'
            '                    ready: win.visible && win.presentationWanted && win.presentationProgress > 0.98 && idleVisibility.progress > 0.98 && birth.value > 0.98\n'
            '                    busy: win.wide || win.seeking || win.dashboardRequested || win.dashboardCover || (pill.message && win.flipKind === "")\n'
            '                    notch: win.attachedNotch\n'
            '                    h: win.closedSize.h\n'
            '                    still: NativeSettings.ShellMotion.motionScale === 0\n'
            '                    rest: pill.closedBot\n'
            '                    restShown: pill.faceUp\n'
            '                    stage: win.bodyColor\n'
            '                }\n\n'
            '                IslandSearch {\n'))(s)
patch('rosa/overlays/IslandWindow.qml', rosaflipwindow)

# ── from notch to capsule and back (owner, 2026-12-29: "it doesn't morph ... I can even see the lag behind the morph"; yemi/notchsize/size.js between) ──
# Only the width moved; the gap above, the corners and the curves at the edge jumped, and the capsule's body came a frame late: rosa's "goo", which
# melts blobs together, was told the new size after the frame. Now one clock (win.shape) has all of it, the plain body draws the capsule too, and
# the goo, told at once, is there only while something melts into the island.
def shaped(*pairs):
    def fn(s):
        if 'YEMI-Shell: shape' in s: return s
        for old, new, n in pairs:
            assert s.count(old) == n, 'shape: %d of %s' % (s.count(old), old.strip()[:60])
            s = s.replace(old, new)
        return s
    return fn

patch('rosa/design/Blobs.qml', shaped(
    ('        function onWidthChanged() { field.requestSync(); }\n        function onHeightChanged() { field.requestSync(); }\n',
     '        function onWidthChanged() { field.applySync(); } // YEMI-Shell: shape: at once, not a frame late\n        function onHeightChanged() { field.applySync(); }\n', 1)))
patch('rosa/design/Sheen.qml', shaped(
    ('    property bool flatTop: false // YEMI-Shell: size: the notch hangs from the edge\n', '    property real flatTop: 0 // YEMI-Shell: size: the notch hangs from the edge; YEMI-Shell: shape: in between on the way\n', 1),
    ('sheen.flatTop ? 0 : radius', 'radius * (1 - sheen.flatTop)', 2)))
patch('rosa/overlays/IslandPill.qml', shaped(
    ('            notch: !!pill.fixedSize && pill.fixedSize.top > 0\n', '            notch: pill.fixedSize?.shape ?? 0 // YEMI-Shell: shape\n', 1)))
patch('rosa/overlays/IslandWindow.qml', shaped(
    ('    readonly property var closedSize: NotchSize.size(win.attachedNotch ? "notch" : "capsule", "small", win.modelData.height)',
     '    // YEMI-Shell: shape: 1 the notch, 0 the capsule; it moves only when somebody changes it while the island is there to be seen\n'
     '    property real shape: win.attachedNotch ? 1 : 0\n'
     '    readonly property bool reshaping: win.shape > 0 && win.shape < 1\n'
     '    readonly property real hang: NotchSize.hang(win.shape)\n'
     '    Behavior on shape {\n'
     '        enabled: win.visible && win.presentationProgress > 0.98 && birth.value > 0.98 && NativeSettings.ShellMotion.motionScale > 0\n'
     '        NumberAnimation { duration: NotchSize.MORPH }\n'
     '    }\n'
     '    readonly property var closedSize: NotchSize.between(win.shape, "small", win.modelData.height)', 1),
    ('NotchSize.size(win.attachedNotch ? "notch" : "capsule", "mid", win.modelData.height)', 'NotchSize.between(win.shape, "mid", win.modelData.height)', 1),
    ('        id: pillWidth\n', '        id: pillWidth\n        enabled: !win.reshaping && NativeSettings.ShellMotion.motionScale > 0 // the shape has its own clock; no movement: at once\n', 1),
    ('        readonly property int gap: win.attachedNotch ? 0 : win.inBar\n', '        readonly property real gap: (1 - win.hang) * stage.freeGap\n        readonly property int freeGap: win.inBar\n', 1),
    ('surface.y - (win.attachedNotch ? surface.corner : 0)', 'surface.y - surface.corner * win.hang', 1),
    ('surface.height + (win.attachedNotch ? surface.corner : 0)', 'surface.height + surface.corner * win.hang', 1),
    ('win.attachedNotch ? surface.y - 4 : surface.y - ring.grow * 0.72', 'surface.y - Motion.mix(ring.grow * 0.72, 4, win.hang)', 1),
    ('(win.attachedNotch ? 4 + ring.grow * 0.72 : ring.grow * 1.44)', 'ring.grow * 0.72 + Motion.mix(ring.grow * 0.72, 4, win.hang)', 1),
    ('LeftRadius: win.attachedNotch ? 0 : radius', 'LeftRadius: radius * (1 - win.hang)', 2),
    ('RightRadius: win.attachedNotch ? 0 : radius', 'RightRadius: radius * (1 - win.hang)', 2),
    ('LeftRadius:win.attachedNotch ? 0:radius', 'LeftRadius:radius * (1 - win.hang)', 2),
    ('RightRadius:win.attachedNotch ? 0:radius', 'RightRadius:radius * (1 - win.hang)', 2),
    ('win.attachedNotch ? -4 : 0', '-4 * win.hang', 1),
    ('            visible: !(win.attachedNotch) && !pill.newEvent && IslandConfig.s("goo") && count > 0 &&', '            visible: win.shape === 0 && !pill.newEvent && IslandConfig.s("goo") && count > 1 &&', 1),
    ('                visible: (win.attachedNotch) || pill.newEvent || !IslandConfig.s("goo") || goo.count <= 0 ||', '                visible: win.shape > 0 || pill.newEvent || !IslandConfig.s("goo") || goo.count <= 1 ||', 1),
    ('NotchSize.corner(win.closedSize, win.attachedNotch, surface.height, flip.up && win.attachedNotch ?', 'NotchSize.corner(win.closedSize, win.shape > 0, surface.height, flip.up && win.attachedNotch ?', 1),
    ('visible: win.attachedNotch && plate.visible && opacity > 0.01', 'visible: win.closedSize.top > 0.01 && plate.visible && opacity > 0.01', 1),
    ('visible: win.attachedNotch && plate.border.width > 0', 'visible: win.hang === 1 && plate.border.width > 0', 1),
    ('flatTop: win.attachedNotch // YEMI-Shell: size', 'flatTop: win.hang // YEMI-Shell: size', 1),
    ('flatTop: win.attachedNotch // YEMI-Shell: notch rim', 'flatTop: win.hang > 0.5 // YEMI-Shell: notch rim', 1)))

# ── the battery (owner, 2026-12-29): the charger out shows too, as the percentage alone, and what shows is picked in Settings ──
patch('rosa/overlays/IslandSources.qml', lambda s: s if 'YEMI-Shell: battery picks' in s else _once(_once(add_import(s, 'import "../../../singletons" as QsSingletons'),
    '            if (!plugged && QsSvc.BarSpeech.quiet("power")) return; // YEMI-Shell: flip: the charger going in shows here too; the rest the bar says\n            const pw = QsSvc.PowerAlerts;\n',
    '            const pw = QsSvc.PowerAlerts; // YEMI-Shell: flip; YEMI-Shell: battery picks: what shows is picked in Settings; the bar says it as well\n'
    '            if (!(plugged ? QsSingletons.Flags.batteryOnPlug : QsSingletons.Flags.batteryOnUnplug)) return;\n'
    '            if (!plugged && pw.low) return; // the low battery message comes in its place\n', 'charger'),
    '            if (QsSvc.BarSpeech.quiet("power")) return; // YEMI-Shell: the bar says it\n            const pw = QsSvc.PowerAlerts;\n',
    '            if (!QsSingletons.Flags.batteryOnFull) return;\n            const pw = QsSvc.PowerAlerts;\n', 'full'))
# ── the bot has a switch of its own (Settings, Bot) ──
patch('rosa/overlays/IslandPill.qml', lambda s: s if 'YEMI-Shell: bot switch' in s else _once(s,
    '    readonly property bool faceUp: facePlayer.shown\n', '    readonly property bool faceUp: facePlayer.shown && QsSingletons.Flags.islandBot // YEMI-Shell: bot switch\n', 'faceUp'))

# the settings of a page that is already there follow the same way
patch('ui/settings/pages/RosaPage.qml', lambda s: s.replace('YemiCards.BatteryTimerCard { Layout.fillWidth: true; visible: root.islandOn }', 'YemiCards.BatteryTimerCard { Layout.fillWidth: true; visible: root.islandOn; onOpenPage: page => root.navigate(page) }'))
# the sidebar's first section: the bot between the island and the bar (Mac style, the only one it rests in)
patch('services/SettingsCatalog.qml', lambda s: s.replace("  ['island','menubar'],['account']", "  ['island','bot','menubar'],['account']"))

# ── one design for each thing (owner, 2026-12-29): the resting island's charging and low battery designs are packed away (attic/old-charge-faces) ──
def chargefacesaway(s):
    if 'YEMI-Shell: charge faces away' in s: return s
    a = s.index('    // YEMI-Shell: charge face (plugged in'); b = s.index('    // YEMI-Shell: heat face (running hot')
    s = s[:a] + '    // YEMI-Shell: charge faces away (in place of YEMI-Shell: charge face, YEMI-Shell: charge info and YEMI-Shell: low face)\n' + s[b:]
    a = s.index('            NotchRest.ChargeFace {\n'); b = s.index('            NotchRest.MeetingFace {\n', a)
    s = s[:a] + s[b:]
    s = s.replace('(pill.chargeShown || pill.lowShown) ? chargeFace.implicitWidth : ', '').replace(' : pill.lowShown ? "low"', '')
    s = s.replace('        && !pill.lowShown && ', '        && ').replace(' && !pill.chargeShown', '').replace(' && !pill.lowShown', '')
    assert not re.search(r'chargeShown|lowShown|chargeFace|chargeInfo', s), 'charge faces: something is left'
    return s
patch('rosa/overlays/IslandPill.qml', chargefacesaway)
def chargebackaway(s):
    if 'YEMI-Shell: charge faces away' in s: return s
    a = s.index('                NotchRest.ChargeBack {\n'); b = s.index('                NotchRest.TimerBack {\n', a)
    s = s[:a] + '                // YEMI-Shell: charge faces away (in place of id: chargeBack)\n' + s[b:]
    a = s.index('    // YEMI-Shell: charge tall\n'); b = s.index('    // YEMI-Shell: meeting tall\n', a)
    s = s[:a] + '    // (in place of YEMI-Shell: charge tall and YEMI-Shell: low tall)\n' + s[b:]
    s, n = re.subn(r',\n        low: QsSingletons\.Flags\.islandRestLow !== "off" && [^\n]*\n[^\n]* \}\)\n', ' })\n', s)
    assert n == 1 and not re.search(r'islandRest(Charge|Low)|chargeBack\.|restCharge', s), 'charge back: something is left'
    return s
patch('rosa/overlays/IslandWindow.qml', chargebackaway)

# ── music on the closed island (owner, 2026-12-29: one design for each thing; yemi/notchtune): cover, bars, and the middle size for a moment ──
def notchtunepill(s):
    if 'YEMI-Shell: notch tune' in s: return s
    s = _once(s, '    // YEMI-Shell: progress face (a download, a copy or an update while the island rests)\n',
        '    // YEMI-Shell: notch tune: the island is free for the music: nothing on it but the time, the bot or a song\n'
        '    readonly property bool musicFree: (pill.kind === "" || pill.kind === "clock" || pill.kind === "media") && !pill.message && !pill.crabOn\n'
        '        && !pill.pomoShown && !pill.meetingShown && !pill.micCamShown && !pill.recordShown\n'
        '    // YEMI-Shell: progress face (a download, a copy or an update while the island rests)\n', 'music free')
    s = _once(s, '!pill.recordShown && QsSingletons.Flags.islandRestMusic !== "off" && ', '!pill.recordShown && ', 'music shown')
    s = _once(s, 'pill.musicShown ? musicFace.implicitWidth', 'pill.musicShown ? pill.faceRoom', 'music room')
    a = s.index('            NotchRest.MusicFace {\n'); b = s.index('            NotchRest.RestFace {\n', a)
    s = s[:a] + s[b:]
    assert not re.search(r'musicFace|islandRestMusic', s), 'music: something is left'
    return s
patch('rosa/overlays/IslandPill.qml', notchtunepill)

def notchtunewindow(s):
    if 'YEMI-Shell: notch tune' in s: return s
    s = add_import(s, 'import "../../yemi/notchtune" as NotchTune')
    a = s.index('    // YEMI-Shell: music glow:'); b = s.index('    // YEMI-Shell: miccam tall\n', a)
    s = s[:a] + '    // YEMI-Shell: notch tune (in place of YEMI-Shell: music glow and YEMI-Shell: music tall)\n' + s[b:]
    s, n = re.subn(r'    readonly property bool restGlow: [^\n]*\n', '', s); assert n == 1, 'glow'
    s = _once(s, 'win.restGlow ? Qt.tint(QsSingletons.IslandTint.pop, Qt.alpha(win.mediaTint, 0.38)) : ', '', 'glow colour')
    s = _once(s, 'visible: !flip.hides && ', 'visible: !flip.hides && !tune.hides && ', 'closed island')
    s = _once(s, '                Motion.mix(Motion.mix(pillWidth.value, wideSpan.value, morph.value), win.middleSize.w, flip.grow)\n',
        '                Math.max(Motion.mix(Motion.mix(pillWidth.value, wideSpan.value, morph.value), win.middleSize.w, flip.grow), Motion.mix(win.closedSize.w, win.middleSize.w, tune.grow))\n', 'width')
    s = _once(s, '                Motion.mix(Motion.mix(stage.pillH, wideTall.value, morph.value), win.middleSize.h, flip.grow)\n',
        '                Math.max(Motion.mix(Motion.mix(stage.pillH, wideTall.value, morph.value), win.middleSize.h, flip.grow), Motion.mix(win.closedSize.h, win.middleSize.h, tune.grow))\n', 'height')
    s = _once(s, 'flip.up && win.attachedNotch ? win.middleSize.r : surface.ownCorner, Math.max(morph.value, seek.value, win.attachedNotch ? flip.grow : 0))',
        '(flip.up || tune.grow > 0) && win.attachedNotch ? Motion.mix(win.middleSize.r, surface.ownCorner, Math.max(morph.value, seek.value)) : surface.ownCorner, Math.max(morph.value, seek.value, win.attachedNotch ? Math.max(flip.grow, tune.grow) : 0))', 'corner')
    s = _once(s, '                    handledPress=!win.opened && win.hub.kind!=="notif" && !win.seeking\n',
        '                    if(tune.press(point.scenePosition)){handledPress=true;return} // YEMI-Shell: notch tune: pause and next\n'
        '                    handledPress=!win.opened && win.hub.kind!=="notif" && !win.seeking\n', 'press')
    return _once(s, '                IslandSearch {\n', """                NotchTune.NotchTune {
                    id: tune
                    objectName: "notchTune"
                    anchors.fill: parent
                    opacity: keep * pill.opacity
                    playing: win.hub.miniMedia
                    there: Media.has || win.hub.miniMedia
                    free: pill.musicFree && !stage.minimalOn && !flip.covers && win.flipKind === ""
                    script: pill.musicShown && pill.faceUp
                    ready: flip.ready
                    wide: win.wide || win.seeking || win.dashboardRequested || win.dashboardCover
                    held: win.pointerIn
                    lively: pill.closedBot.moving
                    still: flip.still
                    notch: win.closedSize.shape
                    h: win.closedSize.h
                    title: Media.title
                    artist: Media.artist
                    art: NativeSettings.MprisState.artUrl || Media.art // the full-size cover when there is one
                    tint: win.mediaTint
                    canNext: Media.canNext
                    rest: pill.closedBot
                    restShown: pill.faceUp
                    onToggled: Media.toggle()
                    onSkipped: Media.next()
                }

                IslandSearch {
""", 'music')
patch('rosa/overlays/IslandWindow.qml', notchtunewindow)

# ── no bell where there is no notification (owner, 2026-12-29: "there are so many notification bells") ──
# A bell was the picture for "I do not know this": an app that opens had none of its own, and every message lost its name while it left.
def nobells(s):
    if 'YEMI-Shell: no stray bell' in s: return s
    s = _once(s, '    readonly property bool deskFlash: pill.flashKind === "desk"\n', '    readonly property bool deskFlash: pill.flashKind === "desk"\n'
        '    // YEMI-Shell: no stray bell: the last message was drawn by its own card (NotchEvent); the old row must not show while it leaves\n'
        '    property bool cardLeft: false\n    onNewEventChanged: if (pill.newEvent) pill.cardLeft = true\n    onFlashingChanged: if (pill.flashing && !pill.newEvent) pill.cardLeft = false\n', 'last message')
    s = _once(s, '                id: eventRow\n', '                id: eventRow\n                visible: !pill.cardLeft\n', 'old row')
    return _once(s, 'weather:"cloud"}[pill.flashKind] || "bell")', 'weather:"cloud"}[pill.flashKind] || "circle")', 'its picture')
patch('rosa/overlays/IslandPill.qml', nobells)

def slotpicture(s):
    if 'YEMI-Shell: no stray bell' in s: return s
    s = _once(s, 'import QtQuick\n', 'import QtQuick\nimport Quickshell\nimport Quickshell.Widgets\n', 'slot imports')
    s = _once(s, " width:size;height:size\n", """ width:size;height:size
 // YEMI-Shell: no stray bell: what it shows stays while the circle leaves; an app that opens shows its own icon
 property string shown:''
 property string app:''
 function hold(){if(kind)shown=kind;if(icon)app=icon}
 onKindChanged:hold()
 onIconChanged:hold()
 Component.onCompleted:hold()
 IconImage{id:appIcon;objectName:'slotApp';anchors.centerIn:parent;width:Math.round(slot.size*.78);height:width;visible:slot.shown==='launch' && slot.result!=='bad' && status===Image.Ready
  source:!slot.app ? '':slot.app.startsWith('/') ? 'file://'+slot.app:Quickshell.iconPath(slot.app,true)}
""", 'slot')
    s = _once(s, 'ActivityData{id:eventData;kind:slot.kind;', 'ActivityData{id:eventData;kind:slot.shown;', 'slot data')
    return _once(s, "visible:slot.kind!=='sys';", "visible:slot.shown!=='sys' && !appIcon.visible;", 'slot surface')
patch('rosa/overlays/IslandSlot.qml', slotpicture)

patch('island-shelf/ActivityData.qml', swapped(
    ("weather:'cloud',done:'check',fail:'x'}[kind] || 'bell')", "weather:'cloud',done:'check',fail:'x',launch:'external' /* YEMI-Shell: no stray bell */}[kind] || 'grid')")))

# the circle at the left has a ground of its own on the notch too, where the two never melt together
def slotground(s):
    if 'YEMI-Shell: circle ground' in s: return s
    a = s.index('            id: task\n')
    return s[:a] + _once(s[a:], 'visible: pill.newEvent || !IslandConfig.s("goo") || goo.count <= 0 ||', 'visible: win.shape > 0 /* YEMI-Shell: circle ground */ || pill.newEvent || !IslandConfig.s("goo") || goo.count <= 0 ||', 'ground')
patch('rosa/overlays/IslandWindow.qml', slotground)

# ── workspaces (owner, 2026-12-29: "we don't need the entire notch to morph"; yemi/notchdesk): the bot changes the number beside it ──
patch('rosa/overlays/Island.qml', swapped(
    ('    signal deskMoved(int dir)\n', '    signal deskMoved(int dir)\n    signal deskTurned(string from, string to, int dir) // YEMI-Shell: notch desk\n'),
    ("""            root.deskDir = 1;
            root.deskMoved(1);
            root.flash("desk", "󰧨", w ? String(w.id) : "1", -1, true);
""", """            root.deskTurned(w ? String(w.id) : "1", w ? String(w.id + 1) : "2", 1); // YEMI-Shell: notch desk
""")))

def notchdesksource(s):
    if 'YEMI-Shell: notch desk' in s: return s
    s = add_import(s, 'import "../../yemi/notchdesk/desk.js" as NotchDeskJs')
    s = _once(s, '    property int lastDesk: -1\n', '    property int lastDesk: -1\n    property string lastName: "" // YEMI-Shell: notch desk\n', 'last name')
    s = _once(s, '            src.lastDesk = w.id;\n', '            const from = src.lastName, to = NotchDeskJs.label(w.id, w.name);\n            src.lastDesk = w.id;\n            src.lastName = to;\n', 'names')
    return _once(s, """            const dir = w.id > was ? 1 : -1;
            src.hub.deskDir = dir;
            src.hub.deskMoved(dir);
            src.hub.flash("desk", "󰧨",
                          w.name && w.name !== "" ? w.name : String(w.id), -1);
""", """            src.hub.deskTurned(from, to, w.id > was ? 1 : -1);
""", 'change')
patch('rosa/overlays/IslandSources.qml', notchdesksource)

def notchdeskwindow(s):
    if 'YEMI-Shell: notch desk' in s: return s
    s = add_import(s, 'import "../../yemi/notchdesk" as NotchDesk')
    s = _once(s, '    readonly property bool idleEligible:\n        !win.dashboardRequested &&', '    readonly property bool idleEligible:\n        !desk.wanted /* YEMI-Shell: notch desk */ && !win.dashboardRequested &&', 'idle')
    s = _once(s, 'opacity: flip.covers ? 0 :', 'opacity: flip.covers || desk.covers ? 0 :', 'covers')
    s = _once(s, '!flip.hides && !tune.hides && ', '!flip.hides && !tune.hides && !desk.hides && ', 'hides')
    s = _once(s, '&& !flip.covers && win.flipKind === ""\n', '&& !flip.covers && !desk.up && win.flipKind === ""\n', 'music')
    return _once(s, '                IslandSearch {\n', """                NotchDesk.NotchDesk {
                    id: desk
                    objectName: "notchDesk"
                    anchors.fill: parent
                    free: !pill.message && !stage.minimalOn && !win.wide && !win.seeking && !win.dashboardRequested && !win.dashboardCover && win.flipKind === "" && !flip.up && tune.grow === 0
                    ready: flip.ready
                    still: flip.still
                    actor: QsSingletons.Flags.islandBot
                    notch: win.closedSize.shape
                    h: win.closedSize.h
                    rest: pill.closedBot
                    restShown: pill.faceUp
                    Connections { target: win.hub; function onDeskTurned(from, to, dir) { if (win.mine) desk.ask(from, to, dir) } }
                }

                IslandSearch {
""", 'desk')
patch('rosa/overlays/IslandWindow.qml', notchdeskwindow)

# ── the light round the closed island's edge (owner, 2026-12-29: "I love it, but I don't see it that often"; yemi/notchlining): once after each message ──
def notchlining(s):
    if 'YEMI-Shell: lining' in s: return s
    s = add_import(s, 'import "../../yemi/notchlining" as NotchLining')
    s = add_import(s, 'import "../../yemi/notchlining/lining.js" as LiningJs')
    s = _once(s, '    property bool chiming: false\n', """    // YEMI-Shell: lining
    NotchLining.NotchLining {
        id: lining
        still: NativeSettings.ShellMotion.motionScale === 0 || Stage.gaming || !IslandConfig.s("shimmer")
        rest: win.mine && win.visible && !pill.message && !win.wide && !win.opened && !win.seeking && !win.dashboardRequested && !win.dashboardCover
              && win.flipKind === "" && !flip.up && !desk.up && tune.grow === 0 && flip.ready && LiningJs.home(surface.width, surface.height, win.closedSize)
    }
    Connections { target: win.hub; function onFlashed(kind) { lining.ask(kind) } }
    Connections { target: tune; function onOpenedChanged() { if (tune.opened) lining.ask("music") } }

    property bool chiming: false
""", 'lining')
    s = _once(s, 'shimmer: win.ringing || win.hub.wallBusy || win.chiming\n', 'shimmer: win.ringing || win.hub.wallBusy || win.chiming || lining.on\n', 'shimmer')
    return _once(s, ': win.chiming ? 2600 : 5200', ': win.chiming || lining.on ? 2600 : 5200', 'pace')
patch('rosa/overlays/IslandWindow.qml', notchlining)

# the strips on the closed island are never cut: once the island had widened, the drawing kept the old, narrow cut (half an icon, no "%"); they fade in
def wholestrips(s):
    if 'YEMI-Shell: whole strips' in s: return s
    for mark, item in (('net strip: the Wi-Fi strip, revealed', 'netStrip'), ('bt strip: the device strip, revealed', 'btStrip'), ('osd smooth: the island reveals', 'steps')):
        a = s.index(mark); s = s[:a] + _once(s[a:a + 260], 'clip: true\n', '// YEMI-Shell: whole strips\n', item) + s[a + 260:]
    return s
patch('rosa/overlays/IslandPill.qml', wholestrips)

# ── volume and brightness on the closed island, moved by the bot (owner, 2026-12-29: "A should be the default, and D should be when I'm on low
# battery mode or power saving mode, or I dial down the animation myself"; yemi/notchlevel). The island keeps its size; the strip of steps stays
# for the open card only ──
def notchlevelwindow(s):
    if 'YEMI-Shell: level' in s: return s
    s = add_import(s, 'import "../../yemi/notchlevel" as NotchLevel')
    s = add_import(s, 'import "../../yemi/notchlevel/level.js" as LevelJs')
    s = _once(s, '!desk.wanted /* YEMI-Shell: notch desk */ && ', '!desk.wanted /* YEMI-Shell: notch desk */ && !gauge.up /* YEMI-Shell: level */ && ', 'idle')
    s = _once(s, '!hiddenEventReveal.blank && pill.message && win.flipKind === "", ', '!hiddenEventReveal.blank && pill.message && win.flipKind === "" && win.hub.flashKind !== "osd", ', 'size')
    s = _once(s, '!flip.up && !desk.up && tune.grow === 0 && flip.ready && LiningJs', '!flip.up && !desk.up && !gauge.up && tune.grow === 0 && flip.ready && LiningJs', 'lining')
    s = _once(s, 'opacity: flip.covers || desk.covers ? 0 :', 'opacity: flip.covers || desk.covers || gauge.covers ? 0 :', 'covers')
    s = _once(s, '!tune.hides && !desk.hides && ', '!tune.hides && !desk.hides && !gauge.hides && ', 'hides')
    s = _once(s, '&& !flip.covers && !desk.up && win.flipKind === ""\n', '&& !flip.covers && !desk.up && !gauge.up && win.flipKind === ""\n', 'music')
    return _once(s, '                IslandSearch {\n', """                NotchLevel.NotchLevel {
                    id: gauge
                    objectName: "notchLevel"
                    anchors.centerIn: parent
                    width: win.closedSize.w
                    height: win.closedSize.h
                    on: win.hub.flashKind === "osd"
                    free: !stage.minimalOn && !win.wide && !win.seeking && !win.dashboardRequested && !win.dashboardCover && win.flipKind === "" && (on || !pill.message && !desk.up)
                    ready: flip.ready
                    still: flip.still
                    easy: LevelJs.easy({ saver: QsSvc.PowerAlerts.saving, battery: QsSvc.PowerAlerts.present && !QsSvc.PowerAlerts.plugged, pct: QsSvc.PowerAlerts.pct,
                                         speed: NativeSettings.RenderingState.motionScale, loops: NativeSettings.RenderingState.options.ambientAnimations })
                    actor: QsSingletons.Flags.islandBot
                    notch: win.closedSize.shape
                    h: win.closedSize.h
                    rest: pill.closedBot
                    restShown: pill.faceUp
                    Connections { target: win.hub; function onFlashed(kind) { if (kind === "osd") gauge.ask() } }
                }

                IslandSearch {
""", 'level')
patch('rosa/overlays/IslandWindow.qml', notchlevelwindow)

def notchlevelpill(s):
    if 'YEMI-Shell: level' in s: return s
    a = s.index('        Item {   // YEMI-Shell: osd smooth: the island reveals the strip as it widens\n'); b = s.index('        NotchBot.ClosedBot {', a)
    assert s[a:b].count('StepStrip') == 1 and s[a:b].count('\n') < 16, 'steps'
    s = s[:a] + '        // YEMI-Shell: level: volume and brightness are drawn by the window (in place of the YEMI-Shell: osd smooth: the island reveals strip)\n\n' + s[b:]
    return _once(s, ' && steps.opacity < 0.02', '', 'middle')
patch('rosa/overlays/IslandPill.qml', notchlevelpill)

# Owner, 2026-12-30: "it looks like our old island volume and brightness is kind of active". Held open, the island no longer turns into a strip of
# steps for a level: the bar at the screen's edge shows it (services/VolumeOrigin.qml: takes, islandOpen). The strip is gone.
def levelorigin(s):
    if 'VolumeOrigin.takes' in s: return s
    a = s.index('        // YEMI-Shell: osd origin:'); b = s.index('        if(["sink","source"].includes(channel || "sink")', a)
    assert s[a:b].count('\n') == 3, 'origin'
    return s[:a] + '        // YEMI-Shell: osd origin: made on the island, or while it is held open: the bar at the edge shows it\n        if (QsSvc.VolumeOrigin.takes(channel === undefined ? "sink" : channel, value, isFlat === true)) return\n' + s[b:]
patch('rosa/services/Feedback.qml', levelorigin)

def levelbody(s):
    if 'the strip is gone' in s: return s
    s = _once(s, '    Component { id: osdCard;    NotchOsd.StepStrip { tint: body.tint; glyph: body.glyph } } // YEMI-Shell: osd strip (D)\n', '    // YEMI-Shell: osd strip: the strip is gone, a level never opens the island\n', 'card')
    return _once(s, '            case "osd":    return osdCard;\n', '', 'case')
patch('rosa/overlays/IslandBody.qml', levelbody)

def levelheld(s):
    if 'YEMI-Shell: level held' in s: return s
    s = _once(s, '"gta","jarvis",""].includes(win.hub.kind))return win.hub.kind;', '"gta","jarvis","osd",""].includes(win.hub.kind))return win.hub.kind;', 'kind')
    s = _once(s, '            || win.hub.kind === "osd"\n', '', 'kinds')
    return _once(s, '    property bool opened: false\n', """    // YEMI-Shell: level held: held open, the bar at the screen's edge shows the volume and the brightness, and a strip on its way out is dropped
    readonly property bool levelBusy: win.wide || win.dashboardRequested || win.dashboardCover
    onLevelBusyChanged: { QsSvc.VolumeOrigin.islandOpen(win.modelData.name, win.levelBusy); if (win.levelBusy && win.hub.flashKind === "osd") win.hub.dismiss() }
    QtObject { Component.onDestruction: QsSvc.VolumeOrigin.islandOpen(win.modelData.name, false) }
    property bool opened: false
""", 'held')
patch('rosa/overlays/IslandWindow.qml', levelheld)

# ── one design for each thing the closed island shows (owner, 2026-12-30: "Now build them"; yemi/notchshow, docs/ISLAND-PILL.md): 11 that keep running,
# 27 messages. ShowFeed says which one and does what its keys do; NotchShow draws it; the old cards never open for them any more ──
def notchshowhub(s):
    if 'YEMI-Shell: show' in s: return s
    s = add_import(s, 'import "../../yemi/notchshow" as NotchShow')
    s = add_import(s, 'import "../../yemi/notchshow/show.js" as ShowJs')
    s = _once(s, 'QsSvc.PowerAlerts.chargeMs : IslandConfig.s("dwellMs")\n', 'QsSvc.PowerAlerts.chargeMs : ShowJs.life(root.flashKind, IslandConfig.s("dwellMs"))\n', 'life')
    s = _once(s, '        if (IslandConfig.on("print") && Printing.jobs.length > 0)\n            return "print";\n', '', 'print')
    return _once(s, '    IslandSources { hub: root }\n', '    IslandSources { hub: root }\n    // YEMI-Shell: show: what the closed island has to show now\n    property alias show: show\n    NotchShow.ShowFeed { id: show; hub: root }\n', 'feed')
patch('rosa/overlays/Island.qml', notchshowhub)

def notchshowwindow(s):
    if 'YEMI-Shell: show' in s: return s
    s = add_import(s, 'import "../../yemi/notchshow" as NotchShow')
    s = _once(s, '    readonly property bool bigEvent:\n        win.hub.kind === "notif"', """    // YEMI-Shell: show: the closed island's own design for what is going on; showTakes: it stands in for the card that opened before
    readonly property string showKind: pill.crabOn && (win.hub.kind === "" || win.hub.kind === "clock") ? "" : win.hub.show.kind
    readonly property bool showTakes: win.showKind !== "" && !["", "clock", "media"].includes(win.hub.kind)
    readonly property bool bigEvent: !win.showTakes && (
        win.hub.kind === "notif\"""", 'events')
    s = _once(s, '        || win.ringing\n        || win.jarvis\n', '        || win.ringing\n        || win.jarvis)\n', 'events end')
    s = _once(s, 'win.flipKind === "" &&\n        win.wideKind', 'win.flipKind === "" && !win.showTakes &&\n        win.wideKind', 'wide')
    s = _once(s, 'pill.message && win.flipKind === "" && win.hub.flashKind !== "osd", ', 'pill.message && win.flipKind === "" && !win.showTakes && win.hub.flashKind !== "osd", ', 'size')
    s = _once(s, 'Motion.mix(win.closedSize.w, win.middleSize.w, tune.grow)', 'Motion.mix(win.closedSize.w, win.middleSize.w, Math.max(tune.grow, show.grow))', 'grow w')
    s = _once(s, 'Motion.mix(win.closedSize.h, win.middleSize.h, tune.grow)', 'Motion.mix(win.closedSize.h, win.middleSize.h, Math.max(tune.grow, show.grow))', 'grow h')
    s = _once(s, '(flip.up || tune.grow > 0) && win.attachedNotch', '(flip.up || tune.grow > 0 || show.grow > 0) && win.attachedNotch', 'corner')
    s = _once(s, 'Math.max(flip.grow, tune.grow) : 0)', 'Math.max(flip.grow, tune.grow, show.grow) : 0)', 'corner open')
    s = _once(s, '!desk.up && !gauge.up && tune.grow === 0 && flip.ready && LiningJs', '!desk.up && !gauge.up && tune.grow === 0 && (!show.up || show.resting) && flip.ready && LiningJs', 'lining')
    s = _once(s, '!desk.hides && !gauge.hides && ', '!desk.hides && !gauge.hides && !show.hides && ', 'hides')
    s = _once(s, '&& !desk.up && !gauge.up && win.flipKind === ""\n', '&& !desk.up && !gauge.up && win.flipKind === "" && win.showKind === "" && !show.up\n', 'music')
    s = _once(s, '&& win.flipKind === "" && !flip.up && tune.grow === 0\n', '&& win.flipKind === "" && !flip.up && tune.grow === 0 && (!show.up || show.resting)\n', 'desk')
    s = _once(s, '        // YEMI-Shell: meeting tap: the meeting flash joins the meeting\n', """        // YEMI-Shell: show: a press beside its keys opens it again, joins, shows the file ... or the dashboard
        if(win.showKind!==""){
            const what=show.tap(),page=/^page([0-9])$/.exec(what)
            if(what==="open" || hub.show.press(win.showKind,what))return
            if(page && IslandConfig.s("dashboardEnabled")){dashboardRequested=true;NativeSettings.ShelfState.reveal(Number(page[1]));return}
        }
        // YEMI-Shell: meeting tap: the meeting flash joins the meeting
""", 'tap')
    s = _once(s, 'if(wideKind==="" || wideKind==="media"){toggleDashboardFromPointer();return}', 'if(wideKind==="" || wideKind==="media" || win.showTakes){toggleDashboardFromPointer();return}', 'tap home')
    s = _once(s, '                    if(tune.press(point.scenePosition)){handledPress=true;return} // YEMI-Shell: notch tune: pause and next\n',
        '                    if(tune.press(point.scenePosition)){handledPress=true;return} // YEMI-Shell: notch tune: pause and next\n                    if(show.press(point.scenePosition)){handledPress=true;return} // YEMI-Shell: show: its round keys\n', 'press')
    return _once(s, '                IslandSearch {\n', """                NotchShow.NotchShow {
                    id: show
                    objectName: "notchShow"
                    anchors.fill: parent
                    kind: win.showKind
                    info: win.hub.show.info
                    alive: win.hub.show.alive
                    free: !stage.minimalOn && !flip.covers && win.flipKind === "" && win.hub.flashKind !== "osd" && !gauge.up && !desk.up && !wide
                    ready: flip.ready
                    wide: win.wide || win.seeking || win.dashboardRequested || win.dashboardCover
                    held: win.pointerIn
                    still: flip.still
                    easy: gauge.easy
                    actor: QsSingletons.Flags.islandBot
                    shape: win.shape
                    screenHeight: win.modelData.height
                    stage: win.bodyColor
                    rest: pill.closedBot
                    restShown: pill.faceUp && tune.grow === 0 && !tune.up
                    onActed: (kind, key) => win.hub.show.act(kind, key)
                }

                IslandSearch {
""", 'show')
patch('rosa/overlays/IslandWindow.qml', notchshowwindow)

# A recording can be paused (scripts/screen-record.sh pause, resume): it stays "on" and its time goes on from where it was.
def recorderpause(s):
    if 'YEMI-Shell: pause' in s: return s
    s = _once(s, ' property int elapsed:0\n', """ property int elapsed:0
 // YEMI-Shell: pause: a paused recording has no program running, only this file; its time goes on from there
 property bool paused:false
 property int before:0
 function hold(){if(root.active)Quickshell.execDetached([Quickshell.shellDir+"/scripts/screen-record.sh",root.paused ? "resume":"pause"])}
 FileView {
  path:(Quickshell.env("XDG_STATE_HOME") || Quickshell.env("HOME")+"/.local/state")+"/nixos-rice/wf-recorder.paused"
  watchChanges:true; printErrors:false
  onFileChanged:reload()
  onLoaded:{root.before=root.elapsed;root.paused=true;root.active=true}
  onLoadFailed:{if(!root.paused)return;root.paused=false;if(root.pid<=0){root.active=false;root.before=0}}
 }
""", 'pause')
    s = _once(s, 'root.startedAt=Date.now()/1000;', 'root.startedAt=Date.now()/1000-root.before;', 'from')
    s = _once(s, 'onLoadFailed:{root.pid=0;root.active=false}', 'onLoadFailed:{root.pid=0;if(!root.paused){root.active=false;root.before=0}}', 'ended')
    return _once(s, 'onExited:code=>{root.active=code===0;if(!root.active)root.pid=0}', 'onExited:code=>{if(code===0)root.active=true;else{root.pid=0;if(!root.paused){root.active=false;root.before=0}}}', 'check')
patch('rosa/services/Recorder.qml', recorderpause)

# The old looks those designs replace are packed away (docs/ISLAND-PILL.md): eleven faces of the closed island with their backs, and the Wi-Fi and the
# Bluetooth strip. The clock's old face stays for one thing: the battery on a resting island that does not show the time.
def restfacesaway(s):
    if 'YEMI-Shell: rest faces away' in s: return s
    a = s.index('    // YEMI-Shell: resting face (the time and the battery'); b = s.index('    readonly property bool musicShown: ', a)
    s = s[:a] + """    // YEMI-Shell: rest faces away: what is going on is drawn by the window (yemi/notchshow); designed: it has the island now
    property bool designed: false
    readonly property bool timerUrgent: QsSingletons.Flags.islandRestTimerUrgent && QsSingletons.Flags.islandRestTimer !== "off" && pill.kind === "timer" && !!Timers.soonest
        && Timers.soonest.id !== "stopwatch" && NotchRestJs.urgent(Timers.left(Timers.soonest), Timers.soonest.running)   // the window pulses the island red
""" + s[b:]
    a = s.index('    readonly property bool musicShown: '); b = s.index('    // YEMI-Shell: face: what the resting island shows by itself', a)
    s = s[:a] + """    // (in place of "YEMI-Shell: resting face", "YEMI-Shell: music face", "YEMI-Shell: timer face", "YEMI-Shell: stopwatch face", "YEMI-Shell: meeting face", "YEMI-Shell: pomodoro face", "YEMI-Shell: miccam face",
    // "YEMI-Shell: progress face", "YEMI-Shell: dnd face", "YEMI-Shell: awake face", "YEMI-Shell: waiting face", "YEMI-Shell: waiting leaves",
    // "YEMI-Shell: under the held Wi-Fi strip", "YEMI-Shell: charge faces away", "YEMI-Shell: charge face", "YEMI-Shell: charge info", "YEMI-Shell: low face",
    // "YEMI-Shell: heat face", "YEMI-Shell: record face", "YEMI-Shell: two at once")
    readonly property bool musicShown: pill.compactMedia && !pill.designed
    readonly property bool restOn: QsSingletons.Flags.islandRestClock !== "off"
    // YEMI-Shell: notch tune: the island is free for the music: nothing on it but the time, the bot or a song
    readonly property bool musicFree: (pill.kind === "" || pill.kind === "clock" || pill.kind === "media") && !pill.message && !pill.crabOn && !pill.designed
    property bool songToo: false
    readonly property bool restShown: pill.restOn && (pill.kind === "" || pill.kind === "clock") && !pill.flashing && !pill.crabOn && !pill.designed
        && !pill.persistentIndicator && !pill.miniMedia && !pill.newEvent
""" + s[b:]
    a = s.index('    readonly property var faceOwn: '); b = s.index('    property var fixedSize: null', a)
    s = s[:a] + """    readonly property var faceOwn: QsSingletons.Flags.islandShowsTime || !pill.restOn || pill.designed ? null : pill.musicShown ? "music"
        : pill.restShown && !restFace.batteryOn ? "" : null
""" + s[b:]
    s = _once(s, 'pill.flashing || pill.netHeld || pill.newEvent || pill.kind === "voice"', 'pill.flashing || pill.newEvent || pill.kind === "voice"', 'message')
    s = _once(s, 'eventData.supported && !pill.timerShown && !pill.stopwatchShown && !pill.recordShown', 'eventData.supported && !pill.designed', 'event')
    s = _once(s, 'persistentIndicator:!pill.flashing && ', 'persistentIndicator:!pill.designed && !pill.flashing && ', 'indicator')
    s = _once(s, 'pill.persistentIndicator && !pill.timerShown && !pill.stopwatchShown && !pill.recordShown\n', 'pill.persistentIndicator\n', 'row')
    a = s.index('    // YEMI-Shell: net strip: no internet'); b = s.index('    readonly property real eventW: {\n', a)
    s = s[:a] + '    // (in place of "YEMI-Shell: net strip", "YEMI-Shell: bt strip" and "YEMI-Shell: whole strips")\n' + s[b:]
    a = s.index('        if (pill.netHeld)\n', b - 700); b = s.index('        let w;\n', a)
    s = s[:a] + '        if (!pill.flashing)\n            return 0;\n        if (pill.osdFlash) // YEMI-Shell: pill step strip: the strip\'s width\n            return 196;\n' + s[b:]
    s, n = re.subn(r'pill\.recordShown \? recordFace\.implicitWidth : .*?(?=pill\.musicShown \?)', '', s, flags=re.S); assert n == 1, 'core width'
    a = s.index('        Item {   // YEMI-Shell: net strip: the Wi-Fi strip'); b = s.index('        // YEMI-Shell: level: volume and brightness', a); s = s[:a] + s[b:]
    s = _once(s, ' && pill.flashKind !== "bt" && btStrip.opacity < 0.02', '', 'middle')
    s = _once(s, ' && pill.flashKind !== "net" && !pill.netHeld && netStrip.opacity < 0.02', '', 'middle net')
    s = _once(s, '+(pill.recDot ? 28 : 0)', '', 'dot room')
    a = s.index('            Rectangle {\n                id: recDot\n'); b = s.index('            NotchRest.RestFace {\n', a); s = s[:a] + s[b:]
    for line in ('import "../../yemi/notchbt" as NotchBt\n', 'import "../../yemi/notchbt/notchbt.js" as NotchBtJs\n', 'import "../../yemi/notchwifi" as NotchWifi\n', 'import "../../yemi/notchwifi/notchwifi.js" as NotchWifiJs\n'):
        s = s.replace(line, '')
    left = re.search(r'(?:timer|stopwatch|meeting|pomo|micCam|progress|dnd|awake|waiting|hot|record)Shown|(?:timer|stopwatch|meeting|pomodoro|micCam|progress|dnd|awake|waiting|heat|record)Face\b|netHeld|netStrip|btStrip|NotchBt|NotchWifi|pill\.recDot|dndSky|hits[A-Z]', s)
    assert not left, 'rest faces: %s is left' % (left and s[max(0, left.start() - 90):left.end() + 20])
    return s
patch('rosa/overlays/IslandPill.qml', restfacesaway)

def restbacksaway(s):
    if 'YEMI-Shell: rest faces away' in s: return s
    a = s.index('                NotchRest.DndBack {\n'); b = s.index('                IslandPill {\n                    id: pill\n', a)
    s = s[:a] + '                // YEMI-Shell: rest faces away (in place of "id: timerBack", "id: chargeBack", "YEMI-Shell: charge faces away" and the other backs)\n' + s[b:]
    s = _once(s, '                    id: pill\n', '                    id: pill\n                    designed: win.showKind !== ""\n', 'designed')
    a = s.index('    // YEMI-Shell: miccam tall\n'); b = s.index('    // YEMI-Shell: two at once: something else has the resting island', a)
    s = s[:a] + '    // (in place of "YEMI-Shell: miccam tall", "YEMI-Shell: dnd tall", "YEMI-Shell: awake tall", "YEMI-Shell: progress tall", "YEMI-Shell: waiting tall")\n' + s[b:]
    a = s.index('    // YEMI-Shell: record tall\n'); b = s.index('    property color bodyColor: ', a)
    s = s[:a] + '    // (in place of "YEMI-Shell: record tall", "YEMI-Shell: heat tall", "YEMI-Shell: meeting tall", "YEMI-Shell: pomodoro tall", "YEMI-Shell: timer tall",\n    // "YEMI-Shell: stopwatch follows its own setting", "YEMI-Shell: charge tall", "YEMI-Shell: low tall")\n' + s[b:]
    s = _once(s, '        hot: QsSvc.Heat.hot })\n', '        hot: QsSvc.Heat.hot || win.showKind === "sharing" })\n', 'beside')
    for mark in ('// YEMI-Shell: the meeting face joins', '// YEMI-Shell: the waiting face opens', '// YEMI-Shell: Mute on the camera/mic face', '// YEMI-Shell: Turn off on the Do Not Disturb face',
                 '// YEMI-Shell: Turn off on the Stay awake face', '// YEMI-Shell: Clear on the waiting face', '// YEMI-Shell: Stop on the recording face'):
        i = s.index(mark); s = s[:s.rindex('\n', 0, i) + 1] + s[s.index('\n', i) + 1:]
    s = s.replace('!(win.restMicCam && !pill.faceUp && ', '!(win.showKind === "miccam" && ')
    s = _once(s, 'free: !stage.minimalOn && !flip.covers && win.flipKind === "" && win.hub.flashKind !== "osd"', 'recording: win.hub.recordAside && Recorder.active\n                    free: !flip.covers && win.flipKind === "" && win.hub.flashKind !== "osd"', 'free')
    left = re.search(r'win\.rest[A-Z]\w*|pill\.(?:dnd|awake|hot|timer|micCam|waiting)(?:Sky|Shown|Coffee|Level)', s)
    assert not left, 'rest backs: %s is left' % (left and left.group(0))
    return s
patch('rosa/overlays/IslandWindow.qml', restbacksaway)
patch('rosa/services/Recorder.qml', cutout(' property var stopHit:null\n', '\n function overStop(p){return typeof root.stopHit==="function" && root.stopHit(p)===true}\n'))


# The owner, 2027-01-01: the wallpaper engine (linux-wallpaperengine, Workshop, its player) is gone; skwd paints
# Hyprland, Backdrop/WallpaperLayer paint Niri, and the shell keeps its own video wallpaper plumbing.
# An import brings the engine files back, so they are removed here, and the retained files are cleaned.
WALLPAPER_ENGINE = (
    'services/WallpaperEngine.qml', 'services/WallpaperVideo.qml', 'services/WorkshopWallpapers.qml',
    'services/WallpaperDiagnostics.qml', 'services/playback-policy.js',
    'ui/settings/pages/EngineControls.qml', 'tools/wallpaper-video-render.py',
    'tools/engine/catalog.py', 'tools/engine/player.py', 'tools/engine/prepare.py', 'tools/engine/steam-host.cjs',
)
for rel in WALLPAPER_ENGINE:
    p = os.path.join(QI, rel)
    if os.path.exists(p):
        os.remove(p); print('removed', rel)
try:
    os.rmdir(os.path.join(QI, 'tools/engine'))
except OSError:
    pass

def lockdesktop(s):
    if 'YEMI-Shell: lock state' in s: return s
    old = 'desktopVideoPaused:WallpaperVideo.pauseReason("")==="locked"'
    assert s.count(old) == 1, 'desktopVideoPaused'
    return s.replace(old, 'desktopVideoPaused:GlassTracker.sessionLocked /* YEMI-Shell: lock state */')
patch('ui/lockscreen/LockScreen.qml', lockdesktop)

def glasswallpaper(s):
    if 'YEMI-Shell: no wallpaper engine frame sink' in s: return s
    s, n = re.subn(r'^import YemiShell\.Render\n', '', s, count=1, flags=re.M)
    assert n == 1, 'Render import'
    a = s.index('    Instantiator {\n')
    b = s.index('    property var videoSinks:', a)
    s = s[:a] + '    // YEMI-Shell: no wallpaper engine frame sink (only YEMI-Shell wallpapers play)\n' + s[b:]
    old = '    readonly property string stillPath: preview || WallpaperSettings.primaryFrame || originalPath\n'
    assert s.count(old) == 1, 'stillPath'
    return s.replace(old, '    readonly property string stillPath: preview || originalPath\n')
patch('components/glass/GlassWallpaper.qml', glasswallpaper)

def backdropnowallpaperengine(s):
    if "YEMI-Shell: only the shell's own video wallpaper" in s: return s
    old = '''        readonly property string outputName: root.monitorName || Quickshell.screens[0]?.name || ""
        readonly property bool useEngine: !WallpaperSettings.sharedVideos[outputName] && !GlassWallpaper.preview && !!WallpaperSettings.projectFor(outputName) && WallpaperSettings.options.videoEnabled
        readonly property string animatedPath:useEngine ? "engine:"+outputName : WallpaperSettings.videoFor(outputName) || (GlassWallpaper.videoActive ? ShellConfig.options.wallpaper.videoPath:'')
'''
    new = '''        // YEMI-Shell: only the shell's own video wallpaper (no wallpaper engine)
        readonly property string animatedPath: GlassWallpaper.videoActive ? ShellConfig.options.wallpaper.videoPath : ''
'''
    assert s.count(old) == 1, 'animatedPath engine'
    return s.replace(old, new)
patch('components/glass/LiquidGlassBackdrop.qml', backdropnowallpaperengine)

def monitorspreview(s):
    if 'YEMI-Shell: no wallpaper engine preview' in s: return s
    old = '''        const project=WallpaperSettings.projectFor(output)
        if(project?.preview)return project.preview
'''
    assert s.count(old) == 1, 'projectFor preview'
    return s.replace(old, '        // YEMI-Shell: no wallpaper engine preview\n')
patch('ui/settings/pages/MonitorsPage.qml', monitorspreview)

def wallpaperlayernoengine(s):
    if 'YEMI-Shell: no wallpaper engine player' in s: return s
    pairs = [
        ('        WallpaperEngine { id: enginePlayer; output: bgWin.modelData.name }\n'
         '        readonly property bool liveBackground: enginePlayer.showing && !GlassWallpaper.preview\n',
         '        // YEMI-Shell: no wallpaper engine player\n'),
        ('        color: liveBackground ? "transparent" : ShellConfig.options.wallpaper.backgroundColor\n',
         '        color: ShellConfig.options.wallpaper.backgroundColor\n'),
        ('            when: !enginePlayer.waiting || !!GlassWallpaper.preview\n', ''),
        ('            opacity: bgWin.liveBackground ? 0 : 1\n', '            opacity: 1\n'),
        ('            visible: !bgWin.liveBackground && ShellConfig.ready && I18n.ready && bgWin.source === "" && !GlassWallpaper.videoActive\n',
         '            visible: ShellConfig.ready && I18n.ready && bgWin.source === "" && !GlassWallpaper.videoActive\n'),
    ]
    for old, new in pairs:
        assert s.count(old) == 1, 'WallpaperLayer: ' + old[:40]
        s = s.replace(old, new)
    return s
patch('yemi/desktop/WallpaperLayer.qml', wallpaperlayernoengine)

def shellconfigwallpaper(s):
    if "YEMI-Shell: only the settings the shell's own wallpaper system uses" in s: return s
    a = s.index('            property JsonObject wallpaper: JsonObject {')
    b = s.index('\n            }\n', a) + len('\n            }\n')
    block = r'''            property JsonObject wallpaper: JsonObject {
                // YEMI-Shell: only the settings the shell's own wallpaper system uses
                property var folders:[]
                property var favorites:[]
                property string fit:'fill'
                property string backgroundColor:'#000000'
                property real dim:0
                property bool videoEnabled:true
                property bool videoPauseBattery:false
                property bool showNames:false
                property int thumbnailSize:166
                property int transitionMs:350
                property string path: ""
                property string videoPath: ""
                property string pathDark: ""
                property string pathLight: ""

                property string lockscreenPath: ""
                property bool independentLockBackground: false
            }
'''
    return s[:a] + block + s[b:]
patch('services/ShellConfig.qml', shellconfigwallpaper)

WALLPAPER_SETTINGS = r'''pragma Singleton
// YEMI-Shell bridge (not imported): YEMI SHELL's WallpaperSettings API on top of YEMI-Shell's own
// wallpaper system (skwd, singletons/WallpaperState, scripts/set-wallpaper.sh). The shell sets
// wallpapers; their screens read the current one here, and choosing a picture in their wallpaper
// screens sets it through the shell's set-wallpaper.sh. The shell keeps its own video wallpaper
// plumbing and folders/favorites; no wallpaper engine, per-display wallpapers or cycling.
import QtQuick
import Quickshell
import "../../singletons" as QsSingletons

Singleton {
    id: root
    readonly property var options: ShellConfig.options.wallpaper
    readonly property string current: QsSingletons.WallpaperState.current || ""

    function isVideo(path) { return /\.(mp4|webm|mkv|mov|avi|gif)$/i.test(String(path || "")) }
    function pathFor(name) { return root.current }
    function pictureFor(name) { return root.current }
    function previewPath(name, target) { return root.current }
    function itemFor(name) { return { path: root.current, video: false } }
    function independent(name) { return false }
    function sameWallpaper(a, b) { return String(a || "") === String(b || "") }

    // Choosing a picture: the shell's single wallpaper setter (pictures only; the desktop target).
    function apply(display, target, item) {
        const path = item && item.path ? String(item.path) : ""
        if (!path || root.isVideo(path) || (target && target !== "desktop" && target !== "wallpaper")) return
        Quickshell.execDetached(["bash", Quickshell.shellDir + "/scripts/set-wallpaper.sh", "hyprland", "set", path])
    }

    // Their walls: folders and favourites live in the shell's own settings file.
    function favorite(path) {
        const p = String(path || "")
        if (!p) return
        const list = Array.isArray(root.options.favorites) ? root.options.favorites : []
        root.options.favorites = list.includes(p) ? list.filter(v => v !== p) : list.concat([p])
    }
    function addFolder(path) {
        const p = String(path || "")
        if (!p) return
        const list = Array.isArray(root.options.folders) ? root.options.folders : []
        if (!list.includes(p)) root.options.folders = list.concat([p])
    }
    function removeFolder(path) {
        const p = String(path || "")
        const list = Array.isArray(root.options.folders) ? root.options.folders : []
        root.options.folders = list.filter(v => v !== p)
    }
    function removeSpace(name) {}
}
'''

def wallpapersettings(s):
    if ('readonly property var options: ShellConfig.options.wallpaper' in s
            and 'root.options.favorites' in s and 'function projectFor' not in s and 'function set(' not in s):
        return s
    return WALLPAPER_SETTINGS
patch('services/WallpaperSettings.qml', wallpapersettings)

WALLPAPER_PAGE = r'''pragma ComponentBehavior: Bound
// From Quickintosh (GPL-3.0-or-later), ui/settings/pages/WallpaperPage.qml @ assembled; see qi/NOTICE.
// YEMI-Shell: no wallpaper engine or Workshop (the shell's own picker and settings only)
import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import QtQuick.Dialogs
import Quickshell
import qs.qi.services
import qs.qi.settingsapp as Settings
import qs.qi.components
import qs.qi.ui.settings.widgets
import "../../../island-shelf"

Item {
    id: root
    // Keep the hit area outside the clipped viewport, even while the thumb expands.
    readonly property int scrollGutter: 22
    readonly property bool canGoBack: advanced || group !== ""
    property var forwardPages: []
    readonly property bool canGoForward: forwardPages.length > 0
    readonly property string sectionTitle: advanced ? I18n.tr("Options") : collection?.title || ""
    function snapshot() {
        return {group, advanced, text:search.text, sort:sort.currentIndex, offset:gallery.contentY}
    }
    function forward() {
        if (!canGoForward) return
        const state = forwardPages[0]
        forwardPages = forwardPages.slice(1)
        group = state.group
        advanced = state.advanced
        search.text = state.text
        query = state.text
        sort.currentIndex = state.sort
        Qt.callLater(()=>gallery.contentY = state.offset)
    }
    component GalleryBar: Settings.SettingsScrollBar {
        anchors.right: parent.right
        anchors.top: parent.top
        anchors.bottom: parent.bottom
    }
    readonly property var prefs: WallpaperSettings.options
    property string display: ""
    property string activeTarget: "desktop"
    property string group: ""
    property string query: ""
    property bool advanced: false
    function refilter() {
        gallery.positionViewAtBeginning()
    }
    readonly property bool loading: !WallpaperLibrary.loaded
    readonly property string currentPath: WallpaperSettings.previewPath(display,activeTarget)
    readonly property var current: currentPath !== "" ? {
        path: currentPath,
        preview: currentPath,
        name: currentPath.split("/").pop().replace(/\.[^.]+$/,"")
    } : null
    readonly property var photos: WallpaperLibrary.personal.filter(p=>!p.video)
    readonly property var shipped: WallpaperLibrary.shipped
    readonly property var dynamic: shipped.concat(photos).filter(p=>/\b(light|dark|tahoe)\b/i.test(p.name) || /\.(gif|webp)$/i.test(p.path))
    readonly property var collections: [
        {id:"dynamic",title:I18n.tr("Dynamic Wallpapers"),items:dynamic},
        {id:"photos",title:I18n.tr("Your Photos"),items:[{add:true,name:I18n.tr("Add Photo…")}].concat(photos)},
        {id:"favorites",title:I18n.tr("Favorites"),items:photos.concat(shipped,WallpaperLibrary.personal.filter(p=>p.video)).filter(p=>prefs.favorites.includes(p.path))},
        {id:"shipped",title:I18n.tr("YEMI SHELL Collections"),items:shipped.filter(p=>!p.video)},
        {id:"video",title:I18n.tr("Videos"),items:WallpaperLibrary.personal.concat(shipped).filter(p=>p.video)},
        {id:"colors",title:I18n.tr("Colors"),items:["193350", "345991", "4089bd", "8ac6dc", "367a76", "8db389", "e4b64d", "e27547", "c44a65", "855a98", "332d4e", "222222", "767676", "e5e5e5"].map(c=>({color:"#"+c,name:"#"+c,path:(Quickshell.shellDir + "/qi")+"/assets/colors/"+c+".png"}))}
    ].filter(c=>c.items.length)
    readonly property var collection: collections.find(c=>c.id===group)
    readonly property var shown: {
        const list=(collection?.items || []).filter(p=>!p.add && p.name.toLowerCase().includes(query.toLowerCase()))
        return list.sort((a,b)=>sort.currentIndex===1 ? Number(b.version||0)-Number(a.version||0):a.name.localeCompare(b.name))
    }
    readonly property color panel: Theme.isLight ? "#0a000000":"#10ffffff"
    readonly property string title: current?.name && activeTarget==="desktop" ? current.name : currentPath.split("/").pop().replace(/\.[^.]+$/,"") || I18n.tr("Wallpaper")
    function browse(id) {
        forwardPages=[]
        query=""; search.clear(); group=id; sort.currentIndex=0
        advanced=false; gallery.positionViewAtBeginning()
    }
    function back() {
        if (!canGoBack) return
        forwardPages = [snapshot()].concat(forwardPages)
        if (advanced) advanced=false
        else group=""
    }
    function choose(item) {
        if (item.add) { file.open(); return }
        if (item.video && activeTarget!=="lockscreen") activeTarget="desktop"
        WallpaperSettings.apply(display,activeTarget,item)
    }
    function refresh() { WallpaperLibrary.refresh() }
    Component.onCompleted: {
        refresh()
        if (WallpaperSettings.isVideo(currentPath)) WallpaperLibrary.request(currentPath)
    }
    Connections {target:root;function onCurrentPathChanged(){if(WallpaperSettings.isVideo(root.currentPath))WallpaperLibrary.request(root.currentPath)}}
    Keys.onEscapePressed: back()
    Shortcut {
        sequence: "Alt+Up"
        enabled:root.visible && (!!root.group || root.advanced)
        onActivated:root.back()
    }
    FileDialog {
        id:file
        title:I18n.tr("Choose Wallpaper")
        nameFilters:["Images and Videos (*.jpg *.jpeg *.png *.webp *.gif *.avif *.mp4 *.webm *.mkv *.mov *.m4v)"]
        onAccepted:{const path=decodeURIComponent(selectedFile.toString().replace(/^file:\/\//,""));root.choose({path,video:WallpaperSettings.isVideo(path)})}
    }
    FolderDialog {
        id:folder
        onAccepted:{
            const path=decodeURIComponent(selectedFolder.toString().replace(/^file:\/\//,""))
            WallpaperSettings.addFolder(path)
        }
    }
    component LabelText: Text {
        font.family:"SF Pro Text"; font.pixelSize:13; color:Theme.textPrimary
        textFormat:Text.PlainText; elide:Text.ElideRight; verticalAlignment:Text.AlignVCenter
    }
    component Tile: AbstractButton {
        id:tile
        padding:0
        required property var modelData
        readonly property var p:modelData
        readonly property bool chosen:!!p.path && WallpaperSettings.sameWallpaper(root.currentPath,p.path)
        readonly property bool favorite:!!p.path && root.prefs.favorites.includes(p.path)
        hoverEnabled:true
        Accessible.name:p.name
        onClicked:root.choose(p)
        readonly property string thumbnailPath: p.path || ""
        function request(){if(thumbnailPath && !p.color) WallpaperLibrary.request(thumbnailPath)}
        onThumbnailPathChanged:request()
        onModelDataChanged:request()
        Component.onCompleted:request()
        background:Item{}
        contentItem:Item {
            Rectangle {
                anchors.fill:thumb; anchors.margins:-3; radius:9; color:"transparent"
                border.color:Theme.accent; border.width:tile.chosen || tile.activeFocus ? 2:0
            }
            CFClippingRect {
                id:thumb
                anchors {left:parent.left;right:parent.right;top:parent.top;bottom:parent.bottom;leftMargin:3;rightMargin:3;topMargin:4;bottomMargin:24}
                radius:root.group ? 10:7; color:tile.p.color || root.panel
                Image {
                    anchors.fill:parent; asynchronous:true; fillMode:Image.PreserveAspectCrop
                    sourceSize:Qt.size(480,300)
                    source:WallpaperLibrary.thumbnails[tile.thumbnailPath] || ""
                }
                Image { anchors.centerIn:parent; visible:!!tile.p.add; width:24;height:24;opacity:.7;source:(Quickshell.shellDir + "/qi")+"/assets/icons/settings-png/"+(Theme.isLight ? "light-add.png":"add.png");sourceClipRect:Qt.rect(37,36,49,48);sourceSize:Qt.size(128,128);smooth:true }
                Rectangle { anchors.fill:parent;color:"#18ffffff";visible:tile.hovered }
                LabelText {
                    anchors { left:parent.left;bottom:parent.bottom;margins:8 }
                    visible: !root.group
                    text:tile.p.video ? "▶":""
                    color:"white"; style:Text.Outline;styleColor:"#70000000"
                }
                RoundButton {
                    anchors { right:parent.right;top:parent.top;margins:4 }
                    visible:!!tile.p.path && (tile.hovered || tile.favorite || tile.activeFocus || activeFocus || hovered)
                    width:26;height:26;Accessible.name:I18n.tr("Favorites")
                    background:Rectangle{radius:13;color:tile.favorite ? Theme.accent:"#aa202024"}
                    contentItem:Image{source:(Quickshell.shellDir + "/qi")+"/island-shelf/icons/review/heart.png";fillMode:Image.PreserveAspectFit;smooth:true;mipmap:true}
                    onClicked:WallpaperSettings.favorite(tile.p.path)
                }
            }
            LabelText {
                anchors {left:parent.left;right:parent.right;bottom:parent.bottom;margins:3}
                horizontalAlignment:Text.AlignLeft;font.pixelSize:root.group ? 13:12;font.weight:tile.chosen ? Font.DemiBold:Font.Normal;text:tile.p.name
                visible:root.prefs.showNames || root.group!=="" || !!tile.p.add || (!tile.p.color && !root.photos.includes(tile.p))
            }
        }
    }
    ColumnLayout {
        anchors.fill:parent; anchors.margins:16; anchors.leftMargin:24; anchors.rightMargin:12; spacing:14
        Rectangle {
            Layout.rightMargin:root.scrollGutter;visible:root.group!=="" && !root.advanced && !!root.current && root.height>430
            Layout.fillWidth:true;implicitHeight:84;radius:14;color:root.panel
            RowLayout {
                anchors.fill:parent;anchors.margins:10;spacing:12
                CFClippingRect {
                    Layout.preferredWidth:Math.min(110,root.width*.20);Layout.fillHeight:true;radius:10;color:root.panel
                    Image {
                        anchors.fill:parent;asynchronous:true;fillMode:Image.PreserveAspectCrop
                        sourceSize:Qt.size(240,144)
                        source:root.current ? (WallpaperSettings.isVideo(root.currentPath) ? (WallpaperLibrary.thumbnails[root.currentPath] || "") : QuickLookState.urlFor(root.currentPath)) : ""
                    }
                }
                ColumnLayout {
                    Layout.fillWidth:true;spacing:4
                    LabelText {Layout.fillWidth:true;text:root.current?.name || "";font.pixelSize:15;font.weight:Font.DemiBold}
                    LabelText {
                        Layout.fillWidth:true;color:Theme.textSecondary
                        text:I18n.tr("Current wallpaper")
                    }
                }
                TahoeButton {text:I18n.tr("Options…");onClicked:{root.forwardPages=[];root.advanced=true}}
            }
        }
        RowLayout {
            Layout.rightMargin:root.scrollGutter
            visible:!root.advanced && !root.group
            spacing:14
            CFClippingRect {
                Layout.preferredWidth:Math.min(250,root.width*.32); Layout.preferredHeight:width*.625
                Layout.alignment:Qt.AlignTop;radius:8;color:root.panel
                Image {
                    anchors.fill:parent; fillMode:Image.PreserveAspectCrop;asynchronous:true;sourceSize:Qt.size(600,375)
                    source:WallpaperSettings.isVideo(root.currentPath) ? WallpaperLibrary.thumbnails[root.currentPath] || "" : root.currentPath ? QuickLookState.urlFor(root.currentPath):""
                }
            }
            ColumnLayout {
                Layout.alignment:Qt.AlignTop;Layout.fillWidth:true; spacing:9
                Rectangle {
                    Layout.fillWidth:true;implicitHeight:86;radius:12;color:root.panel
                    ColumnLayout {
                        anchors.fill:parent;anchors.leftMargin:12;anchors.rightMargin:12;spacing:0
                        RowLayout {
                            Layout.fillHeight:true
                            LabelText {Layout.fillWidth:true;text:root.title;font.weight:Font.Medium}
                            TahoeCombo {model:[I18n.tr("Desktop"),I18n.tr("Lock Screen")];currentIndex:["desktop","lockscreen"].indexOf(root.activeTarget);onActivated:i=>root.activeTarget=["desktop","lockscreen"][i]}
                        }
                        Rectangle {visible:!root.group && !root.advanced;Layout.fillWidth:true;implicitHeight:1;color:root.panel}
                        RowLayout {
                            Layout.fillHeight:true
                            TahoeCombo { Layout.fillWidth:true;model:[root.width<590 ? I18n.tr("All"):I18n.tr("All Displays")].concat(Quickshell.screens.map(s=>s.name));onActivated:i=>root.display=i ? model[i]:"" }
                            TahoeCombo {model:["Fill","Fit","Stretch","Center"].map(v=>I18n.tr(v));currentIndex:["fill","fit","stretch","center"].indexOf(root.prefs.fit);onActivated:i=>root.prefs.fit=["fill","fit","stretch","center"][i]}
                        }
                    }
                }
                RowLayout {
                    Layout.alignment:Qt.AlignRight
                    TahoeButton {text:I18n.tr("Options…");onClicked:{root.forwardPages=[];root.advanced=true}}
                }
            }
        }
        Rectangle {visible:!root.group && !root.advanced;Layout.fillWidth:true;Layout.rightMargin:root.scrollGutter;implicitHeight:1;color:root.panel}
        Item {
            id: rowsPane
            visible:!root.group && !root.advanced
            Layout.fillWidth:true;Layout.fillHeight:true
            ListView {
                id:rows
                anchors.fill:parent;anchors.rightMargin:root.scrollGutter
                clip:true;spacing:21
                model:root.collections
                ScrollBar.vertical:GalleryBar { id: rowsBar; parent: rowsPane }
                delegate:Column {
                    id:section
                    required property var modelData
                    width:rows.width;spacing:8
                    RowLayout {
                        x:3;width:parent.width-6
                        LabelText {Layout.fillWidth:true;font.pixelSize:14;font.weight:Font.DemiBold;text:section.modelData.title}
                        AbstractButton {
                            id:all
                            visible:section.modelData.id!=="photos" || section.modelData.items.length>1
                            contentItem:LabelText {color:all.hovered || all.activeFocus ? Theme.accent:Theme.textSecondary;font.pixelSize:12;text:root.loading && !section.modelData.items.length ? I18n.tr("Loading wallpapers…"):I18n.tr("Show All")+" ("+(section.modelData.items.length-(section.modelData.id==="photos" ? 1:0))+")"}
                            activeFocusOnTab:true;Accessible.name:contentItem.text;onClicked:root.browse(section.modelData.id)
                        }
                    }
                    ListView {
                        id:strip
                        readonly property int columns:Math.max(1,Math.floor((width+8)/148))
                        readonly property real tileWidth:(width-8*(columns-1))/columns
                        width:parent.width; spacing:8
                        height:count ? tileWidth*.625+32:0
                        orientation:ListView.Horizontal;clip:true;model:section.modelData.items
                        boundsBehavior:Flickable.StopAtBounds
                        ScrollBar.horizontal:Settings.SettingsScrollBar {orientation:Qt.Horizontal;sidebar:true}
                        WheelHandler {
                            acceptedDevices:PointerDevice.Mouse
                            onWheel:event=>{
                                const horizontal=event.angleDelta.x || (event.modifiers & Qt.ShiftModifier ? event.angleDelta.y:0)
                                if (horizontal) strip.contentX=Math.max(0,Math.min(strip.contentWidth-strip.width,strip.contentX-horizontal))
                                else rows.contentY=Math.max(rows.originY,Math.min(rows.originY+rows.contentHeight-rows.height,rows.contentY-event.angleDelta.y))
                                event.accepted=true
                            }
                        }
                        delegate:Tile {width:strip.tileWidth;height:strip.height-5}
                    }
                }
            }
        }
        ColumnLayout {
            visible:!!root.group && !root.advanced
            Layout.fillWidth:true;Layout.fillHeight:true
            spacing:12
            RowLayout {
                Layout.rightMargin:root.scrollGutter;Layout.fillWidth:true;spacing:8
                TahoeField {
                    id:search;Layout.fillWidth:true;Layout.minimumWidth:70
                    placeholderText:I18n.tr("Search wallpapers")
                    onTextChanged:{root.query=text;gallery.positionViewAtBeginning()}
                }
                TahoeCombo {
                    id:sort
                    model:[I18n.tr("Name"),I18n.tr("Newest")]
                    onActivated:i=>{currentIndex=i;root.refilter()}
                }
            }
            Item {
                id: galleryPane
                Layout.fillWidth:true;Layout.fillHeight:true
                GridView {
                    id:gallery
                    anchors.fill:parent;anchors.rightMargin:root.scrollGutter
                    clip:true
                    model:root.group ? root.shown:[]
                    boundsBehavior:Flickable.StopAtBounds
                    cellWidth:width/Math.max(2,Math.round(width/Math.max(185,root.prefs.thumbnailSize)));cellHeight:cellWidth*.58+42
                    delegate:Tile {width:gallery.cellWidth;height:gallery.cellHeight-9}
                    ScrollBar.vertical:GalleryBar { id: gridBar; parent: galleryPane }
                    LabelText {anchors.centerIn:parent;visible:!gallery.count;text:root.loading ? I18n.tr("Loading wallpapers…"):I18n.tr("No wallpapers found")}
                }
            }
            Rectangle {Layout.fillWidth:true;implicitHeight:1;color:root.panel}
            RowLayout {
                Layout.rightMargin:root.scrollGutter;Layout.fillWidth:true;spacing:8
                TahoeButton {text:I18n.tr("Add Folder…");onClicked:folder.open()}
                TahoeButton {text:I18n.tr("Refresh");onClicked:root.refresh()}
                Item {Layout.fillWidth:true}
                LabelText {visible:root.width>510;text:String(gallery.count)+" "+(gallery.count===1 ? I18n.tr("item") : I18n.tr("items"));color:Theme.textSecondary}
            }
        }
        ScrollView{id:optionsScroll;ScrollBar.horizontal.policy:ScrollBar.AlwaysOff;ScrollBar.vertical:GalleryBar{parent:optionsScroll} visible:root.advanced;Layout.fillWidth:true;Layout.fillHeight:true;clip:true
   padding:0
   background:Item{}
   ColumnLayout{width:Math.max(0,optionsScroll.availableWidth-root.scrollGutter);spacing:16
    ContentSection {
        title:I18n.tr("Folders & displays")
        Flow {
            Layout.fillWidth:true;spacing:8
            TahoeButton{text:I18n.tr("Add Folder…");onClicked:folder.open()}
            TahoeButton{text:I18n.tr("Refresh");onClicked:root.refresh()}
        }
    Repeater{model:root.prefs.folders;delegate:RowLayout{id:photoFolder;required property string modelData;Text{font.family:'SF Pro Text';font.pixelSize:13;text:photoFolder.modelData;elide:Text.ElideMiddle;color:Theme.textSecondary;Layout.fillWidth:true}TahoeButton{text:I18n.tr('Remove');onClicked:WallpaperSettings.removeFolder(photoFolder.modelData)}}}
    }
    ContentSection {
        title:I18n.tr("Appearance")
    RowLayout{Layout.fillWidth:true;Text{font.family:'SF Pro Text';font.pixelSize:13;text:I18n.tr('Picture position');color:Theme.textPrimary;Layout.fillWidth:true}TahoeCombo{model:['Fill','Fit','Stretch','Center'];currentIndex:['fill','fit','stretch','center'].indexOf(root.prefs.fit);onActivated:i=>root.prefs.fit=['fill','fit','stretch','center'][i]}}
    RowLayout{Layout.fillWidth:true;Text{font.family:'SF Pro Text';font.pixelSize:13;text:I18n.tr('Transition');color:Theme.textPrimary;Layout.fillWidth:true}TahoeCombo{model:['Instant','Fast','Smooth'];currentIndex:root.prefs.transitionMs===0 ? 0:root.prefs.transitionMs<400 ? 1:2;onActivated:i=>root.prefs.transitionMs=[0,350,700][i]}}
    ColorSetting{label:I18n.tr('Background Color');value:root.prefs.backgroundColor;onPicked:value=>root.prefs.backgroundColor=String(value)}
    RowLayout{Layout.fillWidth:true;Text{font.family:'SF Pro Text';font.pixelSize:13;text:I18n.tr('Dim');color:Theme.textPrimary;Layout.fillWidth:true}TahoeSlider{Layout.preferredWidth:150;from:0;to:.8;value:root.prefs.dim;onMoved:root.prefs.dim=value}}
    RowLayout{Layout.fillWidth:true;Text{font.family:'SF Pro Text';font.pixelSize:13;text:I18n.tr('Thumbnail size');color:Theme.textPrimary;Layout.fillWidth:true}TahoeSlider{Layout.preferredWidth:150;from:120;to:260;value:root.prefs.thumbnailSize;onMoved:root.prefs.thumbnailSize=Math.round(value)}}
    ConfigSwitch{text:I18n.tr('Show filenames');checked:root.prefs.showNames;onToggled:v=>root.prefs.showNames=v}
    }
    ContentSection { title:I18n.tr("Animated wallpaper performance")
    ConfigSwitch{text:I18n.tr('Play animated wallpapers');checked:root.prefs.videoEnabled;onToggled:v=>root.prefs.videoEnabled=v}
    ConfigSwitch{text:I18n.tr('Pause videos on battery');checked:root.prefs.videoPauseBattery;onToggled:v=>root.prefs.videoPauseBattery=v}
    }
    ShelfButton{Layout.alignment:Qt.AlignRight;text:I18n.tr('Restore playback defaults');onClicked:{root.prefs.videoEnabled=true;root.prefs.videoPauseBattery=false}}
   }
  }
    }
}
'''

def wallpaperpage(s):
    if 'YEMI-Shell: no wallpaper engine or Workshop' in s: return s
    return WALLPAPER_PAGE
patch('ui/settings/pages/WallpaperPage.qml', wallpaperpage)

def wallpapercatalog(s):
    import json
    d = json.loads(s)
    row = next(r for r in d if isinstance(r, dict) and r.get('id') == 'wallpaper')
    keywords = 'background pictures photos video desktop colors dynamic favorites'
    terms = [
        'Dynamic Wallpapers', 'Your Photos', 'Favorites', 'YEMI SHELL Collections', 'Videos', 'Colors',
        'Choose Wallpaper', 'Options…', 'Search', 'Add Folder…', 'Refresh', 'Folders & displays', 'Remove',
        'Appearance', 'Picture position', 'Transition', 'Background Color', 'Dim', 'Thumbnail size',
        'Show filenames', 'Animated wallpaper performance', 'Play animated wallpapers', 'Pause videos on battery',
    ]
    if row.get('keywords') == keywords and row.get('terms') == terms:
        return s
    row['keywords'] = keywords
    row['terms'] = terms
    return json.dumps(d, indent=1, ensure_ascii=False) + '\n'
patch('settingsapp/catalog.json', wallpapercatalog)

def qidepstrim(s):
    if 'WallpaperEngine' not in s and 'WallpaperVideo' not in s: return s
    old = ("BRIDGED = {'WallpaperSettings', 'WallpaperLibrary', 'WallpaperEngine', 'WallpaperVideo',\n"
           "           'BluetoothState'")
    new = ("BRIDGED = {'WallpaperSettings', 'WallpaperLibrary',\n"
           "           'BluetoothState'")
    assert s.count(old) == 1, 'BRIDGED wallpaper engine'
    return s.replace(old, new)
patch('tools/qi-deps.py', qidepstrim)

def sourcesnowallpaperengine(s):
    drop = set(WALLPAPER_ENGINE)
    out = []
    for line in s.splitlines(keepends=True):
        nl = '\n' if line.endswith('\n') else ''
        body = line[:-1] if nl else line
        toks = body.split(' ')
        out.append(' '.join(t for t in toks if t not in drop) + nl)
    return ''.join(out)
patch('SOURCES.txt', sourcesnowallpaperengine)

# Wallpaper engine phrases no active file uses any more: removed from the translation files on import.
WALLPAPER_ENGINE_PHRASES = (
    "15 seconds", "Abstract", "Add to playlist", "Allow internet access", "Apply to all displays", "Audio reactive",
    "Auto mute", "Change wallpaper", "Connecting to Steam…", "Customize", "Disabled effects (IDs, comma separated)", "Download & Apply",
    "Dual 3840 x 1080", "Effects & interaction", "Empty project file", "Engine installation failed", "Everyone", "Fantasy",
    "Favorites only", "Filters", "First frame timed out", "Frame interval (95%)", "Frame storage", "Hidden layers (IDs, comma separated)",
    "Incomplete metadata", "Install dependency", "Landscape", "Library", "Loading wallpaper…", "Mature",
    "Missing dependency", "Missing project file", "Mouse interaction", "Nature", "Not a Wallpaper Engine item", "Open Steam to connect to the Workshop.",
    "Particles", "Pause videos in full screen", "Pause videos when maximized", "Playback", "Playback diagnostics", "Playlist",
    "Preparing Wallpaper Engine…", "Preparing optimized wallpaper…", "Preview unavailable", "Questionable", "Random order", "Rating",
    "Relaxing", "Remove from playlist", "Render scale", "Renderer stopped", "Replace & Remove", "Scene",
    "Shuffle", "Stalls", "Static preview", "Steam did not confirm removal", "Steam is using AppID %1. Wallpaper Engine requires 431960.", "Steam unavailable",
    "Steam will remove its files. Presets that depend on this wallpaper may stop working.", "Subscribe", "Subscribe & Apply", "Subscribed", "Technology", "This wallpaper is in use. A built-in landscape will replace it on affected screens when Steam removes it.",
    "Top rated", "Trending", "Unsubscribe", "Unsubscribe from this wallpaper?", "Unsubscribed. Steam manages file removal.", "Use All Displays Settings",
    "Use preview", "Vehicle", "Video frame rate", "Video resolution", "Wallpaper details", "Wallpaper properties",
    "Web", "Workshop",
)
def wallpaperi18n(s):
    import json
    drop = set(WALLPAPER_ENGINE_PHRASES)
    key_re = re.compile(r'^\s*("(?:[^"\\]|\\.)*")\s*:')
    kept = []
    changed = False
    for line in s.splitlines(keepends=True):
        m = key_re.match(line)
        if m:
            try: key = json.loads(m.group(1))
            except Exception: key = None
            if key in drop:
                changed = True
                continue
        kept.append(line)
    if not changed:
        return s
    entries = []
    for i, line in enumerate(kept):
        body = line[:-1] if line.endswith('\n') else line
        if key_re.match(line) and re.match(r'^\s*"(?:[^"\\]|\\.)*"\s*:\s*"(?:[^"\\]|\\.)*"\s*,?\s*$', body):
            entries.append(i)
    for n, i in enumerate(entries):
        line = kept[i]
        nl = '\n' if line.endswith('\n') else ''
        body = re.sub(r',\s*$', '', line[:-1] if nl else line)
        if n < len(entries) - 1:
            body += ','
        kept[i] = body + nl
    out = ''.join(kept)
    json.loads(out)
    return out
for _lang in ('en', 'es', 'fr', 'pt_BR'):
    patch('assets/i18n/%s.json' % _lang, wallpaperi18n)

# (kept last, so every change above is checked)
if fails:
    print('FAILED:\n  ' + '\n  '.join(fails)); sys.exit(1)
