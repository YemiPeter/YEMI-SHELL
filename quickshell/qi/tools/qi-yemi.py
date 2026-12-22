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
    if 'YEMI-Shell: notch first' not in s:
        # Quickintosh defaults to rosa's island; YEMI-Shell starts with their own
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

def themefrost(s):
    # Frosted glass (Flags.glassFrost, the owner's reference): qi/yemi/frost.js gives the dials (no
    # lens, no colour fringes, softer blur, thin rim; light or dark by the appearance mode). A value
    # set for one element in Settings still wins; frost replaces the "All" defaults.
    if 'YEMI-Shell: frosted glass' not in s:
        s = add_import(s, 'import "../yemi/frost.js" as Frost')
        s, n = re.subn(r'(            if\(legacyElement && all\[legacyElement\] && all\[legacyElement\]\[key\]!==undefined\)return all\[legacyElement\]\[key\]\n)',
            r'\1            /* YEMI-Shell: frosted glass */ if (QsSingletons.Flags.glassFrost) { const fv = Frost.value(key, root.isDark); if (fv !== undefined) return fv }\n', s, count=1)
        assert n == 1, 'glassValue legacy line not found'
        s, n = re.subn(r'(    function glassValue\(element, key\) \{\n)',
            r'\1        if (QsSingletons.Flags.glassFrost && !ShellConfig.options.appearance.glassElements) { const f0 = Frost.value(key, root.isDark); if (f0 !== undefined) return f0 }\n', s, count=1)
        assert n == 1, 'glassValue not found'
        s, n = re.subn(r'(    function glassTintFor\(element\) \{\n        var a = root\.glassValue\(element, "tintAlpha"\)\n)        return root\.isLight \? Qt\.rgba\(1, 1, 1, a\) : Qt\.rgba\(0, 0, 0, a\)\n',
            r'\1        if (QsSingletons.Flags.glassFrost) { const t = Frost.tint(root.isDark, a); return Qt.rgba(t.r, t.g, t.b, t.a) } // YEMI-Shell: white frost unless dark\n        return root.isLight ? Qt.rgba(1, 1, 1, a) : Qt.rgba(0, 0, 0, a)\n', s, count=1)
        assert n == 1, 'glassTintFor not found'
    return s

def settingsglasschoice(s):
    # The Appearance "Liquid Glass" choice gets Frosted (the owner's reference) first.
    if 'YEMI-Shell: frosted choice' not in s and 'YEMI-Shell: compositor glass' not in s:
        s = add_import(s, 'import "../../singletons" as QsSingletons')
        s, n = re.subn(r"choice\('Liquid Glass',\[I18n\.tr\('Clear','material'\),'Tinted','Transparent'\],Theme\.glassValue\('\*','tintAlpha'\)>\.45 \? 1:0,'glass-look'\)",
            "choice('Glass',['Frosted',I18n.tr('Clear','material'),'Tinted'],QsSingletons.Flags.glassFrost ? 0:Theme.glassValue('*','tintAlpha')>.45 ? 2:1,'glass-look') /* YEMI-Shell: frosted choice */", s, count=1)
        assert n == 1, 'Liquid Glass choice not found'
        s, n = re.subn(r"  if\(name==='glass-look'\)\{Theme\.setGlassParam\('\*','tintAlpha',value===0 \? \.12:\.62\);return\}",
            "  if(name==='glass-look'){QsSingletons.Flags.glassFrost=value===0;if(value>0)Theme.setGlassParam('*','tintAlpha',value===1 ? .12:.62);return}", s, count=1)
        assert n == 1, 'glass-look action not found'
    return s

