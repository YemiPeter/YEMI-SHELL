"""scripts/calendar-sync.py: calendar instances -> the shell's event shape (no calendar store needed)."""
import importlib.util
import pathlib
import unittest

_p = pathlib.Path(__file__).resolve().parent.parent / "scripts" / "calendar-sync.py"
_spec = importlib.util.spec_from_file_location("calendar_sync", _p)
cs = importlib.util.module_from_spec(_spec)
_spec.loader.exec_module(cs)


class ToEvent(unittest.TestCase):
    def ev(self, start, end, **kw):
        a = dict(uid="u1", summary="Standup", location="", description="", url="", colour="#62a0ea", calendar="Work")
        a.update(kw)
        return cs.to_event(a["uid"], a["summary"], a["location"], a["description"], a["url"], start, end, a["colour"], a["calendar"])

    def test_timed_same_day(self):
        e = self.ev((2026, 12, 23, 9, 30, False), (2026, 12, 23, 10, 0, False))
        self.assertEqual((e["date"], e["endDate"], e["time"], e["endTime"]), ("2026-12-23", "", "09:30", "10:00"))
        self.assertEqual((e["colour"], e["calendar"], e["text"]), ("#62a0ea", "Work", "Standup"))

    def test_all_day_end_is_exclusive(self):
        one = self.ev((2026, 12, 25, 0, 0, True), (2026, 12, 26, 0, 0, True))
        self.assertEqual((one["date"], one["endDate"], one["time"]), ("2026-12-25", "", ""))
        span = self.ev((2026, 12, 24, 0, 0, True), (2026, 12, 28, 0, 0, True))
        self.assertEqual(span["endDate"], "2026-12-27")

    def test_overnight_and_midnight(self):
        night = self.ev((2026, 12, 31, 22, 0, False), (2027, 1, 1, 2, 0, False))
        self.assertEqual((night["endDate"], night["endTime"]), ("2027-01-01", "02:00"))
        midnight = self.ev((2026, 12, 23, 20, 0, False), (2026, 12, 24, 0, 0, False))
        self.assertEqual((midnight["endDate"], midnight["endTime"]), ("", "23:59"))

    def test_meeting_link_goes_into_text(self):
        e = self.ev((2026, 12, 23, 9, 0, False), None, location="https://meet.google.com/abc-defg-hij")
        self.assertEqual(e["text"], "Standup https://meet.google.com/abc-defg-hij")
        d = self.ev((2026, 12, 23, 9, 0, False), None, description="Join: https://zoom.us/j/123). Thanks")
        self.assertTrue(d["text"].endswith("https://zoom.us/j/123"))
        self.assertEqual(self.ev((2026, 12, 23, 9, 0, False), None, location="Room 4B")["text"], "Standup")

    def test_empty_title_and_ids(self):
        e = self.ev((2026, 12, 23, 9, 0, False), None, summary="  ")
        self.assertEqual(e["text"], "Event")
        a = self.ev((2026, 12, 23, 9, 0, False), None)
        b = self.ev((2026, 12, 30, 9, 0, False), None)
        self.assertNotEqual(a["id"], b["id"])  # each instance of a repeating event has its own id

    def test_no_end(self):
        e = self.ev((2026, 12, 23, 9, 0, False), None)
        self.assertEqual((e["endDate"], e["endTime"]), ("", ""))



class Reminders(unittest.TestCase):
    def test_durations(self):
        self.assertEqual(cs.duration_minutes("-PT15M"), -15)
        self.assertEqual(cs.duration_minutes("-P1D"), -1440)
        self.assertEqual(cs.duration_minutes("-P1DT2H"), -1560)
        self.assertEqual(cs.duration_minutes("-P1W"), -10080)
        self.assertEqual(cs.duration_minutes("PT0S"), 0)
        self.assertEqual(cs.duration_minutes("PT10M"), 10)
        for bad in ("", "P", "PT", "15M", "-PTXM", None):
            self.assertIsNone(cs.duration_minutes(bad), bad)

    def test_first_reminder_before_the_start(self):
        self.assertEqual(cs.remind_from(["-PT15M", "-P1D"]), 15)
        self.assertEqual(cs.remind_from(["PT5M", "-PT30M"]), 30)   # after the start: skipped
        self.assertEqual(cs.remind_from(["PT0S"]), 0)
        self.assertEqual(cs.remind_from([]), -1)
        self.assertEqual(cs.remind_from(["junk"]), -1)


if __name__ == "__main__":
    unittest.main()
