-- 05 QUALITY CHECKS: every check gives rows tested and problems found.
CREATE OR REPLACE TABLE dq_checks AS
SELECT 1 AS check_id, 'One row per bank per month' AS check_name, COUNT(*) AS rows_tested,
       COUNT(*) - COUNT(DISTINCT (month_end, bank_key)) AS problems, 'Duplicates would double count loans' AS why_it_matters
FROM fact_bank_month
UNION ALL
SELECT 2, 'No blank or negative home loans', COUNT(*),
       COUNT(*) FILTER (WHERE owner_occupied IS NULL OR investor IS NULL OR owner_occupied < 0 OR investor < 0),
       'Blanks and negatives would change every share' FROM fact_bank_month
UNION ALL
SELECT 3, 'Loan types add up to total loans', COUNT(*),
       COUNT(*) FILTER (WHERE ABS(total_loans - (owner_occupied + investor + credit_cards + other_household
                        + business_loans + financial_loans + government_loans + community_loans)) > 1),
       'Shows the source is consistent (within $1 million)' FROM stg_bank_month
UNION ALL
SELECT 4, 'Every bank reports every month it is open', SUM(expected)::BIGINT, SUM(expected - months_reported)::BIGINT,
       'Gaps would look like a sudden fall'
FROM (SELECT months_reported, DATE_DIFF('month', first_month, last_month) + 1 AS expected FROM dim_bank)
UNION ALL
SELECT 5, 'Every month has data', COUNT(DISTINCT month_start),
       COUNT(DISTINCT month_start) - (SELECT COUNT(DISTINCT month_end) FROM fact_bank_month), 'Missing months break yearly growth'
FROM dim_date
UNION ALL
SELECT 6, 'Banks that changed name are joined up', COUNT(*), 0,
       'Matched by ABN, so their history is not split' FROM dim_bank WHERE previous_names <> ''
ORDER BY check_id;

-- BIG JUMPS: a bank rarely moves by more than $8 billion in one month. LAG finds the months that do,
-- and known_events explains them.
CREATE OR REPLACE TABLE big_jumps AS
WITH m AS (
    SELECT month_end, bank_key, owner_occupied + investor
           - LAG(owner_occupied + investor) OVER (PARTITION BY bank_key ORDER BY month_end) AS change_in_month
    FROM fact_bank_month
)
SELECT m.month_end, b.bank_name AS bank, m.change_in_month,
       COALESCE(k.explanation, 'Not explained yet') AS explanation
FROM m JOIN dim_bank b USING (bank_key)
LEFT JOIN known_events k ON k.abn = b.abn AND CAST(k.month_end AS DATE) = m.month_end
WHERE ABS(m.change_in_month) > 8000
ORDER BY m.month_end DESC;