patch('services/Theme.qml', theme)
patch('services/Theme.qml', themefrost)
patch('settingsapp/SettingsContent.qml', settingsglasschoice)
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
            '// YEMI-Shell: pages shown. Quickintosh style (Flags.barStyle): all of theirs, like upstream when\n'
            ' // Quickintosh is the active desktop. Pill and island styles: SETTINGS_PAGES (qi/tools/qi-yemi.py).\n'
            ' readonly property bool allPages:QsSingletons.Flags.barStyle==="quickintosh"\n'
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
        s, n = re.subn(r"result\.push\(card\('Quickintosh',\[\n    info\('Desktop','Quickintosh'\),\n    button\('Configuration folder','Open…','folder',\{target:Quickshell\.env\('HOME'\)\+'/\.config/quickintosh'\}\)",
            "result.push(card('YEMI-Shell',[ // YEMI-Shell: About\n    info('Desktop','YEMI-Shell (with parts of Quickintosh, GPL-3.0)'),\n    button('Configuration folder','Open…','folder',{target:Quickshell.shellDir})", s, count=1)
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
            "# YEMI-Shell: allowed requests. In the Quickintosh desktop style everything, like upstream when\n"
            "# Quickintosh is the active desktop. In the pill and island styles only what their pages need;\n"
            "# the rest (Hyprland options and rules, keybinds, autostart, Flatpak, printers, updates, cloud)\n"
            "# is refused.\n"
            "YEMI_QUERIES = " + repr(set(SETTINGS_QUERIES)) + "\n"
            "YEMI_ACTIONS = " + repr(set(SETTINGS_ACTIONS)) + "\n"
            "def yemi_full():\n"
            "    path = Path(os.environ.get('XDG_STATE_HOME', HOME / '.local/state')) / 'quickshell/flags.json'\n"
            "    try:\n"
            "        return json.loads(path.read_text()).get('barStyle') == 'quickintosh'\n"
            "    except (OSError, ValueError, AttributeError):\n"
            "        return False\n", s, count=1)
        assert n == 1, 'OUTPUT lock not found'
        s, n = re.subn(r"(def query\(page, args=None\):\n)",
            r"\1    if page not in YEMI_QUERIES and not yemi_full():\n        raise ValueError('This page is available in the Quickintosh desktop style.')\n", s, count=1)
        assert n == 1, 'query() not found'
        s, n = re.subn(r"    active = read\(Path\(os\.environ\.get\('RICE_SHELL_STATE_DIR'.*?\n    if name != 'runtime-restore' and active != 'quickintosh':\n        raise RuntimeError\([^\n]*\)\n",
            "    if name not in YEMI_ACTIONS and not yemi_full():\n        raise RuntimeError('Switch to the Quickintosh desktop style to change this setting.')\n", s, count=1, flags=re.S)
        assert n == 1, 'action gate not found'
    return s

