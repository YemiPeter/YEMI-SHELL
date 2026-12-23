"""scripts/calendar-write.py: the iCalendar text it writes (no calendar store needed)."""
import datetime as dt
import importlib.util
import pathlib
import unittest
from zoneinfo import ZoneInfo

_p = pathlib.Path(__file__).resolve().parent.parent / "scripts" / "calendar-write.py"
_spec = importlib.util.spec_from_file_location("calendar_write", _p)
cw = importlib.util.module_from_spec(_spec)
_spec.loader.exec_module(cw)

LAGOS = ZoneInfo("Africa/Lagos")  # UTC+1, no daylight saving


def form(**kw):
    f = {"action": "add", "calendar": "c1", "title": "Dentist", "date": "2026-12-28", "allDay": False,
         "time": "09:30", "endTime": "10:00", "remind": 15}
    f.update(kw)
    return f


class Build(unittest.TestCase):
    def test_timed_in_utc_with_a_reminder(self):
        v = cw.build_vevent(form(), "u1", LAGOS, "20261223T120000Z")
        self.assertIn("DTSTART:20261228T083000Z", v)
        self.assertIn("DTEND:20261228T090000Z", v)
        self.assertIn("TRIGGER;RELATED=START:-PT15M", v)
        self.assertIn("SUMMARY:Dentist", v)
        self.assertTrue(v.startswith("BEGIN:VEVENT\r\n") and v.endswith("END:VEVENT\r\n"))

    def test_all_day_end_is_the_next_day(self):
        v = cw.build_vevent(form(allDay=True), "u1", LAGOS, "x")
        self.assertIn("DTSTART;VALUE=DATE:20261228", v)
        self.assertIn("DTEND;VALUE=DATE:20261229", v)

    def test_no_end_or_bad_end_is_one_hour(self):
        self.assertIn("DTEND:20261228T093000Z", cw.build_vevent(form(endTime=""), "u", LAGOS, "x"))
        self.assertIn("DTEND:20261228T093000Z", cw.build_vevent(form(endTime="09:00"), "u", LAGOS, "x"))
        late = cw.build_vevent(form(time="23:30", endTime=""), "u", LAGOS, "x")
        self.assertIn("DTEND:20261228T233000Z", late)  # 00:30 next day in Lagos

    def test_no_reminder_and_escaping(self):
        v = cw.build_vevent(form(remind=-1, title="Lunch; Bob, Ann"), "u", LAGOS, "x")
        self.assertNotIn("VALARM", v)
        self.assertIn("SUMMARY:Lunch\\; Bob\\, Ann", v)
        self.assertIn("TRIGGER;RELATED=START:-PT0M", cw.build_vevent(form(remind=0), "u", LAGOS, "x"))


class Edit(unittest.TestCase):
    OLD = ("BEGIN:VEVENT\r\nUID:g1\r\nSUMMARY:Old title\r\nDESCRIPTION:Agenda that is long enough to be\r\n"
           "  folded\r\nDTSTART;TZID=Europe/London:20261228T090000\r\nDURATION:PT1H\r\n"
           "ATTENDEE;CN=Ann:mailto:ann@example.com\r\nBEGIN:VALARM\r\nACTION:DISPLAY\r\nTRIGGER:-P1D\r\n"
           "END:VALARM\r\nEND:VEVENT\r\n")

    def test_keeps_the_rest_and_replaces_title_times_reminder(self):
        v = cw.edit_vevent(self.OLD, form(title="New title", remind=30), LAGOS)
        self.assertIn("ATTENDEE;CN=Ann:mailto:ann@example.com", v)
        self.assertIn("DESCRIPTION:Agenda that is long enough to be folded", v)
        self.assertIn("UID:g1", v)
        self.assertIn("SUMMARY:New title", v)
        self.assertNotIn("Old title", v)
        self.assertNotIn("DURATION", v)
        self.assertNotIn("TZID=Europe/London", v)
        self.assertIn("DTSTART:20261228T083000Z", v)
        self.assertNotIn("-P1D", v)
        self.assertIn("-PT30M", v)
        self.assertEqual(v.count("BEGIN:VALARM"), 1)
        self.assertTrue(v.rstrip().endswith("END:VEVENT"))


class Check(unittest.TestCase):
    def test_refuses_bad_input(self):
        self.assertEqual(cw.check(form()), "")
        self.assertEqual(cw.check(form(title="  ")), "no title")
        self.assertEqual(cw.check(form(date="2026-13-40")), "bad date")
        self.assertEqual(cw.check(form(time="25:00")), "bad time")
        self.assertEqual(cw.check(form(endTime="9")), "bad endTime")
        self.assertEqual(cw.check(form(allDay=True, time="")), "")
        self.assertEqual(cw.check(form(action="edit")), "no event")
        self.assertEqual(cw.check(form(action="delete", uid="u", title="")), "")
        self.assertEqual(cw.check(form(action="drop")), "unknown action")
        self.assertEqual(cw.check(form(calendar="")), "no calendar")



class Repeat(unittest.TestCase):
    def test_a_new_event_can_repeat(self):
        v = cw.build_vevent(form(repeat="weekly"), "u", LAGOS, "x")
        self.assertIn("RRULE:FREQ=WEEKLY", v)
        self.assertIn("RRULE:FREQ=DAILY", cw.build_vevent(form(repeat="daily"), "u", LAGOS, "x"))
        self.assertIn("RRULE:FREQ=MONTHLY", cw.build_vevent(form(repeat="monthly"), "u", LAGOS, "x"))
        self.assertNotIn("RRULE", cw.build_vevent(form(repeat=""), "u", LAGOS, "x"))
        self.assertNotIn("RRULE", cw.build_vevent(form(repeat="hourly; DROP"), "u", LAGOS, "x"))


if __name__ == "__main__":
    unittest.main()
