"""Category H: the shared shell greeting (shell-env/yemi-fetch), the rc-file wiring (shell-env/setup.sh),
the bash/zsh/fish snippets, the de-vendored fish plugins, and a secret scan of everything git would track.
Everything runs against a throwaway HOME with stub programs; nothing touches the real home or network.
"""
import os
import re
import shutil
import subprocess
import tempfile
import unittest
from pathlib import Path

REPO = Path(__file__).resolve().parent.parent.parent
ENV_DIR = REPO / "shell-env"
FETCH = ENV_DIR / "yemi-fetch"
SETUP = ENV_DIR / "setup.sh"
SETUP_FISH = ENV_DIR / "setup-fish.sh"


class Sandbox:
    """Throwaway HOME plus a bin dir of stubs in front of PATH."""

    def __init__(self, bare_path=False):
        self._tmp = tempfile.TemporaryDirectory()
        self.root = Path(self._tmp.name)
        self.home = self.root / "home"
        self.bin = self.root / "bin"
        self.home.mkdir()
        self.bin.mkdir()
        self.log = self.root / "calls.log"
        if bare_path:  # only the tools the scripts need, so "not installed" can be simulated
            for t in ("sh", "bash", "find", "shuf", "head", "mktemp", "rm", "cat", "dirname", "sed", "grep", "cp",
                      "printf", "mkdir", "cmp", "env", "tr"):
                p = shutil.which(t)
                if p:
                    (self.bin / t).symlink_to(p)
            self.path = str(self.bin)
        else:
            self.path = f"{self.bin}:{os.environ['PATH']}"

    def stub(self, name, body=None):
        body = body if body is not None else f'echo "{name} $@" >> "{self.log}"'
        p = self.bin / name
        p.write_text(f"#!/bin/sh\n{body}\n")
        p.chmod(0o755)

    def env(self, **extra):
        e = {k: v for k, v in os.environ.items()
             if k not in ("DISPLAY", "WAYLAND_DISPLAY", "KITTY_WINDOW_ID", "GHOSTTY_RESOURCES_DIR", "WEZTERM_PANE",
                          "TERM_PROGRAM", "YEMI_FETCH_DONE", "YEMI_FETCH_IMAGES", "YEMI_ASCII_SCRIPT")}
        e.update({"HOME": str(self.home), "PATH": self.path, "TERM": "xterm-256color"})
        e.update(extra)
        return e

    def run(self, args, **env):
        return subprocess.run(args, env=self.env(**env), capture_output=True, text=True, timeout=60)

    def calls(self):
        return self.log.read_text().splitlines() if self.log.exists() else []

    def close(self):
        self._tmp.cleanup()


class YemiFetch(unittest.TestCase):
    def setUp(self):
        self.s = Sandbox()
        self.s.stub("fastfetch")
        self.images = self.s.home / "Pictures" / "fastfetch"
        self.images.mkdir(parents=True)

    def tearDown(self):
        self.s.close()

    def dry(self, **env):
        r = self.s.run([str(FETCH), "--dry-run"], **env)
        self.assertEqual(r.returncode, 0, r.stderr)
        return r.stdout.strip()

    def test_picks_a_random_image_on_an_image_terminal(self):
        for n in ("a.png", "b.JPG", "c.webp"):
            (self.images / n).write_bytes(b"x")
        (self.images / "notes.txt").write_text("not an image")
        (self.images / ".hidden.png").write_bytes(b"x")
        seen = {self.dry(KITTY_WINDOW_ID="1") for _ in range(30)}
        for line in seen:
            self.assertRegex(line, r"^fastfetch --logo .*/(a\.png|b\.JPG|c\.webp)$")
        self.assertGreater(len(seen), 1, "should be random")

    def test_ghostty_and_wezterm_count_as_image_terminals(self):
        (self.images / "a.png").write_bytes(b"x")
        for env in ({"GHOSTTY_RESOURCES_DIR": "/x"}, {"TERM": "xterm-kitty"}, {"WEZTERM_PANE": "1"}):
            self.assertIn("--logo", self.dry(**env))

    def test_other_terminals_get_plain_fastfetch_not_a_screen_of_escape_codes(self):
        (self.images / "a.png").write_bytes(b"x")
        self.assertEqual(self.dry(), "fastfetch")

    def test_no_images_means_plain_fastfetch(self):
        self.assertEqual(self.dry(KITTY_WINDOW_ID="1"), "fastfetch")
        shutil.rmtree(self.images)
        self.assertEqual(self.dry(KITTY_WINDOW_ID="1"), "fastfetch")

    def test_image_folder_can_be_moved(self):
        other = self.s.root / "pics"
        other.mkdir()
        (other / "x.gif").write_bytes(b"x")
        self.assertIn(str(other / "x.gif"), self.dry(KITTY_WINDOW_ID="1", YEMI_FETCH_IMAGES=str(other)))

    def test_ascii_script_hook_is_used_when_no_picture_is_possible(self):
        script = self.s.root / "ascii.sh"
        script.write_text("#!/bin/sh\necho '  /\\_/\\'\n")
        script.chmod(0o755)
        self.assertRegex(self.dry(YEMI_ASCII_SCRIPT=str(script)), r"^fastfetch --file-raw /")

    def test_ascii_script_that_prints_nothing_falls_back_to_plain(self):
        script = self.s.root / "ascii.sh"
        script.write_text("#!/bin/sh\nexit 0\n")
        script.chmod(0o755)
        self.assertEqual(self.dry(YEMI_ASCII_SCRIPT=str(script)), "fastfetch")

    def test_really_runs_fastfetch_with_the_chosen_logo(self):
        (self.images / "a.png").write_bytes(b"x")
        r = self.s.run([str(FETCH)], KITTY_WINDOW_ID="1")
        self.assertEqual(r.returncode, 0, r.stderr)
        self.assertEqual(self.s.calls(), [f"fastfetch --logo {self.images / 'a.png'}"])

    def test_missing_fastfetch_is_a_clear_error(self):
        s = Sandbox(bare_path=True)
        try:
            r = s.run([str(FETCH)])
            self.assertEqual(r.returncode, 1)
            self.assertIn("fastfetch is not installed", r.stderr)
        finally:
            s.close()