def audioapps(s):
    if 'YEMI-Shell: no Quickintosh logo' not in s:
        s, n = re.subn(r'readonly property string shellIcon: Quickshell\.shellPath\("qi/assets/branding/quickintosh\.png"\)',
            'readonly property string shellIcon: "" // YEMI-Shell: no Quickintosh logo bundled', s, count=1)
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
            r'''\1    // YEMI-Shell: island kind. Which island the island and Mac styles show (Flags.islandKind): the first island or rosa.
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
                model: ["Pill", "Island", "Quickintosh"]
                currentIndex: Math.max(0, ["pill", "island", "quickintosh"].indexOf(QsSingletons.Flags.barStyle))
                onActivated: index => QsSingletons.Flags.barStyle = ["pill", "island", "quickintosh"][index]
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

def systemtray(s):
    # The menu bar has its own Wi-Fi and Bluetooth menus; nm-applet's and blueman's tray icons doubled them.
    if 'TrayFilter' not in s:
        s, n = re.subn(r"\.filter\(item=>!/kde\.\?connect/i\.test\(\[item\.id,item\.title,item\.iconName\]\.join\(' '\)\)\)",
            ".filter(item=>!TrayFilter.hidden(item)) /* YEMI-Shell: also leaves out nm-applet and blueman (yemi/TrayFilter.js) */", s, count=1)
        assert n == 1, 'tray filter not found'
        s = add_import(s, 'import "../../../../yemi/TrayFilter.js" as TrayFilter')
    return s

IDLE_LIFE = (
    '            // YEMI-Shell: idle life (qi/yemi/idle): clock and date, glances, eyes, breathing, light sweep\n'
    '            YemiIdle.IdleLife {\n'
    '                id: yemiIdle\n'
    '                anchors.fill: parent\n'
    '                z: 5\n'
    '                active: QsSingletons.Flags.idleLife && win.presentationWanted\n'
    '                    && (win.hub.kind === "" || win.hub.kind === "clock") && win.hub.leftKind === ""\n'
    '                    && !win.wide && !win.seeking && !win.asleep && !win.dashboardRequested && !win.dashboardCover\n'
    '                    && !win.hub.miniMedia && !pill.compactMedia && !pill.newEvent\n'
    '                pillH: stage.pillH\n'
    '                fontFamily: QsSingletons.Theme.font // the pill bar font; rosa keeps its own small size\n'
    '                glyphFamily: Fonts.glyph\n'
    '                options: ({ face: QsSingletons.Flags.idleFace, dateEveryMin: QsSingletons.Flags.idleDateEvery,\n'
    '                            glance: QsSingletons.Flags.idleGlance, breathe: QsSingletons.Flags.idleBreathe,\n'
    '                            sweep: QsSingletons.Flags.idleSweep, clock24: QsSingletons.Flags.idleClock24 })\n'
    '                // a workspace switch rolls the number in (the rosa workspace dots stay off)\n'
    '                workspace: Hyprland.monitorFor(win.modelData)?.activeWorkspace?.id ?? null\n'
    '                glances: (Weather.ready ? [{ key: "weather", glyph: Weather.glyph, color: Weather.tint,\n'
    '                              text: Math.round(Weather.temp) + "° " + Weather.text }] : [])\n'
    '                    .concat(Power.present ? [{ key: "battery", glyph: Power.glyph, color: Power.low ? "#ff6b6b" : "#7be08f",\n'
    '                              text: Power.percent + "%" + (Power.charging ? " · charging" : Power.plugged ? " · plugged in" : Power.timeLabel ? " · " + Power.timeLabel : "") }] : [])\n'
    '                charging: Power.charging\n'
    '                batteryPercent: Power.present ? Power.percent : -1\n'
    '            }\n\n')

def islandwindowidle(s):
    # The resting island showed a still black pill (its clock source is off upstream). YEMI's idle
    # life draws inside it and sizes it, the pill breathes, and Flags.idleSleep uses rosa's own doze.
    if 'YemiIdle.IdleLife' not in s:
        s = add_import(s, 'import "../../yemi/idle" as YemiIdle')
        s = add_import(s, 'import "../../../singletons" as QsSingletons')
        s, n = re.subn(r'(            IslandRim \{\n                visible:win\.wideKind!=="media" && !pill\.newEvent\n)', IDLE_LIFE.replace('\\', '\\\\') + r'\1', s, count=1)
        assert n == 1, 'IslandRim in surface not found'
        s, n = re.subn(r'(        target: )(hiddenEventReveal\.blank \? IslandConfig\.s\("pillMin"\):)', r'\1yemiIdle.shown ? yemiIdle.wantWidth : \2', s, count=1)
        assert n == 1, 'pillWidth target not found'
        s, n = re.subn(r'(               \* \(1 \+ 0\.016 \* voice\.value\)\n)', r'\1               * yemiIdle.breath /* YEMI-Shell: idle breathing */\n', s, count=1)
        assert n == 1, 'stage scale not found'
        s, n = re.subn(r'(    readonly property bool restful:\n        )IslandConfig\.s\("sleep"\) && win\.hub\.kind === "clock"',
            r'\1(IslandConfig.s("sleep") || QsSingletons.Flags.idleSleep) && (win.hub.kind === "clock" || win.hub.kind === "")', s, count=1)
        assert n == 1, 'restful not found'
        s, n = re.subn(r'        interval: IslandConfig\.s\("sleepSec"\) \* 1000\n',
            '        interval: QsSingletons.Flags.idleSleep ? QsSingletons.Flags.idleSleepAfter * 1000 : IslandConfig.s("sleepSec") * 1000 /* YEMI-Shell */\n', s, count=1)
        assert n == 1, 'sleep timer not found'
    return s

def islandconfigdefaults(s):
    # YEMI-Shell default: the notification comet on. (Workspace dots stay off: a switch rolls the number into the island.)
    if 'YEMI-Shell: comet on' not in s:
        s, n = re.subn(r'comet:(\s*)\{ type: "bool", def: false \}', r'comet:\1{ type: "bool", def: true /* YEMI-Shell: comet on */ }', s, count=1)
        assert n == 1, 'comet default not found'
    if 'YEMI-Shell: no idle reflection' not in s:
        # the owner does not want the reflection on the resting island: sheen and glint off
        s, n = re.subn(r'sheen:(\s*)\{ type: "bool", def: true \}', r'sheen:\1{ type: "bool", def: false /* YEMI-Shell: no idle reflection */ }', s, count=1)
        assert n == 1, 'sheen default not found'
        s, n = re.subn(r'glint:(\s*)\{ type: "bool", def: true \}', r'glint:\1{ type: "bool", def: false }', s, count=1)
        assert n == 1, 'glint default not found'
    return s

IDLE_SECTION = """    // YEMI-Shell: idle animations. What the resting island does (Flags.idle*, qi/yemi/idle; rosa's own effects below).
    ContentSection {
        title: I18n.tr("Idle animations")
        ConfigSwitch {
            objectName: "yemiIdleLife"
            text: I18n.tr("Animate the island at rest")
            checked: QsSingletons.Flags.idleLife
            onToggled: value => QsSingletons.Flags.idleLife = value
        }
        RowLayout {
            Layout.fillWidth: true
            enabled: QsSingletons.Flags.idleLife
            Text { Layout.fillWidth: true; text: I18n.tr("Face"); color: Theme.textPrimary; font.pixelSize: 13 }
            TahoeCombo {
                objectName: "yemiIdleFace"
                model: [I18n.tr("Time and date"), I18n.tr("Clock, eyes peek out"), I18n.tr("Clock"), I18n.tr("Eyes")]
                currentIndex: Math.max(0, ["datetime", "mix", "clock", "eyes"].indexOf(QsSingletons.Flags.idleFace))
                onActivated: index => QsSingletons.Flags.idleFace = ["datetime", "mix", "clock", "eyes"][index]
            }
        }
        RowLayout {
            Layout.fillWidth: true
            enabled: QsSingletons.Flags.idleLife
            Text { Layout.fillWidth: true; text: I18n.tr("Show the date"); color: Theme.textPrimary; font.pixelSize: 13 }
            TahoeCombo {
                objectName: "yemiIdleDate"
                readonly property var values: [0, 1, 5, 15, 60]
                model: [I18n.tr("Never"), I18n.tr("Every minute"), I18n.tr("Every 5 minutes"), I18n.tr("Every 15 minutes"), I18n.tr("Every hour")]
                currentIndex: Math.max(0, values.indexOf(QsSingletons.Flags.idleDateEvery))
                onActivated: index => QsSingletons.Flags.idleDateEvery = values[index]
            }
        }
        Repeater {
            model: [
                { key: "idleClock24", label: I18n.tr("24-hour time") },
                { key: "idleGlance", label: I18n.tr("Weather and battery glances") },
                { key: "idleBreathe", label: I18n.tr("Breathing") },
                { key: "idleSweep", label: I18n.tr("Light sweep") },
                { key: "idleSleep", label: I18n.tr("Sleep after 3 minutes at rest") }
            ]
            delegate: ConfigSwitch {
                required property var modelData
                enabled: QsSingletons.Flags.idleLife
                text: modelData.label
                checked: QsSingletons.Flags[modelData.key]
                onToggled: value => QsSingletons.Flags[modelData.key] = value
            }
        }
        Repeater {
            model: [
                { key: "magnet", label: I18n.tr("Stretch toward the pointer") },
                { key: "comet", label: I18n.tr("Notification drop") },
                { key: "sparks", label: I18n.tr("Sparkles on new events") }
            ]
            delegate: ConfigSwitch {
                required property var modelData
                text: modelData.label
                checked: Rosa.IslandConfig.s(modelData.key)
                onToggled: function(value) { Rosa.IslandConfig.setStyle(modelData.key, value) }
            }
        }
    }

"""

def rosapageidle(s):
    if 'YEMI-Shell: idle animations' not in s:
        s, n = re.subn(r'(    readonly property var settingsHost:QsWindow\.window\n)', lambda m: IDLE_SECTION + m.group(1), s, count=1)
        assert n == 1, 'RosaPage settingsHost not found'
    return s

def islandwindowglass(s):
    # Frosted glass (Flags.islandGlass, the island's glass switch): the body is see-through and
    # Hyprland blurs what is behind it (hypr/modules/shell-layers.lua, namespace qs-island). The drop
    # shadow is off with glass, or the blur would frost it into a halo.
    if 'YEMI-Shell: frosted glass' not in s:
        s, n = re.subn(r'(    readonly property color bodyColor:\n        )(\(win\.droppyCompact \|\| IslandConfig\.s\("black"\)\) \? Qt\.rgba\(0, 0, 0, 1\) : Colors\.bg)\n',
            r'\1Colors.alpha(\2, QsSingletons.Flags.islandGlass ? 0.55 : 1) /* YEMI-Shell: frosted glass */\n', s, count=1)
        assert n == 1, 'bodyColor not found'
        s, n = re.subn(r'(                layer\.enabled: IslandConfig\.s\("shadow"\))\n', r'\1 && !QsSingletons.Flags.islandGlass\n', s, count=1)
        assert n == 1, 'plate shadow not found'
        # rosa sets the fill's alpha outright (Colors.alpha), which would drop the glass: keep it
        s, n = re.subn(r'color: Colors\.alpha\(win\.bodyColor, IslandConfig\.s\("fill"\) / 100\)',
            'color: Colors.alpha(win.bodyColor, IslandConfig.s("fill") / 100 * win.bodyColor.a)', s)
        assert n == 3, 'body fills: %d' % n
    if 'goo") && !QsSingletons.Flags.islandGlass' not in s:
        # rosa's goo (blobs that melt together) thresholds the body's alpha, which makes glass solid:
        # with glass the body is drawn as a plain shape instead
        s, n = re.subn(r'IslandConfig\.s\("goo"\)', '(IslandConfig.s("goo") && !QsSingletons.Flags.islandGlass)', s)
        assert n >= 5, 'goo uses: %d' % n
    return s

def islandwindowmorph(s):
    # One body, like the owner's pill: (1) rosa's own resting content fades out while the idle life
    # shows (it was drawn under the eyes and the time, and showed through); (2) the resting pill fades
    # out while a section grows out of it (the dashboard is its own window, so the pill stayed behind
    # it and showed through the glass).
    if 'YEMI-Shell: one body' not in s:
        s, n = re.subn(r'(                    opacity: win\.bigMotion && !win\.seeking \? pill\.bigFade\n                           : win\.wide \|\| win\.seeking \? 0 : 1)\n',
            r'                    // YEMI-Shell: one body: fades out under the idle life\n                    opacity: (1 - yemiIdle.cover) * (win.bigMotion && !win.seeking ? pill.bigFade\n                           : win.wide || win.seeking ? 0 : 1)\n', s, count=1)
        assert n == 1, 'pill opacity not found'
        s, n = re.subn(r'(        opacity: win\.presentationProgress \* birth\.value \* Math\.min\(1,idleVisibility\.progress\*4\) \* 1)\n',
            r'\1 * (1 - win.yemiSectionOpen) /* YEMI-Shell: one body: no resting pill behind an open section */\n', s, count=1)
        assert n == 1, 'stage opacity not found'
        s, n = re.subn(r'(    property bool dashboardRequested: false\n)',
            r'\1    // YEMI-Shell: one body: 1 while a section (the dashboard) is open over the island, eased\n'
            r'    property real yemiSectionOpen: win.dashboardCover ? 1 : 0\n'
            r'    Behavior on yemiSectionOpen { NumberAnimation { duration: 160; easing.type: Easing.OutCubic } }\n', s, count=1)
        assert n == 1, 'dashboardRequested not found'
    return s

def controlgallery(s):
    if 'YEMI-Shell: no maximumSize' not in s:
        s, n = re.subn(r'                maximumSize: Qt\.size\(820, 600\)\n', '                // YEMI-Shell: no maximumSize (PanelWindow has none in this Quickshell)\n', s, count=1)
        assert n == 1, 'ControlGallery maximumSize not found'
    return s

def networkmanager(s):
    if 'YEMI-Shell: listed' not in s:
        s, n = re.subn(r'(    readonly property string emptyMessage: \{\n        const pt = I18n\.lang === "pt_BR"\n)',
            r'''    // YEMI-Shell: listed. Until the first network list arrives (nmcli takes a few seconds),
    // say "Scanning…" instead of "No networks found" or "Wi-Fi off".
    property bool listed: false
