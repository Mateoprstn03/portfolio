# Help Desk Ticket Analytics (Python)

A command-line tool that turns a help desk ticket export (CSV) into a report a service desk lead can act on:

- median resolution time and SLA compliance, overall and by priority
- ticket volume by category
- technician workload (assigned vs. still open)
- knowledge base impact: resolution time with vs. without a KB article

Bad rows (unknown priority, unparseable dates, closed before opened) are skipped and reported instead of crashing the run.

## Run it

```bash
python ticket_report.py sample-data/tickets.csv
python ticket_report.py sample-data/tickets.csv --markdown sample-report.md
python -m unittest discover -s tests -v
```

No third-party packages needed (Python 3.9+).

## SLA targets

| Priority | Target |
|---|---|
| Critical | 4 h |
| High | 8 h |
| Medium | 24 h |
| Low | 72 h |

## Input format

`ticket_id, opened_at, closed_at, priority, category, assigned_to, kb_article_used` with times as `YYYY-MM-DD HH:MM`. Leave `closed_at` blank for open tickets. Most ticketing tools (ServiceNow, Salesforce, Jira) can export this with a saved report.

`sample-data/tickets.csv` is fictional data generated for this demo. See `sample-report.md` for the output.
