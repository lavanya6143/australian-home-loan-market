# DAX measures

Every measure in the report, what it means and the code.

## Balances

### Home Loans
Home loans at the end of the chosen period.

```dax
Home Loans =
VAR LastDay = MAX(dim_date[date])
RETURN
    CALCULATE(
        SUM(fact_bank_month[owner_occupied]) + SUM(fact_bank_month[investor]),
        dim_date[date] = LastDay
    )
```

### Owner Occupied Loans
Loans to people who live in the home.

```dax
Owner Occupied Loans =
VAR LastDay = MAX(dim_date[date])
RETURN
    CALCULATE(
        SUM(fact_bank_month[owner_occupied]),
        dim_date[date] = LastDay
    )
```

### Investor Loans
Loans to people who rent the home out.

```dax
Investor Loans =
VAR LastDay = MAX(dim_date[date])
RETURN
    CALCULATE(
        SUM(fact_bank_month[investor]),
        dim_date[date] = LastDay
    )
```

### Total Loans
All loans to Australian residents.

```dax
Total Loans =
VAR LastDay = MAX(dim_date[date])
RETURN
    CALCULATE(
        SUM(fact_bank_month[total_loans]),
        dim_date[date] = LastDay
    )
```

### Total Deposits
All deposits from Australian residents.

```dax
Total Deposits =
VAR LastDay = MAX(dim_date[date])
RETURN
    CALCULATE(
        SUM(fact_bank_month[total_deposits]),
        dim_date[date] = LastDay
    )
```

### Household Deposits
Deposits from people, not businesses.

```dax
Household Deposits =
VAR LastDay = MAX(dim_date[date])
RETURN
    CALCULATE(
        SUM(fact_bank_month[household_deposits]),
        dim_date[date] = LastDay
    )
```

### Banks Reporting
Banks that sent data in the last month chosen.

```dax
Banks Reporting =
VAR LastDay = MAX(dim_date[date])
RETURN
    CALCULATE(
        DISTINCTCOUNT(fact_bank_month[bank_key]),
        dim_date[date] = LastDay
    )
```

## Growth

### Home Loans Last Year
Home loans 12 months earlier.

```dax
Home Loans Last Year =
VAR ThisMonth = MAX(dim_date[month_index])
RETURN
    CALCULATE(
        [Home Loans],
        FILTER(ALL(dim_date), dim_date[month_index] = ThisMonth - 12)
    )
```

### Yearly Change
Change in dollars over 12 months.

```dax
Yearly Change =
VAR NowLoans = [Home Loans]
VAR OldLoans = [Home Loans Last Year]
RETURN
    IF(
        NOT ISBLANK(NowLoans) && NOT ISBLANK(OldLoans),
        NowLoans - OldLoans
    )
```

### Yearly Growth %
Change in percent over 12 months.

```dax
Yearly Growth % =
DIVIDE([Yearly Change], [Home Loans Last Year])
```

### Loans Sold in 12 Months
Home loans sold to buyers outside the banks.

```dax
Loans Sold in 12 Months =
VAR ThisMonth = MAX(dim_date[month_index])
RETURN
    CALCULATE(
        SUM(fact_loan_sales[amount_sold]),
        FILTER(
            ALL(dim_date),
            dim_date[month_index] > ThisMonth - 12
                && dim_date[month_index] <= ThisMonth
        )
    )
```

### Yearly Change Without Sales
Yearly change with sold loans added back, so it is fair.

```dax
Yearly Change Without Sales =
IF(NOT ISBLANK([Yearly Change]), [Yearly Change] + [Loans Sold in 12 Months])
```

### Yearly Growth Without Sales %
Fair yearly growth: shows what customers did, not one big sale.

```dax
Yearly Growth Without Sales % =
DIVIDE([Yearly Change Without Sales], [Home Loans Last Year])
```

### Growth Index
March 2019 = 100.

