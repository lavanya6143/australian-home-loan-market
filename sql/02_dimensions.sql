-- 02 DIMENSIONS: one row per bank and one row per day.

-- A bank can change its name but keeps its ABN, so the ABN identifies the bank.
-- ROW_NUMBER picks the newest name; STRING_AGG keeps the old names.
CREATE OR REPLACE TABLE dim_bank AS
WITH latest_name AS (
    SELECT abn, institution_name,
           ROW_NUMBER() OVER (PARTITION BY abn ORDER BY month_end DESC) AS rn
    FROM stg_bank_month
),
names AS (
    SELECT s.abn,
           STRING_AGG(DISTINCT s.institution_name, '; ')
               FILTER (WHERE s.institution_name <> n.institution_name) AS previous_names
    FROM stg_bank_month s
    JOIN latest_name n ON n.abn = s.abn AND n.rn = 1
    GROUP BY s.abn
),
life AS (
    SELECT abn, MIN(month_end) AS first_month, MAX(month_end) AS last_month, COUNT(*) AS months_reported
    FROM stg_bank_month GROUP BY abn
),
last_book AS (
    SELECT abn, owner_occupied + investor AS home_loans
    FROM stg_bank_month
    WHERE month_end = (SELECT MAX(month_end) FROM stg_bank_month)
),
ranked AS (
    SELECT l.abn, n.institution_name, l.first_month, l.last_month, l.months_reported, nm.previous_names,
           RANK() OVER (ORDER BY COALESCE(b.home_loans, 0) DESC) AS size_rank,
           COALESCE(sn.short_name,
                    TRIM(REGEXP_REPLACE(n.institution_name, '\s+(Pty\.?\s+)?(Limited|Ltd)\.?$', '', 'i'))) AS clean_name
    FROM life l
    JOIN latest_name n      ON n.abn = l.abn AND n.rn = 1
    JOIN names nm           ON nm.abn = l.abn
    LEFT JOIN last_book b   ON b.abn = l.abn
    LEFT JOIN bank_short_names sn ON sn.abn = l.abn
)
SELECT ROW_NUMBER() OVER (ORDER BY size_rank, abn)                      AS bank_key,
       abn,
       -- two different ABNs used the same name: mark the one that closed
       clean_name || CASE WHEN COUNT(*) OVER (PARTITION BY clean_name) > 1
                           AND last_month < (SELECT MAX(month_end) FROM stg_bank_month)
                          THEN ' (closed)' ELSE '' END                  AS bank_name,
       institution_name                                                 AS legal_name,
       COALESCE(previous_names, '')                                     AS previous_names,
       CASE WHEN abn IN (48123123124, 33007457141, 12004044937, 11005357522) THEN 'Big 4'
            WHEN size_rank <= 10 THEN 'Next 6'
            ELSE 'Other banks' END                                      AS bank_group,
       first_month, last_month, months_reported,
       CASE WHEN last_month = (SELECT MAX(month_end) FROM stg_bank_month)
            THEN 'Reporting' ELSE 'Stopped reporting' END               AS status
FROM ranked;

-- Daily calendar with no gaps, so Power BI time functions work.
CREATE OR REPLACE TABLE dim_date AS
SELECT CAST(d AS DATE)                                                  AS date,
       CAST(DATE_TRUNC('month', d) AS DATE)                             AS month_start,
       YEAR(d)                                                          AS year,
       MONTH(d)                                                         AS month_number,
       STRFTIME(d, '%b')                                                AS month_name,
       STRFTIME(d, '%b %Y')                                             AS month_year,
       YEAR(d) * 12 + MONTH(d)                                          AS month_index,
       'Q' || QUARTER(d)                                                AS quarter,
       'FY' || CAST(YEAR(d) + CASE WHEN MONTH(d) >= 7 THEN 1 ELSE 0 END AS VARCHAR) AS financial_year
FROM GENERATE_SERIES((SELECT DATE_TRUNC('month', MIN(month_end)) FROM stg_bank_month),
                     (SELECT MAX(month_end) FROM stg_bank_month), INTERVAL 1 DAY) t(d);
