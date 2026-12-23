#!/usr/bin/env python3
"""YEMI-Shell: events from the calendars in GNOME Online Accounts (owner, 2026-12-23).

The owner signs in to Google, Microsoft, iCloud (CalDAV), Nextcloud... in the Online Accounts window
(gnome-control-center online-accounts); Evolution Data Server keeps those calendars in sync. This reads
every enabled, ticked calendar from that store, expands repeating events over a window of days, and
prints one JSON object for the shell (services/OnlineCalendars.qml):

  {"ok": true, "calendars": [{"name", "colour", "backend"}], "errors": [...],
   "events": [{"id", "date", "endDate", "time", "endTime", "text", "colour", "calendar"}]}

Events use the same shape as the shell's own (modules/pill/Singletons/Events.qml), plus colour and
calendar; a meeting link found in the location, URL or description is appended to `text`, where the
island finds it (Join). Times are in the computer's time zone. Read only: nothing is written, no
network of its own (the store syncs), no credentials are touched.

  python3 -I calendar-sync.py [--days-back N] [--days-ahead N]
"""
import datetime as dt
import json
import os
import re
import sys

LINK = re.compile(r"https?://[^\s<>\"']+")


def first_link(*texts):
    for t in texts:
        m = LINK.search(t or "")
        if m:
            return m.group(0).rstrip(").,;")
    return ""


def _date(t):
    return dt.date(t[0], t[1], t[2])


def to_event(uid, summary, location, description, url, start, end, colour, calendar):
    """One instance -> the shell's event dict. start/end: (year, month, day, hour, minute, is_date),
    already in local time; end may be None. All-day ends are exclusive (iCalendar), timed ones are not."""
    summary = re.sub(r"\s+", " ", summary or "").strip() or "Event"
    link = first_link(location, url, description)
    text = summary + (" " + link if link and link not in summary else "")
    d0 = _date(start)
    ev = {"id": "%s:%s:%s" % (calendar, uid, d0.isoformat() + ("" if start[5] else "T%02d%02d" % (start[3], start[4]))),
          "date": d0.isoformat(), "endDate": "", "time": "", "endTime": "",
          "text": text, "colour": colour or "", "calendar": calendar}
    if start[5]:  # all day
        if end:
            last = _date(end) - dt.timedelta(days=1)
            if last > d0:
                ev["endDate"] = last.isoformat()
        return ev
    ev["time"] = "%02d:%02d" % (start[3], start[4])
    if end and not end[5]:
        d1 = _date(end)
        if d1 > d0:
            if end[3] == 0 and end[4] == 0 and d1 - d0 == dt.timedelta(days=1):
                ev["endTime"] = "23:59"   # ends at midnight: the same day for the island
            else:
                ev["endDate"] = d1.isoformat()
                ev["endTime"] = "%02d:%02d" % (end[3], end[4])
        elif (end[3], end[4]) != (start[3], start[4]):
            ev["endTime"] = "%02d:%02d" % (end[3], end[4])
    return ev


def sort_key(e):
    return (e["date"], e["time"] or "", e["text"])


def local_zone_name():
    tz = os.environ.get("TZ", "").lstrip(":")
    if tz:
        return tz
    try:
        p = os.path.realpath("/etc/localtime")
        if "zoneinfo/" in p:
            return p.split("zoneinfo/", 1)[1]
    except OSError:
        pass
    return "UTC"


def main(argv):
    back, ahead = 62, 190
    for i, a in enumerate(argv):
        if a == "--days-back" and i + 1 < len(argv):
            back = int(argv[i + 1])
        if a == "--days-ahead" and i + 1 < len(argv):
            ahead = int(argv[i + 1])
    import gi
    gi.require_version("EDataServer", "1.2")
    gi.require_version("ECal", "2.0")
    gi.require_version("ICalGLib", "4.0")
    from gi.repository import EDataServer, ECal, ICalGLib

    zone = ICalGLib.Timezone.get_builtin_timezone(local_zone_name()) or ICalGLib.Timezone.get_utc_timezone()
    today = dt.date.today()
    t0 = int(dt.datetime.combine(today - dt.timedelta(days=back), dt.time()).timestamp())
    t1 = int(dt.datetime.combine(today + dt.timedelta(days=ahead), dt.time()).timestamp())

    def parts(t):
        if t is None or t.is_null_time():
            return None
        if t.is_date():
            return (t.get_year(), t.get_month(), t.get_day(), 0, 0, True)
        lt = t.convert_to_zone(zone) if not t.is_floating() else t
        return (lt.get_year(), lt.get_month(), lt.get_day(), lt.get_hour(), lt.get_minute(), False)

    out = {"ok": True, "calendars": [], "errors": [], "events": []}
    registry = EDataServer.SourceRegistry.new_sync(None)
    for src in registry.list_sources(EDataServer.SOURCE_EXTENSION_CALENDAR):
        ext = src.get_extension(EDataServer.SOURCE_EXTENSION_CALENDAR)
        if not src.get_enabled() or not ext.get_selected():
            continue
        name = src.get_display_name() or "Calendar"
        colour = ext.get_color() or ""
        out["calendars"].append({"name": name, "colour": colour, "backend": ext.get_backend_name() or ""})
        try:
            # 1 s at most for "online": a local calendar never says so, synced ones read their cache (0 = forever)
            client = ECal.Client.connect_sync(src, ECal.ClientSourceType.EVENTS, 1, None)
        except Exception as e:  # an account that is offline or needs signing in again
            out["errors"].append({"calendar": name, "error": str(e).splitlines()[0][:200]})
            continue

        def instance(icomp, start, end, *rest, name=name, colour=colour):
            s = parts(start)
            if s:
                out["events"].append(to_event(icomp.get_uid() or "", icomp.get_summary(), icomp.get_location(),
                                              icomp.get_description(), "", s, parts(end), colour, name))
            return len(out["events"]) < 3000

        try:
            client.generate_instances_sync(t0, t1, None, instance)
        except Exception as e:
            out["errors"].append({"calendar": name, "error": str(e).splitlines()[0][:200]})
    out["events"].sort(key=sort_key)
    print(json.dumps(out))
    return 0


if __name__ == "__main__":
    try:
        sys.exit(main(sys.argv[1:]))
    except Exception as e:  # the shell shows "calendar unavailable" instead of failing
        print(json.dumps({"ok": False, "error": str(e).splitlines()[0][:200] if str(e) else type(e).__name__,
                          "calendars": [], "errors": [], "events": []}))
        sys.exit(0)
