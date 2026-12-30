-- Accounts Receivable Analysis (MySQL 8+)

-- 1. Overall collection performance
SELECT SUM(billed) AS billed,
       SUM(credit) AS credit_notes,
       SUM(collected) AS collected,
       SUM(outstanding) AS outstanding,
       ROUND(SUM(collected) / (SUM(billed) - SUM(credit)) * 100, 1) AS collection_pct
FROM ar_db.ar;

-- 2. Top 5 clients by outstanding amount
SELECT client,
       SUM(outstanding) AS outstanding,
       ROUND(SUM(outstanding) / SUM(SUM(outstanding)) OVER () * 100, 1) AS share_pct
FROM ar_db.ar
GROUP BY client
ORDER BY outstanding DESC
LIMIT 5;

-- 3. Ageing, as of the latest receipt date
WITH asof AS (SELECT MAX(receipt_date) AS d FROM ar_db.ar),
due AS (
  SELECT outstanding,
         DATE_ADD(invoice_date, INTERVAL CAST(SUBSTRING_INDEX(terms, ' ', 1) AS UNSIGNED) DAY) AS due_date
  FROM ar_db.ar
  WHERE invoice_no IS NOT NULL AND outstanding > 0.5
)
SELECT CASE WHEN due_date IS NULL THEN 'No due date'
            WHEN DATEDIFF(asof.d, due_date) <= 0 THEN 'Not due'
            WHEN DATEDIFF(asof.d, due_date) <= 30 THEN '1-30 days'
            WHEN DATEDIFF(asof.d, due_date) <= 90 THEN '31-90 days'
            ELSE '90+ days' END AS ageing,
       COUNT(*) AS line_items,
       SUM(outstanding) AS amount
FROM due CROSS JOIN asof
GROUP BY ageing
ORDER BY MIN(DATEDIFF(asof.d, due_date));

-- 4. Departments ranked by outstanding amount
SELECT department,
       SUM(billed) AS billed,
       SUM(outstanding) AS outstanding,
       RANK() OVER (ORDER BY SUM(outstanding) DESC) AS os_rank
FROM ar_db.ar
GROUP BY department;

-- 5. Planned amounts not yet invoiced
SELECT department,
       COUNT(*) AS line_items,
       SUM(planned) AS planned_amount
FROM ar_db.ar
WHERE invoice_no IS NULL
GROUP BY department
ORDER BY planned_amount DESC;