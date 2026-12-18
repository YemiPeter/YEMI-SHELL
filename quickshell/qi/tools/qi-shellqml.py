#!/usr/bin/env python3
"""The shell.qml step of Quickintosh's build (rice.nix builtins.replaceStrings), for qi-assemble.py."""
import sys
src, ipc, dst = sys.argv[1:]
s = open(src, encoding='utf-8').read()
reps = [("    id: appRoot", "    id: appRoot\n" + open(ipc, encoding='utf-8').read()),
        ("model: appRoot.interfaceShown ? Quickshell.screens : []", "model: appRoot.interfaceShown && appRoot.riceBarVisible ? Quickshell.screens : []"),
        ("active: appRoot.interfaceShown; Dock {}", "active: appRoot.interfaceShown && ShellConfig.options.dockAppearance.enable; Dock {}")]
for a, b in reps:
    s = s.replace(a, b)
open(dst, 'w', encoding='utf-8').write(s)
