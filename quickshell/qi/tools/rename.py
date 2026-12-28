#!/usr/bin/env python3
"""Everything the shell took from Quickintosh carries YEMI SHELL's own name (owner, 2026-12-28).

One set of rules for the text you see and for the names inside the code: folders, window names, variables.
qi-yemi.py runs it over qi/ before its own changes, so a fresh import gets the new names too. Safe to run again.

    python3 qi/tools/rename.py [file or folder ...]     (default: qi/)

What stays is the credit the licence (GPL-3.0) asks for, and the addresses the import tools copy from.
"""
import os, re, sys

QI = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))

# Credits, and places that really are called that (their repository, the checkout the tools read).
KEEP = re.compile(r"[Ff]rom Quickintosh|Quickintosh \(GPL|github\.com/Quickintosh/quickintosh|QUICKINTOSH-IMPORT"
                  r"|(?:modules|upstream|yemi-qi)/quickintosh")
# Whole files that are credits, or that talk about the original on purpose.
SKIP = {"NOTICE", "LICENSE", "SOURCES.txt", "PROVENANCE.json", "yemi-generated.txt", "rename.py", "qi-import.py",
        "qi-assemble.py", "qi-icons.mjs", "settings-icons.mjs", "migrate-names.sh", "test_names.py"}
SKIP_DIRS = {"THIRD_PARTY_LICENSES", "__pycache__", ".git", "node_modules"}

RULES = [(re.compile(a), b) for a, b in [
    # The desktop style's saved value (Flags.barStyle) is "mac".
    (r"(?i:(?<=barstyle)(\"?\)?[^\n]{0,60}?))([\"'])quickintosh\2", r"\1\2mac\2"),
    (r"([\"'])quickintosh\1(?=, ?[\"'](?:island|pill)[\"']|, label: \"Mac\")|(?<=[\"']island[\"'], )([\"'])quickintosh\2|(?<=MAC = \[)\"quickintosh\"", '"mac"'),
    (r"Quickintosh (?:desktop|bar) style", "Mac desktop style"),
    (r"Quickintosh style", "Mac style"),
    # Where the code recognises itself by name (/quickintosh/i): both ways the name is written.
    (r"quickintosh(?=[^/\n\"']*/i\b)", "yemi[- ]shell"),
    (r"(?<=[a-z])Quickintosh", "YemiShell"),
    (r"org(\\?\.)quickintosh", r"org\1yemishell"),
    (r"Quickintosh(?=\\?[./]Render|[A-Z_][A-Za-z])", "YemiShell"),
    (r"QUICKINTOSH", "YEMI_SHELL"),
    (r"quickintosh(?=[A-Z])", "yemiShell"),
    (r"quickintosh(?=_)|(?<=[a-z]_)quickintosh", "yemi_shell"),
    (r"Quickintosh(?=-)", "YEMI-SHELL"),
    (r"Quickintosh", "YEMI SHELL"),
    (r"quickintosh", "yemi-shell"),
]]


def rename(text):
    if "uickintosh" not in text and "QUICKINTOSH" not in text:
        return text
    kept = []
    def hold(m):
        kept.append(m.group(0))
        return "\x00%d\x00" % (len(kept) - 1)
    text = KEEP.sub(hold, text)
    for pattern, new in RULES:
        text = pattern.sub(new, text)
    return re.sub("\x00(\\d+)\x00", lambda m: kept[int(m.group(1))], text)


def rename_file(path):
    folder, name = os.path.split(path)
    if name in SKIP or os.path.islink(path):
        return
    try:
        with open(path, encoding="utf-8", newline="") as f:
            old = f.read()
    except UnicodeDecodeError:
        old = None                      # a picture or a sound: only its file name can change
    if old is not None and "\x00" not in old:
        new = rename(old)
        if new != old:
            with open(path, "w", encoding="utf-8", newline="") as f:
                f.write(new)
            print("renamed in", path)
    if "QUICKINTOSH-IMPORT" not in name and rename(name) != name:
        os.replace(path, os.path.join(folder, rename(name)))
        print("renamed file", path)


def run(target):
    if os.path.isfile(target):
        return rename_file(target)
    for folder, dirs, files in os.walk(target):
        dirs[:] = [d for d in dirs if d not in SKIP_DIRS]
        for name in files:
            rename_file(os.path.join(folder, name))


if __name__ == "__main__":
    for t in sys.argv[1:] or [QI]:
        run(t)
