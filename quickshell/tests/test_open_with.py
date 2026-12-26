"""Opening files in their own apps (quickshell/scripts/open-with.py; owner, 2026-12-26): GNOME apps first on the
owner's machine, KDE apps on a KDE desktop, each falling back to the other family, then common apps, then
xdg-open; videos go to VLC first (also as a Flatpak); links go to the browser."""
import importlib.util
import tempfile
import unittest
from pathlib import Path

SCRIPT = Path(__file__).resolve().parent.parent / "scripts/open-with.py"
spec = importlib.util.spec_from_file_location("open_with", SCRIPT)
O = importlib.util.module_from_spec(spec)
spec.loader.exec_module(O)


def which_of(*apps):
    return lambda a: "/usr/bin/" + a if a in apps else None


BOTH = which_of("loupe", "eog", "gwenview", "showtime", "haruna", "mpv", "papers", "okular", "gnome-text-editor", "kate",
                "nautilus", "dolphin", "ark", "decibels", "elisa")
HYPR = {"XDG_CURRENT_DESKTOP": "Hyprland", "HOME": "/nonexistent"}
KDE = {"XDG_CURRENT_DESKTOP": "KDE", "HOME": "/nonexistent"}


class OpenWith(unittest.TestCase):
    def plan(self, f, env=HYPR, which=BOTH, flatpaks=(), chosen="auto", reveal=False):
        return O.plan(f, env, which=which, flatpaks=set(flatpaks), chosen=chosen, reveal=reveal)

    def test_kinds(self):
        with tempfile.TemporaryDirectory() as d:
            self.assertEqual(O.kind(Path(d)), "folder")
        for name, k in (("a.PNG", "image"), ("b.mp4", "video"), ("c.flac", "audio"), ("d.pdf", "pdf"),
                        ("e.md", "text"), ("f.tar.gz", "archive"), ("g.zip", "archive"), ("h.bin", "other")):
            self.assertEqual(O.kind(Path("/x/" + name)), k, name)

    def test_gnome_first_on_hyprland(self):
        self.assertEqual(self.plan("/x/a.png"), ["loupe", "/x/a.png"])
        self.assertEqual(self.plan("/x/d.pdf"), ["papers", "/x/d.pdf"])
        self.assertEqual(self.plan("/x/e.md"), ["gnome-text-editor", "/x/e.md"])
        self.assertEqual(self.plan("file:///x/My%20Pic.png"), ["loupe", "/x/My Pic.png"])

    def test_kde_desktop_uses_kde_apps(self):
        self.assertEqual(self.plan("/x/a.png", env=KDE), ["gwenview", "/x/a.png"])
        self.assertEqual(self.plan("/x/b.mp4", env=KDE), ["haruna", "/x/b.mp4"])
        self.assertEqual(self.plan("/x/d.pdf", env=KDE), ["okular", "/x/d.pdf"])

    def test_setting_wins(self):
        self.assertEqual(self.plan("/x/a.png", chosen="kde"), ["gwenview", "/x/a.png"])
        self.assertEqual(self.plan("/x/a.png", env=KDE, chosen="gnome"), ["loupe", "/x/a.png"])

    def test_falls_back_to_the_other_family(self):
        self.assertEqual(self.plan("/x/g.zip"), ["ark", "/x/g.zip"])                       # no GNOME archive app
        self.assertEqual(self.plan("/x/a.png", env=KDE, which=which_of("eog")), ["eog", "/x/a.png"])
        self.assertEqual(self.plan("/x/a.png", which=which_of()), ["xdg-open", "/x/a.png"])   # nothing at all

    def test_videos_vlc_first(self):
        self.assertEqual(self.plan("/x/b.mp4", flatpaks=["org.videolan.VLC"]), ["flatpak", "run", "org.videolan.VLC", "/x/b.mp4"])
        self.assertEqual(self.plan("/x/b.mp4"), ["showtime", "/x/b.mp4"])
        self.assertEqual(self.plan("/x/b.mp4", which=which_of("mpv")), ["mpv", "/x/b.mp4"])

    def test_reveal_and_unknown_files(self):
        self.assertEqual(self.plan("/x/a.png", reveal=True), ["nautilus", "--select", "/x/a.png"])
        self.assertEqual(self.plan("/x/h.bin"), ["nautilus", "--select", "/x/h.bin"])
        self.assertEqual(self.plan("/x/h.bin", env=KDE), ["dolphin", "--select", "/x/h.bin"])

    def test_links_go_to_the_browser(self):
        self.assertEqual(self.plan("https://example.com"), ["xdg-open", "https://example.com"])

    def test_family_without_gnome_apps(self):
        self.assertEqual(O.family(HYPR, which=which_of("gwenview", "dolphin"), flatpaks=set(), chosen="auto"), "kde")
        self.assertEqual(O.family(HYPR, which=BOTH, flatpaks=set(), chosen="auto"), "gnome")



class NoBareXdgOpen(unittest.TestCase):
    """The island's own code and the shell's services open files through open-with.py (web links may use xdg-open)."""
    def test_island_and_services(self):
        root = SCRIPT.parent.parent
        bad = []
        for f in list((root / "qi/yemi").rglob("*.qml")) + list((root / "services").glob("*.qml")) + [root / "modules/pill/Singletons/ScreenRec.qml"]:
            for n, line in enumerate(f.read_text(errors="replace").splitlines(), 1):
                if '"xdg-open"' in line and "http" not in line:
                    bad.append(f"{f.relative_to(root)}:{n}")
        self.assertEqual(bad, [])


if __name__ == "__main__":
    unittest.main()
