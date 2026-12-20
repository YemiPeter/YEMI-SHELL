#!/usr/bin/env python3
"""List what the imported Quickintosh files (quickshell/qi) still need from an assembled tree.

    python3 qi/tools/qi-deps.py <assembled tree>

Prints, for each missing piece, which imported files use it: their singleton
services (services/*.qml), QML types from folders they import, and qs.qi.*
folders they import. Pieces bridged to YEMI-Shell (BRIDGED below) are listed
separately: they get a YEMI-written file instead of an import.
"""
import os, re, sys

QI = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
BRIDGED = {'WallpaperSettings', 'WallpaperLibrary', 'WallpaperEngine', 'WallpaperVideo',
           'BluetoothState', 'NightShift', 'KeepAwake', 'PowerState',
           'LyricsState', 'WeatherState', 'CalendarState', 'TimerState', 'PomodoroState', 'LauncherState',
           'WindowManager', 'Jarvis', 'BrightnessController', 'InstallerLauncher'}

def qml_files(root):
    for d, _, fs in os.walk(root):
        for f in fs:
            if f.endswith(('.qml', '.js')):
                yield os.path.join(d, f)

def main(asm):
    services = {f[:-4] for f in os.listdir(os.path.join(asm, 'services')) if f.endswith('.qml')}
    have = set()
    for d, _, fs in os.walk(QI):
        have |= {f[:-4] for f in fs if f.endswith('.qml')}
    need, bridged, dynamic = {}, {}, {}
    for f in qml_files(QI):
        if '/tools/' in f: continue
        text = open(f, encoding='utf-8').read()
        rel = os.path.relpath(f, QI)
        # singletons used as Name.member, or named alone (e.g. `target: WorkspaceWatcher`)
        for name in (set(re.findall(r'\b([A-Z][A-Za-z0-9]+)\.', text)) | set(re.findall(r':\s*([A-Z][A-Za-z0-9]+)\s*$', text, re.M))) & services:
            if name in have: continue
            (bridged if name in BRIDGED else need).setdefault('services/' + name + '.qml', set()).add(rel)
        # files they open by shell path: scripts, assets (shellPath("qi/...") or shellDir + "/qi/...")
        for path in set(re.findall(r'shellPath\(\s*["\']qi/([^"\']+)["\']', text)) | set(re.findall(r'shellDir \+ "/qi"\) \+ "/([^"]+)"', text)):
            if os.path.isdir(os.path.join(asm, path)):
                # a path built at run time ("assets/icons/" + name): never copy a
                # whole folder automatically; list it for a person to choose
                dynamic.setdefault(path, set()).add(rel)
            elif not os.path.exists(os.path.join(QI, path)) and os.path.exists(os.path.join(asm, path)):
                need.setdefault(path, set()).add(rel)
        # relative imports: "../folder/File.js", "../folder" (as written in their tree)
        for path in set(re.findall(r'^import\s+"([^":]+\.js)"', text, re.M)):
            target = os.path.normpath(os.path.join(os.path.dirname(f), path))
            if target.startswith(QI) and not os.path.exists(target):
                need.setdefault(os.path.relpath(target, QI), set()).add(rel)
        # Folder imports (qs.qi.<folder> or "../folder"): only the types this file
        # uses from that folder, never the whole folder.
        folders = [m.replace('.', '/') for m in re.findall(r'^import qs\.qi\.([\w.]+)', text, re.M)]
        folders += [os.path.relpath(os.path.normpath(os.path.join(os.path.dirname(f), p)), QI)
                    for p in re.findall(r'^import\s+"([^":]+)"(?:\s+as\s+\w+)?\s*$', text, re.M) if not p.endswith('.js')]
        used = set(re.findall(r'\b([A-Z][A-Za-z0-9]+)\s*\{', text)) | set(re.findall(r'\b([A-Z][A-Za-z0-9]+)\.', text))
        for folder in set(folders):
            src = os.path.join(asm, folder)
            if not os.path.isdir(src):
                continue
            types = {t[:-4] for t in os.listdir(src) if t.endswith('.qml')}
            for t in used & types:
                if t in BRIDGED and folder == 'services':
                    continue
                if not os.path.exists(os.path.join(QI, folder, t + '.qml')):
                    need.setdefault(folder + '/' + t + '.qml', set()).add(rel)
    for title, d in (('NEED (import)', need), ('BRIDGE (YEMI-written)', bridged), ('DYNAMIC (choose files by hand)', dynamic)):
        print(title)
        for k in sorted(d):
            print('  %-46s used by %s' % (k, ', '.join(sorted(d[k])[:3]) + (' ...' if len(d[k]) > 3 else '')))

if __name__ == '__main__':
    main(sys.argv[1])
