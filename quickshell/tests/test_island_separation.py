"""The island bar style must not depend on the pill (docs/ISLAND.md: "the pill
is the pill"). It may read the shell's shared data services that live in
modules/pill/Singletons (battery, clipboard history, calendar events,
notifications, wallpapers), but never the pill's UI state or components.

Found live 2026-12-17: the island read PillState and hid itself for good
when a pill screen was left marked open across a bar-style switch.
"""
import pathlib
import re
import unittest

ISLAND = pathlib.Path(__file__).resolve().parent.parent / "modules" / "island"
ALLOWED_PILL_SERVICES = {"Battery", "Cliphist", "Events", "Notifs", "Walls"}


def island_sources():
    for path in sorted(ISLAND.rglob("*")):
        if path.suffix in (".qml", ".js") and path.is_file():
            yield path, path.read_text(encoding="utf-8")


def code_only(text):
    # Comments may mention the pill; only code counts.
    text = re.sub(r"/\*.*?\*/", "", text, flags=re.S)
    return "\n".join(line.split("//", 1)[0] for line in text.splitlines())


class IslandSeparation(unittest.TestCase):
    def test_no_pill_ui_state(self):
        bad = [str(p.relative_to(ISLAND)) for p, t in island_sources() if "PillState" in code_only(t)]
        self.assertEqual(bad, [], "island code reads the pill's UI state (PillState)")

    def test_pill_imports_are_only_shared_services(self):
        bad = []
        for path, text in island_sources():
            code = code_only(text)
            for line in code.splitlines():
                if re.match(r'\s*import\s+"[^"]*modules/pill|\s*import\s+"(\.\./)+pill', line) and "pill/Singletons" not in line:
                    bad.append(f"{path.relative_to(ISLAND)}: {line.strip()}")
            for name in re.findall(r"\bPillS\.([A-Za-z]+)", code):
                if name not in ALLOWED_PILL_SERVICES:
                    bad.append(f"{path.relative_to(ISLAND)}: PillS.{name}")
        self.assertEqual(bad, [], "island code uses pill parts other than the shared data services")


if __name__ == "__main__":
    unittest.main()
