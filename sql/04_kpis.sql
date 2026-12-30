-- 04 KPI VIEWS: the same KPIs as the DAX measures, worked out in SQL.
-- They are used to check that Power BI shows the right numbers.

-- Whole market, one row per month
CREATE OR REPLACE VIEW kpi_market_month AS
WITH m AS (
    SELECT month_end,
           SUM(owner_occupied + investor) AS home_loans,
           SUM(investor)                  AS investor_loans,
           SUM(household_deposits)        AS household_deposits,
           SUM(total_loans)               AS total_loans,
           SUM(total_deposits)            AS total_deposits
    FROM fact_bank_month GROUP BY month_end
)
SELECT month_end, home_loans,
       home_loans / LAG(home_loans) OVER w - 1                           AS mom_growth,
       home_loans / LAG(home_loans, 12) OVER w - 1                       AS yoy_growth,
       100 * home_loans / FIRST_VALUE(home_loans) OVER w                 AS growth_index,
       investor_loans / home_loans                                       AS investor_share,
       total_loans / total_deposits                                      AS loan_to_deposit
FROM m WINDOW w AS (ORDER BY month_end);

-- Every bank, every month: share, rank and change over 12 months
CREATE OR REPLACE VIEW kpi_bank_month AS
WITH b AS (
    SELECT f.month_end, f.bank_key, f.owner_occupied + f.investor AS home_loans,
           COALESCE((SELECT SUM(x.amount_sold) FROM fact_loan_sales x
                     WHERE x.bank_key = f.bank_key AND x.month_end <= f.month_end
                       AND x.month_end > LAST_DAY(f.month_end - INTERVAL 12 MONTH)), 0) AS sold_12m
    FROM fact_bank_month f
),
s AS (
    SELECT *, home_loans / SUM(home_loans) OVER (PARTITION BY month_end)     AS market_share,
           RANK() OVER (PARTITION BY month_end ORDER BY home_loans DESC)     AS market_rank,
           SUM(home_loans) OVER (PARTITION BY month_end)                     AS market_total,
           SUM(sold_12m) OVER (PARTITION BY month_end)                       AS market_sold_12m
    FROM b
)
SELECT c.month_end, d.bank_name, d.bank_group, c.home_loans, c.market_share, c.market_rank,
       c.home_loans / NULLIF(p.home_loans, 0) - 1                            AS yoy_growth,
       c.market_share - p.market_share                                       AS share_change,
       p.market_rank - c.market_rank                                         AS places_gained,
       (c.home_loans - p.home_loans + c.sold_12m) / NULLIF(p.home_loans, 0)  AS yoy_growth_without_sales,
       (c.home_loans - p.home_loans + c.sold_12m)
           / (c.market_total - p.market_total + c.market_sold_12m)           AS growth_contribution,
       SUM(c.market_share) OVER (PARTITION BY c.month_end ORDER BY c.market_rank, c.bank_key) AS cumulative_share
FROM s c
JOIN dim_bank d USING (bank_key)
LEFT JOIN s p ON p.bank_key = c.bank_key
             AND LAST_DAY(p.month_end) = LAST_DAY(c.month_end - INTERVAL 12 MONTH);

-- How concentrated is the market? HHI: add up every share squared, times 10,000
CREATE OR REPLACE VIEW kpi_concentration AS
SELECT month_end, SUM(market_share * market_share) * 10000                   AS hhi,
       SUM(market_share) FILTER (WHERE bank_group = 'Big 4')                 AS big4_share
FROM kpi_bank_month GROUP BY month_end;