```dax
Growth Index =
VAR FirstMonth = MINX(ALL(dim_date), dim_date[month_index])
VAR StartLoans =
    CALCULATE(
        [Home Loans],
        FILTER(ALL(dim_date), dim_date[month_index] = FirstMonth)
    )
RETURN
    IF(StartLoans > 0, DIVIDE([Home Loans], StartLoans) * 100)
```

### Market Growth Index
The same index for the whole market.

```dax
Market Growth Index =
CALCULATE([Growth Index], REMOVEFILTERS(dim_bank))
```

### Average Yearly Growth Since 2019
CAGR: the steady yearly growth since March 2019.

```dax
Average Yearly Growth Since 2019 =
VAR FirstMonth = MINX(ALL(dim_date), dim_date[month_index])
VAR Years = DIVIDE(MAX(dim_date[month_index]) - FirstMonth, 12)
VAR IndexNow = [Growth Index]
RETURN
    IF(
        Years > 0 && IndexNow > 0,
        POWER(DIVIDE(IndexNow, 100), DIVIDE(1, Years)) - 1
    )
```

## Market share

### Market Home Loans
Home loans of every bank together.

```dax
Market Home Loans =
CALCULATE([Home Loans], REMOVEFILTERS(dim_bank))
```

### Market Share %
Part of all bank home loans.

```dax
Market Share % =
DIVIDE([Home Loans], [Market Home Loans])
```

### Market Share Last Year
Share 12 months earlier.

```dax
Market Share Last Year =
VAR ThisMonth = MAX(dim_date[month_index])
RETURN
    CALCULATE(
        [Market Share %],
        FILTER(ALL(dim_date), dim_date[month_index] = ThisMonth - 12)
    )
```

### Share Change (points)
Percentage points won or lost in 12 months.

```dax
Share Change (points) =
VAR NowShare = [Market Share %]
VAR OldShare = [Market Share Last Year]
RETURN
    IF(
        NOT ISBLANK(NowShare) && NOT ISBLANK(OldShare),
        (NowShare - OldShare) * 100
    )
```

### Big 4 Share %
Commonwealth Bank, Westpac, NAB and ANZ together.

```dax
Big 4 Share % =
CALCULATE(
    [Market Share %],
    REMOVEFILTERS(dim_bank),
    dim_bank[bank_group] = "Big 4"
)
```

### Market Concentration (HHI)
Higher means fewer banks hold more of the market.

```dax
Market Concentration (HHI) =
SUMX(
    ALL(dim_bank[bank_key]),
    VAR BankShare = CALCULATE([Market Share %], REMOVEFILTERS(dim_bank[bank_name], dim_bank[bank_group]))
    RETURN BankShare * BankShare
) * 10000
```

## Ranking

### Bank Rank
1 is the biggest home lender.

```dax
Bank Rank =
IF(
    HASONEVALUE(dim_bank[bank_name]) && [Home Loans] > 0,
    RANKX(ALL(dim_bank), [Home Loans], , DESC, SKIP)
)
```

### Bank Rank Last Year
Rank 12 months earlier.

```dax
Bank Rank Last Year =
VAR ThisMonth = MAX(dim_date[month_index])
RETURN
    CALCULATE(
        [Bank Rank],
        FILTER(ALL(dim_date), dim_date[month_index] = ThisMonth - 12)
    )
```

### Places Gained
Places moved up or down in 12 months.

```dax
Places Gained =
VAR NowRank = [Bank Rank]
VAR OldRank = [Bank Rank Last Year]
RETURN
    IF(NOT ISBLANK(NowRank) && NOT ISBLANK(OldRank), OldRank - NowRank)
```

### Running Share %
Share of this bank plus every bigger bank.

```dax
Running Share % =
IF(
    NOT ISBLANK([Home Loans]),
    CALCULATE(
        [Market Share %],
        WINDOW(
            1, ABS,
            0, REL,
            ALLSELECTED(dim_bank[bank_name]),
            ORDERBY([Home Loans], DESC)
        )
    )
)
```

