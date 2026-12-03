import sys
import unittest
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parents[1]))
from ticket_report import parse_tickets, summarize  # noqa: E402


def row(**kw):
    base = {"ticket_id": "INC1", "opened_at": "2026-10-01 08:00", "closed_at": "2026-10-01 10:00",
            "priority": "High", "category": "Network", "assigned_to": "Tech A", "kb_article_used": "N"}
    base.update(kw)
    return base


class ParseTests(unittest.TestCase):
    def test_valid_row(self):
        tickets, errors = parse_tickets([row()])
        self.assertEqual(errors, [])
        self.assertEqual(tickets[0].resolution_hours, 2)
        self.assertTrue(tickets[0].met_sla)

    def test_open_ticket_has_no_resolution(self):
        tickets, _ = parse_tickets([row(closed_at="")])
        self.assertIsNone(tickets[0].resolution_hours)
        self.assertIsNone(tickets[0].met_sla)

    def test_bad_rows_are_reported_not_fatal(self):
        tickets, errors = parse_tickets([
            row(priority="Urgent"),
            row(opened_at="not a date"),
            row(closed_at="2026-09-30 08:00"),
            row(),
        ])
        self.assertEqual(len(tickets), 1)
        self.assertEqual(len(errors), 3)


class SummaryTests(unittest.TestCase):
    def test_sla_and_kb_impact(self):
        tickets, _ = parse_tickets([
            row(closed_at="2026-10-01 10:00", kb_article_used="Y"),  # 2 h, within 8 h SLA
            row(closed_at="2026-10-01 20:00"),                       # 12 h, breaches SLA
            row(closed_at=""),                                       # still open
        ])
        s = summarize(tickets)
        self.assertEqual((s["total"], s["closed"], s["open"]), (3, 2, 1))
        self.assertEqual(s["sla_pct"], 50.0)
        self.assertEqual(s["kb"]["median_with"], 2.0)
        self.assertEqual(s["kb"]["median_without"], 12.0)
        self.assertEqual(s["workload"]["Tech A"], {"assigned": 3, "open": 1})


if __name__ == "__main__":
    unittest.main()