class RcSetup(unittest.TestCase):
    ORIGINAL = "export PATH=\"$HOME/bin:$PATH\"\nalias ll='ls -l'\nexport MY_TOKEN=\"keep-me\"\n"

    def setUp(self):
        self.s = Sandbox()
        self.bashrc = self.s.home / ".bashrc"
        self.bashrc.write_text(self.ORIGINAL)
        self.bashrc.chmod(0o755)
        self.zshrc = self.s.home / ".zshrc"

    def tearDown(self):
        self.s.close()

    def setup(self, *args):
        r = self.s.run(["bash", str(SETUP), *args])
        self.assertEqual(r.returncode, 0, r.stdout + r.stderr)
        return r

    def test_adds_one_marked_block_and_keeps_everything_else(self):
        self.setup()
        text = self.bashrc.read_text()
        self.assertTrue(text.startswith(self.ORIGINAL))
        self.assertEqual(text.count("# >>> yemi-shell >>>"), 1)
        self.assertIn(f'. "{ENV_DIR}/bash.sh"', text)
        self.assertEqual((self.s.home / ".bashrc.yemi-bak").read_text(), self.ORIGINAL)
        self.assertEqual(self.bashrc.stat().st_mode & 0o777, 0o755, "file mode must be kept")

    def test_second_run_changes_nothing(self):
        self.setup()
        first = self.bashrc.read_text()
        r = self.setup()
        self.assertIn("already up to date", r.stdout)
        self.assertEqual(self.bashrc.read_text(), first)

    def test_a_stale_block_is_refreshed_in_place(self):
        self.bashrc.write_text(self.ORIGINAL + "\n# >>> yemi-shell >>>\n. /old/place/bash.sh\n# <<< yemi-shell <<<\n"
                               + "alias after='true'\n")
        self.setup()
        text = self.bashrc.read_text()
        self.assertEqual(text.count("# >>> yemi-shell >>>"), 1)
        self.assertNotIn("/old/place", text)
        self.assertIn("alias after='true'", text)

    def test_remove_gives_the_original_back(self):
        self.setup()
        self.setup("--remove")
        self.assertEqual(self.bashrc.read_text().strip(), self.ORIGINAL.strip())

    def test_dry_run_changes_nothing(self):
        r = self.setup("--dry-run")
        self.assertIn("adding/refreshing", r.stdout)
        self.assertEqual(self.bashrc.read_text(), self.ORIGINAL)
        self.assertFalse((self.s.home / ".bashrc.yemi-bak").exists())

    def test_missing_bashrc_is_created_with_just_the_block(self):
        self.bashrc.unlink()
        self.setup()
        self.assertIn(f'. "{ENV_DIR}/bash.sh"', self.bashrc.read_text())

    def test_zsh_block_and_p10k_seed_when_zshrc_exists(self):
        self.zshrc.write_text("export A=1\n")
        self.setup()
        self.assertIn(f'. "{ENV_DIR}/zsh.zsh"', self.zshrc.read_text())
        self.assertEqual((self.s.home / ".p10k.zsh").read_text(), (ENV_DIR / "p10k.zsh").read_text())

    def test_an_existing_p10k_config_is_never_overwritten(self):
        self.zshrc.write_text("export A=1\n")
        (self.s.home / ".p10k.zsh").write_text("mine\n")
        self.setup()
        self.assertEqual((self.s.home / ".p10k.zsh").read_text(), "mine\n")

    def test_zsh_is_left_alone_when_not_installed_and_no_zshrc(self):
        s = Sandbox(bare_path=True)
        try:
            (s.home / ".bashrc").write_text("x=1\n")
            r = s.run(["bash", str(SETUP)])
            self.assertEqual(r.returncode, 0, r.stderr)
            self.assertFalse((s.home / ".zshrc").exists())
            self.assertFalse((s.home / ".p10k.zsh").exists())
        finally:
            s.close()

    def test_unknown_option_is_an_error(self):
        r = self.s.run(["bash", str(SETUP), "--wat"])
        self.assertEqual(r.returncode, 2)


