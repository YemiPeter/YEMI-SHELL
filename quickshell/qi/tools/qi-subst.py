#!/usr/bin/env python3
"""Stand-in for nixpkgs' substituteInPlace (used by qi-assemble.py).

    qi-subst.py FILE... --replace-fail OLD NEW [--replace OLD NEW] [--replace-warn OLD NEW]...
"""
import sys
args = sys.argv[1:]
files = []
while args and not args[0].startswith('--'):
    files.append(args.pop(0))
reps = []
while args:
    flag, old, new = args[0], args[1], args[2]; args = args[3:]
    reps.append((flag, old, new))
bad = 0
for f in files:
    s = open(f, encoding='utf-8').read()
    for flag, old, new in reps:
        if old not in s:
            if flag == '--replace-fail':
                print('substituteInPlace: pattern not found in %s: %r' % (f, old[:80]), file=sys.stderr); bad = 1
            continue
        s = s.replace(old, new)
    open(f, 'w', encoding='utf-8').write(s)
sys.exit(bad)
