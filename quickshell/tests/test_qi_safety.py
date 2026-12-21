"""The Quickintosh layer (quickshell/qi) must not change the live desktop by itself.

Upstream, its Theme sends blur rules to Hyprland (`hyprctl eval`) and rewrites
GTK/icon theme settings whenever it loads. YEMI-Shell keeps all of that off with
one switch, checked here without running anything (a runtime test would reach
the owner's real Hyprland).
"""
import os
import re
import unittest

QI = os.path.join(os.path.dirname(__file__), "..", "qi")


class QiSafety(unittest.TestCase):
    def test_theme_never_touches_compositor_or_system(self):
        text = open(os.path.join(QI, "services", "Theme.qml"), encoding="utf-8").read()
        self.assertIn("readonly property bool applyToCompositor: false", text)
        self.assertNotRegex(text, r"property bool applyToCompositor:\s*true")
        # every hyprctl/system call in Theme sits behind that switch
        for fn in ("sync", "applySystem", "migrate"):
            body = re.search(r"function %s\(\)\s*\{\s*([^\n]*)" % fn, text)
            self.assertIsNotNone(body, fn)
            self.assertIn("if (!root.applyToCompositor)", body.group(1) + text[body.end():body.end() + 60], fn)

    def test_settings_live_in_the_shells_state_folder(self):
        text = open(os.path.join(QI, "services", "ShellConfig.qml"), encoding="utf-8").read()
        self.assertNotIn('"/.config/quickintosh', text)
        self.assertIn('"/island-config.json"', text)


    def test_no_upstream_process_sampler(self):
        # Upstream samples processes every 3 s with a script we do not ship;
        # YEMI-Shell's own process service takes that job (phase 2).
        text = open(os.path.join(QI, "services", "ShellConfig.qml"), encoding="utf-8").read()
        self.assertNotIn('"/tools/energy-usage/sample-processes.sh"', text)


    # Commands that change Hyprland or system settings. Each file that has one is
    # reviewed and listed here with why it is safe; a new one fails this test
    # until someone reviews it.
    SYSTEM = re.compile(r"""hyprctl["']?,? *["']?(eval|keyword|reload|dispatch)|gsettings["']?,? *["']?set|dconf["']?,? *["']?write|sed -i"""
                        r"""|powerprofilesctl["']?,? *["']?set|Hyprland\.dispatch|flatpak["']?,? *["']?override|lpadmin|pkexec|sudo\b""")
    REVIEWED = {
        "services/Theme.qml": "behind applyToCompositor, which is off (test above)",
        "services/GameMode.qml": "runs only when the user switches game mode on or off",
        "services/ShellConfig.qml": "setPowerProfile() runs only when the user picks a profile (to be bridged to services/PowerProfiles)",
        "tahoedock/window_navigation.py": "focuses a notification's window, only when the user clicks the notification",
        # The Settings backend: changes go through action(), which refuses everything but the
        # audio actions (test_settings_backend_refuses_system_changes below).
        "settingsapp/backend.py": "action() refuses all but YEMI_ACTIONS (audio)",
        "settingsapp/compositor_policy.py": "reached only from backend.py action()/runtime, refused",
        "settingsapp/cursor_settings.py": "reached only from backend.py runtime, refused",
        "settingsapp/native_glass.py": "reached only from backend.py runtime, refused",
        "settingsapp/printing.py": "reached only from backend.py printer actions, refused",
        # Rosa's island and the Quickintosh shelf (2026-12-20).
        "services/BatteryHealthState.qml": "setChargeLimit() only when the user sets a limit; pkexec asks for the password",
        "services/WorkspaceOverviewState.qml": "focuses a workspace when the user clicks it",
        "island-shelf/WorkspaceIndicators.qml": "focuses a workspace when the user clicks it",
        "island-shelf/FloatingMusic.qml": "places its own window when the user opens it",
        "island-shelf/FloatingTray.qml": "places its own window when the user opens it",
        "island-shelf/TransformWindow.qml": "places its own window when the user opens it",
        "island-shelf/ensure_ring_shortcut.py": "never run: ShelfState's call is removed (test below)",
        "rosa/helpers/print/print-doctor.sh": "only from Printing.doctor(), which nothing calls; sudo -n never prompts",
        "rosa/overlays/Island.qml": "only reads a command name ('sudo' prefix), runs nothing",
        # The Quickintosh bar style (their whole desktop, 2026-12-20).
        "emoji/paste.py": "pastes the emoji the user picked",
        "services/GeneralState.qml": "edits an autostart .desktop file only when the user switches that login item",
        "quicklook/backend.py": "places the Quick Look window the user opened",
        "services/StageManagerState.qml": "focuses the window the user picks in Stage Manager",
        "tahoedock/TahoeDockSurface.qml": "unhides a window the user clicks in the dock (no-op without their window manager)",
        "tahoedock/special-toggle.sh": "toggles a special workspace when the user clicks a notification for a window in it",
        "ui/dock/Dock.qml": "focuses or launches what the user clicks in the dock",
        "ui/switcher/WindowSwitcher.qml": "focuses the window the user picks",
        "ui/topbar/statusarea/ScreenSharingIndicator.qml": "focuses the shared window when the user clicks the indicator",
        "ui/topbar/statusarea/ai/AiTools.qml": "commands from their AI assistant run only after the user approves each one; dangerous ones (sudo, userdel, passwd...) are blocked",
        "ui/topbar/statusarea/spotlight/SpotlightWindow.qml": "only checks whether a typed command starts with sudo",
        "yemi/QuickintoshRoot.qml": "hot corner 'sleep' (dpms off) and the power menu (power off, restart, log out) run only on the user's action and confirmation",
    }

    def test_system_commands_are_reviewed(self):
        found = {}
        for root, _, files in os.walk(QI):
            if os.sep + "tools" in root:
                continue
            for f in files:
                if not f.endswith((".qml", ".js", ".py", ".sh")):
                    continue
                path = os.path.join(root, f)
                if self.SYSTEM.search(open(path, encoding="utf-8", errors="replace").read()):
                    found[os.path.relpath(path, QI)] = True
        self.assertEqual(sorted(found), sorted(self.REVIEWED),
                         "a file with a system-changing command is not reviewed (or a reviewed one is gone)")

    def test_settings_backend_refuses_system_changes(self):
        # Their Settings backend can change Hyprland, keybinds, autostart, Flatpak, printers and
        # more. YEMI-Shell lets through only the audio actions of the pages it shows.
        import ast
        text = open(os.path.join(QI, "settingsapp", "backend.py"), encoding="utf-8").read()
        allowed = ast.literal_eval(re.search(r"^YEMI_ACTIONS = (.*)$", text, re.M).group(1))
        self.assertTrue(allowed and all(a.startswith("audio-") for a in allowed), allowed)
        queries = ast.literal_eval(re.search(r"^YEMI_QUERIES = (.*)$", text, re.M).group(1))
        self.assertLessEqual(queries, {"system", "apps", "audio", "audio-advanced"})
        action = text[text.index("def action(name, args):"):]
        self.assertTrue(action.split("\n", 2)[1].strip().startswith("if name not in YEMI_ACTIONS"),
                        "action() must refuse first")
        # ...unless the Quickintosh desktop style is on, like upstream's own "active desktop" check
        self.assertIn("get('barStyle') == 'quickintosh'", text)
        query = text[text.index("def query(page, args=None):"):]
        self.assertTrue(query.split("\n", 2)[1].strip().startswith("if page not in YEMI_QUERIES"),
                        "query() must refuse first")

    def test_no_apple_sounds(self):
        # Their notification tones and rosa's ringtones are Apple's system sounds; YEMI-Shell
        # plays the freedesktop sound theme instead.
        bad = []
        for sub in ("notification-sounds", os.path.join("rosa", "ringtones")):
            for root, _, files in os.walk(os.path.join(QI, sub)):
                bad += [os.path.join(root, f) for f in files if f.lower().endswith((".wav", ".m4r", ".caf", ".aiff", ".mp3", ".ogg", ".oga"))]
        self.assertEqual(bad, [])

    def test_icons_are_ours_or_reviewed(self):
        # Much of Quickintosh's assets/icons is Apple artwork. Every icon file here must be in a
        # reviewed open folder (Feather in notch/, Material in menu-actions/, plain media glyphs in music/),
        # under yemi/, or drawn by qi/tools/qi-icons.mjs (listed in yemi-generated.txt).
        icons = os.path.join(QI, "assets", "icons")
        listed = {l.strip() for l in open(os.path.join(icons, "yemi-generated.txt"), encoding="utf-8")
                  if l.strip() and not l.startswith("#")}
        bad = []
        for root, _, files in os.walk(icons):
            for f in files:
                rel = os.path.relpath(os.path.join(root, f), icons)
                if rel == "yemi-generated.txt" or rel in listed:
                    continue
                if rel.startswith(("notch/", "music/", "menu-actions/", "yemi/")):
                    continue
                bad.append(rel)
        for rel in ("../pngs/launchpad.png", "../control-gallery/widget-battery.png"):
            if os.path.exists(os.path.normpath(os.path.join(icons, rel))):
                self.assertIn(rel, listed)
        self.assertEqual(bad, [], "icon files that are neither reviewed nor drawn by qi-icons.mjs")

    def test_ipc_targets_are_unique(self):
        # Two IpcHandlers with the same target clash: rosa's island also used "island",
        # the shell's own target for keys and `qs ipc call island ...`.
        root = os.path.normpath(os.path.join(QI, ".."))
        seen = {}
        for d, _, files in os.walk(root):
            rel = os.path.relpath(d, root).split(os.sep)
            if "tests" in rel or "tools" in rel:
                continue
            for f in files:
                if f.endswith(".qml"):
                    text = open(os.path.join(d, f), encoding="utf-8", errors="replace").read()
                    for t in re.findall(r"IpcHandler\s*\{\s*(?:id:\s*\w+\s*;?\s*)?target:\s*\"([^\"]+)\"", text):
                        seen.setdefault(t, []).append(os.path.relpath(os.path.join(d, f), root))
        dupes = {t: fs for t, fs in seen.items() if len(fs) > 1}
        self.assertEqual(dupes, {})

    def test_root_urls_point_into_qi(self):
        # Their files load shaders as root:/rosa/...; root:/ is the shell folder, so the
        # import must make it root:/qi/... (a miss left rosa's island without its shapes).
        bad = []
        for root, _, files in os.walk(QI):
            if os.sep + "tools" in root:
                continue
            for f in files:
                if f.endswith((".qml", ".js")):
                    text = open(os.path.join(root, f), encoding="utf-8", errors="replace").read()
                    bad += [os.path.relpath(os.path.join(root, f), QI) + ": " + m
                            for m in re.findall(r"""["']root:/(?!qi/)[^"']*""", text)]
        self.assertEqual(bad, [])

    def test_rosa_dashboard_closes_on_tap_outside_and_escape(self):
        # It used to stay open: taps outside went to the app below (docs/NOT-DONE.md, 2026-12-21).
        win = open(os.path.join(QI, "rosa/overlays/IslandWindow.qml"), encoding="utf-8").read()
        grab = re.search(r"HyprlandFocusGrab \{\n\s*active: win\.dashboardRequested[^\n]*\n\s*windows: \[win, yemiDashboardLoader\.item\][^\n]*\n\s*onCleared: win\.dashboardRequested = false", win)
        self.assertTrue(grab, "IslandWindow: no focus grab that closes the dashboard on a tap outside")
        dash = open(os.path.join(QI, "rosa/overlays/IslandDashboard.qml"), encoding="utf-8").read()
        self.assertRegex(dash, r'Shortcut \{ sequences: \["Escape"\]; enabled: panel\.expanded;[^}]*onActivated: panel\.dismissed\(\) \}')
        self.assertRegex(dash, r"keyboardFocus: panel\.expanded \? WlrKeyboardFocus\.Exclusive")

    def test_rosa_island_is_frosted_glass_with_the_glass_switch(self):
        # Flags.islandGlass: see-through body (every fill keeps that alpha), no shadow halo, and
        # Hyprland blurs the qs-island layer.
        win = open(os.path.join(QI, "rosa/overlays/IslandWindow.qml"), encoding="utf-8").read()
        self.assertRegex(win, r"bodyColor:\n\s*Colors\.alpha\([^\n]*, QsSingletons\.Flags\.islandGlass \? 0\.55 : 1\)")
        self.assertEqual(win.count('Colors.alpha(win.bodyColor, IslandConfig.s("fill") / 100)'), 0, "a body fill drops the glass alpha")
        self.assertIn('layer.enabled: IslandConfig.s("shadow") && !QsSingletons.Flags.islandGlass', win)
        self.assertNotRegex(win, r'(?<!\()IslandConfig\.s\("goo"\)(?! && !QsSingletons\.Flags\.islandGlass)', "goo makes the glass solid")
        rules = open(os.path.join(QI, "..", "..", "hypr", "modules", "shell-layers.lua"), encoding="utf-8").read()
        self.assertRegex(rules, r'match\s*=\s*\{ namespace = "qs-island" \},\n\s*blur\s*=\s*true')

    def test_rosa_island_is_one_body(self):
        # Like the owner's pill: nothing of the resting pill shows behind what replaces it.
        win = open(os.path.join(QI, "rosa/overlays/IslandWindow.qml"), encoding="utf-8").read()
        self.assertIn("opacity: (1 - yemiIdle.cover) * (win.bigMotion", win, "rosa's resting content stays under the idle life")
        self.assertRegex(win, r"opacity: win\.presentationProgress[^\n]*\* \(1 - win\.yemiSectionOpen\)", "the resting pill stays behind an open section")
        self.assertIn("property real yemiSectionOpen: win.dashboardCover ? 1 : 0", win)
        first = open(os.path.join(QI, "..", "modules", "island", "IslandWindow.qml"), encoding="utf-8").read()
        self.assertRegex(first, r"Item \{\n\s*anchors\.fill: parent\n\s*opacity: 1 - idleLife\.cover\n(?:.*\n){1,3}\s*CompactView \{", "the first island's content stays under the idle life")

    def test_quickintosh_glass_is_frosted_when_glass_frost_is_on(self):
        # The owner's reference: frost (qi/yemi/frost.js) replaces the "All" glass defaults, a value
        # set for one element still wins, and the tint is white unless dark.
        theme = open(os.path.join(QI, "services/Theme.qml"), encoding="utf-8").read()
        body = theme[theme.index("function glassValue(element, key)"):theme.index("function glassOverridden")]
        frost = body.index("Frost.value(key, root.isDark)")
        self.assertLess(body.index("all[element][key]"), body.index("/* YEMI-Shell: frosted glass */"), "an element's own value must win")
        self.assertLess(body.index("/* YEMI-Shell: frosted glass */"), body.index('all["*"]'), "frost must replace the All defaults")
        self.assertIn("Frost.tint(root.isDark, a)", theme)

    def test_both_islands_use_the_frosted_glass(self):
        # The owner: the same glass as the panels on rosa's island and the first island.
        rosa = open(os.path.join(QI, "rosa/overlays/IslandWindow.qml"), encoding="utf-8").read()
        first = open(os.path.join(QI, "..", "modules", "island", "IslandWindow.qml"), encoding="utf-8").read()
        for name, src in (("rosa", rosa), ("first island", first)):
            self.assertRegex(src, r'QiGlass\.GlassBackdrop \{[^}]*element: "island"', name + ": no glass backdrop")
            self.assertIn("QiGlass.BoxGlass {", src, name + ": no glass under the body")
            self.assertRegex(src, r'QiGlass\.GlassBackdrop \{[^}]*captureWindows: false', name + ": the always-on island must not capture windows live (the shell died)")
        self.assertIn('color: QsSingletons.Flags.islandGlass && !win.attachedNotch ? "transparent"', rosa)
        self.assertIn('color: Settings.glass ? "transparent" : Theme.island', first)

    def test_shelf_never_adds_a_hyprland_keybind(self):
        # Upstream ShelfState runs ensure_ring_shortcut.py on every Hyprland config reload,
        # which adds a SUPER+ALT+R bind to the live session on its own.
        text = open(os.path.join(QI, "services", "ShelfState.qml"), encoding="utf-8").read()
        self.assertNotIn("ensure_ring_shortcut", text)

    def test_game_mode_commands_wait_for_the_user(self):
        text = open(os.path.join(QI, "services", "GameMode.qml"), encoding="utf-8").read()
        # its Processes have no `running: true`: they start only from enable()/disable()
        self.assertNotRegex(text, r"running:\s*true")


    def test_no_apple_fonts_or_icon_trees(self):
        bad = []
        for root, dirs, files in os.walk(QI):
            rel = os.path.relpath(root, QI)
            if "icons_desktop" in rel.split(os.sep) or rel.startswith(os.path.join("assets", "fonts")):
                bad.append(rel)
            bad += [os.path.join(rel, f) for f in files if re.search(r"(?i)^SF-?(Pro|Mono|Compact)|NewYork", f)]
        self.assertEqual(bad, [], "Apple fonts / MacTahoe icon trees must not be in the repo")


    def test_every_qi_module_is_registered_in_shell_qml(self):
        # Quickshell only registers a qs.* folder as a module when the root
        # shell.qml imports it; files loaded later (the island style comes
        # through a Loader) cannot. A missing one broke the live notch once.
        root = os.path.normpath(os.path.join(QI, ".."))
        used = set()
        for d, _, files in os.walk(root):
            rel = os.path.relpath(d, root).split(os.sep)
            if "tests" in rel or "tools" in rel:
                continue
            for f in files:
                if f.endswith(".qml"):
                    text = open(os.path.join(d, f), encoding="utf-8", errors="replace").read()
                    used |= set(re.findall(r"^import (qs\.qi\.[A-Za-z0-9_.]+)", text, re.M))
        # Both root files: the shell, and the Settings window (its own instance).
        for name in ("shell.qml", "qi-settings.qml"):
            shell = open(os.path.join(root, name), encoding="utf-8").read()
            registered = set(re.findall(r"^import (qs\.qi\.[A-Za-z0-9_.]+) as QiModule\d+", shell, re.M))
            self.assertEqual(sorted(used - registered), [], "qs.qi modules used but not imported in " + name)


if __name__ == "__main__":
    unittest.main()
