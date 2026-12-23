#!/usr/bin/env python3
"""YEMI-Shell: add, edit and delete events in a synced calendar (owner, 2026-12-23; Calendar card C2/C4).

The island's Calendar card saves events either to the shell's own list (modules/pill/Singletons/Events.qml)
or, through this script, to a calendar from GNOME Online Accounts (Google, iCloud CalDAV, ...) or the local
"Personal" one. Evolution Data Server then syncs the change to the account. One JSON argument:

  {"action": "add"|"edit"|"delete", "calendar": "<source uid>", "uid": "<event uid, edit/delete>",
   "title": "...", "date": "YYYY-MM-DD", "allDay": true|false, "time": "HH:MM", "endTime": "HH:MM",
   "remind": minutes before (-1 = none), "repeat": "" | "daily" | "weekly" | "monthly" (new events)}

Prints {"ok": true, "uid": "..."} or {"ok": false, "error": "..."}. Times are written in UTC (no time zone
tables needed); an edit keeps everything it does not change (description, attendees, ...), and replaces the
title, the times and the reminders. Repeating events are not edited here (the island does not offer it).
"""
import datetime as dt
import json
import sys
import uuid
from zoneinfo import ZoneInfo

MANAGED = ("SUMMARY", "DTSTART", "DTEND", "DURATION")


def escape(text):
    return (text or "").replace("\\", "\\\\").replace(";", "\\;").replace(",", "\\,").replace("\n", "\\n")


def _utc(date, hhmm, zone):
    h, m = (int(x) for x in hhmm.split(":"))
    d = dt.date.fromisoformat(date)
    return dt.datetime(d.year, d.month, d.day, h, m, tzinfo=zone).astimezone(dt.timezone.utc).strftime("%Y%m%dT%H%M%SZ")


def time_lines(f, zone):
    """DTSTART / DTEND lines for the form's fields. All day: whole dates (end exclusive). Timed: UTC; no
    end time, or an end before the start, gives one hour."""
    d = dt.date.fromisoformat(f["date"])
    if f.get("allDay"):
        return ["DTSTART;VALUE=DATE:" + d.strftime("%Y%m%d"),
                "DTEND;VALUE=DATE:" + (d + dt.timedelta(days=1)).strftime("%Y%m%d")]
    start = f["time"]
    end = f.get("endTime") or ""
    if not end or end <= start:
        h, m = (int(x) for x in start.split(":"))
        e = dt.datetime(d.year, d.month, d.day, h, m) + dt.timedelta(hours=1)
        end_date, end = e.date().isoformat(), e.strftime("%H:%M")
    else:
        end_date = f["date"]
    return ["DTSTART:" + _utc(f["date"], start, zone), "DTEND:" + _utc(end_date, end, zone)]


def alarm_lines(remind):
    r = int(remind if remind is not None else -1)
    if r < 0:
        return []
    return ["BEGIN:VALARM", "ACTION:DISPLAY", "DESCRIPTION:Reminder", "TRIGGER;RELATED=START:-PT%dM" % r, "END:VALARM"]


REPEAT_RULES = {"daily": "RRULE:FREQ=DAILY", "weekly": "RRULE:FREQ=WEEKLY", "monthly": "RRULE:FREQ=MONTHLY"}


def build_vevent(f, uid, zone, stamp):
    """A new event; `repeat` ("daily", "weekly", "monthly") adds the standard repeat rule (anything else: once)."""
    rule = [REPEAT_RULES[f["repeat"]]] if f.get("repeat") in REPEAT_RULES else []
    return "\r\n".join(["BEGIN:VEVENT", "UID:" + uid, "DTSTAMP:" + stamp, "SUMMARY:" + escape(f["title"])]
                       + time_lines(f, zone) + rule + alarm_lines(f.get("remind")) + ["END:VEVENT"]) + "\r\n"


def unfold(text):
    return text.replace("\r\n", "\n").replace("\n ", "").replace("\n\t", "").split("\n")


