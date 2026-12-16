"""deps/manifest.toml (the real one) and deps/manifest.py (its validator and reader)."""
import json
import re
import subprocess
import sys
import tempfile
import unittest
from pathlib import Path

REPO = Path(__file__).resolve().parent.parent.parent
sys.path.insert(0, str(REPO / "deps"))
import manifest  # noqa: E402

REAL = REPO / "deps" / "manifest.toml"


def parse(text):
    import tomllib
    return tomllib.loads(text)


def cli(*args, manifest_path=None):
    cmd = [sys.executable, str(REPO / "deps" / "manifest.py"), *args]
    if manifest_path:
        cmd += ["--manifest", str(manifest_path)]
    return subprocess.run(cmd, capture_output=True, text=True)


GOOD = """
schema = 1
[[package]]
name = "a"
tier = "core"
why = "x"
"""


class RealManifest(unittest.TestCase):
    def setUp(self):
        self.m = manifest.load(REAL)

    def test_is_valid(self):
        self.assertEqual(manifest.problems(self.m), [])
        r = cli("validate")
        self.assertEqual(r.returncode, 0, r.stderr)

    def test_every_module_source_exists_in_the_repo(self):
        for e in self.m["module"]:
            self.assertTrue((REPO / e["src"]).is_dir(), f"module {e['name']}: {e['src']} is missing")

    def test_every_service_file_and_step_script_exists(self):
        for e in self.m["service"]:
            if e.get("file"):
                self.assertTrue((REPO / e["file"]).is_file(), f"{e['unit']}: {e['file']} is missing")
        for e in self.m["step"]:
            self.assertTrue((REPO / e["cmd"]).is_file(), f"step {e['name']}: {e['cmd']} is missing")

    def test_step_scripts_are_reachable_through_a_deployed_module(self):
        # steps run from ~/.config/<cmd>, so the first folder of cmd must be a module that gets deployed
        mods = {Path(e["dest"]).name for e in self.m["module"]}
        for e in self.m["step"]:
            self.assertIn(e["cmd"].split("/")[0], mods, f"step {e['name']} would not exist after a deploy")

    def test_module_destinations_are_unique_and_under_config(self):
        dests = [e["dest"] for e in self.m["module"]]
        self.assertEqual(len(dests), len(set(dests)))
        self.assertTrue(all(d.startswith(".config/") for d in dests))

    def test_the_manifest_module_and_this_script_are_deployed_for_the_doctor(self):
        self.assertIn("deps", {e["name"] for e in self.m["module"]})

    def test_core_set_has_what_the_shell_cannot_run_without(self):
        core = {e["name"] for e in self.m["package"] if e["tier"] == "core"}
        for need in ("quickshell", "qt6-declarative", "jq", "python", "imagemagick", "pipewire", "wireplumber",
                     "networkmanager", "bluez", "brightnessctl", "grim", "slurp", "wl-clipboard", "hypridle",
                     "skwd-wall-v2-bin", "skwd-deck-bin", "skwd-paper-bin"):
            self.assertIn(need, core)
        compositors = {e["name"] for e in self.m["package"] if e.get("group")}
        self.assertTrue({"hyprland", "niri"} <= compositors)

    def test_the_gaps_the_old_installer_had_are_covered(self):
        names = {e["name"] for e in self.m["package"]}
        for was_missing in ("hypridle", "fastfetch", "gpu-screen-recorder", "ddcutil", "playerctl", "ttf-zen-kakugothic-new"):
            self.assertIn(was_missing, names)

    def test_no_package_is_listed_twice(self):
        names = [e["name"] for e in self.m["package"]]
        self.assertEqual(len(names), len(set(names)))

    def test_service_units_that_the_installer_copies_are_not_the_owners_enable_symlinks(self):
        for e in self.m["service"]:
            if e.get("file"):
                self.assertFalse((REPO / e["file"]).is_symlink(), e["file"])

    def test_readme_does_not_promise_a_setup_command_that_does_not_exist(self):
        text = (REPO / "README.md").read_text()
        self.assertNotRegex(text, r"\./setup\b", "README mentions ./setup, which does not exist")
        for flag in re.findall(r"install\.sh (--[a-z-]+)", text):
            usage = subprocess.run(["bash", str(REPO / "install.sh"), "--help"], capture_output=True, text=True).stdout
            self.assertIn(flag, usage, f"README uses {flag}, which install.sh does not have")


