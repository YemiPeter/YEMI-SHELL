#!/usr/bin/env python3
"""Assemble the finished Quickintosh shell without Nix (docs/QUICKINTOSH-IMPORT.md).

Quickintosh's real shell is upstream/quickintosh (Lickintosh) plus rosa's island,
patched at build time by ~110 steps in modules/rice.nix (quickintoshRoot's
installPhase). This reads that installPhase and runs it as bash with local
paths, into an output folder outside the YEMI-Shell repo:

    python3 qi/tools/qi-assemble.py <quickintosh checkout> <inputs dir> <out dir>

<inputs dir> holds rosa/ and noctalia-legacy/ at the revisions in flake.lock.
Nix-only inputs (prebuilt binaries, icon banks, extra Python envs) become
placeholder paths under <out>/.missing/<name>; the step log says which ran.
Nothing outside <out dir> is written.
"""
import os, re, subprocess, sys

def main(repo, inputs, out):
    nix = open(os.path.join(repo, 'modules', 'rice.nix'), encoding='utf-8').read()
    start = nix.index('quickintoshRoot = pkgs.stdenvNoCC.mkDerivation')
    a = nix.index("installPhase = ''", start) + len("installPhase = ''")
    b = nix.index("\n    '';", a)
    body = nix[a:b]
    pm = re.search(r'patches = \[([^\]]*)\];', nix[start:a])
    patches = pm.group(1).split() if pm else []
    # The shell.qml line is a Nix string expression: do it in Python instead.
    sq = re.search(r"      cp \$\{pkgs\.writeText \"quickintosh-shell\.qml\".*?\$out/shell\.qml\n", body, re.S)
    body = body[:sq.start()] + '      python3 "$QI_TOOLS/qi-shellqml.py" "$SRC/shell.qml" "$MOD/quickintosh/ipc.qml" "$out/shell.qml"\n' + body[sq.end():]
    missing = set()
    def sub(m):
        e = m.group(1)
        if re.fullmatch(r'pkgs\.python3|[a-zA-Z]+Python', e): return '/usr'
        simple = {'quickintosh-src': '$SRC', 'rosa-src': '$INPUTS/rosa', 'noctaliaLegacyBase': '$INPUTS/noctalia-legacy-pkg',
                  'pkgs.librsvg': '/usr', 'pkgs.ffmpeg': '/usr', 'pkgs.util-linux': '/usr', 'pkgs.tzdata': '/usr',
                  'pkgs.xkeyboard_config': '/usr', 'pkgs.fuse3': '/usr', 'pkgs.rclone': '/usr',
                  'pkgs.qt6.qtshadertools': '/usr/lib/qt6'}
        if e in simple: return simple[e]
        if e.startswith('./'): return '$MOD/' + e[2:]
        if e.startswith('../'): return '$REPO/' + e[3:]
        missing.add(e); return '$out/.missing/' + re.sub(r'[^A-Za-z0-9]+', '_', e)
    body = body.replace("''${", "${")
    body = re.sub(r'\$\{([^}]+)\}', sub, body)
    script = '\n'.join([
        'set -u', 'out="$1"; SRC="$2"; MOD="$3"; REPO="$4"; INPUTS="$5"; QI_TOOLS="$6"',
        'PATH="/usr/lib/qt6/bin:$PATH"', 'mkdir -p "$out/.missing"',
        # unpack: a writable copy of the source (icons_desktop linked, as upstream), then the patches
        'work="$out/.src"; rm -rf "$work"; mkdir -p "$work/assets"',
        'for e in "$SRC"/*; do if [ "$(basename "$e")" = assets ]; then for a in "$e"/*; do if [ "$(basename "$a")" = icons_desktop ]; then ln -s "$a" "$work/assets/icons_desktop"; else cp -r "$a" "$work/assets/"; fi; done; else cp -r "$e" "$work/"; fi; done',
        'chmod -R u+w "$work"; cd "$work"',
    ] + ['patch -p1 -s < "$MOD/%s" || echo "FAILED patch %s" >&2' % (q[2:], q) for q in patches] + [
        'substituteInPlace() { python3 "$QI_TOOLS/qi-subst.py" "$@"; }',
        # Nix rewrites script interpreters to store paths; not needed outside Nix.
        'patchShebangs() { :; }',
        # a failing step is logged and the rest still runs
        "trap 'echo \"FAILED line $LINENO: $BASH_COMMAND\" >&2' ERR",
    ]) + '\n' + body
    # the noctalia package layout: share/noctalia-shell = the source tree
    os.makedirs(os.path.join(inputs, 'noctalia-legacy-pkg', 'share'), exist_ok=True)
    link = os.path.join(inputs, 'noctalia-legacy-pkg', 'share', 'noctalia-shell')
    if not os.path.exists(link): os.symlink(os.path.join(inputs, 'noctalia-legacy'), link)
    os.makedirs(out, exist_ok=True)
    open(os.path.join(out, '.assemble.sh'), 'w').write(script)
    print('placeholders for Nix-only inputs:', ', '.join(sorted(missing)))
    tools = os.path.dirname(os.path.abspath(__file__))
    r = subprocess.run(['bash', os.path.join(out, '.assemble.sh'), out, os.path.join(repo, 'upstream', 'quickintosh'),
                        os.path.join(repo, 'modules'), repo, inputs, tools])
    return r.returncode

if __name__ == '__main__':
    if len(sys.argv) != 4: print(__doc__); sys.exit(2)
    sys.exit(main(*[os.path.abspath(p) for p in sys.argv[1:]]))