### Gap to Bank Above
How far behind the next bigger bank.

```dax
Gap to Bank Above =
VAR Above =
    CALCULATE(
        [Home Loans],
        OFFSET(
            -1,
            ALLSELECTED(dim_bank[bank_name]),
            ORDERBY([Home Loans], DESC)
        )
    )
RETURN
    IF(NOT ISBLANK([Home Loans]) && NOT ISBLANK(Above), Above - [Home Loans])
```

### Share of Market Growth %
Part of all market growth that this bank won, with sold loans added back.

```dax
Share of Market Growth % =
DIVIDE(
    [Yearly Change Without Sales],
    CALCULATE([Yearly Change Without Sales], REMOVEFILTERS(dim_bank))
)
```

## Funding and borrowers

### Loan to Deposit Ratio
Over 100% means more loans than deposits.

```dax
Loan to Deposit Ratio =
DIVIDE([Total Loans], [Total Deposits])
```

### Investor Share %
Part of home loans that went to investors.

```dax
Investor Share % =
DIVIDE([Investor Loans], [Home Loans])
```

### Investor Share Change (points)
Percentage points in 12 months.

```dax
Investor Share Change (points) =
VAR ThisMonth = MAX(dim_date[month_index])
VAR OldShare =
    CALCULATE(
        [Investor Share %],
        FILTER(ALL(dim_date), dim_date[month_index] = ThisMonth - 12)
    )
RETURN
    IF(NOT ISBLANK(OldShare), ([Investor Share %] - OldShare) * 100)
```

## Interactive

### Chosen Metric
Changes with the metric buttons.

```dax
Chosen Metric =
SWITCH(
    SELECTEDVALUE('Choose metric'[Metric], "Market share"),
    "Market share", [Market Share %],
    "Yearly growth", [Yearly Growth Without Sales %],
    "Share of growth", [Share of Market Growth %]
)
```

### Share in 12 Months (What if)
If this bank grows at the chosen rate and the others grow like the market.

```dax
Share in 12 Months (What if) =
VAR BankGrowth = SELECTEDVALUE('What if growth'[Growth next year], [Yearly Growth %])
VAR MarketGrowth = CALCULATE([Yearly Growth %], REMOVEFILTERS(dim_bank))
VAR BankNext = [Home Loans] * (1 + BankGrowth)
VAR OthersNext = ([Market Home Loans] - [Home Loans]) * (1 + MarketGrowth)
RETURN
    DIVIDE(BankNext, BankNext + OthersNext)
```

## Text and colour

### Change Colour
Green for gained, red for lost.

```dax
Change Colour =
IF([Share Change (points)] >= 0, "#0E9F8E", "#EF5B6B")
```

### Home Loans Label
Home loans in trillions.

```dax
Home Loans Label =
"$" & FORMAT([Home Loans] / 1000000, "0.00") & "T"
```

### Insight Overview
Sentence at the top of page 1.

```dax
Insight Overview =
"Banks hold $" & FORMAT([Market Home Loans] / 1000000, "0.00") & " trillion in home loans, " & IF(CALCULATE([Yearly Growth %], REMOVEFILTERS(dim_bank)) >= 0, "up ", "down ") & FORMAT(ABS(CALCULATE([Yearly Growth %], REMOVEFILTERS(dim_bank))), "0.0%") & " in a year. The Big 4 hold " & FORMAT([Big 4 Share %], "0.0%") & "."
```

### Insight Winners
Sentence at the top of page 2.