class Snippets(unittest.TestCase):
    def setUp(self):
        self.s = Sandbox()
        self.s.stub("fastfetch")

    def tearDown(self):
        self.s.close()

    def test_bash_snippet_does_nothing_in_a_non_interactive_shell(self):
        r = self.s.run(["bash", "-c", f'. "{ENV_DIR}/bash.sh"; type fetch'], DISPLAY=":0")
        self.assertNotEqual(r.returncode, 0)
        self.assertEqual(self.s.calls(), [])

    def test_bash_snippet_defines_fetch_and_greets_once(self):
        r = self.s.run(["bash", "--norc", "-ic",
                        f'. "{ENV_DIR}/bash.sh"; type fetch >/dev/null && echo has-fetch; bash --norc -ic ". \\"{ENV_DIR}/bash.sh\\"" '],
                       DISPLAY=":0")
        self.assertIn("has-fetch", r.stdout)
        self.assertEqual(self.s.calls(), ["fastfetch "], "the nested shell must not greet again")

    def test_bash_snippet_stays_quiet_without_a_display(self):
        self.s.run(["bash", "--norc", "-ic", f'. "{ENV_DIR}/bash.sh"'])
        self.assertEqual(self.s.calls(), [])

    @unittest.skipUnless(shutil.which("zsh"), "zsh not installed")
    def test_zsh_snippet_defines_fetch_and_is_quiet_without_a_display(self):
        r = self.s.run(["zsh", "-f", "-ic", f'source "{ENV_DIR}/zsh.zsh"; whence -w fetch'])
        self.assertIn("fetch: function", r.stdout)
        self.assertEqual(self.s.calls(), [])

    @unittest.skipUnless(shutil.which("fish"), "fish not installed")
    def test_fish_files_are_valid_syntax(self):
        for f in (REPO / "fish" / "conf.d" / "fastfetch.fish", REPO / "fish" / "tide-settings.fish",
                  ENV_DIR / "dump-tide.fish"):
            r = subprocess.run(["fish", "-n", str(f)], capture_output=True, text=True)
            self.assertEqual(r.returncode, 0, f"{f}: {r.stderr}")

    @unittest.skipUnless(shutil.which("fish"), "fish not installed")
    def test_fish_conf_d_greets_once_and_defines_fetch(self):
        s = self.s
        env = s.env(WAYLAND_DISPLAY="wayland-1", RICE_HOME=str(REPO), XDG_CONFIG_HOME=str(s.home / ".config"))
        (s.home / ".config").mkdir()
        # RICE_HOME=REPO so the real yemi-fetch runs; its fastfetch is our stub
        r = subprocess.run(["fish", "-i", "-c", f'source "{REPO}/fish/conf.d/fastfetch.fish"; functions -q fetch; and echo has-fetch'],
                           env=env, capture_output=True, text=True, timeout=60)
        self.assertIn("has-fetch", r.stdout, r.stderr)
        self.assertEqual(s.calls(), ["fastfetch "])

    @unittest.skipUnless(shutil.which("fish"), "fish not installed")
    def test_tide_settings_apply_cleanly_and_completely(self):
        s = self.s
        (s.home / ".config" / "fish").mkdir(parents=True)
        settings = REPO / "fish" / "tide-settings.fish"
        wanted = len(re.findall(r"(?m)^set -U tide_", settings.read_text()))
        self.assertGreater(wanted, 100)
        env = s.env(XDG_CONFIG_HOME=str(s.home / ".config"))
        r = subprocess.run(["fish", "-c", f'source "{settings}"; set -nU | string match -r "^tide_.*" | count'],
                           env=env, capture_output=True, text=True, timeout=60)
        self.assertEqual(r.stdout.strip(), str(wanted), r.stderr)
        # a value with a space or glyph survives the round trip
        r = subprocess.run(["fish", "-c", f'source "{settings}"; echo $tide_left_prompt_items'],
                           env=env, capture_output=True, text=True, timeout=60)
        self.assertIn("pwd", r.stdout)