\1        if (!simulating && !listed) return pt ? "Procurando redes…" : "Scanning…"
''', s, count=1)
        assert n == 1, 'emptyMessage not found'
        s, n = re.subn(r'(                var PLACEHOLDER = "STRWHICHHOPEFULLYWONTBEUSED"\n)', r'                root.listed = true\n\1', s, count=1)
        assert n == 1, 'network list parse not found'
    return s

patch('rosa/overlays/Island.qml', rosaislandipc)
FREEDESKTOP = 'file:///usr/share/sounds/freedesktop/stereo/'

def notificationaudio(s):
    if 'YEMI-Shell: freedesktop' not in s:
        s, n = re.subn(r" readonly property var names:\['Rebound','Glass','Ping','Custom File'\]",
            " // YEMI-Shell: freedesktop tones (sound-theme-freedesktop). Their Rebound, Glass and Ping are\n"
            " // Apple's sounds, not ours to publish; the keys stay so saved choices keep working.\n"
            " readonly property var names:['Message','Bell','Complete','Custom File']\n"
            " readonly property var files:({rebound:'message.oga',glass:'bell.oga',ping:'complete.oga'})", s, count=1)
        assert n == 1, 'tone names not found'
        s, n = re.subn(r"readonly property url selectedSource:preferences\.sound==='custom' \? preferences\.soundFile:\(Quickshell\.shellDir \+ \"/qi\"\)\+'/notification-sounds/assets/'\+\(keys\.includes\(preferences\.sound\) \? preferences\.sound:'rebound'\)\+'\.wav'",
            "readonly property url selectedSource:preferences.sound==='custom' ? preferences.soundFile:'" + FREEDESKTOP + "'+(files[preferences.sound] || files.rebound)", s, count=1)
        assert n == 1, 'selectedSource not found'
        # .oga plays through MediaPlayer (SoundEffect reads only WAV)
        s, n = re.subn(r"  if\(preferences\.sound==='custom'\)\{\n   player\.source=selectedSource", "  if(true){ // YEMI-Shell: freedesktop .oga tones play through MediaPlayer\n   player.source=selectedSource", s, count=1)
        assert n == 1, 'custom branch not found'
        s, n = re.subn(r"id:effect;source:root\.preferences\.sound==='custom' \? '':root\.selectedSource", "id:effect;source:'' /* YEMI-Shell: unused, MediaPlayer plays every tone */", s, count=1)
        assert n == 1, 'SoundEffect source not found'
    return s

def incomingringtone(s):
    if 'YEMI-Shell: freedesktop' not in s:
        s, n = re.subn(r":\(Quickshell\.shellDir \+ \"/qi\"\)\+'/rosa/ringtones/'\+\(preferences\.callRingtone==='reflection' \? 'reflection':'opening'\)\+'\.m4r'",
            ":'" + FREEDESKTOP + "phone-incoming-call.oga' /* YEMI-Shell: freedesktop ringtone; rosa's are Apple's */", s, count=1)
        assert n == 1, 'ringtone source not found'
    return s

patch('services/NetworkManager.qml', networkmanager)
patch('services/NotificationAudio.qml', notificationaudio)
patch('rosa/services/IncomingRingtone.qml', incomingringtone)
def trashconfirm(s):
    if 'yemi/trash-full.svg' not in s:
        s, n = re.subn(r"'/assets/icons_desktop/MacTahoe-light/places/scalable/user-trash-full\.svg'", "'/assets/icons/yemi/trash-full.svg' /* YEMI-Shell: no MacTahoe icons */", s, count=1)
        assert n == 1, 'trash icon not found'
    return s

patch('ui/topbar/statusarea/controlcenter/ControlGallery.qml', controlgallery)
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
patch('rosa/overlays/IslandWindow.qml', islandwindowidle)
patch('rosa/overlays/IslandWindow.qml', islandwindowglass)
patch('rosa/overlays/IslandWindow.qml', islandwindowmorph)
patch('rosa/services/IslandConfig.qml', islandconfigdefaults)
patch('ui/topbar/statusarea/systemtray/SystemTray.qml', systemtray)
patch('ui/settings/pages/RosaPage.qml', rosapage)
patch('ui/settings/pages/RosaPage.qml', rosapageidle)
patch('rosa/services/Islandd.qml', islanddpath)
patch('rosa/services/Sys.qml', islanddpath)
# --- Glass done by Hyprland (Flags.qiGlass*; qi/yemi/CompositorGlass.qml, qi/yemi/edge) ---------
# Quickintosh's own glass captures the screen behind each panel; that capture is what killed the
# shell (2026-12-21), so it stays off. Its "compositor blur" path is used instead: every panel paints
# a plain see-through fill and Hyprland blurs behind it (layer rules sent live by CompositorGlass).

def compositorglasstheme(s):
    if 'YEMI-Shell: compositor glass' not in s:
        s, n = re.subn(r'    readonly property bool plainSurfaces: root\.compositorBlur \|\| root\.gameMode \|\| !RenderingState\.glassEnabled\n',
            '    // YEMI-Shell: compositor glass. Panels paint a plain see-through fill and Hyprland blurs\n'
            '    // behind it (qi/yemi/CompositorGlass.qml); their screen-capture glass is never used.\n'
            '    readonly property bool plainSurfaces: true\n', s, count=1)
        assert n == 1, 'plainSurfaces not found'
        s, n = re.subn(r'(    function surfaceFor\(element\) \{\n)        var a = root\.gameMode \? 0\.55 : root\.glassValue\(element, "surfaceAlpha"\)\n',
            r'\1        var a = Math.max(0.1, Math.min(1, Number(QsSingletons.Flags.qiGlassOpacity) || 0.45)) // YEMI-Shell: compositor glass opacity\n', s, count=1)
        assert n == 1, 'surfaceFor not found'
    return s

EDGE_IMPORT = 'import "../../yemi/edge" as Edge'

def boxglassedge(s):
    # The lit glass edge (liquid-glass's ChromeEdge) on every plain glass box: panels glow faintly
    # at rest, small controls only on hover.
    if 'YEMI-Shell: glass edge' not in s:
        s = add_import(s, EDGE_IMPORT)
        assert s.rstrip().endswith('}'), 'BoxGlass end not found'
        s = s.rstrip()[:-1] + ('    // YEMI-Shell: glass edge (Flags.qiGlassEdge)\n'
            '    Edge.EdgeLight {\n'
            '        radius: Math.min(box.radius, Math.min(width, height) / 2)\n'
            '        dark: !Theme.isLight\n'
            '        restIntensity: Math.min(width, height) >= 120 ? 0.35 : 0\n'
            '        active: Theme.plainSurfaces && Theme.themed(box)\n'
            '    }\n}\n')
    return s

def dockedge(radius):
    def fn(s):
        if 'YEMI-Shell: glass edge' not in s:
            s = add_import(s, 'import "../yemi/edge" as Edge')
            old = "Theme.surfaceFor('dock')"
            i = s.find(old); assert i >= 0, 'dock fill not found'
            j = s.find('}', i); assert j > 0
            s = s[:j] + ";Edge.EdgeLight{radius:%d;dark:!Theme.isLight;restIntensity:0.32} /* YEMI-Shell: glass edge */" % radius + s[j:]
        return s
    return fn

def settingscompositorglass(s):
    # Appearance: Glass (Frosted / Clear), Glass Opacity, Frost Strength, Glass Edge Light. This row
    # set replaces the YEMI-Shell: frosted choice (Quickintosh's shader looks need the screen capture).
    if 'YEMI-Shell: compositor glass' not in s:
        s, n = re.subn(r"choice\('Glass',\['Frosted',I18n\.tr\('Clear','material'\),'Tinted'\],[^\n]*?'glass-look'\) /\* YEMI-Shell: frosted choice \*/",
            "choice('Glass',['Frosted',I18n.tr('Clear','material')],QsSingletons.Flags.qiGlassMode==='clear' ? 1:0,'yemi-glass') /* YEMI-Shell: compositor glass (replaces the frosted choice) */,\n"
            "    row('Glass Opacity','slider',{minimum:.1,maximum:1,step:.05,number:Number(QsSingletons.Flags.qiGlassOpacity),value:Math.round(QsSingletons.Flags.qiGlassOpacity*100)+'%',action:'yemi-glass-opacity'}),\n"
            "    row('Frost Strength','slider',{minimum:1,maximum:20,step:1,number:Number(QsSingletons.Flags.qiGlassFrost),value:String(QsSingletons.Flags.qiGlassFrost),available:QsSingletons.Flags.qiGlassMode!=='clear',action:'yemi-glass-frost'}),\n"
            "    toggle('Glass Edge Light',QsSingletons.Flags.qiGlassEdge,'yemi-glass-edge')", s, count=1)
        assert n == 1, 'frosted Glass choice not found'
        s, n = re.subn(r"(  if\(name==='glass-look'\))",
            "  if(name==='yemi-glass'){QsSingletons.Flags.qiGlassMode=value===1 ? 'clear':'frosted';return} // YEMI-Shell: compositor glass\n"
            "  if(name==='yemi-glass-opacity'){QsSingletons.Flags.qiGlassOpacity=Math.max(.1,Math.min(1,Math.round(Number(value)*20)/20));return}\n"
            "  if(name==='yemi-glass-frost'){QsSingletons.Flags.qiGlassFrost=Math.max(1,Math.min(20,Math.round(Number(value))));return}\n"
            "  if(name==='yemi-glass-edge'){QsSingletons.Flags.qiGlassEdge=!!value;return}\n"
            r"\1", s, count=1)
        assert n == 1, 'glass-look action not found'
    return s

patch('services/Theme.qml', compositorglasstheme)
patch('components/glass/BoxGlass.qml', boxglassedge)
patch('tahoedock/TahoeDockSurface.qml', dockedge(24))
patch('tahoedock/DockStack.qml', dockedge(22))
patch('settingsapp/SettingsContent.qml', settingscompositorglass)

def topbarglass(s):
    # The owner (2026-12-22): the menu bar gets a glass body too (upstream it is fully transparent):
    # the same see-through fill as the panels (Flags.qiGlassOpacity) blurred by Hyprland, and a
    # faint hairline along its bottom edge.
    if 'YEMI-Shell: glass bar' not in s:
        s, n = re.subn(r'    readonly property color themeBackground: "transparent"\n',
            '    readonly property color themeBackground: Theme.surfaceFor("menubar") // YEMI-Shell: glass bar\n', s, count=1)
        assert n == 1, 'themeBackground not found'
        s, n = re.subn(r'(    implicitHeight: themeHeight\n    color:          themeBackground\n)',
            r'\1    Rectangle { anchors.left: parent.left; anchors.right: parent.right; anchors.bottom: parent.bottom; height: 1; color: Theme.isLight ? "#14000000" : "#1affffff" } // YEMI-Shell: glass bar hairline\n', s, count=1)
        assert n == 1, 'TopBar color line not found'
    return s

patch('ui/topbar/TopBar.qml', topbarglass)

if fails:
    print('FAILED:\n  ' + '\n  '.join(fails)); sys.exit(1)
