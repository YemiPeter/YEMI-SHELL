#!/usr/bin/env python3
"""Rewrites the `import qs.qi.* as QiModuleN` block in quickshell/shell.qml and qi-settings.qml.

Quickshell only registers a qs.* folder as a module when the root file imports it; files
loaded later by a Loader cannot (docs/QUICKINTOSH-IMPORT.md, phase 3). This lists every
qs.qi module the shell's QML imports and writes the same block into both roots.
tests/test_qi_safety.py checks the result.    python3 quickshell/qi/tools/qi-register.py
"""
import os, re

ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
used = set()
for d, _, files in os.walk(ROOT):
    rel = os.path.relpath(d, ROOT).split(os.sep)
    if "tests" in rel or "tools" in rel or "attic" in rel:
        continue
    for f in files:
        if f.endswith(".qml"):
            text = open(os.path.join(d, f), encoding="utf-8", errors="replace").read()
            # skip the registration lines themselves (they would keep a module listed forever)
            used |= {m for m, rest in re.findall(r"^import (qs\.qi\.[A-Za-z0-9_.]+)(.*)$", text, re.M)
                     if "as QiModule" not in rest}
# Folders whose files are loaded by path (Loader source / Qt.createComponent), not imported:
# registering them still lets Quickshell list their sibling types for one another.
used |= {"qs.qi.ui.settings.pages", "qs.qi.yemi.settingspages"}
block = "\n".join("import %s as QiModule%d" % (m, i) for i, m in enumerate(sorted(used))) + "\n"
for name in ("shell.qml", "qi-settings.qml"):
    path = os.path.join(ROOT, name)
    s = open(path, encoding="utf-8").read()
    s, n = re.subn(r"(?:import qs\.qi\.[^\n]* as QiModule\d+\n)+", lambda m: block, s, count=1)
    assert n == 1, name + ": no QiModule block"
    open(path, "w", encoding="utf-8").write(s)
    print(name, len(used), "modules")
