"""What the owner had taken off the Mac desktop (2026-12-28) stays off: the imported widgets panel, app launcher
(Spotlight), notification side panel, AI chat window, second Alt+Tab, Quick Note, action ring, menu on selected
text and old power confirmation window. The island's first battery card, first face and charging designs too. Stage Manager and hot corners are packed there for later. They are kept in quickshell/attic and nothing in the shell may refer to them.
    python3 -m unittest discover -s quickshell/tests -v"""
import json, os, pathlib, re, subprocess, tempfile, unittest

QS = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
QI = os.path.join(QS, "qi")
ATTIC = os.path.join(QS, "attic")
PIECES = {"old-launcher": "ui/topbar/statusarea/spotlight/SpotlightWindow.qml", "old-widgets": "ui/widgets/WidgetGallery.qml",
          "old-notification-panel": "ui/topbar/statusarea/notifcenter/NotifCenter.qml",
          "old-ai": "ui/topbar/statusarea/ai/AiWindow.qml", "old-switcher": "ui/switcher/WindowSwitcher.qml",
          "old-quick-note": "components/QuickNote.qml", "old-action-ring": "island-shelf/ActionRing.qml",
          "old-selection-menu": "island-shelf/SelectionActions.qml", "old-power-window": "ui/topbar/menubar/applemenu/PowerConfirmWindow.qml",
          "stage-manager": "workspaceoverview/StageManager.qml", "hot-corners": "components/HotCorners.qml",
          "old-battery-card": "yemi/notchpower/LowCard.qml",
          "old-face": "yemi/notchface/FaceView.qml", "old-charge-faces": "yemi/notchrest/ChargeFace.qml",
          "old-music-faces": "yemi/notchrest/MusicFace.qml", "old-workspace-strip": "yemi/notchevents/WorkspaceStrip.qml",
          "old-level-cards": "yemi/notchosd/StepStrip.qml",
          "old-rest-faces": "yemi/notchrest/TimerFace.qml"}


def kept(piece):
    top = os.path.join(ATTIC, piece, "qi")
    return [os.path.relpath(os.path.join(d, n), top) for d, _, names in os.walk(top) for n in names]


def sources():
    for top in ("qi", "modules", "services", "singletons", "look"):
        for d, _, names in os.walk(os.path.join(QS, top)):
            for n in names:
                if n.endswith((".qml", ".js")):
                    p = os.path.join(d, n)
                    yield os.path.relpath(p, QS), pathlib.Path(p).read_text(encoding="utf-8")
    for n in ("shell.qml", "qi-settings.qml"):
        yield n, pathlib.Path(QS, n).read_text(encoding="utf-8")


