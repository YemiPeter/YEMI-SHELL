#!/usr/bin/env python3
"""YEMI-Shell: ends every screen share (the island's Stop key while your screen is shared). A share is a PipeWire picture that is not a camera and that
an app takes in; that picture is closed, the app then sees that the share is over. Nothing else is touched.   stop-share.py [--list]"""
import json, subprocess, sys


def shares(nodes):
    """The ids of the screen pictures that some app is taking in."""
    props = {n["id"]: (n.get("info") or {}).get("props") or {} for n in nodes if "id" in n}
    found = set()
    for n in nodes:
        p = props.get(n.get("id"), {})
        source, sink = p.get("link.output.node"), p.get("link.input.node")
        if source is None or sink is None:
            continue
        s, t = props.get(int(source), {}), props.get(int(sink), {})
        camera = any(w in " ".join(str(s.get(k, "")) for k in ("media.role", "node.name", "api.v4l2.path")).lower() for w in ("camera", "v4l2", "libcamera"))
        if t.get("media.class") == "Stream/Input/Video" and not camera:
            found.add(int(source))
    return sorted(found)


def main(argv):
    out = subprocess.run(["pw-dump"], capture_output=True, text=True).stdout
    try:
        ids = shares(json.loads(out))
    except ValueError:
        return 1
    if argv == ["--list"]:
        print(*ids)
        return 0
    return max([subprocess.run(["pw-cli", "destroy", str(i)], stdout=subprocess.DEVNULL).returncode for i in ids], default=1)


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
