"""The old wallpaper engine is removed (owner, 2027-01-01).

Hyprland uses skwd and Niri keeps Backdrop/WallpaperLayer; the disabled
linux-wallpaperengine / Workshop path, its QML services, player tools and
Settings details page are gone. The shell's own video wallpaper plumbing
(lockscreen, glass, island launcher) is kept. `qi-yemi.py` removes the files
and cleans the retained files again after a re-import.
"""
import hashlib
import json
import re
import shutil
import subprocess
import sys
import tempfile
import unittest
from pathlib import Path

QS = Path(__file__).resolve().parents[1]
QI = QS / "qi"
TOOL = QI / "tools" / "qi-yemi.py"

ENGINE_FILES = [
    "services/WallpaperEngine.qml",
    "services/WallpaperVideo.qml",
    "services/WorkshopWallpapers.qml",
    "services/WallpaperDiagnostics.qml",
    "services/playback-policy.js",
    "ui/settings/pages/EngineControls.qml",
    "tools/wallpaper-video-render.py",
    "tools/engine/catalog.py",
    "tools/engine/player.py",
    "tools/engine/prepare.py",
    "tools/engine/steam-host.cjs",
]

ENGINE_CODE = re.compile(
    r"\b(WallpaperEngine|WallpaperVideo|WorkshopWallpapers|WallpaperDiagnostics|EngineControls|"
    r"projectFor|videoFor|sharedVideos|primaryFrame|useEngine|liveBackground|playback-policy|"
    r"wallpaper-video-render)\b"
)