class Validator(unittest.TestCase):
    def bad(self, text, needle):
        errs = manifest.problems(parse(text))
        self.assertTrue(any(needle in e for e in errs), f"expected a problem containing {needle!r}, got {errs}")

    def test_good_minimal_manifest_is_valid(self):
        self.assertEqual(manifest.problems(parse(GOOD)), [])

    def test_wrong_schema(self):
        self.bad(GOOD.replace("schema = 1", "schema = 2"), "schema must be 1")

    def test_missing_and_unknown_fields(self):
        self.bad('schema = 1\n[[package]]\nname = "a"\ntier = "core"\n', "missing 'why'")
        self.bad(GOOD + 'flavour = "x"\n', "unknown field 'flavour'")

    def test_unknown_section(self):
        self.bad(GOOD + '[[packge]]\nname = "x"\n', "unknown section")

    def test_duplicate_names(self):
        self.bad(GOOD + '[[package]]\nname = "a"\ntier = "core"\nwhy = "y"\n', "duplicate")

    def test_bad_tier_group_and_empty_why(self):
        self.bad(GOOD.replace('"core"', '"vital"'), "tier must be")
        self.bad(GOOD + 'group = "kde"\n', "group must be")
        self.bad(GOOD.replace('why = "x"', 'why = "  "'), "'why' must not be empty")

    def test_module_paths_are_confined(self):
        mod = 'schema = 1\n[[module]]\nname = "m"\nsrc = "{}"\ndest = "{}"\nwhy = "w"\n'
        self.bad(mod.format("../etc", ".config/m"), "relative path")
        self.bad(mod.format("m", "/etc/m"), "relative path")
        self.bad(mod.format("m", "bin/m"), "under .config/")

    def test_service_fields(self):
        svc = 'schema = 1\n[[service]]\nunit = "{}"\nscope = "{}"\nmode = "{}"\nwhy = "w"\n'
        self.assertEqual(manifest.problems(parse(svc.format("a.service", "user", "now"))), [])
        self.bad(svc.format("a", "user", "now"), "suffix")
        self.bad(svc.format("a.service", "root", "now"), "scope must be")
        self.bad(svc.format("a.service", "user", "later"), "mode must be")

    def test_git_dependencies_must_be_pinned(self):
        git = 'schema = 1\n[[git]]\nname = "g"\nurl = "{}"\nref = "{}"\nwhy = "w"\n'
        sha = "a" * 40
        self.assertEqual(manifest.problems(parse(git.format("https://x/y", sha))), [])
        self.assertEqual(manifest.problems(parse(git.format("https://x/y", "v1.2.3"))), [])
        for branch in ("main", "master", "HEAD", "latest", "develop"):
            self.bad(git.format("https://x/y", branch), "ref must be")
        self.bad(git.format("http://x/y", sha), "https://")

    def test_cli_reports_problems_on_stderr_with_exit_1(self):
        with tempfile.TemporaryDirectory() as d:
            p = Path(d) / "m.toml"
            p.write_text(GOOD.replace('"core"', '"vital"'))
            r = cli("validate", manifest_path=p)
            self.assertEqual(r.returncode, 1)
            self.assertIn("tier must be", r.stderr)
            self.assertEqual(cli("packages", manifest_path=p).returncode, 1, "list commands refuse an invalid manifest")

    def test_cli_unreadable_file(self):
        r = cli("validate", manifest_path="/nonexistent/m.toml")
        self.assertEqual(r.returncode, 1)
        self.assertIn("cannot read", r.stderr)


class Queries(unittest.TestCase):
    TEXT = """
schema = 1
[[package]]
name = "always"
tier = "core"
why = "a"
[[package]]
name = "h"
tier = "core"
group = "hyprland"
why = "b"
[[package]]
name = "n"
tier = "recommended"
group = "niri"
alt = ["n-git", "n-bin"]
why = "c"
check = "command -v n"
[[package]]
name = "opt"
tier = "optional"
why = "d"
"""

    def run_cli(self, *args):
        with tempfile.TemporaryDirectory() as d:
            p = Path(d) / "m.toml"
            p.write_text(self.TEXT)
            r = cli(*args, manifest_path=p)
        self.assertEqual(r.returncode, 0, r.stderr)
        return [l.split("|") for l in r.stdout.splitlines()]

    def names(self, *args):
        return [row[0] for row in self.run_cli("packages", *args)]

    def test_no_group_filter_lists_everything(self):
        self.assertEqual(self.names(), ["always", "h", "n", "opt"])

    def test_group_filter_keeps_ungrouped_and_chosen_groups(self):
        self.assertEqual(self.names("--group", "hyprland"), ["always", "h", "opt"])
        self.assertEqual(self.names("--group", "niri"), ["always", "n", "opt"])
        self.assertEqual(self.names("--group", "hyprland,niri"), ["always", "h", "n", "opt"])
        self.assertEqual(self.names("--group", ""), ["always", "opt"])

    def test_tier_filter(self):
        self.assertEqual(self.names("--tier", "core"), ["always", "h"])
        self.assertEqual(self.names("--tier", "core,recommended"), ["always", "h", "n"])

    def test_record_fields(self):
        row = next(r for r in self.run_cli("packages") if r[0] == "n")
        self.assertEqual(row, ["n", "n-git,n-bin", "recommended", "niri", "c", "command -v n"])

    def test_json_dump_round_trips(self):
        with tempfile.TemporaryDirectory() as d:
            p = Path(d) / "m.toml"
            p.write_text(self.TEXT)
            data = json.loads(cli("json", manifest_path=p).stdout)
        self.assertEqual([e["name"] for e in data["package"]], ["always", "h", "n", "opt"])


if __name__ == "__main__":
    unittest.main()