def edit_vevent(old, f, zone):
    """The event `old` (iCalendar text) with the form's title, times and reminder; everything else kept.
    Only the first VEVENT is changed; its own VALARMs are replaced."""
    out, depth, in_alarm, done = [], 0, False, False
    for line in unfold(old):
        if not line:
            continue
        up = line.upper()
        if up == "BEGIN:VEVENT":
            depth += 1
        if depth == 1 and not done:
            if up == "BEGIN:VALARM":
                in_alarm = True
                continue
            if in_alarm:
                if up == "END:VALARM":
                    in_alarm = False
                continue
            if up.split(":", 1)[0].split(";", 1)[0] in MANAGED:
                continue
            if up == "END:VEVENT":
                out += ["SUMMARY:" + escape(f["title"])] + time_lines(f, zone) + alarm_lines(f.get("remind"))
                out.append(line)
                depth -= 1
                done = True
                continue
        out.append(line)
    return "\r\n".join(out) + "\r\n"


def check(f):
    if f.get("action") not in ("add", "edit", "delete"):
        return "unknown action"
    if not f.get("calendar"):
        return "no calendar"
    if f["action"] != "add" and not f.get("uid"):
        return "no event"
    if f["action"] != "delete":
        if not (f.get("title") or "").strip():
            return "no title"
        try:
            dt.date.fromisoformat(f.get("date") or "")
        except ValueError:
            return "bad date"
        if not f.get("allDay"):
            for k in ("time",) + (("endTime",) if f.get("endTime") else ()):
                v = f.get(k) or ""
                if len(v) != 5 or v[2] != ":" or not (v[:2].isdigit() and v[3:].isdigit()) or int(v[:2]) > 23 or int(v[3:]) > 59:
                    return "bad " + k
    return ""


def local_zone():
    import os
    tz = os.environ.get("TZ", "").lstrip(":")
    if not tz:
        p = os.path.realpath("/etc/localtime")
        tz = p.split("zoneinfo/", 1)[1] if "zoneinfo/" in p else "UTC"
    try:
        return ZoneInfo(tz)
    except Exception:
        return dt.timezone.utc


def main(arg):
    f = json.loads(arg)
    err = check(f)
    if err:
        return {"ok": False, "error": err}
    import gi
    gi.require_version("EDataServer", "1.2")
    gi.require_version("ECal", "2.0")
    gi.require_version("ICalGLib", "4.0")
    from gi.repository import EDataServer, ECal, ICalGLib
    registry = EDataServer.SourceRegistry.new_sync(None)
    src = registry.ref_source(f["calendar"])
    if src is None:
        return {"ok": False, "error": "calendar not found"}
    client = ECal.Client.connect_sync(src, ECal.ClientSourceType.EVENTS, 5, None)
    if client.is_readonly():
        return {"ok": False, "error": "calendar is read only"}
    zone = local_zone()
    if f["action"] == "delete":
        client.remove_object_sync(f["uid"], None, ECal.ObjModType.ALL, ECal.OperationFlags.NONE, None)
        return {"ok": True, "uid": f["uid"]}
    if f["action"] == "add":
        uid = str(uuid.uuid4()) + "@yemi-shell"
        stamp = dt.datetime.now(dt.timezone.utc).strftime("%Y%m%dT%H%M%SZ")
        comp = ICalGLib.Component.new_from_string(build_vevent(f, uid, zone, stamp))
        res = client.create_object_sync(comp, ECal.OperationFlags.NONE, None)
        out_uid = res[1] if isinstance(res, tuple) and len(res) > 1 and res[1] else uid
        return {"ok": True, "uid": out_uid}
    res = client.get_object_sync(f["uid"], None, None)
    old = res[1] if isinstance(res, tuple) else res
    if old is None:
        return {"ok": False, "error": "event not found"}
    if old.get_first_property(ICalGLib.PropertyKind.RRULE_PROPERTY):
        return {"ok": False, "error": "repeating event"}
    comp = ICalGLib.Component.new_from_string(edit_vevent(old.as_ical_string(), f, zone))
    client.modify_object_sync(comp, ECal.ObjModType.ALL, ECal.OperationFlags.NONE, None)
    return {"ok": True, "uid": f["uid"]}


if __name__ == "__main__":
    try:
        result = main(sys.argv[1] if len(sys.argv) > 1 else "{}")
    except Exception as e:
        result = {"ok": False, "error": (str(e).splitlines() or [type(e).__name__])[0][:200]}
    print(json.dumps(result))
