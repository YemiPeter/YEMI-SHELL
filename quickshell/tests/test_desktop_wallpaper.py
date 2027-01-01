"""The Mac style's wallpaper layer is Niri-only (owner, 2027-01-01).

On Hyprland skwd paints the wallpaper, so loading `WallpaperLayer` too drew the same picture twice.
On Niri both layers stay: `Backdrop` and `WallpaperLayer` are needed for the wallpaper overview.
The gate lives in `YemiShellRoot.qml`, and `qi-yemi.py` keeps it across re-imports.
"""
import os
import re
import unittest
from pathlib import Path

QS = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
ROOT = Path(QS, "qi/yemi/YemiShellRoot.qml")
TOOL = Path(QS, "qi/tools/qi-yemi.py")
SHELL = Path(QS, "shell.qml")


class DesktopWallpaper(unittest.TestCase):
    def test_wallpaper_layer_loads_only_on_niri(self):
        text = ROOT.read_text(encoding="utf-8")
        self.assertIn("import qs.compositor", text)
        gate = re.search(r"Loader\s*\{\s*active:\s*Compositor\.isNiri\s*;\s*"
                         r"sourceComponent:\s*YemiDesktop\.WallpaperLayer\s*\{\s*\}\s*\}", text)
        self.assertIsNotNone(gate, "YemiDesktop.WallpaperLayer must be loaded only when Compositor.isNiri")
        self.assertEqual(text.count("YemiDesktop.WallpaperLayer"), 1)

    def test_niri_keeps_backdrop_and_wallpaper_layer(self):
        shell = SHELL.read_text(encoding="utf-8")
        self.assertRegex(shell, r"model:\s*Compositor\.isNiri \? Quickshell\.screens : \[\]\s*"
                                 r"Background\.Backdrop\s*\{")
        root = ROOT.read_text(encoding="utf-8")
        self.assertIn("active: Compositor.isNiri; sourceComponent: YemiDesktop.WallpaperLayer {}",
                      root)

    def test_reimport_keeps_the_niri_gate(self):
        tool = TOOL.read_text(encoding="utf-8")
        self.assertIn("YEMI-Shell: WallpaperLayer is Niri-only", tool)
        self.assertIn("patch('yemi/YemiShellRoot.qml', wallpaperlayer)", tool)


if __name__ == "__main__":
    unittest.main()
