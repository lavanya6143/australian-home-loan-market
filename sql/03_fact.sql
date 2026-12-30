-- 03 FACT: one row per bank per month. This is the grain of the model.
CREATE OR REPLACE TABLE fact_bank_month AS
SELECT s.month_end, b.bank_key,
       s.owner_occupied, s.investor, s.credit_cards, s.other_household, s.business_loans,
       s.total_loans, s.household_deposits, s.total_deposits, s.total_assets
FROM stg_bank_month s
JOIN dim_bank b USING (abn);

-- Loans that a bank sold to a buyer outside the banks. They leave the data without any customer
-- leaving, so growth looks too low unless they are added back.
CREATE OR REPLACE TABLE fact_loan_sales AS
SELECT CAST(l.month_end AS DATE) AS month_end, b.bank_key, CAST(l.amount_sold AS DOUBLE) AS amount_sold
FROM loan_sales l JOIN dim_bank b USING (abn);
