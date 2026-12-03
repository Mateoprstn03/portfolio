# IT Knowledge Base Database (SQL)

A normalized schema that links knowledge base (KB) articles to the help desk tickets they helped resolve, plus reporting queries that answer the questions a service desk lead actually asks:

1. **Article usage:** which articles get used, and how often they actually help
2. **Resolution impact:** average resolution time with vs. without a KB article, by category
3. **Content gaps:** categories with many tickets but few articles
4. **Stale content:** published articles not reviewed in over 180 days
5. **Top authors:** whose articles resolve the most tickets (window function ranking)

## Schema

```
category ─┬─< kb_article >─ technician (author)
          └─< ticket     >─ technician (assignee)
ticket >─< kb_article   via ticket_article (was_helpful flag)
```

Constraints enforce valid priorities and statuses, non-negative resolution times, and referential integrity.

## Run it

Everything is portable SQL that runs on **SQL Server** and **SQLite** (one date function differs, noted in `reports.sql`).

```bash
sqlite3 kb.db < schema.sql
sqlite3 kb.db < seed.sql
sqlite3 -header -column kb.db < reports.sql
```

In SQL Server Management Studio, run `schema.sql`, then `seed.sql`, then `reports.sql` against an empty database.

`seed.sql` holds fictional sample data (120 tickets, 9 articles).