class FishPlugins(unittest.TestCase):
    def test_plugins_are_pinned_to_versions(self):
        lines = [l for l in (REPO / "fish" / "fish_plugins").read_text().splitlines() if l.strip()]
        names = {l.split("@")[0].lower(): l for l in lines}
        for need in ("jorgebucaran/fisher", "jorgebucaran/nvm.fish", "ilancosman/tide"):
            self.assertIn(need, names)
            self.assertRegex(names[need], r"@v?\d", f"{need} must be pinned")
        self.assertTrue(lines[0].startswith("jorgebucaran/fisher@"), "setup-fish.sh bootstraps the first line")

    def test_only_our_own_fish_files_are_tracked(self):
        r = subprocess.run(["git", "-C", str(REPO), "ls-files", "fish"], capture_output=True, text=True)
        if r.returncode != 0:
            self.skipTest("not a git checkout")
        allowed = {"fish/auto-Niri.fish", "fish/config.fish", "fish/fish_plugins", "fish/tide-settings.fish",
                   "fish/conf.d/fastfetch.fish", "fish/conf.d/inir-env.fish", "fish/conf.d/inir-path.fish",
                   "fish/conf.d/yemi-island.fish"}
        extra = set(r.stdout.split()) - allowed
        self.assertEqual(extra, set(), "plugin files must come from fisher, not be copied into the repo")

    def test_setup_fish_dry_run_bootstraps_fisher_when_missing(self):
        s = Sandbox()
        try:
            s.stub("fish", "exit 1")  # `functions -q fisher` fails: fisher is not installed
            r = s.run(["bash", str(SETUP_FISH), "--dry-run"], YEMI_FISH_DIR=str(REPO / "fish"))
            self.assertEqual(r.returncode, 0, r.stdout + r.stderr)
            self.assertIn("git clone --depth 1 --branch 4.4.8", r.stdout)
            self.assertIn("applying the tide prompt settings", r.stdout)
        finally:
            s.close()

    def test_setup_fish_updates_when_fisher_exists_and_keeps_prompt_settings_after_the_first_run(self):
        s = Sandbox()
        try:
            s.stub("fish", f'echo "fish $@" >> "{s.log}"; case "$*" in *"set -q _yemi_tide_applied"*) echo yes;; esac; exit 0')
            r = s.run(["bash", str(SETUP_FISH)], YEMI_FISH_DIR=str(REPO / "fish"))
            self.assertEqual(r.returncode, 0, r.stdout + r.stderr)
            self.assertIn("fisher update", " ".join(s.calls()))
            self.assertIn("already applied", r.stdout)
            self.assertNotIn("tide-settings", " ".join(s.calls()))
        finally:
            s.close()


class NoSecrets(unittest.TestCase):
    """Nothing git would add may contain a key or token. (~/.bashrc of the owner has some: they must never be
    copied into shell-env/, so this scans the lot.)"""

    PATTERNS = {
        "github token": r"gh[pousr]_[A-Za-z0-9]{30,}",
        "github fine-grained token": r"github_pat_[A-Za-z0-9_]{30,}",
        "context7 key": r"ctx7sk-[0-9a-f-]{20,}",
        "openai-style key": r"sk-[A-Za-z0-9]{32,}",
        "aws key id": r"AKIA[0-9A-Z]{16}",
        "slack token": r"xox[baprs]-[0-9A-Za-z-]{10,}",
        "private key": r"-----BEGIN (?:RSA |OPENSSH |EC |DSA )?PRIVATE KEY-----",
    }

    def files(self):
        r = subprocess.run(["git", "-C", str(REPO), "ls-files", "-co", "--exclude-standard"],
                           capture_output=True, text=True)
        if r.returncode != 0:
            self.skipTest("not a git checkout")
        for rel in r.stdout.splitlines():
            p = REPO / rel
            if p.is_file() and p.stat().st_size < 2_000_000 and not rel.startswith("screenshots/"):
                yield rel, p

    def test_no_secret_in_any_file_git_would_track(self):
        hits = []
        for rel, p in self.files():
            try:
                text = p.read_text(errors="ignore")
            except OSError:
                continue
            for name, pat in self.PATTERNS.items():
                if re.search(pat, text):
                    hits.append(f"{rel}: {name}")
        self.assertEqual(hits, [], "secret-looking strings found (values not shown)")

    def test_the_scanner_itself_catches_a_planted_token(self):
        fake = "gh" + "p_" + "A" * 36
        self.assertTrue(re.search(self.PATTERNS["github token"], f"export X={fake}"))


if __name__ == "__main__":
    unittest.main()
