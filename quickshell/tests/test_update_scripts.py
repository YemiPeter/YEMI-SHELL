"""Tests for scripts/check-update.sh and scripts/apply-update.sh (release-tag
based updates), run against throwaway git repos with a local bare "origin".

Run:  python3 -m unittest discover -s quickshell/tests -v
"""
import os
import subprocess
import tempfile
import unittest
from pathlib import Path

SCRIPTS = Path(__file__).resolve().parent.parent / "scripts"
GIT_ENV = dict(os.environ, GIT_AUTHOR_NAME="t", GIT_AUTHOR_EMAIL="t@t", GIT_COMMITTER_NAME="t",
               GIT_COMMITTER_EMAIL="t@t", GIT_CONFIG_GLOBAL="/dev/null", GIT_CONFIG_SYSTEM="/dev/null")


def git(cwd, *args):
    r = subprocess.run(["git", "-C", str(cwd), *args], env=GIT_ENV, capture_output=True, text=True)
    assert r.returncode == 0, (args, r.stderr)
    return r.stdout.strip()


class Updates(unittest.TestCase):
    def setUp(self):
        self.tmp = tempfile.TemporaryDirectory()
        b = Path(self.tmp.name)
        self.origin = b / "origin.git"
        subprocess.run(["git", "init", "-q", "--bare", "-b", "main", str(self.origin)], check=True, env=GIT_ENV)
        # a publisher clone that makes releases on origin
        self.pub = b / "pub"
        subprocess.run(["git", "clone", "-q", str(self.origin), str(self.pub)], check=True, env=GIT_ENV, stderr=subprocess.DEVNULL)
        git(self.pub, "checkout", "-q", "-b", "main")
        self.commit(self.pub, "one")
        self.tag("v1.0.0-beta.1")
        git(self.pub, "push", "-q", "origin", "main", "--tags")
        # the "installed" repo
        self.repo = b / "installed"
        subprocess.run(["git", "clone", "-q", str(self.origin), str(self.repo)], check=True, env=GIT_ENV)
        self.env = dict(GIT_ENV, RICE_REPO=str(self.repo), HOME=str(b / "home"), RICE_HOME=str(b / "elsewhere"))

    def tearDown(self):
        self.tmp.cleanup()

    def commit(self, where, name):
        (Path(where) / name).write_text(name)
        git(where, "add", name)
        git(where, "commit", "-q", "-m", name)

    def tag(self, name):
        git(self.pub, "tag", name)

    def release(self, name, push=True):
        self.commit(self.pub, "f-" + name)
        self.tag(name)
        if push:
            git(self.pub, "push", "-q", "origin", "main", "--tags")

    def run_sh(self, script, *args, env=None):
        return subprocess.run(["bash", str(SCRIPTS / script), *args], env=env or self.env,
                              capture_output=True, text=True)

    def check(self):
        r = self.run_sh("check-update.sh", "check")
        return r.returncode, r.stdout.strip()

    # ── check ────────────────────────────────────────────────────────────────
    def test_up_to_date_at_the_newest_tag(self):
        self.assertEqual(self.check(), (0, "up-to-date v1.0.0-beta.1"))

    def test_new_release_on_origin_is_reported(self):
        self.release("v1.0.0")
        self.assertEqual(self.check(), (0, "update-available v1.0.0"))

    def test_untagged_commits_on_origin_are_not_an_update(self):
        self.commit(self.pub, "wip"); git(self.pub, "push", "-q", "origin", "main")
        self.assertEqual(self.check(), (0, "up-to-date v1.0.0-beta.1"))

    def test_development_checkout_ahead_of_the_tag_is_up_to_date(self):
        self.commit(self.repo, "local work")
        self.assertEqual(self.check(), (0, "up-to-date v1.0.0-beta.1"))

    def test_release_sorts_after_its_prerelease_and_2_10_after_2_9(self):
        for t in ("v1.0.0-rc.1", "v1.0.0", "v1.9.0", "v1.10.0"):
            self.release(t)
        self.assertEqual(self.check(), (0, "update-available v1.10.0"))

    def test_non_release_tags_are_ignored(self):
        self.release("nightly")
        self.assertEqual(self.check(), (0, "up-to-date v1.0.0-beta.1"))

    def test_no_tags(self):
        git(self.pub, "tag", "-d", "v1.0.0-beta.1"); git(self.pub, "push", "-q", "origin", ":refs/tags/v1.0.0-beta.1")
        git(self.repo, "tag", "-d", "v1.0.0-beta.1")
        self.assertEqual(self.check(), (0, "no-tags"))

    def test_unreachable_origin_exits_1(self):
        git(self.repo, "remote", "set-url", "origin", str(Path(self.tmp.name) / "gone.git"))
        self.assertEqual(self.check()[0], 1)

    def test_no_repo_exits_2(self):
        env = dict(self.env); env.pop("RICE_REPO")
        r = self.run_sh("check-update.sh", "check", env=env)
        self.assertEqual(r.returncode, 2)

    def test_repo_falls_back_to_rice_home_when_it_is_a_checkout(self):
        env = dict(self.env, RICE_HOME=str(self.repo)); env.pop("RICE_REPO")
        self.assertEqual(self.run_sh("check-update.sh", "repo", env=env).stdout.strip(), str(self.repo))

    def test_version(self):
        out = self.run_sh("check-update.sh", "version").stdout.split()
        self.assertTrue(out[0].startswith("v1.0.0-beta.1"), out)
        self.assertRegex(out[1], r"^\d{4}-\d\d-\d\d$")

    # ── apply ────────────────────────────────────────────────────────────────
    def test_apply_moves_to_the_tag_not_to_newer_untagged_main(self):
        self.release("v1.0.0")
        self.commit(self.pub, "after the release"); git(self.pub, "push", "-q", "origin", "main")
        r = self.run_sh("apply-update.sh")
        self.assertEqual(r.returncode, 0, r.stderr)
        self.assertTrue(r.stdout.startswith("updated-not-installed v1.0.0"), r.stdout)   # RICE_HOME differs
        self.assertEqual(git(self.repo, "rev-parse", "HEAD"), git(self.repo, "rev-parse", "v1.0.0"))
        self.assertFalse((self.repo / "after the release").exists())

    def test_apply_on_the_live_config_repo_says_updated(self):
        self.release("v1.0.0")
        env = dict(self.env, RICE_HOME=str(self.repo))
        self.assertEqual(self.run_sh("apply-update.sh", env=env).stdout.strip(), "updated v1.0.0")

    def test_apply_when_current_changes_nothing(self):
        head = git(self.repo, "rev-parse", "HEAD")
        r = self.run_sh("apply-update.sh")
        self.assertEqual((r.returncode, r.stdout.strip()), (0, "current v1.0.0-beta.1"))
        self.assertEqual(git(self.repo, "rev-parse", "HEAD"), head)

    def test_apply_refuses_when_local_history_diverged_and_keeps_it(self):
        self.commit(self.repo, "my own commit")
        self.release("v1.0.0")
        mine = git(self.repo, "rev-parse", "HEAD")
        r = self.run_sh("apply-update.sh")
        self.assertEqual(r.returncode, 1)
        self.assertIn("cannot fast-forward", r.stderr)
        self.assertEqual(git(self.repo, "rev-parse", "HEAD"), mine)
        self.assertTrue((self.repo / "my own commit").exists())

    def test_apply_with_unreachable_origin_exits_1(self):
        git(self.repo, "remote", "set-url", "origin", str(Path(self.tmp.name) / "gone.git"))
        self.assertEqual(self.run_sh("apply-update.sh").returncode, 1)


if __name__ == "__main__":
    unittest.main()
