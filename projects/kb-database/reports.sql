-- Reporting queries for the IT Knowledge Base Database.

-- 1. Article usage: how often each article is used and how often it actually helped.
SELECT a.article_id,
       a.title,
       COUNT(ta.ticket_id)                                   AS times_used,
       SUM(COALESCE(ta.was_helpful, 0))                      AS times_helpful,
       CASE WHEN COUNT(ta.ticket_id) = 0 THEN NULL
            ELSE ROUND(100.0 * SUM(ta.was_helpful) / COUNT(ta.ticket_id), 1) END AS helpful_pct
FROM kb_article a
LEFT JOIN ticket_article ta ON ta.article_id = a.article_id
WHERE a.status = 'Published'
GROUP BY a.article_id, a.title
ORDER BY times_used DESC, a.article_id;

-- 2. Resolution impact: average minutes to resolve, with vs without a KB article, per category.
SELECT c.name AS category,
       ROUND(AVG(CASE WHEN kb.ticket_id IS NOT NULL THEN 1.0 * t.resolution_minutes END), 0) AS avg_min_with_kb,
       ROUND(AVG(CASE WHEN kb.ticket_id IS NULL     THEN 1.0 * t.resolution_minutes END), 0) AS avg_min_without_kb
FROM ticket t
JOIN category c ON c.category_id = t.category_id
LEFT JOIN (SELECT DISTINCT ticket_id FROM ticket_article WHERE was_helpful = 1) kb
       ON kb.ticket_id = t.ticket_id
WHERE t.resolution_minutes IS NOT NULL
GROUP BY c.name
ORDER BY c.name;

-- 3. Content gaps: categories with many tickets but few published articles.
SELECT c.name AS category,
       (SELECT COUNT(*) FROM ticket t WHERE t.category_id = c.category_id)                              AS tickets,
       (SELECT COUNT(*) FROM kb_article a WHERE a.category_id = c.category_id AND a.status = 'Published') AS articles
FROM category c
ORDER BY tickets DESC, articles ASC;

-- 4. Stale content: published articles not reviewed in over 180 days
--    (measured against the newest ticket so the sample data gives stable results).
--    Date math is the one non-portable part. SQLite version below. For SQL Server use:
--    AND DATEDIFF(day, last_reviewed, (SELECT MAX(opened_on) FROM ticket)) > 180
SELECT article_id, title, last_reviewed
FROM kb_article
WHERE status = 'Published'
  AND julianday((SELECT MAX(opened_on) FROM ticket)) - julianday(last_reviewed) > 180
ORDER BY last_reviewed;

-- 5. Top authors: whose articles resolve the most tickets (ranked with a window function).
SELECT tech.full_name,
       COUNT(ta.ticket_id) AS tickets_helped,
       RANK() OVER (ORDER BY COUNT(ta.ticket_id) DESC) AS author_rank
FROM technician tech
JOIN kb_article a       ON a.author_id = tech.technician_id
JOIN ticket_article ta  ON ta.article_id = a.article_id AND ta.was_helpful = 1
GROUP BY tech.full_name
ORDER BY author_rank, tech.full_name;