```dax
Insight Winners =
VAR LastDay = MAX(dim_date[date])
VAR BigEvents =
    CALCULATETABLE(
        VALUES(big_jumps[bank]),
        big_jumps[month_end] > EDATE(LastDay, -12),
        big_jumps[month_end] <= LastDay
    )
VAR NormalBanks = EXCEPT(ALL(dim_bank[bank_name]), BigEvents)
VAR Winner = TOPN(1, NormalBanks, CALCULATE([Share Change (points)], REMOVEFILTERS(dim_bank[bank_group])), DESC)
VAR WinnerName = MAXX(Winner, dim_bank[bank_name])
VAR Points = CALCULATE([Share Change (points)], REMOVEFILTERS(dim_bank), dim_bank[bank_name] = WinnerName)
VAR Part = CALCULATE([Share of Market Growth %], REMOVEFILTERS(dim_bank), dim_bank[bank_name] = WinnerName)
RETURN
    IF(
        ISBLANK(Points),
        "Choose 2020 or later to compare with the year before.",
        WinnerName & " won the most share, leaving out mergers: " & FORMAT(Points, "+0.00") & " points in a year. It took " & FORMAT(Part, "0%") & " of all market growth."
    )
```

### Insight Bank
Sentence at the top of page 3.

```dax
Insight Bank =
VAR BankName = SELECTEDVALUE(dim_bank[bank_name], "All banks")
RETURN
    IF(
        ISBLANK([Yearly Growth %]),
        BankName & " has no figures to compare for this period.",
        BankName & IF([Yearly Growth %] >= 0, " grew ", " shrank ") & FORMAT(ABS([Yearly Growth %]), "0.0%") & " in a year. The whole market" & IF(CALCULATE([Yearly Growth %], REMOVEFILTERS(dim_bank)) >= 0, " grew ", " shrank ") & FORMAT(ABS(CALCULATE([Yearly Growth %], REMOVEFILTERS(dim_bank))), "0.0%") & "."
    )
```

### Insight Funding
Sentence at the top of page 4.

```dax
Insight Funding =
"For every $100 of deposits, banks have lent $" & FORMAT([Loan to Deposit Ratio] * 100, "0") & "."
```

### Insight Borrowers
Sentence at the top of page 5.

```dax
Insight Borrowers =
"Investors hold " & FORMAT([Investor Share %], "0.0%") & " of home loans." & IF(ISBLANK([Investor Share Change (points)]), "", " That is " & FORMAT([Investor Share Change (points)], "+0.00;-0.00") & " points in a year.")
```

## Data checks

### Problems Found
Total problems in all checks.

```dax
Problems Found =
SUM(dq_checks[problems])
```

### Insight Quality
Sentence at the top of page 6.

```dax
Insight Quality =
IF(
    [Problems Found] = 0,
    "All " & COUNTROWS(dq_checks) & " checks passed with no problems.",
    FORMAT([Problems Found], "#,0") & " problems found. Look at the table below."
)
```

## Calculation group: Time view

Works on any measure. Items: This year, Year before, Change, Change %.

### This year

```dax
SELECTEDMEASURE()
```

### Year before

```dax
VAR ThisMonth = MAX(dim_date[month_index])
VAR OldValue =
    CALCULATE(
        SELECTEDMEASURE(),
        FILTER(ALL(dim_date), dim_date[month_index] = ThisMonth - 12)
    )
RETURN
    OldValue
```

### Change

```dax
VAR ThisMonth = MAX(dim_date[month_index])
VAR OldValue =
    CALCULATE(
        SELECTEDMEASURE(),
        FILTER(ALL(dim_date), dim_date[month_index] = ThisMonth - 12)
    )
RETURN
    IF(NOT ISBLANK(OldValue), SELECTEDMEASURE() - OldValue)
```

### Change %

```dax
VAR ThisMonth = MAX(dim_date[month_index])
VAR OldValue =
    CALCULATE(
        SELECTEDMEASURE(),
        FILTER(ALL(dim_date), dim_date[month_index] = ThisMonth - 12)
    )
RETURN
    IF(NOT ISBLANK(OldValue), DIVIDE(SELECTEDMEASURE() - OldValue, OldValue))
```
