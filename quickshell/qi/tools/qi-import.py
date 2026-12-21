#!/usr/bin/env python3
"""Copy files from a Quickintosh checkout into quickshell/qi/ (docs/QUICKINTOSH-IMPORT.md).

    python3 qi/tools/qi-import.py <quickintosh checkout> <path under upstream/quickintosh> [...]

Imports are rewritten so the copy is self-contained under qs.qi:
    qs.services   -> qs.qi.services      qs.components -> qs.qi.components
    qs.ui         -> qs.qi.ui
Each copied QML/JS file gets a one-line origin header. A file that already
exists is never overwritten (we edit our copies; pass --force to re-copy one
on purpose). The upstream revision is recorded in qi/SOURCES.txt.
"""
import os, re, subprocess, sys, shutil

HERE = os.path.dirname(os.path.abspath(__file__))
QI = os.path.dirname(HERE)
RULES = [
    # every `qs.<folder>` of theirs lives under qs.qi here
    (r'\bqs\.(?!qi\b)([A-Za-z_][A-Za-z0-9_]*)', r'qs.qi.\1'),
    # their files find their own scripts and assets from the shell folder; ours sit in qi/
    (r'\bQuickshell\.shellDir\b(?! \+ "/qi")', '(Quickshell.shellDir + "/qi")'),
    (r'\bQuickshell\.shellPath\(\s*(["\'])(?!qi/)', r'Quickshell.shellPath(\1qi/'),
    # Quickshell's root:/ URLs (shader files and the like) point at the shell folder too
    (r'(["\'])root:/(?!qi/)', r'\1root:/qi/'),
]

# Never copied into the repo: Apple's fonts and the MacTahoe icon trees are not
# ours to publish (docs/QUICKINTOSH-IMPORT.md, "What cannot come over").
BLOCKED = [re.compile(p) for p in (r'(^|/)assets/fonts/', r'(^|/)icons_desktop(/|$)', r'(?i)(^|/)SF-?(Pro|Mono|Compact)', r'(?i)NewYork',
    # Apple artwork in their assets (System Settings tiles, SF Symbols renders, Finder, App Store,
    # Mac and AirPods pictures, Launchpad, macOS wallpapers and cursors, Apple's notification tones and ringtones): qi/tools/qi-icons.mjs
    # draws Lucide stand-ins at these paths instead.
    r'(^|/)assets/icons/(?!notch/|music/|menu-actions/|yemi/)', r'(^|/)assets/pngs/(launchpad|ai)',
    r'(^|/)assets/control-gallery/widget-', r'(^|/)assets/appearance-previews/style-',
    r'(^|/)assets/wallpapers/', r'(^|/)notification-sounds/assets/', r'(^|/)rosa/ringtones/', r'(^|/)assets/MacOS-Tahoe-Cursor/', r'(^|/)assets/readme/')]

def main(argv):
    force = '--force' in argv
    args = [a for a in argv if a != '--force']
    if len(args) < 2:
        print(__doc__); return 2
    repo, paths = args[0], args[1:]
    # A Quickintosh checkout (its upstream/quickintosh) or an assembled tree from
    # qi-assemble.py (the finished shell; preferred: it has all the build patches).
    up = os.path.join(repo, 'upstream', 'quickintosh')
    if not os.path.isdir(up):
        up = repo
    rev = subprocess.run(['git', '-C', os.path.join(repo, '.src') if os.path.isdir(os.path.join(repo, '.src')) else repo, 'rev-parse', 'HEAD'], capture_output=True, text=True).stdout.strip() or os.environ.get('QI_REV', 'assembled')
    for rel in paths:
        src_root = os.path.join(up, rel)
        files = [src_root] if os.path.isfile(src_root) else [os.path.join(d, f) for d, _, fs in os.walk(src_root) for f in fs]
        for src in sorted(files):
            r = os.path.relpath(src, up)
            if any(b.search(r) for b in BLOCKED):
                print('blocked (not ours to publish):', r); continue
            if os.path.basename(r) == 'qmldir':
                continue  # Quickshell builds qs.* modules itself; a copied qmldir would list files we left out
            dst = os.path.join(QI, r)
            if os.path.exists(dst) and not force:
                print('keep (exists):', r); continue
            os.makedirs(os.path.dirname(dst), exist_ok=True)
            if src.endswith(('.qml', '.js')) or os.path.basename(src) == 'qmldir':
                text = open(src, encoding='utf-8').read()
                for pat, rep in RULES:
                    text = re.sub(pat, rep, text)
                if src.endswith(('.qml', '.js')):
                    head = '// From Quickintosh (GPL-3.0-or-later), %s @ %s; see qi/NOTICE.\n' % (r, rev[:12] if re.fullmatch(r'[0-9a-f]{40}', rev) else rev)
                    if text.startswith('pragma'):
                        # pragmas must stay first: put the header after them
                        lines = text.split('\n'); i = 0
                        while i < len(lines) and lines[i].startswith('pragma'): i += 1
                        lines.insert(i, head.rstrip('\n')); text = '\n'.join(lines)
                    else:
                        text = head + text
                open(dst, 'w', encoding='utf-8').write(text)
            else:
                shutil.copy2(src, dst)
            print('copied:', r)
    with open(os.path.join(QI, 'SOURCES.txt'), 'a') as f:
        f.write('%s %s\n' % (rev, ' '.join(paths)))
    return 0

if __name__ == '__main__':
    sys.exit(main(sys.argv[1:]))
