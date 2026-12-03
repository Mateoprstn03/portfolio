#!/usr/bin/env python3
"""Help Desk Ticket Analytics.

Reads a ticket export (CSV) and reports resolution time, SLA compliance,
category volume, technician workload and the effect of knowledge base use.

Usage:
    python ticket_report.py sample-data/tickets.csv
    python ticket_report.py sample-data/tickets.csv --markdown report.md
"""
from __future__ import annotations

import argparse
import csv
import statistics
from collections import defaultdict
from dataclasses import dataclass
from datetime import datetime
from typing import Iterable

# Target resolution time in hours for each priority.
SLA_HOURS = {"Critical": 4, "High": 8, "Medium": 24, "Low": 72}
TIME_FORMAT = "%Y-%m-%d %H:%M"


@dataclass
class Ticket:
    ticket_id: str
    opened_at: datetime
    closed_at: datetime | None
    priority: str
    category: str
    assigned_to: str
    kb_article_used: bool

    @property
    def resolution_hours(self) -> float | None:
        if self.closed_at is None:
            return None
        return (self.closed_at - self.opened_at).total_seconds() / 3600

    @property
    def met_sla(self) -> bool | None:
        hours = self.resolution_hours
        if hours is None:
            return None
        return hours <= SLA_HOURS.get(self.priority, SLA_HOURS["Low"])


def parse_tickets(rows: Iterable[dict]) -> tuple[list[Ticket], list[str]]:
    """Turn CSV rows into Tickets. Bad rows are skipped and reported, not fatal."""
    tickets, errors = [], []
    for line_no, row in enumerate(rows, start=2):
        try:
            opened = datetime.strptime(row["opened_at"].strip(), TIME_FORMAT)
            closed_raw = (row.get("closed_at") or "").strip()
            closed = datetime.strptime(closed_raw, TIME_FORMAT) if closed_raw else None
            if closed and closed < opened:
                raise ValueError("closed_at is before opened_at")
            priority = row["priority"].strip().title()
            if priority not in SLA_HOURS:
                raise ValueError(f"unknown priority '{priority}'")
            tickets.append(Ticket(
                ticket_id=row["ticket_id"].strip(),
                opened_at=opened,
                closed_at=closed,
                priority=priority,
                category=row["category"].strip() or "Uncategorized",
                assigned_to=row["assigned_to"].strip() or "Unassigned",
                kb_article_used=row.get("kb_article_used", "").strip().upper() in {"Y", "YES", "TRUE", "1"},
            ))
        except (KeyError, ValueError) as exc:
            errors.append(f"line {line_no}: {exc}")
    return tickets, errors


def summarize(tickets: list[Ticket]) -> dict:
    closed = [t for t in tickets if t.closed_at is not None]
    hours = [t.resolution_hours for t in closed]

    by_priority = {}
    for p in SLA_HOURS:
        group = [t for t in closed if t.priority == p]
        if group:
            by_priority[p] = {
                "closed": len(group),
                "median_hours": round(statistics.median(t.resolution_hours for t in group), 1),
                "sla_pct": round(100 * sum(t.met_sla for t in group) / len(group), 1),
            }

    by_category = defaultdict(int)
    workload = defaultdict(lambda: {"assigned": 0, "open": 0})
    for t in tickets:
        by_category[t.category] += 1
        workload[t.assigned_to]["assigned"] += 1
        if t.closed_at is None:
            workload[t.assigned_to]["open"] += 1

    def median_for(kb: bool):
        vals = [t.resolution_hours for t in closed if t.kb_article_used == kb]
        return round(statistics.median(vals), 1) if vals else None

    with_kb, without_kb = median_for(True), median_for(False)
    kb_reduction = (
        round(100 * (without_kb - with_kb) / without_kb, 1)
        if with_kb is not None and without_kb
        else None
    )

    return {
        "total": len(tickets),
        "closed": len(closed),
        "open": len(tickets) - len(closed),
        "median_hours": round(statistics.median(hours), 1) if hours else None,
        "sla_pct": round(100 * sum(t.met_sla for t in closed) / len(closed), 1) if closed else None,
        "by_priority": by_priority,
        "by_category": dict(sorted(by_category.items(), key=lambda kv: -kv[1])),
        "workload": dict(sorted(workload.items())),
        "kb": {"median_with": with_kb, "median_without": without_kb, "reduction_pct": kb_reduction},
    }


def to_markdown(s: dict) -> str:
    out = ["# Help Desk Ticket Report", "",
           f"- Tickets: **{s['total']}** ({s['closed']} closed, {s['open']} open)",
           f"- Median resolution time: **{s['median_hours']} h**",
           f"- SLA compliance: **{s['sla_pct']}%**", "",
           "## By priority", "", "| Priority | Closed | Median hours | Met SLA |", "|---|---|---|---|"]
    for p, v in s["by_priority"].items():
        out.append(f"| {p} ({SLA_HOURS[p]} h SLA) | {v['closed']} | {v['median_hours']} | {v['sla_pct']}% |")
    out += ["", "## By category", "", "| Category | Tickets |", "|---|---|"]
    out += [f"| {c} | {n} |" for c, n in s["by_category"].items()]
    out += ["", "## Technician workload", "", "| Technician | Assigned | Still open |", "|---|---|---|"]
    out += [f"| {name} | {w['assigned']} | {w['open']} |" for name, w in s["workload"].items()]
    kb = s["kb"]
    out += ["", "## Knowledge base impact", "",
            f"Median resolution with a KB article: **{kb['median_with']} h**; without: **{kb['median_without']} h**"
            + (f" ({kb['reduction_pct']}% faster)." if kb["reduction_pct"] is not None else "."), ""]
    return "\n".join(out)


def main() -> None:
    parser = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    parser.add_argument("csv_path", help="ticket export CSV")
    parser.add_argument("--markdown", metavar="FILE", help="also write the report to a Markdown file")
    args = parser.parse_args()

    with open(args.csv_path, newline="", encoding="utf-8") as f:
        tickets, errors = parse_tickets(csv.DictReader(f))
    for e in errors:
        print(f"WARNING skipped {e}")
    report = to_markdown(summarize(tickets))
    print(report)
    if args.markdown:
        with open(args.markdown, "w", encoding="utf-8") as f:
            f.write(report)


if __name__ == "__main__":
    main()