class WallpaperEngineRemoved(unittest.TestCase):
    def test_engine_files_are_gone(self):
        left = [rel for rel in ENGINE_FILES if (QI / rel).exists()]
        self.assertEqual(left, [], "the wallpaper engine files must be removed (and qi-yemi.py removes them on re-import)")

    def test_no_active_qml_or_js_uses_the_engine(self):
        left = []
        for path in sorted(QI.rglob("*")):
            if not path.is_file() or path.suffix not in (".qml", ".js") or path == TOOL:
                continue
            if "attic" in path.parts:
                continue
            text = path.read_text(encoding="utf-8")
            for match in ENGINE_CODE.finditer(text):
                left.append("%s: %s" % (path.relative_to(QI), match.group(0)))
        self.assertEqual(left, [], "wallpaper engine references left in active code")

    def test_engine_phrases_are_removed_from_translations(self):
        gone = (
            "Workshop", "Preparing Wallpaper Engine…", "Not a Wallpaper Engine item",
            "Steam unavailable", "Video resolution", "Video frame rate",
            "Pause videos when maximized", "Pause videos in full screen",
            "Open Steam to connect to the Workshop.", "Subscribe & Apply",
            "Unsubscribe from this wallpaper?", "Wallpaper properties",
            "Effects & interaction", "Render scale", "Playback diagnostics",
            "Wallpaper details", "Static preview", "Replace & Remove",
        )
        for path in sorted((QI / "assets" / "i18n").glob("*.json")):
            data = json.loads(path.read_text(encoding="utf-8"))
            for phrase in gone:
                self.assertNotIn(phrase, data, "%s still has %r" % (path.name, phrase))
        tool = TOOL.read_text(encoding="utf-8")
        self.assertIn("WALLPAPER_ENGINE_PHRASES", tool)
        self.assertIn("assets/i18n/%s.json", tool)

    def test_bridge_exposes_real_wallpaper_settings_and_keeps_active_calls(self):
        text = (QI / "services" / "WallpaperSettings.qml").read_text(encoding="utf-8")
        self.assertIn("readonly property var options: ShellConfig.options.wallpaper", text)
        for fn in ("isVideo", "pathFor", "pictureFor", "previewPath", "itemFor", "independent",
                   "sameWallpaper", "apply", "favorite", "addFolder", "removeFolder", "removeSpace"):
            self.assertRegex(text, r"function %s\s*\(" % fn)
        for gone in ("projectFor", "videoFor", "sharedVideos", "frames", "primaryFrame", "profile",
                     "controls", "frame", "shareVideo", "advance", "configure", "inherit", "set"):
            self.assertNotRegex(text, r"function\s+%s\s*\(" % gone)
        self.assertIn("root.options.favorites =", text)
        self.assertIn("root.options.folders =", text)

    def test_shell_settings_keep_the_shell_fields_only(self):
        text = (QI / "services" / "ShellConfig.qml").read_text(encoding="utf-8")
        a = text.index("property JsonObject wallpaper: JsonObject {")
        b = text.index("property JsonObject performance:", a)
        block = text[a:b]
        for field in ("folders", "favorites", "fit", "backgroundColor", "dim", "transitionMs",
                      "videoEnabled", "videoPauseBattery", "showNames", "thumbnailSize",
                      "path", "videoPath", "pathDark", "pathLight", "lockscreenPath",
                      "independentLockBackground"):
            self.assertRegex(block, r"\bproperty\s+\S+\s+%s\s*:" % field)
        for field in ("engine", "engineFolders", "pendingWorkshopRemoval", "engineControls",
                      "playlist", "duration", "cycling", "randomize", "schedule",
                      "perWorkspace", "perDisplay", "pauseFullscreen", "pauseMaximized",
                      "videoHeight", "videoFps", "shuffleEnabled", "shuffleSeconds",
                      "shuffleRandom", "shuffleFavorites"):
            self.assertNotRegex(block, r"\bproperty\s+\S+\s+%s\s*:" % field)

    def test_wallpaper_page_keeps_navigation_and_static_picker(self):
        text = (QI / "ui" / "settings" / "pages" / "WallpaperPage.qml").read_text(encoding="utf-8")
        self.assertIn("YEMI-Shell: no wallpaper engine or Workshop", text)
        for api in ("property bool canGoBack", "property bool canGoForward", "function snapshot",
                    "function forward", "function back", "function choose", "function refresh"):
            self.assertIn(api, text)
        code = "\n".join(line for line in text.splitlines() if not line.lstrip().startswith("//"))
        for gone in ("Workshop", "EngineControls", "WallpaperVideo", "WallpaperDiagnostics",
                     "engineFolders", "perDisplay", "shuffleEnabled", "pauseMaximized", "pauseFullscreen"):
            self.assertNotIn(gone, code)
        for kept in ("WallpaperLibrary", "WallpaperSettings.favorite", "WallpaperSettings.addFolder",
                     "WallpaperSettings.removeFolder", "WallpaperSettings.apply", "videoEnabled",
                     "videoPauseBattery", "Lock Screen"):
            self.assertIn(kept, text)

    def test_engine_is_removed_from_settings_search(self):
        rows = json.loads((QI / "settingsapp" / "catalog.json").read_text(encoding="utf-8"))
        row = next(r for r in rows if r.get("id") == "wallpaper")
        self.assertEqual(row.get("legacy"), "WallpaperPage")
        self.assertNotIn("Engine", row.get("keywords", ""))
        self.assertNotIn("Workshop", row.get("keywords", ""))
        terms = "\n".join(row.get("terms", []))
        for gone in ("Wallpaper Engine", "Workshop", "Details", "Customize", "Shuffle"):
            self.assertNotIn(gone, terms)

    def test_reimport_removes_engine_and_patches_retained_files(self):
        tool = TOOL.read_text(encoding="utf-8")
        for rel in ENGINE_FILES:
            self.assertIn("'%s'" % rel, tool)
        for marker in ("WALLPAPER_ENGINE", "lockdesktop", "glasswallpaper", "backdropnowallpaperengine",
                       "monitorspreview", "wallpaperlayernoengine", "shellconfigwallpaper",
                       "wallpapersettings", "wallpaperpage", "wallpapercatalog", "qidepstrim",
                       "sourcesnowallpaperengine"):
            self.assertIn(marker, tool)
        self.assertIn("YEMI-Shell: no wallpaper engine or Workshop", tool)
        self.assertIn("readonly property var options: ShellConfig.options.wallpaper", tool)

    def test_qi_yemi_is_idempotent_and_removes_engine_files_on_reimport(self):
        """Running qi-yemi.py on a clean copy changes nothing and deletes engine files."""
        with tempfile.TemporaryDirectory() as tmp:
            qi = Path(tmp) / "qi"
            shutil.copytree(QI, qi)
            for rel in ("services/WallpaperEngine.qml", "tools/engine/player.py"):
                p = qi / rel
                p.parent.mkdir(parents=True, exist_ok=True)
                p.write_text("// stale engine file from an import\n", encoding="utf-8")
            before = {
                p.relative_to(qi): hashlib.sha256(p.read_bytes()).hexdigest()
                for p in qi.rglob("*") if p.is_file()
                and str(p.relative_to(qi)) not in ("services/WallpaperEngine.qml", "tools/engine/player.py")
            }
            es = qi / "assets/i18n/es.json"
            es_text = es.read_text(encoding="utf-8")
            es.write_text(es_text.replace("{\n", '{\n "Workshop": "Taller",\n', 1), encoding="utf-8")
            out = subprocess.run([sys.executable, str(qi / "tools" / "qi-yemi.py")],
                                 capture_output=True, text=True, timeout=120)
            self.assertEqual(out.returncode, 0, out.stdout + out.stderr)
            self.assertFalse((qi / "services/WallpaperEngine.qml").exists())
            self.assertFalse((qi / "tools/engine/player.py").exists())
            self.assertFalse((qi / "tools/engine").exists())
            after = {
                p.relative_to(qi): hashlib.sha256(p.read_bytes()).hexdigest()
                for p in qi.rglob("*") if p.is_file()
            }
            self.assertEqual(after, before, "qi-yemi.py changed files on an already-clean tree")


if __name__ == "__main__":
    unittest.main()
