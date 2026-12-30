-- 01 STAGING: give the raw APRA columns short names, fix types, drop empty rows.
-- Amounts are in $ millions, exactly as APRA publishes them.
CREATE OR REPLACE TABLE stg_bank_month AS
SELECT
    CAST("Period" AS DATE)                                              AS month_end,
    CAST("ABN" AS BIGINT)                                               AS abn,
    TRIM("Institution Name")                                            AS institution_name,
    CAST("Loans to households: Housing: Owner-occupied" AS DOUBLE)      AS owner_occupied,
    CAST("Loans to households: Housing: Investment" AS DOUBLE)          AS investor,
    CAST("Loans to households: Credit cards" AS DOUBLE)                 AS credit_cards,
    CAST("Loans to households: Other" AS DOUBLE)                        AS other_household,
    CAST("Loans to non-financial businesses" AS DOUBLE)                 AS business_loans,
    CAST("Loans to financial institutions" AS DOUBLE)                   AS financial_loans,
    CAST("Loans to general government" AS DOUBLE)                       AS government_loans,
    CAST("Loans to community service organisations" AS DOUBLE)          AS community_loans,
    CAST("Total residents loans and finance leases" AS DOUBLE)          AS total_loans,
    CAST("Deposits by households" AS DOUBLE)                            AS household_deposits,
    CAST("Total residents deposits" AS DOUBLE)                          AS total_deposits,
    CAST("Total residents assets" AS DOUBLE)                            AS total_assets
FROM raw_apra
WHERE "Period" IS NOT NULL
  AND "Institution Name" IS NOT NULL;
