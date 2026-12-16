#!/usr/bin/env python3
"""Reader and validator for deps/manifest.toml (Python 3.11+, standard library only).

install.sh and the doctor ask this script instead of parsing TOML themselves.

    manifest.py validate                     check the file; print every problem; exit 1 if any
    manifest.py packages [--tier T,..] [--group G,..]
    manifest.py modules  [--group G,..]
    manifest.py services [--group G,..]
    manifest.py steps
    manifest.py git
    manifest.py json                         the whole file as JSON (for the doctor)

List commands print one record per line, fields separated by "|" (list fields joined with ","), so bash can
`IFS='|' read -r a b c`. Groups: an entry with no group is always included; an entry with a group is included
only when that group is in --group (or when --group is not given).
Use --manifest PATH to read another file (default: the manifest next to this script).
"""
import argparse
import json
import re
import sys
import tomllib
from pathlib import Path

HERE = Path(__file__).resolve().parent
TIERS = ("core", "recommended", "optional")
GROUPS = ("hyprland", "niri")
SCOPES = ("system", "user")
MODES = ("now", "enable")
SHA = re.compile(r"^[0-9a-f]{40}$")
NAME = re.compile(r"^[A-Za-z0-9][A-Za-z0-9._+@-]*$")

SCHEMAS = {
    "package": {"required": {"name", "tier", "why"}, "optional": {"alt", "group", "check"}},
    "module": {"required": {"name", "src", "dest", "why"}, "optional": {"group", "keep", "exclude"}},
    "service": {"required": {"unit", "scope", "mode", "why"}, "optional": {"group", "file"}},
    "step": {"required": {"name", "cmd", "why"}, "optional": {"network", "requires", "group", "confirm"}},
    "git": {"required": {"name", "url", "ref", "why"}, "optional": {"dest", "build", "link", "check", "group"}},
}


def load(path):
    with open(path, "rb") as f:
        return tomllib.load(f)


def problems(m):
    """Every problem in the manifest, as readable strings. Empty list = valid."""
    out = []
    if m.get("schema") != 1:
        out.append("schema must be 1")
    for section in m:
        if section != "schema" and section not in SCHEMAS:
            out.append(f"unknown section [[{section}]]")
    for kind, spec in SCHEMAS.items():
        seen = set()
        for i, e in enumerate(m.get(kind, [])):
            label = f"[[{kind}]] #{i + 1} ({e.get('name') or e.get('unit') or '?'})"
            for k in spec["required"] - set(e):
                out.append(f"{label}: missing '{k}'")
            for k in set(e) - spec["required"] - spec["optional"]:
                out.append(f"{label}: unknown field '{k}'")
            ident = e.get("name") or e.get("unit")
            if ident:
                if not NAME.match(ident):
                    out.append(f"{label}: bad name '{ident}'")
                if ident in seen:
                    out.append(f"{label}: duplicate name")
                seen.add(ident)
            if e.get("group", "") not in ("",) + GROUPS:
                out.append(f"{label}: group must be one of {GROUPS}")
            if not str(e.get("why", "")).strip():
                out.append(f"{label}: 'why' must not be empty")

    for e in m.get("package", []):
        if e.get("tier") not in TIERS:
            out.append(f"package {e.get('name')}: tier must be one of {TIERS}")
        if "alt" in e and not (isinstance(e["alt"], list) and all(isinstance(a, str) for a in e["alt"])):
            out.append(f"package {e.get('name')}: alt must be a list of names")
    for e in m.get("module", []):
        for k in ("src", "dest"):
            v = str(e.get(k, ""))
            if v.startswith("/") or ".." in Path(v).parts:
                out.append(f"module {e.get('name')}: {k} must be a relative path without '..' (dest is relative to $HOME)")
        if not str(e.get("dest", "")).startswith(".config/"):
            out.append(f"module {e.get('name')}: dest must live under .config/")
    for e in m.get("service", []):
        if e.get("scope") not in SCOPES:
            out.append(f"service {e.get('unit')}: scope must be one of {SCOPES}")
        if e.get("mode") not in MODES:
            out.append(f"service {e.get('unit')}: mode must be one of {MODES}")
        if not str(e.get("unit", "")).endswith((".service", ".socket", ".timer", ".target")):
            out.append(f"service {e.get('unit')}: unit needs a .service/.socket/.timer/.target suffix")
    for e in m.get("git", []):
        ref = str(e.get("ref", ""))
        # v1 rule: every third-party git dependency is pinned. A 40-hex commit or a tag; never a branch name.
        if not (SHA.match(ref) or re.match(r"^v?\d+(\.\d+)*([-.\w]*)?$", ref)) or ref in ("main", "master", "HEAD", "latest"):
            out.append(f"git {e.get('name')}: ref must be a full commit or a version tag, not '{ref}'")
        if not str(e.get("url", "")).startswith(("https://", "file://")):
            out.append(f"git {e.get('name')}: url must be https://")
    return out