class Attic(unittest.TestCase):
    def test_kept_and_not_back(self):
        for piece, main in PIECES.items():
            files = kept(piece)
            self.assertIn(main, files)
            self.assertTrue(os.path.exists(os.path.join(ATTIC, piece, "README.md")))
            self.assertEqual([f for f in files if os.path.exists(os.path.join(QI, f))], [], piece)

    def test_nothing_refers_to_them(self):
        types = {os.path.splitext(os.path.basename(f))[0] for p in PIECES for f in kept(p) if f.endswith((".qml", ".js"))}
        types = {t for t in types if t[0].isupper()} - {"Search", "Popup", "NotificationGrid"}  # no everyday words; services/NotificationGrid.js is another file
        self.assertGreater(len(types), 15)
        use = re.compile(r"(?<![\w.'\"-])(?:%s)(?=\s*[{.(])" % "|".join(sorted(types)))
        gone = re.compile(r"statusarea[./]spotlight|galleryZone|spotlightOpened|LauncherState\.(?:pendingAction|requested)|widgetGallery|function onRequested\(\)\{if\(CaptureState|aiOpened|notifCenterOpened|openAccountAssistant|qi/intelligence|statusarea\.ai\b")
        bad = []
        for rel, text in sources():
            for i, line in enumerate(text.split("\n"), 1):
                line = re.sub(r"(^|\s)//.*", "", line)
                if use.search(line) or gone.search(line) or "attic/" in line:
                    bad.append("%s:%d %s" % (rel, i, line.strip()[:90]))
        self.assertEqual(bad, [])

    def test_settings_pages(self):
        pages = {p["id"]: p for p in json.loads(pathlib.Path(QI, "settingsapp/catalog.json").read_text(encoding="utf-8"))}
        self.assertNotIn("widgets", pages)
        self.assertNotIn("spotlight", pages)
        self.assertNotIn("ai", pages)
        self.assertNotIn("parent", pages["weather"])  # it was behind Widgets
        catalog = pathlib.Path(QI, "services/SettingsCatalog.qml").read_text(encoding="utf-8")
        groups = catalog[catalog.index("readonly property var groups:"):catalog.index("readonly property string firstSection")]
        self.assertIn("'weather'", groups)
        for page in pages.values():
            self.assertIn(page.get("parent", page["id"]), pages)

    def test_desktop_still_has_its_parts(self):
        root = pathlib.Path(QI, "yemi/YemiShellRoot.qml").read_text(encoding="utf-8")
        for part in ("YemiDesktop.WallpaperLayer {}", "YemiDesktop.ClipboardRecord {}", "YemiLauncher.LauncherRoot {", "DesktopLayer {}", "NotchBridge {", "NotifPopup {"):
            self.assertEqual(root.count(part), 1, part)
        layer = pathlib.Path(QI, "ui/desktop/DesktopLayer.qml").read_text(encoding="utf-8")
        self.assertIn("model: WidgetState.showDesktopIcons", layer)
        self.assertIn("DesktopFiles.handle(action, menu.target)", layer)
        shell = pathlib.Path(QS, "shell.qml").read_text(encoding="utf-8")
        self.assertIn('source: "modules/altswitcher/AltSwitcher.qml"', shell)  # the owner's own Alt+Tab

    def test_shelf_service_calls_only_what_it_has(self):
        # one call to a function that went (in "the screen was locked", say) stops the rest of that line from running
        text = pathlib.Path(QI, "services/ShelfState.qml").read_text(encoding="utf-8")
        has = set(re.findall(r"(?:property (?:[\w<>.]+)|function|signal) (\w+)", text))
        self.assertEqual(sorted(set(re.findall(r"(?<![\w.])root\.(\w+)", text)) - has), [])
        for gone in ("actionRing", "selectionWatch", "wl-paste"):
            self.assertNotIn(gone, text)
        self.assertIn("ringCatalogue", text)  # the island's favourites are picked from it

    def test_mission_control_kept_its_shortcuts(self):
        # they sat inside Stage Manager's file
        keys = pathlib.Path(QI, "yemi/desktop/MissionKeys.qml").read_text(encoding="utf-8")
        state = pathlib.Path(QI, "services/WorkspaceOverviewState.qml").read_text(encoding="utf-8")
        for name, call in (("mission-control", "toggle()"), ("mission-open", "open()"), ("mission-close", "close()"),
                           ("app-expose", "openApp([])"), ("space-next", "step(1)"), ("space-previous", "step(-1)")):
            self.assertRegex(keys, r'name: "%s";.*onPressed: WorkspaceOverviewState\.%s }' % (name, re.escape(call)))
            self.assertIn("function " + call.split("(")[0] + "(", state)
        root = pathlib.Path(QI, "yemi/YemiShellRoot.qml").read_text(encoding="utf-8")
        self.assertEqual(root.count("YemiDesktop.MissionKeys {}"), 1)

    def test_packed_ones_have_no_row_in_settings(self):
        for rel in ("ui/settings/pages/DockPage.qml", "settingsapp/catalog.json"):
            self.assertNotRegex(pathlib.Path(QI, rel).read_text(encoding="utf-8"), r"Stage ?Manager|stageManager|Hot ?Corners")

    def test_only_what_is_left_is_asked_for(self):
        # asking a trimmed service for something it no longer has is silent in QML
        for name in ("WidgetState", "LauncherState"):
            text = pathlib.Path(QI, "services", name + ".qml").read_text(encoding="utf-8")
            has = set(re.findall(r"(?:property (?:alias|var|bool|int|real|string|color|list<var>)|function|signal) (\w+)", text))
            bad = []
            for rel, src in sources():
                if rel.startswith("modules/") or (name == "LauncherState" and "LauncherSvc" not in src and "services/LauncherState" in rel):
                    continue
                for m in re.findall(r"(?<![\w.])%s\.(\w+)" % name, src):
                    if m not in has and m not in ("qml",):
                        bad.append(rel + ": " + name + "." + m)
            self.assertEqual(bad, [], name)


class ClipRecord(unittest.TestCase):
    """qi/yemi/desktop/clip-record.sh in a throwaway home."""
    def setUp(self):
        self.home = tempfile.TemporaryDirectory()
        self.dir = os.path.join(self.home.name, ".cache/quickshell/spotlight_clip")

    def tearDown(self):
        self.home.cleanup()

    def copy(self, data, kind="text"):
        return subprocess.run(["bash", os.path.join(QI, "yemi/desktop/clip-record.sh"), kind], input=data,
                              env={"HOME": self.home.name, "PATH": os.environ["PATH"]}).returncode

    def test_text_and_picture(self):
        self.copy(b"hello\nyou\n")
        self.copy(b"\x89PNG\x00\x01", "image")
        got = {n.rsplit(".", 1)[1]: pathlib.Path(self.dir, n).read_bytes() for n in os.listdir(self.dir)}
        self.assertEqual(got, {"txt": b"hello\nyou", "png": b"\x89PNG\x00\x01"})

    def test_same_again_moves_up_and_empty_is_skipped(self):
        self.copy(b"one")
        name = os.listdir(self.dir)[0]
        os.utime(os.path.join(self.dir, name), (1, 1))
        self.copy(b"one")
        self.copy(b"")
        self.assertEqual(os.listdir(self.dir), [name])
        self.assertGreater(os.path.getmtime(os.path.join(self.dir, name)), 1)
        self.assertNotEqual(self.copy(b"x", "video"), 0)

    def test_newest_sixty(self):
        os.makedirs(self.dir)
        for i in range(64):
            p = os.path.join(self.dir, "%02d.txt" % i)
            open(p, "w").close()
            os.utime(p, (1000 + i, 1000 + i))
        self.copy(b"new")
        left = sorted(os.listdir(self.dir))
        self.assertEqual(len(left), 60)
        self.assertNotIn("04.txt", left)
        self.assertIn("05.txt", left)


if __name__ == "__main__":
    unittest.main()