def wanted(e, groups):
    g = e.get("group", "")
    return not g or groups is None or g in groups


def csv(v):
    return ",".join(v) if isinstance(v, list) else str(v)


def emit(fields):
    print("|".join(str(f).replace("|", "/") for f in fields))


def main(argv=None):
    ap = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    ap.add_argument("cmd", choices=["validate", "packages", "modules", "services", "steps", "git", "json"])
    ap.add_argument("--manifest", default=str(HERE / "manifest.toml"))
    ap.add_argument("--tier", default=None)
    ap.add_argument("--group", default=None, help="comma list of compositor groups to include")
    a = ap.parse_args(argv)

    try:
        m = load(a.manifest)
    except (OSError, tomllib.TOMLDecodeError) as e:
        print(f"manifest: cannot read {a.manifest}: {e}", file=sys.stderr)
        return 1

    if a.cmd == "validate":
        errs = problems(m)
        for e in errs:
            print(f"manifest: {e}", file=sys.stderr)
        if not errs:
            n = {k: len(m.get(k, [])) for k in SCHEMAS}
            print("manifest ok: " + ", ".join(f"{v} {k}" for k, v in n.items()))
        return 1 if errs else 0

    errs = problems(m)
    if errs:
        for e in errs:
            print(f"manifest: {e}", file=sys.stderr)
        return 1

    groups = set(a.group.split(",")) - {""} if a.group is not None else None
    tiers = set(a.tier.split(",")) if a.tier else set(TIERS)

    if a.cmd == "json":
        print(json.dumps(m, indent=2))
    elif a.cmd == "packages":
        for e in m.get("package", []):
            if e["tier"] in tiers and wanted(e, groups):
                emit([e["name"], csv(e.get("alt", [])), e["tier"], e.get("group", ""), e["why"], e.get("check", "")])
    elif a.cmd == "modules":
        for e in m.get("module", []):
            if wanted(e, groups):
                emit([e["name"], e["src"], e["dest"], e.get("group", ""), csv(e.get("exclude", [])),
                      csv(e.get("keep", [])), e["why"]])
    elif a.cmd == "services":
        for e in m.get("service", []):
            if wanted(e, groups):
                emit([e["unit"], e["scope"], e["mode"], e.get("group", ""), e.get("file", ""), e["why"]])
    elif a.cmd == "steps":
        for e in m.get("step", []):
            if wanted(e, groups):
                emit([e["name"], e["cmd"], str(bool(e.get("network"))).lower(), e.get("requires", ""), e.get("confirm", ""), e["why"]])
    elif a.cmd == "git":
        for e in m.get("git", []):
            if wanted(e, groups):
                emit([e["name"], e["url"], e["ref"], e.get("dest", ""), e.get("build", ""), csv(e.get("link", [])),
                      e.get("check", ""), e["why"]])
    return 0


if __name__ == "__main__":
    sys.exit(main())
